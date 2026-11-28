-- Carnet saisonnier · SCRIPT CLIENT (refonte de l'économie, phase 3b)
-- Serveur : Carnet.lua et CarnetJeu.server.lua (remote « CarnetAction », événement « CarnetMaj », attributs « Carnet… »).
-- * bouton « Carnet » en haut à gauche : niveau, barre d'XP, pastille rouge des récompenses à récupérer ;
-- * fenêtre : saison et compte à rebours, barre d'XP, 30 paliers sur deux voies (libre / dorée), « Tout récupérer » ;
-- * passage de niveau : avis à l'écran et bouton qui saute (célébration aux grands paliers 10, 20, 30).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CarnetSaison"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 19
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local OR_PALE = Color3.fromRGB(255, 232, 160)
local BLEU = Color3.fromRGB(140, 220, 255)
local ICONES = {pieces = "◉", minerais = "💎", boost = "⚡", reparation = "🔧"}
local LARGEUR_PALIER = 104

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
local function duree(s: number): string
	s = math.max(0, s)
	local j, h = s // 86400, (s % 86400) // 3600
	if j > 0 then return string.format("%d j %d h", j, h) end
	return string.format("%d h %02d min", h, (s % 3600) // 60)
end

-- ================= Bouton du HUD =================
local bouton = creer("TextButton", {Name = "BoutonCarnet", Text = "", AutoButtonColor = true, Position = UDim2.new(0, 16, 0.55, 112), -- sous le sac (le chat Roblox couvre le haut à gauche)
	Size = UDim2.fromOffset(170, 44), BackgroundColor3 = T.Bois, Visible = false, Parent = gui},
	{coin(0.25), trait(T.Or, 2), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(T.CarteClaire, T.Bois)})})
local boutonTitre = texte({Text = "CARNET · NIV 0", TextSize = 17, Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -16, 0, 22), Parent = bouton,
	TextXAlignment = Enum.TextXAlignment.Left})
local fondBarre = creer("Frame", {Position = UDim2.new(0, 8, 1, -14), Size = UDim2.new(1, -16, 0, 8), BackgroundColor3 = T.FerSombre, Parent = bouton},
	{coin(0.5)})
local barreBouton = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Or, Parent = fondBarre}, {coin(0.5)})
local pastille = texte({Text = "0", TextSize = 15, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 0, BackgroundColor3 = T.Rouge,
	Visible = false, ZIndex = 3, Parent = bouton})
coin(0.5).Parent = pastille
trait(Color3.fromRGB(60, 10, 8), 2).Parent = pastille

-- ================= Fenêtre =================
local voile = creer("Frame", {Name = "Voile", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Voile, BackgroundTransparency = 0.4,
	Visible = false, Active = true, Parent = gui})
local fenetre = creer("Frame", {Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.86, 0.72), BackgroundColor3 = T.BoisSombre, Parent = voile},
	{coin(0.03), trait(T.Or, 3), creer("UISizeConstraint", {MinSize = Vector2.new(360, 300), MaxSize = Vector2.new(1080, 560)}),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(T.Bois, T.BoisSombre)})})
texte({Text = "CARNET DE SAISON", TextColor3 = T.Or, TextSize = 34, Position = UDim2.fromScale(0.03, 0.03), Size = UDim2.fromScale(0.6, 0.1),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})
local sousTitre = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 18, Position = UDim2.fromScale(0.03, 0.13), Size = UDim2.fromScale(0.8, 0.06),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})
local fermer = creer("TextButton", {Text = "X", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = T.Parchemin, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.985, 0.03), Size = UDim2.fromScale(0.09, 0.09), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundColor3 = T.Rouge, ZIndex = 4, Parent = fenetre}, {coin(0.3), trait(Color3.new(0, 0, 0), 2, 0.3)})

-- barre d'XP
local badge = texte({Text = "0", TextColor3 = Color3.fromRGB(40, 24, 8), TextSize = 30, Position = UDim2.fromScale(0.03, 0.215), Size = UDim2.fromScale(0.1, 0.1),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 0, BackgroundColor3 = T.Or, Parent = fenetre})
coin(0.5).Parent = badge
trait(T.OrFonce, 3).Parent = badge
local fondXP = creer("Frame", {Position = UDim2.new(0.03, 70, 0.235, 0), Size = UDim2.new(0.94, -70, 0.06, 0), BackgroundColor3 = T.FerSombre, Parent = fenetre},
	{coin(0.5), trait(Color3.new(0, 0, 0), 2, 0.4)})
local barreXP = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Or, Parent = fondXP},
	{coin(0.5), creer("UIGradient", {Color = ColorSequence.new(T.OrFonce, OR_PALE)})})
local texteXP = texte({Text = "", TextSize = 16, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = fondXP})
texte({Text = "Mine, combats, rends des quêtes, forge, pêche : tout fait progresser ton carnet.", Font = Enum.Font.GothamBold, TextSize = 14,
	TextColor3 = T.Gris, Position = UDim2.new(0.03, 70, 0.3, 0), Size = UDim2.new(0.94, -70, 0.045, 0), TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})

-- voies
local ZONE_Y, ZONE_H = 0.37, 0.47
local etiquettes = creer("Frame", {Position = UDim2.fromScale(0.02, ZONE_Y), Size = UDim2.new(0, 88, ZONE_H, 0), BackgroundTransparency = 1, Parent = fenetre})
texte({Text = "VOIE\nLIBRE", TextSize = 16, Position = UDim2.fromScale(0, 0.16), Size = UDim2.fromScale(1, 0.36), Parent = etiquettes})
local etiquetteDoree = texte({Text = "VOIE\nDORÉE", TextSize = 16, TextColor3 = T.Or, Position = UDim2.fromScale(0, 0.6), Size = UDim2.fromScale(1, 0.36), Parent = etiquettes})
local defile = creer("ScrollingFrame", {Position = UDim2.new(0.02, 92, ZONE_Y, 0), Size = UDim2.new(0.96, -92, ZONE_H, 0), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.7, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 8, ScrollBarImageColor3 = T.Or,
	CanvasSize = UDim2.fromOffset(30 * LARGEUR_PALIER + 8, 0), AutomaticCanvasSize = Enum.AutomaticSize.None, ElasticBehavior = Enum.ElasticBehavior.Always,
	Parent = fenetre}, {coin(0.04)})

local bas = creer("Frame", {Position = UDim2.fromScale(0.03, 0.86), Size = UDim2.fromScale(0.94, 0.11), BackgroundTransparency = 1, Parent = fenetre})
local recuperer = creer("TextButton", {Text = "TOUT RÉCUPÉRER", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.34, 1), BackgroundColor3 = T.Vert, AutoButtonColor = true,
	Parent = bas}, {coin(0.3), trait(Color3.fromRGB(20, 60, 24), 3), creer("UITextSizeConstraint", {MaxTextSize = 26}),
	creer("UIPadding", {PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0)})})
local noteDoree = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = OR_PALE, Size = UDim2.fromScale(0.62, 1),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = bas})
-- achat de la voie dorée (produit Robux « CarnetDore », BoutiqueRobux / Robux.server.lua)
local acheterDore = creer("TextButton", {Text = "DÉBLOQUER LA VOIE DORÉE", Font = Enum.Font.GothamBlack, TextScaled = true,
	TextColor3 = Color3.fromRGB(40, 24, 8), Size = UDim2.fromScale(0.42, 1), BackgroundColor3 = T.Or, AutoButtonColor = true, Visible = false,
	Parent = bas}, {coin(0.3), trait(T.OrFonce, 3), creer("UITextSizeConstraint", {MaxTextSize = 22}),
	creer("UIPadding", {PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})})
acheterDore.Activated:Connect(function()
	local rf = ReplicatedStorage:FindFirstChild("RobuxAction")
	if not (rf and rf:IsA("RemoteFunction")) then return end
	local ok, r = pcall(function()
		return rf:InvokeServer({action = "acheter", cle = "CarnetDore"})
	end)
	if ok and type(r) == "table" and not r.ok and r.message then
		toast(r.message, false)
	end
end)

-- cartes des paliers
type Carte = {cadre: Frame, fond: Color3, trait: UIStroke, icone: TextLabel, texte: TextLabel, sceau: TextLabel}
local colonnes: {{numero: TextLabel, rond: Frame, libre: Carte, dore: Carte}} = {}
local function carte(parent: Instance, y: number, dore: boolean): Carte
	local fond = if dore then Color3.fromRGB(70, 52, 22) else T.Carte
	local c = creer("Frame", {Position = UDim2.new(0, 4, y, 0), Size = UDim2.new(1, -8, 0.4, 0), BackgroundColor3 = fond, Parent = parent}, {coin(0.12)})
	local s = trait(T.FerSombre, 2)
	s.Parent = c
	local icone = texte({Text = "◉", TextSize = 30, TextColor3 = T.Or, Position = UDim2.fromScale(0.1, 0.06), Size = UDim2.fromScale(0.8, 0.44), Parent = c})
	local t = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 13, Position = UDim2.fromScale(0.06, 0.52), Size = UDim2.fromScale(0.88, 0.42), Parent = c})
	local sceau = texte({Text = "", TextSize = 22, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(24, 24), ZIndex = 3, Parent = c})
	return {cadre = c, fond = fond, trait = s, icone = icone, texte = t, sceau = sceau}
end
for i = 1, 30 do
	local col = creer("Frame", {Name = "Palier" .. i, Position = UDim2.fromOffset(4 + (i - 1) * LARGEUR_PALIER, 0), Size = UDim2.new(0, LARGEUR_PALIER, 1, -10),
		BackgroundTransparency = 1, Parent = defile})
	local grand = i % 10 == 0
	local rond = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.01, 0), Size = UDim2.fromScale(0.13, 0.13),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = T.FerSombre, Parent = col}, {coin(0.5), trait(if grand then T.Or else T.Gris, 2)})
	local numero = texte({Text = tostring(i), TextSize = if grand then 20 else 16, Size = UDim2.fromScale(1, 1), Parent = rond})
	colonnes[i] = {numero = numero, rond = rond, libre = carte(col, 0.16, false), dore = carte(col, 0.59, true)}
end

-- ================= État =================
local etat: any = nil
local ouvert = false
local majFenetre: () -> ()

local function majBouton()
	local n = joueur:GetAttribute("CarnetNiveau")
	if type(n) ~= "number" then return end
	bouton.Visible = true
	local dans, besoin = joueur:GetAttribute("CarnetXP") or 0, joueur:GetAttribute("CarnetBesoin") or 0
	local attente = joueur:GetAttribute("CarnetAReclamer") or 0
	boutonTitre.Text = string.format("CARNET · NIV %d", n)
	barreBouton.Size = UDim2.fromScale(if besoin > 0 then math.clamp(dans / besoin, 0, 1) else 1, 1)
	pastille.Visible = attente > 0
	pastille.Text = if attente > 9 then "9+" else tostring(attente)
	if ouvert and etat and etat.niveau == n then
		etat.dans, etat.besoin = dans, besoin
		majFenetre()
	end
end

local function peindre(c: Carte, r: any, debloque: boolean, pris: boolean, verrou: boolean)
	c.icone.Text = ICONES[r.icone] or "◉"
	c.icone.TextColor3 = if r.icone == "boost" then BLEU elseif r.icone == "reparation" then T.Parchemin else T.Or
	c.texte.Text = r.texte or ""
	local pret = debloque and not pris and not verrou
	c.trait.Color = if pris then T.Vert elseif pret then T.Or else T.FerSombre
	c.trait.Thickness = if pret then 3 else 2
	c.cadre.BackgroundColor3 = if pris then Color3.fromRGB(40, 70, 44) else c.fond
	c.sceau.Text = if pris then "✔" elseif verrou then "🔒" else ""
	c.sceau.TextColor3 = if pris then T.Vert else T.Gris
	local terne = not debloque or verrou
	c.icone.TextTransparency = if terne then 0.55 else 0
	c.texte.TextTransparency = if terne then 0.45 else 0
end

function majFenetre()
	if not etat then return end
	local reste = etat.fin - (etat.maintenant + (os.clock() - (etat.recu or os.clock())))
	sousTitre.Text = string.format("Saison %d · %s · fin dans %s", etat.saison, etat.nom, duree(math.floor(reste)))
	badge.Text = tostring(etat.niveau)
	barreXP.Size = UDim2.fromScale(if etat.besoin > 0 then math.clamp(etat.dans / etat.besoin, 0, 1) else 1, 1)
	texteXP.Text = if etat.besoin > 0 then string.format("%s / %s XP jusqu'au niveau %d", UI.milliers(etat.dans), UI.milliers(etat.besoin), etat.niveau + 1)
		else "Carnet terminé ! Bravo, mineur."
	local attente = 0
	for i, col in colonnes do
		local p = etat.paliers[i]
		if p then
			local debloque = i <= etat.niveau
			col.rond.BackgroundColor3 = if debloque then T.OrFonce else T.FerSombre
			peindre(col.libre, p.libre, debloque, i <= etat.libre, false)
			peindre(col.dore, p.dore, debloque, etat.premium and i <= etat.dore, not etat.premium)
			if debloque and i > etat.libre then attente += 1 end
			if debloque and etat.premium and i > etat.dore then attente += 1 end
		end
	end
	recuperer.Text = if attente > 0 then string.format("TOUT RÉCUPÉRER (%d)", attente) else "RIEN À RÉCUPÉRER"
	recuperer.BackgroundColor3 = if attente > 0 then T.Vert else T.Inactif
	noteDoree.Text = if etat.premium then "Voie dorée active : chaque niveau te donne deux récompenses." else ""
	acheterDore.Visible = not etat.premium
	etiquetteDoree.TextTransparency = if etat.premium then 0 else 0.35
end

local function action(demande: {[string]: any}): any
	local rf = ReplicatedStorage:FindFirstChild("CarnetAction")
	if not (rf and rf:IsA("RemoteFunction")) then return nil end
	local ok, r = pcall(function()
		return rf:InvokeServer(demande)
	end)
	return if ok and type(r) == "table" then r else nil
end

local function recevoir(e: any)
	if type(e) == "table" and type(e.paliers) == "table" then
		etat = e
		etat.recu = os.clock()
		majFenetre()
	end
end

local function fermerFenetre()
	ouvert = false
	voile.Visible = false
	Curseur.liberer("Carnet", false)
end

local function ouvrir()
	if ouvert then return end
	local r = action({action = "ouvrir"})
	if not (r and r.ok) then
		if r and r.message ~= "" then toast(r.message, false) end
		return
	end
	recevoir(r.etat)
	ouvert = true
	voile.Visible = true
	Curseur.liberer("Carnet", true)
	UI.pop(fenetre, 0.88)
	-- se placer sur le premier palier à récupérer, sinon sur le niveau en cours
	local cible = math.clamp(math.min(etat.libre + 1, etat.niveau + 1), 1, 30)
	defile.CanvasPosition = Vector2.new(math.max(0, (cible - 2) * LARGEUR_PALIER), 0)
end

bouton.Activated:Connect(function()
	if ouvert then fermerFenetre() else ouvrir() end
end)
fermer.Activated:Connect(fermerFenetre)
UserInputService.InputBegan:Connect(function(input, traite)
	if traite then return end
	if input.KeyCode == Enum.KeyCode.Escape and ouvert then
		fermerFenetre()
	end
end)

local enCours = false
recuperer.Activated:Connect(function()
	if enCours then return end
	enCours = true
	local r = action({action = "reclamer"})
	enCours = false
	if not r then return end
	toast(tostring(r.message or ""), r.ok == true)
	recevoir(r.etat)
	if r.ok then
		UI.jouer("succes")
		UI.celebrer(fenetre, T.Or, if (r.nombre or 0) > 1 then "RÉCOMPENSES !" else "RÉCOMPENSE !")
	end
end)

-- ================= Mises à jour =================
for _, nom in {"CarnetNiveau", "CarnetXP", "CarnetBesoin", "CarnetAReclamer"} do
	joueur:GetAttributeChangedSignal(nom):Connect(majBouton)
end
majBouton()

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("CarnetMaj", 60)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then return end
		if type(e.monte) == "number" then
			toast(string.format("Carnet : niveau %d atteint ! Une récompense t'attend.", e.monte), true)
			UI.jouer("succes")
			UI.pop(bouton, 0.6)
			if e.grand then
				UI.celebrer(bouton, T.Or)
			end
			if ouvert then
				local r = action({action = "ouvrir"})
				if r and r.ok then recevoir(r.etat) end
			end
		else
			recevoir(e)
		end
	end)
end)

-- compte à rebours et pastille qui palpite
task.spawn(function()
	local battement = TweenService:Create(pastille, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Rotation = 12})
	battement:Play()
	while true do
		task.wait(1)
		if ouvert then
			majFenetre()
		end
	end
end)
