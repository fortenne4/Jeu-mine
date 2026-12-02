--[[ Grotte −1500 m « La Mine du Soleil enfoui » (palier 9, boss : le Pharaon du Soleil, BossProfondeurs).
	Plan aléatoire du générateur. Une mine de grès où les nains sont tombés sur un tombeau oublié.
	- Galeries étayées et ensablées, rails, wagonnets, cristaux d'ambre et de lune, ruines prises dans la roche
	- COULÉES DE SABLE : tombent du plafond à intervalles, ralentissent et repoussent (tag « CouleeSable »)
	- MÉCANIQUE « MecaniquePoudre » : une poudrière et un éboulement dans deux endroits différents ; on porte les barils,
	  on allume la mèche, le trésor est derrière (serveur : MecaniquesMines)
	- Salle du boss : disque solaire fendu contre la paroi, étais, sable
	Zones : Camp, Poudriere, Eboulement9, Pharaon. ]]
local GT = require(script.Parent.GrotteTheme)
local Kit = require(script.Parent.GrotteMineKit)

local GrotteSoleil = {}
local rgb = Color3.fromRGB
local Y = Vector3.yAxis

local P = {
	bois = rgb(112, 74, 46), boisClair = rgb(150, 106, 66), boisSombre = rgb(72, 48, 32), fer = rgb(78, 76, 80), rouille = rgb(128, 74, 44),
	lampe = rgb(255, 180, 92), roche = rgb(120, 92, 64), rocheClaire = rgb(160, 126, 86), rocheSombre = rgb(86, 64, 46),
	sable = rgb(206, 166, 104), ambre = rgb(255, 170, 60), lune = rgb(150, 208, 255), or_ = rgb(232, 178, 70), lapis = rgb(44, 88, 180),
	rouge = rgb(158, 52, 44), nuit = rgb(30, 24, 20),
}

function GrotteSoleil.decorer(ctx, infos, outils)
	local T = GT.nouveau(ctx, infos, outils)
	local K = Kit.nouveau(T, P)
	local rng, M, decor = T.rng, T.M, T.decor
	local sansOmbre = K.sansOmbre
	local SABLE, GRES = Enum.Material.Sand, Enum.Material.Sandstone

	-- petit tas de sable posé au sol
	local function tas(parent, p: Vector3, r: number)
		for k = 0, 2 do
			sansOmbre(T.cylindre(parent, 0.45, r * (2 - k * 0.6), CFrame.new(p + Y * (0.05 + k * 0.35)), P.sable:Lerp(P.rocheClaire, k * 0.15), SABLE, "Sable"))
		end
	end
	-- hiéroglyphes lumineux sur la face avant (-Z) de cf
	local function glyphes(parent, cf: CFrame, n: number)
		for k = 0, n - 1 do
			local c = cf * CFrame.new(0, k * 0.95, 0)
			if k % 3 == 1 then c *= CFrame.Angles(0, 0, math.pi / 4) end
			sansOmbre(T.bloc(parent, if k % 3 == 0 then Vector3.new(0.6, 0.16, 0.1) else Vector3.new(0.36, 0.36, 0.1), c, P.ambre, M.Neon, "Glyphe"))
		end
	end
	local function colonne(cf: CFrame, h: number)
		local m = T.modele("ColonneTombeau")
		T.bloc(m, Vector3.new(3.4, 1.4, 3.4), cf, P.rocheClaire, GRES, "Base")
		T.cylindre(m, h, 2.4, cf * CFrame.new(0, h / 2, 0), P.rocheClaire, GRES, "Fut")
		for k, c in {P.or_, P.lapis} do
			sansOmbre(T.cylindre(m, 0.45, 2.6, cf * CFrame.new(0, 1 + k * 0.5, 0), c, M.Metal, "Bague"))
		end
		T.bloc(m, Vector3.new(1.8, 1, 1.8), cf * CFrame.new(0.2, h + 0.2, 0) * CFrame.Angles(0.2, 0.5, 0.15), P.rocheClaire, GRES, "Brisure")
	end

	K.camp(P.lampe)

	-- ===== Mécanique : poudrière et éboulement =====
	local salles = K.candidates()
	local roles = {}
	if #salles == 0 then salles = {T.boss} end
	-- l'éboulement dans la plus grande salle, la poudrière dans la plus éloignée de celle-ci (ou plus loin dans la même)
	local sE = salles[1]
	local sP = sE
	for _, s in salles do
		if s ~= sE and (sP == sE or (s.p - sE.p).Magnitude > (sP.p - sE.p).Magnitude) then sP = s end
	end
	local meca = T.modele("MecaniquePoudre")
	local cfE, _ = K.placer(sE, 1.5, 9)
	if cfE then
		roles[sE] = true
		local eb = T.modele("Eboulement", meca)
		K.tresor(eb, cfE, 1.5, {P.roche, P.rocheClaire, P.rocheSombre}, GRES, P.ambre)
		K.ancre(eb, "AncreEboulement", cfE * CFrame.new(0, 2, -6.5))
		K.ancre(eb, "AncreMeche", cfE * CFrame.new(0, 2.5, -20))
		T.zone(sE.p, sE.r + 4, P.ambre, "Eboulement9")
	end
	local cfP, _ = K.placer(sP, 4, 6)
	if cfP then
		roles[sP] = true
		local pd = T.modele("Poudriere", meca)
		for _, x in {-4, 4} do
			T.bloc(pd, Vector3.new(0.9, 8, 0.9), cfP * CFrame.new(x, 3.6, 0), P.bois, M.Bois, "Poteau")
		end
		T.bloc(pd, Vector3.new(10, 1, 1.1), cfP * CFrame.new(0, 7.8, 0), P.boisSombre, M.Bois, "Chapeau")
		T.bloc(pd, Vector3.new(4.4, 1.4, 0.3), cfP * CFrame.new(0, 6.4, -0.3), P.boisClair, M.Planches, "Panneau")
		sansOmbre(T.bloc(pd, Vector3.new(0.8, 0.8, 0.1), cfP * CFrame.new(0, 6.4, -0.52) * CFrame.Angles(0, 0, math.pi / 4), rgb(255, 106, 40), M.Neon, "Danger"))
		for k = 0, 5 do
			local c = cfP * CFrame.new(-2.2 + (k % 3) * 2.2, if k > 2 then 3.6 else 1.1, 1.2)
			T.cylindre(pd, 2.3, 1.8, c, P.rouge, M.Planches, "Baril")
			for _, y in {-0.8, 0.8} do sansOmbre(T.cylindre(pd, 0.2, 1.95, c * CFrame.new(0, y, 0), P.fer, M.Metal, "Cercle")) end
		end
		K.lanterne(pd, (cfP * CFrame.new(3, 6, -0.4)).Position, true)
		K.ancre(pd, "AncrePoudre", cfP * CFrame.new(0, 2.6, -1))
		T.interdire(cfP.Position, 6)
		T.zone(cfP.Position, 22, rgb(255, 150, 90), "Poudriere")
	end

	-- ===== Galeries : cadres, rails, sable, ruines =====
	-- (un cadre tous les 30 studs au plus près ; les étais et vieux rails du décor générique sont coupés plus bas : mine = false)
	K.cadres(30)
	K.rails()
	K.wagonnets(3)
	local nRuines = 0
	for _, g in T.galeries do
		for i, pt in g.pts do
			if i % 5 == 0 and (pt.p - T.depart.p).Magnitude > 20 then
				local lat = Vector3.new(-pt.t.Z, 0, pt.t.X) * (if rng:NextNumber() < 0.5 then 1 else -1)
				local sol = T.solEn(pt.p + lat * pt.r * 0.8)
				if sol and T.libre(sol.Position, 2) then tas(decor, sol.Position, rng:NextNumber(1.4, 2.6)) end
				-- pan de mur du tombeau mis au jour
				local mur = if nRuines < 7 and i % 15 == 0 then outils.paroi(pt.p, lat, 3, pt.r + 8) else nil
				if mur and math.abs(mur.Normal.Y) < 0.4 and T.libre(mur.Position, 2) then
					nRuines += 1
					local m = T.modele("MurTombeau")
					local n = T.unite(T.plat(mur.Normal), -lat)
					local cf = CFrame.lookAt(mur.Position, mur.Position + n)
					for k = 0, 7 do
						T.bloc(m, Vector3.new(2.2, 1.5, 1), cf * CFrame.new(-3.3 + (k % 4) * 2.2 + (k // 4) * 0.6, -1.4 + (k // 4) * 1.55, 0.1)
							* CFrame.Angles(0, rng:NextNumber(-0.06, 0.06), 0), P.rocheClaire, GRES, "Moellon")
					end
					glyphes(m, cf * CFrame.new(0.6, -1.6, -0.5), 3)
				end
			end
		end
	end

	-- ===== Salles : coulées de sable, colonnes à demi enfouies =====
	local nCoulees = 0
	for _, s in T.salles do
		if not s.depart then
			for k = 1, if s.r >= 20 then 2 else 1 do
				local a = rng:NextNumber(0, math.pi * 2)
				local sol = T.solEn(s.p + Vector3.new(math.cos(a), 0, math.sin(a)) * s.r * rng:NextNumber(0.3, 0.6))
				local haut = sol and T.plafondEn(sol.Position + Y, 60)
				if sol and haut and nCoulees < 9 and T.libre(sol.Position, 4) and (sol.Position - T.depart.p).Magnitude > 45 then
					nCoulees += 1
					local m = T.modele("CouleeSable")
					tas(m, sol.Position, 2.6)
					local source = T.volume(m, Vector3.new(4, 0.5, 4), CFrame.new(haut.Position - Y * 0.6), "Source")
					local H = haut.Position.Y - sol.Position.Y
					T.emetteur(source, {Name = "Sable", Enabled = false, Texture = GT.TEX_FUMEE, Color = ColorSequence.new(P.sable), LightInfluence = 0.6,
						Size = NumberSequence.new(1.2, 2.6), Transparency = NumberSequence.new(0.15, 0.5), Lifetime = NumberRange.new(math.clamp(H / 26, 0.4, 1.8)),
						Speed = NumberRange.new(26), EmissionDirection = Enum.NormalId.Bottom, Rate = 70, SpreadAngle = Vector2.new(3, 3)})
					T.emetteur(source, {Name = "Filet", Texture = GT.TEX_FUMEE, Color = ColorSequence.new(P.sable), LightInfluence = 0.6,
						Size = NumberSequence.new(0.4), Transparency = NumberSequence.new(0.4), Lifetime = NumberRange.new(math.clamp(H / 22, 0.4, 2)),
						Speed = NumberRange.new(22), EmissionDirection = Enum.NormalId.Bottom, Rate = 8, SpreadAngle = Vector2.new(1, 1)})
					local alerte = sansOmbre(T.cylindre(m, 0.12, 12, CFrame.new(sol.Position + Y * 0.15), rgb(255, 150, 60), M.Neon, "Alerte"), 1)
					alerte:SetAttribute("Rayon", 6)
					T.tag(m, "CouleeSable")
				end
			end
			if not s.boss and rng:NextNumber() < 0.7 then
				local p = T.coinSalle(s, s.r * 0.78)
				local sol = T.solEn(p)
				if sol and T.solLibre(sol.Position, 3, 5) then
					colonne(CFrame.new(sol.Position) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 3), rng:NextNumber(-0.15, 0.15)), rng:NextNumber(4, 9))
					tas(decor, sol.Position, 3)
				end
			end
		end
	end
	K.cristauxSalles({P.ambre, P.lune, P.ambre}, 4, 1.8, 4.2)

	-- ===== Salle du boss : disque solaire fendu, étais, braseros de mine =====
	local b = T.boss
	local c = infos.salleBoss
	local cfB, _ = K.placer(b, 1, 4)
	if cfB then
		local m = T.modele("DisqueSolaire")
		local centre = cfB * CFrame.new(0, 10, 0) * CFrame.Angles(0.12, 0, 0.18)
		local face = centre * CFrame.Angles(0, math.pi / 2, 0)
		T.disque(m, 1.6, 13, face, P.rocheClaire, GRES, "Disque")
		T.disque(m, 1.9, 9.5, face, P.or_, M.Metal, "Couronne")
		T.lumiere(sansOmbre(T.disque(m, 2.2, 7, face, P.ambre, M.Neon, "Soleil")), P.ambre, 2, 50)
		for k = 0, 11 do
			if k ~= 7 and k ~= 8 then -- rayons brisés
				T.bloc(m, Vector3.new(1.4, if k % 2 == 0 then 5 else 3, 1.2), centre * CFrame.Angles(0, 0, k * math.pi / 6) * CFrame.new(0, 8.4, 0), P.or_, GRES, "Rayon")
			end
		end
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2 + 0.3
		local sol = T.solEn(c + Vector3.new(math.cos(a), 0, math.sin(a)) * T.rb * 0.8)
		if sol and T.libre(sol.Position, 1) then
			tas(decor, sol.Position, 2.4)
			T.bloc(decor, Vector3.new(0.4, 5, 0.4), CFrame.new(sol.Position + Y * 2.4), P.bois, M.Bois, "Mat")
			K.lanterne(decor, sol.Position + Y * 5.2, k % 2 == 0)
		end
	end
	T.zone(c, T.rb + 8, P.ambre, "Pharaon")

	-- ===== Décor générique, poussière, veines, éclairage, guide =====
	T.decorGenerique({cristaux = false, bassins = false, torches = false, poussieres = false, boss = false, champignons = false, humide = false,
		mine = false, racines = false, couleurs = {Roche = {P.roche, GRES}, Goutte = {P.sable, M.Verre, 0.4}, Lueur = {P.ambre, M.Neon}}})
	for _, s in T.salles do
		T.particulesSalle(s, {Name = "Poussiere", Texture = GT.TEX_ETINCELLE, Color = ColorSequence.new(P.sable, P.ambre), LightEmission = 0.4,
			Size = NumberSequence.new(0.12), Transparency = NumberSequence.new({T.kp(0, 1), T.kp(0.5, 0.35), T.kp(1, 1)}),
			Lifetime = NumberRange.new(4, 7), Rate = 7, Speed = NumberRange.new(0.2, 0.7), SpreadAngle = Vector2.new(180, 180)})
	end
	T.veinesEtGalets({P.ambre, P.lune, P.ambre}, 3, P.ambre)
	T.eclairageBase({
		teinte = function(s)
			if s.boss then return P.ambre end
			return if roles[s] then P.lampe else P.lampe:Lerp(P.sable, 0.5)
		end,
		galerie = P.lampe:Lerp(P.sable, 0.4),
		lum = 0.6,
	})
	T.guide()
	ctx.modele:SetAttribute("Theme", "SoleilEnfoui")
end

return GrotteSoleil
