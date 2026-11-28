--!strict
-- Prix de vente des minerais chez Gaspard (ReplicatedStorage › Partage › PrixMinerais).
-- Source unique : Marchand.server.lua (fait foi), Minerais.server.lua (ancien gain direct) et l'affichage client.
-- Refonte de l'économie (coffre : « Refonte economie », simulateur outils/SimulationEconomie.ps1) :
-- les prix suivent des paliers de rareté (voir RARETE) ; les pioches de Liesel ne demandent plus que des pièces,
-- leurs prix sont recalculés avec le simulateur pour garder le même rythme (début rapide, fin de plus en plus longue).

local PrixMinerais = {}

-- Paliers de rareté (28/11) : plus un minerai est rare, plus il vaut cher. Fourchettes de prix :
-- Commun 4-5 · Peu commun 10-12 · Rare 25-35 · Épique 50-65 · Légendaire 100-120 · Mythique 180-220 · Divin 320.
PrixMinerais.RARETE = {
	Charbon = "Commun", Soufre = "Commun",
	Bronze = "Peu commun", Quartz = "Peu commun",
	Fer = "Rare", Argent = "Rare", Obsidienne = "Rare",
	Givrite = "Épique", Emeraude = "Épique", Rubis = "Épique",
	Gold = "Légendaire", Lunarite = "Légendaire", Magmaite = "Légendaire",
	Diamant = "Mythique", Orichalque = "Mythique",
	Neantite = "Divin",
} :: {[string]: string}

PrixMinerais.PRIX = {
	-- Mine publique
	Charbon = 4,
	Bronze = 10,
	Fer = 25,
	Gold = 100,
	-- Minerais de la mine privée
	Soufre = 5,
	Quartz = 12,
	Argent = 28,
	Obsidienne = 35,
	Givrite = 50,
	Emeraude = 60,
	Rubis = 65,
	Lunarite = 110,
	Magmaite = 120,
	Diamant = 180,
	Orichalque = 220,
	Neantite = 320,
} :: {[string]: number}

-- Prix unitaire d'un minerai (nil si inconnu)
function PrixMinerais.get(id: any): number?
	if type(id) ~= "string" then
		return nil
	end
	return PrixMinerais.PRIX[id]
end

return PrixMinerais
