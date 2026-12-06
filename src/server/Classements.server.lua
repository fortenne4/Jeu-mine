--!strict
-- Panneaux de classement du village · SCRIPT SERVEUR (tableaux posés par Monde › Batiments.classement, tag « Classement »)
--   • Stat « Pieces »     : MINEURS LES PLUS RICHES : pièces actuelles du joueur (leaderstats « Pièces »).
--   • Stat « Profondeur » : PLUS PROFONDS : profondeur totale cumulée (chaque descente dans sa mine privée ajoute
--     son point le plus bas : RemonterMine.server, Donnees.faits.profTotale).
-- Classements communs à TOUS les serveurs (OrderedDataStore « ClassementPieces » / « ClassementProfondeur ») :
-- chaque serveur y écrit les valeurs de ses joueurs (toutes les 2 min si elles ont changé, et au départ du joueur),
-- relit les 10 premiers toutes les 60 s et y mêle les valeurs en direct de ses propres joueurs.
-- Dans Studio, rien n'est écrit dans les DataStores : seuls les joueurs de la partie de test sont classés.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")

local Donnees = require(script.Parent:WaitForChild("Donnees"))

local TAILLE = 10
local LECTURE = 60 -- s entre deux relectures des classements globaux
local ECRITURE = 120 -- s entre deux écritures des valeurs d'un joueur
local studio = RunService:IsStudio()

local TITRES = {Pieces = "Mineurs les plus riches", Profondeur = "Plus Profonds"}
local UNITES = {Pieces = "", Profondeur = " m"}
local STORES = {Pieces = "ClassementPieces", Profondeur = "ClassementProfondeur"}

type Ligne = {id: number, nom: string, valeur: number}

-- ================= Valeurs d'un joueur =================
local function valeur(joueur: Player, stat: string): number?
	if not joueur:GetAttribute("DonneesChargees") then
		return nil
	end
	if stat == "Pieces" then
		local stats = joueur:FindFirstChild("leaderstats")
		local v = stats and stats:FindFirstChild("Pièces")
		return if v and v:IsA("IntValue") then math.max(0, v.Value) else nil
	end
	if not Donnees.profil(joueur) then
		return nil -- profil déjà rendu (départ) : surtout ne pas écrire 0
	end
	return math.floor(Donnees.fait(joueur, "profTotale") or 0)
end

-- ================= DataStores =================
local stores: {[string]: OrderedDataStore} = {}
local function store(stat: string): OrderedDataStore?
	if studio then
		return nil
	end
	local s = stores[stat]
	if s then
		return s
	end
	local ok, res = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, STORES[stat])
	if ok then
		stores[stat] = res
		return res
	end
	return nil
end

local ecrites: {[Player]: {[string]: number}} = {}

local function ecrire(joueur: Player)
	local deja = ecrites[joueur] or {}
	ecrites[joueur] = deja
	for stat in STORES do
		local v = valeur(joueur, stat)
		local s = store(stat)
		if v and s and v ~= deja[stat] then
			local ok, err = pcall(s.SetAsync, s, tostring(joueur.UserId), v)
			if ok then
				deja[stat] = v
			else
				warn("[Classements] écriture " .. stat .. " : " .. tostring(err))
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(joueur)
	pcall(ecrire, joueur)
	ecrites[joueur] = nil
end)

game:BindToClose(function()
	for _, j in Players:GetPlayers() do
		task.spawn(pcall, ecrire, j)
	end
	task.wait(2)
end)

-- ================= Noms =================
local noms: {[number]: string} = {}
local function nomDe(id: number): string
	local j = Players:GetPlayerByUserId(id)
	if j then
		noms[id] = j.DisplayName
		return j.DisplayName
	end
	local n = noms[id]
	if n then
		return n
	end
	local ok, nom = pcall(Players.GetNameFromUserIdAsync, Players, id)
	noms[id] = if ok and type(nom) == "string" then nom else "Mineur"
	return noms[id]
end

-- ================= Lecture des 10 premiers =================
local globaux: {[string]: {Ligne}} = {Pieces = {}, Profondeur = {}}

local function lireGlobal(stat: string)
	local s = store(stat)
	if not s then
		return
	end
	local ok, pages = pcall(s.GetSortedAsync, s, false, TAILLE)
	if not ok or not pages then
		warn("[Classements] lecture " .. stat .. " : " .. tostring(pages))
		return
	end
	local lignes: {Ligne} = {}
	for _, e in (pages :: any):GetCurrentPage() do
		local id = tonumber(e.key)
		if id then
			table.insert(lignes, {id = id, nom = nomDe(id), valeur = math.floor(e.value)})
		end
	end
	globaux[stat] = lignes
end

-- classement affiché : les 10 premiers de tous les serveurs + valeurs en direct des joueurs d'ici
local function classement(stat: string): {Ligne}
	local parId: {[number]: Ligne} = {}
	for _, l in globaux[stat] do
		parId[l.id] = {id = l.id, nom = l.nom, valeur = l.valeur}
	end
	for _, j in Players:GetPlayers() do
		local v = valeur(j, stat)
		if v and v > 0 then
			parId[j.UserId] = {id = j.UserId, nom = j.DisplayName, valeur = v}
		end
	end
	local lignes: {Ligne} = {}
	for _, l in parId do
		table.insert(lignes, l)
	end
	table.sort(lignes, function(a, b)
		return a.valeur > b.valeur
	end)
	while #lignes > TAILLE do
		table.remove(lignes)
	end
	return lignes
end

-- ================= Panneaux =================
local function milliers(n: number): string
	local s = tostring(math.floor(n))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function afficher(tableau: Instance, lignes: {Ligne})
	local stat = tableau:GetAttribute("Stat")
	if type(stat) ~= "string" or not STORES[stat] then
		return
	end
	local g = tableau:FindFirstChildOfClass("SurfaceGui")
	local fond = g and g:FindFirstChildOfClass("Frame")
	if not fond then
		return
	end
	-- titre (pour les tableaux déjà posés dans la place avec l'ancien titre)
	for _, e in fond:GetChildren() do
		if e:IsA("TextLabel") and e.Text ~= TITRES[stat] then
			e.Text = TITRES[stat]
		end
	end
	local liste = fond:FindFirstChild("Liste")
	if not liste then
		return
	end
	for i = 1, TAILLE do
		local l = liste:FindFirstChild("Rang" .. i)
		if l and l:IsA("TextLabel") then
			local d = lignes[i]
			local texte = if d then string.format("%d.  %s  —  %s%s", i, d.nom, milliers(d.valeur), UNITES[stat]) else i .. ".  —"
			l:SetAttribute("PasTraduire", true) -- pseudos et nombres : jamais traduits
			if l.Text ~= texte then
				l.Text = texte
			end
		end
	end
end

local function majPanneaux()
	local parStat: {[string]: {Ligne}} = {}
	for _, tableau in CollectionService:GetTagged("Classement") do
		local stat = tableau:GetAttribute("Stat")
		if type(stat) == "string" and STORES[stat] then
			parStat[stat] = parStat[stat] or classement(stat)
			afficher(tableau, parStat[stat])
		end
	end
end

CollectionService:GetInstanceAddedSignal("Classement"):Connect(function()
	task.defer(majPanneaux)
end)

-- ================= Boucles =================
-- écriture des valeurs des joueurs (étalée : un joueur à la fois)
task.spawn(function()
	while true do
		task.wait(ECRITURE)
		for _, j in Players:GetPlayers() do
			if j.Parent then
				pcall(ecrire, j)
				task.wait(1)
			end
		end
	end
end)

-- relecture des classements globaux et mise à jour des panneaux
task.spawn(function()
	while true do
		for stat in STORES do
			pcall(lireGlobal, stat)
		end
		majPanneaux()
		-- entre deux lectures globales : les panneaux suivent les joueurs d'ici toutes les 10 s
		for _ = 1, LECTURE // 10 do
			task.wait(10)
			majPanneaux()
		end
	end
end)
