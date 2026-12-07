-- Pioches · SCRIPT CLIENT
-- Où : StarterPlayer > StarterPlayerScripts > LocalScript
-- Ce que seul ton écran voit quand une pioche frappe : secousse de caméra et petit flash.
-- (L'aura de chaque pioche est celle réglée dans l'Atelier 3D : AuraPioche côté serveur.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local fxEvent = ReplicatedStorage:WaitForChild("PiocheFX")
-- Effets prédits par le mineur lui-même (FrappeLocale : joués au moment où sa pioche touche, sans attendre le serveur).
-- Mêmes messages que PiocheFX, plus « recul » (à-coup de caméra de l'impact).
local fxLocal = Instance.new("BindableEvent")
fxLocal.Name = "FXLocal"
fxLocal.Parent = script

local BLANC = Color3.new(1, 1, 1)

-- ================= Secousse et flash =================

local secousse = 0
local recul = 0 -- à-coup de l'impact (radians) : la vue plonge un instant puis revient, comme si la pioche résistait

local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "PiocheFlash"
flash.Parent = Lighting

local function eclair(force: number, couleur: Color3)
	flash.TintColor = BLANC:Lerp(couleur, math.clamp(force * 0.25, 0, 0.6))
	flash.Brightness = 0.05 * force
	flash.Contrast = 0.06 * force
	TweenService:Create(flash, TweenInfo.new(0.3 + 0.1 * force), {
		TintColor = BLANC,
		Brightness = 0,
		Contrast = 0,
	}):Play()
end

-- ================= Effets du minage (fabriqués ici, plus côté serveur) =================
-- Le serveur (PiocheBraise.server) n'envoie qu'un petit message aux joueurs proches ; chaque client crée ses propres
-- éclats, ondes, particules, sons et surbrillance : rien n'est répliqué ni simulé par le serveur.
local Debris = game:GetService("Debris")
local POUSSIERE = Color3.fromRGB(120, 108, 96)
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local MAX_ECLATS_ACTIFS = 40 -- au-delà, on n'ajoute plus de morceaux (minage très rapide à plusieurs)

local dossierFX = Instance.new("Folder")
dossierFX.Name = "EffetsPioche"
dossierFX.Parent = workspace
local eclatsActifs = 0

local function effetPart(props: {[string]: any}): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for cle, valeur in props do
		(p :: any)[cle] = valeur
	end
	p.Parent = dossierFX
	return p
end

local function ancre(position: Vector3, duree: number): Part
	local p = effetPart({Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), Position = position})
	Debris:AddItem(p, duree)
	return p
end

local function emettre(parent: Instance, props: {[string]: any}, n: number)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.Rate = 0
	for cle, valeur in props do
		(e :: any)[cle] = valeur
	end
	e.Parent = parent
	e:Emit(n)
end

local function etincelles(att: Attachment, couleur: Color3, n: number, vitesse: NumberRange?)
	emettre(att, {Texture = TEX_ETINCELLE, Color = ColorSequence.new(BLANC, couleur), Size = NumberSequence.new(0.16, 0),
		Lifetime = NumberRange.new(0.4, 0.9), Speed = vitesse or NumberRange.new(8, 18), SpreadAngle = Vector2.new(75, 75),
		Acceleration = Vector3.new(0, -25, 0)}, n)
end

local function poussiere(att: Attachment, n: number)
	emettre(att, {Texture = TEX_FUMEE, LightEmission = 0, Color = ColorSequence.new(POUSSIERE), Size = NumberSequence.new(0.6, 2.2),
		Transparency = NumberSequence.new(0.45, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(80, 80), Acceleration = Vector3.new(0, 1, 0), RotSpeed = NumberRange.new(-40, 40)}, n)
end

local function son(position: Vector3, id: string, volume: number, vitesse: number?)
	local a = ancre(position, 4)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = vitesse or 1
	s.RollOffMaxDistance = 90
	s.Parent = a
	s:Play()
end

local function proximite(position: Vector3, portee: number): number
	local camera = workspace.CurrentCamera
	return math.clamp(1 - (position - camera.CFrame.Position).Magnitude / portee, 0, 1)
end

local function impact(position: Vector3, force: number, couleur: Color3)
	local proche = proximite(position, 80)
	if proche > 0 then
		secousse = math.max(secousse, force * proche)
		-- (flash d'écran retiré : retour d'un joueur, trop fort ; la fonction eclair reste disponible)
	end
	if proximite(position, 140) <= 0 then return end
	-- onde de choc
	local rayon, duree = 2.5 + 1.5 * force, 0.3 + 0.1 * force
	local o = effetPart({Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), Color = couleur, Transparency = 0.2,
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))})
	TweenService:Create(o, TweenInfo.new(duree, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = Vector3.new(0.12, rayon * 2, rayon * 2),
		Transparency = 1}):Play()
	Debris:AddItem(o, duree + 0.1)
	-- étincelles, poussière, lueur
	local a = ancre(position, 2)
	local att = Instance.new("Attachment")
	att.Parent = a
	etincelles(att, couleur, math.floor(18 * force))
	poussiere(att, math.floor(4 * force))
	-- (lueur PointLight au point d'impact retirée : retour d'un joueur, lumière trop forte à chaque coup)
end

-- Gravats (07/12) : quand un bloc entier cède, 2 ou 3 vrais morceaux de sa roche roulent au sol, restent quelques
-- secondes puis s'enfoncent. Seulement chez ce client (rien n'est répliqué) ; au-delà de MAX_GRAVATS, le plus ancien part.
local MAX_GRAVATS = 30
local DUREE_GRAVAT = 5 -- s au sol avant de s'enfoncer
local gravatsActifs: {BasePart} = {}
local PHYSIQUE_GRAVAT = PhysicalProperties.new(0.8, 0.9, 0.15) -- léger : le joueur les pousse sans buter dessus

local function enfoncer(g: BasePart)
	if not g.Parent then return end
	g.CanCollide = false
	g.Anchored = true
	TweenService:Create(g, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{Size = g.Size * 0.2, CFrame = g.CFrame - Vector3.new(0, g.Size.Y * 0.4, 0), Transparency = 1}):Play()
	Debris:AddItem(g, 0.7)
end

local function gravats(position: Vector3, taille: Vector3, couleurBloc: Color3, materiau: Enum.Material)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > 60 then return end
	-- vers le mineur (la caméra), à plat : les morceaux tombent dans la galerie, pas dans la roche
	local vers = (camera.CFrame.Position - position) * Vector3.new(1, 0, 1)
	vers = if vers.Magnitude > 0.1 then vers.Unit else Vector3.zero
	local cote = math.min(math.max(taille.X, taille.Y, taille.Z), 4)
	for _ = 1, math.random(2, 3) do
		local s = cote * (0.22 + math.random() * 0.16)
		local g = Instance.new("Part")
		g.Size = Vector3.new(s, s * (0.7 + math.random() * 0.4), s * (0.8 + math.random() * 0.4))
		g.CFrame = CFrame.new(position + vers * cote * 0.3 + Vector3.new((math.random() - 0.5) * cote * 0.6, (math.random() - 0.3) * cote * 0.5,
			(math.random() - 0.5) * cote * 0.6)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		g.Color = couleurBloc
		g.Material = materiau
		g.CanQuery = false
		g.CanTouch = false
		g.CustomPhysicalProperties = PHYSIQUE_GRAVAT
		g.TopSurface = Enum.SurfaceType.Smooth
		g.BottomSurface = Enum.SurfaceType.Smooth
		g.Parent = dossierFX
		local cote2 = Vector3.new(-vers.Z, 0, vers.X)
		g.AssemblyLinearVelocity = vers * (6 + math.random() * 8) + cote2 * (math.random() - 0.5) * 10 + Vector3.new(0, 6 + math.random() * 8, 0)
		g.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12))
		table.insert(gravatsActifs, g)
		if #gravatsActifs > MAX_GRAVATS then
			enfoncer(table.remove(gravatsActifs, 1))
		end
		task.delay(DUREE_GRAVAT + math.random(), function()
			local i = table.find(gravatsActifs, g)
			if i then table.remove(gravatsActifs, i) end
			enfoncer(g)
		end)
	end
end

local function eclats(position: Vector3, taille: Vector3, couleurBloc: Color3, materiau: Enum.Material, couleur: Color3)
	local proche = proximite(position, 140)
	if proche > 0 and eclatsActifs < MAX_ECLATS_ACTIFS and typeof(taille) == "Vector3" then
		local cote = math.max(taille.X, taille.Y, taille.Z)
		for _ = 1, if proche > 0.6 then 8 else 4 do
			local t = (0.2 + math.random() * 0.3) * math.min(cote, 4)
			local e = Instance.new("Part")
			e.Size = Vector3.new(t, t, t)
			e.CFrame = CFrame.new(position + Vector3.new((math.random() - 0.5) * taille.X, (math.random() - 0.5) * taille.Y,
				(math.random() - 0.5) * taille.Z)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			e.Color = if typeof(couleurBloc) == "Color3" then couleurBloc else POUSSIERE
			e.Material = if typeof(materiau) == "EnumItem" then materiau else Enum.Material.Slate
			e.CanQuery = false
			e.CanTouch = false
			e.CastShadow = false
			e.TopSurface = Enum.SurfaceType.Smooth
			e.BottomSurface = Enum.SurfaceType.Smooth
			e.Parent = dossierFX
			e.AssemblyLinearVelocity = Vector3.new(math.random(-16, 16), math.random(16, 30), math.random(-16, 16))
			e.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10))
			eclatsActifs += 1
			task.delay(1.2, function()
				if e.Parent then
					TweenService:Create(e, TweenInfo.new(0.5), {Transparency = 1, Size = e.Size * 0.3}):Play()
				end
			end)
			task.delay(1.8, function()
				eclatsActifs -= 1
				e:Destroy()
			end)
		end
	end
	-- bloc entier (pas l'éclat d'une fissure) : de vrais gravats restent au sol
	if typeof(taille) == "Vector3" and math.max(taille.X, taille.Y, taille.Z) >= 1.5 and typeof(couleurBloc) == "Color3"
		and typeof(materiau) == "EnumItem" then
		gravats(position, taille, couleurBloc, materiau)
	end
	impact(position, 1.5, couleur)
end

-- surbrillance du minerai qui se fissure : une seule par client, déplacée de bloc en bloc
local fissure = Instance.new("Highlight")
fissure.Name = "FissureMinerai"
fissure.OutlineColor = BLANC
fissure.DepthMode = Enum.HighlightDepthMode.Occluded
fissure.Enabled = false
fissure.Parent = dossierFX

-- ================= Trouvailles dans la roche (mine privée) =================
local Partage = ReplicatedStorage:WaitForChild("Partage")
local SonsMinage = require(Partage:WaitForChild("SonsMinage"))
local MineraisModeles = require(Partage:WaitForChild("MineraisModeles"))
local OR = Color3.fromRGB(255, 205, 70)

local function texteFlottant(position: Vector3, texte: string, couleur: Color3, grand: boolean)
	local a = ancre(position, 1.6)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(if grand then 220 else 140, if grand then 46 else 32)
	gui.StudsOffset = Vector3.new(0, 0.8, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = texte
	t.TextColor3 = couleur
	t.TextStrokeTransparency = 0.2
	t.Parent = gui
	gui.Parent = a
	TweenService:Create(gui, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {StudsOffset = Vector3.new(0, 3.2, 0)}):Play()
	TweenService:Create(t, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.9),
		{TextTransparency = 1, TextStrokeTransparency = 1}):Play()
end

local function jouer(position: Vector3, recette: {{any}})
	for _, couche in recette do
		task.delay(tonumber(couche[4]) or 0, son, position, couche[1], couche[2], couche[3])
	end
end

local function trouvaille(position: Vector3, genre: any, valeur: any)
	local att = Instance.new("Attachment")
	att.Parent = ancre(position, 2)
	if genre == "eclat" and type(valeur) == "string" then
		local visuel = MineraisModeles.VISUEL[valeur]
		local couleur = if visuel then visuel.couleur:Lerp(BLANC, 0.25) else BLANC
		etincelles(att, couleur, 18, NumberRange.new(6, 12))
		jouer(position, SonsMinage.recette(SonsMinage.ECLAT_FILON))
		texteFlottant(position, "+1 " .. valeur, couleur, false)
	elseif genre == "pepite" or genre == "geode" then
		local geode = genre == "geode"
		etincelles(att, OR, if geode then 60 else 16, if geode then NumberRange.new(10, 24) else NumberRange.new(6, 12))
		jouer(position, SonsMinage.recette(if geode then SonsMinage.GEODE else SonsMinage.PEPITE))
		if geode then
			eclair(1.2, OR)
			secousse = math.max(secousse, 0.8)
		end
		texteFlottant(position, (if geode then "Géode ! +" else "+") .. tostring(valeur) .. " pièces", OR, geode)
	end
end

-- ================= Butin : le minerai cassé vole jusqu'au mineur (phase 4) =================
-- Le nœud éclate (flash de la couleur de rareté, secousse selon la rareté), puis un morceau par minerai gagné jaillit,
-- retombe un instant et file vers le joueur ; il arrive avec le « bloop » du sac (ComboMinage.client, 0,9 s).
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local Players = game:GetService("Players")

local function voler(depart: Vector3, visuel: any, couleur: Color3, rang: number)
	local perso = Players.LocalPlayer.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not (racine and racine:IsA("BasePart")) then return end
	local taille = 0.55 + 0.05 * rang
	local morceau = effetPart({Size = Vector3.new(taille, taille * 0.8, taille), Color = visuel.couleur,
		Material = visuel.materiau or Enum.Material.Slate, Reflectance = visuel.reflet or 0, Position = depart})
	local att = Instance.new("Attachment")
	att.Parent = morceau
	emettre(att, {Texture = TEX_ETINCELLE, Color = ColorSequence.new(BLANC, couleur), Size = NumberSequence.new(0.22, 0),
		Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180)}, 0)
	local traine = att:FindFirstChildOfClass("ParticleEmitter")
	if traine then traine.Rate = 30 + 10 * rang end
	if rang >= 4 then
		local lumiere = Instance.new("PointLight")
		lumiere.Color = couleur
		lumiere.Range = 6 + rang
		lumiere.Brightness = 2
		lumiere.Parent = morceau
	end
	local r = Random.new()
	local vitesse = Vector3.new(r:NextNumber(-5, 5), r:NextNumber(12, 16), r:NextNumber(-5, 5))
	local pos, t = depart, 0
	local lien: RBXScriptConnection
	lien = RunService.Heartbeat:Connect(function(dt)
		t += dt
		local cible = racine.Position + Vector3.new(0, 0.8, 0)
		local ecart = cible - pos
		if not racine.Parent or ecart.Magnitude < 1.3 or t > 1.4 then
			lien:Disconnect()
			if racine.Parent then
				local a = Instance.new("Attachment")
				a.Parent = ancre(cible, 1)
				etincelles(a, couleur, 8 + 2 * rang, NumberRange.new(3, 7))
			end
			morceau:Destroy()
			return
		end
		if t < 0.28 then
			vitesse += Vector3.new(0, -38, 0) * dt -- jaillit puis hésite en l'air
		else
			local v = 22 + 110 * (t - 0.28)
			vitesse = vitesse:Lerp(ecart.Unit * v, math.clamp(dt * 9, 0, 1))
		end
		pos += vitesse * dt
		morceau.CFrame = CFrame.new(pos) * CFrame.Angles(t * 9, t * 6, t * 4)
	end)
end

local function butin(position: Vector3, id: any, n: any)
	local visuel = type(id) == "string" and MineraisModeles.VISUEL[id]
	if not visuel then return end
	local _, rang, couleurRarete = PrixMinerais.rarete(id)
	eclair(0.6 + 0.2 * rang, couleurRarete)
	secousse = math.max(secousse, 0.25 + 0.12 * rang)
	recul = math.max(recul, 0.014 * (1.1 + 0.08 * rang))
	local att = Instance.new("Attachment")
	att.Parent = ancre(position, 2)
	etincelles(att, couleurRarete, 16 + 6 * rang, NumberRange.new(8, 18 + 2 * rang))
	for k = 1, math.clamp(math.floor(tonumber(n) or 1), 1, 4) do
		task.delay((k - 1) * 0.08, voler, position, visuel, couleurRarete, rang)
	end
end

local function traiter(genre: string, position: any, a: any, b: any, c: any, d: any)
	if genre == "recul" then
		recul = math.max(recul, 0.014 * math.clamp(tonumber(position) or 1, 0, 2))
		return
	end
	if typeof(position) ~= "Vector3" then return end
	if genre == "impact" then
		impact(position, tonumber(a) or 1, if typeof(b) == "Color3" then b else Color3.fromRGB(255, 220, 160))
	elseif genre == "eclats" then
		eclats(position, a, b, c, if typeof(d) == "Color3" then d else BLANC)
	elseif genre == "vide" then
		if proximite(position, 100) <= 0 then return end
		local att = Instance.new("Attachment")
		att.Parent = ancre(position, 1.5)
		etincelles(att, if typeof(b) == "Color3" then b else BLANC, 10, NumberRange.new(3, 7))
	elseif genre == "son" and type(a) == "string" then
		son(position, a, tonumber(b) or 0.6, tonumber(c))
	elseif genre == "melange" and type(a) == "table" then
		for _, couche in a do
			task.delay(tonumber(couche[4]) or 0, son, position, couche[1], couche[2], couche[3])
		end
	elseif genre == "trouvaille" then
		trouvaille(position, a, b)
	elseif genre == "butin" then
		butin(position, a, b)
	elseif genre == "fissure" then
		local usure = tonumber(a) or 1
		if typeof(c) == "Instance" and c:IsA("BasePart") and c.Parent and usure < 1 then
			fissure.Adornee = c
			fissure.FillColor = if typeof(b) == "Color3" then b else BLANC
			fissure.FillTransparency = 1 - 0.12 * usure -- voile très léger (avant 0,5 : trop lumineux) ; le contour montre l'usure
			fissure.OutlineTransparency = 1 - 0.8 * usure
			fissure.Enabled = true
		else
			fissure.Enabled = false
			fissure.Adornee = nil
		end
	end
end
fxEvent.OnClientEvent:Connect(traiter)
fxLocal.Event:Connect(traiter)

RunService:BindToRenderStep("PiocheSecousse", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	if recul > 0.0005 then
		camera.CFrame = camera.CFrame * CFrame.Angles(-recul, 0, 0)
		recul *= math.exp(-dt * 16)
	else
		recul = 0
	end
	if secousse < 0.01 then
		secousse = 0
		return
	end
	local t = os.clock() * 30
	local rx = math.noise(t, 0.31) * secousse * 0.04
	local ry = math.noise(0.73, t) * secousse * 0.04
	local rz = math.noise(t, t * 0.5) * secousse * 0.02
	camera.CFrame = camera.CFrame * CFrame.Angles(rx, ry, rz)
	secousse *= math.exp(-dt * 6)
end)
