-- Tutoriel guidé · SCRIPT CLIENT (refonte du 08/12 ; étapes et minerais : Partage › TutoParcours ; progression validée
-- et sauvegardée par le serveur : ParcoursTuto.lua ; scène d'accueil : Partage › Guide « tutoIntro »)
-- Premier parcours d'un nouveau joueur, sans rien d'autre à apprendre :
--   accueil de Margot (première pioche) · 1 wagonnet de la gare · 2 tunnel privé n° 1 · 3 les 7 minerais, un à droite,
--   un à gauche · 4 sortie du tunnel · 5 wagonnet du quai · 6 Brom forge l'Épée de charbon · 7 l'équiper · 8 vendre à Gaspard.
-- L'étape vient du serveur (attribut « TutoEtape ») : le client ne fait qu'afficher. La sous-étape affichée dépend du
-- lieu (village, caverne, mine privée) : mort, détour ou reconnexion ne cassent rien, les flèches suivent.
-- Guidage : carte d'objectif en haut de l'écran (portrait du nain, étape, consigne adaptée au clavier / tactile / manette,
-- barre de progression), chevrons dorés qui coulent au sol jusqu'à la cible (PathfindingService, sinon ligne droite),
-- balise lumineuse, flèche au bord de l'écran quand la cible est hors champ, et pour les cibles à repérer (tunnel n° 1,
-- minerai visé, wagonnet du quai) un contour orange avec un point d'exclamation qui rebondit.
-- Dans les fenêtres (forge, sac, comptoir), le focus (module Focus) est posé par Forge.client, Sac.client et
-- Marchand.client. À la fin : bannière « TUTORIEL TERMINÉ ! » (banniereFin), puis plus aucun guidage.
-- Attributs locaux : « TutoActif » (vrai pendant le tuto ; Guide.client remplace alors « bienvenue » par « tutoIntro »
-- et tait la scène du 1er minerai), « TutoDecide » (posé dès que le choix est fait), « GuideDemande » (scène à jouer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Focus = require(script.Parent:WaitForChild("Focus"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local TutoParcours = require(Partage:WaitForChild("TutoParcours"))
local T = UI.T

local joueur = Players.LocalPlayer
local OR = T.Or
local ORANGE = Color3.fromRGB(255, 150, 40)
local ENCRE = Color3.fromRGB(18, 10, 6)
local JAUNE = Color3.fromRGB(255, 226, 40)
local CREME = Color3.fromRGB(255, 250, 215)
local NB_MINERAIS = #TutoParcours.MINERAIS

-- ================= Lecture de l'état =================
local function vus(): {[string]: boolean}
	local r = {}
	local a = joueur:GetAttribute("GuideVu")
	if type(a) == "string" then
		for cle in string.gmatch(a, "[^,]+") do
			r[cle] = true
		end
	end
	return r
end

local function etapeServeur(): string
	local e = joueur:GetAttribute("TutoEtape")
	return if type(e) == "string" then e else TutoParcours.AUCUN
end

local function masque(): number
	return tonumber(joueur:GetAttribute("TutoMinerais")) or 0
end

local function racine(): BasePart?
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- village, caverne (grande mine sous la montagne), mine (mine privée), grotte (expédition)
local function lieu(): string
	local r = racine()
	if not r then return "village" end
	return TutoParcours.lieu(r.Position)
end

local function tactile(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
local function manette(): boolean
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.Gamepad1 or t == Enum.UserInputType.Gamepad2
end
local function toucheAction(): string
	return if tactile() then "touche le bouton qui apparaît" elseif manette() then "appuie sur X" else "appuie sur E"
end

local function piocheEnMain(): boolean
	local perso = joueur.Character
	if not perso then return false end
	for _, t in perso:GetChildren() do
		if t:IsA("Tool") and t:GetAttribute("PiocheId") then return true end
	end
	return false
end

local function cible(nom: string): Vector3?
	local dossier = ReplicatedStorage:FindFirstChild("TutoCibles")
	local v = dossier and dossier:GetAttribute(nom)
	return if typeof(v) == "Vector3" then v else nil
end

-- ================= Étapes affichées =================
type Etape = {id: string, numero: number, pnj: string, titre: string}
local ETAPES: {Etape} = {
	{id = "wagon", numero = 1, pnj = "Taverne", titre = "Prends le wagonnet"},
	{id = "tunnel", numero = 2, pnj = "Taverne", titre = "Entre dans le tunnel n° 1"},
	{id = "minerais", numero = 3, pnj = "Vente", titre = "Mine les 7 minerais"},
	{id = "sortie", numero = 4, pnj = "Taverne", titre = "Sors du tunnel"},
	{id = "remonter", numero = 5, pnj = "Taverne", titre = "Remonte en wagonnet"},
	{id = "forge", numero = 6, pnj = "Forge", titre = "Forge ton épée chez Brom"},
	{id = "equiper", numero = 7, pnj = "Forge", titre = "Équipe ton épée"},
	{id = "vente", numero = 8, pnj = "Vente", titre = "Vends tes minerais"},
}
local NB_ETAPES = #ETAPES
local PAR_ID: {[string]: Etape} = {}
for _, e in ETAPES do
	PAR_ID[e.id] = e
end

-- Sous-étape à afficher : étape du serveur + lieu du joueur (nil = rien à guider : scène d'accueil, expédition)
local function etapeVoulue(): string?
	local srv = etapeServeur()
	local l = lieu()
	if l == "grotte" or srv == "intro" then return nil end
	if srv == "minage" then
		if l == "mine" then return "minerais" end
		if l == "caverne" then return "tunnel" end
		return "wagon"
	end
	if srv == "retour" or srv == "forge" or srv == "equiper" or srv == "vente" then
		-- encore sous terre : d'abord la sortie du tunnel, puis le wagonnet du quai
		if l == "mine" then return "sortie" end
		if l == "caverne" then return "remonter" end
		if srv == "retour" then return "remonter" end -- arrivé au village : le serveur passe à la forge
		return srv
	end
	return nil
end

-- ================= Objets à mettre en évidence =================
local monId = joueur.UserId

-- Minerai du tuto à miner maintenant (le plus à droite qui reste), s'il est chargé
local function mineraiVise(): BasePart?
	local index = TutoParcours.prochain(masque())
	if not index then return nil end
	for _, o in CollectionService:GetTagged("Minerai") do
		if o:IsA("BasePart") and o:GetAttribute("TutoIndex") == index and o:GetAttribute("Proprietaire") == monId
			and o:IsDescendantOf(workspace) then
			return o
		end
	end
	return nil
end

local function cercleTunnel(numero: number): Instance?
	for _, m in CollectionService:GetTagged("CercleTunnel") do
		if m:GetAttribute("Numero") == numero and m:IsDescendantOf(workspace) then return m end
	end
	return nil
end

-- Wagonnet du quai (bas de la caverne) qui remonte au village
local function wagonQuai(): Instance?
	local carte = workspace:FindFirstChild("Carte")
	local mine = carte and carte:FindFirstChild("Mine")
	local caverne = mine and mine:FindFirstChild("Caverne")
	if not caverne then return nil end
	for _, d in caverne:GetDescendants() do
		if d:IsA("Seat") and d.Name == "SiegeWagon" and d.Parent and d.Parent:GetAttribute("WagonRetour") then
			return d.Parent
		end
	end
	return nil
end

-- Wagonnet de la gare du village (premier trajet vers la mine) : même contour + « ! » que celui du quai (08/12)
local function wagonGare(): Instance?
	local carte = workspace:FindFirstChild("Carte")
	local mine = carte and carte:FindFirstChild("Mine")
	local gare = mine and mine:FindFirstChild("Gare")
	if not gare then return nil end
	for _, d in gare:GetDescendants() do
		if d:IsA("Seat") and d.Name == "SiegeWagon" and d.Parent then
			return d:FindFirstAncestor("Wagonnet") or d.Parent
		end
	end
	return nil
end

-- Cible de l'étape : position, nom affiché, objet à entourer (contour orange + « ! »)
local function cibleEtape(id: string): (Vector3?, string?, Instance?)
	local r = racine()
	if id == "wagon" then
		return cible("Gare") or Vector3.new(0, 3, -110), "WAGONNET", wagonGare()
	elseif id == "tunnel" then
		local c = cible("TunnelNumero1")
		if not c then
			-- repli : le cercle de tunnel le plus proche
			local d = math.huge
			for i = 1, 6 do
				local t = cible("Tunnel" .. i)
				if t and r and (t - r.Position).Magnitude < d then
					c, d = t, (t - r.Position).Magnitude
				end
			end
		end
		return c, "TUNNEL N° 1", cercleTunnel(1)
	elseif id == "minerais" then
		local o = mineraiVise()
		if not o then return nil, nil, nil end
		-- point au sol devant le minerai : case d'air devant lui (mur, sol ou paroi du fond), posée par le serveur
		local modele = if o.Parent and o.Parent:IsA("Model") then o.Parent else o -- tout le rocher est entouré
		local devant = o:GetAttribute("TutoDevant")
		return if typeof(devant) == "Vector3" then devant - Vector3.new(0, 1, 0) else o.Position, "MINERAI", modele
	elseif id == "sortie" then
		local dossier = workspace:FindFirstChild("MinesPrivees")
		local mine = dossier and dossier:FindFirstChild("MinePrivee_" .. monId)
		local cercle = mine and mine:FindFirstChild("CercleRetour")
		local c = cercle and cercle:GetAttribute("Centre")
		return if typeof(c) == "Vector3" then c else nil, "SORTIE", nil
	elseif id == "remonter" then
		local wagon = wagonQuai()
		return cible("Quai") or Vector3.new(0, -58, -401), "WAGONNET", wagon
	elseif id == "forge" then
		return cible("Brom"), "BROM", nil
	elseif id == "vente" then
		return cible("Gaspard"), "GASPARD", nil
	end
	return nil, nil, nil -- « equiper » : tout se passe dans le sac (focus de Sac.client)
end

-- consigne de l'étape (et progression 0..1 éventuelle)
local function consigne(id: string): (string, number?, string?)
	local action = toucheAction()
	if id == "wagon" then
		return "Suis les flèches dorées jusqu'à la gare, puis " .. action .. " près du wagonnet pour descendre à la mine.", nil, nil
	elseif id == "tunnel" then
		return "Suis les flèches jusqu'au tunnel privé n° 1 entouré en orange, et marche dans son cercle lumineux.", nil, nil
	elseif id == "minerais" then
		local n = math.min(TutoParcours.nombreMines(masque()), NB_MINERAIS)
		local txt
		if not piocheEnMain() then
			txt = if tactile() then "Touche ta pioche en bas de l'écran pour la prendre en main."
				elseif manette() then "Prends ta pioche en main avec LB / RB."
				else "Prends ta pioche en main : touche " .. tostring(joueur:GetAttribute("TouchePioche") or 1) .. "."
		elseif n == 0 then
			txt = if tactile() then "Descends jusqu'au minerai entouré en orange, vise-le et touche l'écran pour frapper."
				elseif manette() then "Descends jusqu'au minerai entouré en orange, vise-le et appuie sur R2 pour frapper."
				else "Descends jusqu'au minerai entouré en orange, vise-le et clique pour frapper."
		else
			txt = "Bien joué, il est dans ton sac ! Mine maintenant le minerai suivant, entouré en orange."
		end
		return txt, n / NB_MINERAIS, n .. " / " .. NB_MINERAIS .. " minerais"
	elseif id == "sortie" then
		local bravo = etapeServeur() == "retour"
		if joueur:GetAttribute("ProfondeurMine") then
			return if bravo then "Bravo, tes 7 minerais sont dans ton sac ! Touche « Remonter », puis suis les flèches jusqu'au cercle « Sortie »."
				else "Touche « Remonter », puis suis les flèches jusqu'au cercle « Sortie ».", nil, nil
		end
		return if bravo then "Bravo, tes 7 minerais sont dans ton sac ! Suis les flèches jusqu'au cercle « Sortie »."
			else "Suis les flèches jusqu'au cercle « Sortie ».", nil, nil
	elseif id == "remonter" then
		return "Monte dans le wagonnet entouré en orange (" .. action .. ") pour remonter au village.", nil, nil
	elseif id == "forge" then
		return "Va voir Brom le forgeron et " .. action .. " : il va forger ta première épée avec ton charbon.", nil, nil
	elseif id == "equiper" then
		return if tactile() then "Touche ton sac et équipe ta nouvelle Épée de charbon."
			elseif manette() then "Ouvre ton sac (croix droite) et équipe ta nouvelle Épée de charbon."
			else "Ouvre ton sac (touche B) et équipe ta nouvelle Épée de charbon.", nil, nil
	elseif id == "vente" then
		return "Va voir Gaspard le marchand et " .. action .. " pour vendre tes minerais.", nil, nil
	end
	return "", nil, nil
end

-- ================= Interface : carte d'objectif =================
local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end

local gui = Instance.new("ScreenGui")
gui.Name = "Tutoriel"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui:SetAttribute("TailleLibre", true) -- AdaptationTelephone : la carte gère sa taille elle-même
gui.Parent = joueur:WaitForChild("PlayerGui")

local LARGEUR, HAUTEUR = 460, 112
local carte = creer("Frame", {Name = "Carte", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 128),
	Size = UDim2.fromOffset(LARGEUR, HAUTEUR), BackgroundColor3 = Color3.fromRGB(62, 38, 22), Parent = gui},
	{coin(0.14), trait(ENCRE, 3),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 232, 205), Color3.fromRGB(130, 100, 80))})})
local echelle = creer("UIScale", {Parent = carte})
local halo = creer("UIStroke", {Color = OR, Thickness = 2, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
-- second contour doré qui respire (UIStroke unique par objet : on le pose sur un cadre intérieur)
local cadreHalo = creer("Frame", {Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1,
	Parent = carte}, {coin(0.13), halo})
TweenService:Create(halo, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Transparency = 0.9}):Play()
UI.rivet(carte, UDim2.new(0, 10, 0, 10), 0.05)
UI.rivet(carte, UDim2.new(1, -10, 0, 10), 0.05)
UI.rivet(carte, UDim2.new(0, 10, 1, -10), 0.05)
UI.rivet(carte, UDim2.new(1, -10, 1, -10), 0.05)

-- médaillon : portrait du nain qui guide l'étape
local medaillon = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -26, 0.5, 0), Size = UDim2.fromOffset(92, 92),
	BackgroundColor3 = Color3.fromRGB(30, 22, 16), ZIndex = 4, Parent = carte}, {coin(0.5), trait(Color3.fromRGB(150, 150, 158), 4)})
local vues: {[string]: ViewportFrame} = {}
local NOMS_PNJ = {Vente = "Gaspard", Outils = "Liesel", Forge = "Brom", Taverne = "Margot"}
local initiale = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = OR, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = medaillon}, 60)
local pnjAffiche: string? = nil
-- Un ViewportFrame par nain : UI.portrait y garde son clone (« Objet »). Les portraits sont pris au village, quand les nains
-- sont chargés (streaming) : dans la mine, le bon visage reste affiché au lieu d'une initiale.
local function cadrePortrait(service: string): ViewportFrame
	local cadre = vues[service]
	if not cadre then
		cadre = creer("ViewportFrame", {Name = "Portrait" .. service, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5,
			Visible = false, Parent = medaillon}, {coin(0.5)})
		vues[service] = cadre
	end
	return cadre
end
local function portraitPret(cadre: ViewportFrame): boolean
	return cadre:FindFirstChild("Objet") ~= nil
end
local function prechargerPortraits()
	for service in NOMS_PNJ do
		local cadre = cadrePortrait(service)
		if not portraitPret(cadre) then
			pcall(UI.portrait, service, cadre)
		end
	end
end
local function montrerPortrait()
	for _, cadre in vues do
		cadre.Visible = false
	end
	if not pnjAffiche then return end
	local cadre = cadrePortrait(pnjAffiche)
	if not portraitPret(cadre) then
		pcall(UI.portrait, pnjAffiche, cadre)
	end
	local ok = cadre:FindFirstChild("Objet") ~= nil or cadre:FindFirstChild("ObjetProvisoire") ~= nil
	cadre.Visible = ok
	initiale.Text = string.sub(NOMS_PNJ[pnjAffiche] or "?", 1, 1)
	initiale.Visible = not ok
end
-- pastille du numéro d'étape
local pastille = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(34, 34),
	BackgroundColor3 = Color3.fromRGB(150, 96, 30), ZIndex = 7, Parent = medaillon}, {coin(0.5), trait(ENCRE, 2),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(190, 120, 40))})})
local numero = UI.texte({Text = "1", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(60, 30, 8), Size = UDim2.fromScale(1, 1),
	ZIndex = 8, Parent = pastille}, 22)

local X0 = 78
local entete = UI.texte({Text = "TUTORIEL · ÉTAPE 1 / 7", Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 226, 150),
	Position = UDim2.fromOffset(X0, 9), Size = UDim2.new(1, -X0 - 96, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = carte}, 14)
creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Transparency = 0.2, Parent = entete})
local titre = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = OR, Position = UDim2.fromOffset(X0, 24), Size = UDim2.new(1, -X0 - 16, 0, 30),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = carte}, 28)
UI.dore(titre, 2)
local texte = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, Position = UDim2.fromOffset(X0, 55),
	Size = UDim2.new(1, -X0 - 16, 0, 34), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = carte}, 16)
creer("UIStroke", {Thickness = 1.2, Color = ENCRE, Transparency = 0.3, Parent = texte})

-- barre de progression (étapes « casse 3 minerais », « remplis ton sac »)
local barre = creer("Frame", {Position = UDim2.new(0, X0, 1, -20), Size = UDim2.new(1, -X0 - 16, 0, 12), BackgroundColor3 = Color3.fromRGB(28, 18, 12),
	ZIndex = 3, Visible = false, Parent = carte}, {coin(0.5), trait(ENCRE, 2)})
local remplissage = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = OR, ZIndex = 4, Parent = barre}, {coin(0.5),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 244, 200), Color3.fromRGB(210, 140, 40))})})
local texteBarre = UI.texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ZIndex = 5,
	Parent = barre}, 11)
creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Parent = texteBarre})

-- reflet doré qui balaie la carte toutes les 3,5 s (attire l'œil sans gêner la lecture)
local clip = creer("Frame", {Name = "Reflet", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
	Parent = carte}, {coin(0.14)})
local reflet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.3, 0.5), Size = UDim2.new(0, 70, 2, 0),
	Rotation = 20, BackgroundColor3 = Color3.fromRGB(255, 250, 225), BorderSizePixel = 0, ZIndex = 2, Parent = clip},
	{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1)})})})
task.spawn(function()
	while carte.Parent do
		reflet.Position = UDim2.fromScale(-0.3, 0.5)
		TweenService:Create(reflet, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Position = UDim2.fromScale(1.3, 0.5)}):Play()
		task.wait(3.5)
	end
end)
-- anneau doré du médaillon qui respire
local anneau = medaillon:FindFirstChildOfClass("UIStroke") :: UIStroke
TweenService:Create(anneau, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Color = OR, Thickness = 5}):Play()
local echellePastille = creer("UIScale", {Parent = pastille})

-- frise des étapes (pastilles) en haut à droite
local frise = creer("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -40, 0, 11), Size = UDim2.fromOffset(NB_ETAPES * 9 + (NB_ETAPES - 1) * 4, 9),
	BackgroundTransparency = 1, ZIndex = 3, Parent = carte}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center})})
local points: {Frame} = {}
for i = 1, NB_ETAPES do
	points[i] = creer("Frame", {LayoutOrder = i, Size = UDim2.fromOffset(9, 9), BackgroundColor3 = Color3.fromRGB(60, 44, 32), ZIndex = 3,
		Parent = frise}, {coin(0.5), trait(ENCRE, 1.5)})
end


local echelleBase = 1
local rebond = 0 -- petit « pop » à l'arrivée d'une étape (s'amortit dans la boucle d'affichage)
local function ajusterTaille()
	local cam = workspace.CurrentCamera
	local vx = if cam then cam.ViewportSize.X else 1000
	local s = math.clamp((vx - 40) / LARGEUR, 0.6, 0.78) -- 06/12 : carte plus discrète (était 1 sur PC)
	if StyleNain.estMobile() then s = math.min(s, 0.54) end -- 06/12 : plus petite sur téléphone (était 0,66)
	echelleBase = s
end

-- ================= Placement : jamais par-dessus un autre texte =================
-- Toutes les 0,5 s, on relève ce que les autres interfaces affichent en haut de l'écran (bandeau de profondeur, annonce du
-- boss, notifications…) et on pose la carte au premier endroit libre en dessous. Les branches invisibles sont ignorées.
local GuiService = game:GetService("GuiService")
local cibleY = 128
local function solide(o: GuiObject): boolean
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		local t = o :: any
		if t.Text ~= "" and t.TextTransparency < 0.9 then return true end
	elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then
		local im = o :: any
		if im.Image ~= "" and im.ImageTransparency < 0.9 then return true end
	end
	return o.BackgroundTransparency < 0.85
end
local function zonesOccupees(gauche: number, droite: number, basMax: number): {{number}}
	local zones = {}
	local cam = workspace.CurrentCamera
	local ecran = if cam then cam.ViewportSize else Vector2.new(1000, 800)
	local inset = GuiService:GetGuiInset()
	-- clipHaut / clipBas : bornes du plus proche parent qui coupe ses enfants (ClipsDescendants) ; 06/12 : sans ça, les
	-- rayons qui tournent derrière le portrait du boss (coupés par sa carte) repoussaient la carte bien trop bas
	local function visiter(o: Instance, decalage: number, clipHaut: number, clipBas: number)
		for _, enfant in o:GetChildren() do
			if enfant:IsA("GuiObject") then
				if enfant.Visible then
					local pos, taille = enfant.AbsolutePosition, enfant.AbsoluteSize
					local haut = math.max(pos.Y + decalage, clipHaut)
					local bas = math.min(pos.Y + decalage + taille.Y, clipBas)
					-- les cadres plein écran (voiles, conteneurs) ne comptent pas, leurs enfants si
					local plein = taille.X > ecran.X * 0.7 or taille.Y > ecran.Y * 0.5
					if not plein and taille.X > 4 and bas - haut > 4 and haut < basMax and bas > 0
						and pos.X < droite and pos.X + taille.X > gauche and solide(enfant) then
						table.insert(zones, {haut, bas})
					end
					if enfant.ClipsDescendants then
						visiter(enfant, decalage, haut, bas)
					else
						visiter(enfant, decalage, clipHaut, clipBas)
					end
				end
			elseif enfant:IsA("Folder") then
				visiter(enfant, decalage, clipHaut, clipBas)
			end
		end
	end
	for _, sg in joueur.PlayerGui:GetChildren() do
		if sg:IsA("ScreenGui") and sg.Enabled and sg ~= gui then
			visiter(sg, if sg.IgnoreGuiInset then 0 else inset.Y, -math.huge, math.huge)
		end
	end
	return zones
end
local function placeLibre(): number
	local cam = workspace.CurrentCamera
	local ecran = if cam then cam.ViewportSize else Vector2.new(1000, 800)
	local s = echelleBase
	local largeur = (LARGEUR + 30) * s
	local hauteur = carte.Size.Y.Offset * s
	local centre = ecran.X / 2 + 14
	local depart = if StyleNain.estMobile() then 8 else 62
	-- dans sa mine : la carte se colle juste sous le bandeau des couches (CoucheMine, en haut au centre)
	local couche = joueur.PlayerGui:FindFirstChild("CoucheMine")
	local bandeau = couche and couche:IsA("ScreenGui") and couche.Enabled and couche:FindFirstChild("Bandeau")
	if bandeau and bandeau:IsA("GuiObject") and bandeau.Visible and bandeau.AbsoluteSize.Y > 0 then
		local bas = bandeau.AbsolutePosition.Y + bandeau.AbsoluteSize.Y
		-- bandeau encore en train de descendre (il arrive par le haut) : sa place finale, pas sa place du moment
		bas = math.max(bas, (bandeau.Position :: UDim2).Y.Offset + bandeau.AbsoluteSize.Y)
		if bas > 0 then
			depart = math.max(depart, bas + 6)
		end
	end
	local basMax = ecran.Y * 0.45
	local zones = zonesOccupees(centre - largeur / 2 - 30 * s, centre + largeur / 2, basMax + hauteur)
	local y = depart
	for _ = 1, 40 do
		local bouge = false
		for _, z in zones do
			if y < z[2] and y + hauteur > z[1] then
				y = z[2] + 8
				bouge = true
			end
		end
		if not bouge then break end
	end
	return math.min(y, basMax)
end

-- ================= Interface : flèche au bord de l'écran =================
local function chevron(parent: Instance, taille: number, couleur: Color3, z: number): Frame
	local f = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(taille, taille), BackgroundTransparency = 1,
		ZIndex = z, Parent = parent})
	local l, e = taille * 0.62, taille * 0.2
	for k = -1, 1, 2 do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, k * taille * 0.2), Size = UDim2.fromOffset(l, e),
			Rotation = k * -45, BackgroundColor3 = couleur, BorderSizePixel = 0, ZIndex = z, Parent = f}, {coin(0.5), trait(ENCRE, 2)})
	end
	return f
end
local flecheBord = creer("Frame", {Name = "FlecheBord", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(70, 70),
	BackgroundColor3 = Color3.fromRGB(40, 24, 14), BackgroundTransparency = 0.25, Visible = false, Parent = gui}, {coin(0.5), trait(OR, 3)})
local flecheChevron = chevron(flecheBord, 40, OR, 2)
flecheChevron.Position = UDim2.new(0.5, 4, 0.5, 0)
local flecheDist = UI.texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(90, 18), Parent = flecheBord}, 15)
creer("UIStroke", {Thickness = 2, Color = ENCRE, Parent = flecheDist})

-- tampon central (« BIEN JOUÉ ! », « TUTORIEL TERMINÉ ! »)
local scene = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui})

-- ================= Monde : chevrons au sol, balise, surbrillance =================
local dossier = Instance.new("Folder")
dossier.Name = "TutoGuidage"
dossier.Parent = workspace

local function piece(props: {[string]: any}): BasePart
	local classe = props.Classe or "Part"
	props.Classe = nil
	local p: any = Instance.new(classe)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	for k, v in props do
		p[k] = v
	end
	p.Parent = dossier
	return p
end

local NB_CHEVRONS = 26
local ESPACE = 3.2 -- studs entre deux chevrons
local PORTEE = NB_CHEVRONS * ESPACE
local BRAS_G = CFrame.lookAt(Vector3.new(-0.55, 0, -0.1), Vector3.new(-0.55, 0, -0.1) + Vector3.new(-1.1, 0, 1.2))
local BRAS_D = CFrame.lookAt(Vector3.new(0.55, 0, -0.1), Vector3.new(0.55, 0, -0.1) + Vector3.new(1.1, 0, 1.2))
-- 08/12 : chaque chevron = 2 bras lumineux + 2 halos plus larges dessous ; une vague de lumière court vers la cible
-- (le chevron qu'elle traverse blanchit, se soulève et se cabre), les chevrons apparaissent / s'effacent en fondu.
local brasPieces: {BasePart} = {} -- coeurs (2 par chevron)
local haloPieces: {BasePart} = {} -- halos (2 par chevron)
for i = 1, NB_CHEVRONS * 2 do
	brasPieces[i] = piece({Name = "Chevron", Size = Vector3.new(0.55, 0.2, 2.2), Color = OR, Transparency = 1})
	haloPieces[i] = piece({Name = "ChevronHalo", Size = Vector3.new(1.25, 0.06, 2.9), Color = ORANGE, Transparency = 1})
end
local HALO_G = BRAS_G * CFrame.new(0, -0.08, 0)
local HALO_D = BRAS_D * CFrame.new(0, -0.08, 0)
local CACHE = CFrame.new(0, -5000, 0)

-- ondes au sol autour de la cible (PNJ, sortie) : deux disques lumineux qui s'élargissent et s'effacent
local ondesSol: {BasePart} = {}
for i = 1, 2 do
	ondesSol[i] = piece({Name = "OndeSol", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 2, 2), Color = JAUNE, Transparency = 1})
end

-- balise : colonne de lumière + flèche qui rebondit au-dessus de la cible
local colonne = piece({Name = "Colonne", Classe = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(70, 1.4, 1.4), Color = OR,
	Transparency = 1})
local ancre = piece({Name = "Ancre", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1})
local panneauCible = creer("BillboardGui", {Name = "TutoCible", Size = UDim2.fromOffset(170, 110), StudsOffset = Vector3.new(0, 7, 0),
	AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 2000, Enabled = false, Adornee = ancre, Parent = gui})
local nomCible = UI.texte({Text = "", Font = Enum.Font.Fantasy, TextColor3 = OR, Size = UDim2.new(1, 0, 0, 28), Parent = panneauCible}, 26)
UI.dore(nomCible, 2)
local distCible = UI.texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(0, 28),
	Size = UDim2.new(1, 0, 0, 18), Parent = panneauCible}, 16)
creer("UIStroke", {Thickness = 2, Color = ENCRE, Parent = distCible})
local chevronCible = chevron(panneauCible, 54, OR, 2)
chevronCible.Rotation = 90
chevronCible.Position = UDim2.new(0.5, 0, 0, 78)

-- contour orange de l'objet à repérer (tunnel n° 1, minerai visé, wagonnet du quai)
local surbrillance = Instance.new("Highlight")
surbrillance.Name = "TutoContour"
surbrillance.FillColor = ORANGE
surbrillance.OutlineColor = ORANGE
surbrillance.FillTransparency = 0.8
surbrillance.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
surbrillance.Enabled = false
surbrillance.Parent = gui

-- « ! » au-dessus de l'objet à repérer (refait le 08/12, bien plus voyant) : grosse pastille dorée avec un « ! »
-- crème qui se dandine, couronne de rayons qui tourne, deux ondes qui s'élargissent, étincelles en orbite,
-- apparition en « pop », rebond, et une lumière qui éclaire l'objet (utile dans la mine sombre).
-- Taille en studs + minimum en pixels : visible de loin comme de près.
local ancreMarqueur = piece({Name = "AncreMarqueur", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1})
local lumiereMarqueur = creer("PointLight", {Color = ORANGE, Brightness = 2.2, Range = 12, Shadows = false, Parent = ancreMarqueur})
local marqueur = creer("BillboardGui", {Name = "TutoExclamation", Size = UDim2.new(5, 50, 5, 50), AlwaysOnTop = true, LightInfluence = 0,
	MaxDistance = 800, Enabled = false, ClipsDescendants = false, Adornee = ancreMarqueur, Parent = gui})
local corpsMarqueur = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = marqueur})
local echelleMarqueur = creer("UIScale", {Parent = corpsMarqueur})
local function rond(props: {[string]: any}, enfants: {Instance}?): Frame
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position = props.Position or UDim2.fromScale(0.5, 0.5)
	props.Parent = props.Parent or corpsMarqueur
	local f = creer("Frame", props, enfants)
	coin(0.5).Parent = f
	return f
end
-- rayons (chaque barre traverse le centre : 2 rayons ; 8 barres = 16 rayons, la pastille cache le milieu)
local rayons: {Frame} = {}
for i = 1, 8 do
	rayons[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(if i % 2 == 0 then 0.95 else 1.2, 0.07), BackgroundColor3 = JAUNE, BorderSizePixel = 0,
		Parent = corpsMarqueur}, {creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(0.7, 0.35),
			NumberSequenceKeypoint.new(1, 1)})})})
end
-- halo doux et ondes
local haloMarqueur = rond({Size = UDim2.fromScale(0.9, 0.9), BackgroundColor3 = ORANGE, BackgroundTransparency = 0.5}, {
	creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.6),
		NumberSequenceKeypoint.new(1, 1)})})})
local ondesMarqueur: {{f: Frame, s: UIStroke}} = {}
for i = 1, 2 do
	local traitOnde = trait(JAUNE, 4)
	local f = rond({Size = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, {traitOnde})
	ondesMarqueur[i] = {f = f, s = traitOnde}
end
-- pastille
local pastille = rond({Size = UDim2.fromScale(0.56, 0.56), BackgroundColor3 = Color3.new(1, 1, 1)}, {
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 110)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 165, 30)), ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 90, 10))})}),
	trait(Color3.fromRGB(60, 26, 4), 4),
})
local reflet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.42, 0.1), Size = UDim2.fromScale(0.5, 0.22),
	BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, Rotation = -18, Parent = pastille}, {coin(0.5)})
local texteMarqueur = UI.texte({Text = "!", Font = Enum.Font.FredokaOne, TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.9, 0.9), TextScaled = true, Parent = pastille}, 220)
texteMarqueur:SetAttribute("PasTraduire", true)
creer("UIStroke", {Thickness = 4, Color = Color3.fromRGB(70, 28, 4), Parent = texteMarqueur})
-- étincelles en orbite
local etincelles: {Frame} = {}
for i = 1, 5 do
	etincelles[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.07, 0.07), Rotation = 45,
		BackgroundColor3 = CREME, BorderSizePixel = 0, Parent = corpsMarqueur})
end
local popMarqueur = 1 -- 0 → 1 : apparition en « pop »
local objetMarque: Instance? = nil

-- animation du « ! » (appelée à chaque image quand il est affiché)
local function animerMarqueur(dt: number, t: number)
	popMarqueur = math.min(1, popMarqueur + dt / 0.5)
	local x = popMarqueur - 1
	local pop = 1 + 2.7 * x * x * x + 1.7 * x * x -- easing « back » : grossit, dépasse un peu, revient
	local battement = 1 + 0.07 * math.max(0, math.sin(t * 6)) ^ 6 -- petit coup de cœur régulier
	echelleMarqueur.Scale = math.max(0.01, pop * battement)
	for i, r in rayons do
		r.Rotation = t * 35 + i * 22.5
		r.BackgroundTransparency = 0.15 + 0.25 * (0.5 + 0.5 * math.sin(t * 4 + i))
	end
	haloMarqueur.BackgroundTransparency = 0.45 + 0.2 * (0.5 + 0.5 * math.sin(t * 3))
	for i, o in ondesMarqueur do
		local ph = (t / 1.2 + (i - 1) * 0.5) % 1
		local d = 0.5 + 0.75 * ph
		o.f.Size = UDim2.fromScale(d, d)
		o.s.Transparency = 0.1 + 0.9 * ph
		o.s.Thickness = 5 - 3 * ph
	end
	texteMarqueur.Rotation = math.sin(t * 5) * 9 -- se dandine
	reflet.BackgroundTransparency = 0.5 + 0.2 * math.sin(t * 2)
	for i, e in etincelles do
		local a = t * 1.6 + i * (math.pi * 2 / #etincelles)
		local rr = 0.36 + 0.04 * math.sin(t * 3 + i)
		e.Position = UDim2.fromScale(0.5 + rr * math.cos(a), 0.5 + rr * math.sin(a))
		e.BackgroundTransparency = 0.6 * (0.5 + 0.5 * math.sin(t * 7 + i * 2))
		e.Rotation = 45 + t * 120
	end
	lumiereMarqueur.Brightness = 1.6 + 1.2 * (0.5 + 0.5 * math.sin(t * 3))
end

-- haut de l'objet (pour poser le « ! » au-dessus)
local function sommet(o: Instance): Vector3?
	if o:IsA("BasePart") then return o.Position + Vector3.new(0, o.Size.Y / 2, 0) end
	if o:IsA("Model") then
		local cf, taille = o:GetBoundingBox()
		return cf.Position + Vector3.new(0, taille.Y / 2, 0)
	end
	return nil
end

-- ================= Chemin =================
local chemin: {Vector3} = {}
local cheminVers: Vector3? = nil
local cheminDepuis: Vector3? = nil
local cheminCalcul = false
local dernierCalcul = 0

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Exclude
local function sol(p: Vector3): Vector3
	filtre.FilterDescendantsInstances = {dossier, joueur.Character :: any}
	local r = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), filtre)
	return if r then r.Position else p
end

local function ligneDroite(a: Vector3, b: Vector3): {Vector3}
	local pts = {}
	local d = (b - a).Magnitude
	local n = math.clamp(math.floor(d / 6), 1, 40)
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		table.insert(pts, if i == 0 or i == n then p else sol(p))
	end
	return pts
end

-- Raccourci possible entre a et b (06/12) : rien à hauteur de taille sur le trajet, et un sol continu dessous
-- (pas de trou ni de marche de plus de 3,5 studs entre deux relevés).
local function libre(a: Vector3, b: Vector3): boolean
	filtre.FilterDescendantsInstances = {dossier, joueur.Character :: any}
	local haut = Vector3.new(0, 2.6, 0)
	local dir = (b + haut) - (a + haut)
	if dir.Magnitude < 0.5 then return true end
	if workspace:Spherecast(a + haut, 1.1, dir, filtre) then return false end
	local n = math.max(1, math.floor(dir.Magnitude / 4))
	local avant = sol(a).Y
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		local y = sol(p).Y
		if math.abs(y - avant) > 3.5 then return false end
		avant = y
	end
	return true
end

-- Chemin de PathfindingService tendu comme une ficelle : depuis chaque point, on file droit vers le point le plus
-- lointain encore atteignable en ligne droite (les détours inutiles autour des rails, bancs, lanternes disparaissent).
local function simplifier(pts: {Vector3}): {Vector3}
	if #pts <= 2 then return pts end
	local res = {pts[1]}
	local i = 1
	while i < #pts do
		local j = math.min(#pts, i + 40)
		local essais = 0
		while j > i + 1 and not libre(pts[i], pts[j]) do
			j -= 1
			essais += 1
			if essais % 15 == 0 then task.wait() end -- calcul étalé sur plusieurs images (pas d'à-coup)
		end
		-- ligne droite redécoupée au sol (les chevrons suivent le relief)
		local seg = ligneDroite(pts[i], pts[j])
		for k = 2, #seg do
			table.insert(res, seg[k])
		end
		i = j
	end
	return res
end

local agent = PathfindingService:CreatePath({AgentRadius = 2.2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4})
local function recalculer(depart: Vector3, but: Vector3)
	if cheminCalcul then return end
	cheminCalcul = true
	dernierCalcul = os.clock()
	task.spawn(function()
		local ok = pcall(function()
			agent:ComputeAsync(depart, but)
		end)
		local pts = {}
		if ok and agent.Status == Enum.PathStatus.Success then
			for _, w in agent:GetWaypoints() do
				table.insert(pts, w.Position)
			end
		end
		if #pts < 2 then
			pts = ligneDroite(depart, but)
		else
			pts = simplifier(pts)
		end
		chemin, cheminVers, cheminDepuis = pts, but, depart
		cheminCalcul = false
	end)
end

-- ================= Boucle d'affichage =================
local etapeActuelle: string? = nil
local cibleActuelle: Vector3? = nil
local nomActuel: string? = nil
local objetActuel: Instance? = nil
local guidageVisible = false
local montre = true -- carte et guidage montrés (cachés pendant scènes, cinématiques, fenêtres)

-- Dès que le joueur a interagi avec l'objet marqué (invite du wagonnet, cercle du tunnel…), son « ! » et son contour
-- s'effacent ; ils réapparaissent sur l'objet suivant (ou sur le même au bout de 20 s s'il ne s'est rien passé).
local objetFait: Instance? = nil
local tFait = 0
local function interactionFaite()
	if objetActuel then
		objetFait, tFait = objetActuel, os.clock()
	end
end
ProximityPromptService.PromptTriggered:Connect(function(invite)
	local o = objetActuel
	if not o then return end
	local proche = invite:IsDescendantOf(o)
	local p = invite.Parent
	if not proche and cibleActuelle then
		local pos = if p and p:IsA("BasePart") then p.Position elseif p and p:IsA("Attachment") then p.WorldPosition else nil
		proche = pos ~= nil and (pos - (cibleActuelle :: Vector3)).Magnitude < 15
	end
	if proche then interactionFaite() end
end)
local function dejaFait(): boolean
	return objetFait ~= nil and objetFait == objetActuel and os.clock() - tFait < 20
end

local function cacherChevrons()
	for _, b in brasPieces do
		b.CFrame = CACHE
	end
	for _, b in haloPieces do
		b.CFrame = CACHE
	end
	for _, o in ondesSol do
		o.CFrame = CACHE
	end
end

local function cinematique(): boolean
	local cam = workspace.CurrentCamera
	return (cam and cam.CameraType == Enum.CameraType.Scriptable) or joueur:GetAttribute("GuideActif") == true
end

local temps = 0
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	if not gui.Enabled then return end
	-- carte : glisse vers sa place libre puis reste fixe, petit pop à chaque nouvelle étape
	local yActuel = carte.Position.Y.Offset
	local yVise = cibleY -- 06/12 : carte fixe (plus de flottement)
	carte.Position = UDim2.new(0.5, 14, 0, yActuel + (yVise - yActuel) * math.min(1, dt * 9))
	rebond = rebond * math.exp(-dt * 7)
	echelle.Scale = echelleBase * (1 - rebond) -- 0,7 → 1 en ~0,4 s
	echellePastille.Scale = 1 + 0.12 * math.max(0, math.sin(temps * 3))
	local r = racine()
	local cam = workspace.CurrentCamera
	local afficher = montre and guidageVisible and cibleActuelle ~= nil and r ~= nil and not cinematique()
	if not afficher or not r or not cam then
		cacherChevrons()
		colonne.Transparency = 1
		panneauCible.Enabled = false
		flecheBord.Visible = false
		surbrillance.Enabled = false
		marqueur.Enabled = false
		return
	end
	local but = cibleActuelle :: Vector3
	local pos = r.Position
	local dist = (but - pos).Magnitude

	-- balise
	local pulse = 0.5 + 0.5 * math.sin(temps * 3)
	colonne.CFrame = CFrame.new(but + Vector3.new(0, 34, 0)) * CFrame.Angles(0, 0, math.rad(90))
	-- colonne discrète, cachée de près (le néon éblouit quand la caméra la touche)
	colonne.Transparency = if dist < 24 then 1 else 0.86 + 0.08 * pulse
	ancre.CFrame = CFrame.new(but)
	-- objet entouré : le « ! » suffit au-dessus de lui (pas de second panneau)
	panneauCible.Enabled = dist > 6 and not (objetActuel and objetActuel.Parent)
	panneauCible.StudsOffset = Vector3.new(0, 7 + math.abs(math.sin(temps * 3.2)) * 1.2, 0)
	nomCible.Text = nomActuel or ""
	distCible.Text = math.floor(dist / 2 + 0.5) .. " m"

	-- contour orange + « ! » de l'objet à repérer (effacés dès que le joueur l'a utilisé)
	if etapeActuelle == "tunnel" and objetActuel and dist < 4.5 then
		interactionFaite() -- entré dans le cercle du tunnel
	end
	local haut = objetActuel and objetActuel.Parent and sommet(objetActuel)
	if objetActuel and haut and not dejaFait() then
		surbrillance.Adornee = objetActuel
		surbrillance.Enabled = true
		surbrillance.FillTransparency = 0.7 + 0.2 * pulse
		surbrillance.OutlineTransparency = 0.15 * pulse
		if objetMarque ~= objetActuel or not marqueur.Enabled then
			objetMarque = objetActuel
			popMarqueur = 0 -- nouvel objet : le « ! » réapparaît en « pop »
		end
		ancreMarqueur.CFrame = CFrame.new(haut + Vector3.new(0, 3.4 + math.abs(math.sin(temps * 3.2)) * 1.3, 0))
		marqueur.Enabled = true
		animerMarqueur(dt, temps)
	else
		surbrillance.Enabled = false
		marqueur.Enabled = false
	end

	-- chevrons au sol jusqu'à la cible
	local avecChemin = #chemin >= 2 and dist > 7
	if avecChemin then
		-- on repart du point du chemin le plus proche du joueur
		local debut, meilleur = 1, math.huge
		for i, p in chemin do
			local d = (p - pos).Magnitude
			if d < meilleur then debut, meilleur = i, d end
		end
		local decalage = (temps * 6) % ESPACE
		local k = 1
		local cumul = 0
		local s = decalage
		local i = debut
		local cfs, parts = {}, {}
		while k <= NB_CHEVRONS and i < #chemin do
			local a, b = chemin[i], chemin[i + 1]
			local long = (b - a).Magnitude
			if long < 0.05 then
				i += 1
			elseif s <= cumul + long then
				local t = (s - cumul) / long
				-- vague : crête qui court vers la cible
				local w = 0.5 + 0.5 * math.sin(temps * 5.5 - s * 0.55)
				local crete = w * w * w * w
				local p = a:Lerp(b, t) + Vector3.new(0, 0.3 + 0.45 * crete, 0)
				local plat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local cf = if plat.Magnitude > 0.01 then CFrame.lookAt(p, p + plat) else CFrame.new(p)
				cf *= CFrame.Angles(math.rad(14 * crete), 0, 0) -- se cabre au passage de la crête
				local fondu = math.clamp(s / 6, 0, 1) * math.clamp((PORTEE - s) / 12, 0, 1)
				local tr = 1 - fondu * (0.3 + 0.35 * w) -- 08/12 : éclairés mais pas éblouissants
				local trHalo = 1 - fondu * (0.04 + 0.2 * crete)
				local couleur = OR:Lerp(CREME, crete * 0.45)
				local b1, b2 = brasPieces[k * 2 - 1], brasPieces[k * 2]
				local h1, h2 = haloPieces[k * 2 - 1], haloPieces[k * 2]
				b1.Transparency, b2.Transparency = tr, tr
				b1.Color, b2.Color = couleur, couleur
				h1.Transparency, h2.Transparency = trHalo, trHalo
				table.insert(parts, b1)
				table.insert(cfs, cf * BRAS_G)
				table.insert(parts, b2)
				table.insert(cfs, cf * BRAS_D)
				table.insert(parts, h1)
				table.insert(cfs, cf * HALO_G)
				table.insert(parts, h2)
				table.insert(cfs, cf * HALO_D)
				k += 1
				s += ESPACE
			else
				cumul += long
				i += 1
			end
		end
		for j = k, NB_CHEVRONS do
			for _, liste in {brasPieces, haloPieces} do
				table.insert(parts, liste[j * 2 - 1])
				table.insert(cfs, CACHE)
				table.insert(parts, liste[j * 2])
				table.insert(cfs, CACHE)
			end
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	else
		cacherChevrons()
	end
	-- ondes au sol autour d'une cible sans objet entouré (PNJ, sortie du tunnel)
	if not (objetActuel and objetActuel.Parent) and dist < 90 then
		local solBut = sol(but)
		for i, o in ondesSol do
			local ph = (temps / 1.4 + (i - 1) * 0.5) % 1
			local d = 2 + 10 * ph
			o.Size = Vector3.new(0.08, d, d)
			o.CFrame = CFrame.new(solBut + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
			o.Transparency = 0.6 + 0.4 * ph
		end
	else
		for _, o in ondesSol do
			o.CFrame = CACHE
		end
	end

	-- nouveau chemin : cible changée, joueur éloigné du départ, ou toutes les 2 s
	local bouge = cheminDepuis == nil or (pos - (cheminDepuis :: Vector3)).Magnitude > 7
	if (cheminVers ~= but or (bouge and os.clock() - dernierCalcul > 0.7) or os.clock() - dernierCalcul > 2.5) then
		recalculer(pos - Vector3.new(0, 2.5, 0), but)
	end

	-- flèche au bord de l'écran
	local v, devant = cam:WorldToViewportPoint(but + Vector3.new(0, 3, 0))
	local taille = cam.ViewportSize
	local marge = 70
	local dedans = devant and v.Z > 0 and v.X > marge and v.X < taille.X - marge and v.Y > marge and v.Y < taille.Y - marge
	if dedans or dist < 10 then
		flecheBord.Visible = false
	else
		local centre = taille / 2
		local dir = Vector2.new(v.X, v.Y) - centre
		if v.Z < 0 then dir = -dir end
		if dir.Magnitude < 1 then dir = Vector2.new(0, -1) end
		dir = dir.Unit
		local ex, ey = centre.X - marge, centre.Y - 130 -- en bas : au-dessus de la barre d'objets
		local f = math.min(ex / math.max(math.abs(dir.X), 1e-3), ey / math.max(math.abs(dir.Y), 1e-3))
		local p = centre + dir * f
		-- jamais sur la carte d'objectif (en haut) ni sur la barre d'objets (en bas)
		local hautCarte = carte.AbsolutePosition.Y + carte.AbsoluteSize.Y + 50
		p = Vector2.new(p.X, math.clamp(p.Y, math.min(hautCarte, taille.Y / 2), taille.Y - 130))
		flecheBord.Position = UDim2.fromOffset(p.X, p.Y)
		flecheChevron.Rotation = math.deg(math.atan2(dir.Y, dir.X))
		-- la flèche pousse vers la cible, et sa pastille bat
		local pousse = 6 * math.abs(math.sin(temps * 4))
		flecheChevron.Position = UDim2.new(0.5, dir.X * pousse, 0.5, dir.Y * pousse)
		flecheBord.Size = UDim2.fromOffset(70 + 6 * math.max(0, math.sin(temps * 4)), 70 + 6 * math.max(0, math.sin(temps * 4)))
		flecheDist.Text = math.floor(dist / 2 + 0.5) .. " m"
		flecheBord.Visible = true
	end
end)


-- ================= Mise à jour de la carte =================
local function afficherEtape(id: string, celebrer: boolean)
	local e = PAR_ID[id]
	if not e then return end
	entete.Text = "TUTORIEL · ÉTAPE " .. e.numero .. " / " .. NB_ETAPES
	numero.Text = tostring(e.numero)
	titre.Text = StyleNain.majuscules(e.titre)
	pnjAffiche = e.pnj
	montrerPortrait()
	for i, pt in points do
		local fait = i < e.numero
		pt.BackgroundColor3 = if fait then OR elseif i == e.numero then Color3.fromRGB(255, 244, 200) else Color3.fromRGB(60, 44, 32)
		pt.Size = if i == e.numero then UDim2.fromOffset(12, 12) else UDim2.fromOffset(9, 9)
	end
	if celebrer then
		UI.jouer("recompense")
		UI.gerbe(carte, OR, 22, Vector2.new(0.12, 0.5))
		UI.tampon(scene, "BIEN JOUÉ !", 0.3, 0.12)
	else
		UI.jouer("message")
	end
	rebond = 0.3
	UI.secouer(medaillon, 5)
end

local function majTexte(id: string)
	local txt, progres, etiquette = consigne(id)
	texte.Text = txt
	barre.Visible = progres ~= nil
	if progres then
		TweenService:Create(remplissage, UI.FAST, {Size = UDim2.fromScale(math.clamp(progres, 0, 1), 1)}):Play()
		texteBarre.Text = etiquette or ""
	end
	-- carte un peu plus haute quand il y a une barre
	carte.Size = UDim2.fromOffset(LARGEUR, if progres then HAUTEUR + 10 else HAUTEUR)
end

-- ================= Fin du tutoriel =================
-- Bannière de fin (08/12) : voile sombre, rayons dorés qui tournent, ruban sombre bordé d'or qui s'écrase en place,
-- titre en grosses lettres dorées avec reflet qui balaie, sous-titre, gerbe d'étincelles. ScreenGui à part : elle
-- survit à la fermeture du guidage (arreter) et se détruit seule.
local function banniereFin()
	local g = creer("ScreenGui", {Name = "TutoFin", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 950,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = joueur:WaitForChild("PlayerGui")})
	local voileFin = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
		BorderSizePixel = 0, Parent = g}, {creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 0.05), NumberSequenceKeypoint.new(1, 0.6)}), Rotation = 90})})
	TweenService:Create(voileFin, TweenInfo.new(0.4), {BackgroundTransparency = 0.35}):Play()
	-- rayons qui tournent derrière le ruban
	local rayonsFin: {Frame} = {}
	for i = 1, 12 do
		rayonsFin[i] = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.new(0, 1400, 0, 46), BackgroundColor3 = JAUNE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = g},
			{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.75),
				NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 0.75), NumberSequenceKeypoint.new(1, 1)})})})
	end
	-- ruban
	local ruban = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0, 720, 0, 150),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = g}, {coin(0.18), trait(OR, 4),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 56, 24)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(46, 26, 12)), ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 13, 6))})})})
	local echelleRuban = creer("UIScale", {Scale = 2.2, Parent = ruban})
	-- adapte la largeur aux petits écrans
	local largeurEcran = g.AbsoluteSize.X
	if largeurEcran > 0 and largeurEcran < 780 then
		ruban.Size = UDim2.new(0, largeurEcran - 40, 0, 130)
	end
	local filet = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -16, 1, -16),
		BackgroundTransparency = 1, Parent = ruban}, {coin(0.16), trait(Color3.fromRGB(255, 214, 120), 1.5, 0.45)})
	local titreFin = UI.texte({Text = "TUTORIEL TERMINÉ !", Font = Enum.Font.LuckiestGuy, TextColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.92, 0.56), Parent = ruban}, 72)
	creer("UIStroke", {Thickness = 3.5, Color = Color3.fromRGB(50, 22, 4), Parent = titreFin})
	local refletTitre = creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 248, 190)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 205, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 130, 20))}), Parent = titreFin})
	local sousTitre = UI.texte({Text = "La mine est à toi. Bonne chance, mineur !", Font = Enum.Font.GothamBold, TextColor3 = CREME,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromScale(0.86, 0.2), TextTransparency = 1,
		Parent = ruban}, 24)
	-- reflet blanc qui balaie le ruban
	local balayage = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.2, 0.5), Size = UDim2.new(0, 90, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 2, Parent = ruban},
		{creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1)})})})
	ruban.ClipsDescendants = true -- le reflet ne sort pas du ruban
	-- entrée : le ruban s'écrase en place, puis le sous-titre apparaît
	TweenService:Create(echelleRuban, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	task.delay(0.35, function()
		UI.secouer(ruban, 8)
		UI.gerbe(voileFin, OR, 30, Vector2.new(0.5, 0.42))
		TweenService:Create(sousTitre, TweenInfo.new(0.4), {TextTransparency = 0}):Play()
		TweenService:Create(balayage, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {Position = UDim2.fromScale(1.2, 0.5)}):Play()
	end)
	local t0 = os.clock()
	local lien = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local apparition = math.clamp(t / 0.5, 0, 1)
		for i, r in rayonsFin do
			r.Rotation = t * 18 + i * 15
			r.BackgroundTransparency = 1 - apparition * (0.55 + 0.25 * math.sin(t * 3 + i))
		end
		refletTitre.Offset = Vector2.new(0, 0.12 * math.sin(t * 4))
		titreFin.Rotation = math.sin(t * 2.2) * 1.5
	end)
	-- sortie
	task.delay(4.2, function()
		local info = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		TweenService:Create(echelleRuban, info, {Scale = 0}):Play()
		TweenService:Create(voileFin, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
		for _, r in rayonsFin do
			TweenService:Create(r, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play()
		end
		task.wait(0.6)
		lien:Disconnect()
		g:Destroy()
	end)
end
-- Plus aucun guidage : carte, chevrons, balise, contours, « ! » et focus disparaissent
local fin = false
local function arreter()
	fin = true
	gui.Enabled = false
	cacherChevrons()
	surbrillance.Enabled = false
	marqueur.Enabled = false
	Focus.retirer()
	joueur:SetAttribute("TutoActif", nil)
	dossier:Destroy()
	task.delay(6, function()
		gui:Destroy()
	end)
end

local function noter(cle: string)
	local ev = ReplicatedStorage:FindFirstChild("GuideVu")
	if ev and ev:IsA("RemoteEvent") then
		ev:FireServer(cle)
	end
end

local function attendreScene(cle: string)
	-- la scène est demandée à Guide.client ; on attend qu'elle commence puis se termine (ou qu'elle soit déjà vue)
	montre = false
	cibleY = -260
	joueur:SetAttribute("GuideDemande", cle)
	local t0 = os.clock()
	while not joueur:GetAttribute("GuideActif") and os.clock() - t0 < 8 do
		task.wait(0.2)
	end
	while joueur:GetAttribute("GuideActif") do
		task.wait(0.2)
	end
end

-- ================= Démarrage =================
local function enCours(): boolean
	local e = etapeServeur()
	return e ~= TutoParcours.AUCUN and e ~= "fini"
end

task.spawn(function()
	-- le serveur publie l'étape (« aucun » hors tuto) une fois le profil chargé
	while not joueur:GetAttribute("DonneesChargees") or joueur:GetAttribute("GuideVu") == nil
		or joueur:GetAttribute("TutoEtape") == nil do
		task.wait(0.5)
	end
	task.wait(0.5)
	if not enCours() then
		joueur:SetAttribute("TutoDecide", true)
		dossier:Destroy()
		gui:Destroy()
		return
	end
	joueur:SetAttribute("TutoActif", true)
	joueur:SetAttribute("TutoDecide", true)

	-- un minerai du tuto vient d'arriver dans le sac : petit son de réussite
	local avant = TutoParcours.nombreMines(masque())
	joueur:GetAttributeChangedSignal("TutoMinerais"):Connect(function()
		local n = TutoParcours.nombreMines(masque())
		if n > avant and n < NB_MINERAIS then UI.jouer("succes", 1.2) end
		avant = n
	end)

	-- accueil de Margot (première pioche) : la scène est vue, le serveur passe au minage
	task.wait(1.5)
	if etapeServeur() == "intro" then
		if not vus().tutoIntro then
			-- cinématique d'arrivée (pont, pioche trouvée) avant que Margot ne l'accueille
			local ok, err = pcall(function()
				require(script.Parent:WaitForChild("CinematiqueArrivee")).jouer()
			end)
			if not ok then
				warn("[Tutoriel] cinématique d'arrivée :", err)
			end
			attendreScene("tutoIntro")
		end
		noter("tutoIntro")
	end
	ajusterTaille()
	gui.Enabled = true
	carte.Position = UDim2.new(0.5, 14, 0, -260)

	local dernierObjet = 0
	local dernierePlace = 0
	local dernierPortrait = 0
	prechargerPortraits()
	while not fin do
		-- fin du tuto (vente faite chez Gaspard) : célébration puis plus rien
		if etapeServeur() == TutoParcours.AUCUN then
			arreter() -- ne devrait pas arriver (le serveur ne retire pas un tuto en cours) : on s'efface sans fête
			break
		end
		if etapeServeur() == "fini" then
			guidageVisible = false
			cibleActuelle, objetActuel = nil, nil
			Focus.retirer()
			-- on laisse le comptoir se refermer avant la fête
			local t0 = os.clock()
			while Curseur.autreQue("Focus") and os.clock() - t0 < 4 do
				task.wait(0.2)
			end
			montre, cibleY = false, -260
			UI.jouer("trophee")
			banniereFin()
			task.wait(2.5)
			arreter()
			break
		end
		-- portraits pas encore pris (nains pas chargés) : on réessaie au village toutes les 3 s
		if os.clock() - dernierPortrait > 3 and lieu() == "village" then
			dernierPortrait = os.clock()
			prechargerPortraits()
			montrerPortrait()
		end
		local voulue = etapeVoulue()
		if voulue ~= etapeActuelle and not cinematique() then -- on change d'étape une fois la cinématique (wagon…) finie
			local precedente = etapeActuelle and PAR_ID[etapeActuelle]
			etapeActuelle = voulue
			if voulue then
				local e = PAR_ID[voulue]
				local celebrer = precedente ~= nil and e ~= nil and e.numero > precedente.numero
				afficherEtape(voulue, celebrer)
			end
		end
		-- cible : objets cherchés 3 fois par seconde (minerai, cercle, wagon), le reste à chaque tour
		if etapeActuelle then
			if os.clock() - dernierObjet > 0.33 then
				dernierObjet = os.clock()
				cibleActuelle, nomActuel, objetActuel = cibleEtape(etapeActuelle)
			end
			majTexte(etapeActuelle)
			guidageVisible = cibleActuelle ~= nil
		else
			cibleActuelle, objetActuel = nil, nil
			guidageVisible = false
			if lieu() == "grotte" then
				-- en expédition : rien à guider, la carte se fait discrète
				texte.Text = "Termine ton expédition, puis reprends le tutoriel au village."
				barre.Visible = false
			end
		end
		-- carte cachée pendant les scènes, cinématiques, fenêtres (forge, sac, comptoir) et le focus
		local cacher = cinematique() or Curseur.estLibre() or (etapeActuelle == nil and lieu() ~= "grotte")
		montre = not cacher
		ajusterTaille()
		if cacher then
			cibleY = -260
		elseif os.clock() - dernierePlace > 0.5 then
			dernierePlace = os.clock()
			cibleY = placeLibre()
		end
		task.wait(0.15)
	end
end)
