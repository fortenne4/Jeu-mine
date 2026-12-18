--!strict
-- Force du mineur (💪, au-dessus des pièces dans le HUD) · partagé client/serveur.
-- Chaque coup de pioche (même dans le vide) donne +1 × le multiplicateur de la pioche équipée (PiocheBraise.server,
-- après le contrôle de cadence : un autoclicker ne va pas plus vite que la pioche). La Force est sauvegardée
-- (Donnees.lua, champ « force ») et gardée à la renaissance.
-- Effet : chaque coup frappe plus fort, en continu (minerai : dégâts ×, roche : le coup compte pour plus d'un coup).
-- Indépendant de la forge : les améliorations de Brom (MultPioche) s'appliquent en plus, sans changement.

local Force = {}

-- Force gagnée par coup selon la pioche (ids de Partage › Pioches)
Force.MULTIPLICATEURS = {
	-- 10/12 : tout décalé d'un cran (Silex ×2, Cuivre ×3, Fer ×4…) pour que chaque achat se sente
	Bois = 1, Pierre = 2, Cuivre = 3, Fer = 4, Quartz = 7, Givre = 10, Volcan = 15,
	Celeste = 22, Demon = 30, Neant = 60, Legende = 80, -- 14/12 : Quartz à Légende montées (avant 6, 8, 12, 18, 25, 40, 60)
	Dragon = 160, -- 18/12 : exclusive de la voie dorée du Passe du Mineur (2 × la Légende)
} :: {[string]: number}

-- Paliers (effet doré dans le HUD quand on en franchit un)
Force.PALIERS = {100, 1000, 10000, 100000, 1000000, 10000000}

local MULT_MAX = 4 -- dégâts × 4 au plus (atteint vers 10 millions de Force)

-- 08/12 : chaque coup rapporte BASE × le multiplicateur (Grès en ≈ 3 min, Roche grise en ≈ 10 min de jeu)
Force.BASE = 2

function Force.gain(piocheId: any): number
	return Force.BASE * (Force.MULTIPLICATEURS[piocheId] or 1)
end

-- Multiplicateur de la pioche seul (×1, ×2, ×3… : HUD et boutique)
function Force.multPioche(piocheId: any): number
	return Force.MULTIPLICATEURS[piocheId] or 1
end

-- Multiplicateur de minage : 0 → ×1 · 100 → ×1,5 · 1 000 → ×2 · 10 000 → ×2,5 · 100 000 → ×3 · 1 M → ×3,5 · 10 M → ×4
function Force.multiplicateur(force: any): number
	local f = math.max(0, tonumber(force) or 0)
	local m = 1 + 0.5 * math.log10(1 + f / 10)
	return math.min(MULT_MAX, math.floor(m * 20) / 20) -- arrondi au 0,05 : client et serveur tombent pareil
end

-- Coups « en plus » sur la roche (un coup compte pour 1 + ça)
function Force.bonusRoche(force: any): number
	return Force.multiplicateur(force) - 1
end

-- Palier atteint (0 à #PALIERS)
function Force.palier(force: any): number
	local f = tonumber(force) or 0
	local n = 0
	for i, seuil in Force.PALIERS do
		if f >= seuil then n = i end
	end
	return n
end

return Force
