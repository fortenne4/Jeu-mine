-- Récompense quotidienne · SCRIPT SERVEUR (refonte de l'économie, phase 3a ; client : Retention.client.lua)
-- Une récompense par jour (jour UTC), en série de 7 : jour 1 → 7 puis on recommence ; un jour manqué remet la série à 1.
-- Le montant suit la progression : MINUTES[jour] minutes de gains du palier de la meilleure pioche possédée
-- (même barème que outils/SimulationEconomie.ps1), pour rester utile du début à la fin. Jours 3 et 7 : boost de vente.
-- Remotes : « Quotidien » (RemoteEvent, serveur → client : état à la connexion et après réclamation),
-- « QuotidienReclamer » (RemoteFunction → {ok, message, pieces, boost}).

-- 11/12 · rappels : chaque passage (connexion, réclamation) range dans la mémoire partagée « RappelsCadeau » l'heure du
-- prochain rappel (HEURE_RAPPEL UTC le jour où le cadeau attend) et le jour de série annoncé. Le robot GitHub
-- (.github/workflows/rappels-cadeau.yml → outils/notifications/envoyer_rappels.py) envoie toutes les heures les
-- notifications Roblox dues puis les efface. Seuls les joueurs de 13 ans et plus qui ont accepté les notifications les
-- reçoivent (demande : RappelsNotifications.client, juste après avoir pris le cadeau). Retour par notification :
-- donnée de lancement « rappelCadeau » → entonnoir « Rappels » (Mesures.server).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Boosts = require(script.Parent:WaitForChild("Boosts"))

local Carnet = require(script.Parent:WaitForChild("Carnet")) -- XP du carnet saisonnier
local CarnetSaison = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("CarnetSaison"))

local MINUTES = {12, 25, 40, 55, 80, 110, 200} -- 18/12 : beaucoup plus qu'avant (8 … 45), petit 1er jour puis ça grimpe
local BOOST = {[3] = 10 * 60, [7] = 30 * 60} -- secondes de boost « vente » ×2

local evEtat = Instance.new("RemoteEvent")
evEtat.Name = "Quotidien"
evEtat.Parent = ReplicatedStorage
local reclamer = Instance.new("RemoteFunction")
reclamer.Name = "QuotidienReclamer"
reclamer.Parent = ReplicatedStorage

local function aujourdhui(): number
	return os.time() // 86400
end

local function recompenses(joueur: Player, p: any): {{pieces: number, boost: number}}
	local equipee = joueur:GetAttribute("Pioche")
	local liste = {}
	for jour, minutes in MINUTES do
		table.insert(liste, {pieces = Pioches.gainsMinutes(p.pioches, if type(equipee) == "string" then equipee else nil, minutes),
			boost = BOOST[jour] or 0})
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

local HEURE_RAPPEL = 16 -- h UTC : 17 h en France l'hiver, 18 h l'été (après l'école)
local ECART_MIN = 4 * 3600 -- jamais de rappel moins de 4 h après être passé
local rappels = MemoryStoreService:GetSortedMap("RappelsCadeau")

local function planifier(joueur: Player, p: any)
	if RunService:IsStudio() then return end
	local maintenant = os.time()
	local _, dispo = prochain(p)
	local du = (aujourdhui() + (if dispo then 0 else 1)) * 86400 + HEURE_RAPPEL * 3600
	while du < maintenant + ECART_MIN do du += 86400 end
	-- jour de série qui attendra ce jour-là (un jour manqué remet la série à 1)
	local q = p.quotidien
	local jour = if q.dernier == du // 86400 - 1 then q.serie % 7 + 1 else 1
	local cle, valeur, duree = tostring(joueur.UserId), {du = du, jour = jour}, du - maintenant + 2 * 86400
	task.spawn(function()
		local ok, err = pcall(rappels.SetAsync, rappels, cle, valeur, duree, du)
		if not ok then warn("[Quotidien] Rappel non rangé : " .. tostring(err)) end
	end)
end

local function envoyer(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	planifier(joueur, p)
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
	Carnet.gagner(joueur, CarnetSaison.XP.cadeau)
	Donnees.notifier(joueur)
	envoyer(joueur)
	return {ok = true, jour = jour, pieces = r.pieces, boost = r.boost,
		message = string.format("Jour %d : +%d pièces%s", jour, r.pieces, if r.boost > 0 then string.format(" et vente ×2 pendant %d min", r.boost // 60) else "")}
end

-- entonnoir « Rappels » (Mesures.server) : demande d'accord affichée, retour par une notification
local rappelPropose = Instance.new("RemoteEvent")
rappelPropose.Name = "RappelPropose"
rappelPropose.Parent = ReplicatedStorage
local function mesurer(joueur: Player, etape: string)
	local m = ServerStorage:FindFirstChild("Mesure")
	if m and m:IsA("BindableEvent") then m:Fire("rappel", joueur, etape) end
end
rappelPropose.OnServerEvent:Connect(function(joueur: Player) mesurer(joueur, "proposee") end)

local function surJoueur(joueur: Player)
	local ok, donnees = pcall(joueur.GetJoinData, joueur)
	if ok and type(donnees) == "table" and donnees.LaunchData == "rappelCadeau" then
		task.delay(5, mesurer, joueur, "retour") -- laisse Mesures préparer le joueur
	end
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
