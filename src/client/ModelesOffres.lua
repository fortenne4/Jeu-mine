--!strict
-- Modèles 3D des offres de la boutique Robux (07/12) : vraies petites scènes en pièces Roblox (métal, cuir, bois, verre,
-- néon) affichées dans les vitrines par IconesObjets (genre « offre ») à la place des anciens dessins plats.
--   ModelesOffres.construire("VIP") -> Model? (nil = pas de modèle : IconesOffres garde son dessin)
-- Repère : Y vers le haut, face avant vers -Z (la caméra d'IconesObjets tourne autour). Tailles libres : la caméra s'adapte.

local ModelesOffres = {}

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local OR = Color3.fromRGB(255, 192, 56)
local OR_CLAIR = Color3.fromRGB(255, 226, 120)
local OR_FONCE = Color3.fromRGB(190, 122, 24)
local RUBIS = Color3.fromRGB(220, 20, 50)
local SAPHIR = Color3.fromRGB(30, 90, 235)
local EMERAUDE = Color3.fromRGB(20, 190, 90)
local VELOURS = Color3.fromRGB(150, 14, 36)
local PERLE = Color3.fromRGB(250, 246, 236)
local BOIS = Color3.fromRGB(120, 72, 38)
local BOIS_FONCE = Color3.fromRGB(78, 44, 22)
local FER = Color3.fromRGB(70, 72, 80)
local CUIR = Color3.fromRGB(140, 86, 46)

local M = Enum.Material
local CYL = Enum.PartType.Cylinder

-- Pièce de base (ancrée, lisse)
local function bloc(m: Model, t: Vector3, cf: CFrame, c: Color3, mat: Enum.Material?, reflet: number?, forme: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	if forme then p.Shape = forme end
	p.Size, p.CFrame, p.Color = t, cf, c
	p.Material = mat or M.SmoothPlastic
	p.Reflectance = reflet or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
-- Ellipsoïde (SpecialMesh « Sphere » qui épouse la taille de la pièce)
local function ovale(m: Model, t: Vector3, cf: CFrame, c: Color3, mat: Enum.Material?, reflet: number?): Part
	local p = bloc(m, t, cf, c, mat, reflet)
	local s = Instance.new("SpecialMesh")
	s.MeshType = Enum.MeshType.Sphere
	s.Parent = p
	return p
end
-- Cylindre vertical (axe Y) : les cylindres Roblox ont leur axe sur X
local function disque(m: Model, rayon: number, h: number, cf: CFrame, c: Color3, mat: Enum.Material?, reflet: number?): Part
	return bloc(m, Vector3.new(h, rayon * 2, rayon * 2), cf * CFrame.Angles(0, 0, math.rad(90)), c, mat, reflet, CYL)
end
-- Anneau (tore approché par n segments), axe Y
local function anneau(m: Model, rayon: number, epais: number, haut: number, cf: CFrame, c: Color3, mat: Enum.Material?, reflet: number?, n: number?)
	local nb = n or 20
	local long = 2 * math.pi * rayon / nb * 1.08
	for k = 0, nb - 1 do
		local a = k / nb * math.pi * 2
		bloc(m, Vector3.new(long, haut, epais), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, rayon), c, mat, reflet)
	end
end
-- Pièce de monnaie : tranche foncée, faces claires, motif central ; cf = centre, axe de la pièce = Y local
local function piece(m: Model, cf: CFrame, r: number?)
	local rayon = r or 0.5
	disque(m, rayon, 0.14, cf, OR_FONCE, M.Metal, 0.2)
	disque(m, rayon * 0.86, 0.17, cf, OR, M.Metal, 0.25)
	disque(m, rayon * 0.45, 0.19, cf, OR_CLAIR, M.Metal, 0.3)
end
-- Pile de pièces légèrement désalignées
local function pile(m: Model, base: CFrame, n: number, r: number?, graine: number?)
	local rng = Random.new(graine or n)
	for i = 0, n - 1 do
		piece(m, base * CFrame.new(rng:NextNumber(-0.05, 0.05), 0.08 + i * 0.15, rng:NextNumber(-0.05, 0.05)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), r)
	end
end
-- Gemme taillée : corps + pointes (diamants posés à 45°) + reflet
local function gemme(m: Model, cf: CFrame, taille: number, c: Color3)
	bloc(m, Vector3.new(taille, taille * 0.7, taille), cf * CFrame.Angles(0, math.rad(45), 0), c, M.Glass, 0.35).Transparency = 0.05
	bloc(m, Vector3.new(taille * 0.72, taille * 0.72, taille * 0.72), cf * CFrame.new(0, -taille * 0.38, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		c:Lerp(NOIR, 0.25), M.Glass, 0.3)
	bloc(m, Vector3.new(taille * 0.6, taille * 0.12, taille * 0.6), cf * CFrame.new(0, taille * 0.36, 0) * CFrame.Angles(0, math.rad(45), 0),
		c:Lerp(BLANC, 0.45), M.Glass, 0.5)
	bloc(m, Vector3.new(taille * 0.16, taille * 0.16, taille * 0.05), cf * CFrame.new(-taille * 0.18, taille * 0.12, -taille * 0.5), BLANC, M.Neon)
end
-- Cristal (prisme effilé) de néon avec gaine de verre
local function cristal(m: Model, cf: CFrame, h: number, l: number, c: Color3)
	bloc(m, Vector3.new(l * 0.62, h * 0.8, l * 0.62), cf, c, M.Neon)
	bloc(m, Vector3.new(l, h * 0.72, l), cf, c:Lerp(BLANC, 0.3), M.Glass, 0.3).Transparency = 0.45
	bloc(m, Vector3.new(l * 0.5, l * 0.5, l * 0.5), cf * CFrame.new(0, h * 0.42, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), c:Lerp(BLANC, 0.5), M.Neon)
end
-- Petit éclat d'étincelle (croix de néon)
local function eclat(m: Model, pos: Vector3, taille: number, c: Color3?)
	local couleur = c or OR_CLAIR
	bloc(m, Vector3.new(taille, taille * 0.18, taille * 0.18), CFrame.new(pos), couleur, M.Neon)
	bloc(m, Vector3.new(taille * 0.18, taille, taille * 0.18), CFrame.new(pos), couleur, M.Neon)
	bloc(m, Vector3.new(taille * 0.18, taille * 0.18, taille), CFrame.new(pos), couleur, M.Neon)
end

-- ===== Couronne royale : bandeau d'or ciselé, fleurons à perles, velours, gemmes, globe crucigère =====
local function couronne(m: Model, cf: CFrame, echelle: number?)
	local e = echelle or 1
	local R = 1.5 * e
	-- bandeau : anneau épais, filets haut et bas plus clairs
	anneau(m, R, 0.22 * e, 0.75 * e, cf * CFrame.new(0, 0.38 * e, 0), OR, M.Metal, 0.22, 24)
	anneau(m, R + 0.06 * e, 0.16 * e, 0.12 * e, cf * CFrame.new(0, 0.04 * e, 0), OR_CLAIR, M.Metal, 0.3, 24)
	anneau(m, R + 0.06 * e, 0.16 * e, 0.12 * e, cf * CFrame.new(0, 0.74 * e, 0), OR_CLAIR, M.Metal, 0.3, 24)
	-- bordure d'hermine (fourrure blanche tachetée) à la base
	anneau(m, R + 0.1 * e, 0.34 * e, 0.3 * e, cf * CFrame.new(0, -0.12 * e, 0), PERLE, M.Fabric, 0, 24)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2 + 0.2
		bloc(m, Vector3.new(0.09, 0.16, 0.05) * e, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.1 * e, R + 0.28 * e), Color3.fromRGB(20, 20, 24))
	end
	-- calotte de velours rouge
	ovale(m, Vector3.new(2.7, 2.1, 2.7) * e, cf * CFrame.new(0, 0.9 * e, 0), VELOURS, M.Fabric)
	-- gemmes serties dans le bandeau
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local c = if k % 2 == 0 then RUBIS else (if k % 4 == 1 then SAPHIR else EMERAUDE)
		local pos = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.4 * e, R + 0.12 * e)
		bloc(m, Vector3.new(0.42, 0.42, 0.08) * e, pos, OR_FONCE, M.Metal, 0.2) -- chaton
		bloc(m, Vector3.new(0.3, 0.3, 0.14) * e, pos * CFrame.new(0, 0, 0.05 * e) * CFrame.Angles(0, 0, math.rad(45)), c, M.Glass, 0.45)
		bloc(m, Vector3.new(0.07, 0.07, 0.05) * e, pos * CFrame.new(-0.06 * e, 0.06 * e, 0.13 * e), BLANC, M.Neon)
	end
	-- fleurons : 8 pointes alternées (grandes à perle, petites en feuille)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2 + math.pi / 8
		local base = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.75 * e, R - 0.02 * e)
		if k % 2 == 0 then
			bloc(m, Vector3.new(0.34, 1.0, 0.14) * e, base * CFrame.new(0, 0.48 * e, 0) * CFrame.Angles(-0.12, 0, 0), OR, M.Metal, 0.22)
			bloc(m, Vector3.new(0.5, 0.5, 0.14) * e, base * CFrame.new(0, 0.2 * e, 0) * CFrame.Angles(0, 0, math.rad(45)), OR, M.Metal, 0.22)
			bloc(m, Vector3.new(0.3, 0.3, 0.3) * e, base * CFrame.new(0, 1.1 * e, -0.1 * e), PERLE, M.SmoothPlastic, 0.25, Enum.PartType.Ball)
		else
			bloc(m, Vector3.new(0.5, 0.5, 0.14) * e, base * CFrame.new(0, 0.26 * e, 0) * CFrame.Angles(0, 0, math.rad(45)), OR_CLAIR, M.Metal, 0.25)
			bloc(m, Vector3.new(0.2, 0.2, 0.2) * e, base * CFrame.new(0, 0.62 * e, -0.02 * e), RUBIS, M.Glass, 0.4, Enum.PartType.Ball)
		end
	end
	-- arceaux qui se croisent au sommet + globe et croix
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + math.pi / 8
		for i = 0, 5 do
			local t = i / 5
			local ang = t * math.pi / 2
			local pos = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.75 * e + math.sin(ang) * 1.25 * e, math.cos(ang) * (R - 0.1 * e))
			bloc(m, Vector3.new(0.18, 0.18, 0.4) * e, pos * CFrame.Angles(-ang, 0, 0), OR, M.Metal, 0.22)
			if i == 2 or i == 4 then
				bloc(m, Vector3.new(0.16, 0.16, 0.16) * e, pos * CFrame.new(0, 0.1 * e, 0), PERLE, M.SmoothPlastic, 0.2, Enum.PartType.Ball)
			end
		end
	end
	local sommet = cf * CFrame.new(0, 2.15 * e, 0)
	bloc(m, Vector3.new(0.55, 0.55, 0.55) * e, sommet, OR, M.Metal, 0.3, Enum.PartType.Ball)
	anneau(m, 0.29 * e, 0.06 * e, 0.08 * e, sommet, OR_FONCE, M.Metal, 0.2, 12)
	bloc(m, Vector3.new(0.14, 0.6, 0.14) * e, sommet * CFrame.new(0, 0.5 * e, 0), OR, M.Metal, 0.3)
	bloc(m, Vector3.new(0.42, 0.14, 0.14) * e, sommet * CFrame.new(0, 0.6 * e, 0), OR, M.Metal, 0.3)
	bloc(m, Vector3.new(0.16, 0.16, 0.16) * e, sommet * CFrame.new(0, 0.6 * e, -0.06 * e) * CFrame.Angles(0, 0, math.rad(45)), RUBIS, M.Glass, 0.4)
end

-- ===== Grand sac de cuir qui déborde de trésor =====
local function sac(m: Model)
	local cf = CFrame.new()
	ovale(m, Vector3.new(3.4, 3.1, 3.2), cf * CFrame.new(0, 1.5, 0), CUIR, M.Leather)
	ovale(m, Vector3.new(2.6, 1.6, 2.5), cf * CFrame.new(0, 2.75, 0), CUIR:Lerp(BLANC, 0.06), M.Leather)
	-- pièces rapportées et coutures
	ovale(m, Vector3.new(1.3, 1.1, 0.4), cf * CFrame.new(-0.55, 1.35, -1.47) * CFrame.Angles(0, 0.25, 0), CUIR:Lerp(NOIR, 0.3), M.Leather)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		bloc(m, Vector3.new(0.14, 0.05, 0.05), cf * CFrame.new(-0.55 + math.cos(a) * 0.55, 1.35 + math.sin(a) * 0.45, -1.62) * CFrame.Angles(0, 0.25, a),
			Color3.fromRGB(236, 214, 170))
	end
	-- col froncé
	disque(m, 0.8, 0.5, cf * CFrame.new(0, 3.55, 0), CUIR:Lerp(NOIR, 0.1), M.Leather)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		ovale(m, Vector3.new(0.55, 0.75, 0.4), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 3.95, 0.72) * CFrame.Angles(-0.45, 0, 0),
			CUIR:Lerp(BLANC, if k % 2 == 0 then 0.12 else 0), M.Leather)
	end
	-- cordon tressé + nœud et pans à glands dorés
	anneau(m, 0.86, 0.16, 0.18, cf * CFrame.new(0, 3.5, 0), Color3.fromRGB(214, 176, 110), M.Fabric, 0, 18)
	local noeud = cf * CFrame.new(0, 3.45, -0.95)
	ovale(m, Vector3.new(0.4, 0.35, 0.3), noeud, Color3.fromRGB(214, 176, 110), M.Fabric)
	for _, s in {-1, 1} do
		local bout = noeud * CFrame.new(s * 0.35, -0.9, -0.15)
		bloc(m, Vector3.new(0.1, 0.95, 0.1), noeud:Lerp(bout, 0.5) * CFrame.Angles(0, 0, s * 0.35), Color3.fromRGB(214, 176, 110), M.Fabric)
		bloc(m, Vector3.new(0.22, 0.3, 0.22), bout * CFrame.new(0, -0.1, 0), OR, M.Metal, 0.3)
	end
	-- trésor qui déborde : pièces, rubis, cristal bleu, lingot
	ovale(m, Vector3.new(1.6, 0.6, 1.6), cf * CFrame.new(0, 4.15, 0), OR, M.Metal, 0.2)
	piece(m, cf * CFrame.new(-0.4, 4.45, -0.25) * CFrame.Angles(math.rad(70), 0, 0.3))
	piece(m, cf * CFrame.new(0.5, 4.4, 0.1) * CFrame.Angles(math.rad(60), 1.2, -0.2))
	piece(m, cf * CFrame.new(0.05, 4.55, 0.45) * CFrame.Angles(math.rad(80), 2.2, 0))
	gemme(m, cf * CFrame.new(0.45, 4.5, -0.45) * CFrame.Angles(0.3, 0.4, 0.2), 0.5, RUBIS)
	cristal(m, cf * CFrame.new(-0.15, 4.85, 0.2) * CFrame.Angles(0.15, 0.5, -0.3), 1.3, 0.45, Color3.fromRGB(90, 200, 255))
	bloc(m, Vector3.new(1.0, 0.32, 0.5), cf * CFrame.new(-0.6, 4.35, 0.45) * CFrame.Angles(0.3, 0.8, 0.5), OR, M.Metal, 0.3)
	-- pièces tombées au pied du sac
	pile(m, cf * CFrame.new(1.7, 0, -0.9), 4, 0.42, 3)
	piece(m, cf * CFrame.new(-1.6, 0.25, -1.1) * CFrame.Angles(math.rad(75), 0.5, 0), 0.42)
	piece(m, cf * CFrame.new(1.2, 0.08, -1.7) * CFrame.Angles(0, 0.4, 0), 0.42)
end

-- ===== Coffre en bois cerclé de fer, ouvert, plein d'or =====
local function coffre(m: Model, cf: CFrame, e: number, rempli: boolean)
	local L, P, H = 3.2 * e, 2.0 * e, 1.6 * e
	-- caisse en planches
	for i = 0, 3 do
		local c = if i % 2 == 0 then BOIS else BOIS:Lerp(BOIS_FONCE, 0.4)
		bloc(m, Vector3.new(L, H / 4 - 0.02 * e, P), cf * CFrame.new(0, H / 8 + i * H / 4, 0), c, M.Wood)
	end
	-- cerclages et coins de fer, clous
	for _, x in {-1, 1} do
		bloc(m, Vector3.new(0.22 * e, H + 0.04 * e, P + 0.08 * e), cf * CFrame.new(x * (L / 2 - 0.35 * e), H / 2, 0), FER, M.Metal, 0.15)
		for _, z in {-1, 1} do
			bloc(m, Vector3.new(0.3 * e, H + 0.06 * e, 0.3 * e), cf * CFrame.new(x * L / 2, H / 2, z * P / 2), FER:Lerp(NOIR, 0.2), M.Metal, 0.15)
		end
	end
	for _, x in {-0.25, 0.25} do
		bloc(m, Vector3.new(0.12, 0.12, 0.06) * e, cf * CFrame.new(x * L, H * 0.75, -P / 2 - 0.03 * e), OR_FONCE, M.Metal, 0.2)
	end
	-- serrure dorée
	bloc(m, Vector3.new(0.55, 0.6, 0.12) * e, cf * CFrame.new(0, H - 0.25 * e, -P / 2 - 0.06 * e), OR, M.Metal, 0.3)
	bloc(m, Vector3.new(0.12, 0.24, 0.05) * e, cf * CFrame.new(0, H - 0.3 * e, -P / 2 - 0.13 * e), Color3.fromRGB(20, 14, 10))
	-- couvercle bombé ouvert vers l'arrière
	local charniere = cf * CFrame.new(0, H, P / 2) * CFrame.Angles(math.rad(-110), 0, 0)
	for i = 0, 4 do
		local a = (i - 2) / 4 * math.pi * 0.8
		bloc(m, Vector3.new(L, 0.18 * e, 0.48 * e), charniere * CFrame.new(0, math.cos(a) * 0.5 * e, -P / 2 + math.sin(a) * P / 2) * CFrame.Angles(a, 0, 0),
			if i % 2 == 0 then BOIS else BOIS:Lerp(BOIS_FONCE, 0.3), M.Wood)
	end
	for _, x in {-1, 1} do
		bloc(m, Vector3.new(0.22 * e, 0.24 * e, P * 1.05), charniere * CFrame.new(x * (L / 2 - 0.35 * e), 0.4 * e, -P / 2), FER, M.Metal, 0.15)
	end
	if rempli then
		-- monceau d'or qui dépasse, pièces, gemmes
		ovale(m, Vector3.new(L * 0.95, 1.2 * e, P * 0.9), cf * CFrame.new(0, H + 0.05 * e, 0), OR, M.Metal, 0.2)
		local rng = Random.new(7)
		for _ = 1, 9 do
			local x, z = rng:NextNumber(-0.42, 0.42) * L, rng:NextNumber(-0.35, 0.35) * P
			local y = H + 0.05 * e + math.sqrt(math.max(0, 1 - (x / (L * 0.48)) ^ 2 - (z / (P * 0.45)) ^ 2)) * 0.6 * e
			piece(m, cf * CFrame.new(x, y, z) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 6), rng:NextNumber(-0.6, 0.6)), 0.38 * e)
		end
		gemme(m, cf * CFrame.new(-0.6 * e, H + 0.55 * e, -0.3 * e) * CFrame.Angles(0.2, 0.6, 0.3), 0.45 * e, RUBIS)
		gemme(m, cf * CFrame.new(0.7 * e, H + 0.5 * e, 0.1 * e) * CFrame.Angles(-0.2, 0.2, 0.1), 0.4 * e, SAPHIR)
		gemme(m, cf * CFrame.new(0.05 * e, H + 0.7 * e, 0.25 * e) * CFrame.Angles(0.1, 1, -0.2), 0.42 * e, EMERAUDE)
	end
end

-- ===== Bourse (petite) =====
local function bourseOr(m: Model, cf: CFrame)
	ovale(m, Vector3.new(1.6, 1.5, 1.5), cf * CFrame.new(0, 0.72, 0), CUIR, M.Leather)
	disque(m, 0.35, 0.3, cf * CFrame.new(0, 1.5, 0), CUIR:Lerp(NOIR, 0.15), M.Leather)
	anneau(m, 0.4, 0.1, 0.12, cf * CFrame.new(0, 1.45, 0), Color3.fromRGB(214, 176, 110), M.Fabric, 0, 12)
	for k = 0, 5 do
		ovale(m, Vector3.new(0.35, 0.45, 0.25), cf * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(0, 1.75, 0.3) * CFrame.Angles(-0.4, 0, 0),
			CUIR:Lerp(BLANC, 0.1), M.Leather)
	end
	piece(m, cf * CFrame.new(0.05, 1.95, 0) * CFrame.Angles(math.rad(80), 0.3, 0), 0.35)
end

-- ===== Livre de la voie dorée : reliure de cuir rouge, coins et fermoir d'or, emblème en gemme =====
local function livre(m: Model)
	local cf = CFrame.new(0, 2.1, 0) * CFrame.Angles(math.rad(-12), 0, math.rad(8))
	local L, H, E = 2.8, 3.6, 0.9
	bloc(m, Vector3.new(L - 0.15, H - 0.2, E - 0.1), cf * CFrame.new(0.06, 0, 0), Color3.fromRGB(246, 236, 210), M.Fabric) -- pages
	for i = 1, 5 do -- tranche des pages
		bloc(m, Vector3.new(0.02, H - 0.25, 0.03), cf * CFrame.new(L / 2 - 0.02, 0, -E / 2 + 0.1 + i * 0.12), Color3.fromRGB(200, 186, 160))
	end
	for _, z in {-1, 1} do -- plats de la couverture
		bloc(m, Vector3.new(L, H, 0.12), cf * CFrame.new(0, 0, z * (E / 2)), Color3.fromRGB(150, 22, 36), M.Leather)
	end
	bloc(m, Vector3.new(0.3, H, E + 0.12), cf * CFrame.new(-L / 2, 0, 0), Color3.fromRGB(120, 16, 28), M.Leather) -- dos
	for _, y in {-1.2, -0.4, 0.4, 1.2} do -- nervures dorées du dos
		bloc(m, Vector3.new(0.34, 0.1, E + 0.16), cf * CFrame.new(-L / 2, y, 0), OR, M.Metal, 0.25)
	end
	-- coins d'or
	for _, x in {-1, 1} do
		for _, y in {-1, 1} do
			bloc(m, Vector3.new(0.5, 0.5, 0.16), cf * CFrame.new(x * (L / 2 - 0.2), y * (H / 2 - 0.2), -E / 2 - 0.02) * CFrame.Angles(0, 0, math.rad(45)),
				OR, M.Metal, 0.3)
		end
	end
	-- cadre doré et emblème : losange d'or, rubis central
	local face = cf * CFrame.new(0.1, 0, -E / 2 - 0.07)
	for _, y in {-1, 1} do
		bloc(m, Vector3.new(L * 0.7, 0.08, 0.04), face * CFrame.new(0, y * H * 0.36, 0), OR_CLAIR, M.Metal, 0.3)
	end
	for _, x in {-1, 1} do
		bloc(m, Vector3.new(0.08, H * 0.72, 0.04), face * CFrame.new(x * L * 0.35, 0, 0), OR_CLAIR, M.Metal, 0.3)
	end
	bloc(m, Vector3.new(1.0, 1.0, 0.1), face * CFrame.Angles(0, 0, math.rad(45)), OR, M.Metal, 0.3)
	bloc(m, Vector3.new(0.7, 0.7, 0.12), face * CFrame.new(0, 0, -0.02) * CFrame.Angles(0, 0, math.rad(45)), OR_FONCE, M.Metal, 0.2)
	gemme(m, face * CFrame.new(0, 0, -0.12) * CFrame.Angles(math.rad(90), 0, 0), 0.5, RUBIS)
	-- fermoir
	bloc(m, Vector3.new(0.7, 0.4, 0.14), cf * CFrame.new(L / 2 + 0.15, 0, -E / 2 + 0.05), OR, M.Metal, 0.3)
	bloc(m, Vector3.new(0.12, 0.4, E + 0.2), cf * CFrame.new(L / 2 + 0.05, 0, 0), OR_FONCE, M.Metal, 0.25)
	-- signet bleu
	bloc(m, Vector3.new(0.25, 1.0, 0.03), cf * CFrame.new(0.5, -H / 2 - 0.45, 0) * CFrame.Angles(0, 0, 0.15), Color3.fromRGB(40, 110, 230), M.Fabric)
	-- socle de pièces et éclats
	pile(m, CFrame.new(1.7, 0, -0.6), 3, 0.42, 5)
	pile(m, CFrame.new(-1.6, 0, -0.3), 5, 0.42, 9)
	eclat(m, Vector3.new(1.7, 4.2, -0.6), 0.5)
	eclat(m, Vector3.new(-1.5, 3.4, -0.8), 0.35)
end

-- ===== Enclume de forge, marteau et lingot chauffé à blanc =====
local function enclume(m: Model)
	local A, A2 = Color3.fromRGB(58, 60, 68), Color3.fromRGB(86, 90, 100)
	-- pied évasé
	bloc(m, Vector3.new(2.4, 0.5, 1.6), CFrame.new(0, 0.25, 0), A, M.Metal, 0.12)
	bloc(m, Vector3.new(1.7, 0.4, 1.2), CFrame.new(0, 0.7, 0), A, M.Metal, 0.12)
	bloc(m, Vector3.new(1.0, 0.9, 0.85), CFrame.new(0, 1.3, 0), A, M.Metal, 0.12)
	-- table et bigorne (corne)
	bloc(m, Vector3.new(2.8, 0.7, 1.25), CFrame.new(0.1, 2.05, 0), A2, M.Metal, 0.18)
	bloc(m, Vector3.new(2.7, 0.06, 1.15), CFrame.new(0.1, 2.42, 0), Color3.fromRGB(150, 156, 168), M.Metal, 0.3)
	local corne = CFrame.new(-1.3, 2.15, 0)
	for i = 0, 3 do
		local t = i / 3
		bloc(m, Vector3.new(0.5, 0.55 - t * 0.35, 0.9 - t * 0.6), corne * CFrame.new(-i * 0.38, -t * 0.05, 0), A2, M.Metal, 0.18)
	end
	bloc(m, Vector3.new(0.55, 0.55, 0.9), CFrame.new(1.65, 2.0, 0), A2, M.Metal, 0.18) -- talon
	-- billot de bois sous l'enclume
	disque(m, 1.5, 0.5, CFrame.new(0, -0.25, 0), BOIS, M.Wood)
	-- lingot chauffé (néon orangé + cœur jaune)
	bloc(m, Vector3.new(1.4, 0.26, 0.5), CFrame.new(0.3, 2.58, -0.1) * CFrame.Angles(0, 0.2, 0), Color3.fromRGB(255, 110, 20), M.Neon)
	bloc(m, Vector3.new(0.8, 0.27, 0.3), CFrame.new(0.3, 2.6, -0.1) * CFrame.Angles(0, 0.2, 0), Color3.fromRGB(255, 220, 90), M.Neon)
	for k, p in {{0.9, 3.1, -0.4}, {-0.2, 3.3, 0.2}, {0.6, 3.6, 0.3}, {1.3, 2.9, 0.2}} do
		bloc(m, Vector3.new(0.12, 0.12, 0.12), CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(k, k * 2, 0), Color3.fromRGB(255, 180, 60), M.Neon)
	end
	-- marteau posé en travers
	local manche = CFrame.new(-0.2, 2.85, 0.35) * CFrame.Angles(0, -0.5, math.rad(-12))
	bloc(m, Vector3.new(2.6, 0.2, 0.2), manche, BOIS:Lerp(BOIS_FONCE, 0.2), M.Wood)
	bloc(m, Vector3.new(0.5, 0.6, 0.55), manche * CFrame.new(1.25, 0.05, 0), FER, M.Metal, 0.2)
	bloc(m, Vector3.new(0.12, 0.66, 0.6), manche * CFrame.new(1.52, 0.05, 0), Color3.fromRGB(160, 164, 176), M.Metal, 0.3)
	bloc(m, Vector3.new(0.3, 0.24, 0.24), manche * CFrame.new(-1.2, 0, 0), Color3.fromRGB(60, 34, 18), M.Leather)
end

-- ===== Éclair de cristal violet (boost) =====
local function eclair(m: Model)
	local VIOLET = Color3.fromRGB(176, 90, 255)
	local segments = {
		{Vector3.new(0.35, 3.6, 0), Vector3.new(-0.45, 1.9, 0)},
		{Vector3.new(-0.45, 1.9, 0), Vector3.new(0.55, 1.75, 0)},
		{Vector3.new(0.55, 1.75, 0), Vector3.new(-0.35, 0, 0)},
	}
	for i, s in segments do
		local a, b = s[1], s[2]
		local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, 0, 0)
		local long = (b - a).Magnitude + 0.35
		bloc(m, Vector3.new(0.42, 0.24, long), cf, VIOLET:Lerp(BLANC, 0.35), M.Neon)
		bloc(m, Vector3.new(0.7, 0.42, long + 0.15), cf, VIOLET, M.Glass, 0.4).Transparency = 0.35
		if i == 3 then
			bloc(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(b) * CFrame.Angles(0.6, 0.6, 0), BLANC, M.Neon)
		end
	end
	-- sablier doré derrière (durée) et anneau d'énergie
	local sab = CFrame.new(1.25, 1.2, 0.6)
	for _, y in {-1, 1} do
		disque(m, 0.55, 0.14, sab * CFrame.new(0, y * 0.85, 0), OR, M.Metal, 0.3)
		ovale(m, Vector3.new(0.85, 0.9, 0.85), sab * CFrame.new(0, y * 0.4, 0), Color3.fromRGB(200, 230, 255), M.Glass, 0.3).Transparency = 0.55
	end
	for _, x in {-1, 1} do
		bloc(m, Vector3.new(0.1, 1.7, 0.1), sab * CFrame.new(x * 0.45, 0, 0), OR_FONCE, M.Metal, 0.2)
	end
	ovale(m, Vector3.new(0.6, 0.35, 0.6), sab * CFrame.new(0, -0.62, 0), Color3.fromRGB(255, 214, 120), M.Sand)
	anneau(m, 1.5, 0.08, 0.08, CFrame.new(0, 1.8, 0) * CFrame.Angles(math.rad(70), 0, math.rad(15)), VIOLET, M.Neon, 0, 22)
	eclat(m, Vector3.new(-1.1, 3.0, -0.2), 0.45, Color3.fromRGB(220, 180, 255))
	eclat(m, Vector3.new(1.0, 3.3, -0.3), 0.3, Color3.fromRGB(220, 180, 255))
end

-- ===== Vente à distance : caisse de minerais, pièces en vol et portail bleu =====
local function venteDistance(m: Model)
	-- caisse en bois cerclée
	coffre(m, CFrame.new(-0.6, 0, 0), 0.75, false)
	ovale(m, Vector3.new(2.2, 0.8, 1.4), CFrame.new(-0.6, 1.25, 0), Color3.fromRGB(110, 100, 96), M.Slate)
	gemme(m, CFrame.new(-1.1, 1.65, -0.2) * CFrame.Angles(0.3, 0.2, 0.4), 0.45, RUBIS)
	cristal(m, CFrame.new(-0.4, 1.95, 0.1) * CFrame.Angles(0.1, 0.4, -0.25), 1.2, 0.4, Color3.fromRGB(90, 200, 255))
	bloc(m, Vector3.new(0.8, 0.28, 0.4), CFrame.new(0.05, 1.55, -0.25) * CFrame.Angles(0.2, 0.5, 0.3), OR, M.Metal, 0.3)
	-- portail : anneau de pierre runique + vortex de néon bleu
	local portail = CFrame.new(2.1, 1.9, 0.3) * CFrame.Angles(0, math.rad(-35), 0)
	anneau(m, 1.35, 0.3, 0.42, portail * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(96, 92, 110), M.Slate, 0, 22)
	for k = 0, 5 do
		bloc(m, Vector3.new(0.18, 0.18, 0.12), portail * CFrame.Angles(0, 0, k / 6 * math.pi * 2) * CFrame.new(0, 1.35, -0.22), Color3.fromRGB(120, 220, 255), M.Neon)
	end
	disque(m, 1.12, 0.06, portail * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(40, 140, 255), M.Neon).Transparency = 0.25
	disque(m, 0.7, 0.08, portail * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(170, 235, 255), M.Neon).Transparency = 0.1
	-- pièces aspirées vers le portail
	for i = 0, 3 do
		local t = i / 3
		local pos = Vector3.new(0.2, 1.9, -0.1):Lerp(Vector3.new(1.8, 2.2, 0.2), t) + Vector3.new(0, math.sin(t * math.pi) * 0.7, 0)
		piece(m, CFrame.new(pos) * CFrame.Angles(math.rad(70) - t, t * 2, 0.3), 0.32 - t * 0.06)
	end
	-- pièces gagnées qui ressortent
	pile(m, CFrame.new(2.4, 0, -1.2), 4, 0.4, 11)
end

-- ===== Pluie d'or : pièces qui tombent en spirale sur un tas =====
local function pluie(m: Model)
	ovale(m, Vector3.new(3.4, 1.2, 3.0), CFrame.new(0, 0.3, 0), OR, M.Metal, 0.2)
	local rng = Random.new(21)
	for _ = 1, 8 do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(0.2, 1.3)
		piece(m, CFrame.new(math.cos(a) * r, 0.75 + (1.3 - r) * 0.12, math.sin(a) * r) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), a, rng:NextNumber(-0.5, 0.5)), 0.42)
	end
	for i = 0, 9 do
		local a = i * 0.9
		local y = 1.8 + i * 0.38
		piece(m, CFrame.new(math.cos(a) * (0.6 + i * 0.07), y, math.sin(a) * (0.6 + i * 0.07)) * CFrame.Angles(a * 1.3, a, a * 0.7), 0.4)
	end
	for _, p in {Vector3.new(-1.3, 3.5, -0.5), Vector3.new(1.4, 4.4, 0.2), Vector3.new(0.2, 5.6, -0.6), Vector3.new(-0.8, 2.3, -1.1)} do
		eclat(m, p, 0.45)
	end
end

-- ===== Fête royale : couronne, fusées et bouquets de feu d'artifice =====
local function fete(m: Model)
	couronne(m, CFrame.new(0, 0, 0), 0.8)
	local function fusee(base: Vector3, dir: Vector3, c: Color3)
		local cf = CFrame.lookAt(base, base + dir) * CFrame.Angles(math.rad(-90), 0, 0)
		disque(m, 0.22, 1.3, cf * CFrame.new(0, 0.65, 0), c, M.SmoothPlastic, 0.1)
		disque(m, 0.24, 0.12, cf * CFrame.new(0, 0.3, 0), OR, M.Metal, 0.3)
		disque(m, 0.24, 0.12, cf * CFrame.new(0, 1.0, 0), OR, M.Metal, 0.3)
		bloc(m, Vector3.new(0.32, 0.32, 0.32), cf * CFrame.new(0, 1.45, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), OR, M.Metal, 0.3)
		bloc(m, Vector3.new(0.06, 0.6, 0.06), cf * CFrame.new(0, -0.3, 0), BOIS, M.Wood)
		bloc(m, Vector3.new(0.18, 0.3, 0.18), cf * CFrame.new(0, -0.12, 0), Color3.fromRGB(255, 160, 40), M.Neon)
	end
	fusee(Vector3.new(-2.0, 0.6, 0.3), Vector3.new(-0.3, 1, 0), Color3.fromRGB(220, 40, 50))
	fusee(Vector3.new(2.0, 0.6, 0.2), Vector3.new(0.3, 1, 0), Color3.fromRGB(40, 110, 230))
	-- bouquets : étoiles de néon en éventail
	local function bouquet(centre: Vector3, c: Color3, n: number, r: number)
		for k = 0, n - 1 do
			local a = k / n * math.pi * 2
			local dir = Vector3.new(math.cos(a), math.sin(a), math.sin(a * 2) * 0.3 + 0.25).Unit -- jamais vertical (lookAt)
			bloc(m, Vector3.new(0.09, 0.09, r), CFrame.lookAt(centre + dir * r / 2, centre + dir * r), c, M.Neon)
			bloc(m, Vector3.new(0.22, 0.22, 0.22), CFrame.new(centre + dir * r) * CFrame.Angles(a, a, 0), c:Lerp(BLANC, 0.4), M.Neon)
		end
		bloc(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(centre), BLANC, M.Neon, 0, Enum.PartType.Ball)
	end
	bouquet(Vector3.new(-2.2, 4.4, 0.4), Color3.fromRGB(255, 90, 120), 10, 1.0)
	bouquet(Vector3.new(2.3, 4.7, 0.2), Color3.fromRGB(90, 200, 255), 10, 1.1)
	bouquet(Vector3.new(0.1, 5.2, 1.0), OR_CLAIR, 12, 1.2)
end

-- ===== Bénédiction du roi : couronne qui flotte au-dessus d'un halo et d'un rayon de lumière =====
local function benediction(m: Model)
	couronne(m, CFrame.new(0, 1.3, 0), 0.9)
	anneau(m, 1.9, 0.12, 0.12, CFrame.new(0, 0.6, 0), OR_CLAIR, M.Neon, 0, 26)
	anneau(m, 1.3, 0.1, 0.1, CFrame.new(0, 0.2, 0), OR, M.Neon, 0, 22)
	disque(m, 1.7, 0.08, CFrame.new(0, -0.05, 0), Color3.fromRGB(255, 220, 130), M.Neon).Transparency = 0.5
	bloc(m, Vector3.new(1.8, 6, 1.8), CFrame.new(0, 2.6, 0), Color3.fromRGB(255, 236, 170), M.Neon).Transparency = 0.85
	for _, p in {Vector3.new(-1.6, 3.4, -0.4), Vector3.new(1.5, 3.8, -0.2), Vector3.new(0.6, 4.6, -0.8)} do
		eclat(m, p, 0.4)
	end
end

local function tresor(m: Model, taille: number)
	if taille == 1 then -- bourse et petites piles
		bourseOr(m, CFrame.new(-0.4, 0, 0.2))
		pile(m, CFrame.new(0.9, 0, -0.5), 5, 0.45, 2)
		pile(m, CFrame.new(1.6, 0, 0.2), 3, 0.45, 4)
		piece(m, CFrame.new(0.4, 0.4, -1.2) * CFrame.Angles(math.rad(78), 0.4, 0), 0.45)
	elseif taille == 2 then -- coffre ouvert rempli
		coffre(m, CFrame.new(), 1, true)
		pile(m, CFrame.new(2.1, 0, -0.8), 4, 0.42, 6)
		piece(m, CFrame.new(-2.0, 0.35, -1.0) * CFrame.Angles(math.rad(75), 0.8, 0), 0.42)
	else -- trésor : coffre, montagne d'or, lingots, gemmes, calice
		coffre(m, CFrame.new(0.3, 0, 0.6), 0.9, true)
		ovale(m, Vector3.new(5.2, 1.6, 3.6), CFrame.new(0, 0.2, -0.4), OR, M.Metal, 0.2)
		for _, p in {{-1.6, 0.9, -1.1, 0.3}, {-0.6, 0.8, -1.6, -0.4}, {1.8, 0.7, -1.0, 0.9}} do
			bloc(m, Vector3.new(1.0, 0.34, 0.5), CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0.15, p[4], 0.1), OR, M.Metal, 0.3)
			bloc(m, Vector3.new(0.8, 0.06, 0.35), CFrame.new(p[1], p[2] + 0.2, p[3]) * CFrame.Angles(0.15, p[4], 0.1), OR_CLAIR, M.Metal, 0.35)
		end
		local rng = Random.new(42)
		for _ = 1, 12 do
			local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0.3, 2.3)
			piece(m, CFrame.new(math.cos(a) * r, 0.8 + (2.3 - r) * 0.15, -0.4 + math.sin(a) * r * 0.65) * CFrame.Angles(rng:NextNumber(-0.7, 0.7), a,
				rng:NextNumber(-0.7, 0.7)), 0.42)
		end
		gemme(m, CFrame.new(-2.1, 1.0, -0.2) * CFrame.Angles(0.2, 0.5, 0.2), 0.6, RUBIS)
		gemme(m, CFrame.new(1.2, 1.1, -1.6) * CFrame.Angles(-0.2, 0.3, 0.1), 0.55, SAPHIR)
		gemme(m, CFrame.new(0.2, 1.2, -1.9) * CFrame.Angles(0.1, 1.0, -0.2), 0.5, EMERAUDE)
		-- calice
		local cal = CFrame.new(-1.9, 0.7, 0.9)
		disque(m, 0.4, 0.12, cal, OR, M.Metal, 0.3)
		disque(m, 0.09, 0.8, cal * CFrame.new(0, 0.45, 0), OR, M.Metal, 0.3)
		ovale(m, Vector3.new(0.8, 0.7, 0.8), cal * CFrame.new(0, 1.05, 0), OR, M.Metal, 0.3)
		disque(m, 0.36, 0.08, cal * CFrame.new(0, 1.38, 0), RUBIS:Lerp(NOIR, 0.3), M.Glass, 0.3)
		gemme(m, cal * CFrame.new(0, 1.0, -0.4) * CFrame.Angles(math.rad(90), 0, 0), 0.22, SAPHIR)
		eclat(m, Vector3.new(1.4, 3.0, -0.4), 0.5)
		eclat(m, Vector3.new(-1.0, 2.8, -1.2), 0.4)
	end
end

local CONSTRUCTEURS: {[string]: (Model) -> ()} = {
	VIP = function(m) couronne(m, CFrame.new()) end,
	GrandSac = sac,
	VenteDistance = venteDistance,
	OutilsRenforces = enclume,
	Boost30 = eclair,
	Boost120 = eclair,
	PiecesS = function(m) tresor(m, 1) end,
	PiecesM = function(m) tresor(m, 2) end,
	PiecesL = function(m) tresor(m, 3) end,
	CarnetDore = livre,
	Benediction = benediction,
	PluieOr = pluie,
	FeteRoyale = fete,
}

function ModelesOffres.existe(cle: string): boolean
	return CONSTRUCTEURS[cle] ~= nil
end

function ModelesOffres.construire(cle: string): Model?
	local f = CONSTRUCTEURS[cle]
	if not f then return nil end
	local m = Instance.new("Model")
	m.Name = cle
	local ok, err = pcall(f, m)
	if not ok then
		warn("[ModelesOffres] " .. cle .. " : " .. tostring(err))
		m:Destroy()
		return nil
	end
	return m
end

return ModelesOffres
