--!strict
-- Prix de vente des minerais chez Gaspard (ReplicatedStorage › Partage › PrixMinerais).
-- Source unique : Marchand.server.lua (fait foi), Minerais.server.lua (ancien gain direct) et l'affichage client.
-- Refonte de l'économie (coffre : « Refonte economie », simulateur outils/SimulationEconomie.ps1) :
-- les prix suivent des paliers de rareté (voir RARETE) ; les pioches de Liesel ne demandent plus que des pièces,
-- leurs prix sont recalculés avec le simulateur pour garder le même rythme (début rapide, fin de plus en plus longue).

local PrixMinerais = {}

-- Paliers de rareté (28/11) : plus un minerai est rare, plus il vaut cher. Fourchettes de prix :
-- Commun 4-5 · Peu commun 10-12 · Rare 25-35 · Épique 50-80 · Légendaire 100-120 · Mythique 180-220 · Divin 320.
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
	Saphir = 80, -- grottes de −1 200 m seulement
	Mithril = 100, -- grottes de −1 200 m seulement
	Lunarite = 110,
	Magmaite = 120,
	Diamant = 180,
	Orichalque = 220,
	Neantite = 320,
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
