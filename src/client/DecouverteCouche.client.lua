--!strict
-- Découverte d'une couche · SCRIPT CLIENT (14/12).
-- La PREMIÈRE fois que le joueur atteint une couche (RemoteEvent « DecouverteCouche », RemonterMine.server), un vrai
-- moment fort d'environ 4 s, à la place de l'annonce « Nouvelle couche ! » de CoucheMine.client :
--   1. le minage se fige une demi-seconde (attribut local « Fige ») ; la caméra se resserre, bandes noires de cinéma,
--      grondement de plus en plus grave en descendant ;
--   2. onde de choc à la couleur de la couche : une sphère d'énergie et une lumière partent du joueur et balaient la
--      roche autour de lui ;
--   3. titre : « COUCHE IV » en chiffres romains, le nom en très grand, une phrase d'histoire, la récompense ;
--   4. aura de particules autour du personnage pendant 10 s (Partage › AurasCouches).
-- Tout est local et disparaît ensuite. L'aura qui reste (couche la plus profonde) : AuraProfondeur.client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local CouchesMine = require(Partage:WaitForChild("CouchesMine"))
local AurasCouches = require(Partage:WaitForChild("AurasCouches"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local creer, texte = UI.creer, UI.texte

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

local DUREE_TITRE = 4.2
local DUREE_AURA = 10
local SON_GRONDEMENT = "rbxassetid://9118598279"
local SON_IMPACT = "rbxassetid://9118622391"
local SON_ACCORD = "rbxassetid://9125635430" -- « Magical Exit Sparkling Pass Bys » (déjà le son de découverte)

local function info(t: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): TweenInfo
	return TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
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

-- ================= Interface =================
local gui = creer("ScreenGui", {Name = "DecouverteCouche", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, -- au-dessus des cartes d'objectif et du HUD
	Enabled = false, Parent = joueur:WaitForChild("PlayerGui")})
local flash = creer("Frame", {Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui})
local bandeHaut = creer("Frame", {Name = "BandeHaut", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0),
	Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui})
local bandeBas = creer("Frame", {Name = "BandeBas", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, 1),
	Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui})

local bloc = creer("Frame", {Name = "Titre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(0.8, 0.4), BackgroundTransparency = 1, Parent = gui})
creer("UISizeConstraint", {MaxSize = Vector2.new(980, 420), Parent = bloc})
local echelle = creer("UIScale", {Scale = 1, Parent = bloc})
local groupe = creer("CanvasGroup", {Name = "Groupe", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = bloc})

local surTitre = texte({Name = "SurTitre", Text = "COUCHE IV", Font = Enum.Font.Fantasy, TextColor3 = Color3.fromRGB(240, 226, 196),
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.6, 0.14), Parent = groupe}, 36)
creer("UIStroke", {Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.3, Parent = surTitre})
-- filets dorés de part et d'autre du sur-titre
local filets = {}
for i, x in {0.12, 0.88} do
	filets[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.07), Size = UDim2.new(0.2, 0, 0, 3),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = groupe}, {creer("UIGradient", {Transparency =
		NumberSequence.new(if i == 1 then 1 else 0, if i == 1 then 0 else 1)})})
end
local nom = texte({Name = "Nom", Text = "BASALTE", Font = Enum.Font.LuckiestGuy, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.15), Size = UDim2.fromScale(1, 0.46), Parent = groupe}, 150)
local contourNom = creer("UIStroke", {Thickness = 5, Color = Color3.new(0, 0, 0), Transparency = 0.1, Parent = nom})
local degradeNom = creer("UIGradient", {Rotation = 90, Parent = nom})
local phrase = texte({Name = "Phrase", Text = "", Font = Enum.Font.Fantasy, TextColor3 = Color3.fromRGB(236, 226, 210),
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromScale(0.9, 0.12), Parent = groupe}, 30)
creer("UIStroke", {Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.25, Parent = phrase})
local gain = texte({Name = "Gain", Text = "", Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(255, 214, 90),
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.5, 0.14), Parent = groupe}, 34)
creer("UIStroke", {Thickness = 2.5, Color = Color3.fromRGB(60, 30, 0), Parent = gain})
local decouverte = texte({Name = "Decouverte", Text = "DÉCOUVERTE !", Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1),
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, -0.02), Size = UDim2.fromScale(0.4, 0.12), Parent = groupe}, 28)
creer("UIStroke", {Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.2, Parent = decouverte})

-- ================= Monde : onde de choc et aura =================
local function onde(position: Vector3, couleur: Color3)
	local sphere = Instance.new("Part")
	sphere.Name = "OndeDecouverte"
	sphere.Shape = Enum.PartType.Ball
	sphere.Anchored, sphere.CanCollide, sphere.CanQuery, sphere.CanTouch, sphere.CastShadow = true, false, false, false, false
	sphere.Material = Enum.Material.ForceField
	sphere.Color = couleur
	sphere.Transparency = 0.05
	sphere.Size = Vector3.new(2, 2, 2)
	sphere.CFrame = CFrame.new(position)
	sphere.Parent = workspace
	TweenService:Create(sphere, info(1.7, Enum.EasingStyle.Quart), {Size = Vector3.new(110, 110, 110), Transparency = 1}):Play()
	-- la lumière qui balaie la roche autour du joueur
	local porteur = Instance.new("Part")
	porteur.Name = "LumiereDecouverte"
	porteur.Anchored, porteur.CanCollide, porteur.CanQuery, porteur.CanTouch = true, false, false, false
	porteur.Transparency = 1
	porteur.Size = Vector3.new(0.2, 0.2, 0.2)
	porteur.CFrame = CFrame.new(position)
	porteur.Parent = workspace
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = couleur, 7, 4, false
	l.Parent = porteur
	TweenService:Create(l, info(0.6, Enum.EasingStyle.Quart), {Range = 60}):Play()
	task.delay(0.6, function()
		TweenService:Create(l, info(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Brightness = 0}):Play()
	end)
	Debris:AddItem(sphere, 2)
	Debris:AddItem(porteur, 2.6)
end

local function aura(couche: number)
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine then return end
	local volume = Instance.new("Part")
	volume.Name = "AuraDecouverte"
	volume.Size = Vector3.new(3.5, 5.5, 3.5)
	volume.Transparency = 1
	volume.CanCollide, volume.CanQuery, volume.CanTouch, volume.Massless, volume.CastShadow = false, false, false, true, false
	volume.CFrame = racine.CFrame
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0, soudure.Part1 = volume, racine
	soudure.Parent = volume
	local e = AurasCouches.emetteur(couche, 1)
	e.Parent = volume
	local a = AurasCouches.LISTE[couche]
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = a and a.couleur or Color3.new(1, 1, 1), 1.2, 10, false
	l.Parent = volume
	volume.Parent = perso
	e:Emit(40)
	-- l'aura faiblit doucement avant de s'éteindre
	task.delay(DUREE_AURA - 2.5, function()
		if e.Parent then
			TweenService:Create(l, info(2.5), {Brightness = 0}):Play()
			e.Rate = e.Rate * 0.3
		end
	end)
	task.delay(DUREE_AURA, function() e.Enabled = false end)
	Debris:AddItem(volume, DUREE_AURA + 3)
end

-- ================= Séquence =================
local jeton = 0
local function jouer(couche: number, pieces: number)
	local def = CouchesMine.LISTE[couche]
	local a = AurasCouches.LISTE[couche]
	if not def or not a then return end
	jeton += 1
	local moi = jeton
	local couleur = a.couleur

	-- 1. le temps se fige, la caméra se resserre, bandes noires, grondement
	joueur:SetAttribute("Fige", "Couche")
	task.delay(0.6, function()
		if joueur:GetAttribute("Fige") == "Couche" then joueur:SetAttribute("Fige", nil) end
	end)
	son(SON_GRONDEMENT, 0.9, 1.05 - a.grave * 0.45)
	local fov = camera.FieldOfView
	TweenService:Create(camera, info(0.45, Enum.EasingStyle.Quart), {FieldOfView = fov - 9}):Play()
	task.delay(0.55, function()
		TweenService:Create(camera, info(1.4, Enum.EasingStyle.Back), {FieldOfView = fov}):Play()
	end)
	gui.Enabled = true
	bandeHaut.Position, bandeBas.Position = UDim2.fromScale(0, 0), UDim2.fromScale(0, 1)
	TweenService:Create(bandeHaut, info(0.4), {Position = UDim2.fromScale(0, 0.12)}):Play()
	TweenService:Create(bandeBas, info(0.4), {Position = UDim2.fromScale(0, 0.88)}):Play()
	groupe.GroupTransparency = 1

	-- 2. onde de choc (0,35 s : le grondement a eu le temps de monter)
	task.delay(0.35, function()
		if moi ~= jeton then return end
		son(SON_IMPACT, 0.8, 0.9 - a.grave * 0.3)
		flash.BackgroundColor3 = couleur:Lerp(Color3.new(1, 1, 1), 0.5)
		flash.BackgroundTransparency = 0.45
		TweenService:Create(flash, info(0.7), {BackgroundTransparency = 1}):Play()
		local perso = joueur.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if racine then onde(racine.Position, couleur) end
		aura(couche)
	end)

	-- 3. le titre
	task.delay(0.55, function()
		if moi ~= jeton then return end
		surTitre.Text = "COUCHE " .. (AurasCouches.ROMAINS[couche] or tostring(couche))
		nom.Text = string.upper(def.nom)
		nom.TextColor3 = Color3.new(1, 1, 1)
		degradeNom.Color = ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.55), couleur)
		contourNom.Color = couleur:Lerp(Color3.new(0, 0, 0), 0.8)
		for _, f in filets do f.BackgroundColor3 = couleur end
		phrase.Text = a.phrase
		gain.Text = if pieces > 0 then "+" .. milliers(pieces) .. " pièces" else ""
		echelle.Scale = 1.35
		TweenService:Create(groupe, info(0.5), {GroupTransparency = 0}):Play()
		TweenService:Create(echelle, info(0.9, Enum.EasingStyle.Back), {Scale = 1}):Play()
		son(SON_ACCORD, 0.45, 1.1 - a.grave * 0.35)
		if pieces > 0 then UI.jouer("succes") end
	end)

	-- 4. tout repart
	task.delay(0.55 + DUREE_TITRE, function()
		if moi ~= jeton then return end
		TweenService:Create(groupe, info(0.6), {GroupTransparency = 1}):Play()
		TweenService:Create(echelle, info(0.6), {Scale = 0.92}):Play()
		TweenService:Create(bandeHaut, info(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.fromScale(0, 0)}):Play()
		TweenService:Create(bandeBas, info(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.fromScale(0, 1)}):Play()
		task.delay(0.65, function()
			if moi == jeton then gui.Enabled = false end
		end)
	end)
end

local remote = ReplicatedStorage:WaitForChild("DecouverteCouche") :: RemoteEvent
remote.OnClientEvent:Connect(function(couche: any, pieces: any)
	if type(couche) ~= "number" then return end
	jouer(couche, if type(pieces) == "number" then pieces else 0)
end)
