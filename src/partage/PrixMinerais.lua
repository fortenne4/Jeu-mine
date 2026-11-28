--!strict
-- Prix de vente des minerais chez Gaspard (ReplicatedStorage › Partage › PrixMinerais).
-- Source unique : Marchand.server.lua (fait foi), Minerais.server.lua (ancien gain direct) et l'affichage client.
-- Refonte de l'économie (coffre : « Refonte economie », simulateur outils/SimulationEconomie.ps1) :
-- écart Charbon → Néantite ramené de ×250 à ×65. Les minerais profonds valent surtout comme matériaux
-- (pioches de Liesel, forge de Brom), plus comme argent facile.

local PrixMinerais = {}

PrixMinerais.PRIX = {
	Charbon = 1,
	Bronze = 3,
	Fer = 6,
	Gold = 15,
	-- Minerais de la mine privée
	Soufre = 2,
	Quartz = 3,
	Argent = 7,
	Obsidienne = 10,
	Givrite = 12,
	Emeraude = 18,
	Rubis = 20,
	Lunarite = 28,
	Magmaite = 32,
	Diamant = 45,
	Orichalque = 55,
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
