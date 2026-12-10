--!strict
-- Cinématique de découverte des minerais les plus rares (Diamant, Orichalque, Néantite) · MODULE CLIENT (02/12)
-- Appelé par DecouverteMinerai.client. Le vrai personnage reste figé sur place (attribut « Fige », Minerais.server) ;
-- une copie locale joue la scène dans un monde à thème vivant (ThemesMinerais), loin de la carte :
--   1. grue : il entre au fond de l'allée ;            2. travelling arrière : il marche, regarde à gauche, à droite ;
--   3. dolly zoom sur le minerai qui s'éveille et lévite ; 4. par-dessus l'épaule : il s'approche ;
--   5. gros plan : émerveillement, main hésitante ;     6-7. profil puis gros plan des mains : il le prend ;
--   8. contre-plongée au ralenti : il le soulève ;       9-10. climax (gerbe d'éclats, onde, monde qui réagit), plan
--      tournant, grand titre du minerai et plaque de rareté ; flash blanc et retour. Espace / « Passer » : saute à la fin.
-- Son : pas synchronisés sur la marche (sourds, filtrés, réverbérés), musique et nappe propres à chaque monde, effets
-- superposés et traités (groupes avec égaliseur, réverb, chorus, distorsion, trémolo) ; sons intégrés Roblox seulement.
-- Éclairage de scène constant (aucun pic à la prise) ; décor construit et préchargé sous le fondu avant l'ouverture.
-- La copie est ancrée et avancée par CFrame. Poses en PreSimulation (AnimationConstraint) ; le reste en PostSimulation.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local ContentProvider = game:GetService("ContentProvider")

local IK = require(script.Parent:WaitForChild("RigIK"))
local Themes = require(script.Parent:WaitForChild("ThemesMinerais"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local MineraisModeles = require(Partage:WaitForChild("MineraisModeles"))
local Forge = require(Partage:WaitForChild("Forge"))
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))

local joueur = Players.LocalPlayer
local V = Vector3.new
local lisse = IK.lisse
local SON = Themes.SON
local SON_PAS = "rbxasset://sounds/action_jump_land.mp3"

local Cinematique = {}

-- Chronologie en temps de scène (le ralenti l'étire en temps réel)
local T = {
	marche = 0.3, arrive = 5.8, -- marche le long de l'allée
	gauche = 1.7, droite = 2.5, centre = 3.3, -- regards, sans s'arrêter
	revele = 3.2, -- le minerai s'éveille et lévite
	doute = 5.8, tend = 6.8, prise = 7.6, -- émerveillement, main hésitante, puis il le prend
	souleve = 7.85, haut = 9.9, -- soulevé jusqu'au-dessus de la tête
	titre = 10.25, fin = 11.6, duree = 11.95,
}
local RALENTI_A, RALENTI_B, RALENTI = 8.9, 9.8, 0.4
local PREPARATION_MIN, PREPARATION_MAX = 1.4, 1.9 -- écran couvert le temps que l'éclairage prenne en compte le décor
-- Temps réel ≈ 0,4 (fondu) + 1,4 à 1,9 (préparation) + 12 (scène) + 0,9 (ralenti) + 0,5 (retour) ≤ 15,7 s ;
-- Minerais.server fige le vrai joueur 16 s
Cinematique.DUREE = 14.65
Cinematique.T_CLIMAX = 12.6

local ORIGINE = CFrame.new(-6000, 800, -6000) -- loin de la carte, des mines, des grottes et des arènes
local SOL = ORIGINE.Y + 0.05 -- dessus du sol des mondes
local INTERFACES = {Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Chat, Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.Health}
local ANIM_MARCHE = "rbxassetid://507777826"
local ANIM_REPOS = "rbxassetid://507766666"
local VITESSE_ANIM = 6.4 -- vitesse (studs/s) pour laquelle la marche R15 joue à vitesse 1
local ARRET = 1.55 -- il s'arrête à cette distance du piédestal
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local ENCRE = Color3.fromRGB(22, 16, 32)
local ARC_EN_CIEL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 70)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(120, 255, 120)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 210, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 110, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 90, 200))})

-- ================= Outils =================
local function tourner(j: IK.Joint?, rot: CFrame)
	if not j or not IK.jointValide(j) then return end
	if j.moteur:IsA("AnimationConstraint") then
		(j.moteur :: AnimationConstraint).Transform *= rot
		return
	end
	local cadre = j.cadre
	if cadre:IsA("Motor6D") then cadre.C0 = j.c0Origine * rot else (cadre :: Attachment).CFrame = j.c0Origine * rot end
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

-- Charger le contenu lui-même une fois, avant que la première découverte ait besoin des voix ou des pistes.
local ressourcesDemandees: {[string]: boolean} = {}
local function precharger(classe: string, ressources: {string})
	local nouvelles: {Instance} = {}
	local ids: {string} = {}
	for _, id in ressources do
		if not ressourcesDemandees[id] then
			ressourcesDemandees[id] = true
			local objet = Instance.new(classe)
			if objet:IsA("Sound") then objet.SoundId = id
			elseif objet:IsA("Animation") then objet.AnimationId = id
			elseif objet:IsA("ParticleEmitter") then objet.Texture = id end
			table.insert(nouvelles, objet)
			table.insert(ids, id)
		end
	end
	if #nouvelles == 0 then return end
	task.defer(function()
		local ok = pcall(function()
			ContentProvider:PreloadAsync(nouvelles, function(id, resultat)
				if resultat ~= Enum.AssetFetchStatus.Success then ressourcesDemandees[id] = nil end
			end)
		end)
		if not ok then
			for _, id in ids do ressourcesDemandees[id] = nil end
		end
		for _, objet in nouvelles do objet:Destroy() end
	end)
end

local sons = {SON_PAS}
for _, son in SON do table.insert(sons, son) end
precharger("Sound", sons)
precharger("ParticleEmitter", {TEX_ETINCELLE, "rbxasset://textures/particles/smoke_main.dds"})
precharger("Animation", {ANIM_MARCHE, ANIM_REPOS})

local function prechargerPersonnage(perso: Model)
	task.defer(function()
		perso:WaitForChild("Animate", 10)
		if perso ~= joueur.Character then return end
		precharger("Animation", {idAnimation(perso, "walk", "WalkAnim", ANIM_MARCHE), idAnimation(perso, "idle", "Animation1", ANIM_REPOS)})
	end)
end
joueur.CharacterAdded:Connect(prechargerPersonnage)
if joueur.Character then prechargerPersonnage(joueur.Character) end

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

-- Copie du personnage : sans scripts, outils ni étiquettes ; racine ancrée, le reste suit par les articulations
local function cloner(perso: Model): Model?
	-- L'outil équipé peut contenir des milliers de pièces. Il est absent du film.
	-- Clone respecte Archivable ; restaurer les valeurs avant toute suspension.
	local exclus: {Instance} = {}
	for _, enfant in perso:GetChildren() do
		if enfant.Archivable and (enfant:IsA("Tool") or enfant:IsA("LuaSourceContainer")
			or enfant:IsA("ForceField") or enfant:IsA("BillboardGui") or enfant:IsA("Highlight")) then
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
		if d:IsA("LuaSourceContainer") or d:IsA("Tool") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("Highlight") then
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
	c.Name = "MineurDecouverte"
	return c
end

local function appliquer(e: Themes.Eclairage)
	if math.abs(Lighting.ClockTime - e.ClockTime) > 0.0001 then Lighting.ClockTime = e.ClockTime end
	if math.abs(Lighting.Brightness - e.Brightness) > 0.0001 then Lighting.Brightness = e.Brightness end
	if Lighting.Ambient ~= e.Ambient then Lighting.Ambient = e.Ambient end
	if Lighting.OutdoorAmbient ~= e.OutdoorAmbient then Lighting.OutdoorAmbient = e.OutdoorAmbient end
	if Lighting.FogColor ~= e.FogColor then Lighting.FogColor = e.FogColor end
	if Lighting.FogStart ~= e.FogStart then Lighting.FogStart = e.FogStart end
	if Lighting.FogEnd ~= e.FogEnd then Lighting.FogEnd = e.FogEnd end
	if math.abs(Lighting.ExposureCompensation - e.ExposureCompensation) > 0.0001 then
		Lighting.ExposureCompensation = e.ExposureCompensation
	end
end

local function vitesseScene(ts: number): number
	return 1 - (1 - RALENTI) * lisse((ts - RALENTI_A) / 0.25) * (1 - lisse((ts - (RALENTI_B - 0.25)) / 0.25))
end

local function creer(classe: string, props: {[string]: any}, parent: Instance?): any
	local i = Instance.new(classe)
	for k, v in props do
		(i :: any)[k] = v
	end
	if parent then i.Parent = parent end
	return i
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
	local BLANC = Color3.new(1, 1, 1)
	local def = Forge.MINERAIS[id]
	local nomMinerai = if def and def.nom then tostring(def.nom) else id
	local nomRarete, rang = PrixMinerais.rarete(id)

	-- ===== écran : voile, bandes de cinéma, titre du lieu, bouton « Passer », grand titre final =====
	local ecran = creer("ScreenGui", {Name = "CinematiqueMineraiEcran", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60},
		joueur:WaitForChild("PlayerGui"))
	local voile = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 20, 28), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10}, ecran)
	local bandes = {}
	for _, s in {0, 1} do
		table.insert(bandes, creer("Frame", {AnchorPoint = Vector2.new(0, s), Position = UDim2.fromScale(0, s), Size = UDim2.fromScale(1, 0),
			BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 3}, ecran))
	end
	local lieu = creer("TextLabel", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.6, 0.07),
		BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, TextScaled = true, TextColor3 = couleur:Lerp(BLANC, 0.55), TextTransparency = 1, ZIndex = 11}, ecran)
	local traitLieu = creer("UIStroke", {Thickness = 2.5, Transparency = 1, Color = ENCRE}, lieu)
	local passerBtn = creer("TextButton", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -18), Size = UDim2.fromOffset(130, 34),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "Passer  »", TextSize = 20,
		TextColor3 = BLANC, TextTransparency = 1, AutoButtonColor = false, ZIndex = 13}, ecran)
	creer("UICorner", {CornerRadius = UDim.new(0.5, 0)}, passerBtn)

	-- grand titre final (groupe : un seul fondu à la sortie)
	local finale = creer("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 12}, ecran)
	local entete = creer("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.5, 0.045),
		BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "✦  NOUVEAU MINERAI  ✦", TextScaled = true, TextColor3 = couleur:Lerp(BLANC, 0.65),
		TextTransparency = 1}, finale)
	creer("UIStroke", {Thickness = 2, Color = ENCRE}, entete)
	local titre = creer("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.69), Size = UDim2.fromScale(0.8, 0.12),
		BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, Text = string.upper(nomMinerai), TextScaled = true, TextColor3 = BLANC, MaxVisibleGraphemes = 0}, finale)
	creer("UIStroke", {Thickness = 4, Color = ENCRE}, titre)
	local degrade = creer("UIGradient", {Color = if rang >= 7 then ARC_EN_CIEL else ColorSequence.new({ColorSequenceKeypoint.new(0, couleur),
		ColorSequenceKeypoint.new(0.5, BLANC), ColorSequenceKeypoint.new(1, couleur)}), Offset = Vector2.new(-1, 0)}, titre)
	local echelleTitre = creer("UIScale", {Scale = 1.5}, titre)
	local souligne = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.765), Size = UDim2.new(0, 0, 0, 4),
		BackgroundColor3 = couleur:Lerp(BLANC, 0.4), BorderSizePixel = 0}, finale)
	creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, souligne)
	local plaque = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(230, 40),
		BackgroundColor3 = couleur, ClipsDescendants = true}, finale)
	creer("UICorner", {CornerRadius = UDim.new(0.45, 0)}, plaque)
	creer("UIStroke", {Thickness = 2.5, Color = ENCRE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, plaque)
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(150, 150, 150))}, plaque)
	local echellePlaque = creer("UIScale", {Scale = 0}, plaque)
	local textePlaque = creer("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.9, 0.72),
		BackgroundTransparency = 1, Font = Enum.Font.LuckiestGuy, Text = string.upper(tostring(nomRarete)), TextScaled = true, TextColor3 = BLANC, ZIndex = 3}, plaque)
	creer("UIStroke", {Thickness = 2, Color = ENCRE}, textePlaque)
	local reflet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.3, 0.5), Size = UDim2.fromScale(0.18, 1.8), Rotation = 20,
		BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 2}, plaque)
	creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1)})}, reflet)
	local gemmes = {}
	for _, s in {-1, 1} do
		local g = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, s * 150, 0.82, 0), Size = UDim2.fromOffset(16, 16), Rotation = 45,
			BackgroundColor3 = couleur:Lerp(BLANC, 0.5), BorderSizePixel = 0, BackgroundTransparency = 1}, finale)
		creer("UIStroke", {Thickness = 2, Color = ENCRE, Transparency = 1}, g)
		table.insert(gemmes, g)
	end
	local devise = creer("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.872), Size = UDim2.fromScale(0.6, 0.032),
		BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "", TextScaled = true, TextColor3 = Color3.fromRGB(225, 220, 235), TextTransparency = 1}, finale)
	creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Transparency = 0.3}, devise)

	TweenService:Create(voile, TweenInfo.new(0.35), {BackgroundTransparency = 0}):Play()
	local debutFondu = os.clock()
	local monde = Themes.preparer(id, ORIGINE) :: Themes.Monde
	local resteFondu = 0.38 - (os.clock() - debutFondu)
	if resteFondu > 0 then task.wait(resteFondu) end
	local debutPrep = os.clock()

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

	-- éclairage du monde (sauvegardé puis rendu), nuages coupés, effets de caméra constants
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
	local nuages = workspace.Terrain:FindFirstChildOfClass("Clouds")
	local nuagesActifs = nuages and nuages.Enabled
	if nuages then nuages.Enabled = false end
	local bloom = creer("BloomEffect", {Intensity = 0.08, Size = 22, Threshold = 2.8}, Lighting)
	local cc = creer("ColorCorrectionEffect", {Contrast = 0.1}, Lighting)
	local flou = creer("DepthOfFieldEffect", {FarIntensity = 0.3, NearIntensity = 0, FocusDistance = 20, InFocusRadius = 8}, Lighting) :: DepthOfFieldEffect

	-- ===== son : groupes traités, voix réutilisées =====
	local nettoyerSons: {Instance} = {}
	local function groupe(nom: string, effets: {any}): SoundGroup
		local g = creer("SoundGroup", {Name = "CineMinerai_" .. nom, Volume = 0.25}, SoundService)
		for _, ef in effets do
			creer(ef[1], ef[2], g)
		end
		table.insert(nettoyerSons, g)
		return g
	end
	local gPas = groupe("Pas", {
		{"EqualizerSoundEffect", {HighGain = -30, MidGain = -9, LowGain = 5}},
		{"ReverbSoundEffect", {DecayTime = if id == "Diamant" then 2.4 else 1.5, Density = 0.9, Diffusion = 0.9, WetLevel = -7, DryLevel = -1}},
		{"ChorusSoundEffect", {Mix = if id == "Neantite" then 0.55 else 0, Depth = 0.35, Rate = 0.6}},
	})
	local gFx = groupe("Effets", {
		{"EqualizerSoundEffect", {HighGain = -5, MidGain = 0, LowGain = 2}},
		{"ChorusSoundEffect", {Mix = 0.35, Depth = 0.2, Rate = 0.4}},
		{"ReverbSoundEffect", {DecayTime = 2.8, Density = 1, Diffusion = 1, WetLevel = -3, DryLevel = -2}},
	})
	local gChoc = groupe("Choc", {
		{"DistortionSoundEffect", {Level = 0.3}},
		{"EqualizerSoundEffect", {HighGain = -12, MidGain = -2, LowGain = 7}},
		{"ReverbSoundEffect", {DecayTime = 3.5, Density = 1, Diffusion = 1, WetLevel = -2, DryLevel = -1}},
	})
	local gMusique = groupe("Musique", {
		{"EqualizerSoundEffect", {HighGain = -7, MidGain = 0, LowGain = 1}},
		{"EchoSoundEffect", {Delay = 0.36, Feedback = 0.35, WetLevel = -9, DryLevel = 0}},
		{"ReverbSoundEffect", {DecayTime = 3, Density = 1, Diffusion = 1, WetLevel = -1, DryLevel = -4}},
	})
	local gNappe = groupe("Nappe", {
		{"TremoloSoundEffect", {Depth = 0.55, Duty = 0.5, Frequency = 0.35}},
		{"EqualizerSoundEffect", {HighGain = -22, MidGain = -6, LowGain = 4}},
		{"ReverbSoundEffect", {DecayTime = 3, Density = 1, Diffusion = 1, WetLevel = -2, DryLevel = -2}},
	})
	local voix: {[SoundGroup]: {[string]: {Sound}}} = {}
	local curseurs: {[Sound]: number} = {}
	local function reserve(son: string, g: SoundGroup): {Sound}
		local parGroupe = voix[g]
		if not parGroupe then
			parGroupe = {}
			voix[g] = parGroupe
		end
		local liste = parGroupe[son]
		if not liste then
			liste = {}
			for k = 1, 6 do
				liste[k] = creer("Sound", {SoundId = son, SoundGroup = g}, SoundService)
				table.insert(nettoyerSons, liste[k])
			end
			parGroupe[son] = liste
			curseurs[liste[1]] = 0
		end
		return liste
	end
	local function note(son: string, hauteur: number, volume: number, g: SoundGroup)
		local liste = reserve(son, g)
		local i = (curseurs[liste[1]] :: number) % #liste + 1
		curseurs[liste[1]] = i
		local s = liste[i]
		s.PlaybackSpeed = hauteur
		s.Volume = volume
		s.TimePosition = 0
		s:Play()
	end
	local function noteFx(son: string, hauteur: number, volume: number)
		note(son, hauteur, volume, gFx)
	end

	-- monde, copie du mineur, minerai
	lieu.Text = monde.nom
	TweenService:Create(lieu, TweenInfo.new(0.4), {TextTransparency = 0}):Play()
	TweenService:Create(traitLieu, TweenInfo.new(0.4), {Transparency = 0.1}):Play()
	monde.activer()
	appliquer(monde.eclairage)
	local AV = ORIGINE:VectorToWorldSpace(V(0, 0, -1))
	local DR = ORIGINE:VectorToWorldSpace(V(1, 0, 0))
	local HAUT = V(0, 1, 0)
	local musique = monde.musique
	local couche = musique.couche
	devise.Text = monde.devise
	reserve(SON_PAS, gPas)
	if couche then reserve(couche, gPas) end
	local debutLot = os.clock()
	for _, s in SON do
		reserve(s, gFx)
		if os.clock() - debutLot >= 0.002 then
			RunService.Heartbeat:Wait()
			debutLot = os.clock()
		end
	end
	reserve(SON.impact, gChoc)
	reserve(musique.basse, gChoc)
	reserve(musique.son, gMusique)

	RunService.Heartbeat:Wait()
	local acteur = cloner(vraiPerso)
	local humain = acteur and acteur:FindFirstChildOfClass("Humanoid")
	local racine = acteur and acteur:FindFirstChild("HumanoidRootPart")
	local torseP = acteur and acteur:FindFirstChild("UpperTorso")
	local nettoyer: {Instance} = {bloom, cc, flou}
	local fini = false
	local climaxFait = false

	if acteur and humain and racine and racine:IsA("BasePart") and torseP and torseP:IsA("BasePart") then
		local hum = humain :: Humanoid
		local rac = racine :: BasePart
		local torse = torseP :: BasePart
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		pcall(function() hum.EvaluateStateMachine = false end)
		rac.Anchored = true
		local yRacine = SOL + (if hum.RigType == Enum.HumanoidRigType.R6 then 3 else hum.HipHeight + rac.Size.Y / 2)
		local depart = V(monde.depart.X, yRacine, monde.depart.Z)
		local arrivee = V(monde.minerai.X, yRacine, monde.minerai.Z) - AV * ARRET
		local cfDepart = CFrame.lookAt(depart, depart + AV)
		acteur:PivotTo(cfDepart)
		acteur.Parent = workspace
		table.insert(nettoyer, acteur)
		if monde.eclairage.Remplissage > 0 then
			creer("PointLight", {Color = BLANC:Lerp(couleur, 0.25), Range = 14, Brightness = monde.eclairage.Remplissage, Shadows = false}, rac)
		end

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
		local teteDecal = if tete then cfDepart:PointToObjectSpace(tete.Position) else V(0, 1.6, 0)
		local racTorse = cfDepart:ToObjectSpace(torse.CFrame)
		local epaule = if droit then racTorse * droit.epaule.c0Origine.Position else V(1, 1.4, 0)
		local allonge = if droit then droit.l1 + droit.l2 else 2.1

		-- le minerai, posé sur le piédestal
		local modele, coeur = MineraisModeles.construire(id, CFrame.new(monde.minerai), Random.new(7), true)
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			end
		end
		modele:ScaleTo(0.42)
		local cfB, taille = modele:GetBoundingBox()
		modele:PivotTo(modele:GetPivot() - V(0, cfB.Position.Y - taille.Y / 2 - monde.minerai.Y, 0))
		modele.Parent = monde.modele
		local repere = modele:GetPivot()
		local centre0 = modele:GetBoundingBox().Position
		local decal = repere:PointToObjectSpace(centre0)
		local rotRepere = repere.Rotation
		local demi = math.clamp(math.max(taille.X, taille.Z) / 2 + 0.1, 0.35, 0.85)

		-- le minerai s'éveille : il quitte le piédestal et lévite en se balançant
		local function flotte(ts: number): Vector3
			local u = lisse((ts - T.revele) / 1.2)
			return centre0 + HAUT * (0.75 * u + 0.1 * u * math.sin(ts * 2.4))
		end
		local leve = flotte(T.prise) + HAUT * 0.15
		local cfArret = CFrame.lookAt(arrivee, arrivee + AV)
		local dx = math.abs(epaule.X) - demi
		local monte = math.sqrt(math.max(0.25, (allonge * 0.95) ^ 2 - dx * dx - 0.09))
		local poitrine = (cfArret * CFrame.new(0, epaule.Y - 0.5, epaule.Z - 1.3)).Position
		local sommet = (cfArret * CFrame.new(0, epaule.Y + monte, epaule.Z - 0.3)).Position

		-- effets (aucune lumière ne varie : la lueur du minerai est constante et courte)
		creer("PointLight", {Color = couleur, Shadows = false, Brightness = 0.5, Range = 5}, coeur)
		local function neon(nom: string, forme: Enum.PartType, mat: Enum.Material?): Part
			return creer("Part", {Name = nom, Shape = forme, Material = mat or Enum.Material.Neon, Color = couleur, Transparency = 1, Size = Vector3.one,
				Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false}, monde.modele)
		end
		local halo = neon("Halo", Enum.PartType.Ball)
		local pilier = neon("Pilier", Enum.PartType.Cylinder)
		pilier.Color = couleur:Lerp(BLANC, 0.5)
		pilier.Size = V(80, 2.4, 2.4)
		local rayons: {Part} = {}
		local anglesRayons: {number} = {}
		for k = 1, 12 do
			local r = neon("Rayon", Enum.PartType.Block)
			r.Color = couleur:Lerp(BLANC, 0.55)
			table.insert(rayons, r)
			table.insert(anglesRayons, k * math.pi / 6 + (k % 2) * 0.12)
		end
		local function particules(parent: Instance, props: {[string]: any}): ParticleEmitter
			local e = creer("ParticleEmitter", {Texture = TEX_ETINCELLE, LightEmission = 0.5, LightInfluence = 0, Rate = 0, Color = ColorSequence.new(BLANC, couleur)}, nil)
			for k, v in props do
				(e :: any)[k] = v
			end
			e.Parent = parent
			return e
		end
		local etincelles = particules(coeur, {
			Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0)}),
			Lifetime = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(3, 10), SpreadAngle = Vector2.new(180, 180), Drag = 2})
		local zone = neon("ZoneMontee", Enum.PartType.Block)
		zone.Size = V(9, 0.2, 9)
		zone.CFrame = CFrame.new(V(arrivee.X, SOL, arrivee.Z) + AV * ARRET * 0.5)
		local montee = particules(zone, {Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(1.5, 5), Acceleration = V(0, 3, 0), Lifetime = NumberRange.new(1.5, 2.6),
			Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.3), NumberSequenceKeypoint.new(1, 0)})})
		-- gerbe d'éclats du climax (pièces créées d'avance, simulées à la main)
		local graineEclats = Random.new(11)
		local eclats: {Part} = {}
		local posEclats: {Vector3} = {}
		local vitEclats: {Vector3} = {}
		for k = 1, 18 do
			local p = neon("Eclat", Enum.PartType.Block, if k % 3 == 0 then Enum.Material.Glass else Enum.Material.Neon)
			p.Color = couleur:Lerp(BLANC, if k % 3 == 0 then 0.1 else 0.35)
			p.Size = V(graineEclats:NextNumber(0.15, 0.3), graineEclats:NextNumber(0.4, 0.8), graineEclats:NextNumber(0.1, 0.2))
			table.insert(eclats, p)
			table.insert(posEclats, Vector3.zero)
			table.insert(vitEclats, Vector3.zero)
		end

		local function onde(pos: Vector3, rayon: number, duree: number)
			local sphere = neon("Onde", Enum.PartType.Ball, Enum.Material.ForceField)
			sphere.Transparency = 0.4
			sphere.CFrame = CFrame.new(pos)
			TweenService:Create(sphere, TweenInfo.new(duree, Enum.EasingStyle.Quart), {Size = Vector3.one * rayon * 2, Transparency = 1}):Play()
			local sol = neon("OndeSol", Enum.PartType.Cylinder)
			sol.Color = couleur:Lerp(BLANC, 0.35)
			sol.Transparency = 0.55
			sol.Size = V(0.12, 1, 1)
			sol.CFrame = CFrame.new(V(pos.X, SOL, pos.Z)) * CFrame.Angles(0, 0, math.pi / 2)
			TweenService:Create(sol, TweenInfo.new(duree * 1.2, Enum.EasingStyle.Quart), {Size = V(0.12, rayon * 2.4, rayon * 2.4), Transparency = 1}):Play()
			Debris:AddItem(sphere, duree + 0.1)
			Debris:AddItem(sol, duree * 1.2 + 0.1)
		end

		-- marche : profil de vitesse trapézoïdal ; animation et pas cadencés dessus
		local DIST = (arrivee - depart).Magnitude
		local TW, TA, TD = T.arrive - T.marche, 0.7, 1.1
		local VMAX = DIST / (TW - TA / 2 - TD / 2)
		local function parcours(tau: number): (number, number)
			if tau <= 0 then return 0, 0 end
			if tau >= TW then return DIST, 0 end
			if tau < TA then return VMAX * tau * tau / (2 * TA), VMAX * tau / TA end
			local r = TW - tau
			if r < TD then return DIST - VMAX * r * r / (2 * TD), VMAX * r / TD end
			return VMAX * (tau - TA / 2), VMAX
		end

		local function cheminMinerai(ts: number): Vector3
			if ts < T.prise then
				return flotte(ts)
			elseif ts < T.souleve then
				return flotte(T.prise):Lerp(leve, lisse((ts - T.prise) / (T.souleve - T.prise)))
			elseif ts < T.haut then
				local u = lisse((ts - T.souleve) / (T.haut - T.souleve))
				local a = 1 - u
				return leve * (a * a) + poitrine * (2 * a * u) + sommet * (u * u)
			end
			return sommet + HAUT * (0.08 * math.sin((ts - T.haut) * 4))
		end

		-- caméra
		local typeCamera = camera.CameraType
		local champ = camera.FieldOfView
		camera.CameraType = Enum.CameraType.Scriptable
		local camPos = (ORIGINE * CFrame.new(6, 11, -5)).Position
		local camVise = depart
		camera.CFrame = CFrame.lookAt(camPos, camVise)

		local ts = 0
		local pret = false
		local vitesse = 1
		local passer = false
		local marcheEtat = 0
		local planCourant = 0
		local graine = math.random() * 100
		local alea = Random.new()
		local secousse = 0
		local prochaineOnde = T.haut
		local rotMinerai = 0
		local centre = centre0
		local poseD, poseG = false, false
		local prochainPas = 1.2
		local pasMusique = 0
		local prochaineNote = 0.25
		local climaxT = -1
		local faits = {revele = false, doute = false, prise = false, souffle = false, titre = false}
		type Planifie = {t: number, son: string, h: number, v: number, g: SoundGroup}
		local planifies: {Planifie} = {}
		local function plus_tard(retard: number, son: string, hauteur: number, volume: number, g: SoundGroup)
			table.insert(planifies, {t = ts + retard, son = son, h = hauteur, v = volume, g = g})
		end
		local etat: Themes.Etat = {ts = 0, dts = 0, mineur = depart, minerai = centre0, proximite = 0, note = noteFx}
		local nappe = creer("Sound", {SoundId = musique.drone, Looped = true, Volume = 0, PlaybackSpeed = musique.hauteurDrone, SoundGroup = gNappe}, SoundService)
		table.insert(nettoyerSons, nappe)
		if repos then repos:Play(0) end

		-- ===== avant la physique : racine, animations, poses =====
		local function poserBras(b: IK.Bras?, point: Vector3, pole: Vector3, w: number, tc: CFrame, dejaPose: boolean): boolean
			if not (b and IK.brasValide(b)) then return false end
			if w > 0 then
				IK.poserBras(b, tc:PointToObjectSpace(point), pole, tc:VectorToObjectSpace(HAUT), tc:VectorToObjectSpace(-AV), CFrame.identity, w)
				return true
			elseif dejaPose then
				IK.relacherBras(b)
			end
			return false
		end

		local function poser(dt: number)
			if not pret then dt = 0 end -- décor en préparation : la chronologie attend
			vitesse = vitesseScene(ts)
			ts += dt * vitesse
			if passer and ts < T.fin then ts = T.fin end

			local d, v = parcours(ts - T.marche)
			local p = depart:Lerp(arrivee, d / DIST)
			local cfRac = CFrame.lookAt(p, p + AV)
			local tc = cfRac * rac.CFrame:ToObjectSpace(torse.CFrame)
			rac.CFrame = cfRac

			-- pas : un contact de pied tous les demi-cycles de la marche (cadence liée à la vitesse réelle)
			if marcheEtat == 1 and d >= prochainPas then
				local foulee = if marche and marche.Length > 0 then VITESSE_ANIM * marche.Length / 2 else 2.4
				prochainPas += foulee
				note(SON_PAS, musique.pas * alea:NextNumber(0.9, 1.08), alea:NextNumber(0.32, 0.45) * math.clamp(v / 3, 0.45, 1), gPas)
				if couche then
					note(couche, musique.hauteurCouche * alea:NextNumber(0.94, 1.06), alea:NextNumber(0.03, 0.06), gPas)
				end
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
			if repos then repos:AdjustSpeed(vitesse) end

			-- tête et buste : gauche, droite, face ; émerveillement (tête penchée) ; puis les yeux sur le minerai
			local yaw, pitchTete, roulis = 0, 0, 0
			if ts >= T.gauche and ts < T.tend then
				yaw = 0.9 * lisse((ts - T.gauche) / 0.5) - 1.8 * lisse((ts - T.droite) / 0.6) + 0.9 * lisse((ts - T.centre) / 0.45)
			end
			if ts >= T.revele then
				pitchTete = -0.08
			end
			if ts >= T.doute and ts < T.tend + 0.3 then
				roulis = 0.2 * lisse((ts - T.doute) / 0.4) * (1 - lisse((ts - T.tend) / 0.3))
			end
			if tete and ts >= T.doute - 0.4 then
				local vers = centre - tete.Position
				local horiz = math.sqrt(vers.X * vers.X + vers.Z * vers.Z)
				local voulu = math.clamp(math.atan2(vers.Y, horiz), -0.7, 0.85)
				pitchTete += (voulu - pitchTete) * lisse((ts - (T.doute - 0.4)) / 0.5)
			end
			local penche = 0
			if ts >= T.doute and ts < T.tend then
				penche = 0.07 * lisse((ts - T.doute) / 0.4) -- recul d'émerveillement
			elseif ts >= T.tend and ts < T.souleve then
				penche = 0.07 - 0.25 * lisse((ts - T.tend) / (T.prise - T.tend))
			elseif ts >= T.souleve then
				local u = lisse((ts - T.souleve) / (T.haut - T.souleve))
				penche = -0.18 * (1 - u) + 0.14 * u
			end

			-- bras : main droite hésitante, puis les deux mains le prennent et le suivent jusqu'au-dessus de la tête
			centre = cheminMinerai(ts)
			local wTend = if ts >= T.tend then lisse((ts - T.tend) / (T.prise - T.tend)) else 0
			local wHesite = 0.22 * lisse((ts - (T.doute + 0.2)) / 0.75)
			if droit and IK.brasValide(droit) then
				IK.poserTaille(droit, penche, yaw * 0.3)
				local taille = droit.taille
				if taille and taille.moteur:IsA("AnimationConstraint") then
					local joint = taille.moteur :: AnimationConstraint
					local a, b = joint.Attachment0, joint.Attachment1
					if a and b and a.Parent:IsA("BasePart") then
						local bas = cfRac * rac.CFrame:ToObjectSpace((a.Parent :: BasePart).CFrame)
						tc = bas * a.CFrame * joint.Transform * b.CFrame:Inverse()
					end
				end
			end
			poseD = poserBras(droit, centre + DR * demi, V(1, -0.2, 0.5), math.max(wHesite, wTend), tc, poseD)
			poseG = poserBras(gauche, centre - DR * demi, V(-1, -0.2, 0.5), wTend, tc, poseG)
			tourner(cou, CFrame.Angles(pitchTete, yaw, roulis))
		end

		local function mainsMilieu(): Vector3?
			if droit and gauche and IK.brasValide(droit) and IK.brasValide(gauche) then
				local a = (droit.main.CFrame * IK.priseMain(droit.main, droit.att)).Position
				local b = (gauche.main.CFrame * IK.priseMain(gauche.main, gauche.att)).Position
				return (a + b) / 2
			end
			return nil
		end

		-- ===== après la physique : minerai, monde vivant, sons, effets, caméra =====
		local tweensTitre: {Tween} = {}
		local function ajouterTweenTitre(objet: Instance, info: TweenInfo, buts: {[string]: any})
			table.insert(tweensTitre, TweenService:Create(objet, info, buts))
		end
		ajouterTweenTitre(entete, TweenInfo.new(0.35), {TextTransparency = 0})
		ajouterTweenTitre(echelleTitre, TweenInfo.new(0.5, Enum.EasingStyle.Back), {Scale = 1})
		ajouterTweenTitre(degrade, TweenInfo.new(1.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Offset = Vector2.new(1, 0)})
		ajouterTweenTitre(souligne, TweenInfo.new(0.6, Enum.EasingStyle.Quart), {Size = UDim2.new(0.38, 0, 0, 4)})
		ajouterTweenTitre(echellePlaque, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.3), {Scale = 1})
		ajouterTweenTitre(reflet, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 0.8), {Position = UDim2.fromScale(1.3, 0.5)})
		ajouterTweenTitre(devise, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.6), {TextTransparency = 0.05})
		for k, g in gemmes do
			ajouterTweenTitre(g, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.4), {BackgroundTransparency = 0})
			ajouterTweenTitre(g:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.4),
				{Transparency = 0})
			ajouterTweenTitre(g, TweenInfo.new(2.4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 45 + (if k == 1 then -360 else 360)})
		end
		for _, b in bandes do
			ajouterTweenTitre(b, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {Size = UDim2.fromScale(1, 0.12)})
		end

		local function rendre(dt: number)
			local dts = dt * vitesse
			local cfRac = rac.CFrame
			local pos = cfRac.Position
			local tp = cfRac * teteDecal

			-- minerai : lévite et tourne de plus en plus vite à son approche, puis collé aux mains
			local proximite = math.clamp(1 - ((pos - centre0).Magnitude - ARRET) / 20, 0, 1)
			local cm = centre
			if ts >= T.prise then
				local m = mainsMilieu()
				if m then
					local ecart = centre - m
					if ecart.Magnitude > 0.3 then ecart = ecart.Unit * 0.3 end
					cm = m + ecart
				end
			end
			local vrot = if ts >= T.haut then 1.6 elseif ts >= T.souleve then 0.5 elseif ts >= T.prise then 0 elseif ts >= T.revele then 0.4 + 2.6 * proximite else 0
			rotMinerai += dts * vrot
			if ts >= T.revele then
				modele:PivotTo(CFrame.new(cm) * CFrame.Angles(0, rotMinerai, 0) * rotRepere * CFrame.new(-decal))
			end

			-- monde vivant
			etat.ts, etat.dts, etat.mineur, etat.minerai, etat.proximite = ts, dts, pos, cm, proximite
			monde.animer(etat)

			local eclat
			if ts < T.revele then
				eclat = 0.05
			elseif ts < T.prise then
				eclat = 0.05 + 0.35 * lisse((ts - T.revele) / 0.8) + 0.15 * proximite
			elseif ts < T.haut then
				eclat = 0.55 + 0.2 * lisse((ts - T.prise) / (T.haut - T.prise))
			else
				eclat = 1
			end
			local pulse = 0.85 + 0.15 * math.sin(ts * (6 + 6 * proximite))
			local cc2 = coeur.Position
			halo.CFrame = CFrame.new(cc2)
			halo.Size = Vector3.one * (1 + 1.6 * eclat * pulse)
			halo.Transparency = 1 - 0.3 * eclat
			local pil = 0
			if ts >= T.revele and ts < T.prise then
				pil = lisse((ts - T.revele) / 0.5) * (1 - lisse((ts - (T.prise - 0.3)) / 0.3))
			elseif ts >= T.haut and ts < T.fin then
				pil = 1 - 0.7 * lisse((ts - T.haut) / 0.9)
			end
			pilier.CFrame = CFrame.new(V(cc2.X, cc2.Y + 38, cc2.Z)) * CFrame.Angles(0, 0, math.pi / 2)
			pilier.Transparency = 1 - 0.35 * pil
			etincelles.Rate = if ts >= T.haut and ts < T.fin then 70 elseif ts >= T.revele and ts < T.fin then 8 + 14 * proximite else 0
			etincelles.TimeScale = vitesse
			montee.Rate = if ts >= T.haut and ts < T.fin then 60 elseif ts >= T.souleve then 35 elseif ts >= T.revele then 12 else 0
			montee.TimeScale = vitesse
			local look = camera.CFrame.LookVector
			local rayonsVisibles = ts >= T.haut - 0.2 and ts < T.fin
			for k, r in rayons do
				if rayonsVisibles then
					r.CFrame = CFrame.lookAt(cc2, cc2 + look) * CFrame.Angles(0, 0, anglesRayons[k] + ts * 1.1) * CFrame.Angles(math.pi / 2, 0, 0)
					r.Size = V(0.08 + 0.06 * eclat, 0.04, 3 + (if k % 2 == 0 then 14 else 9) * eclat * pulse)
					r.Transparency = 1 - 0.3 * eclat
				elseif r.Transparency < 1 then
					r.Transparency = 1
				end
			end
			-- gerbe d'éclats
			if climaxT >= 0 then
				local age = ts - climaxT
				for k, p in eclats do
					if age < 1.6 then
						vitEclats[k] += V(0, -32 * dts, 0)
						posEclats[k] += vitEclats[k] * dts
						p.CFrame = CFrame.new(posEclats[k]) * CFrame.Angles(age * (5 + k), age * 3, age * k * 0.7)
						p.Transparency = 0.15 + 0.85 * lisse((age - 0.9) / 0.7)
					elseif p.Transparency < 1 then
						p.Transparency = 1
					end
				end
			end
			appliquer(monde.eclairage)

			-- musique : arpège du monde, plus dense après la révélation ; basse toutes les 4 notes
			if pret and ts >= prochaineNote and ts < T.fin + 0.2 then
				pasMusique += 1
				prochaineNote += musique.tempo
				local g = musique.gamme
				local deg = g[(pasMusique - 1) % #g + 1]
				local vol = if ts >= T.prise then 0.2 elseif ts >= T.revele then 0.16 else 0.1
				note(musique.son, musique.base * 2 ^ (deg / 12), vol, gMusique)
				if ts >= T.revele and pasMusique % 2 == 0 then
					note(musique.son, musique.base * 2 ^ ((deg + 12) / 12), vol * 0.45, gMusique)
				end
				if pasMusique % 4 == 1 then
					note(musique.basse, musique.hauteurBasse, if ts >= T.revele then 0.32 else 0.2, gChoc)
				end
			end
			for i = #planifies, 1, -1 do
				local pl = planifies[i]
				if ts >= pl.t then
					note(pl.son, pl.h, pl.v, pl.g)
					table.remove(planifies, i)
				end
			end

			-- moments clés
			if not faits.revele and ts >= T.revele then
				faits.revele = true
				note(SON.ping, 0.5, 0.32, gFx)
				plus_tard(0.08, SON.ping, 0.75, 0.2, gFx)
				plus_tard(0.18, SON.ping, 1.0, 0.12, gFx)
				note(SON.impact, 0.2, 0.3, gChoc)
				note(SON.souffle, 0.3, 0.2, gFx)
				monde.evenement("revele", etat)
			end
			if not faits.doute and ts >= T.doute + 0.2 then
				faits.doute = true
				note(SON.ping, 1.42, 0.08, gFx)
				plus_tard(0.22, SON.ping, 1.2, 0.06, gFx)
			end
			if not faits.prise and ts >= T.prise then
				faits.prise = true
				note(SON.bouton, 0.45, 0.35, gFx)
				note(SON.ping, 1.0, 0.22, gFx)
				note(SON.impact, 0.45, 0.25, gChoc)
				etincelles:Emit(20)
				onde(cc2, 4, 0.6)
				monde.evenement("prise", etat)
			end
			if not faits.souffle and ts >= T.souleve + 0.3 then
				faits.souffle = true
				note(SON.souffle, 0.35, 0.4, gFx)
				plus_tard(0.25, SON.souffle, 0.5, 0.25, gFx)
				for k, deg in musique.accord do
					plus_tard(0.4 + k * 0.22, musique.son, musique.base * 2 ^ (deg / 12), 0.12, gMusique)
				end
			end
			if not climaxFait and ts >= T.haut then
				climaxFait = true
				climaxT = ts
				note(SON.impact, 0.18, 0.9, gChoc)
				note(SON.impact, 0.27, 0.5, gChoc)
				note(SON.lame, 0.6, 0.35, gFx)
				for _, deg in musique.accord do
					note(musique.son, musique.base * 2 ^ (deg / 12), 0.16, gMusique)
				end
				note(musique.basse, musique.hauteurBasse * 0.8, 0.5, gChoc)
				etincelles:Emit(80)
				montee:Emit(60)
				onde(cc2, 24, 1.1)
				secousse = 1
				for k = 1, #eclats do
					posEclats[k] = cc2
					local dir = V(graineEclats:NextNumber(-1, 1), graineEclats:NextNumber(0.2, 1.2), graineEclats:NextNumber(-1, 1)).Unit
					vitEclats[k] = dir * graineEclats:NextNumber(14, 26)
				end
				monde.evenement("climax", etat)
				if auClimax then task.spawn(auClimax) end
			end
			if not faits.titre and ts >= T.titre then
				faits.titre = true
				note(SON.lame, 1.15, 0.3, gFx)
				plus_tard(0.1, SON.ping, 1.5, 0.14, gFx)
				plus_tard(0.22, SON.ping, 2.0, 0.1, gFx)
				finale.Visible = true
				for _, tween in tweensTitre do tween:Play() end
			end
			if faits.titre then
				local n = utf8.len(titre.Text) or #titre.Text
				titre.MaxVisibleGraphemes = math.floor(n * math.clamp((ts - T.titre) / 0.45, 0, 1) + 0.5)
			end
			if ts >= prochaineOnde and ts < T.fin then
				prochaineOnde = ts + 0.6
				secousse = math.max(secousse, 0.4)
				etincelles:Emit(15)
				if ts > T.haut + 0.3 then onde(cc2, 12, 0.8) end
			end
			if ts >= T.souleve and ts < T.haut then
				secousse = math.max(secousse, 0.1)
			end
			secousse = math.max(0, secousse - dt * 1.4)

			-- ===== plans de caméra (coupes franches, profondeur de champ par plan) =====
			local plan: number, voulu: Vector3, vise: Vector3, fov: number, net: Vector3, rayonNet: number, loin: number, pres: number
			if ts < 1.6 then
				plan = 1 -- grue qui descend : il entre au fond de l'allée
				local u = lisse(ts / 1.6)
				voulu = (ORIGINE * CFrame.new(6 - 2.5 * u, 11 - 7 * u, -5 + 2 * u)).Position
				vise, fov, net, rayonNet, loin, pres = tp, 58, tp, 10, 0.25, 0
			elseif ts < T.revele then
				plan = 2 -- travelling arrière, face à lui
				voulu = pos + AV * 5.2 + DR * 1.3 + HAUT * 0.9
				vise, fov, net, rayonNet, loin, pres = tp - HAUT * 0.25, 50, tp, 4, 0.45, 0.3
			elseif ts < 4.3 then
				plan = 3 -- dolly zoom : on avance vers le minerai en élargissant le champ, le fond se creuse
				local dist = 8 - 4.8 * lisse((ts - T.revele) / 1.1)
				voulu = cm - AV * dist + DR * 0.5 + HAUT * 0.25
				vise, fov, net, rayonNet, loin, pres = cm, 2 * math.deg(math.atan(1.995 / dist)), cm, 2.5, 0.55, 0.3
			elseif ts < T.doute then
				plan = 4 -- par-dessus l'épaule : il s'approche du minerai qui tourne
				voulu = pos - AV * 4.2 + DR * 1.8 + HAUT * 2.1
				vise, fov, net, rayonNet, loin, pres = cm + HAUT * 0.2, 46, cm, 6, 0.35, 0.5
			elseif ts < T.tend then
				plan = 5 -- émerveillement : joueur et minerai dans le décor
				local u = lisse((ts - T.doute) / (T.tend - T.doute))
				local cadre = tp:Lerp(cm, 0.35)
				voulu = tp + AV * (6.5 - 0.4 * u) + DR * 2 + HAUT * 0.5
				vise, fov, net, rayonNet, loin, pres = cadre, 50, cadre, 6, 0.3, 0.1
			elseif ts < 7.5 then
				plan = 6 -- de profil : il tend les bras
				local u = lisse((ts - T.tend) / 0.7)
				local m = (pos + centre0) / 2
				voulu = m + DR * (6.2 - 1.2 * u) + HAUT * (0.7 + 0.3 * u) - AV * 0.4
				vise, fov, net, rayonNet, loin, pres = m + HAUT * 0.5, 42, m, 4, 0.4, 0.2
			elseif ts < 8.1 then
				plan = 7 -- gros plan des mains qui saisissent le minerai
				voulu = cm + DR * 2.4 + HAUT * 0.35 - AV * 0.9
				vise, fov, net, rayonNet, loin, pres = cm, 45, cm, 1.5, 0.65, 0.4
			elseif ts < T.haut then
				plan = 8 -- contre-plongée au ralenti, qui tourne doucement
				local o = (ts - 8.1) * 0.35
				voulu = pos + (AV * math.cos(o) + DR * math.sin(o)) * 4.4 + DR * 1.1 - HAUT * 2.25
				vise, fov, net, rayonNet, loin, pres = (tp + cm) / 2, 62 - 8 * lisse((ts - 8.1) / 1.8), cm, 5, 0.35, 0.2
			elseif ts < T.haut + 0.4 then
				plan = 9 -- plan large derrière lui : l'onde de choc traverse le monde
				voulu = pos - AV * 10 + DR * 3 + HAUT * 1.8
				vise, fov, net, rayonNet, loin, pres = (tp + cm) / 2, 55, tp, 8, 0.2, 0
			else
				plan = 10 -- plan tournant qui recule, le minerai brandi
				local u = math.clamp((ts - T.haut - 0.4) / (T.fin - T.haut - 0.4), 0, 1)
				local o = 0.35 + 0.8 * lisse(u)
				voulu = pos + (AV * math.cos(o) + DR * math.sin(o)) * (6 + 2 * u) + HAUT * (-0.4 + 1.6 * u)
				vise, fov, net, rayonNet, loin, pres = tp * 0.4 + cm * 0.6, 66 - 10 * lisse(u * 1.6), cm, 6, 0.3, 0
			end
			if plan ~= planCourant then
				planCourant = plan
				camPos, camVise = voulu, vise
			else
				local k = 1 - math.exp(-dt * 10)
				camPos = camPos:Lerp(voulu, k)
				camVise = camVise:Lerp(vise, k)
			end
			local s = secousse * 0.6
			local n1 = math.noise(ts * 14, graine, 0)
			local n2 = math.noise(ts * 14, graine + 10, 0)
			local n3 = math.noise(ts * 11, graine + 20, 0)
			camera.CFrame = CFrame.lookAt(camPos, camVise) * CFrame.new(n1 * s * 0.35, n2 * s * 0.35, 0) * CFrame.Angles(n2 * s * 0.05, n1 * s * 0.05, n3 * s * 0.06)
			camera.FieldOfView = fov
			flou.FocusDistance = (camPos - net).Magnitude
			flou.InFocusRadius = rayonNet
			flou.FarIntensity = loin
			flou.NearIntensity = pres

			-- fin
			if ts >= T.fin and voile.BackgroundTransparency >= 0.99 then
				TweenService:Create(voile, TweenInfo.new(0.3), {BackgroundTransparency = 0}):Play()
				TweenService:Create(nappe, TweenInfo.new(0.6), {Volume = 0}):Play()
			end
			if ts >= T.duree then
				fini = true
			end
		end

		local function etape(f: (number) -> (), dt: number)
			if fini then return end
			local ok, err = pcall(f, math.min(dt, 0.1))
			if not ok then
				warn("[CinematiqueMinerai] " .. tostring(err))
				fini = true
			end
		end
		local avant = RunService.PreSimulation:Connect(function(dt) etape(poser, dt) end)
		local apres = RunService.PostSimulation:Connect(function(dt) etape(rendre, dt) end)
		local function demanderPasser()
			if ts > 0.8 then passer = true end
		end
		local clic = passerBtn.Activated:Connect(demanderPasser)
		local touche = UserInputService.InputBegan:Connect(function(e)
			local k = e.KeyCode
			if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonB then
				demanderPasser()
			end
		end)

		-- préparation, écran couvert : titre du lieu sur le fondu, assets chargés, lumières actives quelques instants,
		-- caméra déjà sur le premier plan ; la chronologie (marche, caméra, musique) ne part qu'à l'ouverture
		local charge = false
		task.spawn(function()
			-- Les accessoires et vêtements dépendent de la tenue actuelle. Le décor est procédural.
			pcall(ContentProvider.PreloadAsync, ContentProvider, {acteur})
			charge = true
		end)
		local images = 0
		while vraiPerso.Parent and not fini do
			RunService.RenderStepped:Wait()
			images += 1
			local ecoule = os.clock() - debutPrep
			if ecoule >= PREPARATION_MAX or (ecoule >= PREPARATION_MIN and charge and images >= 10) then break end
		end
		pret = true
		nappe:Play()
		TweenService:Create(nappe, TweenInfo.new(1.5), {Volume = musique.volumeDrone}):Play()
		TweenService:Create(voile, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
		for _, b in bandes do
			TweenService:Create(b, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {Size = UDim2.fromScale(1, 0.1)}):Play()
		end
		task.delay(0.4, function()
			TweenService:Create(passerBtn, TweenInfo.new(0.4), {TextTransparency = 0.15, BackgroundTransparency = 0.55}):Play()
			task.wait(2)
			TweenService:Create(lieu, TweenInfo.new(0.6), {TextTransparency = 1}):Play()
			TweenService:Create(traitLieu, TweenInfo.new(0.6), {Transparency = 1}):Play()
		end)

		while not fini and vraiPerso.Parent do
			task.wait()
		end
		fini = true
		avant:Disconnect()
		apres:Disconnect()
		clic:Disconnect()
		touche:Disconnect()
		camera.CameraType = typeCamera
		camera.FieldOfView = champ
	else
		warn("[CinematiqueMinerai] personnage impossible à copier : cinématique sautée")
	end

	-- ===== retour à la mine =====
	if not climaxFait and auClimax then task.spawn(auClimax) end
	voile.BackgroundTransparency = 0
	task.defer(monde.retirer)
	for _, i in nettoyer do
		i:Destroy()
	end
	for _, s in nettoyerSons do
		Debris:AddItem(s, 3)
	end
	for cle, v in sauve do
		(Lighting :: any)[cle] = v
	end
	for _, d in retires do
		if d:IsA("Atmosphere") then
			d.Parent = Lighting
		elseif d:IsA("PostEffect") then
			-- 11/12 : mode léger passé pendant la scène (Optimisation.client) : bloom et rayons restent coupés
			local coupe = joueur:GetAttribute("ModeLeger") and (d:IsA("BloomEffect") or d:IsA("SunRaysEffect"))
			d.Enabled = not coupe
		end
	end
	if nuages and nuages.Parent then nuages.Enabled = nuagesActifs == true end
	for _, g in guis do
		if g.Parent then g.Enabled = true end
	end
	for i, ty in INTERFACES do
		if coeurs[i] ~= nil then pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, coeurs[i]) end
	end
	ProximityPromptService.Enabled = invites
	lieu.Visible = false
	passerBtn.Visible = false
	for _, b in bandes do
		TweenService:Create(b, TweenInfo.new(0.4), {Size = UDim2.fromScale(1, 0)}):Play()
	end
	TweenService:Create(finale, TweenInfo.new(0.5), {GroupTransparency = 1}):Play()
	local fondu = TweenService:Create(voile, TweenInfo.new(0.5), {BackgroundTransparency = 1})
	fondu:Play()
	fondu.Completed:Wait()
	ecran:Destroy()
end

return Cinematique
