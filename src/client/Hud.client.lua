--!strict
-- HUD du mineur · SCRIPT CLIENT : plaque PV + stamina (haut à gauche) et course.
-- Course : maintenir Maj (Shift gauche/droite) en se déplaçant · manette : L3 (bascule) · mobile : bouton « Courir » (bascule).
-- La vitesse de marche normale est LUE sur l'Humanoid (jamais écrite en dur) : si un autre script la change,
-- elle devient la nouvelle base et la course la multiplie. La stamina vit dans le module partagé Stamina.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Stamina = require(script.Parent:WaitForChild("Stamina"))
local Gloire = require(script.Parent:WaitForChild("StyleGloire")) -- style « Gloire des mineurs » (cadres dorés, cristaux)
local creer, coin, trait, texte, T = UI.creer, UI.coin, UI.trait, UI.texte, UI.T

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")

-- ================= Réglages =================
local MULT_COURSE = 1.85
local MULT_GARDE = 0.55 -- marche pendant la parade à l'épée
local FOV_BONUS = 8
local VITESSE_REELLE = 2 -- studs/s horizontaux minimum pour compter comme « bouge vraiment »
local RETARD_DELAI = 0.45 -- la barre claire attend avant de rattraper
local SEUIL_CRITIQUE = 0.25
local ARRET_BASCULE = 0.5 -- s immobile avant d'annuler la course en mode bascule (L3 / mobile)

local FAST, BOUNCY = UI.FAST, UI.BOUNCY
local PULSE = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local CLIGNE = TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

-- PV : rouge vif « verre » · Stamina : bleu roi brillant (dégradés verticaux : clair en haut, sombre en bas)
local COUL_PV = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 128, 112)),
	ColorSequenceKeypoint.new(0.32, Color3.fromRGB(228, 34, 30)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(152, 12, 14)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(84, 4, 8))})
local COUL_STA = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(128, 146, 255)),
	ColorSequenceKeypoint.new(0.32, Color3.fromRGB(34, 52, 232)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(16, 22, 150)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(6, 8, 78))})
local GRIS_EPUISE = Color3.fromRGB(120, 116, 112)
local RETARD_PV = Color3.fromRGB(255, 214, 150) -- or pâle : « dégâts récents » derrière le rouge
local BRAISE = Color3.fromRGB(255, 138, 36) -- cœur lumineux des éclats dorés
local BRAISE_CLAIRE = Color3.fromRGB(255, 236, 170)
local ROUGE_ALERTE = Color3.fromRGB(255, 60, 50)
local BLEU_COURSE = Color3.fromRGB(130, 170, 255)
local BLANC = Color3.new(1, 1, 1)
local RELATIF_Y = Enum.SizeConstraint.RelativeYY

-- La barre de vie Roblox par défaut fait doublon
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

-- ================= Plaque (repère de la maquette previews/interface/maquette-barres-vie.png) =================
-- Tout est placé en coordonnées de dessin (L_HUD × H_HUD « pixels » de la maquette) converties en Scale :
-- la plaque garde le rapport de la maquette et grandit / rétrécit avec l'écran.
local gui = creer("ScreenGui", {Name = "HudVie", ResetOnSpawn = false, DisplayOrder = 1,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui})

local L_HUD, H_HUD = 1860, 270 -- anneau (240) sur la hauteur ; barres très longues et épaisses qui partent de son éclat droit
local function zone(x0: number, y0: number, x1: number, y1: number): (UDim2, UDim2)
	return UDim2.fromScale(x0 / L_HUD, y0 / H_HUD), UDim2.fromScale((x1 - x0) / L_HUD, (y1 - y0) / H_HUD)
end

local POS_PLAQUE = UDim2.fromOffset(10, 8)
-- plaque transparente : seuls l'anneau, les éclats et les barres se voient (comme la maquette)
local plaque = creer("Frame", {Name = "Plaque", Position = POS_PLAQUE, Size = UDim2.fromScale(0.68, 0), BackgroundTransparency = 1,
	Parent = gui}, {
	creer("UIAspectRatioConstraint", {AspectRatio = L_HUD / H_HUD, DominantAxis = Enum.DominantAxis.Width}),
	creer("UISizeConstraint", {MinSize = Vector2.new(360, 52), MaxSize = Vector2.new(2000, 300)})})

-- Dégradé de transparence « fondu » : opaque au centre, transparent aux bouts (rayons de lumière, reflets)
local function fondu(rotation: number?, centre: number?): UIGradient
	return creer("UIGradient", {Rotation = rotation or 0, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, centre or 0), NumberSequenceKeypoint.new(1, 1)})})
end
local BOUCLE_LENTE = TweenInfo.new(2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

-- Losange doré (sert aux pointes, épines et branches des éclats) ; taille relative à la HAUTEUR du parent
local function losange(parent: Instance, pos: UDim2, taille: number, z: number): Frame
	local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromScale(taille, taille), SizeConstraint = RELATIF_Y,
		Rotation = 45, BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = z, Parent = parent})
	Gloire.biseau(f, 45) -- l'or reste clair en haut à l'écran malgré la rotation
	return f
end

-- Lame dorée (pilule inclinée) dans un repère carré : du point (x, y), longueur l, épaisseur e, angle a (degrés)
local function lame(parent: Instance, x: number, y: number, l: number, e: number, a: number, z: number): Frame
	local r = math.rad(a)
	local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x + math.cos(r) * l / 2, y + math.sin(r) * l / 2),
		Size = UDim2.fromScale(l, e), Rotation = a, BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = z, Parent = parent},
		{coin(0.5), trait(Gloire.ENCRE, 1, 0.45)})
	Gloire.biseau(f, 90 - a)
	return f
end

-- ================= Éclat doré à 4 branches, cœur orange lumineux =================
type Eclat = {boite: Frame, halo: Frame, noyau: Frame, x: number, y: number}
local function eclat(parent: Instance, x: number, y: number, hauteur: number, z: number): Eclat
	local boite = creer("Frame", {Name = "Eclat", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x / L_HUD, y / H_HUD),
		Size = UDim2.fromScale(hauteur / H_HUD, hauteur / H_HUD), SizeConstraint = RELATIF_Y, BackgroundTransparency = 1, ZIndex = z, Parent = parent})
	-- lueur chaude derrière les branches
	local halo = creer("Frame", {Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = BRAISE, BackgroundTransparency = 0.6, ZIndex = z, Parent = boite}, {coin(0.5)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68),
		BackgroundColor3 = BRAISE, BackgroundTransparency = 0.85, ZIndex = z, Parent = halo}, {coin(0.5)})
	-- branches : losanges de plus en plus petits vers la pointe (haut / bas longues, gauche / droite courtes)
	for _, b in {{0, -1, 0.5}, {0, 1, 0.5}, {-1, 0, 0.3}, {1, 0, 0.3}} do
		for k = 0, 3 do
			local t = k / 3
			local d = b[3] * (0.1 + 0.72 * t)
			losange(boite, UDim2.fromScale(0.5 + b[1] * d, 0.5 + b[2] * d), 0.24 * (1 - 0.8 * t), z + 1)
		end
	end
	-- rayons diagonaux fins (lumière qui s'échappe du cœur)
	for _, a in {45, 135} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.035), Rotation = a,
			BackgroundColor3 = BRAISE_CLAIRE, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = z + 1, Parent = boite}, {coin(0.5), fondu()})
	end
	-- reflet en croix (éclat de lumière) qui respire lentement
	for _, v in {false, true} do
		local reflet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = if v then UDim2.fromScale(0.03, 1.25) else UDim2.fromScale(1.5, 0.03), BackgroundColor3 = BLANC, BackgroundTransparency = 0.35,
			BorderSizePixel = 0, ZIndex = z + 4, Parent = boite}, {coin(0.5), fondu(if v then 90 else 0)})
		TweenService:Create(reflet, BOUCLE_LENTE, {BackgroundTransparency = 0.75,
			Size = if v then UDim2.fromScale(0.02, 0.95) else UDim2.fromScale(1.1, 0.02)}):Play()
	end
	-- cœur incandescent
	local noyau = creer("Frame", {Name = "Noyau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.2, 0.2), BackgroundColor3 = BRAISE, BorderSizePixel = 0, ZIndex = z + 2, Parent = boite},
		{coin(0.5), trait(Color3.fromRGB(120, 40, 6), 1, 0.3)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.45, 0.45),
		BackgroundColor3 = BRAISE_CLAIRE, BorderSizePixel = 0, ZIndex = z + 3, Parent = noyau}, {coin(0.5)})
	return {boite = boite, halo = halo, noyau = noyau, x = x / L_HUD, y = y / H_HUD}
end

-- ================= Anneau doré fin + portrait du joueur =================
-- ombre portée (contraste sur décor clair) + aura chaude qui respire derrière l'anneau
creer("Frame", {Name = "OmbreAnneau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(148 / L_HUD, 139 / H_HUD),
	Size = UDim2.fromScale(246 / H_HUD, 246 / H_HUD), SizeConstraint = RELATIF_Y, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
	ZIndex = 3, Parent = plaque}, {coin(0.5)})
local auraAnneau = creer("Frame", {Name = "AuraAnneau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(145 / L_HUD, 135 / H_HUD),
	Size = UDim2.fromScale(262 / H_HUD, 262 / H_HUD), SizeConstraint = RELATIF_Y, BackgroundColor3 = BRAISE, BackgroundTransparency = 0.82,
	ZIndex = 3, Parent = plaque}, {coin(0.5)})
TweenService:Create(auraAnneau, BOUCLE_LENTE, {BackgroundTransparency = 0.7, Size = UDim2.fromScale(270 / H_HUD, 270 / H_HUD)}):Play()
local anneau = creer("Frame", {Name = "Anneau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(145 / L_HUD, 135 / H_HUD),
	Size = UDim2.fromScale(240 / H_HUD, 240 / H_HUD), SizeConstraint = RELATIF_Y, BackgroundColor3 = BLANC, ZIndex = 5, Parent = plaque},
	{coin(0.5), trait(Gloire.ENCRE, 1, 0.4)})
-- or poli : un reflet blanc fait le tour de l'anneau (dégradé qui tourne, une seule boucle de tween)
local refletAnneau = creer("UIGradient", {Rotation = 0, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Gloire.OR_SOMBRE),
	ColorSequenceKeypoint.new(0.25, Gloire.OR_MOYEN), ColorSequenceKeypoint.new(0.43, Gloire.OR_CLAIR),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 252, 228)), ColorSequenceKeypoint.new(0.57, Gloire.OR_CLAIR),
	ColorSequenceKeypoint.new(0.78, Gloire.OR_MOYEN), ColorSequenceKeypoint.new(1, Gloire.OR_SOMBRE)}), Parent = anneau})
TweenService:Create(refletAnneau, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 360}):Play()
-- liseré sombre entre l'or et le portrait
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.95),
	BackgroundColor3 = Gloire.ENCRE, BorderSizePixel = 0, ZIndex = 5, Parent = anneau}, {coin(0.5)})
-- Fond rond noir (Frame + UICorner). Le ViewportFrame n'est PAS mis dans un CanvasGroup (rendu non fiable : rond noir
-- en jeu) ; il est découpé en rond par des tranches horizontales (voir plus bas).
local portrait = creer("Frame", {Name = "Portrait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.935, 0.935), BackgroundColor3 = BLANC, ZIndex = 6, Parent = anneau}, {coin(0.5),
	-- fond quasi noir : le personnage éclairé ressort au maximum
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(26, 24, 30), Color3.fromRGB(4, 4, 6))})})
-- repli : vignette Roblox du joueur, cachée dès que la tête 3D est prête
local photo = creer("ImageLabel", {Name = "Photo", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
	ZIndex = 6, Parent = portrait}, {coin(0.5)})
-- Découpe ronde sans CanvasGroup : N tranches horizontales (ClipsDescendants rectangulaire, largeur = corde du cercle),
-- chacune avec son ViewportFrame aligné sur le rond entier. Le personnage est donc dessiné devant le fond noir, éclairé
-- par une ambiante BLANCHE (visible quelle que soit la direction de la lumière) + une lumière blanche de face.
local FOV_PORTRAIT = 24
local TRANCHES = 18
type Tranche = {vue: ViewportFrame, camera: Camera}
local tranches: {Tranche} = {}
for i = 1, TRANCHES do
	local y0 = (i - 1) / TRANCHES
	local ecart = math.min(math.abs(y0 + 0.5 / TRANCHES - 0.5) + 0.25 / TRANCHES, 0.5)
	local demi = math.sqrt(math.max(0.25 - ecart * ecart, 0))
	if demi < 0.03 then
		continue
	end
	local bande = creer("Frame", {Name = "Tranche", Position = UDim2.fromScale(0.5 - demi, y0), Size = UDim2.fromScale(2 * demi, 1 / TRANCHES),
		BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 7, Parent = portrait})
	local vf = creer("ViewportFrame", {Name = "Vue", Position = UDim2.fromScale(-(0.5 - demi) / (2 * demi), -y0 * TRANCHES),
		Size = UDim2.fromScale(1 / (2 * demi), TRANCHES), BackgroundTransparency = 1, ZIndex = 7, Ambient = BLANC,
		LightColor = Color3.fromRGB(200, 200, 200), LightDirection = Vector3.new(0.25, -0.45, 1), Parent = bande})
	local cam = creer("Camera", {FieldOfView = FOV_PORTRAIT, Parent = vf})
	vf.CurrentCamera = cam
	table.insert(tranches, {vue = vf, camera = cam})
end
local function teinterPortrait(couleur: Color3, info: TweenInfo?)
	for _, t in tranches do
		if info then
			TweenService:Create(t.vue, info, {ImageColor3 = couleur}):Play()
		else
			t.vue.ImageColor3 = couleur
		end
	end
end
-- ombre basse (profondeur) + reflet de verre en haut à gauche + voile rouge des coups
creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 8, Parent = portrait},
	{creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 0.7)})}), coin(0.5)})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.2), Size = UDim2.fromScale(0.5, 0.18), Rotation = -28,
	BackgroundColor3 = BLANC, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 8, Parent = portrait}, {coin(0.5)})
local voileCoup = creer("Frame", {Name = "Coup", Size = UDim2.fromScale(1, 1), BackgroundColor3 = ROUGE_ALERTE, BackgroundTransparency = 1,
	BorderSizePixel = 0, ZIndex = 9, Parent = portrait}, {coin(0.5)})
-- second filet doré à l'intérieur (double anneau, comme un sertissage)
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.935, 0.935),
	BackgroundTransparency = 1, ZIndex = 9, Parent = anneau}, {coin(0.5), trait(Gloire.OR_CLAIR, 1.5, 0.25)})
-- rubis au sommet et en bas de l'anneau
for _, yG in {0, 1} do
	local g = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yG), Size = UDim2.fromScale(0.075, 0.075),
		SizeConstraint = RELATIF_Y, Rotation = 45, BackgroundColor3 = Color3.fromRGB(225, 30, 40), BorderSizePixel = 0, ZIndex = 9, Parent = anneau},
		{trait(Gloire.OR_SOMBRE, 2), creer("UIGradient", {Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 200, 200), Color3.fromRGB(120, 20, 30))})})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.32, 0.32), Size = UDim2.fromScale(0.3, 0.3),
		BackgroundColor3 = BLANC, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 10, Parent = g}, {coin(0.5)})
end
-- comète de lumière qui fait le tour de l'anneau (le conteneur tourne : une seule boucle de tween)
local orbite = creer("Frame", {Name = "Orbite", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9, Parent = anneau})
for k = 0, 5 do
	local a = math.rad(-k * 5)
	local t = 0.055 * (1 - k * 0.13)
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.49 * math.sin(a), 0.5 - 0.49 * math.cos(a)),
		Size = UDim2.fromScale(t, t), SizeConstraint = RELATIF_Y, BackgroundColor3 = if k == 0 then BLANC else BRAISE_CLAIRE,
		BackgroundTransparency = k * 0.15, BorderSizePixel = 0, ZIndex = 9, Parent = orbite}, {coin(0.5)})
end
TweenService:Create(orbite, TweenInfo.new(4.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 360}):Play()
-- petites pointes dorées sur le cercle (losange au ras de l'or + petit losange vers l'extérieur)
for _, a in {-140, 140, -40, 40} do
	local r = math.rad(a)
	losange(anneau, UDim2.fromScale(0.5 + math.cos(r) * 0.5, 0.5 + math.sin(r) * 0.5), 0.045, 9)
	losange(anneau, UDim2.fromScale(0.5 + math.cos(r) * 0.535, 0.5 + math.sin(r) * 0.535), 0.025, 9)
end

-- ================= Lanterne (icône du bouton mobile « Courir ») =================
type Lanterne = {pivot: Frame, corps: Frame, halo: Frame}
local function lanterne(parent: Instance, z: number): Lanterne
	local pivot = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z, Parent = parent})
	local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.57), Size = UDim2.fromScale(1.05, 1.05),
		BackgroundColor3 = Color3.fromRGB(255, 176, 70), BackgroundTransparency = 0.85, ZIndex = z, Parent = pivot}, {coin(0.5)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.38, 0.3),
		BackgroundTransparency = 1, ZIndex = z, Parent = pivot}, {coin(0.5), trait(T.FerSombre, 2)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.64, 0.13),
		BackgroundColor3 = T.Fer, ZIndex = z + 1, Parent = pivot}, {coin(0.35), trait(T.FerSombre, 1.5)})
	local corps = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromScale(0.5, 0.48),
		BackgroundColor3 = Color3.fromRGB(255, 196, 90), ZIndex = z + 1, Parent = pivot}, {coin(0.25), trait(T.FerSombre, 2),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 110, 30))})})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(0.36, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, ZIndex = z + 2, Parent = corps}, {coin(0.5)}) -- flamme
	for _, x in {0.3, 0.7} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.new(0, 2, 1, 0),
			BackgroundColor3 = T.FerSombre, BorderSizePixel = 0, ZIndex = z + 3, Parent = corps})
	end
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.79), Size = UDim2.fromScale(0.7, 0.13),
		BackgroundColor3 = T.Fer, ZIndex = z + 1, Parent = pivot}, {coin(0.35), trait(T.FerSombre, 1.5)})
	return {pivot = pivot, corps = corps, halo = halo}
end

-- ================= Barres =================
type Barre = {cadre: Frame, rempli: Frame, retard: Frame, flash: Frame, valeur: TextLabel, lueur: UIStroke, degrade: UIGradient}

-- Valeur chiffrée discrète : TextScaled borné, contour sombre
local CONTOUR = Color3.fromRGB(16, 8, 4)
local function texteBarre(parent: Instance, props: {[string]: any}, tailleMax: number, tailleMin: number): TextLabel
	props.Parent = parent
	props.ZIndex = 8
	local l = texte(props, tailleMax)
	local c = l:FindFirstChildOfClass("UITextSizeConstraint")
	if c then
		c.MinTextSize = tailleMin
	end
	creer("UIStroke", {Thickness = 2, Color = CONTOUR, Transparency = 0.05, LineJoinMode = Enum.LineJoinMode.Round, Parent = l})
	return l
end

-- Barre de la maquette : cadre doré biseauté (pilule) + pointe effilée à droite, creux sombre, remplissage « verre »
-- (reflet clair en haut, sombre en bas, bouts arrondis), barre pâle « dégâts récents » derrière, flash blanc au coup.
local function creerBarre(nomBarre: string, x0: number, y0: number, x1: number, y1: number, couleurs: ColorSequence,
	couleurRetard: Color3, fondCreux: Color3, couleurLueur: Color3, tailleTexte: number, tailleMin: number): Barre
	local pos, taille = zone(x0, y0, x1, y1)
	local ratio = (y1 - y0) / (x1 - x0) -- pour des marges égales en X et en Y (en Scale)
	-- ombre portée (contraste sur décor clair)
	creer("Frame", {Name = nomBarre .. "Ombre", Position = pos + UDim2.fromOffset(2, 4), Size = taille, BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55, ZIndex = 1, Parent = plaque}, {coin(0.5)})
	-- halo extérieur (alerte / course), derrière le cadre
	local halo = creer("Frame", {Name = nomBarre .. "Lueur", Position = pos, Size = taille, BackgroundTransparency = 1, ZIndex = 1, Parent = plaque},
		{coin(0.5)})
	local lueur = trait(couleurLueur, 6, 1)
	lueur.Parent = halo
	-- cadre doré
	local cadre = creer("Frame", {Name = nomBarre, Position = pos, Size = taille, BackgroundColor3 = BLANC, ZIndex = 2, Parent = plaque},
		{coin(0.5), trait(Gloire.ENCRE, 1.5, 0.25)})
	Gloire.biseau(cadre)
	-- arête de lumière sur le haut du cadre (or poli)
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.045), Size = UDim2.fromScale(0.96, 0.08),
		BackgroundColor3 = BLANC, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3, Parent = cadre}, {coin(0.5), fondu(0, 0)})
	-- pointe effilée : repère carré (côté = hauteur du cadre) collé au bout droit, lame qui remonte vers la droite
	local pointe = creer("Frame", {Name = "Pointe", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromScale(1, 1),
		SizeConstraint = RELATIF_Y, BackgroundTransparency = 1, ZIndex = 2, Parent = cadre})
	losange(pointe, UDim2.fromScale(-0.12, 0.5), 0.7, 2)
	lame(pointe, -0.2, 0.6, 0.75, 0.3, -20, 3)
	lame(pointe, 0.42, 0.42, 0.36, 0.14, -28, 3)
	-- creux sombre (marge = 13 % de la hauteur)
	local m = 0.13
	local creux = creer("Frame", {Name = "Creux", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1 - 2 * m * ratio, 1 - 2 * m), BackgroundColor3 = fondCreux, ZIndex = 4, Parent = cadre},
		{coin(0.5), trait(Gloire.ENCRE, 1.5, 0.1),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(90, 90, 90), BLANC)})})
	-- piste des remplissages (petite marge dans le creux)
	local ratioCreux = (1 - 2 * m) * ratio / (1 - 2 * m * ratio)
	local mp = 0.08
	local piste = creer("Frame", {Name = "Piste", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1 - 2 * mp * ratioCreux, 1 - 2 * mp), BackgroundTransparency = 1, ZIndex = 4, Parent = creux})
	local retard = creer("Frame", {Name = "Retard", Size = UDim2.fromScale(1, 1), BackgroundColor3 = couleurRetard, BorderSizePixel = 0,
		ZIndex = 4, Parent = piste}, {coin(0.5)})
	local degrade = creer("UIGradient", {Rotation = 90, Color = couleurs})
	local rempli = creer("Frame", {Name = "Rempli", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BorderSizePixel = 0,
		ZIndex = 5, ClipsDescendants = true, Parent = piste}, {coin(0.5), degrade})
	-- reflet « verre » en haut (s'estompe aux bouts) + liseré clair en bas
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromScale(0.97, 0.32),
		BackgroundColor3 = BLANC, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 6, Parent = rempli}, {coin(0.5),
		creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.08, 0.2),
			NumberSequenceKeypoint.new(0.92, 0.2), NumberSequenceKeypoint.new(1, 0.85)})})})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromScale(0.9, 0.07),
		BackgroundColor3 = BLANC, BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 6, Parent = rempli}, {coin(0.5)})
	-- reflet animé : une bande de lumière balaie le verre, puis attend (une seule boucle de tween par barre)
	local balayage = creer("Frame", {Name = "Balayage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.3, 0.5),
		Size = UDim2.fromScale(2.2, 1), SizeConstraint = RELATIF_Y, BackgroundColor3 = BLANC, BackgroundTransparency = 0, BorderSizePixel = 0,
		ZIndex = 6, Parent = rempli}, {creer("UIGradient", {Rotation = 0, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 0.75), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.58, 0.75),
			NumberSequenceKeypoint.new(1, 1)})})})
	TweenService:Create(balayage, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 2.6 + x0 / 400),
		{Position = UDim2.fromScale(1.3, 0.5)}):Play()
	-- front lumineux au bout du remplissage
	creer("Frame", {Name = "Front", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromScale(0.9, 1),
		SizeConstraint = RELATIF_Y, BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 6, Parent = rempli},
		{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.45)})})})
	local flash = creer("Frame", {Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 7, Parent = rempli}, {coin(0.5)})
	-- valeur discrète à droite (hors du remplissage : reste nette et ne rétrécit pas)
	local valeur = texteBarre(creux, {Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 248, 238), TextTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.975, 0.5),
		Size = UDim2.fromScale(0.45, 0.8)}, tailleTexte, tailleMin)
	return {cadre = cadre, rempli = rempli, retard = retard, flash = flash, valeur = valeur, lueur = lueur, degrade = degrade}
end

-- longue barre de PV partant de l'éclat droit, stamina dessous (≈ 2/3 de la longueur)
local barrePV = creerBarre("PV", 270, 62, 1690, 152, COUL_PV, RETARD_PV, Color3.fromRGB(46, 8, 8), ROUGE_ALERTE, 36, 12)
local barreSta = creerBarre("Stamina", 258, 170, 1255, 240, COUL_STA, Color3.fromRGB(30, 40, 70), Color3.fromRGB(8, 10, 44), BLEU_COURSE, 30, 11)
barreSta.retard.Visible = false
-- épine dorée sous le départ de la stamina (comme la maquette)
losange(barreSta.cadre, UDim2.fromScale(0.012, 0.92), 0.36, 3)
losange(barreSta.cadre, UDim2.fromScale(0.006, 1.12), 0.18, 3)

-- éclats : à gauche et à droite de l'anneau (le droit coiffe le départ de la barre de PV)
local eclats = {eclat(plaque, 24, 130, 116, 10), eclat(plaque, 268, 107, 124, 10)}

-- ================= Étincelles (braises légères) =================
-- Réserve fixe de petites braises réutilisées (aucune création d'instance en jeu) : elles montent des éclats en
-- s'éteignant ; une gerbe rouge jaillit du bout de la barre de PV à chaque coup.
local braises: {Frame} = {}
local prochaineBraise = 1
for i = 1, 14 do
	braises[i] = creer("Frame", {Name = "Braise", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.014, 0.014), SizeConstraint = RELATIF_Y,
		BackgroundColor3 = BRAISE_CLAIRE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 11, Parent = plaque}, {coin(0.5)})
end
local function etincelle(x: number, y: number, couleur: Color3, montee: number, duree: number)
	local b = braises[prochaineBraise]
	prochaineBraise = prochaineBraise % #braises + 1
	local t = 0.008 + math.random() * 0.012
	b.Position = UDim2.fromScale(x, y)
	b.Size = UDim2.fromScale(t, t)
	b.BackgroundColor3 = couleur
	b.BackgroundTransparency = 0
	TweenService:Create(b, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.03, y - montee), BackgroundTransparency = 1,
		Size = UDim2.fromScale(t * 0.3, t * 0.3)}):Play()
end
task.spawn(function()
	while true do
		task.wait(0.45 + math.random() * 0.5)
		if gui.Enabled then
			local e = eclats[math.random(1, #eclats)]
			etincelle(e.x + (math.random() - 0.5) * 0.012, e.y, if math.random() < 0.5 then BRAISE_CLAIRE else BRAISE,
				0.12 + math.random() * 0.18, 0.9 + math.random() * 0.7)
		end
	end
end)

-- Touche de course (bureau : Maj · manette : L3), après la pointe de la stamina
local touche = creer("TextLabel", {Name = "Touche", Text = "Maj", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = T.BoisSombre,
	BackgroundColor3 = T.Or, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(1345 / L_HUD, 205 / H_HUD), Size = UDim2.fromScale(0.22, 0.17),
	SizeConstraint = RELATIF_Y, ZIndex = 8, Parent = plaque}, {coin(0.35), trait(T.OrFonce, 1.5), creer("UIPadding", {PaddingTop = UDim.new(0.14, 0),
	PaddingBottom = UDim.new(0.14, 0), PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0)})})
local echelleTouche = UI.echelle(touche)

-- ================= Bouton mobile « Courir » =================
local boutonCourir = creer("TextButton", {Name = "Courir", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
	BackgroundColor3 = T.Bois, Visible = false, ZIndex = 2, Parent = gui}, {coin(0.5),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 130, 115))})})
local traitCourir = trait(Color3.new(1, 1, 1), 3)
traitCourir.Parent = boutonCourir
Gloire.biseau(traitCourir)
local iconeCourir = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, ZIndex = 3, Parent = boutonCourir})
local lanterneCourir = lanterne(iconeCourir, 3)
local texteCourir = texte({Text = "COURIR", Font = Enum.Font.GothamBlack, Position = UDim2.fromScale(0.1, 0.6), Size = UDim2.fromScale(0.8, 0.24),
	ZIndex = 4, Parent = boutonCourir}, 16)
creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(28, 12, 6), Parent = texteCourir})
UI.reactif(boutonCourir, 1.06)

-- ================= Mise en page responsive =================
local camConnexion: RBXScriptConnection? = nil
local function ajusterTaille()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	-- petits écrans : la plaque prend plus de place relative pour rester lisible
	-- barres longues et bien visibles : 68 % de la largeur (80 % sur petit écran). Le HUD est très allongé
	-- (rapport 6,9) : même à 80 % d'un téléphone 844×390 il fait ~98 px de haut, bien au-dessus du bouton du sac.
	plaque.Size = UDim2.fromScale(if vp.X < 900 then 0.8 else 0.68, 0)
	-- bouton Courir à gauche du bouton Saut tactile de Roblox (mêmes formules que TouchJump)
	local saut = if math.min(vp.X, vp.Y) <= 500 then 70 else 120
	local taille = math.floor(saut * 0.78)
	boutonCourir.Size = UDim2.fromOffset(taille, taille)
	boutonCourir.Position = UDim2.new(1, -(saut * 1.5 - 10) - 14, 1, -saut / 2 - 20)
end
local function suivreCamera()
	if camConnexion then
		camConnexion:Disconnect()
		camConnexion = nil
	end
	local cam = workspace.CurrentCamera
	if cam then
		camConnexion = cam:GetPropertyChangedSignal("ViewportSize"):Connect(ajusterTaille)
	end
	ajusterTaille()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(suivreCamera)
suivreCamera()

-- Affichage selon le dernier périphérique utilisé
local function majPeripherique()
	local dernier = UserInputService:GetLastInputType()
	local tactile = dernier == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		and not UserInputService.GamepadEnabled)
	local manette = dernier.Name:sub(1, 7) == "Gamepad"
	boutonCourir.Visible = tactile
	touche.Visible = not tactile
	touche.Text = if manette then "L3" else "Maj"
end
UserInputService.LastInputTypeChanged:Connect(majPeripherique)
majPeripherique()

-- Shift Lock de Roblox utilise aussi Maj : on le déplace sur Ctrl (côté client uniquement) pour éviter le conflit
task.spawn(function()
	local scripts = joueur:WaitForChild("PlayerScripts", 10)
	local module = scripts and scripts:WaitForChild("PlayerModule", 10)
	local camera = module and module:WaitForChild("CameraModule", 10)
	local verrou = camera and camera:WaitForChild("MouseLockController", 10)
	local touches = verrou and verrou:WaitForChild("BoundKeys", 10)
	if touches and touches:IsA("StringValue") and touches.Value == "LeftShift,RightShift" then
		touches.Value = "F15" -- Ctrl sert au verrouillage sur le boss (VerrouBoss.client)
	end
end)

-- ================= État PV =================
local humanoid: Humanoid? = nil
local racine: BasePart? = nil
local connexionsPerso: {RBXScriptConnection} = {}
local pvActuel, pvMax = 100, 100
local pvCible, pvAff, pvRetard = 1, 1, 1 -- fractions
local horloge = 0
local tempsDegat = -math.huge
local secousse = 0
local critique = false

local tPulseLueur = TweenService:Create(barrePV.lueur, PULSE, {Transparency = 0.1})
local tPulsesEclats: {Tween} = {}
for _, e in eclats do
	table.insert(tPulsesEclats, TweenService:Create(e.halo, PULSE, {BackgroundTransparency = 0.15, Size = UDim2.fromScale(0.8, 0.8)}))
	-- scintillement permanent du cœur des éclats (une seule boucle par éclat, aucune mise à jour par image)
	TweenService:Create(e.noyau, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{Size = UDim2.fromScale(0.26, 0.26)}):Play()
end

local function definirCritique(c: boolean)
	if c == critique then
		return
	end
	critique = c
	for i, e in eclats do
		if c then
			-- alerte : la lueur des éclats vire au rouge et pulse avec le halo de la barre
			e.halo.BackgroundColor3 = ROUGE_ALERTE
			tPulsesEclats[i]:Play()
		else
			tPulsesEclats[i]:Cancel()
			TweenService:Create(e.halo, FAST, {BackgroundTransparency = 0.6, Size = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = BRAISE}):Play()
		end
	end
	if c then
		tPulseLueur:Play()
	else
		tPulseLueur:Cancel()
		TweenService:Create(barrePV.lueur, FAST, {Transparency = 1}):Play()
	end
end

local function majTextePV()
	local h = humanoid
	if h and h.Health <= 0 then
		barrePV.valeur.Text = "K.O."
	else
		barrePV.valeur.Text = string.format("%d / %d", math.ceil(pvActuel), math.floor(pvMax + 0.5))
	end
end

local function degats(n: number)
	tempsDegat = horloge
	local ratio = n / math.max(pvMax, 1)
	secousse = math.min(12, 3 + ratio * 45)
	barrePV.flash.BackgroundTransparency = 0.1
	TweenService:Create(barrePV.flash, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {BackgroundTransparency = 1}):Play()
	-- le portrait rougit, l'anneau sursaute, les cœurs des éclats blanchissent
	voileCoup.BackgroundTransparency = 0.45
	TweenService:Create(voileCoup, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {BackgroundTransparency = 1}):Play()
	UI.pop(anneau, 1.07)
	local xBout = (287 + pvCible * 1386) / L_HUD
	for _ = 1, math.clamp(math.floor(3 + ratio * 30), 3, 8) do
		etincelle(xBout, 107 / H_HUD + (math.random() - 0.5) * 0.12, if math.random() < 0.6 then ROUGE_ALERTE else BRAISE_CLAIRE,
			0.05 + math.random() * 0.12, 0.45 + math.random() * 0.35)
	end
	for _, e in eclats do
		e.noyau.BackgroundColor3 = BLANC
		TweenService:Create(e.noyau, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {BackgroundColor3 = BRAISE}):Play()
	end
	if ratio >= 0.04 then
		UI.jouer("metal", 0.55)
	end
end

local function lireSante(instantane: boolean)
	local h = humanoid
	if not h then
		return
	end
	local avant = pvActuel
	pvActuel, pvMax = h.Health, h.MaxHealth
	pvCible = if pvMax > 0 then math.clamp(pvActuel / pvMax, 0, 1) else 0
	if instantane then
		pvAff, pvRetard = pvCible, pvCible
	elseif pvActuel < avant - 0.01 then
		degats(avant - pvActuel)
	end
	definirCritique(pvActuel > 0 and pvCible < SEUIL_CRITIQUE)
	majTextePV()
end

-- ================= Portrait : « photo de profil » du mineur (tête, cou, haut des épaules, casque porté) =================
-- Le perso joué n'est PAS un avatar Roblox classique : ApparitionMineur charge un rig R15 puis TenueMineur3D soude
-- dessus les MeshParts du modèle « MineurDuPicDore3D » (Model « TenueMineur3D » : « Head », « 02_Visage »,
-- « 04_Torse_Lin », manches… et le sous-Model « CasqueMineur ») et passe les segments du rig en Transparency = 1.
-- Avec une armure, la zone couverte (Casque / Plastron) du skin repasse invisible et le segment du rig réapparaît
-- sous « ArmureCasque » / « ArmurePlastron » (EquipementVisuel). Donc : on copie TOUTES les pièces visibles du
-- personnage autour de la tête et des épaules, quel que soit leur nom ou leur Model, sauf outils et armes.
-- Cadrage dans le repère du torse (de face), recul adapté à la hauteur réelle tête + casque. Reconstruit seulement
-- quand le personnage change (respawn, armure équipée / retirée, tenue posée), jamais à chaque image.
local modelesPortrait: {Model} = {}
local portraitDemande = false
local NETTOYER = {"JointInstance", "WeldConstraint", "Constraint", "BaseScript", "Sound", "ParticleEmitter", "Light", "Fire", "Smoke",
	"Sparkles", "Trail", "Beam", "Attachment", "BillboardGui", "ProximityPrompt", "ClickDetector"}
local EXCLUS = {HumanoidRootPart = true}

local function estExclu(d: Instance, perso: Model): boolean
	local a = d.Parent
	while a and a ~= perso do
		if a:IsA("Tool") then
			return true
		end
		local n = string.lower(a.Name)
		if string.find(n, "pioche", 1, true) or string.find(n, "epee", 1, true) or string.find(n, "épée", 1, true) then
			return true -- pioche dans le dos, épée au fourreau : hors portrait
		end
		a = a.Parent
	end
	local n = string.lower(d.Name)
	return string.find(n, "pioche", 1, true) ~= nil
end

local function copierPiece(p: BasePart, repere: CFrame, dans: Model): BasePart?
	local avant = p.Archivable
	p.Archivable = true -- certaines pièces arrivent non archivables : Clone() renverrait nil
	local ok, res = pcall(function()
		return p:Clone()
	end)
	p.Archivable = avant
	if not ok or typeof(res) ~= "Instance" then
		return nil
	end
	local c = res :: BasePart
	-- SurfaceAppearance (PBR) : sans environnement elle rend sombre en ViewportFrame → on garde seulement sa
	-- texture couleur (ColorMap) dans TextureID, et la couleur claire de la pièce sinon
	local sa = c:FindFirstChildOfClass("SurfaceAppearance")
	if sa then
		if c:IsA("MeshPart") then
			local okLu, carte = pcall(function()
				return (sa :: any).ColorMap
			end)
			if okLu and type(carte) == "string" and carte ~= "" then
				pcall(function()
					(c :: MeshPart).TextureID = carte
				end)
			end
		end
		sa:Destroy()
	end
	for _, d in c:GetDescendants() do
		for _, classe in NETTOYER do
			if d:IsA(classe) then
				d:Destroy()
				break
			end
		end
	end
	c.Anchored = true
	c.CastShadow = false
	c.LocalTransparencyModifier = 0 -- vue 1re personne : la copie reste visible
	if c.Material ~= Enum.Material.Neon then
		c.Material = Enum.Material.SmoothPlastic -- métal / verre sortent noirs sans reflets d'environnement
	end
	c.Reflectance = 0
	c.Color = c.Color:Lerp(BLANC, 0.15) -- tons plus clairs (personnage illuminé)
	c.CFrame = repere:ToObjectSpace(p.CFrame)
	c.Parent = dans
	return c
end

-- Étendue d'une pièce (déjà dans le repère du portrait) : haut, bas, demi-largeur depuis l'axe
local function etendue(c: BasePart): (number, number, number)
	local cf, taille = c.CFrame, c.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local hx, hy, hz = taille.X / 2, taille.Y / 2, taille.Z / 2
	local ey = math.abs(r.Y) * hx + math.abs(u.Y) * hy + math.abs(l.Y) * hz
	local ex = math.abs(r.X) * hx + math.abs(u.X) * hy + math.abs(l.X) * hz
	return cf.Y + ey, cf.Y - ey, math.abs(cf.X) + ex
end

-- journal dans l'Output, une fois par état (pour savoir ce qui s'affiche vraiment)
local dernierAvis = ""
local function avis(message: string, erreur: boolean?)
	if message ~= dernierAvis then
		dernierAvis = message
		if erreur then
			warn("[Hud] portrait : " .. message)
		else
			print("[Hud] portrait : " .. message)
		end
	end
end

local function construirePortrait()
	for _, ancien in modelesPortrait do
		ancien:Destroy()
	end
	table.clear(modelesPortrait)
	local perso = joueur.Character
	local tete = perso and perso:FindFirstChild("Head")
	if not (perso and tete and tete:IsA("BasePart")) then
		photo.Visible = true
		avis("0 pièces copiées, tête=absente, mode=vignette (vide en Studio)", true)
		return
	end
	-- repère : centré sur la tête, orienté comme le torse (portrait de face même si la tête tourne un peu)
	local torse = perso:FindFirstChild("UpperTorso") or perso:FindFirstChild("Torso")
	local repere = CFrame.new(tete.Position) * (if torse and torse:IsA("BasePart") then torse.CFrame.Rotation else tete.CFrame.Rotation)
	local hauteurTete = math.clamp(math.min(tete.Size.Y, tete.Size.Z) * 1.0, 0.6, 3)
	local menton = -hauteurTete / 2
	local bas = menton - hauteurTete * 2.2 -- jusqu'au milieu du torse : le rond coupe les épaules
	local m = Instance.new("Model")
	m.Name = "BustePortrait"
	local haut: {BasePart} = {} -- pièces de la tête et du casque (le rond ne doit pas les couper en haut)
	local nb = 0
	for _, d in perso:GetDescendants() do
		if not d:IsA("BasePart") or EXCLUS[d.Name] or d.Transparency >= 0.98 or estExclu(d, perso) then
			continue
		end
		local rel = repere:PointToObjectSpace(d.Position)
		if rel.Y < bas or math.abs(rel.X) > hauteurTete * 3.2 or math.abs(rel.Z) > hauteurTete * 3 then
			continue
		end
		local c = copierPiece(d, repere, m)
		if c then
			nb += 1
			if rel.Y > menton and math.abs(rel.X) < hauteurTete * 1.3 then
				table.insert(haut, c)
			end
		end
	end
	if nb == 0 or #haut == 0 then
		m:Destroy()
		photo.Visible = true
		avis(string.format("%d pièces copiées (%d pour la tête), tête=%s (%s), mode=vignette (vide en Studio)", nb, #haut, tete.Name,
			tete.ClassName), true)
		return
	end
	m.Parent = tranches[1].vue -- (GetBoundingBox / repères stables une fois parenté)

	-- cadrage : sommet de la tête / du casque et menton → rayon visible (rv) et centre (yc) du rond
	local sommet, demiLarg = hauteurTete / 2, hauteurTete / 2
	local limite = hauteurTete * 3 -- une antenne géante ne réduit pas le portrait à un point
	for _, c in haut do
		local h, _, l = etendue(c)
		sommet = math.max(sommet, math.min(h, limite))
		demiLarg = math.max(demiLarg, math.min(l, limite))
	end
	local rv = math.max((sommet - menton) / 1.12, demiLarg / 0.84) -- tête + casque = 112 % du rayon, marges sur les côtés
	local yc = sommet - 0.86 * rv -- 14 % du rayon d'air au-dessus du casque ; le bas du rond tombe sur les épaules
	local dist = rv / math.tan(math.rad(FOV_PORTRAIT / 2)) + hauteurTete / 2
	local cible = Vector3.new(0, yc, 0)
	local oeil = cible + CFrame.Angles(0, math.rad(-8), 0):VectorToWorldSpace(Vector3.new(0, 0, -dist))
	local cadre = CFrame.lookAt(oeil, cible)
	-- une copie par tranche (la 1re garde l'original), même caméra partout
	for i, t in tranches do
		local copie = if i == 1 then m else m:Clone()
		copie.Parent = t.vue
		t.camera.CFrame = cadre
		table.insert(modelesPortrait, copie)
	end
	photo.Visible = false
	avis(string.format("%d pièces copiées (%d pour la tête), tête=%s (%s), mode=3D", nb, #haut, tete.Name, tete.ClassName))
end

local function demanderPortrait()
	if portraitDemande then
		return
	end
	portraitDemande = true
	-- petit délai : le casque, ses soudures et le masquage des cheveux arrivent du serveur en plusieurs paquets
	task.delay(0.35, function()
		portraitDemande = false
		local ok, err = pcall(construirePortrait)
		if not ok then
			warn("[Hud] portrait :", err)
			photo.Visible = true
		end
	end)
end

-- repli : vignette Roblox (si la copie 3D échoue)
task.spawn(function()
	local ok, image = pcall(function()
		return Players:GetUserThumbnailAsync(joueur.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	end)
	if ok and type(image) == "string" then
		photo.Image = image
	end
end)

-- ================= Course =================
local bascule = false -- mode L3 / mobile
local immobile = 0
local enCourse = false
local facteur = 1
local baseVitesse = 16
local derniereVitesse: number? = nil -- dernière WalkSpeed écrite par ce script (nil = on n'écrit pas)
local baseFov = 70
local dernierFov: number? = nil
local camCourse: Camera? = nil
local etaitEpuise = false

local function definirBascule(b: boolean)
	if b == bascule then
		return
	end
	bascule = b
	traitCourir.Color = if b then T.Or else T.OrFonce
	traitCourir.Thickness = if b then 4 else 3
	TweenService:Create(boutonCourir, FAST, {BackgroundColor3 = if b then T.CarteClaire else T.Bois}):Play()
	TweenService:Create(lanterneCourir.halo, FAST, {BackgroundTransparency = if b then 0.35 else 0.85}):Play()
end

local function libre(h: Humanoid): boolean
	if h.Health <= 0 or h.Sit or h.PlatformStand then
		return false
	end
	local etat = h:GetState()
	return etat ~= Enum.HumanoidStateType.Dead and etat ~= Enum.HumanoidStateType.Seated and etat ~= Enum.HumanoidStateType.Physics
		and etat ~= Enum.HumanoidStateType.Ragdoll
end

local function definirCourse(c: boolean)
	if c == enCourse then
		return
	end
	enCourse = c
	joueur:SetAttribute("Court", c)
	-- la barre de stamina s'entoure d'une lueur bleue pendant la course
	TweenService:Create(barreSta.lueur, FAST, {Transparency = if c then 0.45 else 1}):Play()
	TweenService:Create(echelleTouche, FAST, {Scale = if c then 1.15 else 1}):Play()
	touche.BackgroundColor3 = if c then Color3.fromRGB(255, 240, 180) else T.Or
end

local function majEpuise(e: boolean)
	etaitEpuise = e
	local valeur = barreSta.valeur
	if e then
		definirBascule(false)
		barreSta.degrade.Enabled = false -- gris franc, sans teinte bleue
		barreSta.rempli.BackgroundColor3 = GRIS_EPUISE
		TweenService:Create(barreSta.rempli, CLIGNE, {BackgroundTransparency = 0.6}):Play()
		valeur.Text = "ÉPUISÉ"
		UI.secouer(barreSta.cadre, 4)
	else
		barreSta.degrade.Enabled = true
		TweenService:Create(barreSta.rempli, FAST, {BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1)}):Play()
		UI.pop(barreSta.cadre, 1.06)
	end
	valeur.TextColor3 = if e then Color3.fromRGB(255, 120, 100) else Color3.fromRGB(255, 244, 230)
end

boutonCourir.Activated:Connect(function()
	if not bascule and not Stamina.peutCourir() then
		UI.secouer(boutonCourir, 5)
		UI.jouer("clic", 0.6)
		return
	end
	UI.jouer("clic", if bascule then 0.85 else 1.1)
	immobile = 0
	definirBascule(not bascule)
end)

UserInputService.InputBegan:Connect(function(input, traite)
	if input.KeyCode == Enum.KeyCode.ButtonL3 and not traite then
		immobile = 0
		definirBascule(not bascule and Stamina.peutCourir())
	end
end)

-- ================= Personnage =================
local function lierPerso(perso: Model)
	for _, c in connexionsPerso do
		c:Disconnect()
	end
	table.clear(connexionsPerso)
	humanoid, racine = nil, nil
	derniereVitesse, facteur = nil, 1
	definirBascule(false)
	definirCourse(false)
	local trouve = perso:WaitForChild("Humanoid", 10)
	local r = perso:WaitForChild("HumanoidRootPart", 10)
	if not (trouve and trouve:IsA("Humanoid")) or joueur.Character ~= perso then
		return -- perso remplacé entre-temps : le nouvel appel s'en charge
	end
	local h = trouve :: Humanoid
	humanoid = h
	racine = if r and r:IsA("BasePart") then r :: BasePart else nil
	baseVitesse = h.WalkSpeed
	Stamina.remplir()
	pvActuel = h.Health
	lireSante(true)
	table.insert(connexionsPerso, h.HealthChanged:Connect(function()
		lireSante(false)
	end))
	table.insert(connexionsPerso, h:GetPropertyChangedSignal("MaxHealth"):Connect(function()
		lireSante(false)
	end))
	table.insert(connexionsPerso, h.Died:Connect(function()
		definirBascule(false)
		definirCritique(false)
		majTextePV()
		teinterPortrait(Color3.fromRGB(110, 100, 100), UI.DOUX) -- portrait éteint
	end))
	-- portrait : nouveau perso, casque équipé / retiré, tête ou accessoires chargés
	teinterPortrait(BLANC)
	demanderPortrait()
	table.insert(connexionsPerso, perso.ChildAdded:Connect(demanderPortrait))
	table.insert(connexionsPerso, perso.ChildRemoved:Connect(demanderPortrait))
end
joueur.CharacterAdded:Connect(lierPerso)
if joueur.Character then
	task.spawn(lierPerso, joueur.Character)
end

-- ================= Boucle par image (aucune allocation hors changements) =================
local largeurPV, largeurRetard, largeurSta = -1, -1, -1
local staAff = 1
local staTexte = -1
local plaqueDecalee = false

RunService.RenderStepped:Connect(function(dt)
	horloge += dt

	-- --- Course ---
	local h = humanoid
	local r = racine
	local veut = false
	if h and r and h.Parent then
		local intention = h.MoveDirection.Magnitude > 0.1
		if bascule then
			immobile = if intention then 0 else immobile + dt
			if immobile > ARRET_BASCULE then
				definirBascule(false)
			end
		end
		local maj = (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift))
			and UserInputService:GetFocusedTextBox() == nil
		local garde = joueur:GetAttribute("EpeeGarde") == true -- parade à l'épée (EpeeAnimation.client) : marche ralentie, pas de course
		if (maj or bascule) and intention and not garde and libre(h) and Stamina.peutCourir() then
			local v = r.AssemblyLinearVelocity
			-- au démarrage on accélère déjà ; la stamina ne baisse que si on avance réellement
			veut = true
			if v.X * v.X + v.Z * v.Z > VITESSE_REELLE * VITESSE_REELLE then
				Stamina.drainer(Stamina.DRAIN_COURSE * dt)
				if not Stamina.peutCourir() then
					veut = false
				end
			end
		end

		local cibleF = if garde then MULT_GARDE elseif veut then MULT_COURSE else 1
		facteur += (cibleF - facteur) * (1 - math.exp(-8 * dt))
		if math.abs(cibleF - facteur) < 0.002 then
			facteur = cibleF
		end

		-- WalkSpeed : la base suit toute valeur posée par quelqu'un d'autre
		local ws = h.WalkSpeed
		local ecrit = derniereVitesse
		if ecrit == nil or math.abs(ws - ecrit) > 0.01 then
			baseVitesse = ws
		end
		if facteur ~= 1 then
			local n = baseVitesse * facteur
			if math.abs(n - ws) > 0.001 then
				h.WalkSpeed = n
			end
			derniereVitesse = n
		elseif ecrit ~= nil then
			h.WalkSpeed = baseVitesse
			derniereVitesse = nil
		end
	end
	definirCourse(veut)

	-- FOV : même principe que la vitesse
	local cam = workspace.CurrentCamera
	if cam then
		if cam ~= camCourse then
			camCourse, dernierFov = cam, nil
		end
		local f = cam.FieldOfView
		local ecritF = dernierFov
		if ecritF == nil or math.abs(f - ecritF) > 0.01 then
			baseFov = f
		end
		local bonus = (facteur - 1) / (MULT_COURSE - 1) * FOV_BONUS
		if bonus > 0.01 then
			local n = baseFov + bonus
			if math.abs(n - f) > 0.001 then
				cam.FieldOfView = n
			end
			dernierFov = n
		elseif ecritF ~= nil then
			cam.FieldOfView = baseFov
			dernierFov = nil
		end
	end

	-- --- Barre PV (+ barre de dégâts retardée) ---
	pvAff += (pvCible - pvAff) * (1 - math.exp(-14 * dt))
	if pvRetard <= pvAff then
		pvRetard = pvAff
	elseif horloge - tempsDegat > RETARD_DELAI then
		pvRetard += (pvAff - pvRetard) * (1 - math.exp(-5 * dt))
	end
	if math.abs(pvAff - largeurPV) > 0.0008 then
		largeurPV = pvAff
		barrePV.rempli.Size = UDim2.fromScale(pvAff, 1)
	end
	if math.abs(pvRetard - largeurRetard) > 0.0008 then
		largeurRetard = pvRetard
		barrePV.retard.Size = UDim2.fromScale(pvRetard, 1)
	end

	-- --- Barre stamina ---
	local sCible = Stamina.fraction()
	staAff += (sCible - staAff) * (1 - math.exp(-12 * dt))
	if math.abs(staAff - largeurSta) > 0.0008 then
		largeurSta = staAff
		barreSta.rempli.Size = UDim2.fromScale(staAff, 1)
	end
	local sTexte = math.floor(Stamina.get() + 0.5)
	if sTexte ~= staTexte and not etaitEpuise then
		staTexte = sTexte
		barreSta.valeur.Text = string.format("%d / %d", sTexte, Stamina.MAX)
	end
	local ep = Stamina.estEpuise()
	if ep ~= etaitEpuise then
		majEpuise(ep)
		staTexte = -1 -- « ÉPUISÉ » terminé : la valeur chiffrée revient à l'image suivante
	end

	-- --- Secousse de la plaque ---
	if secousse > 0.3 then
		secousse *= math.exp(-9 * dt)
		plaque.Position = UDim2.fromOffset(POS_PLAQUE.X.Offset + math.sin(horloge * 71) * secousse,
			POS_PLAQUE.Y.Offset + math.cos(horloge * 53) * secousse * 0.45)
		plaqueDecalee = true
	elseif plaqueDecalee then
		secousse = 0
		plaque.Position = POS_PLAQUE
		plaqueDecalee = false
	end
end)
