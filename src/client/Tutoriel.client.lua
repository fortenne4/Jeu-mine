-- Tutoriel guidé · SCRIPT CLIENT (refonte du 08/12 ; étapes et minerais : Partage › TutoParcours ; progression validée
-- et sauvegardée par le serveur : ParcoursTuto.lua ; scène d'accueil : Partage › Guide « tutoIntro »)
-- Premier parcours d'un nouveau joueur, sans rien d'autre à apprendre :
--   1 rocher d'accueil, Margot · 2 wagonnet de la gare · 3 tunnel privé n° 1 · 4 les 4 minerais (l'Argent en dernier) ·
--   5 sortie du tunnel · 6 wagonnet du quai · 7 tout vendre à Gaspard · 8 Pioche de Silex chez Liesel · 9 retour à la
--   mine, 3 minerais avec elle · 10 Brom forge l'Épée de charbon · 11 l'équiper (ordre refait le 11/12).
-- L'étape vient du serveur (attribut « TutoEtape ») : le client ne fait qu'afficher. La sous-étape affichée dépend du
-- lieu (village, caverne, mine privée) : mort, détour ou reconnexion ne cassent rien, les flèches suivent.
-- Guidage : carte d'objectif en haut de l'écran (10/12, pensée pour les 8-14 ans : grande illustration dessinée de l'étape,
-- consigne de 3 à 5 mots, puces animées qui montrent le geste selon clavier / tactile / manette, frise des 9 étapes,
-- barre « 3/4 » des minerais), chevrons dorés qui coulent au sol jusqu'à la cible (PathfindingService, sinon ligne droite),
-- balise lumineuse, flèche au bord de l'écran quand la cible est hors champ, et pour les cibles à repérer (tunnel n° 1,
-- minerai visé, wagonnet du quai) un contour orange avec un point d'exclamation qui rebondit.
-- Dans les fenêtres (forge, sac, comptoir), le focus (module Focus) est posé par Forge.client, Sac.client et
-- Marchand.client ; une fois l'action faite (épée forgée, équipée, minerais vendus), Tutoriel.client pose le focus sur la
-- croix de la fenêtre (attendreCroix, 10/12) et la suite attend sa fermeture. À la fin : bannière « TUTORIEL TERMINÉ ! »
-- (banniereFin), puis la même carte enchaîne les
-- OBJECTIFS DÉBUTANT (10/12, Partage › TutoParcours.OBJECTIFS, attribut serveur « ObjectifDebutant ») : Silex, Cuivre
-- (barre pièces / prix ; sinon « vends ton sac » ou « mine encore »), -20 m, nouveau minerai, Margot ; chaque réussite :
-- coche, « BIEN JOUÉ ! » et « +N » pièces (données par le serveur). Fin : plus rien.
-- Attributs locaux : « TutoActif » (vrai pendant le tuto ; Guide.client remplace alors « bienvenue » par « tutoIntro »
-- et tait la scène du 1er minerai), « TutoDecide » (posé dès que le choix est fait), « GuideDemande » (scène à jouer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Focus = require(script.Parent:WaitForChild("Focus"))
local LogosGuilde = require(script.Parent:WaitForChild("LogosGuilde"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local TutoParcours = require(Partage:WaitForChild("TutoParcours"))
local Pioches = require(Partage:WaitForChild("Pioches"))
local T = UI.T

local joueur = Players.LocalPlayer
local K = {} :: any -- 10/12 : constantes regroupées (limite de 200 variables locales du script)
local V = {} :: any -- 10/12 : objets du guidage regroupés (même raison)
K.OR = T.Or
K.ORANGE = Color3.fromRGB(255, 150, 40)
K.ENCRE = Color3.fromRGB(18, 10, 6)
K.JAUNE = Color3.fromRGB(255, 226, 40)
K.CREME = Color3.fromRGB(255, 250, 215)
K.NB_MINERAIS = #TutoParcours.MINERAIS

-- ================= Lecture de l'état =================
local function vus(): {[string]: boolean}
	local r = {}
	local a = joueur:GetAttribute("GuideVu")
	if type(a) == "string" then
		for cle in string.gmatch(a, "[^,]+") do
			r[cle] = true
		end
	end
	return r
end

local function etapeServeur(): string
	local e = joueur:GetAttribute("TutoEtape")
	return if type(e) == "string" then e else TutoParcours.AUCUN
end

local function masque(): number
	return tonumber(joueur:GetAttribute("TutoMinerais")) or 0
end

local function racine(): BasePart?
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- village, caverne (grande mine sous la montagne), mine (mine privée), grotte (expédition)
local function lieu(): string
	local r = racine()
	if not r then return "village" end
	return TutoParcours.lieu(r.Position)
end

local function tactile(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
local function manette(): boolean
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.Gamepad1 or t == Enum.UserInputType.Gamepad2
end

local function piocheEnMain(): boolean
	local perso = joueur.Character
	if not perso then return false end
	for _, t in perso:GetChildren() do
		if t:IsA("Tool") and t:GetAttribute("PiocheId") then return true end
	end
	return false
end

local function cible(nom: string): Vector3?
	local dossier = ReplicatedStorage:FindFirstChild("TutoCibles")
	local v = dossier and dossier:GetAttribute(nom)
	return if typeof(v) == "Vector3" then v else nil
end

-- ================= Objectifs débutant (après le tuto) =================
K.OBJECTIFS = TutoParcours.OBJECTIFS
K.NB_OBJ = #K.OBJECTIFS
K.PAR_OBJ = {}
for _, o in K.OBJECTIFS do
	K.PAR_OBJ[o.id] = o
end

-- Numéro de l'objectif en cours (1 … NB_OBJ), NB_OBJ + 1 quand la chaîne est finie, nil hors chaîne
local function objectifServeur(): number?
	local o = joueur:GetAttribute("ObjectifDebutant")
	return if type(o) == "number" then o else nil
end
local function chaineEnCours(): boolean
	local o = objectifServeur()
	return o ~= nil and o >= 1 and o <= K.NB_OBJ
end
local function pieces(): number
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v.Value else 0
end
local function prixPioche(id: string?): number
	local def = Pioches.get(id)
	return if def then def.prix else 0
end

-- Où aller (« Liesel », « Gaspard », « Margot » ou « mine ») et pour quoi faire, selon les pièces et le sac
local function butObjectif(o: TutoParcours.Objectif): (string, string)
	if o.pioche then
		local prix, p = prixPioche(o.pioche), pieces()
		if p >= prix then return "Liesel", "acheter" end
		if p + (tonumber(joueur:GetAttribute("SacValeur")) or 0) >= prix then return "Gaspard", "vendre" end
		return "mine", "miner"
	elseif o.id == "margot" then
		return "Margot", "parler"
	elseif o.id == "grotte" then
		return "grotte", "explorer"
	end
	return "mine", o.id
end

-- Sous-étape affichée : « objectif:but:action:trajet » (trajet selon le lieu : wagon, tunnel, ici, sortie, remonter, pnj)
local function etapeObjectif(l: string): string?
	local n = objectifServeur()
	local o = n and K.OBJECTIFS[n]
	if not o or l == "grotte" then return nil end
	local but, action = butObjectif(o)
	local trajet
	if but == "grotte" then
		-- gare du village → caverne (wagon) → grand cercle des grottes ; depuis sa mine : remonter d'abord
		trajet = if l == "village" then "wagon" elseif l == "caverne" then "cercle" else "sortie"
	elseif but == "mine" then
		trajet = if l == "village" then "wagon" elseif l == "caverne" then "tunnel" else "ici"
	else
		trajet = if l == "mine" then "sortie" elseif l == "caverne" then "remonter" else "pnj"
	end
	return o.id .. ":" .. but .. ":" .. action .. ":" .. trajet
end
local function decouper(id: string): (string, string, string, string)
	local t = string.split(id, ":")
	return t[1] or "", t[2] or "", t[3] or "", t[4] or ""
end

-- ================= Étapes affichées =================
type Etape = {id: string, numero: number, pnj: string, titre: string}
K.ETAPES = {
	{id = "rocher", numero = 1, pnj = "Taverne", titre = "Casse ton premier rocher"}, -- 10/12 : premier coup de pioche tout de suite
	{id = "wagon", numero = 2, pnj = "Taverne", titre = "Prends le wagonnet"},
	{id = "tunnel", numero = 2, pnj = "Taverne", titre = "Entre dans le tunnel n° 1"},
	{id = "minerais", numero = 3, pnj = "Vente", titre = "Mine les 4 minerais"},
	{id = "sortie", numero = 4, pnj = "Taverne", titre = "Sors du tunnel"},
	{id = "remonter", numero = 4, pnj = "Taverne", titre = "Remonte en wagonnet"},
	{id = "vente", numero = 5, pnj = "Vente", titre = "Vends tes minerais"},
	{id = "pioche", numero = 6, pnj = "Outils", titre = "Achète la pioche de Silex"},
	-- 12/12 : Brom avant le retour à la mine (TutoParcours.SUITE) ; le tuto finit dans la mine
	{id = "forge", numero = 7, pnj = "Forge", titre = "Forge ton épée chez Brom"},
	{id = "equiper", numero = 8, pnj = "Forge", titre = "Équipe ton épée"},
	{id = "reminer", numero = 9, pnj = "Taverne", titre = "Essaie ta nouvelle pioche"},
}
K.NB_ETAPES = 9 -- 11/12 : trajets directs (VoyageTuto), « tunnel » et « remonter » ne sont plus que des filets
K.PAR_ID = {}
for _, e in K.ETAPES do
	K.PAR_ID[e.id] = e
end
-- Numéro affiché : le deuxième aller-retour (Silex, puis Brom) repasse par wagon / sortie, déjà numérotés 2 à 4
-- au premier : il garde le numéro de son but, la frise ne recule jamais
function K.numeroEtape(id: string): number?
	local srv = etapeServeur()
	local but = K.PAR_ID[srv]
	if but and (srv == "pioche" or srv == "reminer" or srv == "forge" or srv == "equiper") then return but.numero end
	local e = K.PAR_ID[id]
	return e and e.numero
end

-- Sous-étape à afficher : étape du serveur + lieu du joueur (nil = rien à guider : scène d'accueil, expédition)
local function rocherFait(): boolean
	return joueur:GetAttribute("TutoRocher") == true
end

local modeObjectifs = false -- vrai une fois le tuto fini : la carte suit les objectifs débutant
local function etapeVoulue(): string?
	local srv = etapeServeur()
	local l = lieu()
	if modeObjectifs then return etapeObjectif(l) end
	if l == "grotte" then return nil end
	if srv == "intro" then
		-- rocher d'accueil à casser (ParcoursTuto, 10/12) ; ensuite scène de Margot, rien à guider
		return if rocherFait() then nil else "rocher"
	end
	if srv == "minage" then
		if l == "mine" then return "minerais" end
		if l == "caverne" then return "tunnel" end
		return "wagon"
	end
	if srv == "reminer" then
		if l == "mine" then return "reminer" end
		if l == "caverne" then return "tunnel" end
		return "wagon"
	end
	if srv == "retour" or srv == "forge" or srv == "equiper" or srv == "vente" or srv == "pioche" then
		-- encore sous terre : d'abord la sortie du tunnel, puis le wagonnet du quai
		if l == "mine" then return "sortie" end
		if l == "caverne" then return "remonter" end
		if srv == "retour" then return "remonter" end -- arrivé au village : le serveur passe à la vente
		return srv
	end
	return nil
end

-- ================= Objets à mettre en évidence =================
local monId = joueur.UserId

-- Minerai du tuto à miner maintenant (le plus à droite qui reste), s'il est chargé
local function mineraiVise(): BasePart?
	local index = TutoParcours.prochain(masque())
	if not index then return nil end
	for _, o in CollectionService:GetTagged("Minerai") do
		if o:IsA("BasePart") and o:GetAttribute("TutoIndex") == index and o:GetAttribute("Proprietaire") == monId
			and o:IsDescendantOf(workspace) then
			return o
		end
	end
	return nil
end

-- Étape « reminer » : minerai de sa mine le plus proche, parmi ceux que le débutant peut casser (palier 1)
function K.mineraiProche(): BasePart?
	local r = racine()
	if not r then return nil end
	local meilleur: BasePart?, d = nil, math.huge
	for _, o in CollectionService:GetTagged("Minerai") do
		if o:IsA("BasePart") and o:GetAttribute("Proprietaire") == monId and (o:GetAttribute("Palier") or 1) <= 1
			and o:IsDescendantOf(workspace) then
			local dd = (o.Position - r.Position).Magnitude
			if dd < d then
				meilleur, d = o, dd
			end
		end
	end
	return meilleur
end

local function cercleTunnel(numero: number): Instance?
	for _, m in CollectionService:GetTagged("CercleTunnel") do
		if m:GetAttribute("Numero") == numero and m:IsDescendantOf(workspace) then return m end
	end
	return nil
end

-- Wagonnet du quai (bas de la caverne) qui remonte au village
local function wagonQuai(): Instance?
	local carte = workspace:FindFirstChild("Carte")
	local mine = carte and carte:FindFirstChild("Mine")
	local caverne = mine and mine:FindFirstChild("Caverne")
	if not caverne then return nil end
	for _, d in caverne:GetDescendants() do
		if d:IsA("Seat") and d.Name == "SiegeWagon" and d.Parent and d.Parent:GetAttribute("WagonRetour") then
			return d.Parent
		end
	end
	return nil
end

-- Wagonnet de la gare du village (premier trajet vers la mine) : même contour + « ! » que celui du quai (08/12)
local function wagonGare(): Instance?
	local carte = workspace:FindFirstChild("Carte")
	local mine = carte and carte:FindFirstChild("Mine")
	local gare = mine and mine:FindFirstChild("Gare")
	if not gare then return nil end
	for _, d in gare:GetDescendants() do
		if d:IsA("Seat") and d.Name == "SiegeWagon" and d.Parent then
			return d:FindFirstAncestor("Wagonnet") or d.Parent
		end
	end
	return nil
end

-- Rocher d'accueil de ce joueur (posé par ParcoursTuto au village)
local function rocherAccueil(): Model?
	local dossier = workspace:FindFirstChild("RochersAccueil")
	local m = dossier and dossier:FindFirstChild("RocherAccueil_" .. monId)
	return if m and m:IsA("Model") then m else nil
end

-- Rochers d'accueil des AUTRES joueurs : invisibles chez moi (chacun voit seulement le sien)
task.spawn(function()
	local dossier = workspace:WaitForChild("RochersAccueil", 60)
	if not dossier then return end
	local function cacherSiAutre(d: Instance)
		if d:IsA("BasePart") then
			local m = d:FindFirstAncestorOfClass("Model")
			local proprio = m and m:GetAttribute("Proprietaire")
			if proprio ~= nil and proprio ~= monId then
				d.LocalTransparencyModifier = 1
				d.CanQuery = false
			end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			d.Transparency = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") then
			d.Enabled = false
		end
	end
	for _, d in dossier:GetDescendants() do cacherSiAutre(d) end
	dossier.DescendantAdded:Connect(function(d) task.defer(cacherSiAutre, d) end)
end)

-- Nains du village (attribut Service sur leur modèle) : retrouvés dans la carte, recherche au plus toutes les 3 s
-- (streaming : un nain lointain peut manquer, la position publiée dans TutoCibles prend alors le relais)
K.SERVICE_PNJ = {Liesel = "Outils", Gaspard = "Vente", Margot = "Taverne", Brom = "Forge"}
local modelesPnj: {[string]: Model} = {}
local dernierePnj = -math.huge
local function modelePnj(service: string): Model?
	local m = modelesPnj[service]
	if m and m:IsDescendantOf(workspace) then return m end
	modelesPnj[service] = nil
	local carte = workspace:FindFirstChild("Carte")
	if not carte or os.clock() - dernierePnj < 3 then return nil end
	dernierePnj = os.clock()
	for _, d in carte:GetDescendants() do
		local sv = d:GetAttribute("Service")
		if type(sv) == "string" and d:IsA("Model") and d:FindFirstChild("HumanoidRootPart") then
			modelesPnj[sv] = d
		end
	end
	return modelesPnj[service]
end

-- Nain à aller voir (objectifs débutant) : sa position, son nom, son modèle (contour orange + « ! »)
local function ciblePnj(nom: string): (Vector3?, string?, Instance?)
	local m = K.SERVICE_PNJ[nom] and modelePnj(K.SERVICE_PNJ[nom])
	local hrp = m and m:FindFirstChild("HumanoidRootPart")
	local pos = if hrp and hrp:IsA("BasePart") then hrp.Position else cible(nom)
	return pos, string.upper(nom), m
end

-- Tunnel privé le plus proche (tous mènent à sa mine)
local function tunnelProche(): (Vector3?, string?, Instance?)
	local r = racine()
	local meilleur: Vector3?, num, d = nil, 1, math.huge
	for k = 1, 8 do
		local t = cible("TunnelNumero" .. k)
		if t then
			local dd = if r then (t - r.Position).Magnitude else k
			if dd < d then
				meilleur, num, d = t, k, dd
			end
		end
	end
	return meilleur or cible("Tunnel1"), "TUNNEL", cercleTunnel(num)
end

-- Cible de l'étape : position, nom affiché, objet à entourer (contour orange + « ! »)
local function cibleEtape(id: string): (Vector3?, string?, Instance?)
	local r = racine()
	if string.find(id, ":", 1, true) then
		-- objectif débutant : nain du village, entrée de la mine, ou rien (déjà dans sa mine)
		local _, but, _, trajet = decouper(id)
		if trajet == "pnj" then return ciblePnj(but) end
		if trajet == "tunnel" then return tunnelProche() end
		if trajet == "cercle" then
			-- grand cercle des grottes coop le plus proche (Guide.server : TutoCibles « Grotte1 », « Grotte2 »)
			local meilleur: Vector3?, d = nil, math.huge
			for i = 1, 4 do
				local c = cible("Grotte" .. i)
				local dd = if c and r then (c - r.Position).Magnitude else i
				if c and dd < d then meilleur, d = c, dd end
			end
			return meilleur, "GROTTES COOP", nil
		end
		if trajet == "ici" then return nil, nil, nil end
		id = trajet -- wagon, sortie, remonter : mêmes cibles que pendant le tuto
	end
	if id == "rocher" then
		local m = rocherAccueil()
		if not m then return nil, nil, nil end
		return m:GetPivot().Position, "ROCHER", m
	elseif id == "wagon" then
		return cible("Gare") or Vector3.new(0, 3, -110), "WAGONNET", wagonGare()
	elseif id == "tunnel" then
		local c = cible("TunnelNumero1")
		if not c then
			-- repli : le cercle de tunnel le plus proche
			local d = math.huge
			for i = 1, 6 do
				local t = cible("Tunnel" .. i)
				if t and r and (t - r.Position).Magnitude < d then
					c, d = t, (t - r.Position).Magnitude
				end
			end
		end
		return c, "TUNNEL N° 1", cercleTunnel(1)
	elseif id == "minerais" then
		local o = mineraiVise()
		if not o then return nil, nil, nil end
		-- point au sol devant le minerai : case d'air devant lui (mur, sol ou paroi du fond), posée par le serveur
		local modele = if o.Parent and o.Parent:IsA("Model") then o.Parent else o -- tout le rocher est entouré
		local devant = o:GetAttribute("TutoDevant")
		return if typeof(devant) == "Vector3" then devant - Vector3.new(0, 1, 0) else o.Position, "MINERAI", modele
	elseif id == "reminer" then
		local o = K.mineraiProche()
		if not o then return nil, nil, nil end
		return o.Position, "MINERAI", if o.Parent and o.Parent:IsA("Model") then o.Parent else o
	elseif id == "sortie" then
		local dossier = workspace:FindFirstChild("MinesPrivees")
		local mine = dossier and dossier:FindFirstChild("MinePrivee_" .. monId)
		local cercle = mine and mine:FindFirstChild("CercleRetour")
		local c = cercle and cercle:GetAttribute("Centre")
		return if typeof(c) == "Vector3" then c else nil, "SORTIE", nil
	elseif id == "remonter" then
		local wagon = wagonQuai()
		return cible("Quai") or Vector3.new(0, -58, -401), "WAGONNET", wagon
	elseif id == "forge" then
		return cible("Brom"), "BROM", nil
	elseif id == "vente" then
		return cible("Gaspard"), "GASPARD", nil
	elseif id == "pioche" then
		return ciblePnj("Liesel")
	end
	return nil, nil, nil -- « equiper » : tout se passe dans le sac (focus de Sac.client)
end

-- ================= Ce que la carte montre pour une étape =================
-- Refonte du 10/12 (public 8-14 ans) : une consigne très courte avec un verbe d'action, une grande illustration dessinée
-- (Frames, aucune image ni emoji) et des « puces » qui MONTRENT le geste (touche E, souris, doigt, flèches) au lieu
-- de l'expliquer par une phrase.
type Puce = {t: string, lettre: string?, label: string?}
-- progres / compte : barre de progression (texteCompte : « 240/310 », sinon « 3/7 » ; cases : traits entre les cases ;
-- largeurCompte : place du compteur à droite de la barre). Barre ET puces : la carte s'allonge (sous-consigne).
type Vue = {titre: string, logo: string, couleur: Color3?, badge: string?, pnj: string?, puces: {Puce}, progres: number?,
	compte: number?, texteCompte: string?, largeurCompte: number?, cases: number?}

K.COULEUR_CHARBON = Color3.fromRGB(96, 96, 108)
K.COULEUR_BRONZE = Color3.fromRGB(230, 130, 60)
K.FLECHES = {t = "fleches", label = "Suis les flèches"}

local function puceAction(): Puce
	if tactile() then return {t = "doigt", label = "Touche le bouton"} end
	if manette() then return {t = "touche", lettre = "X"} end
	return {t = "touche", lettre = "E"}
end
local function pucePioche(): Puce
	if tactile() then return {t = "doigt", label = "Touche ta pioche"} end
	if manette() then return {t = "touche", lettre = "LB"} end
	return {t = "touche", lettre = tostring(joueur:GetAttribute("TouchePioche") or 1)}
end
-- flèches + geste : sur une rangée étroite (libellé du geste sur téléphone), les flèches restent sans texte
local function flechesEt(action: Puce): {Puce}
	if action.label then return {{t = "fleches"}, action} end
	return {K.FLECHES, action}
end
local function puceFrappe(): Puce
	if tactile() then return {t = "doigt", label = "Touche et maintiens"} end
	if manette() then return {t = "touche", lettre = "R2"} end
	return {t = "souris", label = "Clique"}
end

-- ===== Objectifs débutant : ce que la carte montre =====
K.TITRES_OBJ = {
	silex = "Achète la pioche de Silex !",
	cuivre = "Achète la pioche de Cuivre !",
	profondeur = "Descends à -20 m !",
	minerai = "Trouve un nouveau minerai !",
	margot = "Va voir Margot !",
	grotte = "Explore une grotte !",
}
K.COULEURS_OBJ = {
	silex = Color3.fromRGB(176, 170, 160),
	cuivre = Color3.fromRGB(222, 124, 70),
	minerai = Color3.fromRGB(120, 210, 255),
	grotte = Color3.fromRGB(170, 110, 235), -- violet des cercles « GROTTES COOP »
}

-- 10/12 : remonter de sa mine = touche H (manette Y, téléphone : bouton REMONTER), montrée telle quelle
local function puceRemonter(): Puce
	if manette() then return {t = "touche", lettre = "Y", label = "Appuie pour remonter"} end
	if tactile() then return {t = "doigt", label = "Touche REMONTER"} end
	return {t = "touche", lettre = "H", label = "Appuie pour remonter"}
end

local function vueObjectif(id: string): Vue
	local oid, but, action, trajet = decouper(id)
	local o = K.PAR_OBJ[oid]
	local vue: Vue = {titre = K.TITRES_OBJ[oid] or "", logo = "pioche", couleur = K.COULEURS_OBJ[oid], puces = {}}
	if oid == "profondeur" then
		vue.logo, vue.badge = "descente", tostring(o and o.metres or 20)
	elseif oid == "minerai" then
		vue.logo, vue.badge = "pepite", "?"
	elseif oid == "margot" then
		vue.logo = "parchemin"
	elseif oid == "grotte" then
		vue.logo, vue.pnj = "coffre", "Forge" -- trésors des grottes ; Brom, qui les a présentées
	end
	vue.pnj = K.SERVICE_PNJ[but] or vue.pnj -- portrait du nain à aller voir (nil pour la mine)
	-- sous-consigne : ce qu'il faut faire maintenant pour avancer
	local label
	if action == "acheter" then
		label = "Va chez Liesel"
	elseif action == "vendre" then
		label = "Vends ton sac à Gaspard"
	elseif action == "parler" then
		label = "Va à la taverne"
	elseif action == "miner" then
		-- 12/12 : combien il reste à miner (pièces + valeur du sac déjà rempli), en direct
		local reste = if o and o.pioche then prixPioche(o.pioche) - pieces() - (tonumber(joueur:GetAttribute("SacValeur")) or 0) else 0
		label = if reste > 0 then "Encore " .. math.ceil(reste) .. " pièces" else "Mine encore !"
	elseif action == "explorer" then
		label = if trajet == "cercle" then "Entre dans le cercle" else "Va à la mine"
	elseif action == "profondeur" then
		label = if trajet == "ici" then "Creuse vers le bas" else "Va à la mine"
	elseif oid == "minerai" and trajet == "ici" then
		label = "Creuse pour le trouver" -- 14/12 : il apparaît au bout de quelques trous (MinePrivee, surprise)
	else
		label = if trajet == "ici" then "Mine des minerais" else "Va à la mine"
	end
	if trajet == "sortie" and joueur:GetAttribute("ProfondeurMine") then
		-- d'abord remonter (H) : le but du village (Margot, Liesel…) vient après, une fois à la surface
		vue.titre, vue.logo, vue.couleur, vue.badge, vue.pnj = "Remonte à la surface !", "sortie", nil, nil, nil
		vue.puces = {puceRemonter()}
	elseif trajet == "ici" then
		local f = puceFrappe()
		vue.puces = {{t = f.t, lettre = f.lettre, label = label}}
	else
		vue.puces = {{t = "fleches", label = label}}
		-- geste pour parler au nain / monter dans le wagon (touche E, X) quand la rangée a la place
		if (trajet == "pnj" or trajet == "wagon" or trajet == "remonter") and #label <= 16 then
			local a = puceAction()
			if not a.label then table.insert(vue.puces, a) end
		end
	end
	-- barre : pièces / prix de la pioche, ou profondeur atteinte / profondeur visée (dans sa mine)
	if o and o.pioche then
		local prix = prixPioche(o.pioche)
		local p = math.min(pieces(), prix)
		vue.progres = if prix > 0 then p / prix else 1
		vue.compte = p
		vue.texteCompte = UI.milliers(p) .. "/" .. UI.milliers(prix)
		vue.largeurCompte = 132
	elseif oid == "profondeur" and trajet == "ici" then
		local cibleM = o and o.metres or 20
		local m = math.min(cibleM, math.max(tonumber(joueur:GetAttribute("RecordMine")) or 0,
			tonumber(joueur:GetAttribute("ProfondeurMine")) or 0))
		vue.progres = m / cibleM
		vue.compte = m
		vue.texteCompte = m .. "/" .. cibleM .. " m"
		vue.largeurCompte = 132
	end
	return vue
end

local function vueEtape(id: string): Vue
	if string.find(id, ":", 1, true) then return vueObjectif(id) end
	if id == "rocher" then
		if not piocheEnMain() then
			return {titre = "Prends ta pioche !", logo = "pioche", puces = {pucePioche()}}
		end
		return {titre = "Casse le rocher !", logo = "pepite", couleur = K.COULEUR_CHARBON, puces = {puceFrappe()}}
	elseif id == "wagon" then
		return {titre = "Monte dans le wagon !", logo = "wagon", puces = flechesEt(puceAction())}
	elseif id == "tunnel" then
		return {titre = "Entre dans un tunnel !", logo = "sortie", puces = {K.FLECHES}}
	elseif id == "minerais" then
		if not piocheEnMain() then
			return {titre = "Prends ta pioche !", logo = "pioche", puces = {pucePioche()}}
		end
		local n = math.min(TutoParcours.nombreMines(masque()), K.NB_MINERAIS)
		return {titre = "Mine les 4 minerais !", logo = "pepite", couleur = K.COULEUR_BRONZE, puces = {}, progres = n / K.NB_MINERAIS,
			compte = n, cases = K.NB_MINERAIS}
	elseif id == "reminer" then
		if not piocheEnMain() then
			return {titre = "Prends ta pioche !", logo = "pioche", puces = {pucePioche()}}
		end
		local n = math.min(tonumber(joueur:GetAttribute("TutoReminer")) or 0, TutoParcours.NB_REMINER)
		return {titre = "Essaie ta pioche !", logo = "pepite", couleur = K.COULEURS_OBJ.silex, puces = {},
			progres = n / TutoParcours.NB_REMINER, compte = n, texteCompte = n .. "/" .. TutoParcours.NB_REMINER}
	elseif id == "sortie" then
		if joueur:GetAttribute("ProfondeurMine") then
			return {titre = "Remonte à la surface !", logo = "sortie",
				puces = {puceRemonter()}}
		end
		return {titre = "Sors du tunnel !", logo = "sortie", puces = {K.FLECHES}}
	elseif id == "remonter" then
		return {titre = "Reprends le wagon !", logo = "wagon", puces = flechesEt(puceAction())}
	elseif id == "forge" then
		return {titre = "Va voir Brom !", logo = "enclume", pnj = "Forge", puces = flechesEt(puceAction())}
	elseif id == "pioche" then
		return {titre = "Achète la pioche de Silex !", logo = "pioche", couleur = K.COULEURS_OBJ.silex, pnj = "Outils",
			puces = flechesEt(puceAction())}
	elseif id == "equiper" then
		local puce: Puce = if tactile() then {t = "doigt", label = "Touche ton sac"}
			elseif manette() then {t = "croix", label = "Ouvre ton sac"}
			else {t = "touche", lettre = "B", label = "Ouvre ton sac"}
		return {titre = "Équipe ton épée !", logo = "epee", puces = {puce}}
	elseif id == "vente" then
		return {titre = "Vends tes minerais !", logo = "piece", pnj = "Vente", puces = flechesEt(puceAction())}
	end
	-- en expédition (grotte) : rien à guider
	return {titre = "Finis ton expédition !", logo = "casque", puces = {}}
end

-- ================= Interface : carte d'objectif =================
local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
-- petite pièce d'un dessin (coordonnées 0..1 dans une boîte carrée)
local function bout(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3, arrondi: number?,
	rotation: number?, z: number?): Frame
	local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(l, h),
		Rotation = rotation or 0, BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = z or 1, Parent = parent})
	if arrondi then coin(arrondi).Parent = f end
	return f
end
local function boiteCarree(parent: Instance, z: number): Frame
	return creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, ZIndex = z, Parent = parent}, {creer("UIAspectRatioConstraint", {AspectRatio = 1})})
end

local gui = Instance.new("ScreenGui")
gui.Name = "Tutoriel"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui:SetAttribute("TailleLibre", true) -- AdaptationTelephone : la carte gère sa taille elle-même
gui.Parent = joueur:WaitForChild("PlayerGui")

-- Tailles de base (pixels avant le UIScale de ajusterTaille)
K.LARGEUR, K.HAUTEUR = 440, 116
K.X0 = 94 -- début de la colonne de droite (après l'illustration)
local carte = creer("Frame", {Name = "Carte", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 128),
	Size = UDim2.fromOffset(K.LARGEUR, K.HAUTEUR), BackgroundColor3 = Color3.fromRGB(62, 38, 22), Parent = gui},
	{coin(0.16), trait(K.ENCRE, 3),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 232, 205), Color3.fromRGB(130, 100, 80))})})
local echelle = creer("UIScale", {Parent = carte})
local halo = creer("UIStroke", {Color = K.OR, Thickness = 2, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
-- second contour doré qui respire (UIStroke unique par objet : on le pose sur un cadre intérieur)
creer("Frame", {Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1,
	Parent = carte}, {coin(0.15), halo})
TweenService:Create(halo, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Transparency = 0.9}):Play()
UI.rivet(carte, UDim2.new(1, -10, 0, 10), 0.05)
UI.rivet(carte, UDim2.new(1, -10, 1, -10), 0.05)

-- ===== Grande illustration de l'étape (médaillon rond à gauche, qui déborde de la carte) =====
local medaillon = creer("Frame", {Name = "Illustration", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -30, 0.5, 0),
	Size = UDim2.fromOffset(114, 114), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4, Parent = carte},
	{coin(0.5), trait(Color3.fromRGB(150, 150, 158), 4),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(128, 80, 40)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(60, 36, 20)), ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 16, 9))})})})
-- lueur chaude qui respire derrière le dessin
local lueur = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82),
	BackgroundColor3 = Color3.fromRGB(255, 190, 90), BackgroundTransparency = 0.55, ZIndex = 5, Parent = medaillon}, {coin(0.5),
	creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1)})})})
TweenService:Create(lueur, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{BackgroundTransparency = 0.8, Size = UDim2.fromScale(0.95, 0.95)}):Play()
-- le dessin lui-même : se balance doucement, « pop » à chaque changement
local illus = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72),
	BackgroundTransparency = 1, ZIndex = 6, Parent = medaillon})
local echelleIllus = creer("UIScale", {Parent = illus})
illus.Rotation = -5
TweenService:Create(illus, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Rotation = 5}):Play()

-- Épée de charbon (pas dans LogosGuilde) : lame en diagonale, garde dorée, poignée en cuir
local function dessinEpee(parent: Instance)
	local b = boiteCarree(parent, 7)
	local lame = bout(b, 0.57, 0.43, 0.15, 0.66, Color3.fromRGB(80, 80, 92), 0.35, 45, 7)
	creer("UIGradient", {Rotation = 0, Color = ColorSequence.new(Color3.fromRGB(235, 235, 245), Color3.fromRGB(120, 120, 130))}).Parent = lame
	trait(K.ENCRE, 2).Parent = lame
	bout(b, 0.585, 0.415, 0.035, 0.5, Color3.fromRGB(240, 240, 255), 0.5, 45, 8).BackgroundTransparency = 0.35
	local garde = bout(b, 0.33, 0.67, 0.4, 0.1, K.OR, 0.45, 45, 9)
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 240, 170), Color3.fromRGB(190, 120, 40))}).Parent = garde
	trait(K.ENCRE, 2).Parent = garde
	local poignee = bout(b, 0.245, 0.755, 0.09, 0.2, Color3.fromRGB(120, 70, 36), 0.3, 45, 8)
	trait(K.ENCRE, 2).Parent = poignee
	local pommeau = bout(b, 0.17, 0.83, 0.13, 0.13, K.OR, 0.5, 0, 9)
	trait(K.ENCRE, 2).Parent = pommeau
	-- éclat qui brille sur la pointe
	for _, r in {0, 90} do
		local e = bout(b, 0.8, 0.2, 0.26, 0.05, Color3.new(1, 1, 1), 0.5, r, 10)
		creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1)})}).Parent = e
	end
end

local function dessiner(vue: Vue)
	for _, e in illus:GetChildren() do
		if not e:IsA("UIScale") then e:Destroy() end
	end
	if vue.logo == "epee" then
		dessinEpee(illus)
	else
		LogosGuilde.creer(vue.logo, illus, vue.couleur)
	end
	if vue.badge then
		-- numéro posé sur le dessin (tunnel n° 1)
		local p = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.82, 0.2), Size = UDim2.fromScale(0.42, 0.42),
			BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 20, Parent = illus}, {coin(0.5), trait(K.ENCRE, 2.5),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 140), Color3.fromRGB(230, 130, 20))})})
		local l = UI.texte({Text = vue.badge, Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(60, 26, 4), Size = UDim2.fromScale(1, 1),
			ZIndex = 21, Parent = p}, 40)
		l:SetAttribute("PasTraduire", true)
	end
end

-- Bulle du nain à aller voir (Brom, Gaspard) en haut à droite du médaillon
local bullePnj = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 12), Size = UDim2.fromOffset(46, 46),
	BackgroundColor3 = Color3.fromRGB(30, 22, 16), ZIndex = 12, Visible = false, Parent = medaillon}, {coin(0.5), trait(K.OR, 3)})
local vues: {[string]: ViewportFrame} = {}
K.NOMS_PNJ = {Vente = "Gaspard", Outils = "Liesel", Forge = "Brom", Taverne = "Margot"}
local initiale = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = K.OR, Size = UDim2.fromScale(1, 1), ZIndex = 13, Parent = bullePnj}, 30)
local pnjAffiche: string? = nil
-- Un ViewportFrame par nain : UI.portrait y garde son clone (« Objet »). Les portraits sont pris au village, quand les nains
-- sont chargés (streaming) : dans la mine, le bon visage reste affiché au lieu d'une initiale.
local function cadrePortrait(service: string): ViewportFrame
	local cadre = vues[service]
	if not cadre then
		cadre = creer("ViewportFrame", {Name = "Portrait" .. service, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 13,
			Visible = false, Parent = bullePnj}, {coin(0.5)})
		vues[service] = cadre
	end
	return cadre
end
local function portraitPret(cadre: ViewportFrame): boolean
	return cadre:FindFirstChild("Objet") ~= nil
end
local function prechargerPortraits()
	for service in K.NOMS_PNJ do
		local cadre = cadrePortrait(service)
		if not portraitPret(cadre) then
			pcall(UI.portrait, service, cadre)
		end
	end
end
local function montrerPortrait()
	for _, cadre in vues do
		cadre.Visible = false
	end
	bullePnj.Visible = pnjAffiche ~= nil
	if not pnjAffiche then return end
	local cadre = cadrePortrait(pnjAffiche)
	if not portraitPret(cadre) then
		pcall(UI.portrait, pnjAffiche, cadre)
	end
	local ok = cadre:FindFirstChild("Objet") ~= nil or cadre:FindFirstChild("ObjetProvisoire") ~= nil
	cadre.Visible = ok
	initiale.Text = string.sub(K.NOMS_PNJ[pnjAffiche] or "?", 1, 1)
	initiale.Visible = not ok
end

-- pastille du numéro d'étape (en bas à droite du médaillon)
local pastilleNumero = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(36, 36),
	BackgroundColor3 = Color3.fromRGB(150, 96, 30), ZIndex = 14, Parent = medaillon}, {coin(0.5), trait(K.ENCRE, 2),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(190, 120, 40))})})
local numero = UI.texte({Text = "1", Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(60, 30, 8), Size = UDim2.fromScale(1, 1),
	ZIndex = 15, Parent = pastilleNumero}, 24)
numero:SetAttribute("PasTraduire", true)
local echellePastille = creer("UIScale", {Parent = pastilleNumero})

-- ===== Frise des 9 étapes (en haut) =====
K.TAILLE_POINT, K.ECART_POINT = 13, 6
local filFrise = creer("Frame", {Name = "FilFrise", Position = UDim2.fromOffset(K.X0 + 4, 14), Size = UDim2.fromOffset(0, 3),
	BackgroundColor3 = Color3.fromRGB(28, 18, 12), BorderSizePixel = 0, ZIndex = 2, Parent = carte}, {coin(0.5)})
local frise = creer("Frame", {Position = UDim2.fromOffset(K.X0, 9), Size = UDim2.fromOffset(0, K.TAILLE_POINT),
	BackgroundTransparency = 1, ZIndex = 3, Parent = carte}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, K.ECART_POINT), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})})
local points: {Frame} = {}
local echellesPoints: {UIScale} = {}
local bouclePoint: Tween? = nil
-- n points (9 étapes du tuto, puis 5 objectifs débutant) : refaite seulement au changement de chaîne
local function construireFrise(n: number)
	if bouclePoint then
		bouclePoint:Cancel()
		bouclePoint = nil
	end
	for _, pt in points do
		pt:Destroy()
	end
	table.clear(points)
	table.clear(echellesPoints)
	local largeurFrise = n * K.TAILLE_POINT + (n - 1) * K.ECART_POINT
	filFrise.Size = UDim2.fromOffset(largeurFrise - 8, 3)
	frise.Size = UDim2.fromOffset(largeurFrise, K.TAILLE_POINT)
	for i = 1, n do
		points[i] = creer("Frame", {LayoutOrder = i, Size = UDim2.fromOffset(K.TAILLE_POINT, K.TAILLE_POINT), BackgroundColor3 = Color3.fromRGB(60, 44, 32),
			ZIndex = 3, Parent = frise}, {coin(0.5), trait(K.ENCRE, 1.5)})
		echellesPoints[i] = creer("UIScale", {Parent = points[i]})
	end
end
construireFrise(K.NB_ETAPES)

-- ===== Consigne (gros texte) =====
local titre = UI.texte({Text = "", Font = Enum.Font.FredokaOne, TextColor3 = K.OR, Position = UDim2.fromOffset(K.X0, 25),
	Size = UDim2.new(1, -K.X0 - 14, 0, 42), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = carte}, 36)
UI.dore(titre, 2.5)

-- ===== Rangée du bas : puces de geste, ou barre des minerais =====
local rangee = creer("Frame", {Name = "Puces", Position = UDim2.fromOffset(K.X0, 72), Size = UDim2.new(1, -K.X0 - 14, 0, 36),
	BackgroundTransparency = 1, ZIndex = 3, Parent = carte}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})})
K.LARGEUR_COMPTE = 74
local barre = creer("Frame", {Position = UDim2.fromOffset(K.X0, 77), Size = UDim2.new(1, -K.X0 - 22 - K.LARGEUR_COMPTE, 0, 26),
	BackgroundColor3 = Color3.fromRGB(28, 18, 12), ZIndex = 3, Visible = false, Parent = carte}, {coin(0.5), trait(K.ENCRE, 2.5)})
local remplissage = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4, Parent = barre}, {coin(0.5),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 200)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 196, 70)), ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 110, 30))})})})
-- une case par minerai : un trait entre chaque minerai (cachés pour les barres sans cases : pièces, profondeur)
local separateurs: {Frame} = {}
for i = 1, K.NB_MINERAIS - 1 do
	separateurs[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(i / K.NB_MINERAIS, 0.5), Size = UDim2.new(0, 2, 1, -8),
		BackgroundColor3 = K.ENCRE, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 5, Parent = barre})
end
local compte = UI.texte({Text = "", Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0, 90), Size = UDim2.fromOffset(K.LARGEUR_COMPTE, 38), TextXAlignment = Enum.TextXAlignment.Right,
	Visible = false, ZIndex = 4, Parent = carte}, 32)
UI.dore(compte, 2.5)
compte:SetAttribute("PasTraduire", true)

-- reflet doré qui balaie la carte toutes les 3,5 s (attire l'œil sans gêner la lecture)
local clip = creer("Frame", {Name = "Reflet", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
	Parent = carte}, {coin(0.16)})
local reflet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.3, 0.5), Size = UDim2.new(0, 70, 2, 0),
	Rotation = 20, BackgroundColor3 = Color3.fromRGB(255, 250, 225), BorderSizePixel = 0, ZIndex = 2, Parent = clip},
	{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1)})})})
task.spawn(function()
	while carte.Parent do
		reflet.Position = UDim2.fromScale(-0.3, 0.5)
		TweenService:Create(reflet, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Position = UDim2.fromScale(1.3, 0.5)}):Play()
		task.wait(3.5)
	end
end)
-- anneau du médaillon qui respire
local anneau = medaillon:FindFirstChildOfClass("UIStroke") :: UIStroke
TweenService:Create(anneau, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Color = K.OR, Thickness = 5}):Play()

-- ===== Puces de geste (dessinées, animées en boucle) =====
local bouclesPuces: {Tween} = {}
local function boucler(o: Instance, info: TweenInfo, props: {[string]: any})
	local tw = TweenService:Create(o, info, props)
	tw:Play()
	table.insert(bouclesPuces, tw)
end
K.APPUI = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true, 0.7)

-- touche de clavier / bouton de manette qui s'enfonce en rythme
local function iconeTouche(parent: Instance, lettre: string)
	local largeur = 30 + math.max(0, #lettre - 1) * 12
	local socle = creer("Frame", {Size = UDim2.fromOffset(largeur, 30), BackgroundColor3 = Color3.fromRGB(110, 80, 50), ZIndex = 5,
		LayoutOrder = 1, Parent = parent}, {coin(0.25), trait(K.ENCRE, 2)})
	local face = creer("Frame", {Size = UDim2.new(1, 0, 1, -5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 6, Parent = socle}, {coin(0.25),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 248, 225), Color3.fromRGB(220, 196, 150))})})
	local l = UI.texte({Text = lettre, Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(50, 26, 8), Size = UDim2.new(1, -4, 1, -2),
		Position = UDim2.fromOffset(2, 1), ZIndex = 7, Parent = face}, 22)
	l:SetAttribute("PasTraduire", true)
	boucler(face, K.APPUI, {Position = UDim2.fromOffset(0, 4)})
end

-- souris : bouton gauche qui clignote (clic)
local function iconeSouris(parent: Instance)
	local b = creer("Frame", {Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, ZIndex = 5, LayoutOrder = 1, Parent = parent})
	local corps = bout(b, 0.5, 0.55, 0.62, 0.88, Color3.fromRGB(238, 232, 220), 0.45, 0, 5)
	trait(K.ENCRE, 2).Parent = corps
	local gauche = bout(b, 0.355, 0.3, 0.27, 0.34, Color3.fromRGB(255, 150, 40), 0.4, 0, 6)
	bout(b, 0.5, 0.3, 0.04, 0.34, K.ENCRE, nil, 0, 7)
	boucler(gauche, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true, 0.4),
		{BackgroundColor3 = Color3.fromRGB(255, 240, 170)})
end

-- doigt qui touche l'écran : une onde part du bout du doigt
local function iconeDoigt(parent: Instance)
	local b = creer("Frame", {Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, ZIndex = 5, LayoutOrder = 1, Parent = parent})
	local onde = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.22), Size = UDim2.fromScale(0.25, 0.25),
		BackgroundTransparency = 1, ZIndex = 5, Parent = b}, {coin(0.5)})
	local trOnde = trait(K.JAUNE, 2.5)
	trOnde.Parent = onde
	boucler(onde, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), {Size = UDim2.fromScale(0.95, 0.95)})
	boucler(trOnde, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), {Transparency = 1})
	local main = bout(b, 0.56, 0.82, 0.62, 0.36, Color3.fromRGB(255, 205, 160), 0.45, 0, 6)
	trait(K.ENCRE, 2).Parent = main
	local doigt = bout(b, 0.42, 0.5, 0.26, 0.66, Color3.fromRGB(255, 214, 172), 0.5, 0, 7)
	trait(K.ENCRE, 2).Parent = doigt
	bout(b, 0.42, 0.27, 0.15, 0.13, Color3.fromRGB(255, 240, 225), 0.5, 0, 8)
end

-- croix directionnelle de manette, flèche de droite allumée
local function iconeCroix(parent: Instance)
	local b = creer("Frame", {Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, ZIndex = 5, LayoutOrder = 1, Parent = parent})
	for _, r in {0, 90} do
		local f = bout(b, 0.5, 0.5, 0.86, 0.3, Color3.fromRGB(60, 60, 68), 0.25, r, 5)
		trait(K.ENCRE, 2).Parent = f
	end
	local droite = bout(b, 0.79, 0.5, 0.26, 0.24, Color3.fromRGB(255, 150, 40), 0.25, 0, 6)
	boucler(droite, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true, 0.4),
		{BackgroundColor3 = Color3.fromRGB(255, 240, 170)})
end

-- deux chevrons dorés qui avancent (« suis les flèches »)
local function iconeFleches(parent: Instance)
	local b = creer("Frame", {Size = UDim2.fromOffset(34, 30), BackgroundTransparency = 1, ZIndex = 5, LayoutOrder = 1, Parent = parent})
	for k = 0, 1 do
		local zone = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.32 + k * 0.36, 0.5),
			Size = UDim2.fromScale(0.72, 0.8), Rotation = -90, BackgroundTransparency = 1, ZIndex = 5 + k, Parent = b})
		LogosGuilde.creer("chevron", zone, K.OR)
		boucler(zone, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, k * 0.12),
			{Position = UDim2.fromScale(0.42 + k * 0.36, 0.5)})
	end
end

local function creerPuce(p: Puce, ordre: number)
	local puce = creer("Frame", {Name = "Puce", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36),
		BackgroundColor3 = Color3.fromRGB(34, 21, 12), BackgroundTransparency = 0.1, LayoutOrder = ordre, ZIndex = 4, Parent = rangee},
		{coin(0.5), trait(K.OR, 2, 0.35),
		creer("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, if p.label then 12 else 4)}),
		creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
			VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})})
	if p.t == "touche" then
		iconeTouche(puce, p.lettre or "E")
	elseif p.t == "souris" then
		iconeSouris(puce)
	elseif p.t == "doigt" then
		iconeDoigt(puce)
	elseif p.t == "croix" then
		iconeCroix(puce)
	elseif p.t == "fleches" then
		iconeFleches(puce)
	end
	if p.label then
		local l = creer("TextLabel", {Text = p.label, Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = K.CREME,
			AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 5,
			Parent = puce})
		creer("UIStroke", {Thickness = 1.5, Color = K.ENCRE, Parent = l})
	end
	UI.pop(puce, 0.6)
end

local echelleBase = 1
local rebond = 0 -- petit « pop » à l'arrivée d'une étape (s'amortit dans la boucle d'affichage)
local function ajusterTaille()
	local cam = workspace.CurrentCamera
	local vx = if cam then cam.ViewportSize.X else 1000
	local vy = if cam then cam.ViewportSize.Y else 800
	-- 10/12 : carte plus grande (textes plus gros) ; sur téléphone, calée sur la hauteur (lisible sur 390 px de haut)
	local s = math.clamp((vx - 40) / (K.LARGEUR + 40), 0.55, 0.9)
	if StyleNain.estMobile() then s = math.min(s, math.clamp(vy / 390 * 0.5, 0.46, 0.62)) end -- 11/12 : plus petite, elle tient en haut à côté de la plaque de vie
	echelleBase = s
end

-- ================= Placement : jamais par-dessus un autre texte =================
-- Toutes les 0,5 s, on relève ce que les autres interfaces affichent en haut de l'écran (bandeau de profondeur, annonce du
-- boss, notifications…) et on pose la carte au premier endroit libre en dessous. Les branches invisibles sont ignorées.
local GuiService = game:GetService("GuiService")
local cibleY = 128
local function solide(o: GuiObject): boolean
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		local t = o :: any
		if t.Text ~= "" and t.TextTransparency < 0.9 then return true end
	elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then
		local im = o :: any
		if im.Image ~= "" and im.ImageTransparency < 0.9 then return true end
	end
	return o.BackgroundTransparency < 0.85
end
local function zonesOccupees(gauche: number, droite: number, basMax: number): {{number}}
	local zones = {}
	local cam = workspace.CurrentCamera
	local ecran = if cam then cam.ViewportSize else Vector2.new(1000, 800)
	local inset = GuiService:GetGuiInset()
	-- clipHaut / clipBas : bornes du plus proche parent qui coupe ses enfants (ClipsDescendants) ; 06/12 : sans ça, les
	-- rayons qui tournent derrière le portrait du boss (coupés par sa carte) repoussaient la carte bien trop bas
	local function visiter(o: Instance, decalage: number, clipHaut: number, clipBas: number)
		for _, enfant in o:GetChildren() do
			if enfant:IsA("GuiObject") then
				if enfant.Visible then
					local pos, taille = enfant.AbsolutePosition, enfant.AbsoluteSize
					local haut = math.max(pos.Y + decalage, clipHaut)
					local bas = math.min(pos.Y + decalage + taille.Y, clipBas)
					-- les cadres plein écran (voiles, conteneurs) ne comptent pas, leurs enfants si
					local plein = taille.X > ecran.X * 0.7 or taille.Y > ecran.Y * 0.5
					if not plein and taille.X > 4 and bas - haut > 4 and haut < basMax and bas > 0
						and pos.X < droite and pos.X + taille.X > gauche and solide(enfant) then
						table.insert(zones, {haut, bas})
					end
					if enfant.ClipsDescendants then
						visiter(enfant, decalage, haut, bas)
					else
						visiter(enfant, decalage, clipHaut, clipBas)
					end
				end
			elseif enfant:IsA("Folder") then
				visiter(enfant, decalage, clipHaut, clipBas)
			end
		end
	end
	for _, sg in joueur.PlayerGui:GetChildren() do
		if sg:IsA("ScreenGui") and sg.Enabled and sg ~= gui then
			visiter(sg, if sg.IgnoreGuiInset then 0 else inset.Y, -math.huge, math.huge)
		end
	end
	return zones
end
local function placeLibre(): number
	local cam = workspace.CurrentCamera
	local ecran = if cam then cam.ViewportSize else Vector2.new(1000, 800)
	local s = echelleBase
	local largeur = (K.LARGEUR + 30) * s
	local hauteur = carte.Size.Y.Offset * s
	local centre = ecran.X / 2 + 14
	local depart = if StyleNain.estMobile() then 8 else 62
	-- dans sa mine : la carte se colle juste sous le bandeau des couches (CoucheMine, en haut au centre)
	local couche = joueur.PlayerGui:FindFirstChild("CoucheMine")
	local bandeau = couche and couche:IsA("ScreenGui") and couche.Enabled and couche:FindFirstChild("Bandeau")
	if bandeau and bandeau:IsA("GuiObject") and bandeau.Visible and bandeau.AbsoluteSize.Y > 0 then
		local bas = bandeau.AbsolutePosition.Y + bandeau.AbsoluteSize.Y
		-- bandeau encore en train de descendre (il arrive par le haut) : sa place finale, pas sa place du moment
		bas = math.max(bas, (bandeau.Position :: UDim2).Y.Offset + bandeau.AbsoluteSize.Y)
		if bas > 0 then
			depart = math.max(depart, bas + 6)
		end
	end
	local basMax = ecran.Y * 0.45
	-- 11/12 : sur téléphone, seul ce qui est vraiment au milieu compte (la plaque de vie et le combo, à gauche, poussaient la
	-- carte jusque sur le personnage)
	local demi = if StyleNain.estMobile() then largeur * 0.25 else largeur / 2
	local zones = zonesOccupees(centre - demi - (if StyleNain.estMobile() then 0 else 30 * s), centre + demi, basMax + hauteur)
	local y = depart
	for _ = 1, 40 do
		local bouge = false
		for _, z in zones do
			if y < z[2] and y + hauteur > z[1] then
				y = z[2] + 8
				bouge = true
			end
		end
		if not bouge then break end
	end
	return math.min(y, basMax)
end

-- ================= Interface : flèche au bord de l'écran =================
local function chevron(parent: Instance, taille: number, couleur: Color3, z: number): Frame
	local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(taille, taille), BackgroundTransparency = 1,
		ZIndex = z, Parent = parent})
	local l, e = taille * 0.62, taille * 0.2
	for k = -1, 1, 2 do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, k * taille * 0.2), Size = UDim2.fromOffset(l, e),
			Rotation = k * -45, BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = z, Parent = f}, {coin(0.5), trait(K.ENCRE, 2)})
	end
	return f
end
local flecheBord = creer("Frame", {Name = "FlecheBord", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(70, 70),
	BackgroundColor3 = Color3.fromRGB(40, 24, 14), BackgroundTransparency = 0.25, Visible = false, Parent = gui}, {coin(0.5), trait(K.OR, 3)})
local flecheChevron = chevron(flecheBord, 40, K.OR, 2)
flecheChevron.Position = UDim2.new(0.5, 4, 0.5, 0)
local flecheDist = UI.texte({Text = "", Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(90, 18), Parent = flecheBord}, 15)
creer("UIStroke", {Thickness = 2, Color = K.ENCRE, Parent = flecheDist})

-- tampon central (« BIEN JOUÉ ! », « TUTORIEL TERMINÉ ! »)
local scene = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui})

-- ================= Monde : chevrons au sol, balise, surbrillance =================
local dossier = Instance.new("Folder")
dossier.Name = "TutoGuidage"
dossier.Parent = workspace

local function piece(props: {[string]: any}): BasePart
	local classe = props.Classe or "Part"
	props.Classe = nil
	local p: any = Instance.new(classe)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	for k, v in props do
		p[k] = v
	end
	p.Parent = dossier
	return p
end

K.NB_CHEVRONS = 26
K.ESPACE = 3.2 -- studs entre deux chevrons
K.PORTEE = K.NB_CHEVRONS * K.ESPACE
K.BRAS_G = CFrame.lookAt(Vector3.new(-0.55, 0, -0.1), Vector3.new(-0.55, 0, -0.1) + Vector3.new(-1.1, 0, 1.2))
K.BRAS_D = CFrame.lookAt(Vector3.new(0.55, 0, -0.1), Vector3.new(0.55, 0, -0.1) + Vector3.new(1.1, 0, 1.2))
-- 08/12 : chaque chevron = 2 bras lumineux + 2 halos plus larges dessous ; une vague de lumière court vers la cible
-- (le chevron qu'elle traverse blanchit, se soulève et se cabre), les chevrons apparaissent / s'effacent en fondu.
local brasPieces: {BasePart} = {} -- coeurs (2 par chevron)
V.haloPieces = {} -- halos (2 par chevron)
for i = 1, K.NB_CHEVRONS * 2 do
	brasPieces[i] = piece({Name = "Chevron", Size = Vector3.new(0.55, 0.2, 2.2), Color = K.OR, Transparency = 1})
	V.haloPieces[i] = piece({Name = "ChevronHalo", Size = Vector3.new(1.25, 0.06, 2.9), Color = K.ORANGE, Transparency = 1})
end
K.HALO_G = K.BRAS_G * CFrame.new(0, -0.08, 0)
K.HALO_D = K.BRAS_D * CFrame.new(0, -0.08, 0)
K.CACHE = CFrame.new(0, -5000, 0)

-- ondes au sol autour de la cible (PNJ, sortie) : deux disques lumineux qui s'élargissent et s'effacent
V.ondesSol = {}
for i = 1, 2 do
	V.ondesSol[i] = piece({Name = "OndeSol", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 2, 2), Color = K.JAUNE, Transparency = 1})
end

-- balise : colonne de lumière + flèche qui rebondit au-dessus de la cible
local colonne = piece({Name = "Colonne", Classe = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(70, 1.4, 1.4), Color = K.OR,
	Transparency = 1})
local ancre = piece({Name = "Ancre", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1})
V.panneauCible = creer("BillboardGui", {Name = "TutoCible", Size = UDim2.fromOffset(170, 110), StudsOffset = Vector3.new(0, 7, 0),
	AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 2000, Enabled = false, Adornee = ancre, Parent = gui})
V.nomCible = UI.texte({Text = "", Font = Enum.Font.LuckiestGuy, TextColor3 = K.OR, Size = UDim2.new(1, 0, 0, 28), Parent = V.panneauCible}, 26)
UI.dore(V.nomCible, 2)
V.distCible = UI.texte({Text = "", Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(0, 28),
	Size = UDim2.new(1, 0, 0, 18), Parent = V.panneauCible}, 16)
creer("UIStroke", {Thickness = 2, Color = K.ENCRE, Parent = V.distCible})
V.chevronCible = chevron(V.panneauCible, 54, K.OR, 2)
V.chevronCible.Rotation = 90
V.chevronCible.Position = UDim2.new(0.5, 0, 0, 78)

-- contour orange de l'objet à repérer (tunnel n° 1, minerai visé, wagonnet du quai)
V.surbrillance = Instance.new("Highlight")
V.surbrillance.Name = "TutoContour"
V.surbrillance.FillColor = K.ORANGE
V.surbrillance.OutlineColor = K.ORANGE
V.surbrillance.FillTransparency = 0.8
V.surbrillance.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
V.surbrillance.Enabled = false
V.surbrillance.Parent = gui

-- « ! » au-dessus de l'objet à repérer (refait le 08/12, bien plus voyant) : grosse pastille dorée avec un « ! »
-- crème qui se dandine, couronne de rayons qui tourne, deux ondes qui s'élargissent, étincelles en orbite,
-- apparition en « pop », rebond, et une lumière qui éclaire l'objet (utile dans la mine sombre).
-- Taille en studs + minimum en pixels : visible de loin comme de près.
V.ancreMarqueur = piece({Name = "AncreMarqueur", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1})
V.lumiereMarqueur = creer("PointLight", {Color = K.ORANGE, Brightness = 2.2, Range = 12, Shadows = false, Parent = V.ancreMarqueur})
V.marqueur = creer("BillboardGui", {Name = "TutoExclamation", Size = UDim2.new(5, 50, 5, 50), AlwaysOnTop = true, LightInfluence = 0,
	MaxDistance = 800, Enabled = false, ClipsDescendants = false, Adornee = V.ancreMarqueur, Parent = gui})
V.corpsMarqueur = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = V.marqueur})
V.echelleMarqueur = creer("UIScale", {Parent = V.corpsMarqueur})
local function rond(props: {[string]: any}, enfants: {Instance}?): Frame
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position = props.Position or UDim2.fromScale(0.5, 0.5)
	props.Parent = props.Parent or V.corpsMarqueur
	local f = creer("Frame", props, enfants)
	coin(0.5).Parent = f
	return f
end
-- rayons (chaque barre traverse le centre : 2 rayons ; 8 barres = 16 rayons, la pastille cache le milieu)
local rayons: {Frame} = {}
for i = 1, 8 do
	rayons[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(if i % 2 == 0 then 0.95 else 1.2, 0.07), BackgroundColor3 = K.JAUNE, BorderSizePixel = 0,
		Parent = V.corpsMarqueur}, {creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(0.7, 0.35),
			NumberSequenceKeypoint.new(1, 1)})})})
end
-- halo doux et ondes
V.haloMarqueur = rond({Size = UDim2.fromScale(0.9, 0.9), BackgroundColor3 = K.ORANGE, BackgroundTransparency = 0.5}, {
	creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.6),
		NumberSequenceKeypoint.new(1, 1)})})})
V.ondesMarqueur = {}
for i = 1, 2 do
	local traitOnde = trait(K.JAUNE, 4)
	local f = rond({Size = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, {traitOnde})
	V.ondesMarqueur[i] = {f = f, s = traitOnde}
end
-- pastille
local pastille = rond({Size = UDim2.fromScale(0.56, 0.56), BackgroundColor3 = Color3.new(1, 1, 1)}, {
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 110)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 165, 30)), ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 90, 10))})}),
	trait(Color3.fromRGB(60, 26, 4), 4),
})
local reflet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.42, 0.1), Size = UDim2.fromScale(0.5, 0.22),
	BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, Rotation = -18, Parent = pastille}, {coin(0.5)})
V.texteMarqueur = UI.texte({Text = "!", Font = Enum.Font.FredokaOne, TextColor3 = K.CREME, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.9, 0.9), TextScaled = true, Parent = pastille}, 220)
V.texteMarqueur:SetAttribute("PasTraduire", true)
creer("UIStroke", {Thickness = 4, Color = Color3.fromRGB(70, 28, 4), Parent = V.texteMarqueur})
-- étincelles en orbite
local etincelles: {Frame} = {}
for i = 1, 5 do
	etincelles[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.07, 0.07), Rotation = 45,
		BackgroundColor3 = K.CREME, BorderSizePixel = 0, Parent = V.corpsMarqueur})
end
V.popMarqueur = 1 -- 0 → 1 : apparition en « pop »
V.objetMarque = nil

-- animation du « ! » (appelée à chaque image quand il est affiché)
local function animerMarqueur(dt: number, t: number)
	V.popMarqueur = math.min(1, V.popMarqueur + dt / 0.5)
	local x = V.popMarqueur - 1
	local pop = 1 + 2.7 * x * x * x + 1.7 * x * x -- easing « back » : grossit, dépasse un peu, revient
	local battement = 1 + 0.07 * math.max(0, math.sin(t * 6)) ^ 6 -- petit coup de cœur régulier
	V.echelleMarqueur.Scale = math.max(0.01, pop * battement)
	for i, r in rayons do
		r.Rotation = t * 35 + i * 22.5
		r.BackgroundTransparency = 0.15 + 0.25 * (0.5 + 0.5 * math.sin(t * 4 + i))
	end
	V.haloMarqueur.BackgroundTransparency = 0.45 + 0.2 * (0.5 + 0.5 * math.sin(t * 3))
	for i, o in V.ondesMarqueur do
		local ph = (t / 1.2 + (i - 1) * 0.5) % 1
		local d = 0.5 + 0.75 * ph
		o.f.Size = UDim2.fromScale(d, d)
		o.s.Transparency = 0.1 + 0.9 * ph
		o.s.Thickness = 5 - 3 * ph
	end
	V.texteMarqueur.Rotation = math.sin(t * 5) * 9 -- se dandine
	reflet.BackgroundTransparency = 0.5 + 0.2 * math.sin(t * 2)
	for i, e in etincelles do
		local a = t * 1.6 + i * (math.pi * 2 / #etincelles)
		local rr = 0.36 + 0.04 * math.sin(t * 3 + i)
		e.Position = UDim2.fromScale(0.5 + rr * math.cos(a), 0.5 + rr * math.sin(a))
		e.BackgroundTransparency = 0.6 * (0.5 + 0.5 * math.sin(t * 7 + i * 2))
		e.Rotation = 45 + t * 120
	end
	V.lumiereMarqueur.Brightness = 1.6 + 1.2 * (0.5 + 0.5 * math.sin(t * 3))
end

-- haut de l'objet (pour poser le « ! » au-dessus)
local function sommet(o: Instance): Vector3?
	if o:IsA("BasePart") then return o.Position + Vector3.new(0, o.Size.Y / 2, 0) end
	if o:IsA("Model") then
		local cf, taille = o:GetBoundingBox()
		return cf.Position + Vector3.new(0, taille.Y / 2, 0)
	end
	return nil
end

-- ================= Chemin =================
V.chemin = {}
V.cheminVers = nil
local cheminDepuis: Vector3? = nil
V.cheminCalcul = false
V.dernierCalcul = 0

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Exclude
local function sol(p: Vector3): Vector3
	filtre.FilterDescendantsInstances = {dossier, joueur.Character :: any}
	local r = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), filtre)
	return if r then r.Position else p
end

local function ligneDroite(a: Vector3, b: Vector3): {Vector3}
	local pts = {}
	local d = (b - a).Magnitude
	local n = math.clamp(math.floor(d / 6), 1, 40)
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		table.insert(pts, if i == 0 or i == n then p else sol(p))
	end
	return pts
end

-- Raccourci possible entre a et b (06/12) : rien à hauteur de taille sur le trajet, et un sol continu dessous
-- (pas de trou ni de marche de plus de 3,5 studs entre deux relevés).
local function libre(a: Vector3, b: Vector3): boolean
	filtre.FilterDescendantsInstances = {dossier, joueur.Character :: any}
	local haut = Vector3.new(0, 2.6, 0)
	local dir = (b + haut) - (a + haut)
	if dir.Magnitude < 0.5 then return true end
	if workspace:Spherecast(a + haut, 1.1, dir, filtre) then return false end
	local n = math.max(1, math.floor(dir.Magnitude / 4))
	local avant = sol(a).Y
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		local y = sol(p).Y
		if math.abs(y - avant) > 3.5 then return false end
		avant = y
	end
	return true
end

-- Chemin de PathfindingService tendu comme une ficelle : depuis chaque point, on file droit vers le point le plus
-- lointain encore atteignable en ligne droite (les détours inutiles autour des rails, bancs, lanternes disparaissent).
local function simplifier(pts: {Vector3}): {Vector3}
	if #pts <= 2 then return pts end
	local res = {pts[1]}
	local i = 1
	while i < #pts do
		local j = math.min(#pts, i + 40)
		local essais = 0
		while j > i + 1 and not libre(pts[i], pts[j]) do
			j -= 1
			essais += 1
			if essais % 15 == 0 then task.wait() end -- calcul étalé sur plusieurs images (pas d'à-coup)
		end
		-- ligne droite redécoupée au sol (les chevrons suivent le relief)
		local seg = ligneDroite(pts[i], pts[j])
		for k = 2, #seg do
			table.insert(res, seg[k])
		end
		i = j
	end
	return res
end

local agent = PathfindingService:CreatePath({AgentRadius = 2.2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4})
local function recalculer(depart: Vector3, but: Vector3)
	if V.cheminCalcul then return end
	V.cheminCalcul = true
	V.dernierCalcul = os.clock()
	task.spawn(function()
		local ok = pcall(function()
			agent:ComputeAsync(depart, but)
		end)
		local pts = {}
		if ok and agent.Status == Enum.PathStatus.Success then
			for _, w in agent:GetWaypoints() do
				table.insert(pts, w.Position)
			end
		end
		if #pts < 2 then
			pts = ligneDroite(depart, but)
		else
			pts = simplifier(pts)
		end
		V.chemin, V.cheminVers, cheminDepuis = pts, but, depart
		V.cheminCalcul = false
	end)
end

-- ================= Boucle d'affichage =================
local etapeActuelle: string? = nil
local cibleActuelle: Vector3? = nil
local nomActuel: string? = nil
local objetActuel: Instance? = nil
local guidageVisible = false
local montre = true -- carte et guidage montrés (cachés pendant scènes, cinématiques, fenêtres)

-- Dès que le joueur a interagi avec l'objet marqué (invite du wagonnet, cercle du tunnel…), son « ! » et son contour
-- s'effacent ; ils réapparaissent sur l'objet suivant (ou sur le même au bout de 20 s s'il ne s'est rien passé).
local objetFait: Instance? = nil
local tFait = 0
local function interactionFaite()
	if objetActuel then
		objetFait, tFait = objetActuel, os.clock()
	end
end
ProximityPromptService.PromptTriggered:Connect(function(invite)
	local o = objetActuel
	if not o then return end
	local proche = invite:IsDescendantOf(o)
	local p = invite.Parent
	if not proche and cibleActuelle then
		local pos = if p and p:IsA("BasePart") then p.Position elseif p and p:IsA("Attachment") then p.WorldPosition else nil
		proche = pos ~= nil and (pos - (cibleActuelle :: Vector3)).Magnitude < 15
	end
	if proche then interactionFaite() end
end)
local function dejaFait(): boolean
	return objetFait ~= nil and objetFait == objetActuel and os.clock() - tFait < 20
end

local function cacherChevrons()
	for _, b in brasPieces do
		b.CFrame = K.CACHE
	end
	for _, b in V.haloPieces do
		b.CFrame = K.CACHE
	end
	for _, o in V.ondesSol do
		o.CFrame = K.CACHE
	end
end

local function cinematique(): boolean
	local cam = workspace.CurrentCamera
	return (cam and cam.CameraType == Enum.CameraType.Scriptable) or joueur:GetAttribute("GuideActif") == true
end

local temps = 0
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	if not gui.Enabled then return end
	-- carte : glisse vers sa place libre puis reste fixe, petit pop à chaque nouvelle étape
	local yActuel = carte.Position.Y.Offset
	local yVise = cibleY -- 06/12 : carte fixe (plus de flottement)
	carte.Position = UDim2.new(0.5, 14, 0, yActuel + (yVise - yActuel) * math.min(1, dt * 9))
	rebond = rebond * math.exp(-dt * 7)
	echelle.Scale = echelleBase * (1 - rebond) -- 0,7 → 1 en ~0,4 s
	echellePastille.Scale = 1 + 0.12 * math.max(0, math.sin(temps * 3))
	local r = racine()
	local cam = workspace.CurrentCamera
	local afficher = montre and guidageVisible and cibleActuelle ~= nil and r ~= nil and not cinematique()
	if not afficher or not r or not cam then
		cacherChevrons()
		colonne.Transparency = 1
		V.panneauCible.Enabled = false
		flecheBord.Visible = false
		V.surbrillance.Enabled = false
		V.marqueur.Enabled = false
		return
	end
	local but = cibleActuelle :: Vector3
	local pos = r.Position
	local dist = (but - pos).Magnitude

	-- balise
	local pulse = 0.5 + 0.5 * math.sin(temps * 3)
	colonne.CFrame = CFrame.new(but + Vector3.new(0, 34, 0)) * CFrame.Angles(0, 0, math.rad(90))
	-- colonne discrète, cachée de près (le néon éblouit quand la caméra la touche)
	colonne.Transparency = if dist < 24 then 1 else 0.86 + 0.08 * pulse
	ancre.CFrame = CFrame.new(but)
	-- objet entouré : le « ! » suffit au-dessus de lui (pas de second panneau)
	V.panneauCible.Enabled = dist > 6 and not (objetActuel and objetActuel.Parent)
	V.panneauCible.StudsOffset = Vector3.new(0, 7 + math.abs(math.sin(temps * 3.2)) * 1.2, 0)
	V.nomCible.Text = nomActuel or ""
	V.distCible.Text = math.floor(dist / 2 + 0.5) .. " m"

	-- contour orange + « ! » de l'objet à repérer (effacés dès que le joueur l'a utilisé)
	if etapeActuelle == "tunnel" and objetActuel and dist < 4.5 then
		interactionFaite() -- entré dans le cercle du tunnel
	end
	local haut = objetActuel and objetActuel.Parent and sommet(objetActuel)
	if objetActuel and haut and not dejaFait() then
		V.surbrillance.Adornee = objetActuel
		V.surbrillance.Enabled = true
		V.surbrillance.FillTransparency = 0.7 + 0.2 * pulse
		V.surbrillance.OutlineTransparency = 0.15 * pulse
		if V.objetMarque ~= objetActuel or not V.marqueur.Enabled then
			V.objetMarque = objetActuel
			V.popMarqueur = 0 -- nouvel objet : le « ! » réapparaît en « pop »
		end
		V.ancreMarqueur.CFrame = CFrame.new(haut + Vector3.new(0, 3.4 + math.abs(math.sin(temps * 3.2)) * 1.3, 0))
		V.marqueur.Enabled = true
		animerMarqueur(dt, temps)
	else
		V.surbrillance.Enabled = false
		V.marqueur.Enabled = false
	end

	-- chevrons au sol jusqu'à la cible
	local avecChemin = #V.chemin >= 2 and dist > 7
	if avecChemin then
		-- on repart du point du chemin le plus proche du joueur
		local debut, meilleur = 1, math.huge
		for i, p in V.chemin do
			local d = (p - pos).Magnitude
			if d < meilleur then debut, meilleur = i, d end
		end
		local decalage = (temps * 6) % K.ESPACE
		local k = 1
		local cumul = 0
		local s = decalage
		local i = debut
		local cfs, parts = {}, {}
		while k <= K.NB_CHEVRONS and i < #V.chemin do
			local a, b = V.chemin[i], V.chemin[i + 1]
			local long = (b - a).Magnitude
			if long < 0.05 then
				i += 1
			elseif s <= cumul + long then
				local t = (s - cumul) / long
				-- vague : crête qui court vers la cible
				local w = 0.5 + 0.5 * math.sin(temps * 5.5 - s * 0.55)
				local crete = w * w * w * w
				local p = a:Lerp(b, t) + Vector3.new(0, 0.3 + 0.45 * crete, 0)
				local plat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local cf = if plat.Magnitude > 0.01 then CFrame.lookAt(p, p + plat) else CFrame.new(p)
				cf *= CFrame.Angles(math.rad(14 * crete), 0, 0) -- se cabre au passage de la crête
				local fondu = math.clamp(s / 6, 0, 1) * math.clamp((K.PORTEE - s) / 12, 0, 1)
				local tr = 1 - fondu * (0.3 + 0.35 * w) -- 08/12 : éclairés mais pas éblouissants
				local trHalo = 1 - fondu * (0.04 + 0.2 * crete)
				local couleur = K.OR:Lerp(K.CREME, crete * 0.45)
				local b1, b2 = brasPieces[k * 2 - 1], brasPieces[k * 2]
				local h1, h2 = V.haloPieces[k * 2 - 1], V.haloPieces[k * 2]
				b1.Transparency, b2.Transparency = tr, tr
				b1.Color, b2.Color = couleur, couleur
				h1.Transparency, h2.Transparency = trHalo, trHalo
				table.insert(parts, b1)
				table.insert(cfs, cf * K.BRAS_G)
				table.insert(parts, b2)
				table.insert(cfs, cf * K.BRAS_D)
				table.insert(parts, h1)
				table.insert(cfs, cf * K.HALO_G)
				table.insert(parts, h2)
				table.insert(cfs, cf * K.HALO_D)
				k += 1
				s += K.ESPACE
			else
				cumul += long
				i += 1
			end
		end
		for j = k, K.NB_CHEVRONS do
			for _, liste in {brasPieces, V.haloPieces} do
				table.insert(parts, liste[j * 2 - 1])
				table.insert(cfs, K.CACHE)
				table.insert(parts, liste[j * 2])
				table.insert(cfs, K.CACHE)
			end
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	else
		cacherChevrons()
	end
	-- ondes au sol autour d'une cible sans objet entouré (PNJ, sortie du tunnel)
	if not (objetActuel and objetActuel.Parent) and dist < 90 then
		local solBut = sol(but)
		for i, o in V.ondesSol do
			local ph = (temps / 1.4 + (i - 1) * 0.5) % 1
			local d = 2 + 10 * ph
			o.Size = Vector3.new(0.08, d, d)
			o.CFrame = CFrame.new(solBut + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
			o.Transparency = 0.6 + 0.4 * ph
		end
	else
		for _, o in V.ondesSol do
			o.CFrame = K.CACHE
		end
	end

	-- nouveau chemin : cible changée, joueur éloigné du départ, ou toutes les 2 s
	local bouge = cheminDepuis == nil or (pos - (cheminDepuis :: Vector3)).Magnitude > 7
	if (V.cheminVers ~= but or (bouge and os.clock() - V.dernierCalcul > 0.7) or os.clock() - V.dernierCalcul > 2.5) then
		recalculer(pos - Vector3.new(0, 2.5, 0), but)
	end

	-- flèche au bord de l'écran
	local v, devant = cam:WorldToViewportPoint(but + Vector3.new(0, 3, 0))
	local taille = cam.ViewportSize
	local marge = 70
	local dedans = devant and v.Z > 0 and v.X > marge and v.X < taille.X - marge and v.Y > marge and v.Y < taille.Y - marge
	if dedans or dist < 10 then
		flecheBord.Visible = false
	else
		local centre = taille / 2
		local dir = Vector2.new(v.X, v.Y) - centre
		if v.Z < 0 then dir = -dir end
		if dir.Magnitude < 1 then dir = Vector2.new(0, -1) end
		dir = dir.Unit
		local ex, ey = centre.X - marge, centre.Y - 130 -- en bas : au-dessus de la barre d'objets
		local f = math.min(ex / math.max(math.abs(dir.X), 1e-3), ey / math.max(math.abs(dir.Y), 1e-3))
		local p = centre + dir * f
		-- jamais sur la carte d'objectif (en haut) ni sur la barre d'objets (en bas)
		local hautCarte = carte.AbsolutePosition.Y + carte.AbsoluteSize.Y + 50
		p = Vector2.new(p.X, math.clamp(p.Y, math.min(hautCarte, taille.Y / 2), taille.Y - 130))
		-- au doigt : jamais sur les boutons de droite (Saut, REMONTER)
		if tactile() then p = Vector2.new(math.min(p.X, taille.X - 125), p.Y) end
		flecheBord.Position = UDim2.fromOffset(p.X, p.Y)
		flecheChevron.Rotation = math.deg(math.atan2(dir.Y, dir.X))
		-- la flèche pousse vers la cible, et sa pastille bat
		local pousse = 6 * math.abs(math.sin(temps * 4))
		flecheChevron.Position = UDim2.new(0.5, dir.X * pousse, 0.5, dir.Y * pousse)
		local cote = (if tactile() then 50 else 70) + 6 * math.max(0, math.sin(temps * 4)) -- 11/12 : plus petite au doigt
		flecheBord.Size = UDim2.fromOffset(cote, cote)
		flecheDist.Text = math.floor(dist / 2 + 0.5) .. " m"
		flecheBord.Visible = true
	end
end)


-- ================= Mise à jour de la carte =================
-- Rien n'est reconstruit tant que l'étape affichée ne change pas (signature) : seule la barre des minerais bouge.
V.signature = nil
V.dernierCompte = -1
local dernierTexteCompte = ""
V.jetonIllus = 0

local function poserIllustration(vue: Vue, celebrer: boolean)
	V.jetonIllus += 1
	local jeton = V.jetonIllus
	local function montrer()
		if jeton ~= V.jetonIllus then return end
		dessiner(vue)
		echelleIllus.Scale = 0.3
		TweenService:Create(echelleIllus, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end
	if celebrer then
		-- étape réussie : grosse coche verte qui rebondit, puis le dessin de l'étape suivante arrive en « pop »
		for _, e in illus:GetChildren() do
			if not e:IsA("UIScale") then e:Destroy() end
		end
		LogosGuilde.creer("coche", illus)
		echelleIllus.Scale = 0.2
		TweenService:Create(echelleIllus, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.15}):Play()
		task.delay(0.75, montrer)
	else
		montrer()
	end
end

local function rafraichir(id: string, celebrer: boolean)
	local vue = vueEtape(id)
	local cles = {vue.titre, vue.logo, vue.badge or "", vue.pnj or ""}
	for _, p in vue.puces do
		table.insert(cles, p.t .. ":" .. (p.lettre or "") .. ":" .. (p.label or ""))
	end
	local sig = table.concat(cles, "|")
	if sig ~= V.signature or celebrer then
		V.signature = sig
		titre.Text = vue.titre
		UI.pop(titre, 0.7)
		poserIllustration(vue, celebrer)
		pnjAffiche = vue.pnj
		montrerPortrait()
		for _, tw in bouclesPuces do
			tw:Cancel()
		end
		table.clear(bouclesPuces)
		for _, e in rangee:GetChildren() do
			if e:IsA("GuiObject") then e:Destroy() end
		end
		for i, p in vue.puces do
			creerPuce(p, i)
		end
	end
	-- barre (minerais du tuto, pièces, profondeur) : grosse, avec compteur « 3/4 » qui rebondit quand il monte
	local avecBarre = vue.progres ~= nil
	-- barre ET sous-consigne (objectifs débutant) : la carte s'allonge, la rangée des puces passe sous la barre
	local double = avecBarre and #vue.puces > 0
	local yBarre = if double then 70 else 77
	carte.Size = UDim2.fromOffset(K.LARGEUR, if double then K.HAUTEUR + 36 else K.HAUTEUR)
	barre.Position = UDim2.fromOffset(K.X0, yBarre)
	local lc = vue.largeurCompte or K.LARGEUR_COMPTE
	barre.Size = UDim2.new(1, -K.X0 - 22 - lc, 0, 26)
	compte.Size = UDim2.fromOffset(lc, 38)
	compte.Position = UDim2.new(1, -12, 0, yBarre + 13)
	rangee.Position = UDim2.fromOffset(K.X0, if double then 108 else 72)
	barre.Visible = avecBarre
	compte.Visible = avecBarre
	rangee.Visible = not avecBarre or double
	if avecBarre then
		local n = vue.compte or 0
		local texteCompte = vue.texteCompte or (n .. "/" .. K.NB_MINERAIS)
		if texteCompte ~= dernierTexteCompte then
			local progres = math.clamp(vue.progres or 0, 0, 1)
			TweenService:Create(remplissage, UI.BOUNCY, {Size = UDim2.fromScale(progres, 1)}):Play()
			compte.Text = texteCompte
			for _, sep in separateurs do
				sep.Visible = vue.cases == K.NB_MINERAIS
			end
			if V.dernierCompte >= 0 and n > V.dernierCompte then
				UI.pop(compte, 1.7)
				UI.gerbe(barre, K.OR, 10, Vector2.new(progres, 0.5))
			end
			V.dernierCompte = n
			dernierTexteCompte = texteCompte
		end
	end
end

-- numeroForce : numéro de l'objectif débutant (sinon celui de l'étape du tuto)
local function afficherEtape(id: string, celebrer: boolean, numeroForce: number?)
	local num = numeroForce or K.numeroEtape(id)
	if not num then return end
	numero.Text = tostring(num)
	for i, pt in points do
		local fait = i < num
		pt.BackgroundColor3 = if fait then K.OR elseif i == num then Color3.fromRGB(255, 250, 225) else Color3.fromRGB(60, 44, 32)
		echellesPoints[i].Scale = 1
	end
	-- point de l'étape en cours qui bat ; celui qu'on vient de finir rebondit
	if bouclePoint then bouclePoint:Cancel() end
	local ech = echellesPoints[num]
	if ech then
		ech.Scale = 1.25
		local battement = TweenService:Create(ech, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.55})
		battement:Play()
		bouclePoint = battement
	end
	if celebrer then
		local precedent = echellesPoints[num - 1]
		if precedent then
			precedent.Scale = 2.2
			TweenService:Create(precedent, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		end
		UI.jouer("recompense")
		UI.gerbe(carte, K.OR, 22, Vector2.new(0.08, 0.5))
		UI.tampon(scene, "BIEN JOUÉ !", 0.35, 0.16, 110)
	else
		UI.jouer("message")
	end
	rebond = 0.3
	UI.secouer(medaillon, 5)
	rafraichir(id, celebrer)
end

local function majTexte(id: string)
	rafraichir(id, false)
end

-- ================= Fin du tutoriel =================
-- Bannière de fin (08/12) : voile sombre, rayons dorés qui tournent, ruban sombre bordé d'or qui s'écrase en place,
-- titre en grosses lettres dorées avec reflet qui balaie, sous-titre, gerbe d'étincelles. ScreenGui à part : elle
-- survit à la fermeture du guidage (arreter) et se détruit seule.
local function banniereFin(texteTitre: string, texteSous: string, apres: (() -> ())?)
	local g = creer("ScreenGui", {Name = "TutoFin", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 950,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = joueur:WaitForChild("PlayerGui")})
	local voileFin = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
		BorderSizePixel = 0, Parent = g}, {creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 0.05), NumberSequenceKeypoint.new(1, 0.6)}), Rotation = 90})})
	TweenService:Create(voileFin, TweenInfo.new(0.4), {BackgroundTransparency = 0.35}):Play()
	-- rayons qui tournent derrière le ruban
	local rayonsFin: {Frame} = {}
	for i = 1, 12 do
		rayonsFin[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.new(0, 1400, 0, 46), BackgroundColor3 = K.JAUNE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = g},
			{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.75),
				NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 0.75), NumberSequenceKeypoint.new(1, 1)})})})
	end
	-- ruban
	local ruban = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0, 720, 0, 150),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = g}, {coin(0.18), trait(K.OR, 4),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 56, 24)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(46, 26, 12)), ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 13, 6))})})})
	local echelleRuban = creer("UIScale", {Scale = 2.2, Parent = ruban})
	-- adapte la largeur aux petits écrans
	local largeurEcran = g.AbsoluteSize.X
	if largeurEcran > 0 and largeurEcran < 780 then
		ruban.Size = UDim2.new(0, largeurEcran - 40, 0, 130)
	end
	local filet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -16, 1, -16),
		BackgroundTransparency = 1, Parent = ruban}, {coin(0.16), trait(Color3.fromRGB(255, 214, 120), 1.5, 0.45)})
	local titreFin = UI.texte({Text = texteTitre, Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.92, 0.56), Parent = ruban}, 72)
	creer("UIStroke", {Thickness = 3.5, Color = Color3.fromRGB(50, 22, 4), Parent = titreFin})
	local refletTitre = creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 248, 190)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 205, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 130, 20))}), Parent = titreFin})
	local sousTitre = UI.texte({Text = texteSous, Font = Enum.Font.FredokaOne, TextColor3 = K.CREME,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromScale(0.86, 0.2), TextTransparency = 1,
		Parent = ruban}, 24)
	-- reflet blanc qui balaie le ruban
	local balayage = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.2, 0.5), Size = UDim2.new(0, 90, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 2, Parent = ruban},
		{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1)})})})
	ruban.ClipsDescendants = true -- le reflet ne sort pas du ruban
	-- entrée : le ruban s'écrase en place, puis le sous-titre apparaît
	TweenService:Create(echelleRuban, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	task.delay(0.35, function()
		UI.secouer(ruban, 8)
		UI.gerbe(voileFin, K.OR, 30, Vector2.new(0.5, 0.42))
		TweenService:Create(sousTitre, TweenInfo.new(0.4), {TextTransparency = 0}):Play()
		TweenService:Create(balayage, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Position = UDim2.fromScale(1.2, 0.5)}):Play()
	end)
	local t0 = os.clock()
	local lien = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local apparition = math.clamp(t / 0.5, 0, 1)
		for i, r in rayonsFin do
			r.Rotation = t * 18 + i * 15
			r.BackgroundTransparency = 1 - apparition * (0.55 + 0.25 * math.sin(t * 3 + i))
		end
		refletTitre.Offset = Vector2.new(0, 0.12 * math.sin(t * 4))
		titreFin.Rotation = math.sin(t * 2.2) * 1.5
	end)
	-- sortie
	task.delay(4.2, function()
		local info = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		TweenService:Create(echelleRuban, info, {Scale = 0}):Play()
		TweenService:Create(voileFin, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
		for _, r in rayonsFin do
			TweenService:Create(r, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play()
		end
		task.wait(0.6)
		lien:Disconnect()
		g:Destroy()
		if apres then apres() end -- bannière complètement repartie (sortie finie)
	end)
end
-- Récompense d'un objectif débutant (pièces déjà créditées par le serveur) : pièce dessinée + « +25 » qui jaillit sous
-- le « BIEN JOUÉ ! », monte et s'efface (CanvasGroup : un seul fondu pour tout)
local function gainPieces(n: number)
	if n <= 0 or not gui.Parent then return end
	local boite = creer("CanvasGroup", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.49),
		Size = UDim2.fromOffset(190, 64), BackgroundTransparency = 1, ZIndex = 22, Parent = gui})
	local zone = creer("Frame", {Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1,
		ZIndex = 22, Parent = boite})
	LogosGuilde.creer("piece", zone)
	local l = UI.texte({Text = "+" .. n, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(62, 0),
		Size = UDim2.new(1, -62, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23, Parent = boite}, 52)
	UI.dore(l, 3)
	l:SetAttribute("PasTraduire", true)
	local e = creer("UIScale", {Scale = 0.3, Parent = boite})
	TweenService:Create(e, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = math.max(echelleBase, 0.75)}):Play()
	UI.jouer("succes", 1.1)
	task.delay(1.4, function()
		if not boite.Parent then return end
		local sortie = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(boite, sortie, {GroupTransparency = 1, Position = UDim2.fromScale(0.5, 0.4)}):Play()
		task.delay(0.65, function() boite:Destroy() end)
	end)
end

-- ================= Focus sur la croix de fermeture (10/12) =================
-- Action de l'étape faite (épée forgée, épée équipée, minerais vendus) et fenêtre encore ouverte : tout s'assombrit sauf la
-- croix rouge de la fenêtre. Le focus part dès que la fenêtre se ferme (croix, E / X, B manette, Échap pour le sac, on
-- s'éloigne…) ; la suite du tuto attend cette fermeture. Croix repérée par l'attribut « CroixFenetre » posé par
-- Forge.client, Sac.client et Marchand.client (secours : bouton « Fermer » de la fenêtre). Introuvable : pas de focus.
K.CROIX = {
	forge = {ecran = "ForgeBrom", texte = "Bravo ! Ferme la forge avec la croix rouge."},
	sac = {ecran = "Sac", texte = "Bien équipé ! Ferme ton sac avec la croix rouge."},
	comptoir = {ecran = "MarchandGaspard", texte = "Bien vendu ! Ferme le comptoir avec la croix rouge."},
}
-- touches de fermeture des fenêtres laissées libres par le focus (InterfaceMine : E / X ; Manette : B)
K.TOUCHES_CROIX = {Enum.KeyCode.E, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonB}
local fin = false
local jetonCroix = 0

local function trouverCroix(cle: string): GuiButton?
	local pg = joueur:FindFirstChildOfClass("PlayerGui")
	local ecran = pg and pg:FindFirstChild(K.CROIX[cle].ecran)
	if not ecran then return nil end
	local secours: GuiButton? = nil
	for _, d in ecran:GetDescendants() do
		if d:IsA("GuiButton") then
			if d:GetAttribute("CroixFenetre") == cle then return d end
			if not secours and d.Name == "Fermer" then secours = d end
		end
	end
	return secours
end

-- Bloque jusqu'à la fermeture de la fenêtre (ou 3 s sans la voir ouverte, hors cinématique) ; une nouvelle demande
-- annule la précédente. delai : petite pause pour laisser jouer la réussite (« TOUT VENDU ! »…) avant le voile.
local function attendreCroix(cle: string, delai: number?)
	jetonCroix += 1
	local moi = jetonCroix
	if delai then task.wait(delai) end
	local croix: GuiButton? = nil
	local lienCroix: RBXScriptConnection? = nil
	local vue, cliquee = false, false
	local absente = 0 -- secondes sans voir la croix (hors cinématique)
	local avant = os.clock()
	while not fin and jetonCroix == moi and joueur.Parent do
		task.wait(0.1)
		local dt = os.clock() - avant
		avant = os.clock()
		if not (croix and croix.Parent) then
			croix = trouverCroix(cle)
			if lienCroix then lienCroix:Disconnect() end
			lienCroix = if croix then croix.Activated:Connect(function() cliquee = true end) else nil
		end
		if cliquee then break end
		if cinematique() or joueur:GetAttribute("ForgeCinematique") == true then
			continue -- forge : la fenêtre revient après la cinématique de l'épée
		end
		if croix and Focus.visible(croix) then
			vue, absente = true, 0
			local p = Focus.proprietaire()
			if p == nil or p == "croix" then
				Focus.montrer("croix", croix, K.CROIX[cle].texte, {touches = K.TOUCHES_CROIX})
			end
		elseif vue then
			break -- fenêtre fermée
		else
			absente += dt
			if absente > 3 then break end -- jamais ouverte (ou déjà fermée) : on continue sans focus
		end
	end
	if lienCroix then
		lienCroix:Disconnect()
		lienCroix = nil
	end
	if jetonCroix == moi then
		Focus.retirer("croix")
	end
end

-- Plus aucun guidage : carte, chevrons, balise, contours, « ! » et focus disparaissent
local function arreter()
	fin = true
	jetonCroix += 1
	gui.Enabled = false
	cacherChevrons()
	V.surbrillance.Enabled = false
	V.marqueur.Enabled = false
	Focus.retirer()
	joueur:SetAttribute("TutoActif", nil)
	dossier:Destroy()
	task.delay(6, function()
		gui:Destroy()
	end)
end

local function noter(cle: string)
	local ev = ReplicatedStorage:FindFirstChild("GuideVu")
	if ev and ev:IsA("RemoteEvent") then
		ev:FireServer(cle)
	end
end

local function attendreScene(cle: string)
	-- la scène est demandée à Guide.client ; on attend qu'elle commence puis se termine (ou qu'elle soit déjà vue)
	montre = false
	cibleY = -260
	joueur:SetAttribute("GuideDemande", cle)
	local t0 = os.clock()
	while not joueur:GetAttribute("GuideActif") and os.clock() - t0 < 8 do
		task.wait(0.2)
	end
	while joueur:GetAttribute("GuideActif") do
		task.wait(0.2)
	end
end

-- ================= Objectifs débutant : passage et fin =================
local objectifAffiche: number? = nil -- objectif montré par la carte (sert à fêter le passage au suivant)
local gainsVus = 0 -- « ObjectifGains » (pièces gagnées par la chaîne cette session) déjà montrées en « +N »
local function gainsServeur(): number
	return tonumber(joueur:GetAttribute("ObjectifGains")) or 0
end
local function montrerGains()
	local g = gainsServeur()
	if g > gainsVus then
		gainPieces(g - gainsVus)
	end
	gainsVus = g
end

-- 15/12 : prime de mi-chemin vers la Cuivre (ParcoursTuto) : « +20 » au milieu de l'écran, sans changer d'objectif
joueur:GetAttributeChangedSignal("PrimeCuivre"):Connect(function()
	local n = tonumber(joueur:GetAttribute("PrimeCuivre"))
	if n and n > 0 then
		gainPieces(n)
		UI.jouer("recompense")
	end
end)

local function passerAuxObjectifs()
	modeObjectifs = true
	joueur:SetAttribute("TutoActif", nil) -- Guide.client : scènes normales (le tuto proprement dit est fini)
	construireFrise(K.NB_OBJ)
	etapeActuelle, V.signature, V.dernierCompte, dernierTexteCompte = nil, nil, -1, ""
	objectifAffiche = nil
	gainsVus = gainsServeur()
end

-- Dernier objectif (arrivée dans une grotte) rempli : coche, « BIEN JOUÉ ! », « +N », une fois l'écran de chargement parti.
-- 14/12 : bannière « TU ES UN VRAI MINEUR ! » retirée (elle passait par-dessus le chargement de la grotte).
local function feteFinale()
	guidageVisible = false
	cibleActuelle, objetActuel = nil, nil
	local t0 = os.clock()
	while Curseur.estLibre() and os.clock() - t0 < 6 do -- une fenêtre encore ouverte se referme d'abord
		task.wait(0.2)
	end
	local pg = joueur:FindFirstChildOfClass("PlayerGui")
	local chargement = pg and pg:FindFirstChild("ChargementGrotte")
	task.wait(0.5)
	while chargement and chargement:IsA("ScreenGui") and chargement.Enabled and os.clock() - t0 < 65 do
		task.wait(0.2)
	end
	task.wait(0.8)
	montre = true
	cibleY = placeLibre()
	for _, pt in points do
		pt.BackgroundColor3 = K.OR
	end
	V.jetonIllus += 1 -- annule une illustration en attente
	for _, e in illus:GetChildren() do
		if not e:IsA("UIScale") then e:Destroy() end
	end
	LogosGuilde.creer("coche", illus)
	echelleIllus.Scale = 0.2
	TweenService:Create(echelleIllus, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.15}):Play()
	UI.jouer("recompense")
	UI.gerbe(carte, K.OR, 22, Vector2.new(0.08, 0.5))
	UI.tampon(scene, "BIEN JOUÉ !", 0.35, 0.16, 110)
	montrerGains()
	task.wait(2.2)
	montre, cibleY = false, -260
	task.wait(0.5)
end

-- ================= Démarrage =================
local function enCours(): boolean
	local e = etapeServeur()
	return e ~= TutoParcours.AUCUN and e ~= "fini"
end

task.spawn(function()
	-- le serveur publie l'étape (« aucun » hors tuto) une fois le profil chargé
	while not joueur:GetAttribute("DonneesChargees") or joueur:GetAttribute("GuideVu") == nil
		or joueur:GetAttribute("TutoEtape") == nil do
		task.wait(0.5)
	end
	task.wait(0.5)
	local tutoVu = enCours() -- tuto en cours à l'arrivée (sinon : seulement la suite des objectifs débutant)
	if not tutoVu and not chaineEnCours() and not joueur:GetAttribute("ChoixTutoAvance") then
		joueur:SetAttribute("TutoDecide", true)
		dossier:Destroy()
		gui:Destroy()
		return
	end
	if tutoVu then joueur:SetAttribute("TutoActif", true) end
	joueur:SetAttribute("TutoDecide", true)

	-- 10/12 : minerais vendus ou épée forgée : focus sur la croix de la fenêtre encore ouverte (la boutique de Liesel se
	-- referme seule après la célébration ; l'épée équipée, dernière étape, est gérée plus bas avant la bannière de fin)
	V.derniereEtape = etapeServeur() -- étape juste avant « fini »
	if tutoVu then
		local etapePrecedente = etapeServeur()
		local lienEtape: RBXScriptConnection? = nil
		lienEtape = joueur:GetAttributeChangedSignal("TutoEtape"):Connect(function()
			local e = etapeServeur()
			if e ~= "fini" then V.derniereEtape = e end
			if fin or e == "fini" or e == TutoParcours.AUCUN then
				if lienEtape then lienEtape:Disconnect() end
			elseif etapePrecedente == "forge" and e ~= "forge" then
				task.spawn(attendreCroix, "forge")
			elseif etapePrecedente == "equiper" and e ~= "equiper" then
				task.spawn(attendreCroix, "sac", 0.6) -- ancien tuto repris en cours : la vente vient après l'épée
			elseif etapePrecedente == "vente" and e ~= "vente" then
				task.spawn(attendreCroix, "comptoir", 4.2) -- après la grande vente (Marchand.client)
			end
			etapePrecedente = e
		end)
	end

	-- un minerai du tuto vient d'arriver dans le sac : petit son de réussite
	local avant = TutoParcours.nombreMines(masque())
	joueur:GetAttributeChangedSignal("TutoMinerais"):Connect(function()
		local n = TutoParcours.nombreMines(masque())
		if n > avant and n < K.NB_MINERAIS then UI.jouer("succes", 1.2) end
		avant = n
	end)

	-- Arrivée (10/12) : cinématique (pont, pioche trouvée), puis tout de suite le rocher d'accueil à casser ;
	-- l'accueil de Margot vient APRÈS le premier coup de pioche (boucle ci-dessous), puis le serveur passe au minage.
	task.wait(1.5)
	if etapeServeur() == "intro" and not vus().tutoIntro and not rocherFait() then
		local ok, err = pcall(function()
			require(script.Parent:WaitForChild("CinematiqueArrivee")).jouer()
		end)
		if not ok then
			warn("[Tutoriel] cinématique d'arrivée :", err)
		end
	end
	local demandeRocher = ReplicatedStorage:WaitForChild("TutoRocher", 10)
	local derniereDemande = -math.huge
	local sceneLancee = false
	ajusterTaille()
	gui.Enabled = true
	carte.Position = UDim2.new(0.5, 14, 0, -260)

	local dernierObjet = 0
	local dernierePlace = 0
	local dernierPortrait = 0
	prechargerPortraits()
	while not fin do
		-- fin du tuto (épée équipée) : célébration puis plus rien
		if etapeServeur() == TutoParcours.AUCUN then
			arreter() -- ne devrait pas arriver (le serveur ne retire pas un tuto en cours) : on s'efface sans fête
			break
		end
		if etapeServeur() == "fini" and not modeObjectifs then
			guidageVisible = false
			cibleActuelle, objetActuel = nil, nil
			Focus.retirer()
			if tutoVu then
				-- 10/12 : focus sur la croix du sac (épée équipée) ; la fête attend qu'il soit fermé
				if V.derniereEtape == "equiper" then attendreCroix("sac", 0.6) end
				local t0 = os.clock()
				while Curseur.autreQue("Focus") and os.clock() - t0 < 4 do
					task.wait(0.2)
				end
				montre, cibleY = false, -260
				UI.jouer("trophee")
				-- ChoixTutoAvance.client attend la fin de la bannière (« TutoFeteFinie ») : jamais de chevauchement
				joueur:SetAttribute("BanniereTutoFin", true)
				-- 13/12 : plus de « Reviens demain » ici : c'est le moment de continuer, pas de partir
				banniereFin("TUTORIEL TERMINÉ !", "La vraie aventure commence : creuse vers les profondeurs !", function()
					joueur:SetAttribute("BanniereTutoFin", nil)
					joueur:SetAttribute("TutoFeteFinie", true)
				end)
				task.wait(2.5)
			else
				joueur:SetAttribute("TutoFeteFinie", true) -- pas de bannière (tuto fini avant la connexion)
			end
			-- 10/12 : fenêtre « Tuto avancé » (ChoixTutoAvance.client) : on attend la réponse du joueur
			while joueur:GetAttribute("ChoixTutoAvance") and joueur.Parent do
				task.wait(0.3)
			end
			task.wait(0.5) -- l'objectif est publié avec la réponse
			if not chaineEnCours() then
				arreter()
				break
			end
			-- la carte revient avec les objectifs débutant (la fenêtre de choix vient de se fermer)
			passerAuxObjectifs()
		end
		if modeObjectifs then
			local o = objectifServeur()
			if not o or o > K.NB_OBJ then
				-- chaîne finie (Margot) : grande fête si on l'a suivie pendant cette partie, puis plus aucun guidage
				if o and objectifAffiche then feteFinale() end
				arreter()
				break
			end
		end
		-- étape « intro » : demander le rocher d'accueil (le serveur le pose devant soi, au village) tant qu'il n'est pas
		-- cassé ; une fois cassé, Margot accueille le joueur (scène), puis le serveur passe au minage
		if etapeServeur() == "intro" then
			if not rocherFait() then
				if demandeRocher and not rocherAccueil() and lieu() == "village" and not cinematique()
					and os.clock() - derniereDemande > 3 then
					derniereDemande = os.clock()
					demandeRocher:FireServer()
				end
			elseif not sceneLancee then
				sceneLancee = true
				task.spawn(function()
					task.wait(1.2) -- laisser voler le charbon jusqu'au sac
					if not vus().tutoIntro then attendreScene("tutoIntro") end
					noter("tutoIntro")
				end)
			end
		end
		-- portraits pas encore pris (nains pas chargés) : on réessaie au village toutes les 3 s
		if os.clock() - dernierPortrait > 3 and lieu() == "village" then
			dernierPortrait = os.clock()
			prechargerPortraits()
			montrerPortrait()
		end
		local voulue = etapeVoulue()
		-- objectif réussi pendant qu'une fenêtre est ouverte (boutique de Liesel…) : la fête attend sa fermeture
		local fetePlusTard = modeObjectifs and objectifAffiche ~= nil and objectifServeur() ~= objectifAffiche and Curseur.estLibre()
		if voulue ~= etapeActuelle and not cinematique() and not fetePlusTard then -- on change d'étape une fois la cinématique (wagon…) finie
			etapeActuelle = voulue
			if voulue and modeObjectifs then
				local o = objectifServeur() or 1
				local celebrer = objectifAffiche ~= nil and o > (objectifAffiche :: number)
				objectifAffiche = o
				afficherEtape(voulue, celebrer, o)
				if celebrer then montrerGains() end
			elseif voulue then
				local n = K.numeroEtape(voulue) or 0
				local celebrer = V.numeroEtape ~= nil and n > V.numeroEtape
				V.numeroEtape = n
				afficherEtape(voulue, celebrer)
			end
		end
		-- cible : objets cherchés 3 fois par seconde (minerai, cercle, wagon), le reste à chaque tour
		if etapeActuelle then
			if os.clock() - dernierObjet > 0.33 then
				dernierObjet = os.clock()
				cibleActuelle, nomActuel, objetActuel = cibleEtape(etapeActuelle)
			end
			majTexte(etapeActuelle)
			guidageVisible = cibleActuelle ~= nil
		else
			cibleActuelle, objetActuel = nil, nil
			guidageVisible = false
			if lieu() == "grotte" then
				-- en expédition : rien à guider, la carte se fait discrète
				majTexte("grotte")
			end
		end
		-- carte cachée pendant les scènes, cinématiques, fenêtres (forge, sac, comptoir) et le focus
		local cacher = cinematique() or Curseur.estLibre() or (etapeActuelle == nil and lieu() ~= "grotte")
		montre = not cacher
		ajusterTaille()
		if cacher then
			cibleY = -260
		elseif os.clock() - dernierePlace > 0.5 then
			dernierePlace = os.clock()
			cibleY = placeLibre()
		end
		task.wait(0.15)
	end
end)
