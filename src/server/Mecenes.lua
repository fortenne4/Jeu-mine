--!strict
-- Mécènes · MODULE SERVEUR (05/12, offres collectives, phase 1 du plan de monétisation)
-- Chaque achat Robux (passe ou produit) ajoute son prix au total du joueur : profil.faits.robux (cumul à vie, servira au
-- rang de mécène) et deux classements globaux (OrderedDataStore) : la semaine en cours (du lundi 0 h UTC) et depuis
-- toujours. Classements lus par la boutique (Robux.server, action « etat ») avec 60 s de cache.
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
	cache = nil
	if studio then
		memoire.semaine[id] = (memoire.semaine[id] or 0) + robux
		memoire.total[id] = (memoire.total[id] or 0) + robux
		return
	end
	task.spawn(function()
		for _, nom in {"MecenesSemaine" .. semaine(), "MecenesTotal"} do
			local s = store(nom)
			if s then
				local ok, err = pcall(s.IncrementAsync, s, tostring(id), robux)
				if not ok then warn("[Mecenes] " .. nom .. " : " .. tostring(err)) end
			end
		end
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

-- Les deux classements (10 premiers), mis en cache 60 s
function Mecenes.classements(): {semaine: {Ligne}, total: {Ligne}}
	local c = cache
	if c and os.clock() - c.t < CACHE then
		return {semaine = c.semaine, total = c.total}
	end
	local nouveau = {t = os.clock(), semaine = lire("MecenesSemaine" .. semaine(), memoire.semaine), total = lire("MecenesTotal", memoire.total)}
	cache = nouveau
	return {semaine = nouveau.semaine, total = nouveau.total}
end

return Mecenes
