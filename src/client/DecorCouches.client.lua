--!strict
-- Identité des couches de la mine privée · SCRIPT CLIENT (13/12).
-- 1. Ambiance : une teinte de lumière propre à chaque couche (attribut « CoucheMine » du joueur, RemonterMine.server),
--    qui change en douceur quand on descend. Effet local « AmbianceCouche » (n'a rien à voir avec les effets du monde
--    que gère LumiereSouterraine).
-- 2. Lumières naturelles : environ 1,8 % des blocs de roche portent un petit détail qui brille, propre à la couche
--    (champignons, mica, lichen, braises, glace, cristaux, lave, étoiles). Toujours les mêmes blocs (tirage sur la
--    case du bloc), seulement sur une face à l'air libre, seulement près de la caméra (RAYON), et seules les
--    LUMIERES_MAX sources les plus proches éclairent vraiment (PointLight faible, sans ombre). Tout est local.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local joueur = Players.LocalPlayer

-- ================= Réglages =================
local RAYON = 40 -- studs autour de la caméra
local MARGE = 8 -- on ne retire qu'un peu plus loin (pas de clignotement en bordure)
local PERIODE = 0.4
local CHANCE = 0.03 -- part des blocs qui portent un détail lumineux
local LUMIERES_MAX = 6
local PORTEE_LUMIERE = 26 -- au-delà, le détail brille sans éclairer

local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end

type Style = {teinte: Color3, saturation: number, lueur: Color3, lumiere: number, genre: string}
-- index = palier de la couche (CouchesMine.LISTE : 1 Terre battue … 8 Néant)
local STYLES: {Style} = {
	{teinte = rgb(255, 241, 226), saturation = 0.02, lueur = rgb(120, 255, 190), lumiere = 0.7, genre = "champignons"},
	{teinte = rgb(255, 242, 214), saturation = 0.04, lueur = rgb(255, 214, 120), lumiere = 0.55, genre = "mica"},
	{teinte = rgb(236, 242, 252), saturation = -0.04, lueur = rgb(150, 210, 255), lumiere = 0.6, genre = "lichen"},
	{teinte = rgb(242, 234, 246), saturation = -0.02, lueur = rgb(255, 120, 50), lumiere = 0.8, genre = "braises"},
	{teinte = rgb(226, 241, 255), saturation = 0.03, lueur = rgb(170, 230, 255), lumiere = 0.75, genre = "glace"},
	{teinte = rgb(242, 230, 255), saturation = 0.08, lueur = rgb(200, 120, 255), lumiere = 0.9, genre = "cristaux"},
	{teinte = rgb(255, 228, 214), saturation = 0.06, lueur = rgb(255, 90, 30), lumiere = 1.0, genre = "lave"},
	{teinte = rgb(234, 224, 252), saturation = 0.05, lueur = rgb(220, 190, 255), lumiere = 0.7, genre = "etoiles"},
}

-- ================= 1. Ambiance par couche =================
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "AmbianceCouche"
cc.Enabled = true
cc.Parent = Lighting
local tweenCC: Tween? = nil
local function ambiance()
	local index = joueur:GetAttribute("CoucheMine")
	local style = if typeof(index) == "number" then STYLES[index] else nil
	local but = if style then {TintColor = style.teinte, Saturation = style.saturation}
		else {TintColor = Color3.new(1, 1, 1), Saturation = 0}
	if tweenCC then tweenCC:Cancel() end
	tweenCC = TweenService:Create(cc, TweenInfo.new(2.5, Enum.EasingStyle.Sine), but)
	;(tweenCC :: Tween):Play()
end
joueur:GetAttributeChangedSignal("CoucheMine"):Connect(ambiance)
ambiance()

-- ================= 2. Détails lumineux =================
local function partie(parent: Instance, taille: Vector3, cf: CFrame, couleur: Color3, materiau: Enum.Material, boule: boolean?): Part
	local p = Instance.new("Part")
	p.Name = "LueurCouche"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = materiau
	if boule then p.Shape = Enum.PartType.Ball end
	p.Parent = parent
	return p
end

-- Repère d'une face du bloc : X, Y dans la face, Z vers l'extérieur (n, repère local du bloc)
local function repereFace(bloc: BasePart, n: Vector3): CFrame
	local haut = if math.abs(n.Y) > 0.9 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
	local droite = haut:Cross(n).Unit
	haut = n:Cross(droite).Unit
	local local_ = CFrame.fromMatrix(n * (bloc.Size.Y / 2), droite, haut, n)
	return bloc.CFrame * local_
end

local function construire(genre: string, f: CFrame, r: Random, couleur: Color3, parent: Instance): {Part}
	local liste = {}
	local function ajouter(p: Part) table.insert(liste, p) end
	local function pos(): (number, number) return r:NextNumber(-0.55, 0.55), r:NextNumber(-0.55, 0.55) end
	if genre == "champignons" then
		for _ = 1, r:NextInteger(2, 3) do
			local u, v = pos()
			local tige = r:NextNumber(0.25, 0.45)
			ajouter(partie(parent, Vector3.new(0.1, 0.1, tige), f * CFrame.new(u, v, tige / 2), rgb(210, 200, 180), M.SmoothPlastic))
			local d = r:NextNumber(0.26, 0.4)
			ajouter(partie(parent, Vector3.new(d, d, d * 0.55), f * CFrame.new(u, v, tige), couleur, M.Neon, true))
		end
	elseif genre == "mica" then
		for _ = 1, r:NextInteger(3, 5) do
			local u, v = pos()
			local s = r:NextNumber(0.12, 0.24)
			ajouter(partie(parent, Vector3.new(s, s, 0.04), f * CFrame.new(u, v, 0.02) * CFrame.Angles(0, 0, r:NextNumber(0, 3)), couleur, M.Neon))
		end
	elseif genre == "lichen" then
		for _ = 1, r:NextInteger(2, 3) do
			local u, v = pos()
			ajouter(partie(parent, Vector3.new(r:NextNumber(0.35, 0.7), r:NextNumber(0.25, 0.5), 0.05),
				f * CFrame.new(u, v, 0.025) * CFrame.Angles(0, 0, r:NextNumber(0, 3)), couleur, M.Neon))
		end
	elseif genre == "braises" or genre == "lave" then
		local n = if genre == "lave" then 3 else 2
		local a0 = r:NextNumber(0, 3)
		for k = 1, n do
			local u, v = pos()
			ajouter(partie(parent, Vector3.new(r:NextNumber(0.8, 1.5), if genre == "lave" then 0.14 else 0.08, 0.04),
				f * CFrame.new(u * 0.6, v * 0.6, 0.02) * CFrame.Angles(0, 0, a0 + k * r:NextNumber(0.6, 1.4)), couleur, M.Neon))
		end
	elseif genre == "glace" then
		local u, v = pos()
		ajouter(partie(parent, Vector3.new(0.9, 0.7, 0.3), f * CFrame.new(u * 0.5, v * 0.5, 0.15) * CFrame.Angles(0, 0, r:NextNumber(0, 1)),
			rgb(200, 235, 255), M.Glass))
		ajouter(partie(parent, Vector3.new(0.35, 0.25, 0.12), f * CFrame.new(u * 0.5, v * 0.5, 0.16), couleur, M.Neon))
	elseif genre == "cristaux" then
		local u0, v0 = pos()
		for _ = 1, r:NextInteger(2, 4) do
			local l = r:NextNumber(0.5, 1.0)
			ajouter(partie(parent, Vector3.new(0.18, 0.18, l),
				f * CFrame.new(u0 + r:NextNumber(-0.2, 0.2), v0 + r:NextNumber(-0.2, 0.2), 0)
					* CFrame.Angles(r:NextNumber(-0.5, 0.5), r:NextNumber(-0.5, 0.5), r:NextNumber(0, 3)) * CFrame.new(0, 0, l / 2),
				couleur, M.Neon))
		end
	else -- étoiles du Néant : points et petite rune
		for _ = 1, r:NextInteger(3, 5) do
			local u, v = pos()
			local s = r:NextNumber(0.07, 0.14)
			ajouter(partie(parent, Vector3.new(s, s, s), f * CFrame.new(u, v, 0.04), couleur, M.Neon, true))
		end
		local u, v = pos()
		ajouter(partie(parent, Vector3.new(0.5, 0.06, 0.03), f * CFrame.new(u * 0.5, v * 0.5, 0.015), couleur, M.Neon))
		ajouter(partie(parent, Vector3.new(0.06, 0.5, 0.03), f * CFrame.new(u * 0.5, v * 0.5, 0.015), couleur, M.Neon))
	end
	return liste
end

-- Pool de lumières : seules les LUMIERES_MAX lueurs les plus proches éclairent
local lumieres: {PointLight} = {}
local function nouvelleLumiere(): PointLight
	local l = Instance.new("PointLight")
	l.Name = "LueurCoucheLumiere"
	l.Range = 9
	l.Shadows = false
	l.Enabled = false
	return l
end
for i = 1, LUMIERES_MAX do lumieres[i] = nouvelleLumiere() end

type Pose = {parts: {Part}, ancre: Part, style: Style, lien: RBXScriptConnection}
local poses: {[BasePart]: Pose} = {}
local FACES = {Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis}

local voisin = OverlapParams.new()
voisin.FilterType = Enum.RaycastFilterType.Include

local function poser(bloc: BasePart, massif: Instance)
	local palier = tonumber(bloc:GetAttribute("Palier"))
	local style = palier and STYLES[palier]
	if not style then return end
	local r = Random.new((tonumber(bloc:GetAttribute("Colonne")) or 0) * 92821 + (tonumber(bloc:GetAttribute("Ligne")) or 0) * 6871
		+ (tonumber(bloc:GetAttribute("Couche")) or 0) * 30011 + 17)
	if r:NextNumber() >= CHANCE then return end
	-- faces à l'air libre (pas de bloc, même d'avance, juste derrière)
	voisin.FilterDescendantsInstances = {massif}
	local libres = {}
	for _, n in FACES do
		local centre = bloc.CFrame * (n * bloc.Size.Y)
		if #workspace:GetPartBoundsInBox(CFrame.new(centre), Vector3.new(0.6, 0.6, 0.6), voisin) == 0 then
			table.insert(libres, n)
		end
	end
	if #libres == 0 then return end
	local n = libres[r:NextInteger(1, #libres)]
	local dossier = Instance.new("Folder")
	dossier.Name = "LueurCouche"
	dossier.Parent = bloc
	local parts = construire(style.genre, repereFace(bloc, n), r, style.lueur, dossier)
	if #parts == 0 then dossier:Destroy() return end
	local function suivre()
		for _, p in parts do p.LocalTransparencyModifier = bloc.LocalTransparencyModifier end
	end
	suivre()
	poses[bloc] = {parts = parts, ancre = parts[#parts], style = style,
		lien = bloc:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(suivre)}
end

local function retirer(bloc: BasePart)
	local p = poses[bloc]
	if not p then return end
	poses[bloc] = nil
	p.lien:Disconnect()
	for _, l in lumieres do -- une lumière posée sur ce détail ne doit pas partir avec lui
		if l.Parent and l:IsDescendantOf(bloc) then l.Parent = nil end
	end
	local dossier = bloc:FindFirstChild("LueurCouche")
	if dossier then dossier:Destroy() end
end


local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Include
while true do
	task.wait(PERIODE)
	local dossier = workspace:FindFirstChild("MinesPrivees")
	local mine = dossier and dossier:FindFirstChild("MinePrivee_" .. joueur.UserId)
	local massif = mine and mine:FindFirstChild("MurDeBlocs")
	local camera = workspace.CurrentCamera
	local centre = if camera then camera.CFrame.Position else nil
	for bloc in poses do
		if not bloc.Parent or not massif or not bloc:IsDescendantOf(massif) or not centre
			or (bloc.Position - centre).Magnitude > RAYON + MARGE or bloc:GetAttribute("Avance") == true then
			retirer(bloc)
		end
	end
	if massif and centre then
		op.FilterDescendantsInstances = {massif}
		for _, bloc in workspace:GetPartBoundsInRadius(centre, RAYON, op) do
			if not poses[bloc] and bloc:GetAttribute("Avance") ~= true and CollectionService:HasTag(bloc, "BlocMine") then
				poser(bloc, massif)
			end
		end
	end
	-- les lueurs visibles les plus proches reçoivent les lumières
	local proches = {}
	if centre then
		for bloc, p in poses do
			local d = (bloc.Position - centre).Magnitude
			if d <= PORTEE_LUMIERE and bloc.LocalTransparencyModifier < 1 then
				table.insert(proches, {d = d, p = p})
			end
		end
		table.sort(proches, function(a, b) return a.d < b.d end)
	end
	for i, l in lumieres do
		local x = proches[i]
		if x then
			if l.Parent ~= x.p.ancre and not pcall(function() l.Parent = x.p.ancre end) then
				l = nouvelleLumiere() -- détruite avec un bloc cassé entre deux passages : on la remplace
				lumieres[i] = l
				l.Parent = x.p.ancre
			end
			l.Color = x.p.style.lueur
			l.Brightness = x.p.style.lumiere
			l.Enabled = true
		else
			l.Enabled = false
			if not pcall(function() l.Parent = nil end) then lumieres[i] = nouvelleLumiere() end
		end
	end
end
