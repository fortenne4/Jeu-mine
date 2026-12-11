-- Viseur : petit rond avec un point blanc au centre de l'écran, affiché tout le temps (sauf mort ;
-- la cinématique du wagon masque les ScreenGui). Le ScreenGui reste activé : on ne change que le rond.
-- Le point visé part avec chaque frappe (FrappeLocale, au moment de l'impact) : dans sa mine privée, le serveur creuse
-- là (il valide distance et propriétaire, sinon il garde son repli devant / devant-bas) ; un minerai près de ce point
-- est frappé (PiocheBraise.server).
-- Point visé : toujours le centre de l'écran, là où est le rond du viseur, même caméra débloquée (le viseur ne
-- suit pas la souris). Pour viser haut ou bas, on tourne la caméra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FrappeLocale = require(script.Parent:WaitForChild("FrappeLocale"))
local joueur = Players.LocalPlayer
local PORTEE = 8 -- même portée que le serveur (PiocheBraise.server, VISEE_PORTEE)

-- ===== Interface =====
local gui = Instance.new("ScreenGui")
gui.Name = "ViseurPioche"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = joueur:WaitForChild("PlayerGui")

local rond = Instance.new("Frame")
rond.AnchorPoint = Vector2.new(0.5, 0.5)
rond.Position = UDim2.fromScale(0.5, 0.5)
rond.Size = UDim2.fromOffset(20, 20)
rond.BackgroundTransparency = 1
rond.Parent = gui
Instance.new("UICorner", rond).CornerRadius = UDim.new(1, 0)
local trait = Instance.new("UIStroke")
trait.Color = Color3.new(1, 1, 1)
trait.Thickness = 1.5
trait.Transparency = 0.35
trait.Parent = rond

local point = Instance.new("Frame")
point.AnchorPoint = Vector2.new(0.5, 0.5)
point.Position = UDim2.fromScale(0.5, 0.5)
point.Size = UDim2.fromOffset(4, 4)
point.BackgroundColor3 = Color3.new(1, 1, 1)
point.BorderSizePixel = 0
point.Parent = rond
Instance.new("UICorner", point).CornerRadius = UDim.new(1, 0)

-- ===== Dureté (mine privée) : orange = très dur, rouge + cadenas = hors de portée. Le serveur décide. =====
local ORANGE, ROUGE = Color3.fromRGB(255, 160, 50), Color3.fromRGB(255, 60, 50)
local CouchesMine = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("CouchesMine"))

local cadenas = Instance.new("Frame")
cadenas.AnchorPoint = Vector2.new(0.5, 0.5)
cadenas.Position = UDim2.fromScale(0.5, 0.58)
cadenas.Size = UDim2.fromOffset(10, 8)
cadenas.BackgroundColor3 = ROUGE
cadenas.BorderSizePixel = 0
cadenas.Visible = false
cadenas.Parent = rond
Instance.new("UICorner", cadenas).CornerRadius = UDim.new(0, 2)
local anse = Instance.new("Frame")
anse.AnchorPoint = Vector2.new(0.5, 1)
anse.Position = UDim2.fromScale(0.5, 0)
anse.Size = UDim2.fromOffset(6, 6)
anse.BackgroundTransparency = 1
anse.Parent = cadenas
Instance.new("UICorner", anse).CornerRadius = UDim.new(1, 0)
local anseTrait = Instance.new("UIStroke")
anseTrait.Color = ROUGE
anseTrait.Thickness = 1.5
anseTrait.Parent = anse

local etiquette = Instance.new("TextLabel")
etiquette.AnchorPoint = Vector2.new(0.5, 0)
etiquette.Position = UDim2.new(0.5, 0, 1, 6)
etiquette.Size = UDim2.fromOffset(160, 16)
etiquette.BackgroundTransparency = 1
etiquette.Font = Enum.Font.GothamBlack
etiquette.TextSize = 13
etiquette.TextStrokeTransparency = 0.3
etiquette.Visible = false
etiquette.Parent = rond

local jauge = Instance.new("Frame")
jauge.AnchorPoint = Vector2.new(0.5, 0)
jauge.Position = UDim2.new(0.5, 0, 1, 24)
jauge.Size = UDim2.fromOffset(44, 4)
jauge.BackgroundColor3 = Color3.new(0, 0, 0)
jauge.BackgroundTransparency = 0.4
jauge.BorderSizePixel = 0
jauge.Visible = false
jauge.Parent = rond
local remplissage = Instance.new("Frame")
remplissage.Size = UDim2.fromScale(0, 1)
remplissage.BackgroundColor3 = ORANGE
remplissage.BorderSizePixel = 0
remplissage.Parent = jauge

-- Progression envoyée par le serveur (roche dure : coups / COUPS_DUR ; minerai dur : usure)
local finJauge = 0
local avisMine = ReplicatedStorage:WaitForChild("AvisMine", 30) :: RemoteEvent?
if avisMine then
	avisMine.OnClientEvent:Connect(function(genre: any, valeur: any)
		if genre == "dur" and type(valeur) == "number" then
			remplissage.Size = UDim2.fromScale(math.clamp(valeur, 0, 1), 1)
			finJauge = os.clock() + 1.2
		end
	end)
end

-- point de l'écran qui vise : le centre (le rond du viseur ne bouge jamais), ou au doigt le point touché
local function pointEcran(camera: Camera): Vector2
	return FrappeLocale.doigt() or camera.ViewportSize / 2
end

local function rayonVise(camera: Camera): Ray
	local p = pointEcran(camera)
	return camera:ViewportPointToRay(p.X, p.Y)
end

local function palierVise(perso: Model): number?
	local camera = workspace.CurrentCamera
	if not camera then return nil end
	local rayon = rayonVise(camera)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {perso}
	local tete = perso:FindFirstChild("Head")
	local longueur = PORTEE + (if tete and tete:IsA("BasePart") then (tete.Position - rayon.Origin).Magnitude else 0)
	local hit = workspace:Raycast(rayon.Origin, rayon.Direction * longueur, params)
	local p = hit and hit.Instance:GetAttribute("Palier")
	return if type(p) == "number" then p else nil
end

local vivant = false
-- Au doigt (11/12) : pas de rond au milieu de l'écran ; il ne sort qu'au-dessus du doigt, sur une roche trop dure
local function majRond(dure: boolean)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		rond.Visible = vivant
		rond.Position = UDim2.fromScale(0.5, 0.5)
		return
	end
	local doigt = FrappeLocale.doigt()
	rond.Visible = vivant and dure and doigt ~= nil
	if doigt then rond.Position = UDim2.fromOffset(doigt.X, doigt.Y - 78) end
end

local prochainTest = 0
game:GetService("RunService").Heartbeat:Connect(function()
	local t = os.clock()
	if t < prochainTest then return end
	prochainTest = t + 0.1
	local perso = joueur.Character
	local outil = perso and perso:FindFirstChildOfClass("Tool")
	local palier = if perso and outil and outil:GetAttribute("PiocheId") then palierVise(perso) else nil
	local ecart = if palier then CouchesMine.ecartForce(palier, joueur:GetAttribute("Force")) else 0 -- 08/12 : selon la Force
	local couleur = if ecart >= 2 then ROUGE elseif ecart == 1 then ORANGE else Color3.new(1, 1, 1)
	trait.Color = couleur
	point.BackgroundColor3 = couleur
	point.Visible = ecart < 2
	cadenas.Visible = ecart >= 2
	etiquette.Visible = ecart >= 1
	etiquette.TextColor3 = couleur
	etiquette.Text = if ecart >= 2 then "TROP DUR" else "TRÈS DUR"
	jauge.Visible = ecart == 1 or t < finJauge
	majRond(ecart >= 1)
end)

local function actualiser()
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	vivant = humain ~= nil and humain.Health > 0
	majRond(false)
end

local function surPersonnage(perso: Model)
	local humain = perso:WaitForChild("Humanoid", 10)
	if humain and humain:IsA("Humanoid") then humain.Died:Connect(actualiser) end
	actualiser()
end

joueur.CharacterAdded:Connect(surPersonnage)
if joueur.Character then surPersonnage(joueur.Character) end
