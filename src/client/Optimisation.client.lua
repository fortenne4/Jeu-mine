--!strict
-- Optimisation · CLIENT (10/12) : allège l'affichage pour les téléphones et les PC faibles, sans rien retirer du jeu.
--  • (les lumières restent toujours allumées : on doit voir de loin les zones éclairées, demande de l'équipe 10/12)
--  • particules, faisceaux (Beam) et traînées (Trail) coupés loin de la caméra ;
--  • petits décors de la carte (fleurs, planches, cailloux…) : plus d'ombre projetée (invisible à l'œil, coûteux en Future) ;
--  • mode léger automatique : si le jeu tourne sous ~28 images/s (ou graphismes réglés bas), rayons de soleil,
--    bloom, ombres du soleil et herbe animée coupés, distances raccourcies.
-- On ne rallume QUE ce que ce script a éteint ; si un autre script change l'objet entre-temps, on le lui laisse.
-- Attribut « SansOptimisation » sur un objet ou un ancêtre : ignoré.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local joueur = Players.LocalPlayer

local DISTANCE_LUMIERE = 130
local DISTANCE_EFFETS = 150
local DISTANCE_LUMIERE_LEGER = 90
local DISTANCE_EFFETS_LEGER = 100
local TAILLE_SANS_OMBRE = 3.2 -- plus grande dimension (studs) sous laquelle un décor de la carte ne projette plus d'ombre
local PERIODE = 0.4
local FPS_LENT = 28

local leger = false

-- ===== Lumières et effets suivis =====
type Suivi = {objet: Instance, connexion: RBXScriptConnection?}
local suivis: {[Instance]: Suivi} = {}
local eteints: {[Instance]: boolean} = {}
local nousMemes = false

local function exclu(o: Instance): boolean
	local camera = workspace.CurrentCamera
	if camera and o:IsDescendantOf(camera) then return true end
	local a: Instance? = o.Parent
	while a and a ~= workspace do
		if a:GetAttribute("SansOptimisation") or a:IsA("Tool") or a:IsA("Accessory") then return true end
		if a:IsA("Model") and Players:GetPlayerFromCharacter(a) then return true end
		if string.find(a.Name, "Cinematique") then return true end
		a = a.Parent
	end
	return o:GetAttribute("SansOptimisation") == true
end

local function position(o: Instance): Vector3?
	local p: Instance? = o.Parent
	if o:IsA("Beam") or o:IsA("Trail") then
		local at = (o :: any).Attachment0 :: Attachment?
		return if at then at.WorldPosition else nil
	end
	if p and p:IsA("BasePart") then return p.Position end
	if p and p:IsA("Attachment") then return p.WorldPosition end
	return nil
end

local function estEffet(o: Instance): boolean
	return o:IsA("ParticleEmitter") or o:IsA("Beam") or o:IsA("Trail")
end

local function liberer(o: Instance)
	local s = suivis[o]
	if s and s.connexion then
		s.connexion:Disconnect()
		s.connexion = nil
	end
	eteints[o] = nil
end

local function eteindre(o: Instance)
	local s = suivis[o]
	if not s then return end
	nousMemes = true;
	(o :: any).Enabled = false
	nousMemes = false
	eteints[o] = true
	-- un autre script le change pendant qu'il est éteint : on ne le rallumera pas nous-mêmes
	s.connexion = o:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not nousMemes then liberer(o) end
	end)
end

local function rallumer(o: Instance)
	liberer(o)
	nousMemes = true;
	(o :: any).Enabled = true
	nousMemes = false
end

-- ===== Ombres des petits décors =====
local carte: Instance? = nil
local function sansOmbre(p: BasePart)
	if not p.CastShadow or CollectionService:HasTag(p, "BlocMine") or CollectionService:HasTag(p, "Minerai") then return end
	local t = p.Size
	if math.max(t.X, t.Y, t.Z) <= TAILLE_SANS_OMBRE then
		p.CastShadow = false
	end
end

local function ajouter(o: Instance)
	if estEffet(o) then
		if not suivis[o] and not exclu(o) then
			suivis[o] = {objet = o}
		end
	elseif carte and o:IsA("BasePart") and o:IsDescendantOf(carte) then
		sansOmbre(o)
	end
end

local function retirer(o: Instance)
	if suivis[o] then
		liberer(o)
		suivis[o] = nil
	end
end

workspace.DescendantAdded:Connect(ajouter)
workspace.DescendantRemoving:Connect(retirer)
task.spawn(function()
	carte = workspace:WaitForChild("Carte", 120)
	local n = 0
	for _, o in workspace:GetDescendants() do
		ajouter(o)
		n += 1
		if n % 2000 == 0 then task.wait() end -- démarrage étalé : pas de gel au chargement
	end
end)

-- ===== Boucle : éteindre loin, rallumer près =====
task.spawn(function()
	while true do
		task.wait(PERIODE)
		local camera = workspace.CurrentCamera
		if not camera then continue end
		local oeil = camera.CFrame.Position
		local dLumiere = if leger then DISTANCE_LUMIERE_LEGER else DISTANCE_LUMIERE
		local dEffets = if leger then DISTANCE_EFFETS_LEGER else DISTANCE_EFFETS
		local n = 0
		for o in suivis do
			local p = position(o)
			if p then
				local portee = if o:IsA("Light") then dLumiere else dEffets
				local loin = (p - oeil).Magnitude > portee
				if loin and not eteints[o] and (o :: any).Enabled then
					eteindre(o)
				elseif not loin and eteints[o] then
					rallumer(o)
				end
			end
			n += 1
			if n % 1500 == 0 then task.wait() end
		end
	end
end)

-- ===== Mode léger automatique =====
local function passerLeger()
	if leger then return end
	leger = true
	for _, e in Lighting:GetChildren() do
		if e:IsA("SunRaysEffect") or e:IsA("BloomEffect") then
			e.Enabled = false
		end
	end
	Lighting.ChildAdded:Connect(function(e)
		if e:IsA("SunRaysEffect") or e:IsA("BloomEffect") then
			(e :: any).Enabled = false
		end
	end)
	-- 10/12 : plus d'ombres du soleil ni d'herbe animée (les plus coûteux pour un petit appareil)
	Lighting.GlobalShadows = false
	pcall(function()
		(workspace.Terrain :: any).Decoration = false
	end)
	joueur:SetAttribute("ModeLeger", true)
end

-- graphismes réglés bas par le joueur (1 à 3 sur 10 ; 0 = automatique)
pcall(function()
	local reglages = UserSettings():GetService("UserGameSettings")
	local niveau = reglages.SavedQualityLevel.Value
	if niveau > 0 and niveau <= 3 then passerLeger() end
end)

-- images/s mesurées : deux fenêtres de 6 s d'affilée sous FPS_LENT → mode léger (une fois passé, on y reste)
task.spawn(function()
	task.wait(20) -- pas pendant le chargement
	local lentes = 0
	while not leger do
		local images, debut = 0, os.clock()
		local c = RunService.RenderStepped:Connect(function() images += 1 end)
		task.wait(6)
		c:Disconnect()
		local fps = images / (os.clock() - debut)
		lentes = if fps < FPS_LENT then lentes + 1 else 0
		if lentes >= 2 then passerLeger() end
	end
end)
