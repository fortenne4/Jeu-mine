-- Boutique Robux · SCRIPT CLIENT (refonte de l'économie, phase 4)
-- Serveur : Robux.server.lua (« RobuxAction », « RobuxMaj »). Catalogue : Partage › OffresRobux.
-- * bouton « BOUTIQUE » à côté du bouton du carnet ; fenêtre avec les avantages à vie (passes) et les offres (produits) ;
-- * bouton « VENDRE LE SAC » à côté du sac pour les joueurs qui ont le passe « Vente à distance » ;
-- * « Seconde chance » : après une mort en grotte, proposition de racheter le butin perdu (compte à rebours).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Offres = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("OffresRobux"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "BoutiqueRobux"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 22
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local VERT_ROBUX = Color3.fromRGB(0, 176, 111)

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
	local max = props.TextSize or 22
	props.TextSize = nil
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.TextScaled = true
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max})})
end
local function action(demande: {[string]: any}): any
	local rf = ReplicatedStorage:FindFirstChild("RobuxAction")
	if not (rf and rf:IsA("RemoteFunction")) then return nil end
	local ok, r = pcall(function()
		return rf:InvokeServer(demande)
	end)
	return if ok and type(r) == "table" then r else nil
end
local function acheter(cle: string)
	local r = action({action = "acheter", cle = cle})
	if r and not r.ok and r.message then
		toast(r.message, false)
	end
end

-- ================= Boutons du HUD =================
local boutonBoutique = creer("TextButton", {Name = "BoutonBoutique", Text = "BOUTIQUE", Font = Enum.Font.GothamBlack, TextScaled = true,
	TextColor3 = Color3.fromRGB(40, 24, 8), Position = UDim2.new(0, 194, 0.55, 112), Size = UDim2.fromOffset(110, 44), BackgroundColor3 = T.Or,
	AutoButtonColor = true, Parent = gui}, {coin(0.25), trait(T.OrFonce, 2), creer("UITextSizeConstraint", {MaxTextSize = 18}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)})})
local boutonVendre = creer("TextButton", {Name = "VendreDistance", Text = "VENDRE LE SAC", Font = Enum.Font.GothamBlack, TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 124, 0.55, 0), Size = UDim2.fromOffset(132, 34),
	BackgroundColor3 = T.Vert, AutoButtonColor = true, Visible = false, Parent = gui}, {coin(0.3), trait(Color3.fromRGB(20, 60, 24), 2),
	creer("UITextSizeConstraint", {MaxTextSize = 16}), creer("UIPadding", {PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7)})})

-- ================= Fenêtre =================
local voile = creer("Frame", {Name = "Voile", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Voile, BackgroundTransparency = 0.4,
	Visible = false, Active = true, Parent = gui})
local fenetre = creer("Frame", {Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.86, 0.8), BackgroundColor3 = T.BoisSombre, Parent = voile},
	{coin(0.03), trait(T.Or, 3), creer("UISizeConstraint", {MinSize = Vector2.new(360, 320), MaxSize = Vector2.new(980, 620)}),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(T.Bois, T.BoisSombre)})})
texte({Text = "BOUTIQUE", TextColor3 = T.Or, TextSize = 34, Position = UDim2.fromScale(0.03, 0.03), Size = UDim2.fromScale(0.6, 0.09),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})
texte({Text = "Va plus vite et soutiens le jeu. Tout reste gagnable en jouant.", Font = Enum.Font.GothamBold, TextSize = 17,
	Position = UDim2.fromScale(0.03, 0.12), Size = UDim2.fromScale(0.85, 0.05), TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})
local fermer = creer("TextButton", {Text = "X", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = T.Parchemin, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.985, 0.025), Size = UDim2.fromScale(0.085, 0.085), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundColor3 = T.Rouge, Parent = fenetre}, {coin(0.3), trait(Color3.new(0, 0, 0), 2, 0.3)})
local defile = creer("ScrollingFrame", {Position = UDim2.fromScale(0.03, 0.2), Size = UDim2.fromScale(0.94, 0.77), BackgroundTransparency = 1,
	ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = T.Or, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = fenetre},
	{creer("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder})})

type Carte = {cle: string, bouton: TextButton, prix: number, ligne1: TextLabel, ligneDefaut: string, cadre: Frame}
local cartes: {Carte} = {}

local function section(ordre: number, titre: string): Frame
	texte({Text = titre, TextColor3 = T.Or, TextSize = 20, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = ordre, TextXAlignment = Enum.TextXAlignment.Left,
		Parent = defile})
	return creer("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = ordre + 1,
		Parent = defile}, {creer("UIGridLayout", {CellSize = UDim2.new(0.25, -10, 0, 172), CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder})})
end

local function carte(parent: Instance, ordre: number, def: any, dore: boolean)
	local c = creer("Frame", {LayoutOrder = ordre, BackgroundColor3 = if dore then Color3.fromRGB(78, 56, 24) else T.Carte, Parent = parent},
		{coin(0.08), trait(if dore then T.Or else T.FerSombre, 2)})
	texte({Text = def.icone, TextColor3 = T.Or, TextSize = 34, Position = UDim2.fromScale(0.1, 0.04), Size = UDim2.fromScale(0.8, 0.22), Parent = c})
	texte({Text = def.nom, TextSize = 17, Position = UDim2.fromScale(0.05, 0.27), Size = UDim2.fromScale(0.9, 0.14), Parent = c})
	local l1 = texte({Text = def.lignes[1] or "", Font = Enum.Font.GothamBold, TextSize = 14, Position = UDim2.fromScale(0.05, 0.43),
		Size = UDim2.fromScale(0.9, 0.11), Parent = c})
	texte({Text = def.lignes[2] or "", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = T.Gris, Position = UDim2.fromScale(0.05, 0.55),
		Size = UDim2.fromScale(0.9, 0.11), Parent = c})
	local b = creer("TextButton", {Text = "", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(0.86, 0, 0, 34), BackgroundColor3 = VERT_ROBUX,
		AutoButtonColor = true, Parent = c}, {coin(0.3), trait(Color3.fromRGB(0, 80, 50), 2), creer("UITextSizeConstraint", {MaxTextSize = 18}),
		creer("UIPadding", {PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7)})})
	b.Activated:Connect(function()
		acheter(def.cle)
	end)
	table.insert(cartes, {cle = def.cle, bouton = b, prix = def.prix, ligne1 = l1, ligneDefaut = def.lignes[1] or "", cadre = c})
end

local grillePasses = section(1, "AVANTAGES À VIE")
for i, pass in Offres.PASSES do
	carte(grillePasses, i, pass, true)
end
local grilleProduits = section(3, "OFFRES")
local n = 0
for _, def in Offres.PRODUITS do
	if not def.cache then
		n += 1
		carte(grilleProduits, n, def, def.genre == "carnet")
	end
end

local etat: any = nil
local ouvert = false

local function peindre()
	for _, c in cartes do
		local possede = etat and ((etat.passes and etat.passes[c.cle]) or (c.cle == "CarnetDore" and etat.carnetDore))
		c.bouton.Text = if possede then (if c.cle == "CarnetDore" then "ACTIVE" else "POSSÉDÉ") else "R$ " .. tostring(c.prix)
		c.bouton.BackgroundColor3 = if possede then T.Inactif else VERT_ROBUX
		c.bouton.AutoButtonColor = not possede
		local montant = etat and etat.montants and etat.montants[c.cle]
		c.ligne1.Text = if montant then "+" .. UI.milliers(montant) .. " pièces" else c.ligneDefaut
	end
	boutonVendre.Visible = joueur:GetAttribute("PassVenteDistance") == true
end

local function rafraichir()
	local r = action({action = "etat"})
	if r and r.ok then
		etat = r.etat
	end
	peindre()
end

local function fermerFenetre()
	ouvert = false
	voile.Visible = false
	Curseur.liberer("BoutiqueRobux", false)
end
local function ouvrir()
	rafraichir()
	ouvert = true
	voile.Visible = true
	Curseur.liberer("BoutiqueRobux", true)
	UI.pop(fenetre, 0.88)
end
boutonBoutique.Activated:Connect(function()
	if ouvert then fermerFenetre() else ouvrir() end
end)
fermer.Activated:Connect(fermerFenetre)
UserInputService.InputBegan:Connect(function(input, traite)
	if not traite and ouvert and input.KeyCode == Enum.KeyCode.Escape then
		fermerFenetre()
	end
end)

-- ================= Vente à distance =================
local venteEnCours = false
boutonVendre.Activated:Connect(function()
	if venteEnCours then return end
	venteEnCours = true
	local rf = ReplicatedStorage:FindFirstChild("MarchandAction")
	local ok, r = pcall(function()
		return (rf :: RemoteFunction):InvokeServer({action = "toutVendre", distance = true})
	end)
	venteEnCours = false
	if ok and type(r) == "table" then
		toast(tostring(r.message or ""), r.ok == true)
		if r.ok then UI.jouer("succes") end
	end
end)
for _, nom in {"PassVenteDistance"} do
	joueur:GetAttributeChangedSignal(nom):Connect(peindre)
end
peindre()

-- ================= Seconde chance =================
local panneau = creer("Frame", {Name = "SecondeChance", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150),
	Size = UDim2.fromOffset(440, 118), BackgroundColor3 = T.BoisSombre, Visible = false, Parent = gui}, {coin(0.12), trait(T.Or, 3)})
local titreChance = texte({Text = "SECONDE CHANCE", TextColor3 = T.Or, TextSize = 22, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -60, 0, 26),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = panneau})
local texteChance = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -32, 0, 22),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = panneau})
local boutonChance = creer("TextButton", {Text = "", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
	Position = UDim2.fromOffset(16, 68), Size = UDim2.new(1, -32, 0, 38), BackgroundColor3 = VERT_ROBUX, AutoButtonColor = true, Parent = panneau},
	{coin(0.3), trait(Color3.fromRGB(0, 80, 50), 2), creer("UITextSizeConstraint", {MaxTextSize = 18}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)})})
local fermerChance = creer("TextButton", {Text = "X", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = T.Parchemin,
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = T.Rouge, Parent = panneau},
	{coin(0.3)})
local _ = titreChance
local finChance = 0
local decalage = 0 -- écart d'horloge serveur − client
local prixChance = (Offres.produit("SecondeChance") :: any).prix
boutonChance.Activated:Connect(function()
	acheter("SecondeChance")
end)
fermerChance.Activated:Connect(function()
	panneau.Visible = false
	finChance = 0
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if panneau.Visible then
			local reste = finChance - (os.time() + decalage)
			if reste <= 0 then
				panneau.Visible = false
			else
				boutonChance.Text = string.format("RÉCUPÉRER · R$ %d · %d s", prixChance, reste)
			end
		end
	end
end)

-- ================= Événements =================
task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("RobuxMaj", 60)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then return end
		if e.genre == "achat" then
			toast(tostring(e.message or "Merci !"), true)
			UI.jouer("succes")
			if ouvert then
				UI.celebrer(fenetre, T.Or, "MERCI !")
				rafraichir()
			end
			if string.find(tostring(e.message), "Seconde chance") then
				panneau.Visible = false
			end
		elseif e.genre == "butin" and type(e.n) == "number" and type(e.fin) == "number" then
			decalage = (tonumber(e.maintenant) or os.time()) - os.time()
			finChance = e.fin
			texteChance.Text = string.format("Tu as perdu %d minerais. Récupère-les tous !", e.n)
			boutonChance.Text = string.format("RÉCUPÉRER · R$ %d", prixChance)
			panneau.Visible = true
			UI.pop(panneau, 0.7)
		elseif e.genre == "etat" then
			if ouvert then rafraichir() else peindre() end
		end
	end)
end)
