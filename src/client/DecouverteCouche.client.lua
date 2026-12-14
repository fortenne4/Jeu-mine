--!strict
-- Découverte d'une couche · SCRIPT CLIENT (14/12, refaite le même jour en « plan de cinéma »).
-- La PREMIÈRE fois que le joueur atteint une couche (RemoteEvent « DecouverteCouche », RemonterMine.server), mise en scène
-- courte à la place de l'annonce de CoucheMine.client. Raccourcie le 14/12 (≈ 10 s : on ne pouvait plus miner trop
-- longtemps) : la main est rendue à 2,5 s (T_RETOUR), le titre reste encore un peu pendant qu'on mine :
--   0,0 s  le minage se fige (attribut local « Fige ») ; vue resserrée, bandes noires, la vue tremble, poussière et
--          cailloux tombent du plafond, grondement (plus grave à chaque couche) ;
--   0,3 s  IMPACT : flash, flou, sphère d'énergie, anneau au sol, lumière, puis une VAGUE DE LUMIÈRE traverse la roche :
--          chaque bloc proche s'allume à la couleur de la couche au passage du front, puis s'éteint ; spirales d'énergie ;
--   0,4 s  la caméra SORT du joueur : travelling arrière en 3e personne qui tourne de 60° autour de lui (sans traverser
--          la roche) en reculant doucement ; elle revient dans ses yeux à la fin ;
--   0,5 s  titre : halo doux à la couleur de la couche et trait de lumière, « COUCHE VII » dans un anneau qui pulse, le nom
--          qui tombe lettre par lettre puis un reflet qui le traverse, la phrase tapée à la machine, compteur de pièces ;
--   2,5 s  la vue est revenue, on peut miner ; 3,8 s : le titre s'efface.
-- Respecte le réglage Secousses (Reglages.facteurSecousse). Tout est local et nettoyé à la fin, même en cas d'erreur.
-- L'aura qui reste (couche la plus profonde, vue par tous) : AuraProfondeur.client. Données : Partage › AurasCouches.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local TextService = game:GetService("TextService")
local Debris = game:GetService("Debris")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local CouchesMine = require(Partage:WaitForChild("CouchesMine"))
local AurasCouches = require(Partage:WaitForChild("AurasCouches"))
local Langue = require(Partage:WaitForChild("Langue"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Reglages = require(script.Parent:WaitForChild("Reglages"))
local creer, texte = UI.creer, UI.texte

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

local SON_GRONDEMENT = "rbxassetid://9118598279"
local SON_IMPACT = "rbxassetid://9118622391"
local SON_ACCORD = "rbxassetid://9125635430" -- « Magical Exit Sparkling Pass Bys » (déjà le son de découverte)

local T_IMPACT = 0.3
local T_CAMERA = 0.4
local T_TITRE = 0.5
local T_RETOUR = 2.5 -- caméra rendue au joueur : il peut miner
local T_FIN = 3.8 -- le titre s'efface
local DUREE_AURA = 8
local VITESSE_VAGUE = 30 -- studs / s : front de la vague de lumière dans la roche
local RAYON_VAGUE = 70
local BLOCS_MAX = 700
local DUREE_ECLAT = 1.6 -- un bloc touché par la vague reste allumé ce temps-là

local BLANC, NOIR = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local function info(t: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): TweenInfo
	return TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
end
local function tween(o: Instance, t: number, props: {[string]: any}, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, info(t, style, dir), props)
	tw:Play()
	return tw
end

local function son(id: string, volume: number, vitesse: number)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = id, volume, vitesse
	s.Parent = SoundService
	SoundService:PlayLocalSound(s)
	Debris:AddItem(s, 8)
end

local function milliers(n: number): string
	local s = tostring(math.floor(n))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function easeOutBack(x: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end
local function lisse(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function racine(): BasePart?
	local perso = joueur.Character
	return perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function invisible(p: BasePart)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
end

-- ===================================================================================================
-- Interface
-- ===================================================================================================
local gui = creer("ScreenGui", {Name = "DecouverteCouche", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60,
	Enabled = false, Parent = joueur:WaitForChild("PlayerGui")})

local flash = creer("Frame", {Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BackgroundTransparency = 1,
	BorderSizePixel = 0, ZIndex = 1, Parent = gui})
-- voile sombre au centre pour que le titre se lise sur n'importe quel décor
local voile = creer("Frame", {Name = "Voile", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(1.2, 0.62), BackgroundColor3 = NOIR, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Parent = gui},
	{creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1)})})})
local bandeHaut = creer("Frame", {Name = "BandeHaut", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0),
	Size = UDim2.fromScale(1, 0.13), BackgroundColor3 = NOIR, BorderSizePixel = 0, ZIndex = 20, Parent = gui})
local bandeBas = creer("Frame", {Name = "BandeBas", Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.13),
	BackgroundColor3 = NOIR, BorderSizePixel = 0, ZIndex = 20, Parent = gui})
-- liseré de couleur au bord intérieur des bandes
local liseres = {}
for i, b in {bandeHaut, bandeBas} do
	liseres[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, if i == 1 then 0 else 1), Position = UDim2.fromScale(0.5, if i == 1 then 1 else 0),
		Size = UDim2.new(0, 0, 0, 2), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 21, Parent = b},
		{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1)})})})
end

-- scène du titre (carrée, centrée un peu au-dessus du milieu)
local scene = creer("Frame", {Name = "Scene", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(1, 0.6), BackgroundTransparency = 1, ZIndex = 5, Parent = gui})

-- halo doux à la couleur de la couche derrière le nom (même image de dégradé que la lueur de la lampe frontale),
-- et un fin trait de lumière horizontal qui s'étire (remplace les rayons, jugés laids le 14/12)
local IMAGE_HALO = "rbxassetid://114466156074246"
local halo = creer("ImageLabel", {Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(0.2, 0.2), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1,
	Image = IMAGE_HALO, ImageTransparency = 1, ZIndex = 3, Parent = scene})
local trait = creer("Frame", {Name = "Trait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.new(0, 0, 0, 2), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 4, Parent = scene},
	{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1)})})})

-- emblème : anneau qui pulse + « COUCHE VII »
local anneau = creer("Frame", {Name = "Anneau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.1),
	Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 6, Parent = scene},
	{creer("UICorner", {CornerRadius = UDim.new(0.5, 0)})})
local traitAnneau = creer("UIStroke", {Thickness = 3, Color = BLANC, Transparency = 1, Parent = anneau})
local surTitre = texte({Name = "SurTitre", Text = "COUCHE VII", Font = Enum.Font.Fantasy, TextColor3 = Color3.fromRGB(244, 232, 206),
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.5, 0.1), TextTransparency = 1,
	ZIndex = 7, Parent = scene}, 40)
local contourSur = creer("UIStroke", {Thickness = 2, Color = NOIR, Transparency = 1, Parent = surTitre})
local filets: {Frame} = {}
for i = 1, 2 do
	filets[i] = creer("Frame", {AnchorPoint = Vector2.new(if i == 1 then 1 else 0, 0.5), Position = UDim2.fromScale(if i == 1 then 0.36 else 0.64, 0.1),
		Size = UDim2.new(0, 0, 0, 3), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 7, Parent = scene},
		{creer("UIGradient", {Transparency = NumberSequence.new(if i == 1 then 1 else 0, if i == 1 then 0 else 1)})})
end

-- le nom : une étiquette par lettre (elles tombent une à une)
local ligneNom = creer("Frame", {Name = "Nom", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(1, 0.4), BackgroundTransparency = 1, ZIndex = 8, Parent = scene})

local phrase = texte({Name = "Phrase", Text = "", Font = Enum.Font.Fantasy, TextColor3 = Color3.fromRGB(240, 230, 214),
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromScale(0.86, 0.09), ZIndex = 8,
	Parent = scene}, 32)
local contourPhrase = creer("UIStroke", {Thickness = 2, Color = NOIR, Transparency = 0.3, Parent = phrase})
local gain = texte({Name = "Gain", Text = "", Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(255, 214, 90),
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.5, 0.11), ZIndex = 8,
	Parent = scene}, 46)
local contourGain = creer("UIStroke", {Thickness = 3, Color = Color3.fromRGB(70, 34, 0), Parent = gain})
local echelleGain = creer("UIScale", {Parent = gain})

-- ===================================================================================================
-- Effets du monde
-- ===================================================================================================
local function onde(position: Vector3, couleur: Color3)
	local sphere = Instance.new("Part")
	sphere.Name = "OndeDecouverte"
	sphere.Shape = Enum.PartType.Ball
	invisible(sphere)
	sphere.Material = Enum.Material.ForceField
	sphere.Color = couleur
	sphere.Transparency = 0
	sphere.Size = Vector3.new(2, 2, 2)
	sphere.CFrame = CFrame.new(position)
	sphere.Parent = workspace
	tween(sphere, 1.6, {Size = Vector3.new(130, 130, 130), Transparency = 1}, Enum.EasingStyle.Quart)
	-- anneau d'énergie au ras du sol
	local disque = Instance.new("Part")
	disque.Name = "AnneauDecouverte"
	disque.Shape = Enum.PartType.Cylinder
	invisible(disque)
	disque.Material = Enum.Material.Neon
	disque.Color = couleur:Lerp(BLANC, 0.3)
	disque.Transparency = 0.15
	disque.Size = Vector3.new(0.3, 3, 3)
	disque.CFrame = CFrame.new(position - Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disque.Parent = workspace
	tween(disque, 1.1, {Size = Vector3.new(0.05, 90, 90), Transparency = 1}, Enum.EasingStyle.Quart)
	-- lumière qui balaie la roche
	local porteur = Instance.new("Part")
	porteur.Name = "LumiereDecouverte"
	invisible(porteur)
	porteur.Transparency = 1
	porteur.Size = Vector3.new(0.2, 0.2, 0.2)
	porteur.CFrame = CFrame.new(position)
	porteur.Parent = workspace
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = couleur, 4, 4, false
	l.Parent = porteur
	tween(l, 0.7, {Range = 60}, Enum.EasingStyle.Quart)
	task.delay(0.7, function()
		tween(l, 2.2, {Brightness = 0}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
	Debris:AddItem(sphere, 1.8)
	Debris:AddItem(disque, 1.3)
	Debris:AddItem(porteur, 3.2)
end

-- Vague de lumière : chaque bloc de roche proche s'allume quand le front de l'onde l'atteint, puis s'éteint.
-- Couleurs changées seulement chez le joueur (le serveur ne voit rien) et toutes remises à la fin.
local function vague(origine: Vector3, couleur: Color3): () -> ()
	local brillant = couleur:Lerp(BLANC, 0.35)
	local liste: {{bloc: BasePart, d: number, avant: Color3}} = {}
	for _, b in CollectionService:GetTagged("BlocMine") do
		if b:IsA("BasePart") and b.LocalTransparencyModifier < 1 then
			local d = (b.Position - origine).Magnitude
			if d < RAYON_VAGUE then
				table.insert(liste, {bloc = b, d = d, avant = b.Color})
			end
		end
	end
	table.sort(liste, function(a, b) return a.d < b.d end)
	for i = #liste, BLOCS_MAX + 1, -1 do liste[i] = nil end
	local t0 = os.clock()
	local fini = false
	local conn: RBXScriptConnection
	local function remettre()
		if fini then return end
		fini = true
		conn:Disconnect()
		for _, e in liste do
			if e.bloc.Parent then e.bloc.Color = e.avant end
		end
	end
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		local actifs = false
		for _, e in liste do
			local depuis = t - e.d / VITESSE_VAGUE
			if depuis >= 0 and depuis <= DUREE_ECLAT then
				actifs = true
				-- éclat bref puis déclin doux
				local k = if depuis < 0.12 then depuis / 0.12 else 1 - lisse((depuis - 0.12) / (DUREE_ECLAT - 0.12))
				if e.bloc.Parent then e.bloc.Color = e.avant:Lerp(brillant, 0.85 * k) end
			elseif depuis > DUREE_ECLAT and e.bloc.Parent and e.bloc.Color ~= e.avant then
				e.bloc.Color = e.avant
			elseif depuis < 0 then
				actifs = true
			end
		end
		if not actifs then remettre() end
	end)
	return remettre
end

-- poussière et petits cailloux qui tombent du plafond pendant le grondement
local function poussiere(position: Vector3, couleur: Color3)
	local p = Instance.new("Part")
	p.Name = "PoussiereDecouverte"
	invisible(p)
	p.Transparency = 1
	p.Size = Vector3.new(24, 1, 24)
	p.CFrame = CFrame.new(position + Vector3.new(0, 7, 0))
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(couleur:Lerp(Color3.fromRGB(150, 140, 130), 0.7))
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.6)})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.6), NumberSequenceKeypoint.new(1, 1)})
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Speed = NumberRange.new(2, 5)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Acceleration = Vector3.new(0, -8, 0)
	e.Rate = 0
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Parent = p
	local cailloux = Instance.new("ParticleEmitter")
	cailloux.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	cailloux.Color = ColorSequence.new(couleur:Lerp(Color3.fromRGB(90, 80, 70), 0.6))
	cailloux.LightEmission = 0
	cailloux.Size = NumberSequence.new(0.18)
	cailloux.Lifetime = NumberRange.new(0.8, 1.2)
	cailloux.Speed = NumberRange.new(0, 2)
	cailloux.EmissionDirection = Enum.NormalId.Bottom
	cailloux.Acceleration = Vector3.new(0, -40, 0)
	cailloux.Rate = 0
	cailloux.Shape = Enum.ParticleEmitterShape.Box
	cailloux.Parent = p
	p.Parent = workspace
	e:Emit(40)
	cailloux:Emit(30)
	task.delay(0.35, function() e:Emit(30) cailloux:Emit(25) end)
	Debris:AddItem(p, 3)
end

-- spirales d'énergie qui montent autour du personnage, et l'aura de particules (10 s)
local function aura(couche: number, couleur: Color3)
	local perso = joueur.Character
	local r = racine()
	if not perso or not r then return end
	local volume = Instance.new("Part")
	volume.Name = "AuraDecouverte"
	volume.Size = Vector3.new(3.5, 5.5, 3.5)
	volume.Transparency = 1
	volume.CanCollide, volume.CanQuery, volume.CanTouch, volume.Massless, volume.CastShadow = false, false, false, true, false
	volume.CFrame = r.CFrame
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0, soudure.Part1 = volume, r
	soudure.Parent = volume
	local e = AurasCouches.emetteur(couche, 1)
	e.Parent = volume
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = couleur, 1.4, 11, false
	l.Parent = volume
	-- trois spirales (traînées) qui montent en tournant
	local spirales = {}
	for i = 1, 3 do
		local a0 = Instance.new("Attachment")
		local a1 = Instance.new("Attachment")
		a0.Parent, a1.Parent = volume, volume
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(couleur:Lerp(BLANC, 0.5), couleur)
		tr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Lifetime = 0.45
		tr.MinLength = 0
		tr.FaceCamera = true
		tr.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
		tr.Parent = volume
		spirales[i] = {a0 = a0, a1 = a1, phase = (i - 1) * math.pi * 2 / 3}
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 3 or not volume.Parent then
			conn:Disconnect()
			for _, s in spirales do s.a0:Destroy() s.a1:Destroy() end
			return
		end
		for _, s in spirales do
			local tour = (t / 0.8) % 1 -- une montée toutes les 0,8 s
			local angle = s.phase + t * 9
			local rayon = 2.2 * (1 - tour * 0.4)
			local y = -2.8 + tour * 6
			local pos = Vector3.new(math.cos(angle) * rayon, y, math.sin(angle) * rayon)
			s.a0.Position = pos
			s.a1.Position = pos + Vector3.new(0, 0.35, 0)
		end
	end)
	volume.Parent = perso
	e:Emit(60)
	task.delay(DUREE_AURA - 2.5, function()
		if e.Parent then
			tween(l, 2.5, {Brightness = 0})
			e.Rate = e.Rate * 0.3
		end
	end)
	task.delay(DUREE_AURA, function() e.Enabled = false end)
	Debris:AddItem(volume, DUREE_AURA + 3)
end

-- ===================================================================================================
-- Caméra : du regard du joueur à un travelling autour de lui, puis retour
-- ===================================================================================================
local function cameraCinema(duree: number, couleur: Color3, secousse: number): () -> ()
	local r = racine()
	local perso = joueur.Character
	if not r or not perso then return function() end end
	local typeAvant = camera.CameraType
	local depart = camera.CFrame
	local regard = depart.LookVector
	local horiz = Vector3.new(regard.X, 0, regard.Z)
	if horiz.Magnitude < 1e-3 then horiz = Vector3.new(0, 0, -1) end
	horiz = horiz.Unit
	local angle0 = math.atan2(-horiz.X, -horiz.Z) -- derrière le joueur, côté opposé au regard
	local sens = if math.random() < 0.5 then 1 else -1
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclus: {Instance} = {perso}
	for _, nom in {"OndeDecouverte", "AnneauDecouverte", "LumiereDecouverte", "PoussiereDecouverte", "LampeFrontaleTache",
		"LampeFrontalePoussiere"} do
		local o = workspace:FindFirstChild(nom)
		if o then table.insert(exclus, o) end
	end
	params.FilterDescendantsInstances = exclus
	camera.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	local fini = false
	local NOM = "DecouverteCamera"
	local function retour()
		if fini then return end
		fini = true
		RunService:UnbindFromRenderStep(NOM)
		camera.CameraType = typeAvant
		for _, d in perso:GetDescendants() do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end -- le module caméra les recache tout seul en 1re personne
		end
	end
	RunService:BindToRenderStep(NOM, Enum.RenderPriority.Camera.Value + 5, function()
		if fini then return end
		local t = os.clock() - t0
		if t >= duree or not r.Parent then
			retour()
			return
		end
		local foyer = r.Position + Vector3.new(0, 1.2, 0)
		local tete = r.Position + Vector3.new(0, 1.5, 0)
		-- position voulue sur l'orbite (le joueur reste au centre de l'image)
		local avance = t / duree
		local angle = angle0 + sens * math.rad(60) * lisse(avance)
		local distance, hauteur = 9.5 + 2 * lisse(avance), 3.2 + 1.2 * lisse(avance)
		local voulu = foyer + Vector3.new(math.sin(angle) * distance, hauteur, math.cos(angle) * distance)
		local dir = voulu - foyer
		local coup = workspace:Raycast(foyer, dir, params)
		if coup then
			voulu = foyer + dir.Unit * math.max(1.8, coup.Distance - 0.8)
		end
		local orbite = CFrame.lookAt(voulu, foyer)
		-- entrée et sortie en fondu depuis / vers le regard du joueur
		local yeux = CFrame.lookAt(tete, tete + regard)
		local cf
		local entree, sortie = 0.6, 0.5
		if t < entree then
			cf = depart:Lerp(orbite, 1 - (1 - t / entree) ^ 4)
		elseif t > duree - sortie then
			local k = lisse((t - (duree - sortie)) / sortie)
			cf = orbite:Lerp(yeux, k)
		else
			cf = orbite
		end
		-- tremblement qui s'apaise
		if secousse > 0 then
			local s = secousse * math.max(0, 1 - t / 1.2) * 0.35
			cf = cf * CFrame.Angles(math.noise(t * 18, 1.3) * s * 0.06, math.noise(t * 18, 7.1) * s * 0.06, 0)
		end
		camera.CFrame = cf
		for _, d in perso:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then d.LocalTransparencyModifier = 0 end
		end
	end)
	return retour
end

-- tremblement de la vue avant l'impact (la caméra du jeu reste aux commandes)
local function trembler(duree: number, force: number)
	if force <= 0 then return end
	local NOM = "DecouverteTremble"
	local t0 = os.clock()
	RunService:BindToRenderStep(NOM, Enum.RenderPriority.Camera.Value + 4, function()
		local t = os.clock() - t0
		if t > duree or camera.CameraType == Enum.CameraType.Scriptable then
			RunService:UnbindFromRenderStep(NOM)
			return
		end
		local s = force * (t / duree) * 0.012
		camera.CFrame = camera.CFrame * CFrame.Angles(math.noise(t * 25, 2.2) * s, math.noise(t * 25, 5.4) * s, math.noise(t * 25, 8.8) * s * 0.5)
	end)
end

-- ===================================================================================================
-- Titre
-- ===================================================================================================
local lettres: {TextLabel} = {}
local function preparerNom(nom: string, couleur: Color3): (number, number)
	for _, l in lettres do l:Destroy() end
	table.clear(lettres)
	local vue = camera.ViewportSize
	local taille = math.clamp(math.floor(vue.Y * 0.13), 48, 150)
	local largeurs: {number} = {}
	local total = 0
	local espace = math.floor(taille * 0.06)
	local signes: {string} = {}
	for _, code in utf8.codes(nom) do table.insert(signes, utf8.char(code)) end
	for i, c in signes do
		local w = TextService:GetTextSize(c, taille, Enum.Font.LuckiestGuy, Vector2.new(2000, 2000)).X
		if c == " " then w = taille * 0.35 end
		largeurs[i] = w
		total += w + espace
	end
	total -= espace
	-- le nom tient dans 92 % de la largeur
	local reduction = math.min(1, vue.X * 0.92 / math.max(total, 1))
	taille = math.floor(taille * reduction)
	total *= reduction
	espace *= reduction
	local x = -total / 2
	for i, c in signes do
		local w = largeurs[i] * reduction
		local l = Instance.new("TextLabel")
		l.Name = "Lettre" .. i
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.LuckiestGuy
		l.Text = c
		l.TextSize = taille
		l.TextColor3 = BLANC
		l.TextTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Size = UDim2.fromOffset(w + 4, taille * 1.2)
		l.Position = UDim2.new(0.5, x + w / 2, 0.5, -taille * 0.8)
		l.ZIndex = 9
		l:SetAttribute("X", x + w / 2)
		l:SetAttribute("W", w)
		local contour = Instance.new("UIStroke")
		contour.Thickness = math.max(3, taille / 26)
		contour.Color = couleur:Lerp(NOIR, 0.82)
		contour.Transparency = 1
		contour.Parent = l
		local g = Instance.new("UIGradient")
		g.Name = "Reflet"
		g.Parent = l
		l.Parent = ligneNom
		lettres[i] = l
		x += w + espace
	end
	return total, taille
end

-- dégradé de la lettre : couleur de la couche, avec une bande blanche (le reflet) à la position voulue
local function degrade(couleur: Color3, centre: number): ColorSequence
	local clair = couleur:Lerp(BLANC, 0.45)
	local c = math.clamp(centre, 0.001, 0.999)
	local a, b = math.max(0, c - 0.18), math.min(1, c + 0.18)
	local pts = {ColorSequenceKeypoint.new(0, clair)}
	if a > 0.001 then table.insert(pts, ColorSequenceKeypoint.new(a, clair)) end
	table.insert(pts, ColorSequenceKeypoint.new(c, BLANC))
	if b < 0.999 then table.insert(pts, ColorSequenceKeypoint.new(b, couleur)) end
	table.insert(pts, ColorSequenceKeypoint.new(1, couleur))
	return ColorSequence.new(pts)
end

local function animerTitre(couche: number, def: any, a: any, pieces: number, actif: () -> boolean)
	local couleur: Color3 = a.couleur
	local nom = Langue.t(string.upper(def.nom))
	local largeur, taille = preparerNom(nom, couleur)
	local modele = Langue.t("COUCHE {1}")
	surTitre.Text = (string.gsub(modele, "{1}", AurasCouches.ROMAINS[couche] or tostring(couche)))
	phrase.Text = Langue.t(a.phrase)
	phrase.MaxVisibleGraphemes = 0
	gain.Text = ""
	traitAnneau.Color = couleur
	for _, f in filets do f.BackgroundColor3 = couleur end
	for _, l in liseres do l.BackgroundColor3 = couleur end

	-- halo qui s'ouvre puis respire lentement, trait de lumière qui traverse l'écran
	halo.ImageColor3 = couleur
	halo:SetAttribute("Sortie", nil)
	halo.Size = UDim2.fromScale(0.3, 0.3)
	halo.ImageTransparency = 1
	tween(halo, 1.4, {Size = UDim2.fromScale(1.5, 1.5), ImageTransparency = 0.15}, Enum.EasingStyle.Quart)
	trait.BackgroundColor3 = couleur:Lerp(BLANC, 0.6)
	trait.Size = UDim2.new(0, 0, 0, 3)
	trait.BackgroundTransparency = 0
	tween(trait, 0.7, {Size = UDim2.new(1.1, 0, 0, 3)}, Enum.EasingStyle.Quart)
	task.delay(0.7, function()
		if actif() then tween(trait, 1.2, {BackgroundTransparency = 1, Size = UDim2.new(1.1, 0, 0, 1)}) end
	end)
	local respire = os.clock()
	task.spawn(function()
		task.wait(1.4)
		while actif() and gui.Enabled and not halo:GetAttribute("Sortie") do
			local k = math.sin((os.clock() - respire) * 1.6)
			halo.Size = UDim2.fromScale(1.5 + k * 0.08, 1.5 + k * 0.08)
			RunService.RenderStepped:Wait()
		end
	end)

	-- emblème
	anneau.Size = UDim2.fromOffset(20, 20)
	traitAnneau.Transparency = 0
	tween(anneau, 0.9, {Size = UDim2.fromOffset(taille * 2.6, taille * 2.6)}, Enum.EasingStyle.Quart)
	tween(traitAnneau, 0.9, {Transparency = 1, Thickness = 1})
	surTitre.TextTransparency = 1
	contourSur.Transparency = 1
	tween(surTitre, 0.4, {TextTransparency = 0})
	tween(contourSur, 0.4, {Transparency = 0.2})
	for i, f in filets do
		f.Size = UDim2.new(0, 0, 0, 3)
		tween(f, 0.6, {Size = UDim2.new(0.16, 0, 0, 3)}, Enum.EasingStyle.Quart)
	end

	-- lettres qui tombent une à une (avec un petit rebond et une rotation qui se redresse)
	for i, l in lettres do
		task.delay(0.05 + (i - 1) * 0.035, function()
			if not actif() or not l.Parent then return end
			local x = l:GetAttribute("X") :: number
			l.Rotation = (if i % 2 == 0 then 1 else -1) * 18
			local depart = -taille * 1.1
			local t0 = os.clock()
			local contour = l:FindFirstChildOfClass("UIStroke") :: UIStroke
			while actif() and l.Parent do
				local k = math.clamp((os.clock() - t0) / 0.35, 0, 1)
				local e = easeOutBack(k)
				l.Position = UDim2.new(0.5, x, 0.5, depart * (1 - e))
				l.Rotation = (if i % 2 == 0 then 1 else -1) * 18 * (1 - e)
				l.TextTransparency = 1 - math.min(1, k * 2.5)
				contour.Transparency = 1 - math.min(1, k * 2.5) * 0.95
				if k >= 1 then break end
				RunService.RenderStepped:Wait()
			end
		end)
	end

	-- reflet qui traverse le nom de gauche à droite
	task.spawn(function()
		local debutReflet = os.clock()
		while actif() and gui.Enabled do
			local t = os.clock() - debutReflet
			local passage = ((t - 0.9) % 3.2) / 0.8 -- un passage, puis une pause
			local s = -0.2 + passage * 1.4 -- position du reflet sur le nom (0 = gauche, 1 = droite)
			for _, l in lettres do
				local g = l:FindFirstChild("Reflet") :: UIGradient?
				if g then
					local x = (l:GetAttribute("X") :: number + largeur / 2) / math.max(largeur, 1)
					local w = (l:GetAttribute("W") :: number) / math.max(largeur, 1)
					local local_ = (s - x) / math.max(w, 0.01) + 0.5
					g.Color = degrade(couleur, if t < 0.9 or passage > 1 then -1 else local_)
				end
			end
			RunService.RenderStepped:Wait()
		end
	end)

	-- la phrase tapée à la machine
	task.delay(0.05 + #lettres * 0.035 + 0.15, function()
		if not actif() then return end
		local n = utf8.len(phrase.Text) or #phrase.Text
		local t0 = os.clock()
		while actif() do
			local k = math.clamp((os.clock() - t0) / 0.6, 0, 1)
			phrase.MaxVisibleGraphemes = math.floor(n * k)
			if k >= 1 then break end
			RunService.RenderStepped:Wait()
		end
		phrase.MaxVisibleGraphemes = -1
	end)

	-- compteur de pièces qui défile
	if pieces > 0 then
		task.delay(0.05 + #lettres * 0.035 + 0.5, function()
			if not actif() then return end
			local t0 = os.clock()
			while actif() do
				local k = math.clamp((os.clock() - t0) / 0.7, 0, 1)
				local v = pieces * (1 - (1 - k) ^ 3)
				gain.Text = "+" .. milliers(v) .. " " .. Langue.t("pièces")
				if k >= 1 then break end
				RunService.RenderStepped:Wait()
			end
			echelleGain.Scale = 1.35
			tween(echelleGain, 0.45, {Scale = 1}, Enum.EasingStyle.Back)
			UI.jouer("succes")
		end)
	end
end

local function sortieTitre()
	for i, l in lettres do
		task.delay((i - 1) * 0.03, function()
			if not l.Parent then return end
			tween(l, 0.45, {TextTransparency = 1, Position = l.Position + UDim2.fromOffset(0, -l.TextSize * 0.6), Rotation = (if i % 2 == 0 then 8 else -8)},
				Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local c = l:FindFirstChildOfClass("UIStroke")
			if c then tween(c, 0.4, {Transparency = 1}) end
		end)
	end
	halo:SetAttribute("Sortie", true)
	tween(halo, 0.9, {ImageTransparency = 1, Size = UDim2.fromScale(2, 2)})
	tween(surTitre, 0.4, {TextTransparency = 1})
	tween(contourSur, 0.4, {Transparency = 1})
	for _, f in filets do tween(f, 0.4, {Size = UDim2.new(0, 0, 0, 3)}) end
	tween(phrase, 0.4, {TextTransparency = 1})
	tween(contourPhrase, 0.4, {Transparency = 1})
	tween(gain, 0.4, {TextTransparency = 1})
	tween(contourGain, 0.4, {Transparency = 1})
	tween(voile, 0.6, {BackgroundTransparency = 1})
end

-- ===================================================================================================
-- Séquence
-- ===================================================================================================
local jeton = 0
local nettoyages: {() -> ()} = {}
local function toutNettoyer()
	for _, f in nettoyages do pcall(f) end
	table.clear(nettoyages)
end

local function jouer(couche: number, pieces: number)
	local def = CouchesMine.LISTE[couche]
	local a = AurasCouches.LISTE[couche]
	if not def or not a then return end
	toutNettoyer()
	jeton += 1
	local moi = jeton
	local function actif(): boolean return moi == jeton end
	local couleur: Color3 = a.couleur
	local secousse = Reglages.facteurSecousse()
	local r = racine()
	local origine = if r then r.Position else camera.CFrame.Position

	-- remise à zéro de l'interface
	phrase.TextTransparency, contourPhrase.Transparency = 0, 0.3
	gain.TextTransparency, contourGain.Transparency = 0, 0
	voile.BackgroundTransparency = 1
	gui.Enabled = true
	joueur:SetAttribute("Cinematique", true) -- LampeFrontale cache sa vignette pendant le plan
	table.insert(nettoyages, function() joueur:SetAttribute("Cinematique", nil) end)

	-- effets d'écran : couleurs, flou
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DecouverteCouleurs"
	cc.Parent = Lighting
	local flou = Instance.new("BlurEffect")
	flou.Name = "DecouverteFlou"
	flou.Size = 0
	flou.Parent = Lighting
	table.insert(nettoyages, function() cc:Destroy() flou:Destroy() end)
	tween(cc, 0.45, {Contrast = 0.12, Saturation = 0.25, TintColor = BLANC:Lerp(couleur, 0.1)})

	-- 1. le temps se fige
	joueur:SetAttribute("Fige", "Couche")
	task.delay(T_RETOUR, function()
		if joueur:GetAttribute("Fige") == "Couche" then joueur:SetAttribute("Fige", nil) end
	end)
	son(SON_GRONDEMENT, 1, 1.05 - a.grave * 0.45)
	local fov = camera.FieldOfView
	tween(camera, 0.45, {FieldOfView = fov - 10}, Enum.EasingStyle.Quart)
	table.insert(nettoyages, function() camera.FieldOfView = fov end)
	bandeHaut.Position, bandeBas.Position = UDim2.fromScale(0, 0), UDim2.fromScale(0, 1)
	tween(bandeHaut, 0.45, {Position = UDim2.fromScale(0, 0.13)}, Enum.EasingStyle.Quart)
	tween(bandeBas, 0.45, {Position = UDim2.fromScale(0, 0.87)}, Enum.EasingStyle.Quart)
	for _, l in liseres do
		l.Size = UDim2.new(0, 0, 0, 2)
		tween(l, 0.8, {Size = UDim2.new(0.9, 0, 0, 2)}, Enum.EasingStyle.Quart)
	end
	trembler(T_IMPACT, secousse)
	task.delay(T_IMPACT * 0.5, function() if actif() then poussiere(origine, couleur) end end)
	poussiere(origine, couleur)

	-- 2. IMPACT
	task.delay(T_IMPACT, function()
		if not actif() then return end
		son(SON_IMPACT, 1, 0.85 - a.grave * 0.3)
		flash.BackgroundColor3 = couleur:Lerp(BLANC, 0.6)
		flash.BackgroundTransparency = 0.45
		tween(flash, 0.8, {BackgroundTransparency = 1})
		flou.Size = 20
		tween(flou, 0.6, {Size = 0})
		tween(camera, 0.6, {FieldOfView = fov + 6}, Enum.EasingStyle.Quart)
		local p = racine()
		local pos = if p then p.Position else origine
		onde(pos, couleur)
		table.insert(nettoyages, vague(pos, couleur))
		aura(couche, couleur)
	end)

	-- 3. la caméra sort du joueur
	task.delay(T_CAMERA, function()
		if not actif() then return end
		table.insert(nettoyages, cameraCinema(T_RETOUR - T_CAMERA, couleur, secousse))
	end)

	-- 4. le titre
	task.delay(T_TITRE, function()
		if not actif() then return end
		tween(voile, 0.6, {BackgroundTransparency = 0})
		son(SON_ACCORD, 0.5, 1.1 - a.grave * 0.35)
		animerTitre(couche, def, a, pieces, actif)
	end)

	-- 5. la main revient au joueur : bandes, couleurs et angle de vue normaux, le titre reste encore un peu
	task.delay(T_RETOUR - 0.45, function()
		if not actif() then return end
		tween(cc, 0.6, {Contrast = 0, Saturation = 0, TintColor = BLANC})
		tween(camera, 0.45, {FieldOfView = fov})
		tween(bandeHaut, 0.45, {Position = UDim2.fromScale(0, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(bandeBas, 0.45, {Position = UDim2.fromScale(0, 1)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(voile, 0.45, {BackgroundTransparency = 1})
	end)
	task.delay(T_RETOUR, function()
		if actif() then joueur:SetAttribute("Cinematique", nil) end
	end)

	-- 6. le titre s'efface
	task.delay(T_FIN, function()
		if not actif() then return end
		sortieTitre()
		task.delay(1.2, function()
			if not actif() then return end
			gui.Enabled = false
			toutNettoyer()
		end)
	end)
end

-- filet : mort ou départ pendant la cinématique → tout est remis
joueur.CharacterRemoving:Connect(function()
	jeton += 1
	gui.Enabled = false
	toutNettoyer()
end)

local remote = ReplicatedStorage:WaitForChild("DecouverteCouche") :: RemoteEvent
remote.OnClientEvent:Connect(function(couche: any, pieces: any)
	if type(couche) ~= "number" then return end
	local ok, err = pcall(jouer, couche, if type(pieces) == "number" then pieces else 0)
	if not ok then
		warn("[DecouverteCouche]", err)
		gui.Enabled = false
		toutNettoyer()
	end
end)
