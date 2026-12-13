-- Rail du HUD · MODULE CLIENT
-- Range au même endroit les boutons ajoutés par la refonte (carnet, boutique, cadeau du jour, vente à distance, boost)
-- pour qu'ils ne s'éparpillent pas sur l'écran :
-- * ordinateur : petit carré de boutons sous le sac, sur deux colonnes (grottes, passe, inviter | boutique, cadeau, vendre) ;
-- * téléphone ou petit écran : seul le bouton MENU reste affiché ; un clic montre les autres en rangée (plus petits), au-dessus
--   du sac sur téléphone, en dessous sur ordinateur.
-- Les éléments invisibles ne prennent pas de place. Le sac (Sac.client.lua) est centré à 55 % de la hauteur, côté 11 % de la
-- hauteur (entre 56 et 92 px) : le rail se cale dessus.
--
-- RailHUD.bouton({nom, ordre, icone, texte, couleur?, toujours?, sousTitre?}) → {bouton, definir(texte), pastille(n), visible(b)}
--   toujours : reste visible quand le rail est replié (téléphone et petit écran, bouton MENU)
--   Style « Blocs de minerai » (13/12, maquette A choisie) : gros bloc de minerai taillé (image par bouton, cf. BLOCS) et
--   petite pancarte de bois clouée juste en dessous, qui porte un nom court. Au survol, le bloc se soulève et une bulle
--   donne le texte complet (niveau du passe, temps avant le prochain cadeau…).
-- RailHUD.puce({nom, ordre, couleur}) → {cadre, definir(texte), visible(b)} (pastille d'information, ex. « VENTE ×2 · 9:41 »)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))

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

local rail = creer("Frame", {Name = "Rail", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), Parent = gui})
local liste = creer("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rail})
local echelle = creer("UIScale", {Scale = 1, Parent = rail})

-- voulu : l'élément veut être affiché (son script) ; toujours : reste visible rail replié ; alerte : pastille en cours
type Element = {cadre: GuiObject, majMode: (boolean) -> (), voulu: boolean, toujours: boolean, alerte: number}
local elements: {Element} = {}
local mobile = false -- rail repliable derrière MENU : téléphone, tablette, ou écran trop bas pour le carré (cf. placer)
local coteSac = 56

-- ===== Ordinateur : le rail ne descend jamais sur les puces du bas à gauche =====
-- Les puces « Viser le boss » (VerrouBoss) et « Caméra verrouillée » (VerrouCamera) occupent les 98 derniers pixels.
-- Les boutons forment un carré : deux colonnes de trois (COLONNE_DROITE à droite, les autres à gauche). Le carré rétrécit
-- selon la place ; sous ECHELLE_MENU, le bouton MENU prend le relais. Un bouton caché ne laisse pas de trou.
local RESERVE_BAS = 104 -- puces du bas (98 px) + petite marge
local ECART = 10
local TUILE, TUILE_MOBILE = Vector2.new(112, 138), Vector2.new(60, 74) -- mêmes proportions que la maquette
local ECHELLE_MAX, ECHELLE_MENU, ECHELLE_MIN = 0.85, 0.5, 0.4
local COLONNE_DROITE = {Boutique = true, Cadeau = true, VendreDistance = true}
local function disposer()
	if mobile then
		liste.Parent = rail
		rail.AutomaticSize = Enum.AutomaticSize.XY
		echelle.Scale = 1
		return
	end
	liste.Parent = nil -- placement à la main
	rail.AutomaticSize = Enum.AutomaticSize.None
	local groupes: {{GuiObject}} = {{}, {}} -- gauche, droite
	local puces: {GuiObject} = {}
	for _, e in elements do
		local c = e.cadre
		if c.Visible then
			table.insert(if not c:IsA("GuiButton") then puces elseif COLONNE_DROITE[c.Name] then groupes[2] else groupes[1], c)
		end
	end
	local function trier(x: GuiObject, y: GuiObject): boolean
		if x.LayoutOrder ~= y.LayoutOrder then return x.LayoutOrder < y.LayoutOrder end
		return x.Name < y.Name -- même ordre : Carnet avant InviterAmi
	end
	table.sort(groupes[1], trier)
	table.sort(groupes[2], trier)
	table.sort(puces, trier)
	local hauteurEcran = gui.AbsoluteSize.Y
	-- haut réel du rail (sous l'étiquette « SAC x/y ») ; repli sur le calcul de placer() avant le premier affichage
	local depart = rail.AbsolutePosition.Y - gui.AbsolutePosition.Y
	if depart <= 0 then depart = hauteurEcran * 0.55 + coteSac / 2 + 30 end
	local place = math.max(hauteurEcran - RESERVE_BAS - depart, 60)
	local lignes = math.max(#groupes[1], #groupes[2])
	local hauteurPuces = 0
	for _, c in puces do hauteurPuces += c.Size.Y.Offset + ECART end
	local hauteur = math.max(lignes * (TUILE.Y + ECART) + hauteurPuces - ECART, 1)
	echelle.Scale = math.clamp(place / hauteur, ECHELLE_MIN, ECHELLE_MAX)
	for g, groupe in groupes do
		for i, c in groupe do
			local col, lig = g - 1, i - 1
			-- centre du bouton (ancré au milieu : il gonfle sur place au survol)
			c.Position = UDim2.fromOffset(col * (TUILE.X + ECART) + TUILE.X / 2, lig * (TUILE.Y + ECART) + TUILE.Y / 2)
		end
	end
	local y = lignes * (TUILE.Y + ECART)
	for _, c in puces do
		c.Position = UDim2.fromOffset(0, y)
		y += c.Size.Y.Offset + ECART
	end
	rail.Size = UDim2.fromOffset(2 * (TUILE.X + ECART) - ECART, hauteur)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(disposer)
rail:GetPropertyChangedSignal("AbsolutePosition"):Connect(disposer)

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
	local cam = workspace.CurrentCamera
	if not cam then return end
	local h = cam.ViewportSize.Y - 36 -- hauteur sous la barre Roblox (repère du sac)
	local cote = math.clamp(h * 0.11, 56, 92)
	coteSac = cote
	local avant = mobile
	local telephone = StyleNain.estMobile()
	-- ordinateur : hauteur libre entre le sac et les puces du bas, comparée au carré complet de trois lignes
	local place = h - RESERVE_BAS - (h * 0.55 + cote / 2 + 30)
	mobile = telephone or place < ECHELLE_MENU * (3 * (TUILE.Y + ECART) - ECART)
	if mobile ~= avant or not mobile then
		ouvert = not mobile -- changement d'appareil : replié au toucher, déplié à la souris
	end
	if telephone then
		liste.FillDirection = Enum.FillDirection.Horizontal
		liste.VerticalAlignment = Enum.VerticalAlignment.Bottom
		-- téléphone : rangée de médaillons (MENU, pioche…) juste AU-DESSUS du sac (demande du collaborateur, 06/12),
		-- calée sur la vraie place du sac (SacHUD › Sac, réduit par AdaptationTelephone)
		rail.AnchorPoint = Vector2.new(0, 1)
		local hudSac = Players.LocalPlayer.PlayerGui:FindFirstChild("SacHUD")
		local socle = hudSac and hudSac:FindFirstChild("Sac") :: GuiObject?
		if socle and socle.AbsoluteSize.Y > 0 then
			rail.Position = UDim2.fromOffset(socle.AbsolutePosition.X - gui.AbsolutePosition.X,
				socle.AbsolutePosition.Y - gui.AbsolutePosition.Y - 12)
		else
			rail.Position = UDim2.new(0, 16, 0.55, -cote / 2 - 12)
		end
	else
		liste.FillDirection = Enum.FillDirection.Horizontal -- petit écran seulement : sinon disposer() place le carré
		liste.VerticalAlignment = Enum.VerticalAlignment.Top
		rail.AnchorPoint = Vector2.new(0, 0)
		rail.Position = UDim2.new(0, 16, 0.55, cote / 2 + 30) -- sous l'étiquette « SAC x/y »
	end
	for _, e in elements do
		e.majMode(mobile)
	end
	appliquer()
end

local function suivre()
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(placer)
	end
	placer()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(suivre)
suivre()
-- téléphone : le rail se cale au-dessus du sac, qui peut être créé (et réduit) après ce module
task.spawn(function()
	local hudSac = Players.LocalPlayer.PlayerGui:WaitForChild("SacHUD", 30)
	local socle = hudSac and hudSac:WaitForChild("Sac", 30) :: GuiObject?
	if not socle then return end
	socle:GetPropertyChangedSignal("AbsolutePosition"):Connect(placer)
	socle:GetPropertyChangedSignal("AbsoluteSize"):Connect(placer)
	placer()
end)
UserInputService.LastInputTypeChanged:Connect(placer)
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
	-- tout est en proportions de la tuile (112 × 138) : seule la taille du bouton change entre ordinateur et téléphone
	local b = creer("TextButton", {Name = o.nom, Text = "", AutoButtonColor = false, LayoutOrder = o.ordre, BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(TUILE.X, TUILE.Y), Parent = rail})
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
	-- survol : le bouton gonfle (UI.reactif), le bloc se soulève et penche un peu, la bulle s'affiche par-dessus les voisins
	local function soulever(oui: boolean)
		TweenService:Create(medaillon, DOUX, {Position = if oui then BLOC_LEVE else BLOC_REPOS, Rotation = if oui then -5 else 0}):Play()
		b.ZIndex = if oui then 10 else 1
		bulle.Visible = oui and not StyleNain.estMobile()
	end
	b.MouseEnter:Connect(function() soulever(true) end)
	b.MouseLeave:Connect(function() soulever(false) end)
	b.SelectionGained:Connect(function() soulever(true) end)
	b.SelectionLost:Connect(function() soulever(false) end)
	UI.reactif(b, 1.07)

	local texteLong = o.texte
	local function majMode(m: boolean)
		local t = if m then TUILE_MOBILE else TUILE
		b.Size = UDim2.fromOffset(t.X, t.Y)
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
	appliquer()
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
			element.voulu = v
			appliquer()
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
