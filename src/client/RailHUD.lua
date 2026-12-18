-- Boutons du HUD : même largeur pour le sac, les blocs et le menu.
-- Grille sur ordinateur, rangée repliable avec retour à la ligne sur petit écran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))

local RailHUD = {}

local ENCRE = Color3.fromRGB(18, 10, 6)

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end

local gui = Instance.new("ScreenGui")
gui.Name = "RailHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false -- même repère que le bouton du sac
gui.DisplayOrder = 3
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local rail = creer("Frame", {Name = "Rail", BackgroundTransparency = 1, Size = UDim2.new(), Parent = gui})
local sac: GuiObject?
type Element = {cadre: GuiObject, majMode: (boolean) -> (), voulu: boolean, toujours: boolean, alerte: number}
local elements: {Element} = {}
local mobile = false
local PLACES = {
	Boutique = 1, Carnet = 2, Grottes = 3, InviterAmi = 4, Cadeau = 5, VendreDistance = 6,
}

-- Un seul repère en pixels utiles : les deux ScreenGui ont les mêmes marges Roblox.
local function disposer()
	local w, h = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
	if w <= 0 or h <= 0 then return end
	local boutons, puces = {}, {}
	for _, e in elements do
		local c = e.cadre
		if c.Visible then
			if c:IsA("GuiButton") then table.insert(boutons, c) else table.insert(puces, c) end
		end
	end
	local function avant(a, b) return a.LayoutOrder < b.LayoutOrder end
	table.sort(boutons, avant)
	table.sort(puces, avant)
	local marge, ecart = 12, 8
	local n = 1 + #boutons -- le sac occupe la première case
	local colonnes = 2
	local cote = math.clamp(math.floor(h * 0.102), 56, 88)
	local reserve = 104 + #puces * 36
	if mobile then
		-- Laisser le joystick et les commandes de déplacement libres.
		cote = math.clamp(math.floor(h * 0.14), 46, 60)
		local libre = w - 2 * marge - (if w >= 620 then 185 else 0)
		if w >= 560 then cote = math.clamp(math.floor((libre + ecart) / 8) - ecart, 46, cote) end
		colonnes = math.max(2, math.floor((libre + ecart) / (cote + ecart)))
		reserve = math.min(104, h * 0.29) + #puces * 32
	else
		local lignes = math.ceil(n / colonnes)
		cote = math.min(cote, math.floor(((h - 160 - reserve + ecart) / lignes - ecart) * 112 / 138))
	end
	-- Même diamètre pour les outils, les bonus et les paramètres.
	gui.Parent:SetAttribute("CoteIconeHUD", cote)
	local hauteur = math.round(cote * 138 / 112)
	local lignes = math.ceil(n / colonnes)
	local largeur = math.min(n, colonnes) * (cote + ecart) - ecart
	local total = lignes * (hauteur + ecart) - ecart
	local haut = math.max(6, math.floor(math.min(h * 0.55 - hauteur / 2, h - reserve - total)))
	-- Sur une fenêtre Studio très basse, les raccourcis clavier occupent le coin inférieur gauche.
	local x = if h < 245 and w > 720 and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then 246 else marge
	rail.Position = UDim2.fromOffset(x, haut)
	rail.Size = UDim2.fromOffset(largeur, total)
	if sac then
		sac.AnchorPoint = Vector2.zero
		sac.Position = rail.Position
		sac.Size = UDim2.fromOffset(cote, cote)
		local bouton = sac:FindFirstChild("Bouton")
		if bouton and bouton:IsA("GuiButton") then bouton.Size = UDim2.fromOffset(cote, hauteur) end
	end
	for i, b in boutons do
		b.Size = UDim2.fromOffset(cote, hauteur)
		b.Position = UDim2.fromOffset((i % colonnes) * (cote + ecart), math.floor(i / colonnes) * (hauteur + ecart))
	end
	for i, p in puces do
		p.Position = UDim2.fromOffset(0, total + ecart + (i - 1) * (p.Size.Y.Offset + ecart))
	end
end

-- ===== Rail repliable (téléphone, tablette et petit écran) =====
-- Sur écran tactile ou trop bas, le rail est replié par défaut derrière un bouton MENU : seuls les éléments « toujours »
-- restent affichés. Un toucher le déplie ; il se replie seul après un choix ou REPLI_AUTO secondes.
-- Une pastille rouge sur le médaillon signale qu'un élément caché attend (cadeau, récompenses du carnet…).
-- Sur un écran d'ordinateur assez haut, le rail reste déplié et le bouton MENU est caché.
local REPLI_AUTO = 8
local ouvert = true
local jetonRepli = 0
local bascule: {bouton: TextButton, definir: (string) -> (), pastille: (number) -> ()}? = nil

local function appliquer()
	local alerte = 0
	for _, e in elements do
		if bascule and e.cadre == bascule.bouton then
			e.cadre.Visible = mobile
		else
			e.cadre.Visible = e.voulu and (ouvert or e.toujours)
			if e.voulu and not e.toujours and e.alerte > 0 then alerte += e.alerte end
		end
	end
	if bascule then
		bascule.pastille(if ouvert then 0 else alerte)
		bascule.definir(if ouvert then "FERMER" else "MENU")
	end
	disposer()
end

local function ouvrir(oui: boolean)
	ouvert = oui or not mobile
	jetonRepli += 1
	local jeton = jetonRepli
	appliquer()
	if ouvert and mobile then
		task.delay(REPLI_AUTO, function()
			if jeton == jetonRepli and mobile then ouvrir(false) end
		end)
	end
end

local function placer()
	local taille = gui.AbsoluteSize
	local nombre = 1
	for _, e in elements do
		if e.voulu and e.cadre.Name ~= "MenuRail" and e.cadre:IsA("GuiButton") then nombre += 1 end
	end
	local compact = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or taille.X < 760 or taille.Y < 264 + math.ceil(nombre / 2) * 76
	if compact ~= mobile then
		mobile = compact
		ouvert = not mobile
		jetonRepli += 1
	end
	for _, e in elements do e.majMode(mobile) end
	appliquer()
end

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placer)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placer)
task.spawn(function()
	local hud = Players.LocalPlayer.PlayerGui:WaitForChild("SacHUD")
	sac = hud:WaitForChild("Sac") :: GuiObject
	placer()
end)
placer()
Langue.change.Event:Connect(function()
	for _, e in elements do
		e.majMode(mobile)
	end
end)

export type Bouton = {bouton: TextButton, definir: (string) -> (), pastille: (number) -> (), visible: (boolean) -> ()}

-- Puces : style « Gloire des mineurs » (30/11), briques communes de StyleGloire.lua
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
local cadreOr, cristal = Gloire.cadreOr, Gloire.cristal

-- ===== Style « Blocs de minerai » (13/12) =====
-- Une seule image importée au nom du groupe : assets/hud/rail_hud.png (1024 × 768), planche de cases de 256 px exportées
-- de la maquette A : ligne 1 passe, coffre, cadeau, sac ; ligne 2 amis, coop, menu, planche clouée (256 × 92).
-- Chaque bouton découpe sa case (case = {colonne, ligne}).
local IMAGE_RAIL = "rbxassetid://72828070427340" -- importée le 13/12 au nom du groupe
-- nom : mot court de la pancarte ; penche : inclinaison de la pancarte (degrés, comme sur la maquette)
local BLOCS: {[string]: {case: Vector2, nom: string?, penche: number}} = {
	Carnet = {case = Vector2.new(0, 0), nom = "PASSE", penche = -3},
	Boutique = {case = Vector2.new(1, 0), nom = "BOUTIQUE", penche = 2},
	Cadeau = {case = Vector2.new(2, 0), nom = "CADEAU", penche = -1.5},
	VendreDistance = {case = Vector2.new(3, 0), nom = "VENDRE", penche = 2.5},
	InviterAmi = {case = Vector2.new(0, 1), nom = "INVITER", penche = -2},
	Grottes = {case = Vector2.new(1, 1), nom = "COOP", penche = -1},
	MenuRail = {case = Vector2.new(2, 1), penche = 1}, -- pas de nom fixe : « MENU » ou « FERMER »
}
local CREME = Color3.fromRGB(255, 246, 224)
local DOUX = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local BLOC_REPOS, BLOC_LEVE = UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.5, 0.36)

-- o.icone et o.couleur restent acceptés (anciens styles) : l'image du bloc les remplace
function RailHUD.bouton(o: {nom: string, ordre: number, icone: string, texte: string, couleur: Color3?, toujours: boolean?,
	sousTitre: string?}): Bouton
	local def = BLOCS[o.nom] or {case = Vector2.new(2, 1), penche = 1}
	local place = PLACES[o.nom]
	-- tout est en proportions de la tuile (112 × 138) : seule la taille du bouton change entre ordinateur et téléphone
	local b = creer("TextButton", {Name = o.nom, Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		LayoutOrder = place or o.ordre, AnchorPoint = Vector2.zero, Size = UDim2.fromOffset(56, 69), Parent = rail})
	local medaillon = creer("ImageLabel", {Name = "Medaillon", Image = IMAGE_RAIL, ImageRectOffset = def.case * 256,
		ImageRectSize = Vector2.new(256, 256), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = BLOC_REPOS,
		Size = UDim2.fromScale(1, 112 / 138), ZIndex = 2, Parent = b})
	-- pancarte : image entière, jamais découpée en 9 ni étirée (c'est ce qui faisait des traits à droite des icônes)
	local pancarte = creer("ImageLabel", {Name = "Pancarte", Image = IMAGE_RAIL, ImageRectOffset = Vector2.new(768, 256),
		ImageRectSize = Vector2.new(256, 92), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(110 / 112, 39.5 / 138), Rotation = def.penche, ZIndex = 3, Parent = b})
	local libelle = UI.texte({Text = "", Font = Enum.Font.LuckiestGuy, TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.78, 0.52), ZIndex = 4}, 19)
	libelle:SetAttribute("PasTraduire", true)
	libelle.Parent = pancarte
	local contour = creer("UIStroke", {Thickness = 2.2, Color = ENCRE, Parent = libelle})
	-- pastille : rond rouge cerné d'encre, chiffre blanc, au coin du bloc
	local pastille = UI.texte({Text = "", Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.92, 0.07), Size = UDim2.fromScale(30 / 112, 30 / 138), Visible = false, ZIndex = 7, Parent = b}, 20)
	pastille.BackgroundTransparency = 0
	pastille.BackgroundColor3 = Color3.fromRGB(239, 59, 74)
	coin(0.5).Parent = pastille
	creer("UIStroke", {Color = ENCRE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = pastille})
	-- bulle du survol : texte complet du bouton, sous la pancarte
	local bulle = creer("TextLabel", {Name = "Bulle", Text = "", Font = Enum.Font.FredokaOne, TextSize = 17, TextColor3 = CREME,
		BackgroundColor3 = ENCRE, BackgroundTransparency = 0.1, AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0, 2, 1, 0),
		Size = UDim2.fromOffset(0, 28), Visible = false, ZIndex = 9}, {coin(0.3),
		creer("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)})})
	bulle:SetAttribute("PasTraduire", true)
	bulle.Parent = b
	-- survol : le médaillon gonfle sans déplacer la zone tactile, le bloc se soulève et penche un peu, la bulle s'affiche par-dessus les voisins
	local function soulever(oui: boolean)
		TweenService:Create(medaillon, DOUX, {Position = if oui then BLOC_LEVE else BLOC_REPOS, Rotation = if oui then -5 else 0}):Play()
		b.ZIndex = if oui then 10 else 1
		bulle.Visible = oui and not mobile
	end
	b.MouseEnter:Connect(function() soulever(true) end)
	b.MouseLeave:Connect(function() soulever(false) end)
	b:GetPropertyChangedSignal("Visible"):Connect(function() if not b.Visible then soulever(false) end end)
	b.SelectionGained:Connect(function() soulever(true) end)
	b.SelectionLost:Connect(function() soulever(false) end)
	UI.reactif(b, 1.07, medaillon)

	local texteLong = o.texte
	local function majMode(m: boolean)
		contour.Thickness = if m then 1.4 else 2.2
		libelle.Text = Langue.t(def.nom or texteLong)
		-- Le dictionnaire traduit la phrase entière, y compris les valeurs après le « · ».
		local complet = Langue.t(texteLong)
		if o.sousTitre and not string.find(texteLong, "·", 1, true) then complet ..= " · " .. Langue.t(o.sousTitre) end
		bulle.Text = complet
	end
	local element: Element = {cadre = b, majMode = majMode, voulu = true, toujours = o.toujours == true, alerte = 0}
	table.insert(elements, element)
	majMode(mobile)
	-- téléphone : un choix dans le rail replie le rail (la fenêtre ouverte prend l'écran)
	if not element.toujours then
		b.Activated:Connect(function()
			if mobile and bascule and b ~= bascule.bouton then ouvrir(false) end
		end)
	end
	placer()
	return {
		bouton = b,
		definir = function(t: string)
			texteLong = t
			majMode(mobile)
		end,
		pastille = function(n: number)
			pastille.Visible = n > 0
			pastille.Text = if n > 9 then "9+" else tostring(n)
			if element.alerte ~= n then
				element.alerte = n
				appliquer()
			end
		end,
		visible = function(v: boolean)
			if element.voulu == v then return end
			element.voulu = v
			placer() -- le nombre de lignes peut changer (bouton vendre)
		end,
	}
end

function RailHUD.puce(o: {nom: string, ordre: number, couleur: Color3}): {cadre: TextLabel, definir: (string) -> (), visible: (boolean) -> ()}
	-- plaque sombre sertie d'un cristal à la couleur de la puce, texte de cette couleur, cadre doré
	local l = UI.texte({Name = o.nom, Text = "", Font = Enum.Font.GothamBlack, TextColor3 = o.couleur, LayoutOrder = o.ordre,
		Size = UDim2.fromOffset(176, 28), Visible = false, Parent = rail}, 15)
	l.BackgroundTransparency = 0
	l.BackgroundColor3 = Color3.fromRGB(46, 28, 52)
	coin(0.45).Parent = l
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 110, 130)), Parent = l})
	cadreOr(l, 2)
	creer("UIPadding", {PaddingLeft = UDim.new(0, 14), Parent = l})
	cristal(l, UDim2.new(0, -6, 0.5, 0), 9, o.couleur)
	local element: Element = {cadre = l, majMode = function(m: boolean)
		l.Size = if m then UDim2.fromOffset(92, 24) else UDim2.fromOffset(176, 28)
	end, voulu = false, toujours = false, alerte = 0}
	table.insert(elements, element)
	appliquer()
	return {cadre = l, definir = function(t: string) l.Text = t end, visible = function(v: boolean)
		element.voulu = v
		appliquer()
	end}
end

-- Bouton MENU (téléphone, tablette et petit écran) : déplie / replie le rail
do
	local b = RailHUD.bouton({nom = "MenuRail", ordre = -1, icone = "", texte = "MENU", couleur = Color3.fromRGB(58, 40, 24), toujours = true})
	bascule = {bouton = b.bouton, definir = b.definir, pastille = b.pastille}
	b.bouton.Activated:Connect(function()
		ouvrir(not ouvert)
	end)
	appliquer()
end

return RailHUD
