--!strict
-- Carnet saisonnier · SCRIPT SERVEUR (refonte de l'économie, phase 3b ; logique : Carnet.lua, client : Carnet.client.lua)
-- Donne l'XP du carnet à chaque action de jeu et répond à l'écran du carnet.
-- Sources d'XP (barème : Partage › CarnetSaison.XP) :
--   ServerStorage.MineraiCasse (PiocheBraise)    → minerai cassé, selon son prix
--   ServerStorage.MobVaincu (MobsGrotte)         → mob ou boss vaincu
--   ServerStorage.QueteEvenement (Quetes, Forge, Boutique, Grottes) → quête rendue, objet forgé, pioche achetée, expédition finie
--   Quotidien.server.lua et PecheGrotte.server.lua appellent Carnet.gagner directement (cadeau du jour, poisson).
-- Remote : « CarnetAction » (RemoteFunction) : {action = "ouvrir"} → état ; {action = "reclamer"} → {ok, message, etat}.
-- Tests (Studio seulement) : game.ServerStorage.CarnetAPI:Invoke("xp", game.Players.TonNom, 500)
--   autres commandes : "premium" (voie dorée), "reset" (XP et récupérations à zéro).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local CarnetSaison = require(Partage:WaitForChild("CarnetSaison"))
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Carnet = require(script.Parent:WaitForChild("Carnet"))

local XP = CarnetSaison.XP

local function estJoueur(j: any): boolean
	return typeof(j) == "Instance" and j:IsA("Player")
end

-- ===== Sources d'XP =====
task.spawn(function()
	local casse = ServerStorage:WaitForChild("MineraiCasse", 60)
	if casse and casse:IsA("BindableEvent") then
		casse.Event:Connect(function(joueur, bloc)
			if estJoueur(joueur) and typeof(bloc) == "Instance" then
				local id = bloc:GetAttribute("Type")
				Carnet.gagner(joueur, CarnetSaison.xpMinerai(if type(id) == "string" then PrixMinerais.get(id) else nil))
			end
		end)
	else
		warn("[Carnet] MineraiCasse introuvable : le minage ne donnera pas d'XP de carnet.")
	end
end)

task.spawn(function()
	local vaincu = ServerStorage:WaitForChild("MobVaincu")
	if vaincu:IsA("BindableEvent") then
		vaincu.Event:Connect(function(joueur, _, boss)
			if estJoueur(joueur) then
				Carnet.gagner(joueur, if boss then XP.boss else XP.mob)
			end
		end)
	end
end)

task.spawn(function()
	local quete = ServerStorage:WaitForChild("QueteEvenement", 60)
	if not (quete and quete:IsA("BindableEvent")) then
		warn("[Carnet] QueteEvenement introuvable : quêtes, forge et expéditions ne donneront pas d'XP de carnet.")
		return
	end
	quete.Event:Connect(function(genre: string, joueur: Player, cible: any)
		if not estJoueur(joueur) then return end
		if genre == "quete" then
			Carnet.gagner(joueur, if cible == "contrat" then XP.contrat else XP.histoire)
		elseif genre == "forger" then
			Carnet.gagner(joueur, XP.forger)
		elseif genre == "pioche" then
			Carnet.gagner(joueur, XP.pioche)
		elseif genre == "sortie" then
			Carnet.gagner(joueur, XP.sortie + math.floor((tonumber(cible) or 0) / 10))
		end
	end)
end)

-- ===== Écran du carnet =====
local action = Instance.new("RemoteFunction")
action.Name = "CarnetAction"
action.Parent = ReplicatedStorage

-- Ouvrir puis réclamer immédiatement est permis. Deux réclamations restent limitées.
local derniere: {[Player]: number} = {}
local derniereReclamation: {[Player]: number} = {}
action.OnServerInvoke = function(joueur: Player, demande: any)
	local t = os.clock()
	local delais = if type(demande) == "table" and demande.action == "reclamer" then derniereReclamation else derniere
	if delais[joueur] and t - delais[joueur] < 0.5 then
		return {ok = false, message = "Doucement !"}
	end
	delais[joueur] = t
	if type(demande) ~= "table" or not joueur:GetAttribute("DonneesChargees") then
		return {ok = false, message = "Patiente un instant…"}
	end
	if demande.action == "ouvrir" then
		return {ok = true, message = "", etat = Carnet.etat(joueur)}
	elseif demande.action == "reclamer" then
		local ok, message, nombre = Carnet.reclamer(joueur)
		if ok then
			print(string.format("[Carnet] %s récupère %d récompense(s)", joueur.Name, nombre))
		end
		return {ok = ok, message = message, nombre = nombre, etat = Carnet.etat(joueur)}
	end
	return {ok = false, message = "Requête invalide"}
end

-- ===== Joueurs =====
-- Test Studio (18/12) : passe complet et voie dorée achetée, pour voir et récupérer les récompenses (Dragon de Jade au
-- niveau 10). Seulement en Studio et sur une partie qui n'est pas sauvegardée : la vraie sauvegarde n'est jamais touchée.
local PASSE_COMPLET_STUDIO = true

local function surJoueur(joueur: Player)
	local p = Donnees.attendre(joueur)
	if p and joueur.Parent then
		Carnet.publier(joueur)
		if PASSE_COMPLET_STUDIO and RunService:IsStudio() and not Donnees.estSauvegarde(joueur) then
			while joueur.Parent and not joueur:GetAttribute("DonneesChargees") do task.wait(0.2) end
			Carnet.activerPremium(joueur)
			Carnet.gagner(joueur, CarnetSaison.xpTotal())
		end
	end
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	task.spawn(surJoueur, j)
end
Players.PlayerRemoving:Connect(function(j)
	derniere[j] = nil
	derniereReclamation[j] = nil
end)

-- Changement de saison pendant la partie : le carnet repart de zéro
task.spawn(function()
	while true do
		task.wait(60)
		for _, j in Players:GetPlayers() do
			if j:GetAttribute("DonneesChargees") then
				Carnet.publier(j)
			end
		end
	end
end)

-- ===== Tests Studio =====
if RunService:IsStudio() then
	local api = Instance.new("BindableFunction")
	api.Name = "CarnetAPI"
	api.OnInvoke = function(commande: string, joueur: Player, valeur: any)
		if not estJoueur(joueur) then return "joueur ?" end
		if commande == "xp" then
			Carnet.gagner(joueur, tonumber(valeur) or 100)
		elseif commande == "premium" then
			Carnet.activerPremium(joueur)
		elseif commande == "reset" then
			local p = Donnees.profil(joueur)
			if p then
				p.carnet.xp, p.carnet.libre, p.carnet.dore = 0, 0, 0
				Carnet.publier(joueur)
			end
		else
			return "commandes : xp, premium, reset"
		end
		return string.format("niveau %s, %s/%s XP, %s à récupérer", tostring(joueur:GetAttribute("CarnetNiveau")),
			tostring(joueur:GetAttribute("CarnetXP")), tostring(joueur:GetAttribute("CarnetBesoin")),
			tostring(joueur:GetAttribute("CarnetAReclamer")))
	end
	api.Parent = ServerStorage
end
