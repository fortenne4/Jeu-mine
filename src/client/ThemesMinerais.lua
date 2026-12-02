--!strict
-- Mondes à thème des cinématiques de découverte (Diamant, Orichalque, Néantite) · MODULE CLIENT (01/12)
-- Utilisé par CinematiqueMinerai. Chaque monde est construit en local (rien n'est répliqué), loin de toute la carte,
-- autour d'un repère `origine` : sol à y = 0, le mineur arrive en (0, 0, 26) et marche vers −Z, le minerai est posé
-- sur un piédestal en (0, 0, 0), à hauteur de poitrine. Le chemin (|x| < 4, z de −3 à 30) reste dégagé.
-- Chaque monde est enfermé dans un écrin opaque au-delà du brouillard : jamais de ciel ni de vide visible.
--   * Diamant    : « Grotte de cristal » — caverne glacée, géodes et stalactites de cristal bleu, poussière de givre.
--   * Orichalque : « Sanctuaire d'orichalque » — temple doré au couchant, colonnades, braseros, soleil d'or, sable.
--   * Néantite   : « Le Néant » — île de basalte qui flotte dans l'espace, rochers en orbite, anneaux violets, étoiles.
-- Renvoie le modèle, l'éclairage à appliquer (Lighting) et la position du minerai.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Themes = {}

export type Eclairage = {
	ClockTime: number, Brightness: number, Ambient: Color3, OutdoorAmbient: Color3,
	FogColor: Color3, FogStart: number, FogEnd: number, ExposureCompensation: number,
	Remplissage: number, -- lumière douce sur le mineur et l'allée (0 = aucune)
}
-- État de la scène transmis à chaque image aux animations du monde (table réutilisée, pas d'allocation)
export type Etat = {ts: number, dts: number, mineur: Vector3, minerai: Vector3, proximite: number, note: (string, number, number) -> ()}
-- Ambiance sonore d'un monde : arpège (son, base, gamme, tempo), basse, accord du climax, nappe en boucle (drone),
-- pas du mineur (hauteur, couche de surface optionnelle)
export type Musique = {son: string, base: number, gamme: {number}, tempo: number, basse: string, hauteurBasse: number, accord: {number},
	drone: string, hauteurDrone: number, volumeDrone: number, pas: number, couche: string?, hauteurCouche: number}
export type Monde = {modele: Model, eclairage: Eclairage, minerai: Vector3, depart: CFrame, couleur: Color3, nom: string, devise: string,
	musique: Musique, animer: (Etat) -> (), evenement: (string, Etat) -> (), activer: () -> (), retirer: () -> ()}

local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_FUMEE = "rbxasset://textures/particles/smoke_main.dds"

local BUDGET = 0.002
local PIECES_PAR_LOT = 24
type Ctx = {lots: {Folder}, nombre: number, limite: number, flottements: {Tween},
	o: CFrame, rng: Random, animer: ((Etat) -> ())?, evenement: ((string, Etat) -> ())?}

-- Sons intégrés de Roblox (aucun asset importé)
local SON = {
	ping = "rbxasset://sounds/electronicpingshort.wav",
	bouton = "rbxasset://sounds/button.wav",
	impact = "rbxasset://sounds/impact_water.mp3",
	souffle = "rbxasset://sounds/swordslash.wav",
	lame = "rbxasset://sounds/unsheath.wav",
}
Themes.SON = SON

local function lisse(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function rebond(u: number): number -- sortie « Back » : dépasse un peu puis se pose
	u = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * u * u * u + 1.7 * u * u
end

local function bloc(c: Ctx, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material, opts: {[string]: any}?): Part
	if os.clock() >= c.limite then
		RunService.Heartbeat:Wait()
		c.limite = os.clock() + BUDGET
	end
	if c.nombre % PIECES_PAR_LOT == 0 then
		local lot = Instance.new("Folder")
		lot.Name = "Decor"
		table.insert(c.lots, lot)
	end
	c.nombre += 1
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
	p.Parent = c.lots[#c.lots]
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
	l.Brightness = eclat * 0.5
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
local function cristal(c: Ctx, base: Vector3, hauteur: number, largeur: number, inclinaison: CFrame, couleur: Color3, coeurNeon: boolean): Part?
	local axe = CFrame.new(base) * inclinaison
	bloc(c, V(largeur, hauteur, largeur), axe * CFrame.new(0, hauteur / 2, 0) * CFrame.Angles(0, math.rad(45), 0), couleur, M.Glass,
		{Transparency = 0.25, Reflectance = 0.3})
	bloc(c, V(largeur * 0.72, largeur * 0.72, largeur * 0.72), axe * CFrame.new(0, hauteur, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		couleur, M.Glass, {Transparency = 0.25, Reflectance = 0.3})
	if coeurNeon then
		local n = bloc(c, V(largeur * 0.35, hauteur * 0.8, largeur * 0.35), axe * CFrame.new(0, hauteur * 0.45, 0), couleur:Lerp(Color3.new(1, 1, 1), 0.1), M.Neon,
			{CastShadow = false, Transparency = 0.45})
		lumiere(n, couleur, 16, 0.87)
		return n
	end
	return nil
end

-- Écrin : boîte fermée au-delà du brouillard (FogEnd < rayon) : aucun angle de caméra ne voit le ciel ni le vide
local function ecrin(c: Ctx, rayon: number, bas: number, haut: number, couleur: Color3)
	local h, l = haut - bas, rayon * 2 + 8
	local y = (haut + bas) / 2
	local o = {CastShadow = false}
	for _, cf in {CFrame.new(0, y, -rayon), CFrame.new(0, y, rayon), CFrame.new(-rayon, y, 0) * CFrame.Angles(0, math.pi / 2, 0),
		CFrame.new(rayon, y, 0) * CFrame.Angles(0, math.pi / 2, 0)} do
		bloc(c, V(l, h, 4), cf, couleur, M.SmoothPlastic, o)
	end
	bloc(c, V(l, 4, l), CFrame.new(0, bas, 0), couleur, M.SmoothPlastic, o)
	bloc(c, V(l, 4, l), CFrame.new(0, haut, 0), couleur, M.SmoothPlastic, o)
end

-- Socle du minerai, commun aux trois mondes : piédestal à hauteur de poitrine (le mineur le prend sans se baisser)
local SOCLE_HAUT = 2.9
local function socle(c: Ctx, pierre: Color3, matPierre: Enum.Material, lueur: Color3)
	local clair = pierre:Lerp(Color3.new(1, 1, 1), 0.12)
	disque(c, 1.6, 0.4, CFrame.new(0, 0.2, 0), pierre, matPierre)
	disque(c, 0.6, 2.2, CFrame.new(0, 1.5, 0), clair, matPierre)
	disque(c, 0.95, 0.3, CFrame.new(0, SOCLE_HAUT - 0.15, 0), pierre, matPierre)
	local anneau = disque(c, 1.0, 0.08, CFrame.new(0, SOCLE_HAUT - 0.32, 0), lueur, M.Neon, {CastShadow = false})
	lumiere(anneau, lueur, 10, 1.2)
	disque(c, 1.7, 0.06, CFrame.new(0, 0.42, 0), lueur, M.Neon, {CastShadow = false, Transparency = 0.3})
	-- cercle gravé au sol autour du socle
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		bloc(c, V(0.25, 0.04, 1.1), CFrame.new(math.cos(a) * 4.2, 0.02, math.sin(a) * 4.2) * CFrame.Angles(0, -a, 0), lueur, M.Neon,
			{CastShadow = false, Transparency = 0.35})
	end
end

-- ================= Diamant : mise en scène vivante =================
-- Cristaux du bord qui tintent et luisent au passage, pousses de cristal qui sortent du sol devant lui, reflets
-- prismatiques qui tournent autour du piédestal après la révélation ; au climax, onde de lueur dans toute la grotte
-- et couronne de cristaux qui jaillit autour du piédestal. Aucune lumière ne change : seuls les Neon varient.
local function vivantDiamant(c: Ctx, chantants: {{p: Part, pos: Vector3, t0: number}}, GLACE: Color3)
	local rng = c.rng
	local centre = c.o.Position
	local pousses: {{p: Part, base: CFrame, pos: Vector3, h: number, l: number, t0: number, fini: boolean}} = {}
	for k = 0, 8 do
		local s = if k % 2 == 0 then 1 else -1
		local z = 25 - k * 2.5
		local h = rng:NextNumber(0.9, 1.9)
		local base = c.o * CFrame.new(s * rng:NextNumber(1.8, 2.3), 0, z) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), s * -0.35)
		local p = bloc(c, Vector3.one * 0.05, CFrame.new(), GLACE:Lerp(Color3.new(1, 1, 1), 0.3), M.Glass, {Transparency = 0.2, Reflectance = 0.35, CastShadow = false})
		p.CFrame = base
		table.insert(pousses, {p = p, base = base, pos = base.Position, h = h, l = h * 0.3, t0 = -1, fini = false})
	end
	local couronne: {{p: Part, base: CFrame, h: number}} = {}
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2 + 0.2
		local base = c.o * CFrame.new(math.cos(a) * 3.3, 0, math.sin(a) * 3.3) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -0.45)
		local p = bloc(c, Vector3.one * 0.05, CFrame.new(), GLACE, M.Glass, {Transparency = 0.15, Reflectance = 0.4, CastShadow = false})
		p.CFrame = base
		table.insert(couronne, {p = p, base = base, h = rng:NextNumber(2.4, 3.8)})
	end
	local reflets: {Part} = {}
	for k = 0, 5 do
		table.insert(reflets, bloc(c, V(0.06, 1.5, 0.45), CFrame.new(0, -60, 0), Color3.fromHSV(k / 6, 0.4, 1), M.Neon, {Transparency = 1, CastShadow = false}))
	end
	local reveleT, climaxT = -1, -1
	c.animer = function(e: Etat)
		local ts = e.ts
		for i, ch in chantants do
			if ch.t0 < 0 and (ch.pos - e.mineur).Magnitude < 4.2 then
				ch.t0 = ts
				e.note(SON.ping, 1.9 + (i % 5) * 0.21, 0.07)
			end
			local t = 0.45
			if ch.t0 >= 0 then t -= 0.18 * math.exp(-(ts - ch.t0) * 2.5) end
			if climaxT >= 0 then
				local d = (ch.pos - centre).Magnitude - (ts - climaxT) * 26
				t -= 0.22 * math.exp(-d * d / 30)
			end
			ch.p.Transparency = t
		end
		for _, po in pousses do
			if po.t0 < 0 and (po.pos - e.mineur).Magnitude < 4.5 then
				po.t0 = ts
				e.note(SON.ping, 2.6 + rng:NextNumber(0, 0.4), 0.05)
			end
			if po.t0 >= 0 and not po.fini then
				local u = (ts - po.t0) / 0.5
				local f = rebond(u)
				po.p.Size = V(po.l * f, po.h * f, po.l * f) + Vector3.one * 0.05
				po.p.CFrame = po.base * CFrame.new(0, po.h * f / 2, 0) * CFrame.Angles(0, math.pi / 4, 0)
				po.fini = u >= 1
			end
		end
		if reveleT >= 0 then
			local w = 1 - 0.55 * lisse((ts - reveleT) / 1.2)
			for k, r in reflets do
				local a = ts * 0.55 + k * math.pi / 3
				r.CFrame = CFrame.new(centre + V(math.cos(a) * 2.9, 3.6 + 0.6 * math.sin(ts * 1.3 + k), math.sin(a) * 2.9)) * CFrame.Angles(0, -a, 0.35)
				r.Transparency = if climaxT >= 0 then math.min(1, w + (ts - climaxT) * 0.4) else w
			end
		end
		if climaxT >= 0 then
			local u = (ts - climaxT) / 0.4
			if u <= 1.05 then
				local f = rebond(u)
				for _, co in couronne do
					co.p.Size = V(co.h * 0.28 * f, co.h * f, co.h * 0.28 * f) + Vector3.one * 0.05
					co.p.CFrame = co.base * CFrame.new(0, co.h * f / 2 - 0.2, 0) * CFrame.Angles(0, math.pi / 4, 0)
				end
			end
		end
	end
	c.evenement = function(nom: string, e: Etat)
		if nom == "revele" then
			reveleT = e.ts
		elseif nom == "climax" then
			climaxT = e.ts
			e.note(SON.lame, 1.6, 0.25)
		end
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
		local h = rng:NextNumber(44, 52)
		bloc(c, V(rng:NextNumber(14, 18), h, rng:NextNumber(8, 12)), CFrame.new(math.cos(a) * r, h / 2 - 4, math.sin(a) * r)
			* CFrame.Angles(rng:NextNumber(-0.08, 0.08), -a + math.pi / 2, rng:NextNumber(-0.06, 0.06)), ROCHE:Lerp(rgb(20, 26, 38), rng:NextNumber(0, 0.6)), M.Slate)
	end
	-- voûte épaisse qui recouvre le haut des parois (plus aucun jour entre les deux)
	disque(c, 54, 7, CFrame.new(0, 38.5, 0), rgb(26, 32, 46), M.Slate)
	ecrin(c, 160, -30, 70, rgb(18, 34, 58))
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
		local base = V(math.cos(a) * r, 35.5, math.sin(a) * r)
		cristal(c, base, h, h * 0.2, CFrame.Angles(math.pi + rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2)), GLACE, false)
	end
	-- petits éclats lumineux qui bordent le chemin : ils « chantent » (tintent et luisent) au passage du mineur
	local chantants: {{p: Part, pos: Vector3, t0: number}} = {}
	for z = 28, 4, -4 do
		for _, s in {-1, 1} do
			local n = cristal(c, V(s * rng:NextNumber(2.6, 3.4), 0, z + rng:NextNumber(-1, 1)), rng:NextNumber(0.8, 1.6), 0.35,
				CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), s * 0.3), GLACE, true)
			if n then table.insert(chantants, {p = n, pos = n.Position, t0 = -1}) end
		end
	end
	-- grappes lumineuses à l'entrée et près du piédestal : l'allée est éclairée par les cristaux dès le début
	for _, p in {V(-5, 0, 33), V(5, 0, 34), V(-4.8, 0, -3), V(4.5, 0, -7.5), V(-6, 0, 18), V(6, 0, 12)} do
		for k = 1, 3 do
			local h = rng:NextNumber(1.6, 3.2)
			cristal(c, p + V(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8)), h, h * 0.22,
				CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(0, 6), rng:NextNumber(-0.35, 0.35)), GLACE, k == 1)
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
	bloc(c, V(5, 36, 5), CFrame.new(0, 18, 0), rgb(170, 230, 255), M.Neon, {Transparency = 0.97, CastShadow = false, Shape = Enum.PartType.Cylinder})
		.CFrame = c.o * CFrame.new(0, 18, 0) * CFrame.Angles(0, 0, math.rad(90))
	vivantDiamant(c, chantants, GLACE)
	return {
		ClockTime = 0, Brightness = 0, Ambient = rgb(40, 52, 70), OutdoorAmbient = rgb(30, 40, 56),
		FogColor = rgb(14, 26, 44), FogStart = 25, FogEnd = 150, ExposureCompensation = -1, Remplissage = 0,
	}, GLACE
end

-- Temple autour de l'allée : murs, toits, pylône d'entrée, statues, bannières, trésors, décombres, plantes d'or,
-- palmiers, obélisques, dunes et montagnes au fond (≈ 600 pièces) : aucun plan de caméra ne voit de vide.
type Statue = {tete: Part, coiffe: Part, yeux: {Part}, cf: CFrame, z: number, t0: number}
local function temple(c: Ctx, GRES: Color3, OR_METAL: Color3): {Statue}
	local statues: {Statue} = {}
	local rng = c.rng
	local SOMBRE = GRES:Lerp(rgb(140, 100, 60), 0.35)
	local ROUGE = rgb(150, 35, 30)
	local BOIS = rgb(95, 60, 35)
	local metal = {Reflectance = 0.25}
	-- murs latéraux (x = ±17, z de −20 à 40) : pilastres, bas-reliefs d'or, frise, corniche, bannières, toit des bas-côtés
	for _, s in {-1, 1} do
		local x = s * 17
		for i = 0, 9 do
			local z = -20 + i * 6
			bloc(c, V(2, 22, 6), CFrame.new(x, 11, z + 3), GRES:Lerp(SOMBRE, rng:NextNumber(0, 0.5)), M.Sandstone)
			bloc(c, V(2.8, 22, 1.4), CFrame.new(x - s * 0.4, 11, z), SOMBRE, M.Sandstone)
			bloc(c, V(0.2, 2.6, 3.4), CFrame.new(x - s * 1.05, 6.5, z + 3), OR_METAL, M.Metal, metal)
			if i % 2 == 1 then
				bloc(c, V(0.3, 0.3, 3.6), CFrame.new(x - s * 1.4, 16.6, z + 3), OR_METAL, M.Metal, metal)
				bloc(c, V(0.12, 7, 3), CFrame.new(x - s * 1.3, 12.9, z + 3), ROUGE, M.Fabric)
				bloc(c, V(0.14, 7, 0.5), CFrame.new(x - s * 1.32, 12.9, z + 3), OR_METAL, M.Metal)
			end
		end
		bloc(c, V(0.3, 1.2, 60), CFrame.new(x - s * 1.1, 18.5, 10), OR_METAL, M.Metal, metal)
		bloc(c, V(3.6, 1.2, 61), CFrame.new(x, 22.4, 10), SOMBRE, M.Sandstone)
		bloc(c, V(8.4, 1, 60), CFrame.new(s * 13, 19.8, 10), SOMBRE, M.Sandstone)
		-- statues d'or entre colonnade et mur, lance à la main, tournées vers l'allée
		for _, z in {-2, 9, 20, 31} do
			local base = CFrame.new(s * 13, 0, z) * CFrame.Angles(0, s * math.pi / 2, 0)
			bloc(c, V(2.6, 1.6, 2.6), base * CFrame.new(0, 0.8, 0), SOMBRE, M.Sandstone)
			bloc(c, V(1.7, 2.8, 1), base * CFrame.new(0, 3, 0), OR_METAL, M.Metal, metal)
			bloc(c, V(2.1, 2.4, 1.1), base * CFrame.new(0, 5.6, 0), OR_METAL, M.Metal, metal)
			local tete = bloc(c, V(1.1, 1.2, 1.1), base * CFrame.new(0, 7.4, 0), OR_METAL, M.Metal, metal)
			local coiffe = bloc(c, V(1.6, 0.5, 1.6), base * CFrame.new(0, 8.2, 0) * CFrame.Angles(0, math.pi / 4, 0), rgb(40, 90, 160), M.Metal, metal)
			local yeux = {}
			for _, ex in {-0.25, 0.25} do
				table.insert(yeux, bloc(c, V(0.22, 0.12, 0.08), base * CFrame.new(ex, 7.5, -0.56), rgb(255, 235, 170), M.Neon, {Transparency = 1, CastShadow = false}))
			end
			table.insert(statues, {tete = tete, coiffe = coiffe, yeux = yeux, cf = c.o * base * CFrame.new(0, 7.4, 0), z = z, t0 = -1})
			bloc(c, V(0.6, 2.2, 0.6), base * CFrame.new(1.3, 5.6, -0.3), OR_METAL, M.Metal, metal)
			bloc(c, V(0.25, 9, 0.25), base * CFrame.new(1.4, 4.8, -0.6), BOIS, M.Wood)
			bloc(c, V(0.5, 1, 0.2), base * CFrame.new(1.4, 9.6, -0.6) * CFrame.Angles(0, 0, math.pi / 4), OR_METAL, M.Metal, metal)
		end
	end
	-- poutres au-dessus de la nef
	for z = -8, 32, 5 do
		bloc(c, V(18.6, 1, 1.2), CFrame.new(0, 19.6, z), SOMBRE, M.Sandstone)
	end
	-- mur du fond, portail d'or et grandes statues assises derrière l'autel
	bloc(c, V(36, 28, 2), CFrame.new(0, 14, -21), GRES:Lerp(SOMBRE, 0.3), M.Sandstone)
	for _, s in {-1, 1} do
		bloc(c, V(1.6, 20, 1.6), CFrame.new(s * 8, 10, -19.6), OR_METAL, M.Metal, metal)
		bloc(c, V(13, 1.2, 1), CFrame.new(s * 6, 25, -19.8) * CFrame.Angles(0, 0, s * -0.42), OR_METAL, M.Metal, metal)
		local b = CFrame.new(s * 12.5, 0, -17.5)
		bloc(c, V(5, 3, 4), b * CFrame.new(0, 1.5, 0), SOMBRE, M.Sandstone)
		bloc(c, V(3.6, 5, 2.4), b * CFrame.new(0, 5.5, -0.4), GRES, M.Sandstone)
		bloc(c, V(3.6, 1.4, 3), b * CFrame.new(0, 3.7, 0.8), GRES, M.Sandstone)
		bloc(c, V(2, 2.2, 2), b * CFrame.new(0, 9.1, -0.4), GRES, M.Sandstone)
		bloc(c, V(2.6, 0.8, 2.4), b * CFrame.new(0, 10.6, -0.4), OR_METAL, M.Metal, metal)
	end
	bloc(c, V(17.2, 1.4, 1.6), CFrame.new(0, 20.6, -19.6), OR_METAL, M.Metal, metal)
	-- pylône d'entrée (z = 40), passage libre au milieu
	for _, s in {-1, 1} do
		bloc(c, V(13, 24, 5), CFrame.new(s * 10.5, 12, 40), GRES:Lerp(SOMBRE, 0.2), M.Sandstone)
		bloc(c, V(0.3, 14, 4), CFrame.new(s * 3.95, 9, 40), OR_METAL, M.Metal, metal)
		-- obélisques et palmiers dehors
		bloc(c, V(2, 16, 2), CFrame.new(s * 9, 8, 50), SOMBRE, M.Sandstone)
		bloc(c, V(1.5, 1.5, 1.5), CFrame.new(s * 9, 16.4, 50) * CFrame.Angles(math.pi / 4, 0, math.pi / 4), OR_METAL, M.Metal, metal)
		for k = 0, 2 do
			local px, pz = s * (15 + k * 6 + rng:NextNumber(-1, 1)), 47 + k * 5 + rng:NextNumber(-1, 1)
			local h = rng:NextNumber(9, 13)
			local tronc = CFrame.new(px, 0, pz) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15))
			bloc(c, V(0.9, h, 0.9), tronc * CFrame.new(0, h / 2, 0), rgb(120, 90, 50), M.Wood)
			for f = 0, 5 do
				local a = f / 6 * math.pi * 2
				bloc(c, V(0.6, 0.15, 5), tronc * CFrame.new(0, h, 0) * CFrame.Angles(0, a, 0) * CFrame.Angles(0.35, 0, 0) * CFrame.new(0, 0, -2.3),
					rgb(200, 160, 50), M.Grass)
			end
		end
	end
	bloc(c, V(8, 5, 5), CFrame.new(0, 21.5, 40), SOMBRE, M.Sandstone)
	disque(c, 1.8, 0.3, CFrame.new(0, 21.5, 37.4) * CFrame.Angles(0, math.pi / 2, 0), OR_METAL, M.Metal, {Reflectance = 0.3})
	-- piles de trésors : monticule d'or, pièces, lingots, coffre, gemmes
	for _, p in {V(-7, 0, -3.5), V(12.5, 0, -5), V(-13, 0, -12), V(13, 0, -13), V(-13.5, 0, 14.5), V(13.5, 0, 25.5), V(-7, 0, 33), V(7.5, 0, 36)} do
		local t = rng:NextNumber(1.2, 1.8)
		disque(c, t, 0.5, CFrame.new(p + V(0, 0.25, 0)), OR_METAL, M.Metal, {Reflectance = 0.3})
		disque(c, t * 0.6, 0.5, CFrame.new(p + V(0, 0.7, 0)), OR_METAL, M.Metal, {Reflectance = 0.3})
		for _ = 1, 6 do
			local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0.3, t + 0.4)
			disque(c, 0.28, 0.08, CFrame.new(p + V(math.cos(a) * r, rng:NextNumber(0.1, 0.9), math.sin(a) * r)) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6)),
				OR_METAL, M.Metal, {Reflectance = 0.35})
		end
		for _ = 1, 3 do
			bloc(c, V(0.9, 0.35, 0.45), CFrame.new(p + V(rng:NextNumber(-t, t), 0.45, rng:NextNumber(-t, t))) * CFrame.Angles(0, rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
				OR_METAL, M.Metal, metal)
		end
		local coffre = CFrame.new(p + V(rng:NextNumber(-0.6, 0.6), 0.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0) * CFrame.new(0, 0, t * 0.9)
		bloc(c, V(1.6, 1, 1), coffre, BOIS, M.Wood)
		bloc(c, V(1.7, 0.25, 1.1), coffre * CFrame.new(0, 0.55, 0), OR_METAL, M.Metal, metal)
		bloc(c, V(0.5, 0.5, 0.5), CFrame.new(p + V(0, 1.1, 0)) * CFrame.Angles(0.6, 0.6, 0), if rng:NextNumber() < 0.5 then rgb(200, 30, 60) else rgb(40, 160, 220), M.Glass,
			{Reflectance = 0.2})
	end
	-- plantes d'or en jarres le long de l'allée
	for _, s in {-1, 1} do
		for _, z in {10, 18, 26, 34} do
			local b = CFrame.new(s * 6.5, 0, z)
			disque(c, 0.7, 1.4, b * CFrame.new(0, 0.7, 0), rgb(170, 95, 55), M.Slate)
			disque(c, 0.5, 0.3, b * CFrame.new(0, 1.5, 0), OR_METAL, M.Metal, {Reflectance = 0.25})
			for f = 0, 4 do
				bloc(c, V(0.12, 2.4, 0.6), b * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, f * 1.257, 0) * CFrame.Angles(0.45, 0, 0) * CFrame.new(0, 1.1, 0),
					rgb(225, 175, 60), M.Metal, metal)
			end
		end
	end
	-- décombres le long des murs
	for _ = 1, 45 do
		local s = if rng:NextNumber() < 0.5 then -1 else 1
		local t = rng:NextNumber(0.5, 1.8)
		bloc(c, V(t, t * rng:NextNumber(0.5, 1), t * rng:NextNumber(0.7, 1.3)),
			CFrame.new(s * rng:NextNumber(10.5, 15.5), t * 0.3, rng:NextNumber(-18, 38)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)),
			GRES:Lerp(SOMBRE, rng:NextNumber(0, 0.6)), M.Sandstone)
	end
	-- dunes autour du temple
	for _ = 1, 26 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(55, 190)
		local t = rng:NextNumber(40, 90)
		bloc(c, Vector3.one * t, CFrame.new(math.cos(a) * r, -t * 0.38, 8 + math.sin(a) * r), rgb(222, 180, 120):Lerp(rgb(200, 150, 95), rng:NextNumber(0, 1)), M.Sand,
			{Shape = Enum.PartType.Ball})
	end
	-- montagnes au fond
	for k = 0, 17 do
		local a = k / 18 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local r = rng:NextNumber(240, 320)
		local base = CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(0, -a, 0)
		for e = 0, 2 do
			local t = rng:NextNumber(70, 120) * (1 - e * 0.25)
			bloc(c, V(t, t, t), base * CFrame.new(rng:NextNumber(-20, 20), t * 0.25 + e * 18, rng:NextNumber(-15, 15)) * CFrame.Angles(math.pi / 4, rng:NextNumber(0, 6), math.pi / 4),
				rgb(175, 120, 75):Lerp(rgb(130, 85, 55), rng:NextNumber(0, 1)), M.Sandstone)
		end
	end
	return statues
end

-- ================= Orichalque : mise en scène vivante =================
-- Les statues tournent la tête vers le mineur et leurs yeux s'allument à son passage ; les rayons du soleil d'or et
-- deux engrenages du mur du fond s'éveillent ; le grand portail s'ouvre à la révélation ; les incrustations de l'allée
-- se remplissent d'or jusqu'au piédestal ; pluie de paillettes d'or, puis averse au climax. Aucune lumière ne change.
local function vivantOrichalque(c: Ctx, statues: {Statue}, rayonsSoleil: {Part}, OR: Color3, OR_METAL: Color3)
	local metal = {Reflectance = 0.3}
	local centreSoleil = c.o * CFrame.new(0, 12, -12.2)
	local locauxRayons: {CFrame} = {}
	for _, r in rayonsSoleil do
		table.insert(locauxRayons, centreSoleil:ToObjectSpace(r.CFrame))
	end
	-- engrenages du mur du fond
	local engrenages: {{centre: CFrame, dents: {Part}, locaux: {CFrame}, sens: number}} = {}
	for _, s in {-1, 1} do
		disque(c, 2, 0.3, CFrame.new(s * 11.5, 23.5, -19.85) * CFrame.Angles(0, math.pi / 2, 0), OR_METAL, M.Metal, {Reflectance = 0.3})
		local dents, locaux = {}, {}
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			table.insert(dents, bloc(c, V(0.7, 0.6, 0.35), CFrame.new(), OR_METAL, M.Metal, metal))
			table.insert(locaux, CFrame.new(math.cos(a) * 2.2, math.sin(a) * 2.2, 0) * CFrame.Angles(0, 0, a))
		end
		table.insert(engrenages, {centre = c.o * CFrame.new(s * 11.5, 23.5, -19.85), dents = dents, locaux = locaux, sens = s})
	end
	-- portail : deux battants sur gonds devant une lueur dorée
	bloc(c, V(14.4, 18, 0.1), CFrame.new(0, 9, -19.95), rgb(255, 205, 120), M.Neon, {Transparency = 0.45, CastShadow = false})
	local battants: {{p: Part, bande: Part, gond: CFrame, s: number}} = {}
	for _, s in {-1, 1} do
		local p = bloc(c, V(7.2, 18, 0.5), CFrame.new(), rgb(120, 80, 35), M.Metal, {Reflectance = 0.15})
		local bande = bloc(c, V(0.5, 18, 0.55), CFrame.new(), OR_METAL, M.Metal, metal)
		table.insert(battants, {p = p, bande = bande, gond = c.o * CFrame.new(s * 7.2, 9, -19.4), s = s})
	end
	-- incrustations qui se remplissent d'or
	local filets: {Part} = {}
	for _, s in {-1, 1} do
		table.insert(filets, bloc(c, V(0.32, 0.08, 0.05), CFrame.new(s * 2.4, 0.06, 30), OR, M.Neon, {Transparency = 0.35, CastShadow = false}))
	end
	-- pluie de paillettes
	local zone = bloc(c, V(16, 0.5, 44), CFrame.new(0, 18.4, 10), Color3.new(), M.SmoothPlastic, {Transparency = 1, CastShadow = false})
	local pluie = emetteur(zone, {Texture = TEX_ETINCELLE, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Color = ColorSequence.new(rgb(255, 235, 160), OR), LightEmission = 0.4, Rate = 0, Lifetime = NumberRange.new(2.5, 3.5),
		Speed = NumberRange.new(0.2, 0.8), Acceleration = V(0, -5, 0), EmissionDirection = Enum.NormalId.Bottom, Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200), Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.1)})})
	local reveleT, climaxT = -1, -1
	local tour, engrenage = 0, 0
	local function poserPortail(ouvert: number)
		for _, b in battants do
			local cf = b.gond * CFrame.Angles(0, b.s * ouvert * 1.65, 0) * CFrame.new(-b.s * 3.6, 0, 0)
			b.p.CFrame = cf
			b.bande.CFrame = cf * CFrame.new(b.s * 3.1, 0, 0)
		end
	end
	local function poserEngrenages()
		for _, en in engrenages do
			local cfE = en.centre * CFrame.Angles(0, 0, engrenage * en.sens)
			for k, d in en.dents do
				d.CFrame = cfE * en.locaux[k]
			end
		end
	end
	poserPortail(0)
	poserEngrenages()
	c.animer = function(e: Etat)
		local ts, dts = e.ts, e.dts
		local enLocal = c.o:PointToObjectSpace(e.mineur)
		for _, st in statues do
			if st.t0 < 0 and enLocal.Z < st.z + 4 then
				st.t0 = ts
				e.note(SON.bouton, 0.32, 0.08)
			end
			if st.t0 >= 0 then
				local w = lisse((ts - st.t0) / 0.9)
				local v = st.cf:PointToObjectSpace(e.mineur)
				local cf = st.cf * CFrame.Angles(0, math.clamp(math.atan2(-v.X, -v.Z), -0.75, 0.75) * w, 0)
				st.tete.CFrame = cf
				st.coiffe.CFrame = cf * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, math.pi / 4, 0)
				local tr = 1 - 0.7 * w
				if climaxT >= 0 then tr = math.max(0.05, tr - 0.6 * math.exp(-(ts - climaxT) * 2)) end
				for k, oeil in st.yeux do
					oeil.CFrame = cf * CFrame.new(if k == 1 then -0.25 else 0.25, 0.1, -0.56)
					oeil.Transparency = tr
				end
			end
		end
		local vit = 0.08
		if reveleT >= 0 then vit = 0.08 + 0.5 * lisse((ts - reveleT) / 1.5) end
		if climaxT >= 0 then vit += 2.2 * math.exp(-(ts - climaxT) * 1.2) end
		tour += vit * dts
		local rot = centreSoleil * CFrame.Angles(0, 0, tour)
		for k, r in rayonsSoleil do
			r.CFrame = rot * locauxRayons[k]
		end
		if reveleT >= 0 then
			engrenage += vit * 1.6 * dts
			poserEngrenages()
			poserPortail(lisse((ts - reveleT - 0.3) / 2.4))
			local long = 33 * lisse((ts - reveleT - 0.2) / 1.8) + 0.05
			for k, f in filets do
				f.Size = V(0.32, 0.08, long)
				f.CFrame = c.o * CFrame.new(if k == 1 then -2.4 else 2.4, 0.06, 30 - long / 2)
			end
		end
	end
	c.evenement = function(nom: string, e: Etat)
		if nom == "revele" then
			reveleT = e.ts
			pluie.Rate = 28
			e.note(SON.impact, 0.16, 0.35)
			e.note(SON.bouton, 0.28, 0.18)
		elseif nom == "climax" then
			climaxT = e.ts
			pluie:Emit(260)
			pluie.Rate = 60
			e.note(SON.bouton, 0.22, 0.25)
		end
	end
end

-- ================= Orichalque : Sanctuaire d'orichalque =================
local function orichalque(c: Ctx): (Eclairage, Color3)
	local rng = c.rng
	local OR = rgb(255, 176, 60)
	local GRES = rgb(214, 176, 120)
	local OR_METAL = rgb(230, 165, 50)
	-- désert tout autour, puis le parvis dallé
	sol(c, V(900, 2, 900), CFrame.new(0, -1.15, 0), rgb(226, 186, 128), M.Sand)
	ecrin(c, 430, -20, 320, rgb(205, 155, 110))
	-- soleil couchant voilé par la brume, derrière l'autel
	bloc(c, V(80, 80, 80), CFrame.new(0, 60, -300), rgb(255, 205, 120), M.Neon, {Shape = Enum.PartType.Ball, CastShadow = false, Transparency = 0.45})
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
		feu.Size = 3.2
		feu.Heat = 7
		feu.Color = rgb(255, 150, 40)
		feu.SecondaryColor = rgb(255, 230, 120)
		feu.Parent = vasque
		lumiere(vasque, rgb(255, 160, 70), 16, 1.4)
	end
	-- autel en gradins et soleil d'orichalque derrière le socle
	for k = 0, 3 do
		bloc(c, V(22 - k * 4, 1.2, 6 - k), CFrame.new(0, 0.6 + k * 1.2, -9 - k * 0.6), GRES:Lerp(rgb(150, 110, 60), k * 0.08), M.Sandstone)
	end
	local soleil = disque(c, 5.5, 0.6, CFrame.new(0, 12, -12) * CFrame.Angles(0, math.rad(90), 0), OR, M.Neon, {CastShadow = false})
	lumiere(soleil, OR, 30, 1)
	local rayonsSoleil: {Part} = {}
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		table.insert(rayonsSoleil, bloc(c, V(0.7, 4, 0.3), CFrame.new(math.cos(a) * 7.8, 12 + math.sin(a) * 7.8, -12.2) * CFrame.Angles(0, 0, a - math.pi / 2),
			OR_METAL, M.Metal, {Reflectance = 0.35}))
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
			{Transparency = 0.97, CastShadow = false})
	end
	-- poussière d'or qui danse dans la lumière
	ambiance(c, V(60, 18, 60), V(0, 8, 8), {Texture = TEX_ETINCELLE, Color = ColorSequence.new(rgb(255, 240, 180), OR),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 0)}),
		Lifetime = NumberRange.new(3, 6), Rate = 60, Speed = NumberRange.new(0.2, 0.5), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0, 0.15, 0)})
	-- vent de sable bas
	ambiance(c, V(120, 2, 120), V(0, 1, 0), {Texture = TEX_FUMEE, LightEmission = 0, LightInfluence = 1, Color = ColorSequence.new(rgb(230, 195, 140)),
		Size = NumberSequence.new(3, 7), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.85), NumberSequenceKeypoint.new(1, 1)}),
		Lifetime = NumberRange.new(3, 5), Rate = 10, Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Right})
	vivantOrichalque(c, temple(c, GRES, OR_METAL), rayonsSoleil, OR, OR_METAL)
	socle(c, rgb(190, 150, 90), M.Sandstone, OR)
	return {
		ClockTime = 17.4, Brightness = 1.3, Ambient = rgb(90, 70, 52), OutdoorAmbient = rgb(115, 90, 65),
		FogColor = rgb(205, 155, 110), FogStart = 70, FogEnd = 380, ExposureCompensation = -0.9, Remplissage = 0,
	}, OR
end

-- ================= Néantite : mise en scène vivante =================
-- Trois anneaux runiques qui tournent (au-dessus du piédestal, plus haut, et au sol) et accélèrent à son approche ;
-- éclats qui gravitent autour du minerai, se resserrent et se réassemblent autour de lui quand il le prend, puis
-- sont soufflés au climax ; bulle de distorsion autour du minerai ; les fissures de l'île pulsent en onde.
local function vivantNeantite(c: Ctx, fissures: {Part}, VIOLET: Color3, ROSE: Color3, BASALTE: Color3)
	local rng = c.rng
	local axe = c.o.Position
	type Anneau = {blocs: {Part}, rayon: number, y: number, sens: number, angle: number}
	local anneaux: {Anneau} = {}
	for _, def in {{n = 16, r = 2.6, y = 4.5, sens = 1, t = V(0.25, 0.25, 0.9)}, {n = 14, r = 3.6, y = 8.6, sens = -1, t = V(0.22, 0.22, 1.2)},
		{n = 22, r = 5.6, y = 0.06, sens = 0.4, t = V(0.3, 0.04, 1.1)}} do
		local blocs = {}
		for k = 1, def.n do
			table.insert(blocs, bloc(c, def.t, CFrame.new(), if k % 2 == 0 then ROSE else VIOLET, M.Neon, {CastShadow = false, Transparency = 0.35}))
		end
		table.insert(anneaux, {blocs = blocs, rayon = def.r, y = def.y, sens = def.sens, angle = 0})
	end
	type Eclat = {p: Part, r: number, incl: CFrame, phase: number, vit: number}
	local eclats: {Eclat} = {}
	for k = 1, 24 do
		local t = rng:NextNumber(0.25, 0.7)
		local p = bloc(c, V(t, t * 1.4, t * 0.8), CFrame.new(), if k % 3 == 0 then ROSE else BASALTE, if k % 3 == 0 then M.Neon else M.Basalt,
			{CastShadow = false, Transparency = if k % 3 == 0 then 0.25 else 0})
		table.insert(eclats, {p = p, r = rng:NextNumber(3.4, 6.4), incl = CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5)),
			phase = rng:NextNumber(0, math.pi * 2), vit = rng:NextNumber(0.7, 1.3)})
	end
	local bulle = bloc(c, Vector3.one * 3, CFrame.new(0, -60, 0), VIOLET, M.ForceField, {Shape = Enum.PartType.Ball, CastShadow = false, Transparency = 1})
	-- Ces pièces de décor locales n'ont aucun auditeur de Position/Orientation.
	local pieces: {BasePart} = {}
	for _, an in anneaux do
		for _, p in an.blocs do table.insert(pieces, p) end
	end
	for _, ec in eclats do table.insert(pieces, ec.p) end
	local positions: {CFrame} = table.create(#pieces)
	local reveleT, priseT, climaxT = -1, -1, -1
	local tours = 0
	c.animer = function(e: Etat)
		local ts, dts = e.ts, e.dts
		local vit = 0.35 + 1.6 * e.proximite
		if climaxT >= 0 then vit += 4 * math.exp(-(ts - climaxT) * 1.3) end
		local gonfle = if climaxT >= 0 then 1 + 0.5 * math.exp(-(ts - climaxT) * 2) else 1
		local index = 0
		for _, an in anneaux do
			an.angle += vit * an.sens * dts
			local n = #an.blocs
			for k = 1, n do
				local a = an.angle + k / n * math.pi * 2
				index += 1
				positions[index] = CFrame.new(axe + V(math.cos(a) * an.rayon * gonfle, an.y, math.sin(a) * an.rayon * gonfle)) * CFrame.Angles(0, -a, 0)
			end
		end
		tours += dts * (0.6 + 1.4 * e.proximite)
		local serre = if priseT >= 0 then lisse((ts - priseT) / 1.3) else 0
		local centre = (axe + V(0, 4, 0)):Lerp(e.minerai, serre)
		local souffle = if climaxT >= 0 then (ts - climaxT) * 30 else 0
		for _, ec in eclats do
			local r = ec.r + (1 - ec.r) * serre * 0.82 + souffle
			local a = ec.phase + tours * ec.vit * (1 + 2.5 * serre)
			index += 1
			positions[index] = CFrame.new(centre) * ec.incl * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(a, a * 0.7, 0)
			if climaxT >= 0 then ec.p.Transparency = math.min(1, (ts - climaxT) * 0.9) end
		end
		workspace:BulkMoveTo(pieces, positions, Enum.BulkMoveMode.FireCFrameChanged)
		if reveleT >= 0 then
			local taille = 3.2 + 0.35 * math.sin(ts * 3)
			local tr = 1 - 0.75 * lisse((ts - reveleT) / 1)
			if climaxT >= 0 then
				local u = (ts - climaxT) / 0.9
				taille += 36 * lisse(u)
				tr = math.max(tr, math.min(1, 0.25 + u * 0.8))
			end
			bulle.Size = Vector3.one * taille
			bulle.CFrame = CFrame.new(e.minerai)
			bulle.Transparency = tr
		end
		if climaxT >= 0 then
			local front = (ts - climaxT) * 22
			for _, f in fissures do
				local d = (f.Position - axe).Magnitude - front
				f.Transparency = 0.4 - 0.4 * math.exp(-d * d / 25)
			end
		end
	end
	c.evenement = function(nom: string, e: Etat)
		if nom == "revele" then
			reveleT = e.ts
			e.note(SON.souffle, 0.22, 0.25)
		elseif nom == "prise" then
			priseT = e.ts
			e.note(SON.souffle, 0.3, 0.2)
		elseif nom == "climax" then
			climaxT = e.ts
			e.note(SON.souffle, 0.18, 0.4)
		end
	end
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
	local fissures: {Part} = {}
	for _ = 1, 22 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(5, 27)
		local x, z = math.cos(a) * r, 6 + math.sin(a) * r
		table.insert(fissures, bloc(c, V(0.2, 0.05, rng:NextNumber(2, 6)), CFrame.new(x, 0.02, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), VIOLET, M.Neon,
			{CastShadow = false, Transparency = 0.4}))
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
		local tween = TweenService:Create(p, TweenInfo.new(rng:NextNumber(3, 6), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{CFrame = p.CFrame * CFrame.new(0, rng:NextNumber(1.5, 4), 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)})
		table.insert(c.flottements, tween)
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
	ecrin(c, 470, -260, 330, rgb(22, 10, 42))
	-- nébuleuses lointaines qui teintent le fond
	for _, n in {{p = V(160, 40, -260), t = 120, c = ROSE}, {p = V(-260, -40, 60), t = 150, c = VIOLET}, {p = V(120, 90, 260), t = 110, c = rgb(90, 60, 255)}} do
		bloc(c, Vector3.one * n.t, CFrame.new(n.p), n.c, M.Neon, {Shape = Enum.PartType.Ball, CastShadow = false, Transparency = 0.82})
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
	-- lumière de remplissage douce le long de l'allée et sur l'île (plus de zones noires)
	for _, p in {V(0, 9, 26), V(0, 9, 16), V(0, 9, 6), V(-14, 10, 4), V(14, 10, 4), V(0, 10, -10)} do
		lumiere(bloc(c, Vector3.one, CFrame.new(p), Color3.new(), M.SmoothPlastic, {Transparency = 1, CastShadow = false}), rgb(205, 185, 255), 24, 1.05)
	end
	socle(c, rgb(20, 14, 30), M.Glass, VIOLET)
	vivantNeantite(c, fissures, VIOLET, ROSE, BASALTE)
	return {
		ClockTime = 0, Brightness = 0, Ambient = rgb(144, 115, 184), OutdoorAmbient = rgb(121, 98, 167),
		FogColor = rgb(22, 10, 42), FogStart = 80, FogEnd = 420, ExposureCompensation = -0.5, Remplissage = 0.6,
	}, VIOLET
end

local BATISSEURS: {[string]: (Ctx) -> (Eclairage, Color3)} = {
	Diamant = diamant,
	Orichalque = orichalque,
	Neantite = neantite,
}
local NOMS = {Diamant = "La Grotte de cristal", Orichalque = "Le Sanctuaire d'orichalque", Neantite = "Le Néant"}
local DEVISES = {Diamant = "Né du cœur gelé de la montagne", Orichalque = "Le métal des rois oubliés", Neantite = "Arraché au silence entre les étoiles"}
local MUSIQUES: {[string]: Musique} = {
	-- carillon de cristal (arpège majeur aigu), nappe grave tremblante, pas sur la pierre gelée avec un tintement
	Diamant = {son = SON.ping, base = 1.15, gamme = {0, 7, 12, 16, 19, 16, 12, 7}, tempo = 0.38, basse = SON.impact, hauteurBasse = 0.2,
		accord = {0, 4, 7, 12, 19}, drone = SON.impact, hauteurDrone = 0.09, volumeDrone = 0.22, pas = 0.85, couche = SON.ping, hauteurCouche = 3.1},
	-- gamme orientale (phrygien dominant), tambour sourd, vent chaud en nappe, pas sur les dalles
	Orichalque = {son = SON.ping, base = 0.78, gamme = {0, 1, 4, 5, 7, 8, 7, 4}, tempo = 0.32, basse = SON.impact, hauteurBasse = 0.32,
		accord = {0, 4, 7, 12, 16}, drone = SON.souffle, hauteurDrone = 0.12, volumeDrone = 0.2, pas = 1, couche = SON.bouton, hauteurCouche = 0.42},
	-- accord mineur 9 très lent et grave, souffle cosmique, pas irréels (très graves, sans surface)
	Neantite = {son = SON.ping, base = 0.52, gamme = {0, 3, 7, 10, 14, 10, 7, 3}, tempo = 0.5, basse = SON.impact, hauteurBasse = 0.14,
		accord = {0, 3, 7, 10, 14}, drone = SON.souffle, hauteurDrone = 0.07, volumeDrone = 0.28, pas = 0.55, couche = nil, hauteurCouche = 1},
}

function Themes.existe(id: string): boolean
	return BATISSEURS[id] ~= nil
end

function Themes.preparer(id: string, origine: CFrame): Monde?
	local f = BATISSEURS[id]
	if not f then return nil end
	local modele = Instance.new("Model")
	modele.Name = "MondeDecouverte_" .. id
	local c: Ctx = {lots = {}, nombre = 0, limite = os.clock() + BUDGET, flottements = {},
		o = origine, rng = Random.new(1234), animer = nil, evenement = nil}
	local eclairage, couleur = f(c)
	local activation, actif, retire = false, false, false
	local function activer()
		if activation then
			while not actif and not retire do RunService.Heartbeat:Wait() end
			return
		end
		if retire then return end
		activation = true
		modele.Parent = workspace
		local limite = os.clock() + BUDGET
		for i, lot in c.lots do
			if i > 1 and (os.clock() >= limite or (i - 1) % 4 == 0) then
				RunService.Heartbeat:Wait()
				if retire then return end
				limite = os.clock() + BUDGET
			end
			lot.Parent = modele
		end
		for _, tween in c.flottements do tween:Play() end
		actif = true
	end
	local function retirer()
		if retire then return end
		retire = true
		for _, tween in c.flottements do tween:Destroy() end
		table.clear(c.flottements)
		local limite = os.clock() + BUDGET
		for i, lot in c.lots do
			if i > 1 and (os.clock() >= limite or (i - 1) % 4 == 0) then
				RunService.Heartbeat:Wait()
				limite = os.clock() + BUDGET
			end
			lot:Destroy()
		end
		table.clear(c.lots)
		modele:Destroy()
	end
	return {
		modele = modele,
		activer = activer,
		retirer = retirer,
		eclairage = eclairage,
		minerai = (origine * CFrame.new(0, SOCLE_HAUT, 0)).Position, -- dessus du piédestal
		depart = origine * CFrame.new(0, 3.2, 27),
		couleur = couleur,
		nom = NOMS[id] or id,
		devise = DEVISES[id] or "",
		musique = MUSIQUES[id],
		animer = c.animer or function(_: Etat) end,
		evenement = c.evenement or function(_: string, _: Etat) end,
	}
end

return Themes
