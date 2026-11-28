--!strict
-- Prix de vente des minerais chez Gaspard (ReplicatedStorage › Partage › PrixMinerais).
-- Source unique : Marchand.server.lua (fait foi), Minerais.server.lua (ancien gain direct) et l'affichage client.
-- Refonte de l'économie (coffre : « Refonte economie », simulateur outils/SimulationEconomie.ps1) :
-- écart Charbon → Néantite ramené de ×250 à ×22 ; rééquilibrage du début (28/11) : les minerais des premières couches
-- rapportent 2,5 à 3 fois plus pour que les premières améliorations arrivent toutes les 2 à 4 minutes. Les minerais profonds valent surtout comme matériaux
-- (pioches de Liesel, forge de Brom), plus comme argent facile.

local PrixMinerais = {}

PrixMinerais.PRIX = {
	Charbon = 3,
	Bronze = 5,
	Fer = 9,
	Gold = 18,
	-- Minerais de la mine privée
	Soufre = 5,
	Quartz = 8,
	Argent = 14,
	Obsidienne = 18,
	Givrite = 20,
	Emeraude = 26,
	Rubis = 28,
	Lunarite = 34,
	Magmaite = 38,
	Diamant = 48,
	Orichalque = 56,
	Neantite = 65,
} :: {[string]: number}

-- Prix unitaire d'un minerai (nil si inconnu)
function PrixMinerais.get(id: any): number?
	if type(id) ~= "string" then
		return nil
	end
	return PrixMinerais.PRIX[id]
end

return PrixMinerais
