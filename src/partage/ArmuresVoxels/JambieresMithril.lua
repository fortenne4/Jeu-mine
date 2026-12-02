-- Généré par blender/armes/armures_minerais.py (61 Parts en jeu, Racine et Centres comprises). Ne pas modifier à la main.
-- Jambières de mithril : assorti(es) au casque et à l'épée du même minerai.
-- Format = "Code" : Parts Roblox construites par construire() (Part bloc + WedgePart), aucun asset importé,
-- donc visible par tous. Aperçu : previews/armes/jambieres_minerais/JambieresMithril.png
-- Repère : Racine = entre les jambes, au genou (hanches y = +1, chevilles y = -1) ; JambeG x = -0.5, JambeD x = +0.5. Devant = -Z, haut = +Y, droite = +X, unités = studs.

-- clé -> {matériau, r, g, b, reflectance}
local COULEURS = {
	["mithril"] = {"Metal", 212, 224, 240, 0.3},
	["mithril2"] = {"Metal", 186, 202, 226, 0.25},
	["mithril3"] = {"Metal", 236, 244, 252, 0.35},
	["acier"] = {"Metal", 72, 92, 132, 0.15},
	["veine"] = {"Neon", 150, 232, 255, 0},
	["gemme"] = {"Neon", 190, 240, 255, 0},
	["cuir"] = {"Fabric", 66, 78, 98, 0},
}

-- {nom, clé, forme ("Bloc" | "Coin" = WedgePart), taille, CFrame (repère de Racine), groupe, marque}
local PIECES = {
	{"Dessous", "cuir", "Bloc", Vector3.new(0.96, 1.86, 1), CFrame.new(0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Cuissard", "mithril2", "Bloc", Vector3.new(0.94, 0.78, 0.12), CFrame.new(0.5, 0.54, -0.58, 1, 0, 0, 0, 0.9976, -0.0698, 0, 0.0698, 0.9976), "JambeD"},
	{"Cuissard", "acier", "Bloc", Vector3.new(1, 0.12, 0.18), CFrame.new(0.5, 0.94, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Cuissard", "mithril3", "Bloc", Vector3.new(0.92, 0.78, 0.12), CFrame.new(1.05, 0.54, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeD"},
	{"Genouillere", "acier", "Bloc", Vector3.new(0.66, 0.42, 0.16), CFrame.new(0.5, 0.02, -0.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "mithril2", "Bloc", Vector3.new(0.14, 0.4, 0.56), CFrame.new(1.06, 0.02, -0.28, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Greve", "mithril", "Bloc", Vector3.new(0.92, 0.8, 0.12), CFrame.new(0.5, -0.5, -0.58, 1, 0, 0, 0, 0.9986, 0.0523, 0, -0.0523, 0.9986), "JambeD"},
	{"Greve", "acier", "Bloc", Vector3.new(0.14, 0.72, 0.14), CFrame.new(0.5, -0.5, -0.645, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), "JambeD"},
	{"Greve", "mithril3", "Bloc", Vector3.new(0.94, 0.8, 0.12), CFrame.new(1.05, -0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeD"},
	{"Mollet", "mithril", "Bloc", Vector3.new(0.92, 0.74, 0.12), CFrame.new(0.5, -0.48, 0.58, 1, 0, 0, 0, 0.9986, -0.0523, 0, 0.0523, 0.9986), "JambeD"},
	{"Cheville", "acier", "Bloc", Vector3.new(1, 0.14, 1.14), CFrame.new(0.52, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(0.435, 0.1275, -0.705, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeD"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(0.565, 0.1275, -0.705, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeD"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(0.435, -0.0875, -0.705, 0, 0, 1, 0, -1, 0, 1, 0, 0), "JambeD"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(0.565, -0.0875, -0.705, 0, 0, -1, 0, -1, 0, -1, 0, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(0.5074, 0.091, -0.7616, -0.4962, 0.7296, -0.4706, 0.2646, -0.3891, -0.8824, -0.8269, -0.5623, 0), "JambeD", "lumiere"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(0.4674, 0.016, -0.7616, 0.4962, 0.7296, 0.4706, -0.2646, -0.3891, 0.8824, 0.8269, -0.5623, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(0.4674, 0.024, -0.7616, -0.4962, 0.7296, 0.4706, -0.2646, 0.3891, -0.8824, -0.8269, -0.5623, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(0.5074, -0.051, -0.7616, 0.4962, 0.7296, -0.4706, 0.2646, 0.3891, 0.8824, 0.8269, -0.5623, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(0.4926, -0.051, -0.7616, 0.4962, -0.7296, 0.4706, -0.2646, 0.3891, 0.8824, -0.8269, -0.5623, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(0.5326, 0.024, -0.7616, -0.4962, -0.7296, -0.4706, 0.2646, 0.3891, -0.8824, 0.8269, -0.5623, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(0.5326, 0.016, -0.7616, 0.4962, -0.7296, -0.4706, 0.2646, -0.3891, 0.8824, -0.8269, -0.5623, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(0.4926, 0.091, -0.7616, -0.4962, -0.7296, 0.4706, -0.2646, -0.3891, -0.8824, 0.8269, -0.5623, 0), "JambeD"},
	{"Veines", "veine", "Bloc", Vector3.new(0.045, 0.38, 0.03), CFrame.new(0.6, 0.55, -0.64, -0.9397, 0.342, 0, 0.342, 0.9397, 0, 0, 0, -1), "JambeD"},
	{"Veines", "veine", "Bloc", Vector3.new(0.04, 0.209, 0.03), CFrame.new(0.5862, 0.7168, -0.64, -0.5, 0.866, 0, 0.866, 0.5, 0, 0, 0, -1), "JambeD"},
	{"Veines", "veine", "Bloc", Vector3.new(0.045, 0.4, 0.03), CFrame.new(0.4, -0.5, -0.64, -0.9397, -0.342, 0, -0.342, 0.9397, 0, 0, 0, -1), "JambeD"},
	{"Veines", "veine", "Bloc", Vector3.new(0.04, 0.22, 0.03), CFrame.new(0.2795, -0.3736, -0.64, -0.9397, 0.342, 0, 0.342, 0.9397, 0, 0, 0, -1), "JambeD"},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.06, 0.42, 0.09), CFrame.new(1.2317, 0.2237, 0.2207, -0.6584, 0.7352, -0.1613, 0.3873, 0.5147, 0.765, 0.6454, 0.4411, -0.6235), "JambeD"},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.06, 0.42, 0.09), CFrame.new(1.2171, 0.2925, 0.1646, 0.6584, 0.7352, 0.1613, -0.3873, 0.5147, -0.765, -0.6454, 0.4411, 0.6235), "JambeD"},
	{"Dessous", "cuir", "Bloc", Vector3.new(0.96, 1.86, 1), CFrame.new(-0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Cuissard", "mithril2", "Bloc", Vector3.new(0.94, 0.78, 0.12), CFrame.new(-0.5, 0.54, -0.58, 1, 0, 0, 0, 0.9976, -0.0698, 0, 0.0698, 0.9976), "JambeG"},
	{"Cuissard", "acier", "Bloc", Vector3.new(1, 0.12, 0.18), CFrame.new(-0.5, 0.94, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Cuissard", "mithril3", "Bloc", Vector3.new(0.92, 0.78, 0.12), CFrame.new(-1.05, 0.54, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeG"},
	{"Genouillere", "acier", "Bloc", Vector3.new(0.66, 0.42, 0.16), CFrame.new(-0.5, 0.02, -0.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "mithril2", "Bloc", Vector3.new(0.14, 0.4, 0.56), CFrame.new(-1.06, 0.02, -0.28, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Greve", "mithril", "Bloc", Vector3.new(0.92, 0.8, 0.12), CFrame.new(-0.5, -0.5, -0.58, 1, 0, 0, 0, 0.9986, 0.0523, 0, -0.0523, 0.9986), "JambeG"},
	{"Greve", "acier", "Bloc", Vector3.new(0.14, 0.72, 0.14), CFrame.new(-0.5, -0.5, -0.645, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), "JambeG"},
	{"Greve", "mithril3", "Bloc", Vector3.new(0.94, 0.8, 0.12), CFrame.new(-1.05, -0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeG"},
	{"Mollet", "mithril", "Bloc", Vector3.new(0.92, 0.74, 0.12), CFrame.new(-0.5, -0.48, 0.58, 1, 0, 0, 0, 0.9986, -0.0523, 0, 0.0523, 0.9986), "JambeG"},
	{"Cheville", "acier", "Bloc", Vector3.new(1, 0.14, 1.14), CFrame.new(-0.52, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(-0.435, 0.1275, -0.705, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeG"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(-0.565, 0.1275, -0.705, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeG"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(-0.435, -0.0875, -0.705, 0, 0, -1, 0, -1, 0, -1, 0, 0), "JambeG"},
	{"Genouillere", "acier", "Coin", Vector3.new(0.07, 0.215, 0.13), CFrame.new(-0.565, -0.0875, -0.705, 0, 0, 1, 0, -1, 0, 1, 0, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(-0.5074, 0.091, -0.7616, -0.4962, -0.7296, 0.4706, -0.2646, -0.3891, -0.8824, 0.8269, -0.5623, 0), "JambeG", "lumiere"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(-0.4674, 0.016, -0.7616, 0.4962, -0.7296, -0.4706, 0.2646, -0.3891, 0.8824, -0.8269, -0.5623, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(-0.4674, 0.024, -0.7616, -0.4962, -0.7296, -0.4706, 0.2646, 0.3891, -0.8824, 0.8269, -0.5623, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(-0.5074, -0.051, -0.7616, 0.4962, -0.7296, 0.4706, -0.2646, 0.3891, 0.8824, -0.8269, -0.5623, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(-0.4926, -0.051, -0.7616, 0.4962, 0.7296, -0.4706, 0.2646, 0.3891, 0.8824, 0.8269, -0.5623, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(-0.5326, 0.024, -0.7616, -0.4962, 0.7296, 0.4706, -0.2646, 0.3891, -0.8824, -0.8269, -0.5623, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.0376), CFrame.new(-0.5326, 0.016, -0.7616, 0.4962, 0.7296, 0.4706, -0.2646, -0.3891, 0.8824, 0.8269, -0.5623, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.0854, 0.1324), CFrame.new(-0.4926, 0.091, -0.7616, -0.4962, 0.7296, -0.4706, 0.2646, -0.3891, -0.8824, -0.8269, -0.5623, 0), "JambeG"},
	{"Veines", "veine", "Bloc", Vector3.new(0.045, 0.38, 0.03), CFrame.new(-0.6, 0.55, -0.64, -0.9397, -0.342, 0, -0.342, 0.9397, 0, 0, 0, -1), "JambeG"},
	{"Veines", "veine", "Bloc", Vector3.new(0.04, 0.209, 0.03), CFrame.new(-0.5862, 0.7168, -0.64, -0.5, -0.866, 0, -0.866, 0.5, 0, 0, 0, -1), "JambeG"},
	{"Veines", "veine", "Bloc", Vector3.new(0.045, 0.4, 0.03), CFrame.new(-0.4, -0.5, -0.64, -0.9397, 0.342, 0, 0.342, 0.9397, 0, 0, 0, -1), "JambeG"},
	{"Veines", "veine", "Bloc", Vector3.new(0.04, 0.22, 0.03), CFrame.new(-0.2795, -0.3736, -0.64, -0.9397, -0.342, 0, -0.342, 0.9397, 0, 0, 0, -1), "JambeG"},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.06, 0.42, 0.09), CFrame.new(-1.2317, 0.2237, 0.2207, -0.6584, -0.7352, 0.1613, -0.3873, 0.5147, 0.765, -0.6454, 0.4411, -0.6235), "JambeG"},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.06, 0.42, 0.09), CFrame.new(-1.2171, 0.2925, 0.1646, 0.6584, -0.7352, -0.1613, 0.3873, 0.5147, -0.765, 0.6454, 0.4411, 0.6235), "JambeG"},
}

local function materiau(nom: string): Enum.Material
	local ok, m = pcall(function()
		return (Enum.Material :: any)[nom]
	end)
	return if ok and typeof(m) == "EnumItem" then m else Enum.Material.SmoothPlastic
end

local function invisible(nom: string, pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Transparency = 1
	p.CastShadow = false
	p.Anchored = false
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Massless = true
	return p
end

local function souder(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local GROUPES = {
	JambeG = Vector3.new(-0.5, 0, 0),
	JambeD = Vector3.new(0.5, 0, 0),
}

local function construire(): Model
	local modele = Instance.new("Model")
	modele.Name = "JambieresMithril"
	modele:SetAttribute("NomAffiche", "Jambières de mithril")

	local racine = invisible("Racine", Vector3.zero)
	racine.Parent = modele
	modele.PrimaryPart = racine

	-- sous-groupes JambeG / JambeD : Model + PrimaryPart "Centre" (centre de la jambe) soudé à Racine
	local groupes: { [string]: Model } = {}
	local centres: { [string]: BasePart } = {}
	for nomG, pos in GROUPES do
		local g = Instance.new("Model")
		g.Name = nomG
		local c = invisible("Centre", pos)
		c.Parent = g
		g.PrimaryPart = c
		g.Parent = modele
		souder(racine, c)
		groupes[nomG] = g
		centres[nomG] = c
	end

	local lumieres: { [string]: boolean } = {}
	for _, pc in PIECES do
		local nom, cle, forme, taille, cf, groupe, marque = pc[1], pc[2], pc[3], pc[4], pc[5], pc[6], pc[7]
		local cleLumiere = groupe
		local c = COULEURS[cle]
		local p: BasePart = if forme == "Coin" then Instance.new("WedgePart") else Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = cf
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = materiau(c[1])
		p.Color = Color3.fromRGB(c[2], c[3], c[4])
		p.Reflectance = c[5]
		p.CastShadow = c[1] ~= "Neon"
		if marque == "lumiere" and not lumieres[cleLumiere] then
			lumieres[cleLumiere] = true
			local l = Instance.new("PointLight")
			l.Color = Color3.fromRGB(150, 232, 255)
			l.Range = 3
			l.Brightness = 0.5
			l.Shadows = false
			l.Parent = p
		end
		p.Parent = groupes[groupe]
		souder(centres[groupe], p)
	end
	return modele
end

return {
	Nom = "Jambières de mithril",
	Format = "Code",
	Taille = Vector3.new(2.7971, 1.99, 1.4573),
	Centre = Vector3.new(0, 0.005, -0.0694), -- centre de la boîte englobante dans le repère de Racine
	Groupes = GROUPES,
	construire = construire,
}
