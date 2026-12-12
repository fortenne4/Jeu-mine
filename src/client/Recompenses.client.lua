-- Récompenses et favori · SCRIPT CLIENT (refaite le 12/12 : centrée sur le favori, style mine épuré et haut de gamme)
-- Trois minutes après la connexion, une fois par partie, la fenêtre s'ouvre seulement s'il reste quelque chose à faire :
--  • « favori » : le jeu n'est pas dans ses favoris (ni accepté ici, ni déjà fait d'après Roblox) et il n'a pas dit
--    « plus tard » 3 parties de suite. Le bouton ouvre la vraie demande « Ajouter aux favoris » de Roblox ; accepter
--    débloque les 200 pièces (une fois par profil, choix du 12/12 ; déjà reçues avant = pas de double) ;
--  • « deja » : déjà en favori d'après Roblox mais pièces pas encore prises → bouton RÉCUPÉRER.
-- Roblox ne permet ni d'ouvrir le J'aime ni de savoir qui a aimé : une simple ligne dit où se trouve le pouce.
-- Serveur : Recompenses.server (REMOTE, REMOTE_FAVORI).
-- Visuel : carte de pierre sombre, double filet doré fin, gemme dorée taillée (ou pièce pour le cadeau), poussière
-- d'or qui monte, typographie à empattements ; fond flouté. Fenêtre maison (pas le cadre en bois de StyleNain).
local AvatarEditorService = game:GetService("AvatarEditorService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Manette = require(script.Parent:WaitForChild("Manette"))
local StyleBoutique = require(script.Parent:WaitForChild("StyleBoutique"))

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")
local creer = UI.creer

local OR = Color3.fromRGB(226, 186, 102)
local OR_CLAIR = Color3.fromRGB(255, 236, 184)
local OR_FONCE = Color3.fromRGB(150, 104, 40)
local PIERRE_HAUT = Color3.fromRGB(34, 31, 36)
local PIERRE_BAS = Color3.fromRGB(14, 13, 16)
local CREME = Color3.fromRGB(240, 230, 210)
local GRIS = Color3.fromRGB(150, 142, 132)
local ENCRE = Color3.fromRGB(28, 20, 10)
local POLICE_TITRE = Enum.Font.Merriweather
local DOUX = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local NOM = "Recompenses"

local function arrondi(px: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(0, px)}) :: UICorner
end
local function rond(): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(0.5, 0)}) :: UICorner
end
local function filet(couleur: Color3, epaisseur: number, transparence: number): UIStroke
	return creer("UIStroke", {Color = couleur, Thickness = epaisseur, Transparency = transparence,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border}) :: UIStroke
end
local function degrade(rotation: number, a: Color3, b: Color3): UIGradient
	return creer("UIGradient", {Rotation = rotation, Color = ColorSequence.new(a, b)}) :: UIGradient
end

-- ================= Fenêtre maison : voile, carte, flou =================
local gui = creer("ScreenGui", {
	Name = NOM,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	-- Le guide de découverte (ordre 40) utilise une zone de clic plein écran.
	DisplayOrder = 41,
	Enabled = false,
	Parent = playerGui,
})
local voile = creer("TextButton", {Name = "Voile", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Selectable = false, Parent = gui})
local carte = creer("Frame", {Name = "Carte", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.86, 0.62), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Parent = gui},
	{arrondi(14), degrade(90, PIERRE_HAUT, PIERRE_BAS), filet(OR, 1.5, 0.15),
		creer("UIAspectRatioConstraint", {AspectRatio = 1.45}), creer("UISizeConstraint", {MaxSize = Vector2.new(560, 386)})})
local echelleCarte = creer("UIScale", {Parent = carte})
local groupe = creer("CanvasGroup", {Name = "Contenu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = carte})
-- second filet, en retrait : le « double trait » des belles cartes
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -14, 1, -14),
	BackgroundTransparency = 1, Parent = groupe}, {arrondi(10), filet(OR, 1, 0.65)})
-- grain de la roche : quelques veines très discrètes
for i = 1, 5 do
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(math.random(), math.random()),
		Size = UDim2.new(0.5 + math.random() * 0.4, 0, 0, 1), Rotation = -25 + math.random() * 50, BackgroundColor3 = OR,
		BackgroundTransparency = 0.94, BorderSizePixel = 0, Parent = groupe}, {creer("UIGradient", {Transparency =
		NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})})
	local _ = i
end

local flou = Instance.new("BlurEffect")
flou.Name = "FlouRecompenses"
flou.Size = 0
flou.Enabled = false
flou.Parent = Lighting

-- ================= En-tête et croix =================
local enTete = UI.texte({Name = "EnTete", Text = "MINE KINGDOM", Font = Enum.Font.GothamMedium, TextColor3 = OR,
	TextTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.065), Size = UDim2.fromScale(0.5, 0.042),
	Parent = groupe}, 13)
enTete:SetAttribute("PasTraduire", true)
for _, cote in {-1, 1} do
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + cote * 0.2, 0.086), Size = UDim2.new(0.1, 0, 0, 1),
		BackgroundColor3 = OR, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = groupe})
end
local croix = creer("TextButton", {Name = "Fermer", Text = "×", Font = Enum.Font.GothamMedium, TextScaled = true, TextColor3 = GRIS,
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(28, 28),
	AutoButtonColor = false, Parent = groupe})
croix:SetAttribute("PasTraduire", true)

-- ================= Emblème : halo, anneaux, gemme taillée ou pièce =================
local CENTRE = UDim2.fromScale(0.5, 0.315)
local embleme = creer("Frame", {Name = "Embleme", AnchorPoint = Vector2.new(0.5, 0.5), Position = CENTRE, Size = UDim2.fromScale(0.3, 0.3),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Parent = groupe})
local echelleEmbleme = creer("UIScale", {Parent = embleme})
local halos: {Frame} = {}
for i, taille in {1.9, 1.45, 1.08} do
	halos[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(taille, taille),
		BackgroundColor3 = OR, BackgroundTransparency = 0.97 - i * 0.012, BorderSizePixel = 0, Parent = embleme}, {rond()})
end
local anneau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.22, 1.22),
	BackgroundTransparency = 1, Parent = embleme}, {rond(), filet(OR, 1, 0.55)})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5),
	BackgroundTransparency = 1, Parent = embleme}, {rond(), filet(OR, 1, 0.82)})
-- petit point d'or qui fait le tour de l'anneau
local satellite = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = OR_CLAIR,
	BorderSizePixel = 0, Parent = embleme}, {rond()})

-- gemme : losange doré, facette claire, reflet
local gemme = creer("Frame", {Name = "Gemme", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = embleme})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.66, 0.66), Rotation = 45,
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = gemme}, {arrondi(3), filet(OR_FONCE, 1.5, 0),
	creer("UIGradient", {Rotation = 45, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, OR_CLAIR),
		ColorSequenceKeypoint.new(0.5, OR), ColorSequenceKeypoint.new(1, OR_FONCE)})})})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.34, 0.34), Rotation = 45,
	BackgroundColor3 = OR_CLAIR, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = gemme}, {arrondi(2),
	filet(Color3.new(1, 1, 1), 1, 0.5), degrade(45, Color3.new(1, 1, 1), OR)})
-- arêtes : deux traits fins en croix, comme les facettes d'une taille
for _, rot in {0, 90} do
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.9, 0, 0, 1), Rotation = rot,
		BackgroundColor3 = OR_FONCE, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = gemme})
end

-- pièce (mode cadeau) : disque doré, liseré gravé, losange au centre
local piece = creer("Frame", {Name = "Piece", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = embleme})
local disque = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78),
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = piece}, {rond(), filet(OR_FONCE, 1.5, 0),
	creer("UIGradient", {Rotation = 60, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, OR_CLAIR),
		ColorSequenceKeypoint.new(0.5, OR), ColorSequenceKeypoint.new(1, OR_FONCE)})})})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74),
	BackgroundTransparency = 1, Parent = disque}, {rond(), filet(OR_FONCE, 1, 0.3)})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.28, 0.28), Rotation = 45,
	BackgroundColor3 = OR_FONCE, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = disque})

-- éclat qui passe sur l'emblème de temps en temps
local eclat = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.3), Size = UDim2.fromOffset(3, 3),
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = embleme}, {rond()})
local brancheA = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 0, 0, 1.5),
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = eclat})
local brancheB = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 0, 0, 1.5),
	Rotation = 90, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = eclat})

-- pastille « +200 » accrochée à la gemme tant que les pièces sont à débloquer
local pastille = creer("Frame", {Name = "Pastille", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.6, 0.2),
	Size = UDim2.fromScale(0.13, 0.068), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 4, Parent = groupe},
	{creer("UICorner", {CornerRadius = UDim.new(0.5, 0)}), filet(OR_CLAIR, 1, 0.2), creer("UIGradient", {Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(246, 214, 140), Color3.fromRGB(176, 128, 52))})})
local echellePastille = creer("UIScale", {Parent = pastille})
local textePastille = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = ENCRE, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.8, 0.62), ZIndex = 5, Parent = pastille}, 15)
textePastille:SetAttribute("PasTraduire", true)

-- poussière d'or qui monte lentement dans la carte
local poussiere: {{f: Frame, x: number, v: number, p: number}} = {}
for _ = 1, 14 do
	local taille = 1.5 + math.random() * 2
	local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(taille, taille), BackgroundColor3 = OR_CLAIR,
		BorderSizePixel = 0, Parent = groupe}, {rond()})
	table.insert(poussiere, {f = f, x = 0.06 + math.random() * 0.88, v = 0.03 + math.random() * 0.04, p = math.random()})
end

-- ================= Textes =================
local titre = UI.texte({Name = "Titre", Text = "", Font = POLICE_TITRE, TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.515), Size = UDim2.fromScale(0.86, 0.095), Parent = groupe}, 30)
local montant = UI.texte({Name = "Montant", Text = "", Font = POLICE_TITRE, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.12), Visible = false, Parent = groupe}, 44)
montant:SetAttribute("PasTraduire", true)
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(OR_CLAIR, OR), Parent = montant})
local sousTitre = UI.texte({Name = "SousTitre", Text = "", Font = Enum.Font.Gotham, TextColor3 = GRIS, TextWrapped = true,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.622), Size = UDim2.fromScale(0.74, 0.075), Parent = groupe}, 15)

-- ================= Bouton : lingot d'or lisse, reflet qui passe =================
local bouton = creer("TextButton", {Name = "Principal", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.735), Size = UDim2.fromScale(0.54, 0.118), BackgroundColor3 = Color3.new(1, 1, 1), Parent = groupe},
	{arrondi(8), filet(OR_CLAIR, 1, 0.35), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 214, 140)), ColorSequenceKeypoint.new(0.55, OR),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(176, 128, 52))})})})
local texteBouton = UI.texte({Name = "Texte", Text = "", Font = Enum.Font.GothamBold, TextColor3 = ENCRE, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.42), ZIndex = 3, Parent = bouton}, 17)
-- reflet : bande claire d'un dégradé qu'on fait glisser (reste dans le bouton, contrairement à un cadre tourné)
local brillance = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2,
	Parent = bouton}, {arrondi(8)})
local reflet = creer("UIGradient", {Rotation = 20, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 1),
	NumberSequenceKeypoint.new(1, 1)}), Offset = Vector2.new(-1, 0), Parent = brillance})
UI.reactif(bouton, 1.03)

local plusTard = creer("TextButton", {Name = "PlusTard", Text = "Plus tard", Font = Enum.Font.GothamMedium, TextScaled = true,
	TextColor3 = GRIS, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.868),
	Size = UDim2.fromScale(0.2, 0.04), AutoButtonColor = false, Parent = groupe}, {creer("UITextSizeConstraint", {MaxTextSize = 13})})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.925), Size = UDim2.new(0.62, 0, 0, 1),
	BackgroundColor3 = OR, BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = groupe})
local ligneJaime = UI.texte({Name = "LigneJaime", Text = "Tu aimes le jeu ? Le 👍 se trouve sous le jeu, sur sa page Roblox.",
	Font = Enum.Font.Gotham, TextColor3 = GRIS, TextTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.935), Size = UDim2.fromScale(0.8, 0.036), Parent = groupe}, 11)

-- ================= Ouverture / fermeture (souris libre, manette, Échap) =================
local surFermeture = Instance.new("BindableEvent")
local ouverte = false
local function fermerFenetre()
	if not ouverte then return end
	ouverte = false
	Curseur.liberer(NOM, false)
	Manette.fermee(NOM)
	surFermeture:Fire()
	TweenService:Create(groupe, DOUX, {GroupTransparency = 1}):Play()
	TweenService:Create(voile, DOUX, {BackgroundTransparency = 1}):Play()
	TweenService:Create(echelleCarte, DOUX, {Scale = 0.96}):Play()
	TweenService:Create(carte, DOUX, {BackgroundTransparency = 1}):Play()
	TweenService:Create(flou, DOUX, {Size = 0}):Play()
	task.delay(0.45, function()
		if not ouverte then
			gui.Enabled = false
			flou.Enabled = false
		end
	end)
end
local function ouvrirFenetre()
	if ouverte then return end
	ouverte = true
	gui.Enabled = true
	flou.Enabled = true
	Curseur.liberer(NOM, true)
	Manette.ouverte(NOM, carte, fermerFenetre)
	groupe.GroupTransparency, carte.BackgroundTransparency, voile.BackgroundTransparency = 1, 1, 1
	echelleCarte.Scale = 0.94
	carte.Position = UDim2.fromScale(0.5, 0.53)
	TweenService:Create(groupe, DOUX, {GroupTransparency = 0}):Play()
	TweenService:Create(carte, DOUX, {BackgroundTransparency = 0, Position = UDim2.fromScale(0.5, 0.5)}):Play()
	TweenService:Create(echelleCarte, DOUX, {Scale = 1}):Play()
	TweenService:Create(voile, DOUX, {BackgroundTransparency = 0.45}):Play()
	TweenService:Create(flou, DOUX, {Size = 14}):Play()
	UI.jouer("page")
end
croix.Activated:Connect(fermerFenetre)
voile.Activated:Connect(fermerFenetre)
UserInputService.InputBegan:Connect(function(input, traite)
	if not traite and ouverte and input.KeyCode == Enum.KeyCode.Escape then
		fermerFenetre()
	end
end)
local fenetre = {ouvrir = ouvrirFenetre, fermerFenetre = fermerFenetre, estOuverte = function() return ouverte end,
	surFermeture = surFermeture}

-- ================= Animation (seulement fenêtre ouverte) =================
local t0 = os.clock()
local lien: RBXScriptConnection? = nil
local function animer()
	local t = os.clock() - t0
	-- l'emblème respire et flotte à peine ; le point d'or fait le tour de l'anneau
	echelleEmbleme.Scale = 1 + 0.025 * math.sin(t * 1.8)
	embleme.Position = CENTRE + UDim2.fromScale(0, 0.008 * math.sin(t * 1.3))
	anneau.Rotation = t * 10
	local a = t * 0.9
	satellite.Position = UDim2.fromScale(0.5 + math.cos(a) * 0.61, 0.5 + math.sin(a) * 0.61)
	for i, h in halos do
		h.BackgroundTransparency = 0.965 - i * 0.012 - 0.012 * math.sin(t * 1.6 + i)
	end
	echellePastille.Scale = 1 + 0.06 * math.max(0, math.sin(t * 3))
	-- éclat en étoile toutes les 3,5 s
	local cycle = (t % 3.5) / 3.5
	local force = if cycle < 0.12 then math.sin(cycle / 0.12 * math.pi) else 0
	brancheA.Size = UDim2.new(0, 22 * force, 0, 1.5)
	brancheB.Size = UDim2.new(0, 22 * force, 0, 1.5)
	eclat.BackgroundTransparency = 1 - force
	brancheA.BackgroundTransparency, brancheB.BackgroundTransparency = 1 - force * 0.9, 1 - force * 0.9
	-- reflet sur le bouton toutes les 3,2 s
	local r = (t % 3.2) / 3.2
	reflet.Offset = Vector2.new(-1 + math.min(r / 0.35, 1) * 2, 0)
	-- poussière d'or
	for _, p in poussiere do
		local y = 1 - ((t * p.v + p.p) % 1)
		p.f.Position = UDim2.fromScale(p.x + 0.01 * math.sin(t + p.p * 6), y)
		p.f.BackgroundTransparency = 1 - math.sin(y * math.pi) * 0.55
	end
end
local function lancer(oui: boolean)
	if oui and not lien then
		t0 = os.clock()
		lien = RunService.RenderStepped:Connect(animer)
	elseif not oui and lien then
		lien:Disconnect()
		lien = nil
	end
end

-- ================= État =================
local remote = ReplicatedStorage:WaitForChild(Recompenses.REMOTE) :: RemoteFunction
local remoteFavori = ReplicatedStorage:WaitForChild(Recompenses.REMOTE_FAVORI) :: RemoteEvent
local mode: string? = nil -- "favori" | "deja" | "merci"
local enCours = false
local dejaFavori = false -- d'après Roblox (vérifié une fois)
local refusEnvoye = false
local demandeOuverte = false

local function reclamee(): boolean
	return joueur:GetAttribute(Recompenses.ATTRIBUT) == true
end
local function favoriAFaire(): boolean
	if dejaFavori or joueur:GetAttribute(Recompenses.FAVORI_FAIT) == true then return false end
	return (tonumber(joueur:GetAttribute(Recompenses.FAVORI_REFUS)) or 0) < Recompenses.REFUS_MAX
end
local function decider(): string?
	if dejaFavori or joueur:GetAttribute(Recompenses.FAVORI_FAIT) == true then
		return if reclamee() then nil else "deja"
	end
	if favoriAFaire() then return "favori" end
	return nil
end
local creditee = false

local function definirBouton(texte: string, actif: boolean)
	texteBouton.Text = texte
	bouton.Active = actif
	bouton.BackgroundTransparency = if actif then 0 else 0.35
	brillance.Visible = actif
end

local function afficher(nouveau: string)
	mode = nouveau
	local avecPieces = not reclamee()
	gemme.Visible = nouveau ~= "deja"
	piece.Visible = nouveau == "deja"
	montant.Visible = nouveau == "deja"
	titre.Visible = nouveau ~= "deja"
	ligneJaime.Visible = nouveau ~= "deja"
	pastille.Visible = nouveau == "favori" and avecPieces
	textePastille.Text = "+" .. UI.milliers(Recompenses.PIECES)
	if nouveau == "deja" then
		montant.Text = "+" .. UI.milliers(Recompenses.PIECES)
		sousTitre.Text = "Merci d'avoir le jeu dans tes favoris ! Voici tes pièces d'or."
		definirBouton(if enCours then "RÉCUPÉRATION…" else "RÉCUPÉRER", not enCours)
		plusTard.Visible = false
	elseif nouveau == "favori" then
		titre.Text = "Ajoute le jeu à tes favoris"
		sousTitre.Text = if avecPieces then "Et débloque 200 pièces d'or en cadeau."
			else "Retrouve ta mine en un clic depuis ton accueil Roblox."
		definirBouton(if demandeOuverte then "…" else "AJOUTER AUX FAVORIS", not demandeOuverte)
		plusTard.Visible = true
	elseif nouveau == "merci" then
		titre.Text = "Merci, mineur"
		sousTitre.Text = if creditee then "200 pièces d'or ajoutées à ta bourse." else "Le jeu est dans tes favoris. Bonne mine !"
		definirBouton("À BIENTÔT", false)
		plusTard.Visible = false
	end
end

local function changer(nouveau: string)
	echelleEmbleme.Scale = 0.85
	TweenService:Create(echelleEmbleme, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	afficher(nouveau)
end

local function fermerApres(secondes: number)
	task.delay(secondes, function()
		if fenetre.estOuverte() then fenetre.fermerFenetre() end
	end)
end

local function reclamer()
	if enCours or reclamee() or joueur:GetAttribute("DonneesChargees") ~= true then return end
	enCours = true
	afficher("deja")
	local ok, resultat = pcall(function()
		return remote:InvokeServer()
	end)
	enCours = false
	if not ok or resultat == "attente" or resultat == "chargement" or resultat == "favori" then
		afficher("deja")
		sousTitre.Text = "Impossible de récupérer le cadeau. Réessaie dans un instant."
		UI.secouer(bouton, 6)
		return
	end
	if resultat == "creditee" then
		UI.jouer("recuperer")
		StyleBoutique.pluiePieces(groupe, Vector2.new(0.5, 0.315), 22, 40)
		sousTitre.Text = "Tes pièces sont dans ta bourse."
	end
	definirBouton("RÉCUPÉRÉ", false)
	fermerApres(2)
end

local function demanderFavori()
	if demandeOuverte then return end
	demandeOuverte = true
	afficher("favori")
	local ok = pcall(function()
		AvatarEditorService:PromptSetFavorite(Recompenses.PLACE_ACCUEIL, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		demandeOuverte = false
		afficher("favori")
		sousTitre.Text = "Tu peux l'ajouter avec l'étoile ⭐ sur la page Roblox du jeu."
	end
end
AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(resultat)
	if not demandeOuverte then return end
	demandeOuverte = false
	if resultat == Enum.AvatarPromptResult.Success then
		local avant = reclamee()
		remoteFavori:FireServer("ok")
		-- le serveur crédite les pièces : on attend son attribut (2 s au plus) pour fêter avec la pluie d'or
		local debut = os.clock()
		while not avant and not reclamee() and os.clock() - debut < 2 do
			task.wait(0.1)
		end
		creditee = not avant and reclamee()
		changer("merci")
		UI.jouer("recuperer")
		UI.gerbe(groupe, OR_CLAIR, 22, Vector2.new(0.5, 0.315))
		if creditee then StyleBoutique.pluiePieces(groupe, Vector2.new(0.5, 0.315), 24, 40) end
		fermerApres(2.8)
	elseif mode == "favori" then
		afficher("favori")
		sousTitre.Text = "Pas de souci, tu pourras le faire plus tard avec l'étoile ⭐ de la page du jeu."
	end
end)

bouton.Activated:Connect(function()
	if not bouton.Active then return end
	if mode == "deja" then
		reclamer()
	elseif mode == "favori" then
		demanderFavori()
	end
end)
plusTard.Activated:Connect(fermerFenetre)
surFermeture.Event:Connect(function()
	task.delay(0.5, function()
		if not ouverte then lancer(false) end
	end)
	-- refermée sans favori : une partie « plus tard » de plus (comptée une seule fois)
	if mode == "favori" and not refusEnvoye and favoriAFaire() then
		refusEnvoye = true
		remoteFavori:FireServer("refus")
	end
end)

-- Roblox sait peut-être déjà que le jeu est dans ses favoris (sans demande de permission ; sinon on ignore)
task.spawn(function()
	local ok, favori = pcall(function()
		return AvatarEditorService:GetFavoriteAsync(Recompenses.PLACE_ACCUEIL, Enum.AvatarItemType.Asset)
	end)
	if ok and favori == true then
		dejaFavori = true
		remoteFavori:FireServer("deja")
	end
end)

local function ouvrir(m: string)
	afficher(m)
	fenetre.ouvrir()
	lancer(true)
end

-- Studio : ouvrir la fenêtre à la main (PlayerGui, attribut « TestRecompenses » = "favori" / "deja" / "merci")
if RunService:IsStudio() then
	playerGui:GetAttributeChangedSignal("TestRecompenses"):Connect(function()
		local m = playerGui:GetAttribute("TestRecompenses")
		if type(m) == "string" then ouvrir(m) end
	end)
end

-- Un déclenchement par connexion, seulement s'il reste quelque chose à faire. Le GUI reste après une réapparition.
local ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
while type(ouverture) ~= "number" do
	joueur:GetAttributeChangedSignal(Recompenses.OUVERTURE):Wait()
	ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
end
task.delay(math.max(0, ouverture - workspace:GetServerTimeNow()), function()
	local attente = os.clock()
	while (joueur:GetAttribute("DonneesChargees") ~= true or joueur:GetAttribute(Recompenses.FAVORI_REFUS) == nil)
		and os.clock() - attente < 20 do
		task.wait(0.5)
	end
	if decider() == nil then return end
	local cadeauDuJour = playerGui:FindFirstChild("Retention")
	if cadeauDuJour then
		local changement = cadeauDuJour:GetAttributeChangedSignal("CadeauDuJourEnCours")
		while cadeauDuJour:GetAttribute("CadeauDuJourEnCours") do
			changement:Wait()
			task.wait() -- La touche Échap qui ferme le cadeau ne doit pas fermer la fenêtre.
		end
	end
	local m = decider()
	if m and not fenetre.estOuverte() then ouvrir(m) end
end)
