--!strict
-- Mécènes · MODULE SERVEUR (05/12, offres collectives, phase 1 du plan de monétisation)
-- Chaque achat Robux (passe ou produit) ajoute son prix au total du joueur : profil.faits.robux (cumul à vie, servira au
-- rang de mécène) et deux classements globaux (OrderedDataStore) : la semaine en cours (du lundi 0 h UTC) et depuis
-- toujours. Classements relus en tâche de fond toutes les 60 s (et quelques secondes après un achat) : la boutique
-- (Robux.server, action « etat ») lit toujours le cache, sans attendre les DataStores.
-- Dans Studio, rien n'est écrit dans les DataStores : classements tenus en mémoire (la partie de test n'est pas sauvegardée).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local Donnees = require(script.Parent:WaitForChild("Donnees"))

local Mecenes = {}

local TAILLE = 10
local CACHE = 60
local LUNDI = 4 * 86400 -- 1970-01-05, le premier lundi après l'origine d'os.time
local studio = RunService:IsStudio()

export type Ligne = {nom: string, robux: number, id: number}

local memoire: {semaine: {[number]: number}, total: {[number]: number}} = {semaine = {}, total = {}}
local noms: {[number]: string} = {}
local cache: {t: number, semaine: {Ligne}, total: {Ligne}}? = nil

local bientot: () -> () = function() end -- relecture des classements peu après un achat (définie plus bas)

local function semaine(): number
	return (os.time() - LUNDI) // (7 * 86400)
end

local function store(nom: string): OrderedDataStore?
	local ok, s = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, nom)
	return if ok then s else nil
end

function Mecenes.ajouter(joueur: Player, robux: number)
	robux = math.floor(tonumber(robux) or 0)
	if robux <= 0 then return end
	Donnees.noterFait(joueur, "robux", (Donnees.fait(joueur, "robux") or 0) + robux)
	local id = joueur.UserId
	noms[id] = joueur.DisplayName
	if studio then
		memoire.semaine[id] = (memoire.semaine[id] or 0) + robux
		memoire.total[id] = (memoire.total[id] or 0) + robux
		cache = nil -- relu tout de suite (en mémoire)
		return
	end
	task.spawn(function()
		for _, nom in {"MecenesSemaine" .. semaine(), "MecenesTotal"} do
			local s = store(nom)
			if s then
				-- une nouvelle tentative après 5 s si le DataStore refuse (limite de requêtes)
				local ok, err = pcall(s.IncrementAsync, s, tostring(id), robux)
				if not ok then
					task.wait(5)
					ok, err = pcall(s.IncrementAsync, s, tostring(id), robux)
				end
				if not ok then warn("[Mecenes] " .. nom .. " : " .. tostring(err)) end
			end
		end
		bientot()
	end)
end

local function nomDe(id: number): string
	local n = noms[id]
	if n then return n end
	local j = Players:GetPlayerByUserId(id)
	if j then
		noms[id] = j.DisplayName
		return j.DisplayName
	end
	local ok, nom = pcall(Players.GetNameFromUserIdAsync, Players, id)
	noms[id] = if ok and type(nom) == "string" then nom else "Mineur"
	return noms[id]
end

local function lire(nom: string, enMemoire: {[number]: number}): {Ligne}
	local lignes: {Ligne} = {}
	if studio then
		for id, r in enMemoire do
			table.insert(lignes, {id = id, robux = r, nom = nomDe(id)})
		end
		table.sort(lignes, function(a, b) return a.robux > b.robux end)
		while #lignes > TAILLE do table.remove(lignes) end
		return lignes
	end
	local s = store(nom)
	if not s then return lignes end
	local ok, pages = pcall(s.GetSortedAsync, s, false, TAILLE)
	if not ok or not pages then return lignes end
	for _, e in (pages :: any):GetCurrentPage() do
		local id = tonumber(e.key)
		if id then
			table.insert(lignes, {id = id, robux = math.floor(e.value), nom = nomDe(id)})
		end
	end
	return lignes
end

local enLecture = false
local function rafraichir()
	if enLecture then return end
	enLecture = true
	local ok, err = pcall(function()
		cache = {t = os.clock(), semaine = lire("MecenesSemaine" .. semaine(), memoire.semaine), total = lire("MecenesTotal", memoire.total)}
	end)
	enLecture = false
	if not ok then warn("[Mecenes] lecture : " .. tostring(err)) end
end

-- Après un achat : relecture dans 3 s (une seule même si plusieurs achats arrivent en même temps)
local relecturePrevue = false
bientot = function()
	if relecturePrevue then return end
	relecturePrevue = true
	task.delay(3, function()
		relecturePrevue = false
		rafraichir()
	end)
end

-- Les deux classements (10 premiers), depuis le cache (vides tant que la première lecture n'est pas finie)
function Mecenes.classements(): {semaine: {Ligne}, total: {Ligne}}
	if studio and not cache then
		rafraichir() -- en mémoire : immédiat
	end
	local c = cache
	if not c then
		return {semaine = {}, total = {}}
	end
	return {semaine = c.semaine, total = c.total}
end

if not studio then
	task.spawn(function()
		while true do
			rafraichir()
			task.wait(CACHE)
		end
	end)
end

return Mecenes
