--!strict
-- Géométrie de la mine privée (ReplicatedStorage › Partage › GeometrieMine) : grille du massif et forme du trou
-- creusé par un coup de pioche. Source unique pour le serveur (MinePrivee.creuser retire les cases) et le client
-- (FrappeLocale : le bloc visé disparaît tout de suite, sans attendre le serveur, puis le serveur confirme).
-- Repère local de la mine (attribut « Base » du modèle) : sol de la galerie à Y = 0, le joueur regarde vers -Z.
-- Grille : Colonne i (X, 1 = gauche), Ligne j (Y, 1 = bas), Couche k (profondeur, 1 = avant du massif).

local CouchesMine = require(script.Parent:WaitForChild("CouchesMine"))

local G = {}

G.TAILLE_BLOC = 2
local T = G.TAILLE_BLOC
G.LARGEUR_MASSIF = 160 -- intérieur du massif (X)
G.HAUTEUR_GALERIE = 12
G.Z_ARRIERE = 8 -- paroi derrière le point d'apparition
G.MARGE = 3 * T -- roche minable entre la galerie et la roche-mère
G.LONGUEUR_MASSIF = 1672
G.Y_BAS = -1014 -- roche-mère au fond du massif (507 m sous la galerie ; 338 m avant le 08/12)
G.Y_HAUT = G.HAUTEUR_GALERIE + 2 + G.MARGE -- 20
G.Z_AVANT = G.Z_ARRIERE + 2 + G.MARGE -- 16
G.Z_FOND = G.Z_AVANT - G.LONGUEUR_MASSIF
G.NX = G.LARGEUR_MASSIF // T
G.NY = (G.Y_HAUT - G.Y_BAS) // T
G.NZ = (G.Z_AVANT - G.Z_FOND) // T
G.MAX_PAR_COUP = 40

local LARGEUR_MASSIF, Y_BAS, Z_AVANT = G.LARGEUR_MASSIF, G.Y_BAS, G.Z_AVANT
local NX, NY, NZ = G.NX, G.NY, G.NZ

function G.centreCase(i: number, j: number, k: number): Vector3
	return Vector3.new(-LARGEUR_MASSIF / 2 + T * (i - 0.5), Y_BAS + T * (j - 0.5), Z_AVANT - T * (k - 0.5))
end
local centreCase = G.centreCase

function G.dansGrille(i: number, j: number, k: number): boolean
	return i >= 1 and i <= NX and j >= 1 and j <= NY and k >= 1 and k <= NZ
end
local dansGrille = G.dansGrille

-- Profondeur (m) d'une case, avec une petite ondulation : les limites entre couches ne sont pas des plans parfaits
function G.profondeurCase(i: number, j: number, k: number): number
	return -centreCase(i, j, k).Y / T + math.noise(i * 0.09, k * 0.09, 3.7) * 3
end

function G.coucheCase(i: number, j: number, k: number): number
	return CouchesMine.index(G.profondeurCase(i, j, k))
end
local coucheCase = G.coucheCase

-- Case de la grille qui contient un point local
function G.cellule(x: number, y: number, z: number): (number, number, number)
	return math.floor((x + LARGEUR_MASSIF / 2) / T) + 1, math.floor((y - Y_BAS) / T) + 1, math.floor((Z_AVANT - z) / T) + 1
end
local cellule = G.cellule

export type Boite = {CFrame | Vector3} -- {centre local (CFrame sans rotation), taille}

-- Trou d'un coup de pioche, en boîtes du repère local, dans l'ordre où le serveur les essaie (la première qui
-- retire au moins un bloc visible gagne). Trous alignés sur la grille, assez grands pour passer :
--   * sol visé : 2 × 2 vers le bas, 1 bloc de profondeur (2 dès le palier 4), plus avec la surpuissance ;
--   * plafond visé : 2 × 2 vers le haut ;
--   * mur visé : 2 de large × 3 de haut (à hauteur des pieds si la case visée y est), 1 à 3 tranches ;
--   * rien de visé : aucune boîte (coup dans le vide).
-- l : position locale de la racine ; regard : direction locale horizontale du joueur ; palier : FORCE du joueur (08/12) ;
-- origine / vise / normale : rayon tête → point touché dans le massif (repère local), ou nil.
function G.boites(l: Vector3, regard: Vector3, palier: number, origine: Vector3?, vise: Vector3?, normale: Vector3?): {Boite}
	local boites: {Boite} = {}
	-- case voisine du côté où se trouve le point
	local function voisine(c: number, coord: number): number
		local f = coord / T - math.floor(coord / T)
		return if f >= 0.5 then c + 1 else c - 1
	end
	local ip, jp, kp = cellule(l.X, l.Y - 2.5, l.Z) -- jp : première rangée d'air au niveau des pieds
	local iv = voisine(ip, l.X + LARGEUR_MASSIF / 2)
	local kv = voisine(kp, Z_AVANT - l.Z)
	-- boîte qui couvre exactement les cases (i0..i1, j0..j1, k0..k1)
	local function fenetre(i0: number, i1: number, j0: number, j1: number, k0: number, k1: number)
		local c0 = centreCase(math.min(i0, i1), math.min(j0, j1), math.min(k0, k1))
		local c1 = centreCase(math.max(i0, i1), math.max(j0, j1), math.max(k0, k1))
		local taille = Vector3.new((math.abs(i1 - i0) + 1) * T, (math.abs(j1 - j0) + 1) * T, (math.abs(k1 - k0) + 1) * T) - Vector3.one * 0.2
		table.insert(boites, {CFrame.new((c0 + c1) / 2), taille})
	end
	-- deux cases côte à côte : celle visée (ou celle du joueur) et sa voisine vers le joueur
	local function paire(c: number, cj: number, cv: number, coordJoueur: number, centre: number): (number, number)
		if c == cj or c == cv then return cj, cv end
		return c, if coordJoueur > centre then c + 1 else c - 1
	end
	local profondeurBase = if palier >= CouchesMine.forceRequise(4) then 2 else 1
	-- avance sur la couche d'une case (≥ 1 : la Force domine cette couche, voir CouchesMine.ecartForce)
	local function ecart(i: number, j: number, k: number): number
		if not dansGrille(i, j, k) then return 0 end
		return -CouchesMine.ecartForce(CouchesMine.LISTE[coucheCase(i, j, k)].palier, palier)
	end
	-- axe principal du regard (le trou devant est droit, jamais en biais)
	local function axe(d: Vector3): (string, number)
		if math.abs(d.X) > math.abs(d.Z) then return "X", if d.X > 0 then 1 else -1 end
		return "Z", if d.Z > 0 then -1 else 1 -- k grandit vers -Z
	end
	local function devant(nom: string, sens: number, tranche: number, j0: number, ci: number?, ck: number?)
		if nom == "Z" then
			local a0, a1 = paire(ci or ip, ip, iv, l.X, if ci then centreCase(ci, 1, 1).X else l.X)
			local n = CouchesMine.tranchesCoup(ecart(a0, j0, tranche))
			fenetre(a0, a1, j0, j0 + 2, tranche, tranche + sens * (n - 1))
		else
			local a0, a1 = paire(ck or kp, kp, kv, -l.Z, if ck then -centreCase(1, 1, ck).Z else -l.Z)
			local n = CouchesMine.tranchesCoup(ecart(tranche, j0, a0))
			fenetre(tranche, tranche + sens * (n - 1), j0, j0 + 2, a0, a1)
		end
	end
	local function dessous(haut: number, ci: number?, ck: number?)
		local i0, i1 = paire(ci or ip, ip, iv, l.X, if ci then centreCase(ci, 1, 1).X else l.X)
		local k0, k1 = paire(ck or kp, kp, kv, -l.Z, if ck then -centreCase(1, 1, ck).Z else -l.Z)
		local profondeur = math.max(profondeurBase, CouchesMine.profondeurCoup(ecart(i0, haut, k0)))
		fenetre(i0, i1, math.max(1, haut - profondeur + 1), haut, k0, k1)
	end
	-- vers le haut (on vise le plafond) : 2 × 2 blocs au-dessus, à partir de la case visée
	local function dessus(bas: number, ci: number, ck: number)
		local i0, i1 = paire(ci, ip, iv, l.X, centreCase(ci, 1, 1).X)
		local k0, k1 = paire(ck, kp, kv, -l.Z, -centreCase(1, 1, ck).Z)
		fenetre(i0, i1, bas, math.min(NY, bas + profondeurBase - 1), k0, k1)
	end
	-- Le coup creuse EXACTEMENT là où vise le curseur (sol à ses pieds, plafond, mur à n'importe quelle hauteur)
	local viseeValide = false
	if vise and origine then
		local dir = vise - origine
		if dir.Magnitude > 0.1 then
			dir = dir.Unit
			local n = normale or -dir
			local p = vise - n * 0.3 -- juste à l'intérieur du bloc touché (à travers la face touchée)
			local hi, hj, hk = cellule(p.X, p.Y, p.Z)
			if dansGrille(hi, hj, hk) then
				viseeValide = true
				-- 10/12 : case touchée sous les pieds (dans la colonne 2 × 2 du joueur) = toujours le sol, quelle que soit la
				-- face touchée (avant : le bord d'une marche comptait comme un mur → trou « devant » de 2 × 3). On creuse le
				-- carré 2 × 2 juste sous ses pieds ; s'il est déjà vide (chute dans son trou), le carré sous la case touchée.
				local sousPieds = hj < jp and (hi == ip or hi == iv) and (hk == kp or hk == kv)
				if sousPieds then
					dessous(jp - 1)
					if hj < jp - 1 then dessous(hj) end
				elseif n.Y > 0.7 or (hj < jp and dir.Y < -0.6) or (normale == nil and dir.Y < -0.7) then
					dessous(hj, hi, hk) -- sol visé : on creuse sous la case visée (à ses pieds)
				elseif n.Y < -0.7 or (normale == nil and dir.Y > 0.7) then
					dessus(hj, hi, hk) -- plafond visé : on creuse vers le haut
				else
					-- mur : trou de 3 de haut qui contient la case visée (à hauteur du joueur si elle y est)
					local nom, sens = axe(-n * Vector3.new(1, 0, 1))
					local j0 = if hj >= jp and hj <= jp + 2 then jp elseif hj > jp + 2 then hj - 1 else hj
					devant(nom, sens, if nom == "X" then hi else hk, j0, hi, hk)
				end
			end
		end
	end
	-- Pas de roche sous le curseur (rien à portée) : aucune boîte, le coup part dans le vide (08/12 : plus de repli
	-- « devant soi puis sous les pieds », qui cassait un autre bloc que celui visé, surtout en creusant vers le bas).
	return boites
end

return G
