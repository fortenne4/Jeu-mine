-- Runes d'Ambroise · SCRIPT CLIENT (14/12/2026 ; serveur : Runes.server.lua ; règles : Partage › Runes)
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

type Etat = {offerte: boolean, restreint: boolean, portees: {[string]: number}, reserve: {[string]: number}, tirages: number}
local etat: Etat? = nil
local scene: any = nil
local occupe = false -- tirage en cours : on ne quitte pas, les boutons de coin sont cachés
local pieces = 0

local function infos(cle: string): (string, number, Color3, string)
	local pouvoir, rarete = Runes.lire(cle)
	local p, r = pouvoir or "Force", rarete or 1
	return p, r, Runes.RARETES[r].couleur, string.format(EFFETS[p], Runes.valeur(p, r))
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
creer("TextLabel", {Text = "🍀", TextScaled = true, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.62, 0.62), Parent = bChances})
local bRunes = boutonCoin("MesRunes", 82)
RunesModeles.symbole(bRunes, VIOLET, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.76, 0.76)})
local badge = texte({Name = "Nombre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.95, 0.06), Size = UDim2.fromOffset(36, 36), Font = Enum.Font.GothamBlack,
	TextColor3 = Color3.new(1, 1, 1), ZIndex = 5, Parent = bRunes}, 24)
badge.BackgroundTransparency, badge.BackgroundColor3 = 0, T.Rouge
coin(0.5).Parent = badge
trait(T.BoisSombre, 2).Parent = badge

-- bas : parole d'Ambroise et grand bouton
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
local sFiche = support("Fiche", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(640, 158))
local fiche = creer("Frame", {Name = "Carte", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NUIT, BackgroundTransparency = 0.06, Visible = false, Parent = sFiche},
	{coin(0.16)})
local ficheTrait = trait(T.Or, 3)
ficheTrait.Parent = fiche
local function ligneFiche(y: number, h: number, police: Enum.Font, couleur: Color3, taille: number): TextLabel
	return texte({Position = UDim2.fromScale(0.04, y), Size = UDim2.fromScale(0.92, h), Font = police, TextColor3 = couleur, Parent = fiche}, taille)
end
local ficheNom = ligneFiche(0.05, 0.28, Enum.Font.Fantasy, T.Parchemin, 46)
local ficheRarete = ligneFiche(0.32, 0.2, Enum.Font.GothamBlack, T.Or, 32)
local ficheEffet = ligneFiche(0.54, 0.19, Enum.Font.GothamBlack, Color3.new(1, 1, 1), 29)
local fichePlace = ligneFiche(0.76, 0.17, Enum.Font.GothamBold, T.Parchemin, 25)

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
		Font = Enum.Font.Fantasy, TextColor3 = T.Or, Parent = z}, 40)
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

-- ================= Fenêtre « Mes runes » =================
local F = StyleNain.fenetre(gui, {nom = "MesRunes", titre = "Mes runes", couleur = VIOLET, taille = Vector2.new(0.9, 0.86), max = Vector2.new(1240, 720)})
local liste = creer("ScrollingFrame", {Name = "Liste", Position = UDim2.fromScale(0.02, 0.04), Size = UDim2.fromScale(0.58, 0.92), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 8, ScrollBarImageColor3 = T.OrFonce, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
	ZIndex = 4, Parent = F.contenu}, {creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 8)})})
creer("UIGridLayout", {CellSize = UDim2.new(1 / 3, -10, 0, 200), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = liste},
	{creer("UIAspectRatioConstraint", {AspectRatio = 0.94})})
local vide = texte({Text = "Pas encore de rune. La première est offerte !", Position = UDim2.fromScale(0.06, 0.3), Size = UDim2.fromScale(0.5, 0.2), TextWrapped = true,
	Visible = false, ZIndex = 4, Parent = F.contenu}, 36)
local detail = carteLisse({Name = "Detail", Position = UDim2.fromScale(0.62, 0.04), Size = UDim2.fromScale(0.36, 0.92), ZIndex = 4, Parent = F.contenu})
local dVue = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.015), Size = UDim2.fromScale(0.41, 0.41), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundTransparency = 1, ZIndex = 5, Parent = detail})
local dNom = texte({Position = UDim2.fromScale(0.04, 0.43), Size = UDim2.fromScale(0.92, 0.1), Font = Enum.Font.Fantasy, ZIndex = 5, Parent = detail}, 46)
local dRarete = texte({Position = UDim2.fromScale(0.04, 0.53), Size = UDim2.fromScale(0.92, 0.07), Font = Enum.Font.GothamBlack, ZIndex = 5, Parent = detail}, 34)
local dEffet = texte({Position = UDim2.fromScale(0.04, 0.605), Size = UDim2.fromScale(0.92, 0.125), Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextWrapped = true, ZIndex = 5, Parent = detail}, 29)
local dPorter = StyleNain.bouton({Position = UDim2.fromScale(0.06, 0.745), Size = UDim2.fromScale(0.88, 0.11), ZIndex = 5, Text = "", Parent = detail}, Color3.fromRGB(64, 150, 72), 36)
local dFusion = StyleNain.bouton({Position = UDim2.fromScale(0.06, 0.872), Size = UDim2.fromScale(0.88, 0.11), ZIndex = 5, Text = "", Parent = detail}, Color3.fromRGB(122, 70, 190), 30)

local cartes: {[string]: {bouton: TextButton, nombre: TextLabel}} = {}
local choisie: string? = nil -- « P|Force_3 » (équipée) ou « R|Force_3 » (réserve)
local vueDetail = ""
local majFenetre: () -> ()

local function majDetail()
	local e = etat
	if not (e and choisie) then
		detail.Visible = false
		return
	end
	detail.Visible = true
	local portee, cle = string.sub(choisie, 1, 1) == "P", string.sub(choisie, 3)
	local pouvoir, rarete, couleur, effet = infos(cle)
	if vueDetail ~= cle then
		vueDetail = cle
		dVue:ClearAllChildren()
		RunesModeles.icone(dVue, cle, {Size = UDim2.fromScale(1, 1), ZIndex = 5, Detail = true})
	end
	dNom.Text, dNom.TextColor3 = NOMS[pouvoir], T.Parchemin
	dRarete.Text, dRarete.TextColor3 = Runes.RARETES[rarete].nom, couleur
	dEffet.Text = effet
	dPorter.Text = if portee then "Retirer" else "Équiper"
	dPorter.BackgroundColor3 = if portee then T.Bois else Color3.fromRGB(64, 150, 72)
	local n = e.reserve[cle] or 0
	dFusion.Visible = not portee and rarete <= Runes.FUSION_MAX
	dFusion.Active = n >= Runes.FUSION
	dFusion.BackgroundColor3 = if n >= Runes.FUSION then Color3.fromRGB(122, 70, 190) else T.Inactif
	dFusion.Text = if n >= Runes.FUSION then "Fusionner 3 runes" else string.format("Fusion : %d sur 3", n)
end

local version = 0
function majFenetre()
	local e = etat
	if not e then return end
	version += 1
	local maVersion = version
	local voulues: {{id: string, cle: string, n: number, ordre: number}} = {}
	for i, p in Runes.POUVOIRS do
		local r = e.portees[p.id]
		if r then
			table.insert(voulues, {id = "P|" .. Runes.cle(p.id, r), cle = Runes.cle(p.id, r), n = 0, ordre = i})
		end
		for rarete = 1, #Runes.RARETES do
			local cle = Runes.cle(p.id, rarete)
			local n = e.reserve[cle]
			if n and n > 0 then
				table.insert(voulues, {id = "R|" .. cle, cle = cle, n = n, ordre = 100 - rarete * 10 + i})
			end
		end
	end
	table.sort(voulues, function(a, b) return a.ordre < b.ordre end)
	local presentes: {[string]: boolean} = {}
	for _, v in voulues do
		presentes[v.id] = true
	end
	for id, c in cartes do
		if not presentes[id] then
			c.bouton:Destroy()
			cartes[id] = nil
		end
	end
	vide.Visible = #voulues == 0
	if not (choisie and presentes[choisie]) then
		choisie = if voulues[1] then voulues[1].id else nil
	end
	majDetail()
	for _, v in voulues do
		local c = cartes[v.id]
		local _, rarete, couleur = infos(v.cle)
		if not c then
			local b = creer("TextButton", {Name = v.id, Text = "", AutoButtonColor = false, BackgroundColor3 = T.Carte, ZIndex = 5, Parent = liste},
				{coin(0.1), UI.degrade(Color3.new(1, 1, 1), Color3.fromRGB(150, 130, 120))})
			UI.rarete(b, couleur, rarete + 1)
			UI.reactif(b, 1.04)
			RunesModeles.icone(b, v.cle, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.49), Size = UDim2.fromScale(0.94, 0.94),
				SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 5})
			local n = texte({AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.96, 0.03), Size = UDim2.fromScale(if v.n > 0 then 0.4 else 0.7, 0.17),
				Font = Enum.Font.GothamBlack, TextColor3 = if v.n > 0 then Color3.new(1, 1, 1) else T.Vert, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8, Parent = b}, 34)
			creer("UIStroke", {Color = Color3.fromRGB(12, 6, 18), Thickness = 2.5, Parent = n})
			c = {bouton = b, nombre = n}
			cartes[v.id] = c
			local id = v.id
			b.Activated:Connect(function()
				choisie = id
				UI.jouer("clic")
				majDetail()
			end)
			c.nombre.Text = if v.n > 0 then "×" .. v.n else "Équipée"
			c.bouton.LayoutOrder = v.ordre
			task.wait() -- une rune par image : l'ouverture reste fluide
			if version ~= maVersion then return end
		else
			c.nombre.Text = if v.n > 0 then "×" .. v.n else "Équipée"
			c.bouton.LayoutOrder = v.ordre
		end
	end
end

-- ================= Fenêtre « Mes chances » =================
local C = StyleNain.fenetre(gui, {nom = "ChancesRunes", titre = "Mes chances", couleur = Color3.fromRGB(120, 226, 140), taille = Vector2.new(0.92, 0.88), max = Vector2.new(1300, 740)})
local function cellule(parent: Instance, x: number, y: number, l: number, h: number, contenu: string, couleur: Color3, police: Enum.Font?, taille: number?): TextLabel
	return texte({Text = contenu, Position = UDim2.fromScale(x + 0.005, y + h * 0.14), Size = UDim2.fromScale(l - 0.01, h * 0.72), TextColor3 = couleur,
		Font = police or Enum.Font.GothamBlack, ZIndex = 6, Parent = parent}, taille or 31)
end
do
	local g = carteLisse({Position = UDim2.fromScale(0.015, 0.04), Size = UDim2.fromScale(0.5, 0.75), ZIndex = 4, Parent = C.contenu})
	local H = 1 / 7.4
	local L, x0 = 0.185, 0.25
	for i, t in Runes.TIRAGES do
		local x = x0 + (i - 1) * L
		creer("Frame", {Position = UDim2.fromScale(x + 0.006, 0.02), Size = UDim2.fromScale(L - 0.012, 0.96), BackgroundColor3 = t.couleur,
			BackgroundTransparency = 0.86, ZIndex = 5, Parent = g}, {coin(0.08), trait(t.couleur, 1.5, 0.5)})
		cellule(g, x, H * 0.2, L, H, t.nom, t.couleur, Enum.Font.GothamBlack)
		cellule(g, x, H * 1.1, L, H, UI.milliers(t.prix), T.Or, Enum.Font.GothamBlack)
		for r, info in Runes.RARETES do
			local c = t.chances[r]
			cellule(g, x, H * (1.2 + r), L, H, if c > 0 then c .. " %" else "–", if c > 0 then info.couleur else T.Gris, Enum.Font.GothamBlack)
		end
	end
	cellule(g, 0.01, H * 0.2, 0.23, H, "Tirage", T.Parchemin)
	cellule(g, 0.01, H * 1.1, 0.23, H, "Prix", T.Parchemin)
	for r, info in Runes.RARETES do
		cellule(g, 0.01, H * (1.2 + r), 0.23, H, info.nom, info.couleur)
	end

	local v = carteLisse({Position = UDim2.fromScale(0.525, 0.04), Size = UDim2.fromScale(0.46, 0.75), ZIndex = 4, Parent = C.contenu})
	local h = 1 / 7
	for i, p in Runes.POUVOIRS do
		local x = 0.28 + (i - 1) * 0.175
		cellule(v, x, h * 0.4, 0.175, h, p.nom, T.Or)
		for r, info in Runes.RARETES do
			cellule(v, x, h * (0.6 + r), 0.175, h, "+" .. p.valeurs[r] .. " %", info.couleur)
		end
	end
	for r, info in Runes.RARETES do
		cellule(v, 0.02, h * (0.6 + r), 0.25, h, info.nom, info.couleur)
	end
	for i, phrase in {"Chaque pouvoir a la même chance : 1 sur 4. Chaque gobelet aussi : 1 sur 3.", "3 runes identiques se fusionnent en une rune plus rare, jusqu'à Légendaire."} do
		texte({Text = phrase, Position = UDim2.fromScale(0.02, 0.81 + (i - 1) * 0.09), Size = UDim2.fromScale(0.96, 0.075), ZIndex = 5, Parent = C.contenu}, 29)
	end
end
-- ================= Fenêtre « Choisis ton tirage » =================
local P = StyleNain.fenetre(gui, {nom = "TiragesRunes", titre = "Choisis ton tirage", couleur = T.Or, taille = Vector2.new(0.92, 0.88), max = Vector2.new(1300, 740)})
local lancer: (number) -> ()
local dernier = 1 -- dernier tirage choisi : c'est lui qui est mis en avant
local offres: {{bouton: TextButton, contour: UIStroke, prix: TextLabel, piece: Frame}} = {}
local pMessage = texte({Position = UDim2.fromScale(0.03, 0.915), Size = UDim2.fromScale(0.94, 0.06), TextColor3 = T.Parchemin, ZIndex = 5, Parent = P.contenu}, 30)
local VERT_PRIX = Color3.fromRGB(64, 150, 72)

-- Habillage de la fenêtre comme la maquette : cadre doré, ruban violet, gemmes aux coins, sceau rouge
do
	local cadre = P.cadre
	for _, o in cadre:GetChildren() do
		if o:IsA("GuiObject") and o ~= P.contenu and o ~= P.fermer then o.Visible = false end
	end
	cadre.BackgroundColor3 = Color3.fromRGB(46, 28, 18)
	creer("Frame", {Name = "Dorure", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ZIndex = 3, Parent = cadre},
		{coin(0.022), trait(T.Or, 5), creer("UIStroke", {Color = Color3.fromRGB(255, 226, 140), Thickness = 1, Transparency = 0.4})})
	P.contenu.BackgroundColor3 = Color3.fromRGB(36, 22, 15)
	P.contenu.Position, P.contenu.Size = UDim2.new(0, 18, 0.062, 0), UDim2.new(1, -36, 0.938, -16)
	for _, o in P.contenu:GetChildren() do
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
	local titre = texte({Text = "Choisis ton tirage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.8),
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
	-- sceau de fermeture rouge cerclé d'or
	P.fermer.BackgroundColor3, P.fermer.TextColor3, P.fermer.Font = Color3.fromRGB(196, 34, 30), Color3.new(1, 1, 1), Enum.Font.LuckiestGuy
	P.fermer.Size, P.fermer.Position = UDim2.fromScale(0.078, 0.078), UDim2.new(1, -30, 0, 22)
	P.fermer.SizeConstraint = Enum.SizeConstraint.RelativeYY
	creer("UISizeConstraint", {MinSize = Vector2.new(34, 34), Parent = P.fermer})
	local bord = P.fermer:FindFirstChildOfClass("UIStroke")
	if bord then bord.Color = T.Or end
	-- bandeau du bas
	pMessage.Parent = creer("Frame", {Name = "Bandeau", Position = UDim2.fromScale(0.09, 0.905), Size = UDim2.fromScale(0.82, 0.075), BackgroundColor3 = Color3.fromRGB(26, 15, 10),
		ZIndex = 4, Parent = P.contenu}, {coin(0.3), trait(Color3.fromRGB(120, 80, 44), 2)})
	pMessage.Position, pMessage.Size, pMessage.Font = UDim2.fromScale(0.02, 0.12), UDim2.fromScale(0.96, 0.76), Enum.Font.FredokaOne
end

-- Les quatre tirages : rune en vitrine, nom, chances, prix (couleurs de la maquette)
local HABITS = {
	{rune = "Force_1", fond = Color3.fromRGB(58, 40, 30), bord = Color3.fromRGB(196, 140, 70), nom = {Color3.fromRGB(255, 226, 180), Color3.fromRGB(226, 128, 60)}},
	{rune = "Vente_4", fond = Color3.fromRGB(74, 34, 18), bord = Color3.fromRGB(226, 110, 40), nom = {Color3.fromRGB(255, 196, 110), Color3.fromRGB(226, 92, 24)}},
	{rune = "Chance_2", fond = Color3.fromRGB(26, 32, 52), bord = Color3.fromRGB(170, 190, 220), nom = {Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 166, 196)}},
	{rune = "Bourse_5", fond = Color3.fromRGB(56, 38, 22), bord = Color3.fromRGB(240, 186, 50), nom = {Color3.fromRGB(255, 246, 170), Color3.fromRGB(240, 170, 24)}},
}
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

local function prixTirage(i: number): number
	return if i == 1 and etat and etat.offerte then 0 else Runes.TIRAGES[i].prix
end

local function majTirages()
	for i, o in offres do
		local p = prixTirage(i)
		o.contour.Enabled = i == dernier
		o.piece.Visible = p > 0
		o.prix.Text = if p > 0 then UI.milliers(p) else "OFFERTE"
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
		local r = e.portees[p.id]
		if r then table.insert(portees, Runes.cle(p.id, r)) end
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
	fichePlace.Text = "Elle est dans ton sac : équipe-la !"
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
	if not melange then
		dire(if double then "Deux pareilles ! Dis-moi quand tu es prêt." else "Tes trois runes ! Dis-moi quand tu es prêt.")
		etape = "melange"
		majEcran()
		if Manette.active() then GuiService.SelectedObject = principal.bouton end
		while not melange and scene == S do
			task.wait()
		end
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
	task.wait(0.15) -- les lumières du cabinet s'installent sous le voile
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
	if nom == "fusionner" then
		choisie = "R|" .. r.rune
		UI.celebrer(detail, (select(3, infos(r.rune))))
		UI.jouer("recompense")
	else
		UI.jouer("metal")
	end
	majEcran()
	majFenetre()
end
dPorter.Activated:Connect(function()
	if not choisie then return end
	local portee, cle = string.sub(choisie, 1, 1) == "P", string.sub(choisie, 3)
	local pouvoir = infos(cle)
	if portee then
		choisie = "R|" .. cle
		agir("retirer", pouvoir)
	else
		choisie = "P|" .. cle
		agir("equiper", cle)
	end
end)
dFusion.Activated:Connect(function()
	if choisie and dFusion.Active then agir("fusionner", string.sub(choisie, 3)) end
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
	DialoguePNJ.ouvrir({service = "Runes", nom = "Ambroise", role = "Maître des runes", repliques = REPLIQUES, position = position, invite = invite,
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
