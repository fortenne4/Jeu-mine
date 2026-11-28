-- Récompense quotidienne et boosts · SCRIPT CLIENT (refonte de l'économie, phase 3a)
-- Serveur : Quotidien.server.lua (« Quotidien », « QuotidienReclamer ») et Boosts.lua (attributs « BoostVente », « BoostVenteFin »).
-- * fenêtre « Récompense du jour » à la connexion quand une récompense attend : calendrier de 7 jours (déjà pris,
--   aujourd'hui en or, à venir), bouton « Récupérer », célébration ;
-- * bouton « Cadeau du jour » en haut à gauche tant qu'elle n'est pas prise ;
-- * pastille « VENTE ×2 · 9:41 » pendant un boost.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur")) -- libère la souris (caméra verrouillée) tant que la fenêtre est ouverte
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Retention"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function texte(props: {[string]: any}): TextLabel
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = props.TextSize or 22})})
end

-- ================= Fenêtre =================
local voile = creer("Frame", {Name = "Voile", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Voile, BackgroundTransparency = 0.45,
	Visible = false, ZIndex = 1, Parent = gui})
local fenetre = creer("Frame", {Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.62, 0.5), BackgroundColor3 = T.BoisSombre, ZIndex = 2, Parent = voile},
	{coin(0.04), trait(T.Or, 3), creer("UISizeConstraint", {MinSize = Vector2.new(340, 250), MaxSize = Vector2.new(860, 430)}),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(T.Bois, T.BoisSombre)})})
texte({Text = "RÉCOMPENSE DU JOUR", TextColor3 = T.Or, TextSize = 34, Position = UDim2.fromScale(0.05, 0.04), Size = UDim2.fromScale(0.9, 0.13), ZIndex = 3, Parent = fenetre})
local sousTitre = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 18, Position = UDim2.fromScale(0.05, 0.17), Size = UDim2.fromScale(0.9, 0.08),
	ZIndex = 3, Parent = fenetre})
local fermer = creer("TextButton", {Text = "X", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = T.Parchemin, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.985, 0.03), Size = UDim2.fromScale(0.06, 0.12), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundColor3 = T.Rouge, ZIndex = 4, Parent = fenetre}, {coin(0.3), trait(Color3.new(0, 0, 0), 2, 0.3)})
local rangee = creer("Frame", {Position = UDim2.fromScale(0.04, 0.3), Size = UDim2.fromScale(0.92, 0.42), BackgroundTransparency = 1, ZIndex = 3, Parent = fenetre},
	{creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.012, 0), SortOrder = Enum.SortOrder.LayoutOrder})})
local cases = {}
for jour = 1, 7 do
	local c = creer("Frame", {Name = "Jour" .. jour, LayoutOrder = jour, Size = UDim2.fromScale(0.13, 1), BackgroundColor3 = T.Carte, ZIndex = 3, Parent = rangee},
		{coin(0.12)})
	local s = trait(T.FerSombre, 2)
	s.Parent = c
	local titre = texte({Text = "JOUR " .. jour, TextSize = 16, Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.18), ZIndex = 4, Parent = c})
	local icone = texte({Text = if jour == 7 then "🎁" else "◉", TextColor3 = T.Or, TextSize = 40, Position = UDim2.fromScale(0.1, 0.24), Size = UDim2.fromScale(0.8, 0.32),
		ZIndex = 4, Parent = c})
	local montant = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 18, Position = UDim2.fromScale(0.05, 0.6), Size = UDim2.fromScale(0.9, 0.16), ZIndex = 4, Parent = c})
	local bonus = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(140, 220, 255), Position = UDim2.fromScale(0.05, 0.78),
		Size = UDim2.fromScale(0.9, 0.17), ZIndex = 4, Parent = c})
	cases[jour] = {cadre = c, trait = s, titre = titre, icone = icone, montant = montant, bonus = bonus}
end
local bouton = creer("TextButton", {Text = "RÉCUPÉRER", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromScale(0.42, 0.15), BackgroundColor3 = T.Vert, ZIndex = 3,
	AutoButtonColor = true, Parent = fenetre}, {coin(0.3), trait(Color3.fromRGB(20, 60, 24), 3), creer("UITextSizeConstraint", {MaxTextSize = 30}),
	creer("UIPadding", {PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0)})})

-- ================= Bouton « Cadeau du jour » et pastille de boost =================
local cadeau = creer("TextButton", {Name = "Cadeau", Text = "🎁 Cadeau du jour", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(40, 24, 8),
	AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 16, 0.55, 164), Size = UDim2.fromOffset(170, 36), BackgroundColor3 = T.Or, Visible = false,
	Parent = gui}, {coin(0.35), trait(T.OrFonce, 2), creer("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6)})})
TweenService:Create(cadeau, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Rotation = 3}):Play()
local pastille = texte({Name = "Boost", Text = "", TextSize = 16, TextColor3 = Color3.fromRGB(30, 18, 6), Position = UDim2.new(0, 16, 0.55, 206), Size = UDim2.fromOffset(170, 28),
	Visible = false, Parent = gui})
pastille.BackgroundTransparency = 0
pastille.BackgroundColor3 = Color3.fromRGB(140, 220, 255)
coin(0.4).Parent = pastille

-- ================= État =================
local etat: any = nil
local function majFenetre()
	if not etat then return end
	sousTitre.Text = if etat.disponible then string.format("Série : jour %d sur 7. Reviens chaque jour, la récompense grandit !", etat.jour)
		else "Déjà pris aujourd'hui. Reviens demain pour le jour suivant !"
	for jour, c in cases do
		local r = etat.recompenses[jour]
		c.montant.Text = if r then UI.milliers(r.pieces) .. " ◉" else ""
		c.bonus.Text = if r and r.boost > 0 then string.format("Vente ×2 %d min", r.boost // 60) else ""
		local pris = jour < etat.jour or (jour == etat.jour and not etat.disponible)
		local actuel = jour == etat.jour and etat.disponible
		c.cadre.BackgroundColor3 = if actuel then Color3.fromRGB(110, 78, 30) elseif pris then Color3.fromRGB(40, 70, 44) else T.Carte
		c.trait.Color = if actuel then T.Or elseif pris then T.Vert else T.FerSombre
		c.trait.Thickness = if actuel then 4 else 2
		c.icone.Text = if pris then "✔" elseif jour == 7 then "🎁" else "◉"
		c.icone.TextColor3 = if pris then T.Vert else T.Or
	end
	bouton.Visible = etat.disponible
	cadeau.Visible = etat.disponible and not voile.Visible
end

local function ouvrir()
	voile.Visible = true
	Curseur.liberer("Quotidien", true)
	cadeau.Visible = false
	majFenetre()
	UI.pop(fenetre, 0.85)
end
local function fermerFenetre()
	voile.Visible = false
	Curseur.liberer("Quotidien", false)
	majFenetre()
end
fermer.Activated:Connect(fermerFenetre)
cadeau.Activated:Connect(ouvrir)

local enCours = false
bouton.Activated:Connect(function()
	if enCours then return end
	enCours = true
	local rf = ReplicatedStorage:FindFirstChild("QuotidienReclamer")
	local ok, r = pcall(function()
		return (rf :: RemoteFunction):InvokeServer()
	end)
	enCours = false
	if ok and type(r) == "table" then
		toast(tostring(r.message or ""), r.ok == true)
		if r.ok then
			UI.jouer("succes")
			UI.celebrer(fenetre, T.Or, "JOUR " .. tostring(r.jour or "") .. " !")
			task.delay(1.6, fermerFenetre)
		end
	end
end)

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("Quotidien", 60)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(nouvel)
			if type(nouvel) ~= "table" or type(nouvel.recompenses) ~= "table" then return end
			local premier = etat == nil
			etat = nouvel
			if premier and etat.disponible then
				ouvrir()
			else
				majFenetre()
			end
		end)
	end
end)

-- pastille de boost : compte à rebours
task.spawn(function()
	while true do
		local fin = joueur:GetAttribute("BoostVenteFin")
		local mult = joueur:GetAttribute("BoostVente")
		if type(fin) == "number" and type(mult) == "number" then
			local reste = math.max(0, fin - os.time())
			pastille.Text = string.format("VENTE ×%d · %d:%02d", mult, reste // 60, reste % 60)
			pastille.Visible = reste > 0
		else
			pastille.Visible = false
		end
		task.wait(1)
	end
end)
