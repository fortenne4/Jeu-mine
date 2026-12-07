--!strict
-- Prix de vente des minerais chez Gaspard (ReplicatedStorage › Partage › PrixMinerais).
-- Source unique : Marchand.server.lua (fait foi), Minerais.server.lua (ancien gain direct) et l'affichage client.
-- Refonte de l'économie (coffre : « Refonte economie », simulateur outils/SimulationEconomie.ps1) :
-- les prix suivent des paliers de rareté (voir RARETE) ; les pioches de Liesel ne demandent plus que des pièces,
-- leurs prix sont recalculés avec le simulateur pour garder le même rythme (début rapide, fin de plus en plus longue).

local PrixMinerais = {}

-- Paliers de rareté (28/11) : plus un minerai est rare, plus il vaut cher. Fourchettes de prix :
-- 07/12 : Commun 6-12 · Peu commun 20-40 · Rare 60-100 · Épique 130-170 · Légendaire 230-290 · Mythique 500-700 · Divin 1000.
PrixMinerais.RARETE = {
	-- 02/12 : mêmes paliers que la forge (MineraisModeles / MineraisPropositions) ; prix inchangés
	Charbon = "Commun", Soufre = "Commun", Quartz = "Commun",
	Bronze = "Peu commun", Argent = "Peu commun", Fer = "Peu commun",
	Obsidienne = "Rare", Givrite = "Rare", Gold = "Rare",
	Emeraude = "Épique", Rubis = "Épique", Saphir = "Épique",
	Mithril = "Légendaire", Lunarite = "Légendaire", Magmaite = "Légendaire",
	Diamant = "Mythique", Orichalque = "Mythique",
	Neantite = "Divin",
} :: {[string]: string}

PrixMinerais.PRIX = {
	-- 07/12 : prix relevés, strictement croissants d'une rareté à l'autre, Rare au moins 60 (revenus du minage
	-- environ ×2 à ×2,5 au-delà des Peu communs : les dernières pioches de Liesel deviennent atteignables)
	-- Commun
	Charbon = 6,
	Soufre = 8,
	Quartz = 12,
	-- Peu commun
	Bronze = 20,
	Fer = 30,
	Argent = 40,
	-- Rare
	Obsidienne = 60,
	Givrite = 80,
	Gold = 100,
	-- Épique
	Emeraude = 130,
	Rubis = 150,
	Saphir = 170, -- grottes de −1 200 m seulement
	-- Légendaire
	Mithril = 230, -- grottes de −1 200 m seulement
	Lunarite = 260,
	Magmaite = 290,
	-- Mythique
	Diamant = 500,
	Orichalque = 700,
	-- Divin
	Neantite = 1000,
} :: {[string]: number}

-- Paliers de rareté dans l'ordre, et leur couleur (message de ramassage, annonces : Ramassage.client)
PrixMinerais.ORDRE_RARETE = {"Commun", "Peu commun", "Rare", "Épique", "Légendaire", "Mythique", "Divin"}
PrixMinerais.COULEURS_RARETE = {
	Commun = Color3.fromRGB(196, 198, 206),
	["Peu commun"] = Color3.fromRGB(120, 220, 110),
	Rare = Color3.fromRGB(90, 160, 255),
	["Épique"] = Color3.fromRGB(190, 110, 255),
	["Légendaire"] = Color3.fromRGB(255, 184, 48),
	Mythique = Color3.fromRGB(255, 80, 100),
	Divin = Color3.fromRGB(255, 240, 150),
} :: {[string]: Color3}

-- Rareté d'un minerai : nom, rang (1 = Commun … 7 = Divin), couleur
function PrixMinerais.rarete(id: any): (string, number, Color3)
	local nom = (type(id) == "string" and PrixMinerais.RARETE[id]) or "Commun"
	local rang = table.find(PrixMinerais.ORDRE_RARETE, nom) or 1
	return nom, rang, PrixMinerais.COULEURS_RARETE[nom] or Color3.new(1, 1, 1)
end

-- Prix unitaire d'un minerai (nil si inconnu)
function PrixMinerais.get(id: any): number?
	if type(id) ~= "string" then
		return nil
	end
	return PrixMinerais.PRIX[id]
end

return PrixMinerais
