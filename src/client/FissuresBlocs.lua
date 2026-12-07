--!strict
-- Fissures des blocs de roche · MODULE CLIENT (phase 2 du ressenti du minage, 07/12).
-- Un bloc « à ton niveau » encaisse plusieurs coups (Partage › CouchesMine.coupsRoche) : à chaque coup, des fissures
-- sombres s'étendent depuis le point d'impact sur ses faces, jusqu'à la casse. Tout est local (SurfaceGui créées chez ce
-- joueur seulement) : rien à répliquer, aucun asset d'image.
-- Le nombre de coups reçus vient du serveur (attribut « Degats » du bloc) ; FrappeLocale y ajoute sa prédiction
-- (le coup qu'on vient de donner, avant la réponse du serveur), effacée quand le serveur a répondu.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local FissuresBlocs = {}

local BRANCHES = 3 -- fissures qui partent du centre de chaque face
local SEGMENTS = 4 -- segments par fissure
local PIXELS_PAR_STUD = 48
local FACES = {Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom}

type Prediction = {valeur: number, id: number}
type Etat = {guis: {SurfaceGui}, traits: {{GuiObject}}, montres: number}

local predictions: {[BasePart]: Prediction} = setmetatable({}, {__mode = "k"}) :: any
local etats: {[BasePart]: Etat} = setmetatable({}, {__mode = "k"}) :: any

-- Graine stable par bloc (mêmes fissures à chaque affichage)
local function graine(bloc: BasePart, face: number): number
	local i = tonumber(bloc:GetAttribute("Colonne")) or math.floor(bloc.Position.X)
	local j = tonumber(bloc:GetAttribute("Ligne")) or math.floor(bloc.Position.Y)
	local k = tonumber(bloc:GetAttribute("Couche")) or math.floor(bloc.Position.Z)
	return (i * 73856093 + j * 19349663 + k * 83492791 + face * 2654435) % 2147483647
end

-- Une face : BRANCHES × SEGMENTS traits, rangés du centre vers les bords (on les montre dans cet ordre)
local function construireFace(bloc: BasePart, face: Enum.NormalId, n: number, couleur: Color3): (SurfaceGui, {GuiObject})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Fissures"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PAR_STUD
	gui.LightInfluence = 1
	gui.ResetOnSpawn = false
	gui.Adornee = bloc
	local rng = Random.new(graine(bloc, n))
	local depart = Vector2.new(0.5 + rng:NextNumber(-0.15, 0.15), 0.5 + rng:NextNumber(-0.15, 0.15))
	local parBranche: {{GuiObject}} = {}
	local angle0 = rng:NextNumber(0, math.pi * 2)
	for b = 1, BRANCHES do
		local liste = {}
		local p = depart
		local angle = angle0 + (b - 1) * (math.pi * 2 / BRANCHES) + rng:NextNumber(-0.5, 0.5)
		for s = 1, SEGMENTS do
			local longueur = rng:NextNumber(0.09, 0.17)
			angle += rng:NextNumber(-0.7, 0.7)
			local q = p + Vector2.new(math.cos(angle), math.sin(angle)) * longueur
			q = Vector2.new(math.clamp(q.X, 0.02, 0.98), math.clamp(q.Y, 0.02, 0.98))
			local milieu = (p + q) / 2
			local d = q - p
			local trait = Instance.new("Frame")
			trait.BorderSizePixel = 0
			trait.BackgroundColor3 = couleur
			trait.BackgroundTransparency = 0.15
			trait.AnchorPoint = Vector2.new(0.5, 0.5)
			trait.Position = UDim2.fromScale(milieu.X, milieu.Y)
			-- faces carrées (blocs de la grille) : l'échelle vaut pour la longueur ; épaisseur qui s'affine
			trait.Size = UDim2.new(d.Magnitude + 0.01, 0, 0, math.max(1, 4 - s * 0.7))
			trait.Rotation = math.deg(math.atan2(d.Y, d.X))
			trait.Visible = false
			trait.Parent = gui
			table.insert(liste, trait)
			p = q
		end
		table.insert(parBranche, liste)
	end
	-- ordre d'apparition : 1er segment de chaque fissure, puis 2e…
	local ordre = {}
	for s = 1, SEGMENTS do
		for b = 1, BRANCHES do
			table.insert(ordre, parBranche[b][s])
		end
	end
	gui.Parent = bloc
	return gui, ordre
end

local function etatDe(bloc: BasePart): Etat
	local e = etats[bloc]
	if e then return e end
	local couleur = bloc.Color:Lerp(Color3.new(0, 0, 0), 0.78)
	e = {guis = {}, traits = {}, montres = 0}
	for n, face in FACES do
		local gui, ordre = construireFace(bloc, face, n, couleur)
		table.insert(e.guis, gui)
		table.insert(e.traits, ordre)
	end
	etats[bloc] = e
	return e
end

local function effacer(bloc: BasePart)
	local e = etats[bloc]
	if not e then return end
	etats[bloc] = nil
	for _, g in e.guis do g:Destroy() end
end

-- Coups reçus d'après le serveur, plus le coup prédit en attente de réponse
function FissuresBlocs.recus(bloc: BasePart): number
	local serveur = tonumber(bloc:GetAttribute("Degats")) or 0
	local p = predictions[bloc]
	return if p then math.max(serveur, p.valeur) else serveur
end

-- Fissures montrées : part (0..1) des coups nécessaires déjà reçus
function FissuresBlocs.afficher(bloc: BasePart, part: number)
	if part <= 0 or not bloc.Parent then
		effacer(bloc)
		return
	end
	local e = etatDe(bloc)
	local total = BRANCHES * SEGMENTS
	local montres = math.clamp(math.ceil(part * total), 1, total)
	if montres == e.montres then return end
	e.montres = montres
	for _, ordre in e.traits do
		for x, trait in ordre do
			trait.Visible = x <= montres
		end
	end
end

-- Coup prédit par FrappeLocale (numéro du coup) : fissures tout de suite + petit sursaut du bloc
function FissuresBlocs.predire(bloc: BasePart, valeur: number, coups: number, id: number)
	predictions[bloc] = {valeur = valeur, id = id}
	FissuresBlocs.afficher(bloc, valeur / coups)
	local taille = bloc.Size
	bloc.Size = taille * 0.9
	TweenService:Create(bloc, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = taille}):Play()
end

-- Réponse du serveur pour le coup id : on oublie la prédiction et on montre l'état réel
function FissuresBlocs.confirmer(bloc: BasePart, id: number, coups: number)
	local p = predictions[bloc]
	if p and p.id == id then predictions[bloc] = nil end
	FissuresBlocs.afficher(bloc, FissuresBlocs.recus(bloc) / math.max(coups, 1))
end

-- Bloc parti (cassé, déchargé) : plus rien à garder
CollectionService:GetInstanceRemovedSignal("BlocMine"):Connect(function(bloc)
	if bloc:IsA("BasePart") then
		predictions[bloc] = nil
		effacer(bloc)
	end
end)

return FissuresBlocs
