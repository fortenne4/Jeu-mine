-- Mesures de rétention · SCRIPT SERVEUR.
-- Envoie à Roblox (AnalyticsService, tableau « Analytics › Funnels / Economy » du Creator Hub) les grandes étapes du début
-- de partie, pour voir à quelle étape les joueurs décrochent, et les flux de pièces (ventes, achats de pioches).
-- Ne marche que dans le jeu publié, avec de vrais joueurs (rien n'est envoyé depuis Studio).
--
-- Entonnoir de découverte (refait le 10/12 pour suivre chaque moment du tuto ; une fois par joueur et par session) :
--   1 Arrivée · 2 Chargement fini (écran de chargement fermé) · 3 Fin de la cinématique · 4 Premier minerai (rocher d'accueil)
--   5 Accueil de Margot · 6 Wagon pris · 7 Entrée dans sa mine privée · 8 1er minerai du tuto · 9 Les 7 minerais
--   10 Retour au village · 11 Épée forgée · 12 Épée équipée · 13 Première vente · 14 Tuto terminé
--   15 Redescente dans sa mine (après le tuto) · 16 Deuxième vente · 17 Pioche de Silex · 18 Pioche de Cuivre
--   19 Pioche de Fer · 20 Première grotte terminée
-- Les étapes du tuto (5, 9 à 12, 14) suivent l'attribut « TutoEtape » publié par ParcoursTuto ; 3 vient de la demande du
-- rocher d'accueil (ParcoursTuto → Mesure « cinematique ») ; 8 suit « TutoMinerais ».
-- Étape 2 (11/12) : c'était « Personnage apparu », vraie pendant l'écran de chargement (aucune perte visible). Le client la
-- signale maintenant quand l'écran se ferme (ChargementJeu → RemoteEvent « ChargementFini ») : on distingue ceux qui partent
-- pendant le chargement (1 → 2) de ceux qui partent pendant la cinématique (2 → 3). Aucun autre numéro n'a changé.
-- ⚠ Les numéros ont changé le 10/12 : dans le Creator Hub, choisir une plage de dates qui commence après la publication.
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
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local ETAPES = {
	arrivee = {1, "Arrivee"},
	chargement = {2, "Chargement fini"},
	cinematique = {3, "Fin cinematique"},
	minerai = {4, "Premier minerai"},
	margot = {5, "Accueil Margot"},
	wagon = {6, "Wagon pris"},
	mine = {7, "Entree mine privee"},
	tutoMinerai = {8, "1er minerai du tuto"},
	tutoTous = {9, "7 minerais du tuto"},
	village = {10, "Retour village"},
	epee = {11, "Epee forgee"},
	equipee = {12, "Epee equipee"},
	vente = {13, "Premiere vente"},
	tutoFini = {14, "Tuto termine"},
	redescente = {15, "Redescente mine"},
	vente2 = {16, "Deuxieme vente"},
	Pierre = {17, "Pioche de Silex"},
	Cuivre = {18, "Pioche de Cuivre"},
	Fer = {19, "Pioche de Fer"},
	grotte = {20, "Premiere grotte"},
}
-- TutoEtape (étape EN COURS) → étape de l'entonnoir qui vient d'être réussie
local PAR_ETAPE_TUTO = {minage = "margot", retour = "tutoTous", forge = "village", equiper = "epee", vente = "equipee", fini = "tutoFini"}

local mesure = Instance.new("BindableEvent")
mesure.Name = "Mesure"
mesure.Parent = ServerStorage

local faites: {[Player]: {[string]: boolean}} = {}
local ventes: {[Player]: number} = {}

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
	ventes[joueur] = 0
	sessionsOffre[joueur] = {}
	etape(joueur, "arrivee")
	-- entrée dans sa mine privée : l'attribut « CoucheMine » apparaît (RemonterMine.server) ; après le tuto = redescente
	joueur:GetAttributeChangedSignal("CoucheMine"):Connect(function()
		if joueur:GetAttribute("CoucheMine") == nil then return end
		etape(joueur, "mine")
		local f = faites[joueur]
		if f and (f.tutoFini or joueur:GetAttribute("TutoEtape") == "aucun") and f.mine then etape(joueur, "redescente") end
	end)
	-- tuto : étapes validées par le serveur (ParcoursTuto publie l'étape en cours)
	joueur:GetAttributeChangedSignal("TutoEtape"):Connect(function()
		local cle = PAR_ETAPE_TUTO[joueur:GetAttribute("TutoEtape")]
		if cle then etape(joueur, cle) end
	end)
	joueur:GetAttributeChangedSignal("TutoMinerais"):Connect(function()
		if (tonumber(joueur:GetAttribute("TutoMinerais")) or 0) > 0 then etape(joueur, "tutoMinerai") end
	end)
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	surJoueur(j)
end
-- simple statistique : etape() ne compte qu'une fois par joueur, le client ne peut rien y gagner
local chargementFini = Instance.new("RemoteEvent")
chargementFini.Name = "ChargementFini"
chargementFini.Parent = ReplicatedStorage
chargementFini.OnServerEvent:Connect(function(joueur: Player)
	etape(joueur, "chargement")
end)
Players.PlayerRemoving:Connect(function(joueur)
	faites[joueur] = nil
	ventes[joueur] = nil
	sessionsOffre[joueur] = nil
end)

mesure.Event:Connect(function(genre: string, joueur: Player, valeur: any)
	if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") then return end
	if genre == "cinematique" then
		etape(joueur, "cinematique")
	elseif genre == "vente" then
		etape(joueur, "vente")
		ventes[joueur] = (ventes[joueur] or 0) + 1
		if ventes[joueur] >= 2 then etape(joueur, "vente2") end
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
		elseif genre == "wagon" and cible == "aller" then
			etape(joueur, "wagon")
		end
	end)
end)
