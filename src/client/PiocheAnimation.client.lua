--!strict
-- Coup de pioche · SCRIPT CLIENT : geste du corps entier (bras droit + main gauche sur le manche + taille).
-- Anticipation (pioche au-dessus/derrière l'épaule, torse cambré), frappe accélérée vers le minerai visé,
-- hit-stop + rebond à l'impact, retour en garde. Impact à 0.20 s.
-- Deux gestes alternent (au-dessus de la tête / en diagonale, voir VARIANTES), mêmes temps pour les deux.
-- Joueur local (07/12) : c'est lui qui rythme les coups (clic maintenu = un geste à chaque recharge) ; à l'impact,
-- FrappeLocale joue le résultat tout de suite et envoie la frappe au serveur. Autres joueurs : relais serveur CoupPioche.
-- Attribut local « PiocheGeste » pendant le geste : PiocheDosAnimation n'écrit alors plus le bras.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local IK = require(script.Parent:WaitForChild("RigIK"))
-- Traînée et particules propres à chaque pioche (02/12)
local TraineesPioches = require(script.Parent:WaitForChild("TraineesPioches"))
local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local remote = ReplicatedStorage:WaitForChild("CoupPioche") :: RemoteEvent
local FrappeLocale = require(script.Parent:WaitForChild("FrappeLocale"))
local Curseur = require(script.Parent:WaitForChild("Curseur")) -- fenêtre ou message ouvert : on arrête de frapper
-- Anneau du viseur et coup parfait (clic au bon moment)
local RythmePioche = require(script.Parent:WaitForChild("RythmePioche"))
local geste = ReplicatedStorage:WaitForChild("GestePioche") :: RemoteEvent
local Debris = game:GetService("Debris")
local SON_ELAN = "rbxassetid://9120972444" -- Wood Whoosh Quick Swings 1 : la pioche fend l'air
local joueur = Players.LocalPlayer

local lisse, sortie = IK.lisse, IK.sortie
-- Départ en douceur, arrivée franche : mélange des deux courbes (la sortie seule démarre d'un coup sec)
local function armer(u: number): number
	return 0.35 * sortie(u) + 0.65 * lisse(u)
end
local V = Vector3.new

local OCCUPE = 0.35 -- verrou serveur après un coup
-- 13/12 : en rafale (la roche cède à chaque coup, PiocheBraise « ACCEL_MAX_RAFALE »), le serveur permet un coup toutes
-- les GESTE_RAPIDE s et le geste joue plus vite (Etat.vitesse) ; même valeurs que PiocheBraise.server
local GESTE_RAPIDE = 0.2
local VITESSE_NORMALE_MAX = 1.3 -- 1 + ACCEL_MAX du serveur
local DUREE_MIN = 0.5
local T_HAUT, T_IMPACT, T_FIGE, T_REBOND = 0.13, 0.2, 0.25, 0.31
-- gel en plus du figé de l'impact (T_IMPACT → T_FIGE, 50 ms) quand le bloc cède / sur un coup parfait qui casse
local GEL_CASSE, GEL_PARFAIT = 0.05, 0.08
local SEP_MAINS = 0.85 -- main gauche plus bas sur le manche (studs)

-- Repère du torse (+X droite, +Y haut, -Z devant), main droite relative à l'épaule en longueurs de bras.
-- Manche : angle th depuis le haut vers l'arrière (0 = vertical, -pi/2 = devant, > 0 = derrière la tête).
local GARDE_P, GARDE_TH = V(-0.15, -0.5, -0.55), math.rad(-45)
local HAUT_P, HAUT_TH = V(0.1, 0.8, 0.3), math.rad(55)
local CTRL_MONTEE, CTRL_FRAPPE = V(0.25, 0.3, -0.5), V(0.02, 0.95, -0.45)
local REBOND_P, REBOND_TH = V(0.02, 0.14, 0.1), 0.3
local PITCH_HAUT, PITCH_IMPACT, PITCH_REBOND = 0.18, -0.32, -0.26
local YAW_HAUT = -0.28
local POLE_G, POLE_A, POLE_I = V(0.3, -0.6, 0.6), V(0.75, 0.55, 0.2), V(0.35, -0.85, 0.2)
local POLEG_G, POLEG_A, POLEG_I = V(-0.5, -0.7, 0.4), V(-0.3, -0.5, -0.8), V(-0.6, -0.75, 0.2)
local VISEE_DEFAUT, PORTEE_VISEE = 0.75, 7

-- Trois gestes qui alternent à chaque coup, avec exactement les mêmes temps (T_HAUT, T_IMPACT, T_FIGE, T_REBOND) :
--  1. coup au-dessus de la tête (pioche derrière l'épaule, torse cambré) ;
--  2. coup en diagonale depuis la droite : buste vrillé, pioche armée à hauteur de l'épaule droite ;
--  3. coup en diagonale depuis la gauche : la main droite croise devant le torse jusqu'à l'épaule gauche.
-- Seules les positions d'armé changent ; l'impact vise toujours le minerai (viser).
type Variante = {hautP: Vector3, hautTh: number, ctrlMontee: Vector3, ctrlFrappe: Vector3,
	pitchHaut: number, yawHaut: number, pole: Vector3, poleG: Vector3}
local VARIANTES: {Variante} = {
	{hautP = HAUT_P, hautTh = HAUT_TH, ctrlMontee = CTRL_MONTEE, ctrlFrappe = CTRL_FRAPPE,
		pitchHaut = PITCH_HAUT, yawHaut = YAW_HAUT, pole = POLE_A, poleG = POLEG_A},
	{hautP = V(0.62, 0.42, 0.32), hautTh = math.rad(38), ctrlMontee = V(0.55, -0.1, -0.25), ctrlFrappe = V(0.42, 0.62, -0.55),
		pitchHaut = 0.08, yawHaut = -0.72, pole = V(0.95, 0.2, 0.35), poleG = V(-0.1, -0.6, -0.8)},
	{hautP = V(-0.52, 0.4, 0.18), hautTh = math.rad(36), ctrlMontee = V(-0.3, -0.12, -0.4), ctrlFrappe = V(-0.32, 0.6, -0.55),
		pitchHaut = 0.08, yawHaut = 0.62, pole = V(0.25, -0.35, -0.9), poleG = V(-0.95, 0.15, 0.3)},
}

type Etat = {
	perso: Model, bras: IK.Bras?, gauche: IK.Bras?, outil: Instance?, actif: boolean, t: number, duree: number,
	poids: number, poidsDepart: number, p0: Vector3, th0: number, pitch: number, yaw: number, pitch0: number, yaw0: number,
	impP: Vector3, impTh: number, yawT: number, grip: CFrame, trail: Trail?, trailOn: boolean, variante: number,
	vfx: TraineesPioches.Etat?, impactFait: boolean, frappeFaite: boolean, estLocal: boolean, parfait: boolean, gel: number,
	vitesse: number,
}

local etats: {[Model]: Etat} = {}

local function etatDe(perso: Model): Etat
	local e = etats[perso]
	if not e then
		e = {
			perso = perso, bras = nil, gauche = nil, outil = nil, actif = false, t = 0, duree = DUREE_MIN,
			poids = 0, poidsDepart = 0, p0 = GARDE_P, th0 = GARDE_TH, pitch = 0, yaw = 0, pitch0 = 0, yaw0 = 0,
			impP = GARDE_P, impTh = GARDE_TH, yawT = 0, grip = CFrame.identity, trail = nil, trailOn = false, vfx = nil, impactFait = false,
			frappeFaite = false, estLocal = perso == joueur.Character, parfait = false, gel = 0,
			variante = #VARIANTES, vitesse = 1,
		}
		etats[perso] = e
		perso.Destroying:Once(function()
			etats[perso] = nil
		end)
	end
	return e :: Etat
end

local function cadence(outil: Instance): number
	local def = Pioches.get(outil:GetAttribute("PiocheId"))
	-- « Vitesse » : accélération de la série de coups (clic maintenu), réglée par le serveur
	local vitesse = math.max(outil:GetAttribute("Vitesse") or 1, 1)
	local plancher = if vitesse > VITESSE_NORMALE_MAX + 1e-3 then GESTE_RAPIDE else OCCUPE
	return math.max((if def then def.recharge else 0.6) / vitesse, plancher)
end

local function trainee(e: Etat, on: boolean)
	if e.trailOn ~= on then
		e.trailOn = on
		local tr = e.trail
		if tr and tr.Parent then
			tr.Enabled = on
		end
		TraineesPioches.activer(e.vfx, on)
	end
end

local function finir(e: Etat)
	trainee(e, false)
	e.actif = false
	e.poids, e.pitch, e.yaw = 0, 0, 0
	e.perso:SetAttribute("PiocheGeste", nil)
	IK.relacherBras(e.bras)
	IK.relacherBras(e.gauche)
end

-- Minerai le plus proche devant : angle de frappe sous l'horizontale et rotation de la taille vers lui
local function viser(e: Etat, b: IK.Bras, S: Vector3)
	local a, y = VISEE_DEFAUT, 0
	local racine = e.perso:FindFirstChild("HumanoidRootPart")
	if racine and racine:IsA("BasePart") then
		local rc = racine.CFrame
		local Sw = b.torse.CFrame:PointToWorldSpace(S)
		local best = PORTEE_VISEE
		for _, m in CollectionService:GetTagged("Minerai") do
			if m:IsA("BasePart") then
				local rel = rc:VectorToObjectSpace(m.Position + V(0, m.Size.Y * 0.35, 0) - Sw)
				local h = math.sqrt(rel.X * rel.X + rel.Z * rel.Z)
				local cote = math.atan2(-rel.X, -rel.Z)
				if rel.Z < -0.3 and h < best and math.abs(cote) < 1 then
					best = h
					a = math.clamp(math.atan2(-rel.Y, h) - 0.2, 0.05, 1.05)
					y = math.clamp(cote, -0.5, 0.5)
				end
			end
		end
	end
	e.impP = V(-0.12, 0.05 - 0.75 * math.sin(a), -0.75 * math.cos(a))
	e.impTh = -math.pi / 2 - 0.6 * a
	e.yawT = y
end

local function demarrer(e: Etat, outil: Instance)
	if not IK.brasValide(e.bras) then
		e.bras = IK.preparerBras(e.perso, "Right")
	end
	if not IK.brasValide(e.gauche) then
		e.gauche = IK.preparerBras(e.perso, "Left")
	end
	local b = e.bras
	if not b or not outil:IsA("Tool") then
		return
	end
	trainee(e, false)
	if e.poids == 0 then
		IK.relacherBras(b)
		IK.relacherBras(e.gauche)
	end
	local tr = outil:FindFirstChild("TraineePioche", true)
	e.trail = if tr and tr:IsA("Trail") then tr else nil
	-- traînée propre à la pioche : remplace la traînée simple du serveur
	e.vfx = TraineesPioches.preparer(outil)
	if e.vfx then
		e.trail = nil
	end
	e.impactFait = false
	e.gel = 0
	e.frappeFaite = false
	e.grip = (outil :: Tool).Grip.Rotation
	-- souffle de la pioche qui fend l'air (avant : son créé par le serveur et répliqué à tout le monde)
	local manche = outil:FindFirstChild("Handle")
	if manche and manche:IsA("BasePart") then
		local s = Instance.new("Sound")
		s.SoundId = SON_ELAN
		s.Volume = 0.5
		s.PlaybackSpeed = 0.9 + math.random() * 0.2
		s.RollOffMaxDistance = 90
		s.Parent = manche
		s:Play()
		Debris:AddItem(s, 2)
	end
	e.outil = outil
	local S, L = b.epaule.c0Origine.Position, b.l1 + b.l2
	local prise = b.main.CFrame * IK.priseMain(b.main, b.att)
	local d0 = b.torse.CFrame:VectorToObjectSpace((prise * e.grip:Inverse()).UpVector)
	e.p0 = (b.torse.CFrame:PointToObjectSpace(prise.Position) - S) / L
	e.th0 = math.clamp(math.atan2(d0.Z, d0.Y), -2.6, 1.6)
	viser(e, b, S)
	e.variante = e.variante % #VARIANTES + 1 -- geste suivant
	e.t = 0
	-- geste plus court que l'animation (rafale) : elle est jouée plus vite pour tenir dans la cadence
	local c = cadence(outil)
	e.vitesse = math.max(1, OCCUPE / c)
	e.duree = math.max(c * e.vitesse, DUREE_MIN)
	e.poidsDepart, e.pitch0, e.yaw0 = e.poids, e.pitch, e.yaw
	e.actif = true
	e.perso:SetAttribute("PiocheGeste", true)
end

-- ================= Joueur local et relais =================

local dernierLocal = -math.huge

-- Une fenêtre, un dialogue ou une découverte est à l'écran (11/12) : plus aucun coup. Le relâchement du clic est alors
-- avalé par la fenêtre : sans ça, le joueur continuait de frapper tout seul jusqu'à ce qu'il la ferme.
local function interrompu(): boolean
	return Curseur.estLibre() or joueur:GetAttribute("Fige") ~= nil and joueur:GetAttribute("Fige") ~= false
end

-- Lance un geste si la cadence le permet ; parfait : le clic est tombé dans la fenêtre de l'anneau (RythmePioche)
local function cliquer(outil: Tool, parfait: boolean): boolean
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not h or h.Health <= 0 or outil.Parent ~= perso then
		return false
	end
	if interrompu() then
		return false
	end
	local t = os.clock()
	-- jamais en avance sur la cadence du serveur (PiocheBraise : chaque coup en avance s'y cumule)
	if t - dernierLocal < cadence(outil) then
		return false
	end
	dernierLocal = t
	local e = etatDe(perso)
	demarrer(e, outil)
	e.parfait = parfait
	RythmePioche.armer(t, t + cadence(outil))
	geste:FireServer() -- les joueurs proches voient la pioche se lever (relais CoupPioche)
	return true
end

local branches: {[Tool]: () -> ()} = {} -- pioche → lance la série de coups (clic, ou doigt sur un bloc)
local boutonTenu = false -- doigt posé sur un bloc (« Toucher un bloc », plus bas)
local function brancher(o: Instance)
	if o:IsA("Tool") and o:GetAttribute("PiocheId") and not branches[o] then
		-- Clic maintenu : un geste à chaque fois que la cadence le permet, jusqu'au relâchement
		local tenu = false
		local appui = 0
		-- Coup parfait : un NOUVEAU clic dans la fenêtre de l'anneau (pas le clic maintenu). Un clic un peu en avance
		-- est gardé : le geste part tout seul à l'instant prêt, même si le bouton est déjà relâché.
		local function serie()
			appui += 1
			local n = appui
			local t = os.clock()
			local parfait = RythmePioche.clic(t)
			local garde = parfait or RythmePioche.attendre(t)
			-- l'anneau ne suit pas la cadence : un clic parfait attend le geste suivant (jusqu'à une recharge complète)
			local limite = t + (if parfait then 0.7 else 0.45)
			task.spawn(function()
				while (tenu or boutonTenu or (garde and os.clock() < limite)) and appui == n and o.Parent == joueur.Character do
					if interrompu() then
						-- 13/12 : seule une fenêtre ouverte arrête la série. Le court figé d'un minerai cassé (« Fige »,
						-- Minerais.server) coupait le clic maintenu : avec une grosse pioche, il fallait recliquer sans arrêt.
						-- Maintenant on attend la fin du figé et la pioche repart toute seule.
						if Curseur.estLibre() then
							tenu, boutonTenu = false, false -- il faudra recliquer une fois la fenêtre fermée
							break
						end
						task.wait(0.05)
						continue
					end
					-- doigt posé là où il n'y a plus rien à casser : on attend, sans frapper dans le vide
					local doigt = FrappeLocale.doigt()
					if boutonTenu and doigt and FrappeLocale.sousPoint(doigt) ~= "proche" then
						task.wait(0.1)
						continue
					end
					if cliquer(o, parfait) then
						garde, parfait = false, false
					end
					-- au doigt, inutile de rechercher le bloc touché à chaque image avant le prochain coup
					if doigt then task.wait(0.03) else RunService.Heartbeat:Wait() end
				end
			end)
		end
		branches[o] = serie
		o.Activated:Connect(function()
			if interrompu() or UserInputService.PreferredInput == Enum.PreferredInput.Touch then return end -- au doigt : plus bas
			tenu = true
			serie()
		end)
		o.Deactivated:Connect(function()
			tenu = false
		end)
		o:GetAttributeChangedSignal("Vitesse"):Connect(function()
			if o.Parent == joueur.Character then
				RythmePioche.ajuster(dernierLocal + cadence(o)) -- l'anneau suit la cadence réelle
			end
		end)
		o.Unequipped:Connect(function()
			tenu = false
		end)
		o.Destroying:Once(function()
			branches[o] = nil
		end)
	end
end
local function suivreConteneur(c: Instance?)
	if c then
		c.ChildAdded:Connect(brancher)
		for _, o in c:GetChildren() do
			brancher(o)
		end
	end
end
joueur.CharacterAdded:Connect(suivreConteneur)
joueur.ChildAdded:Connect(function(o)
	if o:IsA("Backpack") then
		suivreConteneur(o)
	end
end)
suivreConteneur(joueur.Character)
suivreConteneur(joueur:FindFirstChildOfClass("Backpack"))

-- ================= Toucher un bloc pour le casser (tactile, 11/12) =================
-- Pas de bouton : le doigt posé sur un minerai ou un bloc à portée lance la série de coups sur ce point précis, et elle
-- continue tant que le doigt reste posé (il peut glisser d'un bloc à l'autre). Un doigt qui glisse tout de suite tourne la
-- caméra, comme d'habitude. La pioche sort toute seule du sac. Trop loin : « Approche-toi ! » sous le doigt.
do
	local DUREE_TAPOTE = 0.35 -- s : au-delà, un doigt immobile ne compte plus comme un tapotement
	local SEUIL_GLISSE = 14 -- px : au-delà, avant le premier coup, le doigt tourne la caméra
	local ATTENTE = 0.09 -- s : le temps de savoir si le doigt glisse
	local playerGui = joueur:WaitForChild("PlayerGui") :: PlayerGui

	local ecran = Instance.new("ScreenGui")
	ecran.Name = "ToucherBloc"
	ecran.ResetOnSpawn = false
	ecran.IgnoreGuiInset = true
	ecran.DisplayOrder = 6
	ecran:SetAttribute("TailleLibre", true) -- AdaptationTelephone : taille gérée ici
	local avis = Instance.new("TextLabel")
	avis.Name = "Avis"
	avis.AnchorPoint = Vector2.new(0.5, 1)
	avis.Size = UDim2.fromOffset(170, 22)
	avis.BackgroundTransparency = 1
	avis.Font = Enum.Font.FredokaOne
	avis.Text = "Approche-toi !"
	avis.TextColor3 = Color3.fromRGB(255, 226, 120)
	avis.TextSize = 19
	avis.Visible = false
	avis.Parent = ecran
	local contour = Instance.new("UIStroke")
	contour.Color = Color3.fromRGB(60, 26, 6)
	contour.Thickness = 2
	contour.Parent = avis
	ecran.Parent = playerGui

	local doigt: InputObject? = nil
	local numero, numeroAvis = 0, 0
	local depart, pose, commence = Vector2.zero, 0, false
	local joysticks: {[InputObject]: {p: Vector2, t: number}} = {} -- doigts posés sur la zone du joystick

	local function versEcran(p: Vector3): Vector2 -- position d'un toucher → pixels du viewport
		return Vector2.new(p.X, p.Y) + GuiService:GetGuiInset()
	end
	local function piocheDans(c: Instance?): Tool?
		for _, o in if c then c:GetChildren() else {} do
			if o:IsA("Tool") and o:GetAttribute("PiocheId") then return o end
		end
		return nil
	end
	local function ennemiProche(racine: BasePart): boolean
		for _, p in workspace:GetPartBoundsInRadius(racine.Position, 18) do
			local m = p:FindFirstAncestorOfClass("Model")
			local h = m and m:FindFirstChildOfClass("Humanoid")
			if m and h and h.Health > 0 and not m:GetAttribute("PNJ") and not Players:GetPlayerFromCharacter(m) then return true end
		end
		return false
	end
	-- Pioche en main, ou sortie du sac si on touche quelque chose à casser (jamais à la place de l'épée en plein combat)
	local function prendrePioche(sortir: boolean): Tool?
		local perso = joueur.Character
		local outil = piocheDans(perso)
		if outil or not sortir then return outil end
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		local humain = perso and perso:FindFirstChildOfClass("Humanoid")
		outil = piocheDans(joueur:FindFirstChildOfClass("Backpack"))
		if not perso or not outil or not humain or humain.Health <= 0 or not (racine and racine:IsA("BasePart")) then return nil end
		if perso:FindFirstChildOfClass("Tool") and ennemiProche(racine) then return nil end
		humain:EquipTool(outil)
		return outil
	end
	-- Le personnage se tourne vers ce qu'il frappe (caméra libre : il pouvait lui tourner le dos)
	local function faireFace(point: Vector3?)
		local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
		if not point or not (racine and racine:IsA("BasePart")) then return end
		local plat = (point - racine.Position) * Vector3.new(1, 0, 1)
		if plat.Magnitude > 0.5 and plat.Unit:Dot(racine.CFrame.LookVector) < 0.6 then
			racine.CFrame = CFrame.lookAt(racine.Position, racine.Position + plat)
		end
	end
	local function frapper(ou: Vector2): boolean
		local etat, point = FrappeLocale.sousPoint(ou)
		if etat == "loin" then
			numeroAvis += 1
			local n = numeroAvis
			avis.Position = UDim2.fromOffset(ou.X, ou.Y - 34)
			avis.Visible = true
			task.delay(0.9, function()
				if n == numeroAvis then avis.Visible = false end
			end)
			return false
		end
		-- rien à casser sous le doigt : un coup devant soi quand même si la pioche est déjà en main (créatures)
		local outil = prendrePioche(etat == "proche")
		if not outil then return false end
		if etat == "proche" then
			faireFace(point)
			FrappeLocale.toucher(ou)
			RythmePioche.placer(ou)
		end
		brancher(outil)
		boutonTenu = true
		local serie = branches[outil]
		if serie then serie() end
		return etat == "proche"
	end
	local function relacher()
		doigt = nil
		boutonTenu = false
		FrappeLocale.toucher(nil)
	end

	-- Toucher avalé par le joystick (sa zone couvre tout le bas à gauche) : un simple tapotement y compte quand même
	local function surJoystick(p: Vector3): boolean
		for _, o in playerGui:GetGuiObjectsAtPosition(p.X, p.Y) do
			if o:IsA("GuiButton") or (o.Active and not o:FindFirstAncestor("TouchGui")) then return false end
		end
		return true
	end

	UserInputService.TouchStarted:Connect(function(entree, traite)
		if interrompu() then return end
		if traite then
			-- zone du joystick : seulement au lever du doigt, et sans gêner l'autre doigt qui mine
			if surJoystick(entree.Position) then joysticks[entree] = {p = versEcran(entree.Position), t = os.clock()} end
			return
		end
		if doigt and commence then return end
		numero += 1
		local n = numero
		doigt, commence = entree, false
		depart, pose = versEcran(entree.Position), os.clock()
		task.delay(ATTENTE, function()
			if n ~= numero or doigt ~= entree or commence then return end
			local ici = versEcran(entree.Position)
			if (ici - depart).Magnitude > SEUIL_GLISSE or FrappeLocale.sousPoint(ici) ~= "proche" then return end
			commence = frapper(ici)
		end)
	end)
	UserInputService.TouchMoved:Connect(function(entree)
		if entree == doigt and commence then
			local ici = versEcran(entree.Position)
			FrappeLocale.toucher(ici)
			RythmePioche.placer(ici)
		end
	end)
	UserInputService.TouchEnded:Connect(function(entree)
		local ici = versEcran(entree.Position)
		local j = joysticks[entree]
		joysticks[entree] = nil
		if entree ~= doigt and (not j or (doigt and commence)) then return end
		-- tapotement : un seul coup
		local d, t = if j then j.p else depart, if j then j.t else pose
		if (j or not commence) and (ici - d).Magnitude <= SEUIL_GLISSE and os.clock() - t <= DUREE_TAPOTE and not interrompu() then
			frapper(ici)
			relacher()
		elseif entree == doigt then
			relacher()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		if doigt then relacher() end
	end)
end

remote.OnClientEvent:Connect(function(perso: any)
	if typeof(perso) ~= "Instance" or not perso:IsA("Model") then
		return
	end
	local outil = perso:FindFirstChildOfClass("Tool")
	if not outil or not outil:GetAttribute("PiocheId") then
		return
	end
	if perso == joueur.Character then
		return -- notre propre geste est déjà joué au clic (le serveur ne nous l'envoie plus)
	end
	demarrer(etatDe(perso), outil)
end)

-- ================= Boucle =================

local function avancer(e: Etat, dt: number)
	-- Hitstop : pendant le gel, le geste reste collé à l'impact (la durée totale du geste ne change pas : le
	-- retour en garde rattrape)
	if e.gel > 0 and e.t >= T_IMPACT and e.t < T_FIGE then
		local g = math.min(e.gel, dt)
		e.gel -= g
		dt -= g
	end
	e.t += dt * (e.vitesse or 1)
	local t, D, b = e.t, e.duree, e.bras
	if t >= D or not b or not IK.brasValide(b) or e.outil == nil or (e.outil :: Instance).Parent ~= e.perso then
		finir(e)
		return
	end
	trainee(e, t >= T_HAUT and t <= T_FIGE + 0.03)
	-- Impact du joueur local : le résultat est joué tout de suite et la frappe part au serveur (FrappeLocale)
	if e.estLocal and not e.frappeFaite and t >= T_IMPACT then
		e.frappeFaite = true
		local outil = e.outil
		if outil and outil:IsA("Tool") then
			if e.parfait then RythmePioche.parfait() end
			local ok, issue = pcall(FrappeLocale.frapper, outil, e.parfait)
			if not ok then
				warn("[Pioche] frappe locale : " .. tostring(issue))
			elseif issue == "roche" and FrappeLocale.rafale() >= 2 then
				-- 13/12 : la roche cède à chaque coup (grosse pioche) : pas de gel, le geste file (minage fluide)
				e.gel = 0
			elseif issue == "roche" then
				-- le bloc cède : l'impact se fige un peu plus longtemps (hitstop), encore plus sur un coup parfait
				e.gel = if e.parfait then GEL_PARFAIT else GEL_CASSE
			elseif e.parfait then
				e.gel = GEL_CASSE
			end
		end
	end
	if e.vfx then
		if e.trailOn then
			TraineesPioches.suivre(e.vfx, dt)
		end
		if not e.impactFait and t >= T_IMPACT then
			e.impactFait = true
			TraineesPioches.impact(e.vfx, e.perso)
		end
	end

	local w = e.poidsDepart + (1 - e.poidsDepart) * lisse(t / 0.06)
	local v = VARIANTES[e.variante] or VARIANTES[1]
	local p: Vector3, th: number, pitch: number, yaw: number, pole: Vector3, poleG: Vector3
	if t < T_HAUT then
		local u = armer(t / T_HAUT)
		local m = 1 - u
		p = m * m * e.p0 + 2 * m * u * v.ctrlMontee + u * u * v.hautP
		th = e.th0 + (v.hautTh - e.th0) * u
		pitch = e.pitch0 + (v.pitchHaut - e.pitch0) * u
		yaw = e.yaw0 + (v.yawHaut + e.yawT * 0.5 - e.yaw0) * u
		pole, poleG = POLE_G:Lerp(v.pole, u), POLEG_G:Lerp(v.poleG, u)
	elseif t < T_IMPACT then
		local u = (t - T_HAUT) / (T_IMPACT - T_HAUT)
		local s = u * u
		local m = 1 - s
		p = m * m * v.hautP + 2 * m * s * v.ctrlFrappe + s * s * e.impP
		th = v.hautTh + (e.impTh - v.hautTh) * s * u
		pitch = v.pitchHaut + (PITCH_IMPACT - v.pitchHaut) * s
		yaw = v.yawHaut + e.yawT * 0.5 + (e.yawT * 0.5 - v.yawHaut) * s
		pole, poleG = v.pole:Lerp(POLE_I, s), v.poleG:Lerp(POLEG_I, s)
	elseif t < T_FIGE then
		local u = (t - T_IMPACT) / (T_FIGE - T_IMPACT)
		p = e.impP + V(0, 0.02 * math.sin(u * 9.42) * (1 - u), 0)
		th, pitch, yaw = e.impTh, PITCH_IMPACT, e.yawT
		pole, poleG = POLE_I, POLEG_I
	elseif t < T_REBOND then
		local u = armer((t - T_FIGE) / (T_REBOND - T_FIGE))
		p = e.impP + REBOND_P * u
		th = e.impTh + REBOND_TH * u
		pitch = PITCH_IMPACT + (PITCH_REBOND - PITCH_IMPACT) * u
		yaw = e.yawT
		pole, poleG = POLE_I, POLEG_I
	else
		local u = lisse((t - T_REBOND) / (D - T_REBOND))
		p = (e.impP + REBOND_P):Lerp(GARDE_P, u)
		th = e.impTh + REBOND_TH + (GARDE_TH - e.impTh - REBOND_TH) * u
		pitch, yaw = PITCH_REBOND * (1 - u), e.yawT * (1 - u)
		pole, poleG = POLE_I:Lerp(POLE_G, u), POLEG_I:Lerp(POLEG_G, u)
		w *= 1 - u
	end
	e.poids, e.pitch, e.yaw = w, pitch, yaw

	if e.perso:GetAttribute("EpeeGeste") then
		return
	end
	local S, L = b.epaule.c0Origine.Position, b.l1 + b.l2
	local d = V(0, math.cos(th), math.sin(th))
	local n = V(0, -d.Z, d.Y)
	local main = S + p * L
	IK.poserBras(b, main, pole, d, n, e.grip, w)
	local g = e.gauche
	if g and IK.brasValide(g) then
		IK.poserBras(g, main - d * SEP_MAINS, poleG, d, n, e.grip, w)
	end
	IK.poserTaille(b, pitch * w, yaw * w)
end

local derniere = os.clock()
RunService.PreSimulation:Connect(function()
	local t = os.clock()
	local dt = math.min(t - derniere, 0.1)
	derniere = t
	for _, e in etats do
		if e.actif then
			avancer(e, dt)
		end
	end
end)
