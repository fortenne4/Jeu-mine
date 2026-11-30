-- Style des boutiques · MODULE CLIENT (30/11)
-- Habillage « Gloire des mineurs » des deux boutiques (pioches de Liesel, boutique Robux) : cadre ornementé (équerres
-- dorées, gemmes, rivets, liseré biseauté), ombre portée, rubans de titre, socles lumineux, reflets qui balaient,
-- pluie de pièces. Uniquement des Frames / UIGradient / UIStroke / UICorner : aucune image importée.
-- Les icônes (pièce, cadenas, coche, couronne…) viennent d'IconesCarnet : rien n'est redessiné ici.
--
-- StyleBoutique.TITRE / CORPS                         → LuckiestGuy (titres, prix) / FredokaOne (texte), comme le carnet
-- StyleBoutique.polices(racine)                       → convertit les polices d'un arbre, et de ce qui s'y ajoute ensuite
-- StyleBoutique.liseret(parent, props?, epaisseur?, arrondi?) → liseré doré biseauté + filet gravé (cadre transparent)
-- StyleBoutique.coins(parent, taille, z)              → équerres dorées aux 4 coins (gemme rouge, rivets d'or)
-- StyleBoutique.ombreFille(cadre, arrondi)            → ombre portée douce sous un cadre SANS fond (enfants en ZIndex 0)
-- StyleBoutique.ombreSuivie(cible, conteneur, z, arrondi) → ombre portée posée à côté d'un cadre opaque, qui le suit
-- StyleBoutique.reflet(cible, boucles?, opts?)        → bande de lumière qui balaie (UIGradient.Offset) ; boucles = en pause fenêtre fermée
-- StyleBoutique.ruban(parent, props, texte, couleur, tailleTexte?, texteOr?) → ruban à queues d'aronde ; renvoie ruban, bande, texte
-- StyleBoutique.socle(parent, z, boucles?)            → socle de pierre cerclé d'or, halo et faisceau ; .teinter(couleur)
-- StyleBoutique.pluiePieces(parent, centre, n?, z?)   → gerbe de pièces d'or qui jaillissent puis retombent
-- StyleBoutique.icone(parent, props)                  → emplacement carré : une icône IconesCarnet à la fois (créées à la demande)

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))

local creer = UI.creer
local forme, triangle = IconesCarnet.forme, IconesCarnet.triangle

local StyleBoutique = {}

StyleBoutique.TITRE = Enum.Font.LuckiestGuy
StyleBoutique.CORPS = Enum.Font.FredokaOne

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local ENCRE = StyleGloire.ENCRE
local BRUN = Color3.fromRGB(56, 26, 6)

local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function kp(t: number, v: number): NumberSequenceKeypoint
	return NumberSequenceKeypoint.new(t, v)
end
local function ck(t: number, c: Color3): ColorSequenceKeypoint
	return ColorSequenceKeypoint.new(t, c)
end
local function orDegrade(rotation: number?): UIGradient
	return creer("UIGradient", {Rotation = rotation or 60, Color = ColorSequence.new({ck(0, Color3.fromRGB(255, 246, 170)),
		ck(0.35, Color3.fromRGB(255, 208, 50)), ck(0.7, Color3.fromRGB(246, 168, 28)), ck(1, Color3.fromRGB(176, 96, 14))})})
end

-- ================= Polices =================
local CONVERSION = {
	[Enum.Font.Fantasy] = StyleBoutique.TITRE,
	[Enum.Font.GothamBlack] = StyleBoutique.TITRE,
	[Enum.Font.GothamBold] = StyleBoutique.CORPS,
	[Enum.Font.Gotham] = StyleBoutique.CORPS,
	[Enum.Font.GothamMedium] = StyleBoutique.CORPS,
	[Enum.Font.Merriweather] = StyleBoutique.CORPS,
}
local function convertir(d: Instance)
	if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
		local f = CONVERSION[(d :: any).Font]
		if f then
			(d :: any).Font = f
		end
	end
end
function StyleBoutique.polices(racine: Instance): RBXScriptConnection
	convertir(racine)
	for _, d in racine:GetDescendants() do
		convertir(d)
	end
	return racine.DescendantAdded:Connect(convertir)
end

-- ================= Cadre ornementé =================
-- Liseré doré biseauté (à l'intérieur d'un cadre) doublé d'un filet sombre gravé juste dedans
function StyleBoutique.liseret(parent: Instance, props: {[string]: any}?, epaisseur: number?, arrondi: number?): Frame
	local p = props or {}
	local e = epaisseur or 2.5
	p.Name = p.Name or "Liseret"
	p.AnchorPoint = p.AnchorPoint or Vector2.new(0.5, 0.5)
	p.Position = p.Position or UDim2.fromScale(0.5, 0.5)
	p.Size = p.Size or UDim2.new(1, -8, 1, -8)
	p.BackgroundTransparency = 1
	p.Parent = parent
	local f = creer("Frame", p, {coin(arrondi or 0.03)})
	StyleGloire.cadreOr(f, e)
	creer("Frame", {Name = "Filet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -2 * e - 2, 1, -2 * e - 2), BackgroundTransparency = 1, ZIndex = f.ZIndex, Parent = f},
		{coin(arrondi or 0.03), trait(ENCRE, 1.5, 0.35)})
	return f
end

-- Équerres dorées aux quatre coins : deux barres biseautées, embouts ronds (rivets d'or), gemme rouge taillée au coin
function StyleBoutique.coins(parent: Instance, taille: number, z: number, couleurGemme: Color3?): {Frame}
	local res = {}
	local ep = math.max(5, math.floor(taille * 0.2))
	local gemme = couleurGemme or Color3.fromRGB(235, 50, 60)
	for _, c in {{0, 0}, {1, 0}, {0, 1}, {1, 1}} do
		local ax, ay = c[1], c[2]
		local sx, sy = if ax == 0 then 1 else -1, if ay == 0 then 1 else -1
		local e = creer("Frame", {Name = "Equerre", AnchorPoint = Vector2.new(ax, ay),
			Position = UDim2.new(ax, -sx * math.floor(taille * 0.16), ay, -sy * math.floor(taille * 0.16)),
			Size = UDim2.fromOffset(taille, taille), BackgroundTransparency = 1, ZIndex = z, Parent = parent})
		local function barre(taille2: UDim2)
			local b = creer("Frame", {AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay), Size = taille2,
				BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = z, Parent = e}, {coin(0.35), trait(ENCRE, 1.5)})
			StyleGloire.biseau(b, if taille2.X.Offset > taille2.Y.Offset then 90 else 0)
		end
		barre(UDim2.fromOffset(taille, ep))
		barre(UDim2.fromOffset(ep, taille))
		-- embouts : rivets d'or au bout des barres
		for _, pos in {UDim2.new(1 - ax, -sx * ep * 0.5, ay, sy * ep * 0.5), UDim2.new(ax, sx * ep * 0.5, 1 - ay, -sy * ep * 0.5)} do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(ep * 1.5, ep * 1.5),
				BackgroundColor3 = BLANC, ZIndex = z + 1, Parent = e}, {coin(0.5), trait(ENCRE, 1.5), orDegrade(45)})
		end
		-- gemme taillée sur le coin (losange bombé + éclat)
		local g = creer("Frame", {Name = "Gemme", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(ax, sx * ep * 0.55, ay, sy * ep * 0.55),
			Size = UDim2.fromOffset(ep * 2.1, ep * 2.1), Rotation = 45, BackgroundColor3 = gemme, ZIndex = z + 2, Parent = e},
			{coin(0.18), trait(ENCRE, 2), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ck(0, BLANC),
				ck(0.45, Color3.fromRGB(230, 230, 230)), ck(1, Color3.fromRGB(110, 110, 110))})})})
		forme(g, 0.32, 0.32, 0.3, 0.3, BLANC, z + 3, {coin(0.5)}).BackgroundTransparency = 0.25
		-- monture dorée autour de la gemme
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = g.Position, Size = UDim2.fromOffset(ep * 2.7, ep * 2.7), Rotation = 45,
			BackgroundColor3 = BLANC, ZIndex = z + 1, Parent = e}, {coin(0.2), trait(ENCRE, 1.5), orDegrade(45)})
		table.insert(res, e)
	end
	return res
end

-- ================= Ombres portées =================
local COUCHES_OMBRE = {{3, 0.55}, {9, 0.72}, {18, 0.86}}

function StyleBoutique.ombreFille(cadre: Instance, arrondi: number?)
	for _, c in COUCHES_OMBRE do
		creer("Frame", {Name = "OmbrePortee", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, c[1]),
			Size = UDim2.new(1, c[1] * 2, 1, c[1] * 2), BackgroundColor3 = NOIR, BackgroundTransparency = c[2], BorderSizePixel = 0,
			ZIndex = 0, Parent = cadre}, {coin(arrondi or 0.04)})
	end
end

-- Pour un cadre opaque (une ombre enfant passerait devant) : l'ombre est posée dans le conteneur et suit le cadre
function StyleBoutique.ombreSuivie(cible: GuiObject, conteneur: GuiObject, z: number, arrondi: number?): Frame
	local hote = creer("Frame", {Name = "OmbrePortee", BackgroundTransparency = 1, ZIndex = z, Parent = conteneur})
	for _, c in COUCHES_OMBRE do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, c[1] + 2),
			Size = UDim2.new(1, c[1] * 2, 1, c[1] * 2), BackgroundColor3 = NOIR, BackgroundTransparency = c[2], BorderSizePixel = 0,
			ZIndex = z, Parent = hote}, {coin(arrondi or 0.03)})
	end
	local function suivre()
		local base = conteneur.AbsolutePosition
		hote.Position = UDim2.fromOffset(cible.AbsolutePosition.X - base.X, cible.AbsolutePosition.Y - base.Y)
		hote.Size = UDim2.fromOffset(cible.AbsoluteSize.X, cible.AbsoluteSize.Y)
	end
	cible:GetPropertyChangedSignal("AbsolutePosition"):Connect(suivre)
	cible:GetPropertyChangedSignal("AbsoluteSize"):Connect(suivre)
	suivre()
	return hote
end

-- ================= Reflet qui balaie =================
-- opts : z, arrondi, rotation, force (opacité au cœur), duree, pause
function StyleBoutique.reflet(cible: Instance, boucles: {Tween}?, opts: {[string]: any}?): (Frame, Tween)
	local o = opts or {}
	local f = creer("Frame", {Name = "Reflet", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BorderSizePixel = 0,
		ZIndex = o.z or 10, Parent = cible}, {coin(o.arrondi or 0.1)})
	local force = o.force or 0.5
	local g = creer("UIGradient", {Rotation = o.rotation or 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		kp(0, 1), kp(0.38, 1), kp(0.47, 1 - force * 0.5), kp(0.5, 1 - force), kp(0.53, 1 - force * 0.5), kp(0.62, 1), kp(1, 1)}), Parent = f})
	local t = TweenService:Create(g, TweenInfo.new(o.duree or 1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, o.pause or 2.4),
		{Offset = Vector2.new(1, 0)})
	if boucles then
		table.insert(boucles, t)
	else
		t:Play()
	end
	return f, t
end

-- ================= Ruban de titre =================
function StyleBoutique.ruban(parent: Instance, props: {[string]: any}, txt: string, couleur: Color3, tailleTexte: number?,
	texteOr: boolean?): (Frame, Frame, TextLabel)
	local z = props.ZIndex or 5
	props.BackgroundTransparency = 1
	props.Parent = parent
	local r = creer("Frame", props)
	local fonce = couleur:Lerp(NOIR, 0.38)
	-- queues d'aronde (derrière, un peu plus bas que la bande)
	for _, s in {0, 1} do
		local q = creer("Frame", {Name = "Queue", AnchorPoint = Vector2.new(s, 0), Position = UDim2.fromScale(s, 0.3), Size = UDim2.fromScale(0.2, 0.7),
			BackgroundTransparency = 1, ZIndex = z, Parent = r})
		forme(q, if s == 0 then 0.6 else 0.4, 0.5, 0.8, 1, fonce, z, {creer("UIGradient", {Rotation = 90,
			Color = ColorSequence.new(Color3.fromRGB(235, 235, 235), Color3.fromRGB(140, 140, 140))})})
		local xN = if s == 0 then 0.1 else 0.9
		triangle(q, xN, 0.25, 0.2, 0.5, fonce, z, if s == 0 then "hd" else "hg")
		triangle(q, xN, 0.75, 0.2, 0.5, fonce:Lerp(NOIR, 0.15), z, if s == 0 then "bd" else "bg")
		-- pli sombre entre la queue et la bande
		triangle(q, if s == 0 then 0.92 else 0.08, 0.12, 0.16, 0.24, fonce:Lerp(NOIR, 0.5), z, if s == 0 then "hg" else "hd")
	end
	local bande = creer("Frame", {Name = "Bande", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.8, 0.8),
		BackgroundColor3 = couleur, ZIndex = z + 1, Parent = r}, {coin(0.22), trait(ENCRE, 2.5), creer("UIGradient", {Rotation = 90,
		Color = ColorSequence.new({ck(0, BLANC), ck(0.5, Color3.fromRGB(222, 222, 222)), ck(1, Color3.fromRGB(140, 140, 140))})})})
	-- coutures dorées
	for _, y in {0.15, 0.85} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(0.93, 0, 0, 2),
			BackgroundColor3 = StyleGloire.OR_CLAIR, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = z + 2, Parent = bande})
	end
	local l = creer("TextLabel", {Name = "Texte", Text = txt, Font = StyleBoutique.TITRE, TextScaled = true, TextColor3 = BLANC,
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.86, 0.62),
		ZIndex = z + 3, Parent = bande}, {creer("UITextSizeConstraint", {MaxTextSize = tailleTexte or 30, MinTextSize = 8}),
		creer("UIStroke", {Thickness = 2.5, Color = ENCRE})})
	if texteOr ~= false then
		StyleGloire.biseau(l)
	end
	return r, bande, l
end

-- ================= Socle lumineux =================
export type Socle = {cadre: Frame, teinter: (Color3) -> ()}
function StyleBoutique.socle(parent: Instance, z: number, boucles: {Tween}?, props: {[string]: any}?): Socle
	local p = props or {}
	local s = creer("Frame", {Name = "Socle", AnchorPoint = p.AnchorPoint or Vector2.new(0.5, 1), Position = p.Position or UDim2.fromScale(0.5, 0.97),
		Size = p.Size or UDim2.fromScale(0.74, 0.2), BackgroundTransparency = 1, ZIndex = z, Parent = parent})
	-- faisceau de lumière qui monte du plateau
	local faisceau = creer("Frame", {Name = "Faisceau", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.6, 3.2), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = z, Parent = s},
		{coin(0.5), creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({kp(0, 1), kp(0.55, 0.9), kp(1, 0.55)})})})
	-- halo au sol
	local halo = creer("Frame", {Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.35, 1.5), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = z, Parent = s},
		{coin(0.5), creer("UIGradient", {Transparency = NumberSequence.new({kp(0, 1), kp(0.5, 0.45), kp(1, 1)})})})
	-- pierre (tranche) puis anneau d'or, plateau teinté et lueur
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromScale(0.86, 0.52),
		BackgroundColor3 = Color3.fromRGB(70, 58, 52), ZIndex = z, Parent = s}, {coin(0.5), trait(ENCRE, 2),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(200, 190, 180), Color3.fromRGB(60, 50, 46))})})
	local anneau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.84, 0.44),
		BackgroundColor3 = BLANC, ZIndex = z, Parent = s}, {coin(0.5), trait(ENCRE, 1.5)})
	StyleGloire.biseau(anneau, 90)
	local plateau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.7, 0.3),
		BackgroundColor3 = BLANC, ZIndex = z, Parent = s}, {coin(0.5), creer("UIGradient", {Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(110, 110, 110), Color3.fromRGB(230, 230, 230))})})
	local lueur = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.46, 0.16),
		BackgroundColor3 = BLANC, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = z, Parent = s}, {coin(0.5)})
	if boucles then
		table.insert(boucles, TweenService:Create(halo, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{Size = UDim2.fromScale(1.55, 1.75)}))
		table.insert(boucles, TweenService:Create(lueur, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{BackgroundTransparency = 0.7}))
	end
	local function teinter(c: Color3)
		halo.BackgroundColor3 = c
		faisceau.BackgroundColor3 = c:Lerp(BLANC, 0.35)
		plateau.BackgroundColor3 = c:Lerp(NOIR, 0.2)
		lueur.BackgroundColor3 = c:Lerp(BLANC, 0.6)
	end
	teinter(StyleGloire.OR_MOYEN)
	return {cadre = s, teinter = teinter}
end

-- ================= Pluie de pièces =================
function StyleBoutique.pluiePieces(parent: Instance, centre: Vector2, n: number?, z: number?)
	local zz = z or 30
	for _ = 1, n or 18 do
		local t = 0.03 + math.random() * 0.03
		local p = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(centre.X, centre.Y), Size = UDim2.fromScale(t, t),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = BLANC, Rotation = math.random(0, 360), ZIndex = zz, Parent = parent},
			{coin(0.5), trait(BRUN, 1.5), orDegrade(50)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62),
			BackgroundTransparency = 1, ZIndex = zz, Parent = p}, {coin(0.5), trait(Color3.fromRGB(176, 96, 14), 1.2, 0.1)})
		forme(p, 0.34, 0.3, 0.3, 0.14, BLANC, zz, {coin(0.5)}, -40).BackgroundTransparency = 0.2
		local dx = (math.random() - 0.5) * 0.7
		local haut = 0.18 + math.random() * 0.28
		local montee = TweenService:Create(p, TweenInfo.new(0.3 + math.random() * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Position = UDim2.fromScale(centre.X + dx * 0.5, centre.Y - haut), Rotation = p.Rotation + math.random(-180, 180)})
		montee.Completed:Connect(function()
			TweenService:Create(p, TweenInfo.new(0.55 + math.random() * 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromScale(centre.X + dx, centre.Y + 0.3 + math.random() * 0.2), Size = UDim2.fromScale(t * 0.25, t * 0.25),
				Rotation = p.Rotation + math.random(-240, 240)}):Play()
		end)
		montee:Play()
		Debris:AddItem(p, 1.4)
	end
end

-- ================= Emplacement d'icône =================
-- Une icône IconesCarnet visible à la fois ; chaque dessin est construit la première fois qu'on le demande, puis gardé.
export type Emplacement = {cadre: Frame, montrer: (string?) -> ()}
function StyleBoutique.icone(parent: Instance, props: {[string]: any}): Emplacement
	props.BackgroundTransparency = 1
	props.Parent = parent
	local cadre = creer("Frame", props, {creer("UIAspectRatioConstraint", {AspectRatio = 1})})
	local cache: {[string]: Frame} = {}
	local courant: string? = nil
	local function montrer(nom: string?)
		if nom == courant then
			return
		end
		courant = nom
		if nom and not cache[nom] then
			local f = (IconesCarnet :: any)[nom]
			if type(f) == "function" then
				cache[nom] = f(cadre)
			end
		end
		for k, v in cache do
			v.Visible = k == nom
		end
	end
	return {cadre = cadre, montrer = montrer}
end

return StyleBoutique
