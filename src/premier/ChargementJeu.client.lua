-- Écran de chargement à la connexion · LocalScript de ReplicatedFirst (lancé avant tout le reste du jeu).
-- Sa durée suit le vrai chargement du joueur : il reste affiché tant que ces 5 étapes ne sont pas finies
-- (chacune a un délai maximal pour ne jamais bloquer) :
--   1. le jeu de base est téléchargé (game.Loaded + file de ContentProvider)
--   2. la carte est construite par le serveur (attribut workspace « MondeConstruit », Monde.server.lua)
--   3. le personnage est apparu et le sol est chargé sous ses pieds (streaming)
--   4. la sauvegarde du joueur est chargée (attribut joueur « DonneesChargees », Donnees.lua)
--   5. les textures et sons en attente sont téléchargés (ContentProvider.RequestQueueSize)
-- Un joueur rapide le voit DUREE_MIN secondes, un joueur lent le voit plus longtemps (DUREE_MAX au plus).
-- Décor (18/12, épuré) : écran noir ; le wagon d'Owen (Wagon.blend) traverse de gauche à droite UNE fois, au rythme du chargement (REPERES) ; une petite
-- lanterne pendue à un mât à l'arrière du wagon se balance et l'éclaire (lumière forte près d'elle, qui s'éteint
-- doucement). Tout vient d'UNE image importée sous LaFamé (IMAGE_WAGON) : assets/chargement/chargement_wagon.png,
-- faite par blender/chargement/wagon_lanterne.py puis assets/chargement/atlas.py (zones dans ATLAS ci-dessous).
-- Titre (18/12) : « KING OF THE MINE » en grandes capitales or (LuckiestGuy, contour brun), derrière le
-- wagon. Chaque lettre se dévoile quand la lanterne passe dessus (bord doux) et reste affichée : à la fin de la
-- traversée, le titre est complet et le wagon ne revient pas. Les lettres proches de la lanterne s'éclairent (chaud, vacille avec la flamme), les
-- autres retombent dans la pénombre.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local TextService = game:GetService("TextService")
local StarterGui = game:GetService("StarterGui")

-- l'image du wagon (importée sous le groupe LaFamé) ; vide : l'écran reste noir, le chargement marche pareil
local IMAGE_WAGON = "rbxassetid://140242951639596" -- assets/chargement/chargement_wagon.png, importée sous LaFamé le 18/12
-- zones de l'image (ImageRectOffset, ImageRectSize), recopiées de assets/chargement/atlas.json
local ATLAS = {
	caisse = {4, 4, 492, 398},
	roue = {506, 4, 104, 104},
	refletAr = {618, 4, 104, 104},
	refletAv = {730, 4, 104, 104},
	lanterne = {842, 4, 40, 85},
	haloLarge = {506, 120, 256, 256},
	haloDoux = {772, 120, 128, 128},
}
-- tailles et positions de la maquette validée par Owen, en px d'un écran de 720 px de haut (tout suit la hauteur)
local LARGEUR, HAUTEUR = 246, 199 -- wagon + mât
local HAUT_WAGON = 261 / 720 -- bord haut du wagon, en part de la hauteur de l'écran
local ROUE, ROUE_AR, ROUE_AV = 52, Vector2.new(91.67, 172.01), Vector2.new(196.75, 172.01)
local PIVOT = Vector2.new(10.66, 19.33) -- crochet de la lanterne
local LANTERNE, LANTERNE_PIVOT = Vector2.new(20, 42.5), Vector2.new(10.03, 0.73)
local VERRE = 26.33 -- centre du verre, sous le crochet
local ENTREE, SORTIE = 260, 220 -- le wagon part hors de l'écran à gauche, s'en va hors de l'écran à droite
local VITESSE = 1760 / 6 -- px/s (traversée d'un écran 16:9 en 6 s)
local BALANCIER, PERIODE = 10, 1.9 -- degrés de chaque côté, secondes pour un aller-retour
local ORANGE = Color3.fromRGB(255, 138, 42)
-- le titre (mêmes unités : px d'un écran de 720 px de haut)
local TITRE = "KING OF THE MINE"
local TITRE_TAILLE = 112 -- hauteur des lettres, à peu près celle de la caisse du wagon
local TITRE_CENTRE = 381 / 720 -- milieu des lettres = milieu de la caisse : le wagon passe devant
local TITRE_ESPACE = 6 -- espace entre deux lettres
local TITRE_LARGEUR_MAX = 0.9 -- part de la largeur de l'écran au plus (écrans étroits : le titre rapetisse)
-- style « Or royal » (choisi le 18/12 parmi previews/titre-chargement-10-styles.html) : or clair en haut → or → bronze
-- en bas, contour brun foncé
local OR_HAUT, OR_MILIEU, OR_BAS = Color3.fromRGB(255, 243, 176), Color3.fromRGB(242, 182, 50), Color3.fromRGB(168, 100, 26)
local CONTOUR, CONTOUR_EPAISSEUR = Color3.fromRGB(58, 29, 8), 4
local BLANC_CHAUD = Color3.fromRGB(255, 222, 176) -- lettre en pleine lumière de la lanterne
local TITRE_PENOMBRE = 0.82 -- luminosité d'une lettre loin de la lanterne
local PORTEE_LUMIERE = 240 -- rayon de la lumière de la lanterne sur les lettres

local DUREE_MIN, DUREE_MAX = 3, 60
local joueur = Players.LocalPlayer

-- langue du joueur (pour le seul texte possible : l'attente de sauvegarde) : son réglage ParamLangue, sinon son compte
local function langueJoueur(): string
	local reglage = joueur and joueur:GetAttribute("ParamLangue")
	if reglage == "fr" or reglage == "en" then return reglage end
	local code = ""
	pcall(function() code = game:GetService("LocalizationService").RobloxLocaleId end)
	if code == "" and joueur then code = joueur.LocaleId end
	return if string.lower(string.sub(code, 1, 2)) == "fr" then "fr" else "en"
end
local TEXTE_ATTENTE = {fr = "Récupération de ta sauvegarde… (jusqu'à 2 min)", en = "Recovering your save… (up to 2 min)"}

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	local o = Instance.new(classe)
	for k, v in props do
		if k ~= "Parent" then (o :: any)[k] = v end
	end
	for _, e in enfants or {} do e.Parent = o end
	if props.Parent then o.Parent = props.Parent end
	return o
end
local function image(parent: Instance, zone, props: {[string]: any}): ImageLabel
	local z = ATLAS[zone]
	props.Image = IMAGE_WAGON
	props.ImageRectOffset = Vector2.new(z[1], z[2])
	props.ImageRectSize = Vector2.new(z[3], z[4])
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.Parent = parent
	return creer("ImageLabel", props)
end
-- un pivot : carré vide centré sur un point ; en le tournant, tout ce qu'il contient tourne autour de ce point
local function pivot(parent: Instance, nom: string, z: number): Frame
	return creer("Frame", {Name = nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(PIVOT.X, PIVOT.Y),
		Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1, ZIndex = z, Parent = parent})
end
-- position dans un pivot (son centre = le crochet), d'un point donné par rapport au crochet
local function dansPivot(x: number, y: number): UDim2
	return UDim2.fromOffset(60 + x, 60 + y)
end

-- ================= Écran (affiché tout de suite, avant même le chargement du jeu) =================
local gui = creer("ScreenGui", {Name = "ChargementJeu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None})
local ecran = creer("Frame", {Name = "Ecran", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui})
gui.Parent = joueur:WaitForChild("PlayerGui")
pcall(function() ReplicatedFirst:RemoveDefaultLoadingScreen() end)

-- chat et liste des joueurs (dessinés par Roblox par-dessus tout) masqués pendant le chargement, puis remis
-- comme avant ; vie et sac ne sont pas touchés (Hud et Emplacements les gèrent)
local INTERFACES_MASQUEES = {Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList}
local interfacesAvant = {}
for i, ty in INTERFACES_MASQUEES do
	local ok, actif = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, ty)
	interfacesAvant[i] = not ok or actif
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, false)
end
local function remettreInterfaces()
	for i, ty in INTERFACES_MASQUEES do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, interfacesAvant[i])
	end
end

-- ================= Le titre, derrière le wagon =================
-- une étiquette par lettre (posée à la main avec la largeur de chaque lettre), avec un contour (UIStroke) et un
-- UIGradient vertical (l'or). La lettre apparaît en fondu pendant que la lanterne passe dessus ; l'or s'éclaircit
-- près de la lanterne et s'assombrit loin d'elle.
local HAUTEUR_LETTRE = math.ceil(TITRE_TAILLE * 1.15)
local titre = creer("Frame", {Name = "Titre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, TITRE_CENTRE),
	BackgroundTransparency = 1, ZIndex = 1, Parent = ecran})
local echelleTitre = creer("UIScale", {Parent = titre})
local lettres = {} -- {gauche, largeur (px maquette), etiquette, contour, degrade, devoile (−1 : cachée, ≥ 1,2 : entière)}
local largeurTitre = 0
for i = 1, #TITRE do
	local c = string.sub(TITRE, i, i)
	if c == " " then
		largeurTitre += TITRE_TAILLE * 0.32
	else
		local l = TextService:GetTextSize(c, TITRE_TAILLE, Enum.Font.LuckiestGuy, Vector2.new(1000, 1000)).X
		local degrade = creer("UIGradient", {Rotation = 90})
		local contour = creer("UIStroke", {Color = CONTOUR, Thickness = CONTOUR_EPAISSEUR, LineJoinMode = Enum.LineJoinMode.Round,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Transparency = 1})
		local etiquette = creer("TextLabel", {Name = "Lettre" .. i, Position = UDim2.fromOffset(largeurTitre, 0),
			Size = UDim2.fromOffset(l, HAUTEUR_LETTRE), BackgroundTransparency = 1, Text = c, Font = Enum.Font.LuckiestGuy,
			TextSize = TITRE_TAILLE, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, AutoLocalize = false, ZIndex = 1,
			Parent = titre}, {degrade, contour})
		table.insert(lettres, {gauche = largeurTitre, largeur = l, etiquette = etiquette, contour = contour, degrade = degrade, devoile = -1})
		largeurTitre += l + TITRE_ESPACE
	end
end
largeurTitre -= TITRE_ESPACE
titre.Size = UDim2.fromOffset(largeurTitre, HAUTEUR_LETTRE)

-- un ton d'or selon la lumière reçue (0 : pénombre, 1 : en plein sous la lanterne)
local function teinteOr(couleur: Color3, lumiere: number): Color3
	local base = couleur:Lerp(Color3.new(0, 0, 0), 1 - (TITRE_PENOMBRE + (1 - TITRE_PENOMBRE) * math.min(lumiere * 1.4, 1)))
	return base:Lerp(BLANC_CHAUD, math.min(lumiere, 1) * 0.35)
end
-- pose une lettre : dévoilement (fondu pendant que la lanterne la traverse) et lumière reçue
local function poserLettre(lettre, lumiere: number)
	local transparence = 1 - math.clamp((lettre.devoile + 0.2) / 1.4, 0, 1)
	lettre.etiquette.TextTransparency = transparence
	lettre.contour.Transparency = transparence
	lettre.degrade.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, teinteOr(OR_HAUT, lumiere)),
		ColorSequenceKeypoint.new(0.55, teinteOr(OR_MILIEU, lumiere)), ColorSequenceKeypoint.new(1, teinteOr(OR_BAS, lumiere))})
end
-- pas d'image de wagon (IMAGE_WAGON vide) : pas de lanterne pour dévoiler le titre, il s'affiche tout de suite
if IMAGE_WAGON == "" then
	for _, lettre in lettres do
		lettre.devoile = 1.2
		poserLettre(lettre, 0)
	end
end

-- ================= Le wagon et sa lanterne =================
-- tout est dessiné à la taille de la maquette (écran de 720 px de haut) puis agrandi/réduit par l'UIScale
local wagon = creer("Frame", {Name = "Wagon", Size = UDim2.fromOffset(LARGEUR, HAUTEUR), BackgroundTransparency = 1,
	Visible = false, ZIndex = 2, Parent = ecran})
local echelle = creer("UIScale", {Parent = wagon})
-- 1. la lueur de la lanterne dans l'air, derrière le wagon (elle suit le balancement)
local pivotArriere = pivot(wagon, "LueurArriere", 1)
local haloLarge = image(pivotArriere, "haloLarge", {Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = dansPivot(0, VERRE),
	Size = UDim2.fromOffset(700, 700), ImageColor3 = ORANGE, ImageTransparency = 0.58})
-- 2. la flaque de lumière au sol
local sol = image(wagon, "haloDoux", {Name = "Sol", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(10, 197),
	Size = UDim2.fromOffset(300, 30), ImageColor3 = ORANGE, ImageTransparency = 0.7, ZIndex = 2})
-- 3. la caisse et son mât (éclairés par la lanterne dans le rendu Blender)
image(wagon, "caisse", {Name = "Caisse", Size = UDim2.fromOffset(LARGEUR, HAUTEUR), ZIndex = 3})
-- 4. les roues : la roue tourne, le reflet de la lanterne reste fixe par-dessus
local roues = {}
for i, r in {{ROUE_AR, "refletAr"}, {ROUE_AV, "refletAv"}} do
	local props = {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(r[1].X, r[1].Y), Size = UDim2.fromOffset(ROUE, ROUE)}
	props.Name, props.ZIndex = "Roue" .. i, 3 + i * 2
	roues[i] = image(wagon, "roue", table.clone(props))
	props.Name, props.ZIndex = "Reflet" .. i, 4 + i * 2
	image(wagon, r[2], props)
end
-- 5. devant : lueur douce sur le wagon, la lanterne, l'éclat de sa vitre
local pivotAvant = pivot(wagon, "Lanterne", 9)
local lueur = image(pivotAvant, "haloDoux", {Name = "Lueur", AnchorPoint = Vector2.new(0.5, 0.5), Position = dansPivot(0, VERRE),
	Size = UDim2.fromOffset(300, 300), ImageColor3 = ORANGE, ImageTransparency = 0.8, ZIndex = 1})
image(pivotAvant, "lanterne", {Name = "Lanterne", Position = dansPivot(-LANTERNE_PIVOT.X, -LANTERNE_PIVOT.Y),
	Size = UDim2.fromOffset(LANTERNE.X, LANTERNE.Y), ZIndex = 2})
local eclat = image(pivotAvant, "haloDoux", {Name = "Eclat", AnchorPoint = Vector2.new(0.5, 0.5), Position = dansPivot(0, VERRE),
	Size = UDim2.fromOffset(32, 32), ImageColor3 = Color3.fromRGB(255, 214, 150), ImageTransparency = 0.58, ZIndex = 3})

-- seul texte possible : la sauvegarde encore occupée sur un autre serveur
local message = creer("TextLabel", {Name = "Message", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.93),
	Size = UDim2.fromScale(0.8, 0.03), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, Text = "", TextScaled = true,
	TextColor3 = Color3.fromRGB(150, 120, 90), Visible = false, Parent = ecran}, {creer("UITextSizeConstraint", {MaxTextSize = 22})})

-- le wagon ne part qu'une fois son image téléchargée (3 s au plus) : pas de wagon qui apparaît en plein milieu
local imagePrete = IMAGE_WAGON == ""
if not imagePrete then
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, {IMAGE_WAGON})
		imagePrete = true
	end)
	task.delay(3, function() imagePrete = true end)
end

-- vacillement de la flamme : bruit doux (jamais deux fois la même chose)
local function vacille(t: number, vitesse: number, graine: number): number
	return math.noise(t * vitesse, graine) -- entre -0,5 et 0,5 environ
end
local function cahot(t: number): number
	local u = (t % 0.38) / 0.38
	if u < 0.35 then return -u / 0.35 end
	if u < 0.7 then return -1 + 1.4 * (u - 0.35) / 0.35 end
	return 0.4 * (1 - (u - 0.7) / 0.3)
end

-- Temps d'animation à pas bornés : quand le jeu gèle (chargement de la carte, du personnage…), l'animation
-- reprend là où elle s'était arrêtée au lieu de sauter d'un coup.
local PAS_MAX = 1 / 30
local tAnim, x, angleRoue = 0, nil, 0
local wagonParti = false -- le wagon a fini son unique traversée

-- Une seule traversée (18/12), qui dure le temps du chargement : « avance » va de 0 (hors de l'écran à gauche) à 1
-- (hors de l'écran à droite). Chaque étape du chargement a son repère (REPERES) : pendant une étape, la cible du
-- wagon s'approche doucement de son repère sans jamais l'atteindre (le wagon ralentit mais ne s'arrête pas) ; une
-- étape finie, le wagon peut rouler jusqu'au repère. Chargement fini : cible 1, le wagon sort, puis le fondu.
local REPERES = {jeu = 0.15, carte = 0.45, personnage = 0.62, tenue = 0.72, sauvegarde = 0.84, textures = 0.92}
local APPROCHE = 4 -- s : pendant une étape, la cible fait 63 % du chemin vers le repère en ce temps
local VITESSE_MAX = VITESSE * 1.5 -- px/s de la maquette : le wagon rattrape sa cible sans jamais foncer
local avance, cibleDepart, cibleRepere, tEtape = 0, 0, REPERES.jeu, 0
local function etapeSuivante(repere: number)
	cibleDepart, cibleRepere, tEtape = cibleRepere, repere, tAnim
end
local function chargementTermine()
	cibleDepart, cibleRepere = 1, 1
end
local connexion = RunService.RenderStepped:Connect(function(dtReel)
	local dt = math.min(dtReel, PAS_MAX)
	tAnim += dt
	if not imagePrete or IMAGE_WAGON == "" then return end
	local taille = ecran.AbsoluteSize
	if taille.Y < 1 then return end
	local k = taille.Y / 720
	echelle.Scale = k
	-- une seule traversée, au rythme du chargement (voir REPERES) : elle dévoile le titre, puis le wagon ne revient
	-- plus et le titre reste seul, au repos
	if wagonParti then return end
	local cible = cibleDepart + (cibleRepere - cibleDepart) * (1 - math.exp(-(tAnim - tEtape) / APPROCHE))
	local longueur = taille.X + (ENTREE + SORTIE) * k
	local ecart = math.max(cible - avance, 0) * longueur
	local pas = math.min(ecart * (1 - math.exp(-dt * 3)) + 6 * k * dt, ecart, VITESSE_MAX * k * dt)
	avance += pas / longueur
	local xAvant = x
	x = -ENTREE * k + avance * longueur
	local vitesse = if xAvant then math.max(x - xAvant, 0) / k else 0 -- px de la maquette, pour les roues
	if avance >= 0.999 then
		wagonParti = true
		wagon.Visible = false
		for _, lettre in lettres do
			lettre.devoile = 1.2
			poserLettre(lettre, 0)
		end
		return
	end
	wagon.Visible = true
	local allure = math.clamp(vitesse / (VITESSE * dt + 1e-6), 0, 1) -- 1 : vitesse normale ; le cahot suit l'allure
	wagon.Position = UDim2.new(0, math.floor(x + 0.5), HAUT_WAGON, cahot(tAnim) * k * allure)
	angleRoue = (angleRoue + vitesse / (math.pi * ROUE) * 360) % 360
	for _, r in roues do r.Rotation = angleRoue end
	-- balancier de la lanterne (comme une horloge : lent aux extrémités, rapide au milieu)
	local u = (tAnim % PERIODE) / PERIODE
	local p = if u < 0.5 then u * 2 else 2 - u * 2
	local angle = -BALANCIER + 2 * BALANCIER * (0.5 - 0.5 * math.cos(math.pi * p))
	pivotArriere.Rotation, pivotAvant.Rotation = angle, angle
	-- la flamme vacille : grande lueur, lueur sur le wagon, éclat de la vitre, flaque au sol
	local v1, v2, v3 = vacille(tAnim, 0.9, 1.3), vacille(tAnim, 1.6, 4.1), vacille(tAnim, 2.4, 7.7)
	local f1 = 0.9 + 0.22 * v1
	haloLarge.ImageTransparency = 1 - 0.42 * f1
	haloLarge.Size = UDim2.fromOffset(700 * (0.985 + 0.05 * v1), 700 * (0.985 + 0.05 * v1))
	lueur.ImageTransparency = 1 - 0.2 * f1
	eclat.ImageTransparency = 1 - 0.42 * (0.88 + 0.26 * v3)
	sol.ImageTransparency = 1 - 0.3 * (0.88 + 0.26 * v2)
	-- le titre : position de la vitre de la lanterne à l'écran (elle suit le balancier et le cahot)
	local a = math.rad(angle)
	local lx = x + (PIVOT.X - math.sin(a) * VERRE) * k
	local ly = taille.Y * HAUT_WAGON + cahot(tAnim) * k * allure + (PIVOT.Y + math.cos(a) * VERRE) * k
	local s = math.min(k, taille.X * TITRE_LARGEUR_MAX / largeurTitre)
	echelleTitre.Scale = s
	local gaucheTitre = taille.X / 2 - largeurTitre * s / 2
	local dy = (taille.Y * TITRE_CENTRE - ly) * 1.25 -- la lumière tombe d'en haut : un peu moins forte sur les lettres
	local rayon2 = (PORTEE_LUMIERE * k) ^ 2
	local function lumiere(px: number): number
		return f1 * math.exp(-((px - lx) ^ 2 + dy * dy) / rayon2)
	end
	for _, lettre in lettres do
		local g, l = gaucheTitre + lettre.gauche * s, lettre.largeur * s
		-- dévoilement : suit la lanterne, et une lettre dévoilée le reste
		if lettre.devoile < 1.2 then
			lettre.devoile = math.max(lettre.devoile, (lx - g) / l)
		end
		if lettre.devoile > -0.2 then
			poserLettre(lettre, lumiere(g + l / 2))
		end
	end
end)

-- ================= Progression =================
local debut = os.clock()
local function tard(): boolean
	return os.clock() - debut > DUREE_MAX
end

-- contrôles coupés tant que l'écran est là, si le PlayerModule de Roblox est présent (sans jamais l'attendre :
-- cette place peut ne pas l'avoir, comme BossOutils.controles)
local controlesCoupes
local function couperControles(actif: boolean)
	if actif then
		if controlesCoupes then pcall(function() controlesCoupes:Enable() end) end
		controlesCoupes = nil
		return
	end
	local ok, c = pcall(function()
		local ps = joueur:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		return if pm and pm:IsA("ModuleScript") then require(pm):GetControls() else nil
	end)
	if ok and c then
		c:Disable()
		controlesCoupes = c
	end
end

-- 1. le jeu de base
while not game:IsLoaded() and not tard() do
	task.wait(0.1)
end
etapeSuivante(REPERES.carte)

-- 2. la carte construite par le serveur
local debutPas = os.clock()
while not workspace:GetAttribute("MondeConstruit") and not tard() and os.clock() - debutPas < 40 do
	task.wait(0.1)
end
etapeSuivante(REPERES.personnage)

-- 3. le personnage et le sol sous ses pieds
debutPas = os.clock()
local racinePerso
while not tard() and os.clock() - debutPas < 30 do
	local perso = joueur.Character
	racinePerso = perso and perso:FindFirstChild("HumanoidRootPart")
	if racinePerso then break end
	task.wait(0.1)
end
if racinePerso then
	couperControles(false)
	local pos = racinePerso.Position
	local fluxFini = false
	task.spawn(function()
		pcall(joueur.RequestStreamAroundAsync, joueur, pos, 6)
		fluxFini = true
	end)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {joueur.Character}
	debutPas = os.clock()
	while not tard() and os.clock() - debutPas < 8 do
		local solTrouve = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), params)
		if solTrouve and fluxFini then break end
		task.wait(0.1)
	end
end
etapeSuivante(REPERES.tenue)

-- 3 bis. sa tenue (11/12) : le corps de base est transparent sous la tenue 3D, le joueur restait invisible tant qu'elle
-- n'était pas téléchargée. 12 s au plus. Personnage déjà disparu (mort, tombé dans le vide) : étape sautée (18/12 :
-- avant, le script plantait et l'écran de chargement restait affiché pour toujours).
local perso = racinePerso and racinePerso.Parent
if perso then
	debutPas = os.clock()
	while perso.Parent and not perso:GetAttribute("TenueMineur") and not tard() and os.clock() - debutPas < 6 do
		task.wait(0.1)
	end
	local tenuePrete = false
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, {perso})
		tenuePrete = true
	end)
	while not tenuePrete and not tard() and os.clock() - debutPas < 12 do
		task.wait(0.1)
	end
end
etapeSuivante(REPERES.sauvegarde)

-- 4. la sauvegarde du joueur
debutPas = os.clock()
while not joueur:GetAttribute("DonneesChargees") and not tard() and os.clock() - debutPas < 20 do
	task.wait(0.1)
end
-- 10/12 : la partie précédente du joueur se sauvegarde encore sur un autre serveur (Donnees.lua attend son verrou) :
-- on garde l'écran de chargement avec un message au lieu de lâcher le joueur dans un jeu sans sauvegarde
if joueur:GetAttribute("AttenteSauvegarde") and not joueur:GetAttribute("DonneesChargees") then
	message.Text = TEXTE_ATTENTE[langueJoueur()]
	message.Visible = true
	debutPas = os.clock()
	while not joueur:GetAttribute("DonneesChargees") and os.clock() - debutPas < 170 do
		task.wait(0.2)
	end
end
etapeSuivante(REPERES.textures)

-- 5. textures et sons en attente
debutPas = os.clock()
while not tard() and os.clock() - debutPas < 10 do
	if ContentProvider.RequestQueueSize <= 2 then break end
	task.wait(0.1)
end

-- fin : durée minimale, le wagon finit sa traversée (titre complet), puis fondu au noir vers le jeu
while os.clock() - debut < DUREE_MIN do task.wait(0.05) end
chargementTermine()
debutPas = os.clock()
while not wagonParti and IMAGE_WAGON ~= "" and os.clock() - debutPas < 6 do
	task.wait(0.05)
end
task.wait(0.35) -- le titre complet, seul, un court instant
couperControles(true)
remettreInterfaces()
-- fondu : l'écran passe dans un CanvasGroup seulement maintenant (un CanvasGroup permanent rend l'image floue)
local fondu = creer("CanvasGroup", {Name = "Fondu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui})
ecran.Parent = fondu
-- 18/12 : sans Play(), le fondu ne partait jamais et l'écran restait affiché pour toujours
local tweenFondu = TweenService:Create(fondu, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {GroupTransparency = 1})
tweenFondu:Play()
tweenFondu.Completed:Wait()
connexion:Disconnect()
gui:Destroy()
-- étape « Chargement fini » de l'entonnoir Analytics (Mesures.server)
local chargementFini = game:GetService("ReplicatedStorage"):WaitForChild("ChargementFini", 30)
if chargementFini and chargementFini:IsA("RemoteEvent") then chargementFini:FireServer() end
