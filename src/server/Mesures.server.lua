-- Mesures de rétention · SCRIPT SERVEUR.
-- Envoie à Roblox (AnalyticsService, tableau « Analytics › Funnels / Economy » du Creator Hub) les grandes étapes du début
-- de partie, pour voir à quelle étape les joueurs décrochent, et les flux de pièces (ventes, achats de pioches).
-- Ne marche que dans le jeu publié, avec de vrais joueurs (rien n'est envoyé depuis Studio).
--
-- Entonnoir de découverte (une seule fois par joueur, dans l'ordre) :
--   1 Arrivée · 2 Premier minerai · 3 Première vente · 4 Pioche de Silex · 5 Entrée dans sa mine privée
--   6 Pioche de Cuivre · 7 Pioche de Fer · 8 Première grotte terminée
-- Autres scripts : ServerStorage.Mesure:Fire(genre, joueur, valeur) :
--   « vente » (Marchand.server, valeur = pièces gagnées) ;
--   « piecesRobux » (Robux.server, valeur = {n, objet}) : pièces données par un achat Robux → flux « IAP » ;
--   « piecesJeu » (Collectif.lua, valeur = {n, objet}) : pièces ramassées pendant une Pluie d'or → flux « Gameplay » ;
--   « offre » (Robux.server, Grottes, valeur = {cle, etape}) : entonnoir de chaque offre Robux (Analytics › Funnels),
--     nommé « Offre <cle> » : 1 Proposée (seulement Réapparition et Seconde chance, proposées à la mort) ·
--     Fenêtre d'achat · Achetée. Une session d'entonnoir par proposition (ou par fenêtre pour les autres offres).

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

local function economie(joueur: Player, source: boolean, montant: number, objet: string, transaction: Enum.AnalyticsEconomyTransactionType?)
	if RunService:IsStudio() or montant <= 0 then return end
	local pieces = joueur:FindFirstChild("leaderstats") and joueur.leaderstats:FindFirstChild("Pièces")
	local solde = if pieces and pieces:IsA("IntValue") then pieces.Value else 0
	local genre = transaction or (if source then Enum.AnalyticsEconomyTransactionType.Gameplay else Enum.AnalyticsEconomyTransactionType.Shop)
	pcall(AnalyticsService.LogEconomyEvent, AnalyticsService, joueur,
		if source then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
		"Pieces", math.floor(montant), solde, genre.Name, objet)
end

-- ===== Entonnoirs des offres Robux =====
local PROPOSEES = {Reapparition = true, SecondeChance = true} -- offres proposées par le jeu (étape 1 « Proposée »)
local sessionsOffre: {[Player]: {[string]: string}} = {}
local numeroSession = 0

local function offre(joueur: Player, cle: string, etape: string)
	local s = sessionsOffre[joueur]
	if not s or #cle > 40 then return end
	local trois = PROPOSEES[cle] == true
	local numero, nom
	if etape == "proposee" then
		if not trois then return end
		numero, nom = 1, "Proposee"
	elseif etape == "fenetre" then
		numero, nom = if trois then 2 else 1, "Fenetre d'achat"
	elseif etape == "achetee" then
		numero, nom = if trois then 3 else 2, "Achetee"
	else
		return
	end
	-- nouvelle session à chaque proposition (ou à chaque fenêtre pour les offres de la boutique)
	if numero == 1 or not s[cle] then
		numeroSession += 1
		s[cle] = string.format("%d-%d-%d", joueur.UserId, os.time(), numeroSession)
	end
	local session = s[cle]
	if etape == "achetee" then s[cle] = nil end
	if RunService:IsStudio() then return end
	pcall(AnalyticsService.LogFunnelStepEvent, AnalyticsService, joueur, "Offre " .. cle, session, numero, nom)
end

local function surJoueur(joueur: Player)
	faites[joueur] = {}
	sessionsOffre[joueur] = {}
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
	sessionsOffre[joueur] = nil
end)

mesure.Event:Connect(function(genre: string, joueur: Player, valeur: any)
	if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") then return end
	if genre == "vente" then
		etape(joueur, "vente")
		economie(joueur, true, tonumber(valeur) or 0, "Vente chez Gaspard")
	elseif (genre == "piecesRobux" or genre == "piecesJeu") and type(valeur) == "table" then
		economie(joueur, true, tonumber(valeur.n) or 0, tostring(valeur.objet),
			if genre == "piecesRobux" then Enum.AnalyticsEconomyTransactionType.IAP else nil)
	elseif genre == "offre" and type(valeur) == "table" and type(valeur.cle) == "string" and type(valeur.etape) == "string" then
		offre(joueur, valeur.cle, valeur.etape)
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
