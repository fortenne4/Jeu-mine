-- Icônes dessinées du carnet · MODULE CLIENT
-- Logos des récompenses faits uniquement de Frames (UICorner, UIGradient, UIStroke) : aucune image importée, donc
-- visibles par tous les collaborateurs. Chaque fonction dessine dans un cadre carré (coordonnées en échelle 0..1).
-- Les triangles sont des rectangles coupés en diagonale par un UIGradient de transparence (net, sans image).
--
-- IconesCarnet.piece(parent)              → pièce d'or « jeu mobile » : tranche, crans, plateau bombé, pioche en relief, reflets
-- IconesCarnet.tas(parent, taille)        → tas de pièces (taille 1 petit, 2 moyen, 3 trésor)
-- IconesCarnet.gemme(parent, couleur)     → cristal taillé à facettes (repli des minerais sans modèle 3D)
-- IconesCarnet.eclair(parent)             → vente ×2 : médaillon violet, éclair, sablier, bandeau « ×2 »
-- IconesCarnet.enclume(parent)            → remise à neuf : enclume, marteau, étincelles, badge vert
-- IconesCarnet.cadenas(parent)            → cadenas : anse d'acier, corps de laiton riveté, serrure, reflet
-- IconesCarnet.coche(parent)              → sceau : anneau d'or, gemme verte, coche cernée
-- IconesCarnet.couronne(parent)           → couronne : velours, pointes, perles, gemmes
-- IconesCarnet.etincelle(parent, pos, t)  → étoile à 4 branches (scintillement)
-- IconesCarnet.boite(parent, props?)      → cadre carré transparent prêt à recevoir un dessin
-- IconesCarnet.forme / triangle           → primitives (réutilisables par le carnet)

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local creer = UI.creer

local IconesCarnet = {}

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local BRUN = Color3.fromRGB(56, 26, 6)
local OR_CLAIR = Color3.fromRGB(255, 246, 170)
local OR_VIF = Color3.fromRGB(255, 208, 50)
local OR_MOYEN = Color3.fromRGB(246, 168, 28)
local OR_SOMBRE = Color3.fromRGB(176, 96, 14)
local OR_TRANCHE = Color3.fromRGB(196, 104, 14)
IconesCarnet.POLICE = Enum.Font.LuckiestGuy

local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function degrade(cles: {{any}}, rotation: number?): UIGradient
	local k = {}
	for _, c in cles do
		table.insert(k, ColorSequenceKeypoint.new(c[1], c[2]))
	end
	return creer("UIGradient", {Rotation = rotation or 90, Color = ColorSequence.new(k)})
end
local function bombe(rotation: number?): UIGradient -- relief « métal bombé » (multiplie la couleur du fond)
	return degrade({{0, BLANC}, {0.5, Color3.fromRGB(222, 222, 222)}, {1, Color3.fromRGB(120, 120, 120)}}, rotation or 60)
end
local function orDegrade(rotation: number?): UIGradient
	return degrade({{0, OR_CLAIR}, {0.35, OR_VIF}, {0.7, OR_MOYEN}, {1, OR_SOMBRE}}, rotation or 60)
end

-- Forme élémentaire : centre (x, y), taille (l, h), couleur, ordre d'affichage z
local function forme(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3, z: number, enfants: {Instance}?,
	rotation: number?): Frame
	return creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(l, h),
		Rotation = rotation or 0, BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = z, Parent = parent}, enfants)
end
IconesCarnet.forme = forme
local function transparent(f: Frame): Frame
	f.BackgroundTransparency = 1
	return f
end

-- Triangle rectangle : le rectangle (centre x, y ; taille l, h) coupé en diagonale. `garde` = coin conservé :
-- "bd" bas-droite, "hg" haut-gauche (coupe montante), "bg" bas-gauche, "hd" haut-droite (coupe descendante).
-- clair / sombre : dégradé de couleur facultatif (lumière d'un côté de la pente)
local COUPES = {bd = {45, false}, hg = {45, true}, bg = {135, false}, hd = {135, true}}
local function triangle(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3, z: number, garde: string,
	clair: Color3?, sombre: Color3?): Frame
	local c = COUPES[garde]
	local f = forme(parent, x, y, l, h, couleur, z)
	local a, b = if c[2] then 0 else 1, if c[2] then 1 else 0
	creer("UIGradient", {Rotation = c[1], Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.497, a),
		NumberSequenceKeypoint.new(0.503, b), NumberSequenceKeypoint.new(1, b)}),
		Color = if clair then ColorSequence.new(clair, sombre or clair) else ColorSequence.new(BLANC), Parent = f})
	return f
end
IconesCarnet.triangle = triangle

-- Triangle isocèle pointe en haut (ou en bas) : deux triangles rectangles accolés
local function pointe(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3, z: number, versLeBas: boolean?,
	clair: Color3?, sombre: Color3?)
	triangle(parent, x - l / 4, y, l / 2, h, couleur, z, if versLeBas then "hd" else "bd", clair, sombre)
	triangle(parent, x + l / 4, y, l / 2, h, couleur, z, if versLeBas then "hg" else "bg", clair, sombre)
end
IconesCarnet.pointe = pointe

-- Cadre carré transparent (le dessin garde ses proportions quelle que soit la place disponible)
function IconesCarnet.boite(parent: Instance, props: {[string]: any}?): Frame
	local p = props or {}
	p.BackgroundTransparency = 1
	p.Size = p.Size or UDim2.fromScale(1, 1)
	p.AnchorPoint = p.AnchorPoint or Vector2.new(0.5, 0.5)
	p.Position = p.Position or UDim2.fromScale(0.5, 0.5)
	p.Parent = parent
	return creer("Frame", p, {creer("UIAspectRatioConstraint", {AspectRatio = 1})})
end

-- Ombre douce au sol
local function ombreSol(b: Instance, x: number, y: number, l: number, z: number)
	local o = forme(b, x, y, l, l * 0.22, NOIR, z, {coin(0.5)})
	o.BackgroundTransparency = 0.55
	creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1)}), Parent = o})
end

-- Étoile à 4 branches (deux branches fines croisées + cœur blanc)
function IconesCarnet.etincelle(parent: Instance, pos: UDim2, taille: number, z: number?, couleur: Color3?): Frame
	local zz = z or 6
	local e = creer("Frame", {Name = "Etincelle", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromScale(taille, taille),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = zz, Parent = parent})
	local c = couleur or Color3.fromRGB(255, 250, 220)
	for _, t in {{0.18, 1}, {1, 0.18}} do
		forme(e, 0.5, 0.5, t[1], t[2], c, zz, {coin(0.5), creer("UIGradient", {Rotation = if t[1] > t[2] then 0 else 90,
			Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.9)})})})
	end
	forme(e, 0.5, 0.5, 0.3, 0.3, BLANC, zz, {coin(0.15)}, 45)
	return e
end

-- Pioche en relief (lumière décalée puis creux sombre)
local function pioche(b: Instance, cx: number, cy: number, t: number, encre: Color3, lumiere: Color3, z: number)
	for k, c in {lumiere, encre} do
		local d = if k == 1 then t * 0.035 else 0
		forme(b, cx + d, cy + 0.04 * t + d, 0.08 * t, 0.46 * t, c, z + k, {coin(0.5)}, 40)
		forme(b, cx - 0.05 * t + d, cy - 0.11 * t + d, 0.48 * t, 0.09 * t, c, z + k, {coin(0.5)}, -36)
		forme(b, cx - 0.05 * t + d, cy - 0.11 * t + d, 0.13 * t, 0.13 * t, c, z + k, {coin(0.3)}, 45)
	end
end

-- Pièce d'or « jeu mobile » : ombre, tranche épaisse, bord cranté, cuvette, plateau bombé, pioche, croissant de lumière
local function piece(b: Instance, cx: number, cy: number, t: number, z: number)
	ombreSol(b, cx + 0.02 * t, cy + 0.5 * t, 0.86 * t, z)
	forme(b, cx, cy + 0.08 * t, 0.92 * t, 0.92 * t, OR_TRANCHE, z + 1, {coin(0.5), trait(BRUN, 2.5),
		degrade({{0, Color3.fromRGB(255, 180, 60)}, {1, Color3.fromRGB(130, 60, 10)}}, 0)})
	for i = -3, 3 do -- cannelures de la tranche
		forme(b, cx + i * 0.11 * t, cy + 0.47 * t - math.abs(i) * 0.018 * t, 0.024 * t, 0.07 * t, BRUN, z + 2).BackgroundTransparency = 0.5
	end
	forme(b, cx, cy, 0.92 * t, 0.92 * t, BLANC, z + 3, {coin(0.5), trait(BRUN, 2.5), orDegrade(50)})
	for k = 0, 15 do -- crans du bord
		local a = k / 16 * math.pi * 2
		forme(b, cx + math.cos(a) * 0.39 * t, cy + math.sin(a) * 0.39 * t, 0.045 * t, 0.045 * t, OR_SOMBRE, z + 4, {coin(0.5)}).BackgroundTransparency = 0.35
	end
	-- cuvette (ombre en haut à gauche) puis plateau bombé
	forme(b, cx, cy, 0.68 * t, 0.68 * t, BLANC, z + 5, {coin(0.5), trait(OR_SOMBRE, 2, 0.1),
		degrade({{0, Color3.fromRGB(214, 130, 20)}, {0.5, OR_VIF}, {1, OR_CLAIR}}, 50)})
	forme(b, cx, cy, 0.56 * t, 0.56 * t, BLANC, z + 6, {coin(0.5), orDegrade(50)})
	pioche(b, cx, cy, t * 0.95, Color3.fromRGB(170, 90, 10), Color3.fromRGB(255, 250, 210), z + 7)
	-- croissant de lumière et éclats
	forme(b, cx - 0.2 * t, cy - 0.25 * t, 0.36 * t, 0.12 * t, BLANC, z + 10, {coin(0.5)}, -40).BackgroundTransparency = 0.2
	forme(b, cx - 0.33 * t, cy - 0.06 * t, 0.07 * t, 0.07 * t, BLANC, z + 10, {coin(0.5)}).BackgroundTransparency = 0.3
	forme(b, cx + 0.25 * t, cy + 0.25 * t, 0.16 * t, 0.06 * t, BLANC, z + 10, {coin(0.5)}, -40).BackgroundTransparency = 0.6
end

function IconesCarnet.pieceDessinee(parent: Instance): Frame
	local b = IconesCarnet.boite(parent)
	piece(b, 0.5, 0.45, 0.98, 2)
	IconesCarnet.etincelle(b, UDim2.fromScale(0.84, 0.14), 0.3, 20)
	IconesCarnet.etincelle(b, UDim2.fromScale(0.12, 0.7), 0.16, 20)
	return b
end

-- Pièce couchée (ellipse avec tranche) pour les piles
local function pieceCouchee(b: Instance, cx: number, cy: number, l: number, z: number)
	forme(b, cx, cy + 0.04 * l, l, l * 0.32, OR_TRANCHE, z, {coin(0.5), trait(BRUN, 1.6)})
	forme(b, cx, cy, l, l * 0.3, BLANC, z + 1, {coin(0.5), trait(BRUN, 1.6), orDegrade(20)})
	forme(b, cx, cy, l * 0.66, l * 0.18, OR_SOMBRE, z + 2, {coin(0.5)}).BackgroundTransparency = 0.6
	forme(b, cx - l * 0.2, cy - l * 0.05, l * 0.3, l * 0.06, BLANC, z + 3, {coin(0.5)}).BackgroundTransparency = 0.3
end

local function pile(b: Instance, cx: number, basY: number, n: number, l: number, z: number)
	for i = 0, n - 1 do
		pieceCouchee(b, cx + (if i % 2 == 0 then 0 else 0.014), basY - i * 0.062, l, z + i * 4)
	end
end

-- Tas de pièces : 1 = pile + pièce debout, 2 = deux piles, 3 = trésor (monticule, trois piles, deux pièces, étincelles)
function IconesCarnet.tasDessine(parent: Instance, taille: number): Frame
	local b = IconesCarnet.boite(parent)
	if taille <= 1 then
		ombreSol(b, 0.5, 0.92, 0.9, 1)
		pile(b, 0.32, 0.84, 4, 0.44, 2)
		piece(b, 0.64, 0.54, 0.64, 40)
		IconesCarnet.etincelle(b, UDim2.fromScale(0.88, 0.18), 0.26, 70)
	elseif taille == 2 then
		ombreSol(b, 0.5, 0.93, 1, 1)
		pile(b, 0.24, 0.86, 5, 0.4, 2)
		pile(b, 0.76, 0.88, 3, 0.4, 2)
		piece(b, 0.5, 0.5, 0.64, 40)
		IconesCarnet.etincelle(b, UDim2.fromScale(0.14, 0.26), 0.22, 70)
		IconesCarnet.etincelle(b, UDim2.fromScale(0.88, 0.16), 0.3, 70)
	else
		ombreSol(b, 0.5, 0.95, 1.05, 1)
		forme(b, 0.5, 0.86, 1, 0.24, OR_TRANCHE, 2, {coin(0.5), trait(BRUN, 2)})
		forme(b, 0.5, 0.83, 0.96, 0.22, BLANC, 3, {coin(0.5), orDegrade(90)})
		for k = 0, 6 do -- pièces en vrac sur le monticule
			forme(b, 0.14 + k * 0.12, 0.8 + (k % 2) * 0.05, 0.14, 0.06, OR_CLAIR, 4, {coin(0.5), trait(OR_SOMBRE, 1)})
		end
		pile(b, 0.18, 0.8, 5, 0.34, 5)
		pile(b, 0.82, 0.8, 6, 0.34, 5)
		pile(b, 0.5, 0.88, 3, 0.36, 5)
		piece(b, 0.34, 0.5, 0.5, 40)
		piece(b, 0.62, 0.42, 0.58, 60)
		IconesCarnet.etincelle(b, UDim2.fromScale(0.1, 0.26), 0.22, 90)
		IconesCarnet.etincelle(b, UDim2.fromScale(0.9, 0.12), 0.3, 90)
		IconesCarnet.etincelle(b, UDim2.fromScale(0.86, 0.62), 0.18, 90)
	end
	return b
end

-- Cristal taillé : table, couronne à facettes, pavillon en pointe, reflets
function IconesCarnet.gemme(parent: Instance, couleur: Color3?): Frame
	local b = IconesCarnet.boite(parent)
	local c = couleur or Color3.fromRGB(120, 205, 255)
	local clair, sombre, tres = c:Lerp(BLANC, 0.55), c:Lerp(NOIR, 0.3), c:Lerp(NOIR, 0.55)
	ombreSol(b, 0.5, 0.92, 0.7, 1)
	-- contour sombre (même silhouette, un peu plus grande)
	forme(b, 0.5, 0.36, 0.64, 0.2, tres, 2)
	triangle(b, 0.135, 0.36, 0.11, 0.2, tres, 2, "bd")
	triangle(b, 0.865, 0.36, 0.11, 0.2, tres, 2, "bg")
	pointe(b, 0.5, 0.68, 0.9, 0.46, tres, 2, true)
	-- couronne (haut) et pavillon (bas)
	forme(b, 0.5, 0.37, 0.58, 0.16, clair, 3, {degrade({{0, BLANC}, {1, c}}, 90)})
	triangle(b, 0.16, 0.37, 0.1, 0.16, c, 3, "bd")
	triangle(b, 0.84, 0.37, 0.1, 0.16, sombre, 3, "bg")
	pointe(b, 0.5, 0.66, 0.8, 0.4, c, 3, true, c:Lerp(BLANC, 0.2), sombre)
	-- facettes
	forme(b, 0.36, 0.37, 0.02, 0.16, BLANC, 4).BackgroundTransparency = 0.5
	forme(b, 0.64, 0.37, 0.02, 0.16, tres, 4).BackgroundTransparency = 0.5
	triangle(b, 0.4, 0.62, 0.2, 0.3, BLANC, 4, "hd").BackgroundTransparency = 0.55
	forme(b, 0.5, 0.45, 0.78, 0.02, BLANC, 5).BackgroundTransparency = 0.3
	forme(b, 0.32, 0.33, 0.14, 0.05, BLANC, 5, {coin(0.5)}).BackgroundTransparency = 0.15
	IconesCarnet.etincelle(b, UDim2.fromScale(0.82, 0.18), 0.28, 8)
	return b
end

-- Éclair : deux triangles rectangles qui se chevauchent (et la même forme agrandie en sombre pour le contour)
local function eclairForme(b: Instance, cx: number, cy: number, t: number, couleur: Color3, z: number, clair: Color3?, sombre: Color3?)
	triangle(b, cx + (0.45 - 0.5) * t, cy + (0.3 - 0.5) * t, 0.34 * t, 0.5 * t, couleur, z, "bd", clair, sombre)
	triangle(b, cx + (0.56 - 0.5) * t, cy + (0.685 - 0.5) * t, 0.36 * t, 0.53 * t, couleur, z, "hg", clair, sombre)
end

-- Petit sablier (barres de bois doré, verre, sable qui coule)
local function sablier(b: Instance, cx: number, cy: number, t: number, z: number)
	local sable = Color3.fromRGB(255, 214, 120)
	forme(b, cx, cy, 0.7 * t, 0.86 * t, Color3.fromRGB(200, 230, 255), z, {coin(0.3)}).BackgroundTransparency = 0.55
	pointe(b, cx, cy - 0.12 * t, 0.5 * t, 0.28 * t, sable, z + 1, true)
	pointe(b, cx, cy + 0.24 * t, 0.42 * t, 0.16 * t, sable, z + 1)
	forme(b, cx, cy + 0.08 * t, 0.05 * t, 0.2 * t, sable, z + 1)
	for _, y in {-0.42, 0.42} do
		forme(b, cx, cy + y * t, 0.84 * t, 0.12 * t, BLANC, z + 2, {coin(0.4), trait(BRUN, 1.2), orDegrade(90)})
	end
	for _, x in {-0.33, 0.33} do
		forme(b, cx + x * t, cy, 0.07 * t, 0.76 * t, OR_MOYEN, z + 2, {trait(BRUN, 1)})
	end
end

local function bandeau(b: Instance, x: number, y: number, l: number, h: number, txt: string, couleur: Color3, z: number)
	local tag = forme(b, x, y, l, h, couleur, z, {coin(0.35), trait(Color3.fromRGB(60, 10, 4), 2), bombe(90)})
	creer("TextLabel", {Text = txt, Font = IconesCarnet.POLICE, TextScaled = true, TextColor3 = BLANC, BackgroundTransparency = 1,
		Size = UDim2.fromScale(0.9, 0.95), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = z + 1, Parent = tag},
		{creer("UIStroke", {Thickness = 2, Color = Color3.fromRGB(60, 10, 4)})})
	return tag
end

-- Vente ×2 : médaillon violet cerclé d'or, éclair jaune cerné, sablier, bandeau rouge « ×2 »
function IconesCarnet.eclair(parent: Instance): Frame
	local b = IconesCarnet.boite(parent)
	ombreSol(b, 0.5, 0.95, 0.8, 1)
	forme(b, 0.5, 0.48, 0.92, 0.92, BLANC, 2, {coin(0.5), trait(BRUN, 2.5), orDegrade(50)})
	forme(b, 0.5, 0.48, 0.74, 0.74, BLANC, 3, {coin(0.5), trait(Color3.fromRGB(40, 8, 70), 2),
		degrade({{0, Color3.fromRGB(220, 170, 255)}, {0.5, Color3.fromRGB(130, 60, 220)}, {1, Color3.fromRGB(44, 12, 100)}}, 60)})
	-- rayons de lumière derrière l'éclair
	for k = 0, 3 do
		forme(b, 0.5, 0.48, 0.06, 0.66, BLANC, 4, {coin(0.5), creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1)})})}, k * 45)
	end
	eclairForme(b, 0.5, 0.47, 0.84, Color3.fromRGB(60, 20, 0), 5)
	eclairForme(b, 0.5, 0.47, 0.7, Color3.fromRGB(255, 220, 40), 6, Color3.fromRGB(255, 252, 200), Color3.fromRGB(255, 150, 20))
	forme(b, 0.46, 0.34, 0.05, 0.2, BLANC, 7, {coin(0.5)}, 34).BackgroundTransparency = 0.25
	-- sablier en médaillon (durée)
	forme(b, 0.17, 0.78, 0.32, 0.32, Color3.fromRGB(60, 34, 16), 8, {coin(0.5), trait(BRUN, 2), degrade({{0, Color3.fromRGB(255, 220, 180)}, {1, Color3.fromRGB(120, 90, 70)}}, 90)})
	sablier(b, 0.17, 0.78, 0.24, 9)
	bandeau(b, 0.74, 0.84, 0.48, 0.28, "×2", Color3.fromRGB(232, 52, 40), 12)
	IconesCarnet.etincelle(b, UDim2.fromScale(0.86, 0.12), 0.24, 14)
	return b
end

-- Remise à neuf : enclume d'acier (bigorne, table, taille, pied), marteau qui frappe, gerbe d'étincelles, badge vert
function IconesCarnet.enclume(parent: Instance): Frame
	local b = IconesCarnet.boite(parent)
	local acier, encre = Color3.fromRGB(150, 158, 174), Color3.fromRGB(20, 22, 30)
	ombreSol(b, 0.5, 0.95, 0.9, 1)
	-- pied (trapèze) et taille
	forme(b, 0.54, 0.88, 0.44, 0.1, acier:Lerp(encre, 0.35), 2, {trait(encre, 2), bombe(90)})
	triangle(b, 0.27, 0.88, 0.1, 0.1, acier:Lerp(encre, 0.45), 2, "bd")
	triangle(b, 0.81, 0.88, 0.1, 0.1, acier:Lerp(encre, 0.45), 2, "bg")
	forme(b, 0.54, 0.74, 0.24, 0.2, acier:Lerp(encre, 0.25), 2, {trait(encre, 2), bombe(0)})
	-- table et bigorne
	triangle(b, 0.17, 0.585, 0.24, 0.16, encre, 2, "hd")
	triangle(b, 0.18, 0.575, 0.21, 0.12, acier, 3, "hd", BLANC, Color3.fromRGB(140, 140, 150))
	forme(b, 0.58, 0.58, 0.6, 0.18, acier, 3, {coin(0.15), trait(encre, 2.5), bombe(90)})
	forme(b, 0.58, 0.52, 0.54, 0.035, BLANC, 4, {coin(0.5)}).BackgroundTransparency = 0.25
	forme(b, 0.78, 0.6, 0.05, 0.05, encre, 4, {coin(0.2)})
	-- marteau (manche de bois, tête d'acier avec reflet)
	local m = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.66, 0.26), Size = UDim2.fromScale(0.6, 0.6),
		BackgroundTransparency = 1, Rotation = -32, ZIndex = 5, Parent = b})
	forme(m, 0.62, 0.55, 0.62, 0.11, Color3.fromRGB(176, 108, 56), 1, {coin(0.4), trait(BRUN, 2), bombe(90)})
	forme(m, 0.24, 0.55, 0.26, 0.42, acier, 2, {coin(0.15), trait(encre, 2.5), bombe(0)})
	forme(m, 0.2, 0.42, 0.14, 0.06, BLANC, 3, {coin(0.5)}).BackgroundTransparency = 0.2
	forme(m, 0.24, 0.55, 0.3, 0.06, encre, 3).BackgroundTransparency = 0.6
	-- étincelles de forge
	for k, e in {{0.26, 0.38, 0.3}, {0.12, 0.3, 0.18}, {0.4, 0.4, 0.16}} do
		IconesCarnet.etincelle(b, UDim2.fromScale(e[1], e[2]), e[3], 10 + k, Color3.fromRGB(255, 200, 80))
	end
	for _, p in {{0.08, 0.46}, {0.34, 0.3}, {0.2, 0.22}} do
		forme(b, p[1], p[2], 0.04, 0.04, Color3.fromRGB(255, 170, 40), 10, {coin(0.5)})
	end
	-- badge vert « comme neuf »
	local badge = forme(b, 0.84, 0.82, 0.3, 0.3, Color3.fromRGB(80, 210, 100), 14, {coin(0.5), trait(Color3.fromRGB(10, 50, 16), 2), bombe(60)})
	forme(badge, 0.5, 0.5, 0.6, 0.18, BLANC, 15, {coin(0.4)})
	forme(badge, 0.5, 0.5, 0.18, 0.6, BLANC, 15, {coin(0.4)})
	return b
end

-- Cadenas : anse d'acier épaisse, corps de laiton riveté, serrure (rond + triangle), reflets
function IconesCarnet.cadenas(parent: Instance): Frame
	local b = IconesCarnet.boite(parent)
	local encre = Color3.fromRGB(26, 16, 8)
	ombreSol(b, 0.5, 0.96, 0.8, 1)
	transparent(forme(b, 0.5, 0.33, 0.52, 0.56, BLANC, 2, {coin(0.5), trait(encre, 9)}))
	transparent(forme(b, 0.5, 0.33, 0.52, 0.56, BLANC, 3, {coin(0.5), trait(Color3.fromRGB(176, 184, 198), 5)}))
	transparent(forme(b, 0.49, 0.32, 0.5, 0.54, BLANC, 4, {coin(0.5), trait(BLANC, 1.5, 0.45)}))
	-- corps
	forme(b, 0.5, 0.68, 0.8, 0.54, BLANC, 5, {coin(0.2), trait(encre, 3), orDegrade(75)})
	transparent(forme(b, 0.5, 0.68, 0.68, 0.42, BLANC, 6, {coin(0.16), trait(Color3.fromRGB(255, 240, 170), 1.5, 0.35)}))
	for _, p in {{0.2, 0.48}, {0.8, 0.48}, {0.2, 0.88}, {0.8, 0.88}} do
		forme(b, p[1], p[2], 0.07, 0.07, Color3.fromRGB(255, 236, 170), 7, {coin(0.5), trait(BRUN, 1)})
	end
	-- serrure
	forme(b, 0.5, 0.66, 0.24, 0.24, Color3.fromRGB(110, 60, 10), 7, {coin(0.5), trait(Color3.fromRGB(255, 226, 140), 1.5, 0.3)})
	forme(b, 0.5, 0.63, 0.1, 0.1, encre, 8, {coin(0.5)})
	pointe(b, 0.5, 0.72, 0.12, 0.13, encre, 8)
	-- reflet
	forme(b, 0.25, 0.62, 0.05, 0.26, BLANC, 9, {coin(0.5)}).BackgroundTransparency = 0.35
	return b
end

-- Sceau « récupéré » : anneau d'or, gemme verte bombée, coche blanche cernée, éclat
function IconesCarnet.coche(parent: Instance): Frame
	local b = IconesCarnet.boite(parent)
	local encre = Color3.fromRGB(8, 44, 14)
	forme(b, 0.5, 0.5, 0.98, 0.98, BLANC, 1, {coin(0.5), trait(BRUN, 2), orDegrade(50)})
	forme(b, 0.5, 0.5, 0.78, 0.78, BLANC, 2, {coin(0.5), trait(encre, 2),
		degrade({{0, Color3.fromRGB(170, 255, 160)}, {0.5, Color3.fromRGB(60, 190, 80)}, {1, Color3.fromRGB(20, 100, 40)}}, 50)})
	forme(b, 0.36, 0.3, 0.32, 0.12, BLANC, 3, {coin(0.5)}, -35).BackgroundTransparency = 0.45
	for k, c in {encre, BLANC} do
		local g = if k == 1 then 1.35 else 1
		forme(b, 0.38, 0.57, 0.3 * g, 0.12 * g, c, 3 + k, {coin(0.5)}, 45)
		forme(b, 0.59, 0.48, 0.48 * g, 0.12 * g, c, 3 + k, {coin(0.5)}, -50)
	end
	return b
end

-- Couronne : coussin de velours, trois pointes cernées, perles, bandeau orné de gemmes, reflet
function IconesCarnet.couronne(parent: Instance): Frame
	local b = IconesCarnet.boite(parent)
	forme(b, 0.5, 0.5, 0.66, 0.34, Color3.fromRGB(190, 30, 50), 1, {coin(0.4), trait(BRUN, 1.5), bombe(90)})
	for i, x in {0.2, 0.5, 0.8} do
		local h = if i == 2 then 0.52 else 0.4
		local y = 0.66 - h / 2
		pointe(b, x, y, 0.34, h + 0.06, BRUN, 2)
		pointe(b, x, y + 0.02, 0.27, h, OR_VIF, 3, false, OR_CLAIR, OR_MOYEN)
		forme(b, x, 0.66 - h - 0.01, 0.15, 0.15, Color3.fromRGB(255, 252, 235), 4, {coin(0.5), trait(BRUN, 1.5), bombe(50)})
	end
	forme(b, 0.5, 0.74, 0.88, 0.26, BLANC, 5, {coin(0.18), trait(BRUN, 2.5), orDegrade(90)})
	forme(b, 0.5, 0.68, 0.8, 0.04, BLANC, 6, {coin(0.5)}).BackgroundTransparency = 0.3
	forme(b, 0.5, 0.75, 0.17, 0.17, Color3.fromRGB(235, 40, 60), 6, {coin(0.2), trait(Color3.fromRGB(80, 6, 14), 1.5), bombe()}, 45)
	for _, x in {0.24, 0.76} do
		forme(b, x, 0.75, 0.11, 0.11, Color3.fromRGB(110, 200, 255), 6, {coin(0.2), trait(Color3.fromRGB(14, 40, 80), 1.2), bombe()}, 45)
	end
	return b
end

-- 18/12 : piece() = la pièce seule du jeu (UI.IMAGE_PIECE) ; tas() = les images de la boutique : 1 poignée, 2 bourse,
-- 3 coffre (repli sans planche : tas à la couronne). Remplacent les dessins en Frames ci-dessus (gardés pour mémoire).
IconesCarnet.IMAGE_PIECE = UI.IMAGE_PIECE
IconesCarnet.IMAGE_BOOST = "rbxassetid://95395439760647" -- médaillon violet « vente ×2 » de la même maquette
local ImagesBoutique = require(script.Parent:WaitForChild("ImagesBoutique"))
local function imagePiece(parent: Instance, image: string, echelle: number): Frame
	local b = IconesCarnet.boite(parent)
	creer("ImageLabel", {Name = "Piece", Image = image, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(echelle, echelle), ZIndex = 2, Parent = b})
	return b
end
function IconesCarnet.piece(parent: Instance): Frame
	return imagePiece(parent, UI.IMAGE_PIECE, 0.9)
end
IconesCarnet.TAS = {"poignee", "bourse", "coffre"}
function IconesCarnet.tas(parent: Instance, taille: number): Frame
	local b = IconesCarnet.boite(parent)
	local img = ImagesBoutique.icone(b, IconesCarnet.TAS[math.clamp(taille, 1, 3)], {AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), ZIndex = 2})
	if not img then
		b:Destroy()
		return imagePiece(parent, UI.IMAGE_TAS, 1)
	end
	return b
end

return IconesCarnet
