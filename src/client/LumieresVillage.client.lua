-- Lumières du village adaptées à la densité : plus il y a de lanternes proches, moins chacune éclaire.
-- Une lanterne isolée garde sa valeur. Valeur d'origine gardée dans l'attribut « LuminositeOrigine » (jamais cumulé).
-- Le facteur est publié dans l'attribut « FacteurDensite » (lu par Animations.client.lua pour le scintillement).
-- Attribut « SansDensite » sur une lumière ou un ancêtre : ignorée.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local RAYON = 16
local K = 0.45
local FACTEUR_MIN = 0.4
local ASSOMBRIR_NEON = 0.5 -- part de la baisse appliquée à l'éclat des pièces Neon de la lanterne
local POIDS_REFERENCE = 25 -- Brightness × Range d'une lanterne normale (2,2 × 14 ≈ 31) : poids 1
local ZONE_MIN = Vector3.new(-300, -20, -176)
local ZONE_MAX = Vector3.new(300, 160, 300)
local DELAI_RECALCUL = 0.6
local EXPOSITION_MAX = 0.05
local BLOOM_MAX = 0.5
local BLOOM_SEUIL = 2

type Info = {position: Vector3, origine: number, appliquee: number, neons: {BasePart}, connexion: RBXScriptConnection?}
local lumieres: {[Light]: Info} = {}
local recalculPrevu = false

local function dansZone(p: Vector3): boolean
	return p.X >= ZONE_MIN.X and p.X <= ZONE_MAX.X and p.Y >= ZONE_MIN.Y and p.Y <= ZONE_MAX.Y
		and p.Z >= ZONE_MIN.Z and p.Z <= ZONE_MAX.Z
end

local function positionDe(l: Light): Vector3?
	local parent = l.Parent
	if parent and parent:IsA("BasePart") then return parent.Position end
	if parent and parent:IsA("Attachment") then return parent.WorldPosition end
	return nil
end

local function exclue(l: Light): boolean
	local camera = workspace.CurrentCamera
	if camera and l:IsDescendantOf(camera) then return true end
	local a: Instance? = l
	while a and a ~= workspace do
		if a:GetAttribute("SansDensite") or a:IsA("Tool") or a:IsA("Accessory") then return true end
		if a:IsA("Model") and (a:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(a)) then return true end
		if a.Name:find("Cinematique") then return true end
		a = a.Parent
	end
	return false
end

local function neonsDe(l: Light): {BasePart}
	local liste = {}
	local parent = l.Parent
	local modele = parent and parent:FindFirstAncestorOfClass("Model")
	local pieces = if modele and #modele:GetChildren() <= 30 then modele:GetChildren() else {parent}
	for _, p in pieces do
		if p and p:IsA("BasePart") and p.Material == Enum.Material.Neon then
			if not p:GetAttribute("CouleurOrigine") then p:SetAttribute("CouleurOrigine", p.Color) end
			table.insert(liste, p)
		end
	end
	return liste
end

local function cle(p: Vector3): Vector3
	return Vector3.new(math.floor(p.X / RAYON), math.floor(p.Y / RAYON), math.floor(p.Z / RAYON))
end

local function recalculer()
	recalculPrevu = false
	local grille: {[Vector3]: {Light}} = {}
	for l, info in lumieres do
		local c = cle(info.position)
		local case = grille[c]
		if not case then case = {}; grille[c] = case end
		table.insert(case, l)
	end
	for l, info in lumieres do
		local c, voisins = cle(info.position), 0
		for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
			local case = grille[c + Vector3.new(dx, dy, dz)]
			if not case then continue end
			for _, autre in case do
				if autre == l then continue end
				local o = lumieres[autre]
				local d = (o.position - info.position).Magnitude
				if d < RAYON then
					voisins += (1 - d / RAYON) * math.min(1, o.origine * autre.Range / POIDS_REFERENCE)
				end
			end
		end end end
		local f = math.clamp(1 / (1 + K * voisins), FACTEUR_MIN, 1)
		l:SetAttribute("FacteurDensite", f)
		info.appliquee = info.origine * f
		l.Brightness = info.appliquee
		local sombre = (1 - f) * ASSOMBRIR_NEON
		for _, p in info.neons do
			local origine = p:GetAttribute("CouleurOrigine")
			if typeof(origine) == "Color3" then p.Color = origine:Lerp(Color3.new(), sombre) end
		end
	end
end

local function planifier()
	if recalculPrevu then return end
	recalculPrevu = true
	task.delay(DELAI_RECALCUL, recalculer)
end

local function retirer(l: Instance)
	local info = lumieres[l :: Light]
	if not info then return end
	if info.connexion then info.connexion:Disconnect() end
	lumieres[l :: Light] = nil
	planifier()
end

local function ajouter(l: Light)
	if lumieres[l] or not l.Enabled then return end
	local position = positionDe(l)
	if not position or not dansZone(position) or exclue(l) then return end
	local origine = l:GetAttribute("LuminositeOrigine")
	if typeof(origine) ~= "number" then
		if l.Brightness <= 0 then return end
		origine = l.Brightness
		l:SetAttribute("LuminositeOrigine", origine)
	end
	local info: Info = {position = position, origine = origine :: number, appliquee = l.Brightness, neons = neonsDe(l)}
	lumieres[l] = info
	if not CollectionService:HasTag(l, "LueurLanterne") then
		-- un autre script change la luminosité (serveur, tween) : nouvelle origine, même facteur
		info.connexion = l:GetPropertyChangedSignal("Brightness"):Connect(function()
			if math.abs(l.Brightness - info.appliquee) < 1e-3 then return end
			local f = l:GetAttribute("FacteurDensite") or 1
			info.origine = l.Brightness
			l:SetAttribute("LuminositeOrigine", info.origine)
			info.appliquee = info.origine * f
			l.Brightness = info.appliquee
		end)
	end
	planifier()
end

local function candidat(d: Instance)
	if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
		task.delay(1, function()
			if d.Parent then ajouter(d :: Light) end
		end)
	end
end

-- Ambiance du village (place figée : Ambiance.lua n'est plus rejoué) : moins d'exposition et de halo
local Lighting = game:GetService("Lighting")
Lighting.ExposureCompensation = math.min(Lighting.ExposureCompensation, EXPOSITION_MAX)
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
if bloom then
	bloom.Intensity = math.min(bloom.Intensity, BLOOM_MAX)
	bloom.Threshold = math.max(bloom.Threshold, BLOOM_SEUIL)
end

-- Armures exposées : sans reflet, les pièces claires (diamant…) ne virent plus au blanc sous le feu de la forge
local function matifier(d: Instance)
	if d:IsA("BasePart") and d.Reflectance > 0 then d.Reflectance = 0 end
end
task.spawn(function()
	local expo = workspace:WaitForChild("PorteArmures", 120)
	if not expo then return end
	expo.DescendantAdded:Connect(matifier)
	for _, d in expo:GetDescendants() do matifier(d) end
end)

workspace.DescendantAdded:Connect(candidat)
workspace.DescendantRemoving:Connect(function(d)
	if lumieres[d :: any] then retirer(d) end
end)
for i, d in workspace:GetDescendants() do
	candidat(d)
	if i % 4000 == 0 then task.wait() end
end
