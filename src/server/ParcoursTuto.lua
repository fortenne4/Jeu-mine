--!strict
-- Tutoriel principal · MODULE SERVEUR (refonte du 08/12 ; étapes et minerais : Partage › TutoParcours)
-- Le serveur fait foi : l'étape est sauvegardée dans le profil (profil.faits.tuto, champ existant), elle n'avance que
-- quand le serveur a constaté l'action (scène vue, minerai cassé, arrivée au village, minerais vendus, Silex achetée,
-- minerais cassés avec elle, épée forgée, épée équipée). Ordre : TutoParcours.SUITE (11/12). Une reconnexion reprend à la même étape ; aucune ne peut être sautée par le client.
--
-- Qui suit le tuto : un profil neuf (ou sans progression : pioche de départ seule, aucun objet forgé, aucune renaissance,
-- ni « tutoFini » / « tutoPasse » / « tutoSilexAchetee » de l'ancien tuto). Les autres ne le voient jamais.
--
-- Branché sur : MinePrivee (minerais du tuto, hook mineraisTuto), PiocheBraise (événement MineraiCasse),
-- Forge.server (ParcoursTuto.forgerEpee), Marchand.server (ParcoursTuto.etape / surVente), Sac.server (équipement lu
-- dans le profil). Démarré par Tutoriel.server.lua.
--
-- Filets de sécurité (jamais bloqué) : charbon manquant à l'étape forge → complété ; épée du tuto disparue → reforgée ;
-- plus rien à vendre à l'étape vente → les minerais du tuto sont rendus ; pas assez de pièces pour la Silex après la
-- vente → Gaspard complète (une seule fois, « prime ») ; pièces dépensées ailleurs ensuite → l'achat est sauté.
-- Un joueur arrêté en plein ancien tuto (forge avant vente) continue : chaque étape renvoie à ce qu'il n'a pas encore fait.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local TutoParcours = require(Partage:WaitForChild("TutoParcours"))
local Pioches = require(Partage:WaitForChild("Pioches"))
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local MineraisModeles = require(Partage:WaitForChild("MineraisModeles"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local MinePrivee = require(ServerStorage:WaitForChild("Monde"):WaitForChild("MinePrivee"))

local ParcoursTuto = {}

local NUM = TutoParcours.NUMERO
local RANG = TutoParcours.RANG
local PAS = 0.5 -- période de la boucle de vérification
-- Studio seulement, partie de test non sauvegardée : vrai = le tuto recommence à chaque Play (pour l'essayer).
-- Aucun effet dans le vrai jeu. Remettre à false quand on n'en a plus besoin.
local TEST_STUDIO = false
-- Studio seulement : vrai = pas de tuto du tout (ni cinématique d'arrivée), pour tester le reste plus vite.
-- Le profil n'est pas modifié : remis à false, le tuto reprend où il en était. Aucun effet dans le vrai jeu.
local SANS_TUTO_STUDIO = false
local sansTuto = SANS_TUTO_STUDIO and game:GetService("RunService"):IsStudio()

-- ================= Lecture / écriture de l'état =================
local function numero(p: Donnees.Profil): number?
	local n = p.faits.tuto
	return if type(n) == "number" and TutoParcours.ETAPES[n] then n else nil
end

-- Étape en cours (« intro » … « equiper »), ou nil si le joueur ne suit pas (ou plus) le tuto
function ParcoursTuto.etape(joueur: Player): string?
	local p = Donnees.profil(joueur)
	local n = p and numero(p)
	if sansTuto or not n or n == TutoParcours.FINI then return nil end
	return TutoParcours.ETAPES[n]
end

local function masque(p: Donnees.Profil): number
	-- % : les anciens profils ont jusqu'à 7 bits (7 minerais avant le 11/12)
	return math.max(0, math.floor(tonumber(p.faits.tutoMin) or 0)) % (TutoParcours.TOUS + 1)
end

local function publierGuide(joueur: Player, p: Donnees.Profil)
	local cles = {}
	for cle in p.guide do
		table.insert(cles, cle)
	end
	table.sort(cles)
	joueur:SetAttribute("GuideVu", table.concat(cles, ","))
end

-- Personnage vivant : sa racine (sinon nil)
local function vivant(joueur: Player): BasePart?
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if humain and humain.Health > 0 and racine and racine:IsA("BasePart") then return racine end
	return nil
end

-- ================= Objectifs débutant (10/12) =================
-- Chaîne qui prend le relais du tuto (Partage › TutoParcours.OBJECTIFS) : achète la Silex, la Cuivre, descends à -20 m,
-- trouve un nouveau minerai, va voir Margot. Seulement pour ceux qui ont fini CE tuto (profil.faits.tuto == FINI).
-- Progression : profil.faits.objDeb (numéro en cours, OBJ_FIN = fini) ; faits.objDebMin = minerais découverts au début
-- de l'objectif « minerai ». Chaque objectif rempli rapporte ses pièces une seule fois (le numéro ne fait qu'avancer).
local OBJ = TutoParcours.OBJECTIFS
local OBJ_FIN = TutoParcours.OBJ_FIN

-- 11/12 : l'objectif « grotte » a pris le n° 6, qui voulait dire « chaîne finie ». Un 6 écrit avant (sans objDebV) reste
-- « fini » : ceux qui avaient refusé ou fini la chaîne ne la voient pas revenir.
-- 12/12 (objDebV 3) : « cuivre » et « margot » échangés (4 et 5). Un 5 écrit avant voulait dire « Cuivre à acheter » :
-- il redevient 4 (Margot sera redemandée après, sans dommage) ; les autres numéros gardent leur sens.
local ANCIEN_FIN = 6
local function numeroObjectif(p: Donnees.Profil): number?
	local n = p.faits.objDeb
	local v = (p.faits :: any).objDebV
	if n == ANCIEN_FIN and not v then n = OBJ_FIN end
	if n == 5 and (tonumber(v) or 0) < 3 then n = 4 end
	return if type(n) == "number" and n >= 1 and n <= OBJ_FIN then math.floor(n) else nil
end

local rangPioche: {[string]: number} = {}
for i, def in Pioches.LISTE do
	rangPioche[def.id] = i
end

local function nbDecouverts(p: Donnees.Profil): number
	local n = 0
	for _ in p.mineraisDecouverts do
		n += 1
	end
	return n
end
local NB_MINERAIS_JEU = 0
for _ in PrixMinerais.PRIX do
	NB_MINERAIS_JEU += 1
end

-- Margot (PNJ de la taverne, attribut Service = « Taverne ») : modèle retrouvé dans la carte, cherché au plus toutes les 10 s
local margot: Model? = nil
local derniereRechercheMargot = -math.huge
local function positionMargot(): Vector3?
	local m = margot
	if not (m and m:IsDescendantOf(workspace)) then
		margot = nil
		local carte = workspace:FindFirstChild("Carte")
		if carte and os.clock() - derniereRechercheMargot > 10 then
			derniereRechercheMargot = os.clock()
			for _, d in carte:GetDescendants() do
				if d:IsA("Model") and d:GetAttribute("Service") == "Taverne" and d:FindFirstChild("HumanoidRootPart") then
					margot = d
					break
				end
			end
		end
		m = margot
	end
	if m then
		local r = m:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then return r.Position end
	end
	local cibles = ReplicatedStorage:FindFirstChild("TutoCibles")
	local v = cibles and cibles:GetAttribute("Margot")
	return if typeof(v) == "Vector3" then v else nil
end

local function objectifRempli(joueur: Player, p: Donnees.Profil, n: number): boolean
	local o = OBJ[n]
	if not o then return false end
	if o.pioche then
		local r = rangPioche[o.pioche]
		return r ~= nil and Pioches.meilleurRang(p.pioches, p.equipee) >= r
	elseif o.id == "profondeur" then
		return (tonumber(p.faits.recordMine) or 0) >= (o.metres or 20)
	elseif o.id == "minerai" then
		local n0 = tonumber(p.faits.objDebMin) or 0
		local nb = nbDecouverts(p)
		return nb > n0 or (NB_MINERAIS_JEU > 0 and nb >= NB_MINERAIS_JEU)
	elseif o.id == "margot" then
		local racine = vivant(joueur)
		local pos = racine and positionMargot()
		if not racine or not pos then return false end
		return (racine.Position - pos).Magnitude <= TutoParcours.DISTANCE_MARGOT
	elseif o.id == "grotte" then
		local racine = vivant(joueur)
		return racine ~= nil and TutoParcours.lieu(racine.Position) == "grotte"
	end
	return false
end

-- Pose l'objectif n (en sautant ceux « sautables » déjà remplis) ; l'objectif « minerai » note son point de départ
local function poserObjectif(joueur: Player, p: Donnees.Profil, n: number)
	while n < OBJ_FIN and OBJ[n].sautable and objectifRempli(joueur, p, n) do
		n += 1
	end
	local faits = p.faits :: any
	faits.objDeb = n
	faits.objDebV = 3
	faits.objDebMin = if OBJ[n] and OBJ[n].id == "minerai" then nbDecouverts(p) else nil
end

-- Début de la chaîne. nouveau = vient de finir le tuto ; sinon (tuto fini avant cette mise à jour) : un joueur qui a
-- déjà tout ce que la chaîne apprend (pioches, profondeur) n'a rien à refaire → chaîne finie sans rien afficher.
local function demarrerObjectifs(joueur: Player, p: Donnees.Profil, nouveau: boolean)
	poserObjectif(joueur, p, 1)
	local n = numeroObjectif(p) or OBJ_FIN
	if not nouveau and n < OBJ_FIN and not OBJ[n].sautable then
		local faits = p.faits :: any
		faits.objDeb, faits.objDebMin = OBJ_FIN, nil
	end
	print(string.format("[Tuto] %s : objectifs débutant, n° %d", joueur.Name, numeroObjectif(p) or OBJ_FIN))
end

local function crediter(joueur: Player, n: number)
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	if v and v:IsA("IntValue") and n > 0 then
		v.Value += math.floor(n)
	end
end

-- Minerai gardé pour l'objectif « minerai » (TutoParcours.RESERVES) : id (nil = rien de réservé), et vrai quand c'est
-- l'objectif en cours (la mine le fait alors apparaître en creusant un peu)
local NUMERO_MINERAI = 0
for i, o in OBJ do
	if o.id == "minerai" then NUMERO_MINERAI = i end
end
local function mineraiReserve(joueur: Player): (string?, boolean)
	local p = Donnees.profil(joueur)
	local etape = p and numero(p)
	if sansTuto or not p or not etape then return nil, false end
	local n = if etape == TutoParcours.FINI then numeroObjectif(p) else 0
	if not n or n > NUMERO_MINERAI then return nil, false end
	for _, id in TutoParcours.RESERVES do
		if not p.mineraisDecouverts[id] then return id, n == NUMERO_MINERAI end
	end
	return nil, false
end

local function publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p or not joueur.Parent then return end
	joueur:SetAttribute("ObjectifDebutant", if sansTuto then nil else numeroObjectif(p))
	-- 10/12 : tuto fini, chaîne pas encore choisie → fenêtre « Tuto avancé » (ChoixTutoAvance.client)
	joueur:SetAttribute("ChoixTutoAvance", if not sansTuto and numero(p) == TutoParcours.FINI and p.faits.objDeb == nil then true else nil)
	local n = if sansTuto then nil else numero(p)
	joueur:SetAttribute("TutoEtape", if n then TutoParcours.ETAPES[n] else TutoParcours.AUCUN)
	joueur:SetAttribute("TutoMinerais", masque(p))
	joueur:SetAttribute("TutoRocher", if p.faits.tutoRocher then true else nil)
	joueur:SetAttribute("TutoReminer", tonumber(p.faits.tutoReminer) or 0)
	local epee = p.faits.tutoEpee
	joueur:SetAttribute("TutoEpee", if type(epee) == "number" then tostring(epee) else nil)
	MinePrivee.majReserve(joueur)
end

local function avancer(joueur: Player, p: Donnees.Profil, id: string)
	p.faits.tuto = NUM[id]
	if id == "fini" then
		p.guide.tutoFini = true -- clé de l'ancien tuto : un joueur qui a fini ne le refait jamais
		publierGuide(joueur, p)
		-- 13/12 : les objectifs débutant démarrent d'office à la fin du tuto (entonnoir du 12/12 : 5 joueurs sur 12 partaient
		-- avant -20 m, juste après la bannière puis la fenêtre obligatoire « Tuto avancé »). La fenêtre ChoixTutoAvance
		-- ne reste que pour les joueurs qui avaient fini le tuto sans encore répondre (attribut publié tant que objDeb est vide).
		if p.faits.objDeb == nil then demarrerObjectifs(joueur, p, true) end
	end
	print(string.format("[Tuto] %s : étape %s", joueur.Name, id))
	publier(joueur)
	Donnees.notifier(joueur)
end

-- ================= Éligibilité =================
local function eligible(p: Donnees.Profil): boolean
	local g = p.guide
	if g.tutoFini or g.tutoPasse or g.tutoSilexAchetee then return false end
	if (p.renaissances or 0) > 0 or #p.objets > 0 then return false end
	if p.equipee ~= Pioches.DEPART then return false end
	for id in p.pioches do
		if id ~= Pioches.DEPART then return false end
	end
	return true
end

-- ================= Épée du tuto =================
local function epeeTuto(p: Donnees.Profil): Donnees.Objet?
	local id = p.faits.tutoEpee
	if type(id) ~= "number" then return nil end
	for _, o in p.objets do
		if o.id == tostring(id) then return o end
	end
	return nil
end

local function creerEpee(joueur: Player, p: Donnees.Profil): Donnees.Objet?
	local res = TutoParcours.recetteEpee()
	if not res then return nil end
	local objet: Donnees.Objet = {id = tostring(p.prochainId), type = res.type, modele = res.modele, rang = res.rang, nom = res.nom,
		couleur = res.couleur:ToHex(), stat = res.stat, valeur = res.valeur, composition = res.composition}
	p.prochainId += 1
	table.insert(p.objets, objet)
	p.faits.tutoEpee = tonumber(objet.id) or 0
	return objet
end

-- Charbon du tuto : complété s'il en manque (vendu ou perdu ailleurs, ex. livraison de quête)
local function completerCharbon(joueur: Player, p: Donnees.Profil)
	local manque = TutoParcours.QTE_EPEE - (p.minerais[TutoParcours.MINERAI_EPEE] or 0)
	if manque > 0 then
		Donnees.ajouterMinerai(joueur, TutoParcours.MINERAI_EPEE, manque, true)
		print(string.format("[Tuto] %s : %d charbon rendu pour la première épée", joueur.Name, manque))
	end
end

-- Forge de la première épée (Forge.server, étape « forge » seulement) : 3 charbons, 0 pièce. Renvoie l'objet créé.
function ParcoursTuto.forgerEpee(joueur: Player): (Donnees.Objet?, string?)
	local p = Donnees.profil(joueur)
	if not p or ParcoursTuto.etape(joueur) ~= "forge" then
		return nil, "Ce n'est pas le moment"
	end
	completerCharbon(joueur, p)
	if not Donnees.ajouterMinerai(joueur, TutoParcours.MINERAI_EPEE, -TutoParcours.QTE_EPEE) then
		return nil, "Patiente un instant…"
	end
	local objet = creerEpee(joueur, p)
	if not objet then
		Donnees.ajouterMinerai(joueur, TutoParcours.MINERAI_EPEE, TutoParcours.QTE_EPEE, true)
		return nil, "Recette introuvable"
	end
	avancer(joueur, p, "equiper")
	return objet, nil
end

local function aLaSilex(p: Donnees.Profil): boolean
	return Pioches.meilleurRang(p.pioches, p.equipee) >= (rangPioche[TutoParcours.PIOCHE] or 2)
end
local function prixSilex(): number
	local def = Pioches.get(TutoParcours.PIOCHE)
	return if def then def.prix else 0
end
local function piecesDe(joueur: Player): number
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v.Value else 0
end

-- Vente de minerais réussie chez Gaspard (Marchand.server). Renvoie la prime ajoutée pour pouvoir payer la Silex
-- (0 dans le cas normal ; sert aux tutos commencés avant le 11/12, dont les minerais valent moins).
function ParcoursTuto.surVente(joueur: Player): number
	local p = Donnees.profil(joueur)
	if not p or ParcoursTuto.etape(joueur) ~= "vente" then return 0 end
	local prime = 0
	if not p.faits.tutoVendu and not aLaSilex(p) then
		prime = math.max(0, prixSilex() - piecesDe(joueur))
		crediter(joueur, prime)
	end
	p.faits.tutoVendu = 1
	avancer(joueur, p, "pioche")
	return prime
end

-- ================= Vérifications périodiques =================

local function aVendre(p: Donnees.Profil): number
	local n = 0
	for id, q in p.minerais do
		if PrixMinerais.get(id) and q > 0 then n += q end
	end
	return n
end

-- ================= Rocher d'accueil (10/12) =================
-- Premier coup de pioche dans les 20 premières secondes : dès la fin de la cinématique d'arrivée, un rocher de charbon
-- apparaît devant le joueur (au village). Le casser (n'importe quel minerai compte) termine l'étape « intro » avec la
-- scène de Margot. Rocher privé : Proprietaire = le joueur (seul lui le frappe, Tutoriel.client le cache aux autres).
-- Fait sauvegardé : profil.faits.tutoRocher (1). Demandé par le client (RemoteEvent TutoRocher), sinon posé par le
-- serveur au bout de DELAI_ROCHER s (filet : le tuto ne bloque jamais).
local PV_ROCHER = 3
local DELAI_ROCHER = 30
local DISTANCE_ROCHER = 7
local rochers: {[Player]: Model} = {}
local arrivees: {[Player]: number} = {}
local dossierRochers = Instance.new("Folder")
dossierRochers.Name = "RochersAccueil"
dossierRochers.Parent = workspace

local function retirerRocher(joueur: Player)
	local r = rochers[joueur]
	rochers[joueur] = nil
	if r then r:Destroy() end
end

local function poserRocher(joueur: Player)
	local p = Donnees.profil(joueur)
	if sansTuto or not p or ParcoursTuto.etape(joueur) ~= "intro" or p.faits.tutoRocher then return end
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	if not (racine and racine:IsA("BasePart") and humain and humain.Health > 0) then return end
	if TutoParcours.lieu(racine.Position) ~= "village" then return end
	local ancien = rochers[joueur]
	if ancien and ancien.Parent then
		-- déjà posé : on le rapproche seulement si le joueur est parti loin
		if (ancien:GetPivot().Position - racine.Position).Magnitude < 60 then return end
		retirerRocher(joueur)
	end
	local avant = racine.CFrame.LookVector * Vector3.new(1, 0, 1)
	avant = if avant.Magnitude > 1e-3 then avant.Unit else Vector3.new(0, 0, -1)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclus: {Instance} = {dossierRochers}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(exclus, j.Character) end
	end
	params.FilterDescendantsInstances = exclus
	local haut = racine.Position + avant * DISTANCE_ROCHER + Vector3.new(0, 4, 0)
	local hit = workspace:Raycast(haut, Vector3.new(0, -25, 0), params)
	local sol = if hit then hit.Position
		else racine.Position + avant * DISTANCE_ROCHER - Vector3.new(0, humain.HipHeight + racine.Size.Y / 2, 0)
	local modele, coeur = MineraisModeles.construire("Charbon", CFrame.new(sol) * CFrame.Angles(0, math.random() * math.pi * 2, 0),
		Random.new(joueur.UserId), true)
	modele.Name = "RocherAccueil_" .. joueur.UserId
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false -- ne gêne personne (les autres joueurs ne le voient pas)
			d.CanTouch = false
			d.CanQuery = d == coeur -- la visée ne touche que le cœur
		end
	end
	coeur:SetAttribute("Type", "Charbon")
	coeur:SetAttribute("PV", PV_ROCHER)
	coeur:SetAttribute("PVMax", PV_ROCHER)
	coeur:SetAttribute("Proprietaire", joueur.UserId)
	coeur:SetAttribute("Palier", 1)
	coeur:SetAttribute("Dore", false)
	coeur:SetAttribute("TutoRocher", true)
	modele:SetAttribute("TutoRocher", true)
	modele:SetAttribute("Proprietaire", joueur.UserId)
	modele.Parent = dossierRochers
	CollectionService:AddTag(coeur, "Minerai")
	rochers[joueur] = modele
end

-- Objectif débutant en cours rempli : pièces, objectif suivant (les « sautables » déjà remplis sont passés)
local function verifierObjectif(joueur: Player, p: Donnees.Profil)
	if sansTuto or numero(p) ~= TutoParcours.FINI then return end
	local n = numeroObjectif(p)
	if not n or n >= OBJ_FIN then return end
	-- 15/12 : prime de mi-chemin vers la Cuivre (une fois) : pièces + valeur du sac ≥ la moitié du prix
	if OBJ[n].id == "cuivre" and not p.faits.primeCuivre then
		local def = Pioches.get("Cuivre")
		local avance = piecesDe(joueur) + (tonumber(joueur:GetAttribute("SacValeur")) or 0)
		if def and avance >= def.prix / 2 and not objectifRempli(joueur, p, n) then
			p.faits.primeCuivre = 1
			crediter(joueur, TutoParcours.PRIME_CUIVRE)
			joueur:SetAttribute("PrimeCuivre", TutoParcours.PRIME_CUIVRE) -- Tutoriel.client : « +20 · À mi-chemin ! »
			Donnees.notifier(joueur)
		end
	end
	if not objectifRempli(joueur, p, n) then return end
	crediter(joueur, OBJ[n].pieces)
	-- total gagné pendant cette session (non sauvegardé) : le client affiche « +N » même si deux objectifs tombent d'un coup
	joueur:SetAttribute("ObjectifGains", (tonumber(joueur:GetAttribute("ObjectifGains")) or 0) + OBJ[n].pieces)
	print(string.format("[Tuto] %s : objectif débutant « %s » rempli (+%d pièces)", joueur.Name, OBJ[n].id, OBJ[n].pieces))
	poserObjectif(joueur, p, n + 1)
	publier(joueur)
	Donnees.notifier(joueur)
end

local function verifier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p or not joueur:GetAttribute("DonneesChargees") then return end
	local etape = ParcoursTuto.etape(joueur)
	if not etape then
		verifierObjectif(joueur, p)
		return
	end
	if etape == "intro" then
		-- rocher d'accueil cassé, puis scène d'accueil vue (Guide.client → GuideVu « tutoIntro »)
		if p.faits.tutoRocher and p.guide.tutoIntro then
			retirerRocher(joueur)
			avancer(joueur, p, "minage")
		elseif not p.faits.tutoRocher and os.clock() - (arrivees[joueur] or os.clock()) > DELAI_ROCHER then
			poserRocher(joueur) -- filet : le client ne l'a pas demandé (ou le joueur s'est éloigné)
		end
	elseif etape == "minage" then
		if masque(p) >= TutoParcours.TOUS then avancer(joueur, p, "retour") end
	elseif etape == "retour" then
		-- remonté au village (wagonnet du quai)
		local racine = vivant(joueur)
		if racine and TutoParcours.lieu(racine.Position) == "village" then avancer(joueur, p, "vente") end
	elseif etape == "pioche" then
		-- Silex achetée (Boutique.server), ou plus de quoi la payer (pièces dépensées ailleurs) : on ne bloque jamais
		-- 12/12 : Brom d'abord (épée), puis la mine avec la Silex ; épée déjà forgée (tuto commencé avant) : la mine
		if aLaSilex(p) or piecesDe(joueur) < prixSilex() then avancer(joueur, p, if p.faits.tutoEpee then "reminer" else "forge") end
	elseif etape == "reminer" then
		if (tonumber(p.faits.tutoReminer) or 0) >= TutoParcours.NB_REMINER then
			avancer(joueur, p, if p.faits.tutoEpee then "fini" else "forge")
		end
	elseif etape == "forge" then
		completerCharbon(joueur, p)
	elseif etape == "equiper" then
		local o = epeeTuto(p)
		if not o then
			o = creerEpee(joueur, p)
			publier(joueur)
			Donnees.notifier(joueur)
		end
		if o and p.equipement.Epee == o.id then
			-- ce qui manque encore : la vente (très anciens tutos), puis les 3 minerais avec la Silex, sinon la fin
			local suite = if not p.faits.tutoVendu then "vente"
				elseif (tonumber(p.faits.tutoReminer) or 0) < TutoParcours.NB_REMINER then "reminer"
				else "fini"
			avancer(joueur, p, suite)
		end
	elseif etape == "vente" then
		if aVendre(p) == 0 then
			for id, q in TutoParcours.QUANTITES do
				Donnees.ajouterMinerai(joueur, id, q, true)
			end
			print(string.format("[Tuto] %s : minerais du tuto rendus pour la vente", joueur.Name))
		end
	end
end

-- Minerai du tuto cassé (PiocheBraise → MineraiCasse ; Minerais.server le range dans le sac au même moment)
local function surMineraiCasse(joueur: any, coeur: any)
	if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") or typeof(coeur) ~= "Instance" then return end
	-- étape « intro » : le premier minerai cassé (le rocher d'accueil, ou n'importe lequel) valide le rocher
	if ParcoursTuto.etape(joueur) == "intro" then
		local pr = Donnees.profil(joueur)
		if pr and not pr.faits.tutoRocher then
			pr.faits.tutoRocher = 1
			print(string.format("[Tuto] %s : rocher d'accueil cassé", joueur.Name))
			publier(joueur)
			Donnees.notifier(joueur)
			local modele = rochers[joueur]
			if modele then task.delay(1.2, function() if rochers[joueur] == modele then retirerRocher(joueur) end end) end
		end
	end
	-- étape « reminer » : n'importe quel minerai cassé avec la nouvelle pioche
	if ParcoursTuto.etape(joueur) == "reminer" then
		local pr = Donnees.profil(joueur)
		if pr then
			pr.faits.tutoReminer = math.min(TutoParcours.NB_REMINER, (tonumber(pr.faits.tutoReminer) or 0) + 1)
			publier(joueur)
			Donnees.notifier(joueur)
		end
		return
	end
	local index = coeur:GetAttribute("TutoIndex")
	if type(index) ~= "number" or coeur:GetAttribute("Proprietaire") ~= joueur.UserId then return end
	local p = Donnees.profil(joueur)
	local etape = ParcoursTuto.etape(joueur)
	if not p or (etape ~= "minage" and etape ~= "intro") then return end
	local m = masque(p)
	if TutoParcours.mine(m, index) then return end
	p.faits.tutoMin = m + 2 ^ (index - 1)
	publier(joueur)
	Donnees.notifier(joueur)
end

-- ================= Démarrage =================
local demarre = false
function ParcoursTuto.demarrer()
	if demarre then return end
	demarre = true

	-- mine privée : seulement les minerais du tuto encore à casser, tant que l'étape « minage » n'est pas finie
	MinePrivee.mineraisTuto = function(joueur: Player): {[number]: boolean}?
		local p = Donnees.profil(joueur)
		local n = p and numero(p)
		if sansTuto or not p or not n or RANG[TutoParcours.ETAPES[n]] > RANG.minage then return nil end
		local m = masque(p)
		local restants = {}
		for i = 1, #TutoParcours.MINERAIS do
			if not TutoParcours.mine(m, i) then restants[i] = true end
		end
		return restants
	end

	MinePrivee.mineraiReserve = mineraiReserve

	task.spawn(function()
		local ev = ServerStorage:WaitForChild("MineraiCasse", 60)
		if ev and ev:IsA("BindableEvent") then
			ev.Event:Connect(surMineraiCasse)
		else
			warn("[Tuto] MineraiCasse introuvable : les minerais du tuto ne seront pas comptés")
		end
	end)

	local demande = Instance.new("RemoteEvent")
	demande.Name = "TutoRocher"
	demande.Parent = ReplicatedStorage
	local dernieresDemandes: {[Player]: number} = {}
	demande.OnServerEvent:Connect(function(joueur: Player)
		if os.clock() - (dernieresDemandes[joueur] or 0) < 2 then return end -- cadence
		dernieresDemandes[joueur] = os.clock()
		-- la demande arrive à la fin de la cinématique d'arrivée : étape « Fin cinematique » de l'entonnoir (Mesures)
		local mesure = ServerStorage:FindFirstChild("Mesure")
		if mesure and mesure:IsA("BindableEvent") and ParcoursTuto.etape(joueur) == "intro" then mesure:Fire("cinematique", joueur) end
		poserRocher(joueur)
	end)
	Players.PlayerRemoving:Connect(function(joueur)
		retirerRocher(joueur)
		arrivees[joueur] = nil
		dernieresDemandes[joueur] = nil
	end)

	local function surJoueur(joueur: Player)
		arrivees[joueur] = os.clock()
		local p = Donnees.attendre(joueur)
		if not p or not joueur.Parent then return end
		if sansTuto then
			print("[Tuto] Studio : tutoriel désactivé (SANS_TUTO_STUDIO dans ParcoursTuto.lua)")
		elseif TEST_STUDIO and game:GetService("RunService"):IsStudio() and not Donnees.estSauvegarde(joueur) then
			-- Test Studio (partie jamais sauvegardée, Donnees.ARGENT_TEST_STUDIO) : le tuto repart du début à chaque Play
			local faits, guide = p.faits :: any, p.guide :: any
			faits.tuto, faits.tutoMin, faits.tutoEpee, faits.tutoRocher = NUM.intro, nil, nil, nil
			faits.tutoVendu, faits.tutoReminer = nil, nil
			faits.objDeb, faits.objDebMin = nil, nil
			guide.tutoFini, guide.tutoIntro = nil, nil
			table.clear(p.minerais) -- sac vidé, comme un nouveau joueur (partie de test jamais sauvegardée)
			publierGuide(joueur, p)
			Donnees.notifier(joueur)
			print("[Tuto] Test Studio : tutoriel relancé depuis le début pour " .. joueur.Name)
		elseif not numero(p) and eligible(p) then
			p.faits.tuto = NUM.intro
			Donnees.notifier(joueur)
		elseif numero(p) == TutoParcours.FINI and not numeroObjectif(p) then
			-- tuto fini sans choix fait : un joueur avancé (Cuivre + 20 m) voit la chaîne close d'office ; les autres
			-- retrouvent la fenêtre « Tuto avancé » (faits.objDeb laissé vide)
			demarrerObjectifs(joueur, p, false)
			if (numeroObjectif(p) or OBJ_FIN) < OBJ_FIN then
				local faits = p.faits :: any
				faits.objDeb, faits.objDebMin = nil, nil
			end
			Donnees.notifier(joueur)
		end
		publier(joueur)
	end
	Players.PlayerAdded:Connect(surJoueur)

	-- Réponse à la fenêtre « Tuto avancé » : true = la chaîne d'objectifs démarre, sinon elle est close (pas reproposée)
	local choix = Instance.new("RemoteEvent")
	choix.Name = "ChoixTutoAvance"
	choix.Parent = ReplicatedStorage
	choix.OnServerEvent:Connect(function(joueur: Player, accepte: any)
		local p = Donnees.profil(joueur)
		if sansTuto or not p or numero(p) ~= TutoParcours.FINI or p.faits.objDeb ~= nil then return end
		if accepte == true then
			demarrerObjectifs(joueur, p, true)
		else
			local faits = p.faits :: any
			faits.objDeb, faits.objDebMin = OBJ_FIN, nil
			print(string.format("[Tuto] %s : tuto avancé ignoré", joueur.Name))
		end
		publier(joueur)
		Donnees.notifier(joueur)
	end)
	for _, j in Players:GetPlayers() do
		task.spawn(surJoueur, j)
	end

	-- Test (Studio seulement) : game.ServerStorage.TutoAPI:Invoke("recommencer", game.Players.TonNom) remet le tuto
	-- au début pour ce profil (rejouer ensuite : le client décide au chargement) ;
	-- game.ServerStorage.TutoAPI:Invoke("objectif", game.Players.TonNom, 2) saute à l'objectif débutant n° 2 (Cuivre)
	if game:GetService("RunService"):IsStudio() then
		local api = Instance.new("BindableFunction")
		api.Name = "TutoAPI"
		api.OnInvoke = function(commande: string, joueur: Player, valeur: any)
			local p = Donnees.profil(joueur)
			if not p then return "profil introuvable" end
			if commande == "recommencer" then
				local faits, guide = p.faits :: any, p.guide :: any
				faits.tuto, faits.tutoMin, faits.tutoEpee, faits.tutoRocher = NUM.intro, nil, nil, nil
				faits.tutoVendu, faits.tutoReminer = nil, nil
				faits.objDeb, faits.objDebMin = nil, nil
				guide.tutoFini, guide.tutoIntro = nil, nil
				publierGuide(joueur, p)
				publier(joueur)
				Donnees.notifier(joueur)
				return "tuto remis au début : relance la partie"
			elseif commande == "etape" then
				-- Studio : sauter à une étape (« forge », « equiper », « vente »…) avec ce que le joueur aurait à ce moment.
				-- La barre de commande a ses propres copies des modules : passer par ce BindableFunction (08/12).
				local id = tostring(valeur)
				local n = NUM[id]
				if not n then return "étape inconnue : " .. id end
				local faits, guide = p.faits :: any, p.guide :: any
				guide.tutoIntro = true
				local rang = RANG[id]
				faits.tutoRocher = if rang > RANG.intro then 1 else nil
				faits.tutoMin = if rang > RANG.minage then TutoParcours.TOUS else 0
				faits.tutoVendu = if rang > RANG.vente then 1 else nil
				faits.tutoReminer = if rang > RANG.reminer then TutoParcours.NB_REMINER else 0
				if rang > RANG.minage and rang <= RANG.vente then
					for idm, q in TutoParcours.QUANTITES do
						Donnees.ajouterMinerai(joueur, idm, math.max(0, q - (p.minerais[idm] or 0)), true)
					end
				end
				faits.tuto = n
				publierGuide(joueur, p)
				publier(joueur)
				Donnees.notifier(joueur)
				return "étape " .. id
			elseif commande == "objectif" then
				-- Studio : tuto marqué fini et saut à l'objectif débutant n (voir TutoParcours.OBJECTIFS ; 6 grotte ·
				-- 5 Margot · 6 fini). Le guidage suit si Tutoriel.client tourne encore (tuto en cours au lancement,
				-- TEST_STUDIO) : sinon relancer la partie n'aide pas (TEST_STUDIO remet le tuto au début).
				local n = math.floor(tonumber(valeur) or 0)
				if n < 1 or n > OBJ_FIN then return "objectif 1 à " .. OBJ_FIN end
				local faits, guide = p.faits :: any, p.guide :: any
				faits.tuto, faits.tutoMin, faits.tutoRocher = TutoParcours.FINI, TutoParcours.TOUS, 1
				guide.tutoFini, guide.tutoIntro = true, true
				faits.objDeb = n
				faits.objDebV = 2
				faits.objDebMin = if OBJ[n] and OBJ[n].id == "minerai" then nbDecouverts(p) else nil
				publierGuide(joueur, p)
				publier(joueur)
				Donnees.notifier(joueur)
				return "objectif " .. n .. (if OBJ[n] then " (" .. OBJ[n].id .. ")" else " (fini)")
			end
			return "commandes : recommencer, etape <id>, objectif <n>"
		end
		api.Parent = ServerStorage
	end

	task.spawn(function()
		while true do
			for _, joueur in Players:GetPlayers() do
				local ok, erreur = pcall(verifier, joueur)
				if not ok then warn("[Tuto] Vérification interrompue pour " .. joueur.Name .. " : " .. tostring(erreur)) end
			end
			task.wait(PAS)
		end
	end)
end

return ParcoursTuto
