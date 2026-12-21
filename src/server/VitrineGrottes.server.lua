-- Vitrine des grottes coop · SCRIPT SERVEUR (décor du village)
-- Entrée de caverne au bord de l'avenue de la gare (pelouse à droite en montant, en face de la statue dorée) :
-- tertre de rochers percé d'une bouche sombre qui luit en violet (la couleur des cercles des grottes), cadre de
-- mine en bois avec l'enseigne « GROTTES COOP », cristaux violets qui sortent de la roche, wagonnet de butin sur
-- deux bouts de rail, lanterne, et panneau d'affichage en parchemin :
--   • « N grottes · M boss », mineurs en expédition en direct (attribut du workspace MineursEnGrotte, tenu par
--     Grottes.server), « Seul ou entre amis » ;
--   • invite « Aller aux grottes » devant la bouche : même voyage que le bouton GROTTES du menu
--     (ServerStorage › AllerAuxGrottes, refusé pendant le tutoriel). BoutonGrottes.client la cache
--     aux joueurs pour qui le bouton est caché (tutoriel, déjà en grotte).
-- Léger : pièces fixes sans collision (cristaux taillés et wagonnet détaillé compris), deux lumières (la bouche et la lanterne), deux SurfaceGui.
-- Textes en français : TraductionInterface.client les traduit (modèles « {1} mineurs… » dans traductions_en.json).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Grottes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Grottes"))
local monde = ServerStorage:WaitForChild("Monde")
local O = require(monde:WaitForChild("Outils"))
local Lampadaires = require(monde:WaitForChild("Lampadaires"))
local M, C = O.M, O.C

local CENTRE = Vector3.new(20, 0, -64) -- pelouse à droite de l'avenue, entre les classements et la gare
local VISEE = Vector3.new(2, 0, -36) -- la bouche regarde l'avenue, vers la place
local VIOLET = Color3.fromRGB(178, 118, 255)
local ROCHE = {Color3.fromRGB(78, 72, 68), Color3.fromRGB(64, 60, 58), Color3.fromRGB(92, 85, 78)}
local MOUSSE = Color3.fromRGB(74, 104, 58)
local K = 1.3 -- échelle de la caverne (rochers, bouche, cadre, cristaux) ; wagonnet et panneau restent à taille humaine
local PARCHEMIN = Color3.fromRGB(226, 206, 160)
local ENCRE = Color3.fromRGB(58, 38, 24)

local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do task.wait(0.25) end
local carte = workspace:FindFirstChild("Carte")
local village = carte and carte:FindFirstChild("Village")
if not village then
	warn("[VitrineGrottes] Village introuvable")
	return
end
if village:FindFirstChild("VitrineGrottes") then return end

local nbGrottes, nbBoss = #Grottes.NIVEAUX, 0
for _, niveau in Grottes.NIVEAUX do
	if niveau.boss then nbBoss += 1 end
end

-- hauteur de la pelouse sous le tertre
local filtre = RaycastParams.new()
filtre.RespectCanCollide = true
local sol = workspace:Raycast(CENTRE + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), filtre)
local y = if sol and math.abs(sol.Position.Y) < 4 then sol.Position.Y else 0.2
local base = CFrame.lookAt(Vector3.new(CENTRE.X, y, CENTRE.Z), Vector3.new(VISEE.X, y, VISEE.Z)) -- -Z local = l'avant

local m = O.modele(village, "VitrineGrottes")
local function piece(nom, taille, cf, couleur, materiau, solide)
	local p = O.bloc(m, taille, base * cf, couleur, materiau, nom)
	if not solide then O.decor(p) end
	if taille.X * taille.Y * taille.Z < 1 then p.CastShadow = false end -- petits détails : pas d'ombre à calculer
	return p
end
-- pièce en coin (pente) : pointes des cristaux taillés
local function coin(nom, taille, cf, couleur, materiau)
	return O.decor(O.coin(m, taille, base * cf, couleur, materiau, nom))
end
-- cristal à six pans, pointe taillée (cf = pied, pousse vers +Y) ; aretes : filets lumineux sur les six arêtes
local BLANC = Color3.new(1, 1, 1)
local VIOLET_NEON = Color3.fromRGB(122, 44, 230) -- plus sombre que VIOLET : le Neon vire au blanc sinon
local function cristal(cf, r, h, couleur, aretes, materiau)
	local pointe, demi = math.min(h * 0.4, r * 1.9), r * 0.866
	local fut = h - pointe
	for k = 0, 2 do
		local c = cf * CFrame.Angles(0, k * math.pi / 3, 0)
		local teinte = couleur:Lerp(BLANC, k * 0.1)
		piece("Cristal", Vector3.new(r, fut, demi * 2), c * CFrame.new(0, fut / 2, 0), teinte, materiau or M.Lisse).Reflectance = 0.08
		for cote = 0, 1 do
			-- pointe effilée : un coin étroit jusqu'en haut, et un coin large plus court à la base des grands cristaux
			local cc = c * CFrame.Angles(0, cote * math.pi, 0)
			coin("PointeCristal", Vector3.new(r * 0.45, pointe, demi), cc * CFrame.new(0, fut + pointe / 2, -demi / 2), teinte:Lerp(BLANC, 0.18), materiau or M.Lisse)
			if aretes then
				coin("PointeCristal", Vector3.new(r, pointe * 0.6, demi), cc * CFrame.new(0, fut + pointe * 0.3, -demi / 2), teinte:Lerp(BLANC, 0.08), M.Lisse)
			end
		end
	end
	if aretes then
		for k = 0, 5 do
			piece("Arete", Vector3.new(r * 0.12, fut, r * 0.12), cf * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(r / 2, fut / 2, demi), VIOLET_NEON, M.Neon)
		end
	end
end
-- pièce de la caverne : position et taille multipliées par K
local function cav(nom, taille, position, rotation, couleur, materiau, solide)
	return piece(nom, taille * K, CFrame.new(position * K) * (rotation or CFrame.identity), couleur, materiau, solide)
end

-- ===== Tertre de rochers (arrière et côtés de la bouche) =====
local rng = Random.new(4242)
local ROCHERS = {
	-- rien devant la bouche : le passage entre les deux poteaux reste dégagé
	-- {taille, position, rotation Y (°), inclinaison (°)} : un dôme irrégulier autour de la bouche
	{Vector3.new(6.5, 6.8, 6), Vector3.new(0, 3.2, 3.8), 8, 6},
	{Vector3.new(5, 5.4, 5.5), Vector3.new(-5.9, 2.5, 2.2), -18, 10},
	{Vector3.new(5.4, 4.8, 5), Vector3.new(6.2, 2.2, 2.3), 24, -8},
	{Vector3.new(4.4, 3.4, 4.2), Vector3.new(-7, 1.5, 0), 35, 12},
	{Vector3.new(4, 3, 3.8), Vector3.new(7.2, 1.3, 0.2), -30, -14},
	{Vector3.new(4.8, 4.2, 4.6), Vector3.new(-2, 6.6, 3.4), 40, 14},
	{Vector3.new(4.2, 3.6, 4.2), Vector3.new(2.8, 6.2, 3.2), -12, -10},
	{Vector3.new(3.2, 2.6, 3.2), Vector3.new(0.4, 8.8, 3.8), 20, 18},
	{Vector3.new(5, 4, 4.6), Vector3.new(-5.2, 3.4, 4.6), -8, -6},
	{Vector3.new(5, 4.4, 4.6), Vector3.new(5.4, 3.6, 4.4), 15, 8},
	{Vector3.new(6, 3, 5), Vector3.new(0, 1.4, 6.4), 0, 4},
}
for i, r in ROCHERS do
	cav("Rocher", r[1], r[2], CFrame.Angles(math.rad(r[4]), math.rad(r[3]), math.rad(r[4] * 0.6)), ROCHE[(i - 1) % #ROCHE + 1], M.Roche, true)
end
-- mousse et touffes d'herbe sur le dessus
for _, t in {{Vector3.new(4.6, 0.5, 4), Vector3.new(-2, 8.8, 3.4), 40}, {Vector3.new(3.6, 0.45, 3.4), Vector3.new(2.8, 8.1, 3.2), -12},
	{Vector3.new(2.6, 0.4, 2.4), Vector3.new(0.4, 10.2, 3.8), 20}, {Vector3.new(3.4, 0.4, 3), Vector3.new(-7, 3.3, 0.2), 35}} do
	cav("Mousse", t[1], t[2], CFrame.Angles(0, math.rad(t[3]), 0), MOUSSE, Enum.Material.LeafyGrass)
end
-- petits cailloux au pied
for _ = 1, 7 do
	local x = rng:NextNumber(-9, 9)
	if math.abs(x) > 4 then
		local t = rng:NextNumber(0.8, 1.8)
		piece("Caillou", Vector3.new(t, t * 0.6, t), CFrame.new(x, t * 0.25, rng:NextNumber(-4, -1.6)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0.3),
			ROCHE[rng:NextInteger(1, #ROCHE)], M.Roche)
	end
end

-- ===== Bouche de la caverne : fond sombre et lueur violette au loin =====
cav("Bouche", Vector3.new(5.2, 6, 0.6), Vector3.new(0, 3, -0.2), nil, Color3.fromRGB(10, 7, 14), M.Lisse)
-- pas de plaque lumineuse (elle faisait écran) ni d'éclats dans le passage : la lumière seule
local lueur = cav("Lueur", Vector3.new(0.2, 0.2, 0.2), Vector3.new(0, 1, -1), nil, VIOLET, M.Lisse)
lueur.Transparency = 1
O.lumiere(lueur, VIOLET, 1.3, 16)

-- ===== Cadre de mine en bois et enseigne =====
for _, s in {-1, 1} do
	cav("Poteau", Vector3.new(0.9, 6.4, 0.9), Vector3.new(s * 2.85, 3.2, -0.9), nil, C.BoisFonce, M.Bois, true)
	cav("Jambe", Vector3.new(0.5, 2.4, 0.5), Vector3.new(s * 2.1, 5.3, -0.9), CFrame.Angles(0, 0, math.rad(s * 45)), C.BoisFonce, M.Bois)
end
cav("Linteau", Vector3.new(7.2, 0.9, 1.1), Vector3.new(0, 6.75, -0.9), nil, C.BoisFonce, M.Bois)
local enseigne = cav("Enseigne", Vector3.new(6.4, 1.7, 0.25), Vector3.new(0, 7.9, -1.2), nil, C.Bois, M.Planches)
for _, s in {-1, 1} do
	cav("Chaine", Vector3.new(0.12, 0.6, 0.12), Vector3.new(s * 2.6, 7.2, -1.2), nil, C.Fer or Color3.fromRGB(60, 60, 64), M.Metal)
end
do
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0.3
	g.MaxDistance = 160
	g.Parent = enseigne
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Fantasy
	t.TextScaled = true
	t.TextColor3 = C.Or
	t.Text = "GROTTES COOP"
	t.Parent = g
	local contour = Instance.new("UIStroke")
	contour.Color = Color3.fromRGB(40, 22, 12)
	contour.Thickness = 3
	contour.Parent = t
	local marge = Instance.new("UIPadding")
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.1, 0)
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	marge.Parent = t
end
-- lanterne posée sur le rocher de droite (vu de l'avenue : à gauche de la bouche)
Lampadaires.lanterne(m, base * CFrame.new(7.2 * K, 3 * K, 0.2 * K), nil, 12)

-- ===== Cristaux violets qui sortent de la roche =====
local CRISTAUX = { -- {centre, longueur, rotation Y (°), inclinaison (°)} : le pied touche la roche
	{Vector3.new(-3.6, 5.6, 0.6), 2.6, -25, 20},
	{Vector3.new(-4.6, 4.6, 0), 1.6, -50, 35},
	{Vector3.new(3.8, 4.8, 0.3), 2.2, 30, -22},
	{Vector3.new(1.4, 9.4, 2.3), 2.8, 10, 12},
	{Vector3.new(6.6, 2.8, -2.6), 1.5, 55, -30},
	{Vector3.new(-6.4, 2.6, -2.75), 1.3, -60, 28},
}
local VIOLET_SOMBRE = Color3.fromRGB(112, 58, 190)
local VIOLET_MOYEN = Color3.fromRGB(142, 82, 224)
-- grappe : gangue de roche, grand cristal aux arêtes lumineuses, petits cristaux autour (cf = pied de la grappe)
local function grappe(cf, h)
	local r = h * 0.2
	for i = 0, 2 do -- éclats de roche mère au pied
		local t = r * (1.9 - i * 0.3)
		piece("Gangue", Vector3.new(t, t * 0.6, t), cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(r * 0.7, 0, 0) * CFrame.Angles(0.3, i, 0.25),
			ROCHE[i % #ROCHE + 1], M.Roche)
	end
	cristal(cf, r, h, VIOLET_SOMBRE, true)
	for i, p in {{0.62, 0.62, 32}, {0.5, 0.48, 40}, {0.42, 0.36, 52}} do -- {longueur, grosseur, inclinaison (°)}
		cristal(cf * CFrame.Angles(0, i * 2.2 + h, 0) * CFrame.new(0, 0, -r * 0.5) * CFrame.Angles(-math.rad(p[3]), 0, 0),
			r * p[2], h * p[1], if i == 2 then VIOLET_NEON else VIOLET_MOYEN, false, if i == 2 then M.Neon else nil)
	end
end
for _, c in CRISTAUX do
	local h = c[2] * K
	local cf = CFrame.Angles(math.rad(c[4] * 0.4), math.rad(c[3]), math.rad(c[4]))
	grappe(CFrame.new(c[1] * K) * cf * CFrame.new(0, -h * 0.4, 0), h * 1.05)
end
-- deux petites grappes au pied des poteaux, hors du passage
grappe(CFrame.new(-3.9 * K, 0, -1.3 * K) * CFrame.Angles(0, 0.4, math.rad(12)), 1.5)
grappe(CFrame.new(3.9 * K, 0, -1.3 * K) * CFrame.Angles(0, -0.6, math.rad(-14)), 1.2)

-- ===== Rails et wagonnet de butin =====
local FER, FER_CLAIR = Color3.fromRGB(58, 56, 60), Color3.fromRGB(104, 100, 102)
local ROUILLE = Color3.fromRGB(112, 72, 50)
piece("Ballast", Vector3.new(2.9, 0.1, 6.6), CFrame.new(0, 0.03, -3.8), Color3.fromRGB(84, 78, 74), M.Gravier)
for _, s in {-1, 1} do
	piece("SemelleRail", Vector3.new(0.3, 0.06, 6.4), CFrame.new(s * 0.75, 0.17, -3.8), ROUILLE, M.Rouille)
	piece("Rail", Vector3.new(0.14, 0.16, 6.4), CFrame.new(s * 0.75, 0.28, -3.8), FER_CLAIR, M.Metal)
end
for i = 0, 5 do
	local z = -1.2 - i * 1.05
	piece("Traverse", Vector3.new(2.4, 0.16, 0.42), CFrame.new(0, 0.07, z) * CFrame.Angles(0, (i % 3 - 1) * 0.04, 0), C.BoisFonce, M.Bois)
	for _, x in {-0.94, -0.56, 0.56, 0.94} do
		piece("TireFond", Vector3.new(0.09, 0.1, 0.09), CFrame.new(x, 0.18, z), FER, M.Metal)
	end
end
do
	local w = CFrame.new(0, 0.36, -5) -- posé sur le dessus des rails
	-- roues (boudin, bande de roulement, moyeu, rayons) et essieux
	for _, sz in {-0.75, 0.75} do
		O.decor(O.disque(m, 1.9, 0.14, base * w * CFrame.new(0, 0.38, sz), FER_CLAIR, M.Metal, "Essieu"))
		for _, sx in {-1, 1} do
			local roue = w * CFrame.new(sx * 0.75, 0.38, sz)
			O.decor(O.disque(m, 0.2, 0.76, base * roue, FER, M.Metal, "Roue"))
			O.decor(O.disque(m, 0.07, 0.92, base * roue * CFrame.new(-sx * 0.12, 0, 0), FER, M.Metal, "Boudin"))
			O.decor(O.disque(m, 0.03, 0.56, base * roue * CFrame.new(sx * 0.1, 0, 0), Color3.fromRGB(30, 28, 30), M.Metal, "Voile"))
			for k = 0, 2 do
				piece("Rayon", Vector3.new(0.06, 0.62, 0.09), roue * CFrame.new(sx * 0.11, 0, 0) * CFrame.Angles(k * math.pi / 3 + sz, 0, 0), FER_CLAIR, M.Metal)
			end
			O.decor(O.disque(m, 0.14, 0.2, base * roue * CFrame.new(sx * 0.12, 0, 0), C.Or, M.Metal, "Moyeu"))
		end
	end
	-- châssis : longerons, traverses, tampons et attelage à maillons
	for _, sx in {-1, 1} do
		piece("Longeron", Vector3.new(0.22, 0.28, 3), w * CFrame.new(sx * 0.5, 0.72, 0), C.BoisFonce, M.Bois)
	end
	for _, sz in {-1, 1} do
		piece("TraverseChassis", Vector3.new(1.9, 0.3, 0.2), w * CFrame.new(0, 0.72, sz * 1.5), FER, M.Metal)
		for _, sx in {-0.65, 0.65} do
			piece("Tampon", Vector3.new(0.3, 0.3, 0.14), w * CFrame.new(sx, 0.72, sz * 1.66), FER_CLAIR, M.Metal)
		end
		for i = 0, 1 do
			piece("Maillon", Vector3.new(if i == 0 then 0.18 else 0.07, if i == 0 then 0.07 else 0.18, 0.2),
				w * CFrame.new(0, 0.68 - i * 0.1, sz * (1.68 + i * 0.13)), FER_CLAIR, M.Metal)
		end
	end
	-- caisse : planches de bois, cornières et bandes de fer rivetées
	piece("Fond", Vector3.new(2, 0.14, 2.9), w * CFrame.new(0, 0.93, 0), C.BoisFonce, M.Planches)
	local PLANCHES = {Color3.fromRGB(104, 72, 46), Color3.fromRGB(122, 86, 55), Color3.fromRGB(94, 64, 42)}
	for i = 0, 2 do
		local y1 = 1.19 + i * 0.38
		for _, s in {-1, 1} do
			piece("Planche", Vector3.new(0.14, 0.35, 2.9), w * CFrame.new(s * 1.02, y1, 0), PLANCHES[(i + (s + 1) // 2) % 3 + 1], M.Bois)
			piece("Planche", Vector3.new(1.9, 0.35, 0.14), w * CFrame.new(0, y1, s * 1.38), PLANCHES[(i + 1 + (s + 1) // 2) % 3 + 1], M.Bois)
		end
	end
	piece("Interieur", Vector3.new(1.88, 1, 2.6), w * CFrame.new(0, 1.5, 0), Color3.fromRGB(40, 30, 24), M.Bois)
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			piece("Corniere", Vector3.new(0.24, 1.2, 0.24), w * CFrame.new(sx * 1.02, 1.56, sz * 1.38), FER, M.Metal)
		end
		piece("Rebord", Vector3.new(0.26, 0.14, 3.06), w * CFrame.new(sx * 1.03, 2.2, 0), FER_CLAIR, M.Metal)
		piece("Rebord", Vector3.new(1.8, 0.14, 0.26), w * CFrame.new(0, 2.2, sx * 1.4), FER_CLAIR, M.Metal)
		for _, z in {-0.55, 0.55} do -- bandes verticales des flancs et rivets
			piece("Bande", Vector3.new(0.06, 1.16, 0.2), w * CFrame.new(sx * 1.11, 1.56, z), FER, M.Metal)
			for _, y1 in {1.15, 1.55, 1.95} do
				piece("Rivet", Vector3.new(0.05, 0.09, 0.09), w * CFrame.new(sx * 1.155, y1, z), C.Or, M.Metal)
			end
		end
		piece("BandeFace", Vector3.new(1.8, 0.18, 0.06), w * CFrame.new(0, 1.56, sx * 1.47), FER, M.Metal)
		for _, x in {-0.7, -0.35, 0.35, 0.7} do
			piece("Rivet", Vector3.new(0.09, 0.09, 0.05), w * CFrame.new(x, 1.56, sx * 1.515), C.Or, M.Metal)
		end
		-- écusson : gemme violette sertie sur la face avant et la face arrière
		piece("Ecusson", Vector3.new(0.42, 0.42, 0.06), w * CFrame.new(0, 1.56, sx * 1.5) * CFrame.Angles(0, 0, math.pi / 4), C.Or, M.Metal)
		piece("GemmeEcusson", Vector3.new(0.26, 0.26, 0.08), w * CFrame.new(0, 1.56, sx * 1.52) * CFrame.Angles(0, 0, math.pi / 4), VIOLET_NEON, M.Neon)
	end
	-- butin : tas de minerai d'or, lingots et cristaux taillés
	piece("Or", Vector3.new(1.86, 0.3, 2.56), w * CFrame.new(0, 2.08, 0), Color3.fromRGB(176, 128, 46), M.Roche)
	local OR = {Color3.fromRGB(226, 176, 66), Color3.fromRGB(242, 198, 96), Color3.fromRGB(198, 146, 52)}
	local tas = Random.new(77)
	for i = 1, 24 do
		local x, z = tas:NextNumber(-0.76, 0.76), tas:NextNumber(-1.1, 1.1)
		local haut = 0.42 * (1 - math.abs(x) / 1.1) * (1 - math.abs(z) / 1.6) -- plus haut au milieu
		local t = tas:NextNumber(0.26, 0.46)
		piece("Pepite", Vector3.new(t, t * 0.8, t * 0.9), w * CFrame.new(x, 2.2 + haut, z) * CFrame.Angles(tas:NextNumber(0, 3), tas:NextNumber(0, 3), 0),
			OR[i % 3 + 1], M.Metal)
	end
	for _, l in {{-0.42, 2.62, -0.62, 0.5, 0.15}, {0.5, 2.55, 0.72, -0.7, -0.2}, {-0.5, 2.55, 0.78, 1.2, 0.25}} do
		piece("Lingot", Vector3.new(0.3, 0.2, 0.62), w * CFrame.new(l[1], l[2], l[3]) * CFrame.Angles(l[5], l[4], 0), C.Or, M.Metal).Reflectance = 0.15
	end
	cristal(w * CFrame.new(0.1, 2.3, 0.05) * CFrame.Angles(0.12, 0.3, -0.2), 0.24, 1.05, VIOLET_SOMBRE, true)
	cristal(w * CFrame.new(0.42, 2.3, -0.5) * CFrame.Angles(-0.4, 0.8, -0.45), 0.16, 0.72, VIOLET_NEON, false, M.Neon)
	cristal(w * CFrame.new(-0.4, 2.3, 0.15) * CFrame.Angles(0.1, 0, 0.55), 0.17, 0.78, Color3.fromRGB(48, 140, 214), false)
end

-- ===== Panneau d'affichage (parchemin) =====
local PANNEAU = CFrame.new(-8.2, 0, -4.6) * CFrame.Angles(0, math.rad(28), 0)
for _, s in {-1, 1} do
	piece("PiedPanneau", Vector3.new(0.4, 4.4, 0.4), PANNEAU * CFrame.new(s * 1.9, 2.2, 0.1), C.BoisFonce, M.Bois, true)
end
piece("CadrePanneau", Vector3.new(4.2, 2.9, 0.25), PANNEAU * CFrame.new(0, 3, 0.15), C.BoisFonce, M.Planches)
piece("ToitPanneau", Vector3.new(4.6, 0.25, 0.9), PANNEAU * CFrame.new(0, 4.55, 0) * CFrame.Angles(math.rad(-12), 0, 0), C.ToitRouge or C.BoisFonce, M.Tuiles)
local affiche = piece("Affiche", Vector3.new(3.7, 2.45, 0.05), PANNEAU * CFrame.new(0, 3, 0), PARCHEMIN, M.Lisse)
local enDirect
do
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 70
	g.LightInfluence = 0.6
	g.MaxDistance = 90
	g.Parent = affiche
	local function ligne(nom, posY, h, texte, couleur, police)
		local t = Instance.new("TextLabel")
		t.Name = nom
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.06, posY)
		t.Size = UDim2.fromScale(0.88, h)
		t.Font = police or Enum.Font.Merriweather
		t.TextScaled = true
		t.TextColor3 = couleur or ENCRE
		t.Text = texte
		t.Parent = g
		return t
	end
	ligne("Titre", 0.06, 0.24, "Expéditions", Color3.fromRGB(96, 40, 120), Enum.Font.Fantasy)
	ligne("Contenu", 0.34, 0.16, nbGrottes .. " grottes · " .. nbBoss .. " boss · butin rare")
	enDirect = ligne("EnDirect", 0.54, 0.16, "", Color3.fromRGB(120, 50, 150))
	ligne("Astuce", 0.76, 0.14, "Seul ou entre amis", ENCRE, Enum.Font.Merriweather)
end
local function majEnDirect()
	local n = workspace:GetAttribute("MineursEnGrotte") or 0
	enDirect.Text = if n <= 0 then "Sois le premier à descendre !"
		elseif n == 1 then "1 mineur dans les grottes en ce moment"
		else n .. " mineurs dans les grottes en ce moment"
end
majEnDirect()
workspace:GetAttributeChangedSignal("MineursEnGrotte"):Connect(majEnDirect)

-- ===== Invite « Aller aux grottes » devant la bouche =====
local signal = ServerStorage:WaitForChild("AllerAuxGrottes", 30)
if not signal then return end
local ancre = piece("InviteGrottes", Vector3.new(1, 1, 1), CFrame.new(0, 3, -2.2), VIOLET, M.Lisse)
ancre.Transparency = 1
local invite = Instance.new("ProximityPrompt")
invite.Name = "AllerAuxGrottes"
invite.ActionText = "Aller aux grottes"
invite.ObjectText = "Grottes coop"
invite.HoldDuration = 0
invite.MaxActivationDistance = 10
invite.RequiresLineOfSight = false
invite.Parent = ancre
invite.Triggered:Connect(function(joueur)
	if joueur:IsA("Player") and joueur.Parent == Players then signal:Fire(joueur) end
end)
