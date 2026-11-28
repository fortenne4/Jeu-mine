-- Rail du HUD · MODULE CLIENT
-- Range au même endroit les boutons ajoutés par la refonte (carnet, boutique, cadeau du jour, vente à distance, boost)
-- pour qu'ils ne s'éparpillent pas sur l'écran :
-- * ordinateur : colonne de plaques de bois cerclées de fer sous le bouton du sac (icône + texte) ;
-- * téléphone (tactile sans clavier, ou écran bas) : rangée de médaillons carrés (icône seule) à droite du sac, au-dessus de
--   la zone du joystick, avec le texte en tout petit dessous.
-- Les éléments invisibles ne prennent pas de place. Le sac (Sac.client.lua) est centré à 55 % de la hauteur, côté 11 % de la
-- hauteur (entre 56 et 92 px) : le rail se cale dessus.
--
-- RailHUD.bouton({nom, ordre, icone, texte, couleur?}) → {bouton, definir(texte), pastille(n), visible(b), barre(fraction?)}
-- RailHUD.puce({nom, ordre, couleur}) → {cadre, definir(texte), visible(b)} (pastille d'information, ex. « VENTE ×2 · 9:41 »)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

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

type Element = {cadre: GuiObject, majMode: (boolean) -> ()}
local elements: {Element} = {}
local mobile = false

local function placer()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local h = cam.ViewportSize.Y - 36 -- hauteur sous la barre Roblox (repère du sac)
	local cote = math.clamp(h * 0.11, 56, 92)
	mobile = StyleNain.estMobile()
	if mobile then
		liste.FillDirection = Enum.FillDirection.Horizontal
		liste.VerticalAlignment = Enum.VerticalAlignment.Center
		rail.AnchorPoint = Vector2.new(0, 0.5)
		rail.Position = UDim2.new(0, 16 + cote + 18, 0.55, 0)
	else
		liste.FillDirection = Enum.FillDirection.Vertical
		liste.VerticalAlignment = Enum.VerticalAlignment.Top
		rail.AnchorPoint = Vector2.new(0, 0)
		rail.Position = UDim2.new(0, 16, 0.55, cote / 2 + 30) -- sous l'étiquette « SAC x/y »
	end
	for _, e in elements do
		e.majMode(mobile)
	end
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
UserInputService.LastInputTypeChanged:Connect(placer)

export type Bouton = {bouton: TextButton, definir: (string) -> (), pastille: (number) -> (), visible: (boolean) -> (), barre: (number?) -> ()}

function RailHUD.bouton(o: {nom: string, ordre: number, icone: string, texte: string, couleur: Color3?}): Bouton
	local couleur = o.couleur or Color3.fromRGB(74, 46, 26)
	local b = creer("TextButton", {Name = o.nom, Text = "", AutoButtonColor = true, LayoutOrder = o.ordre, BackgroundColor3 = couleur,
		Size = UDim2.fromOffset(176, 46), Parent = rail}, {coin(0.22), trait(ENCRE, 3),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 210), Color3.fromRGB(150, 120, 96))})})
	-- liseré de fer intérieur et deux rivets
	creer("Frame", {Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, Parent = b},
		{coin(0.2), trait(Color3.fromRGB(150, 150, 158), 1.5, 0.35)})
	local icone = UI.texte({Text = o.icone, Font = Enum.Font.GothamBlack, TextColor3 = T.Or, Position = UDim2.fromOffset(8, 7),
		Size = UDim2.fromOffset(30, 30), ZIndex = 2, Parent = b}, 26)
	local libelle = UI.texte({Text = o.texte, Font = Enum.Font.Fantasy, TextColor3 = T.Parchemin, Position = UDim2.fromOffset(42, 6),
		Size = UDim2.new(1, -50, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Parent = b}, 20)
	creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Transparency = 0.1, Parent = libelle})
	local fondBarre = creer("Frame", {Position = UDim2.new(0, 42, 1, -13), Size = UDim2.new(1, -52, 0, 6), BackgroundColor3 = ENCRE,
		Visible = false, ZIndex = 2, Parent = b}, {coin(0.5)})
	local barre = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Or, ZIndex = 3, Parent = fondBarre}, {coin(0.5)})
	local pastille = UI.texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(22, 22), Visible = false, ZIndex = 5, Parent = b}, 14)
	pastille.BackgroundTransparency = 0
	pastille.BackgroundColor3 = T.Rouge
	coin(0.5).Parent = pastille
	trait(Color3.fromRGB(60, 10, 8), 2).Parent = pastille
	UI.reactif(b, 1.05)

	local texteLong = o.texte
	-- texte court du mode téléphone : « CARNET · NIV 3 » → « NIV 3 », « VENDRE LE SAC » → « VENDRE »
	local function court(t: string): string
		local apres = string.match(t, "·%s*(.+)$")
		return apres or string.match(t, "^(%S+)") or t
	end
	local function majMode(m: boolean)
		if m then
			b.Size = UDim2.fromOffset(52, 52)
			icone.Position, icone.Size = UDim2.fromOffset(9, 4), UDim2.fromOffset(34, 30)
			libelle.Position, libelle.Size = UDim2.new(0, 2, 1, -17), UDim2.new(1, -4, 0, 13)
			libelle.TextXAlignment = Enum.TextXAlignment.Center
			libelle.Text = court(texteLong)
			fondBarre.Position, fondBarre.Size = UDim2.new(0, 6, 1, -4), UDim2.new(1, -12, 0, 3)
		else
			b.Size = UDim2.fromOffset(176, 46)
			icone.Position, icone.Size = UDim2.fromOffset(8, 7), UDim2.fromOffset(30, 30)
			libelle.Position, libelle.Size = UDim2.fromOffset(42, if fondBarre.Visible then 4 else 10), UDim2.new(1, -50, 0, if fondBarre.Visible then 22 else 26)
			libelle.TextXAlignment = Enum.TextXAlignment.Left
			libelle.Text = texteLong
			fondBarre.Position, fondBarre.Size = UDim2.new(0, 42, 1, -13), UDim2.new(1, -52, 0, 6)
		end
	end
	table.insert(elements, {cadre = b, majMode = majMode})
	majMode(mobile)
	return {
		bouton = b,
		definir = function(t: string)
			texteLong = t
			libelle.Text = if mobile then court(t) else t
		end,
		pastille = function(n: number)
			pastille.Visible = n > 0
			pastille.Text = if n > 9 then "9+" else tostring(n)
		end,
		visible = function(v: boolean)
			b.Visible = v
		end,
		barre = function(f: number?)
			fondBarre.Visible = f ~= nil
			barre.Size = UDim2.fromScale(math.clamp(f or 0, 0, 1), 1)
			majMode(mobile)
		end,
	}
end

function RailHUD.puce(o: {nom: string, ordre: number, couleur: Color3}): {cadre: TextLabel, definir: (string) -> (), visible: (boolean) -> ()}
	local l = UI.texte({Name = o.nom, Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(30, 18, 6), LayoutOrder = o.ordre,
		Size = UDim2.fromOffset(176, 28), Visible = false, Parent = rail}, 16)
	l.BackgroundTransparency = 0
	l.BackgroundColor3 = o.couleur
	coin(0.4).Parent = l
	trait(ENCRE, 2).Parent = l
	table.insert(elements, {cadre = l, majMode = function(m: boolean)
		l.Size = if m then UDim2.fromOffset(92, 24) else UDim2.fromOffset(176, 28)
	end})
	return {cadre = l, definir = function(t: string) l.Text = t end, visible = function(v: boolean) l.Visible = v end}
end

return RailHUD
