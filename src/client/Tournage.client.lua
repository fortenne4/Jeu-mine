-- Mode tournage · SCRIPT CLIENT (21/12 ; serveur : Tournage.server.lua, code « TOURNAGE » dans Robux.server.lua)
-- Pour filmer la vidéo du jeu DANS LE VRAI JEU (Roblox Player), réservé à l'équipe du jeu.
-- Touches (seulement quand le mode est actif ; choisies libres dans le reste du jeu) :
--   M : panneau du mode tournage        V : cacher / remontrer toute l'interface (HUD, chat, liste des joueurs…)
--   N : « Plans du village » : visite automatique en plans de cinéma (survol, PNJ, porte des boss, grue finale)
--   L : caméra libre (drone) : Z/W avancer, S reculer, Q/A gauche, D droite, Espace/E monter, Ctrl/C descendre,
--       clic droit maintenu pour tourner, molette = vitesse, Maj = lent
--   T : ajouter la position de la caméra comme point de passage · Y : jouer le travelling entre les points
--   Retour arrière : effacer les points. Les points sont aussi écrits dans la console (F9), pour les garder dans PLANS.
-- Panneau › BOSS : lance tout de suite un boss du village (chargement, entrée en scène caméra figée, combat), pour soi et
--   ceux qui sont dans le cercle ; « Arrêter le combat » pour refaire une prise. L'interface cachée (V) masque aussi les
--   bandes noires et le nom du boss : rappuyer sur V pour les filmer.
-- Rien n'est sauvegardé ; aucun avantage de jeu (les téléports sont vérifiés par le serveur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Outils = require(script.Parent:WaitForChild("BossOutils")) -- couper / rendre les contrôles du personnage
local creer = UI.creer

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

-- ================= Plans du village (modifiables) =================
-- cible : nom d'un PNJ ou point fixe ; rayon et hauteur en studs ; de / a : angles (degrés) autour de la cible,
-- 0 = devant elle ; duree en secondes. « grue » : monte de hauteur à hauteurFin en s'éloignant de rayon à rayonFin.
local PLANS = {
	{cible = Vector3.new(0, 0, 30), rayon = 150, hauteur = 70, de = -40, a = 15, duree = 9},
	{cible = "Margot", rayon = 13, hauteur = 3, de = -55, a = 35, duree = 5},
	{cible = "Gaspard", rayon = 13, hauteur = 3, de = 50, a = -30, duree = 5},
	{cible = "Liesel", rayon = 14, hauteur = 4, de = -45, a = 40, duree = 5},
	{cible = "Brom", rayon = 13, hauteur = 3, de = 45, a = -35, duree = 5},
	{cible = "Balthazar", rayon = 13, hauteur = 3, de = -45, a = 35, duree = 5},
	{cible = Vector3.new(0, 8, 160), rayon = 48, hauteur = 16, de = -35, a = 35, duree = 6}, -- porte des boss
	{cible = Vector3.new(0, 0, 0), grue = true, rayon = 30, rayonFin = 110, hauteur = 6, hauteurFin = 120, de = 20, a = 60, duree = 8},
}

-- ================= État =================
local actif = false
local gui = creer("ScreenGui", {Name = "Tournage", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 200, Enabled = false,
	Parent = playerGui})
local noir = creer("Frame", {Name = "Fondu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
	ZIndex = 50, Parent = gui})
local panneau = creer("Frame", {Name = "Panneau", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0),
	Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(24, 18, 14),
	BackgroundTransparency = 0.1, Visible = false, Parent = gui}, {UI.coin(0.06),
	creer("UIStroke", {Thickness = 2, Color = Color3.fromRGB(255, 200, 80)}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}),
	creer("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})})
local infoTexte = creer("TextLabel", {Name = "Info", Text = "", Font = Enum.Font.GothamBold, TextSize = 13, TextWrapped = true,
	TextColor3 = Color3.fromRGB(255, 236, 190), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 100, Parent = panneau})
infoTexte:SetAttribute("PasTraduire", true)

local ordre = 0
local function bouton(texte: string, rappel: () -> ())
	ordre += 1
	local b = creer("TextButton", {Text = texte, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = true, BackgroundColor3 = Color3.fromRGB(120, 76, 24), Size = UDim2.new(1, 0, 0, 32), LayoutOrder = ordre, Parent = panneau},
		{UI.coin(0.25)})
	b:SetAttribute("PasTraduire", true)
	b.Activated:Connect(rappel)
	return b
end
local function titre(texte: string)
	ordre += 1
	local l = creer("TextLabel", {Text = texte, Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = Color3.fromRGB(255, 200, 80),
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = ordre, Parent = panneau})
	l:SetAttribute("PasTraduire", true)
end

-- ================= Interface cachée =================
local cache = false
local etatsGuis: {[ScreenGui]: boolean} = {}
local lienAjout: RBXScriptConnection? = nil
local function cacherInterface(oui: boolean)
	if oui == cache then
		return
	end
	cache = oui
	if oui then
		for _, g in playerGui:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui then
				etatsGuis[g] = g.Enabled
				g.Enabled = false
			end
		end
		lienAjout = playerGui.ChildAdded:Connect(function(g)
			if g:IsA("ScreenGui") and g ~= gui then
				etatsGuis[g] = g.Enabled
				g.Enabled = false
			end
		end)
	else
		if lienAjout then
			lienAjout:Disconnect()
			lienAjout = nil
		end
		for g, e in etatsGuis do
			if g.Parent then
				g.Enabled = e
			end
		end
		table.clear(etatsGuis)
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, not oui)
	if not oui then
		UserInputService.MouseIconEnabled = true
	end
	panneau.Visible = actif and not oui and panneau:GetAttribute("Ouvert") == true
end

-- ================= Caméra pilotée (plans, travelling, drone) =================
local mode: string? = nil -- "plans" | "trajet" | "drone"
local function prendreCamera(oui: boolean)
	if oui then
		camera.CameraType = Enum.CameraType.Scriptable
		Outils.controles(false)
	else
		camera.CameraType = Enum.CameraType.Custom
		Outils.controles(true)
	end
end
local cfCamera = camera.CFrame
local curseurCache = false
RunService:BindToRenderStep("Tournage", Enum.RenderPriority.Last.Value + 1, function()
	if mode then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = cfCamera
	end
	if curseurCache or (mode and mode ~= "drone") then
		UserInputService.MouseIconEnabled = false
	end
end)

local function fondu(vers: number, duree: number)
	local tw = TweenService:Create(noir, TweenInfo.new(duree, Enum.EasingStyle.Sine), {BackgroundTransparency = vers})
	tw:Play()
	tw.Completed:Wait()
end
local function lisse(t: number): number
	return t * t * (3 - 2 * t)
end

local cachePnj: {[string]: Model} = {}
local function trouverPnj(nom: string): Model?
	local m = cachePnj[nom]
	if m and m.Parent then
		return m
	end
	for _, d in workspace:GetDescendants() do
		if d.Name == nom and d:IsA("Model") then
			cachePnj[nom] = d
			return d
		end
	end
	return nil
end

-- point regardé et direction « devant » d'un plan
local function viser(cible: any): (Vector3?, Vector3)
	if typeof(cible) == "Vector3" then
		return cible, Vector3.new(0, 0, -1)
	end
	local m = trouverPnj(cible)
	if not m then
		return nil, Vector3.zero
	end
	local cf, taille = m:GetBoundingBox()
	local pivot = m:GetPivot()
	return cf.Position + Vector3.new(0, taille.Y * 0.22, 0), pivot.LookVector
end

local jeton = 0
local function arreter()
	jeton += 1
	if mode then
		mode = nil
		prendreCamera(false)
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = not curseurCache
	end
	noir.BackgroundTransparency = 1
end

local function jouerPlans()
	arreter()
	local mien = jeton
	mode = "plans"
	prendreCamera(true)
	for i, plan in PLANS do
		local centre, devant = viser(plan.cible)
		if centre then
			local base = math.atan2(devant.X, devant.Z)
			local debut = os.clock()
			noir.BackgroundTransparency = if i == 1 then 1 else 0
			local fonduFait, sortieFaite = i == 1, i == #PLANS
			while os.clock() - debut < plan.duree do
				if jeton ~= mien then
					return
				end
				local t = lisse(math.clamp((os.clock() - debut) / plan.duree, 0, 1))
				local ang = base + math.rad(plan.de + (plan.a - plan.de) * t)
				local rayon = if plan.grue then plan.rayon + (plan.rayonFin - plan.rayon) * t else plan.rayon
				local haut = if plan.grue then plan.hauteur + (plan.hauteurFin - plan.hauteur) * t else plan.hauteur
				local pos = centre + Vector3.new(math.sin(ang) * rayon, haut, math.cos(ang) * rayon)
				cfCamera = CFrame.lookAt(pos, centre)
				if not fonduFait then
					fonduFait = true
					task.spawn(fondu, 1, 0.35)
				end
				if not sortieFaite and plan.duree - (os.clock() - debut) < 0.35 then
					sortieFaite = true
					task.spawn(fondu, 0, 0.3)
				end
				RunService.RenderStepped:Wait()
			end
		end
	end
	if jeton == mien then
		fondu(0, 0.5)
		arreter()
		fondu(1, 0.5)
	end
end

-- ================= Points de passage (travelling sur mesure) =================
local points: {CFrame} = {}
local function catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end
local function jouerTrajet()
	if #points < 2 then
		infoTexte.Text = "Il faut au moins 2 points (touche P)."
		return
	end
	arreter()
	local mien = jeton
	mode = "trajet"
	prendreCamera(true)
	-- durée de chaque segment selon sa longueur (vitesse douce, 2 s minimum)
	local durees, total = {}, 0
	for i = 1, #points - 1 do
		durees[i] = math.max(2, (points[i + 1].Position - points[i].Position).Magnitude / 14)
		total += durees[i]
	end
	local debut = os.clock()
	while jeton == mien do
		local t = lisse(math.clamp((os.clock() - debut) / total, 0, 1)) * total
		local i, acc = 1, 0
		while i < #points - 1 and acc + durees[i] < t do
			acc += durees[i]
			i += 1
		end
		local u = math.clamp((t - acc) / durees[i], 0, 1)
		local p0 = points[math.max(1, i - 1)].Position
		local p1, p2 = points[i].Position, points[i + 1].Position
		local p3 = points[math.min(#points, i + 2)].Position
		local rot = points[i]:Lerp(points[i + 1], u).Rotation
		cfCamera = CFrame.new(catmull(p0, p1, p2, p3, u)) * rot
		if os.clock() - debut >= total then
			break
		end
		RunService.RenderStepped:Wait()
	end
	if jeton == mien then
		task.wait(0.4)
		arreter()
	end
end

-- ================= Drone (caméra libre) =================
local vitesse = 24
local lacet, tangage = 0, 0
local vitesseActuelle = Vector3.zero
local lienDrone: RBXScriptConnection? = nil
local function touche(...): boolean
	for _, k in {...} do
		if UserInputService:IsKeyDown(k) then
			return true
		end
	end
	return false
end
local function drone(oui: boolean)
	if lienDrone then
		lienDrone:Disconnect()
		lienDrone = nil
	end
	if not oui then
		arreter()
		return
	end
	arreter()
	mode = "drone"
	prendreCamera(true)
	cfCamera = camera.CFrame
	local x, y = cfCamera:ToOrientation()
	tangage, lacet = x, y
	vitesseActuelle = Vector3.zero
	lienDrone = RunService.RenderStepped:Connect(function(dt)
		local K = Enum.KeyCode
		local dir = Vector3.zero
		if touche(K.W, K.Z) then dir += Vector3.new(0, 0, -1) end
		if touche(K.S) then dir += Vector3.new(0, 0, 1) end
		if touche(K.A, K.Q) then dir += Vector3.new(-1, 0, 0) end
		if touche(K.D) then dir += Vector3.new(1, 0, 0) end
		if touche(K.Space, K.E) then dir += Vector3.new(0, 1, 0) end
		if touche(K.LeftControl, K.C) then dir += Vector3.new(0, -1, 0) end
		if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			local d = UserInputService:GetMouseDelta()
			lacet -= d.X * 0.0035
			tangage = math.clamp(tangage - d.Y * 0.0035, -1.45, 1.45)
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		local lent = if touche(K.LeftShift) then 0.3 else 1
		local rot = CFrame.fromOrientation(tangage, lacet, 0)
		local cible = if dir.Magnitude > 0 then rot:VectorToWorldSpace(dir.Unit) * vitesse * lent else Vector3.zero
		vitesseActuelle = vitesseActuelle:Lerp(cible, math.min(1, dt * 4)) -- démarrages et arrêts doux
		local ancienne = cfCamera
		local pos = ancienne.Position + vitesseActuelle * dt
		cfCamera = ancienne.Rotation:Lerp(rot, math.min(1, dt * 10)) + pos
	end)
end

local majInfo: () -> ()
local function ajouterPoint()
	table.insert(points, camera.CFrame)
	local p, l = camera.CFrame.Position, camera.CFrame.LookVector
	print(string.format("[Tournage] point %d : CFrame.lookAt(Vector3.new(%.1f, %.1f, %.1f), Vector3.new(%.1f, %.1f, %.1f))",
		#points, p.X, p.Y, p.Z, p.X + l.X * 10, p.Y + l.Y * 10, p.Z + l.Z * 10))
	majInfo()
end

-- ================= Panneau =================
local LIEUX = {"Place", "Gaspard", "Liesel", "Brom", "Balthazar", "Margot", "Gare", "Boss"}
local remote = ReplicatedStorage:WaitForChild("TournageAction") :: RemoteEvent
titre("🎬 MODE TOURNAGE")
bouton("▶ Plans du village (N)", function()
	task.spawn(jouerPlans)
end)
bouton("🚁 Caméra libre (L)", function()
	drone(mode ~= "drone")
end)
bouton("👁 Cacher l'interface (V)", function()
	cacherInterface(not cache)
	curseurCache = cache
end)
bouton("📍 Ajouter un point (T)", function()
	ajouterPoint()
end)
bouton("🎥 Jouer le travelling (Y)", function()
	task.spawn(jouerTrajet)
end)
bouton("⏹ Arrêter la caméra", function()
	drone(false)
end)
titre("BOSS (entrée + combat)")
local ConfigBoss = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("BossVillage"))
for _, def in ConfigBoss.BOSS do
	bouton("⚔ " .. def.nom, function()
		drone(false) -- rend la caméra à l'entrée en scène du boss
		remote:FireServer({action = "boss", boss = def.id})
	end)
end
bouton("⏹ Arrêter le combat", function()
	remote:FireServer({action = "finBoss"})
end)
titre("TÉLÉPORTS")
for _, lieu in LIEUX do
	bouton("➜ " .. lieu, function()
		remote:FireServer({action = "teleport", lieu = lieu})
	end)
end

function majInfo()
	infoTexte.Text = string.format("M panneau · V interface · N plans · L drone\nT point (%d) · Y travelling · Retour arrière effacer\nVitesse drone : %d (molette)",
		#points, vitesse)
end
majInfo()

-- réponse du serveur (boss lancé, combat déjà en cours…) affichée quelques secondes dans le panneau
local numMessage = 0
remote.OnClientEvent:Connect(function(message: any)
	if type(message) ~= "string" then
		return
	end
	numMessage += 1
	local n = numMessage
	infoTexte.Text = message
	task.delay(5, function()
		if numMessage == n then
			majInfo()
		end
	end)
end)

local function definirActif(oui: boolean)
	actif = oui
	gui.Enabled = oui
	if not oui then
		drone(false)
		cacherInterface(false)
		panneau:SetAttribute("Ouvert", false)
		panneau.Visible = false
		curseurCache = false
	else
		panneau:SetAttribute("Ouvert", true)
		panneau.Visible = not cache
	end
end
definirActif(joueur:GetAttribute("ModeTournage") == true)
joueur:GetAttributeChangedSignal("ModeTournage"):Connect(function()
	definirActif(joueur:GetAttribute("ModeTournage") == true)
end)

UserInputService.InputBegan:Connect(function(entree, traite)
	if not actif or traite then
		return
	end
	local k = entree.KeyCode
	if k == Enum.KeyCode.M then
		local ouvert = panneau:GetAttribute("Ouvert") ~= true
		panneau:SetAttribute("Ouvert", ouvert)
		panneau.Visible = ouvert and not cache
	elseif k == Enum.KeyCode.V then
		cacherInterface(not cache)
		curseurCache = cache
	elseif k == Enum.KeyCode.N then
		task.spawn(jouerPlans)
	elseif k == Enum.KeyCode.L then
		drone(mode ~= "drone")
	elseif k == Enum.KeyCode.T then
		ajouterPoint()
	elseif k == Enum.KeyCode.Y then
		task.spawn(jouerTrajet)
	elseif k == Enum.KeyCode.Backspace then
		table.clear(points)
		majInfo()
	end
end)
UserInputService.InputChanged:Connect(function(entree)
	if actif and mode == "drone" and entree.UserInputType == Enum.UserInputType.MouseWheel then
		vitesse = math.clamp(vitesse + entree.Position.Z * 4, 4, 120)
		majInfo()
	end
end)
