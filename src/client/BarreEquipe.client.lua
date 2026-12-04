--!strict
-- Barre des coéquipiers en grotte · SCRIPT CLIENT
-- Expédition à 2, 3 ou 4 : petite barre au-dessus de la plaque « Pioche 87 % » (OutilsEtat.client), une pastille
-- par coéquipier : une flèche qui pointe vers lui (par rapport à la caméra) et son nom en petit.
-- Couleur de la flèche selon la distance, rapportée à la taille de la grotte (attribut DemiTaille) :
-- blanc = tout près, jaune, orange, rouge = loin. Un seuil minimum en studs : dans une petite grotte, même
-- l'autre bout n'est jamais « rouge ».
-- Membres : attribut « Membres » de la grotte (",id1,id2,…,"). Un coéquipier hors de la grotte est grisé.
-- Publie l'attribut client « BarreEquipe » (hauteur en px) : ComboMinage.client remonte son médaillon d'autant.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Gloire = require(script.Parent:WaitForChild("StyleGloire"))

local joueur = Players.LocalPlayer

local BAS = 138 -- juste au-dessus de la plaque d'usure (112 à 134 px du bas)
local HAUTEUR = 24
local MARGE = 6 -- espace laissé au-dessus de la barre (médaillon de combo)

-- distance / largeur de la grotte → couleur ; le 2e nombre est le minimum en studs
local PALIERS = {
	{0.12, 30, Color3.fromRGB(255, 255, 255)}, -- blanc : tout près
	{0.25, 60, Color3.fromRGB(255, 222, 70)}, -- jaune
	{0.42, 110, Color3.fromRGB(255, 150, 50)}, -- orange
}
local ROUGE = Color3.fromRGB(255, 70, 60)
local GRIS = Color3.fromRGB(140, 130, 120)

local gui = Instance.new("ScreenGui")
gui.Name = "BarreEquipe"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = joueur:WaitForChild("PlayerGui")

local barre = Instance.new("Frame")
barre.Name = "Barre"
barre.AnchorPoint = Vector2.new(0.5, 1)
barre.Position = UDim2.new(0.5, 0, 1, -BAS)
barre.Size = UDim2.fromOffset(0, HAUTEUR)
barre.AutomaticSize = Enum.AutomaticSize.X
barre.BackgroundTransparency = 1
barre.Visible = false
barre.Parent = gui
local liste = Instance.new("UIListLayout")
liste.FillDirection = Enum.FillDirection.Horizontal
liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
liste.VerticalAlignment = Enum.VerticalAlignment.Center
liste.Padding = UDim.new(0, 6)
liste.SortOrder = Enum.SortOrder.LayoutOrder
liste.Parent = barre

type Pastille = {cadre: Frame, fleche: TextLabel, nom: TextLabel}
local pastilles: {[number]: Pastille} = {}

local function creerPastille(id: number, nom: string): Pastille
	local cadre = Instance.new("Frame")
	cadre.Name = "Coequipier_" .. id
	cadre.Size = UDim2.fromOffset(0, HAUTEUR - 2)
	cadre.AutomaticSize = Enum.AutomaticSize.X
	cadre.BackgroundColor3 = Gloire.BOIS_SOMBRE
	cadre.BackgroundTransparency = 0.12
	cadre.LayoutOrder = id
	cadre.Parent = barre
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0.5, 0)
	coin.Parent = cadre
	Gloire.cadreOr(cadre, 1.2)
	local marge = Instance.new("UIPadding")
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 6), UDim.new(0, 9)
	marge.Parent = cadre
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, 4)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = cadre
	local fleche = Instance.new("TextLabel")
	fleche.Name = "Fleche"
	fleche.Size = UDim2.fromOffset(16, 16)
	fleche.BackgroundTransparency = 1
	fleche.Font = Enum.Font.GothamBlack
	fleche.Text = "▲"
	fleche.TextSize = 13
	fleche.TextColor3 = PALIERS[1][3]
	fleche.TextStrokeTransparency = 0.4
	fleche.LayoutOrder = 1
	fleche.Parent = cadre
	local etiquette = Instance.new("TextLabel")
	etiquette.Name = "Nom"
	etiquette.Size = UDim2.fromOffset(0, 16)
	etiquette.AutomaticSize = Enum.AutomaticSize.X
	etiquette.BackgroundTransparency = 1
	etiquette.Font = Enum.Font.GothamBold
	etiquette.Text = nom
	etiquette.TextSize = 12
	etiquette.TextColor3 = Color3.fromRGB(240, 226, 200)
	etiquette.LayoutOrder = 2
	etiquette.Parent = cadre
	return {cadre = cadre, fleche = fleche, nom = etiquette}
end

-- grotte où se trouve le joueur local (boîtes Centre / DemiTaille, comme SonsGrotte.client)
local function dansBoite(m: Instance, pos: Vector3): boolean
	local c, d = m:GetAttribute("Centre"), m:GetAttribute("DemiTaille")
	if typeof(c) ~= "Vector3" or typeof(d) ~= "Vector3" then
		return false
	end
	local r = pos - c
	return math.abs(r.X) < d.X and math.abs(r.Y) < d.Y and math.abs(r.Z) < d.Z
end

local function racineDe(p: Player): BasePart?
	local perso = p.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function grotteActuelle(): Instance?
	local r = racineDe(joueur)
	local g = workspace:FindFirstChild("Grottes")
	if not (r and g) then
		return nil
	end
	for _, m in g:GetChildren() do
		if dansBoite(m, r.Position) then
			return m
		end
	end
	return nil
end

-- coéquipiers : Membres (",id1,id2,…,"), sinon Proprietaire + Invite
local function coequipiers(grotte: Instance): {Player}
	local ids: {[number]: boolean} = {}
	for s in tostring(grotte:GetAttribute("Membres") or ""):gmatch("%d+") do
		ids[tonumber(s) :: number] = true
	end
	for _, a in {"Proprietaire", "Invite"} do
		local v = grotte:GetAttribute(a)
		if type(v) == "number" then
			ids[v] = true
		end
	end
	local res = {}
	for _, p in Players:GetPlayers() do
		if p ~= joueur and ids[p.UserId] then
			table.insert(res, p)
		end
	end
	return res
end

local function couleurDistance(dist: number, largeur: number): Color3
	for _, pal in PALIERS do
		if dist < math.max(pal[1] * largeur, pal[2]) then
			return pal[3]
		end
	end
	return ROUGE
end

local hauteurPubliee = -1
local function publier(h: number)
	if h ~= hauteurPubliee then
		hauteurPubliee = h
		joueur:SetAttribute("BarreEquipe", h)
	end
end
publier(0)

local prochainScan = 0
local grotte: Instance? = nil
local equipe: {Player} = {}

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	if t >= prochainScan then -- la liste change rarement : on la relit 2 fois par seconde
		prochainScan = t + 0.5
		grotte = grotteActuelle()
		equipe = if grotte then coequipiers(grotte) else {}
		local presents: {[number]: boolean} = {}
		for _, p in equipe do
			presents[p.UserId] = true
			if not pastilles[p.UserId] then
				pastilles[p.UserId] = creerPastille(p.UserId, p.DisplayName)
			end
		end
		for id, pa in pastilles do
			if not presents[id] then
				pa.cadre:Destroy()
				pastilles[id] = nil
			end
		end
		barre.Visible = #equipe > 0
		publier(if #equipe > 0 then HAUTEUR + MARGE else 0)
	end
	if not (grotte and barre.Visible) then
		return
	end
	local cam = workspace.CurrentCamera
	local moi = racineDe(joueur)
	local d = grotte:GetAttribute("DemiTaille")
	if not (cam and moi and typeof(d) == "Vector3") then
		return
	end
	local largeur = 2 * math.max(d.X, d.Z)
	for _, p in equipe do
		local pa = pastilles[p.UserId]
		local r = racineDe(p)
		if pa then
			if r and dansBoite(grotte, r.Position) then
				local vers = r.Position - moi.Position
				-- direction vue de la caméra, à plat : 0° = devant (flèche vers le haut)
				local loc = cam.CFrame:VectorToObjectSpace(Vector3.new(vers.X, 0, vers.Z))
				pa.fleche.Rotation = math.deg(math.atan2(loc.X, -loc.Z))
				pa.fleche.Text = "▲"
				pa.fleche.TextColor3 = couleurDistance(vers.Magnitude, largeur)
				pa.nom.TextTransparency = 0
			else -- mort, au village ou parti : grisé
				pa.fleche.Rotation = 0
				pa.fleche.Text = "●"
				pa.fleche.TextColor3 = GRIS
				pa.nom.TextTransparency = 0.45
			end
		end
	end
end)
