-- Dessin des runes · MODULE CLIENT (14/12/2026)
-- Deux façons de montrer les 20 images de runes :
--   1. la planche importée sur Roblox (Runes.IMAGE, assets/runes/planche_runes.png) : image exacte et légère ;
--   2. sinon, un dessin de secours en petits rectangles unis (Partage › RunesImages, outils/runes/genere_runes.py).
--      Jamais de UIGradient ici : Roblox en affiche un nombre limité, au-delà ils deviennent des rectangles blancs.
--   RunesModeles.modele(cle, taille)        Model : médaillon épais, face vers −Z, pivot au centre
--   RunesModeles.icone(parent, cle, props)  Frame carrée ; props.Detail = true pour une grande icône (dessin fin)
--   RunesModeles.symbole(parent, couleur, props)  petit médaillon dessiné
--   props.Entiere = true : rune entière, sans l'étiquette « +x % » (Runes.IMAGE_GRIMOIRE). Une rune fusionnée (niveau 2 ou 3)
--   porte un écusson doré « II » / « III » en haut à droite (RunesModeles.niveau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Runes = require(Partage:WaitForChild("Runes"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))

local RunesModeles = {}

local COULEURS = 32
local TAILLES = {grand = Vector2.new(95, 106), petit = Vector2.new(58, 64), ombre = Vector2.new(58, 64)}
local CASE = Vector2.new(204, 227) -- une rune sur la planche, en pixels
local CASE_ENTIERE = Vector2.new(192, 192) -- une rune sur la planche du grimoire
local CHIFFRES = {"I", "II", "III"}
local GABARIT = 4 -- studs
local OMBRE = Color3.fromRGB(34, 27, 42) -- tranche et dos du médaillon

local images: {[string]: GuiObject} = {} -- dessins prêts à cloner
local gabarits: {[string]: Model} = {}

-- Dessine une rune dans un objet qui remplit son parent ; nom = "grand", "petit" ou "ombre" (silhouette unie)
local function dessiner(cle: string, nom: string): GuiObject
	local id = cle .. nom
	if images[id] then return images[id] end
	local pouvoir, rarete = Runes.lire(cle)
	if Runes.IMAGE ~= "" then
		local image = Instance.new("ImageLabel")
		image.Name = "Dessin"
		image.Size = UDim2.fromScale(1, 1)
		image.BackgroundTransparency = 1
		image.Image = Runes.IMAGE
		image.ImageRectSize = CASE
		image.ScaleType = Enum.ScaleType.Fit -- jamais étirée, même dans une case carrée
		for i, p in Runes.POUVOIRS do
			if p.id == pouvoir then image.ImageRectOffset = CASE * Vector2.new((rarete or 1) - 1, i - 1) end
		end
		if nom == "ombre" then image.ImageColor3 = OMBRE end
		images[id] = image
		return image
	end
	local cadre = Instance.new("Frame")
	cadre.Name = "Dessin"
	cadre.Size = UDim2.fromScale(1, 1)
	cadre.BackgroundTransparency = 1
	images[id] = cadre
	if not (pouvoir and rarete) then return cadre end
	local d = (require(Partage:WaitForChild("RunesImages"):WaitForChild(pouvoir)) :: any)[rarete]
	local palette: {Color3} = {}
	for i = 1, COULEURS do
		palette[i] = Color3.fromHex(string.sub(d.pal, i * 6 - 5, i * 6))
	end
	local l, h = TAILLES[nom].X, TAILLES[nom].Y
	local texte: string = d[nom]
	local y = 0
	for i = 1, #texte, 5 do
		local dy, x, large, haut, c = string.byte(texte, i, i + 4)
		y += dy - 32
		c -= 32
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = if nom == "ombre" then OMBRE else palette[c % COULEURS + 1]
		if c >= COULEURS then f.BackgroundTransparency = 0.5 end
		f.Position = UDim2.fromScale((x - 32) / l, y / h)
		f.Size = UDim2.new((large - 32) / l, 1, (haut - 32) / h, 1) -- 1 pixel de recouvrement : pas de couture
		f.Parent = cadre
	end
	return cadre
end

-- Plaque transparente portant une image
local function plaque(m: Model, cle: string, nom: string, z: number, face: Enum.NormalId)
	local p = Instance.new("Part")
	p.Name = "Image"
	p.Size = Vector3.new(GABARIT * CASE.X / CASE.Y, GABARIT, 0.05)
	p.CFrame = CFrame.new(0, 0, z)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = TAILLES[nom] * 4 -- multiple exact du nombre de points : lignes nettes
	surface.LightInfluence = 0
	surface.ClipsDescendants = true
	surface.Parent = p
	dessiner(cle, nom):Clone().Parent = surface
	p.Parent = m
end

function RunesModeles.modele(cle: string, taille: number): Model
	local m = gabarits[cle]
	if not m then
		m = Instance.new("Model")
		m.Name = cle
		plaque(m, cle, "grand", -0.14, Enum.NormalId.Front)
		for _, z in {-0.07, 0, 0.07} do -- tranche
			plaque(m, cle, "ombre", z, Enum.NormalId.Front)
		end
		plaque(m, cle, "ombre", 0.14, Enum.NormalId.Back)
		m.WorldPivot = CFrame.identity
		gabarits[cle] = m
	end
	local copie = m:Clone()
	copie:ScaleTo(taille / GABARIT)
	return copie
end

-- Écusson doré « II » / « III » en haut à droite d'une rune fusionnée
function RunesModeles.niveau(parent: Instance, niveau: number): Frame
	local e = UI.creer("Frame", {Name = "Niveau", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1.02, -0.02), Size = UDim2.fromScale(0.34, 0.34),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(240, 170, 40), Parent = parent},
		{UI.coin(0.5), UI.trait(Color3.fromRGB(96, 44, 6), 2)})
	UI.creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromScale(0.78, 0.42), BackgroundColor3 = Color3.fromRGB(255, 232, 140),
		BorderSizePixel = 0, Parent = e}, {UI.coin(0.5)})
	local t = UI.texte({Text = CHIFFRES[niveau] or "", Position = UDim2.fromScale(0.08, 0.18), Size = UDim2.fromScale(0.84, 0.66), Font = Enum.Font.LuckiestGuy,
		TextColor3 = Color3.fromRGB(110, 36, 6), Parent = e}, 40)
	t.ZIndex = 2
	return e
end

function RunesModeles.icone(parent: Instance, cle: string, props: {[string]: any}): Frame
	local nom = if props.Detail then "grand" else "petit"
	local entiere = props.Entiere == true and Runes.IMAGE_GRIMOIRE ~= ""
	props.Detail, props.Entiere = nil, nil
	props.BackgroundTransparency = 1
	props.Name = props.Name or "Rune"
	props.Parent = parent
	local c = UI.creer("Frame", props)
	local pouvoir, rarete, niveau = Runes.lire(cle)
	if entiere then
		local image = UI.creer("ImageLabel", {Name = "Dessin", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Runes.IMAGE_GRIMOIRE,
			ImageRectSize = CASE_ENTIERE, ScaleType = Enum.ScaleType.Fit, Parent = c})
		for i, p in Runes.POUVOIRS do
			if p.id == pouvoir then image.ImageRectOffset = CASE_ENTIERE * Vector2.new((rarete or 1) - 1, i - 1) end
		end
	else
		dessiner(cle, nom):Clone().Parent = c
	end
	if niveau > 1 then RunesModeles.niveau(c, niveau) end
	return c
end

-- Médaillon dessiné : pierre à pans et signe en losange
function RunesModeles.symbole(parent: Instance, couleur: Color3, props: {[string]: any}): Frame
	props.BackgroundTransparency = 1
	props.Parent = parent
	local c = UI.creer("Frame", props)
	local pierre = UI.creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.84),
		BackgroundColor3 = Color3.fromRGB(112, 106, 132), Parent = c}, {UI.creer("UICorner", {CornerRadius = UDim.new(0.3, 0)}),
		UI.creer("UIStroke", {Color = Color3.fromRGB(30, 22, 44), Thickness = 2}), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(120, 110, 140))})
	for _, t in {0.5, 0.2} do
		UI.creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(t, t), Rotation = 45,
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = if t > 0.3 then 1 else 0, BackgroundColor3 = couleur,
			BorderSizePixel = 0, Parent = pierre}, {UI.creer("UIStroke", {Color = couleur, Thickness = 2.5})})
	end
	return c
end

return RunesModeles
