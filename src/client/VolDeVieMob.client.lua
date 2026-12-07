-- Le serveur applique le soin. Les lueurs rejoignent le joueur et affichent les PV rendus.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local evenement = ReplicatedStorage:WaitForChild("VolDeVieMob")
local alea = Random.new()
local effetsEnCours = 0

local function afficherSoin(racine: BasePart, soins: number, boss: boolean, couleur: Color3)
	local bulle = Instance.new("BillboardGui")
	bulle.Name = "SoinVolDeVie"
	bulle.Size = UDim2.fromOffset(130, 40)
	bulle.StudsOffset = Vector3.new(0, 3.2, 0)
	bulle.AlwaysOnTop = true
	bulle.Adornee = racine
	local texte = Instance.new("TextLabel")
	texte.BackgroundTransparency = 1
	texte.Size = UDim2.fromScale(1, 1)
	texte.Font = Enum.Font.GothamBold
	texte.TextSize = if boss then 26 else 20
	texte.TextColor3 = couleur
	texte.TextStrokeTransparency = 0.25
	texte.Text = string.format("+%s PV", math.round(soins * 10) / 10)
	texte.Parent = bulle
	bulle.Parent = racine
	Debris:AddItem(bulle, 0.85)
	TweenService:Create(bulle, TweenInfo.new(0.82), {StudsOffset = Vector3.new(0, 5, 0)}):Play()
	TweenService:Create(texte, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35), {
		TextTransparency = 1, TextStrokeTransparency = 1,
	}):Play()
end

evenement.OnClientEvent:Connect(function(origine: Vector3, soins: number, boss: boolean)
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not (racine and racine:IsA("BasePart")) or effetsEnCours >= 8 then return end
	effetsEnCours += 1

	local couleur = if boss then Color3.fromRGB(178, 255, 134) else Color3.fromRGB(93, 255, 166)
	local effet = Instance.new("Folder")
	effet.Name = "VolDeVie"
	effet.Parent = workspace
	local orbes = {}
	for i = 1, if boss then 8 else 4 do
		local orbe = Instance.new("Part")
		orbe.Shape = Enum.PartType.Ball
		orbe.Material = Enum.Material.Neon
		orbe.Color = couleur
		local taille = if boss then 0.34 else 0.22
		orbe.Size = Vector3.one * taille
		orbe.Anchored, orbe.CanCollide, orbe.CanTouch, orbe.CanQuery, orbe.CastShadow = true, false, false, false, false
		local depart = origine + Vector3.new(alea:NextNumber(-0.9, 0.9), alea:NextNumber(0.25, 1.4), alea:NextNumber(-0.9, 0.9))
		orbe.Position = depart
		local gauche = Instance.new("Attachment")
		gauche.Position = Vector3.xAxis * -taille / 2
		gauche.Parent = orbe
		local droite = Instance.new("Attachment")
		droite.Position = Vector3.xAxis * taille / 2
		droite.Parent = orbe
		local trainee = Instance.new("Trail")
		trainee.Attachment0, trainee.Attachment1 = gauche, droite
		trainee.Color = ColorSequence.new(couleur)
		trainee.Transparency = NumberSequence.new(0.08, 1)
		trainee.FaceCamera = true
		trainee.Lifetime = 0.16
		trainee.LightEmission = 1
		trainee.Parent = orbe
		orbe.Parent = effet
		orbes[i] = {piece = orbe, depart = depart, decalage = Vector3.new(alea:NextNumber(-3, 3), alea:NextNumber(1.5, 4), alea:NextNumber(-3, 3))}
	end

	local ecoule = 0
	local duree = if boss then 0.65 else 0.45
	while ecoule < duree and racine:IsDescendantOf(workspace) do
		ecoule += RunService.RenderStepped:Wait()
		local t = math.min(ecoule / duree, 1)
		local arrivee = racine.Position + Vector3.yAxis * 0.65
		for _, orbe in orbes do
			orbe.piece.Position = orbe.depart:Lerp(arrivee, t * t) + orbe.decalage * (4 * t * (1 - t))
		end
	end
	effet:Destroy()
	effetsEnCours -= 1
	if racine:IsDescendantOf(workspace) then
		afficherSoin(racine, soins, boss, couleur)
	end
end)
