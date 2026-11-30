-- Boutique Robux · SCRIPT CLIENT (refonte de l'économie, phase 4)
-- Serveur : Robux.server.lua (« RobuxAction », « RobuxMaj »). Catalogue : Partage › OffresRobux.
-- * bouton « BOUTIQUE » dans le rail du HUD (RailHUD), fenêtre au style nain (StyleNain) ; fenêtre avec les avantages à vie (passes) et les offres (produits) ;
-- * bouton « VENDRE LE SAC » à côté du sac pour les joueurs qui ont le passe « Vente à distance » ;
-- * « Seconde chance » : après une mort en grotte, proposition de racheter le butin perdu (compte à rebours).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))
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
local railBoutique = RailHUD.bouton({nom = "Boutique", ordre = 2, icone = "👑", texte = "BOUTIQUE", couleur = Color3.fromRGB(110, 74, 24),
	sousTitre = "Avantages · Offres"})
local boutonBoutique = railBoutique.bouton
local railVendre = RailHUD.bouton({nom = "VendreDistance", ordre = 4, icone = "📦", texte = "VENDRE LE SAC", couleur = Color3.fromRGB(40, 92, 44),
	sousTitre = "Depuis n'importe où"})
railVendre.visible(false)
local boutonVendre = railVendre.bouton

-- ================= Fenêtre =================
local F = StyleNain.fenetre(gui, {nom = "BoutiqueRobux", titre = "Boutique", max = Vector2.new(1000, 640)})
local fenetre = F.contenu
texte({Text = "Va plus vite et soutiens le jeu. Tout reste gagnable en jouant.", Font = Enum.Font.GothamBold, TextSize = 17,
	Position = UDim2.fromScale(0.03, 0.025), Size = UDim2.fromScale(0.9, 0.06), TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})
local defile = creer("ScrollingFrame", {Position = UDim2.fromScale(0.02, 0.1), Size = UDim2.fromScale(0.96, 0.88), BackgroundTransparency = 1,
	ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = T.Or, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = fenetre},
	{creer("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}),
	creer("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)})})

type Carte = {cle: string, bouton: TextButton, prix: number, ligne1: TextLabel, ligneDefaut: string, cadre: Frame}
local cartes: {Carte} = {}

local function section(ordre: number, titre: string): Frame
	local t = texte({Text = titre, Font = Enum.Font.Fantasy, TextColor3 = T.Or, TextSize = 24, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = ordre,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = defile})
	UI.dore(t, 2)
	return creer("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = ordre + 1,
		Parent = defile}, {creer("UIGridLayout", {CellSize = UDim2.new(0.25, -10, 0, 172), CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder})})
end

local function carte(parent: Instance, ordre: number, def: any, dore: boolean)
	local c = StyleNain.carte({LayoutOrder = ordre, Parent = parent}, dore)
	texte({Text = def.icone, TextColor3 = T.Or, TextSize = 34, Position = UDim2.fromScale(0.1, 0.04), Size = UDim2.fromScale(0.8, 0.22), Parent = c})
	texte({Text = def.nom, TextSize = 17, Position = UDim2.fromScale(0.05, 0.27), Size = UDim2.fromScale(0.9, 0.14), Parent = c})
	local l1 = texte({Text = def.lignes[1] or "", Font = Enum.Font.GothamBold, TextSize = 14, Position = UDim2.fromScale(0.05, 0.43),
		Size = UDim2.fromScale(0.9, 0.11), Parent = c})
	texte({Text = def.lignes[2] or "", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = T.Gris, Position = UDim2.fromScale(0.05, 0.55),
		Size = UDim2.fromScale(0.9, 0.11), Parent = c})
	local b = StyleNain.bouton({Text = "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(0.86, 0, 0, 36),
		Parent = c}, VERT_ROBUX, 18)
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
	railVendre.visible(joueur:GetAttribute("PassVenteDistance") == true)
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
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(function()
	ouvert = false
end)
local function ouvrir()
	rafraichir()
	ouvert = true
	F.ouvrir()
end
boutonBoutique.Activated:Connect(function()
	if ouvert then fermerFenetre() else ouvrir() end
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
	Size = UDim2.fromOffset(440, 118), BackgroundColor3 = Color3.fromRGB(62, 38, 22), Visible = false, Parent = gui}, {coin(0.12), trait(Color3.fromRGB(18, 10, 6), 4),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 230, 200), Color3.fromRGB(140, 110, 90))})})
UI.bandeFer(panneau, UDim2.new(0, 24, 0, -5), UDim2.new(1, -48, 0, 9), 5)
local titreChance = texte({Text = "SECONDE CHANCE", Font = Enum.Font.Fantasy, TextColor3 = T.Or, TextSize = 24, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -60, 0, 26),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = panneau})
local texteChance = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -32, 0, 22),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = panneau})
local boutonChance = StyleNain.bouton({Text = "", Position = UDim2.fromOffset(16, 66), Size = UDim2.new(1, -32, 0, 40), Parent = panneau}, VERT_ROBUX, 18)
local fermerChance = creer("TextButton", {Text = "X", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = T.Parchemin,
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = T.Rouge, Parent = panneau},
	{coin(0.3)})
UI.dore(titreChance, 2)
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
