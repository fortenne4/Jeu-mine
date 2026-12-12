-- Renaissance · SCRIPT CLIENT (refonte de l'économie, phase 3c ; écran redessiné le 12/12)
-- Serveur : Renaissance.server.lua (« RenaissanceOuvrir », « RenaissanceAction »). Règles et textes : Partage › Renaissance.
-- Fenêtre ouverte à la statue du roi des mineurs. Au centre, l'autel : pioche de Légende en 3D dans ses rayons, titre à
-- gagner, bonus avant > après, dix losanges (un par renaissance). À gauche ce qui est perdu, à droite ce qui est gardé
-- (une icône 3D par ligne). Bouton « RENAÎTRE » à confirmer par un second clic (4 s, jauge) pour éviter toute erreur.
-- Les rayons, les braises et l'arrivée des lignes s'arrêtent si le joueur a coupé les effets ou réduit les mouvements.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Reglages = require(script.Parent:WaitForChild("Reglages"))
local Renaissance = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Renaissance"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Renaissance"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 21
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local VIOLET = Color3.fromRGB(196, 120, 255)
local VIOLET_BOUTON = Color3.fromRGB(150, 70, 225)
local VIOLET_PALE = Color3.fromRGB(232, 206, 255)
local ENCRE = Color3.fromRGB(18, 10, 22)
local BLANC = Color3.new(1, 1, 1)
local CENTRE = Vector2.new(0.5, 0.5)
local DUREE_CONFIRMATION = 4 -- secondes pour le second clic

local creer, coin, trait, texte = UI.creer, UI.coin, UI.trait, UI.texte
local boucles: {Tween} = {} -- animations sans fin, jouées seulement quand la fenêtre est ouverte

-- Effets coupés ou mouvements réduits dans les réglages : écran fixe
local function anime(): boolean
	return Reglages.vfx() and Reglages.facteurSecousse() > 0
end

local function fondu(...: number): NumberSequence -- transparences réparties régulièrement
	local v = {...}
	local cles = {}
	for i, t in v do
		table.insert(cles, NumberSequenceKeypoint.new((i - 1) / (#v - 1), t))
	end
	return NumberSequence.new(cles)
end

-- Petite barre arrondie (dessins : croix, coche, chevron, cadenas)
local function barre(parent: Instance, x: number, y: number, l: number, h: number, rotation: number, couleur: Color3, z: number?): Frame
	return creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(l, h), Rotation = rotation,
		BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = z or 2, Parent = parent}, {coin(0.5)})
end

local F = StyleNain.fenetre(gui, {nom = "Renaissance", titre = "Renaissance", couleur = VIOLET, taille = Vector2.new(0.82, 0.78), max = Vector2.new(1100, 640)})
local fenetre = F.contenu
fenetre.BackgroundColor3 = Color3.fromRGB(40, 24, 58)

-- ================= Fond : lueur violette qui monte du sol, braises =================
creer("Frame", {Name = "Lueur", Size = UDim2.fromScale(1, 1), BackgroundColor3 = VIOLET_BOUTON, BorderSizePixel = 0, Parent = fenetre},
	{coin(0.02), creer("UIGradient", {Rotation = 90, Transparency = fondu(1, 0.94, 0.62)})})
local braises = creer("Frame", {Name = "Braises", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, Parent = fenetre})

-- ================= Rayons de lumière derrière l'autel =================
local rayons = creer("Frame", {Name = "Rayons", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromScale(0.82, 0.82),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Parent = fenetre})
for i = 0, 6 do
	creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, if i % 2 == 0 then 0.075 else 0.035),
		Rotation = i * 180 / 7, BackgroundColor3 = if i % 2 == 0 then VIOLET else T.Or, BorderSizePixel = 0, Parent = rayons},
		{creer("UIGradient", {Transparency = fondu(1, 0.8, 0.35, 0.8, 1)})})
end
UI.boucle(rayons, TweenInfo.new(40, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation = 360}, boucles)

local sousTitre = texte({Text = "", TextColor3 = VIOLET_PALE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.035),
	Size = UDim2.fromScale(0.94, 0.06), ZIndex = 3, Parent = fenetre}, 20)

-- ================= Autel central : ce qu'on gagne =================
local autel = creer("Frame", {Name = "Autel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.11), Size = UDim2.fromScale(0.36, 0.64),
	BackgroundTransparency = 1, ZIndex = 3, Parent = fenetre})
local medaillon = creer("Frame", {Name = "Medaillon", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.33), Size = UDim2.fromScale(0.47, 0.47),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(58, 26, 92), Parent = autel},
	{coin(0.5), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(120, 100, 150), BLANC)})})
UI.rarete(medaillon, VIOLET, 6, boucles).Thickness = 5
for k = 1, 2 do -- halos autour du médaillon
	creer("Frame", {Name = "Halo", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1 + k * 0.13, 1 + k * 0.13),
		BackgroundTransparency = 1, ZIndex = 0, Parent = medaillon}, {coin(0.5), trait(if k == 1 then T.Or else VIOLET, 3 - k, 0.25 + k * 0.2)})
end
for i = 0, 3 do -- quatre clous d'or sur l'anneau
	local a = math.rad(45 + i * 90)
	creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5 + math.cos(a) * 0.5, 0.5 + math.sin(a) * 0.5), Size = UDim2.fromScale(0.09, 0.09),
		Rotation = 45, BackgroundColor3 = T.Or, BorderSizePixel = 0, ZIndex = 3, Parent = medaillon},
		{coin(0.2), trait(ENCRE, 1.5), UI.degrade(BLANC, Color3.fromRGB(170, 130, 90))})
end
local scenePioche = creer("Frame", {Name = "Pioche", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.12, 1.12),
	BackgroundTransparency = 1, ZIndex = 4, Parent = medaillon})

texte({Name = "TitreGain", Text = "TU GAGNES", Font = Enum.Font.Fantasy, TextColor3 = VIOLET, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.015),
	Size = UDim2.fromScale(0.8, 0.07), ZIndex = 5, Parent = autel}, 24)

-- Ruban du titre à gagner, à cheval sur le bas du médaillon
local ruban = creer("Frame", {Name = "Ruban", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.595), Size = UDim2.fromScale(0.8, 0.115),
	BackgroundColor3 = Color3.fromRGB(104, 44, 160), ZIndex = 6, Parent = autel},
	{coin(0.18), trait(T.Or, 2), UI.degrade(BLANC, Color3.fromRGB(150, 130, 170))})
for _, x in {0, 1} do
	creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(x, 0.5), Size = UDim2.fromScale(0.42, 0.42), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Rotation = 45, BackgroundColor3 = T.Or, BorderSizePixel = 0, ZIndex = 7, Parent = ruban}, {coin(0.15), trait(ENCRE, 2)})
end
local rubanTexte = texte({Text = "", Font = Enum.Font.Fantasy, AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.8),
	ZIndex = 8, Parent = ruban}, 30)
UI.dore(rubanTexte, 2)

-- Bonus de vente : avant > après
local bonus = creer("Frame", {Name = "Bonus", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.665), Size = UDim2.fromScale(1, 0.18),
	BackgroundTransparency = 1, ZIndex = 5, Parent = autel}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0.02, 0)})})
local bonusAvant = texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = T.Gris, Size = UDim2.fromScale(0.28, 0.62), LayoutOrder = 1,
	TextXAlignment = Enum.TextXAlignment.Right, Parent = bonus}, 30)
local fleche = creer("Frame", {Name = "Fleche", Size = UDim2.fromScale(0.6, 0.6), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1,
	LayoutOrder = 2, Parent = bonus})
for k = 0, 1 do
	barre(fleche, 0.36 + k * 0.32, 0.36, 0.48, 0.15, 45, if k == 0 then VIOLET else T.Or)
	barre(fleche, 0.36 + k * 0.32, 0.64, 0.48, 0.15, -45, if k == 0 then VIOLET else T.Or)
end
local bonusApres = texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = BLANC, Size = UDim2.fromScale(0.48, 1), LayoutOrder = 3,
	TextXAlignment = Enum.TextXAlignment.Left, Parent = bonus}, 56)
UI.dore(bonusApres, 2.5)
local compterBonus = UI.compteur(bonusApres, function(v)
	return string.format("+%d %%", math.floor(v + 0.5))
end)

local gainVentes = texte({Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.85), Size = UDim2.fromScale(1, 0.065), ZIndex = 5,
	Parent = autel}, 16)
local gainTitre = texte({Text = "", TextColor3 = VIOLET_PALE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.92), Size = UDim2.fromScale(1, 0.06),
	ZIndex = 5, Parent = autel}, 14)

-- Frise : un losange par renaissance, reliés par une chaîne
local frise = creer("Frame", {Name = "Frise", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.785), Size = UDim2.fromScale(0.32, 0.034),
	BackgroundTransparency = 1, ZIndex = 4, Parent = fenetre})
barre(frise, 0.5, 0.5, 0.94, 0.16, 0, Color3.fromRGB(94, 70, 120), 1)
local losanges: {Frame} = {}
for i = 1, Renaissance.MAX do
	table.insert(losanges, creer("Frame", {Name = "Rang" .. i, AnchorPoint = CENTRE, Position = UDim2.fromScale((i - 0.5) / Renaissance.MAX, 0.5),
		Size = UDim2.fromScale(0.7, 0.7), SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = 45, BackgroundColor3 = ENCRE, BorderSizePixel = 0, ZIndex = 2,
		Parent = frise}, {coin(0.15), trait(VIOLET, 1.5)}))
end

-- ================= Panneaux : ce qu'on perd (gauche), ce qu'on garde (droite) =================
local tuiles: {{cadre: Frame, remplir: (Frame) -> ()}} = {} -- icônes 3D construites à la première ouverture
local aFaireApparaitre: {GuiObject} = {}

local function vue(genre: string, id: string): (Frame) -> ()
	return function(p: Frame)
		local vp = Icones.creer(p)
		Icones.definir(vp, genre, id, {vitesse = 0, angle = if genre == "pioche" or genre == "epee" then 0.25 else math.pi + 0.45, hauteur = 0.25, marge = 0.8})
	end
end
local function poisson(p: Frame)
	local bleu = Color3.fromRGB(92, 190, 235)
	creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(0.78, 0.5), Size = UDim2.fromScale(0.3, 0.3), Rotation = 45, BackgroundColor3 = bleu:Lerp(ENCRE, 0.3),
		BorderSizePixel = 0, Parent = p}, {coin(0.15), trait(ENCRE, 1.5)})
	creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(0.43, 0.5), Size = UDim2.fromScale(0.62, 0.42), BackgroundColor3 = bleu, BorderSizePixel = 0,
		ZIndex = 2, Parent = p}, {coin(0.5), trait(ENCRE, 1.5), UI.degrade(BLANC, Color3.fromRGB(120, 150, 190))})
	barre(p, 0.27, 0.45, 0.09, 0.09, 0, ENCRE, 3)
end

local function panneau(x: number, titre: string, couleur: Color3, fond: Color3, perdu: boolean, lignes: {string}, icones: {(Frame) -> ()})
	local c = StyleNain.carte({Name = titre, AnchorPoint = CENTRE, Position = UDim2.fromScale(x, 0.545), Size = UDim2.fromScale(0.295, 0.85), BackgroundColor3 = fond,
		BackgroundTransparency = 0.12, ZIndex = 3, Parent = fenetre})
	local bord = c:FindFirstChildOfClass("UIStroke") :: UIStroke
	bord.Color, bord.Thickness = couleur, 2.5
	table.insert(aFaireApparaitre, c)
	-- bandeau de titre avec sa pastille (croix ou coche)
	local bandeau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.03), Size = UDim2.fromScale(0.8, 0.115), BackgroundColor3 = couleur,
		BorderSizePixel = 0, Parent = c}, {creer("UIGradient", {Transparency = fondu(1, 0.6, 0.45, 0.6, 1)})})
	local pastille = creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(0.1, 0.5), Size = UDim2.fromScale(0.74, 0.74), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = couleur, Parent = bandeau}, {coin(0.5), trait(ENCRE, 2)})
	if perdu then
		barre(pastille, 0.5, 0.5, 0.62, 0.17, 45, BLANC)
		barre(pastille, 0.5, 0.5, 0.62, 0.17, -45, BLANC)
	else
		barre(pastille, 0.33, 0.58, 0.32, 0.16, 45, BLANC)
		barre(pastille, 0.6, 0.48, 0.58, 0.16, -48, BLANC)
	end
	local t = texte({Text = titre, Font = Enum.Font.Fantasy, TextColor3 = couleur:Lerp(BLANC, 0.35), AnchorPoint = CENTRE, Position = UDim2.fromScale(0.56, 0.5),
		Size = UDim2.fromScale(0.78, 0.8), Parent = bandeau}, 28)
	creer("UIStroke", {Thickness = 2, Color = ENCRE, Parent = t})
	for i, l in lignes do
		local r = creer("Frame", {Name = "Ligne" .. i, AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.245 + (i - 1) * 0.161), Size = UDim2.fromScale(0.92, 0.146),
			BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.68, BorderSizePixel = 0, Parent = c}, {coin(0.16), trait(couleur, 1, 0.65)})
		table.insert(aFaireApparaitre, r)
		local tuile = creer("Frame", {Name = "Tuile", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.5), Size = UDim2.fromScale(0.86, 0.86),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = fond:Lerp(couleur, 0.28), Parent = r},
			{coin(0.2), trait(couleur, 1.5, 0.25), UI.degrade(BLANC, Color3.fromRGB(110, 110, 110))})
		if icones[i] then
			table.insert(tuiles, {cadre = tuile, remplir = icones[i]})
		end
		texte({Text = l, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if perdu then T.Parchemin:Lerp(couleur, 0.15) else T.Parchemin,
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.29, 0.5), Size = UDim2.fromScale(0.68, 0.76), TextWrapped = true, Parent = r}, 16)
	end
end
panneau(0.165, "TU PERDS", T.Rouge, Color3.fromRGB(66, 24, 24), true, Renaissance.PERDU,
	{vue("offre", "PiecesS"), vue("pioche", "Demon"), vue("minerai", "Gold"), vue("offre", "GrandSac"), vue("offre", "OutilsRenforces")})
panneau(0.835, "TU GARDES", T.Vert, Color3.fromRGB(22, 54, 34), false, Renaissance.GARDE,
	{vue("epee", "EpeeRubis"), vue("offre", "VIP"), vue("offre", "CarnetDore"), poisson, vue("epee", "EpeeSaphir")})

local function remplirIcones()
	if scenePioche:FindFirstChild("Icone3D") then return end
	local vp = Icones.pioche("Legende", scenePioche, {vitesse = if anime() then 0.7 else 0, angle = 0.3, hauteur = 0.12, marge = 0.82})
	vp.Ambient = Color3.fromRGB(165, 150, 185)
	for _, t in tuiles do
		t.remplir(t.cadre)
	end
end

-- ================= Bas : raison (cadenas) et bouton =================
local raison = creer("Frame", {Name = "Raison", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.838), Size = UDim2.fromScale(0.36, 0.05), BackgroundTransparency = 1,
	ZIndex = 4, Parent = fenetre})
local cadenas = creer("Frame", {Name = "Cadenas", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(0.95, 0.95),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Parent = raison})
creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromScale(0.4, 0.5), BackgroundTransparency = 1, Parent = cadenas},
	{coin(0.5), trait(T.Rivet, 2.5)})
creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromScale(0.7, 0.54), BackgroundColor3 = T.Or, BorderSizePixel = 0, ZIndex = 2,
	Parent = cadenas}, {coin(0.2), trait(ENCRE, 1.5), UI.degrade(BLANC, Color3.fromRGB(170, 120, 80))})
barre(cadenas, 0.5, 0.68, 0.14, 0.26, 0, ENCRE, 3)
local raisonTexte = texte({Text = "", TextColor3 = T.Or, AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 1), Parent = raison}, 17)

local bouton = UI.boutonPrincipal({Name = "Renaitre", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.922), Size = UDim2.fromScale(0.34, 0.1), ZIndex = 5,
	BackgroundColor3 = VIOLET_BOUTON, Parent = fenetre}, boucles)
-- jauge du second clic, sous le bouton
local jauge = creer("Frame", {Name = "Jauge", AnchorPoint = CENTRE, Position = UDim2.fromScale(0.5, 0.985), Size = UDim2.fromScale(0.3, 0.012), BackgroundColor3 = T.Rouge,
	BorderSizePixel = 0, Visible = false, ZIndex = 5, Parent = fenetre}, {coin(0.5)})

-- ================= Vie de l'écran =================
local session = 0 -- change à chaque ouverture / fermeture : les anciennes boucles s'arrêtent
local function braise()
	local t = 0.008 + math.random() * 0.012
	local x = math.random()
	local e = creer("Frame", {AnchorPoint = CENTRE, Position = UDim2.fromScale(x, 1.03), Size = UDim2.fromScale(t, t), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		Rotation = 45, BackgroundColor3 = if math.random() < 0.3 then T.Or else VIOLET, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = braises}, {coin(0.2)})
	local duree = 3 + math.random() * 3
	TweenService:Create(e, TweenInfo.new(duree, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.12,
		0.1 + math.random() * 0.5), Rotation = 225, BackgroundTransparency = 1}):Play()
	Debris:AddItem(e, duree)
end

local function animer()
	session += 1
	local moi = session
	if not anime() then
		for _, t in boucles do
			t:Pause()
		end
		return
	end
	for _, t in boucles do
		t:Play()
	end
	UI.pop(medaillon, 0.4)
	for i, o in aFaireApparaitre do
		local e = UI.echelle(o)
		e.Scale = 0.7
		TweenService:Create(e, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (i % 6) * 0.05), {Scale = 1}):Play()
	end
	task.spawn(function()
		while session == moi do
			braise()
			task.wait(0.16)
		end
	end)
end
local function figer()
	session += 1
	for _, t in boucles do
		t:Pause()
	end
end
figer() -- le reflet du médaillon se lance dès sa création

local etat: any = nil
local ouvert = false
local confirmation = 0 -- os.clock() du premier clic (0 = pas de confirmation en attente)

local function maj()
	if not etat then return end
	local reste = etat.n < etat.max
	sousTitre.Text = if etat.n > 0 then string.format("%s · ventes +%d %% · prochaine : %s", etat.titre, etat.bonus, etat.titreApres)
		else "Repars de zéro pour devenir un mineur légendaire, encore plus riche."
	sousTitre.Visible = reste or etat.n == 0
	rubanTexte.Text = if reste then etat.titreApres else etat.titre
	bonusAvant.Visible, fleche.Visible = reste, reste
	bonusAvant.Text = string.format("+%d %%", etat.bonus)
	bonusApres.TextXAlignment = if reste then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	compterBonus(if reste then etat.bonusApres else etat.bonus, not anime())
	gainVentes.Text = if reste then "Ventes chez Gaspard, pour toujours" else "Bonus maximum atteint"
	gainTitre.Text = if reste then "Une nouvelle course vers la Légende, plus rentable" else ""
	for i, l in losanges do
		local obtenu, prochain = i <= etat.n, i == etat.n + 1
		l.BackgroundColor3 = if obtenu then VIOLET elseif prochain then T.Or else ENCRE
		l.Size = if prochain then UDim2.fromScale(1, 1) else UDim2.fromScale(0.7, 0.7)
		local s = l:FindFirstChildOfClass("UIStroke") :: UIStroke
		s.Color = if prochain then BLANC else VIOLET
		s.Transparency = if obtenu or prochain then 0 else 0.5
	end
	cadenas.Visible = not etat.possible
	raisonTexte.Text = if etat.possible then "Ta progression repartira de la pioche en bois." else etat.raison
	confirmation = 0
	jauge.Visible = false
	bouton.definir("RENAÎTRE", VIOLET_BOUTON, etat.possible)
end

local function fermerFenetre()
	ouvert = false
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(function()
	ouvert = false
	figer()
end)

local enCours = false
bouton.bouton.Activated:Connect(function()
	if not (etat and etat.possible) or enCours then return end
	if confirmation == 0 or os.clock() - confirmation > DUREE_CONFIRMATION then
		confirmation = os.clock()
		bouton.definir("SÛR ? CLIQUE ENCORE", T.Rouge, true)
		UI.secouer(bouton.bouton, 4)
		jauge.Size = UDim2.fromScale(0.3, 0.012)
		jauge.Visible = true
		TweenService:Create(jauge, TweenInfo.new(DUREE_CONFIRMATION, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(0, 0.012)}):Play()
		task.delay(DUREE_CONFIRMATION + 0.1, function()
			if confirmation ~= 0 and os.clock() - confirmation > DUREE_CONFIRMATION then maj() end
		end)
		return
	end
	enCours = true
	local rf = ReplicatedStorage:FindFirstChild("RenaissanceAction")
	local ok, r = pcall(function()
		return (rf :: RemoteFunction):InvokeServer({action = "renaitre"})
	end)
	enCours = false
	if not (ok and type(r) == "table") then return end
	toast(tostring(r.message or ""), r.ok == true)
	if type(r.etat) == "table" then etat = r.etat end
	maj()
	if r.ok then
		UI.jouer("succes")
		UI.celebrer(fenetre, VIOLET, string.upper(Renaissance.titre(etat.n)))
		task.delay(2.2, fermerFenetre)
	end
end)

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("RenaissanceOuvrir", 60)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then return end
		etat = e
		maj()
		if not ouvert then
			ouvert = true
			remplirIcones()
			F.ouvrir()
			animer()
		end
	end)
end)
