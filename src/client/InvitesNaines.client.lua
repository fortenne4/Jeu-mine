-- Habille les invites d'interaction Roblox avec le bois et le laiton du HUD.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
local creer, coin, texte = UI.creer, UI.coin, UI.texte
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local ATTRIBUT_HABILLAGE = "InviteNaine"
local visibles: {[ProximityPrompt]: () -> ()} = {}

local function toucheAffichee(invite: ProximityPrompt, entree: Enum.ProximityPromptInputType): string
	if entree == Enum.ProximityPromptInputType.Touch then return "●" end
	if entree == Enum.ProximityPromptInputType.Gamepad then
		return (invite.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	local nom = UserInputService:GetStringForKeyCode(invite.KeyboardKeyCode)
	return if nom ~= "" then nom else invite.KeyboardKeyCode.Name
end

local function cacher(invite: ProximityPrompt)
	local nettoyer = visibles[invite]
	if nettoyer then
		visibles[invite] = nil
		nettoyer()
	end
end

local function montrer(invite: ProximityPrompt, entree: Enum.ProximityPromptInputType)
	if not invite:GetAttribute(ATTRIBUT_HABILLAGE) or invite.Style ~= Enum.ProximityPromptStyle.Custom then return end
	local support = invite.Parent
	local cible = if support and support:IsA("Model") then support.PrimaryPart else support
	if not cible or not (cible:IsA("BasePart") or cible:IsA("Attachment")) then return end
	cacher(invite)

	local largeur, hauteur = 220, 54
	local bulle = creer("BillboardGui", {Name = "InviteNaine", Adornee = cible, AlwaysOnTop = true, LightInfluence = 0,
		ResetOnSpawn = false, Size = UDim2.fromOffset(largeur, hauteur), ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
	local carte = creer("Frame", {Name = "Carte", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4),
		BackgroundColor3 = Gloire.BOIS, Parent = bulle}, {coin(0.24)})
	Gloire.bois(carte)
	Gloire.cadreOr(carte, 2.5)
	local ecusson = creer("Frame", {Position = UDim2.new(0, 8, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(36, 36), Parent = carte}, {coin(0.25), UI.trait(Gloire.OR_SOMBRE, 1.5)})
	Gloire.fondOr(ecusson)
	local touche = texte({Name = "Touche", AutoLocalize = false, Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.07, 0.07),
		Font = Enum.Font.GothamBlack, TextColor3 = Gloire.BOIS_SOMBRE, Parent = ecusson}, 20)
	local action = texte({Name = "Action", TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold,
		TextColor3 = UI.T.Parchemin, Parent = carte}, 17)
	local objet = texte({Name = "Objet", TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium,
		TextColor3 = Gloire.OR_CLAIR, Position = UDim2.fromOffset(52, 28), Size = UDim2.new(1, -61, 0, 13), Parent = carte}, 12)
	local piste = creer("Frame", {Name = "PisteMaintien", Position = UDim2.new(0, 52, 1, -7), Size = UDim2.new(1, -64, 0, 3),
		BackgroundColor3 = Gloire.BOIS_SOMBRE, Parent = carte}, {coin(0.5)})
	local progression = creer("Frame", {Name = "Maintien", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Gloire.OR_CLAIR,
		Parent = piste}, {coin(0.5)})
	local connexions: {RBXScriptConnection} = {}
	local animation: Tween? = nil
	local entreePointeur: InputObject? = nil

	local function mettreAJour()
		bulle.SizeOffset = Vector2.new(invite.UIOffset.X / largeur, invite.UIOffset.Y / hauteur)
		touche.Text = toucheAffichee(invite, entree)
		action.Text, objet.Text = invite.ActionText, invite.ObjectText
		action.AutoLocalize, objet.AutoLocalize = invite.AutoLocalize, invite.AutoLocalize
		action.RootLocalizationTable, objet.RootLocalizationTable = invite.RootLocalizationTable, invite.RootLocalizationTable
		objet.Visible = invite.ObjectText ~= ""
		action.Position = UDim2.fromOffset(52, if objet.Visible then 6 else 13)
		action.Size = UDim2.new(1, -61, 0, if objet.Visible then 21 else 25)
		piste.Visible = invite.HoldDuration > 0
	end
	mettreAJour()
	for _, propriete in {"ActionText", "ObjectText", "UIOffset", "KeyboardKeyCode", "GamepadKeyCode", "HoldDuration"} do
		table.insert(connexions, invite:GetPropertyChangedSignal(propriete):Connect(mettreAJour))
	end
	local function finirMaintien()
		if animation then animation:Cancel(); animation = nil end
		progression.Size = UDim2.fromScale(0, 1)
	end
	table.insert(connexions, invite.PromptButtonHoldBegan:Connect(function()
		finirMaintien()
		if invite.HoldDuration <= 0 then return end
		animation = TweenService:Create(progression, TweenInfo.new(invite.HoldDuration, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1, 1)})
		animation:Play()
	end))
	table.insert(connexions, invite.PromptButtonHoldEnded:Connect(finirMaintien))

	if entree == Enum.ProximityPromptInputType.Touch or invite.ClickablePrompt then
		local bouton = creer("TextButton", {Name = "Interaction", Text = "", BackgroundTransparency = 1,
			AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = carte})
		bulle.Active = true
		bouton.InputBegan:Connect(function(input)
			if not entreePointeur and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				entreePointeur = input
				invite:InputHoldBegin()
			end
		end)
		table.insert(connexions, UserInputService.InputEnded:Connect(function(input)
			if input == entreePointeur then
				entreePointeur = nil
				invite:InputHoldEnd()
			end
		end))
	end
	table.insert(connexions, invite.Destroying:Connect(function() cacher(invite) end))
	visibles[invite] = function()
		for _, connexion in connexions do connexion:Disconnect() end
		if entreePointeur and invite.Parent then invite:InputHoldEnd() end
		finirMaintien()
		bulle:Destroy()
	end
	bulle.Parent = playerGui
end

local function adopter(instance: Instance)
	if not instance:IsA("ProximityPrompt") or instance.Style ~= Enum.ProximityPromptStyle.Default then return end
	-- La boutique et les bancs gèrent déjà eux-mêmes leur dessin et leurs interactions.
	if instance.Name == "AsseoirBanc" or instance:GetAttribute("Theme") == "Boutique" then return end
	instance:SetAttribute(ATTRIBUT_HABILLAGE, true)
	instance.Style = Enum.ProximityPromptStyle.Custom
end

ProximityPromptService.PromptShown:Connect(montrer)
ProximityPromptService.PromptHidden:Connect(cacher)
workspace.DescendantAdded:Connect(adopter)
for _, instance in workspace:GetDescendants() do adopter(instance) end
