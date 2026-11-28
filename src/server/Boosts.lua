--!strict
-- Boosts temporaires · MODULE SERVEUR (refonte de l'économie, phase 3a)
-- Un boost = un genre et une heure de fin (profil.boosts[genre] = os.time() de fin, sauvegardé : le temps restant
-- continue de s'écouler hors ligne). Ajouter un boost déjà actif prolonge sa durée.
-- Genres : « vente » (×2 sur les ventes chez Gaspard, Marchand.server.lua).
-- Sources : récompense quotidienne (Quotidien.server.lua) ; plus tard produits Robux.
-- Attributs joueur publiés (chaque seconde) : « BoostVente » = multiplicateur actif (absent sinon),
-- « BoostVenteFin » = heure de fin (os.time), lus par Retention.client.lua pour le compte à rebours.

local Players = game:GetService("Players")

local Donnees = require(script.Parent:WaitForChild("Donnees"))

local Boosts = {}

Boosts.MULT = {vente = 2} :: {[string]: number}
local ATTRIBUT = {vente = "BoostVente"} :: {[string]: string}

function Boosts.ajouter(joueur: Player, genre: string, secondes: number): boolean
	local p = Donnees.profil(joueur)
	if not p or not Boosts.MULT[genre] or secondes <= 0 then
		return false
	end
	local maintenant = os.time()
	p.boosts[genre] = math.max(p.boosts[genre] or 0, maintenant) + math.floor(secondes)
	Boosts.publier(joueur)
	return true
end

-- Multiplicateur actif d'un genre (1 sans boost)
function Boosts.mult(joueur: Player, genre: string): number
	local p = Donnees.profil(joueur)
	local fin = p and p.boosts[genre]
	return if fin and fin > os.time() then (Boosts.MULT[genre] or 1) else 1
end

function Boosts.publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	local maintenant = os.time()
	for genre, nom in ATTRIBUT do
		local fin = p.boosts[genre]
		if fin and fin > maintenant then
			if joueur:GetAttribute(nom) ~= Boosts.MULT[genre] then joueur:SetAttribute(nom, Boosts.MULT[genre]) end
			if joueur:GetAttribute(nom .. "Fin") ~= fin then joueur:SetAttribute(nom .. "Fin", fin) end
		else
			if fin then p.boosts[genre] = nil end
			if joueur:GetAttribute(nom) ~= nil then
				joueur:SetAttribute(nom, nil)
				joueur:SetAttribute(nom .. "Fin", nil)
			end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(1)
		for _, j in Players:GetPlayers() do
			Boosts.publier(j)
		end
	end
end)

return Boosts
