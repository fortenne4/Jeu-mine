--!strict
-- Capacité du sac de minerais (ReplicatedStorage › Partage › SacMineur). Refonte de l'économie, phase 2.
-- Le sac ne contient qu'un nombre limité de minerais : une fois plein, le minage ne rapporte plus rien tant qu'on
-- n'a pas vendu chez Gaspard (ou forgé). On agrandit le sac chez Gaspard (invite « Agrandir le sac »).
-- Les récompenses (coffres, boss, tests Studio) peuvent dépasser la capacité ; seul le minage est bloqué.
-- Le serveur (Donnees.lua) fait foi ; attributs joueur publiés : « SacTotal », « SacCapacite », « SacNiveau ».

local SacMineur = {}

-- places = capacité totale (tous minerais confondus) ; prix = pièces pour passer à ce niveau depuis le précédent
SacMineur.NIVEAUX = {
	{places = 50, prix = 0},
	{places = 70, prix = 150},
	{places = 100, prix = 1200},
	{places = 140, prix = 8000},
	{places = 190, prix = 30000},
	{places = 260, prix = 120000},
	{places = 350, prix = 400000},
}

function SacMineur.niveau(n: any): {places: number, prix: number}
	local i = math.clamp(math.floor(tonumber(n) or 1), 1, #SacMineur.NIVEAUX)
	return SacMineur.NIVEAUX[i]
end

function SacMineur.capacite(n: any): number
	return SacMineur.niveau(n).places
end

-- Niveau suivant (nil si le sac est déjà au maximum)
function SacMineur.suivant(n: any): {places: number, prix: number}?
	local i = math.floor(tonumber(n) or 1) + 1
	return SacMineur.NIVEAUX[i]
end

-- Nombre total de minerais d'un sac {[id]: quantité}
function SacMineur.total(minerais: {[string]: number}): number
	local t = 0
	for _, q in minerais do
		t += q
	end
	return t
end

return SacMineur
