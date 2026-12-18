-- Carnet saisonnier · SCRIPT CLIENT (refonte de l'économie, phase 3b ; habillage « Gloire des mineurs » le 30/11)
-- Serveur : Carnet.lua et CarnetJeu.server.lua (remote « CarnetAction », événement « CarnetMaj », attributs « Carnet… »).
-- * bouton « Carnet » dans le rail du HUD (RailHUD) : niveau, barre d'XP, pastille rouge des récompenses à récupérer ;
-- * fenêtre au style nain (StyleNain) : médaillon du niveau à rayons tournants, titre de saison doré, compte à rebours,
--   barre d'XP rivetée avec reflet qui balaie ;
-- * 30 paliers sur deux voies : voie libre (pierre et fer) et voie dorée (bande d'or, reflet qui balaie, étincelles,
--   cartes cerclées d'or au liseré tournant). Rail central avec médaillons des niveaux, colonne du niveau en cours éclairée ;
-- * logos dessinés (IconesCarnet) : pièce d'or gravée, tas de pièces selon le montant, vente ×2, enclume ; minerais en 3D
--   (IconesObjets, vrais modèles du jeu) ;
-- * états : récupérable (halo qui pulse, étiquette « PRÊT »), verrouillé (voilé + cadenas), récupéré (sceau coché) ;
-- * récupération : sceaux qui tombent, gerbe sur chaque carte et pièces qui volent jusqu'au médaillon.
-- Les cartes sont des boutons (souris, tactile, manette) : carte prête = « Tout récupérer », carte dorée verrouillée = achat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Dessins = require(script.Parent:WaitForChild("IconesCarnet"))
local CelebrationPioche = require(script.Parent:WaitForChild("CelebrationPioche"))
local Forge = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Forge"))
local OffresRobux = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("OffresRobux"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CarnetSaison"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 19
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local NIVEAUX = 30
local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local OR_PALE = Color3.fromRGB(255, 232, 160)
local ENCRE = Color3.fromRGB(18, 10, 6)
-- couleur de chaque genre de récompense (liseré, halo du socle, texte)
local TEINTES = {
	pieces = T.Or,
	minerais = Color3.fromRGB(120, 205, 255),
	boost = Color3.fromRGB(196, 130, 255),
	reparation = Color3.fromRGB(130, 226, 140),
	pioche = Color3.fromRGB(61, 255, 138), -- pioche exclusive (niveau 10 de la voie dorée : Dragon de Jade)
}
local GRAND = Color3.fromRGB(255, 140, 40)

-- nom affiché d'un minerai → identifiant (le serveur n'envoie que le texte « 3 Fer + 2 Or »)
local NOM_VERS_ID: {[string]: string} = {}
for id, m in Forge.MINERAIS do
	NOM_VERS_ID[(m :: any).nom or id] = id
end

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
-- Polices : LuckiestGuy (titres, niveaux, montants : grosse, ronde, très lisible), FredokaOne (phrases)
local POLICE = Enum.Font.LuckiestGuy
local CORPS = Enum.Font.FredokaOne
local function texte(props: {[string]: any}): TextLabel
	local max = math.floor((props.TextSize or 22) * 1.35)
	props.TextSize = nil
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.TextScaled = true
	local f = props.Font
	props.Font = if f == Enum.Font.GothamBold then CORPS elseif f == nil or f == Enum.Font.GothamBlack or f == Enum.Font.Fantasy then POLICE else f
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 7})})
end
local function cerne(l: TextLabel, e: number?)
	creer("UIStroke", {Thickness = e or 2, Color = ENCRE, Transparency = 0, LineJoinMode = Enum.LineJoinMode.Round, Parent = l})
end
-- Ombre portée d'un texte (copie sombre décalée, suit le texte)
local function ombreTexte(l: TextLabel, dx: number?, dy: number?)
	local o = l:Clone()
	for _, e in o:GetChildren() do
		if not e:IsA("UITextSizeConstraint") then e:Destroy() end
	end
	o.Name = "Ombre"
	o.TextColor3 = Color3.new(0, 0, 0)
	o.TextTransparency = 0.45
	o.Position = l.Position + UDim2.fromOffset(dx or 2, dy or 4)
	o.ZIndex = math.max(0, l.ZIndex - 1)
	o.Parent = l.Parent
	l:GetPropertyChangedSignal("Text"):Connect(function()
		o.Text = l.Text
	end)
	l:GetPropertyChangedSignal("Visible"):Connect(function()
		o.Visible = l.Visible
	end)
end
local function degradeT(cles: {{number}}, rotation: number?): UIGradient
	local k = {}
	for _, c in cles do
		table.insert(k, NumberSequenceKeypoint.new(c[1], c[2]))
	end
	return creer("UIGradient", {Rotation = rotation or 0, Transparency = NumberSequence.new(k)})
end
-- bande de lumière transparente (reflet qui balaie : on fait glisser son Offset de -1 à 1)
local function bandeReflet(force: number): UIGradient
	return degradeT({{0, 1}, {0.4, 1}, {0.5, 1 - force}, {0.6, 1}, {1, 1}}, 18)
end
local function duree(s: number): string
	s = math.max(0, s)
	local j, h = s // 86400, (s % 86400) // 3600
	if j > 0 then return string.format("%d j %d h", j, h) end
	return string.format("%d h %02d min", h, (s % 3600) // 60)
end

-- Boucles infinies (rayons, reflets, étincelles, pulsation) : jouées seulement fenêtre ouverte
local boucles: {Tween} = {}
local function boucle(o: Instance, info: TweenInfo, props: {[string]: any})
	UI.boucle(o, info, props, boucles)
end
local function infiniLent(d: number, delai: number?): TweenInfo
	return TweenInfo.new(d, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, delai or 0)
end

-- ================= Bouton du HUD =================
local rail = RailHUD.bouton({nom = "Carnet", ordre = 1, icone = "⭐", texte = "PASSE DU MINEUR · NIV 0"})
rail.visible(false)
local bouton = rail.bouton

-- ================= Fenêtre =================
-- 17/12 : la fenêtre EST la maquette « Passe de combat du Mineur » (assets/passe, découpée par assets/passe/decoupe.py) :
-- fond en deux images (cadre de fer, titre en planche entre les cristaux d'ambre, médaillon, plaque d'XP, étiquettes des
-- voies, légende, boutons), textes et chiffres effacés puis réécrits ici (traduits, à jour). Cartes et onglets des
-- niveaux : pièces de la maquette étirées en 9 tranches (passe_pieces.png). Récompenses et règles inchangées.
local IMG_GAUCHE = "rbxassetid://133545416878984" -- passe_fond_gauche.png (821 × 892)
local IMG_DROITE = "rbxassetid://121139812172472" -- passe_fond_droite.png (821 × 892)
local IMG_PIECES = "rbxassetid://123704083803204" -- passe_pieces.png (240 × 180)
local LARG, HAUT, DY = 1642, 892, 23 -- taille du fond ; DY = haut de la maquette rogné
local PIECES = { -- {x, y, largeur, hauteur} dans passe_pieces.png
	or_ = {0, 0, 76, 174}, ardoise = {80, 0, 76, 153}, onglet = {160, 0, 76, 54}, ongletOr = {160, 60, 78, 67},
}
-- position / taille en pixels de la maquette (1672 × 941) → échelle de la fenêtre
local function P(x: number, y: number): UDim2
	return UDim2.fromScale(x / LARG, (y - DY) / HAUT)
end
local function Z(x0: number, y0: number, x1: number, y1: number): (UDim2, UDim2)
	return P(x0, y0), UDim2.fromScale((x1 - x0) / LARG, (y1 - y0) / HAUT)
end
local BRUN_TEXTE = Color3.fromRGB(58, 30, 6)

local F = StyleNain.fenetre(gui, {nom = "Carnet", titre = "Passe de combat du Mineur", max = Vector2.new(1500, 815)})
-- on garde de la fenêtre commune l'ouverture, la fermeture (Échap, manette, curseur) et le bouton X ; tout l'habillage
-- vient de l'image
for _, e in F.cadre:GetChildren() do
	if e ~= F.contenu and e ~= F.fermer and not e:IsA("UISizeConstraint") and not e:IsA("UIScale") then
		e:Destroy()
	end
end
F.cadre.BackgroundTransparency = 1
creer("UIAspectRatioConstraint", {AspectRatio = LARG / HAUT, Parent = F.cadre})
local fenetre = F.contenu
for _, e in fenetre:GetChildren() do
	e:Destroy()
end
fenetre.Position = UDim2.fromScale(0, 0)
fenetre.Size = UDim2.fromScale(1, 1)
fenetre.BackgroundTransparency = 1
for k, img in {IMG_GAUCHE, IMG_DROITE} do
	creer("ImageLabel", {Name = "Fond" .. k, Image = img, BackgroundTransparency = 1, Position = UDim2.fromScale((k - 1) * 0.5, 0),
		Size = UDim2.fromScale(0.5, 1), ZIndex = 1, Parent = fenetre})
end
-- bouton X : zone invisible sur la croix rouge de l'image
do
	local f = F.fermer
	for _, e in f:GetChildren() do
		if not e:IsA("UIScale") then e:Destroy() end
	end
	f.Text = ""
	f.BackgroundTransparency = 1
	f.AutoButtonColor = false
	f.AnchorPoint = Vector2.new(0, 0)
	f.Position, f.Size = Z(1497, 150, 1615, 258)
	f.ZIndex = 20
end

-- Texte posé sur l'image (zone en pixels de la maquette)
local function ecrit(txt: string, x0: number, y0: number, x1: number, y1: number, props: {[string]: any}?): TextLabel
	local pr = props or {}
	pr.Text = txt
	pr.TextSize = pr.TextSize or 60
	pr.TextColor3 = pr.TextColor3 or BLANC
	pr.ZIndex = pr.ZIndex or 5
	pr.Position, pr.Size = Z(x0, y0, x1, y1)
	pr.Parent = pr.Parent or fenetre
	local l = texte(pr)
	return l
end

-- ---------- Titre, saison, compte à rebours ----------
local titre = ecrit("PASSE DE COMBAT DU MINEUR", 490, 78, 1192, 148, {TextSize = 80})
UI.dore(titre, 4)
local sousTitre = ecrit("", 600, 166, 1080, 210, {TextSize = 60})
cerne(sousTitre, 3)
local temps = ecrit("", 728, 224, 998, 266, {TextSize = 50, TextColor3 = Color3.fromRGB(255, 226, 120), TextXAlignment = Enum.TextXAlignment.Left})
cerne(temps, 2.5)

-- ---------- Médaillon du niveau (cœur repeint dans l'image ; « NIV » et le niveau écrits ici) ----------
local medaillon = creer("Frame", {Name = "Medaillon", BackgroundTransparency = 1, ZIndex = 4, Parent = fenetre})
medaillon.Position, medaillon.Size = Z(134, 267, 278, 411)
local niv = texte({Text = "NIV", TextSize = 70, TextColor3 = Color3.fromRGB(255, 246, 220), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.23), Size = UDim2.fromScale(0.62, 0.26), ZIndex = 6, Parent = medaillon})
cerne(niv, 3.5)
local badge = texte({Text = "0", TextSize = 140, TextColor3 = Color3.fromRGB(255, 246, 220), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.63), Size = UDim2.fromScale(0.8, 0.56), ZIndex = 6, Parent = medaillon})
cerne(badge, 4.5)

-- ---------- Barre d'XP (plaque de l'image) ----------
local texteXP = ecrit("", 96, 470, 296, 504, {TextSize = 50})
cerne(texteXP, 3)
local fondXP = creer("Frame", {BackgroundColor3 = Color3.fromRGB(26, 22, 22), ClipsDescendants = true, ZIndex = 4, Parent = fenetre},
	{coin(0.5), trait(NOIR, 1.5, 0.3)})
fondXP.Position, fondXP.Size = Z(96, 510, 300, 530)
local barreXP = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = BLANC, ZIndex = 5, Parent = fondXP}, {coin(0.5)})
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 120)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 200, 30)), ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 140, 10))}), Parent = barreXP})
local refletXP = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, ZIndex = 6, Parent = barreXP}, {coin(0.5)})
local gReflet = bandeReflet(0.75)
gReflet.Parent = refletXP
gReflet.Offset = Vector2.new(-1, 0)
boucle(gReflet, TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 0.8), {Offset = Vector2.new(1, 0)})
local braise = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromScale(1, 1),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(255, 240, 190), ZIndex = 7, Parent = barreXP},
	{coin(0.5), trait(T.Braise, 3, 0.35)})
boucle(braise, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.5})
ecrit("Mine, combats, rends des quêtes, forge, pêche : tout fait progresser ton Passe du Mineur.", 92, 572, 302, 676,
	{Font = Enum.Font.GothamBold, TextSize = 26, TextColor3 = StyleGloire.SOUS_TITRE, TextWrapped = true})

-- ---------- Étiquettes des voies (cartes de l'image : couronne, cadeau) ----------
local td = ecrit("VOIE\nDORÉE", 334, 462, 396, 514, {TextSize = 40, TextColor3 = Color3.fromRGB(255, 236, 170)})
creer("UIStroke", {Thickness = 2.5, Color = Color3.fromRGB(70, 32, 2), LineJoinMode = Enum.LineJoinMode.Round, Parent = td})
local etatDore = ecrit("", 330, 516, 400, 536, {TextSize = 22, TextColor3 = Color3.fromRGB(255, 226, 150)})
cerne(etatDore, 1.5)
local cadenasBan = Dessins.cadenas(fenetre)
cadenasBan.AnchorPoint = Vector2.new(0.5, 0.5)
cadenasBan.Position = P(392, 392)
cadenasBan.Size = UDim2.fromScale(26 / LARG, 26 / HAUT)
cadenasBan.ZIndex = 6
local tl = ecrit("VOIE\nGRATUITE", 330, 625, 400, 670, {TextSize = 36})
cerne(tl, 2.5)

-- ---------- Piste des niveaux ----------
-- dans la piste (hauteur 383 px de maquette) : onglets 55 px, voie dorée 174 px, 2 px, voie gratuite 152 px
local PISTE_H = 700 - 317
local TETE = 55 / PISTE_H
local DORE_Y, DORE_H = 55 / PISTE_H, 174 / PISTE_H
local LIBRE_Y, LIBRE_H = 231 / PISTE_H, 152 / PISTE_H
local defile = creer("ScrollingFrame", {BackgroundTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 5,
	ScrollBarImageColor3 = T.Or, HorizontalScrollBarInset = Enum.ScrollBarInset.None, CanvasSize = UDim2.fromOffset(NIVEAUX * 80 + 4, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.None, ElasticBehavior = Enum.ElasticBehavior.Always, Selectable = false, BorderSizePixel = 0,
	ZIndex = 3, Parent = fenetre})
defile.Position, defile.Size = Z(405, 317, 1611, 700)
-- colonne du niveau en cours (cadre d'or lumineux, comme le niveau 7 de la maquette)
local faisceau = creer("Frame", {Size = UDim2.new(0, 80, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 214, 110), BackgroundTransparency = 0.86,
	BorderSizePixel = 0, ZIndex = 25, Visible = false, Parent = defile}, {coin(0.06), trait(Color3.fromRGB(255, 230, 120), 3, 0)})
boucle(faisceau, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.95})
-- reflet qui balaie la voie dorée (par-dessus les cartes, ne capte pas les clics)
local balayage = creer("Frame", {Position = UDim2.fromScale(0, DORE_Y), Size = UDim2.fromScale(1, DORE_H), BackgroundColor3 = BLANC,
	BorderSizePixel = 0, ZIndex = 30, Parent = defile})
local gBalayage = degradeT({{0, 1}, {0.46, 1}, {0.5, 0.78}, {0.54, 1}, {1, 1}}, 25)
gBalayage.Parent = balayage
gBalayage.Offset = Vector2.new(-1, 0)
boucle(gBalayage, TweenInfo.new(5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 1.2), {Offset = Vector2.new(1, 0)})

-- ---------- Bas : légende (image) et boutons (zones invisibles sur les boutons de l'image) ----------
cerne(ecrit("RÉCUPÉRÉ", 226, 778, 336, 812, {TextSize = 40, TextXAlignment = Enum.TextXAlignment.Left}), 2)
cerne(ecrit("PRÊT", 520, 758, 608, 790, {TextSize = 40, TextColor3 = Color3.fromRGB(255, 236, 170)}), 2)
local faux = ecrit("RÉCUPÉRER", 470, 806, 630, 838, {TextSize = 40, TextColor3 = BRUN_TEXTE})
creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(255, 230, 150), Parent = faux})

type BoutonImage = {bouton: TextButton, texte: TextLabel, definir: (string, Color3, boolean) -> ()}
local function zoneBouton(nom: string, x0: number, y0: number, x1: number, y1: number): TextButton
	local b = creer("TextButton", {Name = nom, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, ZIndex = 8, Selectable = true,
		Parent = fenetre})
	b.Position, b.Size = Z(x0, y0, x1, y1)
	UI.reactif(b, 1.03)
	return b
end
-- Tout récupérer : bouton d'ardoise de l'image ; halo d'or qui pulse quand il y a quelque chose à prendre
local recuperer: BoutonImage
do
	local b = zoneBouton("Recuperer", 1425, 738, 1628, 868)
	local halo = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 210, 80), BackgroundTransparency = 0.8,
		Visible = false, ZIndex = 7, Parent = b}, {coin(0.14), trait(Color3.fromRGB(255, 220, 90), 4, 0)})
	boucle(halo, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.95})
	local l = texte({Text = "", TextSize = 46, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.6), ZIndex = 9, Parent = b})
	cerne(l, 3)
	recuperer = {bouton = b, texte = l, definir = function(txt: string, _couleur: Color3, actif: boolean)
		l.Text = txt
		b.Active = actif
		halo.Visible = actif
		l.TextTransparency = if actif then 0 else 0.3
	end}
end
-- Débloquer la voie dorée : bouton d'or de l'image (texte et prix réécrits) ; une fois achetée, il l'annonce
local noteDoree: TextLabel
local acheter: BoutonImage
do
	local b = zoneBouton("AcheterDore", 1012, 734, 1408, 876)
	local l = ecrit("DÉBLOQUER LA VOIE DORÉE", 1046, 758, 1384, 800, {TextSize = 52, TextColor3 = BRUN_TEXTE, ZIndex = 9})
	creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(255, 236, 170), Parent = l})
	local offre = OffresRobux.produit("CarnetDore")
	local prix = ecrit("\u{E002} " .. tostring(if offre then offre.prix else 499), 1120, 800, 1320, 860,
		{TextSize = 70, TextColor3 = BRUN_TEXTE, ZIndex = 9})
	creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(255, 236, 170), Parent = prix})
	noteDoree = ecrit("", 1040, 760, 1390, 856, {TextSize = 52, TextColor3 = BRUN_TEXTE, ZIndex = 9})
	creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(255, 236, 170), Parent = noteDoree})
	acheter = {bouton = b, texte = l, definir = function(txt: string, _couleur: Color3, actif: boolean)
		l.Text = txt
		b.Active = actif
	end}
	b:GetPropertyChangedSignal("Visible"):Connect(function()
		l.Visible, prix.Visible = b.Visible, b.Visible
	end)
end
acheter.definir("DÉBLOQUER LA VOIE DORÉE", T.Or, true)
local acheterDore = acheter.bouton
local function lancerAchat()
	local rf = ReplicatedStorage:FindFirstChild("RobuxAction")
	if not (rf and rf:IsA("RemoteFunction")) then return end
	local ok, r = pcall(function()
		return rf:InvokeServer({action = "acheter", cle = "CarnetDore"})
	end)
	if ok and type(r) == "table" and not r.ok and r.message then
		toast(r.message, false)
	end
end
acheterDore.Activated:Connect(lancerAchat)

-- ================= Cartes des paliers =================
type Carte = {bouton: TextButton, dore: boolean, grand: boolean, i: number, zone: Frame, socle: Frame, dessin: Instance?, cle: string?,
	vps: {ViewportFrame}, texte: TextLabel, voile: Frame, cadenas: Frame, coche: Frame, halo: Frame, haloTrait: UIStroke, etiquette: Frame,
	liseret: UIStroke?, etat: string}
type Colonne = {cadre: Frame, noeud: ImageLabel, numero: TextLabel, libre: Carte, dore: Carte}
local colonnes: {Colonne} = {}
local largeur = 80
local pretes: {Carte} = {}
local surCarte: (Carte) -> ()
local tranches: {ImageLabel} = {} -- images en 9 tranches (bord mis à l'échelle de la carte)

-- Image d'une pièce de la maquette, étirée en 9 tranches (le cadre garde son épaisseur, l'intérieur s'étire)
local function pieceImage(cle: string, bord: number, props: {[string]: any}): ImageLabel
	local p = PIECES[cle]
	props.Image = IMG_PIECES
	props.BackgroundTransparency = 1
	props.ImageRectOffset = Vector2.new(p[1], p[2])
	props.ImageRectSize = Vector2.new(p[3], p[4])
	props.ScaleType = Enum.ScaleType.Slice
	props.SliceCenter = Rect.new(bord, bord, p[3] - bord, p[4] - bord)
	local img = creer("ImageLabel", props)
	img:SetAttribute("Piece", cle)
	table.insert(tranches, img)
	return img
end
local function changerPiece(img: ImageLabel, cle: string, bord: number)
	local p = PIECES[cle]
	img.ImageRectOffset = Vector2.new(p[1], p[2])
	img.ImageRectSize = Vector2.new(p[3], p[4])
	img.SliceCenter = Rect.new(bord, bord, p[3] - bord, p[4] - bord)
end

local function carte(parent: Instance, i: number, dore: boolean): Carte
	local grand = i % 10 == 0
	local y, h = if dore then DORE_Y else LIBRE_Y, if dore then DORE_H else LIBRE_H
	-- halo « prêt » (derrière la carte)
	local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, y, -2), Size = UDim2.new(1, 2, h, 4),
		BackgroundColor3 = OR_PALE, BackgroundTransparency = 0.78, Visible = false, ZIndex = 2, Parent = parent}, {coin(0.1)})
	local haloTrait = trait(T.Or, 4, 0.3)
	haloTrait.Parent = halo
	local b = creer("TextButton", {Name = if dore then "Doree" else "Libre", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, y, 0), Size = UDim2.new(1, 0, h, 0), ZIndex = 3, Selectable = true, BackgroundTransparency = 1,
		Parent = parent})
	pieceImage(if dore then "or_" else "ardoise", 12, {Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = b})
	-- socle (gardé pour la teinte de la récompense, à peine visible)
	local socle = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.7, 0.7),
		SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = T.Or, BackgroundTransparency = 0.9, ZIndex = 3, Parent = b},
		{coin(0.5), trait(T.Or, 2, 1)})
	local zone = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if dore then 0.45 else 0.42),
		Size = UDim2.fromScale(0.86, if dore then 0.46 else 0.5), BackgroundTransparency = 1, ZIndex = 4, Parent = b})
	-- montant écrit sous l'icône
	local plaque = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -10, 0.2, 0),
		BackgroundTransparency = 1, ZIndex = 5, Parent = b})
	local t = texte({Text = "", TextSize = 26, Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 6, Parent = plaque})
	cerne(t, 2.5)
	-- états : voile, petit cadenas en haut à gauche, coche au centre, étiquette « PRÊT ! »
	local voile = creer("Frame", {Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = Color3.fromRGB(8, 6, 6),
		BackgroundTransparency = 0.6, Visible = false, ZIndex = 10, Parent = b}, {coin(0.08)})
	local cadenas = Dessins.cadenas(b)
	cadenas.AnchorPoint = Vector2.new(0, 0)
	cadenas.Position = UDim2.fromScale(0.1, 0.05)
	cadenas.Size = UDim2.fromScale(0.22, 0.22)
	cadenas.SizeConstraint = Enum.SizeConstraint.RelativeXX
	cadenas.ZIndex = 11
	cadenas.Visible = false
	local coche = Dessins.coche(b)
	coche.AnchorPoint = Vector2.new(0.5, 0.5)
	coche.Position = UDim2.fromScale(0.5, 0.44)
	coche.Size = UDim2.fromScale(0.5, 0.5)
	coche.SizeConstraint = Enum.SizeConstraint.RelativeXX
	coche.ZIndex = 12
	coche.Visible = false
	local etiquette = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.84, 0, 0, 20),
		BackgroundColor3 = BLANC, Visible = false, ZIndex = 13, Parent = b}, {coin(0.5), trait(ENCRE, 1.5)})
	StyleGloire.fondOr(etiquette, 90)
	local pret = texte({Text = "PRÊT !", TextSize = 14, TextColor3 = BLANC, Size = UDim2.fromScale(0.92, 0.95), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55), ZIndex = 14, Parent = etiquette})
	cerne(pret, 2)
	-- grands paliers (10, 20, 30) : liseré de braise au reflet tournant et étincelles
	local liseret: UIStroke? = nil
	if grand then
		liseret = UI.rarete(b, GRAND, 5, boucles)
		for _, p in {UDim2.fromScale(0.12, 0.1), UDim2.fromScale(0.88, 0.6)} do
			local e = Dessins.etincelle(b, p, 0.16, 9, Color3.fromRGB(255, 220, 160))
			local s = creer("UIScale", {Scale = 0.3, Parent = e})
			boucle(s, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.05), {Scale = 1.1})
		end
	end
	local c: Carte = {bouton = b, dore = dore, grand = grand, i = i, zone = zone, socle = socle, dessin = nil, cle = nil, vps = {}, texte = t,
		voile = voile, cadenas = cadenas, coche = coche, halo = halo, haloTrait = haloTrait, etiquette = etiquette, liseret = liseret, etat = ""}
	UI.reactif(b, 1.05)
	b.Activated:Connect(function()
		surCarte(c)
	end)
	return c
end

for i = 1, NIVEAUX do
	local col = creer("Frame", {Name = "Palier" .. i, Position = UDim2.fromOffset(2 + (i - 1) * largeur, 0), Size = UDim2.new(0, largeur, 1, 0),
		BackgroundTransparency = 1, ZIndex = 3, Parent = defile})
	-- onglet d'ardoise du numéro (onglet d'or pour le niveau en cours, comme le 7 de la maquette)
	local noeud = pieceImage("onglet", 10, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, TETE),
		ZIndex = 6, Parent = col})
	local numero = texte({Text = tostring(i), TextSize = 40, TextColor3 = BLANC, Size = UDim2.fromScale(0.8, 0.66),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = 7, Parent = noeud})
	cerne(numero, 2.5)
	colonnes[i] = {cadre = col, noeud = noeud, numero = numero, libre = carte(col, i, false), dore = carte(col, i, true)}
end

-- Place colonnes et piste : 10 niveaux visibles à la fois sur la largeur de la piste (cartes plus larges que la maquette)
local etat: any = nil
local function disposer()
	local h = defile.AbsoluteSize.Y
	if h <= 0 then return end
	largeur = math.max(40, (defile.AbsoluteSize.X - 4) / 10) -- exactement 10 colonnes (pas de bout de la 11e qui dépasse)
	defile.CanvasSize = UDim2.fromOffset(NIVEAUX * largeur + 4, 0)
	for i, col in colonnes do
		col.cadre.Position = UDim2.fromOffset(2 + (i - 1) * largeur, 0)
		col.cadre.Size = UDim2.new(0, largeur, 1, 0)
	end
	-- épaisseur des bords des pièces : à l'échelle de la hauteur de la piste (comme sur la maquette)
	for _, img in tranches do
		img.SliceScale = math.clamp(h / PISTE_H, 0.4, 2)
	end
	faisceau.Size = UDim2.new(0, largeur, 1, 0)
	if etat then
		local n = math.clamp(etat.niveau, 1, NIVEAUX)
		faisceau.Position = UDim2.fromOffset(2 + (n - 1) * largeur, 0)
		faisceau.Visible = true
	end
end
defile:GetPropertyChangedSignal("AbsoluteSize"):Connect(disposer)

-- ================= Icônes des récompenses =================
-- Taille du tas de pièces selon le montant (comparé aux autres récompenses de pièces de la saison)
local seuils = {math.huge, math.huge}
local function calculerSeuils()
	local montants = {}
	for _, p in etat.paliers do
		for _, r in {p.libre, p.dore} do
			if r.icone == "pieces" and type(r.pieces) == "number" then
				table.insert(montants, r.pieces)
			end
		end
	end
	table.sort(montants)
	if #montants >= 3 then
		seuils = {montants[math.ceil(#montants / 3)], montants[math.ceil(#montants * 2 / 3)]}
	end
end

local function minerais(txt: string): {{id: string?, nom: string}}
	local liste = {}
	for morceau in string.gmatch(txt, "[^+]+") do
		local nom = string.match(morceau, "^%s*%d+%s+(.-)%s*$")
		if nom then
			table.insert(liste, {id = NOM_VERS_ID[nom], nom = nom})
		end
	end
	return liste
end

local function dessiner(c: Carte, r: any)
	local taille = 1
	if r.icone == "pieces" then
		local n = r.pieces or 0
		taille = if c.grand then 3 elseif n > seuils[2] then 3 elseif n > seuils[1] then 2 else 1
	end
	local cle = tostring(r.icone) .. "|" .. tostring(r.texte) .. "|" .. taille
	if c.cle == cle then return end
	c.cle = cle
	if c.dessin then c.dessin:Destroy() end
	table.clear(c.vps)
	local teinte = TEINTES[r.icone] or T.Or
	local d: Instance
	if r.icone == "pieces" then
		d = if taille == 1 and not c.grand and r.pieces and r.pieces < seuils[1] * 0.75 then Dessins.piece(c.zone) else Dessins.tas(c.zone, taille)
		c.texte.Text = UI.milliers(r.pieces or 0)
		c.texte.TextColor3 = OR_PALE
	elseif r.icone == "minerais" then
		local liste = minerais(r.texte or "")
		d = Dessins.boite(c.zone)
		for k, m in liste do
			if k > 2 then break end
			local def = Forge.MINERAIS[m.id or ""]
			local vp = Icones.creer(d)
			vp.ZIndex = k + 1
			if k == 2 then
				vp.AnchorPoint = Vector2.new(1, 1)
				vp.Position = UDim2.fromScale(1.05, 1.05)
				vp.Size = UDim2.fromScale(0.62, 0.62)
			elseif #liste > 1 then
				vp.Size = UDim2.fromScale(0.86, 0.86)
			end
			if m.id and Icones.definir(vp, "minerai", m.id, {vitesse = 0, marge = 0.8, hauteur = 0.35}) then
				table.insert(c.vps, vp)
			else
				vp:Destroy()
				local g = Dessins.gemme(d, if def then (def :: any).couleur else teinte)
				if k == 2 then
					g.AnchorPoint = Vector2.new(1, 1)
					g.Position = UDim2.fromScale(1.05, 1.05)
					g.Size = UDim2.fromScale(0.62, 0.62)
				end
			end
		end
		if #liste == 0 then Dessins.gemme(d, teinte) end
		Dessins.etincelle(d, UDim2.fromScale(0.86, 0.12), 0.26, 20)
		Dessins.etincelle(d, UDim2.fromScale(0.1, 0.7), 0.16, 20)
		c.texte.Text = r.texte or ""
		c.texte.TextColor3 = Color3.fromRGB(200, 236, 255)
	elseif r.icone == "pioche" and type(r.pioche) == "string" then
		-- pioche exclusive en 3D (modèle en blocs de Partage › PiochesVoxels), qui tourne quand elle est à récupérer
		d = Dessins.boite(c.zone)
		local vp = Icones.creer(d)
		vp.ZIndex = 2
		vp.Size = UDim2.fromScale(1.15, 1.15)
		vp.AnchorPoint, vp.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		if Icones.definir(vp, "pioche", r.pioche, {vitesse = 0, marge = 0.9, hauteur = 0.2}) then
			table.insert(c.vps, vp)
		else
			vp:Destroy()
			Dessins.gemme(d, teinte)
		end
		Dessins.etincelle(d, UDim2.fromScale(0.86, 0.12), 0.26, 20)
		Dessins.etincelle(d, UDim2.fromScale(0.1, 0.7), 0.16, 20)
		Dessins.etincelle(d, UDim2.fromScale(0.8, 0.82), 0.14, 20)
		c.texte.Text = "EXCLUSIVE"
		c.texte.TextColor3 = Color3.fromRGB(170, 255, 205)
	elseif r.icone == "boost" then
		d = Dessins.eclair(c.zone)
		c.texte.Text = if type(r.boost) == "number" then string.format("×2 · %d min", r.boost // 60) else (r.texte or "")
		c.texte.TextColor3 = Color3.fromRGB(226, 200, 255)
	else
		d = Dessins.enclume(c.zone)
		c.texte.Text = "Remise à neuf"
		c.texte.TextColor3 = Color3.fromRGB(200, 250, 200)
	end
	c.dessin = d
	c.socle.BackgroundColor3 = teinte
	;(c.socle:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = teinte
end

-- État d'une carte : "pret", "pris", "verrou" (voie dorée non achetée) ou "futur" (niveau pas encore atteint)
local function peindre(c: Carte, r: any, debloque: boolean, pris: boolean, verrou: boolean)
	if c.etat == "pris" and not pris then c.cle = nil end -- nouvelle saison : on redessine l'icône et le montant
	dessiner(c, r)
	local e = if pris then "pris" elseif verrou then "verrou" elseif debloque then "pret" else "futur"
	-- récupéré : l'icône s'efface derrière la coche dorée, « RÉCUPÉRÉ » remplace le montant (maquette du 17/12)
	if c.dessin then (c.dessin :: GuiObject).Visible = e ~= "pris" end
	if e == "pris" then
		c.texte.Text = "RÉCUPÉRÉ"
		c.texte.TextColor3 = OR_PALE
	end
	for _, vp in c.vps do -- seuls les minerais à récupérer tournent
		local v = Icones.vue(vp)
		if v then v.vitesse = if e == "pret" then 0.7 else 0 end
	end
	if c.etat == e then return end
	c.etat = e
	c.voile.Visible = e ~= "pret"
	c.voile.BackgroundTransparency = if e == "pris" then 0.45 elseif e == "verrou" then 0.88 else 0.62
	c.cadenas.Visible = e == "verrou"
	c.coche.Visible = e == "pris"
	c.halo.Visible = e == "pret"
	c.etiquette.Visible = e == "pret"
	c.socle.BackgroundTransparency = if e == "pret" then 0.7 else 0.9
	local i = table.find(pretes, c)
	if e == "pret" and not i then
		table.insert(pretes, c)
	elseif e ~= "pret" and i then
		table.remove(pretes, i)
	end
end

-- Pulsation partagée des cartes prêtes (une seule valeur animée, appliquée aux seules cartes prêtes)
local pulse = Instance.new("NumberValue")
boucle(pulse, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Value = 1})
local noeudEnCours: Frame? = nil
pulse.Changed:Connect(function(p)
	for _, c in pretes do
		c.haloTrait.Transparency = 0.05 + p * 0.6
		c.haloTrait.Thickness = 3 + (1 - p) * 3
		c.etiquette.Position = UDim2.new(0.5, 0, 0, -3 * (1 - p))
	end
	if noeudEnCours then
		UI.echelle(noeudEnCours).Scale = 1 + (1 - p) * 0.14
	end
end)

-- ================= État =================
local ouvert = false
local majFenetre: () -> ()

local function majBouton()
	local n = joueur:GetAttribute("CarnetNiveau")
	if type(n) ~= "number" then return end
	rail.visible(true)
	local dans, besoin = joueur:GetAttribute("CarnetXP") or 0, joueur:GetAttribute("CarnetBesoin") or 0
	local attente = joueur:GetAttribute("CarnetAReclamer") or 0
	rail.definir(string.format("PASSE DU MINEUR · NIV %d", n))
	rail.pastille(attente)
	if ouvert and etat and etat.niveau == n then
		etat.dans, etat.besoin = dans, besoin
		majFenetre()
	end
end

local function majTemps()
	if not etat then return end
	local reste = etat.fin - (etat.maintenant + (os.clock() - (etat.recu or os.clock())))
	sousTitre.Text = string.format("Saison %d · %s", etat.saison, etat.nom)
	temps.Text = "Fin dans " .. duree(math.floor(reste))
end

function majFenetre()
	if not etat then return end
	majTemps()
	badge.Text = tostring(etat.niveau)
	local frac = if etat.besoin > 0 then math.clamp(etat.dans / etat.besoin, 0, 1) else 1
	TweenService:Create(barreXP, UI.DOUX, {Size = UDim2.fromScale(frac, 1)}):Play()
	braise.Visible = frac > 0.02 and frac < 1
	texteXP.Text = if etat.besoin > 0 then string.format("%s / %s XP", UI.milliers(etat.dans), UI.milliers(etat.besoin))
		else "TERMINÉ !"
	calculerSeuils()
	local attente = 0
	noeudEnCours = nil
	for i, col in colonnes do
		local p = etat.paliers[i]
		if p then
			local debloque = i <= etat.niveau
			local enCours = i == math.max(etat.niveau, 1)
			changerPiece(col.noeud, if enCours then "ongletOr" else "onglet", 10)
			col.numero.TextColor3 = if enCours then BLANC elseif debloque then OR_PALE else BLANC
			;(col.numero:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if enCours then Color3.fromRGB(110, 54, 6) else ENCRE
			if enCours then
				noeudEnCours = col.noeud
			else
				UI.echelle(col.noeud).Scale = 1
			end
			peindre(col.libre, p.libre, debloque, i <= etat.libre, false)
			peindre(col.dore, p.dore, debloque, etat.premium and i <= etat.dore, not etat.premium)
			if debloque and i > etat.libre then attente += 1 end
			if debloque and etat.premium and i > etat.dore then attente += 1 end
		end
	end
	disposer()
	recuperer.definir(if attente > 0 then string.format("TOUT RÉCUPÉRER (%d)", attente) else "TOUT RÉCUPÉRER",
		if attente > 0 then T.Vert else Color3.fromRGB(120, 120, 130), attente > 0)
	noteDoree.Text = if etat.premium then "VOIE DORÉE ACTIVE !" else ""
	acheterDore.Visible = not etat.premium
	cadenasBan.Visible = not etat.premium
	etatDore.Text = if etat.premium then "ACTIVE" else "verrouillée"
end

local function action(demande: {[string]: any}): any
	local rf = ReplicatedStorage:FindFirstChild("CarnetAction")
	if not (rf and rf:IsA("RemoteFunction")) then return nil end
	local ok, r = pcall(function()
		return rf:InvokeServer(demande)
	end)
	return if ok and type(r) == "table" then r else nil
end

local function recevoir(e: any)
	if type(e) == "table" and type(e.paliers) == "table" then
		local avant = etat and etat.niveau
		etat = e
		etat.recu = os.clock()
		majFenetre()
		if ouvert and avant and etat.niveau > avant then
			UI.pop(medaillon, 0.7)
			local col = colonnes[math.clamp(etat.niveau, 1, NIVEAUX)]
			if col then UI.pop(col.noeud, 0.4) end
		end
	end
end

-- ================= Animation de récupération =================
local function pieceVolante(couleur: Color3, gemme: boolean): Frame
	local p = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = BLANC, ZIndex = 40,
		Rotation = if gemme then 45 else 0, Parent = fenetre}, {coin(if gemme then 0.15 else 0.5), trait(ENCRE, 1.5)})
	if gemme then
		creer("UIGradient", {Rotation = 0, Color = ColorSequence.new(couleur:Lerp(BLANC, 0.6), couleur:Lerp(NOIR, 0.3)), Parent = p})
	else
		StyleGloire.biseau(p, 55)
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), BackgroundTransparency = 1,
			ZIndex = 41, Parent = p}, {coin(0.5), trait(StyleGloire.OR_SOMBRE, 1.2, 0.2)})
	end
	return p
end

local function centreDans(o: GuiObject): Vector2
	return o.AbsolutePosition + o.AbsoluteSize / 2 - fenetre.AbsolutePosition
end

local function volerVersMedaillon(c: Carte, r: any, retard: number)
	local depart = centreDans(c.bouton)
	local arrivee = centreDans(medaillon)
	local nb = if r.icone == "pieces" then 6 else 3
	local teinte = TEINTES[r.icone] or T.Or
	for k = 1, nb do
		task.delay(retard + k * 0.04, function()
			local p = pieceVolante(teinte, r.icone ~= "pieces")
			p.Position = UDim2.fromOffset(depart.X, depart.Y)
			local ecart = Vector2.new(math.random(-50, 50), math.random(-60, -15))
			local t1 = TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{Position = UDim2.fromOffset(depart.X + ecart.X, depart.Y + ecart.Y), Rotation = p.Rotation + 90})
			t1:Play()
			t1.Completed:Wait()
			local t2 = TweenService:Create(p, TweenInfo.new(0.42 + math.random() * 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{Position = UDim2.fromOffset(arrivee.X, arrivee.Y), Size = UDim2.fromOffset(12, 12), Rotation = p.Rotation + 180})
			t2:Play()
			t2.Completed:Wait()
			p:Destroy()
			UI.pop(medaillon, 0.92)
			if k % 2 == 1 then UI.jouer("clic", 1.3 + k * 0.06) end
		end)
	end
end

-- Sceaux qui tombent sur les cartes récupérées, gerbe et pièces qui volent vers le médaillon
local function animerRecuperation(avantLibre: number, avantDore: number)
	local n = 0
	for i, col in colonnes do
		local p = etat.paliers[i]
		for _, v in {{col.libre, p and p.libre, i > avantLibre and i <= etat.libre},
			{col.dore, p and p.dore, etat.premium and i > avantDore and i <= etat.dore}} do
			local c, r, nouveau = v[1], v[2], v[3]
			if nouveau and r and n < 14 then
				local retard = n * 0.09
				n += 1
				task.delay(retard, function()
					UI.pop(c.bouton, 1.18)
					UI.pop(c.coche, 2.2)
					UI.gerbe(c.bouton, TEINTES[r.icone] or T.Or, 12)
				end)
				volerVersMedaillon(c, r, retard + 0.1)
			end
		end
	end
end

-- ================= Ouverture / fermeture =================
local function jouerBoucles(oui: boolean)
	for _, t in boucles do
		if oui then t:Play() else t:Pause() end
	end
end

local function fermerFenetre()
	ouvert = false
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(function()
	ouvert = false
	jouerBoucles(false)
end)

local function ouvrir()
	if ouvert then return end
	local r = action({action = "ouvrir"})
	if not (r and r.ok) then
		if r and r.message ~= "" then toast(r.message, false) end
		return
	end
	recevoir(r.etat)
	ouvert = true
	F.ouvrir()
	jouerBoucles(true)
	disposer()
	-- se placer sur le premier palier à récupérer, sinon sur le niveau en cours
	local cible = math.clamp(math.min(etat.libre + 1, etat.niveau + 1), 1, NIVEAUX)
	defile.CanvasPosition = Vector2.new(math.max(0, (cible - 2) * largeur), 0)
end
jouerBoucles(false)

bouton.Activated:Connect(function()
	if ouvert then fermerFenetre() else ouvrir() end
end)

local enCours = false
local function toutRecuperer()
	if enCours or not etat then return end
	if not recuperer.bouton.Active then
		UI.secouer(recuperer.bouton, 5)
		return
	end
	enCours = true
	local avantLibre, avantDore = etat.libre, etat.dore
	-- pioches exclusives en attente sur la voie dorée (l'état suivant les remplace par des pièces une fois possédées)
	local pioches: {[number]: string} = {}
	for i = avantDore + 1, math.min(etat.niveau, NIVEAUX) do
		local rd = etat.paliers[i] and etat.paliers[i].dore
		if rd and rd.icone == "pioche" and type(rd.pioche) == "string" then pioches[i] = rd.pioche end
	end
	local piocheAvant = joueur:GetAttribute("Pioche")
	local r = action({action = "reclamer"})
	enCours = false
	if not r then return end
	toast(tostring(r.message or ""), r.ok == true)
	recevoir(r.etat)
	if r.ok then
		UI.jouer("recuperer")
		UI.tampon(fenetre, if (r.nombre or 0) > 1 then "RÉCOMPENSES !" else "RÉCOMPENSE !", 0.5)
		animerRecuperation(avantLibre, avantDore)
		for i, id in pioches do
			if type(r.etat) == "table" and (r.etat.dore or 0) >= i then -- moment fort : la célébration des nouvelles pioches
				task.delay(1.2, CelebrationPioche.jouer, id, if type(piocheAvant) == "string" then piocheAvant else nil)
				break
			end
		end
	end
end
recuperer.bouton.Activated:Connect(toutRecuperer)

function surCarte(c: Carte)
	if c.etat == "pret" then
		toutRecuperer()
	elseif c.etat == "verrou" then
		UI.jouer("clic")
		UI.secouer(c.cadenas, 4)
		lancerAchat()
	else
		UI.secouer(c.bouton, 4)
	end
end

-- ================= Mises à jour =================
for _, nom in {"CarnetNiveau", "CarnetXP", "CarnetBesoin", "CarnetAReclamer"} do
	joueur:GetAttributeChangedSignal(nom):Connect(majBouton)
end
majBouton()

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("CarnetMaj", 60)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then return end
		if type(e.monte) == "number" then
			toast(string.format("Passe du Mineur : niveau %d atteint ! Une récompense t'attend.", e.monte), true)
			UI.jouer("succes")
			UI.pop(bouton, 0.6)
			if e.grand then
				UI.celebrer(bouton, T.Or)
			end
			if ouvert then
				local r = action({action = "ouvrir"})
				if r and r.ok then recevoir(r.etat) end
			end
		else
			recevoir(e)
		end
	end)
end)

-- compte à rebours (texte seulement : les cartes ne sont repeintes qu'à un vrai changement)
task.spawn(function()
	while true do
		task.wait(1)
		if ouvert then
			majTemps()
		end
	end
end)
