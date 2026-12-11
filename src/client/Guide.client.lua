-- Guide de découverte · SCRIPT CLIENT (scènes : Partage › Guide ; sauvegarde : Guide.server.lua)
-- Une scène se joue une seule fois, au moment où le joueur découvre quelque chose : bandes noires qui glissent, un nain du
-- village (portrait 3D) qui parle avec un texte qui s'écrit, « Continuer » d'un clic ou d'un toucher. Les scènes vues sont
-- envoyées au serveur (remote « GuideVu ») et ne se rejouent plus, même après une reconnexion (attribut « GuideVu »).
-- Pendant une scène, l'attribut local « GuideActif » est vrai : la fenêtre du cadeau du jour attend la fin.
-- Déclencheurs : arrivée (bienvenue), 1er minerai dans le sac, sac plein, outil usé, 1er niveau de carnet,
-- 1re expédition en grotte. (Plus de message à l'obtention d'une pioche depuis le 01/12.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Guide = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Guide"))
local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))
local T = UI.T

local joueur = Players.LocalPlayer
local ENCRE = Color3.fromRGB(18, 10, 6)
local VITESSE = 55 -- lettres par seconde

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end

-- ================= Mise en scène =================
local gui = Instance.new("ScreenGui")
gui.Name = "GuideDecouverte"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 40
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = joueur:WaitForChild("PlayerGui")

local barreHaut = creer("Frame", {Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui})
local barreBas = creer("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0),
	BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui})
-- toute la surface sert de bouton « continuer »
local zone = creer("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = gui})

-- 01/12 : panneau plus petit (680 px de large au plus) mais texte plus gros (taille fixe, hauteur ajustée au texte)
local panneau = creer("Frame", {Name = "Panneau", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.new(0.6, 0, 0, 130), BackgroundColor3 = Color3.fromRGB(62, 38, 22), ZIndex = 3, Parent = gui},
	{coin(0.1), trait(ENCRE, 4), creer("UISizeConstraint", {MaxSize = Vector2.new(680, 260)}),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 232, 205), Color3.fromRGB(140, 110, 88))})})
UI.bandeFer(panneau, UDim2.new(0, 120, 0, -6), UDim2.new(1, -160, 0, 10), 6)
-- portrait : médaillon cerclé de fer
local medaillon = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -18, 0.5, -8), Size = UDim2.fromOffset(112, 112),
	BackgroundColor3 = Color3.fromRGB(30, 22, 16), ZIndex = 5, Parent = panneau}, {coin(0.5), trait(Color3.fromRGB(150, 150, 158), 5)})
local vue = creer("ViewportFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6, Parent = medaillon}, {coin(0.5)})
local initiale = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = T.Or, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = medaillon}, 80)
-- plaque du nom
local plaqueNom = creer("Frame", {Position = UDim2.new(0, 108, 0, -20), Size = UDim2.fromOffset(250, 38), BackgroundColor3 = Color3.fromRGB(40, 24, 14),
	ZIndex = 6, Parent = panneau}, {coin(0.25), trait(T.Or, 2),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(110, 76, 44), Color3.fromRGB(40, 24, 14))})})
local nom = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = T.Or, Position = UDim2.fromOffset(10, 2), Size = UDim2.new(0.5, -10, 1, -4),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = plaqueNom}, 26)
UI.dore(nom, 2)
local role = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.5, -10, 1, -16),
	TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7, Parent = plaqueNom}, 14)
local replique = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 150, 0, 28), Size = UDim2.new(1, -172, 1, -62), ZIndex = 6, Parent = panneau}, 22)
replique.TextScaled = false -- taille fixe : le texte ne rapetisse plus dans le panneau réduit
replique.TextSize = 26
creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Transparency = 0.3, Parent = replique})
local suite = UI.texte({Text = "Passer >>>", Font = Enum.Font.Fantasy, TextColor3 = T.Or, AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -8), Size = UDim2.fromOffset(200, 24), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6, Parent = panneau}, 20)
TweenService:Create(suite, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {TextTransparency = 0.6}):Play()

local function ajuster()
	local mobile = StyleNain.estMobile()
	panneau.Size = if mobile then UDim2.new(0.92, 0, 0, 110) else UDim2.new(0.6, 0, 0, 130)
	medaillon.Size = if mobile then UDim2.fromOffset(84, 84) else UDim2.fromOffset(112, 112)
	local x = if mobile then 76 else 108
	plaqueNom.Position = UDim2.new(0, x, 0, -20)
	replique.TextSize = if mobile then 20 else 26
	replique.Position, replique.Size = UDim2.new(0, x + 4, 0, 26), UDim2.new(1, -(x + 22), 1, -58)
	suite.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Passer >>>" else "Passer >>>" -- même texte partout (demande joueur)
end

local avancer = Instance.new("BindableEvent")
zone.Activated:Connect(function()
	avancer:Fire()
end)
UserInputService.InputBegan:Connect(function(input, traite)
	if gui.Enabled and not traite and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.E
		or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.ButtonX) then
		avancer:Fire()
	end
end)

local LENT = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function jouer(scene: Guide.Scene)
	ajuster()
	joueur:SetAttribute("GuideActif", true)
	Curseur.liberer("Guide", true)
	gui.Enabled = true
	nom.Text, role.Text = string.upper(scene.nom), scene.role
	initiale.Text = string.sub(scene.nom, 1, 1)
	initiale.Visible = not UI.portrait(scene.pnj, vue)
	panneau.Position = UDim2.new(0.5, 0, 1, 220)
	TweenService:Create(barreHaut, LENT, {Size = UDim2.fromScale(1, 0.1)}):Play()
	TweenService:Create(barreBas, LENT, {Size = UDim2.fromScale(1, 0.1)}):Play()
	TweenService:Create(panneau, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 1, -20)}):Play()
	UI.jouer("metal")
	task.wait(0.35)
	for _, texteFr in scene.repliques do
		local texte = Langue.t(texteFr) -- traduit avant de mesurer le panneau et d'écrire lettre par lettre
		-- hauteur du panneau ajustée à la réplique (texte gros, panneau juste assez grand)
		local largeur = math.max(100, replique.AbsoluteSize.X)
		local ok, taille = pcall(TextService.GetTextSize, TextService, texte, replique.TextSize, replique.Font, Vector2.new(largeur, 1000))
		local h = if ok then (taille :: Vector2).Y + 62 else 0
		local mobile = StyleNain.estMobile()
		panneau.Size = UDim2.new(if mobile then 0.92 else 0.6, 0, 0, if mobile then math.max(110, h) else math.max(130, h))
		replique.Text = texte
		replique.MaxVisibleGraphemes = 0
		suite.Visible = false
		local total = utf8.len(texte) or #texte
		local fini = false
		local conn = avancer.Event:Connect(function()
			fini = true
		end)
		local t0 = os.clock()
		local dernier = 0
		while not fini do
			local n = math.floor((os.clock() - t0) * VITESSE)
			replique.MaxVisibleGraphemes = n
			if n >= total then break end
			if n - dernier >= 4 then -- touche de clavier tant que le texte s'écrit, plus rien une fois fini
				dernier = n
				UI.jouer("frappe")
			end
			task.wait()
		end
		conn:Disconnect()
		replique.MaxVisibleGraphemes = -1
		suite.Visible = true
		task.wait(0.15) -- évite qu'un double clic saute la réplique suivante
		-- 11/12 : scène du tuto : se ferme seule (scene.auto secondes), un appui la passe plus vite
		local passe = false
		local suivant = avancer.Event:Once(function() passe = true end)
		local limite = if scene.auto then os.clock() + scene.auto else math.huge
		while not passe and os.clock() < limite do task.wait() end
		suivant:Disconnect()
		UI.jouer("passer")
	end
	TweenService:Create(barreHaut, LENT, {Size = UDim2.fromScale(1, 0)}):Play()
	TweenService:Create(barreBas, LENT, {Size = UDim2.fromScale(1, 0)}):Play()
	local sortie = TweenService:Create(panneau, LENT, {Position = UDim2.new(0.5, 0, 1, 220)})
	sortie:Play()
	sortie.Completed:Wait()
	gui.Enabled = false
	Curseur.liberer("Guide", false)
	joueur:SetAttribute("GuideActif", nil)
end

-- ================= File d'attente et mémoire =================
local vus: {[string]: boolean} = {}
local file: {string} = {}
local enCours = false

local function lireVus()
	local a = joueur:GetAttribute("GuideVu")
	if type(a) == "string" then
		for cle in string.gmatch(a, "[^,]+") do
			vus[cle] = true
		end
	end
end
joueur:GetAttributeChangedSignal("GuideVu"):Connect(lireVus)

local function traiter()
	if enCours then return end
	enCours = true
	while #file > 0 do
		-- une autre fenêtre est ouverte (boutique, forge…) : on attend qu'elle se ferme
		while Curseur.estLibre() do
			task.wait(0.5)
		end
		local cle = table.remove(file, 1)
		local scene = Guide.SCENES[cle]
		if scene then
			local ev = ReplicatedStorage:FindFirstChild("GuideVu")
			if ev and ev:IsA("RemoteEvent") then
				ev:FireServer(cle) -- noté tout de suite : même si le joueur quitte pendant la scène, elle ne revient pas
			end
			jouer(scene)
			task.wait(0.6)
		end
	end
	enCours = false
end

local function decouvrir(cle: string, delai: number?)
	if vus[cle] or not Guide.existe(cle) or table.find(file, cle) then return end
	vus[cle] = true
	task.delay(delai or 0, function()
		table.insert(file, cle)
		traiter()
	end)
end

-- ================= Déclencheurs =================
task.spawn(function()
	while not joueur:GetAttribute("DonneesChargees") or joueur:GetAttribute("GuideVu") == nil do
		task.wait(0.5)
	end
	lireVus()
	-- Tutoriel guidé (Tutoriel.client.lua) : il demande ses propres scènes par l'attribut local « GuideDemande »
	local function demande()
		local cle = joueur:GetAttribute("GuideDemande")
		if type(cle) == "string" then
			joueur:SetAttribute("GuideDemande", nil)
			decouvrir(cle, 0)
		end
	end
	joueur:GetAttributeChangedSignal("GuideDemande"):Connect(demande)
	demande()
	-- 11/12 : objectif « Explore une grotte ! » (Partage › TutoParcours) : Brom présente les grottes coop
	local TutoParcours = require(game:GetService("ReplicatedStorage"):WaitForChild("Partage"):WaitForChild("TutoParcours"))
	local numeroGrotte = 0
	for i, o in TutoParcours.OBJECTIFS do
		if o.id == "grotte" then numeroGrotte = i end
	end
	local function objectifGrotte()
		if numeroGrotte > 0 and joueur:GetAttribute("ObjectifDebutant") == numeroGrotte then decouvrir("invitationGrottes", 2.5) end
	end
	joueur:GetAttributeChangedSignal("ObjectifDebutant"):Connect(objectifGrotte)
	objectifGrotte()
	-- un nouveau joueur suit le tutoriel : son intro remplace la scène « bienvenue »
	local t0 = os.clock()
	-- 10/12 : on attend aussi le chargement du profil (sans accès aux API en Studio, 4 essais DataStore = plusieurs
	-- secondes) : sinon la vieille scène « bienvenue » passait à la place du tuto
	while joueur:GetAttribute("TutoDecide") == nil
		and (os.clock() - t0 < 6 or not joueur:GetAttribute("DonneesChargees")) and os.clock() - t0 < 45 do
		task.wait(0.2)
	end
	if not joueur:GetAttribute("TutoActif") then
		decouvrir("bienvenue", 1.5)
	end

	local sac = joueur:GetAttribute("SacTotal") or 0
	joueur:GetAttributeChangedSignal("SacTotal"):Connect(function()
		local n = joueur:GetAttribute("SacTotal") or 0
		if n > sac and not joueur:GetAttribute("TutoActif") then decouvrir("minerai", 0.8) end -- le tutoriel guide déjà le minage
		sac = n
	end)
	joueur:GetAttributeChangedSignal("SacPlein"):Connect(function()
		decouvrir("sacPlein", 0.3)
	end)
	-- 01/12 : plus aucun message à l'obtention d'une pioche (ni Liesel « pioche », ni Margot « legende »)
	local niveau = joueur:GetAttribute("CarnetNiveau") or 0
	joueur:GetAttributeChangedSignal("CarnetNiveau"):Connect(function()
		local n = joueur:GetAttribute("CarnetNiveau") or 0
		if n > niveau and n >= 1 then decouvrir("carnet", 2.5) end
		niveau = n
	end)
	joueur:GetAttributeChangedSignal("GrotteDepart"):Connect(function()
		if joueur:GetAttribute("GrotteDepart") ~= nil then
			decouvrir("grotte", 9) -- après l'écran de chargement de la grotte
		end
	end)
end)
