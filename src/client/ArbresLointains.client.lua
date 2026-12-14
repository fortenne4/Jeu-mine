-- Arbres lointains (niveaux de détail) · SCRIPT CLIENT
-- Un pin, un sapin ou un saule détaillé pèse 50 000 à 95 000 triangles, et Roblox ne l'allège presque pas
-- avant ~300 studs : les arbres du village étaient à eux seuls ~40 % du travail de la carte graphique.
-- Loin de la caméra, chaque arbre est remplacé chez le joueur par une version plus légère, construite dans Blender
-- avec la même graine (mêmes branches, même silhouette, blender/arbres_lod.py) :
--   niveau 1 (ReplicatedStorage › ArbresLOD,  assets/ArbresLOD.fbx)  au-delà de LOIN : ~3 fois moins de triangles ;
--   niveau 2 (ReplicatedStorage › ArbresLOD2, assets/ArbresLOD2.fbx) : ~5 à 9 fois moins de triangles, au-delà de
--   TRES_LOIN (pins et sapins : identiques au détail dès ~200 pixels de haut ; saules : seulement sous ~40 pixels,
--   leur rideau s'éclaircit un peu).
-- Chaque version a la même boîte englobante que la pièce détaillée : la copie prend exactement sa place
-- (CFrame, Size, couleur, matière, ombre). De près, l'arbre détaillé revient (écart LOIN / PRES : pas de clignotement).
-- Rien n'est répliqué : le serveur et les autres joueurs ne voient aucune différence.
-- Streaming : quand l'arbre détaillé est déchargé (mine privée, grottes, petits appareils), ses copies restent en place
-- et visibles (l'horizon garde ses arbres) ; au retour, l'arbre rechargé reprend les mêmes copies (repérées par
-- nom + position) au lieu d'en recréer des milliers d'un coup : la sortie de mine faisait des images de 250 à 325 ms.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LOIN, PRES = 120, 105 -- niveau 1 au-delà de LOIN, retour au détail en deçà de PRES
-- niveau 2 au-delà de TRES_LOIN (selon l'espèce), retour au niveau 1 en deçà de TRES_LOIN - ECART
local TRES_LOIN = {Pin = 180, Sapin = 180, Saule = 300}
local ECART = 20
local PERIODE = 0.25 -- s entre deux passes sur les arbres
local CREATIONS_PAR_IMAGE = 60 -- copies créées au plus par image (pas d'à-coup à l'arrivée)

local source = ReplicatedStorage:WaitForChild("ArbresLOD", 60)
if not source then
	return -- modèles pas importés : les arbres restent détaillés, rien ne casse
end
local modeles: {{[string]: MeshPart}} = {{}, {}}
for niveau, dossierSource in {source, ReplicatedStorage:FindFirstChild("ArbresLOD2")} do
	for _, d in dossierSource:GetDescendants() do
		if d:IsA("MeshPart") then
			modeles[niveau][d.Name] = d
		end
	end
end
local carte = workspace:WaitForChild("Carte", 120)
if not carte or next(modeles[1]) == nil then
	return
end
-- 14/12 : le serveur retire d'abord une partie des arbres du fond (AllegementArbres.server). Sans cette attente, un
-- arbre retiré passerait pour un arbre déchargé et sa copie légère resterait affichée.
local debutAttente = os.clock()
while not workspace:GetAttribute("ArbresEclaircis") and os.clock() - debutAttente < 90 do
	task.wait(0.25)
end

local dossier = Instance.new("Folder")
dossier.Name = "ArbresLointains"
dossier.Parent = workspace

type Copies = {[number]: MeshPart} -- [1] = niveau 1, [2] = niveau 2 (absent si pas importé)
type Arbre = {cle: Instance, details: {MeshPart}, niveau: number, position: Vector3, tresLoin: number}
local arbres: {[Instance]: Arbre} = {}
local arbreDuDetail: {[MeshPart]: Arbre} = {}
local copiesDu: {[MeshPart]: Copies} = {}
local opacite: {[Copies]: number} = {} -- transparence de la pièce détaillée, reprise par la copie affichée
local aCreer: {MeshPart} = {}
local reserve: {[string]: Copies} = {} -- copies dont l'arbre détaillé est déchargé, par repère

local function repere(detail: MeshPart): string
	local p = detail.Position
	return string.format("%s|%.1f|%.1f|%.1f", detail.Name, p.X, p.Y, p.Z)
end

local function estArbre(p: Instance): boolean
	if not p:IsA("MeshPart") or not modeles[1][p.Name] then
		return false
	end
	local prefixe = string.match(p.Name, "^(%a+)%d+_")
	return prefixe == "Pin" or prefixe == "Sapin" or prefixe == "Saule"
end

-- niveau voulu selon la distance ; `actuel` donne l'hystérésis (nil : premier calcul)
local function niveauPour(actuel: number?, d: number, tresLoin: number): number
	if actuel == 2 then
		return if d < PRES then 0 elseif d < tresLoin - ECART then 1 else 2
	elseif actuel == 1 then
		return if d < PRES then 0 elseif d > tresLoin then 2 else 1
	end
	return if d > tresLoin then 2 elseif d > LOIN then 1 else 0
end

local function copier(modele: MeshPart?, detail: MeshPart): MeshPart?
	if not modele or detail.MeshSize.Magnitude == 0 then
		return nil
	end
	local l = modele:Clone()
	l.Anchored = true
	l.CanCollide, l.CanQuery, l.CanTouch = false, false, false
	l.Color, l.Material, l.MaterialVariant = detail.Color, detail.Material, detail.MaterialVariant
	l.Reflectance, l.CastShadow = detail.Reflectance, detail.CastShadow
	l.Size = detail.Size * l.MeshSize / detail.MeshSize
	l.CFrame = detail.CFrame
	l.Transparency = 1
	l.Parent = dossier
	return l
end

-- montre la copie du niveau voulu (ou la plus proche disponible) et cache les autres
local function montrer(c: Copies, voulu: number): number
	local montre = if voulu == 2 and c[2] then 2 elseif voulu >= 1 and c[1] then 1 else 0
	for niveau = 1, 2 do
		local l = c[niveau]
		if l then
			l.Transparency = if niveau == montre then opacite[c] or 0 else 1
		end
	end
	return montre
end

local function afficher(a: Arbre, detail: MeshPart)
	local c = copiesDu[detail]
	if not c then
		detail.LocalTransparencyModifier = 0
		return
	end
	opacite[c] = detail.Transparency
	detail.LocalTransparencyModifier = if montrer(c, a.niveau) > 0 then 1 else 0
end

-- arbre détaillé déchargé (streaming) : ses copies restent affichées et attendent son retour
local function retirer(detail: MeshPart)
	local a = arbreDuDetail[detail]
	if not a then
		return
	end
	arbreDuDetail[detail] = nil
	local i = table.find(a.details, detail)
	if i then
		table.remove(a.details, i)
	end
	local c = copiesDu[detail]
	if c then
		copiesDu[detail] = nil
		local r = repere(detail)
		if reserve[r] then
			for _, l in c do
				l:Destroy()
			end
			opacite[c] = nil
		else
			reserve[r] = c
			montrer(c, 2) -- déchargé = loin
		end
	end
	if #a.details == 0 and arbres[a.cle] == a then
		arbres[a.cle] = nil
	end
end

local function ajouter(p: Instance)
	if not estArbre(p) then
		return
	end
	local detail = p :: MeshPart
	local cle = detail.Parent
	if not cle or arbreDuDetail[detail] then
		return
	end
	local a = arbres[cle]
	if not a then
		-- déjà loin à l'arrivée (retour de mine) : version légère tout de suite, sans passer par le détail
		local cam = workspace.CurrentCamera
		local d = if cam then (detail.Position - cam.CFrame.Position).Magnitude else 0
		local tresLoin = TRES_LOIN[string.match(detail.Name, "^(%a+)")] or 300
		a = {cle = cle, details = {}, niveau = niveauPour(nil, d, tresLoin), position = detail.Position, tresLoin = tresLoin}
		arbres[cle] = a
	end
	table.insert(a.details, detail)
	arbreDuDetail[detail] = a
	local r = repere(detail)
	local c = reserve[r]
	if c then
		reserve[r] = nil
		copiesDu[detail] = c
		afficher(a, detail)
	else
		table.insert(aCreer, detail)
	end
	detail.AncestryChanged:Connect(function(_, parent)
		if parent == nil or not detail:IsDescendantOf(workspace) then
			retirer(detail)
		end
	end)
end

for _, d in carte:GetDescendants() do
	ajouter(d)
end
carte.DescendantAdded:Connect(function(d)
	if d:IsA("MeshPart") then
		task.defer(ajouter, d) -- laisse arriver le nom et la taille définitifs
	end
end)

-- création étalée des copies
RunService.Heartbeat:Connect(function()
	local n = 0
	while n < CREATIONS_PAR_IMAGE and #aCreer > 0 do
		local detail = table.remove(aCreer) :: MeshPart
		local a = arbreDuDetail[detail]
		if a and not copiesDu[detail] and detail:IsDescendantOf(workspace) then
			local c: Copies = {}
			c[1] = copier(modeles[1][detail.Name], detail)
			c[2] = copier(modeles[2][detail.Name], detail)
			if c[1] or c[2] then
				copiesDu[detail] = c
				afficher(a, detail)
			end
			n += 2
		end
	end
end)

-- bascule selon la distance à la caméra
while true do
	task.wait(PERIODE)
	local cam = workspace.CurrentCamera
	if cam then
		local oeil = cam.CFrame.Position
		for _, a in arbres do
			local niveau = niveauPour(a.niveau, (a.position - oeil).Magnitude, a.tresLoin)
			if niveau ~= a.niveau then
				a.niveau = niveau
				for _, detail in a.details do
					afficher(a, detail)
				end
			end
		end
	end
end
