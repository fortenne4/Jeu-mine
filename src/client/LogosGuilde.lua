--!strict
-- Logos de la Guilde des Mineurs · MODULE CLIENT (StarterPlayerScripts › Jeu › LogosGuilde)
-- Petites icônes dessinées en GUI pur (Frames, UICorner, UIGradient, UIStroke, rotations) : aucune image, aucun emoji,
-- aucun glyphe spécial de police (les ⛏ ⚒ ★ ✔ ◉ ▾ s'affichaient en carrés vides chez certains joueurs).
-- Le logo remplit son parent (carré centré) ; les liserés suivent la taille.
-- Les dessins du tuto (pioche, wagon, sortie, descente, pepite, enclume, piece, parchemin) copient les vrais modèles
-- du jeu : pioche du Bûcheron sans couleur, Silex / Cuivre reconnues à leur couleur (Tutoriel, ChoixTutoAvance).
--   LogosGuilde.creer(nom, parent, couleur?) -> Frame
--     nom : pioche, enclume, wagon, poisson, sortie, caisse, pepite, casque, coche, piece, etoile, cadenas,
--           chevron, parchemin, livre, exclamation, coffre, sablier, descente
--   LogosGuilde.sceau(parent, couleur, interieur?) -> Frame  -- sceau de cire (interieur = nom de logo ou lettre)
--   LogosGuilde.objectif(type, cible?) -> (nom, couleur?)    -- logo dessiné d'un type d'objectif de quête
-- Utilisé par Quetes.client.lua.

local LogosGuilde = {}

local BLANC = Color3.new(1, 1, 1)
local BRUN = Color3.fromRGB(40, 22, 10)
local BOIS = Color3.fromRGB(150, 96, 52)
local FER = Color3.fromRGB(150, 154, 166)
local FER_SOMBRE = Color3.fromRGB(34, 34, 40)
local OR = Color3.fromRGB(255, 204, 92)
local OR_FONCE = Color3.fromRGB(168, 112, 40)
local VERT = Color3.fromRGB(92, 204, 100)
local PARCHEMIN = Color3.fromRGB(240, 226, 200)

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	local i: any = Instance.new(classe)
	for k, v in props do
		if k ~= "Parent" then
			i[k] = v
		end
	end
	for _, e in enfants or {} do
		e.Parent = i
	end
	if props.Parent then
		i.Parent = props.Parent
	end
	return i
end

local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end

-- Relief « métal bombé » : multiplie la couleur de la pièce
local function bombe(rotation: number?): UIGradient
	return creer("UIGradient", {Rotation = rotation or 60, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(222, 222, 222)), ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 130, 130))})})
end

type Dessin = {
	boite: Frame,
	z: number,
	traits: {{any}},
}

-- Pièce rectangulaire (coordonnées 0..1 dans la boîte carrée)
local function forme(d: Dessin, x: number, y: number, l: number, h: number, couleur: Color3, arrondi: number?, rotation: number?): Frame
	d.z += 1
	return creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(l, h),
		Rotation = rotation or 0, BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = d.z, Parent = d.boite},
		if arrondi then {coin(arrondi)} else nil)
end

-- Segment de (x1, y1) à (x2, y2), d'épaisseur e
local function segment(d: Dessin, x1: number, y1: number, x2: number, y2: number, e: number, couleur: Color3): Frame
	local dx, dy = x2 - x1, y2 - y1
	local l = math.sqrt(dx * dx + dy * dy) + e * 0.6
	return forme(d, (x1 + x2) / 2, (y1 + y2) / 2, l, e, couleur, 0.5, math.deg(math.atan2(dy, dx)))
end

-- Liseré dont l'épaisseur suit la taille du logo (ratio × côté)
local function liser(d: Dessin, o: GuiObject, couleur: Color3, ratio: number, transp: number?)
	local s = creer("UIStroke", {Color = couleur, Thickness = 1, Transparency = transp or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round, Parent = o})
	table.insert(d.traits, {s, ratio})
end

local function refl(d: Dessin, x: number, y: number, l: number, h: number, rotation: number?)
	forme(d, x, y, l, h, BLANC, 0.5, rotation).BackgroundTransparency = 0.45
end

local function eclat(d: Dessin, x: number, y: number, t: number)
	for _, rot in {0, 90} do
		local b = forme(d, x, y, t, t * 0.2, BLANC, 0.5, rot)
		creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1)}), Parent = b})
	end
end

-- ===== Outils de dessin détaillé =====
local rgb = Color3.fromRGB
local NOIR = Color3.new(0, 0, 0)
local CRISTAL = rgb(110, 205, 255) -- runes des portes de tunnel (Outils.lua › C.Cristal)

-- Repère tourné : on dessine « à plat » (u vers la droite, v vers le bas) puis tout pivote d'un angle autour de (cx, cy)
type Repere = {cx: number, cy: number, cos: number, sin: number, a: number}

local function repere(cx: number, cy: number, angle: number): Repere
	local r = math.rad(angle)
	return {cx = cx, cy = cy, cos = math.cos(r), sin = math.sin(r), a = angle}
end

local function point(r: Repere, u: number, v: number): (number, number)
	return r.cx + u * r.cos - v * r.sin, r.cy + u * r.sin + v * r.cos
end

local function formeR(d: Dessin, r: Repere, u: number, v: number, l: number, h: number, couleur: Color3, arrondi: number?, rotation: number?): Frame
	local x, y = point(r, u, v)
	return forme(d, x, y, l, h, couleur, arrondi, r.a + (rotation or 0))
end

local function segmentR(d: Dessin, r: Repere, u1: number, v1: number, u2: number, v2: number, e: number, couleur: Color3): Frame
	local x1, y1 = point(r, u1, v1)
	local x2, y2 = point(r, u2, v2)
	return segment(d, x1, y1, x2, y2, e, couleur)
end

-- Ligne brisée (points {u, v}) aux épaisseurs données (+ marge, pour la sous-couche de contour)
local function trace(d: Dessin, r: Repere, pts: {{number}}, epaisseurs: {number}, marge: number, couleur: Color3): {Frame}
	local res: {Frame} = {}
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		table.insert(res, segmentR(d, r, a[1], a[2], b[1], b[2], epaisseurs[i] + marge, couleur))
	end
	return res
end

local function degrade(o: GuiObject, rotation: number, clair: Color3, sombre: Color3)
	creer("UIGradient", {Rotation = rotation, Color = ColorSequence.new(clair, sombre), Parent = o})
end

local function translucide(o: Frame, t: number): Frame
	o.BackgroundTransparency = t
	return o
end

-- Petit plot de brique (style stud du jeu)
local function stud(d: Dessin, x: number, y: number, t: number, couleur: Color3): Frame
	local p = forme(d, x, y, t, t, couleur:Lerp(BLANC, 0.25), 0.5)
	degrade(p, 60, BLANC, rgb(165, 165, 165))
	liser(d, p, couleur:Lerp(BRUN, 0.55), 0.012)
	return p
end

-- Cristal pointu planté en (x, y) (base), incliné de `angle` degrés
local function cristal(d: Dessin, x: number, y: number, angle: number, l: number, h: number, couleur: Color3)
	local r = repere(x, y, angle)
	local bord = couleur:Lerp(BRUN, 0.65)
	local cote = l * 0.72
	local pointe = formeR(d, r, 0, -h, cote, cote, couleur, 0.12, 45)
	degrade(pointe, 0, couleur:Lerp(BLANC, 0.6), couleur:Lerp(BRUN, 0.2))
	liser(d, pointe, bord, 0.016)
	local corps = formeR(d, r, 0, -h / 2, l, h, couleur, 0.08)
	degrade(corps, 0, couleur:Lerp(BLANC, 0.45), couleur:Lerp(BRUN, 0.35))
	liser(d, corps, bord, 0.016)
	translucide(formeR(d, r, -l * 0.2, -h * 0.55, l * 0.16, h * 0.8, BLANC, 0.5), 0.45)
end

local DESSINS: {[string]: (Dessin, Color3?) -> ()} = {}

-- ===== Pioches : mêmes matières que les vrais modèles (blender/pioches, Partage › PiochesVoxels) =====
type MatierePioche = {genre: string, tete: Color3, clair: Color3, sombre: Color3, manche: Color3, poignee: Color3,
	trait: Color3, bague: Color3, douille: Color3, pommeau: Color3}

local COULEUR_SILEX = rgb(176, 170, 160) -- couleurs passées par Tutoriel.client / ChoixTutoAvance.client
local COULEUR_CUIVRE = rgb(222, 124, 70)
local PATINE = rgb(60, 190, 170)
local FEUILLE = rgb(155, 215, 85)

local function proche(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.06
end

local function matierePioche(c: Color3?): MatierePioche
	if not c then
		-- Pioche du Bûcheron (départ) : tête et manche en bois sombre, cordelette beige, petite pousse verte
		return {genre = "Bois", tete = rgb(112, 77, 42), clair = rgb(160, 112, 62), sombre = rgb(54, 37, 22), manche = rgb(96, 64, 34),
			poignee = rgb(164, 136, 82), trait = rgb(109, 90, 53), bague = rgb(137, 113, 67), douille = rgb(100, 68, 37), pommeau = rgb(84, 56, 30)}
	end
	if proche(c, COULEUR_SILEX) then
		-- Pioche de Silex : lames de pierre grise marbrée, bloc de bois croisé, manche clair, poignée en cuir
		return {genre = "Silex", tete = rgb(118, 118, 128), clair = rgb(182, 182, 190), sombre = rgb(64, 64, 74), manche = rgb(178, 142, 94),
			poignee = rgb(112, 74, 44), trait = rgb(66, 40, 22), bague = rgb(84, 52, 30), douille = rgb(126, 82, 46), pommeau = rgb(112, 112, 122)}
	end
	if proche(c, COULEUR_CUIVRE) then
		-- Pioche de Cuivre : cuivre orangé avec patine turquoise, bloc à embouts, poignée brune
		return {genre = "Cuivre", tete = rgb(206, 116, 62), clair = rgb(250, 176, 116), sombre = rgb(128, 62, 30), manche = rgb(176, 146, 104),
			poignee = rgb(98, 68, 44), trait = rgb(160, 128, 84), bague = rgb(196, 106, 56), douille = rgb(184, 96, 50), pommeau = rgb(196, 106, 56)}
	end
	-- autre couleur (or, fer…) : lames de métal teintées
	return {genre = "Metal", tete = c, clair = c:Lerp(BLANC, 0.5), sombre = c:Lerp(BRUN, 0.55), manche = BOIS, poignee = rgb(96, 62, 36),
		trait = rgb(56, 34, 18), bague = c:Lerp(BRUN, 0.3), douille = c:Lerp(BRUN, 0.25), pommeau = c:Lerp(BRUN, 0.2)}
end

DESSINS.pioche = function(d, c)
	local m = matierePioche(c)
	-- dessinée debout puis penchée à 45° (manche en bas à gauche, tête en haut à droite)
	local r = repere(0.5, 0.51, 45)
	local droite = {{0.05, -0.28}, {0.19, -0.305}, {0.32, -0.275}, {0.42, -0.2}, {0.49, -0.08}}
	local ep = {0.12, 0.1, 0.075, 0.045}
	local gauche: {{number}} = {}
	local gaucheInv: {{number}} = {}
	local epInv: {number} = {}
	for i, p in droite do
		gauche[i] = {-p[1], p[2]}
		gaucheInv[#droite + 1 - i] = {-p[1], p[2]}
	end
	for i, e in ep do
		epInv[#ep + 1 - i] = e
	end
	-- contour sombre : sous-couche un peu plus épaisse
	segmentR(d, r, 0, 0.6, 0, -0.24, 0.145, BRUN)
	trace(d, r, droite, ep, 0.04, BRUN)
	trace(d, r, gaucheInv, epInv, 0.04, BRUN)
	-- manche
	local manche = segmentR(d, r, 0, 0.6, 0, -0.24, 0.1, m.manche)
	degrade(manche, 90, m.manche:Lerp(BLANC, 0.3), m.manche:Lerp(BRUN, 0.4))
	translucide(segmentR(d, r, -0.024, 0.22, -0.024, -0.16, 0.02, m.manche:Lerp(BLANC, 0.5)), 0.35)
	-- poignée entourée de cordelette / cuir
	local poignee = segmentR(d, r, 0, 0.31, 0, 0.55, 0.112, m.poignee)
	degrade(poignee, 90, m.poignee:Lerp(BLANC, 0.25), m.poignee:Lerp(BRUN, 0.35))
	for k = 0, 4 do
		formeR(d, r, 0, 0.33 + k * 0.053, 0.1, 0.016, m.trait, nil, if k % 2 == 0 then 14 else -14)
	end
	for _, v in {0.29, 0.57} do
		local b = formeR(d, r, 0, v, 0.135, 0.032, m.bague, 0.3)
		liser(d, b, BRUN, 0.012)
	end
	local pommeau = formeR(d, r, 0, 0.625, 0.14, 0.075, m.pommeau, 0.35)
	bombe(90).Parent = pommeau
	liser(d, pommeau, BRUN, 0.02)
	-- lames en croissant (tracées dans le même sens des deux côtés : le relief reste cohérent)
	for _, s in trace(d, r, gaucheInv, epInv, 0, m.tete) do
		degrade(s, 90, m.clair, m.sombre)
	end
	for _, s in trace(d, r, droite, ep, 0, m.tete) do
		degrade(s, 90, m.clair, m.sombre)
	end
	for _, bras in {gauche, droite} do
		for i = 1, 3 do
			local a, b = bras[i], bras[i + 1]
			local o = ep[i] * 0.3
			translucide(segmentR(d, r, a[1], a[2] - o, b[1], b[2] - o, 0.022, m.clair:Lerp(BLANC, 0.4)), 0.3)
		end
	end
	-- détails de la matière
	if m.genre == "Bois" then
		for _, bras in {gauche, droite} do
			translucide(segmentR(d, r, bras[2][1], bras[2][2] + 0.01, bras[3][1], bras[3][2] + 0.012, 0.018, m.sombre), 0.15)
			formeR(d, r, bras[3][1] * 0.95, bras[3][2] + 0.005, 0.034, 0.028, m.sombre, 0.5)
		end
	elseif m.genre == "Silex" then
		for k, t in {{-0.36, -0.25, 0.05}, {-0.18, -0.3, 0.04}, {0.22, -0.3, 0.045}, {0.38, -0.21, 0.035}} do
			translucide(formeR(d, r, t[1], t[2], t[3], t[3] * 0.8, if k % 2 == 0 then m.sombre else m.clair, 0.2), 0.35)
		end
	else
		if m.genre == "Cuivre" then
			for _, t in {{-0.4, -0.215, 0.035}, {0.34, -0.27, 0.03}, {-0.15, -0.3, 0.026}} do
				formeR(d, r, t[1], t[2], t[3], t[3], PATINE, 0.25)
			end
		end
		for _, u in {-0.2, 0.2} do
			formeR(d, r, u, -0.3, 0.026, 0.026, m.clair:Lerp(BLANC, 0.3), 0.5)
		end
	end
	-- douille (le bloc qui tient les lames)
	if m.genre == "Bois" then
		local noeud = formeR(d, r, 0, -0.285, 0.16, 0.17, m.douille, 0.5)
		bombe(70).Parent = noeud
		liser(d, noeud, BRUN, 0.02)
		for _, u in {-0.045, 0.045} do
			segmentR(d, r, u - 0.022, -0.35, u + 0.022, -0.22, 0.02, m.poignee)
			segmentR(d, r, u + 0.022, -0.35, u - 0.022, -0.22, 0.02, m.poignee)
		end
		-- la petite pousse du Bûcheron
		segmentR(d, r, 0, -0.36, 0.01, -0.43, 0.022, rgb(70, 140, 50))
		for _, f in {{-0.035, -0.445, 30}, {0.05, -0.46, -25}} do
			local feuille = formeR(d, r, f[1], f[2], 0.068, 0.034, FEUILLE, 0.5, f[3])
			liser(d, feuille, rgb(40, 90, 30), 0.01)
		end
	elseif m.genre == "Silex" then
		local osPointe = formeR(d, r, 0, -0.39, 0.04, 0.06, rgb(230, 224, 204), 0.3)
		liser(d, osPointe, BRUN, 0.01)
		local bloc = formeR(d, r, 0, -0.285, 0.17, 0.17, m.douille, 0.12)
		bombe(90).Parent = bloc
		liser(d, bloc, BRUN, 0.02)
		segmentR(d, r, -0.055, -0.345, 0.055, -0.225, 0.02, m.trait)
		segmentR(d, r, 0.055, -0.345, -0.055, -0.225, 0.02, m.trait)
	else
		local bloc = formeR(d, r, 0, -0.285, 0.15, 0.17, m.douille, 0.1)
		bombe(90).Parent = bloc
		liser(d, bloc, BRUN, 0.02)
		for _, v in {-0.375, -0.195} do
			local embout = formeR(d, r, 0, v, 0.19, 0.04, m.bague, 0.3)
			liser(d, embout, BRUN, 0.012)
		end
		local cercle = formeR(d, r, 0, -0.285, 0.09, 0.09, m.clair, 0.5)
		cercle.BackgroundTransparency = 1
		liser(d, cercle, m.clair, 0.01)
		if m.genre == "Cuivre" then
			segmentR(d, r, -0.03, -0.315, 0.03, -0.255, 0.014, m.sombre)
			segmentR(d, r, 0.03, -0.315, -0.03, -0.255, 0.014, m.sombre)
			formeR(d, r, 0.05, -0.32, 0.035, 0.03, PATINE, 0.3)
		end
	end
end

-- Enclume de Brom : fer sombre sur un billot, lingot rougeoyant, marteau qui frappe, étincelles
DESSINS.enclume = function(d, c)
	local fer = c or rgb(92, 94, 106)
	local clair, sombre = fer:Lerp(BLANC, 0.4), fer:Lerp(BRUN, 0.5)
	local billot = forme(d, 0.56, 0.86, 0.52, 0.2, BOIS, 0.12)
	degrade(billot, 0, BOIS:Lerp(BLANC, 0.2), BOIS:Lerp(BRUN, 0.45))
	liser(d, billot, BRUN, 0.022)
	for _, x in {0.42, 0.6, 0.74} do
		translucide(forme(d, x, 0.88, 0.014, 0.13, BRUN, 0.5), 0.5)
	end
	local cerne = forme(d, 0.56, 0.765, 0.52, 0.05, rgb(196, 150, 100), 0.5)
	liser(d, cerne, BRUN, 0.014)
	-- volumes de l'enclume : contour commun d'abord, puis le fer
	local volumes = {{0.56, 0.69, 0.44, 0.08, 0.3}, {0.56, 0.59, 0.2, 0.14, 0.1}, {0.6, 0.45, 0.56, 0.14, 0.2}, {0.86, 0.43, 0.1, 0.12, 0.2}}
	for _, v in volumes do
		forme(d, v[1], v[2], v[3] + 0.04, v[4] + 0.04, BRUN, v[5])
	end
	segment(d, 0.17, 0.45, 0.33, 0.44, 0.15, BRUN)
	segment(d, 0.06, 0.4, 0.17, 0.45, 0.1, BRUN)
	for _, v in volumes do
		degrade(forme(d, v[1], v[2], v[3], v[4], fer, v[5]), 90, clair, sombre)
	end
	degrade(segment(d, 0.17, 0.45, 0.33, 0.44, 0.11, fer), 90, clair, sombre)
	degrade(segment(d, 0.06, 0.4, 0.17, 0.45, 0.06, fer), 90, clair, sombre)
	refl(d, 0.58, 0.395, 0.46, 0.025)
	-- lingot chauffé au rouge
	translucide(forme(d, 0.6, 0.35, 0.36, 0.13, rgb(255, 120, 40), 0.5), 0.6)
	local lingot = forme(d, 0.6, 0.355, 0.22, 0.055, rgb(255, 150, 50), 0.3)
	degrade(lingot, 90, rgb(255, 238, 150), rgb(240, 100, 30))
	liser(d, lingot, rgb(120, 40, 10), 0.012)
	-- marteau
	segment(d, 0.75, 0.25, 0.95, 0.05, 0.085, BRUN)
	degrade(segment(d, 0.75, 0.25, 0.95, 0.05, 0.055, BOIS), 90, BOIS:Lerp(BLANC, 0.3), BOIS:Lerp(BRUN, 0.4))
	local tete = forme(d, 0.72, 0.27, 0.2, 0.1, FER_SOMBRE:Lerp(fer, 0.5), 0.2, 45)
	degrade(tete, 90, fer:Lerp(BLANC, 0.2), FER_SOMBRE)
	liser(d, tete, BRUN, 0.02)
	-- étincelles
	eclat(d, 0.42, 0.24, 0.26)
	for _, e in {{0.5, 0.2, 0.03}, {0.34, 0.3, 0.025}, {0.57, 0.14, 0.022}} do
		forme(d, e[1], e[2], e[3], e[3], rgb(255, 190, 80), 0.5)
	end
end

-- Wagonnet de la gare (Batiments.wagonnet) : flancs en planches claires, cerclage et équerres de fer rivetées,
-- châssis, attelages et quatre roues de fer sur le rail ; chargé de roche et de pépites
DESSINS.wagon = function(d, c)
	local charge = c or OR
	local fer = rgb(92, 92, 102)
	local ferSombre = rgb(46, 46, 54)
	local planche = rgb(146, 108, 74)
	local boisFonce = rgb(58, 40, 29)
	-- traverses et rail
	for _, x in {0.16, 0.5, 0.84} do
		forme(d, x, 0.955, 0.14, 0.05, boisFonce, 0.2)
	end
	local rail = forme(d, 0.5, 0.915, 0.98, 0.045, fer, 0.3)
	degrade(rail, 90, fer:Lerp(BLANC, 0.4), ferSombre)
	liser(d, rail, BRUN, 0.012)
	-- chargement (derrière la caisse) : roche grise et pépites
	for _, p in {{0.3, 0.27, 0.26, 0.17}, {0.55, 0.24, 0.3, 0.2}, {0.74, 0.28, 0.22, 0.15}} do
		local b = forme(d, p[1], p[2], p[3], p[4], rgb(104, 98, 94), 0.35)
		bombe(70).Parent = b
		liser(d, b, BRUN, 0.015)
	end
	for _, p in {{0.22, 0.25, 0.1, 10}, {0.38, 0.2, 0.14, 20}, {0.6, 0.16, 0.16, -15}, {0.78, 0.22, 0.11, 40}} do
		local g = forme(d, p[1], p[2], p[3], p[3], charge, 0.2, p[4])
		degrade(g, 45, charge:Lerp(BLANC, 0.55), charge:Lerp(BRUN, 0.35))
		liser(d, g, charge:Lerp(BRUN, 0.6), 0.014)
	end
	eclat(d, 0.62, 0.1, 0.22)
	-- roues de fer
	for _, x in {0.27, 0.73} do
		local roue = forme(d, x, 0.79, 0.24, 0.24, ferSombre, 0.5)
		degrade(roue, 45, rgb(116, 116, 126), rgb(30, 30, 36))
		liser(d, roue, BRUN, 0.02)
		local jante = forme(d, x, 0.79, 0.16, 0.16, ferSombre, 0.5)
		jante.BackgroundTransparency = 1
		liser(d, jante, rgb(140, 140, 150), 0.012, 0.2)
		for _, a in {45, 135} do
			forme(d, x, 0.79, 0.17, 0.022, rgb(130, 130, 140), 0.5, a)
		end
		local moyeu = forme(d, x, 0.79, 0.065, 0.065, rgb(200, 200, 208), 0.5)
		liser(d, moyeu, BRUN, 0.01)
	end
	-- châssis et attelages
	local chassis = forme(d, 0.5, 0.67, 0.8, 0.07, fer, 0.2)
	degrade(chassis, 90, fer:Lerp(BLANC, 0.3), ferSombre)
	liser(d, chassis, BRUN, 0.015)
	for _, x in {0.065, 0.935} do
		local a = forme(d, x, 0.67, 0.08, 0.05, ferSombre, 0.3)
		liser(d, a, BRUN, 0.012)
	end
	-- caisse en planches
	local caisse = forme(d, 0.5, 0.46, 0.86, 0.36, planche, 0.06)
	degrade(caisse, 90, planche:Lerp(BLANC, 0.2), planche:Lerp(BRUN, 0.3))
	liser(d, caisse, BRUN, 0.025)
	for _, y in {0.4, 0.52} do
		translucide(forme(d, 0.5, y, 0.84, 0.014, boisFonce), 0.15)
	end
	for _, p in {{0.3, 0.35}, {0.7, 0.46}, {0.34, 0.58}} do
		translucide(forme(d, p[1], p[2], 0.14, 0.012, planche:Lerp(BLANC, 0.45), 0.5), 0.4)
	end
	-- équerres de fer rivetées
	for _, x in {0.12, 0.5, 0.88} do
		local f = forme(d, x, 0.46, 0.06, 0.36, fer, 0.1)
		degrade(f, 0, fer:Lerp(BLANC, 0.35), ferSombre)
		liser(d, f, BRUN, 0.012)
		for _, y in {0.37, 0.55} do
			forme(d, x, y, 0.028, 0.028, rgb(196, 196, 204), 0.5)
		end
	end
	-- cerclage du haut
	local rebord = forme(d, 0.5, 0.285, 0.94, 0.07, fer, 0.25)
	degrade(rebord, 90, fer:Lerp(BLANC, 0.45), ferSombre)
	liser(d, rebord, BRUN, 0.018)
	refl(d, 0.36, 0.275, 0.4, 0.018)
end

DESSINS.poisson = function(d, c)
	local peau = c or Color3.fromRGB(110, 190, 255)
	for _, s in {{0.72, 0.5, 0.94, 0.28}, {0.72, 0.5, 0.94, 0.72}} do
		local q = segment(d, s[1], s[2], s[3], s[4], 0.16, peau:Lerp(BRUN, 0.2))
		liser(d, q, BRUN, 0.02)
	end
	local corps = forme(d, 0.44, 0.5, 0.66, 0.4, peau, 0.5)
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(peau:Lerp(BLANC, 0.45), peau:Lerp(BRUN, 0.35))}).Parent = corps
	liser(d, corps, BRUN, 0.025)
	local nageoire = forme(d, 0.46, 0.32, 0.16, 0.16, peau:Lerp(BRUN, 0.25), 0.2, 45)
	nageoire.ZIndex = corps.ZIndex - 1
	forme(d, 0.26, 0.44, 0.1, 0.1, BLANC, 0.5)
	forme(d, 0.25, 0.44, 0.05, 0.05, BRUN, 0.5)
	refl(d, 0.46, 0.4, 0.3, 0.05)
end

-- Flèche épaisse cernée de brun (sous-couche de contour puis remplissage)
local function fleche(d: Dessin, traits: {{number}}, couleur: Color3)
	for _, s in traits do
		segment(d, s[1], s[2], s[3], s[4], 0.15, BRUN)
	end
	for _, s in traits do
		degrade(segment(d, s[1], s[2], s[3], s[4], 0.1, couleur), 90, couleur:Lerp(BLANC, 0.45), couleur:Lerp(BRUN, 0.2))
	end
end

-- Porte de tunnel privé (Mine.lua › portes) : façade de roche, poteaux et linteau en bois sombre, runes de cristal,
-- panneau « Tunnel » cloué, deux lanternes, plancher ; flèche dorée dans l'ouverture
DESSINS.sortie = function(d, c)
	local roche = rgb(112, 104, 98)
	local boisFonce = rgb(84, 58, 40)
	local facade = forme(d, 0.5, 0.5, 0.96, 0.94, roche, 0.14)
	bombe(80).Parent = facade
	liser(d, facade, BRUN, 0.025)
	-- gros blocs de roche (style voxel) et quelques plots
	for k, b in {{0.11, 0.3, 0.15, 0.2}, {0.1, 0.74, 0.13, 0.26}, {0.89, 0.32, 0.15, 0.18}, {0.9, 0.75, 0.13, 0.24}} do
		local p = forme(d, b[1], b[2], b[3], b[4], roche:Lerp(if k % 2 == 0 then BRUN else BLANC, 0.15), 0.15)
		liser(d, p, BRUN, 0.01, 0.4)
	end
	stud(d, 0.11, 0.25, 0.05, roche)
	stud(d, 0.89, 0.28, 0.05, roche)
	stud(d, 0.1, 0.67, 0.045, roche)
	-- embrasure sombre et plancher
	local trou = forme(d, 0.5, 0.6, 0.5, 0.64, BLANC, 0.04)
	degrade(trou, 90, rgb(48, 40, 36), rgb(6, 6, 8))
	local plancher = forme(d, 0.5, 0.9, 0.6, 0.06, BOIS, 0.2)
	bombe(90).Parent = plancher
	liser(d, plancher, BRUN, 0.012)
	-- cadre de soutènement
	for _, x in {0.22, 0.78} do
		local p = forme(d, x, 0.58, 0.1, 0.66, boisFonce, 0.1)
		degrade(p, 0, boisFonce:Lerp(BLANC, 0.3), boisFonce:Lerp(BRUN, 0.4))
		liser(d, p, BRUN, 0.018)
	end
	local linteau = forme(d, 0.5, 0.25, 0.74, 0.1, boisFonce, 0.15)
	bombe(90).Parent = linteau
	liser(d, linteau, BRUN, 0.02)
	-- runes de cristal sous le linteau
	translucide(forme(d, 0.5, 0.31, 0.54, 0.05, CRISTAL, 0.5), 0.6)
	forme(d, 0.5, 0.31, 0.46, 0.018, CRISTAL:Lerp(BLANC, 0.4), 0.5)
	-- panneau cloué au-dessus
	local panneau = forme(d, 0.5, 0.115, 0.46, 0.12, rgb(110, 76, 48), 0.12)
	bombe(90).Parent = panneau
	liser(d, panneau, BRUN, 0.018)
	for _, x in {0.31, 0.69} do
		forme(d, x, 0.115, 0.025, 0.025, rgb(200, 196, 190), 0.5)
	end
	translucide(forme(d, 0.48, 0.1, 0.22, 0.022, PARCHEMIN, 0.5), 0.25)
	translucide(forme(d, 0.5, 0.135, 0.28, 0.022, PARCHEMIN, 0.5), 0.25)
	-- lanternes accrochées à la façade
	for _, x in {0.085, 0.915} do
		local s = if x < 0.5 then 1 else -1
		translucide(forme(d, x, 0.53, 0.2, 0.2, OR, 0.5), 0.7)
		segment(d, x, 0.45, x + s * 0.09, 0.45, 0.02, FER_SOMBRE)
		local cage = forme(d, x, 0.535, 0.07, 0.1, OR, 0.2)
		degrade(cage, 90, rgb(255, 240, 170), rgb(240, 130, 30))
		liser(d, cage, FER_SOMBRE, 0.014)
		forme(d, x, 0.475, 0.09, 0.025, FER_SOMBRE, 0.3)
		forme(d, x, 0.535, 0.012, 0.1, FER_SOMBRE)
	end
	fleche(d, {{0.5, 0.8, 0.5, 0.44}, {0.5, 0.4, 0.36, 0.55}, {0.5, 0.4, 0.64, 0.55}}, c or OR)
end

-- Descente dans la mine privée (objectif « descends à -20 m ») : coupe des couches de Partage › CouchesMine
-- (terre battue, grès, roche grise), puits creusé avec échelle, poulie, règle de profondeur, flèche vers le bas
DESSINS.descente = function(d, c)
	local cadre = forme(d, 0.5, 0.5, 0.94, 0.94, rgb(78, 70, 64), 0.14)
	bombe(80).Parent = cadre
	liser(d, cadre, BRUN, 0.025)
	for _, k in {{0.27, 0.3, rgb(122, 94, 68), rgb(96, 72, 52)}, {0.52, 0.2, rgb(186, 150, 98), rgb(150, 116, 74)},
		{0.75, 0.26, rgb(124, 122, 120), rgb(92, 90, 90)}} do
		degrade(forme(d, 0.5, k[1] :: number, 0.82, k[2] :: number, BLANC), 90, k[3] :: Color3, k[4] :: Color3)
	end
	-- marches de voxels entre les couches
	for _, p in {{0.2, 0.405, rgb(186, 150, 98)}, {0.78, 0.405, rgb(186, 150, 98)}, {0.28, 0.605, rgb(124, 122, 120)}, {0.84, 0.605, rgb(124, 122, 120)}} do
		forme(d, p[1] :: number, p[2] :: number, 0.08, 0.04, p[3] :: Color3)
	end
	-- charbon, cuivre et cristal dans la roche
	for _, p in {{0.2, 0.22, rgb(34, 34, 40)}, {0.3, 0.33, rgb(34, 34, 40)}, {0.78, 0.53, rgb(230, 130, 60)}, {0.24, 0.8, rgb(120, 210, 255)}} do
		local g = forme(d, p[1] :: number, p[2] :: number, 0.045, 0.045, p[3] :: Color3, 0.2, 45)
		liser(d, g, BRUN, 0.01, 0.3)
	end
	-- puits creusé
	local puits = forme(d, 0.5, 0.52, 0.26, 0.72, BLANC, 0.04)
	degrade(puits, 90, rgb(64, 46, 32), rgb(6, 4, 3))
	liser(d, puits, BRUN, 0.012)
	for _, x in {0.43, 0.57} do
		forme(d, x, 0.54, 0.02, 0.66, BOIS, 0.5)
	end
	for _, y in {0.3, 0.44, 0.58, 0.72} do
		forme(d, 0.5, y, 0.14, 0.02, BOIS:Lerp(BLANC, 0.1), 0.5)
	end
	-- poutre et poulie au sommet
	local poutre = forme(d, 0.5, 0.14, 0.46, 0.07, BOIS, 0.25)
	bombe(90).Parent = poutre
	liser(d, poutre, BRUN, 0.016)
	local poulie = forme(d, 0.5, 0.085, 0.08, 0.08, rgb(150, 150, 160), 0.5)
	liser(d, poulie, BRUN, 0.012)
	-- règle de profondeur
	translucide(forme(d, 0.14, 0.52, 0.012, 0.6, BLANC), 0.4)
	for _, y in {0.25, 0.4, 0.55, 0.7} do
		translucide(forme(d, 0.155, y, 0.05, 0.012, BLANC), 0.25)
	end
	fleche(d, {{0.5, 0.3, 0.5, 0.74}, {0.5, 0.8, 0.36, 0.64}, {0.5, 0.8, 0.64, 0.64}}, c or OR)
end

DESSINS.caisse = function(d, c)
	local bois = c or BOIS
	local boite = forme(d, 0.5, 0.54, 0.84, 0.74, bois, 0.1)
	bombe(90).Parent = boite
	liser(d, boite, BRUN, 0.03)
	for _, y in {0.3, 0.78} do
		local p = forme(d, 0.5, y, 0.84, 0.1, bois:Lerp(BRUN, 0.25), 0.2)
		liser(d, p, BRUN, 0.015)
	end
	segment(d, 0.18, 0.36, 0.82, 0.72, 0.08, bois:Lerp(BRUN, 0.3))
	segment(d, 0.18, 0.72, 0.82, 0.36, 0.08, bois:Lerp(BRUN, 0.3))
	for _, x in {0.14, 0.86} do
		for _, y in {0.3, 0.78} do
			forme(d, x, y, 0.07, 0.07, FER, 0.5)
		end
	end
end

-- Minerai brut : roche grise et cristaux de la couleur donnée
-- Rocher de minerai (Partage › MineraisModeles) : gros blocs de pierre à plots, veines et cristaux pointus de la couleur
-- du minerai, ombre au sol
DESSINS.pepite = function(d, c)
	local gemme = c or OR
	local pierre = rgb(112, 106, 100)
	translucide(forme(d, 0.5, 0.88, 0.74, 0.1, NOIR, 0.5), 0.6)
	for k, b in {{0.24, 0.7, 0.32, 0.3}, {0.75, 0.68, 0.34, 0.34}, {0.48, 0.63, 0.56, 0.46}, {0.44, 0.41, 0.34, 0.2}} do
		local teinte = if k == 4 then pierre:Lerp(BLANC, 0.12) elseif k == 3 then pierre else pierre:Lerp(BRUN, 0.15)
		local p = forme(d, b[1], b[2], b[3], b[4], teinte, 0.18)
		bombe(80).Parent = p
		liser(d, p, BRUN, 0.022)
	end
	stud(d, 0.36, 0.38, 0.05, pierre)
	stud(d, 0.52, 0.38, 0.05, pierre)
	stud(d, 0.68, 0.56, 0.045, pierre)
	-- veines de minerai
	for _, s in {{0.26, 0.66, 0.38, 0.75}, {0.56, 0.58, 0.7, 0.68}, {0.66, 0.76, 0.84, 0.72}} do
		translucide(segment(d, s[1], s[2], s[3], s[4], 0.028, gemme:Lerp(BLANC, 0.2)), 0.1)
	end
	cristal(d, 0.33, 0.5, -24, 0.13, 0.2, gemme)
	cristal(d, 0.58, 0.44, 8, 0.16, 0.28, gemme)
	cristal(d, 0.77, 0.58, 36, 0.11, 0.16, gemme)
	eclat(d, 0.2, 0.22, 0.24)
end

DESSINS.casque = function(d, c)
	local fer = c or FER
	local clip = forme(d, 0.5, 0.36, 0.8, 0.44, BLANC, nil)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	d.z += 1
	local dome = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 1.8),
		BackgroundColor3 = fer, BorderSizePixel = 0, ZIndex = d.z, Parent = clip}, {coin(0.5), bombe(70)})
	local _ = dome
	local bord = forme(d, 0.5, 0.6, 0.94, 0.14, fer:Lerp(BRUN, 0.2), 0.4)
	bombe(90).Parent = bord
	liser(d, bord, BRUN, 0.025)
	forme(d, 0.5, 0.34, 0.08, 0.44, fer:Lerp(BLANC, 0.3), 0.5)
	for _, x in {0.22, 0.5, 0.78} do
		forme(d, x, 0.6, 0.06, 0.06, Color3.fromRGB(200, 200, 206), 0.5)
	end
	translucide(forme(d, 0.5, 0.42, 0.34, 0.28, OR, 0.5), 0.65)
	local lampe = forme(d, 0.5, 0.42, 0.16, 0.12, OR, 0.4)
	liser(d, lampe, BRUN, 0.018)
	forme(d, 0.5, 0.42, 0.08, 0.06, rgb(255, 250, 220), 0.5)
	refl(d, 0.36, 0.24, 0.12, 0.05, -30)
end

DESSINS.coche = function(d, c)
	local v = c or VERT
	for _, s in {{0.2, 0.52, 0.42, 0.74}, {0.42, 0.74, 0.82, 0.26}} do
		local p = segment(d, s[1], s[2], s[3], s[4], 0.17, v)
		liser(d, p, BRUN, 0.03)
	end
end

-- Pièce d'or épaisse (tranche visible dessous), anneau en relief, petite pioche frappée au centre
DESSINS.piece = function(d, c)
	local o = c or OR
	local tranche = forme(d, 0.5, 0.53, 0.9, 0.9, OR_FONCE, 0.5)
	liser(d, tranche, BRUN, 0.03)
	local p = forme(d, 0.5, 0.48, 0.9, 0.9, o, 0.5)
	bombe().Parent = p
	liser(d, p, OR_FONCE, 0.03)
	local anneau = forme(d, 0.5, 0.48, 0.64, 0.64, o, 0.5)
	anneau.BackgroundTransparency = 1
	liser(d, anneau, rgb(196, 128, 40), 0.03, 0.15)
	local grave = o:Lerp(BRUN, 0.45)
	segment(d, 0.37, 0.62, 0.59, 0.38, 0.07, grave)
	segment(d, 0.43, 0.28, 0.59, 0.36, 0.06, grave)
	segment(d, 0.59, 0.36, 0.68, 0.52, 0.06, grave)
	refl(d, 0.33, 0.26, 0.22, 0.1, -35)
end

-- Étoile de renommée (8 branches)
DESSINS.etoile = function(d, c)
	local o = c or Color3.fromRGB(196, 120, 255)
	for _, r in {0, 45} do
		local p = forme(d, 0.5, 0.5, 0.66, 0.66, o, 0.1, r)
		bombe().Parent = p
		liser(d, p, o:Lerp(BRUN, 0.6), 0.025)
	end
	forme(d, 0.5, 0.5, 0.34, 0.34, o:Lerp(BLANC, 0.6), 0.5)
	eclat(d, 0.5, 0.5, 0.5)
end

DESSINS.cadenas = function(d, c)
	local anse = Color3.fromRGB(140, 136, 132)
	for _, s in {{0.31, 0.56, 0.31, 0.32}, {0.69, 0.56, 0.69, 0.32}, {0.31, 0.32, 0.4, 0.16}, {0.4, 0.16, 0.6, 0.16}, {0.6, 0.16, 0.69, 0.32}} do
		segment(d, s[1], s[2], s[3], s[4], 0.1, anse)
	end
	local corps = forme(d, 0.5, 0.66, 0.66, 0.48, c or Color3.fromRGB(176, 140, 70), 0.18)
	bombe(90).Parent = corps
	liser(d, corps, BRUN, 0.03)
	forme(d, 0.5, 0.6, 0.13, 0.13, BRUN, 0.5)
	forme(d, 0.5, 0.71, 0.07, 0.16, BRUN, 0.3)
end

DESSINS.chevron = function(d, c)
	local o = c or OR
	for _, s in {{0.24, 0.36, 0.5, 0.64}, {0.5, 0.64, 0.76, 0.36}} do
		local p = segment(d, s[1], s[2], s[3], s[4], 0.15, o)
		liser(d, p, BRUN, 0.025)
	end
end

-- Contrat de Margot : parchemin jauni roulé sur deux bâtons, titre et lignes d'écriture, cachet de cire à rubans
DESSINS.parchemin = function(d, c)
	local brun = rgb(120, 78, 40)
	local feuille = forme(d, 0.5, 0.52, 0.68, 0.66, PARCHEMIN, 0.06)
	degrade(feuille, 90, rgb(250, 240, 218), rgb(214, 190, 150))
	liser(d, feuille, brun, 0.022)
	for _, x in {0.2, 0.8} do
		translucide(forme(d, x, 0.52, 0.05, 0.62, rgb(200, 160, 100)), 0.55)
	end
	for _, y in {0.18, 0.86} do
		local r = forme(d, 0.5, y, 0.8, 0.13, rgb(226, 200, 152), 0.5)
		degrade(r, 90, rgb(250, 232, 196), rgb(176, 140, 92))
		liser(d, r, brun, 0.022)
		for _, x in {0.07, 0.93} do
			local e = forme(d, x, y, 0.08, 0.15, rgb(120, 74, 38), 0.4)
			bombe(0).Parent = e
			liser(d, e, BRUN, 0.014)
		end
	end
	forme(d, 0.5, 0.32, 0.34, 0.05, brun, 0.5)
	for k, y in {0.44, 0.53, 0.62} do
		translucide(forme(d, 0.42, y, if k == 3 then 0.22 else 0.36, 0.035, brun, 0.5), 0.2)
	end
	local cire = c or rgb(190, 40, 36)
	segment(d, 0.69, 0.72, 0.63, 0.86, 0.05, cire:Lerp(BRUN, 0.2))
	segment(d, 0.73, 0.72, 0.8, 0.86, 0.05, cire:Lerp(BRUN, 0.2))
	local cachet = forme(d, 0.71, 0.68, 0.22, 0.22, cire, 0.5)
	bombe().Parent = cachet
	liser(d, cachet, cire:Lerp(NOIR, 0.55), 0.02)
	local creux = forme(d, 0.71, 0.68, 0.12, 0.12, cire:Lerp(BRUN, 0.25), 0.5)
	liser(d, creux, cire:Lerp(BLANC, 0.3), 0.01, 0.4)
	refl(d, 0.665, 0.625, 0.07, 0.03, -35)
end

DESSINS.livre = function(d, c)
	local cuir = c or Color3.fromRGB(150, 40, 36)
	local couv = forme(d, 0.5, 0.54, 0.9, 0.7, cuir, 0.1)
	bombe(90).Parent = couv
	liser(d, couv, BRUN, 0.03)
	for _, x in {0.29, 0.71} do
		local page = forme(d, x, 0.5, 0.38, 0.6, PARCHEMIN, 0.06, if x < 0.5 then -4 else 4)
		liser(d, page, Color3.fromRGB(120, 78, 40), 0.015)
		for k = 1, 3 do
			forme(d, x, 0.32 + k * 0.1, 0.24, 0.035, Color3.fromRGB(150, 110, 70), 0.5, if x < 0.5 then -4 else 4)
		end
	end
	forme(d, 0.5, 0.54, 0.05, 0.66, cuir:Lerp(BRUN, 0.4), 0.5)
	local signet = forme(d, 0.62, 0.86, 0.07, 0.2, OR, 0.2)
	liser(d, signet, BRUN, 0.015)
end

DESSINS.exclamation = function(d, c)
	local o = c or OR
	local barre = forme(d, 0.5, 0.38, 0.2, 0.54, o, 0.5)
	bombe(0).Parent = barre
	liser(d, barre, BRUN, 0.04)
	local point = forme(d, 0.5, 0.84, 0.2, 0.2, o, 0.5)
	liser(d, point, BRUN, 0.04)
end

DESSINS.coffre = function(d, c)
	local bois = c or Color3.fromRGB(128, 78, 40)
	local bas = forme(d, 0.5, 0.66, 0.88, 0.46, bois, 0.12)
	bombe(90).Parent = bas
	liser(d, bas, BRUN, 0.025)
	local couvercle = forme(d, 0.5, 0.34, 0.88, 0.32, bois:Lerp(BLANC, 0.1), 0.45)
	bombe(90).Parent = couvercle
	liser(d, couvercle, BRUN, 0.025)
	forme(d, 0.5, 0.47, 0.94, 0.08, FER, nil)
	forme(d, 0.24, 0.56, 0.08, 0.7, FER, nil)
	forme(d, 0.76, 0.56, 0.08, 0.7, FER, nil)
	local serrure = forme(d, 0.5, 0.55, 0.18, 0.22, OR, 0.25)
	liser(d, serrure, OR_FONCE, 0.015)
end

DESSINS.sablier = function(d, c)
	local sable = c or OR
	for _, y in {0.12, 0.88} do
		local p = forme(d, 0.5, y, 0.7, 0.1, BOIS, 0.3)
		liser(d, p, BRUN, 0.02)
	end
	local verre = Color3.fromRGB(210, 230, 240)
	for _, s in {{0.24, 0.18, 0.5, 0.5}, {0.76, 0.18, 0.5, 0.5}, {0.5, 0.5, 0.24, 0.82}, {0.5, 0.5, 0.76, 0.82}} do
		local p = segment(d, s[1], s[2], s[3], s[4], 0.07, verre)
		p.BackgroundTransparency = 0.2
	end
	forme(d, 0.5, 0.3, 0.22, 0.12, sable, 0.4, 0)
	forme(d, 0.5, 0.74, 0.34, 0.14, sable, 0.4, 0)
	forme(d, 0.5, 0.55, 0.03, 0.2, sable, 0.5)
end

-- Boîte carrée centrée + mise à l'échelle des liserés
local function nouvelleBoite(parent: Instance, nom: string): Dessin
	local z0 = (if parent:IsA("GuiObject") then parent.ZIndex else 1) + 1
	local boite = creer("Frame", {Name = "Logo_" .. nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z0, Parent = parent},
		{creer("UIAspectRatioConstraint", {AspectRatio = 1})})
	return {boite = boite, z = z0, traits = {}}
end

local function brancherTraits(d: Dessin)
	if #d.traits == 0 then
		return
	end
	local function maj()
		local cote = math.max(d.boite.AbsoluteSize.X, 1)
		for _, t in d.traits do
			(t[1] :: UIStroke).Thickness = math.max(1, cote * (t[2] :: number))
		end
	end
	maj()
	d.boite:GetPropertyChangedSignal("AbsoluteSize"):Connect(maj)
end

function LogosGuilde.creer(nom: string, parent: Instance, couleur: Color3?): Frame
	local d = nouvelleBoite(parent, nom)
	local f = DESSINS[nom] or DESSINS.exclamation
	f(d, couleur)
	brancherTraits(d)
	return d.boite
end

-- Sceau de cire : galette aux bords irréguliers, anneau en relief, symbole (logo dessiné ou lettre) au centre
function LogosGuilde.sceau(parent: Instance, couleur: Color3, interieur: string?): Frame
	local d = nouvelleBoite(parent, "Sceau")
	local cire = couleur
	local sombre = cire:Lerp(Color3.new(0, 0, 0), 0.45)
	-- coulures de cire tout autour
	for k = 0, 6 do
		local a = k / 7 * math.pi * 2 + 0.3
		local r = 0.36 + (k % 3) * 0.025
		local t = 0.3 + (k % 2) * 0.06
		local p = forme(d, 0.5 + math.cos(a) * r * 0.62, 0.5 + math.sin(a) * r * 0.62, t, t, cire:Lerp(sombre, 0.25), 0.5)
		liser(d, p, sombre, 0.018)
	end
	local galette = forme(d, 0.5, 0.5, 0.84, 0.84, cire, 0.5)
	creer("UIGradient", {Rotation = 45, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, cire:Lerp(BLANC, 0.45)),
		ColorSequenceKeypoint.new(0.5, cire), ColorSequenceKeypoint.new(1, sombre)})}).Parent = galette
	liser(d, galette, sombre, 0.025)
	local anneau = forme(d, 0.5, 0.5, 0.62, 0.62, cire:Lerp(sombre, 0.3), 0.5)
	creer("UIGradient", {Rotation = -135, Color = ColorSequence.new(cire:Lerp(BLANC, 0.3), sombre)}).Parent = anneau
	liser(d, anneau, cire:Lerp(BLANC, 0.35), 0.016, 0.3)
	refl(d, 0.34, 0.26, 0.2, 0.07, -40)
	brancherTraits(d)
	if interieur then
		d.z += 1
		local zone = creer("Frame", {Name = "Symbole", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.46, 0.46), BackgroundTransparency = 1, ZIndex = d.z, Parent = d.boite})
		if DESSINS[interieur] then
			LogosGuilde.creer(interieur, zone, cire:Lerp(BLANC, 0.7))
		else
			local l = creer("TextLabel", {Text = interieur, Font = Enum.Font.Fantasy, TextScaled = true, BackgroundTransparency = 1,
				TextColor3 = cire:Lerp(BLANC, 0.75), Size = UDim2.fromScale(1.2, 1.2), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52), ZIndex = d.z + 1, Parent = zone})
			creer("UIStroke", {Thickness = 1.5, Color = sombre, Parent = l})
		end
	end
	return d.boite
end

-- Logo dessiné d'un objectif de quête (liste, suivi à l'écran, bannières)
local COULEURS_MINERAI: {[string]: Color3} = {
	Charbon = Color3.fromRGB(150, 150, 160),
	Bronze = Color3.fromRGB(230, 130, 60),
	Fer = Color3.fromRGB(150, 185, 255),
	Gold = Color3.fromRGB(255, 200, 60),
}
function LogosGuilde.objectif(typeObjectif: string, cible: string?): (string, Color3?)
	if typeObjectif == "miner" or typeObjectif == "livrer" then
		local c = cible and COULEURS_MINERAI[cible]
		if c then
			return "pepite", c
		end
		return if typeObjectif == "livrer" then "caisse" else "pioche", nil
	elseif typeObjectif == "forger" then
		return "enclume", nil
	elseif typeObjectif == "pioche" then
		return "pioche", OR
	elseif typeObjectif == "wagon" then
		return "wagon", nil
	elseif typeObjectif == "equiper" then
		return "casque", nil
	elseif typeObjectif == "pecher" then
		return "poisson", nil
	elseif typeObjectif == "sortie" then
		return "sortie", nil
	elseif typeObjectif == "profondeur" then
		return "pioche", Color3.fromRGB(150, 185, 255) -- contrat de descente dans la mine privée
	end
	return "parchemin", nil
end

return LogosGuilde
