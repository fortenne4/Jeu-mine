--!strict
-- Bouton « REMONTER » de la mine privée · SCRIPT CLIENT.
-- Apparaît à droite de l'écran dès que le joueur est descendu sous le sol de la galerie dans sa mine privée
-- (attribut joueur « ProfondeurMine », tenu par RemonterMine.server) et affiche la profondeur.
-- Un clic demande au serveur de remonter tout en haut de la mine (point d'apparition).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local creer, coin, trait, texte, T = UI.creer, UI.coin, UI.trait, UI.texte, UI.T

local joueur = Players.LocalPlayer
local evenement = ReplicatedStorage:WaitForChild("RemonterMine") :: RemoteEvent

local OMBRE = Color3.fromRGB(16, 8, 4)
-- 06/12 : plus haut, juste sous le suivi des quêtes (sinon à 42 % de la hauteur) ; l'annonce du boss se range dessous
local HORS_ECRAN = UDim2.new(1, 220, 0.42, 0)
local EN_PLACE = UDim2.new(1, -16, 0.42, 0)

-- 11/12 : au doigt, petit rond avec la flèche et son nom dessous (la profondeur est déjà dans le bandeau des couches)
local TELEPHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch

local gui = creer("ScreenGui", {Name = "RemonterMine", ResetOnSpawn = false, DisplayOrder = 7})
gui:SetAttribute("TailleLibre", TELEPHONE) -- AdaptationTelephone : taille gérée ici
gui.Parent = joueur:WaitForChild("PlayerGui")

local bouton = creer("TextButton", {Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = HORS_ECRAN,
	Size = UDim2.fromOffset(190, 62), BackgroundColor3 = T.Bois, Visible = false, Parent = gui},
	{coin(0.2), UI.degrade(T.CarteClaire, T.BoisSombre, 90)})
-- style « Gloire des mineurs » : cadre doré biseauté, médaillon doré, cristal en coin (StyleGloire)
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
Gloire.cadreOr(bouton, 3)
Gloire.cristal(bouton, UDim2.new(1, -8, 0, 8), 9)
UI.reactif(bouton, 1.05)

-- pastille ronde avec une flèche vers le haut (dessinée en blocs)
local pastille = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(44, 44),
	BackgroundColor3 = T.Or, Parent = bouton}, {coin(1), UI.degrade(Color3.fromRGB(255, 236, 170), T.OrFonce, 90)})
Gloire.cadreOr(pastille, 2)
local fleche = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, Parent = pastille})
-- 10/12 : vraie flèche pleine (pointe triangulaire + tige) qui sort d'un trou de mine, au lieu de 3 traits (on y voyait
-- un bonhomme qui lève les bras)
local trou = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.fromOffset(28, 8),
	BackgroundColor3 = Color3.fromRGB(40, 24, 14), BorderSizePixel = 0, Parent = fleche}, {coin(1)})
creer("UIStroke", {Color = Color3.fromRGB(120, 78, 40), Thickness = 1.5, Parent = trou})
local tige = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.fromOffset(10, 14),
	BackgroundColor3 = OMBRE, BorderSizePixel = 0, Parent = fleche})
creer("UIStroke", {Color = Color3.fromRGB(255, 244, 200), Thickness = 1, Transparency = 0.3, Parent = tige})
-- pointe : carré tourné de 45°, dont on ne garde que la moitié haute (triangle)
local cache = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(26, 14),
	BackgroundTransparency = 1, ClipsDescendants = true, Parent = fleche})
creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(19, 19),
	Rotation = 45, BackgroundColor3 = OMBRE, BorderSizePixel = 0, Parent = cache})
-- traits de vitesse de chaque côté de la tige
for _, sens in {-1, 1} do
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, sens * 11, 1, -12), Size = UDim2.fromOffset(3, 8),
		BackgroundColor3 = OMBRE, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = fleche}, {coin(1)})
end

local titre = texte({Text = "[H] REMONTER", Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(62, 9), Size = UDim2.fromOffset(122, 24), Parent = bouton}, 22)
UI.dore(titre, 2)
local sousTitre = texte({Text = "Profondeur 0 m", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin,
	TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(63, 36), Size = UDim2.fromOffset(120, 16), Parent = bouton}, 15)
creer("UIStroke", {Thickness = 1.5, Color = OMBRE, Parent = sousTitre})
if TELEPHONE then
	bouton.Size = UDim2.fromOffset(48, 48);
	(bouton:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0.5, 0)
	pastille.AnchorPoint, pastille.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	titre.AnchorPoint, titre.Position, titre.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 2), UDim2.fromOffset(74, 13)
	titre.TextXAlignment = Enum.TextXAlignment.Center
	sousTitre.Visible = false
end

-- touche affichée selon l'appareil : H au clavier, Y à la manette, rien au tactile
local function majTouche()
	local t = UserInputService:GetLastInputType()
	titre.Text = if string.sub(t.Name, 1, 7) == "Gamepad" then "[Y] REMONTER"
		elseif t == Enum.UserInputType.Touch or (UserInputService.PreferredInput == Enum.PreferredInput.Touch) then "REMONTER"
		else "[H] REMONTER"
end
UserInputService.LastInputTypeChanged:Connect(majTouche)
majTouche()

-- ===== Place : sous le suivi des quêtes quand il est affiché =====
local function placer()
	local pg = joueur:FindFirstChildOfClass("PlayerGui")
	local suivi = pg and pg:FindFirstChild("SuiviQuetes")
	local panneau = suivi and suivi:IsA("ScreenGui") and suivi.Enabled and suivi:FindFirstChild("Panneau")
	if panneau and panneau:IsA("GuiObject") and panneau.Visible and panneau.AbsoluteSize.Y > 0 then
		-- même repère (ni l'un ni l'autre n'ignore la barre du haut) ; ancre du bouton au milieu de sa hauteur
		local y = panneau.AbsolutePosition.Y + panneau.AbsoluteSize.Y + 14 + bouton.AbsoluteSize.Y / 2
		EN_PLACE = UDim2.new(1, -16, 0, y)
		HORS_ECRAN = UDim2.new(1, 220, 0, y)
	else
		EN_PLACE = UDim2.new(1, -16, 0.42, 0)
		HORS_ECRAN = UDim2.new(1, 220, 0.42, 0)
	end
end

-- ===== Apparition / disparition =====
local visible = false
local function montrer(oui: boolean)
	if oui == visible then return end
	visible = oui
	placer()
	if oui then
		bouton.Visible = true
		bouton.Position = HORS_ECRAN
		TweenService:Create(bouton, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = EN_PLACE}):Play()
	else
		local t = TweenService:Create(bouton, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = HORS_ECRAN})
		t.Completed:Once(function()
			if not visible then bouton.Visible = false end
		end)
		t:Play()
	end
end

local function maj()
	local p = joueur:GetAttribute("ProfondeurMine")
	if type(p) == "number" then
		sousTitre.Text = string.format("Profondeur %d m", p)
		montrer(true)
	else
		montrer(false)
	end
end
joueur:GetAttributeChangedSignal("ProfondeurMine"):Connect(maj)
maj()

-- le suivi des quêtes s'ouvre, se replie ou change de taille : le bouton le suit
task.spawn(function()
	while true do
		task.wait(0.5)
		if visible then
			local avant = EN_PLACE
			placer()
			if EN_PLACE ~= avant then
				TweenService:Create(bouton, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {Position = EN_PLACE}):Play()
			end
		end
	end
end)

-- la flèche monte et descend doucement pour attirer l'œil
task.spawn(function()
	while true do
		if visible then
			TweenService:Create(fleche, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{Position = UDim2.fromScale(0.5, 0.42)}):Play()
			task.wait(0.5)
			TweenService:Create(fleche, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{Position = UDim2.fromScale(0.5, 0.5)}):Play()
			task.wait(0.5)
		else
			task.wait(0.3)
		end
	end
end)

local occupe = false
local function remonter()
	if occupe or not visible then return end
	occupe = true
	UI.jouer("clic", 1.1)
	UI.pop(bouton, 0.9)
	evenement:FireServer()
	task.delay(2, function() occupe = false end)
end
bouton.Activated:Connect(remonter)
-- touche H : en 1re personne la souris est bloquée au centre (Alt la libère), la touche évite d'avoir à cliquer.
-- Manette : Y (la boussole des feux follets, aussi sur Y, ne sert que dans les grottes, jamais dans la mine privée).
UserInputService.InputBegan:Connect(function(input, traite)
	if not traite and (input.KeyCode == Enum.KeyCode.H or input.KeyCode == Enum.KeyCode.ButtonY) then remonter() end
end)
