-- Tutoriel guidé · SCRIPT CLIENT (clés et scènes : Partage › Guide ; prime et cibles : Guide.server.lua)
-- Premier parcours d'un nouveau joueur, pas à pas, jusqu'à sa première vraie pioche :
--   1 gare et wagonnet · 2 sa mine privée (cercle d'un tunnel) · 3 dix minerais dans sa mine (ou sac plein)
--   4 retour au village · 5 vente chez Gaspard · 6 Pioche de Silex chez Liesel · 7 retour dans sa mine · 8 dix minerais
--   avec la Silex · 9 sortie puis grands cercles des grottes coop (Brom explique monstres, minerais, quêtes, difficulté)
--   · bonus : aller voir Margot. Clés gardées (profil.guide) : tutoSilexAchetee, tutoEssai, tutoFini, tutoPasse.
-- (La caverne n'a plus de minerais depuis que tout se mine dans les mines privées.)
-- Guidage : carte d'objectif en haut de l'écran (portrait du nain, étape, consigne adaptée au clavier / tactile / manette,
-- barre de progression), chevrons dorés qui coulent au sol jusqu'à la cible (PathfindingService, sinon ligne droite),
-- balise lumineuse et flèche qui rebondit au-dessus de la cible, flèche au bord de l'écran quand la cible est hors champ,
-- surbrillance du minerai le plus proche. Une étape réussie : tampon « BIEN JOUÉ ! », gerbe d'éclats et carillon.
-- L'étape suit ce que le joueur a fait (lieu, minerais cassés, vente, pioche) : mort ou détour ne cassent rien ; après une
-- reconnexion on repart de la gare (ou de Gaspard si le sac est déjà rempli). Les pièces du cadeau du jour ne sautent rien.
-- Qui le suit : pioche du Bûcheron, aucune renaissance, ni « tutoFini » ni « tutoPasse » dans GuideVu.
-- Attributs locaux : « TutoActif » (vrai pendant le tuto ; Guide.client remplace alors « bienvenue » par « tutoIntro »
-- et tait la scène du 1er minerai), « TutoDecide » (posé dès que le choix est fait), « GuideDemande » (scène à jouer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Guide = require(Partage:WaitForChild("Guide"))
local Pioches = require(Partage:WaitForChild("Pioches"))
local T = UI.T

local joueur = Players.LocalPlayer
local OR = T.Or
local ENCRE = Color3.fromRGB(18, 10, 6)
local DEPART = Pioches.DEPART
local defSilex = Pioches.get("Pierre")
local PRIX_SILEX = if defSilex then defSilex.prix else 50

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

local function pieces(): number
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v.Value else 0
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
	local p = r.Position
	if p.X > 1000 then return "mine" end
	if p.X < -1800 then return "grotte" end
	if p.Y < -20 and p.Y > -120 and p.X > -115 and p.X < 115 and p.Z > -520 and p.Z < -195 then return "caverne" end
	return "village"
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

-- ================= Étapes =================
type Etape = {id: string, numero: number, pnj: string, titre: string}
local ETAPES: {Etape} = {
	{id = "gare", numero = 1, pnj = "Taverne", titre = "Prends le wagonnet"},
	{id = "tunnel", numero = 2, pnj = "Forge", titre = "Entre dans ta mine privée"},
	{id = "remplir", numero = 3, pnj = "Vente", titre = "Casse des minerais"},
	{id = "retour", numero = 4, pnj = "Taverne", titre = "Rentre au village"},
	{id = "vendre", numero = 5, pnj = "Vente", titre = "Vends à Gaspard"},
	{id = "acheter", numero = 6, pnj = "Outils", titre = "Achète la Pioche de Silex"},
	-- 2e partie (06/12) : la Silex dans sa mine, puis les grottes coop
	{id = "retourMine", numero = 7, pnj = "Outils", titre = "Retourne dans ta mine"},
	{id = "essai", numero = 8, pnj = "Outils", titre = "Mine avec ta Silex"},
	{id = "grottes", numero = 9, pnj = "Forge", titre = "Découvre les grottes coop"},
	{id = "margot", numero = 10, pnj = "Taverne", titre = "Bonus : rends visite à Margot"},
}
local NB_ETAPES = 9
local PAR_ID: {[string]: Etape} = {}
for _, e in ETAPES do
	PAR_ID[e.id] = e
end

local mineraisMine = 0 -- minerais cassés dans la mine privée pendant le tuto
local sacRempli = false -- assez de minerais pour la première vente
local vendu = false -- première vente faite chez Gaspard
local venduA = 0
local relance = false -- vente faite mais pas assez de pièces : on refait un tour
local silex = false -- la Silex est achetée (clé « tutoSilexAchetee ») : 2e partie du tuto
local mineraisSilex = 0 -- minerais cassés avec la Silex dans sa mine
local essaiFini = false -- assez de minerais avec la Silex (clé « tutoEssai ») : direction les grottes coop
local termine = false -- grottes coop découvertes : il ne reste que le bonus Margot

-- Les étapes suivent ce que le joueur a VRAIMENT fait (le cadeau du jour donne déjà des pièces à l'arrivée :
-- l'argent seul ne doit pas sauter la boucle miner → vendre).
local function etapeVoulue(): string?
	local l = lieu()
	if termine then return "margot" end
	if silex then
		if essaiFini then return "grottes" end
		if l == "grotte" then return nil end
		if l == "mine" then return "essai" end
		return "retourMine"
	end
	if l == "grotte" then return nil end
	if vendu then
		if pieces() >= PRIX_SILEX then return "acheter" end
		-- vente faite mais pas assez de pièces (les pièces arrivent juste après le sac vidé : on laisse 3 s)
		if os.clock() - venduA < 3 then return "vendre" end
		vendu, sacRempli, mineraisMine = false, false, 0
		relance = true
	end
	if sacRempli then
		return if l == "village" then "vendre" else "retour"
	end
	if l == "mine" then return "remplir" end
	if l == "caverne" then return "tunnel" end
	return "gare"
end

-- ================= Minerais =================
local monId = joueur.UserId
local function positionDe(o: Instance): Vector3?
	if o:IsA("BasePart") then return o.Position end
	if o:IsA("Model") then return o:GetPivot().Position end
	return nil
end
local function mineraiProche(rayon: number): (Instance?, Vector3?)
	local r = racine()
	if not r then return nil, nil end
	local meilleur, pos, d2 = nil, nil, rayon * rayon
	for _, o in CollectionService:GetTagged("Minerai") do
		local proprio = o:GetAttribute("Proprietaire")
		if (proprio == nil or proprio == monId) and o:IsDescendantOf(workspace) and not o:GetAttribute("PNJ") then
			local p = positionDe(o)
			if p then
				local d = (p - r.Position).Magnitude
				if d * d < d2 then
					meilleur, pos, d2 = o, p, d * d
				end
			end
		end
	end
	return meilleur, pos
end

-- cible de l'étape : position, nom affiché, objet à surligner
local function cibleEtape(id: string): (Vector3?, string?, Instance?)
	local r = racine()
	if id == "gare" then
		return cible("Gare") or Vector3.new(0, 3, -110), "WAGONNET", nil
	elseif id == "remplir" then
		local o, p = mineraiProche(70)
		return p, "MINERAI", o
	elseif id == "tunnel" then
		local meilleur, d = nil, math.huge
		for i = 1, 6 do
			local c = cible("Tunnel" .. i)
			if c and r and (c - r.Position).Magnitude < d then
				meilleur, d = c, (c - r.Position).Magnitude
			end
		end
		return meilleur, "TA MINE PRIVÉE", nil
	elseif id == "retour" then
		local l = lieu()
		if l == "mine" then
			local dossier = workspace:FindFirstChild("MinesPrivees")
			local mine = dossier and dossier:FindFirstChild("MinePrivee_" .. monId)
			local cercle = mine and mine:FindFirstChild("CercleRetour")
			local c = cercle and cercle:GetAttribute("Centre")
			return if typeof(c) == "Vector3" then c else nil, "SORTIE", nil
		elseif l == "caverne" then
			-- 07/12 : wagonnet du quai (repli : bout du rail souterrain si la cible n'est pas encore publiée)
			return cible("Quai") or Vector3.new(0, -58, -401), "WAGONNET", nil
		end
		return nil, nil, nil
	elseif (id == "vendre" or id == "acheter" or id == "margot") and lieu() ~= "village" then
		-- 07/12 : cible au village mais joueur sous terre : sortie de la mine puis wagonnet (jamais au plus court)
		return cibleEtape("retour")
	elseif id == "vendre" then
		return cible("Gaspard"), "GASPARD", nil
	elseif id == "acheter" then
		return cible("Liesel"), "LIESEL", nil
	elseif id == "margot" then
		return cible("Margot"), "MARGOT", nil
	elseif id == "retourMine" then
		return cibleEtape(if lieu() == "caverne" then "tunnel" else "gare")
	elseif id == "essai" then
		return cibleEtape("remplir")
	elseif id == "grottes" then
		local l = lieu()
		if l == "mine" then return cibleEtape("retour") end
		if l == "village" then return cibleEtape("gare") end
		if l ~= "caverne" then return nil, nil, nil end
		local meilleur, d = nil, math.huge
		for i = 1, 4 do
			local c = cible("Grotte" .. i)
			if c and r and (c - r.Position).Magnitude < d then
				meilleur, d = c, (c - r.Position).Magnitude
			end
		end
		return meilleur, "GROTTES COOP", nil
	end
	return nil, nil, nil
end

-- consigne de l'étape (et progression 0..1 éventuelle)
local function consigne(id: string): (string, number?, string?)
	local action = toucheAction()
	-- 07/12 : étape au village mais joueur encore sous terre : d'abord la sortie, puis le wagonnet du quai
	if id == "vendre" or id == "acheter" or id == "margot" then
		local l = lieu()
		if l == "mine" then
			return "Sors de ta mine par le cercle « Sortie », puis reprends le wagonnet pour remonter au village.", nil, nil
		elseif l == "caverne" then
			return "Monte dans le wagonnet du quai (" .. action .. ") pour remonter au village.", nil, nil
		end
	end
	if id == "gare" then
		if relance then
			return "Encore " .. math.max(0, PRIX_SILEX - pieces()) .. " pièces pour la Silex : retourne miner ! Suis les flèches jusqu'au wagonnet.", nil, nil
		end
		return "Suis les flèches dorées jusqu'à la gare, puis " .. action .. " près du wagonnet.", nil, nil
	elseif id == "tunnel" then
		return "Marche dans un cercle lumineux devant un tunnel : cette mine est rien qu'à toi, et pleine de minerais !", nil, nil
	elseif id == "remplir" then
		local n = math.min(mineraisMine, Guide.TUTO_MINERAIS_MINE)
		local txt
		if not piocheEnMain() then
			txt = if tactile() then "Touche ta pioche en bas de l'écran pour la prendre en main."
				elseif manette() then "Prends ta pioche en main avec la croix directionnelle."
				else "Prends ta pioche en main : touche " .. tostring(joueur:GetAttribute("TouchePioche") or 1) .. "."
		elseif n == 0 then
			txt = if tactile() then "Vise le minerai qui brille et touche l'écran pour frapper. Creuse la roche pour l'atteindre !"
				elseif manette() then "Vise le minerai qui brille et appuie sur R2 pour frapper. Creuse la roche pour l'atteindre !"
				else "Vise le minerai qui brille et clique pour frapper. Creuse la roche pour l'atteindre !"
		else
			txt = "Super ! Continue : creuse vers le bas, les minerais filent dans ton sac."
		end
		return txt, n / Guide.TUTO_MINERAIS_MINE, n .. " / " .. Guide.TUTO_MINERAIS_MINE .. " minerais"
	elseif id == "retour" then
		if lieu() == "mine" then
			return "Sac bien rempli ! " .. (if joueur:GetAttribute("ProfondeurMine") then "Touche « Remonter », puis marche" else "Marche")
				.. " dans le cercle « Sortie ».", nil, nil
		end
		return "Monte dans le wagonnet du quai (" .. action .. ") pour remonter au village.", nil, nil
	elseif id == "vendre" then
		return "Va au comptoir de Gaspard, " .. action .. ", choisis « Vendre mes minerais » puis « Tout vendre ».", nil, nil
	elseif id == "acheter" then
		return "Tu as " .. pieces() .. " pièces ! Va chez Liesel, " .. action .. " et achète la Pioche de Silex : elle frappe bien plus fort !", nil, nil
	elseif id == "margot" then
		return "Margot t'attend à la taverne avec tes premières quêtes (et leurs récompenses) !", nil, nil
	elseif id == "retourMine" then
		if lieu() == "caverne" then
			return "Marche dans le cercle lumineux d'un tunnel pour retrouver ta mine privée.", nil, nil
		end
		return "Ta Silex est prête ! Suis les flèches jusqu'au wagonnet (" .. action .. ") et retourne dans ta mine l'essayer.", nil, nil
	elseif id == "essai" then
		local n = math.min(mineraisSilex, Guide.TUTO_MINERAIS_SILEX)
		local txt = if not piocheEnMain() then (select(1, consigne("remplir")))
			elseif n == 0 then "Frappe un minerai avec ta Silex : elle casse la roche bien plus vite que l'ancienne !"
			else "Tu sens la différence ? Continue : plus tu descends, plus les minerais valent cher."
		return txt, n / Guide.TUTO_MINERAIS_SILEX, n .. " / " .. Guide.TUTO_MINERAIS_SILEX .. " minerais"
	elseif id == "grottes" then
		local l = lieu()
		if l == "mine" then
			return "Bravo ! Sors de ta mine par le cercle « Sortie » : Brom veut te montrer les grottes coop.", nil, nil
		elseif l == "village" then
			return "Reprends le wagonnet (" .. action .. ") : les grottes coop sont dans la caverne, à côté des tunnels.", nil, nil
		end
		return "Suis les flèches jusqu'aux grands cercles des grottes coop, à droite du Tunnel VI.", nil, nil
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

-- « Passer » : deux appuis (le second dans les 4 s) pour éviter les erreurs
local passer = creer("TextButton", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(28, 16),
	Text = "", BackgroundColor3 = Color3.fromRGB(70, 46, 30), AutoButtonColor = true, ZIndex = 6, Parent = carte}, {coin(0.3), trait(ENCRE, 1.5)})
local passerTexte = UI.texte({Text = "×", Font = Enum.Font.GothamBlack, TextColor3 = T.Parchemin, Size = UDim2.fromScale(1, 1), ZIndex = 7,
	Parent = passer}, 14)
-- bulle de confirmation sous la carte
local bulle = creer("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, 6), Size = UDim2.fromOffset(250, 30),
	BackgroundColor3 = Color3.fromRGB(40, 24, 14), Visible = false, ZIndex = 6, Parent = carte}, {coin(0.3), trait(T.Rouge, 2)})
local bulleTexte = UI.texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, Size = UDim2.new(1, -12, 1, -6),
	Position = UDim2.fromOffset(6, 3), ZIndex = 7, Parent = bulle}, 13)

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
local brasPieces: {BasePart} = {}
for i = 1, NB_CHEVRONS * 2 do
	brasPieces[i] = piece({Name = "Chevron", Size = Vector3.new(0.42, 0.14, 1.65), Color = OR, Transparency = 1})
end
local CACHE = CFrame.new(0, -5000, 0)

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

local surbrillance = Instance.new("Highlight")
surbrillance.Name = "TutoMinerai"
surbrillance.FillColor = OR
surbrillance.OutlineColor = Color3.fromRGB(255, 244, 200)
surbrillance.FillTransparency = 0.65
surbrillance.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
surbrillance.Enabled = false
surbrillance.Parent = gui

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

local function cacherChevrons()
	for _, b in brasPieces do
		b.CFrame = CACHE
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
	panneauCible.Enabled = dist > 6
	panneauCible.StudsOffset = Vector3.new(0, 7 + math.abs(math.sin(temps * 3.2)) * 1.2, 0)
	nomCible.Text = nomActuel or ""
	distCible.Text = math.floor(dist / 2 + 0.5) .. " m"

	-- surbrillance du minerai visé
	if objetActuel and objetActuel.Parent then
		surbrillance.Adornee = objetActuel
		surbrillance.Enabled = true
		surbrillance.FillTransparency = 0.55 + 0.3 * pulse
	else
		surbrillance.Enabled = false
	end

	-- chevrons au sol (pas pour les minerais : la surbrillance suffit, la roche gênerait le chemin)
	local avecChemin = nomActuel ~= "MINERAI" and #chemin >= 2 and dist > 7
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
				local p = a:Lerp(b, t) + Vector3.new(0, 0.35, 0)
				local plat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local cf = if plat.Magnitude > 0.01 then CFrame.lookAt(p, p + plat) else CFrame.new(p)
				local fondu = math.clamp(s / 6, 0, 1) * math.clamp((PORTEE - s) / 12, 0, 1)
				local tr = 1 - fondu * (0.55 + 0.35 * (0.5 + 0.5 * math.sin(temps * 5 - s * 0.6)))
				local b1, b2 = brasPieces[k * 2 - 1], brasPieces[k * 2]
				b1.Transparency, b2.Transparency = tr, tr
				table.insert(parts, b1)
				table.insert(cfs, cf * BRAS_G)
				table.insert(parts, b2)
				table.insert(cfs, cf * BRAS_D)
				k += 1
				s += ESPACE
			else
				cumul += long
				i += 1
			end
		end
		for j = k, NB_CHEVRONS do
			table.insert(parts, brasPieces[j * 2 - 1])
			table.insert(cfs, CACHE)
			table.insert(parts, brasPieces[j * 2])
			table.insert(cfs, CACHE)
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	else
		cacherChevrons()
	end
	-- nouveau chemin : cible changée, joueur éloigné du départ, ou toutes les 2 s
	local bouge = cheminDepuis == nil or (pos - (cheminDepuis :: Vector3)).Magnitude > 7
	if nomActuel ~= "MINERAI" and (cheminVers ~= but or (bouge and os.clock() - dernierCalcul > 0.7) or os.clock() - dernierCalcul > 2.5) then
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
		flecheDist.Text = math.floor(dist / 2 + 0.5) .. " m"
		flecheBord.Visible = true
	end
end)

-- ================= Mise à jour de la carte =================
local function afficherEtape(id: string, celebrer: boolean)
	local e = PAR_ID[id]
	if not e then return end
	local bonus = id == "margot"
	entete.Text = if bonus then "TUTORIEL TERMINÉ · BONUS" else "TUTORIEL · ÉTAPE " .. e.numero .. " / " .. NB_ETAPES
	numero.Text = if bonus then "+" else tostring(e.numero)
	titre.Text = StyleNain.majuscules(e.titre)
	pnjAffiche = e.pnj
	montrerPortrait()
	for i, pt in points do
		local fait = i < e.numero or bonus
		pt.BackgroundColor3 = if fait then OR elseif i == e.numero then Color3.fromRGB(255, 244, 200) else Color3.fromRGB(60, 44, 32)
		pt.Size = if i == e.numero and not bonus then UDim2.fromOffset(12, 12) else UDim2.fromOffset(9, 9)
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

-- ================= Passer le tutoriel =================
local fin = false
local armePasser = 0
local function arreter()
	fin = true
	gui.Enabled = false
	cacherChevrons()
	surbrillance.Enabled = false
	joueur:SetAttribute("TutoActif", nil)
	dossier:Destroy()
end
passer.Activated:Connect(function()
	UI.jouer("clic")
	if os.clock() - armePasser < 4 then
		local ev = ReplicatedStorage:FindFirstChild("GuideVu")
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer("tutoPasse")
		end
		arreter()
		return
	end
	armePasser = os.clock()
	bulleTexte.Text = "Passer le tutoriel ? Appuie encore pour confirmer."
	bulle.Visible = true
	UI.pop(bulle, 0.8)
	task.delay(4, function()
		if os.clock() - armePasser >= 3.9 then bulle.Visible = false end
	end)
end)
passerTexte.Text = "X"

-- ================= Fin du tutoriel =================
-- étape franchie, gardée par le serveur (profil.guide) : une reconnexion reprend la 2e partie au bon endroit
local function noter(cle: string)
	local ev = ReplicatedStorage:FindFirstChild("GuideVu")
	if ev and ev:IsA("RemoteEvent") then
		ev:FireServer(cle)
	end
end

local function celebrerFin()
	UI.jouer("trophee")
	UI.celebrer(scene, OR, "TUTORIEL TERMINÉ !")
	noter("tutoFini")
end

-- ================= Démarrage =================
local function eligible(): boolean
	local v = vus()
	if v.tutoFini or v.tutoPasse then return false end
	if (joueur:GetAttribute("Renaissances") or 0) > 0 then return false end
	if v.tutoSilexAchetee then return true end -- 2e partie en cours (Silex déjà achetée)
	local pioche = joueur:GetAttribute("Pioche")
	return pioche == nil or pioche == DEPART
end

local function attendreScene(cle: string)
	-- la scène est demandée à Guide.client ; on attend qu'elle commence puis se termine (ou qu'elle soit déjà vue)
	-- la carte d'objectif se range en haut pendant la scène (la boucle principale est en pause ici)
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

task.spawn(function()
	while not joueur:GetAttribute("DonneesChargees") or joueur:GetAttribute("GuideVu") == nil do
		task.wait(0.5)
	end
	task.wait(0.5)
	if not eligible() then
		joueur:SetAttribute("TutoDecide", true)
		dossier:Destroy()
		gui:Destroy()
		return
	end
	joueur:SetAttribute("TutoActif", true)
	joueur:SetAttribute("TutoDecide", true)

	-- compteur des minerais cassés dans la caverne (attribut SacTotal du serveur)
	-- compteurs des minerais cassés (attribut SacTotal du serveur) et détection de la vente
	local sac = joueur:GetAttribute("SacTotal") or 0
	sacRempli = sac >= Guide.TUTO_MINERAIS_MINE -- reconnexion avec un sac déjà plein : direction Gaspard
	silex = vus().tutoSilexAchetee == true
	essaiFini = vus().tutoEssai == true
	local function finEssai()
		if essaiFini then return end
		essaiFini = true
		noter("tutoEssai")
	end
	joueur:GetAttributeChangedSignal("SacTotal"):Connect(function()
		local n = joueur:GetAttribute("SacTotal") or 0
		local l = lieu()
		if n > sac and silex then
			-- 2e partie : minerais cassés avec la Silex dans sa mine
			if l == "mine" and not essaiFini then
				mineraisSilex += n - sac
				if etapeActuelle == "essai" then UI.jouer("succes", 1.2) end
				if mineraisSilex >= Guide.TUTO_MINERAIS_SILEX then finEssai() end
			end
		elseif n > sac then
			if l == "mine" then
				mineraisMine += n - sac
				if etapeActuelle == "remplir" then UI.jouer("succes", 1.2) end
				if mineraisMine >= Guide.TUTO_MINERAIS_MINE then sacRempli = true end
			end
		elseif n < sac and l == "village" and sacRempli then
			vendu, venduA = true, os.clock() -- le sac s'est vidé au village : vente chez Gaspard
		end
		sac = n
	end)
	joueur:GetAttributeChangedSignal("SacPlein"):Connect(function()
		if joueur:GetAttribute("SacPlein") and lieu() == "mine" then
			if silex then finEssai() else sacRempli = true end
		end
	end)

	task.wait(1.5)
	if not vus().tutoIntro then
		attendreScene("tutoIntro")
	end
	ajusterTaille()
	gui.Enabled = true
	carte.Position = UDim2.new(0.5, 14, 0, -260)

	local debutMargot = 0
	local dernierMinerai = 0
	local dernierePlace = 0
	local dernierPortrait = 0
	prechargerPortraits()
	while not fin do
		-- Silex achetée : Liesel envoie le joueur l'essayer dans sa mine (2e partie)
		if not silex and joueur:GetAttribute("Pioche") ~= nil and joueur:GetAttribute("Pioche") ~= DEPART then
			silex = true
			noter("tutoSilexAchetee")
			guidageVisible = false
			local t0 = os.clock()
			while Curseur.estLibre() and os.clock() - t0 < 20 do -- boutique de Liesel encore ouverte : la scène attend
				task.wait(0.2)
			end
			attendreScene("tutoSilex")
		end
		-- grottes coop atteintes (près d'un grand cercle, ou déjà dans une grotte) : Brom explique, puis fin du tuto
		if not termine and etapeActuelle == "grottes" and not cinematique() then
			local r = racine()
			local arrive = lieu() == "grotte"
			for i = 1, 4 do
				local c = cible("Grotte" .. i)
				if c and r and (c - r.Position).Magnitude < 22 then arrive = true end
			end
			if arrive then
				termine = true
				guidageVisible = false
				attendreScene("tutoFin")
				celebrerFin()
				task.wait(2.5)
				debutMargot = os.clock()
			end
		end
		-- portraits pas encore pris (nains pas chargés) : on réessaie au village toutes les 3 s
		if os.clock() - dernierPortrait > 3 and lieu() == "village" then
			dernierPortrait = os.clock()
			prechargerPortraits()
			montrerPortrait()
		end
		local voulue = etapeVoulue()
		if voulue ~= etapeActuelle and not cinematique() then -- on change d'étape une fois la cinématique (wagon…) finie
			local avant = etapeActuelle and PAR_ID[etapeActuelle]
			etapeActuelle = voulue
			if voulue then
				local e = PAR_ID[voulue]
				local celebrer = avant ~= nil and e ~= nil and e.numero > avant.numero and voulue ~= "margot"
				afficherEtape(voulue, celebrer)
			end
		end
		-- cible : minerai le plus proche recherché 2 fois par seconde, le reste à chaque tour
		if etapeActuelle then
			if (etapeActuelle ~= "remplir" and etapeActuelle ~= "essai") or os.clock() - dernierMinerai > 0.5 then
				dernierMinerai = os.clock()
				cibleActuelle, nomActuel, objetActuel = cibleEtape(etapeActuelle)
			end
			majTexte(etapeActuelle)
			guidageVisible = true
		else
			-- en expédition : rien à guider, la carte se fait discrète
			cibleActuelle, objetActuel = nil, nil
			guidageVisible = false
			texte.Text = "Termine ton expédition, puis reprends le tutoriel au village."
			barre.Visible = false
		end
		-- carte cachée pendant les scènes, cinématiques et fenêtres (boutique, comptoir…)
		local cacher = cinematique() or (Curseur.estLibre() and etapeActuelle ~= "vendre" and etapeActuelle ~= "acheter")
		local cacherFenetre = Curseur.estLibre()
		montre = not cacher
		ajusterTaille()
		if cacher or cacherFenetre then
			cibleY = -260
		elseif os.clock() - dernierePlace > 0.5 then
			dernierePlace = os.clock()
			cibleY = placeLibre()
		end
		-- bonus Margot : fini près d'elle, ou au bout de 2 minutes
		if etapeActuelle == "margot" then
			local r = racine()
			local m = cible("Margot")
			if os.clock() - debutMargot > 120 or (r and m and (r.Position - m).Magnitude < 14) then
				if r and m and (r.Position - m).Magnitude < 14 then
					UI.jouer("recuperer")
					UI.tampon(scene, "À TOI DE JOUER !", 0.3, 0.12)
					task.wait(1.6)
				end
				arreter()
			end
		end
		task.wait(0.15)
	end
end)
