-- Remonter en haut de sa mine privée · SCRIPT SERVEUR.
-- Dès qu'un joueur est descendu sous le sol de la galerie dans SA mine privée, l'attribut joueur « ProfondeurMine »
-- (mètres sous la galerie) fait apparaître le bouton « Remonter » (RemonterMine.client). Le bouton demande la
-- remontée ; le serveur vérifie (sa mine, bien sous la galerie, vivant, 2 s entre deux demandes) puis le replace au
-- point d'apparition de la mine, en haut, face au massif.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MinePrivee = require(ServerStorage:WaitForChild("Monde"):WaitForChild("MinePrivee"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Carnet = require(script.Parent:WaitForChild("Carnet"))
local VoyageTuto = require(script.Parent:WaitForChild("VoyageTuto"))

-- Repères locaux de la mine : y = 0 au sol de la galerie. Un bloc de 2 studs = 1 m.
local CouchesMine = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("CouchesMine"))
local SEUIL = 3 -- studs sous le sol de la galerie à partir desquels on a « commencé à descendre »
local DEMI_LARGEUR = MinePrivee.LIMITES.demiLargeur
local Z_MIN, Z_MAX = MinePrivee.LIMITES.zMin, MinePrivee.LIMITES.zMax
local Y_MIN, Y_MAX = MinePrivee.LIMITES.yMin, MinePrivee.LIMITES.yMax
local BLOC = MinePrivee.TAILLE_BLOC
local ATTENTE = 2 -- secondes entre deux remontées

local evenement = Instance.new("RemoteEvent")
evenement.Name = "RemonterMine"
evenement.Parent = ReplicatedStorage

local function vivant(joueur: Player)
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if humain and humain.Health > 0 and racine and racine:IsA("BasePart") then return perso, racine, humain end
	return nil
end

-- Profondeur (studs sous la galerie) du joueur dans sa propre mine (négative en haut, dans la galerie), ou nil
-- s'il n'est pas dans sa mine
local function position(joueur: Player): number?
	local mine = MinePrivee.trouver(joueur)
	if not mine or not mine.modele or not mine.modele.Parent then return nil end
	local _, racine = vivant(joueur)
	if not racine then return nil end
	local rel = mine.base:PointToObjectSpace(racine.Position)
	if math.abs(rel.X) > DEMI_LARGEUR or rel.Z < Z_MIN or rel.Z > Z_MAX or rel.Y < Y_MIN or rel.Y > Y_MAX then return nil end
	return -(rel.Y - 3) -- le centre du corps est ~3 studs au-dessus des pieds
end

-- Profondeur (studs) seulement si le joueur est descendu sous la galerie
local function profondeur(joueur: Player): number?
	local bas = position(joueur)
	return if bas and bas > SEUIL then bas else nil
end

local derniere: {[Player]: number} = {}
evenement.OnServerEvent:Connect(function(joueur)
	local t = os.clock()
	if t - (derniere[joueur] or 0) < ATTENTE then return end
	derniere[joueur] = t
	if not profondeur(joueur) then return end
	-- 11/12 : pendant le tuto, « Remonter » ramène directement au village (vente, pioche, forge)
	if VoyageTuto.vaAuVillage(joueur) then
		if VoyageTuto.versVillage(joueur) then joueur:SetAttribute("ProfondeurMine", nil) end
		return
	end
	local mine = MinePrivee.trouver(joueur)
	local perso, racine, humain = vivant(joueur)
	if not mine or not perso or not racine or not humain then return end
	if humain.Sit then humain.Sit = false end
	local hauteur = if humain.RigType == Enum.HumanoidRigType.R6 then 3 else humain.HipHeight + racine.Size.Y / 2
	perso:PivotTo(mine.apparition + Vector3.new(0, hauteur + 0.1, 0))
	racine.AssemblyLinearVelocity = Vector3.zero
	joueur:SetAttribute("ProfondeurMine", nil)
end)

-- ===== Record de profondeur et chrono de descente =====
-- « RecordMine » (attribut, m) : la plus grande profondeur jamais atteinte, sauvegardée (Donnees.faits.recordMine).
-- Chaque mètre gagné sur le record rapporte de l'XP de carnet (XP_PAR_METRE, versée par paquets de 10 m) : une seule
-- fois par mètre, rien à farmer. Chrono : temps entre le départ de la galerie et l'arrivée dans chaque couche,
-- meilleur temps sauvegardé (Donnees.faits.chrono<couche>) ; envoyé au client (« ChronoMine ») qui l'affiche.
local XP_PAR_METRE = 1
-- Profondeur totale (classement « Plus Profonds », Classements.server) : à la fin de chaque descente (retour dans la
-- galerie, remontée, mort), le point le plus bas atteint s'ajoute au total sauvegardé (Donnees.faits.profTotale).
local descente: {[Player]: {t0: number, couche: number, max: number, plusBas: number}} = {}
local xpEnAttente: {[Player]: number} = {}

local chronoEvent = Instance.new("RemoteEvent")
chronoEvent.Name = "ChronoMine"
chronoEvent.Parent = ReplicatedStorage

local function verserXp(joueur: Player, tout: boolean)
	local xp = xpEnAttente[joueur] or 0
	if xp >= 10 or (tout and xp > 0) then
		xpEnAttente[joueur] = 0
		Carnet.gagner(joueur, xp)
	end
end

-- Jalons de profondeur (chance du débutant, 10/12) : la PREMIÈRE fois qu'on dépasse −10, −25 et −50 m, petit cadeau
-- de pièces et bannière « −25 m ! » (JalonMine → ChanceDebutant.client). Une seule fois par joueur et par jalon
-- (Donnees.faits.jalon<m>) ; un record déjà plus profond avant cette mise à jour ne donne rien.
local JALONS = {{m = 10, pieces = 30}, {m = 25, pieces = 75}, {m = 50, pieces = 150}}
local jalonEvent = Instance.new("RemoteEvent")
jalonEvent.Name = "JalonMine"
jalonEvent.Parent = ReplicatedStorage

local function jalons(joueur: Player, avant: number, metres: number)
	for _, j in JALONS do
		local cle = "jalon" .. j.m
		if avant < j.m and metres >= j.m and not Donnees.fait(joueur, cle) then
			Donnees.marquerFait(joueur, cle)
			local stats = joueur:FindFirstChild("leaderstats")
			local v = stats and stats:FindFirstChild("Pièces")
			if v and v:IsA("IntValue") then v.Value += j.pieces end
			jalonEvent:FireClient(joueur, j.m, j.pieces)
		end
	end
end

-- ===== Découverte de couche (14/12) =====
-- La PREMIÈRE fois qu'un joueur atteint une couche : récompense en pièces (de plus en plus grosse en descendant) et
-- grande cinématique chez lui (« DecouverteCouche » → DecouverteCouche.client). « CoucheMax » (attribut, sauvegardé
-- dans Donnees.faits.coucheMax) = couche la plus profonde jamais atteinte : elle donne aussi l'aura de profondeur que
-- tout le monde voit (AuraProfondeur.client). Un record déjà plus profond avant cette mise à jour compte comme
-- découvert : pas de récompense pour les couches d'avant, mais l'aura tout de suite.
local RECOMPENSES_COUCHE = {[2] = 200, [3] = 600, [4] = 2500, [5] = 7000, [6] = 20000, [7] = 50000, [8] = 120000}
local decouverteEvent = Instance.new("RemoteEvent")
decouverteEvent.Name = "DecouverteCouche"
decouverteEvent.Parent = ReplicatedStorage

local function coucheMax(joueur: Player): number?
	if not joueur:GetAttribute("DonneesChargees") then return nil end
	local v = joueur:GetAttribute("CoucheMax")
	if type(v) == "number" then return v end
	local record = Donnees.fait(joueur, "recordMine") or 0
	local n = math.max(Donnees.fait(joueur, "coucheMax") or 1, CouchesMine.index(record))
	joueur:SetAttribute("CoucheMax", n)
	Donnees.noterFait(joueur, "coucheMax", n)
	return n
end

-- 15/12 : la cinématique se joue aussi UNE fois pour les couches atteintes avant qu'elle existe (sans récompense) :
-- « faits.cineCouche » = plus profonde couche dont le joueur a vu la cinématique. « DecouverteEnCours » (posé AVANT
-- « CoucheMine ») dit à CoucheMine.client de ne pas jouer l'annonce ordinaire par-dessus.
local function annoncerDecouverte(joueur: Player, couche: number, pieces: number)
	if couche > (Donnees.fait(joueur, "cineCouche") or 1) then
		Donnees.noterFait(joueur, "cineCouche", couche)
	end
	joueur:SetAttribute("DecouverteEnCours", couche)
	task.delay(4, function()
		if joueur.Parent and joueur:GetAttribute("DecouverteEnCours") == couche then
			joueur:SetAttribute("DecouverteEnCours", nil)
		end
	end)
	decouverteEvent:FireClient(joueur, couche, pieces)
end

local function decouvrir(joueur: Player, couche: number)
	local max = coucheMax(joueur)
	if not max or not CouchesMine.LISTE[couche] then return end
	if couche <= max then
		if couche >= 2 and couche > (Donnees.fait(joueur, "cineCouche") or 1) then
			annoncerDecouverte(joueur, couche, 0)
		end
		return
	end
	joueur:SetAttribute("CoucheMax", couche)
	Donnees.noterFait(joueur, "coucheMax", couche)
	local pieces = 0
	for c = max + 1, couche do -- une couche sautée d'un coup (chute) compte aussi
		pieces += RECOMPENSES_COUCHE[c] or 0
	end
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	if v and v:IsA("IntValue") and pieces > 0 then v.Value += pieces end
	annoncerDecouverte(joueur, couche, pieces)
end

local function suivreRecord(joueur: Player, metres: number?, couche: number?)
	if not joueur:GetAttribute("DonneesChargees") then return end
	local record = joueur:GetAttribute("RecordMine")
	if record == nil then
		record = Donnees.fait(joueur, "recordMine") or 0
		joueur:SetAttribute("RecordMine", record)
	end
	if metres and metres > record then
		jalons(joueur, record, metres)
		xpEnAttente[joueur] = (xpEnAttente[joueur] or 0) + (metres - record) * XP_PAR_METRE
		joueur:SetAttribute("RecordMine", metres)
		Donnees.noterFait(joueur, "recordMine", metres)
		verserXp(joueur, false)
	end
	-- une descente commence quand on quitte le sol de la galerie, et finit quand on y revient
	local d = descente[joueur]
	if not metres then
		if d then
			verserXp(joueur, true)
			if d.plusBas > 0 then
				Donnees.noterFait(joueur, "profTotale", (Donnees.fait(joueur, "profTotale") or 0) + d.plusBas)
			end
		end
		descente[joueur] = nil
		return
	end
	if not d then
		descente[joueur] = {t0 = os.clock(), couche = couche or 1, max = 0, plusBas = metres}
		return
	end
	if metres > d.plusBas then
		d.plusBas = metres
	end
	-- contrats de la Guilde « descends à X m » (Quetes.server) : prévenus tous les 5 m gagnés pendant la descente
	if metres >= d.max + 5 then
		d.max = metres
		local quete = ServerStorage:FindFirstChild("QueteEvenement")
		if quete and quete:IsA("BindableEvent") then quete:Fire("profondeur", joueur, metres) end
	end
	if couche and couche > d.couche then
		d.couche = couche
		local temps = math.floor((os.clock() - d.t0) * 10 + 0.5) / 10
		local cle = "chrono" .. couche
		local ancien = Donnees.fait(joueur, cle)
		if not ancien or temps < ancien then
			Donnees.noterFait(joueur, cle, math.floor(temps))
		end
		chronoEvent:FireClient(joueur, couche, temps, ancien)
	end
end

-- ===== Filet : joueur passé au travers du sol (11/12) =====
-- Dernier endroit sûr (case creusée) ; dès que le corps est dans la roche pleine, retour là-bas, vitesse à zéro.
-- 14/12 : seulement après CONTROLES_ROCHE mesures de suite dans la roche. Le bloc cassé disparaît chez le joueur avant de
-- disparaître ici : une seule mesure ramenait en arrière un joueur qui avançait normalement.
local CONTROLES_ROCHE = 3
local dansLaRoche: {[Player]: number} = {}
local dernierSur: {[Player]: CFrame} = {}
task.spawn(function()
	while true do
		for _, joueur in Players:GetPlayers() do
			local perso, racine = vivant(joueur)
			if perso and racine and MinePrivee.trouver(joueur) then
				if not MinePrivee.dansRoche(joueur, racine.Position) then
					dernierSur[joueur] = perso:GetPivot()
					dansLaRoche[joueur] = nil
				elseif dernierSur[joueur] then
					local n = (dansLaRoche[joueur] or 0) + 1
					dansLaRoche[joueur] = n
					if n >= CONTROLES_ROCHE then
						dansLaRoche[joueur] = nil
						perso:PivotTo(dernierSur[joueur])
						racine.AssemblyLinearVelocity = Vector3.zero
					end
				end
			else
				dernierSur[joueur] = nil
				dansLaRoche[joueur] = nil
			end
		end
		task.wait(0.1)
	end
end)

Players.PlayerRemoving:Connect(function(joueur)
	dernierSur[joueur] = nil
	dansLaRoche[joueur] = nil
	derniere[joueur] = nil
	verserXp(joueur, true)
	descente[joueur] = nil
	xpEnAttente[joueur] = nil
end)

-- Attributs tenus à jour : « ProfondeurMine » (mètres entiers, 1 m = 1 bloc, seulement sous la galerie) pour le
-- bouton, et « CoucheMine » (index dans CouchesMine.LISTE, dès qu'on est dans sa mine) pour le bandeau des couches
while true do
	for _, joueur in Players:GetPlayers() do
		-- tombé dans la roche : ni record, ni nouvelle couche, le filet ci-dessus le ramène
		local _, racine = vivant(joueur)
		if racine and MinePrivee.dansRoche(joueur, racine.Position) then continue end
		local bas = position(joueur)
		local valeur = if bas and bas > SEUIL then math.floor(bas / BLOC + 0.5) else nil
		if joueur:GetAttribute("ProfondeurMine") ~= valeur then
			joueur:SetAttribute("ProfondeurMine", valeur)
		end
		local couche = if bas then CouchesMine.index(bas / BLOC) else nil
		if couche then
			decouvrir(joueur, couche) -- avant « CoucheMine » : DecouverteEnCours doit arriver avant chez le client
		end
		if joueur:GetAttribute("CoucheMine") ~= couche then
			joueur:SetAttribute("CoucheMine", couche)
		end
		suivreRecord(joueur, valeur, couche)
		if not couche then
			coucheMax(joueur) -- l'aura de profondeur est connue dès le chargement, même au village
		end
	end
	task.wait(0.3)
end
