-- Rail du HUD · MODULE CLIENT
-- Range au même endroit les boutons ajoutés par la refonte (carnet, boutique, cadeau du jour, vente à distance, boost)
-- pour qu'ils ne s'éparpillent pas sur l'écran :
-- * ordinateur : colonne de plaques de bois cerclées de fer sous le bouton du sac (icône + texte) ;
-- * téléphone (tactile sans clavier, ou écran bas) : rangée de médaillons carrés (icône seule) à droite du sac, au-dessus de
--   la zone du joystick, avec le texte en tout petit dessous.
-- Les éléments invisibles ne prennent pas de place. Le sac (Sac.client.lua) est centré à 55 % de la hauteur, côté 11 % de la
-- hauteur (entre 56 et 92 px) : le rail se cale dessus.
--
-- RailHUD.bouton({nom, ordre, icone, texte, couleur?, toujours?, sousTitre?}) → {bouton, definir(texte), pastille(n), visible(b), barre(fraction?, fraction2?)}
--   toujours : reste visible quand le rail est replié (téléphone, médaillon « ☰ MENU »)
-- RailHUD.puce({nom, ordre, couleur}) → {cadre, definir(texte), visible(b)} (pastille d'information, ex. « VENTE ×2 · 9:41 »)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local T = UI.T

local RailHUD = {}

local ENCRE = Color3.fromRGB(18, 10, 6)

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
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
local mobile = false
local coteSac = 56

-- ===== Ordinateur : le rail ne descend jamais sur les puces du bas à gauche =====
-- Les puces « Viser le boss » (VerrouBoss) et « Caméra verrouillée » (VerrouCamera) occupent les 98 derniers pixels.
-- Une seule colonne si elle tient ; sinon les plaques se rangent deux par deux (et rétrécissent un peu, jusqu'à 70 %).
local RESERVE_BAS = 104 -- puces du bas (98 px) + petite marge
local ECART, ECART_COLONNES, LARGEUR_PLAQUE = 8, 10, 176
local function disposer()
	if mobile then
		liste.Parent = rail
		rail.AutomaticSize = Enum.AutomaticSize.XY
		echelle.Scale = 1
		return
	end
	liste.Parent = nil -- placement à la main : une colonne, ou deux par deux
	rail.AutomaticSize = Enum.AutomaticSize.None
	local visibles = {}
	for _, e in elements do
		if e.cadre.Visible then table.insert(visibles, e.cadre) end
	end
	table.sort(visibles, function(x, y)
		if x.LayoutOrder ~= y.LayoutOrder then return x.LayoutOrder < y.LayoutOrder end
		return x.Name < y.Name -- même ordre : Carnet avant InviterAmi
	end)
	local hauteurEcran = gui.AbsoluteSize.Y
	-- haut réel du rail (sous l'étiquette « SAC x/y ») ; repli sur le calcul de placer() avant le premier affichage
	local depart = rail.AbsolutePosition.Y - gui.AbsolutePosition.Y
	if depart <= 0 then depart = hauteurEcran * 0.55 + coteSac / 2 + 30 end
	local place = math.max(hauteurEcran - RESERVE_BAS - depart, 60)
	-- range les plaques par lignes de `colonnes` : place_(cadre, x, y) pour chacune, renvoie largeur et hauteur
	local function ranger(colonnes: number, place_: ((GuiObject, number, number) -> ())?): (number, number)
		local y = 0
		for i = 1, #visibles, colonnes do
			local hauteurLigne = 0
			for k = 0, colonnes - 1 do
				local c = visibles[i + k]
				if c then
					if place_ then place_(c, k * (LARGEUR_PLAQUE + ECART_COLONNES), y) end
					hauteurLigne = math.max(hauteurLigne, c.Size.Y.Offset)
				end
			end
			y += hauteurLigne + ECART
		end
		return colonnes * LARGEUR_PLAQUE + (colonnes - 1) * ECART_COLONNES, math.max(y - ECART, 0)
	end
	-- une colonne si elle tient, sinon deux par deux (et un peu plus petit s'il le faut)
	local colonnes, s = 1, 1
	local _, hauteurColonne = ranger(1)
	if hauteurColonne > place and #visibles > 1 then
		colonnes = 2
		local _, hauteurDeux = ranger(2)
		while s > 0.7 and hauteurDeux * s > place do
			s -= 0.05
		end
	end
	echelle.Scale = s
	local largeur, hauteur = ranger(colonnes, function(c, x, y)
		c.Position = UDim2.fromOffset(x, y)
	end)
	rail.Size = UDim2.fromOffset(largeur, hauteur)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(disposer)
rail:GetPropertyChangedSignal("AbsolutePosition"):Connect(disposer)

-- ===== Rail repliable (téléphone et tablette) =====
-- Sur écran tactile, le rail est replié par défaut derrière un médaillon « ☰ MENU » : seuls les éléments « toujours »
-- restent affichés. Un toucher le déplie ; il se replie seul après un choix ou REPLI_AUTO secondes.
-- Une pastille rouge sur le médaillon signale qu'un élément caché attend (cadeau, récompenses du carnet…).
-- Sur ordinateur, le rail reste déplié (place suffisante) et le médaillon est caché.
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
	mobile = StyleNain.estMobile()
	if mobile ~= avant or not mobile then
		ouvert = not mobile -- changement d'appareil : replié au toucher, déplié à la souris
	end
	if mobile then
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
		liste.FillDirection = Enum.FillDirection.Vertical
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

export type Bouton = {bouton: TextButton, definir: (string) -> (), pastille: (number) -> (), visible: (boolean) -> (), barre: (number?, number?) -> ()}

-- ===== Style « Gloire des mineurs » (30/11) : plaque de bois sombre, cadre doré biseauté, médaillon rond, titre doré
-- en petites capitales et sous-titre clair, cristal en coin, pastille en gemme rouge. Tailles et places inchangées.
-- Briques communes : StyleGloire.lua. =====
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
local OR_SOMBRE, TITRE, SOUS_TITRE = Gloire.OR_SOMBRE, Gloire.TITRE, Gloire.SOUS_TITRE
local CRISTAL, BOIS_SOMBRE = Gloire.CRISTAL, Gloire.BOIS_SOMBRE
local biseau, cadreOr, cristal = Gloire.biseau, Gloire.cadreOr, Gloire.cristal

function RailHUD.bouton(o: {nom: string, ordre: number, icone: string, texte: string, couleur: Color3?, toujours: boolean?,
	sousTitre: string?}): Bouton
	local couleur = o.couleur or Color3.fromRGB(74, 46, 26)
	-- plaque : la couleur du bouton teinte le bois (sombre en bas) ; ObjectifPioche la passe en or quand c'est prêt
	local b = creer("TextButton", {Name = o.nom, Text = "", AutoButtonColor = true, LayoutOrder = o.ordre, BackgroundColor3 = couleur,
		Size = UDim2.fromOffset(176, 46), Parent = rail}, {coin(0.18),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 210, 190)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 130, 112)), ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 76, 66))})})})
	cadreOr(b, 2.5)
	-- liseré sombre intérieur : donne de l'épaisseur au cadre doré
	creer("Frame", {Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1, Parent = b},
		{coin(0.16), trait(ENCRE, 1.5, 0.15)})
	-- médaillon de l'icône : disque de bois sombre cerclé d'or
	local medaillon = creer("Frame", {Name = "Medaillon", Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = BOIS_SOMBRE, ZIndex = 2, Parent = b}, {coin(1),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 120))})})
	cadreOr(medaillon, 2)
	local icone = UI.texte({Text = o.icone, Font = Enum.Font.GothamBlack, TextColor3 = T.Or, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), ZIndex = 3, Parent = medaillon}, 24)
	local gemme = cristal(b, UDim2.new(1, -9, 1, -9), 7, CRISTAL)
	local libelle = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = TITRE, Position = UDim2.fromOffset(47, 4),
		Size = UDim2.new(1, -60, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3}, 19)
	libelle:SetAttribute("PasTraduire", true)
	libelle.Parent = b
	creer("UIStroke", {Thickness = 1.6, Color = ENCRE, Parent = libelle})
	local sous = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = SOUS_TITRE, Position = UDim2.fromOffset(48, 25),
		Size = UDim2.new(1, -62, 0, 13), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3}, 12)
	sous:SetAttribute("PasTraduire", true)
	sous.Parent = b
	creer("UIStroke", {Thickness = 1.2, Color = ENCRE, Transparency = 0.2, Parent = sous})
	-- gouttière dorée de la barre de progression
	local fondBarre = creer("Frame", {Position = UDim2.new(0, 47, 1, -11), Size = UDim2.new(1, -60, 0, 5), BackgroundColor3 = BOIS_SOMBRE,
		Visible = false, ZIndex = 3, Parent = b}, {coin(0.5), trait(OR_SOMBRE, 1)})
	-- seconde couche, plus pâle, derrière la barre (ex. pièces + valeur du sac pour la prochaine pioche)
	local barre2 = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Parchemin, BackgroundTransparency = 0.55, ZIndex = 4,
		Parent = fondBarre}, {coin(0.5)})
	local barre = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5, Parent = fondBarre}, {coin(0.5)})
	biseau(barre)
	-- pastille : gemme rouge cerclée d'or
	local pastille = UI.texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(20, 20), Visible = false, ZIndex = 7, Parent = b}, 13)
	pastille.BackgroundTransparency = 0
	pastille.BackgroundColor3 = Color3.fromRGB(220, 40, 40)
	coin(0.5).Parent = pastille
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 200, 200), Color3.fromRGB(150, 60, 60)), Parent = pastille})
	cadreOr(pastille, 1.5)
	UI.reactif(b, 1.05)

	local texteLong = o.texte
	-- « CARNET · NIV 3 » → titre « CARNET », sous-titre « NIV 3 » ; sans « · », le sous-titre fixe du bouton (o.sousTitre)
	local function decouper(t: string): (string, string)
		local titre, reste = string.match(t, "^(.-)%s*·%s*(.+)$")
		if titre then return titre, reste end
		return t, Langue.t(o.sousTitre or "")
	end
	-- texte court du mode téléphone : « CARNET · NIV 3 » → « NIV 3 », « VENDRE LE SAC » → « VENDRE »
	local function court(t: string): string
		local apres = string.match(t, "·%s*(.+)$")
		return apres or string.match(t, "^(%S+)") or t
	end
	local function majMode(m: boolean)
		-- Le dictionnaire traduit la phrase entière, y compris les valeurs du sous-titre.
		local texteTraduit = Langue.t(texteLong)
		if m then
			-- téléphone : médaillon carré, icône en haut, mot court dessous
			b.Size = UDim2.fromOffset(52, 52)
			medaillon.Position, medaillon.Size = UDim2.fromOffset(9, 3), UDim2.fromOffset(34, 34)
			libelle.Position, libelle.Size = UDim2.new(0, 2, 1, -15), UDim2.new(1, -4, 0, 12)
			libelle.TextXAlignment = Enum.TextXAlignment.Center
			libelle.Text = court(texteTraduit)
			sous.Visible, gemme.Visible = false, false
			fondBarre.Position, fondBarre.Size = UDim2.new(0, 6, 1, -4), UDim2.new(1, -12, 0, 3)
		else
			b.Size = UDim2.fromOffset(176, 46)
			medaillon.Position, medaillon.Size = UDim2.fromOffset(5, 5), UDim2.fromOffset(36, 36)
			local titre, sousTitre = decouper(texteTraduit)
			libelle.Text, sous.Text = titre, sousTitre
			libelle.TextXAlignment = Enum.TextXAlignment.Left
			sous.Visible, gemme.Visible = sousTitre ~= "", true
			if fondBarre.Visible then
				libelle.Position, libelle.Size = UDim2.fromOffset(47, 2), UDim2.new(1, -60, 0, 18)
				sous.Position, sous.Size = UDim2.fromOffset(48, 20), UDim2.new(1, -62, 0, 12)
			elseif sousTitre ~= "" then
				libelle.Position, libelle.Size = UDim2.fromOffset(47, 4), UDim2.new(1, -60, 0, 20)
				sous.Position, sous.Size = UDim2.fromOffset(48, 25), UDim2.new(1, -62, 0, 13)
			else
				libelle.Position, libelle.Size = UDim2.fromOffset(47, 10), UDim2.new(1, -60, 0, 26)
			end
			fondBarre.Position, fondBarre.Size = UDim2.new(0, 47, 1, -9), UDim2.new(1, -60, 0, 5)
		end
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
		barre = function(f: number?, f2: number?)
			fondBarre.Visible = f ~= nil
			barre.Size = UDim2.fromScale(math.clamp(f or 0, 0, 1), 1)
			barre2.Size = UDim2.fromScale(math.clamp(f2 or 0, 0, 1), 1)
			majMode(mobile)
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

-- Médaillon « ☰ MENU » (téléphone et tablette) : déplie / replie le rail
do
	local b = RailHUD.bouton({nom = "MenuRail", ordre = -1, icone = "", texte = "MENU", couleur = Color3.fromRGB(58, 40, 24), toujours = true})
	bascule = {bouton = b.bouton, definir = b.definir, pastille = b.pastille}
	-- icône « trois barres » dessinée (le caractère ☰ n'existe pas dans les polices du jeu)
	-- (dans le médaillon : 34 × 34 à (9, 3) sur téléphone, seul mode où MENU est affiché)
	local barres = creer("Frame", {Name = "Barres", Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(20, 16),
		BackgroundTransparency = 1, ZIndex = 4, Parent = b.bouton})
	for i = 0, 2 do
		local barreMenu = creer("Frame", {Position = UDim2.fromOffset(0, i * 6), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 4, Parent = barres}, {coin(0.5), trait(ENCRE, 1)})
		biseau(barreMenu)
	end
	b.bouton.Activated:Connect(function()
		ouvrir(not ouvert)
	end)
	appliquer()
end

return RailHUD
