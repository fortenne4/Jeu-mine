-- Décors des poches cachées de la mine privée (13/12) · MODULE SERVEUR (ServerStorage › Monde).
-- Une poche est une cavité naturelle cachée dans la roche (MinePrivee : placée à la construction, ouverte quand on
-- perce dedans). À l'ouverture, on y construit la petite scène de sa couche, en pièces simples :
--   1 Terre battue : étai effondré, racines, lanterne, champignons
--   2 Grès : squelette fossile
--   3 Roche grise : galerie de mineurs abandonnée (rails, wagonnet renversé, pioche plantée)
--   4 Basalte : orgues basaltiques et bassin d'eau noire
--   5 Glacier : lac gelé, stalactites, bloc de glace
--   6 Cristaux : géode tapissée de cristaux
--   7 Magma : bassin de lave et pont de pierre
--   8 Néant : ruines, obélisque à runes, rochers suspendus
-- Repère : origine au centre du sol de la poche, Y vers le haut ; la poche fait ≈ 10 studs de rayon au sol et ≈ 15 de
-- haut. Chaque décor reste sous 8 studs de rayon. Une seule lumière (PointLight sans ombre) par décor.
local DecorsPoches = {}

local M = Enum.Material
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local rad = math.rad

local function P(parent, taille, cf, couleur, materiau, options)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = materiau or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = false
	if options then
		if options.boule then p.Shape = Enum.PartType.Ball end
		if options.cylindre then p.Shape = Enum.PartType.Cylinder end
		if options.coin then
			p:Destroy()
			p = Instance.new("WedgePart")
			p.Anchored, p.Size, p.CFrame, p.Color, p.Material, p.CastShadow = true, taille, cf, couleur, materiau or M.SmoothPlastic, false
		end
		if options.traverse then p.CanCollide = false end
		if options.transparence then p.Transparency = options.transparence end
	end
	p.CanTouch = false
	p.Parent = parent
	return p
end

local function lumiere(parent, cf, couleur, eclat, portee)
	local a = P(parent, Vector3.new(0.2, 0.2, 0.2), cf, couleur, M.SmoothPlastic, {traverse = true, transparence = 1})
	a.CanQuery = false
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = couleur, eclat, portee, false
	l.Parent = a
end

-- Cylindre vertical (l'axe d'un cylindre Roblox est X)
local function colonne(parent, o, x, z, h, d, couleur, materiau)
	return P(parent, Vector3.new(h, d, d), o * CFrame.new(x, h / 2, z) * CFrame.Angles(0, 0, rad(90)), couleur, materiau, {cylindre = true})
end

local function cailloux(parent, o, r, n, couleur, materiau)
	for _ = 1, n do
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(3, 7.5)
		local s = r:NextNumber(0.7, 1.6)
		P(parent, Vector3.new(s, s * 0.8, s), o * CFrame.new(math.cos(a) * d, s * 0.35, math.sin(a) * d)
			* CFrame.Angles(r:NextNumber(0, 1), r:NextNumber(0, 3), r:NextNumber(0, 1)), couleur, materiau)
	end
end

local CONSTRUCTEURS = {}

-- 1 · Terre battue : vieil étai effondré, racines géantes, lanterne, champignons
CONSTRUCTEURS[1] = function(m, o, r)
	local bois, sombre = rgb(112, 80, 52), rgb(86, 62, 40)
	P(m, Vector3.new(1, 8, 1), o * CFrame.new(-4.5, 4, -2.5), bois, M.WoodPlanks)
	P(m, Vector3.new(1, 9, 1), o * CFrame.new(0.5, 1.6, -2.5) * CFrame.Angles(0, 0, rad(74)), bois, M.WoodPlanks)
	P(m, Vector3.new(6.5, 1, 1), o * CFrame.new(-2, 6.6, -2.5) * CFrame.Angles(0, 0, rad(-18)), sombre, M.WoodPlanks)
	for k = 1, 7 do -- racines qui pendent du plafond
		local x, z = r:NextNumber(-6, 6), r:NextNumber(-6, 6)
		local l = r:NextNumber(3, 7)
		P(m, Vector3.new(0.45, l, 0.45), o * CFrame.new(x, 14 - l / 2, z) * CFrame.Angles(r:NextNumber(-0.3, 0.3), 0, r:NextNumber(-0.3, 0.3)),
			rgb(92, 66, 44), M.Wood, {traverse = true})
		if k <= 3 then
			P(m, Vector3.new(0.3, l * 0.6, 0.3), o * CFrame.new(x + 0.4, 14 - l * 0.8, z) * CFrame.Angles(0, 0, rad(25)), rgb(92, 66, 44), M.Wood, {traverse = true})
		end
	end
	-- lanterne posée au sol
	P(m, Vector3.new(1, 0.25, 1), o * CFrame.new(3, 0.12, 1.5), rgb(50, 46, 42), M.Metal)
	P(m, Vector3.new(0.7, 0.9, 0.7), o * CFrame.new(3, 0.7, 1.5), rgb(255, 200, 110), M.Neon)
	P(m, Vector3.new(1, 0.2, 1), o * CFrame.new(3, 1.25, 1.5), rgb(50, 46, 42), M.Metal)
	lumiere(m, o * CFrame.new(3, 1.8, 1.5), rgb(255, 190, 110), 1.3, 16)
	for _ = 1, 6 do -- champignons phosphorescents
		local x, z = r:NextNumber(-6, -2), r:NextNumber(1, 5)
		local h = r:NextNumber(0.4, 0.9)
		P(m, Vector3.new(0.2, h, 0.2), o * CFrame.new(x, h / 2, z), rgb(220, 210, 190), M.SmoothPlastic, {traverse = true})
		local d = r:NextNumber(0.4, 0.8)
		P(m, Vector3.new(d, d * 0.5, d), o * CFrame.new(x, h, z), rgb(120, 255, 190), M.Neon, {boule = true, traverse = true})
	end
	cailloux(m, o, r, 6, rgb(104, 80, 60), M.Slate)
end

-- 2 · Grès : squelette fossile couché dans le sable
CONSTRUCTEURS[2] = function(m, o, r)
	local os_ = rgb(232, 222, 196)
	local f = o * CFrame.Angles(0, r:NextNumber(-0.4, 0.4), 0)
	for k = 0, 9 do -- colonne vertébrale en arc
		local x = -5 + k * 1.1
		local y = 0.55 + math.sin(k / 9 * math.pi) * 0.9
		P(m, Vector3.new(1, 0.9, 0.9), f * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, rad(10 - k * 2)), os_, M.Limestone)
		if k >= 2 and k <= 7 then -- côtes
			for _, s in {-1, 1} do
				P(m, Vector3.new(0.3, 2.8, 0.3), f * CFrame.new(x, y + 0.2, s * 1.1) * CFrame.Angles(s * rad(55), 0, 0) * CFrame.new(0, -1.2, 0),
					os_, M.Limestone)
			end
		end
	end
	for k = 1, 4 do -- queue
		P(m, Vector3.new(0.9 - k * 0.15, 0.6, 0.6), f * CFrame.new(-5 - k * 0.9, 0.35, k * 0.3), os_, M.Limestone)
	end
	P(m, Vector3.new(2.2, 1.6, 1.7), f * CFrame.new(6.3, 1.1, 0) * CFrame.Angles(0, 0, rad(-12)), os_, M.Limestone) -- crâne
	P(m, Vector3.new(1.6, 0.8, 1.1), f * CFrame.new(7.7, 0.7, 0) * CFrame.Angles(0, 0, rad(-12)), os_, M.Limestone)
	for _, s in {-1, 1} do
		P(m, Vector3.new(0.5, 0.45, 0.1), f * CFrame.new(6.6, 1.3, s * 0.86), rgb(40, 30, 24), M.SmoothPlastic, {traverse = true})
	end
	P(m, Vector3.new(0.5, 0.5, 0.5), f * CFrame.new(5, 0.25, 2.4), rgb(255, 180, 80), M.Neon) -- ambre
	lumiere(m, o * CFrame.new(0, 5, 0), rgb(255, 214, 160), 0.9, 18)
	for _ = 1, 4 do -- tas de sable
		local a, d = r:NextNumber(0, 6.28), r:NextNumber(4, 7)
		P(m, Vector3.new(3, 1, 2), o * CFrame.new(math.cos(a) * d, 0.5, math.sin(a) * d) * CFrame.Angles(0, a, 0), rgb(196, 160, 106), M.Sand, {coin = true})
	end
end

-- 3 · Roche grise : galerie de mineurs abandonnée
CONSTRUCTEURS[3] = function(m, o, r)
	local f = o * CFrame.Angles(0, r:NextNumber(0, 6.28), 0)
	for _, s in {-1, 1} do
		P(m, Vector3.new(0.25, 0.25, 14), f * CFrame.new(s * 1.2, 0.4, 0), rgb(120, 120, 124), M.Metal)
	end
	for k = -3, 3 do
		P(m, Vector3.new(3.4, 0.25, 0.6), f * CFrame.new(0, 0.15, k * 2), rgb(96, 70, 48), M.WoodPlanks)
	end
	-- wagonnet renversé
	-- wagonnet couché sur le flanc (ouverture tournée vers les rails), roues en l'air
	local rouille = rgb(86, 60, 46)
	local w = f * CFrame.new(4.2, 1.5, 2.5) * CFrame.Angles(0, rad(25), rad(85))
	P(m, Vector3.new(3, 0.3, 4), w * CFrame.new(0, -1.35, 0), rouille, M.Metal) -- fond
	for _, s in {-1, 1} do
		P(m, Vector3.new(3, 2.7, 0.3), w * CFrame.new(0, 0, s * 1.85), rouille, M.Metal)
		P(m, Vector3.new(0.3, 2.7, 4), w * CFrame.new(s * 1.35, 0, 0), rouille, M.Metal)
		P(m, Vector3.new(0.35, 1.1, 1.1), w * CFrame.new(s * 1, -1.85, 1.3) * CFrame.Angles(0, rad(90), 0), rgb(40, 40, 44), M.Metal, {cylindre = true})
		P(m, Vector3.new(0.35, 1.1, 1.1), w * CFrame.new(s * 1, -1.85, -1.3) * CFrame.Angles(0, rad(90), 0), rgb(40, 40, 44), M.Metal, {cylindre = true})
	end
	for _ = 1, 4 do -- charbon renversé
		P(m, Vector3.new(0.7, 0.5, 0.7), f * CFrame.new(r:NextNumber(1.5, 3.5), 0.25, r:NextNumber(1, 4)) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			rgb(36, 34, 36), M.Slate)
	end
	-- étai
	for _, s in {-1, 1} do
		P(m, Vector3.new(1, 7, 1), f * CFrame.new(-5, 3.5, s * 3), rgb(104, 76, 50), M.WoodPlanks)
	end
	P(m, Vector3.new(1, 1, 7.4), f * CFrame.new(-5, 7.3, 0), rgb(90, 64, 42), M.WoodPlanks)
	P(m, Vector3.new(0.6, 0.7, 0.6), f * CFrame.new(-5, 6.3, 0), rgb(255, 196, 120), M.Neon)
	lumiere(m, f * CFrame.new(-4.4, 6, 0), rgb(255, 196, 130), 1.1, 16)
	-- pioche plantée dans le sol
	local p = f * CFrame.new(-2, 1.2, 4.5) * CFrame.Angles(rad(20), 0, rad(15))
	P(m, Vector3.new(0.25, 3, 0.25), p, rgb(120, 86, 56), M.Wood)
	P(m, Vector3.new(2, 0.3, 0.35), p * CFrame.new(0, 1.4, 0), rgb(130, 130, 136), M.Metal)
	cailloux(m, o, r, 7, rgb(110, 108, 106), M.Slate)
end

-- 4 · Basalte : orgues basaltiques et bassin d'eau noire
CONSTRUCTEURS[4] = function(m, o, r)
	local f = o * CFrame.Angles(0, r:NextNumber(0, 6.28), 0)
	for _ = 1, 16 do
		local a = r:NextNumber(rad(-150), rad(150)) -- tout autour sauf l'entrée
		local d = r:NextNumber(5.5, 8.5)
		local h = r:NextNumber(1.5, 4) + (1 - math.abs(a) / math.pi) * 5
		local teinte = rgb(48, 46, 54):Lerp(rgb(70, 66, 76), r:NextNumber())
		colonne(m, f, -math.cos(a) * d, math.sin(a) * d, h, r:NextNumber(1.3, 1.9), teinte, M.Basalt)
	end
	P(m, Vector3.new(6, 0.08, 4.5), f * CFrame.new(3, 0.06, 0), rgb(30, 90, 110), M.Neon, {traverse = true})
	P(m, Vector3.new(6.4, 0.25, 4.9), f * CFrame.new(3, 0.18, 0), rgb(16, 30, 52), M.Glass, {transparence = 0.25})
	lumiere(m, f * CFrame.new(3, 1.5, 0), rgb(80, 180, 210), 0.9, 15)
end

-- 5 · Glacier : lac gelé, stalactites, bloc de glace
CONSTRUCTEURS[5] = function(m, o, r)
	local glace = rgb(196, 232, 250)
	P(m, Vector3.new(11, 0.3, 9), o * CFrame.new(0, 0.15, 0), rgb(178, 222, 248), M.Ice)
	for _ = 1, 12 do -- stalactites
		local x, z = r:NextNumber(-7, 7), r:NextNumber(-7, 7)
		local l, w = r:NextNumber(2, 6), r:NextNumber(0.6, 1.3)
		P(m, Vector3.new(w, l, w), o * CFrame.new(x, 14.5 - l / 2, z), glace, M.Ice, {traverse = true})
		P(m, Vector3.new(w * 0.5, l * 0.5, w * 0.5), o * CFrame.new(x, 14.5 - l - l * 0.2, z), glace, M.Ice, {traverse = true})
	end
	for _ = 1, 6 do -- stalagmites
		local a, d = r:NextNumber(0, 6.28), r:NextNumber(5, 8)
		local l = r:NextNumber(1.5, 4)
		P(m, Vector3.new(1, l, 1), o * CFrame.new(math.cos(a) * d, l / 2, math.sin(a) * d), glace, M.Ice)
	end
	P(m, Vector3.new(2.6, 2.6, 2.6), o * CFrame.new(-3.5, 1.5, -3) * CFrame.Angles(0, 0.4, 0), rgb(170, 220, 255), M.Glass, {transparence = 0.35})
	P(m, Vector3.new(0.9, 0.9, 0.9), o * CFrame.new(-3.5, 1.5, -3), rgb(140, 220, 255), M.Neon)
	lumiere(m, o * CFrame.new(-3.5, 2.5, -3), rgb(170, 220, 255), 1.1, 18)
end

-- 6 · Cristaux : géode
CONSTRUCTEURS[6] = function(m, o, r)
	local teintes = {rgb(190, 110, 255), rgb(150, 90, 230), rgb(230, 150, 255), rgb(120, 80, 210)}
	for k = 1, 20 do
		local a = r:NextNumber(0, 6.28)
		local d = r:NextNumber(3, 8.5)
		local pied = Vector3.new(math.cos(a) * d, -0.3, math.sin(a) * d)
		-- penchés vers l'extérieur, plus couchés près des parois
		local vers = Vector3.new(math.cos(a) * d * 0.12, 1, math.sin(a) * d * 0.12)
		local l = r:NextNumber(1.5, 3.5) * (1.3 - d / 14)
		local w = r:NextNumber(0.4, 0.9)
		P(m, Vector3.new(w, w, l), o * CFrame.lookAt(pied, pied + vers.Unit) * CFrame.new(0, 0, -l / 2),
			teintes[k % #teintes + 1], if k % 3 == 0 then M.Neon else M.Glass, {traverse = true, transparence = if k % 3 == 0 then 0 else 0.15})
	end
	for k = 1, 5 do -- amas central
		local l = r:NextNumber(2.5, 5)
		local w = r:NextNumber(0.7, 1.2)
		P(m, Vector3.new(w, l, w), o * CFrame.new(r:NextNumber(-0.8, 0.8), l / 2 - 0.3, r:NextNumber(-0.8, 0.8))
			* CFrame.Angles(r:NextNumber(-0.35, 0.35), r:NextNumber(0, 3), r:NextNumber(-0.35, 0.35)),
			teintes[k % #teintes + 1], if k == 1 then M.Neon else M.Glass, {transparence = if k == 1 then 0 else 0.1})
	end
	lumiere(m, o * CFrame.new(0, 3, 0), rgb(200, 130, 255), 1.5, 20)
end

-- 7 · Magma : bassin de lave et pont de pierre
CONSTRUCTEURS[7] = function(m, o, r)
	local f = o * CFrame.Angles(0, r:NextNumber(0, 6.28), 0)
	P(m, Vector3.new(10, 0.3, 5), f * CFrame.new(0, 0.1, 0), rgb(255, 96, 28), M.Neon, {traverse = true})
	for _, s in {-1, 1} do -- bords de roche craquelée
		P(m, Vector3.new(11, 0.6, 1.2), f * CFrame.new(0, 0.3, s * 3), rgb(60, 30, 22), M.CrackedLava)
	end
	for k = -3, 3 do -- pont en arc
		local y = 1.4 + math.cos(k / 3.6 * math.pi / 2) * 1.3
		P(m, Vector3.new(2.2, 0.6, 1.1), f * CFrame.new(0, y, k * 1.05) * CFrame.Angles(rad(-k * 6), 0, 0), rgb(70, 64, 66), M.Slate)
	end
	for _, s in {-1, 1} do
		P(m, Vector3.new(2.4, 1.6, 1.4), f * CFrame.new(0, 0.8, s * 4), rgb(64, 58, 60), M.Slate)
	end
	for _ = 1, 6 do -- braises suspendues au-dessus de la lave
		P(m, Vector3.new(0.2, 0.2, 0.2), f * CFrame.new(r:NextNumber(-4, 4), r:NextNumber(1.5, 5), r:NextNumber(-2, 2)),
			rgb(255, 150, 60), M.Neon, {traverse = true})
	end
	lumiere(m, f * CFrame.new(0, 2, 0), rgb(255, 110, 40), 1.6, 20)
	cailloux(m, o, r, 5, rgb(30, 24, 30), M.Basalt)
end

-- 8 · Néant : ruines, obélisque à runes, rochers suspendus
CONSTRUCTEURS[8] = function(m, o, r)
	local pierre = rgb(44, 34, 60)
	local f = o * CFrame.Angles(0, r:NextNumber(0, 6.28), 0)
	P(m, Vector3.new(1.8, 8, 1.8), f * CFrame.new(0, 4, -4), rgb(24, 18, 34), M.Basalt)
	for k = 0, 3 do -- runes
		P(m, Vector3.new(0.8, 0.12, 0.05), f * CFrame.new(0, 2 + k * 1.4, -3.08), rgb(200, 130, 255), M.Neon, {traverse = true})
		P(m, Vector3.new(0.12, 0.6, 0.05), f * CFrame.new((k % 2 - 0.5) * 0.5, 2.3 + k * 1.4, -3.08), rgb(200, 130, 255), M.Neon, {traverse = true})
	end
	for k, x in {-5, 5} do -- piliers brisés
		local h = 3 + k * 1.5
		P(m, Vector3.new(1.6, h, 1.6), f * CFrame.new(x, h / 2, 1), pierre, M.Marble)
		P(m, Vector3.new(1.6, 1.2, 1.6), f * CFrame.new(x, h + 2.2, 1) * CFrame.Angles(0.3, 0.5, 0.2), pierre, M.Marble) -- morceau suspendu
	end
	P(m, Vector3.new(1.6, 6, 1.6), f * CFrame.new(1, 0.8, 4) * CFrame.Angles(0, 0.4, rad(84)), pierre, M.Marble) -- pilier tombé
	for _ = 1, 6 do -- dalles et rochers suspendus
		P(m, Vector3.new(2, 0.3, 2), f * CFrame.new(r:NextNumber(-6, 6), 0.15, r:NextNumber(-6, 6)) * CFrame.Angles(0, r:NextNumber(0, 3), 0), pierre, M.Marble)
		local s = r:NextNumber(0.6, 1.4)
		P(m, Vector3.new(s, s, s), f * CFrame.new(r:NextNumber(-6, 6), r:NextNumber(5, 10), r:NextNumber(-6, 6))
			* CFrame.Angles(r:NextNumber(0, 3), r:NextNumber(0, 3), 0), rgb(34, 26, 46), M.Basalt)
	end
	lumiere(m, f * CFrame.new(0, 3, -2), rgb(190, 120, 255), 1.3, 20)
end

-- Construit le décor de la couche (index 1..8) dans un Model, sur le repère o (centre du sol). Renvoie le Model.
function DecorsPoches.construire(couche: number, parent: Instance, o: CFrame, graine: number)
	local m = Instance.new("Model")
	m.Name = "DecorPoche"
	m:SetAttribute("Couche", couche)
	local f = CONSTRUCTEURS[couche] or CONSTRUCTEURS[1]
	f(m, o, Random.new(graine))
	m.Parent = parent
	return m
end

return DecorsPoches
