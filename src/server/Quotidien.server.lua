-- Récompense quotidienne · SCRIPT SERVEUR (refonte de l'économie, phase 3a ; client : Retention.client.lua)
-- Une récompense par jour (jour UTC), en série de 7 : jour 1 → 7 puis on recommence ; un jour manqué remet la série à 1.
-- Le montant suit la progression : MINUTES[jour] minutes de gains du palier de la meilleure pioche possédée
-- (même barème que outils/SimulationEconomie.ps1), pour rester utile du début à la fin. Jours 3 et 7 : boost de vente.
-- Remotes : « Quotidien » (RemoteEvent, serveur → client : état à la connexion et après réclamation),
-- « QuotidienReclamer » (RemoteFunction → {ok, message, pieces, boost}).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Boosts = require(script.Parent:WaitForChild("Boosts"))

local MINUTES = {8, 12, 16, 20, 25, 30, 45}
local BOOST = {[3] = 10 * 60, [7] = 30 * 60} -- secondes de boost « vente » ×2
-- pièces par heure de minage selon le rang de la meilleure pioche possédée (Bois … Légende)
local GAINS_HEURE = {700, 1200, 2100, 3300, 3300, 3500, 4600, 5500, 5800, 5800, 6300}

local evEtat = Instance.new("RemoteEvent")
evEtat.Name = "Quotidien"
evEtat.Parent = ReplicatedStorage
local reclamer = Instance.new("RemoteFunction")
reclamer.Name = "QuotidienReclamer"
reclamer.Parent = ReplicatedStorage

local function aujourdhui(): number
	return os.time() // 86400
end

local function gainHeure(joueur: Player, p: any): number
	local meilleur = 1
	for i, def in Pioches.LISTE do
		if p.pioches[def.id] or joueur:GetAttribute("Pioche") == def.id then
			meilleur = math.max(meilleur, i)
		end
	end
	return GAINS_HEURE[meilleur] or GAINS_HEURE[#GAINS_HEURE]
end

local function recompenses(joueur: Player, p: any): {{pieces: number, boost: number}}
	local parHeure = gainHeure(joueur, p)
	local liste = {}
	for jour, minutes in MINUTES do
		table.insert(liste, {pieces = math.max(30, math.floor(parHeure * minutes / 60 / 10 + 0.5) * 10), boost = BOOST[jour] or 0})
	end
	return liste
end

-- Jour de la série qui serait réclamé maintenant (1 à 7) et vrai s'il est disponible
local function prochain(p: any): (number, boolean)
	local q = p.quotidien
	local j = aujourdhui()
	if q.dernier == j then
		return q.serie, false
	elseif q.dernier == j - 1 then
		return q.serie % 7 + 1, true
	end
	return 1, true
end

local function envoyer(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	local jour, dispo = prochain(p)
	evEtat:FireClient(joueur, {jour = jour, disponible = dispo, recompenses = recompenses(joueur, p)})
end

local derniers: {[Player]: number} = {}
reclamer.OnServerInvoke = function(joueur: Player)
	local t = os.clock()
	if t - (derniers[joueur] or 0) < 1 then return {ok = false, message = "Doucement !"} end
	derniers[joueur] = t
	local p = Donnees.profil(joueur)
	if not p or not joueur:GetAttribute("DonneesChargees") then return {ok = false, message = "Patiente un instant…"} end
	local jour, dispo = prochain(p)
	if not dispo then return {ok = false, message = "Reviens demain pour la suite de ta série !"} end
	local r = recompenses(joueur, p)[jour]
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	if not (v and v:IsA("IntValue")) then return {ok = false, message = "Patiente un instant…"} end
	p.quotidien.dernier = aujourdhui()
	p.quotidien.serie = jour
	v.Value += r.pieces
	if r.boost > 0 then
		Boosts.ajouter(joueur, "vente", r.boost)
	end
	Donnees.notifier(joueur)
	envoyer(joueur)
	return {ok = true, jour = jour, pieces = r.pieces, boost = r.boost,
		message = string.format("Jour %d : +%d pièces%s", jour, r.pieces, if r.boost > 0 then string.format(" et vente ×2 pendant %d min", r.boost // 60) else "")}
end

local function surJoueur(joueur: Player)
	local function pret()
		if joueur:GetAttribute("DonneesChargees") then
			task.delay(4, envoyer, joueur) -- laisse l'écran de chargement se fermer
		end
	end
	joueur:GetAttributeChangedSignal("DonneesChargees"):Connect(pret)
	pret()
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	surJoueur(j)
end
Players.PlayerRemoving:Connect(function(j)
	derniers[j] = nil
end)
