-- Galerie des spectateurs des arènes des boss (ServerStorage › Monde › GalerieSpectateurs).
-- Un couloir circulaire en hauteur qui fait tout le tour du cercle de combat (r 75 → 82, sol à +22 au-dessus de
-- l'arène) : les mineurs morts qui choisissent « Regarder le combat » y réapparaissent (BossSpectateurs.lua) et
-- s'y promènent librement. Style des arènes : dalles de pierre et plancher de bois, garde-corps (main courante de
-- bois, barreaux de fer, bordure de pierre) côté arène, parapet de pierre côté extérieur, piliers qui plongent
-- dans le vide avec jambes de force sous le plancher, bannières aux couleurs de l'arène tournées vers le combat,
-- lanternes suspendues (8 lumières faibles), bancs.
-- Seuls le plancher et deux murs invisibles (garde-corps intérieur et extérieur, 14 studs) sont solides : on ne
-- peut ni tomber dans l'arène ni sortir de la galerie. Tout le reste est décor sans collision, ignoré des rayons
-- (la caméra ne bute pas dessus). Les piliers sont décalés des chaînes de la Fosse et des étais du Nid.
-- Attributs posés sur le modèle de l'arène (lus par le serveur) : GalerieY (dessus du plancher, Y absolu),
-- GalerieRayonInt / GalerieRayonExt (bande où l'on marche).
--	GalerieSpectateurs.construire(modele, centre, R, "ReineAraignee")
local O = require(script.Parent.Outils)
local M = O.M

local GalerieSpectateurs = {}

local DEUX_PI = 2 * math.pi
GalerieSpectateurs.HAUTEUR = 22 -- dessus du plancher au-dessus du sol de combat
GalerieSpectateurs.RAYON_INT = 75 -- bord intérieur (murs invisibles de l'arène à R + 2,5 = 72,5)
GalerieSpectateurs.RAYON_EXT = 82 -- bord extérieur (étais du Nid à 84, gradins de la Fosse à 86)
local N = 64 -- segments du tour
local NP = 16 -- piliers (et lanternes)

-- Palette par arène : pierre, pierre claire, bois, bois sombre, bannière, bannière sombre, garniture, lanterne
local THEMES = {
	SeigneurBraise = {
		pierre = Color3.fromRGB(70, 66, 74), claire = Color3.fromRGB(116, 108, 108), bois = Color3.fromRGB(92, 64, 44),
		boisSombre = Color3.fromRGB(56, 40, 30), banniere = Color3.fromRGB(112, 30, 30), banniereSombre = Color3.fromRGB(38, 30, 30),
		garniture = Color3.fromRGB(190, 146, 70), lanterne = Color3.fromRGB(255, 160, 90),
	},
	TitanCristal = {
		pierre = Color3.fromRGB(78, 74, 96), claire = Color3.fromRGB(128, 124, 148), bois = Color3.fromRGB(96, 74, 58),
		boisSombre = Color3.fromRGB(58, 46, 40), banniere = Color3.fromRGB(78, 62, 140), banniereSombre = Color3.fromRGB(40, 50, 90),
		garniture = Color3.fromRGB(164, 140, 88), lanterne = Color3.fromRGB(176, 206, 250),
	},
	ReineAraignee = {
		pierre = Color3.fromRGB(66, 62, 64), claire = Color3.fromRGB(110, 104, 100), bois = Color3.fromRGB(100, 74, 50),
		boisSombre = Color3.fromRGB(60, 44, 32), banniere = Color3.fromRGB(58, 84, 52), banniereSombre = Color3.fromRGB(70, 50, 90),
		garniture = Color3.fromRGB(150, 124, 78), lanterne = Color3.fromRGB(255, 184, 110),
	},
}
local FER = Color3.fromRGB(46, 44, 50)

function GalerieSpectateurs.construire(arene: Model, c: Vector3, _R: number, id: string?)
	local th = THEMES[id or ""] or THEMES.SeigneurBraise
	local Y, RI, RE = GalerieSpectateurs.HAUTEUR, GalerieSpectateurs.RAYON_INT, GalerieSpectateurs.RAYON_EXT
	local RM = (RI + RE) / 2
	local m = Instance.new("Model")
	m.Name = "GalerieSpectateurs"

	-- Repères polaires (a = 0 au nord, -Z) ; tangent : X tangent, +Z vers le centre
	local function polaire(a: number, r: number, y: number): CFrame
		return CFrame.new(c.X + math.sin(a) * r, c.Y + y, c.Z - math.cos(a) * r)
	end
	local function tangent(a: number, r: number, y: number): CFrame
		return polaire(a, r, y) * CFrame.Angles(0, -a, 0)
	end
	local function deco(taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material, nom: string): BasePart
		local p = O.decor(O.bloc(m, taille, cf, couleur, mat, nom))
		p.CastShadow = false
		return p
	end
	local function solide(taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material, nom: string): BasePart
		local p = O.bloc(m, taille, cf, couleur, mat, nom)
		p.CanTouch = false
		return p
	end
	local function invisible(taille: Vector3, cf: CFrame, nom: string): BasePart
		local p = solide(taille, cf, Color3.new(), M.Lisse, nom)
		p.Transparency = 1
		p.CastShadow = false
		return p
	end
	-- Poutre entre deux points (axe Z de la pièce)
	local function poutre(p0: Vector3, p1: Vector3, epais: number, couleur: Color3, mat: Enum.Material, nom: string): BasePart
		return deco(Vector3.new(epais, epais, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), couleur, mat, nom)
	end
	local function longueur(r: number): number
		return DEUX_PI * r / N * 1.06
	end

	for k = 0, N - 1 do
		local a = (k + 0.5) / N * DEUX_PI
		local L = longueur(RM)
		-- ===== Plancher (seule pièce solide visible) et revêtement =====
		local dalle = solide(Vector3.new(L, 1.6, RE - RI + 1), tangent(a, RM, Y - 0.8), th.pierre, M.Ardoise, "Plancher")
		dalle.Color = th.pierre:Lerp(th.claire, (k % 3) * 0.08)
		-- planches au milieu, bordures de pierre claire de chaque côté (incrustées, dépassent de 0,04)
		deco(Vector3.new(L * 0.99, 0.1, 3.8), tangent(a, RM, Y - 0.01), (if k % 2 == 0 then th.bois else th.bois:Lerp(th.boisSombre, 0.45)),
			M.Planches, "Planches")
		deco(Vector3.new(longueur(RI + 0.9), 0.1, 1.5), tangent(a, RI + 0.9, Y - 0.01), th.claire, M.Pierre, "Bordure")
		deco(Vector3.new(longueur(RE - 0.9), 0.1, 1.5), tangent(a, RE - 0.9, Y - 0.01), th.claire:Lerp(th.pierre, 0.3), M.Pierre, "Bordure")
		if k % 4 == 2 then -- losange de laiton au milieu du plancher
			deco(Vector3.new(1.1, 0.1, 1.1), tangent(a, RM, Y) * CFrame.Angles(0, math.pi / 4, 0), th.garniture, M.Metal, "Losange")
		end

		-- ===== Bandeau sous le bord intérieur (vu depuis l'arène) =====
		deco(Vector3.new(longueur(RI - 0.4), 2.4, 0.8), tangent(a, RI - 0.4, Y - 2.6), th.pierre:Lerp(Color3.new(), 0.25), M.Ardoise, "Bandeau")
		deco(Vector3.new(longueur(RI - 0.85), 0.3, 0.2), tangent(a, RI - 0.85, Y - 1.4), th.garniture, M.Metal, "Filet")
		if k % 2 == 0 then -- corbeau (console) sous le bord
			O.decor(O.coin(m, Vector3.new(1, 2.2, 2.6), tangent(a, RI + 0.9, Y - 2.7) * CFrame.Angles(0, 0, math.pi), th.pierre, M.Ardoise, "Corbeau"))
		end

		-- ===== Garde-corps côté arène : bordure de pierre, barreaux de fer, main courante de bois =====
		local rG = RI + 0.45
		deco(Vector3.new(longueur(rG), 0.6, 0.9), tangent(a, rG, Y + 0.3), th.claire, M.Pierre, "Bordure")
		deco(Vector3.new(longueur(rG), 0.45, 0.75), tangent(a, rG, Y + 3.45), th.bois, M.Bois, "MainCourante")
		deco(Vector3.new(longueur(rG), 0.25, 0.3), tangent(a, rG, Y + 1.9), FER, M.Metal, "Lisse")
		for _, s in {-0.25, 0.25} do
			deco(Vector3.new(0.22, 2.9, 0.22), tangent(a + s * DEUX_PI / N, rG, Y + 2.05), FER, M.Metal, "Barreau")
		end
		local aPoteau = k / N * DEUX_PI
		deco(Vector3.new(0.7, 3.6, 0.7), tangent(aPoteau, rG, Y + 1.8), th.boisSombre, M.Bois, "Poteau")
		deco(Vector3.new(0.9, 0.4, 0.9), tangent(aPoteau, rG, Y + 3.8), th.garniture, M.Metal, "Pommeau")

		-- ===== Parapet de pierre côté extérieur =====
		deco(Vector3.new(longueur(RE + 0.3), 2.8, 1), tangent(a, RE + 0.3, Y + 1.4), th.pierre:Lerp(th.claire, 0.25 + (k % 2) * 0.08), M.Pierre, "Parapet")
		deco(Vector3.new(longueur(RE + 0.3), 0.4, 1.5), tangent(a, RE + 0.3, Y + 3), th.claire, M.Ardoise, "Couronnement")

		-- ===== Murs invisibles : on ne tombe ni dans l'arène, ni à l'extérieur =====
		invisible(Vector3.new(longueur(RI + 0.2), 14, 1), tangent(a, RI + 0.2, Y + 7), "BarriereInt")
		invisible(Vector3.new(longueur(RE - 0.1), 14, 1), tangent(a, RE - 0.1, Y + 7), "BarriereExt")
	end

	-- ===== Piliers, jambes de force, lanternes (décalés des chaînes de la Fosse et des étais du Nid) =====
	local rP = RE + 1.1
	for j = 0, NP - 1 do
		local a = (j + 0.25) / NP * DEUX_PI
		local bas = -50
		local haut = Y + 9
		deco(Vector3.new(2.2, haut - bas, 2.2), tangent(a, rP, (haut + bas) / 2), th.pierre, M.Pierre, "Pilier")
		for _, yb in {Y - 1.6, Y + 0.2} do
			deco(Vector3.new(2.9, 0.7, 2.9), tangent(a, rP, yb), th.claire, M.Ardoise, "Bague")
		end
		deco(Vector3.new(3, 0.8, 3), tangent(a, rP, haut + 0.4), th.claire, M.Ardoise, "Chapiteau")
		deco(Vector3.new(1.8, 1.2, 1.8), tangent(a, rP, haut + 1.4) * CFrame.Angles(0, math.pi / 4, 0), th.garniture, M.Metal, "Fleuron")
		-- jambe de force sous le plancher, du pilier vers le bord intérieur
		poutre(polaire(a, rP - 0.6, Y - 10).Position, polaire(a, RI + 1.5, Y - 1.7).Position, 0.9, th.boisSombre, M.Bois, "JambeForce")
		poutre(polaire(a, rP - 0.6, Y - 1.8).Position, polaire(a, RI + 0.6, Y - 1.8).Position, 0.8, th.boisSombre, M.Bois, "Solive")
		-- potence et lanterne suspendue au-dessus du couloir
		local potence = polaire(a, rP - 0.6, Y + 7.6)
		poutre(potence.Position, polaire(a, RE - 2.3, Y + 7.6).Position, 0.4, FER, M.Metal, "Potence")
		local cfL = tangent(a, RE - 2.2, Y + 6.2)
		deco(Vector3.new(0.12, 1, 0.12), cfL * CFrame.new(0, 0.9, 0), FER, M.Metal, "Crochet")
		deco(Vector3.new(1.2, 0.25, 1.2), cfL * CFrame.new(0, 0.35, 0), FER, M.Metal, "Chapeau")
		deco(Vector3.new(1.2, 0.2, 1.2), cfL * CFrame.new(0, -0.75, 0), FER, M.Metal, "Fond")
		for _, s in {Vector3.new(-0.5, 0, -0.5), Vector3.new(0.5, 0, -0.5), Vector3.new(-0.5, 0, 0.5), Vector3.new(0.5, 0, 0.5)} do
			deco(Vector3.new(0.14, 1.1, 0.14), cfL * CFrame.new(s), FER, M.Metal, "Montant")
		end
		local flamme = deco(Vector3.new(0.45, 0.6, 0.45), cfL * CFrame.new(0, -0.2, 0), th.lanterne, M.Neon, "Flamme")
		flamme.Transparency = 0.3
		deco(Vector3.new(0.9, 0.9, 0.9), cfL * CFrame.new(0, -0.2, 0), th.lanterne, M.Verre, "Vitre").Transparency = 0.75
		if j % 2 == 0 then -- 8 lumières faibles sur 16 lanternes
			O.lumiere(flamme, th.lanterne, 0.55, 14)
		end
	end

	-- ===== Bannières tournées vers le combat (sur le garde-corps) et bancs =====
	for j = 0, NP - 1 do
		local a = (j + 0.75) / NP * DEUX_PI
		local cf = tangent(a, RI - 0.95, Y + 3.3)
		local couleur = if j % 2 == 0 then th.banniere else th.banniereSombre
		deco(Vector3.new(3.8, 0.25, 0.25), cf, FER, M.Metal, "Tringle")
		for _, s in {-1.7, 1.7} do -- bras de fer jusqu'à la main courante
			deco(Vector3.new(0.2, 0.2, 1.5), cf * CFrame.new(s, 0, -0.75), FER, M.Metal, "Bras")
		end
		deco(Vector3.new(3.2, 6.6, 0.15), cf * CFrame.new(0, -3.4, 0), couleur, M.Tissu, "Banniere")
		deco(Vector3.new(3.2, 0.35, 0.18), cf * CFrame.new(0, -0.45, 0), th.garniture, M.Tissu, "Galon")
		deco(Vector3.new(3.2, 0.35, 0.18), cf * CFrame.new(0, -6.3, 0), th.garniture, M.Tissu, "Galon")
		deco(Vector3.new(1.2, 1.2, 0.2), cf * CFrame.new(0, -3.3, 0) * CFrame.Angles(0, 0, math.pi / 4), th.garniture, M.Metal, "Emblème")
		for _, s in {-1, 1} do -- pointes en queue d'aronde
			deco(Vector3.new(1.1, 1.1, 0.15), cf * CFrame.new(s * 1.05, -6.8, 0) * CFrame.Angles(0, 0, math.pi / 4), couleur, M.Tissu, "Pointe")
		end
		if j % 2 == 1 then -- banc contre le parapet
			local banc = tangent((j + 0.5) / NP * DEUX_PI + 0.07, RE - 1.3, Y)
			deco(Vector3.new(4.2, 0.35, 1.2), banc * CFrame.new(0, 1.3, 0), th.bois, M.Planches, "Banc")
			for _, s in {-1.6, 1.6} do
				deco(Vector3.new(0.5, 1.1, 1), banc * CFrame.new(s, 0.6, 0), th.boisSombre, M.Bois, "PiedBanc")
			end
		end
	end

	m.Parent = arene
	arene:SetAttribute("GalerieY", c.Y + Y)
	arene:SetAttribute("GalerieRayonInt", RI + 1.2)
	arene:SetAttribute("GalerieRayonExt", RE - 1.2)
	return m
end

return GalerieSpectateurs
