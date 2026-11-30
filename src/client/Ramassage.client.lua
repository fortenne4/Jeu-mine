--!strict
-- Ramassage et trouvailles rares · SCRIPT CLIENT.
--   * « +1 Rubis · ÉPIQUE » qui monte près du viseur, à la couleur de la rareté (RemoteEvent « MineraiRecu », envoyé par
--     Donnees.ajouterMinerai quand un minerai miné arrive au sac) ; à partir d'Épique, petit carillon, et à partir de
--     Légendaire, un éclair doré sur les bords de l'écran ;
--   * « FILON DORÉ ! ×2 » quand on casse un nœud doré (ComboMinage « dore », PiocheBraise.server) ;
--   * annonce à tout le serveur quand quelqu'un trouve un minerai Mythique ou Divin (RemoteEvent « TrouvailleRare ») :
--     bandeau en haut de l'écran et message dans le chat.
-- Couleurs et rangs : Partage › PrixMinerais.rarete.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local Forge = require(Partage:WaitForChild("Forge"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))

local joueur = Players.LocalPlayer
local OMBRE = Color3.fromRGB(16, 8, 4)

local gui = Instance.new("ScreenGui")
gui.Name = "Ramassage"
gui.ResetOnSpawn = false
gui.DisplayOrder = 7
gui.IgnoreGuiInset = true
gui.Parent = joueur:WaitForChild("PlayerGui")

local function nomMinerai(id: string): string
	local m = Forge.MINERAIS[id]
	return if m then m.nom else id
end

local function etiquette(props: {[string]: any}, taille: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for k, v in props do
		(l :: any)[k] = v
	end
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = taille
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Thickness = 2.5
	s.Color = OMBRE
	s.Parent = l
	l.Parent = gui
	return l
end

-- ===== Sons (Pro Sound Effects offerts par Roblox) =====
local CARILLONS = {
	[4] = {{9126073026, 0.25, 1.1}}, -- Épique : ding
	[5] = {{9119448154, 0.3, 1.1}, {9126073026, 0.3, 1.2, 0.08}}, -- Légendaire : clochettes + ding
	[6] = {{9114369623, 0.35, 1}, {9119448154, 0.3, 1.2, 0.06}, {9126073026, 0.3, 1.3, 0.14}}, -- Mythique
	[7] = {{9114369623, 0.4, 0.9}, {9119448154, 0.35, 1.1, 0.06}, {9126073026, 0.35, 1.4, 0.14}, {9126073026, 0.3, 1.7, 0.24}}, -- Divin
}
local DORE = {{9119448154, 0.35, 1.25}, {1169755927, 0.35, 1.1, 0.06}, {1169755927, 0.3, 1.3, 0.14}, {9126073026, 0.3, 1.5, 0.22}}

local function jouer(couches: {{number}}, retard: number)
	for _, c in couches do
		task.delay(retard + (c[4] or 0), function()
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. c[1]
			s.Volume = c[2]
			s.PlaybackSpeed = c[3]
			s.Parent = SoundService
			SoundService:PlayLocalSound(s)
			task.delay(4, function() s:Destroy() end)
		end)
	end
end

-- ===== Éclair sur les bords de l'écran (Légendaire et plus, filon doré) =====
-- dégradé radial simulé : quatre bandes qui s'estompent vers le centre
local bandes: {Frame} = {}
for _, d in {{UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.12), 90}, {UDim2.fromScale(0, 0.88), UDim2.fromScale(1, 0.12), 270},
	{UDim2.fromScale(0, 0), UDim2.fromScale(0.08, 1), 0}, {UDim2.fromScale(0.92, 0), UDim2.fromScale(0.08, 1), 180}} do
	local f = Instance.new("Frame")
	f.Position, f.Size = d[1] :: UDim2, d[2] :: UDim2
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	f.Parent = gui
	local g = Instance.new("UIGradient")
	g.Rotation = d[3] :: number
	g.Transparency = NumberSequence.new(0, 1)
	g.Parent = f
	table.insert(bandes, f)
end
local function eclair(couleur: Color3)
	for _, f in bandes do
		f.BackgroundColor3 = couleur
		f.BackgroundTransparency = 0.25
		TweenService:Create(f, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1}):Play()
	end
end

-- ===== « +1 Rubis · ÉPIQUE » =====
local enVol = 0 -- messages affichés en même temps (empilés)
local function ramasse(id: string, n: number)
	local nomRarete, rang, couleur = PrixMinerais.rarete(id)
	local texte = string.format("+%d %s", n, nomMinerai(id))
	if rang >= 2 then
		texte ..= "  ·  " .. StyleNain.majuscules(nomRarete)
	end
	local cran = enVol % 4
	enVol += 1
	local l = etiquette({Text = texte, TextColor3 = couleur, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.58, -cran * 30), Size = UDim2.fromOffset(420, 30 + rang * 2)}, 18 + rang * 2)
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.6
	echelle.Parent = l
	TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	TweenService:Create(l, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{Position = UDim2.new(0.5, 0, 0.58, -cran * 30 - 50)}):Play()
	task.delay(0.9, function()
		TweenService:Create(l, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
		local s = l:FindFirstChildOfClass("UIStroke")
		if s then TweenService:Create(s, TweenInfo.new(0.5), {Transparency = 1}):Play() end
	end)
	task.delay(1.5, function()
		l:Destroy()
		enVol = math.max(0, enVol - 1)
	end)
	if CARILLONS[rang] then jouer(CARILLONS[rang], 0.15) end
	if rang >= 5 then eclair(couleur) end
end

local mineraiRecu = ReplicatedStorage:WaitForChild("MineraiRecu") :: RemoteEvent
mineraiRecu.OnClientEvent:Connect(function(id: any, n: any)
	if type(id) == "string" and type(n) == "number" and n >= 1 then
		ramasse(id, math.floor(n))
	end
end)

-- ===== Filon doré =====
local OR = Color3.fromRGB(255, 206, 72)
local combo = ReplicatedStorage:WaitForChild("ComboMinage") :: RemoteEvent
combo.OnClientEvent:Connect(function(genre: any)
	if genre ~= "dore" then return end
	local l = etiquette({Text = "FILON DORÉ !  ×2", TextColor3 = OR, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(520, 54), Font = Enum.Font.Fantasy}, 46)
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.4
	echelle.Parent = l
	TweenService:Create(echelle, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	jouer(DORE, 0)
	eclair(OR)
	task.delay(1.6, function()
		TweenService:Create(l, TweenInfo.new(0.4), {TextTransparency = 1}):Play()
		task.delay(0.45, function() l:Destroy() end)
	end)
end)

-- ===== Annonce à tout le serveur (Mythique, Divin) =====
local bandeau = etiquette({Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 150),
	Size = UDim2.fromOffset(760, 34), Visible = false}, 26)
local jeton = 0
local trouvaille = ReplicatedStorage:WaitForChild("TrouvailleRare") :: RemoteEvent
trouvaille.OnClientEvent:Connect(function(nom: any, id: any, profondeur: any)
	if type(nom) ~= "string" or type(id) ~= "string" then return end
	local nomRarete, rang, couleur = PrixMinerais.rarete(id)
	local ou = if type(profondeur) == "number" then string.format(" à −%d m", profondeur) else ""
	local texte = string.format("%s a trouvé un minerai %s : %s%s !", nom, nomRarete, StyleNain.majuscules(nomMinerai(id)), ou)
	bandeau.Text = texte
	bandeau.TextColor3 = couleur
	bandeau.Visible = true
	jeton += 1
	local j = jeton
	if nom ~= joueur.DisplayName then
		jouer(CARILLONS[math.min(rang, 7)] or CARILLONS[6], 0)
	end
	task.delay(5, function()
		if j == jeton then bandeau.Visible = false end
	end)
	pcall(function()
		local canaux = TextChatService:FindFirstChild("TextChannels")
		local general = canaux and canaux:FindFirstChild("RBXGeneral")
		if general and general:IsA("TextChannel") then
			local hex = couleur:ToHex()
			general:DisplaySystemMessage(string.format('<font color="#%s">⛏ %s</font>', hex, texte))
		end
	end)
end)
