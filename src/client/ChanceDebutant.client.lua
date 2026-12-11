-- Chance du débutant · SCRIPT CLIENT (10/12). Ce que voit le mineur :
--   * jalon de profondeur atteint pour la première fois (JalonMine, RemonterMine.server) : bannière « −25 m ! » ;
--   * à la première entrée dans sa mine pendant ses 30 premières minutes (attribut « ChanceDebutant ») :
--     bannière « CHANCE DU DÉBUTANT ! ».
-- Tout est fabriqué ici (rien n'est répliqué) ; sons de Partage › SonsMinage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local joueur = Players.LocalPlayer
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local SonsMinage = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("SonsMinage"))

local OR = Color3.fromRGB(255, 200, 60)
local BLANC = Color3.new(1, 1, 1)
local OMBRE = Color3.fromRGB(36, 18, 8)

local dossier = Instance.new("Folder")
dossier.Name = "EffetsChance"
dossier.Parent = workspace

local function ancre(position: Vector3, duree: number): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Position = position
	p.Parent = dossier
	Debris:AddItem(p, duree)
	return p
end

local function jouer(position: Vector3, recette: {{any}})
	for _, c in recette do
		task.delay(tonumber(c[4]) or 0, function()
			local s = Instance.new("Sound")
			s.SoundId, s.Volume, s.PlaybackSpeed, s.RollOffMaxDistance = c[1], c[2], c[3], 90
			s.Parent = ancre(position, 4)
			s:Play()
		end)
	end
end


-- ================= Bannière (jalons, chance du débutant) =================
local gui = Instance.new("ScreenGui")
gui.Name = "JalonsMine"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.Parent = joueur:WaitForChild("PlayerGui")
local cadre = Instance.new("Frame")
cadre.AnchorPoint = Vector2.new(0.5, 0.5)
cadre.Position = UDim2.fromScale(0.5, 0.4)
cadre.Size = UDim2.new(0.9, 0, 0, 130)
cadre.BackgroundTransparency = 1
cadre.Visible = false
cadre.Parent = gui
local limite = Instance.new("UISizeConstraint")
limite.MaxSize = Vector2.new(620, 130)
limite.Parent = cadre
local echelleCadre = Instance.new("UIScale")
echelleCadre.Parent = cadre
local grand = UI.texte({Font = Enum.Font.FredokaOne, Size = UDim2.fromScale(1, 0.68), Parent = cadre}, 84)
local traitGrand = Instance.new("UIStroke")
traitGrand.Thickness = 4
traitGrand.Color = OMBRE
traitGrand.Parent = grand
local petit = UI.texte({Font = Enum.Font.GothamBlack, TextColor3 = OR, Position = UDim2.fromScale(0, 0.68), Size = UDim2.fromScale(1, 0.32),
	Parent = cadre}, 30)
local traitPetit = Instance.new("UIStroke")
traitPetit.Thickness = 2.5
traitPetit.Color = OMBRE
traitPetit.Parent = petit

local jeton = 0
local function banniere(titre: string, sous: string, couleur: Color3)
	jeton += 1
	local moi = jeton
	grand.Text, grand.TextColor3, petit.Text = titre, couleur, sous
	grand.TextTransparency, petit.TextTransparency, traitGrand.Transparency, traitPetit.Transparency = 0, 0, 0, 0
	cadre.Visible = true
	cadre.Rotation = -6
	echelleCadre.Scale = 0.3
	TweenService:Create(echelleCadre, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	TweenService:Create(cadre, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {Rotation = 0}):Play()
	UI.jouer("succes")
	local camera = workspace.CurrentCamera
	if camera then jouer(camera.CFrame.Position, SonsMinage.recette(SonsMinage.GEODE)) end
	task.delay(3, function()
		if moi ~= jeton then return end
		local info = TweenInfo.new(0.5)
		for _, o in {grand, petit} do TweenService:Create(o, info, {TextTransparency = 1}):Play() end
		for _, o in {traitGrand, traitPetit} do TweenService:Create(o, info, {Transparency = 1}):Play() end
		task.delay(0.55, function()
			if moi == jeton then cadre.Visible = false end
		end)
	end)
end

local COULEURS_JALONS = {[10] = Color3.fromRGB(110, 235, 120), [25] = Color3.fromRGB(90, 210, 255), [50] = Color3.fromRGB(255, 170, 40)}
ReplicatedStorage:WaitForChild("JalonMine").OnClientEvent:Connect(function(metres: any, pieces: any)
	if type(metres) ~= "number" then return end
	banniere(string.format("−%d m !", metres), "PREMIÈRE FOIS ! +" .. tostring(tonumber(pieces) or 0) .. " pièces",
		COULEURS_JALONS[metres] or OR)
end)

-- Chance du débutant : annoncée une fois, à la première entrée dans sa mine de la session (pas pendant les étapes du
-- tuto qui se passent dans la mine : le guidage reste seul à l'écran)
local annonceFaite = false
local ETAPES_MINE = {intro = true, minage = true, reminer = true}
joueur:GetAttributeChangedSignal("CoucheMine"):Connect(function()
	local reste = joueur:GetAttribute("ChanceDebutant")
	if annonceFaite or type(joueur:GetAttribute("CoucheMine")) ~= "number" or type(reste) ~= "number"
		or ETAPES_MINE[joueur:GetAttribute("TutoEtape")] then return end
	annonceFaite = true
	task.delay(1.5, banniere, "CHANCE DU DÉBUTANT !", "Plus de filons dorés pendant " .. reste .. " min", OR)
end)
