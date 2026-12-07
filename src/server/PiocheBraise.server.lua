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
	-- Éclat parfait : minerai cassé d'une seule série (commencée sur le minerai intact, sans viser ailleurs)
	BONUS_ECLAT = 1, -- minerai(s) en plus dans le sac
	COUPS_MIN_ECLAT = 3, -- le minerai doit demander au moins 3 coups (pas de bonus sur ceux cassés d'un coup)
}

-- Sons intégrés à Roblox. Remplace-les par tes propres ID (rbxassetid://...) si tu veux.
local SONS = {
	EQUIPER = "rbxassetid://9119742466", -- Sword Draw Clang Unsheathing 1 : on dégaine la pioche
	-- Sons de la bibliothèque Pro Sound Effects (offerte par Roblox : marchent chez tous les collaborateurs)
	ELAN = "rbxassetid://9120972444", -- Wood Whoosh Quick Swings 1 : la pioche fend l'air
	-- roche, minerais, trop dur, éclat : Partage › SonsMinage (sons par couche, plus doux, montée pendant la série)
}
-- Minerais qui sonnent comme du métal à l'impact (« tink » doux de SonsMinage.COUP_METAL)
local MINERAIS_METAL = {Bronze = true, Fer = true, Gold = true, Argent = true, Orichalque = true}

-- Endroit du manche tenu par la main (0 = milieu du manche, -2.2 = bout du manche).
-- -1.0 : la main tient le manche assez haut. Si la pioche est mal orientée, ajuste ici.
local GRIP = CFrame.new(0, -1.0, 0)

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

-- Point visé par le viseur du client (ViseurPioche.client) : seule exception au « clients muets ».
-- Un Vector3 par coup, limité en cadence, validé ici (type, distance) puis utilisé pour creuser.
local viseEvent = Instance.new("RemoteEvent")
viseEvent.Name = "VisePioche"
viseEvent.Parent = ReplicatedStorage
local VISEE_PORTEE = 8 -- studs max entre la tête et le point visé
local visees: {[Player]: {point: Vector3, t: number}} = {}
viseEvent.OnServerEvent:Connect(function(joueur, point)
	if typeof(point) ~= "Vector3" or point ~= point then return end
	local precedente = visees[joueur]
	if precedente and os.clock() - precedente.t < 0.08 then return end
	visees[joueur] = {point = point, t = os.clock()}
end)
Players.PlayerRemoving:Connect(function(joueur) visees[joueur] = nil end)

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

local function diffuser(position: Vector3, ...)
	for _, j in Players:GetPlayers() do
		local perso = j.Character
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		if racine and racine:IsA("BasePart") and (racine.Position - position).Magnitude <= DISTANCE_FX then
			fxEvent:FireClient(j, ...)
		end
	end
end

local function sonIci(position: Vector3, id: string, volume: number, vitesse: number?)
	diffuser(position, "son", position, id, volume, vitesse or (0.92 + math.random() * 0.16))
end

local function melangeIci(position: Vector3, couches: {{any}})
	diffuser(position, "melange", position, couches)
end

-- Impact : onde de choc, étincelles, poussière, lueur, secousse et flash (chez les clients)
local function impact(position: Vector3, force: number, couleur: Color3)
	diffuser(position, "impact", position, force, couleur)
end

-- Le bloc éclate en morceaux qui retombent (chez les clients), puis impact
local function eclats(bloc: BasePart, couleur: Color3)
	diffuser(bloc.Position, "eclats", bloc.Position, bloc.Size, bloc.Color, bloc.Material, couleur)
end

-- Coup dans le vide : quelques étincelles au sol (chez les clients)
local function etincellesVide(position: Vector3, couleur: Color3)
	diffuser(position, "vide", position, 0, couleur)
end

local function frapperMinerai(bloc: BasePart, joueur: Player?, degats: number, couleur: Color3)
	if not bloc.Parent or not CollectionService:HasTag(bloc, CONFIG.TAG_MINERAI) then return end
	local pvMax = bloc:GetAttribute("PVMax") or bloc:GetAttribute("PV") or 3
	bloc:SetAttribute("PVMax", pvMax)
	local pv = (bloc:GetAttribute("PV") or pvMax) - degats
	bloc:SetAttribute("PV", pv)

	-- Le bloc s'illumine un peu plus à chaque coup (il se fissure) : surbrillance dessinée par les clients
	local usure = math.clamp(1 - pv / pvMax, 0, 1)
	diffuser(bloc.Position, "fissure", bloc.Position, usure, couleur, bloc)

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
	local occupe = false
	local serie = 0 -- coups enchaînés sans pause
	local mineraiSerie: BasePart? = nil -- minerai frappé par la série en cours
	local serieIntacte = false -- la série a commencé sur ce minerai encore intact
	tool:SetAttribute("Vitesse", 1) -- lu par PiocheAnimation.client (cadence du geste)

	-- Recharge réelle : celle de la pioche, raccourcie par l'accélération de la série
	local function recharge(): number
		return def.recharge / (tool:GetAttribute("Vitesse") or 1)
	end

	local function finirSerie(joueur: Player?)
		if serie == 0 then return end
		serie, mineraiSerie, serieIntacte = 0, nil, false
		tool:SetAttribute("Vitesse", 1)
		if joueur then comboEvent:FireClient(joueur, "finSerie") end
	end

	local function coup()
		local perso = tool.Parent
		if not perso or not perso:IsA("Model") then return end
		local humanoid = perso:FindFirstChildOfClass("Humanoid")
		local racine = perso:FindFirstChild("HumanoidRootPart")
		if not humanoid or humanoid.Health <= 0 or not (racine and racine:IsA("BasePart")) then return end
		local joueur = Players:GetPlayerFromCharacter(perso)
		if joueur and joueur:GetAttribute("Fige") then return end -- découverte d'un minerai en cours (Minerais.server)
		local maintenant = os.clock()
		if occupe or maintenant - dernierCoup < recharge() then return end
		local serieMiniere = false
		if joueur and dansMine(joueur, racine.Position) then
			serieMiniere = true
			if maintenant - dernierCoup > recharge() + CONFIG.PAUSE_SERIE then
				serie, mineraiSerie, serieIntacte = 0, nil, false -- pause : la série retombe
			end
			serie += 1
			local vitesse = 1 + math.min(CONFIG.ACCEL_MAX, (serie - 1) * CONFIG.ACCEL_PAR_COUP)
			tool:SetAttribute("Vitesse", vitesse)
			comboEvent:FireClient(joueur, "serie", serie, vitesse)
		else
			finirSerie(joueur)
			if maintenant - dernierCoup < def.recharge then return end
		end
		dernierCoup = maintenant
		occupe = true

		-- Geste animé par les clients (PiocheAnimation) ; traînée allumée par eux pendant la frappe
		coupEvent:FireAllClients(perso)
		son(handle, SONS.ELAN, 0.5, 0.9 + math.random() * 0.2)
		task.delay(0.35, function()
			occupe = false
		end)

		task.wait(0.17)
		if tool.Parent ~= perso then return end
		if serieMiniere and joueur and not dansMine(joueur, racine.Position) then
			serieMiniere = false
			finirSerie(joueur)
		end

		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {perso}
		local zone = racine.CFrame * CFrame.new(0, -0.5, -CONFIG.PORTEE / 2)
		local touches = workspace:GetPartBoundsInBox(zone, Vector3.new(4, 6, CONFIG.PORTEE), params)

		-- Visée du client : consommée à chaque coup, valable 0,35 s et à portée de la tête
		local visee = joueur and visees[joueur]
		if joueur then visees[joueur] = nil end
		local tete = perso:FindFirstChild("Head")
		local cible, origine = nil, nil
		if visee and tete and tete:IsA("BasePart") and os.clock() - visee.t < 0.35
			and (visee.point - tete.Position).Magnitude <= VISEE_PORTEE then
			cible, origine = visee.point, tete.Position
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
			local bloc, resiste, impossible, nombre = MinePrivee.creuser(joueur, racine, cible, origine)
			if bloc then
				-- son de roche discret, hauteur un peu au hasard (Partage › SonsMinage) ; le grondement suit la série
				local hauteur = SonsMinage.hauteurSerie(serie)
				melangeIci(bloc.Position, SonsMinage.recette(SonsMinage.couche(bloc:GetAttribute("Palier")), SonsMinage.hauteurRoche()))
				-- Surpuissance : un coup qui emporte beaucoup de roche gronde et secoue (effet fabriqué chez les clients)
				if (nombre or 0) >= 8 then
					melangeIci(bloc.Position, SonsMinage.recette(SonsMinage.GRONDEMENT, hauteur, math.min(1.4, 0.6 + nombre / 30)))
					impact(bloc.Position, math.min(1.4, nombre / 12), COULEUR)
				end
				eclats(bloc, COULEUR)
				bloc:Destroy()
				UsureOutils.user(joueur, "Pioche")
				return
			end
			if resiste then
				-- roche trop dure : « clang » sourd et petite étincelle (rouge = impossible, orange = très lent)
				melangeIci(resiste.Position, SonsMinage.recette(SonsMinage.TROP_DUR))
				impact(resiste.Position, 0.3, if impossible then TROP_DUR else DUR)
				return
			end
		end

		if not aTouche then
			-- Coup dans le vide : quelques étincelles au sol
			local p = sol(racine.Position + racine.CFrame.LookVector * 3)
			if p then
				etincellesVide(p, COULEUR)
			end
			return
		end

		impact(point or (racine.Position + racine.CFrame.LookVector * 3), 1, COULEUR)
		if minerai then
			-- MultPioche : niveau d'amélioration et usure (UsureOutils) ; une pioche cassée frappe moitié moins fort
			local degats = CONFIG.DEGATS_MINERAI * def.puissance * (if joueur then (joueur:GetAttribute("MultPioche") or 1) else 1)
			if joueur then UsureOutils.user(joueur, "Pioche") end
			local pvMax = minerai:GetAttribute("PVMax") or minerai:GetAttribute("PV") or 3
			local pvAvant = minerai:GetAttribute("PV") or pvMax
			-- Palier du minerai (attribut serveur, mine privée) : 1 au-dessus = dégâts × FACTEUR_DUR ; 2 et + = rien
			local ecart = CouchesMine.ecart(minerai:GetAttribute("Palier") or 1, def.id)
			if ecart >= 2 then
				melangeIci(minerai.Position, SonsMinage.recette(SonsMinage.TROP_DUR))
				impact(minerai.Position, 0.3, TROP_DUR)
				if joueur then MinePrivee.avertir(joueur, "minerai", minerai:GetAttribute("Type")) end
				mineraiSerie = nil
				return
			elseif ecart == 1 then
				degats *= CouchesMine.FACTEUR_DUR
				if joueur then MinePrivee.avertir(joueur, "dur", math.clamp(1 - (pvAvant - degats) / pvMax, 0, 1)) end
			end
			if serieMiniere and minerai ~= mineraiSerie then
				mineraiSerie = minerai
				serieIntacte = pvAvant >= pvMax -- la série doit commencer sur le minerai intact
			end
			-- Éclat parfait : cassé d'une seule série, et assez solide pour demander plusieurs coups
			local eclatParfait = serieMiniere and serieIntacte and pvAvant - degats <= 0 and pvMax > degats * (CONFIG.COUPS_MIN_ECLAT - 1)
			-- bonus lu par Minerais.server (récompense) : éclat parfait, et +1 pour un filon doré (FilonsDores.server)
			local dore = minerai:GetAttribute("Dore") == true
			if eclatParfait or dore then
				minerai:SetAttribute("BonusSerie", (if eclatParfait then CONFIG.BONUS_ECLAT else 0) + (if dore then 1 else 0))
			end
			local position = minerai.Position
			melangeIci(position, SonsMinage.recette(if MINERAIS_METAL[minerai:GetAttribute("Type")] then SonsMinage.COUP_METAL
				else SonsMinage.COUP_PIERRE, SonsMinage.hauteurSerie(serie)))
			-- Récompense : MineraiCasse → Minerais.server → Donnees.ajouterMinerai (sac)
			local casse = frapperMinerai(minerai, joueur, degats, COULEUR)
			if casse then
				-- tout minerai cassé : goutte grave + clochettes + ding + pièce (Partage › SonsMinage)
				melangeIci(position, SonsMinage.recette(SonsMinage.ECLAT_MINERAI))
				-- le minerai part dans le sac : petit « bloop » joué chez le mineur seulement (ComboMinage.client)
				if joueur then comboEvent:FireClient(joueur, "ramasse") end
				-- filon doré : « FILON DORÉ ! ×2 » (Ramassage.client)
				if joueur and dore then comboEvent:FireClient(joueur, "dore") end
			end
			if casse then mineraiSerie = nil end
			if joueur and serieMiniere then
				comboEvent:FireClient(joueur, "minerai", math.max(0, pvAvant - degats), pvMax, casse and eclatParfait, position)
			end
		end
	end

	-- Clic maintenu : le serveur enchaîne les coups tant que le bouton reste enfoncé (même validation
	-- qu'un clic : recharge, distance, visée). Relâcher arrête après le coup en cours.
	local tenu = false
	local boucleActive = false
	tool.Activated:Connect(function()
		tenu = true
		if boucleActive then return end
		boucleActive = true
		task.spawn(function()
			while tenu and tool.Parent and tool.Parent:IsA("Model") do
				coup()
				task.wait(0.03)
			end
			boucleActive = false
		end)
	end)
	tool.Deactivated:Connect(function()
		tenu = false
	end)
	tool.Unequipped:Connect(function()
		tenu = false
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
