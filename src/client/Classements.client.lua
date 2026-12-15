--!strict
-- Classements · SCRIPT CLIENT (StarterPlayerScripts › Jeu) — fenêtre « Classements » ouverte avec E devant un des deux
-- panneaux de la place du village (invite « Voir le podium »), sur l'onglet de ce panneau.
-- Mêmes données que les deux panneaux de la place du village (Classements.server : 10 premiers de TOUS les serveurs,
-- mêlés aux valeurs en direct des joueurs du serveur), demandées par la RemoteFunction ClassementsDonnees.
--
-- Composition :
--   • deux onglets : MEILLEURS MINEURS (ruban rouge, ⛏) et PLUS PROFONDS (ruban bleu, m), comme les panneaux ;
--   • à gauche, une scène de podium (rideaux drapés, lambrequin, plancher, projecteurs qui tombent d'en haut) :
--       1re place au centre sur le socle d'or le plus haut (couronne royale sertie, faisceau doré, halo, étincelles),
--       2e à gauche sur le socle d'argent, 3e à droite sur le socle de bronze ; avatar en pied de chaque joueur,
--       ruban à son nom, grand chiffre gravé et score sur le socle ; place vide = silhouette mystère « ? » et « À PRENDRE ! » ;
--   • à droite, la liste sobre des places 4 à 10 (bois sombre, avatar en médaillon, score aligné à droite) ;
--   • en bas à droite, « TA PLACE » : rang du joueur et ce qu'il lui manque pour monter d'une place.
-- Les socles montent du plancher à l'ouverture et au changement d'onglet. Données relues toutes les 10 s fenêtre ouverte.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))

local joueur = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("ClassementsDonnees") :: RemoteFunction

local gui = Instance.new("ScreenGui")
gui.Name = "Classements"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 19
gui.Parent = joueur:WaitForChild("PlayerGui")

local BLANC = Color3.new(1, 1, 1)
local ENCRE = Color3.fromRGB(18, 10, 6)
local CREME = Color3.fromRGB(255, 246, 224)
local TITRE = Enum.Font.LuckiestGuy
local CORPS = Enum.Font.FredokaOne
local SOL = 0.955 -- haut du plancher de la scène (proportion de sa hauteur)
-- Couronne du 1er : image « couronne de nain » (assets/classement/couronne_nain.png, faite avec ForgeGUI) une fois
-- importée dans Roblox ; tant que l'identifiant est vide, la couronne dessinée en code s'affiche à la place.
local IMAGE_COURONNE = "rbxassetid://85190051534090"
-- Estrade du podium : image « estrade de nain » (assets/classement/estrade_nain.png, ForgeGUI, 1024 x 1024) ; chaque marche
-- en affiche sa part (découpe en pixels : coin haut gauche, taille). Vide = marches de métal dessinées en code.
local IMAGE_ESTRADE = "" -- estrade de nain importée : "rbxassetid://134248061045608" (remplacée par les blocs dessinés)
local DECOUPES_ESTRADE = {
	{Vector2.new(318, 208), Vector2.new(396, 690)}, -- 1re, or, au centre
	{Vector2.new(52, 332), Vector2.new(290, 536)}, -- 2e, argent, à gauche
	{Vector2.new(690, 428), Vector2.new(292, 440)}, -- 3e, bronze, à droite
}

-- métal de chaque marche : clair, moyen, sombre (dégradés de face), gemme
type Metal = {clair: Color3, moyen: Color3, sombre: Color3, gemme: Color3}
local METAUX: {Metal} = {
	{clair = Color3.fromRGB(255, 240, 160), moyen = Color3.fromRGB(242, 182, 48), sombre = Color3.fromRGB(150, 90, 18), gemme = Color3.fromRGB(230, 40, 60)},
	{clair = Color3.fromRGB(252, 254, 255), moyen = Color3.fromRGB(194, 204, 220), sombre = Color3.fromRGB(104, 114, 134), gemme = Color3.fromRGB(70, 150, 255)},
	{clair = Color3.fromRGB(250, 200, 146), moyen = Color3.fromRGB(204, 122, 62), sombre = Color3.fromRGB(108, 56, 24), gemme = Color3.fromRGB(60, 200, 110)},
}
-- place des marches : centre X, largeur, hauteur de la face, hauteur de l'avatar (proportions de la scène)
local MARCHES = {
	{x = 0.5, largeur = 0.27, hauteur = 0.45, avatar = 0.33},
	{x = 0.235, largeur = 0.24, hauteur = 0.37, avatar = 0.31},
	{x = 0.765, largeur = 0.24, hauteur = 0.33, avatar = 0.3},
}
-- ----- Thème du podium (d'après les modèles choisis) : "Or" = grotte dorée aux cristaux d'ambre, "Amethyste" =
-- grotte aux cristaux violets, "Bois" = mine en bois avec bannières et lanternes -----
local THEME = "Bois"
type Theme = {fond: {{any}}, lumiere: Color3, lumiere2: Color3, roche: Color3, rocheClair: Color3, pierre: Color3, pierreClair: Color3,
	pierreSombre: Color3, joint: Color3, cristal: {Color3}?, panneau: {Color3}, sol: Color3, solClair: Color3, lueur: Color3, bois: boolean}
local THEMES: {[string]: Theme} = {
	Or = {
		fond = {{0, Color3.fromRGB(58, 34, 22)}, {0.45, Color3.fromRGB(150, 92, 40)}, {1, Color3.fromRGB(96, 60, 30)}},
		lumiere = Color3.fromRGB(255, 226, 150), lumiere2 = Color3.fromRGB(255, 200, 120),
		roche = Color3.fromRGB(66, 48, 38), rocheClair = Color3.fromRGB(110, 84, 62),
		pierre = Color3.fromRGB(128, 120, 116), pierreClair = Color3.fromRGB(176, 168, 160), pierreSombre = Color3.fromRGB(82, 76, 74), joint = Color3.fromRGB(40, 32, 28),
		cristal = {Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 186, 60), Color3.fromRGB(196, 112, 24)},
		panneau = {Color3.fromRGB(178, 112, 52), Color3.fromRGB(110, 62, 26)},
		sol = Color3.fromRGB(96, 88, 84), solClair = Color3.fromRGB(150, 140, 130), lueur = Color3.fromRGB(255, 196, 90), bois = false,
	},
	Amethyste = {
		fond = {{0, Color3.fromRGB(34, 20, 56)}, {0.45, Color3.fromRGB(110, 70, 150)}, {1, Color3.fromRGB(52, 30, 80)}},
		lumiere = Color3.fromRGB(255, 230, 200), lumiere2 = Color3.fromRGB(210, 170, 255),
		roche = Color3.fromRGB(60, 46, 78), rocheClair = Color3.fromRGB(104, 84, 128),
		pierre = Color3.fromRGB(100, 94, 110), pierreClair = Color3.fromRGB(150, 142, 162), pierreSombre = Color3.fromRGB(62, 56, 74), joint = Color3.fromRGB(28, 20, 40),
		cristal = {Color3.fromRGB(236, 210, 255), Color3.fromRGB(170, 100, 255), Color3.fromRGB(96, 40, 180)},
		panneau = {Color3.fromRGB(150, 80, 220), Color3.fromRGB(70, 30, 130)},
		sol = Color3.fromRGB(70, 52, 96), solClair = Color3.fromRGB(110, 88, 140), lueur = Color3.fromRGB(190, 120, 255), bois = false,
	},
	Bois = {
		fond = {{0, Color3.fromRGB(60, 40, 30)}, {0.45, Color3.fromRGB(160, 110, 60)}, {1, Color3.fromRGB(90, 58, 32)}},
		lumiere = Color3.fromRGB(255, 228, 160), lumiere2 = Color3.fromRGB(255, 206, 130),
		roche = Color3.fromRGB(92, 60, 36), rocheClair = Color3.fromRGB(140, 94, 56),
		pierre = Color3.fromRGB(150, 94, 52), pierreClair = Color3.fromRGB(196, 136, 80), pierreSombre = Color3.fromRGB(98, 58, 30), joint = Color3.fromRGB(48, 28, 14),
		cristal = nil,
		panneau = {Color3.fromRGB(168, 108, 58), Color3.fromRGB(104, 62, 30)},
		sol = Color3.fromRGB(128, 80, 44), solClair = Color3.fromRGB(176, 120, 70), lueur = Color3.fromRGB(255, 190, 90), bois = true,
	},
}
local T = THEMES[THEME]
local STATS = {
	{cle = "Minerais", titre = "MEILLEURS MINEURS", unite = " ⛏", ruban = Color3.fromRGB(176, 36, 46), icone = "⛏"},
	{cle = "Profondeur", titre = "PLUS PROFONDS", unite = " m", ruban = Color3.fromRGB(40, 92, 190), icone = "⬇"},
}

-- ================= Petits outils =================
local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function degrade(cles: {{any}}, rotation: number?): UIGradient
	local k = {}
	for _, c in cles do
		table.insert(k, ColorSequenceKeypoint.new(c[1], c[2]))
	end
	return creer("UIGradient", {Rotation = rotation or 90, Color = ColorSequence.new(k)})
end
local function transparence(cles: {{number}}, rotation: number?): UIGradient
	local k = {}
	for _, c in cles do
		table.insert(k, NumberSequenceKeypoint.new(c[1], c[2]))
	end
	return creer("UIGradient", {Rotation = rotation or 90, Transparency = NumberSequence.new(k)})
end
local function metal(m: Metal, rotation: number?): UIGradient
	return degrade({{0, m.clair}, {0.45, m.moyen}, {1, m.sombre}}, rotation)
end
-- aplats de couleur à bords nets (ombrage « dessin animé » des icônes du jeu) : {{fin, couleur}, ...} dans l'ordre
local function aplats(bandes: {{any}}, rotation: number?): UIGradient
	local cles = {}
	local debut = 0
	for i, b in bandes do
		table.insert(cles, {debut, b[2]})
		table.insert(cles, {if i == #bandes then 1 else b[1] - 0.002, b[2]})
		debut = b[1]
	end
	return degrade(cles, rotation)
end
-- texte à taille automatique bornée, contour d'encre facultatif
local function texte(props: {[string]: any}, maxi: number, contour: number?): TextLabel
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.Font = props.Font or TITRE
	props.TextColor3 = props.TextColor3 or CREME
	local l = creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = maxi, MinTextSize = 8})})
	if contour then
		creer("UIStroke", {Thickness = contour, Color = ENCRE, LineJoinMode = Enum.LineJoinMode.Round, Parent = l})
	end
	return l
end
local function milliers(n: number): string
	local s = tostring(math.floor(n))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end
-- pseudo trop long : coupé proprement (les pseudos Roblox vont jusqu'à 20 caractères)
local function abreger(nom: string, maxi: number): string
	local n = utf8.len(nom) or #nom
	if n <= maxi then return nom end
	local fin = utf8.offset(nom, maxi) or (maxi + 1)
	return string.sub(nom, 1, fin - 1) .. "…"
end
local function remplir(modele: string, ...: string): string
	local valeurs = {...}
	return (string.gsub(Langue.t(modele), "{(%d)}", function(i)
		return valeurs[tonumber(i) :: number] or ""
	end))
end

-- Boucles infinies (rayons, reflets, étincelles) : jouées seulement fenêtre ouverte
local boucles: {Tween} = {}
local function boucle(o: Instance, info: TweenInfo, props: {[string]: any})
	UI.boucle(o, info, props, boucles)
end
local function infini(d: number, style: Enum.EasingStyle?, aller: boolean?, delai: number?): TweenInfo
	return TweenInfo.new(d, style or Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, aller == true, delai or 0)
end

-- Étincelle à quatre branches qui scintille (boucle)
local function etincelle(parent: Instance, position: UDim2, taille: number, couleur: Color3, zindex: number, delai: number)
	local e = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromScale(taille, taille),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = zindex, Parent = parent})
	for _, rot in {0, 90} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 1),
			Rotation = rot, BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = zindex, Parent = e},
			{coin(0.5), transparence({{0, 1}, {0.5, 0}, {1, 1}})})
	end
	local echelle = creer("UIScale", {Scale = 0.2, Parent = e})
	boucle(echelle, infini(1.1, Enum.EasingStyle.Sine, true, delai), {Scale = 1})
	boucle(e, infini(4, Enum.EasingStyle.Linear, false, delai), {Rotation = 360})
end

-- pierre précieuse taillée : dégradé clair → sombre, contour d'encre, petit éclat blanc en haut à gauche
local function gemme(parent: Instance, position: UDim2, taille: UDim2, clair: Color3, sombre: Color3, zindex: number, losange: boolean?)
	local g = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = taille, SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Rotation = if losange then 45 else 0, BackgroundColor3 = BLANC, ZIndex = zindex, Parent = parent},
		{coin(if losange then 0.18 else 0.5), trait(ENCRE, 1.5), degrade({{0, clair}, {0.55, clair:Lerp(sombre, 0.55)}, {1, sombre}}, 45)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.34, 0.32), Size = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = BLANC,
		BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = zindex + 1, Parent = g}, {coin(0.5)})
	return g
end

-- Couronne royale dessinée en code (aucun glyphe, aucune image) : coiffe de velours, arches d'or, cinq fleurons
-- sertis (émeraude, saphir, rubis) coiffés de perles, bandeau ciselé avec rubis ovale et saphirs ; un reflet balaie
-- l'or, deux étincelles brillent, et la couronne flotte en se balançant doucement.
local RUBIS = {Color3.fromRGB(255, 130, 150), Color3.fromRGB(150, 6, 36)}
local SAPHIR = {Color3.fromRGB(150, 200, 255), Color3.fromRGB(20, 50, 160)}
local EMERAUDE = {Color3.fromRGB(150, 255, 180), Color3.fromRGB(10, 110, 60)}
local function couronne(parent: Instance, position: UDim2, taille: UDim2, zindex: number): Frame
	local orC = METAUX[1]
	local c = creer("Frame", {Name = "Couronne", AnchorPoint = Vector2.new(0.5, 1), Position = position, Size = taille, Rotation = -4,
		BackgroundTransparency = 1, ZIndex = zindex, Parent = parent}, {creer("UIAspectRatioConstraint", {AspectRatio = 1.25})})
	-- lueur dorée derrière (disques empilés, bords fondus)
	for i, t in {1.75, 1.3, 0.9} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(t, t),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = Color3.fromRGB(255, 214, 120), BackgroundTransparency = 0.55 + i * 0.05,
			ZIndex = zindex, Parent = c}, {coin(0.5), transparence({{0, 1}, {0.5, 0.2}, {1, 1}}, 0)})
	end
	-- coiffe de velours rouge (visible entre les arches)
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(0.78, 0.5), BackgroundColor3 = BLANC,
		ZIndex = zindex + 1, Parent = c}, {coin(0.5), trait(ENCRE, 2), degrade({{0, Color3.fromRGB(214, 44, 64)}, {1, Color3.fromRGB(96, 8, 26)}})})
	-- arches d'or entre les fleurons (anneaux dont la moitié basse passe derrière le bandeau)
	for _, x in {0.2, 0.4, 0.6, 0.8} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.7), Size = UDim2.fromScale(0.22, 0.22),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, ZIndex = zindex + 2, Parent = c},
			{coin(0.5), creer("UIStroke", {Color = ENCRE, Thickness = 6})})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.7), Size = UDim2.fromScale(0.22, 0.22),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, ZIndex = zindex + 3, Parent = c},
			{coin(0.5), creer("UIStroke", {Color = orC.moyen:Lerp(BLANC, 0.2), Thickness = 3})})
	end
	-- cinq fleurons : tige d'or, losange serti d'une pierre, perle au sommet (le central est le plus haut)
	local FLEURONS = {
		{x = 0.1, haut = 0.38, s = 0.1, pierre = EMERAUDE}, {x = 0.3, haut = 0.25, s = 0.11, pierre = SAPHIR},
		{x = 0.5, haut = 0.12, s = 0.14, pierre = RUBIS}, {x = 0.7, haut = 0.25, s = 0.11, pierre = SAPHIR}, {x = 0.9, haut = 0.38, s = 0.1, pierre = EMERAUDE},
	}
	for _, f in FLEURONS do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(f.x, 0.72), Size = UDim2.fromScale(0.06, 0.72 - f.haut), BackgroundColor3 = BLANC,
			ZIndex = zindex + 4, Parent = c}, {coin(0.5), trait(ENCRE, 2), degrade({{0, orC.sombre}, {0.5, orC.clair}, {1, orC.sombre}}, 0)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(f.x, f.haut), Size = UDim2.fromScale(f.s, f.s), Rotation = 45,
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = BLANC, ZIndex = zindex + 5, Parent = c}, {coin(0.15), trait(ENCRE, 2), metal(orC, 45)})
		local demi = f.s * 0.884 -- demi-diagonale du losange, en hauteur de couronne
		gemme(c, UDim2.fromScale(f.x, f.haut), UDim2.fromScale(f.s * 0.8, f.s * 0.8), f.pierre[1], f.pierre[2], zindex + 6, true)
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(f.x, f.haut - demi - 0.035), Size = UDim2.fromScale(0.075, 0.075),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = BLANC, ZIndex = zindex + 6, Parent = c},
			{coin(0.5), trait(ENCRE, 1.5), degrade({{0, BLANC}, {0.6, Color3.fromRGB(240, 232, 250)}, {1, Color3.fromRGB(176, 164, 200)}}, 45)})
	end
	-- bandeau d'or ciselé : filets sombres en haut et en bas, rubis ovale au centre, saphirs et émeraudes
	local bandeau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.98), Size = UDim2.fromScale(0.96, 0.34),
		BackgroundColor3 = BLANC, ZIndex = zindex + 7, Parent = c}, {coin(0.22), trait(ENCRE, 2.5), degrade({{0, orC.clair}, {0.45, orC.moyen}, {1, orC.sombre}})})
	for _, y in {0.14, 0.86} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.94, 0.07), BackgroundColor3 = orC.sombre,
			BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = zindex + 8, Parent = bandeau})
	end
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.19, 0.66), BackgroundColor3 = BLANC,
		ZIndex = zindex + 9, Parent = bandeau}, {coin(0.5), trait(ENCRE, 2), degrade({{0, RUBIS[1]}, {0.5, Color3.fromRGB(220, 30, 66)}, {1, RUBIS[2]}}, 45)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.465, 0.36), Size = UDim2.fromScale(0.05, 0.18), BackgroundColor3 = BLANC,
		BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = zindex + 10, Parent = bandeau}, {coin(0.5)})
	for _, x in {0.27, 0.73} do
		gemme(bandeau, UDim2.fromScale(x, 0.5), UDim2.fromScale(0.5, 0.5), SAPHIR[1], SAPHIR[2], zindex + 9)
	end
	for _, x in {0.08, 0.92} do
		gemme(bandeau, UDim2.fromScale(x, 0.5), UDim2.fromScale(0.34, 0.34), EMERAUDE[1], EMERAUDE[2], zindex + 9, true)
	end
	-- reflet qui balaie le bandeau de temps en temps
	local reflet = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = zindex + 11, Parent = bandeau}, {coin(0.22)})
	local gReflet = transparence({{0, 1}, {0.4, 1}, {0.5, 0.25}, {0.6, 1}, {1, 1}}, 25)
	gReflet.Offset = Vector2.new(-1, 0)
	gReflet.Parent = reflet
	boucle(gReflet, infini(1.4, Enum.EasingStyle.Quad, false, 1.6), {Offset = Vector2.new(1, 0)})
	-- éclats sur la perle centrale et un fleuron
	etincelle(c, UDim2.fromScale(0.5, 0.02), 0.32, Color3.fromRGB(255, 250, 220), zindex + 12, 0)
	etincelle(c, UDim2.fromScale(0.86, 0.3), 0.22, Color3.fromRGB(255, 244, 200), zindex + 12, 0.7)
	-- flotte et se balance
	boucle(c, infini(1.8, Enum.EasingStyle.Sine, true), {Position = position - UDim2.fromScale(0, 0.012)})
	boucle(c, infini(2.6, Enum.EasingStyle.Sine, true), {Rotation = 4})
	return c
end

-- ================= Fenêtre =================
local F = StyleNain.fenetre(gui, {nom = "Classements", titre = "Classements", max = Vector2.new(1080, 640), taille = Vector2.new(0.86, 0.8)})
F.titre.Font = TITRE
local contenu = F.contenu

-- ----- Onglets -----
type Onglet = {bouton: TextButton, fond: Frame, libelle: TextLabel}
local onglets: {Onglet} = {}
local statActive = 1
for i, s in STATS do
	local b = creer("TextButton", {Name = "Onglet" .. s.cle, Text = "", AutoButtonColor = false, Position = UDim2.fromScale(0.015 + (i - 1) * 0.2, 0.018),
		Size = UDim2.fromScale(0.19, 0.085), BackgroundTransparency = 1, ZIndex = 6, Parent = contenu})
	local fond = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = s.ruban, ZIndex = 6, Parent = b},
		{coin(0.25), trait(ENCRE, 3), degrade({{0, BLANC}, {1, Color3.fromRGB(140, 140, 140)}})})
	local libelle = texte({Text = s.icone .. "  " .. Langue.t(s.titre), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromScale(0.9, 0.62), ZIndex = 7, Parent = fond}, 22, 2)
	libelle:SetAttribute("PasTraduire", true) -- icône + titre traduit à la main (majOnglets)
	UI.reactif(b, 1.04)
	onglets[i] = {bouton = b, fond = fond, libelle = libelle}
end
texte({Text = "TOUS LES SERVEURS · MIS À JOUR TOUTES LES 30 S", Font = CORPS, TextColor3 = Color3.fromRGB(255, 226, 170),
	TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.985, 0.035),
	Size = UDim2.fromScale(0.42, 0.05), ZIndex = 6, Parent = contenu}, 18, 1.5)

-- ----- Scène du podium -----
local scene = creer("Frame", {Name = "Podium", Position = UDim2.fromScale(0.015, 0.125), Size = UDim2.fromScale(0.585, 0.855),
	BackgroundColor3 = BLANC, ClipsDescendants = true, ZIndex = 4, Parent = contenu}, {coin(0.025), trait(ENCRE, 3),
	degrade(T.fond)})
StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8),
	BackgroundTransparency = 1, ZIndex = 40, Parent = scene}, {coin(0.02)}), 2)
-- voile sombre en haut de la scène : fait ressortir les faisceaux
creer("Frame", {Size = UDim2.fromScale(1, 0.7), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5, Parent = scene},
	{transparence({{0, 0.35}, {1, 1}})})
-- ----- Projecteurs : la lumière tombe d'en haut sur chaque marche (comme le faisceau des minerais rares) -----
-- Un faisceau = un éventail de bandes très transparentes parties du même point : leur superposition donne un cône
-- doux, plus dense au centre, qui s'efface en descendant. L'éventail se balance lentement, chaque bande « respire »
-- à son rythme, et des poussières dorées descendent dans la lumière. CanvasGroup : tout reste découpé dans la scène.
local lumiere = creer("CanvasGroup", {Name = "Lumiere", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6, Parent = scene})
local function projecteur(source: Vector2, angle: number, couleur: Color3, bandes: number, ouverture: number, largeur: number, force: number, periode: number)
	-- pivot centré sur la source, deux fois la scène : ses bandes tournent autour de la source
	local pivot = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(source.X, source.Y), Size = UDim2.fromScale(2, 2),
		Rotation = angle - 2, BackgroundTransparency = 1, ZIndex = 6, Parent = lumiere})
	for i = 1, bandes do
		local t = (i - 1) / (bandes - 1) * 2 - 1 -- -1 → 1
		-- bande deux fois plus longue que le faisceau : sa moitié haute (au-dessus de la source) est invisible
		local bande = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(largeur * (1 - 0.4 * math.abs(t)), 1), Rotation = t * ouverture, BackgroundColor3 = couleur,
			BackgroundTransparency = 1 - force, BorderSizePixel = 0, ZIndex = 6, Parent = pivot},
			{transparence({{0, 1}, {0.499, 1}, {0.5, 0.1}, {0.6, 0.3}, {0.82, 0.75}, {1, 1}})})
		boucle(bande, infini(2 + (i % 3) * 0.8, Enum.EasingStyle.Sine, true, i * 0.21), {BackgroundTransparency = 1 - force * 0.5})
	end
	boucle(pivot, infini(periode, Enum.EasingStyle.Sine, true), {Rotation = angle + 2})
end
projecteur(Vector2.new(0.5, 0.06), 0, T.lumiere, 9, 10, 0.05, 0.2, 6)
projecteur(Vector2.new(0.1, 0.12), -14, T.lumiere2, 5, 6, 0.035, 0.15, 7.5)
projecteur(Vector2.new(0.9, 0.12), 14, T.lumiere2, 5, 6, 0.035, 0.15, 8.5)
-- poussières dorées qui descendent dans le faisceau central
for i = 1, 14 do
	local x = 0.42 + math.random() * 0.16
	local duree = 5 + math.random() * 3
	local delai = math.random() * 5
	local taille = 0.007 + math.random() * 0.007
	local p = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.16), Size = UDim2.fromScale(taille, taille),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(255, 240, 190), BackgroundTransparency = 0.15,
		BorderSizePixel = 0, ZIndex = 7, Parent = lumiere}, {coin(0.5)})
	boucle(p, infini(duree, Enum.EasingStyle.Linear, false, delai), {Position = UDim2.fromScale(x + (if i % 2 == 0 then 0.03 else -0.03), 0.66)})
	boucle(p, infini(duree, Enum.EasingStyle.Quad, false, delai), {BackgroundTransparency = 1})
end

-- ----- Décor de fond du thème : parois de roche et cristaux lumineux, ou poutres, bannières et lanternes -----
local OR = METAUX[1]
local function cristal(position: UDim2, hauteur: number, rotation: number, zindex: number)
	local couleurs = T.cristal :: {Color3}
	local c = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = position, Size = UDim2.fromScale(hauteur * 0.3, hauteur),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = rotation, BackgroundColor3 = BLANC, ZIndex = zindex, Parent = scene},
		{creer("UICorner", {CornerRadius = UDim.new(0.45, 0)}), trait(ENCRE, 2.5), aplats({{0.3, couleurs[1]}, {0.68, couleurs[2]}, {1, couleurs[3]}}, 0)})
	creer("Frame", {Position = UDim2.fromScale(0.2, 0.14), Size = UDim2.fromScale(0.14, 0.45), BackgroundColor3 = BLANC, BackgroundTransparency = 0.15,
		BorderSizePixel = 0, ZIndex = zindex, Parent = c}, {coin(0.5)})
end
local function lueur(position: UDim2, taille: number, couleur: Color3, zindex: number)
	local l = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromScale(taille, taille), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = couleur, BackgroundTransparency = 0.45, ZIndex = zindex, Parent = scene}, {coin(0.5), transparence({{0, 1}, {0.5, 0.2}, {1, 1}}, 0)})
	boucle(l, infini(1.8, Enum.EasingStyle.Sine, true, math.random() * 2), {BackgroundTransparency = 0.7})
end
-- parois de roche de chaque côté (ou montants de bois), avec un rebord éclairé
for _, cote in {0, 1} do
	local dedans = if cote == 0 then 1 else -1
	if T.bois then
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(cote + dedans * 0.035, 0), Size = UDim2.fromScale(0.045, 1), BackgroundColor3 = BLANC,
			ZIndex = 8, Parent = scene}, {trait(ENCRE, 3), aplats({{0.3, T.pierreClair}, {0.75, T.pierre}, {1, T.pierreSombre}}, 0)})
	else
		for k, p in {{0.0, -0.05, 0.09, 0.5}, {0.0, 0.4, 0.12, 0.3}, {0.0, 0.66, 0.08, 0.3}, {0.06, 0.02, 0.06, 0.16}} do
			creer("Frame", {AnchorPoint = Vector2.new(cote, 0), Position = UDim2.fromScale(cote + dedans * p[1], p[2]), Size = UDim2.fromScale(p[3], p[4]),
				BackgroundColor3 = BLANC, ZIndex = 8 + k % 2, Parent = scene}, {coin(0.3), trait(ENCRE, 3),
				aplats(if cote == 0 then {{0.75, T.roche}, {1, T.rocheClair}} else {{0.25, T.rocheClair}, {1, T.roche}}, 0)})
		end
	end
end
if T.bois then
	-- poutre du haut, bannières rouges aux pioches croisées, lanternes allumées
	creer("Frame", {Position = UDim2.fromScale(0, 0.05), Size = UDim2.fromScale(1, 0.05), BackgroundColor3 = BLANC, ZIndex = 9, Parent = scene},
		{trait(ENCRE, 3), aplats({{0.35, T.pierreClair}, {0.75, T.pierre}, {1, T.pierreSombre}}, 90)})
	for _, x in {0.11, 0.89} do
		local banniere = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.09), Size = UDim2.fromScale(0.085, 0.34), BackgroundColor3 = BLANC,
			ZIndex = 9, Parent = scene}, {coin(0.08), trait(ENCRE, 3), aplats({{0.25, Color3.fromRGB(214, 70, 50)}, {0.8, Color3.fromRGB(176, 46, 34)}, {1, Color3.fromRGB(120, 28, 22)}}, 0)})
		creer("Frame", {Size = UDim2.fromScale(1, 0.06), BackgroundColor3 = OR.moyen, ZIndex = 9, Parent = banniere}, {trait(ENCRE, 2)})
		for _, r in {40, -40} do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.12, 0.5), Rotation = r,
				BackgroundColor3 = OR.clair, ZIndex = 10, Parent = banniere}, {coin(0.5), trait(ENCRE, 2)})
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + (if r > 0 then -0.2 else 0.2), 0.28), Size = UDim2.fromScale(0.55, 0.07),
				Rotation = -r * 0.6, BackgroundColor3 = Color3.fromRGB(190, 190, 200), ZIndex = 10, Parent = banniere}, {coin(0.5), trait(ENCRE, 2)})
		end
	end
	for _, x in {0.22, 0.78} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.1), Size = UDim2.new(0, 3, 0.05, 0), BackgroundColor3 = ENCRE, BorderSizePixel = 0,
			ZIndex = 9, Parent = scene})
		lueur(UDim2.fromScale(x, 0.19), 0.2, T.lueur, 9)
		local lanterne = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.15), Size = UDim2.fromScale(0.05, 0.08),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(255, 214, 110), ZIndex = 10, Parent = scene}, {coin(0.25), trait(ENCRE, 3)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.45, 0.5), BackgroundColor3 = Color3.fromRGB(255, 250, 220),
			BorderSizePixel = 0, ZIndex = 10, Parent = lanterne}, {coin(0.5)})
		for _, y in {0, 1} do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, y), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(1.2, 0.16), BackgroundColor3 = Color3.fromRGB(60, 56, 62),
				ZIndex = 11, Parent = lanterne}, {coin(0.3), trait(ENCRE, 2)})
		end
	end
else
	-- amas de cristaux lumineux de chaque côté des marches, éclats et lueurs
	for _, cote in {0, 1} do
		local s = if cote == 0 then 1 else -1
		local x = cote + s * 0.065
		lueur(UDim2.fromScale(x, SOL - 0.12), 0.34, (T.cristal :: {Color3})[2], 9)
		cristal(UDim2.fromScale(x - s * 0.02, SOL + 0.02), 0.26, s * -10, 36)
		cristal(UDim2.fromScale(x + s * 0.03, SOL + 0.02), 0.17, s * 18, 36)
		cristal(UDim2.fromScale(x - s * 0.055, SOL + 0.02), 0.12, s * -30, 36)
	end
	if THEME == "Amethyste" then
		-- rochers flottants et petits cristaux suspendus en haut de la grotte
		for _, p in {{0.08, 0.1, 0.06}, {0.9, 0.14, 0.07}, {0.72, 0.05, 0.04}} do
			local r = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(p[3] * 1.6, p[3]),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = BLANC, ZIndex = 9, Parent = scene}, {coin(0.35), trait(ENCRE, 2.5),
				aplats({{0.3, T.rocheClair}, {1, T.roche}}, 90)})
			boucle(r, infini(2.5 + p[1], Enum.EasingStyle.Sine, true), {Position = UDim2.fromScale(p[1], p[2] + 0.012)})
		end
	end
end
for i = 1, 6 do
	etincelle(scene, UDim2.fromScale(0.1 + (i * 0.37) % 0.8, 0.12 + (i * 0.23) % 0.4), 0.035, if T.cristal then (T.cristal :: {Color3})[1] else BLANC, 11, i * 0.5)
end
-- sol du thème (par-dessus les marches : elles en sortent en montant) : dalles de pierre aux joints lumineux, ou planches
local plancher = creer("Frame", {Name = "Plancher", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(0, SOL), Size = UDim2.fromScale(1, 1 - SOL + 0.01),
	BackgroundColor3 = if T.bois then T.joint else T.lueur:Lerp(T.joint, 0.55), BorderSizePixel = 0, ZIndex = 34, Parent = scene})
local NB_DALLES = if T.bois then 5 else 10
for i = 0, NB_DALLES - 1 do
	creer("Frame", {Position = UDim2.new(i / NB_DALLES, 2, 0, 3), Size = UDim2.new(1 / NB_DALLES, -4, 1, 0), BackgroundColor3 = BLANC, ZIndex = 34, Parent = plancher},
		{coin(0.2), trait(ENCRE, 2.5), aplats({{0.3, T.solClair}, {1, T.sol}}, 90)})
end

-- ----- Les trois marches -----
type Marche = {groupe: Frame, avatar: ImageLabel, vide: Frame, nom: TextLabel, score: TextLabel, toi: TextLabel, halo: Frame}
local marches: {Marche} = {}
for rang, m in MARCHES do
	local met = METAUX[rang]
	local z = if rang == 1 then 20 else 12 -- la 1re place passe devant ses voisines
	local groupe = creer("Frame", {Name = "Place" .. rang, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z, Parent = scene})
	local haut = SOL - m.hauteur
	-- halo de métal derrière le joueur
	local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(m.x, haut - m.avatar * 0.5), Size = UDim2.fromScale(m.avatar * 0.95, m.avatar * 0.95),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = met.clair, BackgroundTransparency = 0.6, ZIndex = z, Parent = groupe},
		{coin(0.5), transparence({{0, 1}, {0.5, 0.25}, {1, 1}}, 0)})
	if rang == 1 then
		boucle(halo, infini(1.6, Enum.EasingStyle.Sine, true), {BackgroundTransparency = 0.35})
	end
	-- avatar en pied, debout sur la marche
	local avatar = creer("ImageLabel", {Name = "Avatar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(m.x, haut + 0.012),
		Size = UDim2.fromScale(m.avatar, m.avatar), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Image = "",
		ScaleType = Enum.ScaleType.Fit, ZIndex = z + 1, Parent = groupe})
	creer("UIAspectRatioConstraint", {AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height, Parent = avatar})
	-- place libre : silhouette mystère dans le métal de la marche, grand « ? » qui palpite au-dessus de la tête
	local vide = creer("Frame", {Name = "Vide", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(m.x, haut + 0.01),
		Size = UDim2.fromScale(m.avatar * 0.7, m.avatar * 0.7), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1,
		ZIndex = z + 1, Parent = groupe})
	local ombre = met.sombre:Lerp(ENCRE, 0.45)
	for _, p in {{pos = UDim2.fromScale(0.5, 1.04), taille = UDim2.fromScale(0.86, 0.5), rel = Enum.SizeConstraint.RelativeXY},
		{pos = UDim2.fromScale(0.5, 0.58), taille = UDim2.fromScale(0.44, 0.44), rel = Enum.SizeConstraint.RelativeXX}} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = p.pos, Size = p.taille, SizeConstraint = p.rel, BackgroundColor3 = BLANC,
			BackgroundTransparency = 0.12, ZIndex = z + 1, Parent = vide},
			{coin(0.5), creer("UIStroke", {Color = met.moyen, Thickness = 2.5, Transparency = 0.15}), degrade({{0, ombre:Lerp(met.moyen, 0.35)}, {1, ombre}})})
	end
	local question = texte({Name = "Question", Text = "?", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.42, 0.4),
		TextColor3 = BLANC, ZIndex = z + 2, Parent = vide}, 80, 3)
	question:SetAttribute("PasTraduire", true)
	metal(met).Parent = question
	local pulse = creer("UIScale", {Scale = 0.9, Parent = question})
	boucle(pulse, infini(1.1, Enum.EasingStyle.Sine, true, rang * 0.3), {Scale = 1.1})
	if rang == 1 then
		if IMAGE_COURONNE ~= "" then
			-- couronne de nain (image) : lueur derrière, flotte et se balance
			local pos = UDim2.fromScale(m.x, haut - m.avatar * 0.8)
			local img = creer("ImageLabel", {Name = "Couronne", AnchorPoint = Vector2.new(0.5, 1), Position = pos, Size = UDim2.fromScale(0.15, 0.15),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Image = IMAGE_COURONNE, ScaleType = Enum.ScaleType.Fit,
				Rotation = -4, ZIndex = z + 4, Parent = groupe})
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = pos - UDim2.fromScale(0, 0.07), Size = UDim2.fromScale(0.22, 0.22),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(255, 190, 90), BackgroundTransparency = 0.55,
				ZIndex = z + 3, Parent = groupe},
				{coin(0.5), transparence({{0, 1}, {0.5, 0.15}, {1, 1}}, 0)})
			boucle(img, infini(1.8, Enum.EasingStyle.Sine, true), {Position = pos - UDim2.fromScale(0, 0.012)})
			boucle(img, infini(2.6, Enum.EasingStyle.Sine, true), {Rotation = 4})
		else
			couronne(groupe, UDim2.fromScale(m.x, haut - m.avatar * 0.85), UDim2.fromScale(0.12, 0.12), z + 3)
		end
		for i, p in {{-0.14, 0.16}, {0.15, 0.24}, {-0.11, 0.34}} do
			etincelle(groupe, UDim2.fromScale(m.x + p[1], haut - m.avatar + p[2]), 0.045, Color3.fromRGB(255, 244, 200), z + 4, i * 0.45)
		end
	else
		etincelle(groupe, UDim2.fromScale(m.x + 0.09, haut - m.avatar + 0.08), 0.035, met.clair, z + 4, rang * 0.6)
	end
	-- face de la marche : sa part de l'image d'estrade (IMAGE_ESTRADE) si elle est réglée,
	-- sinon estrade royale dessinée en code
	local face: GuiObject
	-- plaque du score : en bas de la face, juste au-dessus de la plinthe et du plancher (sinon ils la cachent)
	local plaqueBas = 1 - 0.042 / m.hauteur
	local plaqueH = 0.072 / m.hauteur
	if IMAGE_ESTRADE ~= "" then
		local d = DECOUPES_ESTRADE[rang]
		face = creer("ImageLabel", {Name = "Face", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(m.x, SOL + 0.012),
			Size = UDim2.fromScale(m.largeur, m.hauteur), BackgroundTransparency = 1, Image = IMAGE_ESTRADE, ImageRectOffset = d[1],
			ImageRectSize = d[2], ScaleType = Enum.ScaleType.Stretch, ZIndex = z + 2, Parent = groupe})
	else
		-- marche en pierres taillées (ou en planches cerclées de fer pour le thème Bois), d'après les modèles choisis :
		-- rebord épais cerclé du métal du rang, panneau encadré d'or derrière le médaillon du 1er, médaillon cerclé de
		-- métal (lauriers d'or pour le 1er), plaque du score sombre bordée d'or
		face = creer("Frame", {Name = "Face", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(m.x, SOL + 0.01),
			Size = UDim2.fromScale(m.largeur, m.hauteur), BackgroundColor3 = T.joint, ClipsDescendants = true, ZIndex = z + 2, Parent = groupe},
			{coin(0.03), trait(ENCRE, 3.5)})
		local hRang = 0.062 / m.hauteur -- hauteur d'une assise ou d'une planche (proportion de la face)
		local r = 0
		local y = 0
		while y < 1 do
			if T.bois then
				local planche = creer("Frame", {Position = UDim2.new(0, 0, y, 1), Size = UDim2.new(1, 0, hRang, -2), BackgroundColor3 = BLANC, ZIndex = z + 2, Parent = face},
					{trait(ENCRE, 2), aplats({{0.25, T.pierreClair}, {0.8, T.pierre:Lerp(T.pierreSombre, (r % 3) * 0.15)}, {1, T.pierreSombre}}, 90)})
				creer("Frame", {Position = UDim2.fromScale(0.15 + (r % 3) * 0.18, 0.5), Size = UDim2.new(0.28, 0, 0, 2), BackgroundColor3 = T.pierreSombre,
					BorderSizePixel = 0, ZIndex = z + 2, Parent = planche})
			else
				local x = if r % 2 == 0 then 0 else -0.16
				local k = 0
				while x < 1 do
					local l = 0.3 + ((r * 7 + k * 3) % 4) * 0.05
					creer("Frame", {Position = UDim2.new(x, 2, y, 2), Size = UDim2.new(l, -4, hRang, -4), BackgroundColor3 = BLANC, ZIndex = z + 2, Parent = face},
						{coin(0.2), trait(ENCRE, 2), aplats({{0.24, T.pierreClair}, {0.8, T.pierre:Lerp(T.pierreSombre, ((r + k) % 3) * 0.2)}, {1, T.pierreSombre}}, 90)})
					x += l
					k += 1
				end
			end
			y += hRang
			r += 1
		end
		if T.bois then
			-- cerclage de fer aux deux coins, rivets
			for _, x in {0, 1} do
				local fer = creer("Frame", {AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(0.09, 1), BackgroundColor3 = BLANC,
					ZIndex = z + 3, Parent = face}, {trait(ENCRE, 2), aplats({{0.4, Color3.fromRGB(150, 146, 152)}, {1, Color3.fromRGB(80, 76, 84)}}, 0)})
				for _, yy in {0.2, 0.5, 0.8} do
					creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, yy), Size = UDim2.fromScale(0.5, 0.5), SizeConstraint = Enum.SizeConstraint.RelativeXX,
						BackgroundColor3 = Color3.fromRGB(200, 196, 204), ZIndex = z + 3, Parent = fer}, {coin(0.5), trait(ENCRE, 1.5)})
				end
			end
		end
		local debut = math.min(0.4, 0.1 / m.hauteur) -- sous la plaque au nom
		local hautMed, basMed = debut + 0.03, plaqueBas - plaqueH - 0.025
		local dispo = basMed - hautMed
		-- panneau encadré d'or derrière le médaillon du 1er (bronze, améthyste ou bois selon le thème)
		if rang == 1 then
			local cadre = creer("Frame", {Name = "Panneau", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, debut - 0.01),
				Size = UDim2.fromScale(0.86, basMed - debut + 0.03), BackgroundColor3 = BLANC, ZIndex = z + 4, Parent = face},
				{coin(0.06), trait(ENCRE, 3), aplats({{0.5, OR.clair}, {1, OR.moyen}}, 45)})
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = BLANC,
				ZIndex = z + 4, Parent = cadre}, {coin(0.05), trait(ENCRE, 2), aplats({{0.5, T.panneau[1]}, {1, T.panneau[2]}}, 90)})
		end
		-- médaillon : anneau de métal en aplats, cœur sombre, gros chiffre
		local med = creer("Frame", {Name = "Medaillon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, hautMed + dispo / 2),
			Size = UDim2.fromScale(dispo * (if rang == 1 then 0.82 else 0.95), dispo * (if rang == 1 then 0.82 else 0.95)), SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = BLANC, ZIndex = z + 6, Parent = face}, {coin(0.5), trait(ENCRE, 3.5), aplats({{0.55, met.clair}, {1, met.moyen}}, 45)})
		if rang == 1 then
			-- couronne de lauriers d'or autour du médaillon
			for _, cote in {-1, 1} do
				for k = 0, 4 do
					local a = math.rad(90 + cote * (50 + k * 27))
					creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.6 * math.cos(a), 0.5 + 0.6 * math.sin(a)),
						Size = UDim2.fromScale(0.22, 0.1), Rotation = math.deg(a) + 90 + cote * 30, BackgroundColor3 = BLANC, ZIndex = z + 6, Parent = med},
						{coin(0.5), trait(ENCRE, 1.5), aplats({{0.5, OR.clair}, {1, OR.moyen}}, 90)})
				end
			end
		end
		local fondMed = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74),
			BackgroundColor3 = Color3.fromRGB(40, 26, 20), ZIndex = z + 7, Parent = med}, {coin(0.5), trait(ENCRE, 2.5)})
		local chiffre = texte({Text = tostring(rang), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.9, 0.9),
			TextColor3 = if rang == 1 then OR.clair else BLANC, ZIndex = z + 9, Parent = fondMed}, if rang == 1 then 90 else 70, 3)
		chiffre:SetAttribute("PasTraduire", true)
		etincelle(groupe, UDim2.fromScale(m.x + m.largeur * 0.38, haut + 0.1), 0.045, BLANC, z + 9, rang * 0.7)
		-- rebord épais de la marche, cerclé du métal du rang
		local dessus = creer("Frame", {Name = "Dessus", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(m.x, haut + 0.03), Size = UDim2.fromScale(m.largeur * 1.08, 0.05),
			BackgroundColor3 = BLANC, ZIndex = z + 4, Parent = groupe}, {coin(0.15), trait(ENCRE, 3.5), aplats({{0.4, T.pierreClair}, {1, T.pierre}}, 90)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 0.32), BackgroundColor3 = BLANC,
			ZIndex = z + 4, Parent = dessus}, {coin(0.3), trait(ENCRE, 2), aplats({{0.5, met.clair}, {1, met.moyen}}, 90)})
		-- socle de pierre au pied de la marche
		creer("Frame", {Name = "Plinthe", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(m.x, SOL + 0.012), Size = UDim2.fromScale(m.largeur * 1.06, 0.035),
			BackgroundColor3 = BLANC, ZIndex = z + 4, Parent = groupe}, {coin(0.3), trait(ENCRE, 3), aplats({{0.4, T.pierreClair}, {1, T.pierreSombre}}, 90)})
	end
	-- plaque du score en bas de la marche
	local plaque = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, plaqueBas), Size = UDim2.fromScale(0.86, plaqueH),
		BackgroundColor3 = Color3.fromRGB(40, 26, 18), ZIndex = z + 10, Parent = face}, {coin(0.3), trait(METAUX[1].moyen, 2.5)})
	local score = texte({Name = "Score", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.92, 0.82),
		TextColor3 = CREME, ZIndex = z + 11, Parent = plaque}, 40, 2)
	score:SetAttribute("PasTraduire", true)
	-- ruban au nom du joueur, à cheval sur le haut de la marche, queues de ruban de part et d'autre
	for _, s in {-1, 1} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(m.x + s * m.largeur * 0.52, haut + 0.075),
			Size = UDim2.fromScale(m.largeur * 0.2, 0.045), BackgroundColor3 = Color3.fromRGB(44, 26, 14), ZIndex = z + 5, Parent = groupe},
			{coin(0.15), trait(ENCRE, 2)})
	end
	local ruban = creer("Frame", {Name = "Ruban", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(m.x, haut + 0.057),
		Size = UDim2.fromScale(m.largeur * 1.12, if rang == 1 then 0.07 else 0.06), BackgroundColor3 = BLANC, ZIndex = z + 6, Parent = groupe},
		{coin(0.25), trait(METAUX[1].moyen, 3), aplats({{0.5, Color3.fromRGB(70, 44, 26)}, {1, Color3.fromRGB(44, 26, 14)}}, 90)})
	local nom = texte({Name = "Nom", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.9, 0.74),
		TextColor3 = BLANC, ZIndex = z + 7, Parent = ruban}, if rang == 1 then 30 else 24, 2)
	nom:SetAttribute("PasTraduire", true)
	-- pastille « TOI » quand c'est le joueur lui-même
	local toi = texte({Name = "Toi", Text = "TOI", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(m.x + m.largeur * 0.4, haut - m.avatar * 0.75),
		Size = UDim2.fromScale(0.075, 0.045), TextColor3 = BLANC, Visible = false, ZIndex = z + 8, Parent = groupe}, 20, 1.5)
	toi.BackgroundTransparency = 0
	toi.BackgroundColor3 = Color3.fromRGB(60, 160, 70)
	coin(0.4).Parent = toi
	trait(ENCRE, 2).Parent = toi
	marches[rang] = {groupe = groupe, avatar = avatar, vide = vide, nom = nom, score = score, toi = toi, halo = halo}
end

-- ----- Podium en image : le modèle choisi (assets/classement/podium_*_vide.png, avatars, noms et scores effacés) sert
-- de décor, et on pose dessus l'avatar en buste, le pseudo et le score de chaque joueur, aux places du modèle -----
-- (coordonnées en pixels de l'image : av = zone de l'avatar, nom = texte du pseudo, sc = texte du score ; vue = haut et bas
-- de la partie à garder visible)
-- options : bustes = {x du centre, bas, taille} par rang (centré et posé sur la stèle) ; remplir = l'image couvre toute
-- la largeur du cadre ; couronne = couronne détourée posée sur la tête du 1er ; couleursRang = scores or, argent, bronze
type ZonesPodium = {image: string, l: number, h: number, vue: {number}, buste: number?, av: {{number}}, nom: {{number}}, sc: {{number}},
	bustes: {{number}}?, remplir: boolean?, couronne: string?, couronneRatio: number?, couleursRang: boolean?}
local PODIUMS_IMAGE: {[string]: ZonesPodium} = {
	Or = {image = "rbxassetid://123592281172171", l = 464, h = 346, vue = {26, 302},
		av = {{185, 82, 290, 143}, {52, 108, 148, 184}, {332, 115, 418, 183}},
		nom = {{172, 156, 302, 183}, {50, 190, 152, 212}, {338, 199, 405, 217}},
		sc = {{180, 263, 304, 290}, {58, 263, 152, 290}, {326, 263, 424, 290}}},
	Amethyste = {image = "rbxassetid://103076642971440", l = 466, h = 346, vue = {32, 304},
		av = {{190, 80, 294, 148}, {56, 110, 153, 186}, {336, 120, 419, 186}},
		nom = {{185, 160, 302, 184}, {56, 196, 154, 215}, {352, 202, 416, 220}},
		sc = {{190, 265, 306, 292}, {62, 265, 156, 292}, {338, 265, 428, 292}}},
	-- mine en bois HD (assets/classement/podium_bois_hd.png, 1528 x 1029) ; couronne détourée : couronne_bois2.png (220 x 162)
	Bois = {image = "rbxassetid://117028334496292", l = 1528, h = 1029, vue = {20, 1010}, remplir = true, couleursRang = true,
		couronne = "rbxassetid://122458748426021", couronneRatio = 220 / 162,
		bustes = {{770, 458, 290}, {340, 572, 260}, {1205, 576, 260}},
		av = {{625, 180, 915, 470}, {210, 324, 470, 584}, {1075, 328, 1335, 588}},
		nom = {{600, 492, 940, 568}, {196, 606, 482, 672}, {1050, 606, 1350, 676}},
		sc = {{628, 814, 914, 880}, {214, 826, 470, 886}, {1079, 824, 1335, 884}}},
}
local PODIUM_IMAGE = PODIUMS_IMAGE[THEME]
if PODIUM_IMAGE and PODIUM_IMAGE.image ~= "" then
	local P = PODIUM_IMAGE
	-- on retire le podium dessiné (on garde le cadre doré, ZIndex 40)
	for _, enfant in scene:GetChildren() do
		if enfant:IsA("GuiObject") and enfant.ZIndex < 40 then
			enfant:Destroy()
		end
	end
	local vueH = P.vue[2] - P.vue[1]
	if P.remplir then
		-- l'image a son propre cadre : la scène prend exactement sa forme (centrée dans la place prévue), sans cadre doré
		-- ni fond en plus (sinon, sur un écran plus haut, deux rectangles l'un dans l'autre)
		for _, enfant in scene:GetChildren() do
			if not enfant:IsA("UICorner") then enfant:Destroy() end
		end
		scene.BackgroundTransparency = 1
		scene.AnchorPoint = Vector2.new(0.5, 0.5)
		scene.Position = UDim2.fromScale(scene.Position.X.Scale + scene.Size.X.Scale / 2, scene.Position.Y.Scale + scene.Size.Y.Scale / 2)
		creer("UIAspectRatioConstraint", {AspectRatio = P.l / vueH, Parent = scene})
	else
		-- fond : la même image, agrandie et assombrie, pour remplir les côtés
		creer("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = P.image, ScaleType = Enum.ScaleType.Crop,
			ImageColor3 = Color3.fromRGB(120, 110, 110), ZIndex = 5, Parent = scene})
	end
	local image = creer("ImageLabel", {Name = "PodiumImage", AnchorPoint = Vector2.new(0.5, (P.vue[1] + vueH / 2) / P.h), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, P.h / vueH), BackgroundTransparency = 1, Image = P.image, ScaleType = Enum.ScaleType.Stretch, ZIndex = 6, Parent = scene})
	if not P.remplir then
		creer("UIAspectRatioConstraint", {AspectRatio = P.l / P.h, DominantAxis = Enum.DominantAxis.Height, Parent = image})
	end
	local function zone(r: {number}): (UDim2, UDim2)
		return UDim2.fromScale((r[1] + r[3]) / 2 / P.l, (r[2] + r[4]) / 2 / P.h), UDim2.fromScale((r[3] - r[1]) / P.l, (r[4] - r[2]) / P.h)
	end
	for rang = 1, 3 do
		local av = P.av[rang]
		-- buste carré : centré et posé sur la stèle (bustes), sinon un peu plus haut que la place du modèle
		local b = if P.bustes then P.bustes[rang] else {(av[1] + av[3]) / 2, av[4] + 2, (av[4] - av[2]) * (P.buste or 1.18)}
		local cote = b[3]
		local avatar = creer("ImageLabel", {Name = "Avatar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(b[1] / P.l, b[2] / P.h),
			Size = UDim2.fromScale(cote / P.l, cote / P.h), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, ZIndex = 7, Parent = image})
		local vide = creer("Frame", {Name = "Vide", AnchorPoint = Vector2.new(0.5, 1), Position = avatar.Position, Size = avatar.Size, BackgroundTransparency = 1,
			ZIndex = 7, Parent = image})
		if rang == 1 and P.couronne and P.couronne ~= "" then
			-- couronne du modèle, détourée à part et posée sur la tête du 1er
			local largeur = cote * (if P.couronneRatio then 0.58 else 0.5)
			creer("ImageLabel", {Name = "Couronne", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(b[1] / P.l, (b[2] - cote * 0.8) / P.h),
				Size = UDim2.fromScale(largeur / P.l, largeur / (P.couronneRatio or 1.19) / P.h), BackgroundTransparency = 1, Image = P.couronne,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 8, Parent = image})
		end
		local question = texte({Text = "?", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.7, 0.7),
			TextColor3 = METAUX[rang].clair, ZIndex = 7, Parent = vide}, 80, 3)
		question:SetAttribute("PasTraduire", true)
		boucle(creer("UIScale", {Scale = 0.9, Parent = question}), infini(1.1, Enum.EasingStyle.Sine, true, rang * 0.3), {Scale = 1.1})
		local pNom, tNom = zone(P.nom[rang])
		local nom = texte({Name = "Nom", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = pNom, Size = tNom, TextColor3 = BLANC, ZIndex = 8, Parent = image},
			if rang == 1 then 34 else 26, 2.5)
		nom:SetAttribute("PasTraduire", true)
		local pSc, tSc = zone(P.sc[rang])
		local score = texte({Name = "Score", Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = pSc, Size = tSc,
			TextColor3 = if P.couleursRang then ({Color3.fromRGB(255, 214, 90), Color3.fromRGB(216, 224, 238), Color3.fromRGB(232, 150, 88)})[rang]
				elseif rang == 1 then Color3.fromRGB(255, 236, 170) else BLANC, ZIndex = 8, Parent = image}, if rang == 1 then 40 else 34, 2.5)
		score:SetAttribute("PasTraduire", true)
		local toi = texte({Name = "Toi", Text = "TOI", AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((av[3] - 4) / P.l, (av[2] + 10) / P.h), Size = UDim2.fromScale(34 / P.l, 15 / P.h), TextColor3 = BLANC,
			Visible = false, ZIndex = 9, Parent = image}, 20, 1.5)
		toi.BackgroundTransparency = 0
		toi.BackgroundColor3 = Color3.fromRGB(60, 160, 70)
		coin(0.4).Parent = toi
		trait(ENCRE, 2).Parent = toi
		-- groupe et halo factices : rien ne doit « monter » sur une image fixe
		marches[rang] = {groupe = creer("Frame", {}), avatar = avatar, vide = vide, nom = nom, score = score, toi = toi, halo = creer("Frame", {})}
	end
end

-- ----- Liste des places 4 à 10 (volontairement sobre) -----
local cote = creer("Frame", {Name = "Liste", Position = UDim2.fromScale(0.612, 0.125), Size = UDim2.fromScale(0.373, 0.64), BackgroundColor3 = Color3.fromRGB(36, 24, 16),
	ZIndex = 4, Parent = contenu}, {coin(0.04), trait(Color3.fromRGB(150, 98, 52), 2), degrade({{0, Color3.fromRGB(255, 240, 225)}, {1, Color3.fromRGB(170, 150, 140)}})})
texte({Text = "PLACES 4 À 10", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.8, 0.075),
	TextColor3 = Color3.fromRGB(214, 168, 110), ZIndex = 5, Parent = cote}, 20, 1.5)
type LigneUI = {cadre: Frame, avatar: ImageLabel, nom: TextLabel, valeur: TextLabel}
local lignes: {LigneUI} = {}
for i = 4, 10 do
	local k = i - 4
	local cadre = creer("Frame", {Name = "Rang" .. i, Position = UDim2.fromScale(0.04, 0.11 + k * 0.126), Size = UDim2.fromScale(0.92, 0.112),
		BackgroundColor3 = if k % 2 == 0 then Color3.fromRGB(66, 44, 28) else Color3.fromRGB(52, 34, 22), ZIndex = 5, Parent = cote},
		{coin(0.25), trait(Color3.fromRGB(110, 72, 40), 1, 0.4)})
	local rond = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.5), Size = UDim2.fromScale(0.78, 0.78),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(92, 58, 30), ZIndex = 6, Parent = cadre},
		{coin(0.5), trait(Color3.fromRGB(170, 112, 60), 1.5)})
	texte({Text = tostring(i), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.7, 0.66),
		TextColor3 = Color3.fromRGB(240, 214, 170), ZIndex = 7, Parent = rond}, 22):SetAttribute("PasTraduire", true)
	local avatar = creer("ImageLabel", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.15, 0.5), Size = UDim2.fromScale(0.78, 0.78),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(30, 20, 14), Image = "", ZIndex = 6, Parent = cadre},
		{coin(0.5), trait(Color3.fromRGB(120, 84, 52), 1.5)})
	local nom = texte({Text = "—", Font = CORPS, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromScale(0.29, 0.18),
		Size = UDim2.fromScale(0.42, 0.64), TextColor3 = Color3.fromRGB(236, 226, 210), ZIndex = 6, Parent = cadre}, 20, 1)
	nom:SetAttribute("PasTraduire", true)
	local valeur = texte({Text = "", TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.7, 0.2), Size = UDim2.fromScale(0.27, 0.6),
		TextColor3 = Color3.fromRGB(226, 180, 110), ZIndex = 6, Parent = cadre}, 20, 1)
	valeur:SetAttribute("PasTraduire", true)
	lignes[i] = {cadre = cadre, avatar = avatar, nom = nom, valeur = valeur}
end

-- ----- « TA PLACE » : rang du joueur et prochain objectif -----
local carte = creer("Frame", {Name = "TaPlace", Position = UDim2.fromScale(0.612, 0.785), Size = UDim2.fromScale(0.373, 0.195),
	BackgroundColor3 = Color3.fromRGB(70, 44, 22), ZIndex = 4, Parent = contenu}, {coin(0.1), degrade({{0, Color3.fromRGB(255, 236, 200)}, {1, Color3.fromRGB(150, 120, 96)}})})
StyleGloire.cadreOr(carte, 2.5)
local avatarMoi = creer("ImageLabel", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.03, 0.5), Size = UDim2.fromScale(0.74, 0.74),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(30, 20, 14),
	Image = if joueur.UserId > 0 then string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", joueur.UserId) else "", ZIndex = 5, Parent = carte},
	{coin(0.5)})
StyleGloire.cadreOr(avatarMoi, 2)
local rangMoi = texte({Text = "", TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromScale(0.27, 0.1), Size = UDim2.fromScale(0.7, 0.36),
	TextColor3 = StyleGloire.TITRE, ZIndex = 5, Parent = carte}, 26, 2)
rangMoi:SetAttribute("PasTraduire", true)
local objectif = texte({Text = "", Font = CORPS, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromScale(0.27, 0.5), Size = UDim2.fromScale(0.7, 0.38),
	TextColor3 = CREME, TextWrapped = true, ZIndex = 5, Parent = carte}, 17, 1)
objectif:SetAttribute("PasTraduire", true)

-- ================= Données et affichage =================
type Ligne = {id: number, nom: string, valeur: number}
local donnees: {stats: {[string]: {Ligne}}, moi: {[string]: number}}? = nil

local function majOnglets()
	for i, o in onglets do
		local actif = i == statActive
		o.libelle.Text = STATS[i].icone .. "  " .. Langue.t(STATS[i].titre)
		o.fond.BackgroundColor3 = if actif then STATS[i].ruban else Color3.fromRGB(60, 40, 28)
		o.libelle.TextColor3 = if actif then StyleGloire.TITRE else Color3.fromRGB(180, 160, 140)
		local s = o.fond:FindFirstChildOfClass("UIStroke")
		if s then
			s.Color = if actif then Color3.fromRGB(255, 214, 120) else ENCRE
			s.Thickness = if actif then 3 else 2
		end
	end
end

local function afficher(anime: boolean)
	local stat = STATS[statActive]
	local liste: {Ligne} = if donnees then donnees.stats[stat.cle] or {} else {}
	local moi = if donnees then donnees.moi[stat.cle] or 0 else 0
	-- podium
	for rang, mUI in marches do
		local d = liste[rang]
		mUI.avatar.Image = if d and d.id > 0 then string.format("rbxthumb://type=%s&id=%d&w=420&h=420", if PODIUM_IMAGE then "AvatarBust" else "Avatar", d.id) else ""
		mUI.avatar.Visible = d ~= nil
		mUI.vide.Visible = d == nil
		mUI.nom.Text = if d then abreger(d.nom, 14) else Langue.t("À PRENDRE !")
		mUI.score.Text = if d then milliers(d.valeur) .. stat.unite else "—"
		mUI.toi.Text = Langue.t("TOI")
		mUI.toi.Visible = d ~= nil and d.id == joueur.UserId
	end
	if anime then
		-- les marches montent du plancher : 3e, puis 2e, puis la 1re avec un rebond
		for i, rang in {3, 2, 1} do
			local g = marches[rang].groupe
			g.Position = UDim2.fromScale(0, 0.6)
			TweenService:Create(g, TweenInfo.new(if rang == 1 then 0.7 else 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08 + (i - 1) * 0.14),
				{Position = UDim2.fromScale(0, 0)}):Play()
		end
		task.delay(0.55, function()
			if F.estOuverte() then
				UI.jouer("ouvrir", 1.2)
			end
		end)
	end
	-- places 4 à 10
	for i = 4, 10 do
		local l, d = lignes[i], liste[i]
		l.nom.Text = if d then abreger(d.nom, 16) else "—"
		l.valeur.Text = if d then milliers(d.valeur) .. stat.unite else ""
		l.avatar.Image = if d and d.id > 0 then string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", d.id) else ""
		local estMoi = d ~= nil and d.id == joueur.UserId
		local s = l.cadre:FindFirstChildOfClass("UIStroke")
		if s then
			s.Color = if estMoi then Color3.fromRGB(255, 214, 120) else Color3.fromRGB(110, 72, 40)
			s.Transparency = if estMoi then 0 else 0.4
			s.Thickness = if estMoi then 2 else 1
		end
	end
	-- ta place et prochain objectif
	local monRang: number? = nil
	for i, d in liste do
		if d.id == joueur.UserId then monRang = i break end
	end
	local unite = stat.unite
	if monRang == 1 then
		rangMoi.Text = Langue.t("TA PLACE : 1RE !")
		objectif.Text = Langue.t("Tu es tout en haut du podium. Garde ta couronne !")
	elseif monRang then
		local devant = liste[monRang - 1]
		rangMoi.Text = remplir("TA PLACE : {1}E", tostring(monRang))
		objectif.Text = remplir("Encore {1} pour passer {2}e !", milliers(devant.valeur - moi + 1) .. unite, tostring(monRang - 1))
	else
		rangMoi.Text = Langue.t("TA PLACE : HORS DU TOP 10")
		local dixieme = liste[10]
		objectif.Text = if dixieme then remplir("Tu as {1}. Encore {2} pour entrer dans le top 10 !", milliers(moi) .. unite, milliers(dixieme.valeur - moi + 1) .. unite)
			else remplir("Tu as {1}. Une place t'attend dans le top 10 !", milliers(moi) .. unite)
	end
end

local enCours = false
local function charger(anime: boolean)
	if enCours then return end
	enCours = true
	local ok, res = pcall(remote.InvokeServer, remote)
	enCours = false
	if ok and type(res) == "table" then
		donnees = res
	end
	if F.estOuverte() then
		afficher(anime)
	end
end

for i, o in onglets do
	o.bouton.Activated:Connect(function()
		if statActive == i then return end
		statActive = i
		UI.jouer("clic", 1)
		majOnglets()
		afficher(true)
	end)
end

local session = 0
local function ouvrir()
	if F.estOuverte() then return end
	F.ouvrir()
	session += 1
	local maSession = session
	for _, t in boucles do t:Play() end
	majOnglets()
	afficher(true) -- tout de suite avec les dernières données connues, puis rafraîchi
	task.spawn(function()
		charger(donnees == nil)
		while F.estOuverte() and session == maSession do
			task.wait(10)
			if F.estOuverte() and session == maSession then charger(false) end
		end
	end)
end
F.surFermeture.Event:Connect(function()
	for _, t in boucles do t:Pause() end
end)
-- Invite « E » des panneaux du village (PromptClassement, posée par Classements.server) : ouvre le podium sur l'onglet
-- du panneau (attribut Stat : « Minerais », ancien « Pieces », ou « Profondeur ») ; E devant le panneau la referme.
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name ~= "PromptClassement" then return end
	local panneau = prompt.Parent
	local stat = panneau and panneau:GetAttribute("Stat")
	local onglet = if stat == "Profondeur" then 2 else 1
	if F.estOuverte() then
		F.fermerFenetre()
		return
	end
	statActive = onglet
	ouvrir()
end)
Langue.change.Event:Connect(function()
	if F.estOuverte() then
		majOnglets()
		afficher(false)
	end
end)
