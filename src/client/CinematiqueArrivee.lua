-- Cinématique d'arrivée d'un nouveau joueur · MODULE CLIENT (08/12)
-- Appelé par Tutoriel.client juste avant l'accueil de Margot (étape « intro », scène tutoIntro pas encore vue).
-- Petite histoire de 12 s, bandes noires et musique douce. Passer : un seul appui (Espace, clic, manette A ou doigt sur
-- l'écran, 11/12 : avant il fallait maintenir 2,5 s) ; seule la cinématique est passée, le tuto continue normalement.
-- Téléphone et tablette (11/12) : version courte d'environ 4 s, la scène commence à DEBUT_COURT (face à la pioche, puis
-- il la ramasse) ; 59 % des joueurs sur téléphone partaient avant la fin de l'arrivée.
--   1. 0-3 s    plan large qui glisse le long de la rivière : il arrive à pied par le bout sud du pont,
--               lentement, en regardant à gauche, à droite, vers le village, comme quelqu'un qui découvre les lieux ;
--   2. 3-5,5 s  caméra basse dans son dos : il marche sur le pont ;
--   3. 5,5-7 s  gros plan : une pioche (SA pioche de départ) couchée sur les dalles, au milieu du pont, qui luit ;
--   4. 7-9 s    plan de face : il s'arrête et la regarde ;
--   5. 9-12 s   plan qui tourne autour de lui : il s'accroupit, la saisit par le manche, la lève au-dessus de la tête
--               (éclat de lumière + son), puis fondu et retour au jeu.
-- Un DOUBLE local de son avatar joue la scène (personne d'autre ne la voit). Le vrai personnage, figé et caché pour
-- lui seul pendant la scène, est ensuite posé à l'endroit où le double a ramassé la pioche : le jeu reprend sur le pont.
-- Pont : la pièce « Tablier » du modèle « Riviere » (Village.lua), lue au moment de jouer ; repli si absente.
-- Plan 1 : avant la scène, plusieurs trajets de caméra au-dessus de la rivière sont testés par rayons ; on garde le premier
-- d'où rien ne cache le marcheur, et la caméra s'arrête de toute façon devant un mur plutôt que de le traverser.
-- La copie est ancrée et avancée par CFrame ; poses en PreSimulation (AnimationConstraint), le reste en PostSimulation
-- (même méthode que CinematiqueMinerai).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local UserInputService = game:GetService("UserInputService")

local IK = require(script.Parent:WaitForChild("RigIK"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local PiochesVoxels = require(Partage:WaitForChild("PiochesVoxels"))
local Pioches = require(Partage:WaitForChild("Pioches"))

local joueur = Players.LocalPlayer
local V = Vector3.new
local HAUT = V(0, 1, 0)
local lisse = IK.lisse

local Cinematique = {}

-- Chronologie (secondes de scène)
local T = {
	marche = 0.3, arrive = 6.2, -- marche sur le pont, arrêt devant la pioche
	plan2 = 3, plan3 = 5.5, plan4 = 7, plan5 = 9,
	regarde = 6.0, -- la tête se baisse vers la pioche
	tend = 9.1, prise = 9.75, -- il se penche, la main droite rejoint le manche
	leve = 10.85, -- pioche au-dessus de la tête (éclat de lumière)
	fin = 11.55, duree = 12,
}
local DEBUT_COURT = 8.2 -- tactile : la scène commence ici (fin du plan 4), il est déjà arrêté devant la pioche
local DELAI_PASSER = 0.5 -- secondes avant qu'un appui passe la scène (un doigt qui tapotait pendant le chargement ne compte pas)
local ANIM_MARCHE = "rbxassetid://507777826"
local ANIM_REPOS = "rbxassetid://507766666"
local VITESSE_ANIM = 6.4 -- vitesse (studs/s) pour laquelle la marche R15 joue à vitesse 1
local MUSIQUE = "rbxassetid://105420708838818" -- Autumn Vale Records (village paisible, déjà utilisée par MusiqueAmbiance)
local SON_ECLAT = "rbxasset://sounds/electronicpingshort.wav"
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local DEPART_RECUL = 21 -- le double part à 21 studs de la pioche (côté sud) : marche lente, il découvre les lieux
-- en marchant, il regarde autour de lui, étonné : {instant, tête à gauche (+) / à droite (-), tête levée (+)}
local REGARDS = {
	{0.3, 0, 0}, {1.1, 0.7, 0.14}, {1.8, 0.7, 0.1}, -- à gauche, vers les maisons
	{2.6, -0.75, 0.16}, {3.3, -0.75, 0.08}, -- à droite
	{3.9, 0.25, 0.3}, {4.5, 0.25, 0.25}, -- lève les yeux vers le village
	{5.1, 0, 0}, -- de nouveau devant lui
}
-- point du manche tenu par la main, repère de la pioche (manche le long de Y, tête en +Y) : même rôle que Tool.Grip
local GRIP_PIOCHE = CFrame.new(0, -1.6, 0)
-- couchée sur le flanc sur les dalles, le bout du manche tourné vers sa main droite (repère : face au sens de marche)
local ROT_POSEE = CFrame.Angles(0, math.rad(-35), 0) * CFrame.Angles(0, 0, math.rad(90))
-- tenue levée : tête en haut, pic vers l'avant
local ROT_LEVEE = CFrame.Angles(math.rad(-10), 0, math.rad(-6))
local ACCROUPI = math.rad(72) -- flexion des cuisses quand il s'accroupit pour ramasser la pioche
local OR = Color3.fromRGB(255, 205, 90)
local INTERFACES = {Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Chat, Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.Health}

local function creer(classe: string, props: {[string]: any}, parent: Instance?): any
	local i = Instance.new(classe)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then i.Parent = parent end
	return i
end

local function tourner(j: IK.Joint?, rot: CFrame)
	if not j or not IK.jointValide(j) then return end
	if j.moteur:IsA("AnimationConstraint") then
		(j.moteur :: AnimationConstraint).Transform *= rot
		return
	end
	local cadre = j.cadre
	if cadre:IsA("Motor6D") then cadre.C0 = j.c0Origine * rot else (cadre :: Attachment).CFrame = j.c0Origine * rot end
end

-- pose absolue d'une articulation : rotation autour de X dans le repère de la pièce parente (jambes accroupies)
local function plier(j: IK.Joint?, angle: number)
	if not j or not IK.jointValide(j) then return end
	local rot = j.rotC0Inv * CFrame.Angles(angle, 0, 0) * j.c0Origine.Rotation
	if j.moteur:IsA("AnimationConstraint") then
		(j.moteur :: AnimationConstraint).Transform = rot
	elseif j.cadre:IsA("Motor6D") then
		(j.cadre :: Motor6D).C0 = j.c0Origine * rot
	end
end

-- position du point d'articulation de j dans sa pièce enfant (C1)
local function c1(j: IK.Joint): Vector3
	local m = j.moteur :: any
	if j.moteur:IsA("Motor6D") then return m.C1.Position end
	return if m.Attachment1 then m.Attachment1.Position else Vector3.zero
end

-- point le plus bas d'un modèle (pièces visibles)
local function basModele(m: Model): number
	local bas = math.huge
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local cf, s = d.CFrame, d.Size / 2
			local e = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
			bas = math.min(bas, cf.Position.Y - e)
		end
	end
	return bas
end

local function idAnimation(perso: Model, dossier: string, nom: string, defaut: string): string
	local animate = perso:FindFirstChild("Animate")
	local d = animate and animate:FindFirstChild(dossier)
	local a = d and d:FindFirstChild(nom)
	if a and a:IsA("Animation") and a.AnimationId ~= "" then
		return a.AnimationId
	end
	return defaut
end

local function piste(animator: Animator, id: string, priorite: Enum.AnimationPriority): AnimationTrack?
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, p = pcall(function()
		return animator:LoadAnimation(a)
	end)
	if ok and p then
		p.Looped = true
		p.Priority = priorite
		return p
	end
	return nil
end

-- Double du personnage : sans scripts, outils, pioche dans le dos ni étiquettes ; racine ancrée
local function cloner(perso: Model): Model?
	local exclus: {Instance} = {}
	for _, enfant in perso:GetChildren() do
		if enfant.Archivable and (enfant:IsA("Tool") or enfant:IsA("LuaSourceContainer") or enfant:IsA("ForceField")
			or enfant:IsA("BillboardGui") or enfant:IsA("Highlight") or enfant.Name == "PiocheDos") then
			enfant.Archivable = false
			table.insert(exclus, enfant)
		end
	end
	local avant = perso.Archivable
	perso.Archivable = true
	local ok, copie = pcall(function()
		return perso:Clone()
	end)
	perso.Archivable = avant
	for _, enfant in exclus do enfant.Archivable = true end
	if not ok or not copie then return nil end
	local c = copie :: Model
	for _, d in c:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Tool") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("Highlight")
			or d.Name == "PiocheDos" then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("Attachment") or d:IsA("Motor6D") then
			local origine = d:GetAttribute("C0Origine")
			if typeof(origine) == "CFrame" then
				if d:IsA("Motor6D") then d.C0 = origine else (d :: Attachment).CFrame = origine end
			end
		end
	end
	c.Name = "MineurArrivee"
	return c
end

-- Pioche de départ du joueur (modèle en blocs, repère du manche) ; pioche simple en pièces si aucun modèle
local function construirePioche(): Model
	local id = joueur:GetAttribute("Pioche")
	local m = (type(id) == "string" and PiochesVoxels.existe(id) and PiochesVoxels.construire(id))
		or (PiochesVoxels.existe(Pioches.DEPART) and PiochesVoxels.construire(Pioches.DEPART)) or nil
	if m then
		m.WorldPivot = CFrame.identity
		return m
	end
	local modele = Instance.new("Model")
	modele.Name = "PiocheSimple"
	local function bloc(taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material)
		creer("Part", {Size = taille, CFrame = cf, Color = couleur, Material = mat, Anchored = true, CanCollide = false, CanQuery = false,
			CanTouch = false, CastShadow = false}, modele)
	end
	bloc(V(0.35, 5.3, 0.35), CFrame.new(0, 0, 0), Color3.fromRGB(110, 74, 40), Enum.Material.Wood)
	bloc(V(0.5, 0.6, 3.6), CFrame.new(0, 2.2, -0.4), Color3.fromRGB(120, 120, 128), Enum.Material.Metal)
	modele.WorldPivot = CFrame.identity
	return modele
end

-- Le pont : milieu du tablier, direction de marche (vers le village, -Z) et dessus des dalles
local function trouverPont(): (Vector3, Vector3)
	for _, d in workspace:GetDescendants() do
		if d.Name == "Tablier" and d:IsA("BasePart") and d.Parent and d.Parent.Name == "Riviere" then
			local p = d :: BasePart
			local cf = p.CFrame
			-- axe long horizontal du tablier
			local axe = if p.Size.Z >= p.Size.X then cf.LookVector else cf.RightVector
			axe = V(axe.X, 0, axe.Z).Unit
			if axe.Z > 0 then axe = -axe end -- on marche vers le nord (le village, la fontaine)
			local dessus = cf.Position + cf.UpVector * (p.Size.Y / 2)
			return V(cf.Position.X, dessus.Y, cf.Position.Z), axe
		end
	end
	return V(0, 0.6, 82), V(0, 0, -1)
end

-- ================= Scène =================
-- Bloque jusqu'à la fin (≈ 12 s une fois l'écran de chargement fermé, ≈ 4 s en tactile). Sans danger : toute erreur termine la scène
-- proprement et rend la main au joueur.
function Cinematique.jouer()
	local perso = joueur.Character or joueur.CharacterAdded:Wait()
	local h = perso:WaitForChild("Humanoid", 10) :: Humanoid?
	local camera = workspace.CurrentCamera
	if not (h and camera) or h.Health <= 0 then return end
	local vraiPerso = perso :: Model
	local vraiRac = vraiPerso:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not vraiRac then return end
	joueur:SetAttribute("CinematiqueArrivee", true)
	local tactile = UserInputService.PreferredInput == Enum.PreferredInput.Touch -- version courte

	-- ===== écran : noir, bandes de cinéma, éclat =====
	local ecran = creer("ScreenGui", {Name = "CinematiqueArriveeEcran", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 61},
		joueur:WaitForChild("PlayerGui"))
	local voile = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 10}, ecran)
	local eclair = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 246, 210), BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 9}, ecran)
	local bandes = {}
	for _, s in {0, 1} do
		table.insert(bandes, creer("Frame", {AnchorPoint = Vector2.new(0, s), Position = UDim2.fromScale(0, s), Size = UDim2.fromScale(1, 0.11),
			BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 3}, ecran))
	end

	-- interface du jeu, menus Roblox et invites masqués ; contrôles coupés ; vrai personnage caché (pour lui seul)
	local guis: {ScreenGui} = {}
	for _, g in joueur.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g ~= ecran and g.Name ~= "ChargementJeu" then
			g.Enabled = false
			table.insert(guis, g)
		end
	end
	local coeurs: {[number]: boolean} = {}
	for i, ty in INTERFACES do
		local ok, actif = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, ty)
		if ok then
			coeurs[i] = actif
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, false)
		end
	end
	local invites = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	local controles: any = nil
	pcall(function()
		local module = joueur:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)
		if module then
			controles = (require(module :: ModuleScript) :: any):GetControls()
			controles:Disable()
		end
	end)
	pcall(function() h:UnequipTools() end)
	local transparences: {[BasePart]: number} = {}
	for _, d in vraiPerso:GetDescendants() do
		if d:IsA("BasePart") then
			transparences[d] = d.LocalTransparencyModifier
			d.LocalTransparencyModifier = 1
		end
	end
	local cacheAjout = vraiPerso.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			transparences[d] = d.LocalTransparencyModifier
			d.LocalTransparencyModifier = 1
		end
	end)
	-- la caméra de Roblox réécrit la transparence locale à chaque image : on repasse après elle
	local NOM_CACHE = "CinematiqueArriveeCache"
	RunService:BindToRenderStep(NOM_CACHE, Enum.RenderPriority.Camera.Value + 5, function()
		for p in transparences do
			if p.Parent then p.LocalTransparencyModifier = 1 end
		end
	end)

	local nettoyer: {Instance} = {}
	local typeCamera = camera.CameraType
	local champ = camera.FieldOfView
	local finPosition: CFrame? = nil

	local ok, err = pcall(function()
		-- ===== lieux =====
		local milieu, AV = trouverPont()
		local DR = AV:Cross(HAUT).Unit -- droite du marcheur
		local filtre = RaycastParams.new()
		filtre.FilterType = Enum.RaycastFilterType.Exclude
		filtre.IgnoreWater = true
		local ignorer: {Instance} = {vraiPerso}
		local guidage = workspace:FindFirstChild("TutoGuidage")
		if guidage then table.insert(ignorer, guidage) end
		-- sol sous p : rayon lancé 5 studs au-dessus du dernier sol connu (jamais depuis un toit, une arche, un lampadaire)
		local function sol(p: Vector3, reference: number): number
			filtre.FilterDescendantsInstances = ignorer
			local r = workspace:Raycast(V(p.X, reference + 5, p.Z), V(0, -14, 0), filtre)
			return if r then r.Position.Y else reference
		end
		-- premier obstacle opaque entre deux points (maison, arbre, terrain) ; les pièces presque invisibles sont ignorées
		local function obstacle(de: Vector3, a: Vector3): RaycastResult?
			local liste = table.clone(ignorer)
			for _ = 1, 6 do
				filtre.FilterDescendantsInstances = liste
				local r = workspace:Raycast(de, a - de, filtre)
				if not r then return nil end
				local inst = r.Instance
				if inst:IsA("BasePart") and inst.Transparency > 0.6 then
					table.insert(liste, inst)
				else
					return r
				end
			end
			return nil
		end

		-- ===== la pioche plantée au milieu du pont =====
		local pioche = construirePioche()
		for _, d in pioche:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			end
		end
		pioche.Name = "PiocheArrivee"
		table.insert(nettoyer, pioche)
		table.insert(ignorer, pioche)
		local orientation = CFrame.lookAt(V(), AV)
		local rotPosee = orientation * ROT_POSEE
		local rotLevee = orientation * ROT_LEVEE
		local ySol = sol(milieu, milieu.Y)
		-- couchée à plat : son point le plus bas touche juste le dessus des dalles
		local cfPosee = CFrame.new(V(milieu.X, ySol, milieu.Z)) * rotPosee
		pioche:PivotTo(cfPosee)
		cfPosee += HAUT * (ySol + 0.02 - basModele(pioche))
		pioche:PivotTo(cfPosee)
		pioche.Parent = workspace
		local priseMonde = (cfPosee * GRIP_PIOCHE).Position
		local teteMonde = cfPosee * V(0, 1.9, 0)

		-- lueur, colonne de lumière, étincelles, anneau sur les dalles
		local lumiere = creer("PointLight", {Color = OR, Brightness = 1.6, Range = 10, Shadows = false}, nil)
		local ancre = creer("Part", {Name = "LueurPioche", Size = V(0.2, 0.2, 0.2), Transparency = 1, Anchored = true, CanCollide = false,
			CanQuery = false, CanTouch = false, CFrame = CFrame.new(teteMonde + HAUT * 0.6)}, workspace)
		table.insert(nettoyer, ancre)
		table.insert(ignorer, ancre)
		lumiere.Parent = ancre
		local etincelles = creer("ParticleEmitter", {Texture = TEX_ETINCELLE, LightEmission = 0.6, LightInfluence = 0, Rate = 10,
			Color = ColorSequence.new(Color3.new(1, 1, 1), OR), Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(0.6, 2),
			SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, 1.2, 0),
			Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0)})}, ancre)
		local anneau = creer("Part", {Name = "AnneauPioche", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = OR,
			Size = V(0.06, 3, 3), Transparency = 0.6, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			CFrame = CFrame.new(V(milieu.X, ySol + 0.04, milieu.Z)) * CFrame.Angles(0, 0, math.pi / 2)}, workspace)
		table.insert(nettoyer, anneau)
		table.insert(ignorer, anneau)
		local colonne = creer("Part", {Name = "ColonnePioche", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = OR,
			Size = V(30, 1.2, 1.2), Transparency = 0.9, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			CFrame = CFrame.new(V(milieu.X, ySol + 15, milieu.Z)) * CFrame.Angles(0, 0, math.pi / 2)}, workspace)
		table.insert(nettoyer, colonne)
		table.insert(ignorer, colonne)

		-- ===== le double =====
		local acteur = cloner(vraiPerso)
		local hum = acteur and acteur:FindFirstChildOfClass("Humanoid")
		local rac = acteur and acteur:FindFirstChild("HumanoidRootPart")
		local torse = acteur and acteur:FindFirstChild("UpperTorso")
		if not (acteur and hum and rac and rac:IsA("BasePart") and torse and torse:IsA("BasePart")) then
			error("personnage impossible à copier")
		end
		table.insert(nettoyer, acteur)
		table.insert(ignorer, acteur)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		pcall(function() hum.EvaluateStateMachine = false end)
		rac.Anchored = true
		local hauteurRacine = if hum.RigType == Enum.HumanoidRigType.R6 then 3 else hum.HipHeight + rac.Size.Y / 2
		-- arrêt : le manche juste devant sa main droite (un peu en avant, un peu à droite)
		local arret = V(priseMonde.X, 0, priseMonde.Z) - AV * 1.15 - DR * 0.75
		local depart = arret - AV * DEPART_RECUL
		local dernierSol = sol(depart, milieu.Y + 2)
		local function posSol(p: Vector3): Vector3
			dernierSol = sol(p, dernierSol)
			return V(p.X, dernierSol + hauteurRacine, p.Z)
		end
		local yLisse = posSol(depart).Y
		local cfDepart = CFrame.lookAt(posSol(depart), posSol(depart) + AV)
		if tactile then -- version courte : il est déjà sur le pont, devant la pioche
			dernierSol = sol(arret, milieu.Y + 2)
			yLisse = posSol(arret).Y
		end
		acteur:PivotTo(cfDepart)
		acteur.Parent = workspace

		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = hum
		local marche = piste(animator, idAnimation(vraiPerso, "walk", "WalkAnim", ANIM_MARCHE), Enum.AnimationPriority.Movement)
		local repos = piste(animator, idAnimation(vraiPerso, "idle", "Animation1", ANIM_REPOS), Enum.AnimationPriority.Idle)
		local droit = IK.preparerBras(acteur, "Right", true)
		local gauche = IK.preparerBras(acteur, "Left", true)
		IK.relacherBras(droit)
		IK.relacherBras(gauche)
		local cou = IK.trouverJoint(acteur, "Neck")
		local tete = acteur:FindFirstChild("Head") :: BasePart?
		-- jambes (accroupi pour ramasser) : cuisse vers l'avant, tibia vers l'arrière, pied à plat ; la racine descend d'autant
		local jambes: {{hanche: IK.Joint, genou: IK.Joint, cheville: IK.Joint?}} = {}
		local longueurJambe = 0
		for _, cote in {"Right", "Left"} do
			local hanche = IK.trouverJoint(acteur, cote .. "Hip")
			local genou = IK.trouverJoint(acteur, cote .. "Knee")
			local cheville = IK.trouverJoint(acteur, cote .. "Ankle")
			if hanche and genou then
				table.insert(jambes, {hanche = hanche, genou = genou, cheville = cheville})
				local cuisse = (genou.c0Origine.Position - c1(hanche)).Magnitude
				local tibia = if cheville then (cheville.c0Origine.Position - c1(genou)).Magnitude else cuisse
				longueurJambe = math.max(longueurJambe, cuisse + tibia)
			end
		end
		if #jambes < 2 then longueurJambe = 0 end -- pas de jambes R15 : il se penche seulement
		local jambesPliees = false
		local function accroupi(ts: number): number
			if ts < T.tend - 0.15 then return 0 end
			if ts < T.prise then return lisse((ts - (T.tend - 0.15)) / (T.prise - T.tend + 0.15)) end
			return 1 - lisse((ts - (T.prise + 0.15)) / 0.6)
		end

		-- marche : accélération douce, palier, freinage
		local DIST = DEPART_RECUL
		local TW, TA, TD = T.arrive - T.marche, 0.6, 1.2
		local VMAX = DIST / (TW - TA / 2 - TD / 2)
		local function parcours(tau: number): (number, number)
			if tau <= 0 then return 0, 0 end
			if tau >= TW then return DIST, 0 end
			if tau < TA then return VMAX * tau * tau / (2 * TA), VMAX * tau / TA end
			local r = TW - tau
			if r < TD then return DIST - VMAX * r * r / (2 * TD), VMAX * r / TD end
			return VMAX * (tau - TA / 2), VMAX
		end

		-- musique douce (la musique d'ambiance se tait : attribut CinematiqueArrivee)
		local musique = creer("Sound", {Name = "MusiqueArrivee", SoundId = MUSIQUE, Volume = 0, Looped = false}, SoundService)
		table.insert(nettoyer, musique)
		local eclat = creer("Sound", {Name = "EclatPioche", SoundId = SON_ECLAT, Volume = 0.6, PlaybackSpeed = 0.8}, SoundService)
		table.insert(nettoyer, eclat)

		-- ===== plan 1 : trajet de caméra dégagé =====
		-- la caméra glisse au-dessus de la rivière ; on essaie plusieurs côtés, distances et hauteurs et on garde le premier
		-- trajet d'où l'on voit le marcheur sans maison, arbre ni colline entre les deux
		local function camPlan1(u: number, c: {cote: number, dist: number, haut: number}): Vector3
			return milieu + DR * (c.cote * c.dist) + HAUT * (c.haut - 2 * u) - AV * (5 - 7 * u)
		end
		local function visePlan1(ts: number): Vector3
			local d = parcours(ts - T.marche)
			local p = depart + AV * d
			return V(p.X, sol(p, milieu.Y + 2) + 3, p.Z) + AV * 4
		end
		local plan1 = {cote = 1, dist = 26, haut = 10}
		local meilleur = math.huge
		for _, haut in if tactile then {} else {10, 15, 21} do -- version courte : pas de plan 1, rien à chercher
			for _, dist in {26, 18, 12} do
				for _, cote in {1, -1} do
					local c = {cote = cote, dist = dist, haut = haut}
					local gene = 0
					for k = 0, 12 do
						local u = k / 12
						if obstacle(visePlan1(u * T.plan2), camPlan1(u, c)) then gene += 1 end
					end
					if gene < meilleur then
						meilleur, plan1 = gene, c
					end
				end
				if meilleur == 0 then break end
			end
			if meilleur == 0 then break end
		end

		-- ===== boucle =====
		local ts = if tactile then DEBUT_COURT else 0
		local pret = false
		local fini = false
		local marcheEtat = 0
		local poseD = false
		local enMain = false
		local ecartPrise = CFrame.identity
		local tPrise = 0
		local eclatFait = false
		local fonduFait = false

		-- orientation de la pioche voulue dans la main : couchée au moment de la saisir, puis redressée en la levant
		local function rotVoulue(): CFrame
			if ts < T.prise then return rotPosee end
			return rotPosee:Lerp(rotLevee, lisse((ts - T.prise) / (T.leve - T.prise)))
		end

		local function poser(dt: number)
			if not pret then dt = 0 end
			ts += dt
			local d, v = parcours(ts - T.marche)
			local p = depart + AV * d
			local cible = posSol(p)
			yLisse += (cible.Y - yLisse) * math.min(1, dt * 12) -- marches de l'escalier adoucies
			-- accroupi : la racine descend de ce que les jambes pliées raccourcissent
			local s = accroupi(ts)
			local angle = ACCROUPI * s
			local baisse = longueurJambe * (1 - math.cos(angle))
			local pos = V(cible.X, (if ts == 0 then cible.Y else yLisse) - baisse, cible.Z)
			local cfRac = CFrame.lookAt(pos, pos + AV)
			rac.CFrame = cfRac
			finPosition = cfRac + HAUT * baisse
			if s > 0 or jambesPliees then
				for _, j in jambes do
					plier(j.hanche, angle)
					plier(j.genou, -2 * angle)
					plier(j.cheville, angle)
				end
				jambesPliees = s > 0
			end

			if marcheEtat == 0 and ts >= T.marche then
				marcheEtat = 1
				if marche then marche:Play(0.3, 1, 0.2) end
				if repos then repos:Stop(0.3) end
			elseif marcheEtat == 1 then
				if marche then marche:AdjustSpeed(math.max(v, 0.8) / VITESSE_ANIM) end
				if ts >= T.arrive - 0.15 then
					marcheEtat = 2
					if marche then marche:Stop(0.35) end
					if repos then repos:Play(0.4) end
				end
			end

			-- tête : se baisse vers la pioche, puis suit la pioche levée
			local pitchTete = 0
			local yawTete = 0
			-- tête qui regarde autour pendant la marche (le buste suit un peu)
			for i = 1, #REGARDS - 1 do
				local a, b = REGARDS[i], REGARDS[i + 1]
				if ts >= a[1] and ts < b[1] then
					local u = lisse((ts - a[1]) / (b[1] - a[1]))
					yawTete = a[2] + (b[2] - a[2]) * u
					pitchTete = a[3] + (b[3] - a[3]) * u
				end
			end
			if tete and ts >= T.regarde - 0.4 then
				local vise = if enMain then (pioche:GetPivot().Position) else teteMonde
				local vers = vise - tete.Position
				local horiz = math.sqrt(vers.X * vers.X + vers.Z * vers.Z)
				local voulu = math.clamp(math.atan2(vers.Y, horiz), -0.75, 0.8)
				pitchTete = voulu * lisse((ts - (T.regarde - 0.4)) / 0.6)
			end

			-- buste : se penche en s'accroupissant, se redresse et se cambre en levant la pioche
			local penche = 0
			if ts >= T.tend and ts < T.prise then
				penche = -0.6 * lisse((ts - T.tend) / (T.prise - T.tend))
			elseif ts >= T.prise and ts < T.leve then
				local u = lisse((ts - T.prise) / (T.leve - T.prise))
				penche = -0.6 * (1 - u) + 0.12 * u
			elseif ts >= T.leve then
				penche = 0.12
			end
			local tc = cfRac * rac.CFrame:ToObjectSpace(torse.CFrame)
			if droit and IK.brasValide(droit) then
				IK.poserTaille(droit, penche, yawTete * 0.3)
				local taille = droit.taille
				if taille and taille.moteur:IsA("AnimationConstraint") then
					local joint = taille.moteur :: AnimationConstraint
					local a, b = joint.Attachment0, joint.Attachment1
					if a and b and a.Parent and a.Parent:IsA("BasePart") then
						local bas = cfRac * rac.CFrame:ToObjectSpace((a.Parent :: BasePart).CFrame)
						tc = bas * a.CFrame * joint.Transform * b.CFrame:Inverse()
					end
				end
			end

			-- main droite : se pose sur le manche (poing autour du manche, dans son axe), puis monte au-dessus de la tête
			local w = 0
			local point = priseMonde
			if ts >= T.tend then
				w = lisse((ts - T.tend) / (T.prise - T.tend))
				if ts >= T.prise then
					local u = lisse((ts - T.prise) / (T.leve - T.prise))
					local sommet = cfRac * V(0.35, 3.1, -0.35) + HAUT * baisse
					local devant = cfRac * V(0.55, 1.4, -1.3) + HAUT * baisse
					local a = 1 - u
					point = priseMonde * (a * a) + devant * (2 * a * u) + sommet * (u * u)
					if ts >= T.leve then
						point = sommet + HAUT * (0.06 * math.sin((ts - T.leve) * 5))
					end
				end
			end
			if droit and IK.brasValide(droit) then
				if w > 0 then
					local rot = rotVoulue()
					IK.poserBras(droit, tc:PointToObjectSpace(point), V(1, -0.2, 0.5), tc:VectorToObjectSpace(rot.UpVector),
						tc:VectorToObjectSpace(rot.ZVector), CFrame.identity, w)
					poseD = true
				elseif poseD then
					IK.relacherBras(droit)
					poseD = false
				end
			end
			tourner(cou, CFrame.Angles(pitchTete, yawTete * 0.75, 0))
		end

		-- repère de la pioche tenue : celui de la main droite, décalé comme un outil (Handle = prise × Grip⁻¹)
		local function piocheEnMain(): CFrame?
			if droit and IK.brasValide(droit) then
				return droit.main.CFrame * IK.priseMain(droit.main, droit.att) * GRIP_PIOCHE:Inverse()
			end
			return nil
		end

		local function cam(pos: Vector3, vise: Vector3, fov: number)
			camera.CFrame = CFrame.lookAt(pos, vise)
			camera.FieldOfView = fov
		end
		-- même chose, mais la caméra s'arrête devant un mur au lieu de passer au travers
		local function camDegagee(pos: Vector3, vise: Vector3, fov: number)
			local r = obstacle(vise, pos)
			if r then
				pos = r.Position + (vise - pos).Unit * 0.8
			end
			cam(pos, vise, fov)
		end

		local function rendre(dt: number)
			local cfRac = rac.CFrame
			local pos = cfRac.Position
			local t = os.clock()

			-- pioche : couchée sur le pont, puis dans la main (le petit écart du premier instant s'efface en 0,3 s)
			if ts >= T.prise and not enMain then
				enMain = true
				tPrise = ts
				local m = piocheEnMain()
				ecartPrise = if m then m:ToObjectSpace(cfPosee) else CFrame.identity
				etincelles.Rate = 25
			end
			if enMain then
				local m = piocheEnMain()
				if m then
					local raccord = CFrame.identity:Lerp(ecartPrise, 1 - lisse((ts - tPrise) / 0.3))
					pioche:PivotTo(m * raccord)
				end
				ancre.CFrame = CFrame.new((pioche:GetPivot() * V(0, 1.9, 0)))
			end
			local pulse = 0.5 + 0.5 * math.sin(t * 3)
			lumiere.Brightness = (if enMain then 2.2 else 1.3) + 0.6 * pulse
			local disque = 2.6 + 0.8 * pulse
			anneau.Size = V(0.06, disque, disque)
			anneau.Transparency = if enMain then math.min(1, anneau.Transparency + dt * 2) else 0.55 + 0.2 * pulse
			colonne.Transparency = if enMain then math.min(1, colonne.Transparency + dt * 2) else 0.88 + 0.05 * pulse

			-- éclat au sommet
			if ts >= T.leve and not eclatFait then
				eclatFait = true
				eclat:Play()
				eclair.BackgroundTransparency = 0.35
				TweenService:Create(eclair, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {BackgroundTransparency = 1}):Play()
				etincelles:Emit(40)
			end

			-- ===== caméra =====
			if ts < T.plan2 then
				-- 1. plan large qui glisse au-dessus de la rivière (trajet dégagé choisi avant la scène)
				local u = lisse(ts / T.plan2)
				cam(camPlan1(u, plan1), pos + HAUT * 1.5 + AV * 4, 50) -- sans rapprochement brusque
			elseif ts < T.plan3 then
				-- 2. caméra basse dans son dos, qui le suit
				local cp = pos - AV * 6.5 + DR * 1.6 + HAUT * (-0.6)
				cam(cp, pos + AV * 10 + HAUT * 1.2, 55)
			elseif ts < T.plan4 then
				-- 3. gros plan sur la pioche couchée qui luit, léger rapprochement
				local u = lisse((ts - T.plan3) / (T.plan4 - T.plan3))
				local centre = cfPosee * V(0, 0.4, 0)
				local cp = centre + DR * (3.4 - 0.8 * u) + HAUT * (1.7 - 0.3 * u) + AV * (1.8 - 0.4 * u)
				cam(cp, centre, 45)
			elseif ts < T.plan5 then
				-- 4. de face : il regarde la pioche
				local u = lisse((ts - T.plan4) / (T.plan5 - T.plan4))
				local visage = if tete then tete.Position else pos + HAUT * 1.5
				local cp = visage + AV * (5.2 - 0.8 * u) - DR * 1.2 + HAUT * (-0.5)
				cam(cp, visage - HAUT * 0.4, 48)
			else
				-- 5. plan qui tourne autour de lui pendant qu'il arrache et lève la pioche
				local u = (ts - T.plan5) / (T.duree - T.plan5)
				local angle = math.rad(-35 + 95 * lisse(u))
				local rayon = 8.5 - 1.5 * lisse(u)
				local debout = if finPosition then (finPosition :: CFrame).Position else pos -- sans la descente de l'accroupi
				local centre = debout + HAUT * (0.4 + 1.8 * lisse(u))
				-- part de face, légèrement à sa gauche, et tourne vers sa droite (jamais dans son dos)
				local cp = centre + (AV * math.cos(angle) + DR * math.sin(angle)) * rayon + HAUT * (1.2 - 0.8 * lisse(u))
				camDegagee(cp, centre, 52)
			end

			-- fin : fondu au noir
			if ts >= T.fin and not fonduFait then
				fonduFait = true
				TweenService:Create(voile, TweenInfo.new(0.4), {BackgroundTransparency = 0}):Play()
				TweenService:Create(musique, TweenInfo.new(0.8), {Volume = 0}):Play()
			end
			if ts >= T.duree then
				fini = true
			end
		end

		local function etape(f: (number) -> (), dt: number)
			if fini then return end
			local okEtape, errEtape = pcall(f, math.min(dt, 0.1))
			if not okEtape then
				warn("[CinematiqueArrivee] " .. tostring(errEtape))
				fini = true
			end
		end
		camera.CameraType = Enum.CameraType.Scriptable
		local avant = RunService.PreSimulation:Connect(function(dt) etape(poser, dt) end)
		local apres = RunService.PostSimulation:Connect(function(dt) etape(rendre, dt) end)

		-- préparation sous l'écran noir : vêtements chargés, écran de chargement du jeu refermé
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, {acteur, musique})
		end)
		local t0 = os.clock()
		while joueur.PlayerGui:FindFirstChild("ChargementJeu") and os.clock() - t0 < 60 do
			task.wait(0.1)
		end
		task.wait(0.3)
		pret = true
		musique:Play()
		TweenService:Create(musique, TweenInfo.new(1.5), {Volume = 0.45}):Play()
		TweenService:Create(voile, TweenInfo.new(0.6), {BackgroundTransparency = 1}):Play()

		-- Passer : un appui suffit (Espace, clic, A ou doigt sur l'écran) ; rappel en bas à droite
		local aide = creer("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(300, 40),
			BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 12}, ecran)
		creer("UICorner", {CornerRadius = UDim.new(0.5, 0)}, aide)
		creer("UIStroke", {Color = Color3.fromRGB(255, 220, 140), Thickness = 1.5, Transparency = 0.4}, aide)
		creer("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 17,
			TextColor3 = Color3.new(1, 1, 1), ZIndex = 13,
			Text = if tactile then "Touche l'écran pour passer" else "ESPACE ou clic pour passer"}, aide)
		local debutPasser = os.clock() + DELAI_PASSER
		local passer = false
		local debut = UserInputService.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA
				or input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				if os.clock() >= debutPasser then passer = true end
			end
		end)

		local limite = os.clock() + T.duree + 6 -- garde-fou : jamais bloqué
		while not fini and vraiPerso.Parent and os.clock() < limite do
			task.wait()
			if passer then
				-- passée : fondu au noir, la musique s'éteint, puis retour au jeu là où est le double (sur le pont)
				aide.Visible = false
				TweenService:Create(voile, TweenInfo.new(0.3), {BackgroundTransparency = 0}):Play()
				TweenService:Create(musique, TweenInfo.new(0.3), {Volume = 0}):Play()
				task.wait(0.35)
				break
			end
		end
		debut:Disconnect()
		aide:Destroy()
		fini = true
		avant:Disconnect()
		apres:Disconnect()
	end)
	if not ok then
		warn("[CinematiqueArrivee] scène sautée : " .. tostring(err))
	end

	-- ===== retour au jeu =====
	voile.BackgroundTransparency = 0
	for _, i in nettoyer do
		i:Destroy()
	end
	cacheAjout:Disconnect()
	RunService:UnbindFromRenderStep(NOM_CACHE)
	for p in transparences do
		if p.Parent then p.LocalTransparencyModifier = 0 end -- toujours visible (11/12 : jamais l'ancienne valeur, parfois 1)
	end
	-- le vrai personnage reprend là où le double a ramassé la pioche (sur le pont, face au village)
	if finPosition and vraiRac.Parent then
		local cf = finPosition :: CFrame
		pcall(function()
			vraiPerso:PivotTo(cf + HAUT * 0.3)
			vraiRac.AssemblyLinearVelocity = V()
		end)
	end
	camera.CameraType = typeCamera
	camera.FieldOfView = champ
	if finPosition then
		local cf = finPosition :: CFrame
		camera.CFrame = CFrame.lookAt(cf.Position - cf.LookVector * 11 + HAUT * 4.5, cf.Position + HAUT * 1.5)
	end
	for _, g in guis do
		if g.Parent then g.Enabled = true end
	end
	for i, ty in INTERFACES do
		if coeurs[i] ~= nil then pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, coeurs[i]) end
	end
	ProximityPromptService.Enabled = invites
	if controles then pcall(function() controles:Enable() end) end
	-- 12/12 : des nouveaux joueurs ne voyaient pas leur propre perso au début (pas reproduit dans Studio, avatar par
	-- défaut). Filet : la caméra repart à bonne distance derrière lui (même geste que CameraMine en sortant de sa mine :
	-- sinon elle peut rester collée à la tête, vue à la 1re personne qui cache le perso) et, pendant 3 s, chaque pièce
	-- du vrai perso est forcée visible après la caméra de Roblox (pièces de l'avatar chargées en retard comprises).
	local zoomMin = joueur.CameraMinZoomDistance
	local recul = math.max(zoomMin, 10)
	joueur.CameraMinZoomDistance = recul
	task.delay(0.15, function()
		if joueur.CameraMinZoomDistance == recul then joueur.CameraMinZoomDistance = zoomMin end
	end)
	local NOM_VISIBLE = "CinematiqueArriveeVisible"
	local finVisible = os.clock() + 3
	RunService:BindToRenderStep(NOM_VISIBLE, Enum.RenderPriority.Camera.Value + 5, function()
		local perso = joueur.Character
		if os.clock() > finVisible or not perso then
			RunService:UnbindFromRenderStep(NOM_VISIBLE)
			return
		end
		for _, d in perso:GetDescendants() do
			if d:IsA("BasePart") and d.LocalTransparencyModifier > 0 then d.LocalTransparencyModifier = 0 end
		end
	end)
	joueur:SetAttribute("CinematiqueArrivee", nil)
	for _, b in bandes do
		TweenService:Create(b, TweenInfo.new(0.4), {Size = UDim2.fromScale(1, 0)}):Play()
	end
	local fondu = TweenService:Create(voile, TweenInfo.new(0.5), {BackgroundTransparency = 1})
	fondu:Play()
	fondu.Completed:Wait()
	ecran:Destroy()
end

return Cinematique
