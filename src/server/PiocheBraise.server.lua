-- Pioches · SCRIPT SERVEUR (l'outil que tient le joueur)
-- Où : ServerScriptService > Jeu
-- Va avec le SCRIPT CLIENT PiocheBraise.client (secousse de caméra et petit flash à l'impact).
--
-- Ce qu'il fait :
--  • donne au joueur la pioche choisie dans la boutique de Liesel (attribut « Pioche » du joueur) :
--    modèle 3D de l'Atelier (PiochesModeles) et l'aura réglée dans l'Atelier (AuraPioche) ;
--  • la frappe : relais CoupPioche (geste du corps animé par PiocheAnimation.client), onde de choc et
--    étincelles aux couleurs de la pioche ;
--  • minerais (tag "Minerai", attribut "PV") : ils se fissurent à chaque coup puis éclatent.
--    Le BindableEvent ServerStorage.MineraiCasse prévient Minerais.server.lua (récompenses).
--  • clic maintenu = minage continu ; une série sans pause accélère les coups (jusqu'à +30 %) ;
--    un minerai cassé d'une seule série donne un éclat parfait (+1 minerai). Affichage : ComboMinage.client.
--  • 07/12 (phase 1 du ressenti du minage) : c'est le client qui rythme les coups. Il joue tout de suite le geste,
--    le son, les éclats et la disparition du bloc (FrappeLocale), puis envoie « FrappePioche » au moment de l'impact.
--    Le serveur refait tout (cadence, distance, rayon, propriétaire, palier), ne renvoie pas au joueur les effets
--    qu'il a déjà vus, et répond « fin » : le client remet les blocs cachés à tort.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Catalogue des pioches (boutique de Liesel) : puissance, recharge et couleurs de chaque pioche
local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
-- Aura de l'Atelier 3D (style, couleurs, intensité réglés pour chaque pioche dans Partage › AurasPioches)
local AurasPioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("AurasPioches"))
-- Paliers : quelle pioche ouvre quelle couche / quel minerai de la mine privée
local CouchesMine = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("CouchesMine"))
local SonsMinage = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("SonsMinage"))
local Grottes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Grottes"))
local Force = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Force")) -- 💪 gagnée à chaque coup
local Runes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Runes")) -- runes de Balthazar (Force et Chance)
local AuraPioche = require(script.Parent:WaitForChild("AuraPioche"))
-- Modèles 3D Blender des pioches
local PiochesModeles = require(script.Parent:WaitForChild("PiochesModeles"))
-- Mines privées : creusage des blocs (tag "BlocMine") dans la mine du joueur uniquement
local Monde = ServerStorage:WaitForChild("Monde")
local MinePrivee = require(Monde:WaitForChild("MinePrivee"))
local Disposition = require(Monde:WaitForChild("Disposition"))
-- Sac du joueur : les minerais extraits de la mine privée y vont (vendus ensuite au marchand)
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local UsureOutils = require(script.Parent:WaitForChild("UsureOutils")) -- usure et améliorations (refonte de l'économie)

local CONFIG = {
	DEGATS_COUP = 12, -- dégâts directs du coup (PNJ hostiles)
	PORTEE = 5, -- studs devant le joueur
	PVP = false, -- true = la pioche touche aussi les autres joueurs
	DEGATS_MINERAI = 1, -- PV retirés à un minerai par coup (multiplié par la puissance de la pioche)
	TAG_MINERAI = "Minerai",
	-- Clic maintenu = minage continu. Série de coups sans pause : la cadence accélère à chaque coup.
	ACCEL_PAR_COUP = 0.035, -- +3,5 % de vitesse par coup enchaîné…
	ACCEL_MAX = 0.3, -- …jusqu'à +30 % (la cadence reste bornée par le verrou de 0,35 s du geste)
	PAUSE_SERIE = 0.3, -- secondes de pause tolérées (au-delà de la recharge) avant que la série retombe
	-- 13/12 : rafale = coups de suite qui emportent de la roche sans la fendre (pioche qui « one-shot » la couche) :
	-- la cadence monte bien plus haut, jusqu'à ×2, et le geste peut descendre à GESTE_RAPIDE (minage fluide)
	ACCEL_PAR_COUP_RAFALE = 0.1,
	ACCEL_MAX_RAFALE = 1.0,
	-- Éclat parfait : minerai cassé d'une seule série (commencée sur le minerai intact, sans viser ailleurs)
	BONUS_ECLAT = 1, -- minerai(s) en plus dans le sac
	COUPS_MIN_ECLAT = 3, -- le minerai doit demander au moins 3 coups (pas de bonus sur ceux cassés d'un coup)
}

-- Sons intégrés à Roblox. Remplace-les par tes propres ID (rbxassetid://...) si tu veux.
local SONS = {
	EQUIPER = "rbxassetid://9119742466", -- Sword Draw Clang Unsheathing 1 : on dégaine la pioche
	-- Sons de la bibliothèque Pro Sound Effects (offerte par Roblox : marchent chez tous les collaborateurs)
	-- (ELAN, le souffle de la pioche, est joué par les clients : PiocheAnimation.client)
	-- roche, minerais, trop dur, éclat : Partage › SonsMinage (sons par couche, plus doux, montée pendant la série)
}
-- Minerais qui sonnent comme du métal à l'impact (« tink » doux de SonsMinage.COUP_METAL)
local MINERAIS_METAL = {Bronze = true, Fer = true, Gold = true, Argent = true, Orichalque = true}

-- Endroit du manche tenu par la main (0 = milieu du manche, -2.2 = bout du manche).
-- -1.0 : la main tient le manche assez haut. Si la pioche est mal orientée, ajuste ici.
local GRIP = CFrame.new(0, -1.0, 0)

-- Trouvailles dans la roche de la mine privée (phase 3 du ressenti du minage, 07/12), tirées à chaque coup qui casse :
--   * roche mouchetée (attribut « Veine », près d'un filon) : ECLAT de chances d'un minerai du filon (s'il est découvert) ;
--   * sinon PEPITE de chances de quelques pièces (pieces = 2 + 2 × palier de la couche), GEODE de chances × GEODE_FOIS.
-- En moyenne moins d'une pièce par coup en surface : un petit plus qui surprend, pas une source de revenus.
-- Géode (08/12) : un second tirage. Elle sort de la roche, tremble, puis s'ouvre sur une rareté (TIRAGE_GEODE) qui
-- fixe le gain (× pièces d'une pépite) ; les pièces arrivent à l'ouverture (OUVERTURE_GEODE s), pas avant.
local TROUVAILLES = {ECLAT = 0.08, PEPITE = 0.06, GEODE = 0.01}
local TIRAGE_GEODE = { -- {rareté, chance cumulée, × pièces}
	{"commune", 0.7, 10},
	{"rare", 0.95, 25},
	{"epique", 1, 60},
}
local OUVERTURE_GEODE = 1.1

local DUREE_GESTE = 0.35 -- durée du geste : jamais deux coups plus rapprochés (en moyenne)
local GESTE_RAPIDE = 0.2 -- 13/12 : plancher en rafale (vitesse au-delà de 1 + ACCEL_MAX), même valeur chez PiocheAnimation.client
local TOLERANCE_CADENCE = 0.12 -- avance permise sur la cadence (gigue du réseau), sans cumul

local BLANC = Color3.new(1, 1, 1)
local TROP_DUR = Color3.fromRGB(255, 60, 50) -- coup sans effet (pioche trop faible)
local DUR = Color3.fromRGB(255, 160, 50) -- roche ou minerai très dur (un palier au-dessus)

-- Le serveur prévient les clients (secousse, flash). Les clients n'envoient jamais rien.
local fxEvent = Instance.new("RemoteEvent")
fxEvent.Name = "PiocheFX"
fxEvent.Parent = ReplicatedStorage

-- Coup accepté : chaque client anime le corps du mineur (PiocheAnimation.client)
local coupEvent = Instance.new("RemoteEvent")
coupEvent.Name = "CoupPioche"
coupEvent.Parent = ReplicatedStorage

-- Combo de minage (ComboMinage.client) : vitesse de la série, solidité du minerai frappé, éclat parfait
local comboEvent = Instance.new("RemoteEvent")
comboEvent.Name = "ComboMinage"
comboEvent.Parent = ReplicatedStorage

-- Frappe du client (FrappeLocale.client) au moment où la pioche touche : point visé (ou nil) et ce que le client a
-- déjà montré au joueur (« predit »). Le serveur décide de tout ; il répond toujours « fin » avec le numéro du coup.
local frappeEvent = Instance.new("RemoteEvent")
frappeEvent.Name = "FrappePioche"
frappeEvent.Parent = ReplicatedStorage
local VISEE_PORTEE = 8 -- studs max entre la tête et le point visé
local MARGE_VISEE = 1.5 -- le joueur a pu bouger pendant le trajet réseau
local MAX_FRAPPES_SECONDE = 12 -- garde-fou contre l'inondation (la cadence réelle est vérifiée par la pioche)
-- Coup parfait : clic au bon moment (anneau du viseur). Validé seulement en série, au rythme de la pioche.
local CRITIQUE_MINERAI = 1.75 -- dégâts × sur un nœud
local MARGE_PARFAIT = 0.8 -- écart max (s) entre deux coups, au-delà de la cadence, pour un coup parfait
-- l'anneau du coup parfait n'apparaît que tous les 4 à 6 coups (RythmePioche.client) : jamais deux coups parfaits
-- plus rapprochés que ça (un client trafiqué ne peut pas tout passer en parfait)
local ESPACE_PARFAITS = 1.2
local PREDICTIONS = {roche = true, fissure = true, minerai = true, dur = true, bloque = true, vide = true, mob = true}
local frappes: {[Tool]: (Player, Vector3?, string?, boolean) -> ()} = {} -- vidée quand la pioche est détruite
local compteurs: {[Player]: {t: number, n: number}} = {}
frappeEvent.OnServerEvent:Connect(function(joueur, point, predit, id, parfait)
	if type(id) ~= "number" or id ~= id then return end
	local c = compteurs[joueur]
	local t = os.clock()
	if not c or t - c.t >= 1 then
		c = {t = t, n = 0}
		compteurs[joueur] = c
	end
	c.n += 1
	if c.n <= MAX_FRAPPES_SECONDE then
		if typeof(point) ~= "Vector3" or point ~= point then point = nil end
		if type(predit) ~= "string" or not PREDICTIONS[predit] then predit = nil end
		local perso = joueur.Character
		local outil = perso and perso:FindFirstChildOfClass("Tool")
		local frapper = outil and frappes[outil]
		if frapper then
			local ok, erreur = pcall(frapper, joueur, point, predit, parfait == true)
			if not ok then warn("[Pioche] coup interrompu : " .. tostring(erreur)) end
		end
	end
	frappeEvent:FireClient(joueur, "fin", id)
end)
Players.PlayerRemoving:Connect(function(joueur) compteurs[joueur] = nil end)

-- Pour ton propre code (récompenses, inventaire…) : MineraiCasse.Event:Connect(function(joueur, bloc) ... end)
local mineraiCasse = Instance.new("BindableEvent")
mineraiCasse.Name = "MineraiCasse"
mineraiCasse.Parent = ServerStorage

-- ================= Fabriques d'effets =================

local function son(parent: Instance, id: string, volume: number, vitesse: number?)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = vitesse or 1
	s.RollOffMaxDistance = 90
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 4)
end

local function sol(position: Vector3): Vector3?
	local exclus = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(exclus, j.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclus
	local r = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -15, 0), params)
	return r and r.Position or nil
end

-- ================= Effets envoyés aux clients (optimisation) =================
-- Avant : chaque coup créait côté serveur des pièces physiques (éclats), une onde, des particules, une lumière et des
-- sons, répliqués à tous les joueurs : gros lag réseau et physique en minant. Maintenant le serveur n'envoie qu'un petit
-- message aux joueurs proches (DISTANCE_FX) et chaque client fabrique l'effet chez lui (PiocheBraise.client.lua).
local DISTANCE_FX = 160

-- sauf : le mineur lui-même quand il a déjà joué cet effet chez lui (FrappeLocale, prédiction juste)
local function diffuser(sauf: Player?, position: Vector3, ...)
	for _, j in Players:GetPlayers() do
		local perso = j.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		if j ~= sauf and racine and racine:IsA("BasePart") and (racine.Position - position).Magnitude <= DISTANCE_FX then
			fxEvent:FireClient(j, ...)
		end
	end
end

-- Début du geste d'un mineur (PiocheAnimation.client, au clic) : relayé aux joueurs proches pour qu'ils voient la
-- pioche se lever au même rythme que lui (l'impact et ses effets suivent avec la frappe)
local gesteEvent = Instance.new("RemoteEvent")
gesteEvent.Name = "GestePioche"
gesteEvent.Parent = ReplicatedStorage
local derniersGestes: {[Player]: number} = {}
gesteEvent.OnServerEvent:Connect(function(joueur)
	local t = os.clock()
	if t - (derniersGestes[joueur] or 0) < GESTE_RAPIDE - TOLERANCE_CADENCE then return end
	derniersGestes[joueur] = t
	local perso = joueur.Character
	local outil = perso and perso:FindFirstChildOfClass("Tool")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not (outil and frappes[outil] and racine and racine:IsA("BasePart")) then return end
	for _, j in Players:GetPlayers() do
		local r = j ~= joueur and j.Character and j.Character:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") and (r.Position - racine.Position).Magnitude <= DISTANCE_FX then
			coupEvent:FireClient(j, perso)
		end
	end
end)
Players.PlayerRemoving:Connect(function(joueur) derniersGestes[joueur] = nil end)

local function melangeIci(position: Vector3, couches: {{any}}, sauf: Player?)
	diffuser(sauf, position, "melange", position, couches)
end

-- Impact : onde de choc, étincelles, poussière, lueur, secousse et flash (chez les clients)
local function impact(position: Vector3, force: number, couleur: Color3, sauf: Player?)
	diffuser(sauf, position, "impact", position, force, couleur)
end

-- Le bloc éclate en morceaux qui retombent (chez les clients), puis impact
local function eclats(bloc: BasePart, couleur: Color3, sauf: Player?)
	diffuser(sauf, bloc.Position, "eclats", bloc.Position, bloc.Size, bloc.Color, bloc.Material, couleur)
end

-- Coup dans le vide : quelques étincelles au sol (chez les clients)
local function etincellesVide(position: Vector3, couleur: Color3, sauf: Player?)
	diffuser(sauf, position, "vide", position, 0, couleur)
end

local function frapperMinerai(bloc: BasePart, joueur: Player?, degats: number, couleur: Color3)
	if not bloc.Parent or not CollectionService:HasTag(bloc, CONFIG.TAG_MINERAI) then return end
	local pvMax = bloc:GetAttribute("PVMax") or bloc:GetAttribute("PV") or 3
	bloc:SetAttribute("PVMax", pvMax)
	local pv = (bloc:GetAttribute("PV") or pvMax) - degats
	bloc:SetAttribute("PV", pv)

	-- Le bloc s'illumine un peu plus à chaque coup (il se fissure) : surbrillance dessinée par les clients
	local usure = math.clamp(1 - pv / pvMax, 0, 1)
	diffuser(nil, bloc.Position, "fissure", bloc.Position, usure, couleur, bloc)

	if pv <= 0 then
		bloc:SetAttribute("Casse", true) -- lu par MinePrivee (case creusée pour de bon)
		CollectionService:RemoveTag(bloc, CONFIG.TAG_MINERAI)
		eclats(bloc, couleur)
		mineraiCasse:Fire(joueur, bloc)
		bloc.Transparency = 1
		bloc.CanCollide = false
		bloc.CanQuery = false
		Debris:AddItem(bloc, 1)
		return true
	end
	return false
end

local function toucherCible(cible: Humanoid, modele: Model, degats: number): boolean
	if cible.Health <= 0 or modele:GetAttribute("PNJ") then return false end -- PNJ du village : jamais frappés
	if not CONFIG.PVP and Players:GetPlayerFromCharacter(modele) then return false end
	cible:TakeDamage(degats)
	return true
end

-- ================= Visée approximative des minerais (04/12) =================
-- Le point visé n'a pas besoin de tomber pile sur le rocher : un minerai à TOLERANCE_VISEE studs du rayon
-- tête → point visé (bord du rocher compris) est frappé. D'abord le rayon exact, puis le plus proche du rayon.
-- 06/12 : tolérance réduite (2,5 → 0,8) et pas au-delà du point visé : on frappe le minerai si on tape juste à côté,
-- mais viser franchement la roche (au-dessus, à ses pieds…) creuse la roche au lieu d'attirer le minerai voisin.
local TOLERANCE_VISEE = 0.8

local function coeurDe(partie: BasePart): BasePart?
	if CollectionService:HasTag(partie, CONFIG.TAG_MINERAI) then return partie end
	local m = partie.Parent
	local coeur = m and m:IsA("Model") and m.PrimaryPart
	if coeur and CollectionService:HasTag(coeur, CONFIG.TAG_MINERAI) then return coeur end
	return nil
end

-- minerai qu'un joueur a le droit de frapper : mine publique, ou membre de la mine / grotte privée
local function frappable(coeur: BasePart, joueur: Player?): boolean
	if not coeur:GetAttribute("Proprietaire") then return true end
	return joueur ~= nil and Grottes.estMembre(coeur, joueur.UserId)
end

local function mineraiVise(perso: Model, joueur: Player?, origine: Vector3, cible: Vector3): BasePart?
	local trajet = cible - origine
	if trajet.Magnitude < 0.1 then return nil end
	local dir, longueur = trajet.Unit, trajet.Magnitude
	-- 1. rayon exact
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = {perso}
	local hit = workspace:Raycast(origine, dir * (longueur + 0.6), rp)
	local exact = hit and hit.Instance:IsA("BasePart") and coeurDe(hit.Instance)
	if exact and frappable(exact, joueur) then return exact end
	-- 2. le minerai le plus proche du rayon, à la tolérance près
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = {perso}
	local parties = workspace:GetPartBoundsInRadius(origine + dir * (longueur / 2), longueur / 2 + TOLERANCE_VISEE + 4, op)
	local vus: {[BasePart]: boolean} = {}
	local meilleur, score = nil, TOLERANCE_VISEE
	-- devant le joueur seulement (05/12 : sinon un client modifié frappait aussi derrière lui)
	local racine = perso:FindFirstChild("HumanoidRootPart")
	local devant = if racine and racine:IsA("BasePart") then racine.CFrame.LookVector * Vector3.new(1, 0, 1) else nil
	-- rien entre la tête et le minerai : le premier objet touché doit être ce rocher (pas de coup à travers la roche)
	local function aVue(coeur: BasePart): boolean
		local vers = coeur.Position - origine
		local h = workspace:Raycast(origine, vers, rp)
		return h == nil or (h.Instance:IsA("BasePart") and coeurDe(h.Instance) == coeur)
	end
	for _, partie in parties do
		local coeur = coeurDe(partie)
		if coeur and not vus[coeur] then
			vus[coeur] = true
			if frappable(coeur, joueur) and (coeur:GetAttribute("PV") or 1) > 0 then
				local modele = coeur.Parent
				local etendue = if modele and modele:IsA("Model") then modele:GetExtentsSize() else coeur.Size
				local rayon = math.max(etendue.X, etendue.Y, etendue.Z) / 2
				local c = coeur.Position
				local t = math.clamp((c - origine):Dot(dir), 0, longueur + 0.5)
				local ecart = (c - (origine + dir * t)).Magnitude - rayon
				local enFace = devant == nil or devant.Magnitude < 1e-3 or (c - origine):Dot(devant) > 0
				if ecart < score and enFace and (c - origine).Magnitude - rayon <= VISEE_PORTEE + 1 and aVue(coeur) then
					meilleur, score = coeur, ecart
				end
			end
		end
	end
	return meilleur
end

-- Position du mineur au moment du coup : zones du monde, limites de sa galerie et boîte de son expédition.
local limitesMine = MinePrivee.LIMITES
local function dansMine(joueur: Player, p: Vector3): boolean
	if Disposition.dansZoneMine(p, p) then return true end
	local mine = MinePrivee.trouver(joueur)
	if mine and mine.modele.Parent then
		local rel = mine.base:PointToObjectSpace(p)
		if math.abs(rel.X) <= limitesMine.demiLargeur and rel.Y >= limitesMine.yMin and rel.Y <= limitesMine.yMax
			and rel.Z >= limitesMine.zMin and rel.Z <= limitesMine.zMax then
			return true
		end
	end
	local grottes = workspace:FindFirstChild("Grottes")
	if not grottes then return false end
	for _, grotte in grottes:GetChildren() do
		local centre, demi = grotte:GetAttribute("Centre"), grotte:GetAttribute("DemiTaille")
		if typeof(centre) == "Vector3" and typeof(demi) == "Vector3" then
			local ecart = p - centre
			if math.abs(ecart.X) <= demi.X and math.abs(ecart.Y) <= demi.Y and math.abs(ecart.Z) <= demi.Z
				and Grottes.estMembre(grotte, joueur.UserId) then
				return true
			end
		end
	end
	return false
end

-- ================= L'outil =================

local function crediterPieces(joueur: Player, n: number)
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	if v and v:IsA("IntValue") and n > 0 then v.Value += math.floor(n) end
end

-- Coup qui a cassé de la roche dans sa mine : petite trouvaille de temps en temps (effet chez le mineur seulement)
local function trouvaille(joueur: Player, bloc: BasePart)
	local position = bloc.Position
	local veine = bloc:GetAttribute("Veine")
	if type(veine) == "string" and math.random() < TROUVAILLES.ECLAT then
		local p = Donnees.profil(joueur)
		if p and p.mineraisDecouverts[veine] and Donnees.ajouterMinerai(joueur, veine, 1) then
			fxEvent:FireClient(joueur, "trouvaille", position, "eclat", veine)
			return
		end
	end
	local r = math.random()
	if r >= TROUVAILLES.PEPITE + TROUVAILLES.GEODE then return end
	local base = 2 + 2 * (tonumber(bloc:GetAttribute("Palier")) or 1)
	if r < TROUVAILLES.GEODE then
		local t, rarete, fois = math.random(), "commune", 10
		for _, g in TIRAGE_GEODE do
			if t < g[2] then
				rarete, fois = g[1], g[3]
				break
			end
		end
		local pieces = base * fois
		fxEvent:FireClient(joueur, "trouvaille", position, "geode", pieces, rarete)
		task.delay(OUVERTURE_GEODE, function()
			if joueur.Parent then crediterPieces(joueur, pieces) end
		end)
		return
	end
	crediterPieces(joueur, base)
	fxEvent:FireClient(joueur, "trouvaille", position, "pepite", base)
end

-- Coups spéciaux de la pioche (lot 2 du ressenti du minage, 08/12) : de temps en temps, un coup qui touche la roche de
-- sa mine part en FRACAS (cube 3 × 3 × 3 autour du bloc) ou, plus rarement, en ONDE DE CHOC (boule de rayon 2,5 blocs),
-- qui cède en cascade (MinePrivee.fracas). Les meilleures pioches en font plus souvent (+ PAR_PALIER par palier).
-- Filet : après SANS_MAX coups dans la roche sans coup spécial, le suivant est un fracas.
local COUPS_SPECIAUX = {
	FRACAS = {chance = 0.025, parPalier = 0.004, rayon = 1, boule = false},
	ONDE = {chance = 0.006, parPalier = 0.002, rayon = 2.5, boule = true},
	SANS_MAX = 50,
}
local sansSpecial: {[Player]: number} = {}
Players.PlayerRemoving:Connect(function(j) sansSpecial[j] = nil end)

local function coupSpecial(joueur: Player, ref: BasePart, piocheId: string)
	local i, j, k = ref:GetAttribute("Colonne"), ref:GetAttribute("Ligne"), ref:GetAttribute("Couche")
	if type(i) ~= "number" or type(j) ~= "number" or type(k) ~= "number" then return end
	local p = CouchesMine.palierPioche(piocheId) - 1
	local r = math.random()
	local F, O = COUPS_SPECIAUX.FRACAS, COUPS_SPECIAUX.ONDE
	local chanceOnde = O.chance + O.parPalier * p
	local genre = if r < chanceOnde then "onde" elseif r < chanceOnde + F.chance + F.parPalier * p then "fracas" else nil
	local n = (sansSpecial[joueur] or 0) + 1
	if not genre and n >= COUPS_SPECIAUX.SANS_MAX then genre = "fracas" end
	if not genre then
		sansSpecial[joueur] = n
		return
	end
	sansSpecial[joueur] = 0
	local def = if genre == "onde" then O else F
	local centre = ref.Position
	local visibles = MinePrivee.fracas(joueur, i, j, k, def.rayon, def.boule, function(bloc)
		trouvaille(joueur, bloc)
	end)
	if #visibles > 0 then
		fxEvent:FireClient(joueur, "special", centre, genre, visibles)
	end
end

local function creerPioche(def: Pioches.Pioche): Tool
	local tool = Instance.new("Tool")
	tool.Name = def.nom
	tool.ToolTip = def.description
	tool.CanBeDropped = false
	tool.Grip = GRIP
	tool:SetAttribute("PiocheId", def.id)
	tool:SetAttribute("Lueur", def.lueur)
	local COULEUR = def.lueur
	local CLAIR = def.lueur:Lerp(BLANC, 0.6)

	-- Poignée invisible (repère du manche : manche le long de Y, pic vers -Z) qui porte les pièces 3D
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.35, 4.4, 0.35)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.CFrame = CFrame.identity
	handle.Parent = tool

	local posPointe, posTalon = Vector3.new(0, 1.7, -2.3), Vector3.new(0, 2.4, -0.4)
	local gabarit = PiochesModeles.gabarit(def.id)
	if gabarit then
		for _, src in gabarit:GetChildren() do
			if src:IsA("BasePart") then
				local c = src:Clone()
				c.CFrame = handle.CFrame * src.CFrame
				c.Anchored = false
				c.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = handle
				weld.Part1 = c
				weld.Parent = c
				c.Parent = tool
			end
		end
		posPointe = gabarit:GetAttribute("Pointe") or posPointe
		posTalon = gabarit:GetAttribute("Talon") or posTalon
	else
		-- pas de modèle : simple manche visible
		handle.Transparency = 0
		handle.Color = def.manche
		handle.Material = Enum.Material.Wood
	end

	-- Traînée pendant la frappe, aux couleurs de la pioche
	local t0 = Instance.new("Attachment")
	t0.Name = "Pointe"
	t0.CFrame = CFrame.new(posPointe)
	t0.Parent = handle
	local t1 = Instance.new("Attachment")
	t1.CFrame = CFrame.new(posTalon)
	t1.Parent = handle
	local trainee = Instance.new("Trail")
	trainee.Name = "TraineePioche"
	trainee.Attachment0 = t0
	trainee.Attachment1 = t1
	trainee.Lifetime = 0.2
	trainee.LightEmission = 1
	trainee.Color = ColorSequence.new(CLAIR, COULEUR)
	trainee.Transparency = NumberSequence.new(0.35, 1)
	trainee.WidthScale = NumberSequence.new(1, 0.3)
	trainee.Enabled = false
	trainee.Parent = handle

	-- Aura réglée dans l'Atelier 3D (Partage › AurasPioches)
	AuraPioche.ajouter(tool, handle, AurasPioches[def.id])

	-- ===== Frappe =====
	local dernierCoup = 0
	local suivant = 0 -- heure à partir de laquelle le coup suivant est permis (cadence de la pioche)
	local serie = 0 -- coups enchaînés sans pause
	local rafale = 0 -- 13/12 : coups de suite qui ont emporté de la roche sans la fendre (CONFIG.ACCEL_MAX_RAFALE)
	local dernierParfait = -math.huge
	local mineraiSerie: BasePart? = nil -- minerai frappé par la série en cours
	local serieIntacte = false -- la série a commencé sur ce minerai encore intact
	tool:SetAttribute("Vitesse", 1) -- lu par PiocheAnimation.client (cadence du geste)

	-- Recharge réelle : celle de la pioche, raccourcie par l'accélération de la série
	local function recharge(): number
		return def.recharge / (tool:GetAttribute("Vitesse") or 1)
	end

	local function finirSerie(joueur: Player?)
		rafale = 0
		if serie == 0 then return end
		serie, mineraiSerie, serieIntacte = 0, nil, false
		tool:SetAttribute("Vitesse", 1)
		if joueur then comboEvent:FireClient(joueur, "finSerie") end
	end

	-- Coup demandé par le client au moment de l'impact (FrappePioche). Cadence : en moyenne jamais plus vite que la
	-- recharge (et le geste de 0,35 s) ; un coup peut arriver TOLERANCE_CADENCE en avance (gigue du réseau), sans cumul.
	local function coup(appelant: Player, point: Vector3?, predit: string?, parfaitDemande: boolean?)
		local perso = tool.Parent
		if not perso or not perso:IsA("Model") then return end
		local joueur = Players:GetPlayerFromCharacter(perso)
		if joueur ~= appelant then return end
		local humanoid = perso:FindFirstChildOfClass("Humanoid")
		local racine = perso:FindFirstChild("HumanoidRootPart")
		if not humanoid or humanoid.Health <= 0 or not (racine and racine:IsA("BasePart")) then return end
		if joueur:GetAttribute("Fige") then return end -- découverte d'un minerai en cours (Minerais.server)
		local maintenant = os.clock()
		if maintenant < suivant - TOLERANCE_CADENCE then return end
		local serieMiniere = dansMine(joueur, racine.Position)
		local function cadence()
			local rapide = (tool:GetAttribute("Vitesse") or 1) > 1 + CONFIG.ACCEL_MAX + 1e-3 -- en rafale
			return math.max(if serieMiniere then recharge() else def.recharge, if rapide then GESTE_RAPIDE else DUREE_GESTE)
		end
		-- coup parfait : seulement en série dans une mine, et au rythme (pas après une pause)
		local parfait = parfaitDemande == true and serieMiniere and serie >= 1
			and maintenant - dernierCoup <= cadence() + MARGE_PARFAIT and maintenant - dernierParfait >= ESPACE_PARFAITS
		if parfait then dernierParfait = maintenant end
		if serieMiniere then
			if maintenant - dernierCoup > cadence() + CONFIG.PAUSE_SERIE then
				serie, mineraiSerie, serieIntacte = 0, nil, false -- pause : la série retombe
				rafale = 0
			end
			serie += 1
			local vitesse = 1 + math.min(CONFIG.ACCEL_MAX, (serie - 1) * CONFIG.ACCEL_PAR_COUP)
			if rafale >= 2 then -- la roche cède à chaque coup : on fore (13/12)
				vitesse = 1 + math.min(CONFIG.ACCEL_MAX_RAFALE, CONFIG.ACCEL_MAX + (rafale - 1) * CONFIG.ACCEL_PAR_COUP_RAFALE)
			end
			tool:SetAttribute("Vitesse", vitesse)
			comboEvent:FireClient(joueur, "serie", serie, vitesse)
		else
			finirSerie(joueur)
		end
		-- Prochain coup permis : avec la vitesse de série À JOUR, celle que le client utilise pour le geste suivant
		suivant = math.max(maintenant, suivant) + cadence()
		dernierCoup = maintenant
		-- Force : ce coup frappe avec la Force d'avant (celle que le client a prédite), puis elle monte
		local forceAvant = appelant:GetAttribute("Force") -- ouvre les couches et les minerais (CouchesMine.ecartForce)
		local multForce = Force.multiplicateur(forceAvant)
		Donnees.ajouterForce(appelant, Force.gain(def.id) * (1 + Runes.bonus(appelant, "Force") / 100)) -- + rune de Force
		-- (le geste a déjà été relayé aux autres joueurs au début du mouvement : GestePioche)

		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {perso}
		local zone = racine.CFrame * CFrame.new(0, -0.5, -CONFIG.PORTEE / 2)
		local touches = workspace:GetPartBoundsInBox(zone, Vector3.new(4, 6, CONFIG.PORTEE), params)

		-- Point visé par le client (centre de l'écran au moment de l'impact), à portée de la tête
		local tete = perso:FindFirstChild("Head")
		local cible, origine = nil, nil
		if point and tete and tete:IsA("BasePart") and (point - tete.Position).Magnitude <= VISEE_PORTEE + MARGE_VISEE then
			cible, origine = point, tete.Position
		end
		local cibles = {}
		local minerai, distMin = nil, math.huge
		for _, partie in touches do
			local modele = partie:FindFirstAncestorOfClass("Model")
			local cible = modele and modele:FindFirstChildOfClass("Humanoid")
			if cible then
				cibles[cible] = modele
			elseif CollectionService:HasTag(partie, CONFIG.TAG_MINERAI) then
				local d = (partie.Position - racine.Position).Magnitude
				if d < distMin then
					minerai, distMin = partie, d
				end
			end
		end

		-- Mine privée : un nœud ne se frappe que par la visée (≤ VISEE_PORTEE, comme le creusage) ; roche visée = on creuse.
		-- Visée approximative (mineraiVise) : un minerai près du viseur est frappé, même si on tape un peu à côté.
		-- Mine publique : le minerai visé passe avant le plus proche de la zone.
		local noeudVise = if cible and origine then mineraiVise(perso, joueur, origine, cible) else nil
		if minerai and minerai:GetAttribute("Proprietaire") then minerai = nil end -- nœud privé : jamais via la zone
		if noeudVise then
			minerai = noeudVise -- nœud privé : seul le propriétaire de la mine (ou son invité dans une grotte), vu par frappable
		end

		local aTouche = minerai ~= nil
		local point = minerai and (minerai.Position + Vector3.new(0, minerai.Size.Y / 2, 0)) or nil
		for cible, modele in cibles do
			if toucherCible(cible, modele, CONFIG.DEGATS_COUP) then
				aTouche = true
				if not point then
					local r = modele:FindFirstChild("HumanoidRootPart")
					point = r and r.Position or nil
				end
			end
		end

		if not minerai then
			mineraiSerie = nil -- on vise ailleurs : l'éclat parfait de ce minerai est perdu
		end

		if not aTouche and joueur and Donnees.profil(joueur) then
			-- Dans sa mine privée : la zone de coup retire quelques blocs de roche exposés (0 gain ; les
			-- nœuds de minerai restent et se cassent comme dans la mine publique)
			local bloc, resiste, impossible, nombre, fendu = MinePrivee.creuser(joueur, racine, cible, origine,
				(if parfait then 1 else 0) + (multForce - 1))
			-- rafale (13/12) : la roche part sans se fendre → +1 ; fendue, trop dure ou bloquée → on retombe
			if bloc then
				rafale += 1
			elseif fendu or resiste or impossible then
				rafale = 0
			end
			if bloc then
				local sauf = if predit == "roche" then joueur else nil -- déjà joué chez le mineur (FrappeLocale)
				-- son de roche discret, hauteur un peu au hasard (Partage › SonsMinage) ; le grondement suit la série
				local hauteur = SonsMinage.hauteurSerie(serie)
				melangeIci(bloc.Position, SonsMinage.recette(SonsMinage.couche(bloc:GetAttribute("Palier")), SonsMinage.hauteurRoche()), sauf)
				-- Surpuissance : un coup qui emporte beaucoup de roche gronde et secoue (effet fabriqué chez les clients)
				if (nombre or 0) >= 8 then
					melangeIci(bloc.Position, SonsMinage.recette(SonsMinage.GRONDEMENT, hauteur, math.min(1.4, 0.6 + nombre / 30)), sauf)
					impact(bloc.Position, math.min(1.4, nombre / 12), COULEUR, sauf)
				end
				-- 18/12 : roche = juste le choc, sans morceaux ni gravats (les minerais gardent leurs éclats)
				impact(bloc.Position, 1.5, COULEUR, sauf)
				trouvaille(joueur, bloc)
				coupSpecial(joueur, bloc, def.id)
				bloc:Destroy()
				return
			end
			if fendu then
				-- roche à son niveau : elle se fend (FissuresBlocs.client), le choc monte d'un cran à chaque coup
				local sauf = if predit == "fissure" then joueur else nil
				local recus = tonumber(fendu:GetAttribute("Degats")) or 1
				melangeIci(fendu.Position, SonsMinage.recette(SonsMinage.FISSURE, SonsMinage.hauteurFissure(recus)), sauf)
				impact(fendu.Position, 0.5, COULEUR, sauf)
				coupSpecial(joueur, fendu, def.id)
				return
			end
			if resiste then
				-- roche trop dure : « clang » sourd et petite étincelle (rouge = impossible, orange = très lent)
				local sauf = if predit == (if impossible then "bloque" else "dur") then joueur else nil
				melangeIci(resiste.Position, SonsMinage.recette(SonsMinage.TROP_DUR), sauf)
				impact(resiste.Position, 0.3, if impossible then TROP_DUR else DUR, sauf)
				return
			end
		end

		if not aTouche then
			-- Coup dans le vide : quelques étincelles au sol
			local p = sol(racine.Position + racine.CFrame.LookVector * 3)
			if p then
				etincellesVide(p, COULEUR, if predit == "vide" then joueur else nil)
			end
			return
		end

		-- ce que le client a dû montrer : « bloque » (minerai hors de portée), « minerai » ou « mob »
		local issue = "mob"
		if minerai then
			issue = if CouchesMine.ecartForce(minerai:GetAttribute("Palier") or 1, forceAvant) >= 2 then "bloque" else "minerai"
		end
		local sauf = if joueur and predit == issue then joueur else nil
		if issue ~= "bloque" then
			impact(point or (racine.Position + racine.CFrame.LookVector * 3), 1, COULEUR, sauf)
		end
		if minerai then
			-- MultPioche : niveau d'amélioration déjà acquis (UsureOutils ; plus d'usure depuis le 08/12)
			local degats = CONFIG.DEGATS_MINERAI * def.puissance * (if joueur then (joueur:GetAttribute("MultPioche") or 1) else 1)
			if parfait then degats *= CRITIQUE_MINERAI end
			degats *= multForce -- Force du mineur (Partage › Force), en plus de la forge
			local pvMax = minerai:GetAttribute("PVMax") or minerai:GetAttribute("PV") or 3
			local pvAvant = minerai:GetAttribute("PV") or pvMax
			-- Palier du minerai (attribut serveur, mine privée) : 1 au-dessus = dégâts × FACTEUR_DUR ; 2 et + = rien
			local ecart = CouchesMine.ecartForce(minerai:GetAttribute("Palier") or 1, forceAvant)
			if ecart >= 2 then
				melangeIci(minerai.Position, SonsMinage.recette(SonsMinage.TROP_DUR), sauf)
				impact(minerai.Position, 0.3, TROP_DUR, sauf)
				if joueur then MinePrivee.avertir(joueur, "minerai", minerai:GetAttribute("Type")) end
				mineraiSerie = nil
				return
			elseif ecart == 1 then
				degats *= CouchesMine.FACTEUR_DUR
				if joueur then MinePrivee.avertir(joueur, "dur", math.clamp(1 - (pvAvant - degats) / pvMax, 0, 1)) end
			end
			-- Sac plein : le minerai ne casse pas, il reste à un souffle et le joueur est prévenu (SacCapacite.client).
			-- Avant, il cassait et le minerai était perdu.
			-- (sauf les minerais du tutoriel, attribut « TutoIndex » : le tuto ne doit jamais bloquer ; Minerais.server
			-- les range alors hors limite)
			if joueur and pvAvant - degats <= 0 and Donnees.placeSac(joueur) < 1 and not minerai:GetAttribute("TutoIndex")
				and not minerai:GetAttribute("TutoRocher") then -- rocher d'accueil du tuto (10/12) : jamais bloqué non plus
				degats = math.max(0, pvAvant - math.max(0.05, pvMax * 0.03))
				joueur:SetAttribute("SacPlein", os.clock())
			end
			if serieMiniere and minerai ~= mineraiSerie then
				mineraiSerie = minerai
				serieIntacte = pvAvant >= pvMax -- la série doit commencer sur le minerai intact
			end
			-- Éclat parfait : cassé d'une seule série, et assez solide pour demander plusieurs coups
			local eclatParfait = serieMiniere and serieIntacte and pvAvant - degats <= 0 and pvMax > degats * (CONFIG.COUPS_MIN_ECLAT - 1)
			-- bonus lu par Minerais.server (récompense) : éclat parfait, et +1 pour un filon doré (FilonsDores.server)
			local dore = minerai:GetAttribute("Dore") == true
			-- rune de Chance : parfois un minerai de plus, tiré au coup qui casse
			local chance = joueur ~= nil and pvAvant - degats <= 0 and math.random() * 100 < Runes.bonus(joueur, "Chance")
			if eclatParfait or dore or chance then
				minerai:SetAttribute("BonusSerie", (if eclatParfait then CONFIG.BONUS_ECLAT else 0) + (if dore then 1 else 0) + (if chance then 1 else 0))
			end
			local position = minerai.Position
			melangeIci(position, SonsMinage.recette(if MINERAIS_METAL[minerai:GetAttribute("Type")] then SonsMinage.COUP_METAL
				else SonsMinage.COUP_PIERRE, SonsMinage.hauteurSerie(serie)), sauf)
			-- Récompense : MineraiCasse → Minerais.server → Donnees.ajouterMinerai (sac)
			local casse = frapperMinerai(minerai, joueur, degats, COULEUR)
			if casse then
				-- tout minerai cassé : goutte grave + clochettes + ding + pièce (Partage › SonsMinage)
				melangeIci(position, SonsMinage.recette(SonsMinage.ECLAT_MINERAI))
				-- le minerai part dans le sac : petit « bloop » joué chez le mineur seulement (ComboMinage.client)
				if joueur then comboEvent:FireClient(joueur, "ramasse") end
				-- le morceau de minerai jaillit et vole jusqu'au mineur (PiocheBraise.client, « butin »)
				if joueur then
					fxEvent:FireClient(joueur, "butin", position, minerai:GetAttribute("Type"), 1 + (tonumber(minerai:GetAttribute("BonusSerie")) or 0))
				end
				-- filon doré : « FILON DORÉ ! ×2 » (Ramassage.client)
				if joueur and dore then comboEvent:FireClient(joueur, "dore") end
			end
			if casse then mineraiSerie = nil end
			if joueur and serieMiniere then
				comboEvent:FireClient(joueur, "minerai", math.max(0, pvAvant - degats), pvMax, casse and eclatParfait, position)
			end
		end
	end

	-- Clic maintenu : c'est le client qui enchaîne les coups (PiocheAnimation.client) et envoie chaque frappe
	-- (FrappePioche) ; même validation pour chacune : cadence, distance, visée.
	frappes[tool] = coup
	tool.Destroying:Once(function()
		frappes[tool] = nil
	end)
	tool.Unequipped:Connect(function()
		local parent = tool.Parent
		local joueur = parent and (if parent:IsA("Model") then Players:GetPlayerFromCharacter(parent) else parent.Parent)
		finirSerie(if joueur and joueur:IsA("Player") then joueur else nil)
	end)
	tool.Equipped:Connect(function()
		son(handle, SONS.EQUIPER, 0.5)
	end)
	return tool
end

-- ================= Distribution =================

-- La pioche donnée est celle de l'attribut « Pioche » du joueur (réglé par la boutique de Liesel).
-- Quand il change, l'ancienne pioche est retirée (sac ou main) et la nouvelle prend sa place.
local function piochesDe(joueur: Player): {Tool}
	local res = {}
	for _, conteneur in {joueur:FindFirstChildOfClass("Backpack"), joueur.Character} do
		if conteneur then
			for _, t in conteneur:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("PiocheId") then
					table.insert(res, t)
				end
			end
		end
	end
	return res
end

local function donnerPioche(joueur: Player)
	local sac = joueur:WaitForChild("Backpack")
	local def = Pioches.get(joueur:GetAttribute("Pioche")) or Pioches.get(Pioches.DEPART)
	if not def then return end
	local enMain = false
	for _, t in piochesDe(joueur) do
		if t:GetAttribute("PiocheId") == def.id then
			return -- déjà la bonne
		end
		enMain = enMain or t.Parent == joueur.Character
		t:Destroy()
	end
	local tool = creerPioche(def)
	tool.Parent = sac
	local humanoid = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	if enMain and humanoid then
		humanoid:EquipTool(tool) -- on l'avait en main : la nouvelle arrive directement en main
	end
end

local function surJoueur(joueur: Player)
	joueur.CharacterAdded:Connect(function()
		donnerPioche(joueur)
	end)
	joueur:GetAttributeChangedSignal("Pioche"):Connect(function()
		if joueur.Character then
			donnerPioche(joueur)
		end
	end)
	if joueur.Character then
		donnerPioche(joueur)
	end
end

Players.PlayerAdded:Connect(surJoueur)
for _, joueur in Players:GetPlayers() do
	surJoueur(joueur)
end
