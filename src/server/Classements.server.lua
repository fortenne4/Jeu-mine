--!strict
-- Panneaux de classement du village · SCRIPT SERVEUR (tableaux posés par Monde › Batiments.classement, tag « Classement »)
--   • Stat « Minerais »   : MEILLEURS MINEURS : nombre total de minerais cassés depuis toujours (Minerais.server,
--     Donnees.faits.minesTotal). Les anciens tableaux posés avec la stat « Pieces » affichent aussi ce classement.
--   • Stat « Profondeur » : PLUS PROFONDS : profondeur totale cumulée (chaque descente dans sa mine privée ajoute
--     son point le plus bas : RemonterMine.server, Donnees.faits.profTotale).
-- Classements communs à TOUS les serveurs (OrderedDataStore « ClassementMinerais » / « ClassementProfondeur ») :
-- toutes les 30 s, chaque serveur y écrit les valeurs de ses joueurs (si elles ont changé, et au départ du joueur),
-- relit les 10 premiers et y mêle les valeurs en direct de ses propres joueurs.
-- Titres en français dans le code : traduits chez les joueurs anglais par TraductionInterface (client).
-- Lignes : pseudo + nombre + unité universelle (⛏ ou m), jamais traduites.
-- Dans Studio, rien n'est écrit dans les DataStores : seuls les joueurs de la partie de test sont classés.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")

local Donnees = require(script.Parent:WaitForChild("Donnees"))

local TAILLE = 10
local ACTUALISATION = 30 -- s : écriture des joueurs d'ici, relecture des 10 premiers et mise à jour des panneaux
local studio = RunService:IsStudio()

local TITRES = {Minerais = "Meilleurs Mineurs", Profondeur = "Plus Profonds"}
local TITRES_PANNEAU = {Minerais = "MEILLEURS MINEURS", Profondeur = "PLUS PROFONDS"}
local UNITES = {Minerais = " ⛏", Profondeur = " m"}
local STORES = {Minerais = "ClassementMinerais", Profondeur = "ClassementProfondeur"}
local ALIAS = {Pieces = "Minerais"} -- stat des anciens tableaux déjà posés dans la place

local function statDe(tableau: Instance): string?
	local stat = tableau:GetAttribute("Stat")
	if type(stat) ~= "string" then
		return nil
	end
	stat = ALIAS[stat] or stat
	return if STORES[stat] then stat else nil
end

type Ligne = {id: number, nom: string, valeur: number}

-- ================= Valeurs d'un joueur =================
local function valeur(joueur: Player, stat: string): number?
	if not joueur:GetAttribute("DonneesChargees") then
		return nil
	end
	if not Donnees.profil(joueur) then
		return nil -- profil déjà rendu (départ) : surtout ne pas écrire 0
	end
	return math.floor(Donnees.fait(joueur, if stat == "Minerais" then "minesTotal" else "profTotale") or 0)
end

-- ================= DataStores =================
local stores: {[string]: OrderedDataStore} = {}
local function store(stat: string): OrderedDataStore?
	if studio then
		return nil
	end
	local s = stores[stat]
	if s then
		return s
	end
	local ok, res = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, STORES[stat])
	if ok then
		stores[stat] = res
		return res
	end
	return nil
end

local ecrites: {[Player]: {[string]: number}} = {}

local function ecrire(joueur: Player)
	local deja = ecrites[joueur] or {}
	ecrites[joueur] = deja
	for stat in STORES do
		local v = valeur(joueur, stat)
		local s = store(stat)
		if v and s and v ~= deja[stat] then
			local ok, err = pcall(s.SetAsync, s, tostring(joueur.UserId), v)
			if ok then
				deja[stat] = v
			else
				warn("[Classements] écriture " .. stat .. " : " .. tostring(err))
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(joueur)
	pcall(ecrire, joueur)
	ecrites[joueur] = nil
end)

game:BindToClose(function()
	for _, j in Players:GetPlayers() do
		task.spawn(pcall, ecrire, j)
	end
	task.wait(2)
end)

-- ================= Noms =================
local noms: {[number]: string} = {}
local function nomDe(id: number): string
	local j = Players:GetPlayerByUserId(id)
	if j then
		noms[id] = j.DisplayName
		return j.DisplayName
	end
	local n = noms[id]
	if n then
		return n
	end
	local ok, nom = pcall(Players.GetNameFromUserIdAsync, Players, id)
	noms[id] = if ok and type(nom) == "string" then nom else "Mineur"
	return noms[id]
end

-- ================= Lecture des 10 premiers =================
local globaux: {[string]: {Ligne}} = {Minerais = {}, Profondeur = {}}

local function lireGlobal(stat: string)
	local s = store(stat)
	if not s then
		return
	end
	local ok, pages = pcall(s.GetSortedAsync, s, false, TAILLE)
	if not ok or not pages then
		warn("[Classements] lecture " .. stat .. " : " .. tostring(pages))
		return
	end
	local lignes: {Ligne} = {}
	for _, e in (pages :: any):GetCurrentPage() do
		local id = tonumber(e.key)
		if id then
			table.insert(lignes, {id = id, nom = nomDe(id), valeur = math.floor(e.value)})
		end
	end
	globaux[stat] = lignes
end

-- classement affiché : les 10 premiers de tous les serveurs + valeurs en direct des joueurs d'ici
local function classement(stat: string): {Ligne}
	local parId: {[number]: Ligne} = {}
	for _, l in globaux[stat] do
		parId[l.id] = {id = l.id, nom = l.nom, valeur = l.valeur}
	end
	for _, j in Players:GetPlayers() do
		local v = valeur(j, stat)
		if v and v > 0 then
			parId[j.UserId] = {id = j.UserId, nom = j.DisplayName, valeur = v}
		end
	end
	local lignes: {Ligne} = {}
	for _, l in parId do
		table.insert(lignes, l)
	end
	table.sort(lignes, function(a, b)
		return a.valeur > b.valeur
	end)
	while #lignes > TAILLE do
		table.remove(lignes)
	end
	return lignes
end

-- ================= Panneaux =================
local function milliers(n: number): string
	local s = tostring(math.floor(n))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

-- ================= Habillage des panneaux (07/12) =================
-- L'ancien SurfaceGui (posé par Monde › Batiments.classement ou déjà dans la place) est remplacé au démarrage par un
-- panneau plus riche : bannière à ruban, polices LuckiestGuy / FredokaOne (celles de la boutique), podium des 3 premiers
-- (médaille, avatar, cadre doré / argent / bronze), lignes 4 à 10 rayées avec avatar, valeur alignée à droite.
local TITRE = Enum.Font.LuckiestGuy
local CORPS = Enum.Font.FredokaOne
local OR = Color3.fromRGB(255, 206, 84)
local OR_CLAIR = Color3.fromRGB(255, 240, 170)
local ENCRE = Color3.fromRGB(14, 8, 6)
local BLANC = Color3.new(1, 1, 1)
local MEDAILLES = {
	{Color3.fromRGB(255, 214, 80), Color3.fromRGB(190, 120, 20)},
	{Color3.fromRGB(230, 236, 245), Color3.fromRGB(140, 150, 168)},
	{Color3.fromRGB(240, 160, 96), Color3.fromRGB(150, 80, 36)},
}
local COULEURS = { -- accent de chaque classement : ruban et fond
	Minerais = {ruban = Color3.fromRGB(176, 36, 46), fond = Color3.fromRGB(40, 22, 30), icone = "⛏"},
	Profondeur = {ruban = Color3.fromRGB(40, 92, 190), fond = Color3.fromRGB(18, 26, 46), icone = "⬇"},
}

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	local o = Instance.new(classe)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	for _, e in enfants or {} do
		e.Parent = o
	end
	o.Parent = props.Parent
	return o
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function degrade(haut: Color3, bas: Color3, rotation: number?): UIGradient
	return creer("UIGradient", {Rotation = rotation or 90, Color = ColorSequence.new(haut, bas)})
end
local function texte(props: {[string]: any}, contour: number?): TextLabel
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.Font = props.Font or CORPS
	local l = creer("TextLabel", props)
	if contour then
		creer("UIStroke", {Thickness = contour, Color = ENCRE, Transparency = 0.05, Parent = l})
	end
	return l
end

type LigneUI = {cadre: Frame, avatar: ImageLabel, nom: TextLabel, valeur: TextLabel}
local panneaux: {[Instance]: {LigneUI}} = {}

local function construire(tableau: BasePart, stat: string): {LigneUI}
	for _, g in tableau:GetChildren() do
		if g:IsA("SurfaceGui") then g:Destroy() end
	end
	local style = COULEURS[stat]
	local g = creer("SurfaceGui", {Name = "PanneauClassement", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 60, LightInfluence = 0.15, Brightness = 1.4, Parent = tableau})
	local fond = creer("Frame", {Name = "Fond", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, BorderSizePixel = 0, Parent = g},
		{degrade(style.fond:Lerp(BLANC, 0.08), style.fond:Lerp(ENCRE, 0.6))})
	-- double cadre doré
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -10, 1, -10),
		BackgroundTransparency = 1, Parent = fond}, {trait(OR, 7), coin(0.02)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -30, 1, -30),
		BackgroundTransparency = 1, Parent = fond}, {trait(OR, 2, 0.45), coin(0.02)})
	-- gemmes aux coins
	for _, c in {{0, 0}, {1, 0}, {0, 1}, {1, 1}} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(c[1], if c[1] == 0 then 14 else -14, c[2], if c[2] == 0 then 14 else -14),
			Size = UDim2.fromOffset(24, 24), Rotation = 45, BackgroundColor3 = style.ruban:Lerp(BLANC, 0.25), Parent = fond},
			{trait(OR, 3), degrade(BLANC, Color3.fromRGB(150, 150, 150))})
	end
	-- halo lumineux derrière la bannière
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(1.1, 0.3), BackgroundColor3 = style.ruban:Lerp(BLANC, 0.3),
		BorderSizePixel = 0, Parent = fond}, {coin(0.5), creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1)})})})
	-- bannière : ruban coloré à bords dorés, queues de ruban, icônes de part et d'autre
	for _, s in {-1, 1} do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + s * 0.4, 0.105), Size = UDim2.fromScale(0.16, 0.075),
			BackgroundColor3 = style.ruban:Lerp(ENCRE, 0.4), Parent = fond}, {trait(ENCRE, 3), coin(0.15)})
	end
	local ruban = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.09), Size = UDim2.fromScale(0.8, 0.105),
		BackgroundColor3 = style.ruban, Parent = fond}, {coin(0.25), trait(ENCRE, 4), degrade(BLANC, Color3.fromRGB(150, 150, 150))})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1,
		Parent = ruban}, {coin(0.25), trait(OR, 2.5)})
	local titre = texte({Name = "Titre", Text = TITRES_PANNEAU[stat], Font = TITRE, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.8, 0.7), Parent = ruban}, 3)
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(OR_CLAIR, OR), Parent = titre})
	for _, s in {-1, 1} do
		texte({Text = style.icone, Font = Enum.Font.GothamBold, TextColor3 = OR_CLAIR, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + s * 0.455, 0.09), Size = UDim2.fromScale(0.1, 0.075), Parent = fond}, 2):SetAttribute("PasTraduire", true)
	end
	texte({Name = "SousTitre", Text = "TOUS LES SERVEURS", Font = TITRE, TextColor3 = Color3.fromRGB(230, 214, 186), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.15), Size = UDim2.fromScale(0.6, 0.035), Parent = fond}, 1.5)

	-- lignes : podium (1 à 3) plus grand, puis 4 à 10
	local liste = creer("Frame", {Name = "Liste", Position = UDim2.fromScale(0.06, 0.205), Size = UDim2.fromScale(0.88, 0.77), BackgroundTransparency = 1,
		Parent = fond}, {creer("UIListLayout", {Padding = UDim.new(0.012, 0), SortOrder = Enum.SortOrder.LayoutOrder})})
	local lignes: {LigneUI} = {}
	for i = 1, TAILLE do
		local podium = i <= 3
		local medaille = MEDAILLES[i]
		local cadre = creer("Frame", {Name = "Rang" .. i, LayoutOrder = i, Size = UDim2.fromScale(1, if podium then 0.118 else 0.077),
			BackgroundColor3 = if podium then medaille[2]:Lerp(ENCRE, 0.45) else (if i % 2 == 0 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(200, 200, 220)),
			BackgroundTransparency = if podium then 0.05 else (if i % 2 == 0 then 0.9 else 0.94), Parent = liste}, {coin(0.3)})
		if podium then
			trait(medaille[1], 3).Parent = cadre
			degrade(BLANC, Color3.fromRGB(120, 120, 120)).Parent = cadre
		end
		-- médaille / numéro
		local rond = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.5), Size = UDim2.fromScale(if podium then 0.8 else 0.7, if podium then 0.8 else 0.7),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = if podium then BLANC else Color3.fromRGB(60, 52, 64), Parent = cadre},
			{coin(0.5), trait(if podium then ENCRE else OR, if podium then 3 else 1.5, if podium then 0 else 0.5)})
		if podium then
			degrade(medaille[1], medaille[2], 60).Parent = rond
		end
		texte({Text = tostring(i), Font = TITRE, TextColor3 = if podium then BLANC else Color3.fromRGB(230, 220, 200), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.65, 0.65), Parent = rond}, if podium then 2.5 else nil):SetAttribute("PasTraduire", true)
		-- avatar (vignette Roblox de la tête)
		local avatar = creer("ImageLabel", {Name = "Avatar", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(if podium then 0.15 else 0.12, 0.5),
			Size = UDim2.fromScale(if podium then 0.85 else 0.8, if podium then 0.85 else 0.8), SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = Color3.fromRGB(40, 34, 46), Image = "", Visible = false, Parent = cadre},
			{coin(0.5), trait(if podium then medaille[1] else Color3.fromRGB(120, 110, 130), if podium then 2.5 else 1.5)})
		local nom = texte({Name = "Nom", Text = "—", Font = if podium then TITRE else CORPS, TextColor3 = if podium then BLANC else Color3.fromRGB(236, 228, 214),
			TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromScale(if podium then 0.29 else 0.24, 0.16),
			Size = UDim2.fromScale(0.42, 0.68), Parent = cadre}, if podium then 2 else 1.2)
		nom:SetAttribute("PasTraduire", true)
		local val = texte({Name = "Valeur", Text = "", Font = TITRE, TextColor3 = if podium then medaille[1]:Lerp(BLANC, 0.3) else OR,
			TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.7, 0.18), Size = UDim2.fromScale(0.27, 0.64), Parent = cadre},
			if podium then 2 else 1.2)
		val:SetAttribute("PasTraduire", true)
		table.insert(lignes, {cadre = cadre, avatar = avatar, nom = nom, valeur = val})
	end
	return lignes
end

-- Invite « E » devant chaque panneau : ouvre la fenêtre du podium sur ce classement (Classements.client)
local function inviter(tableau: BasePart)
	if tableau:FindFirstChild("PromptClassement") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptClassement"
	prompt.ActionText = "Voir le podium"
	prompt.ObjectText = "Classement"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = tableau
end

local function afficher(tableau: Instance, lignes: {Ligne})
	local stat = statDe(tableau)
	if not stat or not tableau:IsA("BasePart") then
		return
	end
	inviter(tableau)
	local ui = panneaux[tableau]
	if not ui or not tableau:FindFirstChild("PanneauClassement") then
		ui = construire(tableau, stat)
		panneaux[tableau] = ui
	end
	for i, l in ui do
		local d = lignes[i]
		local nom = if d then d.nom else "—"
		local valeurTexte = if d then milliers(d.valeur) .. UNITES[stat] else ""
		if l.nom.Text ~= nom then l.nom.Text = nom end
		if l.valeur.Text ~= valeurTexte then l.valeur.Text = valeurTexte end
		local image = if d and d.id > 0 then string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", d.id) else ""
		if l.avatar.Image ~= image then l.avatar.Image = image end
		l.avatar.Visible = image ~= ""
	end
end

local function majPanneaux()
	local parStat: {[string]: {Ligne}} = {}
	for _, tableau in CollectionService:GetTagged("Classement") do
		local stat = statDe(tableau)
		if stat then
			parStat[stat] = parStat[stat] or classement(stat)
			afficher(tableau, parStat[stat])
		end
	end
end

CollectionService:GetInstanceRemovedSignal("Classement"):Connect(function(t)
	panneaux[t] = nil
end)
CollectionService:GetInstanceAddedSignal("Classement"):Connect(function()
	task.defer(majPanneaux)
end)

-- ================= Fenêtre « Classements » (podium, client Classements.client) =================
-- RemoteFunction ClassementsDonnees : renvoie les mêmes 10 premiers que les panneaux (tous les serveurs + joueurs d'ici
-- en direct) et la valeur du joueur qui demande. Rien n'est lu dans les DataStores ici : demandes limitées à 1 / 2 s.
local donneesRemote = Instance.new("RemoteFunction")
donneesRemote.Name = "ClassementsDonnees"
donneesRemote.Parent = game:GetService("ReplicatedStorage")
local derniereDemande: {[Player]: number} = {}
local dernierEnvoi: {[Player]: any} = {}
Players.PlayerRemoving:Connect(function(j)
	derniereDemande[j] = nil
	dernierEnvoi[j] = nil
end)
donneesRemote.OnServerInvoke = function(joueur: Player)
	local maintenant = os.clock()
	if maintenant - (derniereDemande[joueur] or -math.huge) < 2 and dernierEnvoi[joueur] then
		return dernierEnvoi[joueur]
	end
	derniereDemande[joueur] = maintenant
	local reponse: any = {stats = {}, moi = {}}
	for stat in STORES do
		local lignes: {any} = {}
		for _, l in classement(stat) do
			table.insert(lignes, {id = l.id, nom = l.nom, valeur = l.valeur})
		end
		reponse.stats[stat] = lignes
		reponse.moi[stat] = valeur(joueur, stat) or 0
	end
	dernierEnvoi[joueur] = reponse
	return reponse
end

-- ================= Boucle (toutes les 30 s) =================
-- 1. écrit les valeurs des joueurs d'ici (en parallèle, seulement celles qui ont changé) ;
-- 2. relit les 10 premiers de tous les serveurs ; 3. met les panneaux à jour.
task.spawn(function()
	majPanneaux()
	while true do
		for _, j in Players:GetPlayers() do
			task.spawn(pcall, ecrire, j)
		end
		task.wait(2) -- laisse partir les écritures avant de relire
		for stat in STORES do
			pcall(lireGlobal, stat)
		end
		majPanneaux()
		task.wait(ACTUALISATION - 2)
	end
end)
