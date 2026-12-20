--!strict
-- Cadre de la boutique Robux (20/12/2026) · MODULE CLIENT. Planche assets/boutique/cadre_boutique.png
-- (outils/boutique/cadre/planche.html), tirée du cadeau du jour et reteintée violet et or, importée sous la communauté LaFamé.
-- Tailles en fraction de la largeur de la fenêtre : mêmes proportions sur PC et téléphone.
-- Sans planche (IMAGE = ""), la boutique garde son ancien cadre.

local UI = require(script.Parent:WaitForChild("InterfaceMine"))

local CadreBoutique = {}

CadreBoutique.IMAGE = "rbxassetid://103291472908789" -- assets/boutique/cadre_boutique.png, groupe LaFamé
local MOTIF = "rbxassetid://102015747437285" -- assets/boutique/motif_titre.png (outils/boutique/cadre/motif.html), groupe LaFamé
local BOIS = "rbxassetid://80688482572074" -- assets/boutique/fond_bois.png (outils/boutique/cadre/bois.py), groupe LaFamé

local L, H = 1166, 666 -- fenêtre de la maquette

function CadreBoutique.disponible(): boolean
	return CadreBoutique.IMAGE ~= ""
end

-- Or vif du logo et des titres de rubrique (aussi lumineux que les titres des diapos, même en petit)
function CadreBoutique.dorer(l: TextLabel)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 160)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(242, 188, 78)), ColorSequenceKeypoint.new(1, Color3.fromRGB(184, 120, 38))})
	g.Parent = l
end

-- Habille la fenêtre ; renvoie la planche du titre (rebond à l'ouverture)
function CadreBoutique.poser(cadre: Frame): ImageLabel
	-- morceau de la planche : case (x, y, largeur, hauteur), ancré en (ax, ay), posé en (x, y) de la maquette
	local function piece(nom: string, case: {number}, ax: number, ay: number, x: number, y: number, taille: UDim2, z: number): ImageLabel
		local p = Instance.new("ImageLabel")
		p.Name = nom
		p.Image = CadreBoutique.IMAGE
		p.ImageRectOffset, p.ImageRectSize = Vector2.new(case[1], case[2]), Vector2.new(case[3], case[4])
		p.BackgroundTransparency = 1
		-- accroché au bord le plus proche ; le décalage passe par l'ancre, en fraction de la pièce : même montage quelle que
		-- soit la forme de la fenêtre (PC large, téléphone)
		local bord = if y == H / 2 then 0.5 elseif y < H / 2 then 0 else 1
		p.AnchorPoint = Vector2.new(ax, ay - (y - bord * H) / (taille.Y.Scale * L))
		p.Position = UDim2.fromScale(x / L, bord)
		p.SizeConstraint = Enum.SizeConstraint.RelativeXX
		p.Size = taille
		p.ZIndex = z
		p.Parent = cadre
		return p
	end
	local function large(l: number, h: number): UDim2 -- deux côtés en fraction de la largeur
		return UDim2.fromScale(l / L, h / L)
	end
	-- poutres
	piece("PoutreHaut", {2, 200, 1000, 47}, 0.5, 0, L / 2, -10, large(1026, 40), 5)
	piece("PoutreBas", {2, 254, 1000, 47}, 0.5, 1, L / 2, H + 6, large(1026, 40), 5)
	for _, s in {0, 1} do
		local poutre = piece("PoutreCote", {2 + 50 * s, 310, 41, 630}, s, 0.5, if s == 0 then -6 else L + 6, H / 2, UDim2.fromScale(35 / L, 0.82), 5)
		poutre.SizeConstraint = Enum.SizeConstraint.RelativeXY -- suit la hauteur de la fenêtre
	end
	-- ferrures des coins
	for i, c in {{0, 0}, {1, 0}, {0, 1}, {1, 1}} do
		piece("Coin", {110 + (i - 1) * 140, 310, 134, 134}, c[1], c[2], if c[1] == 0 then -9 else L + 9,
			if c[2] == 0 then -32 else H + 28, large(115, 115), 13)
	end
	-- cristaux du haut calés contre la planche du titre (leur base est cachée par la poutre), ceux du bas tenus par leur ferrure
	for _, s in {0, 1} do
		piece("CristauxHaut", {110 + s * 290, 460, 274, 168}, s, 0, if s == 0 then 169 else L - 169, -78, large(175, 107), 4)
		piece("CristauxBas", {310 - s * 200, 650, 184, 160}, s, 1, if s == 0 then 62 else L - 62, H + 18, large(92, 80), 14)
	end
	-- planche violette et titre courbé (case de 975 x 192)
	local planche = piece("Planche", {2, 2, 975, 192}, 0.5, 0, L / 2, -52, large(624, 123), 22)
	local titre = UI.texte({Name = "Titre", Text = "Boutique", Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromScale(322 / 975, 96 / 192),
		ZIndex = 24, Parent = planche}, 60)
	CadreBoutique.dorer(titre)
	local cerne = Instance.new("UIStroke")
	cerne.Thickness = 3.5
	cerne.Color = Color3.fromRGB(38, 14, 6)
	cerne.Parent = titre
	UI.courber(titre, 322, 96, 6, 71)
	return planche
end

-- Fond en planches de bois sombre, derrière tout le contenu de la fenêtre (recadré selon sa forme, jamais étiré)
function CadreBoutique.fond(fenetre: GuiObject)
	local b = Instance.new("ImageLabel")
	b.Name = "FondBois"
	b.Image = BOIS
	b.BackgroundTransparency = 1
	b.ScaleType = Enum.ScaleType.Crop
	b.Size = UDim2.fromScale(1, 1)
	b.ZIndex = fenetre.ZIndex
	b.Parent = fenetre
	local arrondi = fenetre:FindFirstChildOfClass("UICorner")
	if arrondi then
		arrondi:Clone().Parent = b
	end
end

-- Motif or et améthyste de chaque côté d'un titre de rubrique : entier si la place le permet, sinon la première volute,
-- sinon la seule améthyste (titres longs sur téléphone). {place minimale en pixels, largeur dans l'image, largeur affichée}
local MOTIFS = {{120, 800, 200}, {44, 420, 84}, {18, 140, 24}}

local function motifs(tete: Frame, planche: ImageLabel)
	local vues: {ImageLabel} = {}
	for c = 1, 2 do -- 1 = à droite du titre, 2 = à gauche (bande du bas, en miroir)
		local m = Instance.new("ImageLabel")
		m.Name = "Motif"
		m.Image = MOTIF
		m.BackgroundTransparency = 1
		m.AnchorPoint = Vector2.new(c - 1, 0.5)
		m.ZIndex = 4
		m.Parent = tete
		vues[c] = m
	end
	local function ajuster()
		local echelle = planche.AbsoluteSize.X / math.max(planche.Size.X.Offset, 1)
		if echelle <= 0 then return end
		local place = (tete.AbsoluteSize.X - planche.AbsoluteSize.X) / 2 / echelle - 14
		local choix = nil
		for _, m in MOTIFS do
			if place >= m[1] then
				choix = m
				break
			end
		end
		for c, v in vues do
			v.Visible = choix ~= nil
			if choix then
				local l = math.min(choix[3], place)
				v.ImageRectOffset = Vector2.new(if c == 1 then 0 else 800 - choix[2], (c - 1) * 200)
				v.ImageRectSize = Vector2.new(choix[2], 200)
				v.Size = UDim2.fromOffset(l, l * 200 / choix[2])
				v.Position = UDim2.new(0.5, (planche.Size.X.Offset / 2 + 8) * (if c == 1 then 1 else -1), 0.5, 0)
			end
		end
	end
	tete:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)
	planche:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)
	ajuster()
end

-- Petite planche violette derrière un titre de rubrique ; sa largeur suit le texte affiché (français ou anglais)
function CadreBoutique.rubrique(tete: Frame, titre: TextLabel)
	local HAUTEUR = 54
	local p = Instance.new("ImageLabel")
	p.Name = "Planche"
	p.Image = CadreBoutique.IMAGE
	p.ImageRectOffset, p.ImageRectSize = Vector2.new(110, 830), Vector2.new(544, 100)
	p.ScaleType = Enum.ScaleType.Slice
	p.SliceCenter = Rect.new(64, 34, 480, 66)
	p.SliceScale = HAUTEUR / 100
	p.BackgroundTransparency = 1
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromScale(0.5, 0.5)
	p.ZIndex = 4
	p.Parent = tete
	local function ajuster()
		p.Size = UDim2.fromOffset(math.max(titre.TextBounds.X + 104, 220), HAUTEUR)
	end
	titre:GetPropertyChangedSignal("TextBounds"):Connect(ajuster)
	ajuster()
	motifs(tete, p)
end

return CadreBoutique
