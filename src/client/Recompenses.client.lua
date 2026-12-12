-- Récompense unique « +200 pièces » · SCRIPT CLIENT (fenêtre refaite le 08/12 : plus vivante, plus envie de cliquer)
-- Scène : rayons dorés qui tournent, pile de pièces qui flotte avec une pièce qui tourne sur elle-même, étincelles qui
-- montent, gros montant doré, étiquette « GRATUIT », bouton vert qui bat. Après réclamation : pluie de pièces, puis les
-- boutons « J'aime » / « Favori » (la récompense ne dépend PAS d'un J'aime ou d'un favori : elle est donnée à tous).
-- Serveur : Partage › Recompenses (REMOTE, ATTRIBUT, OUVERTURE, PIECES, PLACE_ACCUEIL).

local AvatarEditorService = game:GetService("AvatarEditorService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleBoutique = require(script.Parent:WaitForChild("StyleBoutique"))

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")
local creer = UI.creer
local coin = UI.coin
local trait = UI.trait

local OR = Color3.fromRGB(255, 200, 60)
local OR_CLAIR = Color3.fromRGB(255, 244, 170)
local OR_FONCE = Color3.fromRGB(196, 110, 14)
local ENCRE = Color3.fromRGB(34, 18, 6)
local VERT = Color3.fromRGB(56, 170, 82)
local CREME = Color3.fromRGB(255, 246, 222)

local gui = creer("ScreenGui", {
	Name = "Recompenses",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	-- Le guide de découverte (ordre 40) utilise une zone de clic plein écran.
	DisplayOrder = 41,
	Parent = playerGui,
})
local fenetre = StyleNain.fenetre(gui, {
	nom = "Recompenses",
	titre = "Récompenses",
	taille = Vector2.new(0.72, 0.72),
	max = Vector2.new(720, 460),
})

local boucles: {Tween} = {}

-- ================= Fond de scène : rayons et lueur =================
local scene = creer("Frame", {Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(28, 16, 8),
	ClipsDescendants = true, Parent = fenetre.contenu}, {coin(0.02),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 70, 26)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(62, 34, 14)), ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 13, 6))})})})
local CENTRE = UDim2.fromScale(0.5, 0.3)
local lueur = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = CENTRE, Size = UDim2.fromScale(0.9, 0.9),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = OR, BackgroundTransparency = 0.55, Parent = scene}, {coin(0.5),
	creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.55, 0.75),
		NumberSequenceKeypoint.new(1, 1)})})})
local rayons: {Frame} = {}
for i = 1, 10 do
	rayons[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = CENTRE, Size = UDim2.new(0, 1100, 0, 34),
		BackgroundColor3 = OR_CLAIR, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = scene},
		{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.6),
			NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1)})})})
end

-- ================= Pile de pièces =================
local pile = creer("Frame", {Name = "Pile", AnchorPoint = Vector2.new(0.5, 0.5), Position = CENTRE, Size = UDim2.fromScale(0.36, 0.36),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Parent = scene})
local echellePile = creer("UIScale", {Parent = pile})

local function piece(parent: Instance, pos: UDim2, taille: number, z: number): Frame
	local p = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromScale(taille, taille),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z, Parent = parent}, {coin(0.5), trait(ENCRE, 3),
		creer("UIGradient", {Rotation = 60, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, OR_CLAIR),
			ColorSequenceKeypoint.new(0.5, OR), ColorSequenceKeypoint.new(1, OR_FONCE)})})})
	-- tranche intérieure et reflet
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72),
		BackgroundTransparency = 1, ZIndex = z, Parent = p}, {coin(0.5), trait(OR_FONCE, 2.5, 0.15)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.3), Size = UDim2.fromScale(0.3, 0.14),
		Rotation = -35, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45, ZIndex = z, Parent = p}, {coin(0.5)})
	-- gemme gravée au centre
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3),
		Rotation = 45, BackgroundColor3 = OR_FONCE, ZIndex = z, Parent = p}, {trait(Color3.fromRGB(120, 60, 6), 2),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(OR, OR_FONCE)})})
	return p
end
-- pièces couchées derrière, puis la grosse pièce qui tourne devant
piece(pile, UDim2.fromScale(0.22, 0.72), 0.46, 2)
piece(pile, UDim2.fromScale(0.8, 0.7), 0.42, 2)
piece(pile, UDim2.fromScale(0.5, 0.82), 0.44, 3)
local grosse = piece(pile, UDim2.fromScale(0.5, 0.42), 0.78, 4)

-- étiquette « GRATUIT » qui se dandine
local etiquette = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.95, 0.08), Size = UDim2.fromScale(0.62, 0.24),
	BackgroundColor3 = Color3.fromRGB(214, 46, 40), Rotation = 14, ZIndex = 6, Parent = pile}, {coin(0.3), trait(ENCRE, 3),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 120, 100), Color3.fromRGB(170, 20, 20))})})
local texteEtiquette = UI.texte({Text = "GRATUIT", Font = Enum.Font.LuckiestGuy, TextColor3 = CREME, Size = UDim2.fromScale(1, 1),
	ZIndex = 7, Parent = etiquette}, 40)
creer("UIPadding", {PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.12, 0), PaddingLeft = UDim.new(0.08, 0),
	PaddingRight = UDim.new(0.08, 0), Parent = etiquette})
creer("UIStroke", {Thickness = 2, Color = ENCRE, Parent = texteEtiquette})

-- étincelles qui montent
local etincelles: {{f: Frame, x: number, v: number, p: number}} = {}
for i = 1, 14 do
	local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = OR_CLAIR,
		BorderSizePixel = 0, ZIndex = 2, Parent = scene})
	table.insert(etincelles, {f = f, x = math.random() * 0.9 + 0.05, v = 0.08 + math.random() * 0.1, p = math.random()})
end

-- ================= Montant =================
local montant = UI.texte({Name = "Montant", Text = "+" .. UI.milliers(Recompenses.PIECES), Font = Enum.Font.LuckiestGuy,
	TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.6, 0.17),
	ZIndex = 5, Parent = scene}, 80)
montant:SetAttribute("PasTraduire", true)
creer("UIStroke", {Thickness = 4, Color = ENCRE, Parent = montant})
local refletMontant = creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, OR_CLAIR),
	ColorSequenceKeypoint.new(0.55, OR), ColorSequenceKeypoint.new(1, OR_FONCE)}), Parent = montant})
local unite = UI.texte({Text = "PIÈCES D'OR", Font = Enum.Font.GothamBlack, TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.69), Size = UDim2.fromScale(0.5, 0.06), ZIndex = 5, Parent = scene}, 22)
creer("UIStroke", {Thickness = 2, Color = ENCRE, Parent = unite})

local statut = UI.texte({Name = "Statut", Text = "", Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(240, 220, 180),
	TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.755), Size = UDim2.fromScale(0.86, 0.055),
	ZIndex = 5, Parent = scene}, 17)

-- ================= Bouton principal =================
local principal = UI.boutonPrincipal({Name = "Recuperer", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.83),
	Size = UDim2.fromScale(0.62, 0.13), BackgroundColor3 = VERT, ZIndex = 5, Parent = scene}, boucles)
local recuperer = principal.bouton
local echelleBouton = recuperer:FindFirstChildOfClass("UIScale") or creer("UIScale", {Parent = recuperer})

-- ================= Après réclamation : soutien (J'aime / favori) =================
local conseil = UI.texte({Name = "Conseil", Text = "Un J’aime ou un favori sur Roblox aide Mine Kingdom à grandir.",
	Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(240, 220, 180), TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.755), Size = UDim2.fromScale(0.86, 0.055), Visible = false, ZIndex = 5, Parent = scene}, 16)
local function boutonSoutien(nom: string, texte: string, couleur: Color3, x: number): TextButton
	local b = StyleNain.bouton({Name = nom, Text = texte, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(x, 0.83), Size = UDim2.fromScale(0.4, 0.13), Visible = false, ZIndex = 5, Parent = scene}, couleur, 20)
	return b
end
local aimer = boutonSoutien("Aimer", "Aimer le jeu", Color3.fromRGB(58, 120, 200), 0.28)
local favori = boutonSoutien("Favori", "Ajouter aux favoris", Color3.fromRGB(214, 140, 30), 0.72)

-- ================= Animation =================
local t0 = os.clock()
local lien: RBXScriptConnection? = nil
local function animer()
	local t = os.clock() - t0
	for i, r in rayons do
		r.Rotation = t * 14 + i * 18
	end
	lueur.BackgroundTransparency = 0.5 + 0.12 * math.sin(t * 2)
	-- la pile flotte, la grosse pièce tourne sur elle-même (largeur qui suit |cos|)
	pile.Position = CENTRE + UDim2.fromScale(0, 0.015 * math.sin(t * 2.2))
	local tour = math.cos(t * 2.4)
	grosse.Size = UDim2.fromScale(0.78 * math.max(0.12, math.abs(tour)), 0.78)
	etiquette.Rotation = 14 + 5 * math.sin(t * 3.1)
	refletMontant.Offset = Vector2.new(0, 0.15 * math.sin(t * 3))
	montant.Rotation = math.sin(t * 1.7) * 2
	-- le bouton bat doucement pour appeler le clic
	if recuperer.Visible and recuperer.Active then
		local b = math.max(0, math.sin(t * 4.2))
		echelleBouton.Scale = 1 + 0.045 * b * b
	end
	for _, e in etincelles do
		local y = 1 - ((t * e.v + e.p) % 1)
		e.f.Position = UDim2.fromScale(e.x + 0.02 * math.sin(t * 2 + e.p * 6), y)
		e.f.BackgroundTransparency = 1 - math.sin(y * math.pi) * 0.85
		e.f.Rotation = 45 + t * 90
	end
end
local function lancer(oui: boolean)
	if oui and not lien then
		t0 = os.clock()
		lien = RunService.RenderStepped:Connect(animer)
		for _, tw in boucles do
			tw:Play()
		end
	elseif not oui and lien then
		lien:Disconnect()
		lien = nil
		for _, tw in boucles do
			tw:Pause()
		end
	end
end
fenetre.surFermeture.Event:Connect(function()
	lancer(false)
end)

-- ================= État =================
local remote = ReplicatedStorage:WaitForChild(Recompenses.REMOTE) :: RemoteFunction
local enCours = false
local reclamee = joueur:GetAttribute(Recompenses.ATTRIBUT) == true
local creditee = false

local function afficher(erreur: string?)
	local pret = joueur:GetAttribute("DonneesChargees") == true
	statut.Text = if creditee
		then "Tes pièces sont dans ta bourse. Merci d'être là !"
		elseif reclamee then "Tu as déjà reçu ce cadeau."
		elseif erreur then erreur
		elseif pret then "Un cadeau de bienvenue, rien qu'à toi !"
		else "Ton profil est en cours de chargement."
	local actif = pret and not reclamee and not enCours
	principal.definir(if reclamee then "RÉCUPÉRÉ" elseif enCours then "RÉCUPÉRATION…" else "RÉCUPÉRER MES PIÈCES", VERT, actif)
	recuperer.Selectable = actif
	if not actif then
		echelleBouton.Scale = 1
	end
	local afficherSoutien = reclamee and not enCours
	recuperer.Visible = not afficherSoutien
	aimer.Visible = afficherSoutien
	favori.Visible = afficherSoutien
	conseil.Visible = afficherSoutien and not creditee
	statut.Visible = not conseil.Visible
	montant.TextTransparency = if reclamee and not creditee then 0.35 else 0
	etiquette.Visible = not reclamee
end

local function reclamer()
	if enCours or reclamee or joueur:GetAttribute("DonneesChargees") ~= true then
		return
	end
	enCours = true
	afficher()
	local ok, resultat = pcall(function()
		return remote:InvokeServer()
	end)
	enCours = false
	if not ok or resultat == "attente" then
		afficher("Impossible de récupérer le cadeau. Réessaie dans un instant.")
		UI.secouer(recuperer, 8)
		return
	end
	if resultat == "creditee" or resultat == "reclamee" then
		reclamee = true
		creditee = resultat == "creditee"
	end
	if creditee then
		UI.jouer("recuperer")
		UI.celebrer(scene, OR)
		StyleBoutique.pluiePieces(scene, Vector2.new(0.5, 0.3), 30, 40)
		echellePile.Scale = 1.35
		TweenService:Create(echellePile, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		UI.pop(montant, 0.6)
	end
	afficher()
end

recuperer.Activated:Connect(reclamer)
aimer.Activated:Connect(function()
	conseil.Visible, statut.Visible = true, false
	conseil.Text = "Sur la page Roblox de Mine Kingdom, clique sur le pouce levé."
end)
favori.Activated:Connect(function()
	local ok = pcall(function()
		AvatarEditorService:PromptSetFavorite(Recompenses.PLACE_ACCUEIL, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		conseil.Visible, statut.Visible = true, false
		conseil.Text = "Tu peux ajouter Mine Kingdom aux favoris depuis la page Roblox du jeu."
	end
end)
AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(resultat)
	if fenetre.estOuverte() and favori.Visible and resultat == Enum.AvatarPromptResult.Failed then
		conseil.Visible, statut.Visible = true, false
		conseil.Text = "Tu peux ajouter Mine Kingdom aux favoris depuis la page Roblox du jeu."
	end
end)
joueur:GetAttributeChangedSignal(Recompenses.ATTRIBUT):Connect(function()
	reclamee = joueur:GetAttribute(Recompenses.ATTRIBUT) == true
	afficher()
end)
joueur:GetAttributeChangedSignal("DonneesChargees"):Connect(function()
	afficher()
end)

afficher()
-- Un déclenchement par connexion. Le GUI reste présent après une réapparition.
local ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
while type(ouverture) ~= "number" do
	joueur:GetAttributeChangedSignal(Recompenses.OUVERTURE):Wait()
	ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
end
task.delay(math.max(0, ouverture - workspace:GetServerTimeNow()), function()
	-- 12/12 : plus jamais d'ouverture automatique une fois les 200 pièces prises (elle revenait à chaque connexion)
	local attente = os.clock()
	while joueur:GetAttribute("DonneesChargees") ~= true and os.clock() - attente < 20 do
		task.wait(0.5)
	end
	if joueur:GetAttribute(Recompenses.ATTRIBUT) == true then return end
	local cadeauDuJour = playerGui:FindFirstChild("Retention")
	if cadeauDuJour then
		local changement = cadeauDuJour:GetAttributeChangedSignal("CadeauDuJourEnCours")
		while cadeauDuJour:GetAttribute("CadeauDuJourEnCours") do
			changement:Wait()
			task.wait() -- La touche Échap qui ferme le cadeau ne doit pas fermer le bonus.
		end
	end
	if joueur:GetAttribute(Recompenses.ATTRIBUT) == true then return end
	fenetre.ouvrir()
	lancer(true)
	afficher()
end)
