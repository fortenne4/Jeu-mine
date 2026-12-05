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
local Offres = require(game:GetService("ReplicatedStorage"):WaitForChild("Partage"):WaitForChild("OffresRobux"))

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

-- Multiplicateur actif d'un genre (1 sans boost) ; la vente compte aussi la bénédiction du serveur, bonus additionnés
-- (OffresRobux.multVente : ×2 perso et ×2 serveur → ×3)
function Boosts.mult(joueur: Player, genre: string): number
	local p = Donnees.profil(joueur)
	local fin = p and p.boosts[genre]
	local m = if fin and fin > os.time() then (Boosts.MULT[genre] or 1) else 1
	return if genre == "vente" then Offres.multVente(m, Boosts.multServeur()) else m
end

-- ===== Bénédiction du serveur (05/12, offres collectives : Collectif.lua) =====
-- Ventes multipliées pour TOUS les joueurs du serveur jusqu'à une heure de fin. Non sauvegardée (elle vit avec le
-- serveur). Attributs de workspace, lus par les clients : « BenedictionMult », « BenedictionFin » (os.time),
-- « BenedictionPar » (nom affiché du dernier acheteur). Une nouvelle bénédiction prolonge la durée et garde le plus
-- fort multiplicateur.
function Boosts.multServeur(): number
	return Offres.multServeur()
end

function Boosts.benir(mult: number, secondes: number, par: string)
	local maintenant = os.time()
	local fin = workspace:GetAttribute("BenedictionFin")
	local actif = type(fin) == "number" and fin > maintenant
	local m = if actif then math.max(Boosts.multServeur(), mult) else mult
	workspace:SetAttribute("BenedictionMult", m)
	workspace:SetAttribute("BenedictionFin", (if actif then fin :: number else maintenant) + math.floor(secondes))
	workspace:SetAttribute("BenedictionPar", par)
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
		local fin = workspace:GetAttribute("BenedictionFin")
		if type(fin) == "number" and fin <= os.time() then
			workspace:SetAttribute("BenedictionMult", nil)
			workspace:SetAttribute("BenedictionFin", nil)
			workspace:SetAttribute("BenedictionPar", nil)
		end
	end
end)

return Boosts
