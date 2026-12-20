-- Révélation d'un nouveau minerai (Commun à Légendaire) · MODULE CLIENT (13/12)
-- Appelé par DecouverteMinerai.client : Revelation.jouer(id) ; rend la main une fois l'animation finie.
-- Deux versions, choisies par la rareté (PrixMinerais.rarete) :
--   * Commun, Peu commun, Rare : « puits de lumière » — un rai tombe du plafond, la poussière flotte dedans, le
--     minerai sort doucement de l'ombre.
--   * Épique, Légendaire : le même rai éclaire d'abord une roche. Trois coups la fissurent (la couleur du minerai
--     passe par les fentes), elle cède, les blocs tombent et le minerai s'élève dans la lumière.
-- La lumière prend la couleur du MINERAI (LUMIERES), jamais celle de la rareté : celle-ci n'est qu'une pastille.
-- Tout est calculé à partir du temps écoulé (une seule boucle, aucun tween à synchroniser), sauf les textes.
-- Repère de la scène : un carré de la hauteur de l'écran, coté en « pixels » de maquette (380 de haut, centre x = 340).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Forge = require(Partage:WaitForChild("Forge"))
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))

local creer = UI.creer
local rgb = Color3.fromRGB

local Revelation = {}

-- ================= Réglages =================
local RANG_ROCHE = 4 -- à partir d'Épique : la roche cède avant de montrer le minerai
local DUREE_SIMPLE, DUREE_ROCHE = 2.8, 3.8 -- avant la disparition
local SORTIE = 0.35
local COUPS = {0.5, 0.82, 1.1} -- instants des trois coups
local RUPTURE = 1.3

local BLANC = Color3.new(1, 1, 1)
local VOILE = rgb(11, 7, 6)
local ENCRE = StyleGloire.ENCRE
local PIERRE_CLAIRE, PIERRE_SOMBRE = rgb(122, 110, 101), rgb(76, 67, 61)
local POUSSIERE = rgb(169, 154, 139)
-- lumière neutre du rai tant que la roche cache le minerai
local JOUR_CLAIR, JOUR_SOMBRE = rgb(243, 230, 208), rgb(169, 143, 116)

-- Lumière de chaque minerai : {claire, soutenue}. Teintes un peu éteintes, jamais la couleur pure.
local LUMIERES: {[string]: {Color3}} = {
	Charbon = {rgb(247, 228, 200), rgb(192, 138, 90)}, -- minerai noir : lueur de braise
	Soufre = {rgb(251, 243, 196), rgb(217, 190, 74)},
	Quartz = {rgb(251, 243, 240), rgb(203, 186, 190)},
	Bronze = {rgb(251, 227, 200), rgb(201, 121, 63)},
	Fer = {rgb(241, 240, 238), rgb(164, 166, 172)},
	Argent = {rgb(241, 244, 246), rgb(169, 184, 200)},
	Obsidienne = {rgb(233, 222, 242), rgb(127, 99, 166)},
	Givrite = {rgb(239, 249, 252), rgb(126, 190, 214)},
	Gold = {rgb(255, 240, 203), rgb(237, 166, 60)},
	Emeraude = {rgb(238, 247, 218), rgb(79, 181, 130)},
	Rubis = {rgb(255, 227, 218), rgb(210, 67, 79)},
	Saphir = {rgb(226, 238, 252), rgb(74, 123, 208)},
	Mithril = {rgb(237, 246, 248), rgb(134, 178, 204)},
	Lunarite = {rgb(242, 240, 251), rgb(164, 168, 222)},
	Magmaite = {rgb(255, 230, 194), rgb(229, 103, 47)},
}

-- ================= Sons (déjà utilisés par les boss) =================
local SONS = {
	coup = {"rbxassetid://9118622391", 0.35}, -- Rock Impacts 8
	casse = {"rbxassetid://9118587698", 0.45}, -- Rock Breaks 3
	cailloux = {"rbxassetid://9117371986", 0.25}, -- Pile Rocks 7
}
local sons: {[string]: Sound} = {}
for nom, s in SONS do
	sons[nom] = creer("Sound", {Name = "Revelation_" .. nom, SoundId = s[1], Volume = s[2], Parent = SoundService})
end
task.spawn(function()
	local liste = {}
	for _, s in sons do
		table.insert(liste, s)
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, liste)
end)
local function son(nom: string, vitesse: number)
	sons[nom].PlaybackSpeed = vitesse
	SoundService:PlayLocalSound(sons[nom])
end

-- ================= Outils =================
local CX, CY, SOL, H = 340, 170, 232, 380
local function pos(x: number, y: number): UDim2
	return UDim2.fromScale(0.5 + (x - CX) / H, y / H)
end
local function dim(l: number, h: number): UDim2
	return UDim2.fromScale(l / H, h / H)
end
local function part(t: number, debut: number, duree: number): number -- avancement 0 → 1
	return math.clamp((t - debut) / duree, 0, 1)
end
local function doux(u: number): number
	return 1 - (1 - u) ^ 3
end
local function lisse(u: number): number
	return u * u * (3 - 2 * u)
end
local function rebond(u: number): number
	u -= 1
	return 1 + 2.4 * u * u * u + 1.4 * u * u
end
local function hasard(n: number): number -- toujours la même valeur pour un même n : mouvement continu sans mémoire
	local s = math.sin(n * 127.1 + 3.7) * 43758.5453
	return s - math.floor(s)
end
local function transparences(...: number): NumberSequence
	local cles = {}
	local n = select("#", ...)
	for i = 1, n do
		table.insert(cles, NumberSequenceKeypoint.new((i - 1) / (n - 1), (select(i, ...))))
	end
	return NumberSequence.new(cles)
end
local ACCENTS = {["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ï"] = "Ï", ["î"] = "Î", ["ô"] = "Ô", ["û"] = "Û", ["ç"] = "Ç"}
local function majuscules(s: string): string -- string.upper laisse les lettres accentuées en minuscules
	local r = string.upper(s)
	for min, maj in ACCENTS do
		r = string.gsub(r, min, maj)
	end
	return r
end

-- Lueur ronde intégrée à Roblox (aucun import) : dégradé très doux, visible sur la moitié de l'image.
local LUEUR = "rbxasset://textures/particles/explosion01_implosion_main.dds"
local function lueur(scene: Instance, z: number)
	local im = creer("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = LUEUR, ImageTransparency = 1, ZIndex = z, Parent = scene})
	return function(x: number, y: number, rx: number, ry: number, couleur: Color3, force: number)
		im.Visible = force > 0.004
		if im.Visible then
			im.Position, im.Size = pos(x, y), dim(rx * 3, ry * 3)
			im.ImageColor3, im.ImageTransparency = couleur, 1 - math.min(force, 0.95)
		end
	end
end
-- Bande aux bords flous : la tranche centrale de la lueur, étirée en longueur
local function bande(scene: Instance, z: number, fondu: NumberSequence): ImageLabel
	return creer("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = LUEUR, ImageRectOffset = Vector2.new(0, 126),
		ImageRectSize = Vector2.new(256, 4), ImageTransparency = 1, ZIndex = z, Parent = scene}, {creer("UIGradient", {Rotation = 90, Transparency = fondu})})
end

local function grains(scene: Instance, n: number, z: number): {Frame}
	local liste = {}
	for _ = 1, n do
		table.insert(liste, creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z, Parent = scene},
			{creer("UICorner", {CornerRadius = UDim.new(0.5, 0)})}))
	end
	return liste
end
local function poserGrain(g: Frame, x: number, y: number, rayon: number, couleur: Color3, force: number)
	g.Visible = force > 0.01
	if g.Visible then
		g.Position, g.Size = pos(x, y), dim(rayon * 2, rayon * 2)
		g.BackgroundColor3, g.BackgroundTransparency = couleur, 1 - force
	end
end

-- ================= Rai de lumière =================
-- Bandes floues qui partent d'un même trou du plafond et s'écartent vers le sol ; chacune a sa force et respire à
-- son rythme.
local BANDES = { -- {décalage au sol, largeur, force}
	{-46, 46, 0.32}, {-24, 70, 0.46}, {-2, 96, 0.52}, {20, 58, 0.42}, {30, 84, 0.38}, {48, 40, 0.28},
}
local HAUT_RAI = -30
local function rai(scene: Instance, z: number, ampleur: number?) -- ampleur : élargit le rai (objet plus large qu'un minerai)
	local amp = ampleur or 1
	local bandes = {}
	for _, b in BANDES do
		table.insert(bandes, {def = b, im = bande(scene, z, transparences(0.1, 0.18, 0.3, 0.55, 1))})
	end
	return function(t: number, ouverture: number, force: number, claire: Color3, soutenue: Color3)
		for i, b in bandes do
			local dx, largeur, f = b.def[1] * amp, b.def[2] * amp, b.def[3]
			local x0, x1 = CX + 70 + dx * 0.4, CX + dx * ouverture
			local y0, y1 = HAUT_RAI, SOL + 14
			local long = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
			local a = f * ouverture * force * (0.75 + 0.25 * math.sin(t * (0.5 + i * 0.13) + i * 2))
			b.im.Position = pos((x0 + x1) / 2, (y0 + y1) / 2)
			b.im.Size = dim(largeur * ouverture, long)
			b.im.Rotation = -math.deg(math.atan2(x1 - x0, y1 - y0))
			b.im.ImageColor3 = claire:Lerp(soutenue, 0.3)
			b.im.ImageTransparency = 1 - math.clamp(a, 0, 0.9)
		end
	end
end

-- ================= Roche =================
type Bloc = {p: Part, o: Vector3, i: number}
local function roche(scene: Instance, z: number, soutenue: Color3)
	local vp = creer("ViewportFrame", {Name = "Roche", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(1.6, 1), BackgroundTransparency = 1,
		Ambient = rgb(120, 112, 105), LightColor = JOUR_CLAIR, ZIndex = z, Parent = scene})
	local camera = creer("Camera", {FieldOfView = 30, Parent = vp})
	camera.CFrame = CFrame.Angles(0, 0.5, 0) * CFrame.Angles(-0.42, 0, 0) * CFrame.new(0, 0, 21.5)
	vp.CurrentCamera = camera
	vp.LightDirection = camera.CFrame:VectorToWorldSpace(Vector3.new(-0.5, -1, -0.6))
	local function cube(taille: number, couleur: Color3, mat: Enum.Material): Part
		return creer("Part", {Anchored = true, Size = Vector3.one * taille, Color = couleur, Material = mat, TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth, Parent = vp})
	end
	-- cœur lumineux : c'est lui qu'on voit par les fentes
	local coeur = cube(2.5, soutenue, Enum.Material.Neon)
	local blocs: {Bloc} = {}
	local i = 0
	for x = -1, 1 do
		for y = -1, 1 do
			for zz = -1, 1 do
				i += 1
				if x ~= 0 or y ~= 0 or zz ~= 0 then
					table.insert(blocs, {p = cube(0.82, PIERRE_CLAIRE:Lerp(PIERRE_SOMBRE, hasard(i)), Enum.Material.Slate), o = Vector3.new(x, y, zz), i = i})
				end
			end
		end
	end
	return function(t: number, ecart: number, secousse: number, eclairage: number, coups: number)
		local ap = t - RUPTURE
		vp.Visible = ap < 1.05
		if not vp.Visible then
			return
		end
		vp.Position = pos(CX + secousse, CY + 18)
		vp.ImageColor3 = Color3.new(eclairage, eclairage, eclairage)
		coeur.Transparency = if ap < 0 and coups > 0 then 0 else 1
		for _, b in blocs do
			local o, n = b.o, b.i
			if ap < 0 then
				b.p.CFrame = CFrame.new(o * 0.82 * (1 + ecart))
			else
				-- chute libre : chaque bloc part de son côté, tourne sur lui-même et s'arrête au sol
				local v = 2.4 + hasard(n) * 2.8
				local y = o.Y * 0.95 + (o.Y * 1.5 + 2.4 + hasard(n + 30) * 2.4) * ap - 8.5 * ap * ap
				local tour = ap * (hasard(n + 12) - 0.5) * 7
				b.p.CFrame = CFrame.new(o.X * (0.95 + v * ap) + (hasard(n + 50) - 0.5) * 2.4 * ap, math.max(y, -2.1 + hasard(n + 60) * 0.3),
					o.Z * (0.95 + v * 0.6 * ap)) * CFrame.Angles(tour, tour * 0.7, tour * 0.4)
				b.p.Size = Vector3.one * 0.82 * (1 - 0.45 * part(ap, 0.3, 0.9))
				b.p.Transparency = part(ap, 0.55, 0.45)
			end
		end
	end
end

-- Lueurs qui s'échappent des fentes, longueurs et angles irréguliers
local FUITES = {0.35, 2.75, 3.6, 5.5, 0.95, 4.4, 2.1}
local FUITES_PAR_COUP = {[0] = 0, 2, 4, 7}
local function fuites(scene: Instance, z: number, claire: Color3, soutenue: Color3)
	local liste = {}
	for _ = 1, #FUITES do
		local im = bande(scene, z, transparences(0, 0.45, 0.8, 1))
		im.ImageColor3 = claire:Lerp(soutenue, 0.45)
		table.insert(liste, im)
	end
	return function(t: number, y: number, coups: number)
		for i, im in liste do
			im.Visible = t < RUPTURE and i <= FUITES_PAR_COUP[coups]
			if im.Visible then
				local a = FUITES[i]
				local long = 14 + (48 + hasard(i + 19) * 62) * (0.5 + coups / 6) * (1 + 0.12 * math.sin(t * 9 + i * 2))
				local milieu = 28 + long / 2
				im.Position = pos(CX + math.cos(a) * milieu, y + math.sin(a) * milieu)
				im.Size = dim(14 + hasard(i + 7) * 16, long)
				im.Rotation = math.deg(a) - 90
				im.ImageTransparency = 0.35
			end
		end
	end
end

-- ================= Textes =================
local function texte(props: {[string]: any}, max: number, epaisseur: number): TextLabel
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.TextTransparency = 1
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 8}),
		creer("UIStroke", {Thickness = epaisseur, Color = ENCRE, Transparency = 1})})
end
local function fondre(l: TextLabel, duree: number, montrer: boolean)
	local info = TweenInfo.new(duree, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	TweenService:Create(l, info, {TextTransparency = if montrer then 0 else 1}):Play()
	local s = l:FindFirstChildOfClass("UIStroke")
	if s then
		TweenService:Create(s, info, {Transparency = if montrer then 0.05 else 1}):Play()
	end
end

-- ================= Animation =================
local function animer(id: string, racine: Frame)
	local def = Forge.MINERAIS[id]
	local nom = if def and def.nom then tostring(def.nom) else id
	local nomRarete, rang, couleurRarete = PrixMinerais.rarete(id)
	local lumiere = LUMIERES[id]
	local teinte = if def and def.couleur then def.couleur else rgb(200, 170, 130)
	local claire = if lumiere then lumiere[1] else teinte:Lerp(BLANC, 0.75)
	local soutenue = if lumiere then lumiere[2] else teinte:Lerp(JOUR_SOMBRE, 0.25)
	local avecRoche = rang >= RANG_ROCHE
	local duree = if avecRoche then DUREE_ROCHE else DUREE_SIMPLE
	local eclatRang = if rang >= 5 then 1.2 else 1 -- Légendaire : lumière un peu plus forte à la rupture

	local scene = creer("Frame", {Name = "Scene", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 2, Parent = racine})
	local lueurSol = lueur(scene, 2)
	local majRai = rai(scene, 3)
	local ombre = lueur(scene, 4)
	local lueurLarge = lueur(scene, 5)
	local lueurVive = lueur(scene, 5)
	local majFuites = if avecRoche then fuites(scene, 5, claire, soutenue) else nil
	local socle = creer("Frame", {Name = "Minerai", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = not avecRoche, ZIndex = 6, Parent = scene})
	local vp = Icones.minerai(id, socle, {vitesse = 0.8, marge = 0.85, hauteur = 0.35, angle = 0.5})
	vp.LightColor = claire
	vp.Ambient = rgb(168, 160, 152) -- la face sombre des minerais foncés reste lisible
	vp.ZIndex = 6
	local majRoche = if avecRoche then roche(scene, 7, soutenue) else nil
	local debris = if avecRoche then grains(scene, 21, 8) else {}
	local gravats = if avecRoche then grains(scene, 24, 8) else {}
	local poussieres = grains(scene, 30, 9)
	local reflets = {}
	for _, r in {{0, 13, -34, 34}, {0.22, -25, -6, 22}, {1.3, 27, 2, 24}} do
		table.insert(reflets, {def = r, e = IconesCarnet.etincelle(scene, pos(CX + r[2], CY + r[3]), 0, 10, claire:Lerp(BLANC, 0.6))})
	end

	-- textes : ligne discrète, nom du minerai, rareté (pastille de couleur + mot)
	local entete = texte({Text = "Nouveau minerai", Font = Enum.Font.FredokaOne, TextColor3 = rgb(217, 203, 184), Position = UDim2.fromScale(0.5, 0.688),
		Size = UDim2.fromScale(0.6, 0.04), ZIndex = 12, Parent = racine}, 30, 1.5)
	local titre = texte({Text = majuscules(nom), Font = Enum.Font.LuckiestGuy, TextColor3 = claire:Lerp(soutenue, 0.18), Position = UDim2.fromScale(0.5, 0.785),
		Size = UDim2.fromScale(0.7, 0.105), ZIndex = 12, Parent = racine}, 80, 4)
	local rarete = texte({Text = majuscules(nomRarete), Font = Enum.Font.FredokaOne, TextColor3 = rgb(239, 230, 218), Position = UDim2.fromScale(0.5, 0.865),
		Size = UDim2.fromScale(0.5, 0.036), ZIndex = 12, Parent = racine}, 28, 1.5)
	local pastille = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.32, 0.32), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = couleurRarete, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 12, Parent = rarete}, {creer("UICorner", {CornerRadius = UDim.new(0.5, 0)})})

	local tTitre = if avecRoche then RUPTURE + 0.55 else 0.8
	local tReflets = if avecRoche then RUPTURE + 0.65 else 1.05
	local yTextes = {{entete, 0.688}, {titre, 0.785}, {rarete, 0.865}}
	local etape, coupsJoues, rompu, sorti = 0, 0, false, false
	local debut = os.clock()

	while racine.Parent do
		local t = os.clock() - debut
		local sortie = part(t, duree, SORTIE)
		if sortie >= 1 then
			break
		end
		local vis = 1 - lisse(sortie)
		local ouverture = doux(part(t, 0.05, if avecRoche then 0.75 else 0.9))
		-- le fond s'éclaircit une fois le nom affiché : le joueur revoit la mine
		local voile = (if avecRoche then 0.62 else 0.55) * lisse(part(t, 0, 0.4)) - 0.12 * lisse(part(t, tTitre + 0.4, 0.8))
		racine.BackgroundTransparency = 1 - voile * vis

		if majRoche and majFuites then
			local ap = t - RUPTURE
			local coups = 0
			for _, c in COUPS do
				if t >= c then
					coups += 1
				end
			end
			if coups > coupsJoues then
				coupsJoues = coups
				son("coup", 1.15 - coups * 0.08)
			end
			if ap >= 0 and not rompu then
				rompu = true
				socle.Visible = true
				son("casse", 1)
				son("cailloux", 1.1)
				UI.jouer("recuperer", 0.95)
			end
			local choc = if ap >= 0 then math.exp(-ap * 2.6) else 0
			local coloration = if ap >= 0 then 0.35 + 0.65 * doux(part(ap, 0, 0.4)) else coups * 0.11
			local rClaire, rSoutenue = JOUR_CLAIR:Lerp(claire, coloration), JOUR_SOMBRE:Lerp(soutenue, coloration)
			local force = (1 + 0.55 * choc * eclatRang) * vis
			majRai(t, ouverture, force, rClaire, rSoutenue)
			lueurSol(CX, SOL + 4, 170 * ouverture, 44 * ouverture, rSoutenue, 0.42 * ouverture * force)
			ombre(CX - 8, SOL + 5, if ap >= 0 then 58 else 68, 12, VOILE, 0.6 * ouverture * vis)
			local cy = CY + 16
			majFuites(t, cy, coups)
			if ap < 0 then
				local r = 64 + coups * 24
				lueurLarge(CX, cy, r, r, soutenue, 0.17 * coups)
			else
				local r, rv = 120 + 90 * doux(part(ap, 0, 0.45)), 60 + 80 * choc
				lueurLarge(CX, cy - 8, r, r, soutenue, (0.14 + 0.5 * choc * eclatRang) * vis)
				lueurVive(CX, cy - 8, rv, rv, claire, 0.62 * choc * vis)
				local l = doux(part(ap, 0, 0.8))
				local e = (0.6 + 0.4 * rebond(part(ap, 0, 0.5))) * 138
				socle.Position = pos(CX, cy + 6 - l * 20 + math.sin(ap * 1.3) * 2.2 * part(ap, 0.6, 0.5))
				socle.Size = dim(e, e)
			end
			-- secousse sèche à chaque coup, puis la roche gonfle juste avant de céder
			local depuis = if coups > 0 then t - COUPS[coups] else 9
			local secousse = if ap < 0 then math.sin(depuis * 70) * 4.5 * math.exp(-depuis * 13) else 0
			local ecart = 0.02 + coups * 0.06 + 0.16 * part(t, 1.16, 0.14)
			majRoche(t, ecart, secousse, math.min(0.2 + 0.75 * ouverture, 1), coups)
			for k, g in debris do -- miettes qui tombent à chaque coup
				local c = (k - 1) // 7 + 1
				local d = t - COUPS[c]
				poserGrain(g, CX + (hasard(k) * 2 - 1) * 44 + (hasard(k + 7) * 2 - 1) * 26 * d, cy + 10 + hasard(k + 3) * 26 + d * d * 90,
					0.8 + hasard(k + 5) * 1.4, POUSSIERE, if d > 0 then 0.6 * (1 - part(d, 0.25, 0.5)) else 0)
			end
			for k, g in gravats do -- nuage de la rupture
				local a = hasard(k + 70) * math.pi * 2
				local d = 34 + (50 + hasard(k + 90) * 130) * (1 - math.exp(-math.max(ap, 0) * 2.2)) / 1.3
				poserGrain(g, CX + math.cos(a) * d, cy + math.sin(a) * d * 0.7 + ap * ap * 9, 1 + hasard(k + 11) * 1.8,
					if k % 3 == 0 then claire else POUSSIERE, if ap > 0 then 0.75 * part(ap, 0, 0.1) * (1 - part(ap, 0.5 + hasard(k), 1)) * vis else 0)
			end
		else
			if not rompu and t > 0.35 then
				rompu = true
				UI.jouer("recuperer", 1.05)
			end
			majRai(t, ouverture, vis, claire, soutenue)
			lueurSol(CX, SOL + 4, 170 * ouverture, 44 * ouverture, soutenue, 0.42 * ouverture * vis)
			ombre(CX - 8, SOL + 5, 58, 12, VOILE, 0.6 * ouverture * vis)
			local l = doux(part(t, 0.25, 0.9))
			socle.Position = pos(CX, CY + 30 - l * 28 + math.sin(t * 1.3) * 2.2 * l)
			socle.Size = dim(138, 138)
			local e = 0.12 + 0.88 * lisse(part(t, 0.3, 0.75)) -- il sort de l'ombre
			vp.ImageColor3 = Color3.new(e, e, e)
		end
		vp.ImageTransparency = 1 - vis

		-- poussière qui flotte dans le rai, bousculée par la rupture
		local pousse = if avecRoche and t > RUPTURE then 1 - math.exp(-(t - RUPTURE) * 3) else 0
		for k, g in poussieres do
			local h = (hasard(k + 40) + t * (0.016 + 0.022 * hasard(k))) % 1
			local cote = hasard(k + 9) * 2 - 1
			local f = lisse(part(h, 0, 0.15)) * (1 - part(h, 0.85, 0.15)) * ouverture * (0.5 + 0.5 * math.sin(t * 0.9 + k * 3))
			poserGrain(g, CX + 70 * (1 - h) + cote * (20 + h * 48) + math.sin(t * 0.6 + k) * 5 + cote * pousse * 34 * h, h * SOL - pousse * 12 * h,
				0.7 + hasard(k + 5) * 1.3, claire, 0.62 * f * vis)
		end
		for _, r in reflets do
			local s = math.sin(part(t, tReflets + r.def[1], 0.45) * math.pi) * r.def[4] * vis
			r.e.Visible = s > 0.5
			r.e.Size = dim(s, s)
		end

		-- textes
		if etape == 0 and t >= tTitre then
			etape = 1
			fondre(entete, 0.35, true)
			fondre(titre, 0.35, true)
		elseif etape == 1 and t >= tTitre + 0.18 then
			etape = 2
			fondre(rarete, 0.35, true)
			TweenService:Create(pastille, TweenInfo.new(0.35), {BackgroundTransparency = 0}):Play()
		end
		if not sorti and t >= duree then
			sorti = true
			for _, l in yTextes do
				fondre(l[1], SORTIE * 0.9, false)
			end
			TweenService:Create(pastille, TweenInfo.new(SORTIE * 0.9), {BackgroundTransparency = 1}):Play()
		end
		local descente = (1 - doux(part(t, tTitre, 0.5))) * 0.026
		for _, l in yTextes do
			l[1].Position = UDim2.fromScale(0.5, l[2] + descente)
		end
		pastille.Position = UDim2.new(0.5, -rarete.TextBounds.X / 2 - rarete.AbsoluteSize.Y * 0.45, 0.5, 0)

		RunService.RenderStepped:Wait()
	end
end

-- ================= Puits de lumière pour un autre écran (PopupCoffre, 20/12) =================
-- Exactement la lumière de la découverte à roche : rai neutre venu du plafond, qui prend la couleur quand « ça cède ».
--   local puits = Revelation.puits(fond, avant, claire, soutenue)   (fond / avant : cadres plein écran, derrière / devant l'objet)
--   puits.maj(t, sol, coups, ap, vis) à chaque image : t = temps écoulé, sol = hauteur du sol à l'écran (0 à 1),
--   coups = secousses déjà données (0 à 3), ap = temps depuis la rupture (négatif : pas encore), vis = visibilité (0 à 1)
Revelation.LUEUR = LUEUR
Revelation.VOILE = VOILE
Revelation.majuscules = majuscules

export type Puits = {maj: (number, number, number, number, number) -> (), detruire: () -> ()}
function Revelation.puits(fond: Instance, avant: Instance, claire: Color3, soutenue: Color3): Puits
	local function repere(parent: Instance): Frame
		return creer("Frame", {Name = "Puits", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromScale(1, 1), SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundTransparency = 1, Parent = parent})
	end
	local derriere, devant = repere(fond), repere(avant)
	local lueurSol = lueur(derriere, 2)
	local majRai = rai(derriere, 3, 1.7)
	local ombre = lueur(derriere, 4)
	local lueurLarge, lueurVive = lueur(derriere, 5), lueur(derriere, 5)
	local gravats = grains(devant, 24, 8)
	local poussieres = grains(devant, 30, 9)

	local function maj(t: number, sol: number, coups: number, ap: number, vis: number)
		local place = UDim2.fromScale(0.5, sol - SOL / H)
		derriere.Position, devant.Position = place, place
		local ouverture = doux(part(t, 0.05, 0.75))
		local choc = if ap >= 0 then math.exp(-ap * 2.6) else 0
		local coloration = if ap >= 0 then 0.35 + 0.65 * doux(part(ap, 0, 0.4)) else coups * 0.11
		local rClaire, rSoutenue = JOUR_CLAIR:Lerp(claire, coloration), JOUR_SOMBRE:Lerp(soutenue, coloration)
		local force = (1 + 0.66 * choc) * vis
		local cy = CY + 8
		majRai(t, ouverture, force, rClaire, rSoutenue)
		lueurSol(CX, SOL + 4, 170 * ouverture, 44 * ouverture, rSoutenue, 0.42 * ouverture * force)
		ombre(CX, SOL + 3, 84, 13, VOILE, 0.75 * ouverture * vis)
		if ap < 0 then
			local r = 64 + coups * 24
			lueurLarge(CX, cy, r, r, soutenue, 0.17 * coups * vis)
			lueurVive(CX, cy, 1, 1, claire, 0)
		else
			local r, rv = 120 + 90 * doux(part(ap, 0, 0.45)), 60 + 80 * choc
			lueurLarge(CX, cy, r, r, soutenue, (0.3 + 0.5 * choc) * vis)
			lueurVive(CX, cy, rv, rv, claire, 0.62 * choc * vis)
		end
		for k, g in gravats do -- poussière soulevée quand le couvercle bascule
			local a = hasard(k + 70) * math.pi * 2
			local d = 34 + (50 + hasard(k + 90) * 130) * (1 - math.exp(-math.max(ap, 0) * 2.2)) / 1.3
			poserGrain(g, CX + math.cos(a) * d, cy + math.sin(a) * d * 0.7 + ap * ap * 9, 1 + hasard(k + 11) * 1.8,
				if k % 3 == 0 then claire else POUSSIERE, if ap > 0 then 0.75 * part(ap, 0, 0.1) * (1 - part(ap, 0.5 + hasard(k), 1)) * vis else 0)
		end
		local pousse = if ap > 0 then 1 - math.exp(-ap * 3) else 0
		for k, g in poussieres do
			local h = (hasard(k + 40) + t * (0.016 + 0.022 * hasard(k))) % 1
			local cote = hasard(k + 9) * 2 - 1
			local f = lisse(part(h, 0, 0.15)) * (1 - part(h, 0.85, 0.15)) * ouverture * (0.5 + 0.5 * math.sin(t * 0.9 + k * 3))
			poserGrain(g, CX + 70 * (1 - h) + cote * (20 + h * 48) + math.sin(t * 0.6 + k) * 5 + cote * pousse * 34 * h, h * SOL - pousse * 12 * h,
				0.7 + hasard(k + 5) * 1.3, rClaire, 0.62 * f * vis)
		end
	end
	return {maj = maj, detruire = function()
		derriere:Destroy()
		devant:Destroy()
	end}
end

function Revelation.jouer(id: string, gui: ScreenGui)
	local racine = creer("Frame", {Name = "Decouverte", Size = UDim2.fromScale(1, 1), BackgroundColor3 = VOILE, BackgroundTransparency = 1, BorderSizePixel = 0,
		Active = false, ZIndex = 1, Parent = gui})
	local ok, err = pcall(animer, id, racine)
	racine:Destroy() -- même en cas d'erreur : jamais d'écran sombre qui reste
	if not ok then
		error(err, 0)
	end
end

return Revelation
