--!strict
-- Mondes à thème des cinématiques de découverte (Diamant, Orichalque, Néantite) · MODULE CLIENT (01/12)
-- Utilisé par CinematiqueMinerai. Chaque monde est construit en local (rien n'est répliqué), loin de toute la carte,
-- autour d'un repère `origine` : sol à y = 0, le mineur arrive en (0, 0, 26) et marche vers −Z, le minerai est posé
-- sur un socle en (0, 0, 0). Le chemin (|x| < 4, z de −3 à 30) reste dégagé.
--   * Diamant    : « Grotte de cristal » — caverne glacée, géodes et stalactites de cristal bleu, poussière de givre.
--   * Orichalque : « Sanctuaire d'orichalque » — temple doré au couchant, colonnades, braseros, soleil d'or, sable.
--   * Néantite   : « Le Néant » — île de basalte qui flotte dans l'espace, rochers en orbite, anneaux violets, étoiles.
-- Renvoie le modèle, l'éclairage à appliquer (Lighting) et la position du minerai.

local TweenService = game:GetService("TweenService")

local Themes = {}

export type Eclairage = {
	ClockTime: number, Brightness: number, Ambient: Color3, OutdoorAmbient: Color3,
	FogColor: Color3, FogStart: number, FogEnd: number, ExposureCompensation: number,
}
export type Monde = {modele: Model, eclairage: Eclairage, minerai: Vector3, depart: CFrame, couleur: Color3}

local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_FUMEE = "rbxasset://textures/particles/smoke_main.dds"

type Ctx = {modele: Model, o: CFrame, rng: Random}

local function bloc(c: Ctx, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material, opts: {[string]: any}?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = taille
	p.CFrame = c.o * cf
	p.Color = couleur
	p.Material = mat
	if opts then
		for k, v in opts do
			(p :: any)[k] = v
		end
	end
	p.Parent = c.modele
	return p
end

-- Sol praticable (seules ces pièces bloquent le mineur)
local function sol(c: Ctx, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material): Part
	return bloc(c, taille, cf, couleur, mat, {CanCollide = true})
end

local function disque(c: Ctx, rayon: number, epaisseur: number, cf: CFrame, couleur: Color3, mat: Enum.Material, opts: {[string]: any}?): Part
	local o = opts or {}
	o.Shape = Enum.PartType.Cylinder
	return bloc(c, V(epaisseur, rayon * 2, rayon * 2), cf * CFrame.Angles(0, 0, math.rad(90)), couleur, mat, o)
end

local function lumiere(parent: Instance, couleur: Color3, portee: number, eclat: number)
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = portee
	l.Brightness = eclat
	l.Shadows = false
	l.Parent = parent
end

local function emetteur(parent: Instance, props: {[string]: any}): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.LightInfluence = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- Zone d'ambiance : boîte invisible qui émet des particules dans tout le volume
local function ambiance(c: Ctx, taille: Vector3, centre: Vector3, props: {[string]: any})
	local zone = bloc(c, taille, CFrame.new(centre), Color3.new(), M.SmoothPlastic, {Transparency = 1, CastShadow = false})
	props.Shape = Enum.ParticleEmitterShape.Box
	props.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emetteur(zone, props)
end

local function horsChemin(x: number, z: number, marge: number): boolean
	return not (math.abs(x) < 4 + marge and z > -4 - marge and z < 31 + marge)
end

-- Cristal taillé : prisme allongé + pointe, incliné
local function cristal(c: Ctx, base: Vector3, hauteur: number, largeur: number, inclinaison: CFrame, couleur: Color3, coeurNeon: boolean)
	local axe = CFrame.new(base) * inclinaison
	bloc(c, V(largeur, hauteur, largeur), axe * CFrame.new(0, hauteur / 2, 0) * CFrame.Angles(0, math.rad(45), 0), couleur, M.Glass,
		{Transparency = 0.25, Reflectance = 0.3})
	bloc(c, V(largeur * 0.72, largeur * 0.72, largeur * 0.72), axe * CFrame.new(0, hauteur, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		couleur, M.Glass, {Transparency = 0.25, Reflectance = 0.3})
	if coeurNeon then
		local n = bloc(c, V(largeur * 0.35, hauteur * 0.8, largeur * 0.35), axe * CFrame.new(0, hauteur * 0.45, 0), couleur:Lerp(Color3.new(1, 1, 1), 0.4), M.Neon,
			{CastShadow = false})
		lumiere(n, couleur, 16, 1.6)
	end
end

-- Socle du minerai, commun aux trois mondes (pierre du thème + anneau lumineux)
local function socle(c: Ctx, pierre: Color3, matPierre: Enum.Material, lueur: Color3)
	disque(c, 2.1, 0.5, CFrame.new(0, 0.25, 0), pierre, matPierre, {CanCollide = true})
	disque(c, 1.6, 0.35, CFrame.new(0, 0.6, 0), pierre:Lerp(Color3.new(1, 1, 1), 0.12), matPierre)
	local anneau = disque(c, 1.75, 0.08, CFrame.new(0, 0.52, 0), lueur, M.Neon, {CastShadow = false})
	lumiere(anneau, lueur, 10, 1.2)
	-- cercle gravé au sol autour du socle
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		bloc(c, V(0.25, 0.04, 1.1), CFrame.new(math.cos(a) * 4.2, 0.02, math.sin(a) * 4.2) * CFrame.Angles(0, -a, 0), lueur, M.Neon,
			{CastShadow = false, Transparency = 0.35})
	end
end

-- ================= Diamant : Grotte de cristal =================
local function diamant(c: Ctx): (Eclairage, Color3)
	local rng = c.rng
	local GLACE = rgb(150, 220, 255)
	local ROCHE = rgb(46, 58, 78)
	disque(c, 48, 2, CFrame.new(0, -1, 0), ROCHE, M.Slate, {CanCollide = true})
	-- plaques de givre au sol
	for _ = 1, 50 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(4, 44)
		local x, z = math.cos(a) * r, math.sin(a) * r
		bloc(c, V(rng:NextNumber(2, 6), 0.12, rng:NextNumber(2, 6)), CFrame.new(x, 0.03, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			rgb(170, 210, 235), M.Glacier, {Transparency = 0.15})
	end
	-- chemin de dalles de glace
	for z = 30, 3, -2.6 do
		sol(c, V(3.2, 0.2, 2.2), CFrame.new(rng:NextNumber(-0.3, 0.3), 0.05, z) * CFrame.Angles(0, rng:NextNumber(-0.15, 0.15), 0), rgb(120, 170, 210), M.Ice)
	end
	-- parois de la caverne et voûte
	for k = 0, 31 do
		local a = k / 32 * math.pi * 2
		local r = 44 + rng:NextNumber(-3, 3)
		local h = rng:NextNumber(34, 46)
		bloc(c, V(rng:NextNumber(11, 16), h, rng:NextNumber(6, 10)), CFrame.new(math.cos(a) * r, h / 2 - 2, math.sin(a) * r)
			* CFrame.Angles(rng:NextNumber(-0.15, 0.15), -a + math.pi / 2, rng:NextNumber(-0.12, 0.12)), ROCHE:Lerp(rgb(20, 26, 38), rng:NextNumber(0, 0.6)), M.Slate)
	end
	disque(c, 50, 4, CFrame.new(0, 38, 0), rgb(26, 32, 46), M.Slate)
	-- géodes : grappes de cristaux géants contre les parois, et quelques-unes plus près
	for k = 1, 26 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(12, 40)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if horsChemin(x, z, 3) then
			for _ = 1, rng:NextInteger(3, 6) do
				local h = rng:NextNumber(3, 13) * (if r > 30 then 1.5 else 1)
				cristal(c, V(x + rng:NextNumber(-2, 2), 0, z + rng:NextNumber(-2, 2)), h, h * rng:NextNumber(0.16, 0.26),
					CFrame.Angles(rng:NextNumber(-0.45, 0.45), rng:NextNumber(0, 6), rng:NextNumber(-0.45, 0.45)), GLACE:Lerp(rgb(200, 240, 255), rng:NextNumber(0, 0.5)), k % 3 == 0)
			end
		end
	end
	-- stalactites de cristal qui pendent de la voûte
	for _ = 1, 34 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(5, 40)
		local h = rng:NextNumber(3, 9)
		local base = V(math.cos(a) * r, 36, math.sin(a) * r)
		cristal(c, base, h, h * 0.2, CFrame.Angles(math.pi + rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2)), GLACE, false)
	end
	-- petits éclats lumineux qui bordent le chemin
	for z = 28, 4, -4 do
		for _, s in {-1, 1} do
			cristal(c, V(s * rng:NextNumber(2.6, 3.4), 0, z + rng:NextNumber(-1, 1)), rng:NextNumber(0.8, 1.6), 0.35,
				CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), s * 0.3), GLACE, true)
		end
	end
	-- givre qui flotte et brume au sol
	ambiance(c, V(80, 30, 80), V(0, 14, 0), {Texture = TEX_ETINCELLE, Color = ColorSequence.new(rgb(255, 255, 255), GLACE),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.22), NumberSequenceKeypoint.new(1, 0)}),
		Lifetime = NumberRange.new(4, 7), Rate = 70, Speed = NumberRange.new(0.2, 0.6), SpreadAngle = Vector2.new(180, 180),
		Acceleration = V(0, -0.15, 0)})
	ambiance(c, V(70, 1, 70), V(0, 0.6, 0), {Texture = TEX_FUMEE, LightEmission = 0, LightInfluence = 1, Color = ColorSequence.new(rgb(180, 215, 240)),
		Size = NumberSequence.new(6, 10), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(1, 1)}),
		Lifetime = NumberRange.new(6, 9), Rate = 8, Speed = NumberRange.new(0.3, 0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10)})
	socle(c, rgb(110, 150, 190), M.Ice, rgb(140, 220, 255))
	-- puits de lumière froide qui tombe de la voûte sur le socle
	bloc(c, V(5, 36, 5), CFrame.new(0, 18, 0), rgb(170, 230, 255), M.Neon, {Transparency = 0.93, CastShadow = false, Shape = Enum.PartType.Cylinder})
		.CFrame = c.o * CFrame.new(0, 18, 0) * CFrame.Angles(0, 0, math.rad(90))
	return {
		ClockTime = 0, Brightness = 0.5, Ambient = rgb(70, 95, 130), OutdoorAmbient = rgb(50, 75, 110),
		FogColor = rgb(18, 34, 58), FogStart = 25, FogEnd = 150, ExposureCompensation = 0.35,
	}, GLACE
end

-- ================= Orichalque : Sanctuaire d'orichalque =================
local function orichalque(c: Ctx): (Eclairage, Color3)
	local rng = c.rng
	local OR = rgb(255, 176, 60)
	local GRES = rgb(214, 176, 120)
	local OR_METAL = rgb(230, 165, 50)
	-- désert tout autour, puis le parvis dallé
	sol(c, V(600, 2, 600), CFrame.new(0, -1.15, 0), rgb(226, 186, 128), M.Sand)
	for x = -5, 5 do
		for z = -3, 6 do
			local px, pz = x * 5.2, z * 5.2
			if px * px + (pz - 8) ^ 2 < 46 ^ 2 then
				sol(c, V(5.1, 0.4, 5.1), CFrame.new(px, -0.2 + rng:NextNumber(-0.04, 0.04), pz), GRES:Lerp(rgb(170, 130, 80), rng:NextNumber(0, 0.35)), M.Sandstone)
			end
		end
	end
	-- incrustations d'or le long de l'allée
	for _, s in {-1, 1} do
		bloc(c, V(0.3, 0.06, 34), CFrame.new(s * 2.4, 0.02, 13), OR_METAL, M.Metal, {Reflectance = 0.25})
	end
	-- colonnades de part et d'autre de l'allée
	for _, s in {-1, 1} do
		for i = 0, 5 do
			local z = 30 - i * 7.5
			local x = s * 9
			local brisee = (i == 4 and s == 1) or (i == 1 and s == -1)
			local h = if brisee then rng:NextNumber(5, 8) else 15
			bloc(c, V(3.4, 1.2, 3.4), CFrame.new(x, 0.6, z), GRES:Lerp(rgb(160, 120, 70), 0.2), M.Sandstone, {CanCollide = true})
			bloc(c, V(2.2, h, 2.2), CFrame.new(x, 1.2 + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), GRES, M.Sandstone, {Shape = Enum.PartType.Cylinder})
				.CFrame = c.o * CFrame.new(x, 1.2 + h / 2, z) * CFrame.Angles(0, 0, math.rad(90))
			for _, y in {2.2, 1.2 + h - 1} do
				disque(c, 1.3, 0.35, CFrame.new(x, y, z), OR_METAL, M.Metal, {Reflectance = 0.3})
			end
			if not brisee then
				bloc(c, V(3.6, 1.1, 3.6), CFrame.new(x, 1.2 + h + 0.55, z), GRES, M.Sandstone)
			else
				-- tambour de colonne tombé à côté
				bloc(c, V(2.2, 3, 2.2), CFrame.new(x + s * 3, 1.1, z + 2) * CFrame.Angles(math.rad(90), 0.4, 0), GRES, M.Sandstone, {Shape = Enum.PartType.Cylinder})
			end
		end
		-- architrave au-dessus des colonnes entières
		bloc(c, V(2.6, 1.4, 44), CFrame.new(s * 9, 18.4, 12.5), GRES:Lerp(rgb(180, 140, 90), 0.2), M.Sandstone)
	end
	-- braseros
	for _, p in {V(-5, 0, 22), V(5, 0, 22), V(-5, 0, 6), V(5, 0, 6)} do
		bloc(c, V(0.6, 2.6, 0.6), CFrame.new(p + V(0, 1.3, 0)), rgb(70, 50, 30), M.Metal)
		local vasque = disque(c, 0.9, 0.5, CFrame.new(p + V(0, 2.7, 0)), OR_METAL, M.Metal, {Reflectance = 0.2})
		local feu = Instance.new("Fire")
		feu.Size = 4
		feu.Heat = 8
		feu.Color = rgb(255, 150, 40)
		feu.SecondaryColor = rgb(255, 230, 120)
		feu.Parent = vasque
		lumiere(vasque, rgb(255, 160, 70), 18, 2)
	end
	-- autel en gradins et soleil d'orichalque derrière le socle
	for k = 0, 3 do
		bloc(c, V(22 - k * 4, 1.2, 6 - k), CFrame.new(0, 0.6 + k * 1.2, -9 - k * 0.6), GRES:Lerp(rgb(150, 110, 60), k * 0.08), M.Sandstone)
	end
	local soleil = disque(c, 5.5, 0.6, CFrame.new(0, 12, -12) * CFrame.Angles(0, math.rad(90), 0), OR, M.Neon, {CastShadow = false})
	lumiere(soleil, OR, 40, 2.5)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		bloc(c, V(0.7, 4, 0.3), CFrame.new(math.cos(a) * 7.8, 12 + math.sin(a) * 7.8, -12.2) * CFrame.Angles(0, 0, a - math.pi / 2), OR_METAL, M.Metal,
			{Reflectance = 0.35})
	end
	-- pyramides lointaines et dunes
	for _, p in {V(-90, 0, -120), V(70, 0, -160), V(150, 0, -60), V(-160, 0, 40)} do
		local t = rng:NextNumber(40, 70)
		for k = 0, 5 do
			local w = t * (1 - k / 6)
			bloc(c, V(w, t / 6, w), CFrame.new(p + V(0, t / 12 + k * t / 6, 0)), rgb(205, 165, 105):Lerp(rgb(170, 120, 70), k * 0.05), M.Sandstone)
		end
	end
	-- rais de lumière obliques sur l'autel
	for k = 1, 4 do
		bloc(c, V(1.6, 60, 1.6), CFrame.new(-10 + k * 4, 26, -2) * CFrame.Angles(math.rad(-25), 0, math.rad(18)), rgb(255, 220, 150), M.Neon,
			{Transparency = 0.92, CastShadow = false})
	end
	-- poussière d'or qui danse dans la lumière
	ambiance(c, V(60, 18, 60), V(0, 8, 8), {Texture = TEX_ETINCELLE, Color = ColorSequence.new(rgb(255, 240, 180), OR),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 0)}),
		Lifetime = NumberRange.new(3, 6), Rate = 60, Speed = NumberRange.new(0.2, 0.5), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, 0.15, 0)})
	-- vent de sable bas
	ambiance(c, V(120, 2, 120), V(0, 1, 0), {Texture = TEX_FUMEE, LightEmission = 0, LightInfluence = 1, Color = ColorSequence.new(rgb(230, 195, 140)),
		Size = NumberSequence.new(3, 7), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.85), NumberSequenceKeypoint.new(1, 1)}),
		Lifetime = NumberRange.new(3, 5), Rate = 10, Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Right})
	socle(c, rgb(190, 150, 90), M.Sandstone, OR)
	return {
		ClockTime = 17.4, Brightness = 2.6, Ambient = rgb(120, 90, 60), OutdoorAmbient = rgb(150, 110, 70),
		FogColor = rgb(240, 190, 130), FogStart = 60, FogEnd = 320, ExposureCompensation = 0.1,
	}, OR
end

-- ================= Néantite : Le Néant =================
local function neantite(c: Ctx): (Eclairage, Color3)
	local rng = c.rng
	local VIOLET = rgb(170, 70, 255)
	local ROSE = rgb(255, 110, 230)
	local BASALTE = rgb(30, 24, 40)
	-- île flottante : disques superposés qui se resserrent vers le bas, rochers déchiquetés dessous
	disque(c, 30, 2, CFrame.new(0, -1, 6), BASALTE, M.Basalt, {CanCollide = true})
	for k = 1, 5 do
		disque(c, 30 - k * 5, 3, CFrame.new(rng:NextNumber(-1, 1), -2 - k * 3, 6 + rng:NextNumber(-1, 1)), BASALTE:Lerp(rgb(10, 8, 16), k * 0.12), M.Basalt)
	end
	for _ = 1, 30 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(4, 26)
		local h = rng:NextNumber(4, 12)
		bloc(c, V(rng:NextNumber(2, 5), h, rng:NextNumber(2, 5)), CFrame.new(math.cos(a) * r, -2 - h / 2, 6 + math.sin(a) * r)
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), BASALTE, M.Basalt)
	end
	-- fissures violettes qui courent au sol
	for _ = 1, 22 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(5, 27)
		local x, z = math.cos(a) * r, 6 + math.sin(a) * r
		bloc(c, V(0.2, 0.05, rng:NextNumber(2, 6)), CFrame.new(x, 0.02, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), VIOLET, M.Neon, {CastShadow = false})
	end
	-- monolithes d'obsidienne au bord de l'île
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2 + 0.2
		local x, z = math.cos(a) * 25, 6 + math.sin(a) * 25
		if horsChemin(x, z, 2) then
			local h = rng:NextNumber(8, 16)
			local m = bloc(c, V(2.4, h, 1.4), CFrame.new(x, h / 2, z) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), -a, rng:NextNumber(-0.1, 0.1)), rgb(14, 10, 20), M.Glass,
				{Reflectance = 0.4})
			local rune = bloc(c, V(0.3, h * 0.6, 0.2), m.CFrame * CFrame.new(0, 0, -0.75) - c.o.Position, ROSE, M.Neon, {CastShadow = false})
			rune.CFrame = m.CFrame * CFrame.new(0, 0, -0.75)
			lumiere(rune, VIOLET, 14, 1.4)
		end
	end
	-- rochers qui flottent autour (ils dérivent lentement de haut en bas)
	for _ = 1, 40 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(34, 90)
		local t = rng:NextNumber(2, 9)
		local p = bloc(c, V(t, t * 0.8, t * 1.1), CFrame.new(math.cos(a) * r, rng:NextNumber(-25, 40), 6 + math.sin(a) * r)
			* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)), BASALTE, M.Basalt)
		TweenService:Create(p, TweenInfo.new(rng:NextNumber(3, 6), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{CFrame = p.CFrame * CFrame.new(0, rng:NextNumber(1.5, 4), 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)}):Play()
	end
	-- grands anneaux de lumière dans le ciel
	for ia, anneau in {{r = 70, y = 30, incl = 0.35, couleur = VIOLET}, {r = 95, y = 10, incl = -0.2, couleur = ROSE}} do
		local n = 64
		for k = 0, n - 1 do
			local a = k / n * math.pi * 2
			local cf = CFrame.new(0, anneau.y, 6) * CFrame.Angles(anneau.incl, ia * 0.7, 0) * CFrame.new(math.cos(a) * anneau.r, 0, math.sin(a) * anneau.r)
				* CFrame.Angles(0, -a, 0)
			bloc(c, V(1.2, 0.5, anneau.r * 2 * math.pi / n + 0.3), cf, anneau.couleur, M.Neon, {CastShadow = false, Transparency = 0.2})
		end
	end
	-- planète violette au loin
	bloc(c, V(80, 80, 80), CFrame.new(-120, 70, -230), rgb(80, 30, 120), M.SmoothPlastic, {Shape = Enum.PartType.Ball, CastShadow = false})
	bloc(c, V(84, 84, 84), CFrame.new(-120, 70, -230), VIOLET, M.ForceField, {Shape = Enum.PartType.Ball, CastShadow = false})
	-- étoiles et poussière du néant qui monte des bords
	ambiance(c, V(400, 200, 400), V(0, 40, 0), {Texture = TEX_ETINCELLE, Color = ColorSequence.new(rgb(255, 255, 255), rgb(200, 170, 255)),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 1.2), NumberSequenceKeypoint.new(1, 0)}),
		Lifetime = NumberRange.new(3, 6), Rate = 160, Speed = NumberRange.new(0), LockedToPart = true})
	ambiance(c, V(60, 2, 60), V(0, -6, 6), {Texture = TEX_FUMEE, Color = ColorSequence.new(VIOLET, rgb(40, 0, 80)),
		Size = NumberSequence.new(4, 9), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.75), NumberSequenceKeypoint.new(1, 1)}),
		Lifetime = NumberRange.new(4, 7), Rate = 14, Speed = NumberRange.new(1, 2), Acceleration = V(0, 1.2, 0), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20)})
	ambiance(c, V(50, 16, 50), V(0, 8, 6), {Texture = TEX_ETINCELLE, Color = ColorSequence.new(ROSE, VIOLET),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 0)}),
		Lifetime = NumberRange.new(3, 5), Rate = 45, Speed = NumberRange.new(0.3, 0.8), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, 0.4, 0)})
	socle(c, rgb(20, 14, 30), M.Glass, VIOLET)
	-- anneau runique qui flotte au-dessus du socle
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		bloc(c, V(0.25, 0.25, 0.9), CFrame.new(math.cos(a) * 2.6, 4.5, math.sin(a) * 2.6) * CFrame.Angles(0, -a, 0), ROSE, M.Neon, {CastShadow = false})
	end
	return {
		ClockTime = 0, Brightness = 0, Ambient = rgb(70, 40, 100), OutdoorAmbient = rgb(50, 25, 80),
		FogColor = rgb(12, 4, 26), FogStart = 80, FogEnd = 420, ExposureCompensation = 0.3,
	}, VIOLET
end

local BATISSEURS: {[string]: (Ctx) -> (Eclairage, Color3)} = {
	Diamant = diamant,
	Orichalque = orichalque,
	Neantite = neantite,
}

function Themes.existe(id: string): boolean
	return BATISSEURS[id] ~= nil
end

function Themes.construire(id: string, origine: CFrame): Monde?
	local f = BATISSEURS[id]
	if not f then return nil end
	local modele = Instance.new("Model")
	modele.Name = "MondeDecouverte_" .. id
	local c: Ctx = {modele = modele, o = origine, rng = Random.new(1234)}
	local eclairage, couleur = f(c)
	modele.Parent = workspace
	return {
		modele = modele,
		eclairage = eclairage,
		minerai = (origine * CFrame.new(0, 0.78, 0)).Position, -- dessus du socle
		depart = origine * CFrame.new(0, 3.2, 27),
		couleur = couleur,
	}
end

return Themes
