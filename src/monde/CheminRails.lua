-- Anciens rails : chemin de planches et de rails entre le quai des profondeurs, les tunnels privés et les grottes coop.
-- Plaque tournante au centre, voie en arc devant les six tunnels, voie de garage (petit train, grue, minerais),
-- portiques et guirlandes (bleu = tunnels privés, violet = grottes coop). Maquette : blender/chemins_caverne.py (idée 4).
--
-- Repère local de la maquette : x = X du monde, y = -(Z) - 425 ; (0, 0) est le centre de la caverne, +y va vers les tunnels.
-- À garder libre : les cercles, la dalle des grottes et les points de retour des mines privées (D.RETOUR_AVANCE, r = 47).
-- Décor seulement : les planches suivent le terrain réel et sont solides, les rails ne gênent pas la marche.
-- Ne pas nommer une pièce « Wagonnet » ou « Minerai » : d'autres scripts s'en servent (Wagonnets, MineraisWagons).
local D = require(script.Parent.Disposition)
local O = require(script.Parent.Outils)
local B = require(script.Parent.Batiments)
local M, C = O.M, O.C

local Chemin = {}

local VERSION = 2 -- à augmenter pour reconstruire le chemin d'une carte figée

local R_CERCLE = 5.5
local R_ARC = 45 -- voie en arc, entre le centre et les cercles (r = 55,5)
local PLAQUE, R_PLAQUE = Vector2.new(-3, 7), 7.2
local ECART_RAIL = 1.7
local COOP = Vector2.new(37, -9) -- milieu du bord de la dalle des grottes (Grottes.server)
local DEPART = Vector2.new(-13.45, D.CAVERNE_CENTRE.Z - D.QUAI_BAS.Z + 0.65) -- la première planche touche le bord du quai
local H_QUAI = D.CAVERNE_SOL + 2.08 -- planches juste au-dessus du quai (QUAI_DESSUS dans Mine.lua)
local PROLONGE_OUEST = 8 -- la voie en arc continue tout droit après le tunnel I
local ROMAINS = {"I", "II", "III", "IV", "V", "VI"}

local ACIER = Color3.fromRGB(88, 82, 80) -- sombre : la caverne éclaircit beaucoup le métal
local ROUILLE = Color3.fromRGB(112, 64, 42)
local GRAVIER = Color3.fromRGB(92, 84, 88)
local CHARBON = Color3.fromRGB(34, 33, 40)
local OR = Color3.fromRGB(196, 146, 66)
local BLEU = C.Cristal:Lerp(Color3.new(), 0.3) -- néons assombris : pas d'éblouissement
local VIOLET = C.CristalViolet:Lerp(Color3.new(), 0.25)
local VIOLET_CLAIR = Color3.fromRGB(226, 200, 255) -- texte lisible sur le bois
local FEUILLES = {Color3.fromRGB(78, 120, 42), Color3.fromRGB(58, 96, 34)}
local FLEURS = {Color3.fromRGB(212, 83, 126), Color3.fromRGB(239, 159, 39), Color3.fromRGB(127, 119, 221), Color3.fromRGB(240, 226, 190)}
local PLANCHES = {C.Bois, C.BoisClair, C.Bois:Lerp(C.BoisFonce, 0.45), C.Bois:Lerp(C.BoisClair, 0.5)}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = {workspace.Terrain}
params.IgnoreWater = true

-- ================= Outils =================

local function sol(p: Vector2): number
	local hit = workspace:Raycast(Vector3.new(p.X, D.CAVERNE_SOL + 10, D.CAVERNE_CENTRE.Z - p.Y), Vector3.new(0, -16, 0), params)
	return if hit then hit.Position.Y else D.CAVERNE_SOL + 2
end

local function point(p: Vector2, y: number): Vector3
	return Vector3.new(p.X, y, D.CAVERNE_CENTRE.Z - p.Y)
end

-- Repère posé en p à la hauteur y, -Z vers la direction t (X à droite)
local function repere(p: Vector2, y: number, t: Vector2): CFrame
	local pos = point(p, y)
	return CFrame.lookAt(pos, pos + Vector3.new(t.X, 0, -t.Y))
end

local function auSol(x: number, y: number, t: Vector2?): CFrame
	local p = Vector2.new(x, y)
	return repere(p, sol(p), t or Vector2.yAxis)
end

local function angle(a: number): Vector2
	return Vector2.new(math.cos(a), math.sin(a))
end

local function gauche(t: Vector2): Vector2
	return Vector2.new(-t.Y, t.X)
end

local function deco(parent, taille, cf, couleur, mat, nom)
	local p = O.decor(O.bloc(parent, taille, cf, couleur, mat, nom))
	p.CastShadow = false
	return p
end

local function rond(parent, epaisseur, diametre, cf, couleur, mat, nom)
	local p = O.decor(O.cylindre(parent, epaisseur, diametre, cf, couleur, mat, nom))
	p.CastShadow = false
	return p
end

local function solide(parent, taille, cf, couleur, mat, nom)
	local p = O.bloc(parent, taille, cf, couleur, mat, nom)
	p.CanTouch = false
	return p
end

local function barre(parent, a, b, ep, couleur, mat, nom)
	return deco(parent, Vector3.new(ep, ep, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), couleur, mat, nom)
end

local function lanterne(parent, cf, couleur, portee: number?)
	local coeur = deco(parent, Vector3.new(0.6, 0.85, 0.6), cf, couleur, M.Neon, "Flamme")
	for _, y in {-0.52, 0.52} do
		deco(parent, Vector3.new(0.95, 0.2, 0.95), cf * CFrame.new(0, y, 0), C.Fer, M.Metal, "Lanterne")
	end
	if portee then O.lumiere(coeur, couleur, 1.2, portee) end
end

local function eclat(parent, cf, h, couleur)
	local r = h * 0.3
	local axe = cf * CFrame.Angles(0, math.rad(45), 0)
	deco(parent, Vector3.new(r * 0.5, h * 0.9, r * 0.5), axe * CFrame.new(0, h * 0.45, 0), couleur:Lerp(Color3.new(), 0.25), M.Neon, "CoeurEclat")
	local gaine = deco(parent, Vector3.new(r, h, r), axe * CFrame.new(0, h / 2, 0), couleur, M.Verre, "Eclat")
	gaine.Transparency = 0.35
	deco(parent, Vector3.one * r * 0.72, cf * CFrame.new(0, h, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35.3)), couleur, M.Verre, "PointeEclat").Transparency = 0.3
end

local function touffe(parent, cf, h, couleur, rng)
	eclat(parent, cf * CFrame.new(0, -0.3, 0), h, couleur)
	for _ = 1, 3 do
		eclat(parent, cf * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0) * CFrame.new(0, -0.3, -h * 0.25) * CFrame.Angles(-rng:NextNumber(0.3, 0.6), 0, 0),
			h * rng:NextNumber(0.4, 0.65), couleur)
	end
end

local function fleurir(parent, cf, lx, lz, rng)
	deco(parent, Vector3.new(lx, 0.55, lz), cf * CFrame.new(0, 0.27, 0), FEUILLES[1], M.Herbe, "Feuillage")
	deco(parent, Vector3.new(lx * 0.55, 0.45, lz * 0.5), cf * CFrame.new(lx * 0.1, 0.7, lz * 0.1), FEUILLES[2], M.Herbe, "Feuillage")
	for _ = 1, math.floor(4 + 1.5 * math.max(lx, lz)) do
		deco(parent, Vector3.one * 0.3, cf * CFrame.new(rng:NextNumber(-0.42, 0.42) * lx, rng:NextNumber(0.6, 1), rng:NextNumber(-0.42, 0.42) * lz),
			FLEURS[rng:NextInteger(1, #FLEURS)], M.Lisse, "Fleur")
	end
end

-- ================= Tracés =================

-- Courbe de Catmull-Rom passant par les points, échantillonnée tous les 0,5 stud : {{p, t, h}}
local PAS = 0.5
local function courbe(pts: {Vector2}, largeur: number, hPlaque: number)
	local q = table.clone(pts)
	table.insert(q, 1, pts[1] * 2 - pts[2])
	table.insert(q, pts[#pts] * 2 - pts[#pts - 1])
	local brut = {}
	for i = 2, #q - 2 do
		local a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
		for k = 0, 39 do
			local t = k / 40
			table.insert(brut, (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t ^ 2 + (b * 3 - a - c * 3 + d) * t ^ 3) / 2)
		end
	end
	table.insert(brut, pts[#pts])
	local trace, reste = {}, 0
	for i = 1, #brut - 1 do
		local a, b = brut[i], brut[i + 1]
		local L = (b - a).Magnitude
		if L > 1e-4 then
			while reste <= L do
				table.insert(trace, {p = a:Lerp(b, reste / L), t = (b - a) / L, h = 0})
				reste += PAS
			end
			reste -= L
		end
	end
	-- hauteur : point le plus haut du terrain sous la planche, puis lissage ; rejoint la plaque tournante et le quai en pente douce
	local haut = {}
	for i, e in trace do
		local n = gauche(e.t) * largeur / 2
		haut[i] = math.max(sol(e.p), sol(e.p + n), sol(e.p - n), sol(e.p + n / 2), sol(e.p - n / 2))
	end
	for i, e in trace do
		local somme, nombre = 0, 0
		for j = math.max(1, i - 6), math.min(#trace, i + 6) do
			local m = haut[j]
			for k = math.max(1, j - 3), math.min(#trace, j + 3) do m = math.max(m, haut[k]) end
			somme += m
			nombre += 1
		end
		e.h = math.max(somme / nombre, hPlaque - math.max(0, (e.p - PLAQUE).Magnitude - R_PLAQUE) * 0.08,
			H_QUAI - (e.p - DEPART).Magnitude * 0.08)
	end
	return trace
end

local cercles = {}
for i, porte in D.PORTES do
	local centre = Vector2.new(porte.X, D.CAVERNE_CENTRE.Z - porte.Z)
	cercles[i] = centre - centre.Unit * D.CERCLES_AVANCE
end

local function permis(q: Vector2): boolean
	for _, c in cercles do
		if (q - c).Magnitude < R_CERCLE + 0.4 then return false end
	end
	return q.X < 36.8 or q.Y > 10.6 -- dalle des grottes coop
end

-- ================= Voies =================

local function poserVoie(parent, posees, pts, rng, hPlaque, largeur: number?)
	local L = largeur or 6.5
	local trace = courbe(pts, L, hPlaque)
	local g = O.modele(parent, "Voie")
	local niveau = #posees % 4 * 0.015 -- ballasts de deux voies jamais au même niveau (pas de scintillement)
	local function degage(q, marge)
		if not permis(q) then return false end
		for _, v in posees do
			for k = 1, #v.trace, 2 do
				local e = v.trace[k]
				local d = q - e.p
				local demi = v.largeur / 2 + marge
				if v.rond then
					if d.Magnitude < demi then return false end
				elseif math.abs(d:Dot(e.t)) < 0.75 and math.abs(d:Dot(gauche(e.t))) < demi then
					return false -- mesuré en travers de la voie : pas de trou au bout d'une voie
				end
			end
		end
		return true
	end

	for i = 1, #trace, 6 do -- ballast : un bloc tous les 3 studs
		local e = trace[math.min(i + 3, #trace)]
		if degage(e.p, 0) then
			local alterne = i // 6 % 2 * 0.03
			deco(g, Vector3.new(L + 2, 0.8, 3.5), repere(e.p, e.h - 0.35 + niveau + alterne, e.t), GRAVIER, M.Gravier, "Ballast")
		end
	end
	local n = 0
	for i = 1, #trace, 3 do -- planche solide tous les 1,5 stud
		local e = trace[i]
		n += 1
		if degage(e.p, -0.3) then
			local cf = repere(e.p, e.h - 0.05 + n % 2 * 0.03, e.t)
			solide(g, Vector3.new(L + rng:NextNumber(-0.3, 0.3), 0.6, 1.4), cf * CFrame.Angles(0, rng:NextNumber(-0.015, 0.015), 0),
				PLANCHES[(n * 3 + n // 3) % #PLANCHES + 1], M.Planches, "Planche").CastShadow = false
			if n % 3 == 0 then
				for _, s in {-1, 1} do
					deco(g, Vector3.new(0.9, 0.14, 0.5), cf * CFrame.new(s * ECART_RAIL, 0.33, 0), C.Fer, M.Metal, "Fixation")
				end
			end
		end
	end
	for _, s in {-1, 1} do
		for i = 1, #trace - 1, 5 do -- rail et longrine : un segment tous les 2,5 studs
			local a, b = trace[i], trace[math.min(i + 5, #trace)]
			local function segment(decalage, ep, haut, dy, couleur, mat, nom, filtre)
				local pa, pb = a.p + gauche(a.t) * decalage, b.p + gauche(b.t) * decalage
				if (pb - pa).Magnitude < 0.2 or not filtre((pa + pb) / 2) then return end
				local va, vb = point(pa, a.h + dy), point(pb, b.h + dy)
				deco(g, Vector3.new(ep, haut, (vb - va).Magnitude + 0.08), CFrame.lookAt((va + vb) / 2, vb), couleur, mat, nom)
			end
			segment(s * ECART_RAIL, 0.24, 0.2, 0.36, ACIER, M.Metal, "Rail", permis)
			segment(s * (L / 2 + 0.2), 0.42, 0.75, 0, C.BoisFonce, M.Bois, "Longrine", function(q) return degage(q, 0.25) end)
			if rng:NextNumber() < 0.4 then
				local q = a.p + gauche(a.t) * s * (L / 2 + rng:NextNumber(0.8, 1.4))
				if degage(q, 0.6) then
					local e = rng:NextNumber(0.4, 0.8)
					deco(g, Vector3.new(e, e * 0.8, e), CFrame.new(point(q, sol(q) + e * 0.2)) * CFrame.Angles(0, rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)),
						C.PierreFoncee, M.Roche, "Caillou")
				end
			end
		end
	end
	table.insert(posees, {trace = trace, largeur = L})
	return trace
end

local function plaqueTournante(parent, h, axe: Vector2)
	local g = O.modele(parent, "PlaqueTournante")
	local centre = repere(PLAQUE, h, axe)
	rond(g, 0.8, 2 * R_PLAQUE + 2.4, centre * CFrame.new(0, -0.36, 0), GRAVIER, M.Gravier, "Ballast")
	local fond = O.cylindre(g, 0.9, 2 * R_PLAQUE, centre * CFrame.new(0, -0.33, 0), C.PierreFoncee, M.Ardoise, "Fond")
	fond.CanTouch = false
	fond.CastShadow = false
	local n = 11
	for k = 1, n do
		local d = (k - (n + 1) / 2) * 1.08
		local demi = math.sqrt(math.max(0, (R_PLAQUE - 1.15) ^ 2 - (math.abs(d) + 0.5) ^ 2))
		solide(g, Vector3.new(2 * demi, 0.3, 1), centre * CFrame.new(0, 0.1, -d), PLANCHES[k * 3 % #PLANCHES + 1], M.Planches, "Planche").CastShadow = false
	end
	local demiRail = math.sqrt((R_PLAQUE - 1.1) ^ 2 - ECART_RAIL ^ 2)
	for _, s in {-1, 1} do
		deco(g, Vector3.new(0.24, 0.2, 2 * demiRail), centre * CFrame.new(s * ECART_RAIL, 0.34, 0), ACIER, M.Metal, "Rail")
	end
	for _, c in {{R_PLAQUE - 0.2, 0.42, 0.3, OR}, {R_PLAQUE - 0.85, 0.24, 0.26, ACIER}} do
		local segments = 36
		local longueur = 2 * (c[1] + c[2] / 2) * math.tan(math.pi / segments)
		for k = 0, segments - 1 do
			deco(g, Vector3.new(longueur, c[3], c[2]), centre * CFrame.Angles(0, k * 2 * math.pi / segments, 0) * CFrame.new(0, 0.18 + k % 2 * 0.015, -c[1]),
				c[4], M.Metal, "Couronne")
		end
	end
	rond(g, 0.4, 2.3, centre * CFrame.new(0, 0.15, 0), OR, M.Metal, "Moyeu")
	local coeur = rond(g, 0.46, 1.5, centre * CFrame.new(0, 0.15, 0), BLEU, M.Neon, "CoeurMoyeu")
	O.lumiere(coeur, C.Cristal, 0.9, 14)
end

-- ================= Portiques, mâts, panneaux =================

local function enseigne(parent, taille, cf, texte, couleur)
	local p = deco(parent, taille, cf, C.Bois, M.Planches, "Panneau")
	O.texte(p, Enum.NormalId.Back, texte, {police = Enum.Font.GrenzeGotisch, ppp = 60, couleur = couleur, lumiere = 0})
	return p
end

-- Portique à franchir dans le sens -Z de cf ; l'enseigne fait face à l'arrivant
local function portique(parent, cf, largeur, texte, couleur, couleurTexte, rng)
	local g = O.modele(parent, "Portique")
	local H = 10.5
	for _, s in {-1, 1} do
		local x = s * (largeur / 2 + 0.7)
		solide(g, Vector3.new(1.8, 2.2, 1.8), cf * CFrame.new(x, 0.3, 0), C.Pierre, M.Pierre, "Socle")
		deco(g, Vector3.new(1.95, 0.2, 1.95), cf * CFrame.new(x, 1.4, 0), OR, M.Metal, "Bague")
		solide(g, Vector3.new(0.95, H, 0.95), cf * CFrame.new(x, H / 2, 0), C.BoisFonce, M.Bois, "Montant")
		deco(g, Vector3.new(0.5, 3, 0.6), cf * CFrame.new(x - s * 1.1, H - 1.2, 0) * CFrame.Angles(0, 0, -s * math.rad(45)), C.BoisFonce, M.Bois, "JambeDeForce")
		for k = 0, 6 do
			local f = cf * CFrame.new(x, 1.9 + k * 0.8, 0) * CFrame.Angles(0, k * math.rad(75), 0) * CFrame.new(0, 0, -0.58)
			deco(g, Vector3.new(0.75, 0.8, 0.3), f, FEUILLES[k % 2 + 1], M.Herbe, "Feuillage")
			deco(g, Vector3.one * 0.26, f * CFrame.new(rng:NextNumber(-0.2, 0.2), 0.1, -0.22), FLEURS[rng:NextInteger(1, #FLEURS)], M.Lisse, "Fleur")
		end
		deco(g, Vector3.new(0.12, 1.1, 0.12), cf * CFrame.new(x - s * 2, H - 0.75, 0.1), C.Fer, M.Metal, "Chaine")
		lanterne(g, cf * CFrame.new(x - s * 2, H - 1.9, 0.1), couleur, if s == 1 then 20 else nil)
	end
	deco(g, Vector3.new(largeur + 4.2, 1.1, 1.1), cf * CFrame.new(0, H + 0.4, 0), C.BoisFonce, M.Bois, "Traverse")
	for _, s in {-1, 1} do
		O.decor(O.bloc(g, Vector3.new(largeur + 4.8, 0.3, 2.1), cf * CFrame.new(0, H + 1.5, s * 0.85) * CFrame.Angles(s * 0.55, 0, 0), C.Toit, M.Tuiles, "Toit"))
	end
	local plaque = enseigne(g, Vector3.new(largeur * 0.95, 2, 0.35), cf * CFrame.new(0, H - 0.35, 0.75), texte, couleurTexte)
	for _, s in {-1, 1} do
		deco(g, Vector3.new(largeur * 0.98, 0.18, 0.45), plaque.CFrame * CFrame.new(0, s * 1.02, 0), OR, M.Metal, "Cadre")
	end
end

local H_MAT = 7.6
local function mat(parent, p: Vector2, couleur, portee: number?)
	local cf = repere(p, sol(p), Vector2.yAxis)
	local g = O.modele(parent, "Mat")
	solide(g, Vector3.new(1.3, 1.2, 1.3), cf * CFrame.new(0, 0.2, 0), C.Pierre, M.Pierre, "Socle")
	solide(g, Vector3.new(0.45, H_MAT, 0.45), cf * CFrame.new(0, H_MAT / 2 - 0.3, 0), C.BoisFonce, M.Bois, "Montant")
	deco(g, Vector3.new(0.62, 0.2, 0.62), cf * CFrame.new(0, H_MAT - 1.1, 0), OR, M.Metal, "Bague")
	lanterne(g, cf * CFrame.new(0, H_MAT + 0.3, 0), couleur, portee)
	return (cf * CFrame.new(0, H_MAT - 0.7, 0)).Position
end

local function guirlande(parent, a: Vector3, b: Vector3, couleur)
	local g = O.modele(parent, "Guirlande")
	local n = math.max(4, math.round((b - a).Magnitude / 2))
	local precedent = a
	for k = 1, n do
		local u = k / n
		local q = a:Lerp(b, u) - Vector3.new(0, 1.2 * 4 * u * (1 - u), 0)
		barre(g, precedent, q, 0.08, C.BoisFonce, M.Tissu, "Corde")
		if k < n then
			deco(g, Vector3.new(0.36, 0.45, 0.36), CFrame.new(q - Vector3.new(0, 0.3, 0)), couleur, M.Neon, "Lampion")
		end
		precedent = q
	end
end

local function suiteGuirlandes(parent, pts: {Vector2}, couleur, eclaire: number)
	local precedent
	for k, p in pts do
		local attache = mat(parent, p, couleur, if k == eclaire then 18 else nil)
		if precedent then guirlande(parent, precedent, attache, couleur) end
		precedent = attache
	end
end

local function quaisTunnels(parent)
	for i, centre in cercles do
		local g = O.modele(parent, "QuaiTunnel" .. i)
		local versCentre = -centre.Unit
		local base = math.atan2(versCentre.Y, versCentre.X)
		for k = -6, 6 do
			local u = angle(base + k * 0.21)
			local q = centre + u * 7
			if q.Magnitude > R_ARC + 3.4 and permis(q) then
				deco(g, Vector3.new(1.35, 0.5, 2), repere(q, sol(q) - 0.05 + k % 2 * 0.03, u), PLANCHES[(k + 6) % #PLANCHES + 1], M.Planches, "Planche")
			end
		end
		local p = centre + angle(base + 1.62) * 7.6
		local cf = repere(p, sol(p), -versCentre)
		solide(g, Vector3.new(1.3, 1.2, 1.3), cf * CFrame.new(0, 0.2, 0), C.Pierre, M.Pierre, "Socle")
		solide(g, Vector3.new(0.45, 5.8, 0.45), cf * CFrame.new(0, 2.8, 0), C.BoisFonce, M.Bois, "Montant")
		local plaque = enseigne(g, Vector3.new(2.3, 1.9, 0.25), cf * CFrame.new(0, 4.2, 0.36), ROMAINS[i] or tostring(i), C.Or)
		for _, s in {-1, 1} do
			deco(g, Vector3.new(2.4, 0.16, 0.32), plaque.CFrame * CFrame.new(0, s, 0), OR, M.Metal, "Cadre")
		end
		lanterne(g, cf * CFrame.new(0, 6.3, 0), BLEU)
	end
end

local function ilot(parent, rng)
	local g = O.modele(parent, "IlotFleuri")
	local cf = auSol(0, 38.6)
	solide(g, Vector3.new(3.2, 1.4, 1.9), cf * CFrame.new(0, 0.2, 0), C.Pierre, M.Pierre, "Bac")
	fleurir(g, cf * CFrame.new(0, 0.9, 0), 2.8, 1.5, rng)
	deco(g, Vector3.new(0.35, 4.6, 0.35), cf * CFrame.new(0, 2.3, -0.5), C.BoisFonce, M.Bois, "Montant")
	for s, texte in {[-1] = "I · II · III", [1] = "IV · V · VI"} do
		enseigne(g, Vector3.new(3.2, 1.1, 0.22), cf * CFrame.new(s * 1.75, 3.9, -0.25), texte, C.Cristal)
		deco(g, Vector3.new(0.78, 0.78, 0.18), cf * CFrame.new(s * 3.35, 3.9, -0.25) * CFrame.Angles(0, 0, math.rad(45)), C.Bois, M.Planches, "Fleche")
	end
end

-- ================= Voie de garage =================

-- Petit wagon de décor (cf au niveau des rails, longueur selon Z)
local function wagonDecor(parent, cf, charge, rng)
	local g = O.modele(parent, "WagonDecor")
	for _, x in {-1, 1} do
		for _, z in {-1.5, 1.5} do
			O.decor(O.disque(g, 0.3, 1.4, cf * CFrame.new(x * ECART_RAIL, 0.7, z), C.Fer, M.Metal, "Roue")).CastShadow = false
		end
	end
	solide(g, Vector3.new(3, 2, 4.8), cf * CFrame.new(0, 2.1, 0), ROUILLE, M.Rouille, "Caisse")
	for _, z in {-1.75, 0, 1.75} do
		deco(g, Vector3.new(3.16, 1.9, 0.22), cf * CFrame.new(0, 2.1, z), C.Fer, M.Metal, "Renfort")
	end
	deco(g, Vector3.new(3.35, 0.25, 5.1), cf * CFrame.new(0, 3.12, 0), C.Fer, M.Metal, "Rebord")
	if charge == "fleurs" then
		fleurir(g, cf * CFrame.new(0, 3.2, 0), 2.8, 4.4, rng)
	else
		for _ = 1, 5 do
			eclat(g, cf * CFrame.new(rng:NextNumber(-0.9, 0.9), 3, rng:NextNumber(-1.8, 1.8)) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5)),
				rng:NextNumber(1.2, 2.2), charge)
		end
	end
end

-- Grue de bois : la flèche part vers -Z de cf
local function grue(parent, cf)
	local g = O.modele(parent, "Grue")
	solide(g, Vector3.new(3.4, 1.6, 3.4), cf * CFrame.new(0, 0.3, 0), C.Pierre, M.Pierre, "Socle")
	solide(g, Vector3.new(0.9, 9.4, 0.9), cf * CFrame.new(0, 5.2, 0), C.BoisFonce, M.Bois, "Mat")
	O.decor(O.bloc(g, Vector3.new(0.7, 0.7, 8.4), cf * CFrame.new(0, 9.8, -2.6), C.Bois, M.Bois, "Fleche"))
	barre(g, (cf * CFrame.new(0, 6.6, -0.3)).Position, (cf * CFrame.new(0, 9.6, -3.6)).Position, 0.5, C.BoisFonce, M.Bois, "JambeDeForce")
	deco(g, Vector3.new(1.5, 1.3, 1.2), cf * CFrame.new(0, 9.2, 1.4), C.PierreFoncee, M.Pierre, "Contrepoids")
	O.decor(O.disque(g, 1.1, 1.8, cf * CFrame.new(0, 2.8, 0), C.Fer, M.Metal, "Treuil"))
	deco(g, Vector3.new(0.12, 3.6, 0.12), cf * CFrame.new(0, 7.8, -6), C.Fer, M.Metal, "Chaine")
	deco(g, Vector3.new(1.7, 1.2, 1.7), cf * CFrame.new(0, 5.5, -6), ROUILLE, M.Rouille, "Benne")
	for k = 0, 2 do
		eclat(g, cf * CFrame.new(-0.5 + k * 0.5, 5.8, -6 + (k % 2) * 0.4) * CFrame.Angles(0, 0, (1 - k) * 0.3), 1.3, C.Cristal)
	end
end

local function depot(parent, garage, rng)
	local g = O.modele(parent, "VoieDeGarage")
	local charges = {"fleurs", C.Cristal, C.CristalViolet}
	for k, i in {13, 25, 37} do
		local e = garage[i]
		if e then
			wagonDecor(g, repere(e.p, e.h + 0.46, e.t), charges[k], rng)
			local a = garage[i + 6]
			if a and k < 3 then deco(g, Vector3.new(0.25, 0.25, 1.4), repere(a.p, a.h + 1.8, a.t), C.Fer, M.Metal, "Attelage") end
		end
	end
	local fin = garage[#garage]
	local cf = repere(fin.p, fin.h, fin.t)
	for k = 0, 5 do
		deco(g, Vector3.new(0.88, 0.8, 0.5), cf * CFrame.new(-2.2 + k * 0.88, 2.3, 0),
			if k % 2 == 0 then Color3.fromRGB(157, 65, 49) else Color3.fromRGB(195, 185, 164), M.Metal, "Butoir")
	end
	for _, x in {-1.7, 1.7} do
		solide(g, Vector3.new(0.5, 2.4, 0.5), cf * CFrame.new(x, 1.1, 0), ROUILLE, M.Rouille, "PiedButoir")
	end
	grue(g, auSol(-25, 17, -Vector2.yAxis))
	O.decorModele(B.tas(g, auSol(-18.5, 17), CHARBON, 3, rng))
	for _ = 1, 4 do
		touffe(g, auSol(-31 + rng:NextNumber(-1.5, 1.5), 14.5 + rng:NextNumber(-1.2, 1.2)), rng:NextNumber(1.3, 2.4), C.Cristal, rng)
	end
	B.caisse(g, auSol(-17, -0.5), 2.2)
	B.caisse(g, auSol(-19.6, -0.3, angle(1.4)), 2)
	B.caisse(g, auSol(-18.2, -0.4, angle(1)) * CFrame.new(0, 2.25, 0), 1.7)
	B.tonneau(g, auSol(-22.2, 0.2), 2)
	B.tonneau(g, auSol(-24.6, 0.8), 2)
end

-- ================= Construction =================

local function construire(m)
	local rng = Random.new(4488)
	local axe = angle(math.rad(80))
	local hPlaque = sol(PLAQUE)
	for k = 0, 15 do
		for _, r in {R_PLAQUE / 2, R_PLAQUE} do
			hPlaque = math.max(hPlaque, sol(PLAQUE + angle(k * math.pi / 8) * r))
		end
	end
	-- la plaque compte comme une voie déjà posée : rien ne la recouvre
	local posees = {{trace = {{p = PLAQUE, t = axe, h = hPlaque}}, largeur = 2 * R_PLAQUE, rond = true}}
	plaqueTournante(m, hPlaque, axe)
	local function voie(pts, largeur)
		return poserVoie(m, posees, pts, rng, hPlaque, largeur)
	end

	local arc = {}
	local bout = math.rad(62.5) + 0.08
	local ouest = Vector2.new(-math.sin(bout), math.cos(bout))
	for _, d in {PROLONGE_OUEST, PROLONGE_OUEST / 2} do
		table.insert(arc, ouest * R_ARC + gauche(ouest) * d)
	end
	for k = 0, 18 do
		local a = -bout + 2 * bout * k / 18
		table.insert(arc, Vector2.new(math.sin(a), math.cos(a)) * R_ARC)
	end
	voie(arc)
	voie({DEPART, Vector2.new(-13.4, -14), Vector2.new(-12.6, -9.5), Vector2.new(-6.8, -5.8), PLAQUE - axe * R_PLAQUE})
	voie({PLAQUE + axe * R_PLAQUE, Vector2.new(-0.8, 20), Vector2.new(-0.3, 27)})
	for _, s in {-1, 1} do
		voie({Vector2.new(-0.3, 26), Vector2.new(s * 1.6, 34), Vector2.new(s * 6.5, 40.6), Vector2.new(s * 11.5, 43.3), Vector2.new(s * 16, 42)}, 5.5)
	end
	task.wait()
	local coop = voie({PLAQUE + angle(-0.45) * R_PLAQUE, Vector2.new(11, -1), Vector2.new(22, -7.5), COOP})
	local garage = voie({PLAQUE + Vector2.new(-R_PLAQUE, 0.6), Vector2.new(-19, 9), Vector2.new(-33, 6.5),
		Vector2.new(-40, 2.6), Vector2.new(-46.8, -1.35)}, 5.6)
	task.wait()

	quaisTunnels(m)
	ilot(m, rng)
	portique(m, auSol(-0.7, 21, Vector2.new(0.05, 1).Unit), 7.6, "TUNNELS PRIVÉS", BLEU, C.Cristal, rng)
	local e = coop[17]
	portique(m, repere(e.p, sol(e.p), e.t), 7.6, "GROTTES COOP", VIOLET, VIOLET_CLAIR, rng)
	for _, s in {-1, 1} do
		local violets = {}
		for _, i in {27, 43, 57} do
			local q = coop[math.min(i, #coop - 2)]
			table.insert(violets, q.p + gauche(q.t) * s * 5.2)
		end
		suiteGuirlandes(m, violets, VIOLET, if s == 1 then 2 else 0)
		suiteGuirlandes(m, {Vector2.new(s * 7.2, 25), Vector2.new(s * 12.5, 35), Vector2.new(s * 24, 32.4), Vector2.new(s * 33.3, 23)}, BLEU, 3)
	end
	task.wait()

	depot(m, garage, rng)
	-- coin repos face à la plaque tournante, lanternes fleuries et wagons isolés
	local placeBanc = Vector2.new(9.5, 15)
	B.bancJardinieres(m, repere(placeBanc, sol(placeBanc), (PLAQUE - placeBanc).Unit), 51)
	for i, p in {Vector2.new(-11.5, 15), Vector2.new(2.2, -6.2), Vector2.new(9, 8), Vector2.new(-13.6, 1.2)} do
		B.caisseLanterne(m, auSol(p.X, p.Y), 60 + i)
	end
	wagonDecor(m, auSol(24, 9, angle(0.7)), C.CristalViolet, rng)
	touffe(m, auSol(28.5, 11.5), 3.4, C.CristalViolet, rng)
	wagonDecor(m, auSol(-20, 27, angle(2)), "fleurs", rng)
	touffe(m, auSol(18.5, 23.5), 3, C.Cristal, rng)
end

-- Construit le chemin, ou le refait si la version a changé (sans effet sinon).
function Chemin.preparer(mine)
	local existant = mine:FindFirstChild("CheminRails")
	if existant and existant:GetAttribute("Version") == VERSION then return end
	if existant then existant:Destroy() end
	local m = O.modele(mine, "CheminRails")
	construire(m)
	m:SetAttribute("Version", VERSION) -- seulement après succès
end

return Chemin
