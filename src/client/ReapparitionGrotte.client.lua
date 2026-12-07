--!strict
-- Réapparition payante en grotte · SCRIPT CLIENT (05/12)
-- Mort pendant une expédition : le serveur (Grottes.server) pose l'attribut « OffreReapparition » (os.time de fin).
-- Panneau : « RÉAPPARAÎTRE ICI ·  49 » (produit Robux « Reapparition », RobuxAction) ou « RETOUR AU VILLAGE »
-- (remote ReapparitionGrotte), avec le compte à rebours. Sans choix : retour au village à la fin du temps.
-- Affichage seulement : le serveur valide tout (offre encore ouverte, grotte toujours là, joueur bien mort).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Offres = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("OffresRobux"))
local creer, coin, texte, T = UI.creer, UI.coin, UI.texte, UI.T

local joueur = Players.LocalPlayer
local def = Offres.produit("Reapparition")
local PRIX = if def then def.prix else 49

local gui = creer("ScreenGui", {Name = "ReapparitionGrotte", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30,
	Enabled = false, Parent = joueur:WaitForChild("PlayerGui")})
local toast = UI.toast(gui)

local voile = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(40, 0, 0), BackgroundTransparency = 0.55,
	BorderSizePixel = 0, Parent = gui})
local panneau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(440, 250),
	BackgroundColor3 = Color3.fromRGB(28, 18, 12), Parent = gui}, {coin(0.08)})
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
Gloire.cadreOr(panneau, 3)
local echelle = creer("UIScale", {Parent = panneau})
-- vitrine de l'offre (IconesOffres : même dessin que la fenêtre d'achat Roblox), à cheval sur le coin haut gauche
if def then
	require(script.Parent:WaitForChild("IconesOffres")).vitrine(panneau, def, {etiquette = false, props = {AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(18, 18), Size = UDim2.fromOffset(78, 78), ZIndex = 1}}) -- ZIndex bas : la gemme dessine dès 2
end

local titre = texte({Text = "TU ES TOMBÉ !", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 90, 70),
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.9, 0.2), Parent = panneau}, 36)
creer("UIStroke", {Thickness = 2.5, Color = Color3.new(0, 0, 0), Parent = titre})
texte({Text = "Reviens dans la grotte avec ton butin, ou rentre au village (tu perds la moitié du butin de l'expédition).",
	Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.fromScale(0.88, 0.17), Parent = panneau}, 15)

local boucles: {Tween} = {}
local acheter = UI.boutonPrincipal({AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.86, 0.22),
	BackgroundColor3 = T.Vert, Parent = panneau}, boucles)
acheter.definir("RÉAPPARAÎTRE ICI ·  " .. PRIX, T.Vert, true)

local village = creer("TextButton", {Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.74),
	Size = UDim2.fromScale(0.6, 0.13), BackgroundColor3 = Gloire.BOIS, Parent = panneau}, {coin(0.3)})
Gloire.bois(village)
Gloire.cadreOr(village, 1.5)
local texteVillage = texte({Text = "RETOUR AU VILLAGE", Font = Enum.Font.GothamBlack, TextColor3 = Gloire.SOUS_TITRE,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.7), Parent = village}, 16)
creer("UIStroke", {Thickness = 1.5, Color = Color3.new(0, 0, 0), Parent = texteVillage})
UI.reactif(village, 1.04)

local compte = texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(220, 200, 180), AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.89), Size = UDim2.fromScale(0.9, 0.09), Parent = panneau}, 13)

local remote = ReplicatedStorage:WaitForChild("ReapparitionGrotte", 60) :: RemoteEvent?
local action = ReplicatedStorage:WaitForChild("RobuxAction", 60) :: RemoteFunction?

local function ouvert(): boolean
	local fin = joueur:GetAttribute("OffreReapparition")
	return type(fin) == "number" and os.time() <= fin
end

local enCours = false
acheter.bouton.Activated:Connect(function()
	if enCours or not ouvert() or not action then return end
	enCours = true
	local ok, r = pcall(function()
		return (action :: RemoteFunction):InvokeServer({action = "acheter", cle = "Reapparition"})
	end)
	enCours = false
	if ok and type(r) == "table" and r.ok ~= true then
		toast(tostring(r.message or "Achat impossible"), false)
	end
end)
village.Activated:Connect(function()
	if remote and ouvert() then
		UI.jouer("clic")
		remote:FireServer("village")
	end
end)

local function majVisible()
	local doit = ouvert()
	if doit == gui.Enabled then return end
	gui.Enabled = doit
	Curseur.liberer("ReapparitionGrotte", doit)
	if doit then
		echelle.Scale = 0.6
		TweenService:Create(echelle, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		for _, t in boucles do t:Play() end
		UI.jouer("page")
	else
		for _, t in boucles do t:Pause() end
	end
end

joueur:GetAttributeChangedSignal("OffreReapparition"):Connect(majVisible)
while true do
	majVisible()
	if gui.Enabled then
		local fin = joueur:GetAttribute("OffreReapparition")
		local reste = if type(fin) == "number" then math.max(0, fin - os.time()) else 0
		compte.Text = string.format("Retour au village dans %d s", reste)
	end
	task.wait(0.25)
end
