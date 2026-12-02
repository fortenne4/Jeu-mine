--[[ Outils communs aux mines des paliers 9 (GrotteSoleil) et 10 (GrotteTempetes), au-dessus de GrotteTheme.
	Tout s'adapte au plan tiré au hasard : cadres et rails suivent les galeries, les mécaniques cherchent une place
	contre une paroi (placer), le trésor est caché derrière un bouchon (tresor) que le serveur retire (MecaniquesMines).

	local K = Kit.nouveau(T, P) -- P : palette {bois, boisClair, boisSombre, fer, rouille, lampe, roche, rocheClaire} ]]
local B = require(script.Parent.Batiments)
local O = require(script.Parent.Outils)

local Kit = {}
local Y = Vector3.yAxis

function Kit.nouveau(T, P)
	local K = {}
	local rng, M, decor = T.rng, T.M, T.decor
	local plat, unite = T.plat, T.unite

	function K.sansOmbre(p: BasePart, t: number?): BasePart
		p.CastShadow = false
		if t then p.Transparency = t end
		return p
	end
	local sansOmbre = K.sansOmbre

	-- point invisible lu par le serveur (invites, effets, positions)
	function K.ancre(parent, nom: string, cf: CFrame): BasePart
		local p = T.volume(parent, Vector3.one, cf, nom)
		return p
	end

	function K.lanterne(parent, pos: Vector3, eclaire: boolean?)
		local coeur = sansOmbre(T.bloc(parent, Vector3.new(0.6, 0.8, 0.6), CFrame.new(pos), P.lampe, M.Neon, "Flamme"))
		for _, y in {-0.5, 0.5} do
			sansOmbre(T.bloc(parent, Vector3.new(0.95, 0.2, 0.95), CFrame.new(pos + Y * y), P.fer, M.Metal, "Lanterne"))
		end
		if eclaire then T.lumiere(coeur, P.lampe, 1.1, 20) end
	end

	function K.cristaux(parent, base: CFrame, h: number, couleur: Color3, eclaire: boolean?)
		local m = T.modele("CristauxMine", parent)
		for k = 1, rng:NextInteger(3, 5) do
			local hh = if k == 1 then h else h * rng:NextNumber(0.4, 0.75)
			local incl = if k == 1 then 0.08 else 0.5
			local cf = base * CFrame.Angles(rng:NextNumber(-incl, incl), rng:NextNumber(0, 6), rng:NextNumber(-incl, incl)) * CFrame.new(0, hh / 2 - 0.4, 0)
			sansOmbre(T.bloc(m, Vector3.new(hh * 0.22, hh, hh * 0.22), cf, couleur, M.Verre, "Cristal"), 0.25)
			local coeur = sansOmbre(T.bloc(m, Vector3.new(hh * 0.1, hh * 0.85, hh * 0.1), cf, couleur:Lerp(Color3.new(), 0.2), M.Neon, "Coeur"))
			if k == 1 then
				if eclaire then T.remplir(coeur, couleur, 0.9, 18) end
				if rng:NextNumber() < 0.4 then T.tag(coeur, "GrottePulse") end
			end
		end
		return m
	end

	-- cristaux au pied des parois, dans toutes les salles sauf l'arrivée
	function K.cristauxSalles(couleurs: {Color3}, n: number, h0: number, h1: number)
		for _, s in T.salles do
			for k = 1, if s.depart then 0 else n do
				local a = rng:NextNumber(0, math.pi * 2)
				local sol = T.solEn(s.p + Vector3.new(math.cos(a), 0, math.sin(a)) * s.r * rng:NextNumber(0.82, 0.98))
				if sol and T.solLibre(sol.Position, 2, 5) then
					K.cristaux(decor, CFrame.new(sol.Position), rng:NextNumber(h0, h1), couleurs[rng:NextInteger(1, #couleurs)], k == 1)
				end
			end
		end
	end

	-- cadres de soutènement le long des galeries ; surCadre(cf, g1, g2, h) ajoute un détail (câble…).
	-- Écart d'au moins « pas » entre deux cadres, même d'une galerie à l'autre (sinon ils s'entassent aux croisements).
	function K.cadres(pas: number, surCadre: ((CFrame, number, number, number) -> ())?)
		local n = 0
		local poses: {Vector3} = {}
		for _, g in T.galeries do
			for i = 2, #g.pts - 1 do
				local pt = g.pts[i]
				local ok = (pt.p - T.depart.p).Magnitude > 24
				for _, q in poses do
					if ok and plat(pt.p - q).Magnitude < pas then ok = false end
				end
				for _, s in T.salles do
					if ok and plat(pt.p - s.p).Magnitude < s.r * 0.95 then ok = false end
				end
				local sol = ok and T.solEn(pt.p)
				local haut = sol and T.plafondEn(sol.Position + Y, 60)
				if sol and haut then
					table.insert(poses, pt.p)
					local y0 = sol.Position.Y
					local h = math.clamp(haut.Position.Y - y0 - 0.6, 8, 11)
					local t = unite(plat(pt.t), Vector3.zAxis)
					local lat = Vector3.new(-t.Z, 0, t.X)
					local cf = CFrame.lookAt(Vector3.new(pt.p.X, y0, pt.p.Z), Vector3.new(pt.p.X, y0, pt.p.Z) + t)
					local function bord(sens: number): number
						local hit = T.trace(Vector3.new(pt.p.X, y0 + 3, pt.p.Z), lat * sens * 20)
						return if hit then math.clamp(hit.Distance - 0.8, 4, 11) else 8
					end
					local g1, g2 = bord(-1), bord(1)
					local m = T.modele("CadreMine")
					for _, x in {-g1, g2} do
						T.bloc(m, Vector3.new(0.95, h + 2, 0.95), cf * CFrame.new(x, h / 2 - 1, 0) * CFrame.Angles(0, 0, if x < 0 then -0.05 else 0.05), P.bois, M.Bois, "Poteau")
						sansOmbre(T.bloc(m, Vector3.new(0.5, 3, 0.5), cf * CFrame.new(x - math.sign(x) * 1.1, h - 1.2, 0)
							* CFrame.Angles(0, 0, math.sign(x) * math.pi / 4), P.boisSombre, M.Bois, "JambeDeForce"))
					end
					T.bloc(m, Vector3.new(g1 + g2 + 1.6, 0.95, 1.1), cf * CFrame.new((g2 - g1) / 2, h, 0), P.boisSombre, M.Bois, "Chapeau")
					n += 1
					if n % 2 == 0 then K.lanterne(m, (cf * CFrame.new(g2 - 1.8, h - 1.7, 0)).Position, n % 4 == 0) end
					if surCadre then surCadre(cf, g1, g2, h) end
				end
			end
		end
	end

	-- Voie ferrée sur le chemin principal. Renvoie les segments {a, b} regroupés par galerie.
	function K.rails(): {{{a: Vector3, b: Vector3}}}
		local voies = {}
		for _, g in T.galeries do
			if g.principal then
				local voie, prec = {}, nil :: Vector3?
				for _, pt in g.pts do
					local sol = T.solEn(pt.p)
					local p = if sol and (pt.p - T.depart.p).Magnitude > 18 and T.libre(sol.Position, 1) then sol.Position + Y * 0.12 else nil
					if p and prec and (p - prec).Magnitude < 7 and (p - prec).Magnitude > 0.5 and math.abs(p.Y - prec.Y) < 2.5 then
						local dir = p - prec
						local lat = unite(Vector3.new(-dir.Z, 0, dir.X), Vector3.xAxis)
						local m = T.modele("Rails")
						for _, s in {-1.4, 1.4} do
							local o = lat * s + Y * 0.3
							sansOmbre(T.bloc(m, Vector3.new(0.24, 0.25, dir.Magnitude + 0.1), CFrame.lookAt((p + prec) / 2 + o, p + o), P.fer, M.Metal, "Rail"))
						end
						for k = 0, 1 do
							local q = prec:Lerp(p, (k + 0.5) / 2)
							sansOmbre(T.bloc(m, Vector3.new(3.8, 0.22, 0.6), CFrame.lookAt(q, q + dir), P.boisSombre, M.Bois, "Traverse"))
						end
						table.insert(voie, {a = prec, b = p})
					end
					prec = p
				end
				if #voie > 0 then table.insert(voies, voie) end
			end
		end
		return voies
	end

	-- wagonnets de décor au bord des salles
	function K.wagonnets(n: number)
		for _, s in T.salles do
			if n <= 0 then break end
			if not s.depart and not s.boss then
				local p, u = T.coinSalle(s, s.r * 0.66)
				local sol = T.solEn(p)
				if sol and T.solLibre(sol.Position, 5, 7) then
					n -= 1
					O.decorModele(B.wagonnet(decor, CFrame.lookAt(sol.Position, sol.Position + u) * CFrame.Angles(0, 0.7, 0) * CFrame.new(0, -0.9, 0), nil, rng))
					T.interdire(sol.Position, 5)
				end
			end
		end
	end

	-- petit camp de mineurs à l'arrivée
	function K.camp(teinte: Color3)
		local p, u = T.coinSalle(T.depart, T.depart.r * 0.62)
		local sol = T.solEn(p)
		if sol then
			local cf = CFrame.lookAt(sol.Position, sol.Position - u)
			for k, d in {Vector3.zero, Vector3.new(2.9, 0, 0.4), Vector3.new(1.3, 2.6, 0.2)} do
				O.decorModele(B.caisse(decor, cf * CFrame.new(d) * CFrame.Angles(0, k * 0.3, 0), if k == 3 then 1.9 else 2.6))
			end
			O.decorModele(B.tonneau(decor, cf * CFrame.new(-3, 0, 0)))
			B.pioche(decor, cf * CFrame.new(-1, 0.2, -2.6) * CFrame.Angles(0, 0.6, 0), P.fer)
			for _, x in {-5, 5.6} do
				T.bloc(decor, Vector3.new(0.35, 5, 0.35), cf * CFrame.new(x, 2, -1), P.bois, M.Bois, "Mat")
				K.lanterne(decor, (cf * CFrame.new(x, 4.9, -1)).Position, true)
			end
			T.interdire(sol.Position, 7)
		end
		T.zone(T.depart.p, 34, teinte, "Camp")
	end

	-- Place contre une paroi de la salle s : CFrame au sol, dos à la paroi (LookVector vers le centre), loin des entrées.
	-- Plusieurs passes de moins en moins exigeantes ; nil seulement si aucune paroi n'a de sol devant elle.
	function K.placer(s, recul: number, marge: number): (CFrame?, number)
		local entrees = T.entrees(s)
		for passe = 1, 4 do
			local meilleur: CFrame?, score, distance = nil, -1, 0
			local a0 = rng:NextNumber(0, math.pi * 2)
			for k = 0, 23 do
				local a = a0 + k * math.pi / 12
				local u = Vector3.new(math.cos(a), 0, math.sin(a))
				-- la paroi avance souvent près du sol : on garde la plus proche des deux hauteurs
				local haut, bas = T.trace(s.p + Y * 5, u * s.r * 1.6), T.trace(s.p + Y * 2.5, u * s.r * 1.6)
				local paroi = math.min(haut and haut.Distance or 0, bas and bas.Distance or 0)
				local d = paroi - recul
				local sol = if d > 4 then T.solEn(s.p + u * d) else nil
				if sol and math.abs(sol.Position.Y - s.p.Y) < 5 then
					local q = sol.Position
					local e = 60
					for _, p in entrees do e = math.min(e, plat(p - q).Magnitude) end
					local ok = if passe == 1 then e > marge + 6 and T.solLibre(q, marge, marge + 3)
						elseif passe == 2 then e > marge + 2 and T.solLibre(q, marge * 0.6, marge)
						elseif passe == 3 then not T.surChemin(q, marge * 0.8)
						else true
					if ok and e > score then
						meilleur, score, distance = CFrame.lookAt(q, q - u), e, d + recul
					end
				end
			end
			if meilleur then return meilleur, distance end
		end
		return nil, 0
	end

	-- Trésor derrière un bouchon. cf : pied de la paroi (LookVector vers la salle). Une niche est creusée derrière si la
	-- roche est assez épaisse ; sinon le coffre attend sous le bouchon. Contient « Bouchon », « Coffre » et « AncreCoffre ».
	function K.tresor(parent, cf: CFrame, profondeur: number, couleurs: {Color3}, matiere: Enum.Material, lueur: Color3)
		local fond = cf * CFrame.new(0, 0, profondeur + 5)
		-- roche pleine derrière la paroi ? (lecture directe du terrain : aucune autre salle ni galerie ne doit être ouverte)
		local region = Region3.new(fond.Position - Vector3.new(12, 5, 12) + Y * 4, fond.Position + Vector3.new(12, 13, 12)):ExpandToGrid(4)
		local _, occupation = workspace.Terrain:ReadVoxels(region, 4)
		local coin0 = region.CFrame.Position - region.Size / 2
		local pleins, total = 0, 0
		for x, plan in ipairs(occupation) do -- ipairs : la table contient aussi un champ Size
			for y, ligne in ipairs(plan) do
				for z, o in ipairs(ligne) do
					local l = cf:PointToObjectSpace(coin0 + Vector3.new(x - 0.5, y - 0.5, z - 0.5) * 4)
					if l.Z > profondeur + 4 and l.Z < profondeur + 15 and math.abs(l.X) < 10 then
						total += 1
						if o > 0.9 then pleins += 1 end
					end
				end
			end
		end
		local epais = total > 0 and pleins / total > 0.96
		if epais then
			workspace.Terrain:FillBlock(cf * CFrame.new(0, 3.5, profondeur + 3), Vector3.new(10, 11, 13), Enum.Material.Air)
			-- roche 2 studs sous le plancher : le terrain, lissé, remonte un peu et recouvrirait le coffre
			workspace.Terrain:FillBlock(cf * CFrame.new(0, -6, profondeur + 4), Vector3.new(16, 8, 16), T.ctx.matPart)
			T.solide(parent, Vector3.new(11, 0.6, 14), cf * CFrame.new(0, -0.2, profondeur + 3), P.boisSombre, M.Planches, "SolNiche").CanQuery = true
		end
		-- sans niche : coffre devant la paroi, éboulement avancé d'autant pour le recouvrir
		local avance = if epais then 0 else -3
		local pied = cf * CFrame.new(0, 0.1, if epais then profondeur + 5 else -1.6)
		local sol = if epais then nil else T.solEn(pied.Position)
		if sol then pied += Y * math.clamp(sol.Position.Y - pied.Y, -1, 3) end
		if epais then -- socle : même là où le terrain lissé remonte, le coffre reste bien visible
			T.solide(parent, Vector3.new(5.2, 1.8, 3.8), pied * CFrame.new(0, 0.8, 0), P.boisSombre, M.Planches, "Socle")
			pied += Y * 1.7
		end
		local coffre = T.modele("Coffre", parent)
		T.solide(coffre, Vector3.new(4, 2, 2.6), pied * CFrame.new(0, 1, 0), P.bois, M.Planches, "Caisse")
		T.bloc(coffre, Vector3.new(4.1, 0.9, 2.7), pied * CFrame.new(0, 2.4, 0), P.boisClair, M.Planches, "Couvercle")
		for _, x in {-1.6, 0, 1.6} do
			T.bloc(coffre, Vector3.new(0.35, 2.95, 2.8), pied * CFrame.new(x, 1.45, 0), P.rouille, M.Metal, "Ferrure")
		end
		local serrure = sansOmbre(T.bloc(coffre, Vector3.new(0.7, 0.8, 0.2), pied * CFrame.new(0, 2, -1.42), lueur, M.Neon, "Serrure"))
		T.lumiere(serrure, lueur, 1.4, 18)
		for k = 1, 7 do
			K.cristaux(parent, pied * CFrame.new(rng:NextNumber(2.6, 4.2) * (if k % 2 == 0 then 1 else -1), 0, rng:NextNumber(-1, 2)), rng:NextNumber(1, 2.4), lueur)
		end
		K.ancre(parent, "AncreCoffre", pied * CFrame.new(0, 2.4, -1.2))
		-- bouchon : rochers solides empilés devant l'ouverture, plus un mur invisible (rien ne passe entre les blocs)
		local bouchon = T.modele("Bouchon", parent)
		for k = 1, 26 do
			local x, y = rng:NextNumber(-6, 6), rng:NextNumber(0, 9)
			y *= 1 - (math.abs(x) / 9) ^ 2
			local t = rng:NextNumber(2, 3.6)
			T.solide(bouchon, Vector3.new(t, t * 0.85, t), cf * CFrame.new(x, y, avance + rng:NextNumber(-0.8, 0.8) - (9 - y) * 0.12)
				* CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 3), rng:NextNumber(-0.5, 0.5)), couleurs[k % #couleurs + 1], matiere, "Rocher")
		end
		for k = 1, 4 do
			sansOmbre(T.bloc(bouchon, Vector3.new(0.25, rng:NextNumber(2, 3.5), 0.25), cf * CFrame.new(-3.6 + k * 1.5, rng:NextNumber(2, 5), avance - 2.6)
				* CFrame.Angles(0, 0, rng:NextNumber(-0.7, 0.7)), lueur, M.Neon, "Fissure"))
		end
		sansOmbre(T.solide(bouchon, Vector3.new(13, 12, 1.5), cf * CFrame.new(0, 5, avance), P.roche, M.Lisse, "Mur"), 1)
		T.interdire(cf.Position, 9)
	end

	-- Salles utilisables par une mécanique, de la plus grande à la plus petite. D'abord celles du chemin principal :
	-- c'est le seul que le générateur garantit praticable (les salles annexes peuvent être derrière une pente raide).
	function K.candidates(): {any}
		local principales, annexes = {}, {}
		for _, s in T.salles do
			if not s.depart and not s.boss and s.r >= 14 then
				local principale = false
				for _, g in T.galeries do
					for _, pt in if g.principal then g.pts else {} do
						if plat(pt.p - s.p).Magnitude < s.r * 0.9 and math.abs(pt.p.Y - s.p.Y) < 12 then principale = true end
					end
				end
				table.insert(if principale then principales else annexes, s)
			end
		end
		local function tri(a, b) return a.r > b.r end
		table.sort(principales, tri)
		if #principales >= 2 then return principales end
		table.sort(annexes, tri)
		return table.move(annexes, 1, #annexes, #principales + 1, principales)
	end

	return K
end

return Kit
