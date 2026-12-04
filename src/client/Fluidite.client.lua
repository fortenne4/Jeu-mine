--!strict
-- Fluidité de l'affichage · SCRIPT CLIENT (voir aussi serveur › Fluidite.server.lua)
-- Interfaces 3D du décor (SurfaceGui / BillboardGui posées dans le workspace) : sans distance maximale
-- (MaxDistance = 0), Roblox les dessine même à l'autre bout de la carte. On leur donne une distance
-- d'affichage proportionnelle à leur taille : un grand panneau reste visible de loin, une petite étiquette
-- disparaît seulement quand son texte n'est plus lisible (quelques pixels à l'écran).
--   distance = max(DISTANCE_MIN, FACTEUR × plus grande dimension en studs)
-- Ne touche jamais une interface qui a déjà une distance, qui est « toujours devant » (AlwaysOnTop : repères
-- d'objectif) ou qui porte l'attribut « DistanceLibre » (sur elle ou un ancêtre).
-- Mesuré dans Studio : 163 interfaces 3D chargées au spawn, dont 130 sans distance maximale.

local DISTANCE_MIN = 150 -- studs
local FACTEUR = 40 -- studs de distance par stud de taille (panneau de 10 studs : 400 studs)

local function libre(d: Instance): boolean
	local a: Instance? = d
	while a and a ~= workspace do
		if a:GetAttribute("DistanceLibre") then
			return true
		end
		a = a.Parent
	end
	return false
end

local function taille(gui: SurfaceGui | BillboardGui): number
	if gui:IsA("BillboardGui") then
		-- taille en studs (Scale) ; une étiquette en pixels garde la distance minimale
		return math.max(gui.Size.X.Scale, gui.Size.Y.Scale)
	end
	local support = gui.Adornee or gui.Parent
	if support and support:IsA("BasePart") then
		local s = support.Size
		return math.max(s.X, s.Y, s.Z)
	end
	return 0
end

local function regler(d: Instance)
	if not (d:IsA("SurfaceGui") or d:IsA("BillboardGui")) then
		return
	end
	local gui = d :: SurfaceGui | BillboardGui
	if gui.MaxDistance > 0 or gui.AlwaysOnTop or libre(gui) then
		return
	end
	gui.MaxDistance = math.max(DISTANCE_MIN, FACTEUR * taille(gui))
end

workspace.DescendantAdded:Connect(function(d)
	if d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
		task.defer(regler, d) -- les scripts règlent souvent la taille et l'Adornee juste après le rattachement
	end
end)
for i, d in workspace:GetDescendants() do
	regler(d)
	if i % 4000 == 0 then
		task.wait()
	end
end
