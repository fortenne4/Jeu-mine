--!strict
-- Boutique de pioches de Liesel · SCRIPT CLIENT (le HUD)
-- S'ouvre quand le serveur le demande (le joueur a parlé à Liesel). Affiche le catalogue,
-- demande les achats au serveur et affiche sa réponse : aucun calcul d'argent ici.
-- Thème et effets : InterfaceMine ; pioches 3D : IconesObjets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local GuiService = game:GetService("GuiService")

local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local TutoParcours = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("TutoParcours")) -- tutoriel : achat de la Silex
local Force = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Force")) -- puissance affichée = multiplicateur de Force
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local DecorPioches = require(script.Parent:WaitForChild("DecorPioches"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local DialoguePNJ = require(script.Parent:WaitForChild("DialoguePNJ")) -- Liesel parle avant d'ouvrir la boutique (02/12)
local CelebrationPioche = require(script.Parent:WaitForChild("CelebrationPioche")) -- plein écran après un achat (10/12)
local Focus = require(script.Parent:WaitForChild("Focus")) -- tutoriel : focus sur « Acheter » (11/12)
local evOuvrir = ReplicatedStorage:WaitForChild("BoutiqueOuvrir") :: RemoteEvent
local fnAction = ReplicatedStorage:WaitForChild("BoutiqueAction") :: RemoteFunction

local joueur = Players.LocalPlayer

type Etat = {possedees: {[string]: boolean}, equipee: string}

local T = UI.T
local creer, coin, trait, texte, jouer, pop, milliers = UI.creer, UI.coin, UI.trait, UI.texte, UI.jouer, UI.pop, UI.milliers
local FAST, BOUNCY = UI.FAST, UI.BOUNCY
local DISTANCE_FERMETURE = 16
-- 08/12 : une seule stat, la PUISSANCE = Force gagnée par coup (Partage › Force : ×1 … ×40). Barre en racine carrée
-- pour que les premières pioches ne soient pas des traits invisibles.
local PUISSANCE_MAX = 1
for _, def in Pioches.TOUTES do -- exclusives comprises (Dragon de Jade ×160)
	PUISSANCE_MAX = math.max(PUISSANCE_MAX, math.sqrt(Force.multPioche(def.id)))
end
local function multTexte(n: number): string
	local r = math.floor(n * 10 + 0.5) / 10
	local t = if r == math.floor(r) then tostring(math.floor(r)) else string.format("%.1f", r)
	return (t:gsub("%.", ","))
end
local NOIR = Color3.new(0, 0, 0)

-- ================= Fenêtre =================
local gui = creer("ScreenGui", {Name = "BoutiqueLiesel", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 10, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = joueur:WaitForChild("PlayerGui")})
-- Polices du carnet : LuckiestGuy (titres, prix, boutons) et FredokaOne (texte), y compris pour ce qui s'ajoute ensuite
Style.polices(gui)

local F = UI.fenetre(gui, {nom = "Liesel", role = "FABRICANTE D'OUTILS · L'ATELIER", service = "Outils", couleur = Color3.fromRGB(120, 200, 255),
	repliques = {"Une bonne pioche, c'est la moitié du filon !", "Touche pas au tranchant, il est tout frais.",
		"Chaque pioche ici, je l'ai forgée de mes mains.", "Plus loin tu creuses, plus belle il te la faut."}})
local boucles = F.boucles
local majBourse = UI.bourse(F.droite)
local message = UI.toast(gui)
-- Décor du second plan (pioches en contre-jour, minerais, cristaux, rayons, poussière) : propre à cette boutique
local decor = DecorPioches.creer(F.contenu.Parent :: Frame, boucles)

-- ================= Habillage « Gloire des mineurs » (30/11) =================
-- Ombre portée, liseré doré autour de l'intérieur, équerres dorées à gemmes, ruban de titre à cheval sur le bord.
Style.ombreFille(F.racine, 0.03)
Style.liseret(F.racine, {Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.972, 0.954), ZIndex = 2}, 3, 0.022)
Style.coins(F.racine, 46, 50)
do
	local _, bandeTitre = Style.ruban(F.racine, {Name = "Titre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.012),
		Size = UDim2.fromScale(0.36, 0.085), ZIndex = 54}, "BOUTIQUE DE PIOCHES", Color3.fromRGB(150, 36, 30), 30)
	Style.reflet(bandeTitre, boucles, {z = 60, arrondi = 0.22, force = 0.45, duree = 1.2, pause = 3})
	for _, x in {0.03, 0.97} do
		StyleGloire.cristal(bandeTitre, UDim2.fromScale(x, 0.5), 12, StyleGloire.CRISTAL).ZIndex = 61
	end
end
-- Bourse : vraie pièce dessinée (IconesCarnet) à la place du disque doré
do
	local bourse = F.droite:FindFirstChild("Bourse")
	for _, d in if bourse then bourse:GetChildren() else {} do
		if d:IsA("Frame") and d.BackgroundColor3 == T.Or then
			d.BackgroundTransparency = 1
			for _, e in d:GetChildren() do
				if e:IsA("UIStroke") then
					e.Enabled = false
				elseif e:IsA("Frame") then
					e.Visible = false
				end
			end
			IconesCarnet.piece(d).Size = UDim2.fromScale(1.3, 1.3)
		end
	end
	if bourse then
		local ancien = bourse:FindFirstChildOfClass("UIStroke")
		if ancien then
			ancien:Destroy()
		end
		StyleGloire.cadreOr(bourse :: Frame, 2.5)
	end
end

-- Liste des pioches (à gauche). Pas de UIListLayout : les cartes sont placées à la main (voir « Zoom de survol »)
-- pour pouvoir écarter les voisines de la carte survolée ; la hauteur défilable est réglée au même endroit.
local liste = creer("ScrollingFrame", {Name = "Liste", Size = UDim2.fromScale(0.34, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 5, ScrollBarImageColor3 = T.OrFonce, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3, Parent = F.contenu})

-- Fiche détaillée (à droite)
local fiche = UI.panneau({Name = "Fiche", Position = UDim2.fromScale(0.36, 0), Size = UDim2.fromScale(0.64, 1),
	BackgroundColor3 = Color3.fromRGB(44, 34, 28), ZIndex = 3, Parent = F.contenu}, 0.04)
fiche.BackgroundTransparency = 0.2 -- laisse deviner le décor derrière, le contenu reste net
creer("UIPadding", {PaddingLeft = UDim.new(0.025, 0), PaddingRight = UDim.new(0.025, 0), PaddingTop = UDim.new(0.035, 0),
	PaddingBottom = UDim.new(0.035, 0), Parent = fiche})

-- Scène de l'aperçu : rayons qui tournent, halo, socle, pioche 3D
local scene = creer("CanvasGroup", {Name = "Scene", Size = UDim2.fromScale(0.47, 0.79), BackgroundColor3 = T.Fond3D, ZIndex = 4,
	Parent = fiche}, {coin(0.07), trait(T.OrFonce, 2), creer("UIGradient", {Name = "Fond", Rotation = 90})})
local degradeScene = scene:FindFirstChild("Fond") :: UIGradient
local roue = creer("Frame", {Name = "Rayons", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46),
	Size = UDim2.fromScale(2.4, 2.4), SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, Parent = scene})
local NB_RAYONS = 14
local rayons: {Frame} = {}
for i = 1, NB_RAYONS do
	table.insert(rayons, creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(if i % 2 == 0 then 0.05 else 0.09, 1), Rotation = (i - 1) * 180 / NB_RAYONS,
		BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = roue}, {
		creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(0.5, 0.1),
			NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1)})}),
	}))
end
local halos: {Frame} = {}
for i, t in {0.45, 0.68, 0.86} do
	table.insert(halos, creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromScale(0.25 + i * 0.2, 0.25 + i * 0.2), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = t, Parent = scene}, {coin(0.5)}))
end
UI.ombre(scene, 0.86, 0.62)
-- Socle lumineux sous la pioche (teinté à la rareté) et vignette sombre sur les bords de la scène
local socle = Style.socle(scene, 1, boucles, {Position = UDim2.fromScale(0.5, 0.93), Size = UDim2.fromScale(0.62, 0.17)})
for _, v in {{90, Vector2.new(0, 0), UDim2.fromScale(1, 0.18)}, {-90, Vector2.new(0, 1), UDim2.fromScale(1, 0.14)},
	{0, Vector2.new(0, 0), UDim2.fromScale(0.16, 1)}, {180, Vector2.new(1, 0), UDim2.fromScale(0.16, 1)}} do
	creer("Frame", {Name = "Vignette", AnchorPoint = v[2], Position = UDim2.fromScale(v[2].X, v[2].Y), Size = v[3], BackgroundColor3 = NOIR,
		BorderSizePixel = 0, ZIndex = 1, Parent = scene}, {creer("UIGradient", {Rotation = v[1], Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1)})})})
end
-- Cadre doré de la vitrine (hors du CanvasGroup pour que les gemmes des coins dépassent)
do
	local vitrine = creer("Frame", {Name = "CadreVitrine", Size = scene.Size, BackgroundTransparency = 1, ZIndex = 6, Parent = fiche}, {coin(0.07)})
	StyleGloire.cadreOr(vitrine, 3)
	for _, p in {{0, 0}, {1, 0}, {0, 1}, {1, 1}} do
		StyleGloire.cristal(vitrine, UDim2.fromScale(p[1], p[2]), 14, if p[2] == 0 then StyleGloire.CRISTAL else StyleGloire.CRISTAL_VIOLET).ZIndex = 7
	end
end
local apercu = Icones.creer(scene)
apercu.Name, apercu.Active, apercu.ZIndex = "Apercu", true, 2
local echelleApercu = UI.echelle(apercu)
local eclat = creer("Frame", {Name = "Eclat", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1, ZIndex = 3, Parent = scene})
local bandeau = texte({Name = "Bandeau", Font = Enum.Font.Fantasy, TextColor3 = Color3.fromRGB(255, 214, 64), Text = "",
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.03), Size = UDim2.fromScale(0.96, 0.14), ZIndex = 4,
	Parent = scene}, 30)
creer("UIStroke", {Thickness = 2.5, Color = Color3.fromRGB(36, 18, 8), Parent = bandeau})
local astuce = texte({Name = "Astuce", Text = "glisse pour tourner", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin,
	TextTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.97),
	Size = UDim2.fromScale(0.8, 0.065), ZIndex = 4, Parent = scene}, 13)
creer("UIStroke", {Thickness = 1.5, Transparency = 0.5, Parent = astuce})
UI.boucle(roue, TweenInfo.new(30, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation = 360}, boucles)
UI.boucle(halos[1], TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.7}, boucles)

-- Colonne d'infos
local col = creer("Frame", {Name = "Infos", Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 0.79),
	BackgroundTransparency = 1, ZIndex = 4, Parent = fiche})
local nomPioche = texte({Name = "Nom", Font = Enum.Font.Fantasy, TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.fromScale(1, 0.15), ZIndex = 4, Parent = col}, 36)
UI.dore(nomPioche)
local badge = creer("Frame", {Name = "Rarete", Position = UDim2.fromScale(0, 0.165), Size = UDim2.fromScale(0.62, 0.085),
	BackgroundColor3 = T.Gris, ZIndex = 4, Parent = col}, {coin(0.5), trait(NOIR, 1.5, 0.5),
	UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))})
local rarete = texte({Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(20, 14, 10), Position = UDim2.fromScale(0.06, 0.12),
	Size = UDim2.fromScale(0.88, 0.76), ZIndex = 5, Parent = badge}, 18)
local description = texte({Name = "Description", Font = Enum.Font.Merriweather, TextColor3 = T.Parchemin, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.fromScale(0, 0.68), Size = UDim2.fromScale(1, 0.18), ZIndex = 4, Parent = col}, 16)

-- Une stat : valeur animée, écart avec la pioche équipée (▲ vert / ▼ rouge), barre et repère « ta pioche »
type Stat = {barre: Frame, fantome: Frame, ecart: TextLabel, maj: (number, boolean?) -> (), cache: boolean}
local function ligneStat(y: number, libelle: string, format: (number) -> string, g: number?): Stat
	local k = g or 1 -- agrandissement (la puissance, seule stat depuis le 08/12, est en grand)
	texte({Text = libelle, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 120, 100), TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(0.42, 0.065 * k), ZIndex = 4, Parent = col}, 15 * k)
	local ecart = texte({Font = Enum.Font.GothamBlack, TextColor3 = T.Vert, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromScale(0.42, y), Size = UDim2.fromScale(0.26, 0.065 * k), ZIndex = 4, Parent = col}, 15 * k)
	local valeur = texte({Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromScale(0.68, y), Size = UDim2.fromScale(0.32, 0.065 * k), ZIndex = 4, Parent = col}, 17 * k)
	creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(60, 8, 8), Parent = valeur})
	local rail = creer("Frame", {Position = UDim2.fromScale(0, y + 0.075 * k), Size = UDim2.fromScale(1, 0.045 * k),
		BackgroundColor3 = T.Fond3D, ZIndex = 4, Parent = col}, {coin(0.5), trait(T.FerSombre, 1.5)})
	local fantome = creer("Frame", {Name = "Equipee", Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Parchemin,
		BackgroundTransparency = 0.78, ZIndex = 4, Parent = rail}, {coin(0.5)})
	local barre = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Or, ZIndex = 5, Parent = rail}, {coin(0.5),
		UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(160, 160, 160))})
	-- Rail cerclé d'or, reflet qui file sur la barre, graduations gravées
	local ancienTrait = rail:FindFirstChildOfClass("UIStroke")
	if ancienTrait then
		ancienTrait:Destroy()
	end
	StyleGloire.cadreOr(rail, 2)
	Style.reflet(barre, boucles, {z = 6, arrondi = 0.5, force = 0.55, duree = 1.3, pause = 2.6, rotation = 0})
	for k = 1, 9 do
		creer("Frame", {Name = "Graduation", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(k / 10, 0.5),
			Size = UDim2.new(0, 2, 0.55, 0), BackgroundColor3 = NOIR, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 7, Parent = rail})
	end
	local s: Stat = {barre = barre, fantome = fantome, ecart = ecart, maj = function() end, cache = false}
	s.maj = UI.compteur(valeur, function(n)
		return if s.cache then "???" else format(n)
	end)
	return s
end
local statPuissance = ligneStat(0.34, "💪 PUISSANCE", function(n)
	return "×" .. multTexte(n * n) -- la barre est en racine carrée : on affiche le carré
end, 1.6)

local comparaison = creer("Frame", {Name = "Comparaison", Position = UDim2.fromScale(0, 0.89), Size = UDim2.fromScale(1, 0.11),
	BackgroundColor3 = T.Fond3D, BackgroundTransparency = 0.3, ZIndex = 4, Parent = col}, {coin(0.3)})
local vignetteEquipee = Icones.creer(creer("Frame", {Position = UDim2.fromScale(0.02, 0.05), Size = UDim2.fromScale(0.9, 0.9),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 5, Parent = comparaison}))
vignetteEquipee.ZIndex = 5
local texteComparaison = texte({Font = Enum.Font.GothamBold, TextColor3 = T.Gris, TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromScale(0.2, 0.15), Size = UDim2.fromScale(0.78, 0.7), ZIndex = 5, Parent = comparaison}, 14)

local principal = UI.boutonPrincipal({Name = "Bouton", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
	Size = UDim2.fromScale(1, 0.17), ZIndex = 4, Parent = fiche}, boucles)
local bouton = principal.bouton
-- Anneau doré biseauté autour du bouton (visible quand on peut agir) et icône dessinée à gauche du texte
local anneauBouton = creer("Frame", {Name = "AnneauOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 8, 1, 8), BackgroundTransparency = 1, ZIndex = 3, Parent = bouton}, {coin(0.24)})
StyleGloire.cadreOr(anneauBouton, 3)
local iconeBouton = Style.icone(bouton, {Name = "Icone", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.035, 0.5),
	Size = UDim2.fromScale(0.16, 0.92), ZIndex = 4})
-- Fiche : liseré doré intérieur
-- (la fiche a un UIPadding de 2,5 % / 3,5 % de chaque côté : 1/0,95 et 1/0,93 ramènent le liseré au bord)
Style.liseret(fiche, {Size = UDim2.new(1 / 0.95, -8, 1 / 0.93, -8), ZIndex = 3}, 2, 0.04)

-- ================= Rotation de l'aperçu (glisser) =================
local glisse: Vector3? = nil
local derniereMain = 0
apercu.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		glisse = input.Position
		TweenService:Create(astuce, FAST, {TextTransparency = 1}):Play()
	end
end)
UserInputService.InputChanged:Connect(function(input)
	local depart = glisse
	local v = Icones.vue(apercu)
	if depart and v and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - depart
		v.angle -= d.X * 0.012
		v.hauteur = math.clamp(v.hauteur + d.Y * 0.008, -0.9, 0.9)
		v.vitesse = 0
		glisse = input.Position
		derniereMain = os.clock()
		Icones.placer(apercu)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		glisse = nil
	end
end)

-- ================= État et rendu =================
local etat: Etat = {possedees = {[Pioches.DEPART] = true}, equipee = Pioches.DEPART}
local selection = Pioches.DEPART
local positionLiesel: Vector3? = nil
local enAttente = false
type Carte = {bouton: TextButton, statut: TextLabel, pastille: Frame, lueur: Frame, nom: TextLabel, rarete: TextLabel, bande: Frame, fond: Frame,
	vignette: ViewportFrame, trait: UIStroke, echelle: UIScale, rang: number, cibleY: number?, cibleS: number?,
	icone: Style.Emplacement, gemme: Frame, socle: Frame}
local cartes: {[string]: Carte} = {}
local ordreCartes: {Carte} = {}
-- Un seul reflet qui balaie la carte choisie (déplacé d'une carte à l'autre, jamais recréé)
local refletCarte = Style.reflet(nil :: any, boucles, {z = 7, arrondi = 0.2, force = 0.32, duree = 1, pause = 2.2})
local focus: string? = nil -- carte survolée / touchée / sélectionnée à la manette (zoom)
local enDevoilement: {[string]: boolean} = {}

local function pieces(): number
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v.Value else 0
end

-- Minerais du sac (SacEtat, envoyé par Sac.server) : les pioches demandent aussi des minerais (refonte de l'économie)
local Forge = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Forge"))
local sacMinerais: {[string]: number} = {}
local function nomMinerai(id: string): string
	local m = Forge.MINERAIS[id]
	return if m then m.nom else id
end
-- liste triée des minerais demandés : {id, demande, possede}
local function materiauxDe(def: Pioches.Pioche): {{any}}
	local liste = {}
	for id, n in def.materiaux or {} do
		table.insert(liste, {id, n, sacMinerais[id] or 0})
	end
	table.sort(liste, function(a, b) return a[1] < b[1] end)
	return liste
end
local function premierManquant(def: Pioches.Pioche): {any}?
	for _, e in materiauxDe(def) do
		if e[3] < e[2] then
			return e
		end
	end
	return nil
end

local function rangSuivant(): number?
	for i, def in Pioches.LISTE do
		if not etat.possedees[def.id] then
			return i
		end
	end
	return nil
end

local function revelee(id: string): boolean
	if enDevoilement[id] then
		return false
	end
	if etat.possedees[id] then
		return true
	end
	local def = Pioches.get(id)
	if def and def.exclusive then
		return true -- les exclusives sont toujours montrées : elles donnent envie du Passe du Mineur
	end
	local r = rangSuivant()
	return r ~= nil and Pioches.LISTE[r].id == id
end

-- icone : dessin IconesCarnet affiché à gauche du texte (pièce, cadenas, coche, gemme) ; plus aucun emoji ni glyphe
type EtatBouton = {texte: string, couleur: Color3, actif: boolean, action: string?, icone: string?}
local function etatBouton(def: Pioches.Pioche): EtatBouton
	if etat.equipee == def.id then
		return {texte = "ÉQUIPÉE", couleur = T.Gris, actif = false, icone = "coche"}
	elseif etat.possedees[def.id] then
		return {texte = "ÉQUIPER", couleur = Color3.fromRGB(70, 140, 220), actif = true, action = "equiper"}
	elseif def.exclusive then
		return {texte = "VOIE DORÉE DU PASSE", couleur = Color3.fromRGB(150, 100, 20), actif = false, icone = "cadenas"}
	end
	local avant = Pioches.precedente(def.id)
	if not revelee(def.id) then
		return {texte = "PIOCHE INCONNUE", couleur = Color3.fromRGB(46, 40, 38), actif = false, icone = "cadenas"}
	elseif avant and not etat.possedees[avant.id] then
		return {texte = "D'ABORD : " .. string.upper(avant.nom), couleur = Color3.fromRGB(90, 80, 72), actif = false, icone = "cadenas"}
	elseif pieces() < def.prix then
		local reste = def.prix - pieces()
		local libelle = if reste == 1 then "IL MANQUE 1 PIÈCE" else string.format("IL MANQUE %s PIÈCES", milliers(reste))
		return {texte = libelle, couleur = Color3.fromRGB(150, 60, 50), actif = false, icone = "piece"}
	end
	local manque = premierManquant(def)
	if manque then
		return {texte = "IL MANQUE " .. (manque[2] - manque[3]) .. " " .. string.upper(nomMinerai(manque[1])),
			couleur = Color3.fromRGB(150, 60, 50), actif = false, icone = "gemme"}
	end
	return {texte = "ACHETER · " .. milliers(def.prix), couleur = T.Vert, actif = true, action = "acheter", icone = "piece"}
end

local function definirBouton(b: EtatBouton)
	local actif = b.actif and not enAttente
	principal.definir(if enAttente then "…" else b.texte, b.couleur, actif)
	local ic = if enAttente then nil else b.icone
	iconeBouton.montrer(ic)
	principal.texte.Position = UDim2.fromScale(if ic then 0.57 else 0.5, 0.5)
	principal.texte.Size = UDim2.fromScale(if ic then 0.76 else 0.9, 0.56)
	anneauBouton.Visible = actif
end

local function majStat(s: Stat, valeur: number, equipee: number, max: number, d: number, couleur: Color3, cachee: boolean)
	TweenService:Create(s.fantome, FAST, {Size = UDim2.fromScale(equipee / max, 1)}):Play()
	s.cache = cachee
	if cachee then
		s.maj(0, true)
		s.ecart.Text = ""
		TweenService:Create(s.barre, FAST, {Size = UDim2.fromScale(0, 1)}):Play()
		return
	end
	s.maj(valeur)
	local avant = s.ecart.Text
	if math.abs(d) < 1e-3 then
		s.ecart.Text = "="
		s.ecart.TextColor3 = T.Gris
	else
		s.ecart.Text = (if d > 0 then "▲ +" else "▼ −") .. multTexte(math.abs(d))
		s.ecart.TextColor3 = if d > 0 then T.Vert else T.Rouge
	end
	if s.ecart.Text ~= avant then
		pop(s.ecart, 0.6)
	end
	TweenService:Create(s.barre, BOUNCY, {Size = UDim2.fromScale(valeur / max, 1), BackgroundColor3 = couleur}):Play()
end

local function colorerScene(def: Pioches.Pioche, cachee: boolean)
	local fondA, fondB, rayon
	if cachee then
		fondA, fondB, rayon = Color3.fromRGB(70, 140, 235), Color3.fromRGB(235, 70, 45), Color3.fromRGB(225, 240, 255)
	else
		local c = Pioches.RARETES[def.rarete] or T.Or
		fondA, fondB, rayon = c:Lerp(T.Fond3D, 0.35), def.lueur:Lerp(T.Fond3D, 0.7), c:Lerp(Color3.new(1, 1, 1), 0.55)
	end
	degradeScene.Color = ColorSequence.new(fondA, fondB)
	for _, r in rayons do
		r.BackgroundColor3 = rayon
	end
	for _, h in halos do
		h.BackgroundColor3 = if cachee then Color3.new(1, 1, 1) else rayon
	end
	socle.teinter(if cachee then Color3.fromRGB(150, 190, 255) else (Pioches.RARETES[def.rarete] or T.Or))
end

local function afficherModele(def: Pioches.Pioche, cachee: boolean)
	Icones.definir(apercu, "pioche", def.id, {silhouette = cachee, vitesse = 0.8, marge = 1.0, hauteur = 0.15})
	colorerScene(def, cachee)
end

local function rafraichirFiche()
	local def = Pioches.get(selection) :: Pioches.Pioche
	local cachee = not revelee(def.id)
	local couleurRarete = Pioches.RARETES[def.rarete] or T.Gris
	local eq = Pioches.get(etat.equipee) or def
	if cachee then
		nomPioche.Text = "???"
		rarete.Text = "RARETÉ INCONNUE"
		badge.BackgroundColor3 = T.Inactif
		description.Text = ""
		bandeau.Text = "QUELLE EST CETTE PIOCHE ?"
	else
		nomPioche.Text = def.nom
		rarete.Text = string.upper(def.rarete) .. "  " .. string.rep("★", UI.NIVEAUX[def.rarete] or 1)
		badge.BackgroundColor3 = couleurRarete
		description.Text = ""
		local mats = materiauxDe(def)
		if def.exclusive and not etat.possedees[def.id] then
			description.Text = "Exclusive : récompense du niveau 10 de la voie dorée du Passe du Mineur. Introuvable en boutique."
		elseif #mats > 0 and not etat.possedees[def.id] then
			local morceaux = {}
			for _, e in mats do
				table.insert(morceaux, string.format("%s %d/%d", nomMinerai(e[1]), math.min(e[3], e[2]), e[2]))
			end
			description.Text = "Demande aussi : " .. table.concat(morceaux, " · ")
		end
		if not enDevoilement[def.id] and bandeau:GetAttribute("Revelation") ~= def.id then
			bandeau.Text = ""
		end
	end
	majStat(statPuissance, math.sqrt(Force.multPioche(def.id)), math.sqrt(Force.multPioche(eq.id)), PUISSANCE_MAX, Force.multPioche(def.id) - Force.multPioche(eq.id),
		Color3.fromRGB(235, 45, 40), cachee)
	Icones.definir(vignetteEquipee, "pioche", eq.id, {vitesse = 0, hauteur = 0.1})
	texteComparaison.Text = if eq.id == def.id then "C'est ta pioche actuelle" else "Comparée à ta " .. eq.nom
	definirBouton(etatBouton(def))
end

local function rafraichirListe()
	for _, def in Pioches.TOUTES do
		local c = cartes[def.id]
		if not c then
			continue
		end
		local choisie = def.id == selection
		local vue = revelee(def.id)
		local couleurRarete = Pioches.RARETES[def.rarete] or T.Gris
		-- Carte choisie : liseré doré (reflet doré aussi, sinon le reflet de rareté teinte l'or en brun)
		UI.rarete(c.bouton, if choisie then T.Or elseif vue then couleurRarete else Color3.fromRGB(110, 30, 26),
			if choisie then 4 elseif vue then UI.NIVEAUX[def.rarete] or 1 else 1, boucles)
		c.trait.Color = if choisie then T.Or elseif vue then couleurRarete else Color3.fromRGB(110, 30, 26)
		c.trait.Thickness = if focus == def.id then 4 elseif choisie then 3.5 else c.trait.Thickness
		c.bouton.BackgroundColor3 = if not vue then (if choisie then Color3.fromRGB(30, 22, 22) else Color3.fromRGB(14, 11, 10))
			else couleurRarete:Lerp(Color3.fromRGB(24, 16, 12), if choisie then 0.55 else 0.7) -- teinte de la rareté (plus de gris)
		c.lueur.Visible = choisie and vue
		c.nom.Text = if vue then def.nom else "???"
		c.nom.TextColor3 = if vue then T.Parchemin else T.Gris
		c.rarete.Text = if vue then def.rarete .. "  ·  💪 ×" .. multTexte(Force.multPioche(def.id)) else "Inconnue"
		c.rarete.TextColor3 = if vue then couleurRarete else Color3.fromRGB(90, 84, 80)
		c.bande.BackgroundColor3 = if vue then couleurRarete else Color3.fromRGB(40, 36, 36)
		c.fond.BackgroundColor3 = if vue then couleurRarete:Lerp(T.Fond3D, 0.3) else Color3.fromRGB(150, 40, 30)
		Icones.definir(c.vignette, "pioche", def.id, {silhouette = not vue, vitesse = 0, hauteur = 0.1})
		local v = Icones.vue(c.vignette)
		if v then
			v.vitesse = if choisie then 0.9 else 0
		end
		-- Pastille de statut : vrai cadenas, sceau vert (équipée), possédée, ou prix avec vraie pièce (doré si on peut payer, rouge sinon)
		local fondPastille, transpPastille, ic = T.Fond3D, 0.25, nil :: string?
		if not vue then
			c.statut.Text = "SECRÈTE"
			c.statut.TextColor3 = T.Gris
			fondPastille, ic = Color3.fromRGB(24, 18, 16), "cadenas"
		elseif etat.equipee == def.id then
			c.statut.Text = "ÉQUIPÉE"
			c.statut.TextColor3 = Color3.new(1, 1, 1)
			fondPastille, transpPastille, ic = Color3.fromRGB(46, 130, 60), 0, "coche"
		elseif etat.possedees[def.id] then
			c.statut.Text = "POSSÉDÉE"
			c.statut.TextColor3 = T.Parchemin
			fondPastille, transpPastille = Color3.fromRGB(60, 90, 140), 0.1
		elseif def.exclusive then
			c.statut.Text = "PASSE"
			c.statut.TextColor3 = T.Or
			fondPastille, ic = Color3.fromRGB(40, 30, 14), "cadenas"
		else
			local assez = pieces() >= def.prix
			c.statut.Text = milliers(def.prix)
			c.statut.TextColor3 = if assez then T.Or else Color3.fromRGB(255, 130, 110)
			fondPastille, ic = if assez then Color3.fromRGB(40, 30, 14) else Color3.fromRGB(60, 20, 16), "piece"
		end
		c.pastille.BackgroundColor3, c.pastille.BackgroundTransparency = fondPastille, transpPastille
		c.icone.montrer(ic)
		c.statut.Position = UDim2.fromScale(if ic then 0.58 else 0.5, 0.5)
		c.statut.Size = UDim2.fromScale(if ic then 0.72 else 0.86, 0.74)
		-- Gemme de rareté et socle du médaillon
		c.gemme.BackgroundColor3 = if vue then couleurRarete else Color3.fromRGB(70, 60, 56)
		c.socle.BackgroundColor3 = if vue then couleurRarete else Color3.fromRGB(120, 40, 30)
		if choisie and refletCarte.Parent ~= c.bouton then
			refletCarte.Parent = c.bouton
		end
	end
end

local function rafraichir()
	rafraichirListe()
	rafraichirFiche()
end

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("SacEtat", 60)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(nouvel)
			if type(nouvel) == "table" and type(nouvel.minerais) == "table" then
				sacMinerais = nouvel.minerais
				pcall(rafraichir)
			end
		end)
	end
end)

local function choisir(id: string)
	if selection == id then
		return
	end
	selection = id
	jouer("clic", 1.2)
	afficherModele(Pioches.get(id) :: Pioches.Pioche, not revelee(id))
	rafraichir()
	pop(scene, 0.92)
	echelleApercu.Scale = 0.5
	TweenService:Create(echelleApercu, BOUNCY, {Scale = 1}):Play()
end

-- ================= Zoom de survol des cartes =================
-- La carte survolée (souris), touchée (mobile) ou sélectionnée (manette) grossit et passe devant ; ses voisines
-- rapetissent un peu et s'écartent. Positions calculées ici (pas de UIListLayout) et animées depuis leur valeur
-- actuelle : passer vite d'une carte à l'autre enchaîne les tweens sans saut.
local ZOOM, VOISINE, LOINTAINE = 1.16, 0.92, 0.96
local LARGEUR_CARTE = 0.85 -- part de la largeur de la liste : la carte zoomée (×1,16) tient encore sans être coupée
local ESPACE = 8 -- px entre deux cartes au repos
local ECART = 0.1 -- décalage des voisines, en hauteur de carte
local INFO_ZOOM = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local INFO_GLISSE = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local echelleFenetre = UI.echelle(F.racine) -- l'ouverture anime ce UIScale : on mesure en unités non mises à l'échelle
local largeurConnue = 0

local function largeurListe(): number
	return liste.AbsoluteWindowSize.X / math.max(echelleFenetre.Scale, 0.05)
end

local function disposer(instantane: boolean?, largeurForcee: number?)
	local largeurVue = largeurForcee or math.floor(largeurListe() + 0.5)
	if largeurVue < 10 then
		return
	end
	largeurConnue = largeurVue
	local l = math.floor(largeurVue * LARGEUR_CARTE)
	local h = math.floor(l / 4)
	local marge = math.ceil(h * (ZOOM - 1) / 2 + h * ECART) + 4
	local c0 = if focus then cartes[focus] else nil
	local iFocus = if c0 then c0.rang else nil
	for i, c in ordreCartes do
		local y = marge + (i - 1) * (h + ESPACE) + h / 2
		local s = 1
		if iFocus then
			local d = i - iFocus
			if d == 0 then
				s = ZOOM
			else
				s = if math.abs(d) == 1 then VOISINE else LOINTAINE
				y += (if d > 0 then 1 else -1) * h * ECART
			end
		end
		c.bouton.Size = UDim2.fromOffset(l, h)
		c.bouton.ZIndex = if i == iFocus then 6 else 3 -- la carte zoomée passe devant ses voisines
		local pos = UDim2.fromOffset(largeurVue / 2, y)
		if instantane then
			c.bouton.Position, c.echelle.Scale = pos, s
		else
			if c.cibleY ~= y then
				TweenService:Create(c.bouton, INFO_GLISSE, {Position = pos}):Play()
			end
			if c.cibleS ~= s then
				TweenService:Create(c.echelle, if s > 1 then INFO_ZOOM else INFO_GLISSE, {Scale = s}):Play()
			end
		end
		c.cibleY, c.cibleS = y, s
	end
	liste.CanvasSize = UDim2.fromOffset(0, marge * 2 + #ordreCartes * (h + ESPACE) - ESPACE)
end

-- Plusieurs changements dans la même image (sortie d'une carte + entrée dans la suivante) : un seul recalcul
local dispositionDemandee = false
local function demanderDisposition()
	if dispositionDemandee then
		return
	end
	dispositionDemandee = true
	task.defer(function()
		dispositionDemandee = false
		disposer(false, if largeurConnue > 0 then largeurConnue else nil)
	end)
end
local function definirFocus(id: string?)
	if focus ~= id then
		focus = id
		demanderDisposition()
	end
end
liste:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function()
	-- Pendant l'animation d'ouverture seule l'échelle change : rien à recalculer
	if math.abs(math.floor(largeurListe() + 0.5) - largeurConnue) >= 1 then
		disposer(true)
	end
end)

-- Petit rebond d'une carte (révélation) puis retour à son échelle de zoom
local function rebondir(c: Carte, depart: number)
	c.echelle.Scale = depart
	c.cibleS = nil
	demanderDisposition()
end

-- Cartes de la liste (dans l'ordre de progression, puis les exclusives), numérotées comme un carnet de collection
for i, def in Pioches.TOUTES do
	local carte = creer("TextButton", {Name = def.id, LayoutOrder = i, Text = "", AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(240, 60), BackgroundColor3 = T.Carte, ZIndex = 3, Parent = liste},
		{coin(0.2), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(215, 205, 200))})
	local echelleCarte = creer("UIScale", {Parent = carte}) :: UIScale
	local tr = UI.rarete(carte, T.Gris, 1, boucles)
	-- Lueur dorée de la carte choisie (même langage visuel que le comptoir de Gaspard)
	local lueur = creer("Frame", {Name = "Lueur", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Or, BorderSizePixel = 0, Visible = false,
		ZIndex = 3, Parent = carte}, {coin(0.2), creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.62),
		NumberSequenceKeypoint.new(0.55, 0.92), NumberSequenceKeypoint.new(1, 1)})})})
	local bande = creer("Frame", {Name = "Bande", Position = UDim2.fromScale(0.012, 0.15), Size = UDim2.fromScale(0.018, 0.7),
		BorderSizePixel = 0, ZIndex = 4, Parent = carte}, {coin(0.5)})
	local fond = creer("Frame", {Name = "Fond", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.045, 0.5),
		Size = UDim2.fromScale(0.82, 0.82), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 4, Parent = carte},
		{coin(0.3), trait(NOIR, 1.5, 0.4), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(60, 50, 50))})
	-- Médaillon : petit socle lumineux sous la pioche, liseré doré, gemme de rareté sur le coin
	local socleCarte = creer("Frame", {Name = "Socle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.84),
		Size = UDim2.fromScale(0.8, 0.2), BackgroundColor3 = T.Or, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 4, Parent = fond},
		{coin(0.5), creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1)})})})
	local ancienTrait = fond:FindFirstChildOfClass("UIStroke")
	if ancienTrait then
		ancienTrait:Destroy()
	end
	StyleGloire.cadreOr(fond, 2)
	local gemme = StyleGloire.cristal(fond, UDim2.fromScale(0.1, 0.1), 11)
	gemme.ZIndex = 6
	local vignette = Icones.creer(fond)
	vignette.ZIndex = 5
	texte({Text = string.format("N°%02d", i), Font = Enum.Font.GothamBold, TextColor3 = T.Gris, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.27, 0.1), Size = UDim2.fromScale(0.2, 0.24), ZIndex = 4, Parent = carte}, 12)
	-- Nom sur toute la largeur (les noms longs ne rétrécissent plus) ; statut / prix dans une pastille en haut à droite
	local nom = texte({Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.27, 0.34), Size = UDim2.fromScale(0.7, 0.34), ZIndex = 4, Parent = carte}, 20)
	local rar = texte({Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.27, 0.68), Size = UDim2.fromScale(0.68, 0.22), ZIndex = 4, Parent = carte}, 13)
	local pastille = creer("Frame", {Name = "Statut", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.965, 0.09),
		Size = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = T.Fond3D, BackgroundTransparency = 0.25, ZIndex = 4, Parent = carte},
		{coin(0.5), trait(NOIR, 1, 0.5)})
	local statut = texte({Font = Enum.Font.GothamBlack, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.74), ZIndex = 5, Parent = pastille}, 15)
	creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(20, 10, 4), Transparency = 0.2, Parent = statut})
	-- Icône dessinée qui déborde à gauche de la pastille (pièce, cadenas, sceau)
	local iconeStatut = Style.icone(pastille, {Name = "Icone", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.06, 0.5),
		Size = UDim2.fromScale(1.55, 1.55), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 6})
	local c: Carte = {bouton = carte, statut = statut, pastille = pastille, lueur = lueur, nom = nom, rarete = rar, bande = bande, fond = fond, vignette = vignette,
		trait = tr, echelle = echelleCarte, rang = i, icone = iconeStatut, gemme = gemme, socle = socleCarte}
	cartes[def.id] = c
	table.insert(ordreCartes, c)
	local function entrer()
		definirFocus(def.id)
		local v = Icones.vue(vignette)
		if v then
			v.vitesse = 2
		end
		TweenService:Create(tr, FAST, {Thickness = 4}):Play()
	end
	local function sortir()
		if focus == def.id then
			definirFocus(nil)
		end
		local v = Icones.vue(vignette)
		if v then
			v.vitesse = if def.id == selection then 0.9 else 0
		end
		TweenService:Create(tr, FAST, {Thickness = if def.id == selection then 3.5 else 1 + math.min(UI.NIVEAUX[def.rarete] or 1, 4) * 0.5}):Play()
	end
	carte.MouseEnter:Connect(function()
		jouer("survol", 1.6)
		entrer()
	end)
	carte.MouseLeave:Connect(sortir)
	carte.SelectionGained:Connect(entrer) -- manette
	carte.SelectionLost:Connect(sortir)
	-- Appui : léger écrasement, puis retour au zoom
	carte.MouseButton1Down:Connect(function()
		TweenService:Create(echelleCarte, TweenInfo.new(0.08), {Scale = (c.cibleS or 1) * 0.94}):Play()
	end)
	carte.MouseButton1Up:Connect(function()
		TweenService:Create(echelleCarte, INFO_ZOOM, {Scale = c.cibleS or 1}):Play()
	end)
	carte.Activated:Connect(function()
		definirFocus(def.id) -- tactile : l'appui donne le focus (il reste jusqu'au prochain appui)
		choisir(def.id)
	end)
end
disposer(true)

-- ================= Révélation d'une nouvelle pioche =================
local function devoiler(def: Pioches.Pioche)
	local c = cartes[def.id]
	enDevoilement[def.id] = true
	selection = def.id
	afficherModele(def, true)
	rafraichir()
	bandeau:SetAttribute("Revelation", def.id)
	bandeau.Text = "PROCHAINE PIOCHE"
	pop(bandeau)
	if c and F.estOuverte() then
		local hauteurVue = liste.AbsoluteWindowSize.Y / math.max(echelleFenetre.Scale, 0.05)
		liste.CanvasPosition = Vector2.new(0, math.max(0, (c.cibleY or 0) - hauteurVue * 0.4))
		for _, r in {-4, 4, -3, 3, 0} do
			TweenService:Create(c.bouton, TweenInfo.new(0.06), {Rotation = r}):Play()
			task.wait(0.06)
		end
	end
	for k = 1, 3 do
		if not F.estOuverte() then
			break
		end
		jouer("metal", 0.7 + k * 0.15)
		UI.secouer(scene, 3 + k * 2)
		task.wait(0.3)
	end
	enDevoilement[def.id] = nil
	if not gui.Enabled then
		return
	end
	afficherModele(def, false)
	rafraichir()
	UI.celebrer(scene, Pioches.RARETES[def.rarete] or T.Or)
	bandeau.Text = "★ " .. string.upper(def.nom) .. " ★"
	pop(bandeau, 0.5)
	echelleApercu.Scale = 0.2
	TweenService:Create(echelleApercu, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	if c then
		rebondir(c, 0.8)
	end
	jouer("succes", 1.35)
	message(string.format("Prochaine pioche : %s · %s pièces", def.nom, milliers(def.prix)), true)
	if c then
		for k = 0, 2 do
			task.delay(0.5 + k * 0.45, pop, c.pastille, 0.7)
		end
	end
	task.delay(2.5, function()
		if bandeau:GetAttribute("Revelation") == def.id then
			bandeau:SetAttribute("Revelation", nil)
			if selection ~= def.id or revelee(def.id) then
				bandeau.Text = if revelee(selection) then "" else "QUELLE EST CETTE PIOCHE ?"
			end
		end
	end)
end

-- ================= Achat / équipement (le serveur décide) =================
-- État reçu du serveur, vérifié : pioche équipée inconnue du catalogue → pioche de départ
-- (défini avant le bouton : avant, l'achat appelait une fonction encore inconnue et l'interface restait figée)
local function validerEtat(e: any): Etat?
	if type(e) ~= "table" or type(e.possedees) ~= "table" then
		return nil
	end
	local possedees: {[string]: boolean} = {[Pioches.DEPART] = true}
	for id, v in e.possedees do
		if type(id) == "string" and v == true and Pioches.get(id) then
			possedees[id] = true
		end
	end
	local equipee = if type(e.equipee) == "string" and Pioches.get(e.equipee) then e.equipee else Pioches.DEPART
	return {possedees = possedees, equipee = equipee}
end

-- Tutoriel (11/12) : étape « pioche » (attribut serveur « TutoEtape ») : Liesel ouvre directement sa boutique, focus sur
-- « Acheter » la Silex ; après la célébration la boutique se referme seule et le joueur retourne miner
local function modeTuto(): boolean
	return joueur:GetAttribute("TutoEtape") == "pioche"
end

bouton.Activated:Connect(function()
	if enAttente or not bouton.Active then
		return
	end
	local def = Pioches.get(selection) :: Pioches.Pioche
	local b = etatBouton(def)
	if not b.action then
		return
	end
	local etaitTuto = modeTuto()
	jouer("clic")
	enAttente = true
	rafraichirFiche()
	local ok, rep = pcall(function()
		return fnAction:InvokeServer({action = b.action, id = def.id})
	end)
	enAttente = false
	local etatRecu = if ok and type(rep) == "table" then validerEtat(rep.etat) else nil
	if etatRecu then
		local equipeeAvant = etat.equipee
		etat = etatRecu
		local achat = rep.ok == true and b.action == "acheter" and etat.possedees[def.id] == true
		if not achat then
			message(tostring(rep.message), rep.ok == true)
		end
		if achat then
			-- Moment fort : célébration plein écran, puis la carte de la prochaine pioche est mise en avant
			local r = rangSuivant()
			local suivante = r and Pioches.LISTE[r]
			if suivante then
				enDevoilement[suivante.id] = true
			end
			Focus.retirer("pioche")
			CelebrationPioche.jouer(def.id, equipeeAvant, function()
				if etaitTuto then
					F.fermerFenetre()
					return
				end
				if suivante and enDevoilement[suivante.id] then
					devoiler(suivante)
				end
			end)
		elseif rep.ok then
			jouer("succes", 1.3)
			UI.celebrer(scene, def.lueur, "ÉQUIPÉE !")
			echelleApercu.Scale = 1.25
			TweenService:Create(echelleApercu, BOUNCY, {Scale = 1}):Play()
			pop(F.racine, 0.97)
			-- Gerbe de pièces qui jaillit de la vitrine (centre de la scène, en échelle de la fiche)
			Style.pluiePieces(fiche, Vector2.new(0.24, 0.42), 10, 30)
		else
			jouer("clic", 0.6)
			UI.secouer(bouton)
		end
	else
		message("Liesel n'a pas répondu, réessaie", false)
		UI.secouer(bouton)
	end
	rafraichir()
end)

-- ================= Ouverture / fermeture =================
local rotation: RBXScriptConnection? = nil

F.surFermeture.Event:Connect(function()
	decor.arreter()
	focus = nil
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	if rotation then
		rotation:Disconnect()
		rotation = nil
	end
end)

local function ouvrirBoutique(nouvelEtat: Etat, position: Vector3)
	etat = nouvelEtat
	positionLiesel = position
	selection = if Pioches.get(etat.equipee) then etat.equipee else Pioches.DEPART
	for _, def in Pioches.LISTE do
		if not etat.possedees[def.id] then
			selection = def.id
			break
		end
	end
	table.clear(enDevoilement)
	bandeau:SetAttribute("Revelation", nil)
	afficherModele(Pioches.get(selection) :: Pioches.Pioche, not revelee(selection))
	rafraichir()
	astuce.TextTransparency = 0.35
	if F.estOuverte() then
		return
	end
	F.ouvrir()
	decor.demarrer()
	-- Remise au repos avec la dernière largeur connue (les tailles absolues lues juste après F.ouvrir() peuvent être périmées)
	disposer(true, if largeurConnue > 0 then largeurConnue else nil)
	-- Manette : la carte de la pioche affichée est sélectionnée d'office
	local c = cartes[selection]
	if UserInputService.GamepadEnabled and c then
		GuiService.SelectedObject = c.bouton
	end
	rotation = RunService.RenderStepped:Connect(function(dt)
		local v = Icones.vue(apercu)
		if v and not glisse and os.clock() - derniereMain > 1.5 then
			v.vitesse = 0.8
			v.hauteur += (0.15 - v.hauteur) * math.min(1, dt * 2)
		end
	end)
end

-- 02/12 : parler à Liesel ouvre d'abord un petit dialogue (DialoguePNJ) ; « Acheter une pioche » ouvre la boutique
-- ci-dessus (08/12 : plus de réparation, les outils ne s'usent plus).
local REPLIQUES_LIESEL = {
	"Bienvenue à l'atelier ! Qu'est-ce qui t'amène, mineur ?",
	"Tiens, un client ! Une pioche neuve, ou celle-ci a besoin d'un peu d'amour ?",
	"Attention aux copeaux… Alors, qu'est-ce que je peux faire pour toi ?",
	"Toutes mes pioches sont faites main. Tu viens en choisir une ?",
}

local function parlerALiesel(e: Etat, position: Vector3)
	local point = workspace:FindFirstChild("InteractionLiesel")
	local invite = point and point:FindFirstChild("PromptBoutique")
	DialoguePNJ.ouvrir({service = "Outils", nom = "Liesel", role = "Fabricante d'outils", repliques = REPLIQUES_LIESEL,
		position = position, invite = if invite and invite:IsA("ProximityPrompt") then invite else nil,
		choix = function()
			return {
				{texte = "Acheter une pioche", detail = "Voir les pioches de l'atelier", ferme = true, agir = function()
					ouvrirBoutique(e, position)
					return nil
				end},
				DialoguePNJ.choixRien(),
			}
		end})
end

evOuvrir.OnClientEvent:Connect(function(nouvelEtat: any, position: any)
	local e = validerEtat(nouvelEtat)
	if e and typeof(position) == "Vector3" then
		if F.estOuverte() then
			ouvrirBoutique(e, position) -- déjà ouverte : simple mise à jour, comme avant
		elseif modeTuto() and not DialoguePNJ.estOuvert() then
			ouvrirBoutique(e, position)
		elseif not DialoguePNJ.estOuvert() then
			parlerALiesel(e, position)
		end
	end
end)

-- Tutoriel : boutique ouverte à l'étape « pioche » → tout est assombri sauf le bouton d'achat de la Silex
task.spawn(function()
	while true do
		task.wait(0.15)
		if F.estOuverte() and modeTuto() and not enAttente and selection == TutoParcours.PIOCHE and bouton.Active then
			Focus.montrer("pioche", bouton, "Achète ta nouvelle pioche : elle tape plus fort !", {quitter = F.fermerFenetre})
		elseif Focus.proprietaire() == "pioche" and not enAttente then
			Focus.retirer("pioche")
		end
	end
end)

-- Fermeture au clavier / manette : touche d'interaction (E / X), gérée par InterfaceMine.fenetre

-- Pièces : compteur qui défile + boutons qui se mettent à jour
local function suivrePieces()
	local stats = joueur:WaitForChild("leaderstats", 30)
	local v = stats and stats:WaitForChild("Pièces", 30)
	if not (v and v:IsA("IntValue")) then
		return
	end
	majBourse(v.Value, true)
	v.Changed:Connect(function(n)
		majBourse(n)
		if F.estOuverte() then
			rafraichir()
		end
	end)
end
task.spawn(suivrePieces)

-- On s'éloigne de Liesel ou on meurt : la boutique se ferme
task.spawn(function()
	while true do
		task.wait(0.3)
		if F.estOuverte() then
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
			if not (racine and racine:IsA("BasePart") and humanoid and humanoid.Health > 0 and positionLiesel)
				or (racine.Position - positionLiesel).Magnitude > DISTANCE_FERMETURE then
				F.fermerFenetre()
			end
		end
	end
end)

-- ================= Invite « Voir les pioches » / « Forger » quand on s'approche d'un PNJ =================
-- Le serveur crée l'invite (ProximityPrompt, attribut Theme = "Boutique") ; on la dessine ici.
-- Clavier : E · manette : X · mobile : on touche la carte.
local invites: {[ProximityPrompt]: BillboardGui} = {}

local function toucheAffichee(prompt: ProximityPrompt, typeEntree: Enum.ProximityPromptInputType): string
	if typeEntree == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	elseif typeEntree == Enum.ProximityPromptInputType.Touch then
		return "OK"
	end
	local s = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if s ~= "" then s else prompt.KeyboardKeyCode.Name
end

local function montrerInvite(prompt: ProximityPrompt, typeEntree: Enum.ProximityPromptInputType)
	if prompt:GetAttribute("Theme") ~= "Boutique" or invites[prompt] then
		return
	end
	local bb = creer("BillboardGui", {Name = "InviteBoutique", Adornee = prompt.Parent, AlwaysOnTop = true,
		-- Le point d'interaction est à hauteur du torse : placer l'invite au-dessus
		-- de la tête en coordonnées du monde, quel que soit l'angle de la caméra.
		Size = UDim2.fromOffset(220, 56), StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0), LightInfluence = 0,
		-- Active : sans lui, les boutons d'une BillboardGui ne reçoivent ni clic ni toucher (téléphone : impossible
		-- d'ouvrir Gaspard, Liesel ou Brom, la touche E masquait le problème sur ordinateur).
		ResetOnSpawn = false, Active = true, Enabled = not gui.Enabled, Parent = joueur:WaitForChild("PlayerGui")})
	local carte = creer("TextButton", {Name = "Carte", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Bois, Parent = bb},
		{coin(0.22), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(150, 140, 130))})
	StyleGloire.cadreOr(carte, 3)
	local echelle = creer("UIScale", {Scale = 0.6, Parent = carte})
	local touche = creer("Frame", {Name = "Touche", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.04, 0.5),
		Size = UDim2.fromScale(0.68, 0.68), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = T.Or,
		Parent = carte}, {coin(0.25), trait(T.OrFonce, 2), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(200, 170, 120))})
	texte({Text = toucheAffichee(prompt, typeEntree), Font = Style.TITRE, TextColor3 = T.BoisSombre,
		Position = UDim2.fromScale(0.15, 0.15), Size = UDim2.fromScale(0.7, 0.7), Parent = touche}, 30)
	local action = texte({Text = prompt.ActionText, Font = Style.TITRE, TextColor3 = T.Parchemin, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.27, 0.14), Size = UDim2.fromScale(0.68, 0.42), Parent = carte}, 24)
	creer("UIStroke", {Thickness = 2, Color = Color3.fromRGB(24, 12, 6), Parent = action})
	texte({Text = prompt.ObjectText, Font = Style.CORPS, TextColor3 = T.Or, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.27, 0.58), Size = UDim2.fromScale(0.68, 0.28), Parent = carte}, 16)
	TweenService:Create(echelle, BOUNCY, {Scale = 1}):Play()
	carte.MouseEnter:Connect(function()
		TweenService:Create(echelle, FAST, {Scale = 1.06}):Play()
	end)
	carte.MouseLeave:Connect(function()
		TweenService:Create(echelle, FAST, {Scale = 1}):Play()
	end)
	carte.Activated:Connect(function()
		prompt:InputHoldBegin()
		prompt:InputHoldEnd()
	end)
	invites[prompt] = bb
end

local function cacherInvite(prompt: ProximityPrompt)
	local bb = invites[prompt]
	if not bb then
		return
	end
	invites[prompt] = nil
	local carte = bb:FindFirstChild("Carte")
	local echelle = carte and carte:FindFirstChildOfClass("UIScale")
	if echelle then
		TweenService:Create(echelle, FAST, {Scale = 0.5}):Play()
	end
	task.delay(0.15, function()
		bb:Destroy()
	end)
end

-- L'invite arrive du serveur en style Default (visible même si ce script plante) : on la passe en
-- Custom chez ce joueur seulement, maintenant que le dessin ci-dessus est prêt.
local function adopter(d: Instance)
	if d:IsA("ProximityPrompt") and d:GetAttribute("Theme") == "Boutique" then
		d.Style = Enum.ProximityPromptStyle.Custom
	end
end
for _, d in workspace:GetDescendants() do
	adopter(d)
end
workspace.DescendantAdded:Connect(adopter)

ProximityPromptService.PromptShown:Connect(montrerInvite)
ProximityPromptService.PromptHidden:Connect(cacherInvite)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local bb = invites[prompt]
	local carte = bb and bb:FindFirstChild("Carte")
	if carte and carte:IsA("GuiObject") then
		pop(carte)
	end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	for _, bb in invites do
		bb.Enabled = not gui.Enabled
	end
end)
