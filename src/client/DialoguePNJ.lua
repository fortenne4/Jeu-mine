--!strict
-- Dialogue des PNJ de service · MODULE CLIENT (02/12)
-- Brom (Forge.client) et Liesel (Boutique.client) : à l'interaction, le PNJ dit une réplique qui s'écrit (portrait 3D,
-- plaque du nom, même habillage que les bulles du guide) puis le joueur choisit une réponse. Les choix ouvrent les
-- interfaces EXISTANTES (forge, boutique) ou demandent une réparation / amélioration au serveur (RemoteEvent « Outils »,
-- OutilsAtelier.server.lua), dont la réponse est dite par le PNJ.
-- Souris / tactile : clic sur un choix, clic sur la bulle = finir la réplique.
-- Manette : premier choix sélectionné d'office, A valide, B = « rien ». Clavier : 1 à 4, Espace / Entrée / E pour finir
-- la réplique, Échap = « rien ». On s'éloigne ou on meurt : le dialogue se ferme. La souris est libérée (Curseur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
local T = UI.T

export type Choix = {
	texte: string,
	detail: string?, -- petite ligne dorée sous le choix (coût, raison)
	actif: boolean?, -- false : grisé, non cliquable
	ferme: boolean?, -- vrai : le dialogue se ferme puis `agir` est appelé (ouvrir une fenêtre)
	rien: boolean?, -- style « partir » (rouge sombre)
	agir: (() -> string?)?, -- sans `ferme` : peut attendre le serveur, renvoie la réplique suivante du PNJ
}
export type Opts = {
	service: string, -- attribut « Service » du PNJ (portrait) : Forge = Brom, Outils = Liesel
	nom: string,
	role: string,
	repliques: {string},
	position: Vector3?, -- point d'interaction : au-delà de DISTANCE, le dialogue se ferme
	invite: ProximityPrompt?, -- coupée pendant le dialogue (E ne relance pas la conversation)
	choix: () -> {Choix}, -- recalculé à chaque affichage (coûts à jour après une réparation)
}

local Dialogue = {}

local joueur = Players.LocalPlayer
local ENCRE = Color3.fromRGB(18, 10, 6)
local VITESSE = 55 -- lettres par seconde, comme le guide
local DISTANCE = 15
local CLE_CURSEUR = "DialoguePNJ"
local TOUCHES_CHOIX = {[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.KeypadThree] = 3, [Enum.KeyCode.KeypadFour] = 4}
local TOUCHES_PASSER = {[Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.E] = true,
	[Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonX] = true}
local LENT = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local ENTREE = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local creer = UI.creer
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end

-- ================= Construction (une seule fois, au premier dialogue) =================
type Gui = {
	gui: ScreenGui, ombre: Frame, panneau: TextButton, medaillon: Frame, initiale: TextLabel, plaqueNom: Frame,
	nom: TextLabel, role: TextLabel, replique: TextLabel, suite: TextLabel, choix: Frame, selection: Frame,
	vues: {[string]: ViewportFrame},
}
local G: Gui? = nil

local function construire(): Gui
	if G then
		return G
	end
	local gui = creer("ScreenGui", {Name = "DialoguePNJ", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false, Parent = joueur:WaitForChild("PlayerGui")})
	-- assombrit le bas de l'écran : la bulle et les choix se lisent sur n'importe quel décor
	local ombre = creer("Frame", {Name = "Ombre", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.55), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		Parent = gui}, {creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.25)})})})
	-- la bulle (même habillage que Guide.client) ; un clic dessus finit la réplique
	local panneau = creer("TextButton", {Name = "Panneau", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.new(0.6, 0, 0, 130), BackgroundColor3 = Color3.fromRGB(62, 38, 22),
		ZIndex = 3, Selectable = true, Parent = gui},
		{coin(0.1), trait(ENCRE, 4), creer("UISizeConstraint", {MaxSize = Vector2.new(680, 260)}),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 232, 205), Color3.fromRGB(140, 110, 88))})})
	UI.bandeFer(panneau, UDim2.new(0, 120, 0, -6), UDim2.new(1, -160, 0, 10), 6)
	local medaillon = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -18, 0.5, -8), Size = UDim2.fromOffset(112, 112),
		BackgroundColor3 = Color3.fromRGB(30, 22, 16), ZIndex = 5, Parent = panneau}, {coin(0.5), trait(Color3.fromRGB(150, 150, 158), 5)})
	local initiale = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = T.Or, Size = UDim2.fromScale(1, 1), ZIndex = 6,
		Parent = medaillon}, 80)
	local plaqueNom = creer("Frame", {Position = UDim2.new(0, 108, 0, -20), Size = UDim2.fromOffset(250, 38), BackgroundColor3 = Color3.fromRGB(40, 24, 14),
		ZIndex = 6, Parent = panneau}, {coin(0.25), trait(T.Or, 2),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(110, 76, 44), Color3.fromRGB(40, 24, 14))})})
	local nom = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = T.Or, Position = UDim2.fromOffset(10, 2), Size = UDim2.new(0.5, -10, 1, -4),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = plaqueNom}, 26)
	UI.dore(nom, 2)
	local role = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(0.5, -10, 1, -16), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7, Parent = plaqueNom}, 14)
	local replique = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 150, 0, 28),
		Size = UDim2.new(1, -172, 1, -62), ZIndex = 6, Parent = panneau}, 22)
	replique.TextScaled = false
	replique.TextSize = 26
	creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Transparency = 0.3, Parent = replique})
	local suite = UI.texte({Text = "Passer >>>", Font = Enum.Font.Fantasy, TextColor3 = T.Or, AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -8), Size = UDim2.fromOffset(200, 24), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6,
		Visible = false, Parent = panneau}, 20)
	TweenService:Create(suite, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {TextTransparency = 0.6}):Play()
	-- colonne des réponses, au-dessus de la bulle, à droite
	local choix = creer("Frame", {Name = "Choix", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 0, -30),
		Size = UDim2.new(0.56, 0, 0, 0), BackgroundTransparency = 1, ZIndex = 9, Parent = panneau},
		{creer("UISizeConstraint", {MaxSize = Vector2.new(360, 1000), MinSize = Vector2.new(220, 0)}),
		creer("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right})})
	-- surbrillance manette : liseré doré (partagé par tous les boutons)
	local selection = creer("Frame", {Name = "SelectionOr", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)},
		{coin(0.22), trait(Gloire.OR_CLAIR, 3)})
	panneau.SelectionImageObject = selection
	G = {gui = gui, ombre = ombre, panneau = panneau, medaillon = medaillon, initiale = initiale, plaqueNom = plaqueNom, nom = nom,
		role = role, replique = replique, suite = suite, choix = choix, selection = selection, vues = {}}
	return G :: Gui
end

-- ================= État =================
local ouvert = false
local session = 0 -- jeton : une conversation fermée puis rouverte n'est pas poursuivie par l'ancienne
local opts: Opts? = nil
local passer = false -- clic / touche pendant que la réplique s'écrit
local occupe = false -- une demande au serveur est en cours
local liste: {Choix} = {}
local boutons: {TextButton} = {}

local function estMobile(): boolean
	return StyleNain.estMobile()
end

local function ajuster(g: Gui)
	local mobile = estMobile()
	g.panneau.Size = if mobile then UDim2.new(0.92, 0, 0, 110) else UDim2.new(0.6, 0, 0, 130)
	g.medaillon.Size = if mobile then UDim2.fromOffset(84, 84) else UDim2.fromOffset(112, 112)
	local x = if mobile then 76 else 108
	g.plaqueNom.Position = UDim2.new(0, x, 0, -20)
	g.replique.TextSize = if mobile then 20 else 26
	g.replique.Position, g.replique.Size = UDim2.new(0, x + 4, 0, 26), UDim2.new(1, -(x + 22), 1, -58)
end

local function viderChoix()
	for _, b in boutons do
		local enveloppe = b.Parent
		if enveloppe then
			enveloppe:Destroy()
		end
	end
	table.clear(boutons)
	table.clear(liste)
	if G then
		G.choix.Size = UDim2.new(0.56, 0, 0, 0)
	end
end

-- ================= Fermeture =================
local function fermer(puis: (() -> any)?)
	if not ouvert then
		return
	end
	ouvert = false
	session += 1
	local g = G :: Gui
	local o = opts
	viderChoix()
	occupe = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(g.gui) then
		GuiService.SelectedObject = nil
	end
	Curseur.liberer(CLE_CURSEUR, false)
	joueur:SetAttribute("DialoguePNJ", nil)
	TweenService:Create(g.ombre, LENT, {BackgroundTransparency = 1}):Play()
	TweenService:Create(g.panneau, LENT, {Position = UDim2.new(0.5, 0, 1, 240)}):Play()
	local maSession = session
	task.delay(0.42, function()
		if not ouvert and session == maSession then
			g.gui.Enabled = false
		end
	end)
	if puis then
		task.spawn(puis) -- ouvre la fenêtre choisie (forge, boutique) : elle coupe elle-même les invites proches
	end
	-- l'invite revient un peu après (le E qui a fermé ne relance pas la conversation), et seulement une fois la fenêtre
	-- choisie refermée (sinon elle clignoterait derrière la forge / la boutique)
	local invite = o and o.invite
	if invite then
		task.spawn(function()
			task.wait(0.3)
			local function reprise(): boolean -- un nouveau dialogue avec ce même PNJ gère lui-même son invite
				return ouvert and opts ~= nil and (opts :: Opts).invite == invite
			end
			while Curseur.estLibre() and not reprise() do
				task.wait(0.25)
			end
			if not reprise() and invite.Parent then
				invite.Enabled = true
			end
		end)
	end
end

-- ================= Réplique qui s'écrit =================
local function ecrire(texte: string, maSession: number)
	local g = G :: Gui
	texte = Langue.t(texte) -- traduit avant de mesurer la bulle et d'écrire lettre par lettre
	-- hauteur de la bulle ajustée à la réplique (comme le guide)
	local largeur = math.max(100, g.replique.AbsoluteSize.X)
	local ok, taille = pcall(TextService.GetTextSize, TextService, texte, g.replique.TextSize, g.replique.Font, Vector2.new(largeur, 1000))
	local h = if ok then (taille :: Vector2).Y + 62 else 0
	local mobile = estMobile()
	g.panneau.Size = UDim2.new(if mobile then 0.92 else 0.6, 0, 0, if mobile then math.max(110, h) else math.max(130, h))
	g.replique.Text = texte
	g.replique.MaxVisibleGraphemes = 0
	g.suite.Visible = true
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = g.panneau -- A finit la réplique
	end
	passer = false
	local total = utf8.len(texte) or #texte
	local t0 = os.clock()
	local dernier = 0
	while ouvert and session == maSession and not passer do
		local n = math.floor((os.clock() - t0) * VITESSE)
		g.replique.MaxVisibleGraphemes = n
		if n >= total then
			break
		end
		if n - dernier >= 4 then -- petit « bavardage » discret pendant que le texte s'écrit
			dernier = n
			UI.jouer("frappe")
		end
		task.wait()
	end
	g.replique.MaxVisibleGraphemes = -1
	g.suite.Visible = false
end

-- ================= Boutons de réponse =================
local choisir: (number) -> ()

local function creerBouton(c: Choix, i: number, h: number): TextButton
	local g = G :: Gui
	local actif = c.actif ~= false
	-- l'enveloppe est placée par la liste ; le bouton glisse dedans (entrée animée sans gêner la mise en page)
	local enveloppe = creer("Frame", {Name = "Choix" .. i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), LayoutOrder = i,
		ZIndex = 9, Parent = g.choix})
	local fond = if c.rien then Color3.fromRGB(96, 40, 28) elseif actif then Gloire.BOIS else T.Inactif
	local b = creer("TextButton", {Name = "Bouton", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(70, 0), BackgroundColor3 = fond, Active = actif, Selectable = actif, ZIndex = 10,
		SelectionImageObject = g.selection, Parent = enveloppe}, {coin(0.22)})
	Gloire.bois(b)
	local cadre = Gloire.cadreOr(b, 2)
	cadre.Transparency = if actif then 0 else 0.55
	-- puce numérotée (touche clavier)
	local puce = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(h - 16, h - 16),
		BorderSizePixel = 0, ZIndex = 11, Parent = b}, {coin(0.3), trait(ENCRE, 1.5, 0.2)})
	if actif then
		Gloire.fondOr(puce)
	else
		puce.BackgroundColor3 = T.Gris
	end
	UI.texte({Text = tostring(i), Font = Enum.Font.Fantasy, TextColor3 = Gloire.BOIS_SOMBRE, Position = UDim2.fromScale(0.12, 0.1),
		Size = UDim2.fromScale(0.76, 0.8), ZIndex = 12, Parent = puce}, 22)
	local gauche = h - 2
	local libelle = UI.texte({Text = c.texte, Font = Enum.Font.Fantasy, TextColor3 = if actif then T.Parchemin else Color3.fromRGB(200, 190, 180),
		TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, gauche, 0, if c.detail then 3 else 5),
		Size = UDim2.new(1, -(gauche + 10), if c.detail then 0.58 else 1, if c.detail then -3 else -10), ZIndex = 11, Parent = b}, 24)
	creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Transparency = 0.2, Parent = libelle})
	if c.detail then
		local d = UI.texte({Text = c.detail, Font = Enum.Font.GothamBold, TextColor3 = if actif then Gloire.TITRE else T.Gris,
			TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, gauche, 0.58, -1), Size = UDim2.new(1, -(gauche + 10), 0.36, 0),
			ZIndex = 11, Parent = b}, 15)
		creer("UIStroke", {Thickness = 1, Color = ENCRE, Transparency = 0.35, Parent = d})
	end
	if actif then
		UI.reactif(b, 1.04)
		b.MouseEnter:Connect(function()
			TweenService:Create(cadre, UI.FAST, {Thickness = 3}):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(cadre, UI.FAST, {Thickness = 2}):Play()
		end)
		b.SelectionGained:Connect(function()
			TweenService:Create(UI.echelle(b), UI.FAST, {Scale = 1.04}):Play()
		end)
		b.SelectionLost:Connect(function()
			TweenService:Create(UI.echelle(b), UI.FAST, {Scale = 1}):Play()
		end)
	end
	b.Activated:Connect(function()
		if b.Active then
			choisir(i)
		end
	end)
	-- entrée : glisse depuis la droite, un choix après l'autre
	task.delay((i - 1) * 0.05, function()
		if b.Parent then
			TweenService:Create(b, ENTREE, {Position = UDim2.fromOffset(0, 0)}):Play()
			UI.pop(b, 0.85)
		end
	end)
	return b
end

local function afficherChoix(maSession: number)
	if not (ouvert and session == maSession and opts) then
		return
	end
	local g = G :: Gui
	viderChoix()
	for _, c in (opts :: Opts).choix() do
		table.insert(liste, c)
	end
	local h = if estMobile() then 42 else 50
	g.choix.Size = UDim2.new(if estMobile() then 0.62 else 0.56, 0, 0, #liste * (h + 8) - 8)
	local premier: TextButton? = nil
	for i, c in liste do
		local b = creerBouton(c, i, h)
		table.insert(boutons, b)
		if not premier and b.Active then
			premier = b
		end
	end
	UI.jouer("message", 1.1)
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = premier
	elseif GuiService.SelectedObject == g.panneau then
		GuiService.SelectedObject = nil
	end
end

choisir = function(i: number)
	local c = liste[i]
	if not (ouvert and c and c.actif ~= false) or occupe then
		return
	end
	local b = boutons[i]
	if b then
		UI.pop(b, 0.9)
	end
	UI.jouer("clic")
	if c.ferme or c.rien or not c.agir then
		fermer(c.agir)
		return
	end
	occupe = true
	local maSession = session
	viderChoix()
	local g = G :: Gui
	g.replique.Text = "…"
	g.replique.MaxVisibleGraphemes = -1
	task.spawn(function()
		local agir = c.agir :: () -> string?
		local ok, reponse = pcall(agir)
		occupe = false
		if not (ouvert and session == maSession) then
			return
		end
		local o = opts :: Opts
		local texte = if ok and type(reponse) == "string" and reponse ~= "" then reponse else o.repliques[math.random(#o.repliques)]
		ecrire(texte, maSession)
		afficherChoix(maSession)
	end)
end

-- ================= Entrées =================
local function brancherEntrees()
	UserInputService.InputBegan:Connect(function(input, traite)
		if not ouvert then
			return
		end
		local k = input.KeyCode
		-- Échap / B : « rien » (même si Roblox a déjà traité la touche)
		if k == Enum.KeyCode.Escape or k == Enum.KeyCode.ButtonB then
			fermer(nil)
			return
		end
		if traite or UserInputService:GetFocusedTextBox() then
			return
		end
		local g = G :: Gui
		if g.suite.Visible and TOUCHES_PASSER[k] then
			if not passer then UI.jouer("passer") end
			passer = true
		elseif TOUCHES_CHOIX[k] and #liste > 0 then
			choisir(TOUCHES_CHOIX[k])
		end
	end)
	-- Échap ouvre le menu Roblox : on part aussi
	GuiService.MenuOpened:Connect(function()
		if ouvert then
			fermer(nil)
		end
	end)
	local g = G :: Gui
	g.panneau.Activated:Connect(function()
		if g.suite.Visible then
			if not passer then UI.jouer("passer") end
			passer = true
		end
	end)
end

-- ================= API =================
function Dialogue.estOuvert(): boolean
	return ouvert
end

function Dialogue.fermer()
	fermer(nil)
end

function Dialogue.ouvrir(o: Opts)
	if ouvert then
		return
	end
	local premiere = G == nil
	local g = construire()
	if premiere then
		brancherEntrees()
	end
	ouvert = true
	session += 1
	local maSession = session
	opts = o
	occupe = false
	viderChoix()
	ajuster(g)
	if o.invite then
		o.invite.Enabled = false
	end
	Curseur.liberer(CLE_CURSEUR, true)
	joueur:SetAttribute("DialoguePNJ", o.nom)
	g.nom.Text, g.role.Text = string.upper(o.nom), o.role
	g.initiale.Text = string.sub(o.nom, 1, 1)
	-- un ViewportFrame par PNJ (UI.portrait garde le modèle en cache dans la vue)
	for service, v in g.vues do
		v.Visible = service == o.service
	end
	local vue = g.vues[o.service]
	if not vue then
		vue = creer("ViewportFrame", {Name = "Vue" .. o.service, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6,
			Parent = g.medaillon}, {coin(0.5)})
		g.vues[o.service] = vue :: ViewportFrame
	end
	g.initiale.Visible = not UI.portrait(o.service, vue :: ViewportFrame)
	g.replique.Text = ""
	g.suite.Visible = false
	g.panneau.Position = UDim2.new(0.5, 0, 1, 240)
	g.gui.Enabled = true
	TweenService:Create(g.ombre, LENT, {BackgroundTransparency = 0}):Play()
	TweenService:Create(g.panneau, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, -20)}):Play()
	UI.pop(g.medaillon, 0.6)
	UI.jouer("message")
	task.spawn(function()
		task.wait(0.3)
		if not (ouvert and session == maSession) then
			return
		end
		ecrire(o.repliques[math.random(#o.repliques)], maSession)
		afficherChoix(maSession)
	end)
	-- on s'éloigne ou on meurt : la conversation s'arrête
	task.spawn(function()
		while ouvert and session == maSession do
			task.wait(0.3)
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
			local present = racine ~= nil and racine:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0
			if present and o.position and racine and racine:IsA("BasePart") then
				present = (racine.Position - o.position).Magnitude <= DISTANCE
			end
			if ouvert and session == maSession and not present then
				fermer(nil)
			end
		end
	end)
end

-- ================= Choix communs (réparation / amélioration, serveur : OutilsAtelier) =================
local function demanderOutils(genre: string, action: string): string?
	local ev = ReplicatedStorage:FindFirstChild("Outils")
	if not (ev and ev:IsA("RemoteEvent")) then
		return "Mon établi n'est pas encore prêt. Repasse dans un instant !"
	end
	local reponse: any = nil
	local conn = ev.OnClientEvent:Connect(function(r)
		reponse = r
	end)
	ev:FireServer(genre, action)
	local t0 = os.clock()
	while reponse == nil and os.clock() - t0 < 4 do
		task.wait()
	end
	conn:Disconnect()
	if type(reponse) ~= "table" then
		return "Doucement, une chose à la fois ! Approche-toi de l'établi et redemande-moi."
	end
	local message = tostring(reponse.message or "")
	if reponse.ok == true then
		UI.jouer("succes")
		return "Et voilà, du beau travail ! " .. message
	end
	UI.jouer("metal", 0.8)
	return message .. "."
end

local function pourcentUsure(genre: string): string
	local u = joueur:GetAttribute("Usure" .. genre)
	return if type(u) == "number" then string.format(" · état %d %%", u) else ""
end

function Dialogue.choixReparer(genre: string): Choix
	local cout = joueur:GetAttribute("Reparation" .. genre)
	local detail, actif
	if type(cout) ~= "number" then
		detail, actif = if genre == "Pioche" then "Aucune pioche équipée" else "Équipe d'abord une épée forgée", false
	elseif cout <= 0 then
		detail, actif = if genre == "Pioche" then "Ta pioche est comme neuve" else "Ton épée est comme neuve", false
	else
		detail, actif = UI.milliers(cout) .. " pièces" .. pourcentUsure(genre), true
	end
	return {texte = if genre == "Pioche" then "Réparer ma pioche" else "Réparer mon épée", detail = detail, actif = actif,
		agir = function()
			return demanderOutils(genre, "Reparer")
		end}
end

-- Seules les pioches s'améliorent (02/12)
function Dialogue.choixAmeliorer(genre: string): Choix
	local cout = joueur:GetAttribute("Amelioration" .. genre)
	local n = (tonumber(joueur:GetAttribute("Niveau" .. genre)) or 0) + 1
	if type(cout) ~= "string" then
		return {texte = "Améliorer ma pioche", detail = "Aucune pioche équipée", actif = false}
	elseif cout == "" then
		return {texte = "Améliorer ma pioche", detail = "Déjà au maximum (+" .. (n - 1) .. ")", actif = false}
	end
	return {texte = string.format("Améliorer ma pioche (+%d)", n), detail = cout, actif = true, agir = function()
		return demanderOutils(genre, "Ameliorer")
	end}
end

function Dialogue.choixRien(): Choix
	return {texte = "Non, rien, c'est bon", rien = true, ferme = true}
end

return Dialogue
