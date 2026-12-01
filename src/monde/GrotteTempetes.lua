--[[ Grotte −1900 m « La Faille des Tempêtes » (palier 10, boss : le Roi des Tempêtes, BossProfondeurs).
	Plan aléatoire du générateur. Une mine d'ardoise dont les cristaux sont chargés d'électricité.
	- Galeries étayées parcourues de câbles de cuivre, grands cristaux reliés par des arcs de foudre, brume au sol
	- RAILS ÉLECTRIFIÉS : certains tronçons se déchargent à intervalles (annoncés) ; on s'écarte de la voie ou on
	  s'abrite sous un auvent de bois (dossier « RailsElectriques »)
	- MÉCANIQUE « MecaniqueForeuse » : une foreuse face à la paroi ; on la défend pendant qu'elle perce jusqu'au trésor
	  (serveur : MecaniquesMines)
	- Salle du boss : géode brisée, cristaux chargés et pylônes de cuivre
	Zones : Camp, Foreuse, RoiTempetes. ]]
local GT = require(script.Parent.GrotteTheme)
local Kit = require(script.Parent.GrotteMineKit)

local GrotteTempetes = {}
local rgb = Color3.fromRGB
local Y = Vector3.yAxis

local P = {
	bois = rgb(96, 70, 52), boisClair = rgb(132, 98, 70), boisSombre = rgb(62, 46, 38), fer = rgb(84, 88, 100), rouille = rgb(118, 68, 46),
	lampe = rgb(255, 184, 104), roche = rgb(70, 78, 100), rocheClaire = rgb(98, 108, 134), rocheSombre = rgb(44, 50, 68),
	cyan = rgb(80, 214, 255), blanc = rgb(214, 246, 255), violet = rgb(160, 104, 255), cuivre = rgb(190, 112, 62), acier = rgb(60, 68, 88),
}

function GrotteTempetes.decorer(ctx, infos, outils)
	local T = GT.nouveau(ctx, infos, outils)
	local K = Kit.nouveau(T, P)
	local rng, M, decor = T.rng, T.M, T.decor
	local sansOmbre = K.sansOmbre
	local ARDOISE = Enum.Material.Slate

	-- arc de foudre figé entre deux points (segments de néon)
	local function arc(parent, a: Vector3, b: Vector3, ep: number)
		local n = math.clamp(math.floor((b - a).Magnitude / 3), 3, 9)
		local prec = a
		for k = 1, n do
			local q = a:Lerp(b, k / n)
			if k < n then q += Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) end
			local p = sansOmbre(T.bloc(parent, Vector3.new(ep, ep, (q - prec).Magnitude + 0.1), CFrame.lookAt((q + prec) / 2, q), P.cyan, M.Neon, "Arc"))
			if k % 2 == 0 then T.tag(p, "GrottePulse") end
			prec = q
		end
	end
	local function pylone(parent, cf: CFrame, h: number): Vector3
		T.bloc(parent, Vector3.new(2.6, 1, 2.6), cf * CFrame.new(0, 0.3, 0), P.rocheClaire, ARDOISE, "Socle")
		T.cylindre(parent, h, 0.8, cf * CFrame.new(0, h / 2, 0), P.acier, M.Metal, "Mat")
		for k = 0, 3 do
			sansOmbre(T.cylindre(parent, 0.4, 2.3 - k * 0.25, cf * CFrame.new(0, 2 + k * (h - 4) / 4, 0), P.cuivre, M.Metal, "Spire"))
		end
		local tete = cf * CFrame.new(0, h + 0.6, 0)
		sansOmbre(T.boule(parent, Vector3.one * 1.7, tete, P.cyan, M.Neon, "Boule"))
		return tete.Position
	end

	K.camp(P.lampe)

	-- ===== Mécanique : la foreuse =====
	local salles = K.candidates()
	if #salles == 0 then salles = {T.boss} end
	local sF = salles[1]
	local cfT, _ = K.placer(sF, 1.5, 12)
	if cfT then
		local meca = T.modele("MecaniqueForeuse")
		K.tresor(meca, cfT, 1.5, {P.roche, P.rocheClaire, P.rocheSombre}, ARDOISE, P.violet)
		local cf = cfT * CFrame.new(0, 0, -9.5) * CFrame.Angles(0, math.pi, 0) -- -Z vers la paroi
		local sol = T.solEn(cf.Position)
		if sol then cf = CFrame.new(sol.Position) * cf.Rotation end
		local f = T.modele("Foreuse", meca)
		for _, x in {-2.6, 2.6} do
			T.solide(f, Vector3.new(1.5, 1.8, 8), cf * CFrame.new(x, 0.9, 0.5), P.acier, M.Metal, "Chenille")
		end
		T.solide(f, Vector3.new(4.4, 3, 6.4), cf * CFrame.new(0, 3, 0.8), P.rouille, M.Rouille, "Corps")
		T.bloc(f, Vector3.new(3.2, 2, 2.6), cf * CFrame.new(0, 5.4, 2.2), P.acier, M.Metal, "Cabine")
		for _, z in {-1.6, 0.4, 2.4} do
			sansOmbre(T.bloc(f, Vector3.new(4.6, 3.2, 0.35), cf * CFrame.new(0, 3, z), P.cuivre, M.Metal, "Cerclage"))
		end
		for _, x in {-1.2, 1.2} do
			T.cylindre(f, 2.2, 0.6, cf * CFrame.new(x, 5.6, -0.6), P.cuivre, M.Metal, "Bobine")
			sansOmbre(T.boule(f, Vector3.one, cf * CFrame.new(x, 7.1, -0.6), P.acier, M.Neon, "Boule"))
		end
		for k = 1, 5 do -- jauge : s'allume avec la progression
			sansOmbre(T.bloc(f, Vector3.new(0.55, 0.9, 0.2), cf * CFrame.new(-1.8 + k * 0.6, 5.5, 3.6), P.rocheSombre, M.Neon, "Jauge" .. k))
		end
		-- tête de forage : tourne chez les joueurs quand le serveur lui donne le tag « Rotatif » (axe X du pivot)
		local tete = T.modele("Tete", f)
		local axe = cf * CFrame.new(0, 3, -2.6) * CFrame.Angles(0, math.pi / 2, 0)
		for k = 0, 4 do
			T.disque(tete, 0.8, 4.2 - k * 0.8, axe * CFrame.new(k * 0.75, 0, 0), if k % 2 == 0 then P.fer else P.rocheClaire, M.Metal, "Cone")
			T.bloc(tete, Vector3.new(0.5, 4.6 - k * 0.8, 0.4), axe * CFrame.new(k * 0.75, 0, 0) * CFrame.Angles(k * 0.5, 0, 0), P.cuivre, M.Metal, "Dent")
		end
		tete.WorldPivot = axe
		tete:SetAttribute("Vitesse", 9)
		K.ancre(f, "AncreForeuse", cf * CFrame.new(0, 3, 5))
		for i, e in T.entrees(sF) do -- les vagues arrivent par les galeries
			local se = T.solEn(e)
			if se then K.ancre(meca, "EntreeVague", CFrame.new(se.Position + Y * 0.5)) end
			if i >= 12 then break end
		end
		-- barricades autour de la machine
		for _, x in {-8, 8} do
			local s2 = T.solEn((cf * CFrame.new(x, 0, 6)).Position)
			if s2 then
				local bc = CFrame.new(s2.Position) * cf.Rotation * CFrame.Angles(0, if x < 0 then 0.5 else -0.5, 0)
				for k = 0, 2 do
					T.bloc(decor, Vector3.new(5.5, 0.8, 0.35), bc * CFrame.new(0, 0.7 + k * 1.1, 0), P.boisClair, M.Planches, "Barricade")
				end
				for _, dx in {-2.2, 2.2} do
					T.bloc(decor, Vector3.new(0.45, 4, 0.45), bc * CFrame.new(dx, 1.7, 0.4) * CFrame.Angles(0.25, 0, 0), P.boisSombre, M.Bois, "Pieu")
				end
			end
		end
		T.interdire(cf.Position, 10)
		T.zone(cf.Position, sF.r + 4, P.violet:Lerp(P.cyan, 0.4), "Foreuse")
	end

	-- ===== Galeries : cadres et câbles de cuivre =====
	local precedent: CFrame? = nil
	K.cadres(24, function(cf, _, g2, h)
		local q = cf * CFrame.new(g2 - 0.8, h - 3, 0)
		sansOmbre(T.bloc(decor, Vector3.new(0.7, 1, 0.7), q, P.cuivre, M.Metal, "Isolateur"))
		if precedent and (precedent.Position - q.Position).Magnitude < 34 and not T.trace(precedent.Position, q.Position - precedent.Position) then
			local a, b = precedent.Position, q.Position
			local mil = (a + b) / 2 - Y * 1.2
			for _, seg in {{a, mil}, {mil, b}} do
				sansOmbre(T.bloc(decor, Vector3.new(0.16, 0.16, (seg[2] - seg[1]).Magnitude), CFrame.lookAt((seg[1] + seg[2]) / 2, seg[2]), P.cuivre, M.Metal, "Cable"))
			end
		end
		precedent = q
	end)
	K.wagonnets(3)

	-- ===== Rails : des tronçons de 6 segments sous tension, séparés par des passages sûrs =====
	local electriques = Instance.new("Folder")
	electriques.Name = "RailsElectriques"
	electriques.Parent = decor
	local nTroncons = 0
	for _, voie in K.rails() do
		local i = 3
		while i + 5 <= #voie - 2 and nTroncons < 8 do
			nTroncons += 1
			local t = T.modele("Troncon", electriques)
			for k = i, i + 5 do
				local s = voie[k]
				local dir = s.b - s.a
				local cf = CFrame.lookAt((s.a + s.b) / 2, s.b)
				T.volume(t, Vector3.new(5, 1, dir.Magnitude + 0.4), cf, "Segment")
				for _, x in {-1.4, 1.4} do
					sansOmbre(T.bloc(t, Vector3.new(0.34, 0.3, dir.Magnitude + 0.1), cf * CFrame.new(x, 0.42, 0), P.cyan, M.Neon, "Courant"), 1)
				end
			end
			-- abri de bois au bord de la voie, au milieu du tronçon
			local m = voie[i + 3]
			local d = T.unite(T.plat(m.b - m.a), Vector3.zAxis)
			local lat = Vector3.new(-d.Z, 0, d.X)
			for _, sens in {1, -1} do
				local sol = T.solEn(m.a + lat * sens * 5.2)
				if sol and T.libre(sol.Position, 1) then
					local ab = CFrame.lookAt(sol.Position, sol.Position - lat * sens)
					sansOmbre(T.bloc(t, Vector3.new(5, 0.25, 3.4), ab * CFrame.new(0, 0.1, 0), P.boisClair, M.Planches, "Plancher"))
					for _, x in {-2.3, 2.3} do
						T.bloc(t, Vector3.new(0.5, 7, 0.5), ab * CFrame.new(x, 3.4, 1.2), P.bois, M.Bois, "Poteau")
					end
					T.bloc(t, Vector3.new(5.6, 0.4, 3.8), ab * CFrame.new(0, 7, 0) * CFrame.Angles(0.12, 0, 0), P.boisSombre, M.Planches, "Toit")
					K.ancre(t, "Abri", ab * CFrame.new(0, 2, 0))
					break
				end
			end
			i += 11
		end
	end

	-- ===== Salles : cristaux chargés reliés par la foudre =====
	K.cristauxSalles({P.cyan, P.violet, P.cyan}, 4, 2, 5)
	for _, s in T.salles do
		if not s.depart then
			local sommets = {}
			for _ = 1, 2 do
				local p = T.coinSalle(s, s.r * 0.84)
				local sol = T.solEn(p)
				if sol and T.solLibre(sol.Position, 3, 5) and (not sommets[1] or (sommets[1] - sol.Position).Magnitude > 9) then
					local h = rng:NextNumber(6, 8.5)
					K.cristaux(decor, CFrame.new(sol.Position), h, P.cyan, true)
					table.insert(sommets, sol.Position + Y * (h - 0.8))
					T.interdire(sol.Position, 3)
				end
			end
			local haut = sommets[1] and T.plafondEn(sommets[1] + Y, 60)
			if #sommets == 2 and not T.trace(sommets[1], sommets[2] - sommets[1]) then
				arc(decor, sommets[1], sommets[2], 0.3)
			elseif haut then
				arc(decor, sommets[1], haut.Position, 0.3)
			end
		end
	end

	-- ===== Salle du boss : géode brisée et pylônes =====
	local c = infos.salleBoss
	local cfB, _ = K.placer(T.boss, 1, 4)
	if cfB then
		local m = T.modele("Geode")
		for k = 0, 12 do
			local a = k / 12 * math.pi
			T.bloc(m, Vector3.new(3.6, 3.6, 4), cfB * CFrame.new(math.cos(a) * 9, math.sin(a) * 11, 0) * CFrame.Angles(0.2, 0, a), P.rocheSombre, ARDOISE, "Coque")
		end
		for k = 1, 14 do
			local a, r = rng:NextNumber(0.1, math.pi - 0.1), rng:NextNumber(2, 7)
			local h = rng:NextNumber(3, 6)
			local p = sansOmbre(T.bloc(m, Vector3.new(h * 0.2, h * 0.2, h), cfB * CFrame.new(math.cos(a) * r, math.sin(a) * r * 1.2, -h * 0.3)
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.4, 0.4), 0.8), if k % 3 == 0 then P.cyan else P.violet, M.Neon, "Cristal"))
			if k == 1 then T.lumiere(p, P.violet, 2, 50) elseif k % 4 == 0 then T.tag(p, "GrottePulse") end
		end
	end
	local prec: Vector3? = nil
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2 + 0.4
		local sol = T.solEn(c + Vector3.new(math.cos(a), 0, math.sin(a)) * T.rb * 0.82)
		local tete: Vector3? = nil
		if sol and T.libre(sol.Position, 1) then
			tete = pylone(T.modele("Pylone"), CFrame.new(sol.Position), 9)
			if prec and k % 2 == 1 and not T.trace(prec, tete - prec) then arc(decor, prec, tete, 0.28) end
		end
		prec = tete
	end
	T.zone(c, T.rb + 8, P.cyan:Lerp(P.violet, 0.4), "RoiTempetes")

	-- ===== Décor générique, brume, veines, éclairage, guide =====
	T.decorGenerique({cristaux = false, bassins = false, torches = false, poussieres = false, boss = false, champignons = true, humide = false,
		mine = true, racines = false, couleurs = {Roche = {P.roche, ARDOISE}, Goutte = {P.blanc, M.Verre, 0.3}, Chapeau = {rgb(60, 150, 180), M.Lisse},
			Pied = {rgb(180, 190, 205), M.Lisse}, Lueur = {P.cyan, M.Neon}}})
	for _, s in T.salles do
		T.particulesSalle(s, {Name = "Charge", Texture = GT.TEX_ETINCELLE, Color = ColorSequence.new(P.blanc, P.cyan), LightEmission = 1,
			Size = NumberSequence.new({T.kp(0, 0.25), T.kp(1, 0)}), Lifetime = NumberRange.new(0.6, 1.6), Rate = 8,
			Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180)})
	end
	T.veinesEtGalets({P.cyan, P.violet, P.cyan}, 3, P.cyan)
	T.eclairageBase({
		teinte = function(s)
			if s.boss then return P.violet:Lerp(P.cyan, 0.5) end
			if s.depart then return P.lampe end
			return if s == sF then P.violet:Lerp(P.blanc, 0.3) else P.cyan:Lerp(P.blanc, 0.3)
		end,
		galerie = P.cyan:Lerp(P.lampe, 0.35),
		lum = 0.6,
	})
	T.guide()
	ctx.modele:SetAttribute("Theme", "FailleTempetes")
end

return GrotteTempetes
