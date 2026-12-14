--!strict
-- Coques lumineuses des auras de pioches (ReplicatedStorage › Partage › CoquesPioches).
-- AuraPioche (serveur) construit les coques, AuraPioche.client les fait onduler chez chaque joueur : les deux
-- utilisent ces mêmes formules, pour que l'aura en mouvement garde la forme de départ.

export type Couche = {pousse: number, base: number, ampleur: number, seuil: number}

local CoquesPioches = {}

CoquesPioches.TAG = "AuraPioche" -- posé sur la pièce « Aura » de l'outil

-- liseré, halo, langues : épaisseur, base, ampleur du bruit, seuil (en dessous : pas de coque à cet endroit)
CoquesPioches.COUCHES = {
	{pousse = 0.025, base = 0.6, ampleur = 0.9, seuil = 0},
	{pousse = 0.07, base = 0.4, ampleur = 1.1, seuil = 0.22},
	{pousse = 0.12, base = 0.45, ampleur = 1.3, seuil = 0.5},
} :: {Couche}

-- Bruit doux entre 0 et 1 (deux octaves) : des pièces voisines gonflent ensemble
function CoquesPioches.bruit(pos: Vector3, couche: number, t: number, graine: Vector3): number
	local q = pos * 0.85 + graine + Vector3.new(couche * 37, -t, t * 0.3)
	local n = math.noise(q.X, q.Y, q.Z) + 0.5 * math.noise(q.X * 2.3 + 11, q.Y * 2.3, q.Z * 2.3 - 7)
	return math.clamp(0.5 + n * 1.1, 0, 1)
end

-- Taille d'une coque autour d'une pièce pour une valeur de bruit n, et de combien elle monte (langues de feu)
function CoquesPioches.taille(piece: Vector3, couche: number, n: number, flammes: boolean): (Vector3, number)
	local c = CoquesPioches.COUCHES[couche]
	local pousse = c.pousse * (c.base + c.ampleur * n) * (0.85 + math.random() * 0.3)
	local taille = piece + Vector3.one * (2 * pousse)
	local monte = if flammes and c.seuil >= 0.5 then pousse * 0.8 * n else 0
	return taille + Vector3.new(0, monte, 0), monte
end

return CoquesPioches
