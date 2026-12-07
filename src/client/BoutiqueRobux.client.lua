-- Boutique Robux · SCRIPT CLIENT (refonte de l'économie, phase 4 ; habillage « Gloire des mineurs » le 30/11)
-- Serveur : Robux.server.lua (« RobuxAction », « RobuxMaj »). Catalogue : Partage › OffresRobux.
-- * bouton « BOUTIQUE » dans le rail du HUD (RailHUD), fenêtre au style nain (StyleNain) ; fenêtre avec les avantages à vie (passes) et les offres (produits) ;
-- * bouton « VENDRE LE SAC » à côté du sac pour les joueurs qui ont le passe « Vente à distance » ;
-- * « Seconde chance » : après une mort en grotte, proposition de racheter le butin perdu (compte à rebours).
-- Habillage (StyleBoutique) : cadre ornementé et ombre portée, bannière à couronne, rubans de section, cartes à vitrine
-- (vitrines IconesOffres : socle lumineux, icône dessinée IconesCarnet ou vrai modèle 3D IconesObjets), boutons lingots qui brillent, sceau
-- « possédé », pluie de pièces à l'achat. Visuel seulement : catalogue, prix et achats inchangés (le serveur décide).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local IconesOffres = require(script.Parent:WaitForChild("IconesOffres"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local Offres = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("OffresRobux"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "BoutiqueRobux"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 22
gui.Parent = joueur:WaitForChild("PlayerGui")
Style.polices(gui) -- LuckiestGuy / FredokaOne, comme le carnet
local toast = UI.toast(gui)

local VERT_ROBUX = Color3.fromRGB(0, 176, 111)
local BLANC = Color3.new(1, 1, 1)
local ENCRE = StyleGloire.ENCRE
local FAST = UI.FAST

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function texte(props: {[string]: any}): TextLabel
	local max = props.TextSize or 22
	props.TextSize = nil
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.TextScaled = true
	props.Font = props.Font or Style.TITRE
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 7})})
end
local function contour(l: TextLabel, e: number?)
	creer("UIStroke", {Thickness = e or 2, Color = ENCRE, Transparency = 0.1, Parent = l})
end
local function action(demande: {[string]: any}): any
	local rf = ReplicatedStorage:FindFirstChild("RobuxAction")
	if not (rf and rf:IsA("RemoteFunction")) then return nil end
	local ok, r = pcall(function()
		return rf:InvokeServer(demande)
	end)
	return if ok and type(r) == "table" then r else nil
end
local function acheter(cle: string)
	local r = action({action = "acheter", cle = cle})
	if r and not r.ok and r.message then
		toast(r.message, false)
	end
end

-- ================= Boutons du HUD =================
local railBoutique = RailHUD.bouton({nom = "Boutique", ordre = 2, icone = "👑", texte = "BOUTIQUE", couleur = Color3.fromRGB(110, 74, 24),
	sousTitre = "Offres · Skins"})
local boutonBoutique = railBoutique.bouton
local railVendre = RailHUD.bouton({nom = "VendreDistance", ordre = 4, icone = "📦", texte = "VENDRE LE SAC", couleur = Color3.fromRGB(40, 92, 44),
	sousTitre = "Depuis n'importe où"})
railVendre.visible(false)
local boutonVendre = railVendre.bouton

-- ================= Fenêtre =================
local F = StyleNain.fenetre(gui, {nom = "BoutiqueRobux", titre = "Boutique", max = Vector2.new(1000, 640)})
local fenetre = F.contenu
local boucles: {Tween} = {} -- animations en boucle : jouées fenêtre ouverte, en pause sinon

-- Cadre : ombre portée, liseré doré autour de l'intérieur, équerres dorées à gemmes (sous le bouton fermer)
Style.ombreSuivie(F.cadre, F.voile, 1, 0.025)
Style.liseret(F.cadre, {AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 1, -36), ZIndex = 4}, 2.5, 0.02)
Style.coins(F.cadre, 40, 9)

-- ================= Bannière : couronne, titre doré, trésor =================
local banniere = creer("Frame", {Name = "Banniere", Position = UDim2.fromScale(0.015, 0.02), Size = UDim2.fromScale(0.97, 0.14),
	BackgroundColor3 = Color3.fromRGB(96, 52, 26), ZIndex = 4, Parent = fenetre}, {coin(0.2)})
StyleGloire.bois(banniere)
StyleGloire.cadreOr(banniere, 3)
-- velours rouge au centre, lueur dorée qui respire
local velours = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.78),
	BackgroundColor3 = Color3.fromRGB(150, 26, 36), ZIndex = 4, Parent = banniere}, {coin(0.3), creer("UIGradient", {
	Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1)})})})
table.insert(boucles, TweenService:Create(velours, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{BackgroundTransparency = 0.45}))
local couronne = IconesCarnet.couronne(banniere)
couronne.AnchorPoint, couronne.Position, couronne.Size, couronne.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.075, 0.42), UDim2.fromScale(1.35, 1.35), 6
couronne.SizeConstraint = Enum.SizeConstraint.RelativeYY
couronne.Rotation = -10
table.insert(boucles, TweenService:Create(couronne, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{Rotation = -4, Position = UDim2.fromScale(0.075, 0.36)}))
local tresor = IconesCarnet.tas(banniere, 3)
tresor.AnchorPoint, tresor.Position, tresor.Size, tresor.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.925, 0.46), UDim2.fromScale(1.3, 1.3), 6
tresor.SizeConstraint = Enum.SizeConstraint.RelativeYY
local titreBanniere = texte({Text = "TRÉSOR DES MINEURS", TextSize = 40, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.68, 0.54), ZIndex = 7, Parent = banniere})
StyleGloire.biseau(titreBanniere)
contour(titreBanniere, 3)
local sousTitre = texte({Text = "Va plus vite et soutiens le jeu. Tout reste gagnable en jouant.", Font = Style.CORPS, TextSize = 18,
	TextColor3 = StyleGloire.SOUS_TITRE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.66, 0.3),
	ZIndex = 7, Parent = banniere})
contour(sousTitre, 1.5)
for _, p in {{0.17, 0.25}, {0.83, 0.2}, {0.2, 0.8}, {0.8, 0.78}} do
	StyleGloire.cristal(banniere, UDim2.fromScale(p[1], p[2]), 9, if p[2] < 0.5 then StyleGloire.CRISTAL else StyleGloire.CRISTAL_VIOLET).ZIndex = 6
end
for k, p in {{0.14, 0.12, 0.42}, {0.88, 0.85, 0.36}, {0.6, 0.12, 0.3}} do
	local e = IconesCarnet.etincelle(banniere, UDim2.fromScale(p[1], p[2]), p[3], 8)
	table.insert(boucles, TweenService:Create(e, TweenInfo.new(0.9 + k * 0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{Size = UDim2.fromScale(p[3] * 0.35, p[3] * 0.35), Rotation = 45}))
end
Style.reflet(banniere, boucles, {z = 9, arrondi = 0.2, force = 0.35, duree = 1.4, pause = 3.2})

-- ================= Liste défilante =================
-- 07/12 · fond animé : paillettes dorées qui montent lentement derrière le contenu (cadre coupé aux bords)
local ciel = creer("Frame", {Name = "Paillettes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3, Parent = fenetre})
for k = 1, 14 do
	local x = (k * 0.137) % 1
	local taille = 4 + (k % 4) * 2
	local p = creer("Frame", {Name = "Paillette", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 1.05), Size = UDim2.fromOffset(taille, taille),
		Rotation = 45, BackgroundColor3 = if k % 3 == 0 then StyleGloire.CRISTAL else StyleGloire.OR_CLAIR, BackgroundTransparency = 0.55, BorderSizePixel = 0,
		ZIndex = 3, Parent = ciel}, {coin(0.2)})
	local t = TweenService:Create(p, TweenInfo.new(9 + (k % 5) * 2.3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, (k % 7) * 0.9),
		{Position = UDim2.fromScale(x + (if k % 2 == 0 then 0.04 else -0.04), -0.05), BackgroundTransparency = 0.95})
	table.insert(boucles, t)
end

-- 07/12 · onglets à gauche (catégories) : un clic fait défiler la liste jusqu'à la section, l'onglet actif suit le défilement
local rail = creer("Frame", {Name = "Onglets", Position = UDim2.fromScale(0.015, 0.175), Size = UDim2.fromScale(0.165, 0.81), BackgroundColor3 = Color3.fromRGB(28, 20, 14),
	BackgroundTransparency = 0.15, ZIndex = 4, Parent = fenetre}, {coin(0.05), trait(ENCRE, 3)})
StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6),
	BackgroundTransparency = 1, ZIndex = 4, Parent = rail}, {coin(0.045)}), 1.5)
-- liste des onglets dans son propre cadre (sinon le UIListLayout range aussi le liseré doré et pousse les onglets hors du rail)
local listeOnglets = creer("Frame", {Name = "Liste", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = rail}, {
	creer("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)})})

local defile = creer("ScrollingFrame", {Position = UDim2.fromScale(0.19, 0.175), Size = UDim2.fromScale(0.795, 0.81), BackgroundTransparency = 1,
	ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = T.Or, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = fenetre},
	{creer("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10)})})

type Carte = {cle: string, bouton: TextButton, prix: number, ligne1: TextLabel, ligneDefaut: string, cadre: Frame,
	texteBouton: TextLabel, icone: Style.Emplacement, sceau: Frame, anneau: Frame, reflet: Frame, liseret: UIStroke, echelle: UIScale}
local cartes: {Carte} = {}
local grilles: {UIGridLayout} = {}
local tetes: {[number]: Frame} = {} -- en-têtes de section par LayoutOrder (ancres des onglets)

local function section(ordre: number, titre: string, couleur: Color3): Frame
	local tete = creer("Frame", {Name = "Section", Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, LayoutOrder = ordre, ZIndex = 4, Parent = defile})
	tetes[ordre] = tete
	-- filets dorés de part et d'autre du ruban
	for _, s in {0, 1} do
		local filet = creer("Frame", {AnchorPoint = Vector2.new(s, 0.5), Position = UDim2.fromScale(s, 0.45), Size = UDim2.new(0.5, 0, 0, 3),
			BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 4, Parent = tete}, {creer("UIGradient", {Color = ColorSequence.new(StyleGloire.OR_CLAIR, StyleGloire.OR_MOYEN),
			Transparency = NumberSequence.new(if s == 0 then 1 else 0, if s == 0 then 0 else 1)})})
		StyleGloire.cristal(filet, UDim2.fromScale(if s == 0 then 0.04 else 0.96, 0.5), 9, StyleGloire.CRISTAL).ZIndex = 5
	end
	local ruban = Style.ruban(tete, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 5},
		titre, couleur, 28)
	creer("UISizeConstraint", {MinSize = Vector2.new(260, 0), MaxSize = Vector2.new(460, 60), Parent = ruban})
	local grille = creer("Frame", {Name = "Grille", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		LayoutOrder = ordre + 1, ZIndex = 4, Parent = defile})
	table.insert(grilles, creer("UIGridLayout", {CellSize = UDim2.new(0.25, -12, 0, 240), CellPadding = UDim2.fromOffset(12, 12),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grille}))
	return grille
end

-- Icônes et vitrines des offres : IconesOffres (même dessin que les images des passes et produits sur le Creator Hub)

-- 07/12 · badges d'accroche sur certaines offres (ruban penché en haut à gauche, qui pulse)
local BADGES: {[string]: {any}} = {
	VIP = {"POPULAIRE", Color3.fromRGB(210, 40, 50)},
	PiecesL = {"MEILLEURE VALEUR", Color3.fromRGB(30, 160, 80)},
	GrandSac = {"INDISPENSABLE", Color3.fromRGB(220, 120, 30)},
	Boost30 = {"PETIT PRIX", Color3.fromRGB(50, 120, 220)},
	FeteRoyale = {"ÉPIQUE", Color3.fromRGB(150, 60, 210)},
	CarnetDore = {"SAISON", Color3.fromRGB(200, 150, 30)},
}
local function badge(c: Frame, info: {any}, ordre: number)
	local f = creer("Frame", {Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.2, 0.035), Size = UDim2.fromScale(0.62, 0.1),
		Rotation = -8, BackgroundColor3 = info[2], ZIndex = 12, Parent = c}, {coin(0.35), trait(ENCRE, 2.5),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(165, 165, 165))})})
	local t = texte({Text = info[1], TextSize = 17, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.9, 0.75), ZIndex = 13, Parent = f})
	contour(t, 2)
	local e = creer("UIScale", {Parent = f})
	table.insert(boucles, TweenService:Create(e, TweenInfo.new(0.65 + (ordre % 3) * 0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.08}))
	Style.reflet(f, boucles, {z = 14, arrondi = 0.35, force = 0.6, duree = 0.7, pause = 2.2 + (ordre % 4) * 0.4})
end

-- ================= Carte d'offre =================
local function carte(parent: Instance, ordre: number, def: any, dore: boolean, estPasse: boolean)
	local accent: Color3 = IconesOffres.GENRES[if estPasse then "pass" else def.genre][1]
	local c = creer("Frame", {Name = def.cle, LayoutOrder = ordre, BackgroundColor3 = if dore then Color3.fromRGB(78, 52, 24) else Color3.fromRGB(42, 36, 40),
		ZIndex = 4, Parent = parent}, {coin(0.08), trait(ENCRE, 3), creer("UIGradient", {Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(255, 245, 235), Color3.fromRGB(140, 120, 105))})})
	local echelle = creer("UIScale", {Parent = c})
	-- liseré intérieur : or biseauté (prestige) ou couleur du genre
	local lis = creer("Frame", {Name = "Liseret", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1, ZIndex = 9, Parent = c}, {coin(0.07)})
	local lisTrait: UIStroke = if dore then StyleGloire.cadreOr(lis, 2) else trait(accent, 2, 0.2)
	-- Vitrine : fond sombre teinté, halo, rayons (prestige), socle lumineux, icône, étiquette de coin (IconesOffres)
	local vitrine, boite = IconesOffres.vitrine(c, def, {estPasse = estPasse, dore = dore, boucles = boucles, ordre = ordre,
		props = {Position = UDim2.fromScale(0.07, 0.055), Size = UDim2.fromScale(0.86, 0.47), ZIndex = 5}})
	-- sceau « possédé » (coche dorée), caché tant qu'on ne possède pas l'offre
	local sceau = IconesCarnet.coche(vitrine)
	sceau.AnchorPoint, sceau.Position, sceau.Size, sceau.ZIndex, sceau.Visible = Vector2.new(0.5, 0.5), UDim2.fromScale(0.86, 0.2), UDim2.fromScale(0.36, 0.36), 9, false
	-- textes
	local nom = texte({Text = StyleNain.majuscules(def.nom), TextSize = 22, TextColor3 = if dore then BLANC else T.Parchemin,
		Position = UDim2.fromScale(0.05, 0.545), Size = UDim2.fromScale(0.9, 0.11), ZIndex = 6, Parent = c})
	if dore then
		StyleGloire.biseau(nom)
	end
	contour(nom, 2)
	local l1 = texte({Text = def.lignes[1] or "", Font = Style.CORPS, TextSize = 16, Position = UDim2.fromScale(0.05, 0.665),
		Size = UDim2.fromScale(0.9, 0.08), ZIndex = 6, Parent = c})
	texte({Text = def.lignes[2] or "", Font = Style.CORPS, TextSize = 15, TextColor3 = Color3.fromRGB(196, 182, 166), Position = UDim2.fromScale(0.05, 0.745),
		Size = UDim2.fromScale(0.9, 0.07), ZIndex = 6, Parent = c})
	-- bouton lingot vert, anneau doré, reflet qui balaie, icône (sceau) quand possédé
	local b = creer("TextButton", {Name = "Acheter", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.975, 0),
		Size = UDim2.fromScale(0.84, 0.13), BackgroundColor3 = VERT_ROBUX, ZIndex = 6, Parent = c}, {coin(0.25), trait(ENCRE, 3),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 220, 220)), ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 130, 130))})})})
	local anneau = creer("Frame", {Name = "AnneauOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 7, 1, 7),
		BackgroundTransparency = 1, ZIndex = 6, Parent = b}, {coin(0.28)})
	StyleGloire.cadreOr(anneau, 2.5)
	creer("Frame", {Name = "Lustre", Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.36), BackgroundColor3 = BLANC,
		BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 7, Parent = b}, {coin(0.5)})
	local reflet = Style.reflet(b, boucles, {z = 8, arrondi = 0.25, force = 0.55, duree = 0.9, pause = 1.8 + (ordre % 4) * 0.35})
	local icone = Style.icone(b, {Name = "Icone", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.04, 0.5), Size = UDim2.fromScale(0.2, 1.1), ZIndex = 9})
	local texteBouton = texte({Name = "Texte", Text = "", TextSize = 24, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.88, 0.7), ZIndex = 9, Parent = b})
	contour(texteBouton, 2.5)
	UI.reactif(b, 1.06)
	b.Activated:Connect(function()
		acheter(def.cle)
	end)
	if BADGES[def.cle] then
		badge(c, BADGES[def.cle], ordre)
	end
	-- survol / sélection manette : la carte grossit un peu, son liseré s'épaissit, l'icône sautille
	local base = lisTrait.Thickness
	local function entrer()
		TweenService:Create(echelle, FAST, {Scale = 1.035}):Play()
		TweenService:Create(lisTrait, FAST, {Thickness = base + 2}):Play()
		UI.pop(boite, 0.85)
	end
	local function sortir()
		TweenService:Create(echelle, FAST, {Scale = 1}):Play()
		TweenService:Create(lisTrait, FAST, {Thickness = base}):Play()
	end
	c.MouseEnter:Connect(entrer)
	c.MouseLeave:Connect(sortir)
	b.SelectionGained:Connect(entrer)
	b.SelectionLost:Connect(sortir)
	table.insert(cartes, {cle = def.cle, bouton = b, prix = def.prix, ligne1 = l1, ligneDefaut = def.lignes[1] or "", cadre = c,
		texteBouton = texteBouton, icone = icone, sceau = sceau, anneau = anneau, reflet = reflet, liseret = lisTrait, echelle = echelle})
end

local grillePasses = section(5, "AVANTAGES À VIE", Color3.fromRGB(160, 34, 40))
for i, pass in Offres.PASSES do
	carte(grillePasses, i, pass, true, true)
end
local grilleProduits = section(7, "OFFRES", Color3.fromRGB(40, 92, 160))
local n = 0
for _, def in Offres.PRODUITS do
	if not def.cache and def.genre ~= "serveur" and def.genre ~= "pluie" then
		n += 1
		carte(grilleProduits, n, def, def.genre == "carnet", false)
	end
end
-- 05/12 · offres collectives (Collectif.lua) : l'acheteur est annoncé, tout le serveur en profite
local grilleServeur = section(9, "POUR TOUT LE SERVEUR", Color3.fromRGB(176, 70, 24))
n = 0
for _, def in Offres.PRODUITS do
	if not def.cache and (def.genre == "serveur" or def.genre == "pluie") then
		n += 1
		carte(grilleServeur, n, def, def.fete == true, false)
	end
end

-- 07/12 · panoplies Robux (pack ou pièce par pièce) et code secret : BoutiquePanoplies.lua
local rafraichirPlusTard: () -> () = function() end
local panoplies = require(script.Parent:WaitForChild("BoutiquePanoplies")).monter({defile = defile, ordre = 1, boucles = boucles,
	scene = fenetre, action = action, toast = toast, rafraichir = function() rafraichirPlusTard() end, section = section})

-- ================= Mécènes (05/12) : 10 premiers de la semaine et de toujours (Mecenes.lua) =================
local tableauMecenes = creer("Frame", {Name = "Mecenes", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1, LayoutOrder = 21, ZIndex = 4, Parent = defile})
section(20, "MÉCÈNES DU ROYAUME", Color3.fromRGB(120, 40, 140)):Destroy() -- seulement le ruban (la grille vide est retirée)
creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0.02, 0), Parent = tableauMecenes})
local colonnesMecenes: {[string]: Frame} = {}
for k, info in {{"semaine", "CETTE SEMAINE"}, {"total", "DE TOUS LES TEMPS"}} do
	local col = creer("Frame", {Name = info[1], LayoutOrder = k, Size = UDim2.new(0.47, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(52, 40, 32), ZIndex = 4, Parent = tableauMecenes}, {coin(0.05), trait(ENCRE, 3),
		creer("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}),
		creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)})})
	StyleGloire.cadreOr(col, 2)
	local t = texte({Text = info[2], TextSize = 22, TextColor3 = StyleGloire.OR_CLAIR, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 0, ZIndex = 5, Parent = col})
	contour(t, 2)
	colonnesMecenes[info[1]] = col
end
local moiMecene = texte({Name = "MoiMecene", Text = "", Font = Style.CORPS, TextSize = 17, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 22,
	ZIndex = 4, Parent = defile})
contour(moiMecene, 1.5)

local function peindreMecenes(m: any)
	for cle, col in colonnesMecenes do
		for _, o in col:GetChildren() do
			if o:IsA("TextLabel") and o.LayoutOrder > 0 then o:Destroy() end
		end
		local lignes = type(m) == "table" and m[cle] or {}
		if #lignes == 0 then
			texte({Text = "Personne encore : sois le premier !", Font = Style.CORPS, TextSize = 16, Size = UDim2.new(1, 0, 0, 24),
				LayoutOrder = 1, ZIndex = 5, Parent = col})
		end
		for rang, l in lignes do
			local couleur = if rang == 1 then StyleGloire.OR_CLAIR elseif rang <= 3 then Color3.fromRGB(220, 220, 235) else T.Parchemin
			local ligne = texte({Text = string.format("%d. %s ·  %s", rang, tostring(l.nom), UI.milliers(tonumber(l.robux) or 0)),
				Font = if rang <= 3 then Style.TITRE else Style.CORPS, TextSize = if rang == 1 then 20 else 17, TextColor3 = couleur,
				TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, if rang == 1 then 28 else 22), LayoutOrder = rang, ZIndex = 5, Parent = col})
			contour(ligne, 1.5)
		end
	end
end

-- ================= À la une (07/12) : carrousel en tête de liste (BoutiqueALaUne.lua) =================
local allerA: (ancre: string) -> () = function() end
local alaune = require(script.Parent:WaitForChild("BoutiqueALaUne")).monter({defile = defile, ordre = 0, boucles = boucles, acheter = acheter,
	allerA = function(a) allerA(a) end})

-- ================= Onglets =================
type Onglet = {cle: string, ancre: GuiObject, bouton: TextButton, fond: UIGradient, nom: TextLabel, icone: TextLabel, fleche: Frame}
local onglets: {Onglet} = {}
local ONGLETS = {
	{"une", "⭐", "À LA UNE", alaune.cadre},
	{"skins", "⚔️", "SKINS", tetes[1], true},
	{"code", "🔑", "CODE", tetes[3]},
	{"avantages", "👑", "AVANTAGES", tetes[5]},
	{"offres", "💰", "OFFRES", tetes[7]},
	{"serveur", "🎉", "SERVEUR", tetes[9]},
	{"mecenes", "🏆", "MÉCÈNES", tetes[20]},
}
local function echelleListe(): number
	local e = 1
	local o: Instance? = defile
	while o do
		local u = o:FindFirstChildOfClass("UIScale")
		if u then e *= u.Scale end
		o = o.Parent
	end
	return math.max(e, 0.05)
end
local actif = ""
local function marquer(cle: string)
	if cle == actif then return end
	actif = cle
	for _, o in onglets do
		local on = o.cle == cle
		TweenService:Create(o.bouton, FAST, {BackgroundColor3 = if on then BLANC else Color3.fromRGB(62, 44, 30)}):Play()
		TweenService:Create(o.nom, FAST, {TextColor3 = if on then BLANC else T.Parchemin}):Play()
		TweenService:Create(o.fleche, FAST, {BackgroundTransparency = if on then 0 else 1}):Play()
		o.fond.Enabled = on
	end
end
local defilement: Tween? = nil
allerA = function(cle: string)
	for _, o in onglets do
		if o.cle == cle then
			local s = echelleListe()
			local cible = (o.ancre.AbsolutePosition.Y - defile.AbsolutePosition.Y) / s + defile.CanvasPosition.Y - 6
			local maxi = math.max(0, (defile.AbsoluteCanvasSize.Y - defile.AbsoluteWindowSize.Y) / s)
			if defilement then defilement:Cancel() end
			defilement = TweenService:Create(defile, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{CanvasPosition = Vector2.new(0, math.clamp(cible, 0, maxi))})
			;(defilement :: Tween):Play()
			marquer(cle)
			UI.jouer("page")
		end
	end
end
for k, info in ONGLETS do
	if not info[4] then continue end
	local b = creer("TextButton", {Name = info[1], Text = "", AutoButtonColor = false, LayoutOrder = k, Size = UDim2.new(1, 0, 1 / #ONGLETS, -6),
		BackgroundColor3 = Color3.fromRGB(62, 44, 30), ZIndex = 5, Parent = listeOnglets}, {coin(0.22), trait(ENCRE, 2.5)})
	local fond = StyleGloire.fondOr(b, 90)
	fond.Enabled = false
	local icone = texte({Text = info[2], Font = Enum.Font.GothamBold, TextSize = 30, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.05, 0.5),
		Size = UDim2.fromScale(0.3, 0.75), ZIndex = 7, Parent = b})
	local nom = texte({Text = info[3], TextSize = 19, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.36, 0.52), Size = UDim2.fromScale(0.6, 0.6),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = b})
	contour(nom, 2)
	local fleche = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 4, 0.5, 0), Size = UDim2.fromOffset(10, 10), Rotation = 45,
		BackgroundColor3 = StyleGloire.OR_CLAIR, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8, Parent = b})
	if info[5] then -- pastille « NEW » qui pulse sur l'onglet des skins
		local new = creer("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -5), Size = UDim2.fromOffset(38, 17), Rotation = 8,
			BackgroundColor3 = Color3.fromRGB(220, 40, 50), ZIndex = 9, Parent = b}, {coin(0.5), trait(ENCRE, 2)})
		local tn = texte({Text = "NEW", TextSize = 13, TextColor3 = BLANC, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = new})
		contour(tn, 1.5)
		local e = creer("UIScale", {Parent = new})
		table.insert(boucles, TweenService:Create(e, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.15}))
	end
	UI.reactif(b, 1.05)
	b.Activated:Connect(function()
		allerA(info[1])
	end)
	table.insert(onglets, {cle = info[1], ancre = info[4], bouton = b, fond = fond, nom = nom, icone = icone, fleche = fleche})
end
-- onglet actif = dernière section dont le haut est passé sous le haut de la liste
defile:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
	local s = echelleListe()
	local haut = defile.AbsolutePosition.Y + 70 * s
	local maxi = (defile.AbsoluteCanvasSize.Y - defile.AbsoluteWindowSize.Y) / s
	local choix = onglets[1] and onglets[1].cle or ""
	if maxi > 0 and defile.CanvasPosition.Y >= maxi - 4 then
		choix = onglets[#onglets].cle
	else
		local meilleur = -math.huge
		for _, o in onglets do
			local y = o.ancre.AbsolutePosition.Y
			if y <= haut and y > meilleur then
				meilleur, choix = y, o.cle
			end
		end
	end
	marquer(choix)
end)
-- rail étroit (téléphone) : icônes seules
rail:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	local etroit = rail.AbsoluteSize.X / echelleListe() < 120
	for _, o in onglets do
		o.nom.Visible = not etroit
		o.icone.Position = UDim2.fromScale(if etroit then 0.5 else 0.05, 0.5)
		o.icone.AnchorPoint = Vector2.new(if etroit then 0.5 else 0, 0.5)
		o.icone.Size = UDim2.fromScale(if etroit then 0.8 else 0.3, 0.75)
	end
end)
marquer("une")

-- Grille responsive : 4 colonnes sur grand écran, 3 puis 2 sur téléphone ; hauteur des cartes proportionnelle
local function ajusterGrilles()
	local e = F.cadre:FindFirstChildOfClass("UIScale")
	local l = defile.AbsoluteWindowSize.X / math.max(if e then e.Scale else 1, 0.05)
	if l < 60 then
		return
	end
	local cols = math.clamp(math.floor(l / 200), 2, 4)
	local h = math.clamp(math.floor((l / cols - 12) * 1.22), 210, 300)
	for _, g in grilles do
		g.CellSize = UDim2.new(1 / cols, -12, 0, h)
	end
end
defile:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(ajusterGrilles)

local etat: any = nil
local ouvert = false

-- Bonus en cours sur les cartes : « Vente ×2 » (boost perso, attributs Boosts.publier) et Bénédiction / Fête royale
-- (bénédiction du serveur, attributs de workspace) → la 1re ligne montre le temps restant ; acheter prolonge
local function duree(reste: number): string
	if reste >= 3600 then
		return string.format("%d:%02d:%02d", reste // 3600, (reste // 60) % 60, reste % 60)
	end
	return string.format("%d:%02d", reste // 60, reste % 60)
end
local function enCours(cle: string): string?
	local def = Offres.produit(cle)
	if not def or (def.genre ~= "boost" and def.genre ~= "serveur") then return nil end
	local source: Instance = if def.genre == "boost" then joueur else workspace
	local fin = source:GetAttribute(if def.genre == "boost" then "BoostVenteFin" else "BenedictionFin")
	local reste = if type(fin) == "number" then fin - os.time() else 0
	if reste <= 0 then return nil end
	if def.genre == "boost" then
		return "Actif encore " .. duree(reste) .. " · prolonger"
	end
	local m = tonumber(workspace:GetAttribute("BenedictionMult")) or 1
	return string.format("Serveur ×%s encore %s", (string.gsub(tostring(m), "%.", ",")), duree(reste))
end
local function majEnCours()
	for _, c in cartes do
		local texteEnCours = enCours(c.cle)
		if texteEnCours then
			c.ligne1.Text = texteEnCours
			c.ligne1.TextColor3 = StyleGloire.OR_CLAIR
		elseif c.ligne1.Text ~= c.ligneDefaut and not (etat and etat.montants and etat.montants[c.cle]) then
			c.ligne1.Text = c.ligneDefaut
			c.ligne1.TextColor3 = T.Parchemin
		end
	end
end

local function peindre()
	for _, c in cartes do
		local possede = etat and ((etat.passes and etat.passes[c.cle]) or (c.cle == "CarnetDore" and etat.carnetDore))
		c.texteBouton.Text = if possede then (if c.cle == "CarnetDore" then "ACTIVÉE" else "POSSÉDÉ") else " " .. tostring(c.prix)
		c.bouton.BackgroundColor3 = if possede then T.Inactif else VERT_ROBUX
		c.anneau.Visible = not possede
		c.reflet.Visible = not possede
		c.sceau.Visible = if possede then true else false
		c.icone.montrer(if possede then "coche" else nil)
		c.texteBouton.Position = UDim2.fromScale(if possede then 0.58 else 0.5, 0.52)
		c.texteBouton.Size = UDim2.fromScale(if possede then 0.72 else 0.88, 0.7)
		local montant = etat and etat.montants and etat.montants[c.cle]
		c.ligne1.Text = if montant then "+" .. UI.milliers(montant) .. " pièces" else c.ligneDefaut
		c.ligne1.TextColor3 = if montant then StyleGloire.OR_CLAIR else T.Parchemin
	end
	majEnCours()
	panoplies.peindre(etat)
	alaune.peindre(etat)
	if etat then
		peindreMecenes(etat.mecenes)
		local mes = tonumber(etat.mesRobux) or 0
		moiMecene.Text = if mes > 0 then string.format("Merci ! Tu as soutenu le jeu de  %s.", UI.milliers(mes)) else ""
	end
	railVendre.visible(joueur:GetAttribute("PassVenteDistance") == true)
end

local function rafraichir()
	local r = action({action = "etat"})
	if r and r.ok then
		etat = r.etat
	end
	peindre()
end
rafraichirPlusTard = rafraichir

local function fermerFenetre()
	ouvert = false
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(function()
	ouvert = false
	panoplies.ouvert(false)
	alaune.ouvert(false)
	for _, t in boucles do
		t:Pause()
	end
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
end)
local function ouvrir()
	rafraichir()
	ouvert = true
	panoplies.ouvert(true)
	alaune.ouvert(true)
	F.ouvrir()
	for _, t in boucles do
		t:Play()
	end
	task.defer(ajusterGrilles)
	UI.pop(banniere, 0.8)
	if UserInputService.GamepadEnabled and cartes[1] then
		GuiService.SelectedObject = cartes[1].bouton
	end
end
boutonBoutique.Activated:Connect(function()
	if ouvert then fermerFenetre() else ouvrir() end
end)
task.spawn(function() -- comptes à rebours des bonus en cours, fenêtre ouverte seulement
	while true do
		task.wait(1)
		if ouvert then majEnCours() end
	end
end)

-- ================= Vente à distance =================
local venteEnCours = false
boutonVendre.Activated:Connect(function()
	if venteEnCours then return end
	venteEnCours = true
	local rf = ReplicatedStorage:FindFirstChild("MarchandAction")
	local ok, r = pcall(function()
		return (rf :: RemoteFunction):InvokeServer({action = "toutVendre", distance = true})
	end)
	venteEnCours = false
	if ok and type(r) == "table" then
		toast(tostring(r.message or ""), r.ok == true)
		if r.ok then UI.jouer("succes") end
	end
end)
for _, nom in {"PassVenteDistance"} do
	joueur:GetAttributeChangedSignal(nom):Connect(peindre)
end
peindre()

-- ================= Seconde chance =================
local panneau = creer("Frame", {Name = "SecondeChance", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150),
	Size = UDim2.fromOffset(440, 118), BackgroundColor3 = Color3.fromRGB(62, 38, 22), Visible = false, Parent = gui}, {coin(0.12), trait(Color3.fromRGB(18, 10, 6), 4),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 230, 200), Color3.fromRGB(140, 110, 90))})})
UI.bandeFer(panneau, UDim2.new(0, 24, 0, -5), UDim2.new(1, -48, 0, 9), 5)
Style.liseret(panneau, {Size = UDim2.new(1, -8, 1, -8), ZIndex = 2}, 2, 0.1)
-- vitrine de l'offre (IconesOffres : même dessin que la fenêtre d'achat Roblox et le panneau Réapparition), sur le coin haut gauche
IconesOffres.vitrine(panneau, Offres.produit("SecondeChance"), {etiquette = false, props = {AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(52, 52), ZIndex = 6}})
local titreChance = texte({Text = "SECONDE CHANCE", TextColor3 = BLANC, TextSize = 26, Position = UDim2.fromOffset(30, 6), Size = UDim2.new(1, -76, 0, 28),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = panneau})
local texteChance = texte({Text = "", Font = Style.CORPS, TextSize = 17, Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -32, 0, 22),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = panneau})
contour(texteChance, 1.5)
local boutonChance = StyleNain.bouton({Text = "", Font = Style.TITRE, Position = UDim2.fromOffset(16, 66), Size = UDim2.new(1, -32, 0, 40), Parent = panneau}, VERT_ROBUX, 20)
local anneauChance = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 7, 1, 7),
	BackgroundTransparency = 1, Parent = boutonChance}, {coin(0.27)})
StyleGloire.cadreOr(anneauChance, 2.5)
local _, refletChance = Style.reflet(boutonChance, {}, {z = 3, arrondi = 0.25, force = 0.5, duree = 0.9, pause = 1.6})
local fermerChance = UI.boutonFermer({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(30, 30), ZIndex = 4, Parent = panneau})
StyleGloire.biseau(titreChance)
contour(titreChance, 2.5)
local finChance = 0
local decalage = 0 -- écart d'horloge serveur − client
local prixChance = (Offres.produit("SecondeChance") :: any).prix
-- Le reflet du bouton ne tourne que pendant que le panneau est affiché
panneau:GetPropertyChangedSignal("Visible"):Connect(function()
	if panneau.Visible then refletChance:Play() else refletChance:Pause() end
end)
boutonChance.Activated:Connect(function()
	acheter("SecondeChance")
end)
fermerChance.Activated:Connect(function()
	panneau.Visible = false
	finChance = 0
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if panneau.Visible then
			local reste = finChance - (os.time() + decalage)
			if reste <= 0 then
				panneau.Visible = false
			else
				boutonChance.Text = string.format("RÉCUPÉRER ·  %d · %d s", prixChance, reste)
			end
		end
	end
end)

-- ================= Événements =================
task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("RobuxMaj", 60)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then return end
		if e.genre == "achat" then
			toast(tostring(e.message or "Merci !"), true)
			UI.jouer("succes")
			if ouvert then
				UI.celebrer(fenetre, T.Or, "MERCI !")
				Style.pluiePieces(fenetre, Vector2.new(0.5, 0.45), 30, 40)
				rafraichir()
			end
			if e.cle == "SecondeChance" then
				panneau.Visible = false
			end
		elseif e.genre == "butin" and type(e.n) == "number" and type(e.fin) == "number" then
			decalage = (tonumber(e.maintenant) or os.time()) - os.time()
			finChance = e.fin
			texteChance.Text = string.format("Tu as perdu %d minerais. Récupère-les tous !", e.n)
			boutonChance.Text = string.format("RÉCUPÉRER ·  %d", prixChance)
			panneau.Visible = true
			UI.pop(panneau, 0.7)
		elseif e.genre == "etat" then
			if ouvert then rafraichir() else peindre() end
		end
	end)
end)
