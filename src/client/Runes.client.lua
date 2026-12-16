-- Runes de Balthazar · SCRIPT CLIENT (14/12/2026 ; serveur : Runes.server.lua ; règles : Partage › Runes)
-- Au stand du maître des runes (E) : petit dialogue (DialoguePNJ), puis fondu vers son cabinet (CinematiqueRunes).
-- Écran du cabinet : un grand bouton « Tirer une rune » qui ouvre « Choisis ton tirage » (quatre prix, chances affichées) ;
-- en bas à gauche, le trèfle (mes chances) et la rune (mes runes) ; en haut à droite, les pièces et la rune équipée ; en
-- haut à gauche, la croix.
-- Tirage : trois runes montrées → « Mélange ! » → gobelets → le joueur en choisit un (clic, 1 à 3, manette, toucher).
-- Le serveur a déjà tout décidé et encaissé : cet écran ne fait que montrer. Joueur qui n'a pas le droit aux tirages payants
-- (etat.restreint) : le grand bouton ouvre « Choisir une rune », à prix fixe et sans hasard.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Runes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Runes"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local DialoguePNJ = require(script.Parent:WaitForChild("DialoguePNJ"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Manette = require(script.Parent:WaitForChild("Manette"))
local RunesModeles = require(script.Parent:WaitForChild("RunesModeles"))
local CinematiqueRunes = require(script.Parent:WaitForChild("CinematiqueRunes"))

local evOuvrir = ReplicatedStorage:WaitForChild("RunesOuvrir") :: RemoteEvent
local evAnnonce = ReplicatedStorage:WaitForChild("RuneAnnonce") :: RemoteEvent
local fnAction = ReplicatedStorage:WaitForChild("RunesAction") :: RemoteFunction

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")
local T, creer, texte, coin, trait = UI.T, UI.creer, UI.texte, UI.coin, UI.trait
local VIOLET = Color3.fromRGB(190, 140, 255)
local NUIT = Color3.fromRGB(24, 15, 32) -- fond des boutons et des bulles posés sur la scène
local FONDU = 0.35
local CLE = "Runes"
local INTERFACES = {Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Chat, Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.Health}
local EFFETS, NOMS = Runes.EFFETS, Runes.NOMS

type Etat = {offerte: boolean, restreint: boolean, portees: {[string]: number}, reserve: {[string]: number}, tirages: number, tours: {number}?}
local etat: Etat? = nil
local scene: any = nil
local occupe = false -- tirage en cours : on ne quitte pas, les boutons de coin sont cachés
local pieces = 0

local function infos(cle: string): (string, number, Color3, string)
	local pouvoir, rarete, niveau = Runes.lire(cle)
	local p, r = pouvoir or "Force", rarete or 1
	return p, r, Runes.RARETES[r].couleur, string.format(EFFETS[p], Runes.valeur(p, r, niveau))
end

local function appel(nom: string, valeur: any?): any
	local ok, r = pcall(fnAction.InvokeServer, fnAction, nom, valeur)
	if not ok or type(r) ~= "table" then
		return {ok = false, message = "Le serveur ne répond pas. Réessaie."}
	end
	if type(r.etat) == "table" then etat = r.etat end
	return r
end

-- ================= Écran =================
local gui = creer("ScreenGui", {Name = "CinematiqueRunesEcran", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 62, Enabled = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui})
gui:SetAttribute("TailleLibre", true) -- tailles gérées ici (AdaptationTelephone)
local guiVoile = creer("ScreenGui", {Name = "CinematiqueRunesVoile", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 110, Parent = playerGui})
guiVoile:SetAttribute("TailleLibre", true)
local voile = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 4, 14), BackgroundTransparency = 1, BorderSizePixel = 0,
	Visible = false, Active = true, Parent = guiVoile})

local function fondu(noir: boolean)
	voile.Visible = true
	local t = TweenService:Create(voile, TweenInfo.new(FONDU), {BackgroundTransparency = if noir then 0 else 1})
	t:Play()
	t.Completed:Wait()
	if not noir then voile.Visible = false end
end

-- Chaque bloc de l'écran est posé dans un support mis à l'échelle de l'écran (téléphone, grand moniteur)
local hud = creer("Frame", {Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui})
local echelles: {UIScale} = {}
local function support(nom: string, ancre: Vector2, position: UDim2, taille: UDim2): Frame
	local f = creer("Frame", {Name = nom, AnchorPoint = ancre, Position = position, Size = taille, BackgroundTransparency = 1, Parent = hud})
	table.insert(echelles, creer("UIScale", {Parent = f}))
	return f
end
local function mettreEchelle()
	local cam = workspace.CurrentCamera
	local v = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local e = math.clamp(math.min(v.Y / 760, v.X / 1000), 0.58, 1.25)
	for _, u in echelles do
		u.Scale = e
	end
end

-- haut gauche : quitter (sous le bouton de menu de Roblox)
local sQuitter = support("Quitter", Vector2.new(0, 0), UDim2.new(0, 18, 0, 64), UDim2.fromOffset(54, 54))
local bQuitter = UI.boutonFermer({Name = "BoutonQuitter", Size = UDim2.fromScale(1, 1), Parent = sQuitter})
bQuitter.BackgroundColor3 = NUIT
do
	local t = bQuitter:FindFirstChildOfClass("UIStroke")
	if t then t.Color = T.Or end
end

-- haut droite : pièces et rune équipée
local sBourse = support("Pieces", Vector2.new(1, 0), UDim2.new(1, -18, 0, 16), UDim2.fromOffset(260, 68))
local majBourse = UI.bourse(sBourse)
local sPlaces = support("Places", Vector2.new(1, 0), UDim2.new(1, -18, 0, 94), UDim2.fromOffset(100, 100))
local places: {{bouton: TextButton, contour: UIStroke, signature: string}} = {}
for i = 1, Runes.PLACES do
	local b = creer("TextButton", {Name = "Place" .. i, Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = NUIT, BackgroundTransparency = 0.25, Parent = sPlaces}, {coin(0.22)})
	local contour = trait(T.Or, 2.5)
	contour.Enabled, contour.Parent = false, b
	UI.reactif(b, 1.06)
	places[i] = {bouton = b, contour = contour, signature = ""}
end
-- place vide : contour en pointillés et « + »
local function pointilles(parent: Instance)
	for cote = 0, 3 do
		for k = 0, 2 do
			local u = 0.27 + k * 0.23
			local debout = cote % 2 == 1
			local bord = if cote < 2 then 0.03 else 0.97
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = if debout then UDim2.fromScale(bord, u) else UDim2.fromScale(u, bord),
				Size = if debout then UDim2.new(0, 3, 0.13, 0) else UDim2.new(0.13, 0, 0, 3), BackgroundColor3 = T.Or, BackgroundTransparency = 0.25,
				BorderSizePixel = 0, Parent = parent}, {coin(0.5)})
		end
	end
	for k = 0, 1 do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.28, 0, 0, 4), Rotation = k * 90,
			BackgroundColor3 = T.Parchemin, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = parent}, {coin(0.5)})
	end
end

-- bas gauche : mes chances (trèfle) et mes runes
local sCoin = support("Coin", Vector2.new(0, 1), UDim2.new(0, 18, 1, -18), UDim2.fromOffset(152, 70))
local function boutonCoin(nom: string, x: number): TextButton
	local b = creer("TextButton", {Name = nom, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(70, 70),
		BackgroundColor3 = NUIT, Parent = sCoin}, {coin(0.5), trait(T.Or, 3)})
	UI.reactif(b, 1.07)
	return b
end
local bChances = boutonCoin("MesChances", 0)
local bRunes = boutonCoin("MesRunes", 82)
if Runes.IMAGE_BOUTONS ~= "" then -- icônes dessinées (assets/runes/boutons_runes.png) : elles débordent un peu du rond
	for k, b in {bChances, bRunes} do
		creer("ImageLabel", {Name = "Icone", Image = Runes.IMAGE_BOUTONS, ImageRectOffset = Vector2.new((k - 1) * 512, 0), ImageRectSize = Vector2.new(512, 512),
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.08, 1.08), ZIndex = 2, Parent = b})
	end
else
	creer("TextLabel", {Text = "🍀", TextScaled = true, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62), Parent = bChances})
	RunesModeles.symbole(bRunes, VIOLET, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.76, 0.76)})
end
local badge = texte({Name = "Nombre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.95, 0.06), Size = UDim2.fromOffset(36, 36), Font = Enum.Font.GothamBlack,
	TextColor3 = Color3.new(1, 1, 1), ZIndex = 5, Parent = bRunes}, 24)
badge.BackgroundTransparency, badge.BackgroundColor3 = 0, T.Rouge
coin(0.5).Parent = badge
trait(T.BoisSombre, 2).Parent = badge

-- bas : parole de Balthazar et grand bouton
local sPrincipal = support("Principal", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(540, 92))
local boucles: {Tween} = {}
local principal = UI.boutonPrincipal({Name = "Tirer", Size = UDim2.fromScale(1, 1), Parent = sPrincipal}, boucles)
;(principal.texte:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = 46
for _, b in boucles do
	b:Play()
end
local sParole = support("Parole", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 20), UDim2.fromOffset(900, 60))
local parole = creer("TextLabel", {Name = "Texte", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1),
	AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = NUIT, BackgroundTransparency = 0.2, Font = Enum.Font.GothamBlack, TextSize = 29,
	TextColor3 = T.Parchemin, Text = "", Visible = false, Parent = sParole}, {coin(0.5), creer("UIStroke", {Color = T.OrFonce, Thickness = 2,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border}), creer("UIPadding", {PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 26)})})

local sPasser = support("Passer", Vector2.new(1, 1), UDim2.new(1, -18, 1, -22), UDim2.fromOffset(290, 62))
local bPasser = StyleNain.bouton({Name = "BoutonPasser", Text = "Passer l'animation", Size = UDim2.fromScale(1, 1), Visible = false, Parent = sPasser}, T.Bois, 27)

-- fiche de la rune gagnée
local sFiche = support("Fiche", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(640, 130))
local fiche = creer("Frame", {Name = "Carte", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NUIT, BackgroundTransparency = 0.06, Visible = false, Parent = sFiche},
	{coin(0.16)})
local ficheTrait = trait(T.Or, 3)
ficheTrait.Parent = fiche
local function ligneFiche(y: number, h: number, police: Enum.Font, couleur: Color3, taille: number): TextLabel
	return texte({Position = UDim2.fromScale(0.04, y), Size = UDim2.fromScale(0.92, h), Font = police, TextColor3 = couleur, Parent = fiche}, taille)
end
local ficheNom = ligneFiche(0.06, 0.38, Enum.Font.LuckiestGuy, Color3.new(1, 1, 1), 50)
creer("UIStroke", {Color = Color3.fromRGB(24, 12, 30), Thickness = 2.5, Parent = ficheNom})
local ficheRarete = ligneFiche(0.45, 0.23, Enum.Font.GothamBlack, T.Or, 32)
local ficheEffet = ligneFiche(0.7, 0.23, Enum.Font.GothamBlack, Color3.new(1, 1, 1), 29)

-- la fiche reste juste au-dessus du grand bouton et les places sous les pièces, quelle que soit l'échelle
local function placerBas()
	mettreEchelle()
	local e = echelles[1].Scale
	sFiche.Position = UDim2.new(0.5, 0, 1, -20 - 98 * e)
	sPlaces.Position = UDim2.new(1, -18, 0, 16 + 78 * e)
end

-- étiquettes sous les trois runes, et zones à toucher sur les trois gobelets
local etiquettes: {{cadre: Frame, contour: UIStroke, nom: TextLabel, rarete: TextLabel}} = {}
local zones: {TextButton} = {}
for i = 1, 3 do
	local c = creer("Frame", {Name = "Etiquette" .. i, AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = NUIT, BackgroundTransparency = 0.15,
		Visible = false, Parent = hud}, {coin(0.25)})
	local contour = trait(T.Or, 2)
	contour.Parent = c
	etiquettes[i] = {cadre = c, contour = contour, nom = texte({Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.42), Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), Parent = c}, 36),
		rarete = texte({Position = UDim2.fromScale(0.05, 0.5), Size = UDim2.fromScale(0.9, 0.42), Font = Enum.Font.GothamBlack, Parent = c}, 36)}
	local z = creer("TextButton", {Name = "Gobelet" .. i, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Parent = hud})
	local n = texte({Name = "Numero", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.3, 0.2), Text = tostring(i),
		Font = Enum.Font.LuckiestGuy, TextColor3 = T.Or, Parent = z}, 44)
	creer("UIStroke", {Color = Color3.fromRGB(12, 6, 18), Thickness = 3, Parent = n})
	zones[i] = z
	local function survoler(actif: boolean)
		if not scene then return end
		if actif then
			if scene.survol ~= i then UI.jouer("survol", 1.4) end
			scene.survol = i
		elseif scene.survol == i then
			scene.survol = nil
		end
	end
	z.MouseEnter:Connect(function() survoler(true) end)
	z.MouseLeave:Connect(function() survoler(false) end)
	z.SelectionGained:Connect(function() survoler(true) end)
	z.SelectionLost:Connect(function() survoler(false) end)
end

local function suivreTable()
	if not scene then return end
	local largeur = math.abs(scene.ecran(2, 0).X - scene.ecran(1, 0).X)
	for i = 1, 3 do
		if etiquettes[i].cadre.Visible then
			local p = scene.ecran(i, -0.2)
			local y, haut = p.Y, etiquettes[i].cadre.Size.Y.Offset
			-- petit écran : l'étiquette passe au-dessus de la rune pour ne pas cacher le grand bouton
			if y + haut > hud.AbsoluteSize.Y - 20 - 92 * echelles[1].Scale + 4 then y = scene.ecran(i, 3.2).Y - haut end
			etiquettes[i].cadre.Position = UDim2.fromOffset(p.X, y)
			etiquettes[i].cadre.Size = UDim2.fromOffset(largeur * 0.95, largeur * 0.3)
		end
		if zones[i].Visible then
			local p = scene.ecran(i, 1.5)
			zones[i].Position = UDim2.fromOffset(p.X, p.Y)
			zones[i].Size = UDim2.fromOffset(largeur * 0.9, largeur * 0.95)
		end
	end
end

local function dire(phrase: string)
	parole.Text = phrase
	parole.Visible = phrase ~= ""
end

local function cacherTable()
	for i = 1, 3 do
		etiquettes[i].cadre.Visible = false
		zones[i].Visible = false
	end
end

-- Carte des fenêtres sans ses rivets : ils devenaient énormes sur une carte haute
local function carteLisse(props: {[string]: any}): Frame
	local c = StyleNain.carte(props)
	for _, o in c:GetChildren() do
		if o:IsA("Frame") then o:Destroy() end
	end
	return c
end

-- ================= Fenêtre « Mes runes » : grimoire bleu nuit (maquette du 16/12, retouchée le 16/12 au soir) =================
-- Page de gauche : les 20 runes (4 pouvoirs × 5 raretés), grisées avec un cadenas tant qu'on ne les a pas.
-- Page de droite : la rune choisie, son niveau, son bonus, Équiper / Retirer. « Tout fusionner » pend sous le livre, en bas à gauche.
-- Les deux pages font la même largeur ; sous elles, l'épaisseur des feuilles (livre plein).
local F = StyleNain.fenetre(gui, {nom = "MesRunes", titre = "Mes runes", couleur = VIOLET, taille = Vector2.new(0.9, 0.86), max = Vector2.new(1240, 720)})
local ENCRE_NUIT = Color3.fromRGB(26, 36, 92)

-- même croix que le bouton pour sortir du cabinet (rond nuit cerclé d'or)
local function croixSortie(W: any)
	W.fermer.Visible = false
	local b = UI.boutonFermer({Name = "FermerRond", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 10), Size = UDim2.fromScale(0.085, 0.085),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 20, Parent = W.cadre})
	b.BackgroundColor3 = NUIT
	local t = b:FindFirstChildOfClass("UIStroke")
	if t then t.Color = T.Or end
	creer("UISizeConstraint", {MinSize = Vector2.new(36, 36), MaxSize = Vector2.new(64, 64), Parent = b})
	b.Activated:Connect(W.fermerFenetre)
end

-- petite étoile à quatre branches
local function etoileDessin(parent: Instance, position: UDim2, taille: number, couleur: Color3, transparence: number, z: number)
	local e = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromScale(taille, taille), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1, ZIndex = z, Parent = parent})
	for _, l in {Vector2.new(0.22, 1), Vector2.new(1, 0.22)} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(l.X, l.Y), BackgroundColor3 = couleur,
			BackgroundTransparency = transparence, BorderSizePixel = 0, ZIndex = z, Parent = e}, {coin(0.5)})
	end
	return e
end

-- bouton brillant de la maquette (vert Équiper, violet Tout fusionner) ; le texte reste dans le bouton, accents compris
local function boutonBrillant(parent: Instance, position: UDim2, taille: UDim2, couleur: Color3): TextButton
	local b = creer("TextButton", {Text = "", AutoButtonColor = false, Position = position, Size = taille, BackgroundColor3 = couleur, ZIndex = 6, Parent = parent},
		{coin(0.32), trait(Color3.fromRGB(16, 22, 50), 3), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 165))})
	creer("Frame", {Name = "Reflet", Position = UDim2.fromScale(0.05, 0.1), Size = UDim2.fromScale(0.9, 0.3), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72,
		ZIndex = 7, Parent = b}, {coin(0.5)})
	local l = texte({Name = "Texte", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.84, 0.52), Font = Enum.Font.LuckiestGuy,
		TextColor3 = Color3.new(1, 1, 1), ZIndex = 8, Parent = b}, 40)
	creer("UIStroke", {Color = Color3.fromRGB(16, 22, 50), Thickness = 2.5, Parent = l})
	UI.reactif(b, 1.04)
	return b
end

-- rune entière (planche du grimoire) ; sans elle, l'ancienne planche coupée sous l'étiquette « +x % »
local function runeSeule(parent: Instance, cle: string, props: {[string]: any}): ImageLabel?
	props.Entiere = true
	local icone = RunesModeles.icone(parent, cle, props)
	local dessin = icone:FindFirstChild("Dessin")
	if dessin and dessin:IsA("ImageLabel") then
		if Runes.IMAGE_GRIMOIRE == "" then dessin.ImageRectSize = Vector2.new(204, 168) end
		dessin.ZIndex = props.ZIndex or 6
		return dessin
	end
	return nil
end

-- morceau de la planche du grimoire (signes des pouvoirs, cadenas) ; nil sans la planche
local function morceau(parent: Instance, x: number, y: number, props: {[string]: any}): ImageLabel?
	if Runes.IMAGE_GRIMOIRE == "" then return nil end
	props.BackgroundTransparency = 1
	props.Image = Runes.IMAGE_GRIMOIRE
	props.ImageRectOffset, props.ImageRectSize = Vector2.new(x, y), Vector2.new(160, 160)
	props.ScaleType = Enum.ScaleType.Fit
	props.Parent = parent
	return creer("ImageLabel", props)
end

local pageDroite: Frame
do
	local cadre = F.cadre
	for _, o in cadre:GetChildren() do
		if o:IsA("GuiObject") and o ~= F.contenu then o.Visible = false end
	end
	cadre.BackgroundTransparency = 1
	creer("UIAspectRatioConstraint", {AspectRatio = 1.72, Parent = cadre})
	-- ciel étoilé derrière le livre
	F.voile.BackgroundColor3 = Color3.fromRGB(6, 12, 44)
	for _, e in {{0.07, 0.12, 0.022}, {0.16, 0.3, 0.012}, {0.9, 0.1, 0.02}, {0.95, 0.42, 0.012}, {0.05, 0.62, 0.016}, {0.93, 0.78, 0.022},
		{0.12, 0.9, 0.012}, {0.3, 0.05, 0.014}, {0.72, 0.04, 0.016}, {0.84, 0.93, 0.014}} do
		etoileDessin(F.voile, UDim2.fromScale(e[1], e[2]), e[3], Color3.fromRGB(220, 230, 255), 0.15, 1)
	end
	-- couverture de cuir bleu nuit, liseré doré et clous aux coins
	creer("Frame", {Name = "Couverture", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(34, 50, 128), ZIndex = 2, Parent = cadre},
		{coin(0.04), trait(Color3.fromRGB(10, 16, 46), 4), UI.degrade(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 190))})
	creer("Frame", {Name = "Lisere", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -14, 1, -14), BackgroundTransparency = 1,
		ZIndex = 2, Parent = cadre}, {coin(0.035), trait(Color3.fromRGB(240, 196, 90), 1.5, 0.35)})
	-- épaisseur des feuilles : tranches empilées sous chaque page, décalées vers le bas et vers l'extérieur
	for k = 6, 1, -1 do
		for _, cote in {-1, 1} do
			creer("Frame", {Name = "Feuilles", Position = UDim2.new(if cote < 0 then 0.03 else 0.5, cote * k * 4, 0.07, k * 4.5),
				Size = UDim2.fromScale(0.47, 0.875), BackgroundColor3 = Color3.fromRGB(240, 242, 252):Lerp(Color3.fromRGB(176, 186, 226), k / 6), ZIndex = 3, Parent = cadre},
				{coin(0.03), trait(Color3.fromRGB(110, 124, 186), 1)})
		end
	end
	-- les pages : F.contenu porte les deux pages, de même largeur
	local c = F.contenu
	c.Position, c.Size, c.BackgroundTransparency, c.ZIndex = UDim2.fromScale(0.03, 0.07), UDim2.fromScale(0.94, 0.875), 1, 5
	for _, o in c:GetChildren() do
		if o:IsA("UIGradient") then o.Enabled = false elseif o:IsA("UIStroke") then o.Enabled = false end
	end
	local function page(gauche: boolean): Frame
		return creer("Frame", {Name = if gauche then "PageGauche" else "PageDroite", Position = UDim2.fromScale(if gauche then 0 else 0.5, 0), Size = UDim2.fromScale(0.5, 1),
			BackgroundColor3 = Color3.fromRGB(230, 236, 253), ZIndex = 3, Parent = c}, {coin(0.035), trait(Color3.fromRGB(140, 156, 210), 1.5),
			UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(190, 200, 236), if gauche then 0 else 180)})
	end
	local pageGauche = page(true)
	pageDroite = page(false)
	pageGauche.Name = "Collection"
	-- pli du livre au milieu
	creer("Frame", {Name = "Pli", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.04, 1), BackgroundColor3 = Color3.fromRGB(60, 74, 140),
		BorderSizePixel = 0, ZIndex = 4, Parent = c}, {creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1)})})})
	-- étoiles pâles imprimées sur la page de gauche
	for _, e in {{0.06, 0.05}, {0.5, 0.04}, {0.95, 0.06}, {0.04, 0.5}, {0.97, 0.55}, {0.05, 0.96}, {0.6, 0.975}} do
		etoileDessin(pageGauche, UDim2.fromScale(e[1], e[2]), 0.03, Color3.fromRGB(150, 170, 230), 0.5, 4)
	end
	-- coins dorés du livre, une gemme sur chacun
	for _, k in {{0, 0}, {1, 0}, {0, 1}, {1, 1}} do
		local coinOr = creer("Frame", {Name = "CoinOr", AnchorPoint = Vector2.new(k[1], k[2]), Position = UDim2.new(k[1], if k[1] == 0 then -6 else 6, k[2], if k[2] == 0 then -6 else 6),
			Size = UDim2.fromScale(0.13, 0.13), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 9, Parent = cadre})
		for _, debout in {false, true} do
			creer("Frame", {AnchorPoint = Vector2.new(k[1], k[2]), Position = UDim2.fromScale(k[1], k[2]), Size = if debout then UDim2.fromScale(0.3, 1) else UDim2.fromScale(1, 0.3),
				BackgroundColor3 = Color3.fromRGB(246, 196, 70), ZIndex = if debout then 9 else 10, Parent = coinOr}, {coin(0.35), trait(Color3.fromRGB(128, 72, 18), 2.5),
				UI.degrade(Color3.fromRGB(255, 236, 150), Color3.fromRGB(214, 140, 30), if debout then 0 else 90)})
		end
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if k[1] == 0 then 0.15 else 0.85, if k[2] == 0 then 0.15 else 0.85),
			Size = UDim2.fromScale(0.2, 0.2), Rotation = 45, BackgroundColor3 = Color3.fromRGB(150, 80, 240), ZIndex = 11, Parent = coinOr},
			{coin(0.2), trait(Color3.fromRGB(70, 30, 120), 1.5), UI.degrade(Color3.fromRGB(255, 220, 255), Color3.fromRGB(120, 60, 220))})
	end
	-- bandeau du titre : plaque arrondie nuit, double liseré doré, rubans derrière, gemmes aux bouts
	for _, cote in {-1, 1} do
		local queue = creer("Frame", {Name = "Queue", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + cote * 0.185, 0.05), Size = UDim2.fromScale(0.07, 0.075),
			BackgroundColor3 = Color3.fromRGB(22, 30, 82), ZIndex = 11, Parent = cadre}, {coin(0.2), trait(T.Or, 2.5)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, ZIndex = 11,
			Parent = queue}, {coin(0.2), trait(Color3.fromRGB(255, 226, 140), 1, 0.5)})
		etoileDessin(cadre, UDim2.fromScale(0.5 + cote * 0.245, 0.04), 0.05, T.Or, 0, 12)
	end
	local bandeau = creer("Frame", {Name = "Bandeau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.035), Size = UDim2.fromScale(0.34, 0.105),
		BackgroundColor3 = ENCRE_NUIT, ZIndex = 12, Parent = cadre}, {coin(0.5), trait(T.Or, 3.5), UI.degrade(Color3.fromRGB(90, 116, 226), Color3.fromRGB(22, 30, 84))})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ZIndex = 12,
		Parent = bandeau}, {coin(0.5), trait(Color3.fromRGB(255, 226, 140), 1.2, 0.4)})
	for _, cote in {0, 1} do
		local gemme = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if cote == 0 then 0.075 else 0.925, 0.5), Size = UDim2.fromScale(0.42, 0.42),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = T.Or, ZIndex = 13, Parent = bandeau}, {coin(0.5), trait(Color3.fromRGB(110, 60, 12), 2)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.58, 0.58), BackgroundColor3 = Color3.fromRGB(160, 90, 250),
			ZIndex = 14, Parent = gemme}, {coin(0.5), UI.degrade(Color3.fromRGB(255, 220, 255), Color3.fromRGB(110, 50, 210))})
	end
	local titre = texte({Text = "Mes runes", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.7, 0.6),
		Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1), ZIndex = 14, Parent = bandeau}, 56)
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 250, 220), Color3.fromRGB(255, 196, 70)), Parent = titre})
	creer("UIStroke", {Color = Color3.fromRGB(60, 28, 6), Thickness = 3, Parent = titre})
	croixSortie(F)
end

-- page de gauche : raretés en haut, pouvoirs à gauche, les 20 cases (une case = un pouvoir et une rareté, tous niveaux confondus)
local cases: {[string]: {bouton: TextButton, socle: Frame, vue: Frame, cadenas: GuiObject, nombre: TextLabel, equipee: {GuiObject}}} = {}
local choisie: string? = nil -- case choisie (« Force_3 ») ; la page de droite montre sa meilleure version
local majDetail: () -> ()
do
	local p = F.contenu:FindFirstChild("Collection") :: Frame
	local X0, LX, Y0, LY, TAILLE = 0.31, 0.148, 0.31, 0.185, 0.132
	local EMOJIS = {Force = "✊", Vente = "⚒️", Chance = "🍀", Bourse = "💰"}
	-- pastilles des raretés : pierre colorée, reflet, même taille de texte pour toutes
	local noms: {TextLabel} = {}
	for r, info in Runes.RARETES do
		local fonce = info.couleur:Lerp(Color3.new(0, 0, 0), 0.55)
		local pastille = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(X0 + (r - 1) * LX, 0.14), Size = UDim2.fromScale(0.142, 0.062),
			BackgroundColor3 = info.couleur, ZIndex = 5, Parent = p}, {coin(0.5), trait(fonce, 2.5), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))})
		creer("Frame", {Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.36), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6,
			BorderSizePixel = 0, ZIndex = 6, Parent = pastille}, {coin(0.5)})
		local nom = texte({Text = info.nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.88, 0.7), Font = Enum.Font.FredokaOne,
			TextColor3 = Color3.new(1, 1, 1), ZIndex = 7, Parent = pastille}, 24)
		creer("UIStroke", {Color = fonce, Thickness = 1.8, Parent = nom})
		table.insert(noms, nom)
		if r == #Runes.RARETES then
			texte({Text = "👑", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.4, 0.75), ZIndex = 7, Parent = pastille}, 30)
		end
	end
	local function egaliser()
		local TextService = game:GetService("TextService")
		local ok = pcall(function()
			local taille = 24
			for _, l in noms do
				local largeur = TextService:GetTextSize(l.Text, 100, l.Font, Vector2.new(1e4, 1e4)).X
				if largeur > 0 and l.AbsoluteSize.X > 0 then
					taille = math.min(taille, math.floor(100 * l.AbsoluteSize.X / largeur), math.floor(l.AbsoluteSize.Y))
				end
			end
			for _, l in noms do
				local c = l:FindFirstChildOfClass("UITextSizeConstraint")
				if c then c.MaxTextSize = math.max(taille, 7) end
			end
		end)
		return ok
	end
	p:GetPropertyChangedSignal("AbsoluteSize"):Connect(egaliser)
	task.defer(egaliser)
	-- filet doré sous les raretés
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.6, 0.205), Size = UDim2.new(0.74, 0, 0, 2), BackgroundColor3 = Color3.fromRGB(214, 160, 60),
		BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Parent = p})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.6, 0.205), Size = UDim2.fromScale(0.022, 0.022), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		Rotation = 45, BackgroundColor3 = T.Or, ZIndex = 5, Parent = p}, {trait(Color3.fromRGB(128, 72, 18), 1)})
	for i, pouvoir in Runes.POUVOIRS do
		local y = Y0 + (i - 1) * LY
		-- signe du pouvoir, pris sur la rune Divine, dans un médaillon doré
		local medaillon = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.115, y - 0.022), Size = UDim2.fromScale(0.105, 0.105),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = Color3.fromRGB(120, 62, 14), ZIndex = 5, Parent = p}, {coin(0.5), trait(Color3.fromRGB(250, 200, 80), 3)})
		local signe = morceau(medaillon, (i - 1) * 160, 800, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 6})
		if not signe then
			texte({Text = EMOJIS[pouvoir.id] or "", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 6, Parent = medaillon}, 60)
		end
		creer("UIStroke", {Color = Color3.fromRGB(90, 46, 8), Thickness = 1, Parent = medaillon})
		local nomPouvoir = texte({Text = pouvoir.nom, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.115, y + 0.06), Size = UDim2.fromScale(0.2, 0.048),
			Font = Enum.Font.LuckiestGuy, TextColor3 = ENCRE_NUIT, ZIndex = 5, Parent = p}, 28)
		creer("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.3, Parent = nomPouvoir})
		for r = 1, #Runes.RARETES do
			local cle = Runes.cle(pouvoir.id, r)
			local b = creer("TextButton", {Name = cle, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(X0 + (r - 1) * LX, y),
				Size = UDim2.fromScale(TAILLE, TAILLE), SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, ZIndex = 5, Parent = p})
			UI.reactif(b, 1.08)
			-- socle rond : doré quand la case est choisie
			local socle = creer("Frame", {Name = "Socle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.04, 1.04),
				BackgroundColor3 = Color3.fromRGB(70, 86, 160), BackgroundTransparency = 0.82, ZIndex = 5, Parent = b}, {coin(0.5), trait(Color3.fromRGB(120, 136, 200), 1.5, 0.4)})
			local vue = creer("Frame", {Name = "Vue", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6, Parent = b})
			local cadenas: GuiObject = morceau(b, 640, 800, {Name = "Cadenas", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
				Size = UDim2.fromScale(0.46, 0.46), ZIndex = 9}) or texte({Text = "🔒", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.42, 0.42), ZIndex = 9, Parent = b}, 40)
			local nombre = texte({AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromScale(-0.06, -0.04), Size = UDim2.fromScale(0.4, 0.24), Font = Enum.Font.LuckiestGuy,
				TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = ENCRE_NUIT, BackgroundTransparency = 0, ZIndex = 12, Parent = b}, 22)
			nombre.BackgroundTransparency = 0 -- texte() rend le fond transparent
			coin(0.5).Parent = nombre
			trait(T.Or, 1.5).Parent = nombre
			-- ruban rouge en travers : rune équipée (plis plus sombres aux deux bouts, derrière)
			local equipee: {GuiObject} = {}
			for _, cote in {-1, 1} do
				table.insert(equipee, creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + cote * 0.5, 0.78 - cote * 0.12 + 0.05),
					Size = UDim2.fromScale(0.2, 0.2), Rotation = -14, BackgroundColor3 = Color3.fromRGB(130, 14, 22), ZIndex = 10, Parent = b},
					{coin(0.15), trait(Color3.fromRGB(70, 6, 10), 1.5)}))
			end
			local ruban = creer("Frame", {Name = "Equipee", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromScale(1.1, 0.26),
				Rotation = -14, BackgroundColor3 = Color3.fromRGB(222, 40, 46), ZIndex = 11, Parent = b},
				{coin(0.15), trait(Color3.fromRGB(90, 8, 14), 2), UI.degrade(Color3.fromRGB(255, 255, 255), Color3.fromRGB(176, 150, 150))})
			creer("Frame", {Position = UDim2.fromScale(0.03, 0.1), Size = UDim2.fromScale(0.94, 0.12), BackgroundColor3 = Color3.fromRGB(255, 160, 160), BackgroundTransparency = 0.4,
				BorderSizePixel = 0, ZIndex = 11, Parent = ruban})
			local mot = texte({Text = "Équipée", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.86, 0.72),
				Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1), ZIndex = 12, Parent = ruban}, 22)
			creer("UIStroke", {Color = Color3.fromRGB(90, 8, 14), Thickness = 1.6, Parent = mot})
			table.insert(equipee, ruban)
			cases[cle] = {bouton = b, socle = socle, vue = vue, cadenas = cadenas, nombre = nombre, equipee = equipee}
			b.Activated:Connect(function()
				choisie = cle
				UI.jouer("clic")
				majDetail()
			end)
		end
	end
end

-- page de droite : la rune choisie
local detail = creer("Frame", {Name = "Detail", Position = UDim2.fromScale(0.07, 0.05), Size = UDim2.fromScale(0.86, 0.9), BackgroundColor3 = Color3.fromRGB(24, 36, 92),
	ZIndex = 4, Parent = pageDroite}, {coin(0.06), trait(T.Or, 2.5, 0.25), UI.degrade(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 160))})
local dVue = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.235), Size = UDim2.fromScale(0.44, 0.44), SizeConstraint = Enum.SizeConstraint.RelativeXX,
	BackgroundTransparency = 1, ZIndex = 7, Parent = detail})
local dNom = texte({AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.74, 0.62), Font = Enum.Font.LuckiestGuy,
	TextColor3 = Color3.new(1, 1, 1), ZIndex = 9}, 44)
local dRarete = texte({Position = UDim2.fromScale(0.04, 0.555), Size = UDim2.fromScale(0.92, 0.055), Font = Enum.Font.LuckiestGuy, ZIndex = 6, Parent = detail}, 32)
local dNiveau = creer("Frame", {Name = "Niveau", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.615), Size = UDim2.fromScale(0.5, 0.045),
	BackgroundTransparency = 1, ZIndex = 6, Parent = detail})
local dEffet = texte({Position = UDim2.fromScale(0.08, 0.668), Size = UDim2.fromScale(0.84, 0.1), Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), TextWrapped = true,
	ZIndex = 6, Parent = detail}, 28)
local dPorter = boutonBrillant(detail, UDim2.fromScale(0.1, 0.785), UDim2.fromScale(0.8, 0.105), Color3.fromRGB(56, 200, 60))
local vide = texte({Text = "Pas encore de rune. La première est offerte !", Position = UDim2.fromScale(0.08, 0.3), Size = UDim2.fromScale(0.84, 0.3), TextWrapped = true,
	Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 8, Parent = detail}, 34)
-- « Tout fusionner » : pend sous le livre, en bas à gauche, avec le nombre de fusions possibles
local bFusion = boutonBrillant(F.cadre, UDim2.fromScale(0.1, 0.93), UDim2.fromScale(0.25, 0.09), Color3.fromRGB(150, 70, 230))
do
	bFusion.Name, bFusion.ZIndex = "ToutFusionner", 15
	for _, o in bFusion:GetChildren() do
		if o:IsA("GuiObject") then o.ZIndex = 16 end
	end
	local tFusion = bFusion:FindFirstChild("Texte") :: TextLabel
	tFusion.Text, tFusion.ZIndex = "Tout fusionner", 17
	local pastille = texte({Name = "Nombre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.96, 0.1), Size = UDim2.fromScale(0.66, 0.66),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(222, 40, 46),
		BackgroundTransparency = 0, ZIndex = 18, Parent = bFusion}, 24)
	pastille.BackgroundTransparency = 0
	coin(0.5).Parent = pastille
	trait(Color3.new(1, 1, 1), 2).Parent = pastille
	-- règle rappelée en bas de la page de droite
	texte({Text = "2 runes identiques = 1 rune du niveau suivant (+1 %)", Position = UDim2.fromScale(0.06, 0.91), Size = UDim2.fromScale(0.88, 0.055),
		Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(190, 200, 240), ZIndex = 6, Parent = detail}, 20)
	-- trois losanges : niveau de la rune (doré = atteint)
	for k = 1, Runes.NIVEAU_MAX do
		creer("Frame", {Name = "Pip" .. k, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.07 + (k - 1) * 0.12, 0.5), Size = UDim2.fromScale(0.62, 0.62),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = 45, BackgroundColor3 = T.Or, ZIndex = 7, Parent = dNiveau}, {coin(0.2), trait(T.Or, 1.5)})
	end
	texte({Name = "Texte", Position = UDim2.fromScale(0.36, 0), Size = UDim2.fromScale(0.64, 1), Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(255, 226, 140),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = dNiveau}, 26)
	-- lumière dorée et cercle magique sous la grande rune
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.fromScale(0.86, 0.86), SizeConstraint = Enum.SizeConstraint.RelativeXX,
		BackgroundColor3 = Color3.fromRGB(255, 200, 80), ZIndex = 5, Parent = detail}, {coin(0.5), creer("UIGradient", {Rotation = 90,
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 1)})})})
	for k, l in {0.66, 0.46} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.41), Size = UDim2.fromScale(l, l * 0.16), BackgroundColor3 = Color3.fromRGB(255, 210, 90),
			BackgroundTransparency = if k == 1 then 0.75 else 0.55, ZIndex = 6, Parent = detail}, {coin(0.5), trait(Color3.fromRGB(255, 220, 120), 2, 0.2)})
	end
	for _, e in {{0.16, 0.1, 0.05}, {0.84, 0.14, 0.04}, {0.12, 0.34, 0.035}, {0.88, 0.36, 0.05}, {0.3, 0.03, 0.03}, {0.72, 0.05, 0.03}} do
		etoileDessin(detail, UDim2.fromScale(e[1], e[2]), e[3], Color3.fromRGB(255, 236, 170), 0, 8)
	end
	-- bandeau du nom : plaque nuit à liseré doré, clous dorés aux bouts
	local bande = creer("Frame", {Name = "Nom", Position = UDim2.fromScale(0.05, 0.455), Size = UDim2.fromScale(0.9, 0.092), BackgroundColor3 = ENCRE_NUIT, ZIndex = 7, Parent = detail},
		{coin(0.5), trait(T.Or, 3), UI.degrade(Color3.fromRGB(80, 104, 210), Color3.fromRGB(22, 30, 84))})
	for _, cote in {0, 1} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if cote == 0 then 0.06 else 0.94, 0.5), Size = UDim2.fromScale(0.36, 0.36),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = T.Or, ZIndex = 8, Parent = bande}, {coin(0.5), trait(Color3.fromRGB(110, 60, 12), 1.5)})
	end
	dNom.Parent = bande
	creer("UIStroke", {Color = Color3.fromRGB(16, 22, 50), Thickness = 3, Parent = dNom})
end

local majFenetre: () -> ()
local vueDetail = ""
local function equipeeDe(e: any): string?
	for pouvoir, code in e.portees do
		return Runes.clePortee(pouvoir, code)
	end
	return nil
end

-- Case d'une rune, tous niveaux confondus (« Force_3_2 » → « Force_3 »)
local function baseDe(cle: string?): string?
	local p, r = Runes.lire(cle)
	return if p and r then Runes.cle(p, r) else nil
end

-- Version montrée par une case : la plus haute possédée (équipée ou dans le sac) ; renvoie clé, exemplaires, équipée ?
local function versionDe(e: any, base: string): (string, number, boolean)
	local pouvoir, rarete = Runes.lire(base)
	local equipee = equipeeDe(e)
	for niveau = Runes.NIVEAU_MAX, 1, -1 do
		local cle = Runes.cle(pouvoir or "Force", rarete or 1, niveau)
		local n = (e.reserve[cle] or 0) + (if equipee == cle then 1 else 0)
		if n > 0 then return cle, n, equipee == cle end
	end
	return base, 0, false
end

-- Fusions que « Tout fusionner » ferait (même calcul que le serveur)
local function fusionsPossibles(e: any): number
	local reserve = table.clone(e.reserve)
	local eq = equipeeDe(e)
	local total = 0
	for niveau = 1, Runes.NIVEAU_MAX - 1 do
		local p, r, n = Runes.lire(eq)
		if eq and p and r and n == niveau and (reserve[eq] or 0) >= Runes.FUSION - 1 then
			reserve[eq] -= Runes.FUSION - 1
			total += 1
			eq = Runes.cle(p, r, niveau + 1)
		end
		for cle, q in table.clone(reserve) do
			local pc, rc, nc = Runes.lire(cle)
			if pc and rc and nc == niveau and q >= Runes.FUSION then
				local k = math.floor(q / Runes.FUSION)
				local suivante = Runes.cle(pc, rc, niveau + 1)
				reserve[cle] = q - k * Runes.FUSION
				reserve[suivante] = (reserve[suivante] or 0) + k
				total += k
			end
		end
	end
	return total
end

function majDetail()
	local e = etat
	if not e then return end
	for base, c in cases do
		local contour = c.socle:FindFirstChildOfClass("UIStroke")
		if contour then
			contour.Color = if base == choisie then T.Or else Color3.fromRGB(120, 136, 200)
			contour.Thickness = if base == choisie then 3.5 else 1.5
			contour.Transparency = if base == choisie then 0 else 0.4
		end
		c.socle.BackgroundColor3 = if base == choisie then Color3.fromRGB(255, 200, 70) else Color3.fromRGB(70, 86, 160)
		c.socle.BackgroundTransparency = if base == choisie then 0.55 else 0.82
	end
	vide.Visible = choisie == nil
	for _, o: any in {dVue, dRarete, dEffet, dNiveau, dNom.Parent} do
		o.Visible = choisie ~= nil
	end
	if not choisie then
		dPorter.Visible = false
		return
	end
	local cle, n, porte = versionDe(e, choisie)
	local pouvoir, rarete, couleur, effet = infos(cle)
	local _, _, niveau = Runes.lire(cle)
	if vueDetail ~= cle then
		vueDetail = cle
		dVue:ClearAllChildren()
		runeSeule(dVue, cle, {Size = UDim2.fromScale(1, 1), ZIndex = 7, Detail = true})
	end
	local apercu = dVue:FindFirstChild("Dessin", true)
	if apercu and apercu:IsA("ImageLabel") then
		apercu.ImageColor3 = if n > 0 then Color3.new(1, 1, 1) else Color3.fromRGB(90, 96, 120)
	end
	dNom.Text = NOMS[pouvoir]
	dRarete.Text, dRarete.TextColor3 = Runes.RARETES[rarete].nom, couleur
	for k = 1, Runes.NIVEAU_MAX do
		local pip = dNiveau:FindFirstChild("Pip" .. k) :: Frame
		pip.BackgroundColor3 = if k <= niveau then T.Or else Color3.fromRGB(50, 60, 110)
	end
	local tNiveau = dNiveau:FindFirstChild("Texte") :: TextLabel
	tNiveau.Text = string.format("Niveau %d/%d", niveau, Runes.NIVEAU_MAX)
	dNiveau.Visible = n > 0
	dEffet.Text = if n > 0 then effet else "Pas encore obtenue"
	dPorter.Visible = n > 0
	dPorter.BackgroundColor3 = if porte then Color3.fromRGB(110, 120, 150) else Color3.fromRGB(56, 200, 60)
	local tPorter = dPorter:FindFirstChild("Texte") :: TextLabel
	tPorter.Text = if porte then "Retirer" else "Équiper"
end

function majFenetre()
	local e = etat
	if not e then return end
	local equipee = equipeeDe(e)
	local premiere: string? = nil
	for base, c in cases do
		local cle, n = versionDe(e, base)
		if n > 0 and not premiere then premiere = base end
		if c.vue:GetAttribute("Cle") ~= cle then
			c.vue:SetAttribute("Cle", cle)
			c.vue:ClearAllChildren()
			runeSeule(c.vue, cle, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 6})
		end
		local dessin = c.vue:FindFirstChild("Dessin", true)
		if dessin and dessin:IsA("ImageLabel") then
			dessin.ImageColor3 = if n > 0 then Color3.new(1, 1, 1) else Color3.fromRGB(52, 58, 92)
			dessin.ImageTransparency = if n > 0 then 0 else 0.25
		end
		c.cadenas.Visible = n == 0
		c.nombre.Visible = n >= 2
		c.nombre.Text = "x" .. n
		local porte = baseDe(equipee) == base
		for _, o in c.equipee do
			o.Visible = porte
		end
	end
	if not choisie then
		choisie = baseDe(equipee) or premiere
	end
	local nf = fusionsPossibles(e)
	bFusion.Active = nf > 0
	bFusion.BackgroundColor3 = if nf > 0 then Color3.fromRGB(150, 70, 230) else Color3.fromRGB(96, 90, 120)
	local pastille = bFusion:FindFirstChild("Nombre") :: TextLabel
	pastille.Visible, pastille.Text = nf > 0, tostring(nf)
	majDetail()
end

-- Habillage commun des fenêtres de Balthazar (maquette) : cadre doré, ruban violet, gemmes aux coins, sceau rouge
local function habillerMaquette(F: any, titreTexte: string)
	local cadre = F.cadre
	for _, o in cadre:GetChildren() do
		if o:IsA("GuiObject") and o ~= F.contenu and o ~= F.fermer then o.Visible = false end
	end
	cadre.BackgroundColor3 = Color3.fromRGB(46, 28, 18)
	creer("Frame", {Name = "Dorure", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ZIndex = 3, Parent = cadre},
		{coin(0.022), trait(T.Or, 5), creer("UIStroke", {Color = Color3.fromRGB(255, 226, 140), Thickness = 1, Transparency = 0.4})})
	F.contenu.BackgroundColor3 = Color3.fromRGB(36, 22, 15)
	F.contenu.Position, F.contenu.Size = UDim2.new(0, 18, 0.062, 0), UDim2.new(1, -36, 0.938, -16)
	for _, o in F.contenu:GetChildren() do
		if o:IsA("UIGradient") then o.Enabled = false elseif o:IsA("UIStroke") then o.Color, o.Transparency = T.OrFonce, 0.3 end
	end
	-- ruban du titre
	local ruban = creer("Frame", {Name = "Ruban", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromScale(0.52, 0.1),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 12, Parent = cadre}, {coin(0.16), trait(T.Or, 4),
		creer("UISizeConstraint", {MinSize = Vector2.new(220, 36), MaxSize = Vector2.new(640, 80)}),
		UI.degrade(Color3.fromRGB(176, 76, 222), Color3.fromRGB(92, 30, 140))})
	for _, cote in {0, 1} do
		creer("Frame", {Name = "Queue", AnchorPoint = Vector2.new(1 - cote, 0.5), Position = UDim2.new(cote, if cote == 0 then 14 else -14, 0.62, 0), Size = UDim2.fromScale(0.12, 0.72),
			Rotation = if cote == 0 then -8 else 8, BackgroundColor3 = Color3.fromRGB(110, 40, 160), ZIndex = 11, Parent = ruban}, {coin(0.14), trait(T.OrFonce, 3)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(cote, if cote == 0 then 26 else -26, 0.5, 0), Size = UDim2.fromScale(0.2, 0.2), SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = T.Or, ZIndex = 14, Parent = ruban}, {coin(0.5), trait(T.OrFonce, 1.5)})
	end
	local titre = texte({Text = titreTexte, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.8),
		Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1), ZIndex = 13, Parent = ruban}, 56)
	UI.dore(titre, 3)
	-- gemmes violettes aux quatre coins
	for _, c in {{0, 0}, {0, 1}, {1, 1}} do -- en haut à droite : le sceau de fermeture
		local g = creer("Frame", {Name = "Gemme", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(c[1], if c[1] == 0 then 10 else -10, c[2], if c[2] == 0 then 10 else -10),
			Size = UDim2.fromScale(0.062, 0.062), SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = 45, BackgroundColor3 = Color3.fromRGB(150, 60, 220), ZIndex = 12, Parent = cadre},
			{coin(0.12), trait(T.Or, 3), UI.degrade(Color3.fromRGB(226, 160, 255), Color3.fromRGB(96, 30, 150), 0)})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.36), Size = UDim2.fromScale(0.3, 0.3), BackgroundColor3 = Color3.fromRGB(246, 220, 255),
			BackgroundTransparency = 0.25, ZIndex = 13, Parent = g}, {coin(0.2)})
	end
	croixSortie(F) -- même croix que le bouton pour sortir du cabinet
end

-- couleurs de chaque tirage (maquette) : « Mes chances » et « Choisis ton tirage »
local HABITS = {
	{rune = "Force_1", fond = Color3.fromRGB(58, 40, 30), bord = Color3.fromRGB(196, 140, 70), nom = {Color3.fromRGB(255, 226, 180), Color3.fromRGB(226, 128, 60)}},
	{rune = "Vente_4", fond = Color3.fromRGB(74, 34, 18), bord = Color3.fromRGB(226, 110, 40), nom = {Color3.fromRGB(255, 196, 110), Color3.fromRGB(226, 92, 24)}},
	{rune = "Chance_2", fond = Color3.fromRGB(26, 32, 52), bord = Color3.fromRGB(170, 190, 220), nom = {Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 166, 196)}},
	{rune = "Bourse_5", fond = Color3.fromRGB(56, 38, 22), bord = Color3.fromRGB(240, 186, 50), nom = {Color3.fromRGB(255, 246, 170), Color3.fromRGB(240, 170, 24)}},
}

-- ================= Fenêtre « Mes chances » (maquette d'Owen du 16/12) =================
-- Cadre doré, ruban « MES CHANCES », deux panneaux : chances par tirage (gobelets du jeu posés sur les plaques Argile, Cuivre,
-- Argent, Or) et bonus des runes (icônes des runes du jeu), pastilles colorées par rareté, bandeau des deux règles en bas.
local C = StyleNain.fenetre(gui, {nom = "ChancesRunes", titre = "Mes chances", couleur = T.Or, taille = Vector2.new(0.92, 0.88), max = Vector2.new(1300, 740)})
do
	local ImagesBoutique = require(script.Parent:WaitForChild("ImagesBoutique"))
	local PL: {[string]: {number}} = { -- planche_chances.png : x, y, largeur, hauteur
		cadre = {0, 0, 502, 353}, ruban = {0, 362, 509, 119},
		plaque1 = {520, 0, 160, 134}, plaque2 = {688, 0, 158, 134}, plaque3 = {856, 0, 157, 134}, plaque4 = {520, 150, 160, 134},
		losange1 = {690, 150, 79, 85}, losange2 = {800, 150, 79, 83}, losange3 = {910, 150, 78, 84}, losange4 = {690, 242, 79, 84}, losange5 = {800, 242, 79, 85},
	}
	local avecImages = Runes.IMAGE_CHANCES ~= "" and Runes.IMAGE_CHANCES ~= "rbxassetid://0"
	local ENCRE_C = Color3.fromRGB(40, 18, 8)
	local function img(nom: string, props: {[string]: any}): ImageLabel
		local r = PL[nom]
		props.Image, props.BackgroundTransparency = Runes.IMAGE_CHANCES, 1
		props.ImageRectOffset, props.ImageRectSize = Vector2.new(r[1], r[2]), Vector2.new(r[3], r[4])
		return creer("ImageLabel", props)
	end
	local function lettres(props: {[string]: any}, taille: number, contour: number?): TextLabel
		props.Font = props.Font or Enum.Font.FredokaOne
		props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
		local l = texte(props, taille)
		creer("UIStroke", {Thickness = contour or 2, Color = ENCRE_C, Parent = l})
		return l
	end

	if avecImages then
		local cadre = C.cadre
		for _, o in cadre:GetChildren() do
			if o:IsA("GuiObject") and o ~= C.contenu and o ~= C.fermer then
				o.Visible = false
			elseif o:IsA("UIStroke") or o:IsA("UIGradient") then
				o.Enabled = false
			end
		end
		cadre.BackgroundTransparency = 1
		creer("UIAspectRatioConstraint", {AspectRatio = 1672 / 941, Parent = cadre})
		-- cadre en 9 tranches : les gemmes des coins gardent leur forme, le bois s'étire
		local fond = img("cadre", {Name = "CadreImage", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(64, 64, 438, 289),
			ZIndex = 2, Parent = cadre})
		local function tranche()
			fond.SliceScale = math.clamp(cadre.AbsoluteSize.Y / 640, 0.45, 1.4)
		end
		cadre:GetPropertyChangedSignal("AbsoluteSize"):Connect(tranche)
		tranche()
		C.contenu.BackgroundTransparency = 1
		for _, o in C.contenu:GetChildren() do
			if o:IsA("UIStroke") or o:IsA("UIGradient") then o.Enabled = false end
		end
		C.contenu.Position, C.contenu.Size = UDim2.fromScale(0, 0), UDim2.fromScale(1, 1)
		local ruban = img("ruban", {Name = "Ruban", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.005), Size = UDim2.fromScale(0.46, 0.46 * 1672 / 941 * 119 / 509),
			ZIndex = 12, Parent = cadre})
		lettres({Text = "Mes chances", Font = Enum.Font.LuckiestGuy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.62, 0.52),
			ZIndex = 13, Parent = ruban}, 70, 3)
		croixSortie(C)
		local croix = cadre:FindFirstChild("FermerRond") :: GuiObject?
		if croix then
			croix.Position = UDim2.fromScale(0.918, 0.09)
			croix.BackgroundColor3 = Color3.fromRGB(214, 38, 32)
		end
	else
		habillerMaquette(C, "Mes chances")
	end

	-- panneaux (bois plus sombre, liseré doré)
	local function panneau(x: number, titre: string): Frame
		local p = creer("Frame", {Position = UDim2.fromScale(x, 0.175), Size = UDim2.fromScale(0.47, 0.64), BackgroundColor3 = Color3.fromRGB(34, 18, 8),
			BackgroundTransparency = 0.12, ZIndex = 4, Parent = C.contenu}, {coin(0.035), trait(Color3.fromRGB(240, 180, 60), 3)})
		local t = lettres({Text = titre, Font = Enum.Font.LuckiestGuy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.075), Size = UDim2.fromScale(0.86, 0.1),
			ZIndex = 6, Parent = p}, 48, 2.5)
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 248, 214), Color3.fromRGB(255, 196, 70)), Parent = t})
		return p
	end
	local COLS = {0.338, 0.52, 0.703, 0.885}
	local LIGNES = {0.512, 0.613, 0.715, 0.817, 0.918}
	local GRIS_C = Color3.fromRGB(110, 108, 118)
	-- pastille arrondie à la couleur de la rareté (grise et éteinte pour « — »)
	local function pastille(p: Frame, x: number, y: number, valeur: string, couleur: Color3?)
		local c = couleur or GRIS_C
		local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(0.164, 0.086), BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 6, Parent = p}, {coin(0.5), trait(ENCRE_C, 2),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.35), c:Lerp(Color3.new(0, 0, 0), 0.2))})})
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromScale(0.84, 0.32), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 7, Parent = f}, {coin(0.5)})
		lettres({Text = valeur, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.8, 0.74), ZIndex = 8, Parent = f}, 30, 2)
	end
	-- les 5 lignes : losange de la rareté, nom, pastilles
	local function lignes(p: Frame, valeur: (colonne: number, rarete: number) -> string?)
		for r, info in Runes.RARETES do
			local y = LIGNES[r]
			if avecImages then
				img("losange" .. r, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.045, y), Size = UDim2.fromScale(0.062, 0.062), SizeConstraint = Enum.SizeConstraint.RelativeXX,
					ScaleType = Enum.ScaleType.Fit, ZIndex = 6, Parent = p})
			else
				creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.055, y), Size = UDim2.fromScale(0.03, 0.03), SizeConstraint = Enum.SizeConstraint.RelativeXX,
					Rotation = 45, BackgroundColor3 = info.couleur, BorderSizePixel = 0, ZIndex = 6, Parent = p})
			end
			lettres({Text = info.nom, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.08, y), Size = UDim2.fromScale(0.172, 0.068), TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 6, Parent = p}, 30, 2)
			for k = 1, 4 do
				local v = valeur(k, r)
				pastille(p, COLS[k], y, v or "—", if v then info.couleur else nil)
			end
		end
	end

	-- à gauche : chances de chaque rareté selon le tirage, gobelet du jeu posé sur la plaque du tirage
	local g = panneau(0.027, "Chances par tirage")
	for i, t in Runes.TIRAGES do
		local x = COLS[i]
		local plaque: GuiObject
		if avecImages then
			plaque = img("plaque" .. i, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.245), Size = UDim2.fromScale(0.172, 0.19), ScaleType = Enum.ScaleType.Stretch,
				ZIndex = 5, Parent = g})
		else
			local h = HABITS[i]
			plaque = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.24), Size = UDim2.fromScale(0.178, 0.19), BackgroundColor3 = h.fond,
				ZIndex = 5, Parent = g}, {coin(0.14), trait(h.bord, 2.5)})
		end
		ImagesBoutique.icone(g, "gobelet" .. i, {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(x, 0.262), Size = UDim2.fromScale(0.13, 0.13),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 7})
		lettres({Text = t.nom, Font = Enum.Font.LuckiestGuy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.84, 0.3),
			ZIndex = 8, Parent = plaque}, 32, 2.5)
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.2, 0.7), Size = UDim2.fromScale(0.2, 0.2), SizeConstraint = Enum.SizeConstraint.RelativeXX,
			BackgroundColor3 = T.Or, ZIndex = 8, Parent = plaque}, {coin(0.5), trait(ENCRE_C, 1.5), UI.degrade(Color3.fromRGB(255, 240, 160), Color3.fromRGB(220, 150, 30))})
		lettres({Text = UI.milliers(t.prix), Font = Enum.Font.LuckiestGuy, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.33, 0.7), Size = UDim2.fromScale(0.6, 0.26),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Parent = plaque}, 28, 2)
	end
	lignes(g, function(k: number, r: number): string?
		local c = Runes.TIRAGES[k].chances[r]
		return if c > 0 then c .. " %" else nil
	end)

	-- à droite : bonus de chaque rune selon sa rareté (icônes des runes du jeu)
	local DESCRIPTIONS = {Force = "Force gagnée à chaque coup", Vente = "pièces en plus sur tes ventes", Chance = "chance d'avoir 2 minerais",
		Bourse = "place en plus dans ton sac"}
	local v = panneau(0.502, "Bonus des runes")
	for i, p in Runes.POUVOIRS do
		local x = COLS[i]
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x - 0.0915, 0.13), Size = UDim2.new(0, 2, 0.32, 0), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 5, Parent = v})
		RunesModeles.icone(v, p.id .. "_4", {Entiere = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.2), Size = UDim2.fromScale(0.15, 0.15),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 6})
		local nom = lettres({Text = p.nom, Font = Enum.Font.LuckiestGuy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.315), Size = UDim2.fromScale(0.17, 0.06),
			ZIndex = 6, Parent = v}, 30, 2)
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 248, 214), Color3.fromRGB(255, 196, 70)), Parent = nom})
		lettres({Text = DESCRIPTIONS[p.id] or p.effet, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.35), Size = UDim2.fromScale(0.17, 0.095), TextWrapped = true,
			TextColor3 = Color3.fromRGB(255, 238, 206), ZIndex = 6, Parent = v}, 17, 1.5)
	end
	lignes(v, function(k: number, r: number): string?
		return "+" .. Runes.POUVOIRS[k].valeurs[r] .. " %"
	end)

	-- bandeau du bas : les deux règles à retenir
	local bandeau = creer("Frame", {Name = "Bandeau", Position = UDim2.fromScale(0.033, 0.83), Size = UDim2.fromScale(0.934, 0.115), BackgroundColor3 = Color3.fromRGB(30, 16, 8),
		BackgroundTransparency = 0.2, ZIndex = 4, Parent = C.contenu}, {coin(0.3), trait(Color3.fromRGB(150, 96, 40), 2)})
	for i, phrase in {"Chaque pouvoir a la même chance : 1 sur 4. Chaque gobelet aussi : 1 sur 3.", "2 runes identiques fusionnent en une rune du niveau suivant (+1 %), jusqu'au niveau 3."} do
		lettres({Text = phrase, Position = UDim2.fromScale(0.02, 0.08 + (i - 1) * 0.44), Size = UDim2.fromScale(0.96, 0.4), TextColor3 = Color3.fromRGB(255, 240, 210),
			ZIndex = 5, Parent = bandeau}, 28, 2)
	end
end
-- ================= Fenêtre « Choisis ton tirage » =================
local P = StyleNain.fenetre(gui, {nom = "TiragesRunes", titre = "Choisis ton tirage", couleur = T.Or, taille = Vector2.new(0.92, 0.88), max = Vector2.new(1300, 740)})
local lancer: (number) -> ()
local dernier = 1 -- dernier tirage choisi : c'est lui qui est mis en avant
local offres: {{bouton: TextButton, contour: UIStroke, prix: TextLabel, piece: Frame}} = {}
local pMessage = texte({Position = UDim2.fromScale(0.03, 0.915), Size = UDim2.fromScale(0.94, 0.06), TextColor3 = T.Parchemin, ZIndex = 5, Parent = P.contenu}, 30)
local VERT_PRIX = Color3.fromRGB(64, 150, 72)

do
	habillerMaquette(P, "Choisis ton tirage")
	-- bandeau du bas
	pMessage.Parent = creer("Frame", {Name = "Bandeau", Position = UDim2.fromScale(0.09, 0.905), Size = UDim2.fromScale(0.82, 0.075), BackgroundColor3 = Color3.fromRGB(26, 15, 10),
		ZIndex = 4, Parent = P.contenu}, {coin(0.3), trait(Color3.fromRGB(120, 80, 44), 2)})
	pMessage.Position, pMessage.Size, pMessage.Font = UDim2.fromScale(0.02, 0.12), UDim2.fromScale(0.96, 0.76), Enum.Font.FredokaOne
end

-- Les quatre tirages : rune en vitrine, nom, chances, prix (couleurs de la maquette)
for i, t in Runes.TIRAGES do
	local h = HABITS[i]
	local c = creer("Frame", {Name = "Tirage" .. i, Position = UDim2.fromScale(0.015 + (i - 1) * 0.2455, 0.025), Size = UDim2.fromScale(0.2335, 0.86), BackgroundColor3 = h.fond,
		ZIndex = 4, Parent = P.contenu}, {coin(0.05), trait(h.bord, 3), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))})
	local contour = trait(T.Or, 5)
	contour.Enabled, contour.Parent = false, creer("Frame", {Name = "Choix", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = c}, {coin(0.05)})
	creer("Frame", {Size = UDim2.fromScale(1, 0.42), BackgroundColor3 = h.bord, BorderSizePixel = 0, ZIndex = 5, Parent = c},
		{coin(0.1), creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(0.7, 1)})})
	-- socle de pierre et rune
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.29), Size = UDim2.fromScale(0.74, 0.06), BackgroundColor3 = Color3.fromRGB(96, 88, 90),
		ZIndex = 5, Parent = c}, {coin(0.5), trait(Color3.fromRGB(40, 32, 34), 2), UI.degrade(Color3.fromRGB(180, 170, 170), Color3.fromRGB(70, 62, 64))})
	local icone = RunesModeles.icone(c, h.rune, {Detail = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.29, 0.29),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 6})
	local dessin = icone:FindFirstChild("Dessin")
	if dessin and dessin:IsA("ImageLabel") then
		dessin.ImageRectSize = Vector2.new(204, 168) -- sans l'étiquette de bonus du bas
		dessin.ZIndex = 6
	end
	for k, e in {{0.14, 0.06, 30}, {0.86, 0.08, 26}, {0.1, 0.2, 20}, {0.9, 0.22, 22}, {0.27, 0.02, 18}} do
		-- petite étoile à quatre branches
		local etoile = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(e[3] / 300, e[3] / 300),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, ZIndex = 6, Parent = c})
		for _, l in {Vector2.new(0.24, 1), Vector2.new(1, 0.24)} do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(l.X, l.Y), BackgroundColor3 = h.nom[1]:Lerp(h.bord, 0.3),
				BackgroundTransparency = if k % 2 == 0 then 0.3 else 0, BorderSizePixel = 0, ZIndex = 6, Parent = etoile}, {coin(0.5)})
		end
	end
	local nom = texte({Text = t.nom, Position = UDim2.fromScale(0.04, 0.315), Size = UDim2.fromScale(0.92, 0.1), Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 6, Parent = c}, 60)
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(h.nom[1], h.nom[2]), Parent = nom})
	creer("UIStroke", {Color = Color3.fromRGB(30, 14, 8), Thickness = 3, Parent = nom})
	for r, info in Runes.RARETES do
		local y, chance = 0.42 + (r - 1) * 0.083, t.chances[r]
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.075, y + 0.028), Size = UDim2.fromScale(0.042, 0.042), SizeConstraint = Enum.SizeConstraint.RelativeXX,
			Rotation = 45, BackgroundColor3 = info.couleur, BorderSizePixel = 0, ZIndex = 6, Parent = c})
		texte({Text = info.nom, Position = UDim2.fromScale(0.12, y), Size = UDim2.fromScale(0.56, 0.056), Font = Enum.Font.FredokaOne, TextColor3 = info.couleur,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = c}, 32)
		texte({Text = if chance > 0 then chance .. " %" else "—", Position = UDim2.fromScale(0.64, y), Size = UDim2.fromScale(0.3, 0.056), Font = Enum.Font.FredokaOne,
			TextColor3 = if chance > 0 then info.couleur else Color3.fromRGB(170, 160, 160), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6, Parent = c}, 32)
		local rail = creer("Frame", {Position = UDim2.fromScale(0.07, y + 0.062), Size = UDim2.fromScale(0.86, 0.013), BackgroundColor3 = Color3.fromRGB(14, 8, 8), BorderSizePixel = 0,
			ZIndex = 6, Parent = c}, {coin(0.5)})
		if chance > 0 then
			creer("Frame", {Size = UDim2.fromScale(math.max(chance / 100, 0.03), 1), BackgroundColor3 = info.couleur, BorderSizePixel = 0, ZIndex = 7, Parent = rail}, {coin(0.5)})
		end
	end
	local b = StyleNain.bouton({Name = "Payer", Text = "", Position = UDim2.fromScale(0.05, 0.84), Size = UDim2.fromScale(0.9, 0.135), ZIndex = 6, Parent = c}, VERT_PRIX, 24)
	local piece = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.07, 0.5), Size = UDim2.fromScale(0.72, 0.72), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = T.Or, ZIndex = 8, Parent = b}, {coin(0.5), trait(T.OrFonce, 2), UI.degrade(Color3.fromRGB(255, 240, 160), Color3.fromRGB(220, 150, 30)),
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.5), Size = UDim2.fromScale(0.12, 0.5), Rotation = 30,
			BackgroundColor3 = T.OrFonce, BorderSizePixel = 0, ZIndex = 9}, {coin(0.5)}),
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.6, 0.5), Size = UDim2.fromScale(0.12, 0.5), Rotation = 30,
			BackgroundColor3 = T.OrFonce, BorderSizePixel = 0, ZIndex = 9}, {coin(0.5)})})
	local montant = texte({Name = "Prix", Position = UDim2.fromScale(0.3, 0.14), Size = UDim2.fromScale(0.64, 0.72), Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.fromRGB(255, 246, 220),
		ZIndex = 8, Parent = b}, 50)
	creer("UIStroke", {Color = Color3.fromRGB(24, 14, 8), Thickness = 2.5, Parent = montant})
	offres[i] = {bouton = b, contour = contour, prix = montant, piece = piece}
	b.Activated:Connect(function()
		lancer(i)
	end)
end

-- tours gratuits achetés en boutique (16/12) : le tirage ne coûte rien tant qu'il en reste
local function toursDe(i: number): number
	local tours = etat and etat.tours
	return if tours then tonumber(tours[i]) or 0 else 0
end

local function prixTirage(i: number): number
	return if (i == 1 and etat and etat.offerte) or toursDe(i) > 0 then 0 else Runes.TIRAGES[i].prix
end

local function majTirages()
	for i, o in offres do
		local p = prixTirage(i)
		o.contour.Enabled = i == dernier
		o.piece.Visible = p > 0
		o.prix.Text = if p > 0 then UI.milliers(p) elseif i == 1 and etat and etat.offerte then "OFFERTE" else string.format("GRATUIT ×%d", toursDe(i))
		o.prix.Position = UDim2.fromScale(if p > 0 then 0.3 else 0.06, 0.14)
		o.prix.Size = UDim2.fromScale(if p > 0 then 0.64 else 0.88, 0.72)
		o.bouton.BackgroundColor3 = if pieces >= p then VERT_PRIX else T.Inactif
		o.prix.TextTransparency = if pieces >= p then 0 else 0.3
	end
end

local function ouvrirTirages()
	if etat and etat.offerte then dernier = 1 end
	majTirages()
	pMessage.TextColor3 = T.Parchemin
	pMessage.Text = "Plus le tirage est cher, plus tu as de chances d'avoir une rune rare."
	P.ouvrir()
	if Manette.active() then GuiService.SelectedObject = offres[dernier].bouton end
end

-- ================= Fenêtre « Choisir une rune » (sans hasard) =================
local A = StyleNain.fenetre(gui, {nom = "ChoisirRune", titre = "Choisir une rune", couleur = VIOLET, taille = Vector2.new(0.9, 0.86), max = Vector2.new(1240, 720)})
local rayonnage = creer("ScrollingFrame", {Position = UDim2.fromScale(0.02, 0.04), Size = UDim2.fromScale(0.96, 0.92), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 8, ScrollBarImageColor3 = T.OrFonce, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = A.contenu},
	{creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 8)})})
creer("UIGridLayout", {CellSize = UDim2.new(0.25, -10, 0, 260), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = rayonnage},
	{creer("UIAspectRatioConstraint", {AspectRatio = 0.8})})
local rayonTable = "" -- première rune offerte ou non : les prix affichés en dépendent
local acheter: (string) -> ()

local function ouvrirChoix()
	local e = etat
	if not e then return end
	A.ouvrir()
	local signature = tostring(e.offerte)
	if rayonTable == signature then return end
	rayonTable = signature
	for _, c in rayonnage:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	for r, info in Runes.RARETES do
		for i, p in Runes.POUVOIRS do
			do
				local cle = Runes.cle(p.id, r)
				local c = creer("Frame", {BackgroundColor3 = T.Carte, LayoutOrder = r * 10 + i, ZIndex = 5, Parent = rayonnage}, {coin(0.08)})
				UI.rarete(c, info.couleur, r + 1)
				RunesModeles.icone(c, cle, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.01), Size = UDim2.fromScale(0.94, 0.94),
					SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 5})
				local b = StyleNain.bouton({Text = if e.offerte and r == 1 then "Offerte" else UI.milliers(Runes.PRIX_FIXES[r]), Position = UDim2.fromScale(0.08, 0.79), Size = UDim2.fromScale(0.84, 0.17), ZIndex = 6, Parent = c},
					Color3.fromRGB(64, 150, 72), 38)
				b.Activated:Connect(function()
					acheter(cle)
				end)
				task.wait()
				if rayonTable ~= signature or not c.Parent then return end
			end
		end
	end
end

-- ================= Mise à jour de l'écran =================
local melange = false -- l'étape « Mélange ! » est validée
local etape = "pret" -- pret · attente · melange · choix

local function majPlaces()
	local e = etat
	if not e then return end
	local portees: {string} = {}
	for _, p in Runes.POUVOIRS do
		local cle = Runes.clePortee(p.id, e.portees[p.id])
		if cle then table.insert(portees, cle) end
	end
	for i, place in places do
		local signature = portees[i] or "libre"
		if place.signature ~= signature then
			place.signature = signature
			local ancien = place.bouton:FindFirstChild("Contenu")
			if ancien then ancien:Destroy() end
			local c = creer("Frame", {Name = "Contenu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = place.bouton})
			place.contour.Enabled = portees[i] ~= nil
			if portees[i] then
				place.contour.Color = (select(3, infos(portees[i])))
				RunesModeles.icone(c, portees[i], {Size = UDim2.fromScale(1, 1)})
				UI.pop(place.bouton, 0.7)
			else
				pointilles(c)
			end
		end
	end
	local n = 0
	for _, q in e.reserve do
		n += q
	end
	n += #portees
	badge.Text, badge.Visible = tostring(n), n > 0
end

local function majEcran()
	local calme = not occupe
	sQuitter.Visible, sCoin.Visible = calme, calme
	sPrincipal.Visible = etape == "pret" or etape == "melange"
	bPasser.Visible = occupe and etat ~= nil and etat.tirages > 1 and (etape == "attente" or etape == "melange")
	if etape == "melange" then
		principal.definir("MÉLANGE !", Color3.fromRGB(130, 78, 210), true)
	elseif etat and etat.restreint then
		principal.definir("CHOISIR UNE RUNE", Color3.fromRGB(130, 78, 210), true)
	else
		principal.definir(if etat and etat.offerte then "TIRER UNE RUNE · OFFERTE" else "TIRER UNE RUNE", T.Vert, true)
	end
	majPlaces()
end

local function montrerFiche(cle: string)
	local pouvoir, rarete, couleur, effet = infos(cle)
	ficheNom.Text = NOMS[pouvoir]
	ficheRarete.Text, ficheRarete.TextColor3 = Runes.RARETES[rarete].nom, couleur
	ficheEffet.Text = effet
	ficheTrait.Color = couleur
	dire("")
	fiche.Visible = true
	UI.pop(fiche, 0.8)
	if rarete >= 3 then UI.gerbe(hud, couleur, 10 + rarete * 4, Vector2.new(0.5, 0.45)) end
end

-- ================= Tirage =================
local function attendreChoix(S: any): number?
	local choix: number? = nil
	local liens: {RBXScriptConnection} = {}
	for i = 1, 3 do
		zones[i].Visible = true
		zones[i].Numero.Visible = UserInputService.KeyboardEnabled
		table.insert(liens, zones[i].Activated:Connect(function()
			choix = choix or i
		end))
	end
	local TOUCHES = {[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2,
		[Enum.KeyCode.KeypadThree] = 3}
	table.insert(liens, UserInputService.InputBegan:Connect(function(input)
		choix = choix or TOUCHES[input.KeyCode]
	end))
	suivreTable()
	if Manette.active() then GuiService.SelectedObject = zones[2] end
	while not choix and scene == S do
		task.wait()
	end
	for _, l in liens do
		l:Disconnect()
	end
	GuiService.SelectedObject = nil
	cacherTable()
	return if scene == S then choix else nil
end

local function tirer(numero: number)
	local S = scene
	if not S or occupe or not etat then return end
	occupe, etape, melange = true, "attente", false
	fiche.Visible = false
	dire("Ouvre bien les yeux.")
	local r = appel("tirer", numero)
	if scene ~= S then return end
	if not r.ok then
		occupe, etape = false, "pret"
		dire(r.message or "")
		majEcran()
		return
	end
	majEcran()
	S.habiller(numero)
	S.montrer(r.runes)
	if scene ~= S then return end
	local pouvoirs: {[string]: boolean} = {}
	local double = false
	for i, cle in r.runes do
		local pouvoir, rarete, couleur = infos(cle)
		double = double or pouvoirs[pouvoir] == true
		pouvoirs[pouvoir] = true
		etiquettes[i].nom.Text = NOMS[pouvoir]
		etiquettes[i].rarete.Text, etiquettes[i].rarete.TextColor3 = Runes.RARETES[rarete].nom, couleur
		etiquettes[i].contour.Color = couleur
		etiquettes[i].cadre.Visible = true
	end
	suivreTable()
	-- le joueur regarde ses trois runes un instant, puis le mélange part tout seul (« Passer l'animation » écourte)
	dire(if double then "Deux pareilles ! Regarde bien…" else "Tes trois runes ! Regarde bien…")
	local fin = os.clock() + 2.4
	while os.clock() < fin and scene == S and S.vitesse <= 1 do
		task.wait()
	end
	if scene ~= S then return end
	GuiService.SelectedObject = nil
	cacherTable()
	etape = "attente"
	majEcran()
	dire("Suis la bonne… si tu peux.")
	S.melanger()
	if scene ~= S then return end
	etape = "choix"
	majEcran()
	dire("À toi de choisir : sous quel gobelet ?")
	local c = attendreChoix(S)
	if not c then return end
	etape = "attente"
	dire("Voyons voir…")
	local rep = appel("choisir", c)
	for _ = 1, 3 do
		if rep.ok or scene ~= S then break end
		task.wait(0.5)
		rep = appel("choisir", c)
	end
	if scene ~= S then return end
	if rep.ok then
		S.reveler(c, rep.contenu)
		if scene ~= S then return end
		montrerFiche(rep.contenu[c])
		majPlaces()
		task.wait(0.9)
		if scene ~= S then return end
		S.devoiler(c, rep.contenu)
		if scene ~= S then return end
	else
		dire(rep.message or "")
		S.ranger()
	end
	occupe, etape = false, "pret"
	majEcran()
	if Manette.active() then GuiService.SelectedObject = principal.bouton end
end

function acheter(cle: string)
	local r = appel("acheter", cle)
	if not r.ok then
		UI.secouer(A.cadre, 5)
		dire(r.message or "")
		return
	end
	A.fermerFenetre()
	UI.jouer("recompense")
	montrerFiche(r.rune)
	majEcran()
end

-- ================= Entrer, sortir =================
local controles: any = nil
local function lireControles(): any
	if not controles then
		local module = joueur:FindFirstChild("PlayerScripts") and joueur.PlayerScripts:FindFirstChild("PlayerModule")
		if module then
			local ok, res = pcall(function() return (require(module) :: any):GetControls() end)
			if ok then controles = res end
		end
	end
	return controles
end

local caches: {ScreenGui} = {}
local coeur: {[number]: boolean} = {}
local transition = false
local liens: {RBXScriptConnection} = {}

local function masquerJeu()
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g ~= gui and g ~= guiVoile and g.Name ~= "DialoguePNJ" then
			g.Enabled = false
			table.insert(caches, g)
		end
	end
	for i, ty in INTERFACES do
		local ok, actif = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, ty)
		if ok then
			coeur[i] = actif
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, false)
		end
	end
	ProximityPromptService.Enabled = false
	local c = lireControles()
	if c then pcall(function() c:Disable() end) end
	joueur:SetAttribute("Cinematique", true)
end

local function rendreJeu()
	for _, g in caches do
		if g.Parent then g.Enabled = true end
	end
	table.clear(caches)
	for i, ty in INTERFACES do
		if coeur[i] ~= nil then pcall(StarterGui.SetCoreGuiEnabled, StarterGui, ty, coeur[i]) end
	end
	ProximityPromptService.Enabled = true
	if controles then pcall(function() controles:Enable() end) end
	joueur:SetAttribute("Cinematique", nil)
end

local function sortir()
	local S = scene
	if not S or transition then return end
	transition = true
	fondu(true)
	for _, f in {F, C, A, P} do
		f.fermerFenetre()
	end
	scene = nil
	for _, l in liens do
		l:Disconnect()
	end
	table.clear(liens)
	cacherTable()
	fiche.Visible = false
	gui.Enabled = false
	occupe, etape = false, "pret"
	S.fermer()
	Curseur.liberer(CLE, false)
	Manette.fermee(CLE)
	rendreJeu()
	transition = false
	fondu(false)
end

local function quitter()
	if not occupe then sortir() end
end

local function entrer()
	if scene or transition then return end
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	if not humain or humain.Health <= 0 then return end
	transition = true
	Curseur.liberer(CLE, true)
	fondu(true)
	task.wait(0.12) -- la bulle du dialogue finit de disparaître
	masquerJeu()
	local ok, s = pcall(CinematiqueRunes.ouvrir)
	if not ok then
		warn("[Runes] cabinet impossible à ouvrir : " .. tostring(s))
		rendreJeu()
		Curseur.liberer(CLE, false)
		transition = false
		fondu(false)
		return
	end
	scene = s
	placerBas()
	etape, occupe = "pret", false
	dire(if etat and etat.restreint then "Ici, pas de hasard : choisis la rune que tu veux." elseif etat and etat.offerte then "La première est pour moi. Tire !" else "")
	majEcran()
	gui.Enabled = true
	Manette.ouverte(CLE, sPrincipal, quitter)
	table.insert(liens, RunService.RenderStepped:Connect(suivreTable))
	table.insert(liens, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placerBas))
	table.insert(liens, humain.Died:Connect(sortir))
	table.insert(liens, joueur.CharacterRemoving:Connect(sortir))
	transition = false
	if humain.Health <= 0 then -- mort pendant le fondu
		sortir()
		return
	end
	-- quelques images sous le voile : la caméra et l'éclairage d'appoint du cabinet sont en place (CinematiqueRunes)
	local debut, images = os.clock(), 0
	repeat
		RunService.RenderStepped:Wait()
		images += 1
	until (images >= 6 and os.clock() - debut >= 0.15) or os.clock() - debut >= 0.5 or scene ~= s
	fondu(false)
end

function lancer(numero: number)
	if occupe or transition or not scene or not P.estOuverte() then return end
	local manque = prixTirage(numero) - pieces
	if manque > 0 then
		pMessage.TextColor3 = Color3.fromHex("ffc59a")
		pMessage.Text = string.format("Il te manque %s pièces. Va vendre ton sac à Gaspard.", UI.milliers(manque))
		UI.secouer(offres[numero].bouton, 5)
		return
	end
	dernier = numero
	P.fermerFenetre()
	UI.jouer("clic")
	local ok, erreur = pcall(tirer, numero)
	if not ok then -- le joueur ne reste jamais coincé devant la table
		warn("[Runes] tirage interrompu : " .. tostring(erreur))
		occupe, etape = false, "pret"
		cacherTable()
		if scene then
			scene.ranger()
			majEcran()
		end
	end
end

local function actionPrincipale()
	if transition or not scene then return end
	if etape == "melange" then
		melange = true
		UI.jouer("clic")
	elseif etape == "pret" then
		if etat and etat.restreint then ouvrirChoix() else ouvrirTirages() end
	end
end

local function ouvrirMesRunes()
	if occupe then return end
	F.ouvrir()
	task.spawn(majFenetre)
end

principal.bouton.Activated:Connect(actionPrincipale)
bQuitter.Activated:Connect(quitter)
bChances.Activated:Connect(function()
	if not occupe then C.ouvrir() end
end)
bRunes.Activated:Connect(ouvrirMesRunes)
for _, p in places do
	p.bouton.Activated:Connect(ouvrirMesRunes)
end
bPasser.Activated:Connect(function()
	if scene and occupe then
		scene.vitesse = 12
		melange = true
		UI.jouer("passer")
	end
end)
UserInputService.InputBegan:Connect(function(input, traite)
	if traite or not scene then return end
	if P.estOuverte() then -- 1 à 4 : choisir directement son tirage
		local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if offres[n] then lancer(n) end
		return
	end
	if F.estOuverte() or C.estOuverte() or A.estOuverte() then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.E then
		actionPrincipale()
	end
end)

local enAttente = false
local function agir(nom: string, valeur: any)
	if enAttente then return end
	enAttente = true
	local r = appel(nom, valeur)
	enAttente = false
	if not r.ok then
		UI.secouer(F.cadre, 5)
		dEffet.Text = r.message or ""
		return
	end
	if nom == "toutFusionner" then
		choisie = baseDe(r.rune) or choisie
		UI.celebrer(detail, (select(3, infos(r.rune))))
		UI.jouer("recompense")
	else
		UI.jouer("metal")
	end
	majEcran()
	majFenetre()
end
dPorter.Activated:Connect(function()
	local cle = choisie
	if not (cle and etat) then return end
	local version, _, porte = versionDe(etat, cle)
	if porte then
		agir("retirer", (infos(version)))
	else
		agir("equiper", version)
	end
end)
bFusion.Activated:Connect(function()
	if bFusion.Active then agir("toutFusionner", nil) end
end)

-- ================= Dialogue =================
local REPLIQUES = {
	"Approche, mineur ! Les pierres ont une voix, et moi, j'ai l'oreille fine.",
	"Te voilà ! Les pierres parlaient justement de toi.",
	"Trois gobelets, trois runes. Tu tentes ?",
}
local function phraseChances(e: Etat): string
	if e.restreint then return "Ici, pas de hasard : tu choisis ta rune et tu la paies." end
	return "Ça dépend du tirage que tu paies : plus il est cher, plus les belles runes sont fréquentes. Je te montre tout avant."
end

evOuvrir.OnClientEvent:Connect(function(nouvel: any, position: any)
	if type(nouvel) ~= "table" or typeof(position) ~= "Vector3" or scene or transition or DialoguePNJ.estOuvert() then return end
	etat = nouvel
	local pointRunes = workspace:FindFirstChild("InteractionRunes")
	local invite = pointRunes and pointRunes:FindFirstChildOfClass("ProximityPrompt")
	DialoguePNJ.ouvrir({service = "Runes", nom = "Balthazar", role = "Maître des runes", repliques = REPLIQUES, position = position, invite = invite,
		choix = function()
			local e = etat :: Etat
			local voir = {texte = "Montre-moi tes runes", detail = if e.offerte then "La première est offerte" else nil, ferme = true, agir = function()
				entrer()
				return nil
			end}
			return {
				voir,
				{texte = "C'est quoi, une rune ?", agir = function()
					return "Une pierre qui te rend plus fort : plus de Force, de meilleures ventes, de la chance ou un plus grand sac. Tu en équipes une seule, dans ton sac."
				end},
				{texte = "Quelles sont mes chances ?", agir = function()
					return phraseChances(e)
				end},
				{texte = "Une autre fois", rien = true, ferme = true},
			}
		end})
end)

-- ================= Annonce d'une rune précieuse et pièces =================
local toast = UI.toast(gui)
evAnnonce.OnClientEvent:Connect(function(nom: any, cle: any)
	local _, rarete = Runes.lire(cle)
	if type(nom) ~= "string" or not rarete then return end
	toast(string.format(if rarete >= 5 then "%s a trouvé une rune Divine !" else "%s a trouvé une rune Légendaire !", nom), true, "gemme")
end)

task.spawn(function()
	local stats = joueur:WaitForChild("leaderstats", 60)
	local v = stats and stats:WaitForChild("Pièces", 60)
	if not (v and v:IsA("IntValue")) then return end
	pieces = v.Value
	majBourse(pieces, true)
	v.Changed:Connect(function(n)
		pieces = n
		majBourse(n)
		if P.estOuverte() then majTirages() end
	end)
end)
