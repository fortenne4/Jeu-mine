--!strict
-- Gaspard appelle le joueur à la première vente du tuto · CLIENT (12/12)
-- Entonnoir du 11/12 : 6 joueurs sur 22 revenaient de la mine sans jamais vendre (le quai de la gare était à ≈ 115 pas
-- du comptoir). Le retour dépose maintenant sur la place, à une quinzaine de pas de Gaspard (VoyageTuto). À l'arrivée
-- (étape « retour » → « vente »), Gaspard l'appelle : bulle au-dessus de sa tête et petit son. Le joueur va lui-même au
-- comptoir (E) : rien ne s'ouvre tout seul. Un rappel si, 12 s plus tard, il ne s'est toujours pas approché.
-- Rien à dessiner en dehors de ce moment : une bulle à la fois, détruite après quelques secondes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local UI = require(script.Parent:WaitForChild("InterfaceMine"))

local APPEL = "Hé, mineur ! Montre-moi ce que tu as trouvé !"
local RAPPEL = "Par ici ! Je t'achète tout !"
local DUREE = 5 -- secondes d'affichage d'une bulle
local DELAI_APPEL = 1.2 -- après le fondu du retour
local DELAI_RAPPEL = 12
local PRES = 13 -- studs : assez près du comptoir, plus besoin d'appeler

local CREME = Color3.fromRGB(250, 240, 214)
local ENCRE = Color3.fromRGB(58, 38, 24)
local BORD = Color3.fromRGB(150, 58, 46) -- rouge du comptoir des minerais

-- Tête (ou racine) du modèle de Gaspard, et sa position publiée par le serveur (Guide.server › TutoCibles)
local function gaspard(): (BasePart?, Vector3?)
	local cibles = ReplicatedStorage:FindFirstChild("TutoCibles")
	local pos = cibles and cibles:GetAttribute("Gaspard")
	if typeof(pos) ~= "Vector3" then return nil, nil end
	local carte = workspace:FindFirstChild("Carte")
	local village = carte and carte:FindFirstChild("Village")
	if village then
		for _, d in village:GetDescendants() do
			if d:IsA("Model") and d:GetAttribute("Service") == "Vente" then
				local tete = d:FindFirstChild("Tete", true) or d:FindFirstChild("Head", true)
				if tete and tete:IsA("BasePart") then return tete, pos end
				local racine = d:FindFirstChild("HumanoidRootPart")
				if racine and racine:IsA("BasePart") then return racine, pos end
			end
		end
	end
	return nil, pos
end

local bulleActuelle: BillboardGui? = nil
local ancreActuelle: BasePart? = nil

local function effacer()
	local b, a = bulleActuelle, ancreActuelle
	bulleActuelle, ancreActuelle = nil, nil
	if b then
		local cadre = b:FindFirstChild("Cadre")
		if cadre and cadre:IsA("CanvasGroup") then
			TweenService:Create(cadre, TweenInfo.new(0.3), {GroupTransparency = 1}):Play()
		end
		task.delay(0.35, function() b:Destroy() end)
	end
	if a then task.delay(0.35, function() a:Destroy() end) end
end

local function bulle(texte: string)
	effacer()
	local partie, pos = gaspard()
	if not pos then return end
	local ancre: BasePart
	local hauteur = 2.4
	if partie then
		ancre = partie
		if partie.Name == "HumanoidRootPart" then hauteur = 4.6 end
	else
		-- modèle pas encore chargé chez ce joueur (streaming) : point invisible à sa position
		local p = Instance.new("Part")
		p.Name = "AncreAppelGaspard"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency, p.Size, p.Position = 1, Vector3.one * 0.2, pos
		p.Parent = workspace
		ancre, ancreActuelle, hauteur = p, p, 4.6
	end
	local b = Instance.new("BillboardGui")
	b.Name = "AppelGaspard"
	b.Adornee = ancre
	b.Size = UDim2.fromOffset(260, 84)
	b.StudsOffsetWorldSpace = Vector3.new(0, hauteur, 0)
	b.AlwaysOnTop = true
	b.MaxDistance = 120
	b.ResetOnSpawn = false
	local cadre = Instance.new("CanvasGroup")
	cadre.Name = "Cadre"
	cadre.BackgroundTransparency = 1
	cadre.Size = UDim2.fromScale(1, 1)
	cadre.GroupTransparency = 1
	cadre.Parent = b
	local fond = Instance.new("Frame")
	fond.BackgroundColor3 = CREME
	fond.Size = UDim2.new(1, 0, 1, -14)
	fond.Parent = cadre
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 14)
	coin.Parent = fond
	local trait = Instance.new("UIStroke")
	trait.Color, trait.Thickness, trait.ApplyStrokeMode = BORD, 3, Enum.ApplyStrokeMode.Border
	trait.Parent = fond
	local marge = Instance.new("UIPadding")
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	marge.Parent = fond
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBold
	t.Text = texte
	t.TextColor3 = ENCRE
	t.TextScaled = true
	t.TextWrapped = true
	t.Parent = fond
	local limite = Instance.new("UITextSizeConstraint")
	limite.MaxTextSize = 22
	limite.Parent = t
	-- pointe de la bulle, vers Gaspard
	local pointe = Instance.new("Frame")
	pointe.AnchorPoint = Vector2.new(0.5, 0.5)
	pointe.Position = UDim2.new(0.5, 0, 1, -15)
	pointe.Size = UDim2.fromOffset(16, 16)
	pointe.Rotation = 45
	pointe.BackgroundColor3 = CREME
	pointe.BorderSizePixel = 0
	pointe.ZIndex = 0
	pointe.Parent = cadre
	local traitPointe = trait:Clone()
	traitPointe.Parent = pointe
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.4
	echelle.Parent = cadre
	b.Parent = joueur:WaitForChild("PlayerGui")
	bulleActuelle = b
	UI.jouer("message")
	TweenService:Create(cadre, TweenInfo.new(0.2), {GroupTransparency = 0}):Play()
	TweenService:Create(echelle, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	task.delay(DUREE, function()
		if bulleActuelle == b then effacer() end
	end)
end

local function enVente(): boolean
	return joueur:GetAttribute("TutoEtape") == "vente"
end

local function loinDeGaspard(): boolean
	local cibles = ReplicatedStorage:FindFirstChild("TutoCibles")
	local pos = cibles and cibles:GetAttribute("Gaspard")
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if typeof(pos) ~= "Vector3" or not racine or not racine:IsA("BasePart") then return false end
	return (racine.Position - pos).Magnitude > PRES
end

local etapePrecedente = joueur:GetAttribute("TutoEtape")
joueur:GetAttributeChangedSignal("TutoEtape"):Connect(function()
	local avant = etapePrecedente
	etapePrecedente = joueur:GetAttribute("TutoEtape")
	if not enVente() then
		effacer() -- vendu (ou étape changée) : la bulle part
		return
	end
	if avant ~= "retour" then return end -- seulement en revenant de la mine avec les minerais du tuto
	task.wait(DELAI_APPEL)
	if not enVente() or not loinDeGaspard() then return end
	bulle(APPEL)
	task.wait(DELAI_RAPPEL)
	if enVente() and loinDeGaspard() then bulle(RAPPEL) end
end)
