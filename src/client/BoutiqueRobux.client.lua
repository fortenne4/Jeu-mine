-- Boutique Robux · SCRIPT CLIENT (refonte de l'économie, phase 4 ; nouvel habillage d'après la maquette d'Owen le 16/12/2026)
-- Serveur : Robux.server.lua (« RobuxAction », « RobuxMaj »). Catalogue : Partage › OffresRobux.
-- * bouton « BOUTIQUE » dans le rail du HUD (RailHUD) ; grande fenêtre à cadre doré et gemmes, bannière violette « BOUTIQUE »,
--   onglets violets à gauche (icônes de la maquette, ImagesBoutique), liste qui défile à droite :
--   À la une (carrousel, BoutiqueALaUne) · Pièces d'or · Runes (rune Divine au choix, tours gratuits chez Balthazar) ·
--   Skins et Code (BoutiquePanoplies) · Avantages (passes) · Offres · Serveur · Mécènes ;
-- * bouton « VENDRE LE SAC » à côté du sac pour les joueurs qui ont le passe « Vente à distance » ;
-- * « Seconde chance » : après une mort en grotte, proposition de racheter le butin perdu (compte à rebours).
-- Visuel seulement : prix, possession et achats viennent du serveur. Les tours de runes sont cachés là où Roblox interdit
-- les achats au hasard (etat.restreint).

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
local Images = require(script.Parent:WaitForChild("ImagesBoutique"))
local CadreBoutique = require(script.Parent:WaitForChild("CadreBoutique"))
local RunesModeles = require(script.Parent:WaitForChild("RunesModeles"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Offres = require(Partage:WaitForChild("OffresRobux"))
local Runes = require(Partage:WaitForChild("Runes"))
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

local VERT_ROBUX = Color3.fromRGB(78, 206, 54)
local BLANC = Color3.new(1, 1, 1)
local ENCRE = StyleGloire.ENCRE
local CREME = Color3.fromRGB(255, 234, 178)
local VIOLET = Color3.fromRGB(84, 48, 158)
local BRUN = Color3.fromRGB(64, 38, 20)
local ROBUX = "\u{E002}"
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
local function degrade(fonce: number?): UIGradient -- éclaircit le haut, assombrit le bas
	return creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(fonce or 150, fonce or 150, fonce or 150))})
end
local function action(demande: {[string]: any}): any
	local rf = ReplicatedStorage:FindFirstChild("RobuxAction")
	if not (rf and rf:IsA("RemoteFunction")) then return nil end
	local ok, r = pcall(function()
		return rf:InvokeServer(demande)
	end)
	return if ok and type(r) == "table" then r else nil
end
local function acheter(cle: string, extra: {[string]: any}?)
	local demande: {[string]: any} = {action = "acheter", cle = cle}
	for k, v in extra or {} do demande[k] = v end
	local r = action(demande)
	if r and not r.ok and r.message then
		toast(r.message, false)
	end
end
local boucles: {Tween} = {} -- animations en boucle : jouées fenêtre ouverte, en pause sinon
local function boucle(o: Instance, duree: number, props: {[string]: any}, lineaire: boolean?)
	table.insert(boucles, TweenService:Create(o, TweenInfo.new(duree, if lineaire then Enum.EasingStyle.Linear else Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut, -1, not lineaire), props))
end
-- petite étoile à quatre branches qui scintille
local function scintille(parent: Instance, x: number, y: number, taille: number, z: number, k: number)
	local e = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(taille, taille),
		SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, ZIndex = z, Parent = parent})
	for _, l in {Vector2.new(0.2, 1), Vector2.new(1, 0.2)} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(l.X, l.Y),
			BackgroundColor3 = Color3.fromRGB(255, 240, 170), BorderSizePixel = 0, ZIndex = z, Parent = e}, {coin(0.5)})
	end
	local u = creer("UIScale", {Parent = e})
	boucle(u, 0.7 + (k % 4) * 0.23, {Scale = 0.35})
	return e
end
-- gemme taillée sur une monture dorée (coins du cadre)
local function gemme(parent: Instance, position: UDim2, taille: number, couleur: Color3, z: number)
	local monture = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(taille, taille), Rotation = 45,
		BackgroundColor3 = Color3.fromRGB(255, 200, 70), ZIndex = z, Parent = parent}, {coin(0.18), trait(ENCRE, 3), degrade(170)})
	local pierre = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74),
		BackgroundColor3 = couleur, ZIndex = z + 1, Parent = monture}, {coin(0.15), trait(couleur:Lerp(ENCRE, 0.55), 1.5),
		creer("UIGradient", {Rotation = 45, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(215, 215, 215)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 110, 110))})})})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42),
		BackgroundColor3 = couleur:Lerp(BLANC, 0.45), ZIndex = z + 2, Parent = pierre}, {coin(0.1)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.3, 0.3), Size = UDim2.fromScale(0.18, 0.18),
		BackgroundColor3 = BLANC, BackgroundTransparency = 0.15, ZIndex = z + 3, Parent = pierre}, {coin(0.5)})
	return monture
end
-- bille dorée (rivets du cadre)
local function bille(parent: Instance, position: UDim2, taille: number, z: number)
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(taille, taille), BackgroundColor3 = Color3.fromRGB(255, 214, 90),
		ZIndex = z, Parent = parent}, {coin(0.5), trait(ENCRE, 2), creer("UIGradient", {Rotation = 60, Color = ColorSequence.new(BLANC, Color3.fromRGB(170, 120, 60))})})
end

-- Bouton prix vert de la maquette : lingot, liseré doré, reflet qui balaie, « R$ prix »
type BoutonPrix = {bouton: TextButton, texte: TextLabel, anneau: Frame, reflet: Frame, haut: TextLabel?}
local function boutonPrix(parent: Instance, props: {[string]: any}, ordre: number, petit: string?): BoutonPrix
	props.Text, props.AutoButtonColor, props.BackgroundColor3, props.Parent = "", false, VERT_ROBUX, parent
	props.ZIndex = props.ZIndex or 7
	local z = props.ZIndex
	local b = creer("TextButton", props, {coin(0.3), trait(ENCRE, 3), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, BLANC), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(215, 215, 215)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 120, 120))})})})
	local anneau = creer("Frame", {Name = "AnneauOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 7, 1, 7),
		BackgroundTransparency = 1, ZIndex = z, Parent = b}, {coin(0.32)})
	StyleGloire.cadreOr(anneau, 2.5)
	creer("Frame", {Name = "Lustre", Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.36), BackgroundColor3 = BLANC,
		BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = z + 1, Parent = b}, {coin(0.5)})
	local reflet = Style.reflet(b, boucles, {z = z + 2, arrondi = 0.3, force = 0.55, duree = 0.9, pause = 1.8 + (ordre % 4) * 0.35})
	local haut: TextLabel? = nil
	if petit then
		haut = texte({Name = "Haut", Text = petit, Font = Style.CORPS, TextSize = 15, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.9, 0.36), ZIndex = z + 3, Parent = b})
		contour(haut :: TextLabel, 1.5)
	end
	local t = texte({Name = "Texte", Text = "", TextSize = 34, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, if petit then 0.66 else 0.53), Size = UDim2.fromScale(0.86, if petit then 0.5 else 0.68), ZIndex = z + 3, Parent = b})
	contour(t, 2.5)
	UI.reactif(b, 1.06)
	return {bouton = b, texte = t, anneau = anneau, reflet = reflet, haut = haut}
end

-- ================= Boutons du HUD =================
local railBoutique = RailHUD.bouton({nom = "Boutique", ordre = 2, icone = "👑", texte = "BOUTIQUE", couleur = Color3.fromRGB(110, 74, 24),
	sousTitre = "Offres · Skins"})
local boutonBoutique = railBoutique.bouton
local railVendre = RailHUD.bouton({nom = "VendreDistance", ordre = 4, icone = "📦", texte = "VENDRE LE SAC", couleur = Color3.fromRGB(40, 92, 44),
	sousTitre = "Depuis n'importe où"})
railVendre.visible(false)
local boutonVendre = railVendre.bouton

-- ================= Fenêtre : cadre doré, gemmes aux coins, intérieur brun =================
local F = StyleNain.fenetre(gui, {nom = "BoutiqueRobux", titre = "Boutique", taille = Vector2.new(0.86, 0.8), max = Vector2.new(1160, 660)})
local fenetre = F.contenu
for _, d in F.cadre:GetChildren() do -- décor nain (fer, équerres, plaque) retiré : la maquette a son propre cadre
	if d ~= fenetre and d ~= F.fermer and not (d:IsA("UISizeConstraint") or d:IsA("UIScale") or d:IsA("UICorner")) then
		d:Destroy()
	end
end
for _, d in fenetre:GetChildren() do
	if d:IsA("UIGradient") or d:IsA("UIStroke") then d:Destroy() end
end
-- 20/12 : cadre en images (poutres et ferrures dorées, planche violette, cristaux) ; sans la planche d'images, ancien cadre dessiné
local cadreImage = CadreBoutique.disponible()
F.cadre.BackgroundColor3 = Color3.fromRGB(255, 196, 60)
F.cadre.BackgroundTransparency = if cadreImage then 1 else 0
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 200, 150)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 110, 50))}), Parent = F.cadre})
if not cadreImage then trait(ENCRE, 4).Parent = F.cadre end
-- rainure du cadre : bande sombre puis filet clair
creer("Frame", {Name = "Rainure", Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -14), BackgroundTransparency = 1, ZIndex = 2, Visible = not cadreImage, Parent = F.cadre},
	{coin(0.022), trait(Color3.fromRGB(150, 84, 16), 2.5)})
fenetre.Position, fenetre.Size = UDim2.fromOffset(15, 15), UDim2.new(1, -30, 1, -30)
fenetre.BackgroundColor3 = Color3.fromRGB(48, 29, 16)
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(165, 165, 165)), Parent = fenetre})
trait(ENCRE, 3).Parent = fenetre
if cadreImage then CadreBoutique.fond(fenetre) end
creer("Frame", {Name = "FiletOr", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ZIndex = 3, Visible = not cadreImage, Parent = fenetre},
	{coin(0.016), trait(Color3.fromRGB(214, 150, 50), 1.5, 0.35)})
for _, c in {{0, 0, Color3.fromRGB(60, 140, 255)}, {1, 0, Color3.fromRGB(170, 70, 230)}, {0, 1, Color3.fromRGB(170, 70, 230)}, {1, 1, Color3.fromRGB(170, 70, 230)}} do
	if cadreImage then break end
	gemme(F.cadre, UDim2.new(c[1], if c[1] == 0 then 8 else -8, c[2], if c[2] == 0 then 8 else -8), 40, c[3], 14)
	bille(F.cadre, UDim2.new(c[1], if c[1] == 0 then 40 else -40, c[2], if c[2] == 0 then 30 else -30), 13, 13)
end
-- croix rouge ronde, cerclée d'or (en haut à droite, sur le cadre)
F.fermer.Text = ""
F.fermer.AutoButtonColor = false
F.fermer.BackgroundColor3 = Color3.fromRGB(228, 44, 44)
F.fermer.Position, F.fermer.Size, F.fermer.ZIndex = UDim2.new(1, -20, 0, 20), UDim2.fromOffset(56, 56), 30
for _, d in F.fermer:GetChildren() do
	if d:IsA("UIStroke") or d:IsA("UIPadding") then d:Destroy() end
end
StyleGloire.cadreOr(F.fermer, 4)
degrade(140).Parent = F.fermer
creer("Frame", {Position = UDim2.fromScale(0.18, 0.1), Size = UDim2.fromScale(0.64, 0.34), BackgroundColor3 = BLANC, BackgroundTransparency = 0.7,
	ZIndex = 31, Parent = F.fermer}, {coin(0.5)})
for _, r in {45, -45} do
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.58, 0.16), Rotation = r,
		BackgroundColor3 = BLANC, ZIndex = 32, Parent = F.fermer}, {coin(0.5), trait(ENCRE, 2)})
end

-- Titre « BOUTIQUE » à cheval sur le haut du cadre : planche en bois violette, sinon l'ancien ruban
local planche: GuiObject? = if cadreImage then CadreBoutique.poser(F.cadre) else nil
local ruban, bandeBanniere = Style.ruban(F.cadre, {Name = "Banniere", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0.44, 0, 0, 78), ZIndex = 22, Visible = not cadreImage}, "BOUTIQUE", Color3.fromRGB(150, 54, 206), 54)
creer("UISizeConstraint", {MinSize = Vector2.new(250, 50), MaxSize = Vector2.new(560, 84), Parent = ruban})
local banniere: GuiObject = planche or ruban
StyleGloire.cadreOr(creer("Frame", {Name = "BordOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 4, 1, 4),
	BackgroundTransparency = 1, ZIndex = 27, Parent = bandeBanniere}, {coin(0.24)}), 3)
for _, x in {0.05, 0.95} do
	bille(bandeBanniere, UDim2.fromScale(x, 0.5), 14, 28)
end
Style.reflet(bandeBanniere, boucles, {z = 26, arrondi = 0.22, force = 0.35, duree = 1.4, pause = 3.2})

-- ================= Onglets à gauche, liste à droite =================
local rail = creer("Frame", {Name = "Onglets", Position = UDim2.fromScale(0.012, 0.085), Size = UDim2.fromScale(0.205, 0.9),
	BackgroundColor3 = Color3.fromRGB(30, 18, 10), ZIndex = 4, Parent = fenetre}, {coin(0.04), trait(ENCRE, 3)})
StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6),
	BackgroundTransparency = 1, ZIndex = 4, Parent = rail}, {coin(0.035)}), 1.5)
-- liste des onglets dans son propre cadre (sinon le UIListLayout range aussi le liseré doré) ; ne défile que sur téléphone
local listeOnglets = creer("ScrollingFrame", {Name = "Liste", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
	CanvasSize = UDim2.new(), ScrollingEnabled = false, ScrollBarThickness = 0, ScrollBarImageColor3 = Color3.fromRGB(255, 196, 60),
	ScrollingDirection = Enum.ScrollingDirection.Y, ClipsDescendants = false, ZIndex = 4, Parent = rail}, {
	creer("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})})

local defile = creer("ScrollingFrame", {Position = UDim2.fromScale(0.228, 0.085), Size = UDim2.fromScale(0.762, 0.9), BackgroundTransparency = 1,
	ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = Color3.fromRGB(255, 196, 60), CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = fenetre},
	{creer("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 16)})})

type Carte = {cle: string, prix: number, bouton: BoutonPrix, ligne1: TextLabel, ligneDefaut: string, ligne2: TextLabel, ligne2Defaut: string,
	cadre: Frame, sceau: Frame, liseret: UIStroke, echelle: UIScale, gain: TextLabel?}
local cartes: {Carte} = {}
type Grille = {layout: UIGridLayout, cols: number, ratio: number, mini: number}
local grilles: {Grille} = {}
local tetes: {[number]: Frame} = {} -- en-têtes de section par LayoutOrder (ancres des onglets)

-- En-tête de section : titre doré sur une petite planche violette (20/12) ; sans la planche d'images, entre deux filets à losange
local function entete(ordre: number, titre: string): Frame
	local tete = creer("Frame", {Name = "Section", Size = UDim2.new(1, 0, 0, if cadreImage then 58 else 46), BackgroundTransparency = 1, LayoutOrder = ordre, ZIndex = 4, Parent = defile})
	tetes[ordre] = tete
	for _, s in {0, 1} do
		if cadreImage then break end
		creer("Frame", {AnchorPoint = Vector2.new(s, 0.5), Position = UDim2.fromScale(if s == 0 then 0.03 else 0.97, 0.52), Size = UDim2.new(0.15, 0, 0, 3),
			BackgroundColor3 = Color3.fromRGB(255, 200, 70), BorderSizePixel = 0, ZIndex = 4, Parent = tete}, {creer("UIGradient", {
			Transparency = NumberSequence.new(if s == 0 then 1 else 0, if s == 0 then 0 else 1)})})
		local x = if s == 0 then 0.185 else 0.815
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.52), Size = UDim2.fromOffset(14, 14), Rotation = 45,
			BackgroundColor3 = Color3.fromRGB(255, 214, 90), ZIndex = 5, Parent = tete}, {trait(ENCRE, 2), degrade(170)})
	end
	local t = texte({Name = "TitreCategorie", Text = titre, Font = if cadreImage then Enum.Font.LuckiestGuy else Enum.Font.FredokaOne, TextSize = 38, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if cadreImage then 0.525 else 0.52),
		Size = if cadreImage then UDim2.fromScale(0.8, 0.42) else UDim2.fromScale(0.58, 0.86), ZIndex = 6, Parent = tete})
	local relief = t:Clone()
	relief.Name = "Relief"
	relief:SetAttribute("PasTraduire", true)
	relief.Position = t.Position + UDim2.fromOffset(0, 2)
	relief.TextColor3 = Color3.fromRGB(135, 62, 16)
	relief.ZIndex = 5
	relief.Visible = not cadreImage
	relief.Parent = tete
	t:GetPropertyChangedSignal("Text"):Connect(function() relief.Text = t.Text end)
	contour(relief, 3)
	if cadreImage then CadreBoutique.dorer(t) else StyleGloire.biseau(t) end
	contour(t, if cadreImage then 2 else 1.5)
	if cadreImage then CadreBoutique.rubrique(tete, t) end
	return tete
end

-- Section : en-tête + grille de cartes (cols max, hauteur = largeur × ratio)
local function section(ordre: number, titre: string, _couleur: Color3?, cols: number?, ratio: number?): Frame
	entete(ordre, titre)
	local grille = creer("Frame", {Name = "Grille", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		LayoutOrder = ordre + 1, ZIndex = 4, Parent = defile})
	local g = creer("UIGridLayout", {CellSize = UDim2.new(0.2, -12, 0, 260), CellPadding = UDim2.fromOffset(12, 16),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grille})
	creer("UIAspectRatioConstraint", {AspectRatio = 1 / (ratio or 1.45), Parent = g}) -- hauteur = largeur × ratio, quel que soit l'écran
	table.insert(grilles, {layout = g, cols = cols or 5, ratio = ratio or 1.45, mini = 180})
	return grille
end

-- badges d'accroche : ruban à cheval sur le haut de la carte
local BADGES: {[string]: {any}} = {
	VIP = {"POPULAIRE", Color3.fromRGB(46, 110, 220)},
	PiecesM = {"POPULAIRE", Color3.fromRGB(46, 110, 220)},
	PiecesL = {"MEILLEURE VALEUR", Color3.fromRGB(214, 40, 40)},
	GrandSac = {"INDISPENSABLE", Color3.fromRGB(226, 120, 28)},
	Boost30 = {"PETIT PRIX", Color3.fromRGB(46, 110, 220)},
	FeteRoyale = {"ÉPIQUE", Color3.fromRGB(150, 60, 210)},
	CarnetDore = {"SAISON", Color3.fromRGB(206, 146, 24)},
}
local function badge(c: Frame, info: {any}, ordre: number)
	local r = Style.ruban(c, {Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.015), Size = UDim2.fromScale(0.96, 0.1),
		ZIndex = 12}, info[1], info[2], 18, false)
	local e = creer("UIScale", {Parent = r})
	boucle(e, 0.65 + (ordre % 3) * 0.1, {Scale = 1.06})
end

-- Visuel d'une offre : lueur chaude, étincelles, icône de la planche qui flotte (ancienne vitrine si la planche manque)
local function visuel(c: Frame, def: any, estPasse: boolean, ordre: number, teinte: Color3?, props: {[string]: any})
	local zone = creer("Frame", {Name = "Visuel", BackgroundTransparency = 1, ZIndex = 5, Parent = c})
	for k, v in props do (zone :: any)[k] = v end
	local lueur = Images.lueur(zone, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.35, 1.35),
		ImageColor3 = teinte or Color3.fromRGB(255, 150, 40), ImageTransparency = 0.25, ZIndex = 5})
	if lueur then boucle(lueur, 1.6 + (ordre % 3) * 0.3, {ImageTransparency = 0.5}) end
	local icone = Images.offre(zone, def.cle, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 6})
	if icone then
		boucle(icone, 1.3 + (ordre % 4) * 0.15, {Position = UDim2.fromScale(0.5, 0.45)})
	else
		IconesOffres.vitrine(zone, def, {estPasse = estPasse, dore = true, boucles = boucles, ordre = ordre,
			props = {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), ZIndex = 6}})
	end
	for k, p in {{0.12, 0.18, 0.13}, {0.88, 0.12, 0.1}, {0.9, 0.78, 0.09}} do
		scintille(zone, p[1], p[2], p[3], 7, ordre + k)
	end
	return zone
end

-- ================= Carte d'offre =================
local function carte(parent: Instance, ordre: number, def: any, estPasse: boolean)
	local c = creer("Frame", {Name = def.cle, LayoutOrder = ordre, BackgroundColor3 = BRUN, ZIndex = 4, Parent = parent}, {coin(0.07), trait(ENCRE, 3),
		degrade(140)})
	local echelle = creer("UIScale", {Parent = c})
	local lis = creer("Frame", {Name = "Liseret", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -7, 1, -7),
		BackgroundTransparency = 1, ZIndex = 9, Parent = c}, {coin(0.065)})
	local lisTrait = StyleGloire.cadreOr(lis, 2)
	visuel(c, def, estPasse, ordre, nil, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.72, 0.72),
		SizeConstraint = Enum.SizeConstraint.RelativeXX})
	-- sceau « possédé » (coche dorée), caché tant qu'on ne possède pas l'offre
	local sceau = IconesCarnet.coche(c)
	sceau.AnchorPoint, sceau.Position, sceau.Size, sceau.ZIndex, sceau.Visible = Vector2.new(0.5, 0.5), UDim2.fromScale(0.82, 0.16), UDim2.fromScale(0.3, 0.3), 10, false
	sceau.SizeConstraint = Enum.SizeConstraint.RelativeXX
	local nom = texte({Text = def.nom, TextSize = 24, TextColor3 = CREME, Position = UDim2.fromScale(0.04, 0.585), Size = UDim2.fromScale(0.92, 0.085), ZIndex = 6, Parent = c})
	contour(nom, 2.5)
	local l1 = texte({Text = def.lignes[1] or "", Font = Style.CORPS, TextSize = 18, TextColor3 = Color3.fromRGB(240, 226, 204), Position = UDim2.fromScale(0.05, 0.675),
		Size = UDim2.fromScale(0.9, 0.068), ZIndex = 6, Parent = c})
	contour(l1, 1.5)
	local l2 = texte({Text = def.lignes[2] or "", Font = Style.CORPS, TextSize = 15, TextColor3 = Color3.fromRGB(196, 180, 160), Position = UDim2.fromScale(0.05, 0.748),
		Size = UDim2.fromScale(0.9, 0.058), ZIndex = 6, Parent = c})
	-- paquets de pièces : le montant gagné (à ton niveau) en gros chiffres dorés, la durée de jeu en petit dessous
	local gain: TextLabel? = nil
	local ligneDefaut = def.lignes[1] or ""
	if def.genre == "pieces" then
		nom.Position, nom.Size = UDim2.fromScale(0.04, 0.565), UDim2.fromScale(0.92, 0.08)
		local g = texte({Name = "Gain", Text = "…", TextSize = 40, TextColor3 = BLANC, Position = UDim2.fromScale(0.03, 0.643),
			Size = UDim2.fromScale(0.94, 0.105), ZIndex = 7, Parent = c})
		StyleGloire.biseau(g)
		contour(g, 3)
		gain = g
		ligneDefaut = "pièces · " .. (def.lignes[1] or "")
		l1.Text, l1.TextSize = ligneDefaut, 16
		l1.Position, l1.Size = UDim2.fromScale(0.05, 0.752), UDim2.fromScale(0.9, 0.055)
		l2.Visible = false
	end
	local b = boutonPrix(c, {Name = "Acheter", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.958), Size = UDim2.fromScale(0.84, 0.112)}, ordre)
	b.bouton.Activated:Connect(function()
		acheter(def.cle)
	end)
	if BADGES[def.cle] then
		badge(c, BADGES[def.cle], ordre)
	end
	-- survol / sélection manette : la carte grossit un peu, son liseré s'épaissit
	local function entrer()
		TweenService:Create(echelle, FAST, {Scale = 1.04}):Play()
		TweenService:Create(lisTrait, FAST, {Thickness = 3.5}):Play()
	end
	local function sortir()
		TweenService:Create(echelle, FAST, {Scale = 1}):Play()
		TweenService:Create(lisTrait, FAST, {Thickness = 2}):Play()
	end
	c.MouseEnter:Connect(entrer)
	c.MouseLeave:Connect(sortir)
	b.bouton.SelectionGained:Connect(entrer)
	b.bouton.SelectionLost:Connect(sortir)
	table.insert(cartes, {cle = def.cle, prix = def.prix, bouton = b, ligne1 = l1, ligneDefaut = ligneDefaut, ligne2 = l2,
		ligne2Defaut = def.lignes[2] or "", cadre = c, sceau = sceau, liseret = lisTrait, echelle = echelle, gain = gain})
end

-- ================= À la une (carrousel, BoutiqueALaUne.lua) =================
local allerA: (ancre: string) -> () = function() end
local teteUne = entete(0, "À la une")
local alaune = require(script.Parent:WaitForChild("BoutiqueALaUne")).monter({defile = defile, ordre = 1, boucles = boucles, acheter = acheter,
	allerA = function(a) allerA(a) end})

-- ================= Pièces d'or =================
local grillePieces = section(10, "Pièces d'or")
local n = 0
for _, def in Offres.PRODUITS do
	if def.genre == "pieces" and not def.cache then
		n += 1
		carte(grillePieces, n, def, false)
	end
end

-- ================= Runes : rune Divine au choix, tours gratuits chez Balthazar =================
entete(12, "Rune Divine")
local defDivine = Offres.produit("RuneDivine")
local pouvoirChoisi = Runes.POUVOIRS[1].id
local carteDivine = creer("Frame", {Name = "RuneDivine", LayoutOrder = 13, Size = UDim2.new(1, -8, 0, 250), BackgroundColor3 = Color3.fromRGB(92, 40, 150),
	ZIndex = 4, Parent = defile}, {coin(0.06), trait(ENCRE, 3), creer("UIGradient", {Rotation = 15, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 150, 150)), ColorSequenceKeypoint.new(0.4, BLANC), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 110, 110))})})})
StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8),
	BackgroundTransparency = 1, ZIndex = 12, Parent = carteDivine}, {coin(0.055)}), 2.5)
local runeVue = creer("Frame", {Name = "Rune", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.17, 0.5), Size = UDim2.fromScale(0.86, 0.86),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 5, Parent = carteDivine})
local lueurDivine = Images.lueur(runeVue, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5),
	ImageColor3 = Color3.fromRGB(255, 200, 80), ImageTransparency = 0.15, ZIndex = 5})
if lueurDivine then boucle(lueurDivine, 1.4, {ImageTransparency = 0.45}) end
for k, p in {{0.05, 0.1, 0.14}, {0.95, 0.2, 0.1}, {0.9, 0.92, 0.12}, {0.1, 0.85, 0.09}} do
	scintille(runeVue, p[1], p[2], p[3], 8, k)
end
local runeImage: Instance? = nil
local function montrerRune()
	if runeImage then (runeImage :: Instance):Destroy() end
	runeImage = RunesModeles.icone(runeVue, Runes.cle(pouvoirChoisi, #Runes.RARETES), {Entiere = true, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.95), ZIndex = 7})
	if runeImage then UI.pop(runeImage :: GuiObject, 0.75) end
end
Style.ruban(carteDivine, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.33, 0.13), Size = UDim2.fromScale(0.36, 0.17), ZIndex = 8},
	"LA PLUS PUISSANTE", Color3.fromRGB(214, 40, 40), 20, false)
local titreDivine = texte({Text = "RUNE DIVINE", TextSize = 46, TextColor3 = BLANC, Position = UDim2.fromScale(0.33, 0.24), Size = UDim2.fromScale(0.4, 0.2),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Parent = carteDivine})
StyleGloire.biseau(titreDivine)
contour(titreDivine, 3)
local effetDivine = texte({Text = "", Font = Style.CORPS, TextSize = 19, TextColor3 = Color3.fromRGB(255, 226, 140), Position = UDim2.fromScale(0.33, 0.44),
	Size = UDim2.fromScale(0.42, 0.1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Parent = carteDivine})
contour(effetDivine, 1.5)
-- choix du pouvoir : quatre médaillons
type Medaillon = {bouton: TextButton, trait: UIStroke, id: string}
local medaillons: {Medaillon} = {}
local function choisirPouvoir(id: string)
	pouvoirChoisi = id
	for _, m in medaillons do
		local on = m.id == id
		TweenService:Create(m.bouton, FAST, {BackgroundColor3 = if on then Color3.fromRGB(255, 196, 60) else Color3.fromRGB(60, 34, 110)}):Play()
		m.trait.Thickness = if on then 3 else 1.5
	end
	effetDivine.Text = string.format(Runes.EFFETS[id], Runes.valeur(id, #Runes.RARETES))
	montrerRune()
end
for k, p in Runes.POUVOIRS do
	local b = creer("TextButton", {Name = p.id, Text = "", AutoButtonColor = false, Position = UDim2.fromScale(0.33 + (k - 1) * 0.105, 0.58),
		Size = UDim2.fromScale(0.095, 0.36), BackgroundColor3 = Color3.fromRGB(60, 34, 110), ZIndex = 8, Parent = carteDivine}, {coin(0.18), trait(ENCRE, 2.5), degrade(160)})
	local t = StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -5, 1, -5),
		BackgroundTransparency = 1, ZIndex = 9, Parent = b}, {coin(0.16)}), 1.5)
	local signe = Runes.IMAGE_GRIMOIRE ~= "" and creer("ImageLabel", {Image = Runes.IMAGE_GRIMOIRE, ImageRectOffset = Vector2.new((k - 1) * 160, 800),
		ImageRectSize = Vector2.new(160, 160), ScaleType = Enum.ScaleType.Fit, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.62, 0.62), SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 10, Parent = b})
	if not signe then
		texte({Text = string.sub(p.nom, 1, 1), TextSize = 30, TextColor3 = BLANC, Size = UDim2.fromScale(1, 0.66), ZIndex = 10, Parent = b})
	end
	local nomPouvoir = texte({Text = p.nom, TextSize = 16, TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.96),
		Size = UDim2.fromScale(0.94, 0.28), ZIndex = 10, Parent = b})
	contour(nomPouvoir, 1.5)
	UI.reactif(b, 1.07)
	b.Activated:Connect(function()
		UI.jouer("clic")
		choisirPouvoir(p.id)
	end)
	table.insert(medaillons, {bouton = b, trait = t, id = p.id})
end
local prixDivine = boutonPrix(carteDivine, {Name = "Acheter", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.87, 0.62),
	Size = UDim2.fromScale(0.2, 0.24)}, 3)
prixDivine.texte.Text = ROBUX .. " " .. tostring(defDivine and defDivine.prix or 0)
prixDivine.bouton.Activated:Connect(function()
	acheter("RuneDivine", {pouvoir = pouvoirChoisi})
end)
local noteDivine = texte({Text = "Choisis son pouvoir, elle arrive dans ton sac.", Font = Style.CORPS, TextSize = 15, TextColor3 = Color3.fromRGB(226, 210, 240),
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.87, 0.34), Size = UDim2.fromScale(0.22, 0.2), TextWrapped = true, ZIndex = 8, Parent = carteDivine})
contour(noteDivine, 1.5)

-- Tours gratuits : une carte par tirage, deux boutons (1 tour, 5 tours)
local teteTours = entete(14, "Tours gratuits chez Balthazar")
local grilleTours = creer("Frame", {Name = "Tours", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	LayoutOrder = 15, ZIndex = 4, Parent = defile})
local grilleToursLayout = creer("UIGridLayout", {CellSize = UDim2.new(0.25, -12, 0, 300), CellPadding = UDim2.fromOffset(12, 16),
	HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grilleTours})
creer("UIAspectRatioConstraint", {AspectRatio = 1 / 1.5, Parent = grilleToursLayout})
table.insert(grilles, {layout = grilleToursLayout, cols = 4, ratio = 1.5, mini = 200})
local sansTours = texte({Name = "SansTours", Text = "Les tirages au hasard ne sont pas disponibles dans ton pays.", Font = Style.CORPS, TextSize = 18,
	Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 16, Visible = false, ZIndex = 4, Parent = defile})
contour(sansTours, 1.5)
local reserveTours: {TextLabel} = {}
for palier, tirage in Runes.TIRAGES do
	local c = creer("Frame", {Name = tirage.nom, LayoutOrder = palier, BackgroundColor3 = BRUN, ZIndex = 4, Parent = grilleTours}, {coin(0.07), trait(ENCRE, 3), degrade(140)})
	StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -7, 1, -7),
		BackgroundTransparency = 1, ZIndex = 9, Parent = c}, {coin(0.065)}), 2)
	local un, cinq = Offres.produit("Tours" .. tirage.nom .. "1"), Offres.produit("Tours" .. tirage.nom .. "5")
	visuel(c, un or {cle = "", genre = "tours", nom = "", lignes = {}}, false, palier, tirage.couleur, {AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.26), Size = UDim2.fromScale(0.66, 0.66), SizeConstraint = Enum.SizeConstraint.RelativeXX})
	if palier == #Runes.TIRAGES then
		badge(c, {"MEILLEURES CHANCES", Color3.fromRGB(214, 40, 40)}, palier)
	end
	local nom = texte({Text = "TIRAGE " .. string.upper(tirage.nom), TextSize = 26, TextColor3 = BLANC, Position = UDim2.fromScale(0.04, 0.5),
		Size = UDim2.fromScale(0.92, 0.09), ZIndex = 6, Parent = c})
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(tirage.couleur:Lerp(BLANC, 0.5), tirage.couleur), Parent = nom})
	contour(nom, 2.5)
	local chances = texte({Text = string.format("Chances de Divine : %d %%", tirage.chances[#tirage.chances] or 0), Font = Style.CORPS, TextSize = 16,
		TextColor3 = Color3.fromRGB(240, 226, 204), Position = UDim2.fromScale(0.05, 0.595), Size = UDim2.fromScale(0.9, 0.06), ZIndex = 6, Parent = c})
	contour(chances, 1.5)
	reserveTours[palier] = texte({Text = "", Font = Style.CORPS, TextSize = 15, TextColor3 = StyleGloire.OR_CLAIR, Position = UDim2.fromScale(0.05, 0.66),
		Size = UDim2.fromScale(0.9, 0.055), ZIndex = 6, Parent = c})
	contour(reserveTours[palier], 1.5)
	for k, def in {un, cinq} do
		if def then
			local b = boutonPrix(c, {Name = def.cle, AnchorPoint = Vector2.new(if k == 1 then 0 else 1, 1),
				Position = UDim2.fromScale(if k == 1 then 0.06 else 0.94, 0.965), Size = UDim2.fromScale(0.42, 0.22)}, palier + k,
				if def.n == 1 then "1 tour" else string.format("%d tours", def.n or 5))
			b.texte.Text = ROBUX .. " " .. tostring(def.prix)
			b.bouton.Activated:Connect(function()
				acheter(def.cle)
			end)
		end
	end
end

-- ================= Skins et code secret (BoutiquePanoplies.lua) =================
local rafraichirPlusTard: () -> () = function() end
local panoplies = require(script.Parent:WaitForChild("BoutiquePanoplies")).monter({defile = defile, ordre = 20, boucles = boucles,
	scene = fenetre, action = action, toast = toast, rafraichir = function() rafraichirPlusTard() end, section = section})

-- ================= Avantages, offres, serveur =================
local grillePasses = section(30, "Avantages à vie")
for i, pass in Offres.PASSES do
	carte(grillePasses, i, pass, true)
end
local grilleProduits = section(32, "Offres")
local CACHES_OFFRES = {serveur = true, pluie = true, pieces = true, rune = true, tours = true}
n = 0
for _, def in Offres.PRODUITS do
	if not def.cache and not CACHES_OFFRES[def.genre] then
		n += 1
		carte(grilleProduits, n, def, false)
	end
end
-- 05/12 · offres collectives (Collectif.lua) : l'acheteur est annoncé, tout le serveur en profite
local grilleServeur = section(34, "Pour tout le serveur")
n = 0
for _, def in Offres.PRODUITS do
	if not def.cache and (def.genre == "serveur" or def.genre == "pluie") then
		n += 1
		carte(grilleServeur, n, def, false)
	end
end

-- ================= Mécènes (05/12) : 10 premiers de la semaine et de toujours (Mecenes.lua) =================
entete(40, "Mécènes du royaume")
local tableauMecenes = creer("Frame", {Name = "Mecenes", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1, LayoutOrder = 41, ZIndex = 4, Parent = defile})
creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0.02, 0), Parent = tableauMecenes})
local colonnesMecenes: {[string]: Frame} = {}
for k, info in {{"semaine", "CETTE SEMAINE"}, {"total", "DE TOUS LES TEMPS"}} do
	local col = creer("Frame", {Name = info[1], LayoutOrder = k, Size = UDim2.new(0.47, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = BRUN, ZIndex = 4, Parent = tableauMecenes}, {coin(0.05), trait(ENCRE, 3), degrade(150),
		creer("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}),
		creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)})})
	StyleGloire.cadreOr(col, 2)
	local t = texte({Text = info[2], TextSize = 22, TextColor3 = StyleGloire.OR_CLAIR, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 0, ZIndex = 5, Parent = col})
	contour(t, 2)
	colonnesMecenes[info[1]] = col
end
local moiMecene = texte({Name = "MoiMecene", Text = "", Font = Style.CORPS, TextSize = 17, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 42,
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
			local ligne = texte({Text = string.format("%d. %s ·  %s", rang, tostring(l.nom), UI.milliers(tonumber(l.robux) or 0)),
				Font = if rang <= 3 then Style.TITRE else Style.CORPS, TextSize = if rang == 1 then 20 else 17, TextColor3 = couleur,
				TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, if rang == 1 then 28 else 22), LayoutOrder = rang, ZIndex = 5, Parent = col})
			contour(ligne, 1.5)
		end
	end
end

-- ================= Onglets =================
type Onglet = {cle: string, ancre: GuiObject, bouton: TextButton, nom: TextLabel, icone: GuiObject, lis: UIStroke}
local onglets: {Onglet} = {}
local ONGLETS = {
	{"une", "etoile", "À la une", teteUne},
	{"pieces", "pieces", "Pièces d'or", tetes[10], true},
	{"runes", "rune", "Runes", tetes[12], true},
	{"skins", "casque", "Skins", tetes[20]},
	{"code", "ticket", "Code", tetes[22]},
	{"avantages", "couronne", "Avantages", tetes[30]},
	{"offres", "cadeau", "Offres", tetes[32]},
	{"serveur", "globe", "Serveur", tetes[34]},
	{"mecenes", "trophee", "Mécènes", tetes[40]},
}
local EMOJIS = {une = "⭐", pieces = "💰", runes = "🔮", skins = "⚔️", code = "🔑", avantages = "👑", offres = "🎁", serveur = "🌍", mecenes = "🏆"}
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
		TweenService:Create(o.bouton, FAST, {BackgroundColor3 = if on then Color3.fromRGB(255, 196, 46) else VIOLET}):Play()
		o.lis.Color = if on then Color3.fromRGB(255, 244, 200) else Color3.fromRGB(230, 170, 60)
		if on and listeOnglets.ScrollingEnabled then -- téléphone : garde l'onglet actif au milieu de la colonne
			local s = echelleListe()
			local y = (o.bouton.AbsolutePosition.Y + o.bouton.AbsoluteSize.Y / 2 - listeOnglets.AbsolutePosition.Y) / s + listeOnglets.CanvasPosition.Y
			local vue = listeOnglets.AbsoluteWindowSize.Y / s
			TweenService:Create(listeOnglets, FAST, {CanvasPosition = Vector2.new(0,
				math.clamp(y - vue / 2, 0, math.max(0, listeOnglets.CanvasSize.Y.Offset - vue)))}):Play()
		end
	end
end
local defilement: Tween? = nil
allerA = function(cle: string)
	for _, o in onglets do
		if o.cle == cle then
			local s = echelleListe()
			local cible = (o.ancre.AbsolutePosition.Y - defile.AbsolutePosition.Y) / s + defile.CanvasPosition.Y - 4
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
		BackgroundColor3 = VIOLET, ZIndex = 5, Parent = listeOnglets}, {coin(0.2), trait(ENCRE, 2.5), degrade(150)})
	local lis = StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -5, 1, -5),
		BackgroundTransparency = 1, ZIndex = 6, Parent = b}, {coin(0.18)}), 1.5)
	local proprietes = {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.03, 0.5), Size = UDim2.fromScale(1.15, 1.15),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 7}
	local icone: GuiObject = Images.onglet(b, info[2], proprietes) or texte({Text = EMOJIS[info[1]], Font = Enum.Font.GothamBold, TextSize = 30,
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.05, 0.5), Size = UDim2.fromScale(0.3, 0.75), ZIndex = 7, Parent = b})
	local nom = texte({Text = info[3], Font = Enum.Font.FredokaOne, TextSize = 26, TextColor3 = CREME, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.36, if info[5] then 0.59 else 0.5),
		Size = UDim2.fromScale(0.6, 0.56), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Parent = b})
	contour(nom, 2)
	if info[5] then -- ruban « NOUVEAU » violet en haut à droite
		local new = creer("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 6, 0, 2), Size = UDim2.new(0.5, 0, 0.36, 0), Rotation = 6,
			BackgroundColor3 = Color3.fromRGB(170, 60, 220), ZIndex = 9, Parent = b}, {coin(0.3), trait(ENCRE, 2), degrade(170),
			creer("UISizeConstraint", {MaxSize = Vector2.new(92, 22)})})
		local tn = texte({Text = "NOUVEAU", TextSize = 14, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.fromScale(0.9, 0.8), ZIndex = 10, Parent = new})
		contour(tn, 1.5)
		local e = creer("UIScale", {Parent = new})
		boucle(e, 0.55, {Scale = 1.12})
	end
	UI.reactif(b, 1.05)
	b.Activated:Connect(function()
		allerA(info[1])
	end)
	table.insert(onglets, {cle = info[1], ancre = info[4], bouton = b, nom = nom, icone = icone, lis = lis})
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
			if o.ancre.Visible and y <= haut and y > meilleur then
				meilleur, choix = y, o.cle
			end
		end
	end
	marquer(choix)
end)
-- téléphone (fenêtre étroite) : colonne un peu plus large, cases de hauteur fixe avec icône et nom, qui défile au doigt
local function ajusterOnglets()
	local l = fenetre.AbsoluteSize.X / echelleListe()
	if l < 60 then return end
	local etroit = l < 730
	local part = if etroit then math.clamp(172 / l, 0.25, 0.3) else 0.205
	rail.Size = UDim2.fromScale(part, 0.9)
	defile.Position = UDim2.fromScale(part + 0.023, 0.085)
	defile.Size = UDim2.fromScale(0.967 - part, 0.9)
	listeOnglets.ScrollingEnabled, listeOnglets.ClipsDescendants = etroit, etroit
	listeOnglets.ScrollBarThickness = if etroit then 4 else 0
	listeOnglets.CanvasSize = UDim2.fromOffset(0, if etroit then #onglets * 42 + 24 else 0)
	for _, o in onglets do
		o.bouton.Size = if etroit then UDim2.new(1, 0, 0, 36) else UDim2.new(1, 0, 1 / #ONGLETS, -6)
		o.icone.Size = if etroit then UDim2.fromScale(1, 1) else UDim2.fromScale(1.15, 1.15)
		o.nom.Position = UDim2.fromScale(if etroit then 0.3 else 0.36, o.nom.Position.Y.Scale)
		o.nom.Size = UDim2.fromScale(if etroit then 0.67 else 0.6, 0.56)
	end
end
fenetre:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajusterOnglets)
ajusterOnglets()
marquer("une")

-- Grilles : autant de colonnes que la largeur le permet (au plus `cols`), hauteur proportionnelle à la largeur
local function ajusterGrilles()
	local l = defile.AbsoluteWindowSize.X / echelleListe() - 24
	if l < 60 then
		return
	end
	for _, g in grilles do
		local cols = math.clamp(math.floor(l / g.mini), 2, g.cols)
		g.layout.CellSize = UDim2.new(1 / cols, -12, 0, math.floor((l / cols - 12) * g.ratio))
	end
	carteDivine.Size = UDim2.new(1, -8, 0, math.clamp(math.floor(l / 3.4), 190, 280))
end
defile:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(ajusterGrilles)
choisirPouvoir(pouvoirChoisi)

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
		elseif c.ligne1.Text ~= c.ligneDefaut then
			c.ligne1.Text = c.ligneDefaut
			c.ligne1.TextColor3 = Color3.fromRGB(240, 226, 204)
		end
	end
end

local function peindre()
	for _, c in cartes do
		local possede = etat and ((etat.passes and etat.passes[c.cle]) or (c.cle == "CarnetDore" and etat.carnetDore))
		c.bouton.texte.Text = if possede then (if c.cle == "CarnetDore" then "ACTIVÉE" else "POSSÉDÉ") else ROBUX .. " " .. tostring(c.prix)
		c.bouton.bouton.BackgroundColor3 = if possede then T.Inactif else VERT_ROBUX
		c.bouton.anneau.Visible = not possede
		c.bouton.reflet.Visible = not possede
		c.sceau.Visible = if possede then true else false
		-- paquets de pièces : montant réel à ton niveau, en gros
		local montant = etat and etat.montants and etat.montants[c.cle]
		if c.gain then
			c.gain.Text = if montant then "+" .. UI.milliers(montant) else "…"
		end
	end
	-- tours de runes : cachés là où les achats au hasard sont interdits ; réserve de tours de chaque tirage
	local restreint = etat == nil or etat.restreint ~= false
	teteTours.Visible, grilleTours.Visible = not restreint, not restreint
	sansTours.Visible = restreint and etat ~= nil
	for palier, l in reserveTours do
		local nb = if etat and type(etat.tours) == "table" then tonumber(etat.tours[palier]) or 0 else 0
		l.Text = if nb > 0 then string.format("Tours en réserve : %d", nb) else ""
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
		GuiService.SelectedObject = cartes[1].bouton.bouton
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
