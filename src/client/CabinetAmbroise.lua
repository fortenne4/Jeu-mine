-- Cabinet de Balthazar : décor, sorcier et gobelets · MODULE CLIENT (14/12/2026 ; utilisé par CinematiqueRunes.lua)
-- Reprend les cotes de la maquette validée. Les positions sont en unités de la maquette (1 unité = U studs), dans le
-- repère ORIGINE : dessus de la table à y = 0, +Z vers la caméra. Les motifs (tapis, cercle magique, frise) sont dessinés
-- avec des SurfaceGui : traits nets, aucune image à importer.
--   Cabinet.decor(dossier)    → animer(t) : cercle qui tourne, flammes qui tremblent
--   Cabinet.sorcier(dossier)  → poser(mains, regard, t) : mains = {gauche, droite} en unités
--   Cabinet.gobelet(dossier, palier) → Model, pivot au centre de sa base (palier 1 à 4 : Argile, Cuivre, Argent, Or)

local Cabinet = {}

local U = 3
local ORIGINE = CFrame.new(-6400, 800, -6400)
Cabinet.U, Cabinet.ORIGINE = U, ORIGINE
-- Le cabinet se construit juste au-dessus du joueur (CinematiqueRunes) : l'éclairage du moteur y est déjà
-- calculé, donc les lampes s'allument dès la première image. Loin de la carte, elles mettaient 2 s.
function Cabinet.placer(cf: CFrame)
	ORIGINE = cf
	Cabinet.ORIGINE = cf
end
-- Réglage unique de la luminosité des lampes du cabinet (1 = normal, 0,7 = plus sombre)
local CLARTE = 0.85

local V, RGB, MAT = Vector3.new, Color3.fromRGB, Enum.Material
local PI = math.pi
local OR, OR_SOMBRE = RGB(176, 128, 62), RGB(118, 82, 42)
local CUIVRE, CUIVRE_SOMBRE = RGB(138, 78, 50), RGB(42, 25, 18)
local BOIS, BOIS_SOMBRE = RGB(98, 68, 52), RGB(56, 40, 34)
local LILAS, VIOLET = RGB(154, 108, 255), RGB(106, 65, 216)
local CRISTAL = RGB(78, 50, 138)
local CIRE = RGB(196, 180, 150)

-- ================= Formes =================
local function piece(parent: Instance, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material?, forme: Enum.PartType?): Part
	local p = Instance.new("Part")
	if forme then p.Shape = forme end
	p.Size, p.CFrame, p.Color, p.Material = taille * U, ORIGINE * (cf.Rotation + cf.Position * U), couleur, mat or MAT.SmoothPlastic
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Cylindre debout (hauteur, rayon)
local function rond(parent: Instance, h: number, r: number, cf: CFrame, couleur: Color3, mat: Enum.Material?): Part
	return piece(parent, V(h, r * 2, r * 2), cf * CFrame.Angles(0, 0, PI / 2), couleur, mat, Enum.PartType.Cylinder)
end

-- Boule étirée (trois rayons)
local function ovale(parent: Instance, rayons: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material?): Part
	local p = piece(parent, rayons * 2, cf, couleur, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- Cylindre entre deux points
local function entre(a: Vector3, b: Vector3): CFrame
	return CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, PI / 2, 0)
end
local function tige(parent: Instance, a: Vector3, b: Vector3, r: number, couleur: Color3, mat: Enum.Material?): Part
	return piece(parent, V((b - a).Magnitude, r * 2, r * 2), entre(a, b), couleur, mat, Enum.PartType.Cylinder)
end

-- Cristal à six pans, pointe taillée (base à cf)
local function cristal(parent: Instance, cf: CFrame, r: number, h: number, couleur: Color3)
	local pointe, demi = math.min(h * 0.32, r * 1.6), r * 0.866
	for k = 0, 2 do
		local c = cf * CFrame.Angles(0, k * PI / 3, 0)
		local teinte = couleur:Lerp(Color3.new(1, 1, 1), k * 0.09)
		piece(parent, V(r, h - pointe, demi * 2), c * CFrame.new(0, (h - pointe) / 2, 0), teinte).Reflectance = 0.06
		for _, cote in {0, PI} do
			piece(parent, V(r, pointe, demi), c * CFrame.Angles(0, cote, 0) * CFrame.new(0, h - pointe / 2, -demi / 2), teinte:Lerp(Color3.new(1, 1, 1), 0.12), nil, Enum.PartType.Wedge)
		end
	end
end

local function lumiere(parent: Instance, position: Vector3, couleur: Color3, force: number, portee: number, ombres: boolean?): PointLight
	local p = piece(parent, V(0.05, 0.05, 0.05), CFrame.new(position), couleur)
	p.Transparency, p.CastShadow = 1, false
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = couleur, force * CLARTE, portee, ombres == true
	l.Shadows = false -- ombres des lampes inutiles en ShadowMap, et plus lentes à calculer
	l.Parent = p
	return l
end

-- ================= Dessins à plat =================
local function toile(p: Part, face: Enum.NormalId, l: number, h: number, eclaire: boolean): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(l, h)
	g.LightInfluence = if eclaire then 1 else 0
	g.Parent = p
	return g
end
local function cadre(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3, angle: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(l, h)
	f.BackgroundColor3, f.BorderSizePixel = couleur, 0
	f.Rotation = angle or 0
	f.Parent = parent
	return f
end
local function contour(parent: Instance, x: number, y: number, l: number, h: number, ep: number, couleur: Color3, angle: number?, arrondi: boolean?)
	local f = cadre(parent, x, y, l, h, couleur, angle)
	f.BackgroundTransparency = 1
	if arrondi then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
	end
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color = ep, couleur
	s.LineJoinMode = if arrondi then Enum.LineJoinMode.Round else Enum.LineJoinMode.Miter -- à angles vifs, un cercle se couvre de pointes
	s.Parent = f
end
local function cercle(parent: Instance, x: number, y: number, r: number, ep: number, couleur: Color3)
	contour(parent, x, y, r * 2, r * 2, ep, couleur, nil, true)
end
local function ligne(parent: Instance, x1: number, y1: number, x2: number, y2: number, ep: number, couleur: Color3)
	cadre(parent, (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2), ep, couleur, math.deg(math.atan2(y2 - y1, x2 - x1)))
end

local function tapis(dossier: Instance)
	-- sur le dessus d'une pièce, la largeur du dessin suit Z : la pièce est donc posée en long puis tournée
	local p = piece(dossier, V(1.72, 0.035, 4.72), CFrame.new(0, 0.018, 0.35) * CFrame.Angles(0, PI / 2, 0), RGB(92, 22, 40), MAT.Fabric)
	local l, h = 1024, 372
	local g = toile(p, Enum.NormalId.Top, l, h, true)
	local o, o2 = RGB(190, 144, 74), RGB(142, 96, 46)
	for _, b in {{26, 7}, {54, 2.5}, {116, 2.5}} do
		contour(g, l / 2, h / 2, l - b[1], h - b[1], b[2], o)
	end
	for i = 0, 30 do
		for _, y in {42.5, h - 42.5} do
			cadre(g, 50 + i * 30.8, y, 9, 9, o, 45)
		end
	end
	for i = 1, 8 do
		for _, x in {42.5, l - 42.5} do
			cadre(g, x, 42.5 + i * 31.9, 9, 9, o, 45)
		end
	end
	for _, dx in {-293, 0, 293} do -- une étoile par gobelet
		local c = l / 2 + dx
		cercle(g, c, h / 2, 114, 5, o)
		cercle(g, c, h / 2, 103, 2, o)
		contour(g, c, h / 2, 141, 141, 3, o2)
		contour(g, c, h / 2, 141, 141, 3, o2, 45)
		for i = 0, 15 do
			local a = i * PI / 8
			cadre(g, c + math.cos(a) * 90, h / 2 + math.sin(a) * 90, 5, 5, o, math.deg(a))
		end
	end
	for _, dx in {-146, 146} do -- petites étoiles à quatre branches
		for _, y in {92, h - 92} do
			for _, r in {0, 90} do
				cadre(g, l / 2 + dx, y, 36, 4, o, r)
				cadre(g, l / 2 + dx, y, 18, 9, o, r)
			end
		end
	end
	for i = 0, 32 do -- franges
		for _, s in {-1, 1} do
			piece(dossier, V(0.16, 0.012, 0.022), CFrame.new(s * 2.43, 0.012, -0.48 + i * 0.052) * CFrame.Angles(0, math.sin(i * 7) * 0.14, 0), OR, MAT.Fabric)
		end
	end
end

local function cercleMagique(dossier: Instance): Frame
	local fond = piece(dossier, V(0.06, 4.2, 4.2), CFrame.new(0, 2.05, -4.8) * CFrame.Angles(0, PI / 2, 0), RGB(26, 15, 46), nil, Enum.PartType.Cylinder)
	fond.CastShadow = false
	local p = piece(dossier, V(4.2, 4.2, 0.02), CFrame.new(0, 2.05, -4.74), VIOLET)
	p.Transparency, p.CastShadow = 1, false
	local g = toile(p, Enum.NormalId.Back, 1024, 1024, false)
	local m, e = 512, 243.8 -- centre, pixels par unité
	for _, c in {{1.86, 6}, {1.66, 3}, {1.02, 4}} do
		cercle(g, m, m, c[1] * e, c[2], LILAS)
	end
	for i = 0, 23 do
		local a = i * PI / 12
		local long = (if i % 3 == 0 then 0.15 else 0.08) * e
		cadre(g, m + math.cos(a) * 1.76 * e, m + math.sin(a) * 1.76 * e, long, 5, LILAS, math.deg(a))
	end
	local etoile = cadre(g, m, m, 1024, 1024, VIOLET)
	etoile.BackgroundTransparency = 1
	for k = 0, 1 do
		for i = 0, 2 do
			local a = i * 2 * PI / 3 + k * PI / 3 + PI / 2
			local b = a + 2 * PI / 3
			ligne(etoile, m + math.cos(a) * 1.62 * e, m + math.sin(a) * 1.62 * e, m + math.cos(b) * 1.62 * e, m + math.sin(b) * 1.62 * e, 5, VIOLET)
		end
	end
	for i = 0, 5 do
		local a = i * PI / 3 + PI / 2
		local x, y = m + math.cos(a) * 1.34 * e, m + math.sin(a) * 1.34 * e
		cercle(etoile, x, y, 31, 4, LILAS)
		cadre(etoile, x, y, 20, 20, LILAS, math.deg(a) + 45)
	end
	return etoile
end

-- ================= Décor =================
function Cabinet.decor(dossier: Instance): (number) -> ()
	local rng = Random.new(5)
	local function A(): number return rng:NextNumber() end
	local flammes: {{l: PointLight, force: number}} = {}
	local function vacille(l: PointLight)
		table.insert(flammes, {l = l, force = l.Brightness})
	end

	-- pièce de pierre fermée
	piece(dossier, V(16, 0.3, 12), CFrame.new(0, -1.65, 0), RGB(56, 42, 38), MAT.WoodPlanks)
	piece(dossier, V(15, 9, 0.3), CFrame.new(0, 2.6, -5.05), RGB(58, 52, 66), MAT.Cobblestone)
	piece(dossier, V(16, 0.3, 12), CFrame.new(0, 6, 0), RGB(30, 24, 26), MAT.WoodPlanks)
	piece(dossier, V(16, 9, 0.3), CFrame.new(0, 2.6, 6), RGB(40, 34, 44), MAT.Slate)
	for _, s in {-1, 1} do
		piece(dossier, V(0.3, 9, 12), CFrame.new(s * 6.3, 2.6, 0), RGB(50, 44, 58), MAT.Cobblestone)
	end
	-- arche de pierres taillées autour du cercle
	local function taillee(cf: CFrame)
		piece(dossier, V(0.43, 0.5, 0.46), cf, RGB(74, 68, 84):Lerp(RGB(50, 45, 60), A()), MAT.Slate)
	end
	for i = 0, 16 do
		local a = -0.12 + i * (PI + 0.24) / 16
		taillee(CFrame.new(math.cos(a) * 2.32, 2.05 + math.sin(a) * 2.32, -4.7) * CFrame.Angles(0, 0, a - PI / 2))
	end
	for _, s in {-1, 1} do
		for i = 0, 5 do
			taillee(CFrame.new(s * 2.34, 1.42 - i * 0.5, -4.7) * CFrame.Angles(0, 0, PI / 2))
		end
	end
	local etoile = cercleMagique(dossier)

	-- bibliothèques
	local LIVRES = {RGB(110, 36, 48), RGB(39, 69, 107), RGB(47, 90, 67), RGB(107, 74, 30), RGB(74, 42, 102), RGB(125, 90, 42), RGB(40, 54, 84), RGB(84, 32, 47)}
	local FIOLES = {RGB(58, 122, 94), RGB(138, 66, 60), RGB(62, 98, 142), RGB(146, 112, 58), RGB(104, 72, 138)}
	for _, s in {-1, 1} do
		local x0, z = s * 3.85, -4.35
		piece(dossier, V(2.35, 5.6, 0.08), CFrame.new(x0, 1.3, z - 0.3), BOIS_SOMBRE, MAT.Wood)
		for _, k in {-1, 1} do
			piece(dossier, V(0.13, 5.7, 0.72), CFrame.new(x0 + k * 1.16, 1.3, z), BOIS_SOMBRE, MAT.Wood)
		end
		for _, y in {-0.35, 0.75, 1.85, 2.95} do
			piece(dossier, V(2.3, 0.1, 0.7), CFrame.new(x0, y, z), BOIS_SOMBRE, MAT.Wood)
			local x = -1
			while x < 0.95 and y < 2.9 do
				local r = A()
				if r < 0.14 then
					local couleur = FIOLES[rng:NextInteger(1, #FIOLES)]
					local base = CFrame.new(x0 + x + 0.1, y + 0.05, z + 0.12)
					ovale(dossier, V(0.12, 0.13, 0.12), base * CFrame.new(0, 0.12, 0), couleur).Reflectance = 0.1
					rond(dossier, 0.17, 0.045, base * CFrame.new(0, 0.29, 0), couleur:Lerp(Color3.new(1, 1, 1), 0.35))
					rond(dossier, 0.07, 0.05, base * CFrame.new(0, 0.4, 0), RGB(138, 95, 56), MAT.Wood)
					x += 0.27
				else
					local l, h = 0.085 + A() * 0.075, 0.52 + A() * 0.3
					local penche = if A() < 0.1 then -0.18 else 0
					local c = CFrame.new(x0 + x + l / 2, y + 0.05 + h / 2, z + 0.06 + A() * 0.05) * CFrame.Angles(0, 0, penche)
					piece(dossier, V(l * 0.94, h, 0.5), c, LIVRES[rng:NextInteger(1, #LIVRES)], MAT.Leather)
					piece(dossier, V(l * 0.96, 0.03, 0.51), c * CFrame.new(0, h * 0.28, 0), OR)
					piece(dossier, V(l * 0.96, 0.03, 0.51), c * CFrame.new(0, -h * 0.3, 0), OR)
					x += l + 0.008 - penche * 0.5
				end
			end
		end
	end

	-- rideaux de velours noués par un anneau d'or
	for _, s in {-1, 1} do
		local repere = CFrame.new(s * 4.75, 2.2, -2.5) * CFrame.Angles(0, -s * 0.35, 0)
		local HAUTEURS = {3.5, 1.7, 0.3, -0.9, -2.1, -3.5}
		for i = 0, 14 do
			local u = -1.05 + i * 0.15
			local avant: Vector3? = nil
			for _, y in HAUTEURS do
				local t = math.max(0, 1 - math.abs(y + 0.9) / 2.6)
				local c = 1 - 0.5 * t * t
				local point = (repere * CFrame.new(u * c + s * 0.45 * t, y, math.sin(u * 11) * 0.13 * c)).Position
				if avant then
					tige(dossier, avant, point, 0.125, RGB(84, 24, 42):Lerp(RGB(54, 15, 29), if i % 2 == 0 then 0 else 1), MAT.Fabric)
				end
				avant = point
			end
		end
		ovale(dossier, V(0.64, 0.06, 0.3), repere * CFrame.new(s * 0.45, -0.9, 0), OR, MAT.Metal)
	end

	-- amas de cristaux : deux grands derrière le sorcier, un petit sur la table
	for _, a in {{-2.15, -1.5, -3.9, 1.9, 6}, {2.2, -1.5, -3.9, 2.1, 6}, {-2.35, 0, -1.2, 0.5, 5}} do
		local x, y, z, k = a[1], a[2], a[3], a[4]
		for i = 0, a[5] - 1 do
			local ang = i * 2.4
			local r = if i == 0 then 0 else 0.28 + A() * 0.2
			local h = if i == 0 then 1 else 0.45 + A() * 0.4
			local p = if i == 0 then 0 else 0.42
			cristal(dossier, CFrame.new(x + math.cos(ang) * r * k * 1.3, y, z + math.sin(ang) * r * k) * CFrame.Angles(math.sin(ang) * p, ang, -math.cos(ang) * p),
				k * 0.16 * (if i == 0 then 1 else 0.75), k * 1.3 * h, CRISTAL)
		end
	end

	-- lanternes
	for _, s in {-1, 1} do
		local c = CFrame.new(s * 2.35, 2.5, -2.1)
		rond(dossier, 0.42, 0.15, c, RGB(214, 140, 72), MAT.Neon).Transparency = 0.35
		rond(dossier, 0.05, 0.21, c * CFrame.new(0, -0.24, 0), OR_SOMBRE, MAT.Metal)
		rond(dossier, 0.06, 0.23, c * CFrame.new(0, 0.23, 0), OR_SOMBRE, MAT.Metal)
		ovale(dossier, V(0.2, 0.16, 0.2), c * CFrame.new(0, 0.26, 0), OR_SOMBRE, MAT.Metal)
		rond(dossier, 3, 0.012, c * CFrame.new(0, 1.9, 0), RGB(43, 40, 48), MAT.Metal)
		for k = 0, 3 do
			local a = k * PI / 2 + 0.4
			piece(dossier, V(0.022, 0.46, 0.022), c * CFrame.new(math.cos(a) * 0.185, 0, math.sin(a) * 0.185), OR_SOMBRE, MAT.Metal)
		end
		vacille(lumiere(dossier, c.Position + V(0, -0.35, 0.25), RGB(255, 176, 96), 0.6, 18))
	end

	-- bureau, chant doré à losanges
	piece(dossier, V(7.4, 0.2, 3.3), CFrame.new(0, -0.1, -0.05), BOIS, MAT.Wood)
	piece(dossier, V(7.5, 0.09, 3.4), CFrame.new(0, -0.235, -0.05), BOIS_SOMBRE, MAT.Wood)
	piece(dossier, V(6.9, 1.25, 2.8), CFrame.new(0, -0.9, -0.1), BOIS_SOMBRE, MAT.Wood)
	local chant = piece(dossier, V(7.42, 0.15, 0.03), CFrame.new(0, -0.1, 1.615), RGB(50, 32, 16))
	local g = toile(chant, Enum.NormalId.Back, 1484, 30, true)
	cadre(g, 742, 2, 1484, 4, OR)
	cadre(g, 742, 28, 1484, 4, OR)
	for i = 0, 52 do
		contour(g, 14 + i * 28, 15, 11, 11, 2, OR, 45)
		cadre(g, 28 + i * 28, 15, 4, 4, OR, 45)
	end
	for _, s in {-1, 1} do
		piece(dossier, V(0.34, 0.215, 0.34), CFrame.new(s * 3.56, -0.1, 1.46), OR, MAT.Metal)
	end
	tapis(dossier)

	-- bougies : coupelle, cire qui a coulé, flamme
	for i, b in {{-3.2, -0.9, 0.62, 0.1}, {-2.9, -1.22, 0.4, 0.085}, {-3.36, -0.48, 0.28, 0.085}, {2.35, -1.25, 0.46, 0.1}} do
		local c = CFrame.new(b[1], 0, b[2])
		local h, r = b[3], b[4]
		rond(dossier, 0.03, r * 2.2, c * CFrame.new(0, 0.015, 0), OR_SOMBRE, MAT.Metal)
		rond(dossier, h, r, c * CFrame.new(0, h / 2 + 0.03, 0), CIRE)
		ovale(dossier, V(r, 0.03, r), c * CFrame.new(0, h + 0.03, 0), CIRE)
		for k = 0, 3 do
			local a = k * 1.7 + i
			ovale(dossier, V(0.022, 0.06 + k * 0.015, 0.022), c * CFrame.new(math.cos(a) * r, h * (0.62 + k * 0.08), math.sin(a) * r), CIRE)
		end
		rond(dossier, 0.07, 0.007, c * CFrame.new(0, h + 0.08, 0), RGB(26, 18, 16))
		ovale(dossier, V(0.034, 0.09, 0.034), c * CFrame.new(0, h + 0.17, 0), RGB(236, 132, 46), MAT.Neon).CastShadow = false
		ovale(dossier, V(0.018, 0.045, 0.018), c * CFrame.new(0, h + 0.145, 0.022), RGB(255, 206, 130), MAT.Neon).CastShadow = false
		if i == 1 or i == 4 then vacille(lumiere(dossier, V(b[1], h + 0.35, b[2] + 0.1), RGB(255, 150, 70), 0.55, 13)) end
	end

	-- grimoires
	local pile = CFrame.new(-2.98, 0, 0.45) * CFrame.Angles(0, 0.3, 0)
	for k, l in {{RGB(64, 34, 86), 0, 0.85}, {RGB(34, 78, 82), 0.17, 0.78}} do
		local couleur, y, w = l[1], l[2], l[3]
		piece(dossier, V(w, 0.14, 0.62), pile * CFrame.new(0.01, y + 0.085, 0), RGB(206, 188, 148))
		for _, dy in {0.012, 0.16} do
			piece(dossier, V(w + 0.05, 0.026, 0.68), pile * CFrame.new(0, y + dy, 0), couleur, MAT.Leather)
		end
		piece(dossier, V(0.03, 0.17, 0.68), pile * CFrame.new(-w / 2 - 0.015, y + 0.086, 0), couleur, MAT.Leather)
		for _, s in {-1, 1} do
			for _, t in {-1, 1} do
				piece(dossier, V(0.1, 0.03, 0.1), pile * CFrame.new(s * (w / 2 - 0.02), y + 0.163, t * 0.3), OR, MAT.Metal)
			end
		end
		if k == 2 then
			rond(dossier, 0.02, 0.13, pile * CFrame.new(0, 0.345, 0), OR, MAT.Metal)
			ovale(dossier, V(0.075, 0.05, 0.075), pile * CFrame.new(0, 0.36, 0), CRISTAL).Reflectance = 0.15
		end
	end
	-- encrier et plume
	ovale(dossier, V(0.15, 0.1, 0.15), CFrame.new(1.95, 0.08, -1.3), RGB(30, 27, 42)).Reflectance = 0.1
	rond(dossier, 0.1, 0.055, CFrame.new(1.95, 0.19, -1.3), RGB(30, 27, 42))
	ovale(dossier, V(0.045, 0.33, 0.012), CFrame.new(2.06, 0.47, -1.3) * CFrame.Angles(0, 0, -0.35), RGB(220, 212, 226))

	-- lumières : une grande lampe chaude devant, du violet derrière, un appoint doux sur le visage du sorcier
	lumiere(dossier, V(-0.8, 2.85, 1.9), RGB(255, 226, 190), 0.95, 25, true)
	lumiere(dossier, V(0, 2.2, -3.3), RGB(141, 92, 255), 0.9, 20)
	lumiere(dossier, V(0.5, 1.9, -0.7), RGB(255, 214, 176), 0.4, 11)

	return function(t: number)
		etoile.Rotation = t * 7 % 360
		for i, f in flammes do
			f.l.Brightness = f.force * (1 + math.sin(t * 9 + i * 2) * 0.05 + math.noise(t * 3, i * 7) * 0.22)
		end
	end
end

-- ================= Sorcier =================
local ROBE, PEAU = RGB(46, 64, 116), RGB(188, 136, 108)
local POIL, POIL_SOMBRE = RGB(194, 188, 178), RGB(168, 162, 152)

-- Un groupe de pièces posées d'un bloc : repère propre, bougé à chaque image
local function groupe(dossier: Instance, nom: string): (Model, (CFrame) -> ())
	local m = Instance.new("Model")
	m.Name = nom
	m.Parent = dossier
	local parts: {BasePart}, reposes: {CFrame} = {}, {}
	local poses: {CFrame} = {}
	return m, function(cf: CFrame)
		if #parts == 0 then -- premier appel : les pièces viennent d'être construites autour de l'origine
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(parts, p)
					table.insert(reposes, ORIGINE:ToObjectSpace(p.CFrame))
				end
			end
		end
		local base = ORIGINE * (cf.Rotation + cf.Position * U)
		for i, r in reposes do
			poses[i] = base * r
		end
		workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Cabinet.sorcier(dossier: Instance): ({Vector3}, number, number) -> ()
	local racine = Instance.new("Model")
	racine.Name = "Balthazar"
	racine.Parent = dossier
	local N = CFrame.new

	local buste, poserBuste = groupe(racine, "Buste")
	ovale(buste, V(1.12, 1.15, 0.85), N(0, 0.2, 0), ROBE, MAT.Fabric)
	ovale(buste, V(0.98, 0.62, 0.68), N(0, 0.95, 0), ROBE, MAT.Fabric)
	ovale(buste, V(1.17, 0.07, 0.9), N(0, 0.13, 0.01), OR, MAT.Metal)
	for i = 0, 21 do -- col de fourrure
		local a = -0.35 + i / 21 * (PI + 0.7)
		ovale(buste, V(0.2, 0.17, 0.19), N(math.cos(a) * 0.86, 1.3 - math.sin(a) * 0.2, 0.04 + math.sin(a) * 0.44) * CFrame.Angles(0, 0, i),
			RGB(98, 74, 56):Lerp(RGB(78, 58, 44), i % 2))
	end

	local tete, poserTete = groupe(racine, "Tete")
	local function poil(couleur: Color3, x: number, y: number, z: number, r: Vector3, rz: number?, rx: number?)
		ovale(tete, r, N(x, y, z) * CFrame.Angles(rx or 0, 0, rz or 0), couleur)
	end
	ovale(tete, V(0.46, 0.47, 0.44), N(0, 0, 0), PEAU)
	for _, s in {-1, 1} do
		ovale(tete, V(0.085, 0.07, 0.06), N(s * 0.165, 0.055, 0.375), RGB(236, 230, 220))
		ovale(tete, V(0.042, 0.045, 0.02), N(s * 0.16, 0.05, 0.43), RGB(44, 111, 176))
		ovale(tete, V(0.02, 0.023, 0.012), N(s * 0.16, 0.05, 0.446), RGB(14, 10, 12))
		ovale(tete, V(0.008, 0.008, 0.006), N(s * 0.16 + 0.012, 0.062, 0.457), Color3.new(1, 1, 1), MAT.Neon)
		ovale(tete, V(0.095, 0.04, 0.07), N(s * 0.165, 0.112, 0.39), PEAU)
		ovale(tete, V(0.13, 0.11, 0.1), N(s * 0.25, -0.1, 0.33), PEAU:Lerp(RGB(206, 104, 84), 0.25))
		ovale(tete, V(0.06, 0.12, 0.09), N(s * 0.46, -0.02, 0), PEAU)
		ovale(tete, V(0.06, 0.055, 0.07), N(s * 0.07, -0.09, 0.44), PEAU:Lerp(RGB(206, 104, 84), 0.2))
		for i = 0, 3 do -- sourcil, moustache, favoris
			poil(if i % 2 == 0 then POIL else POIL_SOMBRE, s * (0.1 + i * 0.055), 0.17 + i * 0.012 - (if i > 2 then 0.03 else 0), 0.42 - i * 0.02, V(0.075, 0.035, 0.05), s * (0.25 - i * 0.18))
			poil(if i % 2 == 0 then POIL else POIL_SOMBRE, s * (0.07 + i * 0.075), -0.17 - i * 0.022, 0.48 - i * 0.035, V(0.1, 0.05, 0.055), -s * (0.2 + i * 0.14))
			poil(if i % 2 == 0 then POIL_SOMBRE else POIL, s * 0.44, 0.1 - i * 0.14, 0.02 + i * 0.05, V(0.075, 0.15, 0.12))
		end
	end
	ovale(tete, V(0.1, 0.11, 0.12), N(0, -0.06, 0.46), PEAU:Lerp(RGB(206, 104, 84), 0.2))
	for r = 0, 4 do -- barbe en mèches
		local n = 9 - r
		for i = 0, n - 1 do
			local u = (i - (n - 1) / 2) / 4.5
			poil(if (i + r) % 3 == 0 then POIL_SOMBRE else POIL, u * (0.48 - r * 0.035), -0.27 - r * 0.2, 0.54 + r * 0.2 - r * r * 0.028 - math.abs(u) * 0.22,
				V(0.085, 0.21, 0.1), u * 0.35, -0.1)
		end
	end
	poil(POIL_SOMBRE, 0, -0.6, 0.5, V(0.3, 0.42, 0.2))
	rond(tete, 0.06, 0.12, N(0, -1.1, 0.9) * CFrame.Angles(0.17, 0, 0), OR, MAT.Metal)
	-- chapeau : bord, cône courbé, ruban d'or et gemme
	ovale(tete, V(0.86, 0.04, 0.86), N(0, 0.26, -0.02), ROBE, MAT.Fabric)
	local CONE = {{0, 0.5}, {0.1, 0.47}, {0.4, 0.38}, {0.75, 0.27}, {1.05, 0.17}, {1.3, 0.09}, {1.52, 0.02}}
	local etages = 30
	for i = 0, etages - 1 do
		local y = (i + 0.5) / etages * 1.52
		local r = 0.02
		for k = 1, #CONE - 1 do
			local a, b = CONE[k], CONE[k + 1]
			if y >= a[1] and y <= b[1] then r = a[2] + (b[2] - a[2]) * (y - a[1]) / (b[1] - a[1]) end
		end
		local k = math.max(0, y - 0.45)
		rond(tete, 1.52 / etages + 0.012, r, N(k * k * 0.42, 0.28 + y, -0.04 - k * 0.12) * CFrame.Angles(0, 0, -k * 0.5), ROBE, MAT.Fabric)
	end
	rond(tete, 0.14, 0.512, N(0, 0.35, -0.04), OR, MAT.Metal)
	rond(tete, 0.08, 0.518, N(0, 0.35, -0.04), RGB(60, 36, 18))
	for k = 0, 17 do
		piece(tete, V(0.045, 0.045, 0.012), N(0, 0.35, -0.04) * CFrame.Angles(0, k / 18 * PI * 2, 0) * N(0, 0, 0.517) * CFrame.Angles(0, 0, PI / 4), OR, MAT.Metal)
	end
	ovale(tete, V(0.11, 0.13, 0.04), N(0, 0.37, 0.475), OR, MAT.Metal)
	ovale(tete, V(0.08, 0.1, 0.05), N(0, 0.37, 0.49), CRISTAL).Reflectance = 0.15

	-- bras : épaule, coude et poignet calculés d'après la main
	local bras: {any} = {}
	for k, s in {-1, 1} do
		local main, poserMain = groupe(racine, if s < 0 then "MainG" else "MainD")
		ovale(main, V(0.185, 0.1, 0.19), N(0, 0, 0), PEAU)
		for i = 0, 3 do
			local x, l = -0.125 + i * 0.083, if i == 0 or i == 3 then 0.9 else 1
			ovale(main, V(0.043, 0.045, 0.085), N(x, 0.01, 0.17 * l), PEAU)
			ovale(main, V(0.038, 0.075, 0.042), N(x * 1.06, -0.045, 0.235 * l), PEAU)
		end
		ovale(main, V(0.05, 0.06, 0.11), N(-s * 0.19, -0.04, 0.07) * CFrame.Angles(0, -s * 0.5, 0), PEAU)
		piece(main, V(0.08, 0.4, 0.36), N(0, 0.02, -0.17) * CFrame.Angles(0, PI / 2, 0), OR, MAT.Metal, Enum.PartType.Cylinder)
		bras[k] = {s = s, epaule = V(s * 0.82, 1.2, -2.05), poser = poserMain,
			haut = piece(racine, V(1, 0.5, 0.5), N(0, 0, 0), ROBE, MAT.Fabric, Enum.PartType.Cylinder),
			avant = piece(racine, V(1, 0.48, 0.48), N(0, 0, 0), ROBE, MAT.Fabric, Enum.PartType.Cylinder),
			coude = ovale(racine, V(0.25, 0.25, 0.25), N(0, 0, 0), ROBE, MAT.Fabric),
			rondeur = ovale(racine, V(0.3, 0.3, 0.3), N(0, 0, 0), ROBE, MAT.Fabric)}
	end
	local function os(p: Part, a: Vector3, b: Vector3, d: number)
		local cf = entre(a, b)
		p.Size = V((b - a).Magnitude, d, d) * U
		p.CFrame = ORIGINE * (cf.Rotation + cf.Position * U)
	end

	return function(mains: {Vector3}, regard: number, t: number)
		local souffle = math.sin(t * 1.6) * 0.012
		poserBuste(N(0, souffle, -2.15))
		poserTete(N(regard * 0.05, 1.72 + souffle * 1.6, -2.1) * CFrame.Angles(0.1 + math.sin(t * 0.9) * 0.02, regard * 0.35, math.sin(t * 0.7) * 0.025))
		for k, b in bras do
			local h = mains[k]
			local ep = b.epaule + V(0, souffle, 0)
			local poignet = h + V(0, 0.06, -0.17)
			local d = (poignet - ep).Magnitude
			local long = math.max(1.22, d / 1.92)
			local coude = (ep + poignet) / 2 + V(b.s * 0.3, -0.85, -0.2).Unit -- coudes vers le bas, le long du corps * math.sqrt(math.max(long * long - d * d / 4, 0)) * 0.8
			os(b.haut, ep, coude, 0.52)
			os(b.avant, coude, poignet, 0.46)
			b.coude.CFrame = ORIGINE * N(coude * U)
			b.rondeur.CFrame = ORIGINE * N(ep * U)
			b.poser(N(h))
		end
	end
end

-- ================= Gobelets des tirages (16/12) : modèles 3D importés =================
-- ReplicatedStorage › GobeletsRunes › Gobelet_Argile / _Cuivre / _Argent / _Or (assets/gobelets, importés sous LaFamé).
-- L'import Roblox perd les couleurs : chaque morceau (Gobelet_Or, Gobelet_Or2, …) suit l'ordre des matières du GLB.
-- {couleur, métal} ; hauteur 3 studs, pivot au centre de l'ouverture posé sur la table, motif vers la caméra (+Z).
local PALIERS = {"Argile", "Cuivre", "Argent", "Or"}
local MATIERES: {[string]: {{any}}} = {
	Argile = {{"6C281D", false}, {"FFB20D", true}, {"FFDA52", true}, {"B64E30", false}, {"E67E48", false}, {"AC520B", true}},
	Cuivre = {{"9F3920", true}, {"FFB20D", true}, {"FFDA52", true}, {"F47038", true}, {"FFA365", true}},
	Argent = {{"536B9A", true}, {"EDF8FF", true}, {"B2C7EE", true}, {"31BDFF", false}},
	Or = {{"AC520B", true}, {"FFB20D", true}, {"FFDA52", true}, {"FFB909", true}, {"FFF08B", true}},
}
local ROTATION_GOBELET = 0 -- radians autour de la verticale, si le motif ne fait pas face à la caméra

local function gobeletImporte(dossier: Instance, palier: number): Model?
	local nom = PALIERS[palier] or "Argile"
	local source = game:GetService("ReplicatedStorage"):FindFirstChild("GobeletsRunes")
	local modele = source and source:FindFirstChild("Gobelet_" .. nom)
	if not modele then return nil end
	local m: Model
	if modele:IsA("Model") then
		m = modele:Clone()
	else
		m = Instance.new("Model")
		modele:Clone().Parent = m
	end
	m.Name = "Gobelet"
	local matieres = MATIERES[nom]
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local rang = tonumber(d.Name:match("(%d+)$")) or 1
			local info = matieres[rang]
			if info then -- le « Metal » de Roblox assombrit trop : plastique lisse un peu brillant, teinte éclaircie (aperçu du zip)
				d.Color = Color3.fromHex(info[1]):Lerp(Color3.new(1, 1, 1), if info[2] then 0.12 else 0.16)
				d.Material = MAT.SmoothPlastic
				d.Reflectance = if info[2] then 0.14 else 0.03
			end
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	local cf, taille = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, taille.Y / 2, 0)) * CFrame.Angles(0, ROTATION_GOBELET, 0)
	m:PivotTo(ORIGINE)
	m.Parent = dossier
	return m
end

-- ================= Gobelet : calice de cuivre retourné, frise d'or et améthystes (dessiné, si les modèles manquent) =================
function Cabinet.gobelet(dossier: Instance, palier: number?): Model
	local importe = gobeletImporte(dossier, palier or 1)
	if importe then return importe end
	local m = Instance.new("Model")
	m.Name = "Gobelet"
	local N = CFrame.new
	rond(m, 0.27, 0.483, N(0, 0.165, 0), CUIVRE, MAT.Metal)
	ovale(m, V(0.478, 0.55, 0.478), N(0, 0.3, 0), CUIVRE, MAT.Metal)
	-- frise : bande sombre, losanges et perles d'or
	rond(m, 0.19, 0.489, N(0, 0.3, 0), CUIVRE_SOMBRE)
	for k = 0, 19 do
		local c = CFrame.Angles(0, k / 20 * PI * 2, 0) * N(0, 0.3, 0.486)
		piece(m, V(0.085, 0.085, 0.012), c * CFrame.Angles(0, 0, PI / 4), OR, MAT.Metal)
		piece(m, V(0.045, 0.045, 0.02), c * CFrame.Angles(0, 0, PI / 4), CUIVRE_SOMBRE)
		ovale(m, V(0.014, 0.014, 0.01), CFrame.Angles(0, (k + 0.5) / 20 * PI * 2, 0) * N(0, 0.3, 0.489), OR, MAT.Metal)
	end
	-- anneaux {hauteur, rayon, épaisseur} et pied
	for _, a in {{0.035, 0.515, 0.06}, {0.2, 0.499, 0.028}, {0.4, 0.493, 0.028}, {0.65, 0.39, 0.022}} do
		rond(m, a[3], a[2] - 0.006, N(0, a[1], 0), OR, MAT.Metal)
		rond(m, a[3] * 0.5, a[2], N(0, a[1], 0), OR, MAT.Metal)
	end
	rond(m, 0.17, 0.075, N(0, 0.89, 0), OR, MAT.Metal)
	ovale(m, V(0.125, 0.035, 0.125), N(0, 0.88, 0), OR, MAT.Metal)
	ovale(m, V(0.25, 0.04, 0.25), N(0, 0.965, 0), OR, MAT.Metal)
	for k = 0, 5 do -- améthystes serties
		local c = CFrame.Angles(0, k / 6 * PI * 2, 0)
		ovale(m, V(0.058, 0.066, 0.04), c * N(0, 0.53, 0.425), OR, MAT.Metal)
		ovale(m, V(0.042, 0.05, 0.04), c * N(0, 0.533, 0.442), RGB(92, 44, 150)).Reflectance = 0.15
	end
	m.WorldPivot = ORIGINE
	m.Parent = dossier
	return m
end

return Cabinet
