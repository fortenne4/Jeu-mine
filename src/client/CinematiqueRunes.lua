-- Cabinet de Balthazar · MODULE CLIENT (14/12/2026 ; appelé par Runes.client.lua)
-- Mise en scène locale du tirage des runes, loin de la carte : caméra, éclairage et animations. Le décor, le sorcier et les
-- gobelets viennent de CabinetAmbroise.lua. Rien n'est envoyé au serveur ni aux autres joueurs.
--   local s = CinematiqueRunes.ouvrir()     caméra et éclairage pris ; à appeler sous un écran noir
--   s.habiller(palier)                      gobelets du tirage choisi (1 Argile, 2 Cuivre, 3 Argent, 4 Or)
--   s.montrer(cles)                         pose les trois runes tirées sur la table, une par une
--   s.melanger()                            couvre, échange, tourbillon dans la fumée : on ne peut plus suivre une rune
--   s.reveler(gobelet, contenu)             ouvre le gobelet choisi ; s.devoiler(gobelet, contenu) : les deux autres
--   s.ranger()                              débarrasse la table ; s.survol = 1 à 3 ; s.vitesse = 12 pour passer
--   s.fermer()                              rend la caméra et l'éclairage
-- Les animations attendent leur fin ; elles rendent la main tout de suite si la scène est fermée (s.vivante = false).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Runes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Runes"))
local RunesModeles = require(script.Parent:WaitForChild("RunesModeles"))
local Reglages = require(script.Parent:WaitForChild("Reglages"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))

local Cabinet = require(script.Parent:WaitForChild("CabinetAmbroise"))

-- Sons de Balthazar choisis le 16/12 au banc d'écoute : « Pop doux » quand une cloche est posée sur une rune,
-- « Ding cristal » quand les deux autres runes sont montrées. {id, volume, hauteur}
local SONS_BALTHAZAR = {cloche = {9117841338, 0.4, 0.8}, rune = {9126073026, 0.3, 1}}
local sonsBalthazar: {[string]: Sound} = {}
local function sonBalthazar(nom: string)
	local def = SONS_BALTHAZAR[nom]
	local s = sonsBalthazar[nom]
	if not s then
		s = Instance.new("Sound")
		s.Name = "Balthazar_" .. nom
		s.SoundId = "rbxassetid://" .. def[1]
		s.Volume = def[2]
		s.Parent = game:GetService("SoundService")
		sonsBalthazar[nom] = s
	end
	s.PlaybackSpeed = def[3] * (0.96 + math.random() * 0.08)
	game:GetService("SoundService"):PlayLocalSound(s)
end

local joueur = Players.LocalPlayer
local CinematiqueRunes = {}

local V, RGB = Vector3.new, Color3.fromRGB
local U, ORIGINE = Cabinet.U, Cabinet.ORIGINE -- 1 unité de la maquette = U studs ; dessus de la table, +Z vers la caméra
local X = {-1.35 * U, 0, 1.35 * U}
local ZG = 0.35 * U
local FOV = 42
local CAMERA = CFrame.lookAt(V(0, 2.45, 4.9) * U, V(0, 0.72, -0.4) * U)
local TAILLE_RUNE = 1.3 * U
local REPOS = {V(-0.75, 0.12, -0.95), V(0.75, 0.12, -0.95)} -- mains du sorcier posées sur la table (unités)
local MAIN = V(1, 3.8, -2.2) -- au-dessus de sa main droite : les runes en partent (studs)
local ETINCELLE, FUMEE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"

local function doux(t: number): number
	return t * t * (3 - 2 * t)
end

-- Point invisible : support d'une lumière ou de particules
local function point(parent: Instance, position: Vector3, taille: Vector3?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame = taille or V(0.2, 0.2, 0.2), ORIGINE * CFrame.new(position)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Parent = parent
	return p
end

local function emetteur(parent: Instance, props: {[string]: any}): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- ================= Scène =================
local ECLAIRAGE = {ClockTime = 0, Brightness = 0, Ambient = RGB(118, 100, 92), OutdoorAmbient = RGB(118, 100, 92), FogColor = RGB(20, 12, 30),
	FogStart = 400, FogEnd = 2000, ExposureCompensation = 0,
	EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0.15, -- sans la lumière du ciel du village, qui brûlait les couleurs
	ColorShift_Top = Color3.new(), ColorShift_Bottom = Color3.new()}
local PAIRES = {{1, 2}, {2, 3}, {1, 3}}

-- Place du cabinet : dans le ciel juste au-dessus du joueur, là où l'éclairage du moteur est déjà prêt
-- (téléportée à 6 000 studs, la caméra attendait 2 s que les lampes soient calculées). On prend la première
-- hauteur où aucune pièce de la carte ne traverse la pièce ; sinon l'ancienne place, loin de tout.
local function placeCabinet(): CFrame
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not (racine and racine:IsA("BasePart")) then return Cabinet.ORIGINE end
	local base = racine.Position
	local filtre = OverlapParams.new()
	filtre.FilterType = Enum.RaycastFilterType.Exclude
	filtre.FilterDescendantsInstances = {joueur.Character}
	for hauteur = 60, 220, 20 do
		local cf = CFrame.new(math.round(base.X), math.round(base.Y + hauteur), math.round(base.Z))
		local ok, gene = pcall(function()
			return workspace:GetPartBoundsInBox(cf * CFrame.new(0, 2.2 * U, 0.5 * U), V(20, 11, 16) * U, filtre)
		end)
		if ok and #gene == 0 then return cf end
	end
	return Cabinet.ORIGINE
end

function CinematiqueRunes.ouvrir()
	local camera = workspace.CurrentCamera
	local s: any = {vivante = true, vitesse = 1, survol = nil}
	local effets = Reglages.vfx()

	local sauve: {[string]: any} = {}
	for cle in ECLAIRAGE do
		sauve[cle] = (Lighting :: any)[cle]
	end
	local retires: {Instance} = {}
	local propres: {[Instance]: boolean} = {}
	-- effets du jeu coupés, y compris ceux qu'un autre script rallume pendant la scène : ils brûlaient les couleurs
	local function couperEffets(parent: Instance)
		for _, d in parent:GetChildren() do
			if d:IsA("Atmosphere") then
				d.Parent = nil
				table.insert(retires, d)
			elseif d:IsA("PostEffect") and d.Enabled and not propres[d] then
				d.Enabled = false
				if not table.find(retires, d) then table.insert(retires, d) end
			end
		end
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.12, 16, 2.6
	bloom.Parent = Lighting
	local couleurs = Instance.new("ColorCorrectionEffect")
	couleurs.Saturation = -0.08
	couleurs.Parent = Lighting
	propres[bloom], propres[couleurs] = true, true
	couperEffets(Lighting)
	couperEffets(camera)

	Cabinet.placer(placeCabinet())
	ORIGINE = Cabinet.ORIGINE
	local dossier = Instance.new("Folder")
	dossier.Name = "CinematiqueRunes"
	dossier.Parent = workspace
	local animerDecor = Cabinet.decor(dossier)
	local poserSorcier = Cabinet.sorcier(dossier)

	-- lumière qui prend la couleur de la rune révélée
	local halo = point(dossier, V(0, 2, 4))
	local lueur = Instance.new("PointLight")
	lueur.Brightness, lueur.Range, lueur.Shadows = 0, 14, false
	lueur.Parent = halo
	local etincelles = emetteur(halo, {Texture = ETINCELLE, LightEmission = 1, Lifetime = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = V(0, -4, 0), Size = NumberSequence.new(0.35, 0), RotSpeed = NumberRange.new(-90, 90)})
	local fumee = emetteur(point(dossier, V(0, 1, ZG + 1.6), V(7, 1, 2)), {Texture = FUMEE, LightEmission = 0.35,
		Color = ColorSequence.new(RGB(150, 110, 230), RGB(92, 62, 160)), Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(0.6, 2),
		SpreadAngle = Vector2.new(180, 60), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Size = NumberSequence.new(1.6, 4),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.35), NumberSequenceKeypoint.new(1, 1)}),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume})
	if effets then
		emetteur(point(dossier, V(0, 5, -3), V(20, 8, 10)), {Texture = ETINCELLE, LightEmission = 1, Rate = 5, Color = ColorSequence.new(RGB(190, 160, 255)),
			Lifetime = NumberRange.new(3, 6), Speed = NumberRange.new(0.1, 0.5), SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.12), NumberSequenceKeypoint.new(1, 0)}),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume})
	end

	-- gobelets[i] : le gobelet i ; cases[i] : sa place actuelle sur la table (1 à gauche, 3 à droite)
	local gobelets: {Model} = {Cabinet.gobelet(dossier), Cabinet.gobelet(dossier), Cabinet.gobelet(dossier)}
	local cases = {1, 2, 3}
	local positions: {CFrame} = {}
	local souleve = {0, 0, 0}
	-- lueur orange sur le gobelet que vise le curseur : un contour doux
	local ORANGE = RGB(255, 150, 40)
	local contourSurvol = Instance.new("Highlight")
	contourSurvol.FillColor, contourSurvol.FillTransparency = ORANGE, 0.72
	contourSurvol.OutlineColor, contourSurvol.OutlineTransparency = RGB(255, 178, 70), 0.2
	contourSurvol.DepthMode = Enum.HighlightDepthMode.Occluded
	contourSurvol.Enabled = false
	contourSurvol.Parent = dossier
	local function poserGobelet(i: number, cf: CFrame)
		positions[i] = cf
		gobelets[i]:PivotTo(ORIGINE * cf)
	end
	local function place(c: number): Vector3
		return V(X[c], 0.02, ZG)
	end
	local function remise(i: number): Vector3 -- gobelets rangés à droite de la table
		return V(2.55 * U, 0.02, -1.15 * U + (i - 1) * 1.02 * U)
	end

	-- runes : posées sur la table ou cachées ; sorties : révélées
	local runes: {any} = {}
	local sorties: {any} = {}
	local function nouvelleRune(cle: string): any
		local m = RunesModeles.modele(cle, TAILLE_RUNE)
		return {cle = cle, modele = m, echelle = 1, base = m:GetScale()}
	end
	local function poserRune(r: any, cf: CFrame, echelle: number?)
		if echelle and math.abs(echelle - r.echelle) > 0.001 then
			r.echelle = echelle
			r.modele:ScaleTo(echelle * r.base)
		end
		r.modele:PivotTo(ORIGINE * cf * CFrame.Angles(0, math.pi, 0)) -- face gravée vers la caméra
	end
	local function vider(liste: {any})
		for _, r in liste do
			r.modele:Destroy()
		end
		table.clear(liste)
	end

	local regard, secousse, zoom = 0, 0, 0
	local mains = {REPOS[1], REPOS[2]}
	local suivi: {number?} = {nil, nil} -- gobelet tenu par chaque main
	local envol = false -- tourbillon : les deux mains jettent le sort
	local cibleLeve, cibleRegard, cibleZoom = 0, 0, 0
	local choisissable = false

	-- Anime de 0 à 1 ; rend faux si la scène a été fermée entre-temps
	local function anim(duree: number, f: (number) -> ()): boolean
		local t = 0
		while t < 1 and s.vivante do
			local dt = RunService.RenderStepped:Wait()
			if not s.vivante then return false end
			t = math.min(1, t + dt * s.vitesse / duree)
			f(t)
		end
		return s.vivante
	end

	local t0 = os.clock()
	local connexion = RunService.RenderStepped:Connect(function(dt: number)
		local t = os.clock() - t0
		for cle, v in ECLAIRAGE do -- le cycle jour / nuit continue ailleurs : on garde l'éclairage du cabinet
			if (Lighting :: any)[cle] ~= v then (Lighting :: any)[cle] = v end
		end
		local k = math.min(1, dt * 5)
		regard += (cibleRegard - regard) * k
		zoom += (cibleZoom - zoom) * math.min(1, dt * 3)
		secousse *= math.max(0, 1 - dt * 7)
		for m = 1, 2 do
			local s0 = if m == 1 then -1 else 1
			local but, vite = REPOS[m], 7
			local tenu = suivi[m]
			if tenu then
				but, vite = positions[tenu].Position / U + V(0, 1.06, -0.05), 26
			elseif envol then
				but = V(s0 * (1.05 + math.sin(t * 7 + m) * 0.1), 1.45 + math.cos(t * 9 + m * 2) * 0.1, -0.75)
			elseif m == 2 and cibleLeve > 0 then -- la main droite présente les runes
				but = V(0.35 + regard * 0.25, 1.05 + math.sin(t * 5) * 0.04, -0.95)
			end
			mains[m] = mains[m]:Lerp(but, math.min(1, dt * vite))
		end
		poserSorcier(mains, regard, t)
		animerDecor(t)
		couperEffets(Lighting)
		contourSurvol.Enabled = false
		if choisissable then
			for i = 1, 3 do
				local c = cases[i]
				souleve[i] += ((if s.survol == c then 0.5 else 0) - souleve[i]) * math.min(1, dt * 12)
				gobelets[i]:PivotTo(ORIGINE * CFrame.new(place(c) + V(0, souleve[i], 0)))
				if s.survol == c then
					contourSurvol.Adornee, contourSurvol.Enabled = gobelets[i], true
				end
			end
			cibleRegard = if s.survol then s.survol - 2 else 0
		end
		-- écran étroit : on recule pour garder les trois gobelets dans le cadre
		local v = camera.ViewportSize
		local recul = math.clamp(1.5 / math.max(v.X / math.max(v.Y, 1), 0.4), 1, 2.4) - 1
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = FOV
		camera.CFrame = ORIGINE * CAMERA * CFrame.new(math.sin(t * 0.35) * 0.08 + (math.random() - 0.5) * secousse,
			math.sin(t * 0.5) * 0.05 + (math.random() - 0.5) * secousse, recul * 14 - zoom)
	end)

	function s.ranger()
		choisissable = false
		vider(runes)
		vider(sorties)
		lueur.Brightness = 0
		fumee.Rate = 0
		cibleLeve, cibleRegard, cibleZoom = 0, 0, 0
		suivi[1], suivi[2], envol = nil, nil, false
		for i = 1, 3 do
			cases[i], souleve[i] = i, 0
			poserGobelet(i, CFrame.new(remise(i)))
		end
	end

	-- gobelets du tirage choisi (1 Argile … 4 Or) : mêmes places, nouveau modèle
	function s.habiller(palier: number)
		-- toujours refaits : au premier tirage, les modèles 3D ont pu arriver après la construction du cabinet
		for i = 1, 3 do
			gobelets[i]:Destroy()
			gobelets[i] = Cabinet.gobelet(dossier, palier)
			gobelets[i]:PivotTo(ORIGINE * (positions[i] or CFrame.new(remise(i))))
		end
	end

	function s.montrer(cles: {string})
		s.ranger()
		for i, cle in cles do
			local r = nouvelleRune(cle)
			local _, rarete = Runes.lire(cle)
			runes[i] = r
			cibleRegard, cibleLeve = i - 2, 1
			poserRune(r, CFrame.new(MAIN), 0.3)
			r.modele.Parent = dossier
			UI.jouer("passer", 0.9 + i * 0.08)
			if not anim(0.6, function(t) -- elle sort de la main du sorcier en tournant et se pose debout
				local e = doux(t)
				poserRune(r, CFrame.new(MAIN:Lerp(V(X[i], 1.95, ZG), e) + V(0, math.sin(t * math.pi) * 1.3, 0))
					* CFrame.Angles(-0.32 * e, (1 - e) * 2.4, 0), 0.3 + 0.7 * e)
			end) then return end
			halo.CFrame = ORIGINE * CFrame.new(X[i], 2, ZG + 1.2)
			etincelles.Color = ColorSequence.new(Runes.RARETES[rarete or 1].couleur)
			if effets then etincelles:Emit(5 + (rarete or 1) * 4) end
			cibleLeve = 0
			if not anim(0.4, function() end) then return end
		end
		cibleRegard = 0
	end

	function s.melanger()
		-- les runes rapetissent, les gobelets les couvrent
		anim(0.4, function(t)
			local e = doux(t)
			for i, r in runes do
				poserRune(r, CFrame.new(X[i], 1.95 - 0.8 * e, ZG) * CFrame.Angles(-0.32 * (1 - e), 0, 0), 1 - 0.56 * e)
			end
		end)
		for i = 3, 1, -1 do
			if not s.vivante then return end
			cibleRegard = i - 2
			suivi[1], suivi[2] = if i == 1 then i else nil, if i > 1 then i else nil
			local a, b = remise(i), place(i)
			anim(0.38, function(t)
				poserGobelet(i, CFrame.new(a:Lerp(b, doux(t)) + V(0, math.sin(t * math.pi) * 2.6, 0)))
			end)
			sonBalthazar("cloche")
			secousse = 0.06 * Reglages.facteurSecousse()
		end
		if not s.vivante then return end
		for _, r in runes do
			r.modele.Parent = nil
		end
		cibleRegard = 0
		local function echange(duree: number)
			local p = PAIRES[math.random(1, 3)]
			local a, b, sens = p[1], p[2], if math.random() < 0.5 then 1 else -1
			local ga, gb = table.find(cases, a) :: number, table.find(cases, b) :: number
			-- chaque main prend le gobelet de son côté
			suivi[1], suivi[2] = ga, gb
			UI.jouer("passer", 0.85)
			anim(duree, function(t)
				local k, z = doux(t), math.sin(t * math.pi)
				poserGobelet(ga, CFrame.new(X[a] + (X[b] - X[a]) * k, 0.02, ZG + z * 1.9 * sens))
				poserGobelet(gb, CFrame.new(X[b] + (X[a] - X[b]) * k, 0.02, ZG - z * 1.7 * sens))
			end)
			cases[ga], cases[gb] = b, a
		end
		for i = 0, 10 do
			if not s.vivante then return end
			echange(math.max(0.42 - i * 0.045, 0.12))
		end
		-- tourbillon dans la fumée : après lui, plus personne ne sait où est quoi. Le serveur mélange vraiment les runes
		-- (Runes.server › choisir) : chaque gobelet a 1 chance sur 3.
		fumee.Rate = 46
		suivi[1], suivi[2], envol = nil, nil, true
		local function orbite(i: number, a: number): Vector3
			return V(math.cos(a + i * 2.09) * 1.55, 0.02, ZG + math.sin(a + i * 2.09) * 0.8)
		end
		local departs = {positions[1].Position, positions[2].Position, positions[3].Position}
		anim(0.4, function(t)
			for i = 1, 3 do
				poserGobelet(i, CFrame.new(departs[i]:Lerp(orbite(i, t * 9), doux(t))))
			end
		end)
		anim(1.2, function(t)
			for i = 1, 3 do
				poserGobelet(i, CFrame.new(orbite(i, 9 + t * 26) + V(0, math.abs(math.sin(t * 20 + i)) * 0.35, 0)))
			end
		end)
		if not s.vivante then return end
		for i = 3, 2, -1 do
			local j = math.random(1, i)
			cases[i], cases[j] = cases[j], cases[i]
		end
		departs = {positions[1].Position, positions[2].Position, positions[3].Position}
		anim(0.36, function(t)
			for i = 1, 3 do
				poserGobelet(i, CFrame.new(departs[i]:Lerp(place(cases[i]), doux(t))))
			end
		end)
		fumee.Rate = 0
		envol = false
		for _ = 1, 3 do
			if not s.vivante then return end
			echange(0.14)
		end
		s.vitesse = 1
		suivi[1], suivi[2] = nil, nil
		cibleLeve = 0
		choisissable = s.vivante
	end

	-- Soulève le gobelet de la case c et en sort la rune (principal : au centre, en grand)
	local function ouvrirGobelet(c: number, cle: string, duree: number, principal: boolean)
		local i = table.find(cases, c) :: number
		local r: any = nil
		for n, posee in runes do
			if posee.cle == cle then
				r = table.remove(runes, n)
				break
			end
		end
		r = r or nouvelleRune(cle)
		table.insert(sorties, r)
		local _, rarete = Runes.lire(cle)
		local rang = rarete or 1
		local couleur = Runes.RARETES[rang].couleur
		poserRune(r, CFrame.new(X[c], 1.1, ZG - 0.3), 0.4)
		r.modele.Parent = dossier
		etincelles.Color = ColorSequence.new(Color3.new(1, 1, 1), couleur)
		halo.CFrame = ORIGINE * CFrame.new(X[c], 2.4, ZG + 2.2)
		if principal then lueur.Color = couleur end
		local envoye = false
		local depart = souleve[i]
		local a, b = V(X[c], 1.1, ZG - 0.3), if principal then V(0, 4.45, ZG + 1.6) else V(X[c], 3, ZG - 0.4)
		anim(duree, function(t)
			local e = doux(t)
			-- le gobelet se soulève et va se ranger au bord de la table
			poserGobelet(i, CFrame.new((place(c) + V(0, depart, 0)):Lerp(remise(i), e) + V(0, math.sin(t * math.pi) * 3.2, -math.sin(t * math.pi) * 1.5))
				* CFrame.Angles(-math.sin(t * math.pi) * 0.5, 0, 0))
			local k = doux(math.clamp((t - 0.25) / 0.75, 0, 1))
			poserRune(r, CFrame.new(a:Lerp(b, k)) * CFrame.Angles(-0.32 * k, if principal then (1 - k) * math.pi * 2 else 0, 0),
				0.4 + (if principal then 0.72 else 0.32) * k)
			if principal then
				lueur.Brightness = (0.3 + rang * 0.16) * k
				halo.CFrame = ORIGINE * CFrame.new(X[c] * (1 - k), 2.6, ZG + 3.4)
			end
			if not envoye and t > 0.35 then
				envoye = true
				if effets then etincelles:Emit(if principal then 16 + rang * 14 else 8) end
			end
		end)
	end

	function s.reveler(c: number, contenu: {string})
		choisissable = false
		cibleLeve, cibleRegard, cibleZoom = 1, c - 2, 0.8
		local i = table.find(cases, c) :: number
		if not anim(0.55, function(t) -- le gobelet hésite avant de s'ouvrir
			poserGobelet(i, CFrame.new(place(c) + V(0, souleve[i], 0)) * CFrame.Angles(0, 0, math.sin(t * 34) * 0.06 * t))
		end) then return end
		ouvrirGobelet(c, contenu[c], 0.9, true)
		if not s.vivante then return end
		local _, rarete = Runes.lire(contenu[c])
		local rang = rarete or 1
		secousse = 0.04 * rang * Reglages.facteurSecousse()
		UI.jouer(if rang >= 4 then "trophee" elseif rang >= 2 then "recompense" else "recuperer")
		cibleLeve, cibleRegard = 0, 0
	end

	function s.devoiler(c: number, contenu: {string})
		-- la rune gagnée reprend la place de son gobelet, les deux autres s'ouvrent de chaque côté
		local gagnee = sorties[#sorties]
		cibleZoom = 0
		if gagnee then
			local a, b = V(0, 4.45, ZG + 1.6), V(X[c], 4, ZG + 0.6)
			if not anim(0.5, function(t)
				local e = doux(t)
				poserRune(gagnee, CFrame.new(a:Lerp(b, e)) * CFrame.Angles(-0.32, 0, 0), 1.12 - 0.12 * e)
			end) then return end
		end
		for k = 1, 3 do
			if k ~= c and s.vivante then
				sonBalthazar("rune")
				ouvrirGobelet(k, contenu[k], 0.5, false)
			end
		end
		halo.CFrame = ORIGINE * CFrame.new(X[c], 2.6, ZG + 3.4)
	end

	-- Position à l'écran d'une case de la table (hauteur en studs au-dessus de la nappe)
	function s.ecran(c: number, hauteur: number): Vector2
		local p = camera:WorldToViewportPoint((ORIGINE * CFrame.new(X[c], hauteur, ZG)).Position)
		return Vector2.new(p.X, p.Y)
	end

	function s.fermer()
		if not s.vivante then return end
		s.vivante = false
		connexion:Disconnect()
		vider(runes)
		vider(sorties)
		dossier:Destroy()
		bloom:Destroy()
		couleurs:Destroy()
		for cle, v in sauve do
			(Lighting :: any)[cle] = v
		end
		for _, d in retires do
			if d:IsA("Atmosphere") then
				d.Parent = Lighting
			elseif d:IsA("PostEffect") then
				-- mode léger passé pendant la scène (Optimisation.client) : bloom et rayons restent coupés
				d.Enabled = not (joueur:GetAttribute("ModeLeger") and (d:IsA("BloomEffect") or d:IsA("SunRaysEffect")))
			end
		end
		camera.CameraType = Enum.CameraType.Custom
	end

	s.ranger()
	return s
end

return CinematiqueRunes
