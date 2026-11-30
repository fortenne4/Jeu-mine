-- Mesures de rétention · SCRIPT SERVEUR.
-- Envoie à Roblox (AnalyticsService, tableau « Analytics › Funnels / Economy » du Creator Hub) les grandes étapes du début
-- de partie, pour voir à quelle étape les joueurs décrochent, et les flux de pièces (ventes, achats de pioches).
-- Ne marche que dans le jeu publié, avec de vrais joueurs (rien n'est envoyé depuis Studio).
--
-- Entonnoir de découverte (une seule fois par joueur, dans l'ordre) :
--   1 Arrivée · 2 Premier minerai · 3 Première vente · 4 Pioche de Silex · 5 Entrée dans sa mine privée
--   6 Pioche de Cuivre · 7 Pioche de Fer · 8 Première grotte terminée
-- Autres scripts : ServerStorage.Mesure:Fire(genre, joueur, valeur) (« vente » depuis Marchand.server).

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local ETAPES = {
	arrivee = {1, "Arrivee"},
	minerai = {2, "Premier minerai"},
	vente = {3, "Premiere vente"},
	Pierre = {4, "Pioche de Silex"},
	mine = {5, "Entree mine privee"},
	Cuivre = {6, "Pioche de Cuivre"},
	Fer = {7, "Pioche de Fer"},
	grotte = {8, "Premiere grotte"},
}

local mesure = Instance.new("BindableEvent")
mesure.Name = "Mesure"
mesure.Parent = ServerStorage

local faites: {[Player]: {[string]: boolean}} = {}

local function etape(joueur: Player, cle: string)
	local e = ETAPES[cle]
	local f = faites[joueur]
	if not e or not f or f[cle] then return end
	f[cle] = true
	if RunService:IsStudio() then return end
	pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, joueur, e[1], e[2])
end

local function economie(joueur: Player, source: boolean, montant: number, objet: string)
	if RunService:IsStudio() or montant <= 0 then return end
	local pieces = joueur:FindFirstChild("leaderstats") and joueur.leaderstats:FindFirstChild("Pièces")
	local solde = if pieces and pieces:IsA("IntValue") then pieces.Value else 0
	pcall(AnalyticsService.LogEconomyEvent, AnalyticsService, joueur,
		if source then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
		"Pieces", math.floor(montant), solde,
		if source then Enum.AnalyticsEconomyTransactionType.Gameplay.Name else Enum.AnalyticsEconomyTransactionType.Shop.Name,
		objet)
end

local function surJoueur(joueur: Player)
	faites[joueur] = {}
	etape(joueur, "arrivee")
	-- entrée dans sa mine privée : l'attribut « CoucheMine » apparaît (RemonterMine.server)
	joueur:GetAttributeChangedSignal("CoucheMine"):Connect(function()
		if joueur:GetAttribute("CoucheMine") ~= nil then etape(joueur, "mine") end
	end)
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	surJoueur(j)
end
Players.PlayerRemoving:Connect(function(joueur)
	faites[joueur] = nil
end)

mesure.Event:Connect(function(genre: string, joueur: Player, valeur: any)
	if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") then return end
	if genre == "vente" then
		etape(joueur, "vente")
		economie(joueur, true, tonumber(valeur) or 0, "Vente chez Gaspard")
	end
end)

task.spawn(function()
	local casse = ServerStorage:WaitForChild("MineraiCasse", 60)
	if casse then
		casse.Event:Connect(function(joueur)
			if typeof(joueur) == "Instance" and joueur:IsA("Player") then etape(joueur, "minerai") end
		end)
	end
end)

task.spawn(function()
	local Pioches = require(game:GetService("ReplicatedStorage"):WaitForChild("Partage"):WaitForChild("Pioches"))
	local quete = ServerStorage:WaitForChild("QueteEvenement", 60)
	if not quete then return end
	quete.Event:Connect(function(genre: string, joueur: Player, cible: any)
		if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") then return end
		if genre == "pioche" and type(cible) == "string" then
			etape(joueur, cible)
			local def = Pioches.get(cible)
			if def then economie(joueur, false, def.prix, "Pioche " .. cible) end
		elseif genre == "sortie" then
			etape(joueur, "grotte")
		end
	end)
end)
