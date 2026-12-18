-- Récompense unique « +400 pièces » · SCRIPT CLIENT (habillage de la maquette d'Owen le 16/12 : assets/recompense/)
-- Cadre doré à gemmes violettes et bois, ruban violet « RÉCOMPENSE », croix rouge ronde, étiquette « GRATUIT », pile de
-- pièces qui flotte devant des rayons dorés qui tournent, étincelles, gros « +400 » doré, bouton vert qui bat. Après
-- réclamation : pluie de pièces, bouton « ✔ RÉCUPÉRÉ », puis « Aimer le jeu » (bleu) et « Ajouter aux favoris » (violet).
-- 18/12 : il faut D'ABORD « Aimer le jeu » puis « Rejoindre le groupe » (étapes cochées), sinon le bouton reste fermé.
-- Le serveur vérifie le groupe (Recompenses.GROUPE) ; le J'aime n'est pas vérifiable par un jeu Roblox.
-- Images : planche assets/recompense/planche_recompense.png (outils/recompense/planche_recompense.py), importée au nom du
-- groupe (IMAGE ; rectangles dans PLANCHE). Serveur : Partage › Recompenses (REMOTE, ATTRIBUT, OUVERTURE, PIECES, PLACE_ACCUEIL).

local GroupService = game:GetService("GroupService")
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

local IMAGE = "rbxassetid://96901813958881"
local PLANCHE: {[string]: {number}} = { -- x, y, largeur, hauteur dans la planche 1024 x 1024
	cadre = {0, 0, 470, 587},
	ruban = {470, 0, 542, 130},
	pile = {470, 142, 453, 235},
	piece = {470, 394, 200, 193},
	pouce = {672, 394, 160, 158},
	etoile = {832, 394, 169, 156},
	bouton = {0, 590, 455, 118},
	etiquette = {460, 590, 214, 118},
	lueur = {680, 590, 128, 128},
	etincelle = {820, 590, 96, 96},
	rayon = {0, 720, 512, 48},
}

local OR = Color3.fromRGB(255, 200, 60)
local OR_CLAIR = Color3.fromRGB(255, 244, 170)
local OR_FONCE = Color3.fromRGB(196, 110, 14)
local ENCRE = Color3.fromRGB(46, 22, 8)
local CREME = Color3.fromRGB(255, 240, 206)
local BLANC = Color3.new(1, 1, 1)

-- image découpée dans la planche
local function image(nom: string, props: {[string]: any}): ImageLabel
	local r = PLANCHE[nom]
	props.Image, props.BackgroundTransparency = IMAGE, 1
	props.ImageRectOffset, props.ImageRectSize = Vector2.new(r[1], r[2]), Vector2.new(r[3], r[4])
	return creer(props.Classe or "ImageLabel", (function()
		props.Classe = nil
		return props
	end)())
end
-- texte en lettres de jeu, contour foncé
local function texte(props: {[string]: any}, taille: number, contour: number?): TextLabel
	props.Font = props.Font or Enum.Font.LuckiestGuy
	props.TextColor3 = props.TextColor3 or BLANC
	local l = UI.texte(props, taille)
	creer("UIStroke", {Thickness = contour or 2, Color = ENCRE, Parent = l})
	return l
end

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
	titre = "Récompense",
	taille = Vector2.new(0.5, 0.86),
	max = Vector2.new(520, 650),
})

-- ================= Habillage de la maquette =================
local cadre = fenetre.cadre
for _, o in cadre:GetChildren() do
	if o:IsA("GuiObject") and o ~= fenetre.contenu and o ~= fenetre.fermer then
		o.Visible = false
	elseif o:IsA("UIStroke") or o:IsA("UIGradient") then
		o.Enabled = false
	end
end
cadre.BackgroundTransparency = 1
creer("UIAspectRatioConstraint", {AspectRatio = PLANCHE.cadre[3] / PLANCHE.cadre[4], Parent = cadre})
image("cadre", {Name = "Cadre", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = cadre})
-- l'intérieur (bois) : la scène y est découpée
local scene = fenetre.contenu
scene.BackgroundTransparency = 1
for _, o in scene:GetChildren() do
	if o:IsA("UIStroke") or o:IsA("UIGradient") then
		o.Enabled = false
	end
end
scene.Position, scene.Size = UDim2.fromScale(0.075, 0.06), UDim2.fromScale(0.85, 0.88)
scene.ClipsDescendants = true
scene.ZIndex = 3

-- ruban violet du titre, à cheval sur le haut du cadre
local ruban = image("ruban", {Name = "Ruban", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.47, 0.035), Size = UDim2.fromScale(0.86, 0.86 * 0.8 * 130 / 542),
	ZIndex = 10, Parent = cadre})
texte({Text = "RÉCOMPENSE", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.62, 0.5), ZIndex = 11, Parent = ruban}, 60, 3)

-- croix rouge ronde cerclée d'or, en haut à droite
local fermer = fenetre.fermer
fermer.Text = "" -- croix dessinée (le signe ✕ n'existe pas dans les polices de Roblox)
fermer.AnchorPoint, fermer.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.955, 0.035)
fermer.Size, fermer.SizeConstraint = UDim2.fromScale(0.12, 0.12), Enum.SizeConstraint.RelativeXX
for _, angle in {45, -45} do
	creer("Frame", {Name = "Croix", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.56, 0.14), Rotation = angle,
		BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 15, Parent = fermer}, {coin(0.5), creer("UIStroke", {Color = Color3.fromRGB(90, 10, 10), Thickness = 1.5})})
end
fermer.BackgroundColor3, fermer.AutoButtonColor, fermer.ZIndex = Color3.fromRGB(214, 38, 32), false, 14
for _, o in fermer:GetChildren() do
	if o:IsA("UIStroke") then
		o.Color, o.Thickness = Color3.fromRGB(255, 200, 70), 3
	elseif o:IsA("UIPadding") then
		o:Destroy() -- la croix dessinée occupe tout le bouton
	end
end
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 130, 110), Color3.fromRGB(170, 20, 20)), Parent = fermer})
creer("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Thickness = 2, Color = Color3.fromRGB(90, 10, 10), Parent = fermer})

local boucles: {Tween} = {}

-- ================= Fond de scène : lueur et rayons qui tournent =================
local CENTRE = UDim2.fromScale(0.5, 0.31)
local lueur = image("lueur", {AnchorPoint = Vector2.new(0.5, 0.5), Position = CENTRE, Size = UDim2.fromScale(1.15, 1.15), SizeConstraint = Enum.SizeConstraint.RelativeXX,
	ImageColor3 = OR, ImageTransparency = 0.25, ZIndex = 3, Parent = scene})
local rayons: {ImageLabel} = {}
for i = 1, 12 do
	rayons[i] = image("rayon", {AnchorPoint = Vector2.new(0.5, 0.5), Position = CENTRE, Size = UDim2.fromScale(2.1, 0.09), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		ImageColor3 = OR_CLAIR, ImageTransparency = 0.55, ZIndex = 3, Parent = scene})
end

-- ================= Pile de pièces =================
local pile = image("pile", {Name = "Pile", AnchorPoint = Vector2.new(0.5, 0.5), Position = CENTRE, Size = UDim2.fromScale(0.82, 0.82 * 235 / 453),
	SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 5, Parent = scene})
local echellePile = creer("UIScale", {Parent = pile})

-- étiquette « GRATUIT » qui se dandine
local etiquette = image("etiquette", {Name = "Gratuit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.2, 0.135), Size = UDim2.fromScale(0.36, 0.36 * 118 / 214),
	SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 7, Parent = scene})
texte({Text = "GRATUIT", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.78, 0.5), Rotation = -9,
	ZIndex = 8, Parent = etiquette}, 40, 2)

-- étincelles qui montent et scintillent
local etincelles: {{f: ImageLabel, x: number, v: number, p: number, t: number}} = {}
for i = 1, 16 do
	local t = 0.035 + math.random() * 0.035
	local f = image("etincelle", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(t, t), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		ImageColor3 = if i % 3 == 0 then BLANC else OR_CLAIR, ZIndex = 6, Parent = scene})
	table.insert(etincelles, {f = f, x = math.random() * 0.9 + 0.05, v = 0.06 + math.random() * 0.08, p = math.random(), t = t})
end

-- ================= Montant =================
local montant = texte({Name = "Montant", Text = "+" .. UI.milliers(Recompenses.PIECES), TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.72, 0.15), ZIndex = 7, Parent = scene}, 110, 5)
montant:SetAttribute("PasTraduire", true)
local refletMontant = creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, OR_CLAIR),
	ColorSequenceKeypoint.new(0.5, OR), ColorSequenceKeypoint.new(1, OR_FONCE)}), Parent = montant})
local unite = texte({Text = "PIÈCES D'OR", TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.635),
	Size = UDim2.fromScale(0.66, 0.065), ZIndex = 7, Parent = scene}, 44, 3)
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 250, 220), Color3.fromRGB(255, 196, 80)), Parent = unite})

local statut = texte({Name = "Statut", Text = "", Font = Enum.Font.FredokaOne, TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.715), Size = UDim2.fromScale(0.96, 0.05), ZIndex = 7, Parent = scene}, 26, 1.5)

-- ================= Bouton principal (image du bouton vert de la maquette) =================
local recuperer = image("bouton", {Classe = "ImageButton", Name = "Recuperer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.835),
	Size = UDim2.fromScale(0.96, 0.96 * 118 / 455), SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 7, Parent = scene}) :: any
recuperer.AutoButtonColor = false
local echelleBouton = creer("UIScale", {Parent = recuperer})
local texteBouton = texte({Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.48),
	ZIndex = 8, Parent = recuperer}, 46, 3)
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(255, 240, 190)), Parent = texteBouton})
UI.reactif(recuperer, 1.04)
local principal = {}
function principal.definir(t: string, _couleur: Color3?, actif: boolean)
	texteBouton.Text = if t == "RÉCUPÉRÉ" then "✔ RÉCUPÉRÉ" else t
	recuperer.Active, recuperer.AutoButtonColor = actif, false
	-- bouton éteint (déjà pris, en cours) : vert olive plus terne, comme sur la maquette
	recuperer.ImageColor3 = if actif then BLANC else Color3.fromRGB(196, 204, 150)
end

-- ================= Après réclamation : soutien (J'aime / favori) =================
local conseil = texte({Name = "Conseil", Text = "Un J’aime et le groupe : ton cadeau est à toi !", Font = Enum.Font.FredokaOne,
	TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.955), Size = UDim2.fromScale(0.98, 0.034),
	ZIndex = 7, Parent = scene}, 18, 1)
local function boutonSoutien(nom: string, libelle: string, icone: string, haut: Color3, bas: Color3, x: number, l: number): TextButton
	local b = creer("TextButton", {Name = nom, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.88),
		Size = UDim2.fromScale(l, 0.075), BackgroundColor3 = BLANC, Visible = false, ZIndex = 7, Parent = scene},
		{coin(0.5), creer("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 3, Color = Color3.fromRGB(255, 200, 70)}),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(haut, bas)})})
	image(icone, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 0.45, 0), Size = UDim2.fromScale(1.2, 1.2), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 9, Parent = b})
	texte({Name = "Libelle", Text = libelle, Font = Enum.Font.FredokaOne, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.95, 0.5), Size = UDim2.fromScale(0.78, 0.58),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9, Parent = b}, 26, 2)
	UI.reactif(b, 1.05)
	return b
end
local aimer = boutonSoutien("Aimer", "Aimer le jeu", "pouce", Color3.fromRGB(80, 160, 255), Color3.fromRGB(26, 78, 200), 0.245, 0.43)
local groupe = boutonSoutien("Groupe", "Rejoindre le groupe", "etoile", Color3.fromRGB(196, 100, 255), Color3.fromRGB(110, 34, 170), 0.735, 0.5)
-- étapes à faire avant de récupérer
local aime, dansGroupe = false, false
local function cocher(b: TextButton, fait: boolean, libelle: string)
	local l = b:FindFirstChild("Libelle") :: TextLabel
	l.Text = if fait then "✔ " .. libelle else libelle
	local g = b:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = if fait then ColorSequence.new(Color3.fromRGB(110, 220, 90), Color3.fromRGB(30, 130, 40))
			elseif b == aimer then ColorSequence.new(Color3.fromRGB(80, 160, 255), Color3.fromRGB(26, 78, 200))
			else ColorSequence.new(Color3.fromRGB(196, 100, 255), Color3.fromRGB(110, 34, 170))
	end
end

-- ================= Animation =================
local t0 = os.clock()
local lien: RBXScriptConnection? = nil
local function animer()
	local t = os.clock() - t0
	for i, r in rayons do
		r.Rotation = t * 12 + i * 15
	end
	lueur.ImageTransparency = 0.25 + 0.12 * math.sin(t * 2)
	-- la pile flotte doucement, l'étiquette se dandine
	pile.Position = CENTRE + UDim2.fromScale(0, 0.012 * math.sin(t * 2.2))
	etiquette.Rotation = 4 * math.sin(t * 3.1)
	refletMontant.Offset = Vector2.new(0, 0.15 * math.sin(t * 3))
	montant.Rotation = math.sin(t * 1.7) * 2
	-- le bouton bat doucement pour appeler le clic
	if recuperer.Visible and recuperer.Active then
		local b = math.max(0, math.sin(t * 4.2))
		echelleBouton.Scale = 1 + 0.045 * b * b
	end
	for _, e in etincelles do
		local y = 0.62 - ((t * e.v + e.p) % 1) * 0.62
		e.f.Position = UDim2.fromScale(e.x + 0.02 * math.sin(t * 2 + e.p * 6), y)
		local s = math.sin(y / 0.62 * math.pi)
		e.f.ImageTransparency = 1 - s * (0.6 + 0.4 * math.abs(math.sin(t * 5 + e.p * 9)))
		e.f.Rotation = t * 60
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
		elseif not pret then "Ton profil est en cours de chargement."
		elseif not (aime and dansGroupe) then "Aime le jeu et rejoins le groupe pour débloquer ton cadeau !"
		else "C'est tout bon, récupère tes pièces !"
	local etapes = aime and dansGroupe
	local actif = pret and not reclamee and not enCours and etapes
	principal.definir(if reclamee then "RÉCUPÉRÉ" elseif enCours then "RÉCUPÉRATION…" elseif not etapes then "🔒 FAIS LES 2 ÉTAPES" else "RÉCUPÉRER MES PIÈCES", nil, actif)
	recuperer.Selectable = actif
	if not actif then
		echelleBouton.Scale = 1
	end
	-- avant d'avoir récupéré : les 2 étapes (J'aime, groupe) au-dessus du bouton ; après : le bouton seul
	cocher(aimer, aime, "Aimer le jeu")
	cocher(groupe, dansGroupe, "Rejoindre le groupe")
	local afficherEtapes = not reclamee
	aimer.Visible = afficherEtapes
	groupe.Visible = afficherEtapes
	conseil.Visible = afficherEtapes
	for _, b in {aimer, groupe} do
		b.Position = UDim2.fromScale(b.Position.X.Scale, 0.765)
	end
	statut.Position = UDim2.fromScale(0.5, if afficherEtapes then 0.69 else 0.715)
	recuperer.Position = UDim2.fromScale(0.5, if afficherEtapes then 0.87 else 0.835)
	recuperer.Size = UDim2.fromScale(if afficherEtapes then 0.84 else 0.96, (if afficherEtapes then 0.84 else 0.96) * 118 / 455)
	montant.TextTransparency = if reclamee and not creditee then 0.3 else 0
end

local function reclamer()
	if enCours or reclamee or not (aime and dansGroupe) or joueur:GetAttribute("DonneesChargees") ~= true then
		return
	end
	enCours = true
	afficher()
	local ok, resultat = pcall(function()
		return remote:InvokeServer()
	end)
	enCours = false
	if ok and resultat == "groupe" then
		dansGroupe = false
		afficher("Rejoins d'abord le groupe LaFamé, puis réessaie.")
		UI.secouer(groupe :: any, 8)
		return
	end
	if not ok or resultat == "attente" then
		afficher("Impossible de récupérer le cadeau. Réessaie dans un instant.")
		UI.secouer(recuperer :: any, 8)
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
	-- un jeu Roblox ne peut pas savoir si on a aimé : on indique où cliquer, l'étape se coche après quelques secondes
	conseil.Text = "Sur la page Roblox du jeu, clique sur le pouce levé 👍"
	if aime then
		return
	end
	task.delay(3, function()
		aime = true
		afficher()
	end)
end)
groupe.Activated:Connect(function()
	if dansGroupe then
		return
	end
	conseil.Text = "Rejoins le groupe LaFamé pour débloquer ton cadeau."
	local ok, res = pcall(function()
		return GroupService:PromptJoinAsync(Recompenses.GROUPE)
	end)
	local nom = if ok and typeof(res) == "EnumItem" then res.Name else ""
	if nom == "Joined" or nom == "AlreadyMember" then
		dansGroupe = true
	elseif not ok then
		-- pas de fenêtre possible : on laisse réessayer, le serveur vérifiera le groupe
		conseil.Text = "Rejoins le groupe LaFamé sur Roblox, puis reviens récupérer."
		dansGroupe = true
	end
	afficher()
end)
task.spawn(function() -- déjà dans le groupe ? l'étape est cochée d'office
	local ok, oui = pcall(joueur.IsInGroup, joueur, Recompenses.GROUPE)
	if ok and oui then
		dansGroupe = true
		afficher()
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
	-- 12/12 : plus jamais d'ouverture automatique une fois les pièces prises (elle revenait à chaque connexion)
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
