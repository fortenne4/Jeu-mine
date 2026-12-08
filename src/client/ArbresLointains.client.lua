-- Arbres lointains (niveau de détail) · SCRIPT CLIENT
-- Un pin, un sapin ou un saule détaillé pèse 50 000 à 95 000 triangles, et Roblox ne l'allège presque pas
-- avant ~300 studs : les arbres du village étaient à eux seuls ~40 % du travail de la carte graphique.
-- Loin de la caméra, chaque arbre est remplacé chez le joueur par sa version légère (ReplicatedStorage › ArbresLOD,
-- assets/ArbresLOD.fbx, blender/arbres_lod.py) : même graine, mêmes branches, même silhouette, ~3 fois moins de
-- triangles. Les deux versions ont la même boîte englobante, donc la pièce légère prend exactement la place
-- (CFrame, Size, couleur, matière) de la pièce détaillée. De près (< PRES studs), l'arbre détaillé revient.
-- Rien n'est répliqué : le serveur et les autres joueurs ne voient aucune différence.
-- Streaming : quand l'arbre détaillé est déchargé (mine privée, grottes), sa copie légère reste en place et visible
-- (l'horizon garde ses arbres) ; au retour, l'arbre rechargé reprend la même copie (repérée par nom + position)
-- au lieu d'en recréer 3 500 d'un coup : la sortie de mine faisait des images de 250 à 325 ms (mesuré le 08/12).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LOIN = 120 -- au-delà : version légère
local PRES = 105 -- en deçà : version détaillée (écart = pas de clignotement à la limite)
local PERIODE = 0.25 -- s entre deux passes sur les arbres
local CREATIONS_PAR_IMAGE = 60 -- pièces légères créées au plus par image (pas d'à-coup à l'arrivée)

local source = ReplicatedStorage:WaitForChild("ArbresLOD", 60)
if not source then
	return -- modèles pas importés : les arbres restent détaillés, rien ne casse
end
local legeres: {[string]: MeshPart} = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		legeres[d.Name] = d
	end
end
local carte = workspace:WaitForChild("Carte", 120)
if not carte or next(legeres) == nil then
	return
end

local dossier = Instance.new("Folder")
dossier.Name = "ArbresLointains"
dossier.Parent = workspace

type Arbre = {cle: Instance, details: {MeshPart}, legers: {[MeshPart]: MeshPart}, loin: boolean, position: Vector3?}
local arbres: {[Instance]: Arbre} = {}
local arbreDuDetail: {[MeshPart]: Arbre} = {}
local aCreer: {MeshPart} = {}
local reserve: {[string]: MeshPart} = {} -- copies légères dont l'arbre détaillé est déchargé, par repère
local opacite: {[MeshPart]: number} = {} -- transparence voulue de chaque copie quand elle est affichée

local function repere(detail: MeshPart): string
	local p = detail.Position
	return string.format("%s|%.1f|%.1f|%.1f", detail.Name, p.X, p.Y, p.Z)
end

local function estArbre(p: Instance): boolean
	if not p:IsA("MeshPart") or not legeres[p.Name] then
		return false
	end
	local prefixe = string.match(p.Name, "^(%a+)%d+_")
	return prefixe == "Pin" or prefixe == "Sapin" or prefixe == "Saule"
end

local function creerLeger(detail: MeshPart): MeshPart?
	local modele = legeres[detail.Name]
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

local function afficher(a: Arbre, detail: MeshPart)
	local l = a.legers[detail]
	if l then
		opacite[l] = detail.Transparency
	end
	if a.loin and l then
		detail.LocalTransparencyModifier = 1
		l.Transparency = detail.Transparency
	else
		detail.LocalTransparencyModifier = 0
		if l then
			l.Transparency = 1
		end
	end
end

-- arbre détaillé déchargé (streaming) : sa copie légère reste affichée et attend son retour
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
	local l = a.legers[detail]
	if l then
		a.legers[detail] = nil
		local r = repere(detail)
		if reserve[r] then
			l:Destroy()
			opacite[l] = nil
		else
			reserve[r] = l
			l.Transparency = opacite[l] or 0
		end
	end
	if #a.details == 0 then
		if arbres[a.cle] == a then
			arbres[a.cle] = nil
		end
	end
end

local function ajouter(p: Instance)
	if not estArbre(p) then
		return
	end
	local detail = p :: MeshPart
	local cle = detail.Parent
	if not cle then
		return
	end
	local a = arbres[cle]
	if not a then
		-- déjà loin à l'arrivée (retour de mine) : version légère tout de suite, sans passer par le détail
		local cam = workspace.CurrentCamera
		local loin = cam ~= nil and (detail.Position - cam.CFrame.Position).Magnitude > LOIN
		a = {cle = cle, details = {}, legers = {}, loin = loin, position = nil}
		arbres[cle] = a
	end
	if arbreDuDetail[detail] then
		return
	end
	table.insert(a.details, detail)
	arbreDuDetail[detail] = a
	a.position = a.position or detail.Position
	local r = repere(detail)
	local l = reserve[r]
	if l then
		reserve[r] = nil
		a.legers[detail] = l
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

local function arbreDe(detail: MeshPart): Arbre?
	return arbreDuDetail[detail]
end

-- création étalée des pièces légères
game:GetService("RunService").Heartbeat:Connect(function()
	local n = 0
	while n < CREATIONS_PAR_IMAGE and #aCreer > 0 do
		local detail = table.remove(aCreer) :: MeshPart
		local a = arbreDe(detail)
		if a and not a.legers[detail] and detail:IsDescendantOf(workspace) then
			local l = creerLeger(detail)
			if l then
				a.legers[detail] = l
				afficher(a, detail)
			end
			n += 1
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
			local pos = a.position
			if pos then
				local d = (pos - oeil).Magnitude
				local loin = if a.loin then d > PRES else d > LOIN
				if loin ~= a.loin then
					a.loin = loin
					for _, detail in a.details do
						afficher(a, detail)
					end
				end
			end
		end
	end
end
