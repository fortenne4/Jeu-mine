--!strict
-- Sauvegarde des joueurs (ModuleScript, ServerScriptService › Jeu › Donnees)
-- Une seule clé par joueur dans le DataStore « JeuMine », verrouillée par le serveur qui l'utilise :
-- si le joueur rejoint un autre serveur avant la fin de la sauvegarde, rien n'est dupliqué ni perdu.
--
-- Ce qui est sauvegardé : les Pièces (leaderstats), les pioches achetées, la pioche équipée,
-- le sac de minerais, les objets forgés chez Brom, l'équipement porté et les quêtes de la Guilde (schéma v4),
-- et les minerais déjà minés une fois (« mineraisDecouverts », champ ajouté sans changer de version : absent d'un
-- ancien profil, il est déduit du sac et des objets forgés). Répliqué au client par l'attribut « MineraisDecouverts ».
-- Idem pour « fragments » (carte naine de la grotte −50 m, CarteNaine.lua), répliqué par l'attribut « FragmentsCarte »,
-- pour « poissons » (carnet de pêche : nombre de prises par poisson, PecheGrotte.server.lua), répliqué par l'attribut
-- « CarnetPeche » (« id:n,id:n »), et pour « arene » (meilleure vague de l'arène du temple), attribut « RecordArene ».
-- Les autres scripts ne touchent jamais au DataStore : ils lisent/modifient le profil en mémoire.
--   local Donnees = require(script.Parent.Donnees)
--   local profil = Donnees.attendre(joueur)   -- nil si le joueur est parti avant le chargement
--   profil.pioches.Givre = true
-- Le joueur reçoit l'attribut « DonneesChargees » quand son profil est prêt.
--
-- Studio : active « Enable Studio Access to API Services » (Paramètres du jeu › Sécurité) pour tester
-- la vraie sauvegarde. Sinon le jeu marche quand même, mais rien n'est sauvegardé (message dans la sortie).

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local Forge = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Forge"))
local Panoplies = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Panoplies"))
local SacMineur = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("SacMineur"))
local CouchesMine = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("CouchesMine"))
local PrixMinerais = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("PrixMinerais"))
local OffresRobux = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("OffresRobux"))
local Runes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Runes"))

local CONFIG = {
	STORE = "JeuMine",
	AUTOSAVE = 60, -- secondes entre deux sauvegardes automatiques
	-- un verrou plus vieux que ça vient d'un serveur planté : on le reprend. 11/12 : 150 → 100 s (un serveur vivant le
	-- rafraîchit à chaque autosave, toutes les 60 s ; reprendre le verrou est sûr : l'ancien serveur n'écrit plus dessus)
	VERROU_PERIME = 100,
	ESSAIS_VERROU = 6, -- (plus utilisé depuis le 10/12 : on attend que le verrou expire, voir charger)
	-- séries de tentatives de chargement (DataStore saturé) avant de renvoyer le joueur. 11/12 : 3 → 8 (≈ 2 min, écran de
	-- chargement gardé pendant ce temps) : des joueurs étaient renvoyés après ~35 s, lâchés sans tuto entre-temps
	ESSAIS_CHARGEMENT = 8,
	ESSAIS_LIBERATION = 6, -- 10/12 : nouvelles tentatives (10 s d'écart) pour rendre le verrou si l'écriture au départ échoue
	ESSAIS = 4, -- tentatives en cas d'erreur du DataStore (attente 1, 2, 4 s)
	MONNAIE = "Pièces",
	-- Test dans Studio : pièces données d'office à chaque Play (0 = désactivé).
	-- Cette partie de test n'est alors pas sauvegardée, pour ne pas gonfler la vraie sauvegarde.
	ARGENT_TEST_STUDIO = 5_000_000,
}
-- v5 (refonte de l'économie) : remise à zéro de la progression (pièces, pioches, sac, objets forgés, équipement,
-- quêtes, fragments et marques de quête). Gardés : carnet de pêche, record de l'arène, minerais découverts.
-- L'ancienne progression est archivée telle quelle dans « archive » (jamais lue par le jeu) pour pouvoir la rendre.
local VERSION = 5
local MAX_OBJETS = 200

-- Objet forgé chez Brom (Forge.server.lua) ; couleur en hexadécimal, composition {{idMinerai, quantite}},
-- modele = id ArmuresVoxels / ArmesVoxels (défaut : type), rang = palier de Forge.ECHELLES (nil hors échelle)
export type Objet = {id: string, type: string, modele: string, rang: number?, nom: string, couleur: string, stat: string, valeur: number, composition: {{any}}}

export type Profil = {
	version: number,
	pieces: number,
	pioches: {[string]: boolean},
	equipee: string,
	minerais: {[string]: number},
	objets: {Objet},
	prochainId: number,
	equipement: {[string]: string}, -- emplacement (type d'objet forgé) → id de l'objet porté
	quetes: {[string]: any}, -- Guilde des Mineurs (Quetes.server.lua valide le contenu au chargement)
	mineraisDecouverts: {[string]: boolean}, -- minerais minés au moins une fois (silhouettes du menu des grottes)
	fragments: {[string]: boolean}, -- fragments de la carte naine trouvés dans la grotte −50 m (Partage.CarteNaine)
	poissons: {[string]: number}, -- carnet de pêche : prises par poisson (Partage.Peche)
	arene: number, -- meilleure vague atteinte dans l'arène du temple (0 = jamais)
	inconnus: {minerais: {[any]: any}, objets: {any}, equipement: {[any]: any}},
	boosts: {[string]: number}, -- boosts actifs : genre (« vente ») → fin (os.time) ; Boosts.lua
	quotidien: {dernier: number, serie: number}, -- récompense quotidienne : dernier jour réclamé (jours UTC) et série en cours
	carnet: {saison: number, xp: number, libre: number, dore: number, premium: boolean}, -- carnet saisonnier (Carnet.lua) :
	-- saison, XP gagnée, derniers niveaux récupérés sur la voie libre et la voie dorée, voie dorée achetée
	force: number, -- Force du mineur (Partage › Force) : +1 × multiplicateur de la pioche à chaque coup ; gardée à la renaissance
	renaissances: number, -- renaissances faites (Renaissance.server.lua) : +10 % de ventes chacune
	guide: {[string]: boolean}, -- scènes du guide de découverte déjà vues (Guide.server.lua) : jamais rejouées
	faits: {[string]: number}, -- moments marquants (clé → os.time) : coffre du sanctuaire ouvert, dernière arène (ArenaTemple.lua)
	recus: {string}, -- derniers achats Robux traités (PurchaseId, Robux.server.lua) : jamais deux fois le même
	outils: {[string]: {u: number, n: number}}, -- usure (u : 1 = neuf … 0 = cassé) et niveau d'amélioration (n : 0 à 5)
	-- de chaque pioche (« Pioche:<id> ») et épée forgée (« Epee:<id objet> ») ; UsureOutils.lua
	runes: {reserve: {[string]: number}, portees: {[string]: number}, attente: {string}?, offerte: boolean, tirages: number, tours: {number}},
	-- runes de Balthazar (Runes.server.lua) : réserve (clé « Force_3 » → exemplaires), runes portées (pouvoir → rareté),
	-- tirage payé mais pas encore choisi (3 clés), premier tirage offert déjà pris, nombre de tirages faits
	sacNiveau: number, -- capacité du sac (Partage.SacMineur) ; champ absent d'un ancien profil = niveau 1
	archive: any?, -- progression d'avant la refonte de l'économie (migration v4 → v5), jamais lue par le jeu
}

type Session = {profil: Profil, sauvegarde: boolean, libere: boolean, parti: boolean?}

local Donnees = {}

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore(CONFIG.STORE)
end)

local sessions: {[Player]: Session} = {}
local ecrituresEnCours = 0 -- la fermeture du serveur attend aussi les sauvegardes de départ déjà lancées
local enAttente: {[Player]: {thread}} = {}

local function profilVide(): Profil
	return {version = VERSION, pieces = 0, pioches = {[Pioches.DEPART] = true}, equipee = Pioches.DEPART,
		minerais = {}, objets = {}, prochainId = 1, equipement = {}, quetes = {}, mineraisDecouverts = {}, fragments = {}, poissons = {}, arene = 0, runes = {reserve = {}, portees = {}, attente = nil, offerte = false, tirages = 0, tours = {0, 0, 0, 0}}, sacNiveau = 1, outils = {}, boosts = {}, quotidien = {dernier = 0, serie = 0}, carnet = {saison = 0, xp = 0, libre = 0, dore = 0, premium = false}, force = 0, renaissances = 0, recus = {}, guide = {}, faits = {}, inconnus = {minerais = {}, objets = {}, equipement = {}}}
end

-- MIGRATIONS[v] transforme une sauvegarde de la version v en v + 1
local MIGRATIONS: {[number]: (any) -> any} = {
	[1] = function(b)
		b.minerais, b.objets, b.prochainId = b.minerais or {}, b.objets or {}, b.prochainId or 1
		return b
	end,
	[2] = function(b)
		b.equipement = b.equipement or {}
		return b
	end,
	[3] = function(b)
		b.quetes = b.quetes or {}
		return b
	end,
	[4] = function(b)
		-- refonte de l'économie : nouvelle progression pour tous, l'ancienne est archivée
		local archive = {date = os.time(), pieces = b.pieces, pioches = b.pioches, equipee = b.equipee, minerais = b.minerais,
			objets = b.objets, equipement = b.equipement, quetes = b.quetes, fragments = b.fragments, inconnus = b.inconnus}
		return {pieces = 0, pioches = {}, minerais = {}, objets = {}, prochainId = b.prochainId, equipement = {}, quetes = {},
			fragments = {}, mineraisDecouverts = b.mineraisDecouverts, poissons = b.poissons, arene = b.arene, archive = archive}
	end,
}

-- Entier écrêté dans [0, max] ; nil si ce n'est pas un nombre fini
local function entier(x: any, max: number): number?
	local n = tonumber(x)
	if not n or n ~= n or n == math.huge or n == -math.huge then
		return nil
	end
	return math.clamp(math.floor(n), 0, max)
end

local function lireObjet(o: any): Objet?
	if type(o) ~= "table" or type(o.id) ~= "string" or type(o.nom) ~= "string" or type(o.stat) ~= "string"
		or type(o.couleur) ~= "string" or not Forge.TYPES[o.type] or not entier(o.valeur, 1e6) or type(o.composition) ~= "table" then
		return nil
	end
	local compo = {}
	for _, e in o.composition do
		local q = type(e) == "table" and Forge.MINERAIS[e[1]] and entier(e[2], Forge.QTE_MAX)
		if q then
			table.insert(compo, {e[1], q})
		end
	end
	local modele = if type(o.modele) == "string" and #o.modele > 0 and #o.modele <= 40 then o.modele else o.type
	local palier = Forge.palier(o.type, modele, compo) -- rang (et modèle) déduits : jamais lus tels quels
	if palier then
		modele = palier.modele
	end
	-- 07/12 · équilibrage des armures : la défense d'un casque / plastron / jambières est recalculée depuis sa composition
	-- (Forge.calculer), et celle d'une pièce de panoplie Robux depuis Panoplies ; sinon la valeur sauvegardée est gardée.
	local valeur = entier(o.valeur, 1e6) :: number
	if Forge.TYPES[o.type].stat == "Défense" then
		if #compo > 0 then
			local ok, res = pcall(Forge.calculer, o.type, compo)
			if ok and type(res) == "table" and type(res.valeur) == "number" then
				valeur = res.valeur
			end
		else
			local _, piece = Panoplies.parModele(modele)
			if piece then
				valeur = piece.valeur
			end
		end
	end
	return {id = o.id, type = o.type, modele = modele, rang = palier and palier.rang, nom = o.nom, couleur = o.couleur, stat = o.stat,
		valeur = valeur, composition = compo}
end

-- Nettoie une sauvegarde lue (types, pioches inconnues) : jamais de confiance aveugle
local function lire(brut: any): Profil
	local p = profilVide()
	if type(brut) ~= "table" then
		return p
	end
	local v = tonumber(brut.version) or VERSION
	if v > VERSION then
		error("sauvegarde plus récente (v" .. v .. ") que ce serveur (v" .. VERSION .. ")")
	end
	v = if v == v then math.clamp(math.floor(v), 1, VERSION) else 1
	while v < VERSION do
		local etape = MIGRATIONS[v]
		if not etape then
			error("migration manquante depuis la version " .. v)
		end
		brut = etape(brut)
		v += 1
	end
	p.pieces = math.max(0, math.floor(tonumber(brut.pieces) or 0))
	p.archive = if type(brut.archive) == "table" then brut.archive else nil
	p.sacNiveau = math.clamp(math.floor(tonumber(brut.sacNiveau) or 1), 1, #SacMineur.NIVEAUX)
	if type(brut.boosts) == "table" then
		for genre, fin in brut.boosts do
			if type(genre) == "string" and #genre <= 16 and type(fin) == "number" and fin > os.time() then
				p.boosts[genre] = math.floor(fin)
			end
		end
	end
	if type(brut.quotidien) == "table" then
		p.quotidien = {dernier = math.max(0, math.floor(tonumber(brut.quotidien.dernier) or 0)),
			serie = math.clamp(math.floor(tonumber(brut.quotidien.serie) or 0), 0, 7)}
	end
	p.renaissances = math.clamp(math.floor(tonumber(brut.renaissances) or 0), 0, 100)
	local force = tonumber(brut.force) or 0
	p.force = if force == force then math.clamp(force, 0, 1e15) else 0
	if type(brut.faits) == "table" then
		for cle, t in brut.faits do
			if type(cle) == "string" and #cle <= 24 and type(t) == "number" then
				p.faits[cle] = math.floor(t)
			end
		end
	end
	if type(brut.guide) == "table" then
		for cle, vu in brut.guide do
			if type(cle) == "string" and #cle <= 24 and vu == true then
				p.guide[cle] = true
			end
		end
	end
	if type(brut.recus) == "table" then
		for _, r in brut.recus do
			if type(r) == "string" and #r <= 64 and #p.recus < 100 then
				table.insert(p.recus, r)
			end
		end
	end
	if type(brut.carnet) == "table" then
		local c = brut.carnet
		p.carnet = {saison = math.max(0, math.floor(tonumber(c.saison) or 0)), xp = math.clamp(math.floor(tonumber(c.xp) or 0), 0, 1e6),
			libre = math.clamp(math.floor(tonumber(c.libre) or 0), 0, 100), dore = math.clamp(math.floor(tonumber(c.dore) or 0), 0, 100), premium = c.premium == true}
	end
	if type(brut.runes) == "table" then
		local b = brut.runes
		if type(b.reserve) == "table" then
			for cle, n in b.reserve do
				local q = entier(n, Runes.MAX)
				if Runes.lire(cle) and q and q > 0 then
					p.runes.reserve[cle] = q
				end
			end
		end
		if type(b.portees) == "table" then
			for pouvoir, rarete in b.portees do
				if type(pouvoir) == "string" and type(rarete) == "number" and Runes.clePortee(pouvoir, rarete) then
					p.runes.portees[pouvoir] = rarete
				end
			end
		end
		if type(b.attente) == "table" and #b.attente == 3 and Runes.lire(b.attente[1]) and Runes.lire(b.attente[2]) and Runes.lire(b.attente[3]) then
			p.runes.attente = {b.attente[1], b.attente[2], b.attente[3]}
		end
		p.runes.offerte = b.offerte == true
		p.runes.tirages = entier(b.tirages, 1e9) or 0
		if type(b.tours) == "table" then -- tours gratuits achetés en boutique, un compteur par tirage (16/12)
			for i = 1, 4 do
				p.runes.tours[i] = entier(b.tours[i], 1e6) or 0
			end
		end
	end
	if type(brut.outils) == "table" then
		local n = 0
		for cle, e in brut.outils do
			if type(cle) == "string" and #cle <= 48 and type(e) == "table" and n < 250 then
				p.outils[cle] = {u = math.clamp(tonumber(e.u) or 1, 0, 1), n = math.clamp(math.floor(tonumber(e.n) or 0), 0, 5)}
				n += 1
			end
		end
	end
	if type(brut.pioches) == "table" then
		for id, possede in brut.pioches do
			if possede == true and Pioches.get(id) then
				p.pioches[id] = true
			end
		end
	end
	if Pioches.get(brut.equipee) and p.pioches[brut.equipee] then
		p.equipee = brut.equipee
	end
	-- 08/12 : la Force ouvre les couches. Profil d'avant la Force (champ absent) : on lui donne la Force de la couche que
	-- sa meilleure pioche ouvrait, pour qu'il ne se retrouve pas bloqué plus haut qu'avant.
	if brut.force == nil then
		local palier = 1
		for id in p.pioches do
			palier = math.max(palier, CouchesMine.palierPioche(id))
		end
		p.force = math.max(p.force, CouchesMine.forceRequise(palier))
	end
	-- Minerais / objets inconnus de ce serveur : gardés tels quels dans « inconnus » et réécrits (jamais supprimés)
	local inconnus = type(brut.inconnus) == "table" and brut.inconnus or {}
	for _, source in {inconnus.minerais, brut.minerais} do
		if type(source) ~= "table" then
			continue
		end
		for id, n in source do
			local q = entier(n, 1e9)
			if Forge.MINERAIS[id] and q then
				if q > 0 then
					p.minerais[id] = math.min((p.minerais[id] or 0) + q, 1e9)
				end
			else
				p.inconnus.minerais[id] = n
			end
		end
	end
	for _, source in {inconnus.objets, brut.objets} do
		if type(source) ~= "table" then
			continue
		end
		for _, o in source do
			local objet = lireObjet(o)
			if objet and #p.objets < MAX_OBJETS then
				table.insert(p.objets, objet)
			else
				table.insert(p.inconnus.objets, o)
			end
		end
	end
	p.quetes = if type(brut.quetes) == "table" then brut.quetes else {}
	-- Minerais découverts : lus tels quels (ids texte courts, y compris inconnus de ce serveur), puis complétés par
	-- ce que le joueur possède ou a forgé (migration douce des anciens profils, sans changer de version)
	if type(brut.mineraisDecouverts) == "table" then
		local n = 0
		for id, v in brut.mineraisDecouverts do
			-- pas de virgule : l'attribut « MineraisDecouverts » sépare les ids par des virgules
			if v == true and type(id) == "string" and #id <= 40 and not id:find(",", 1, true) and n < 64 then
				p.mineraisDecouverts[id] = true
				n += 1
			end
		end
	end
	-- Fragments de la carte naine (champ ajouté sans changer de version : absent d'un ancien profil = aucun)
	if type(brut.fragments) == "table" then
		local n = 0
		for id, v in brut.fragments do
			if v == true and type(id) == "string" and #id <= 12 and not id:find(",", 1, true) and n < 32 then
				p.fragments[id] = true
				n += 1
			end
		end
	end
	-- Carnet de pêche et record de l'arène (mêmes règles : champs absents d'un ancien profil = vides)
	if type(brut.poissons) == "table" then
		local n = 0
		for id, v in brut.poissons do
			if type(id) == "string" and #id <= 16 and not id:find("[,:]") and type(v) == "number" and v >= 1 and n < 32 then
				p.poissons[id] = math.min(math.floor(v), 1e6)
				n += 1
			end
		end
	end
	if type(brut.arene) == "number" and brut.arene == brut.arene then
		p.arene = math.clamp(math.floor(brut.arene), 0, 1000)
	end
	for id in p.minerais do
		p.mineraisDecouverts[id] = true
	end
	for _, o in p.objets do
		for _, e in o.composition do
			p.mineraisDecouverts[e[1]] = true
		end
	end
	p.prochainId = math.max(entier(brut.prochainId, 1e12) or 1, #p.objets + 1)
	-- Équipement : l'objet doit exister et être du bon type, sinon gardé dans « inconnus »
	for _, source in {brut.equipement, inconnus.equipement} do
		if type(source) ~= "table" then
			continue
		end
		for slot, id in source do
			if p.equipement[slot] ~= nil then
				continue
			elseif Donnees.objetDeType(p, id, slot) then
				p.equipement[slot] = id
			else
				p.inconnus.equipement[slot] = id
			end
		end
	end
	return p
end

-- Ce qui est écrit dans le DataStore
local function serialiser(p: Profil, verrou: any): any
	local pioches = {}
	for id in p.pioches do
		pioches[id] = true
	end
	return {version = VERSION, pieces = p.pieces, pioches = pioches, equipee = p.equipee,
		minerais = table.clone(p.minerais), objets = table.clone(p.objets), prochainId = p.prochainId,
		equipement = table.clone(p.equipement),
		runes = {reserve = table.clone(p.runes.reserve), portees = table.clone(p.runes.portees), attente = p.runes.attente, offerte = p.runes.offerte, tirages = p.runes.tirages, tours = table.clone(p.runes.tours)},
		quetes = table.clone(p.quetes), mineraisDecouverts = table.clone(p.mineraisDecouverts), fragments = table.clone(p.fragments), poissons = table.clone(p.poissons), arene = p.arene, verrou = verrou, archive = p.archive, sacNiveau = p.sacNiveau, outils = table.clone(p.outils), boosts = table.clone(p.boosts), quotidien = table.clone(p.quotidien), carnet = table.clone(p.carnet), force = math.floor(p.force * 10) / 10, renaissances = p.renaissances, recus = table.clone(p.recus), guide = table.clone(p.guide), faits = table.clone(p.faits),
		inconnus = if next(p.inconnus.minerais) or #p.inconnus.objets > 0 or next(p.inconnus.equipement) then p.inconnus else nil}
end

-- arret() vrai : on cesse les relances (ex. session libérée entre-temps)
local function avecEssais<T>(fn: () -> T, arret: (() -> boolean)?): (boolean, any)
	local attente = 1
	local erreur: any = nil
	for essai = 1, CONFIG.ESSAIS do
		if essai > 1 and arret and arret() then
			return false, "abandon : session libérée"
		end
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		erreur = res
		warn(string.format("[Donnees] essai %d/%d échoué : %s", essai, CONFIG.ESSAIS, tostring(res)))
		if essai < CONFIG.ESSAIS then
			task.wait(attente)
			attente *= 2
		end
	end
	return false, erreur
end

local function cle(joueur: Player): string
	return "joueur_" .. joueur.UserId
end

local function compteur(joueur: Player): IntValue
	local stats = joueur:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = joueur
	end
	local v = (stats :: Instance):FindFirstChild(CONFIG.MONNAIE)
	if not (v and v:IsA("IntValue")) then
		v = Instance.new("IntValue")
		v.Name = CONFIG.MONNAIE
		v.Parent = stats
	end
	return v :: IntValue
end

-- Le profil en mémoire reprend l'état du jeu (pièces, pioche équipée) juste avant d'écrire
local function synchroniser(joueur: Player, s: Session)
	s.profil.pieces = math.max(0, compteur(joueur).Value)
	local equipee = joueur:GetAttribute("Pioche")
	if type(equipee) == "string" and s.profil.pioches[equipee] then
		s.profil.equipee = equipee
	end
end

-- ===== Chargement : prend le verrou dans la même écriture atomique =====
local function charger(joueur: Player): (Profil?, string?)
	if not store then
		return nil, "DataStore indisponible"
	end
	local ds = store :: DataStore
	if RunService:IsStudio() and CONFIG.ARGENT_TEST_STUDIO > 0 then
		-- Test dans Studio : lecture seule (ni verrou ni écriture) ; la partie de test n'est jamais sauvegardée,
		-- et une migration (ex. v4 → v5) ne touche pas la vraie sauvegarde tant que la version n'est pas publiée
		local ok, ancien = avecEssais(function()
			return ds:GetAsync(cle(joueur))
		end)
		if not ok then
			return nil, tostring(ancien)
		end
		return lire(ancien), nil
	end
	-- 10/12 : si un autre serveur garde le profil (partie précédente pas encore sauvegardée, serveur planté),
	-- on attend que son verrou soit rendu ou expire (VERROU_PERIME) au lieu de renvoyer le joueur après 30 s.
	local debutAttente = os.clock()
	while os.clock() - debutAttente < CONFIG.VERROU_PERIME + 10 do
		local verrouAilleurs = false
		local ageVerrou = 0
		local profil: Profil? = nil
		local erreurLecture: string? = nil
		local ok, err = avecEssais(function()
			return ds:UpdateAsync(cle(joueur), function(ancien: any)
				verrouAilleurs = false
				erreurLecture = nil
				local verrou = type(ancien) == "table" and ancien.verrou
				if type(verrou) == "table" and verrou.serveur ~= game.JobId
					and os.time() - (tonumber(verrou.t) or 0) < CONFIG.VERROU_PERIME then
					verrouAilleurs = true
					ageVerrou = os.time() - (tonumber(verrou.t) or 0)
					return nil -- un autre serveur sauvegarde encore : on n'écrit rien
				end
				-- 11/12 : une sauvegarde illisible n'est jamais réécrite, et l'erreur exacte est notée (console serveur)
				local lu: Profil? = nil
				local ecrit: any = nil
				local okLecture, msg = pcall(function()
					local p = lire(ancien)
					ecrit = serialiser(p, {serveur = game.JobId, t = os.time()})
					lu = p
				end)
				if not okLecture then
					erreurLecture = "lecture : " .. tostring(msg)
					return nil
				end
				profil = lu
				return ecrit
			end)
		end)
		if not ok then
			return nil, tostring(err)
		end
		if erreurLecture then
			return nil, erreurLecture
		end
		if not verrouAilleurs and profil then
			return profil, nil
		end
		if not joueur.Parent then
			return nil, "parti"
		end
		joueur:SetAttribute("AttenteSauvegarde", true) -- l'écran de chargement peut l'afficher
		-- réessayer bientôt (le verrou peut être rendu d'un instant à l'autre), au plus tard quand il expire
		task.wait(math.clamp(CONFIG.VERROU_PERIME - ageVerrou + 1, 2, 8))
	end
	return nil, "verrou"
end

-- ===== Écriture (autosave, départ, fermeture) =====
local function sauvegarder(joueur: Player, liberer: boolean): boolean
	local s = sessions[joueur]
	if not s or not s.sauvegarde or s.libere or not store then
		return true
	end
	if s.parti and not liberer then
		return true -- joueur parti : seule la libération du verrou écrit encore
	end
	if liberer then
		s.libere = true -- une seule libération, même si départ et fermeture arrivent ensemble
	end
	synchroniser(joueur, s)
	local p = s.profil
	local ds = store :: DataStore
	ecrituresEnCours += 1
	local ok, err = avecEssais(function()
		return ds:UpdateAsync(cle(joueur), function(ancien: any)
			local verrou = type(ancien) == "table" and ancien.verrou
			if type(verrou) == "table" and verrou.serveur ~= game.JobId then
				return nil -- le profil a été repris ailleurs : ne pas l'écraser
			end
			if s.libere and not liberer then
				return nil -- autosave tardive après la libération : ne pas reposer le verrou
			end
			return serialiser(p, if liberer then nil else {serveur = game.JobId, t = os.time()})
		end)
	end, if liberer then nil else function()
		return s.libere
	end)
	ecrituresEnCours -= 1
	if not ok then
		warn("[Donnees] Sauvegarde ratée pour " .. joueur.Name .. " : " .. tostring(err))
	end
	return ok
end

-- ===== API =====
function Donnees.profil(joueur: Player): Profil?
	local s = sessions[joueur]
	return s and s.profil
end

Donnees.MAX_OBJETS = MAX_OBJETS

-- Vrai si le profil possède l'objet `id` et qu'il est du type `typeObjet`
function Donnees.objetDeType(p: Profil, id: any, typeObjet: any): boolean
	if type(id) ~= "string" or type(typeObjet) ~= "string" then
		return false
	end
	for _, o in p.objets do
		if o.id == id then
			return o.type == typeObjet
		end
	end
	return false
end

-- Changement du sac / des objets : les écouteurs (Sac.server) sont prévenus une fois par image au plus
local ecouteurs: {(Player) -> ()} = {}
local prevenus: {[Player]: boolean} = {}
function Donnees.surChangement(fn: (Player) -> ())
	table.insert(ecouteurs, fn)
end
function Donnees.notifier(joueur: Player)
	if prevenus[joueur] then
		return
	end
	prevenus[joueur] = true
	task.defer(function()
		prevenus[joueur] = nil
		if sessions[joueur] then
			for _, fn in ecouteurs do
				task.spawn(fn, joueur)
			end
		end
	end)
end

-- Ajoute (ou retire si n < 0) des minerais au sac du joueur ; renvoie false si le profil n'est pas prêt
-- Capacité du sac (Partage.SacMineur) → attributs joueur « SacTotal », « SacCapacite », « SacNiveau »
-- Capacité réelle du sac : niveau acheté, + rune de Bourse (Runes.server.lua), ×1,5 avec le passe « Grand sac » (attribut « PassGrandSac », Robux.server.lua)
function Donnees.capaciteSac(joueur: Player, p: Profil): number
	local c = math.floor(SacMineur.capacite(p.sacNiveau) * (1 + Runes.bonus(joueur, "Bourse") / 100))
	return if joueur:GetAttribute("PassGrandSac") == true then math.floor(c * OffresRobux.MULT_SAC) else c
end

-- Place libre dans le sac (0 si le profil n'est pas chargé). PiocheBraise : un minerai ne casse pas sans place.
function Donnees.placeSac(joueur: Player): number
	local p = Donnees.profil(joueur)
	if not p then
		return 0
	end
	return math.max(0, Donnees.capaciteSac(joueur, p) - SacMineur.total(p.minerais))
end

function Donnees.publierSac(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then
		return
	end
	joueur:SetAttribute("SacTotal", SacMineur.total(p.minerais))
	joueur:SetAttribute("SacCapacite", Donnees.capaciteSac(joueur, p))
	joueur:SetAttribute("SacNiveau", p.sacNiveau)
	-- Barre « Prochaine pioche » (ObjectifPioche.client) : valeur du sac au prix de base (le client ajoute les bonus de
	-- vente) et prochaine pioche à acheter chez Liesel (nil quand on a la Légende)
	local valeur = 0
	for id, n in p.minerais do
		valeur += n * (PrixMinerais.get(id) or 0)
	end
	joueur:SetAttribute("SacValeur", valeur)
	local suivante = Pioches.LISTE[Pioches.meilleurRang(p.pioches, p.equipee) + 1]
	joueur:SetAttribute("PiocheSuivante", if suivante then suivante.id else nil)
end

-- Minerai miné qui arrive au sac : message de ramassage chez le mineur (« +2 Rubis · ÉPIQUE », Ramassage.client) ;
-- Mythique et Divin : annonce à tout le serveur (au plus une toutes les ANNONCE_ATTENTE s par joueur).
local ANNONCE_ATTENTE = 30
local mineraiRecu = Instance.new("RemoteEvent")
mineraiRecu.Name = "MineraiRecu"
mineraiRecu.Parent = ReplicatedStorage
local trouvailleRare = Instance.new("RemoteEvent")
trouvailleRare.Name = "TrouvailleRare"
trouvailleRare.Parent = ReplicatedStorage
local derniereAnnonce: {[Player]: number} = {}
Players.PlayerRemoving:Connect(function(joueur) derniereAnnonce[joueur] = nil end)

local function annoncerMinerai(joueur: Player, id: string, n: number)
	mineraiRecu:FireClient(joueur, id, n)
	local _, rang = PrixMinerais.rarete(id)
	if rang >= 6 and os.clock() - (derniereAnnonce[joueur] or -math.huge) >= ANNONCE_ATTENTE then
		derniereAnnonce[joueur] = os.clock()
		trouvailleRare:FireAllClients(joueur.DisplayName, id, joueur:GetAttribute("ProfondeurMine"))
	end
end

-- horsLimite : récompense (coffre, boss, test Studio) qui peut dépasser la capacité du sac. Sinon (minage), un ajout
-- est réduit à la place restante ; sac déjà plein → rien n'est ajouté, renvoie false et l'attribut « SacPlein »
-- (os.clock) prévient le client (SacCapacite.client).
function Donnees.ajouterMinerai(joueur: Player, id: string, n: number, horsLimite: boolean?): boolean
	local p = Donnees.profil(joueur)
	if not p or not Forge.MINERAIS[id] then
		return false
	end
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then
		return false
	end
	if n > 0 and not horsLimite then
		local place = Donnees.capaciteSac(joueur, p) - SacMineur.total(p.minerais)
		if place <= 0 then
			joueur:SetAttribute("SacPlein", os.clock())
			return false
		end
		n = math.min(n, place)
	end
	local q = math.clamp((p.minerais[id] or 0) + math.floor(n), 0, 1e9)
	p.minerais[id] = if q > 0 then q else nil
	Donnees.notifier(joueur)
	Donnees.publierSac(joueur)
	if n >= 1 and not horsLimite then
		annoncerMinerai(joueur, id, math.floor(n))
	end
	return true
end

-- Minerais découverts → attribut joueur « MineraisDecouverts » (ids triés, séparés par des virgules)
local function publierDecouverts(joueur: Player, p: Profil)
	local ids = {}
	for id in p.mineraisDecouverts do
		table.insert(ids, id)
	end
	table.sort(ids)
	joueur:SetAttribute("MineraisDecouverts", table.concat(ids, ","))
end

-- Le joueur a miné ce minerai (n'importe où) : il devient « découvert ». Renvoie vrai si c'est une première fois.
-- Appelé par le serveur seulement (Minerais.server, sur MineraiCasse) : le client ne peut rien y écrire.
function Donnees.decouvrirMinerai(joueur: Player, id: string): boolean
	local p = Donnees.profil(joueur)
	if not p or type(id) ~= "string" or not Forge.MINERAIS[id] or p.mineraisDecouverts[id] then
		return false
	end
	p.mineraisDecouverts[id] = true
	publierDecouverts(joueur, p)
	return true
end

-- Fragments de carte → attribut joueur « FragmentsCarte » (ids triés, séparés par des virgules)
local function publierFragments(joueur: Player, p: Profil)
	local ids = {}
	for id in p.fragments do
		table.insert(ids, id)
	end
	table.sort(ids)
	joueur:SetAttribute("FragmentsCarte", table.concat(ids, ","))
end

-- Le joueur trouve un fragment de la carte naine (serveur seulement : CarteNaine.lua). Vrai si c'est nouveau.
function Donnees.ajouterFragment(joueur: Player, id: string): boolean
	local p = Donnees.profil(joueur)
	if not p or type(id) ~= "string" or #id > 12 or id:find(",", 1, true) or p.fragments[id] then
		return false
	end
	p.fragments[id] = true
	publierFragments(joueur, p)
	Donnees.notifier(joueur)
	return true
end

-- Carnet de pêche → attribut « CarnetPeche » (« id:n,id:n », trié) ; record de l'arène → attribut « RecordArene »
local function publierPeche(joueur: Player, p: Profil)
	local t = {}
	for id, n in p.poissons do
		table.insert(t, id .. ":" .. n)
	end
	table.sort(t)
	joueur:SetAttribute("CarnetPeche", table.concat(t, ","))
	joueur:SetAttribute("RecordArene", p.arene)
end

-- Une prise de plus pour ce poisson (PecheGrotte.server.lua). Renvoie le nombre de prises (1 = nouveau).
function Donnees.ajouterPoisson(joueur: Player, id: string): number
	local p = Donnees.profil(joueur)
	if not p or type(id) ~= "string" or #id > 16 or id:find("[,:]") then
		return 0
	end
	p.poissons[id] = (p.poissons[id] or 0) + 1
	publierPeche(joueur, p)
	Donnees.notifier(joueur)
	return p.poissons[id]
end

-- Moments marquants sauvegardés (coffre unique, recharge de l'arène) : os.time du moment, nil si jamais
function Donnees.fait(joueur: Player, cle: string): number?
	local p = Donnees.profil(joueur)
	return p and p.faits[cle]
end

function Donnees.marquerFait(joueur: Player, cle: string)
	local p = Donnees.profil(joueur)
	if p and #cle <= 24 then
		p.faits[cle] = os.time()
		Donnees.notifier(joueur)
	end
end

-- Valeur libre sous une clé de « faits » (record de profondeur, chronos de descente : RemonterMine.server)
function Donnees.noterFait(joueur: Player, cle: string, valeur: number)
	local p = Donnees.profil(joueur)
	if p and #cle <= 24 then
		p.faits[cle] = valeur
		Donnees.notifier(joueur)
	end
end

-- Vague atteinte dans l'arène (ArenaTemple.lua). Vrai si c'est un nouveau record.
function Donnees.recordArene(joueur: Player, vague: number): boolean
	local p = Donnees.profil(joueur)
	if not p or type(vague) ~= "number" or vague <= p.arene then
		return false
	end
	p.arene = math.clamp(math.floor(vague), 0, 1000)
	publierPeche(joueur, p)
	Donnees.notifier(joueur)
	return true
end

-- Sauvegarde tout de suite (achat Robux) ; vrai si c'est écrit, ou s'il n'y a rien à écrire (partie de test Studio)
-- Force du mineur (PiocheBraise.server, à chaque coup validé) ; publiée en attribut « Force » pour le HUD
function Donnees.ajouterForce(joueur: Player, n: number)
	local p = Donnees.profil(joueur)
	if not p or not (n > 0) then return end
	p.force = math.min(1e15, (p.force or 0) + n)
	joueur:SetAttribute("Force", p.force)
end

function Donnees.sauvegarderMaintenant(joueur: Player): boolean
	return sauvegarder(joueur, false)
end

-- Vrai si la session de ce joueur écrit dans le DataStore (faux en partie de test Studio)
function Donnees.estSauvegarde(joueur: Player): boolean
	local s = sessions[joueur]
	return s ~= nil and s.sauvegarde and not s.libere
end

-- Attend que le profil soit chargé (nil si le joueur part ou si le chargement échoue)
function Donnees.attendre(joueur: Player): Profil?
	if sessions[joueur] then
		return sessions[joueur].profil
	end
	if not joueur.Parent then
		return nil
	end
	enAttente[joueur] = enAttente[joueur] or {}
	table.insert(enAttente[joueur], coroutine.running())
	coroutine.yield()
	local s = sessions[joueur]
	return s and s.profil
end

local function reveiller(joueur: Player)
	local liste = enAttente[joueur]
	enAttente[joueur] = nil
	for _, th in liste or {} do
		task.spawn(th)
	end
end

-- ===== Cycle de vie =====
local function surJoueur(joueur: Player)
	local profil, erreur = charger(joueur)
	-- 10/12 : DataStore saturé (beaucoup de joueurs d'un coup, ex. après une mise à jour) : on réessaie encore un peu
	-- avant de renvoyer le joueur (charger a déjà fait 4 essais en ~7 s)
	-- 11/12 : pendant ces essais, l'écran de chargement reste affiché (attribut « AttenteSauvegarde ») : le joueur n'est
	-- plus lâché dans le jeu sans sauvegarde ni tuto. Attente croissante (5, 10, 15 s…) : ≈ 2 min en tout.
	-- Sauvegarde illisible (erreur « lecture : … ») : réessayer ne changerait rien, on s'arrête tout de suite.
	local serie = 1
	while not profil and erreur ~= "verrou" and erreur ~= "parti" and joueur.Parent and not RunService:IsStudio()
		and serie < CONFIG.ESSAIS_CHARGEMENT and not string.find(tostring(erreur), "^lecture : ") do
		serie += 1
		warn(string.format("[Donnees] chargement de %s raté (%s), nouvelle série %d/%d", joueur.Name, tostring(erreur),
			serie, CONFIG.ESSAIS_CHARGEMENT))
		joueur:SetAttribute("AttenteSauvegarde", true)
		task.wait(math.min(15, 5 * (serie - 1)))
		profil, erreur = charger(joueur)
	end
	if not profil and erreur ~= "parti" then
		warn(string.format("[Donnees] %s renvoyé : chargement impossible (%s)", joueur.Name, tostring(erreur)))
	end
	if not joueur.Parent then
		-- parti pendant le chargement : on rend le verrou tout de suite (rien à rendre en test Studio : lecture seule)
		if profil and not (RunService:IsStudio() and CONFIG.ARGENT_TEST_STUDIO > 0) then
			-- on remet d'abord le compteur à la valeur chargée, sinon la sauvegarde écrirait 0 pièce
			compteur(joueur).Value = profil.pieces
			joueur:SetAttribute("Pioche", profil.equipee)
			sessions[joueur] = {profil = profil, sauvegarde = true, libere = false}
			sauvegarder(joueur, true)
			sessions[joueur] = nil
		end
		reveiller(joueur)
		return
	end
	local sauvegarde = true
	if not profil then
		if erreur == "verrou" then
			joueur:Kick("Ta partie précédente est encore en train de se sauvegarder. Reviens dans une minute !")
			reveiller(joueur)
			return
		elseif RunService:IsStudio() then
			-- Studio sans accès aux API : on joue, mais sans rien écrire (pour ne jamais écraser une vraie sauvegarde)
			warn("[Donnees] Pas de sauvegarde en Studio (" .. tostring(erreur) .. "). Active l'accès aux API pour la tester.")
			profil = profilVide()
			sauvegarde = false
		else
			-- Ne JAMAIS jouer avec un profil vide : sa sauvegarde écraserait la vraie
			joueur:Kick("Impossible de charger ta sauvegarde. Reviens dans un instant !")
			reveiller(joueur)
			return
		end
	end
	local p = profil :: Profil
	sessions[joueur] = {profil = p, sauvegarde = sauvegarde, libere = false}
	compteur(joueur).Value = p.pieces
	joueur:SetAttribute("Pioche", p.equipee)
	joueur:SetAttribute("Force", p.force)
	publierDecouverts(joueur, p)
	publierFragments(joueur, p)
	publierPeche(joueur, p)
	Donnees.publierSac(joueur)

	if RunService:IsStudio() and CONFIG.ARGENT_TEST_STUDIO > 0 then
		-- Profil lu sans verrou (charger) : la partie de test ne sauvegarde jamais rien
		local s = sessions[joueur]
		s.sauvegarde = false
		compteur(joueur).Value = CONFIG.ARGENT_TEST_STUDIO
		print(string.format("[Donnees] Test Studio : %d %s pour %s (partie non sauvegardée)",
			CONFIG.ARGENT_TEST_STUDIO, CONFIG.MONNAIE, joueur.Name))
	end

	joueur:SetAttribute("DonneesChargees", true)
	reveiller(joueur)

	-- Autosave décalée selon le joueur pour ne pas tout écrire au même moment
	task.spawn(function()
		task.wait(joueur.UserId % CONFIG.AUTOSAVE)
		while sessions[joueur] and not sessions[joueur].libere do
			sauvegarder(joueur, false)
			task.wait(CONFIG.AUTOSAVE)
		end
	end)
end

Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	task.spawn(surJoueur, j)
end

Players.PlayerRemoving:Connect(function(joueur)
	local s = sessions[joueur]
	if s then
		s.parti = true
		local ok = sauvegarder(joueur, true)
		-- 10/12 : écriture ratée = verrou resté posé → le joueur serait bloqué ~2 min en revenant. On réessaie.
		local essai = 0
		while not ok and essai < CONFIG.ESSAIS_LIBERATION do
			essai += 1
			task.wait(10)
			s.libere = false
			ok = sauvegarder(joueur, true)
		end
		sessions[joueur] = nil
	end
	reveiller(joueur)
end)

game:BindToClose(function()
	for joueur in sessions do
		task.spawn(sauvegarder, joueur, true)
	end
	local debut = os.clock()
	while ecrituresEnCours > 0 and os.clock() - debut < 25 do
		task.wait(0.1)
	end
end)

return Donnees
