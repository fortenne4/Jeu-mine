--!strict
-- Cinématique de découverte des minerais les plus rares (Diamant, Orichalque, Néantite) · MODULE CLIENT (01/12)
-- Appelé par DecouverteMinerai.client. Le mineur est « transporté » dans un monde à thème (ThemesMinerais) :
--   1. fondu blanc, on arrive dans le monde (grotte de cristal, sanctuaire d'or ou Néant) ;
--   2. le mineur marche normalement (vraie animation de marche), caméra qui l'accompagne ;
--   3. il s'arrête, regarde à gauche, à droite (tête et buste), le minerai s'illumine devant lui ;
--   4. il va jusqu'au minerai, se baisse, le prend à deux mains, se relève et le soulève bras tendus, plus haut
--      que sa tête ; le minerai brille de plus en plus, la caméra est secouée par des ondes de choc ;
--   5. flash blanc, retour à la mine.
-- Tout est local et rien ne bouge vraiment : c'est une copie du personnage (clone, sans scripts ni outils) qui joue la
-- scène, loin de la carte. Le vrai personnage reste sur place, figé (attribut « Fige ») et protégé (Minerais.server).
-- Pose : RigIK (bras, taille) + articulations du cou et des jambes ; marche : animations du script Animate du joueur.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IK = require(script.Parent:WaitForChild("RigIK"))
local Themes = require(script.Parent:WaitForChild("ThemesMinerais"))
local MineraisModeles = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("MineraisModeles"))

local joueur = Players.LocalPlayer
local V = Vector3.new
local lisse = IK.lisse

local Cinematique = {}

-- Chronologie (secondes)
local T = {
	arrivee = 0.5, -- fin du fondu d'entrée : la marche commence
	arret = 3.7, -- il s'arrête au milieu de l'allée
	gauche = 3.9, droite = 4.75, centre = 5.5, -- regards
	revele = 5.2, -- le minerai s'illumine
	repart = 5.9, -- il marche jusqu'au minerai
	baisse = 7.4, -- il se baisse
	prise = 8.1, -- il saisit le minerai
	haut = 9.1, -- bras levés, minerai au-dessus de la tête
	fin = 11.4, -- flash blanc
}
Cinematique.DUREE = 12
Cinematique.T_CLIMAX = T.haut -- le popup (nom, rareté) s'affiche à ce moment

local ORIGINE = CFrame.new(-6000, 800, -6000) -- loin de la carte, des mines, des grottes et des arènes
local INTERFACES = {Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Chat, Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.Health}
local ANIM_MARCHE = "rbxassetid://507777826" -- marche R15 par défaut (si le script Animate n'en donne pas)
local ANIM_REPOS = "rbxassetid://507766666"
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"

-- ================= Outils =================
local function poserJoint(j: IK.Joint?, rot: CFrame, w: number)
	if not j or not IK.jointValide(j) then return end
	local m = j.moteur :: any
	local cf = j.c0Origine * m.Transform:Lerp(rot, w) * m.Transform:Inverse()
	local cadre = j.cadre
	if cadre:IsA("Motor6D") then cadre.C0 = cf else (cadre :: Attachment).CFrame = cf end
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

local function piste(animator: Animator, id: string): AnimationTrack?
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, p = pcall(function()
		return animator:LoadAnimation(a)
	end)
	return if ok then p else nil
end

-- Copie jouable du personnage : sans scripts, sans outils, sans étiquettes
local function cloner(perso: Model): Model?
	local avant = perso.Archivable
	perso.Archivable = true
	local ok, copie = pcall(function()
		return perso:Clone()
	end)
	perso.Archivable = avant
	if not ok or not copie then return nil end
	local c = copie :: Model
	for _, d in c:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Tool") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	c.Name = "MineurDecouverte"
	return c
end

local function appliquer(e: Themes.Eclairage)
	Lighting.ClockTime = e.ClockTime
	Lighting.Brightness = e.Brightness
	Lighting.Ambient = e.Ambient
	Lighting.OutdoorAmbient = e.OutdoorAmbient
	Lighting.FogColor = e.FogColor
	Lighting.FogStart = e.FogStart
	Lighting.FogEnd = e.FogEnd
	Lighting.ExposureCompensation = e.ExposureCompensation
end

-- ================= Scène =================
function Cinematique.jouer(id: string, couleur: Color3, auClimax: (() -> ())?)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local camera = workspace.CurrentCamera
	if not (perso and h and camera and Themes.existe(id)) or h.Health <= 0 then
		if auClimax then auClimax() end
		return
	end
	local vraiPerso = perso :: Model

	-- écran : voile de fondu
	local ecran = Instance.new("ScreenGui")
	ecran.Name = "CinematiqueMineraiEcran"
	ecran.IgnoreGuiInset = true
	ecran.ResetOnSpawn = false
	ecran.DisplayOrder = 60
	ecran.Parent = joueur:WaitForChild("PlayerGui")
	local voile = Instance.new("Frame")
	voile.Size = UDim2.fromScale(1, 1)
	voile.BackgroundColor3 = Color3.new(1, 1, 1)
	voile.BackgroundTransparency = 1
	voile.BorderSizePixel = 0
	voile.Parent = ecran
	-- bandes noires de cinéma
	local bandes = {}
	for _, s in {0, 1} do
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0, s)
		b.Position = UDim2.fromScale(0, s)
		b.Size = UDim2.fromScale(1, 0)
		b.BackgroundColor3 = Color3.new(0, 0, 0)
		b.BorderSizePixel = 0
		b.Parent = ecran
		table.insert(bandes, b)
	end
	TweenService:Create(voile, TweenInfo.new(0.35), {BackgroundTransparency = 0}):Play()
	task.wait(0.38)

	-- interface du jeu masquée (sauf le popup de découverte)
	local guis: {ScreenGui} = {}
	for _, g in joueur.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g ~= ecran and g.Name ~= "DecouverteMinerai" then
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

	-- éclairage du monde (sauvegardé puis rendu)
	local sauve = {
		ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
		FogColor = Lighting.FogColor, FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, ExposureCompensation = Lighting.ExposureCompensation,
	}
	local retires: {Instance} = {}
	for _, d in Lighting:GetChildren() do
		if d:IsA("Atmosphere") or (d:IsA("PostEffect") and d.Enabled) then
			if d:IsA("Atmosphere") then
				d.Parent = nil
			else
				(d :: PostEffect).Enabled = false
			end
			table.insert(retires, d)
		end
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.4
	bloom.Parent = Lighting

	-- monde, copie du mineur, minerai
	local monde = Themes.construire(id, ORIGINE) :: Themes.Monde
	appliquer(monde.eclairage)
	local AV = ORIGINE:VectorToWorldSpace(V(0, 0, -1))
	local DR = ORIGINE:VectorToWorldSpace(V(1, 0, 0))
	local HAUT = V(0, 1, 0)

	local acteur = cloner(vraiPerso)
	local humain = acteur and acteur:FindFirstChildOfClass("Humanoid")
	local racine = acteur and acteur:FindFirstChild("HumanoidRootPart")
	local nettoyer: {Instance} = {ecran, monde.modele, bloom}
	local fini = false
	local climaxFait = false

	if acteur and humain and racine and racine:IsA("BasePart") then
		local hum = humain :: Humanoid
		local rac = racine :: BasePart
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.WalkSpeed = 6.5
		hum.AutoRotate = true
		acteur:PivotTo(monde.depart)
		acteur.Parent = workspace
		table.insert(nettoyer, acteur)
		local hipBase = hum.HipHeight
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = hum
		local marche = piste(animator, idAnimation(vraiPerso, "walk", "WalkAnim", ANIM_MARCHE))
		local repos = piste(animator, idAnimation(vraiPerso, "idle", "Animation1", ANIM_REPOS))
		if repos then
			repos.Looped = true
			repos:Play(0)
		end

		local droit = IK.preparerBras(acteur, "Right")
		local gauche = IK.preparerBras(acteur, "Left")
		IK.relacherBras(droit)
		IK.relacherBras(gauche)
		local cou = IK.trouverJoint(acteur, "Neck")
		local hanches = {IK.trouverJoint(acteur, "LeftHip"), IK.trouverJoint(acteur, "RightHip")}
		local genoux = {IK.trouverJoint(acteur, "LeftKnee"), IK.trouverJoint(acteur, "RightKnee")}
		local function hauteur(nom: string): number
			local p = acteur:FindFirstChild(nom)
			return if p and p:IsA("BasePart") then p.Size.Y else 1.2
		end
		local cuisse, tibia = hauteur("RightUpperLeg"), hauteur("RightLowerLeg")
		local tete = acteur:FindFirstChild("Head") :: BasePart?

		-- le minerai, posé sur le socle
		local ECHELLE = 0.42
		local modele, coeur = MineraisModeles.construire(id, CFrame.new(monde.minerai), Random.new(7), true)
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			end
		end
		modele:ScaleTo(ECHELLE)
		do
			local cf, taille = modele:GetBoundingBox()
			local bas = cf.Position.Y - taille.Y / 2
			modele:PivotTo(modele:GetPivot() - V(0, bas - monde.minerai.Y, 0))
		end
		modele.Parent = monde.modele
		local repere = modele:GetPivot()
		local lumiere = Instance.new("PointLight")
		lumiere.Color = couleur
		lumiere.Shadows = false
		lumiere.Brightness = 0.6
		lumiere.Range = 8
		lumiere.Parent = coeur
		local function neon(nom: string, forme: Enum.PartType, transparence: number): Part
			local p = Instance.new("Part")
			p.Name = nom
			p.Shape = forme
			p.Material = Enum.Material.Neon
			p.Color = couleur
			p.Transparency = transparence
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Parent = monde.modele
			return p
		end
		local halo = neon("Halo", Enum.PartType.Ball, 1)
		local pilier = neon("Pilier", Enum.PartType.Cylinder, 1)
		pilier.Color = couleur:Lerp(Color3.new(1, 1, 1), 0.5)
		pilier.Size = V(60, 2.2, 2.2)
		pilier.CFrame = CFrame.new(monde.minerai + V(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local rayons: {Part} = {}
		for k = 1, 8 do
			local r = neon("Rayon", Enum.PartType.Block, 1)
			r.Color = couleur:Lerp(Color3.new(1, 1, 1), 0.55)
			r:SetAttribute("Angle", k * math.pi / 4)
			table.insert(rayons, r)
		end
		local etincelles = Instance.new("ParticleEmitter")
		etincelles.Texture = TEX_ETINCELLE
		etincelles.LightEmission = 1
		etincelles.LightInfluence = 0
		etincelles.Color = ColorSequence.new(Color3.new(1, 1, 1), couleur)
		etincelles.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0)})
		etincelles.Lifetime = NumberRange.new(0.6, 1.3)
		etincelles.Speed = NumberRange.new(3, 9)
		etincelles.SpreadAngle = Vector2.new(180, 180)
		etincelles.Drag = 2
		etincelles.Rate = 0
		etincelles.Parent = coeur

		-- points de passage
		local arret = (ORIGINE * CFrame.new(0, 0, 9.5)).Position
		local devantMinerai = (ORIGINE * CFrame.new(0, 0, 2.1)).Position
		local enMarche = false
		local function marcherVers(p: Vector3)
			hum:MoveTo(p)
			if marche and not enMarche then
				marche:Play(0.25)
				marche:AdjustSpeed(0.85)
				enMarche = true
			end
		end
		local function sArreter()
			hum:Move(Vector3.zero)
			if marche and enMarche then
				marche:Stop(0.3)
				enMarche = false
			end
		end
		-- arrivé au point : il ne « marche » plus sur place
		local finMarche = hum.MoveToFinished:Connect(sArreter)

		-- caméra
		local typeCamera = camera.CameraType
		local champ = camera.FieldOfView
		camera.CameraType = Enum.CameraType.Scriptable
		local cfCam = CFrame.lookAt(monde.depart.Position + AV * 8 + DR * 3 + HAUT * 1.5, monde.depart.Position)
		camera.CFrame = cfCam
		TweenService:Create(voile, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
		for _, b in bandes do
			TweenService:Create(b, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {Size = UDim2.fromScale(1, 0.1)}):Play()
		end

		local t = 0
		local etape = 0
		local graine = math.random() * 100
		local secousse = 0 -- amplitude courante des secousses (monte à chaque onde de choc)
		local prochaineOnde = T.haut

		local function mains(): Vector3?
			if droit and gauche and IK.brasValide(droit) and IK.brasValide(gauche) then
				local a = (droit.main.CFrame * IK.priseMain(droit.main, droit.att)).Position
				local b = (gauche.main.CFrame * IK.priseMain(gauche.main, gauche.att)).Position
				return (a + b) / 2
			end
			return nil
		end

		local function avancer(dt: number)
			t += dt
			appliquer(monde.eclairage) -- les scripts d'ambiance ne reprennent pas la main pendant la scène

			-- ===== déroulé =====
			if etape == 0 and t >= T.arrivee then
				etape = 1
				marcherVers(arret)
			elseif etape == 1 and t >= T.arret then
				etape = 2
				sArreter()
			elseif etape == 2 and t >= T.repart then
				etape = 3
				marcherVers(devantMinerai)
			elseif etape == 3 and t >= T.baisse then
				etape = 4
				sArreter()
				hum.AutoRotate = false
				local p = rac.Position
				rac.CFrame = CFrame.lookAt(p, V(monde.minerai.X, p.Y, monde.minerai.Z))
			end

			-- ===== tête et buste : regards =====
			local w = 1
			local yawTete, pitchTete, yawBuste = 0, 0, 0
			if t >= T.gauche and t < T.repart then
				local u1 = lisse((t - T.gauche) / 0.5)
				local u2 = lisse((t - T.droite) / 0.6)
				local u3 = lisse((t - T.centre) / 0.4)
				yawTete = 0.95 * u1 - 1.9 * u2 + 0.95 * u3
				yawBuste = yawTete * 0.35
				pitchTete = -0.25 * u3 -- baisse les yeux vers le minerai
			elseif t >= T.repart and t < T.baisse then
				pitchTete = -0.2
			end

			-- ===== accroupi =====
			local accroupi = 0
			if t >= T.baisse and t < T.prise then
				accroupi = lisse((t - T.baisse) / (T.prise - T.baisse))
			elseif t >= T.prise and t < T.haut then
				accroupi = 1 - lisse((t - T.prise) / (T.haut - T.prise))
			end
			local aHanche, aGenou = 1.05 * accroupi, -1.75 * accroupi
			for _, j in hanches do poserJoint(j, CFrame.Angles(aHanche, 0, 0), accroupi) end
			for _, j in genoux do poserJoint(j, CFrame.Angles(aGenou, 0, 0), accroupi) end
			hum.HipHeight = hipBase - (cuisse * (1 - math.cos(aHanche)) + tibia * (1 - math.cos(aHanche + aGenou)))

			-- ===== bras : vers le minerai, puis levés bras tendus =====
			local pitch = 0
			local bras = 0 -- poids des bras
			local cible: Vector3? = nil
			if t >= T.baisse - 0.2 and droit and IK.brasValide(droit) then
				local torse = droit.torse.CFrame
				local auDessus = (torse * CFrame.new(0, 3.4, -0.15)).Position -- hors d'atteinte : bras complètement tendus
				local surMinerai = monde.minerai + V(0, 0.45, 0)
				if t < T.prise then
					local u = lisse((t - (T.baisse - 0.2)) / (T.prise - T.baisse + 0.2))
					cible = (torse * CFrame.new(0, -0.5, -1)).Position:Lerp(surMinerai, u)
					bras = u
					pitch = -0.8 * accroupi
				elseif t < T.haut then
					local u = lisse((t - T.prise) / (T.haut - T.prise))
					cible = surMinerai:Lerp(auDessus, u) + AV * math.sin(u * math.pi) * 0.7
					bras = 1
					pitch = -0.8 * accroupi + 0.2 * u
				else
					cible = auDessus + V(0, 0.1 * math.sin(t * 5), 0)
					bras = 1
					pitch = 0.2 + 0.03 * math.sin(t * 3)
				end
			end
			if t >= T.fin then bras *= 1 - lisse((t - T.fin) / 0.4) end
			if droit and IK.brasValide(droit) then
				IK.poserTaille(droit, pitch, yawBuste)
			end
			if cible and bras > 0 then
				local ecart = DR * 0.45
				local function unBras(b: IK.Bras?, point: Vector3, pole: Vector3)
					if b and IK.brasValide(b) then
						local tc = b.torse.CFrame
						IK.poserBras(b, tc:PointToObjectSpace(point), pole, tc:VectorToObjectSpace(HAUT), tc:VectorToObjectSpace(-AV), CFrame.identity, bras)
					end
				end
				unBras(droit, cible + ecart, V(1, -0.2, 0.5))
				unBras(gauche, cible - ecart, V(-1, -0.2, 0.5))
			end
			poserJoint(cou, CFrame.Angles(pitchTete + (if t >= T.haut then 0.35 else 0), yawTete, 0), w) -- tête levée vers le minerai

			-- ===== minerai =====
			if t >= T.prise then
				local m = mains()
				if m then
					local tour = CFrame.Angles(0, (t - T.prise) * (if t > T.haut then 1.5 else 0.3), 0)
					modele:PivotTo(CFrame.new(m + V(0, 0.55, 0)) * tour * repere.Rotation)
				end
			end
			local eclat
			if t < T.revele then
				eclat = 0.05
			elseif t < T.prise then
				eclat = 0.05 + 0.3 * lisse((t - T.revele) / 0.8)
			elseif t < T.haut then
				eclat = 0.35 + 0.4 * lisse((t - T.prise) / (T.haut - T.prise))
			else
				eclat = 1
			end
			local pulse = 0.85 + 0.15 * math.sin(t * 9)
			local cc = coeur.Position
			lumiere.Brightness = (0.6 + 9 * eclat) * pulse
			lumiere.Range = 8 + 22 * eclat
			halo.CFrame = CFrame.new(cc)
			halo.Size = Vector3.one * (1 + 2.6 * eclat * pulse)
			halo.Transparency = 1 - 0.55 * eclat
			-- pilier de lumière : apparaît quand le minerai se révèle, s'efface quand il le prend
			local pil = if t >= T.revele and t < T.prise then lisse((t - T.revele) / 0.5) * (1 - lisse((t - (T.prise - 0.3)) / 0.3)) else 0
			pilier.Transparency = 1 - 0.6 * pil
			etincelles.Rate = if t >= T.haut and t < T.fin then 80 elseif t >= T.revele and t < T.fin then 10 else 0
			for _, r in rayons do
				local a = (r:GetAttribute("Angle") :: number) + t * 1.2
				r.CFrame = CFrame.lookAt(cc, cc + camera.CFrame.LookVector) * CFrame.Angles(0, 0, a) * CFrame.Angles(math.pi / 2, 0, 0)
				r.Size = V(0.1 + 0.1 * eclat, 0.06, 3 + 14 * eclat * pulse)
				r.Transparency = if t >= T.haut - 0.15 and t < T.fin then 1 - 0.6 * eclat else 1
			end

			-- ===== caméra =====
			local pos = rac.Position
			local tp = if tete then tete.Position else pos + V(0, 1.5, 0)
			local voulu: CFrame
			if t < 2.4 then
				-- de face, il avance vers nous
				voulu = CFrame.lookAt(tp + AV * 7 + DR * 3 - HAUT * 0.2, tp - HAUT * 0.4)
			elseif t < T.arret then
				-- par-dessus l'épaule : on découvre le monde avec lui
				voulu = CFrame.lookAt(tp - AV * 6 + DR * 2.4 + HAUT * 1.2, tp + AV * 12)
			elseif t < T.repart then
				-- gros plan, il regarde autour de lui
				local o = (t - T.arret) * 0.18
				voulu = CFrame.lookAt(tp + (AV * math.cos(o) + DR * math.sin(o)) * 4.6 + HAUT * 0.2, tp)
				if t >= T.revele + 0.2 then
					-- puis on voit ce qu'il voit : le minerai qui brille
					voulu = CFrame.lookAt(tp - AV * 3.5 + DR * 1.6 + HAUT * 0.6, monde.minerai + HAUT * 1.2)
				end
			elseif t < T.baisse then
				-- de côté, il marche jusqu'au minerai
				local milieu = (pos + monde.minerai) / 2
				voulu = CFrame.lookAt(milieu + DR * 9 + HAUT * 2.5, milieu + HAUT * 1)
			elseif t < T.haut then
				-- plan bas, de trois quarts : il se baisse et le prend
				voulu = CFrame.lookAt(monde.minerai + DR * 5.5 + AV * 2 + HAUT * 1.2, (pos + monde.minerai) / 2 + HAUT * 0.8)
			else
				-- contre-plongée de face, qui se rapproche : le minerai brandi au-dessus de lui
				local u = lisse((t - T.haut) / (T.fin - T.haut))
				local cc2 = coeur.Position
				voulu = CFrame.lookAt(pos + AV * (7 - 2 * u) + DR * (2.5 - 1 * u) - HAUT * 1.2, (tp + cc2) / 2 + HAUT * 0.3)
			end
			cfCam = cfCam:Lerp(voulu, 1 - math.exp(-dt * 3.5))
			-- secousses : une onde de choc toutes les 0,55 s une fois le minerai levé, plus fortes au fil du temps
			if t >= prochaineOnde and t < T.fin then
				prochaineOnde = t + 0.55
				secousse = math.max(secousse, 0.5 + 0.5 * lisse((t - T.haut) / 1.5))
				etincelles:Emit(15)
			end
			if t >= T.prise and t < T.haut then
				secousse = math.max(secousse, 0.12) -- léger tremblement quand il le soulève
			end
			secousse = math.max(0, secousse - dt * 1.6)
			local s = secousse * 0.6
			local n1 = math.noise(t * 14, graine, 0)
			local n2 = math.noise(t * 14, graine + 10, 0)
			local n3 = math.noise(t * 11, graine + 20, 0)
			camera.CFrame = cfCam * CFrame.new(n1 * s * 0.35, n2 * s * 0.35, 0) * CFrame.Angles(n2 * s * 0.05, n1 * s * 0.05, n3 * s * 0.06)
			camera.FieldOfView = champ - 8 * eclat * (if t >= T.haut then 1 else 0)

			-- ===== climax, fin =====
			if not climaxFait and t >= T.haut then
				climaxFait = true
				etincelles:Emit(60)
				if auClimax then task.spawn(auClimax) end
			end
			if t >= T.fin and voile.BackgroundTransparency >= 0.99 then
				TweenService:Create(voile, TweenInfo.new(0.35), {BackgroundTransparency = 0}):Play()
			end
			if t >= Cinematique.DUREE then
				fini = true
			end
		end

		local connexion = RunService.RenderStepped:Connect(function(dt)
			local ok, err = pcall(avancer, math.min(dt, 0.1))
			if not ok then
				warn("[CinematiqueMinerai] " .. tostring(err))
				fini = true
			end
		end)
		while not fini and vraiPerso.Parent do
			task.wait()
		end
		connexion:Disconnect()
		finMarche:Disconnect()
		camera.CameraType = typeCamera
		camera.FieldOfView = champ
	else
		warn("[CinematiqueMinerai] personnage impossible à copier : cinématique sautée")
	end

	-- ===== retour à la mine =====
	if not climaxFait and auClimax then task.spawn(auClimax) end
	voile.BackgroundTransparency = 0
	for _, i in nettoyer do
		if i ~= ecran then i:Destroy() end
	end
	for cle, v in sauve do
		(Lighting :: any)[cle] = v
	end
	for _, d in retires do
		if d:IsA("Atmosphere") then
			d.Parent = Lighting
		elseif d:IsA("PostEffect") then
			d.Enabled = true
		end
	end
	for _, g in guis do
		if g.Parent then g.Enabled = true end
	end
	for i, ty in INTERFACES do
		if coeurs[i] ~= nil then pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, coeurs[i]) end
	end
	ProximityPromptService.Enabled = invites
	for _, b in bandes do
		TweenService:Create(b, TweenInfo.new(0.4), {Size = UDim2.fromScale(1, 0)}):Play()
	end
	local fondu = TweenService:Create(voile, TweenInfo.new(0.5), {BackgroundTransparency = 1})
	fondu:Play()
	fondu.Completed:Wait()
	ecran:Destroy()
end

return Cinematique
