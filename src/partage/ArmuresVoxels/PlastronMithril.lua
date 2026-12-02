-- Généré par blender/armes/armures_minerais.py (73 Parts en jeu, Racine comprise). Ne pas modifier à la main.
-- Plastron de mithril : assorti(es) au casque et à l'épée du même minerai.
-- Format = "Code" : Parts Roblox construites par construire() (Part bloc + WedgePart), aucun asset importé,
-- donc visible par tous. Aperçu : previews/armes/plastrons_minerais/PlastronMithril.png
-- Repère : Racine = centre de l'UpperTorso R15. Devant = -Z, haut = +Y, droite = +X, unités = studs.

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

-- {nom, clé, forme ("Bloc" | "Coin" = WedgePart), taille, CFrame (repère de Racine), marque ("lumiere")}
local PIECES = {
	{"Dessous", "cuir", "Bloc", Vector3.new(2.02, 1.66, 1.02), CFrame.new(0, -0.06, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Poitrine", "mithril", "Bloc", Vector3.new(1, 0.86, 0.12), CFrame.new(0.5, 0.36, -0.64, 0.9781, 0, -0.2079, 0, 1, 0, 0.2079, 0, 0.9781)},
	{"Liseré", "acier", "Bloc", Vector3.new(1.04, 0.1, 0.16), CFrame.new(0.5, 0.8, -0.66, 0.9781, 0, -0.2079, 0, 1, 0, 0.2079, 0, 0.9781)},
	{"Poitrine", "mithril", "Bloc", Vector3.new(1, 0.86, 0.12), CFrame.new(-0.5, 0.36, -0.64, 0.9781, 0, 0.2079, 0, 1, 0, -0.2079, 0, 0.9781)},
	{"Liseré", "acier", "Bloc", Vector3.new(1.04, 0.1, 0.16), CFrame.new(-0.5, 0.8, -0.66, 0.9781, 0, 0.2079, 0, 1, 0, -0.2079, 0, 0.9781)},
	{"Arete", "acier", "Bloc", Vector3.new(0.16, 0.9, 0.16), CFrame.new(0, 0.35, -0.72, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071)},
	{"Lames", "mithril2", "Bloc", Vector3.new(0.98, 0.28, 0.12), CFrame.new(0.48, -0.21, -0.62, 0.9903, -0.0194, -0.1378, 0, 0.9903, -0.1392, 0.1392, 0.1378, 0.9806)},
	{"Lames", "mithril2", "Bloc", Vector3.new(0.98, 0.28, 0.12), CFrame.new(-0.48, -0.21, -0.62, 0.9903, 0.0194, 0.1378, 0, 0.9903, -0.1392, -0.1392, 0.1378, 0.9806)},
	{"Lames", "mithril2", "Bloc", Vector3.new(1, 0.28, 0.12), CFrame.new(0.48, -0.45, -0.64, 0.9903, -0.0194, -0.1378, 0, 0.9903, -0.1392, 0.1392, 0.1378, 0.9806)},
	{"Lames", "mithril", "Bloc", Vector3.new(1, 0.28, 0.12), CFrame.new(-0.48, -0.45, -0.64, 0.9903, 0.0194, 0.1378, 0, 0.9903, -0.1392, -0.1392, 0.1378, 0.9806)},
	{"Lames", "mithril3", "Bloc", Vector3.new(1.02, 0.28, 0.12), CFrame.new(0.48, -0.69, -0.66, 0.9903, -0.0194, -0.1378, 0, 0.9903, -0.1392, 0.1392, 0.1378, 0.9806)},
	{"Lames", "mithril2", "Bloc", Vector3.new(1.02, 0.28, 0.12), CFrame.new(-0.48, -0.69, -0.66, 0.9903, 0.0194, 0.1378, 0, 0.9903, -0.1392, -0.1392, 0.1378, 0.9806)},
	{"Flanc", "mithril2", "Bloc", Vector3.new(1.02, 1.28, 0.12), CFrame.new(1.06, -0.14, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)},
	{"Flanc", "mithril3", "Bloc", Vector3.new(1.02, 1.28, 0.12), CFrame.new(-1.06, -0.14, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)},
	{"Dossiere", "mithril2", "Bloc", Vector3.new(1.96, 0.94, 0.12), CFrame.new(0, 0.32, 0.62, -1, 0, 0, 0, 1, 0, 0, 0, -1)},
	{"Dossiere", "acier", "Bloc", Vector3.new(0.14, 0.92, 0.1), CFrame.new(0, 0.32, 0.7, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Dossiere", "mithril2", "Bloc", Vector3.new(1.98, 0.28, 0.12), CFrame.new(0, -0.21, 0.62, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Dossiere", "mithril2", "Bloc", Vector3.new(2, 0.28, 0.12), CFrame.new(0, -0.45, 0.64, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Dossiere", "mithril3", "Bloc", Vector3.new(2.02, 0.28, 0.12), CFrame.new(0, -0.69, 0.66, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Col", "acier", "Bloc", Vector3.new(1.4, 0.16, 0.14), CFrame.new(0, 0.88, -0.7, 1, 0, 0, 0, 0.9659, -0.2588, 0, 0.2588, 0.9659)},
	{"Col", "acier", "Bloc", Vector3.new(1.4, 0.16, 0.14), CFrame.new(0, 0.88, 0.68, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Col", "acier", "Bloc", Vector3.new(0.14, 0.16, 1.4), CFrame.new(0.72, 0.88, -0.01, 0.9659, 0.2588, 0, -0.2588, 0.9659, 0, 0, 0, 1)},
	{"Col", "acier", "Bloc", Vector3.new(0.14, 0.16, 1.4), CFrame.new(-0.72, 0.88, -0.01, 0.9659, -0.2588, 0, 0.2588, 0.9659, 0, 0, 0, 1)},
	{"Epauliere", "mithril2", "Bloc", Vector3.new(1, 0.2, 1.26), CFrame.new(1.05, 0.96, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903, 0, 0, 0, 1)},
	{"Epauliere", "mithril3", "Bloc", Vector3.new(0.6, 0.18, 1.2), CFrame.new(1.72, 0.92, 0, 0.8829, 0.4695, 0, -0.4695, 0.8829, 0, 0, 0, 1)},
	{"Epauliere", "acier", "Bloc", Vector3.new(0.12, 0.26, 1.3), CFrame.new(1.5, 0.98, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903, 0, 0, 0, 1)},
	{"Epauliere", "mithril2", "Bloc", Vector3.new(0.16, 0.44, 1.14), CFrame.new(2.04, 0.66, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903, 0, 0, 0, 1)},
	{"Epauliere", "mithril", "Bloc", Vector3.new(1, 0.2, 1.26), CFrame.new(-1.05, 0.96, 0, 0.9903, -0.1392, 0, 0.1392, 0.9903, 0, 0, 0, 1)},
	{"Epauliere", "mithril3", "Bloc", Vector3.new(0.6, 0.18, 1.2), CFrame.new(-1.72, 0.92, 0, 0.8829, -0.4695, 0, 0.4695, 0.8829, 0, 0, 0, 1)},
	{"Epauliere", "acier", "Bloc", Vector3.new(0.12, 0.26, 1.3), CFrame.new(-1.5, 0.98, 0, 0.9903, -0.1392, 0, 0.1392, 0.9903, 0, 0, 0, 1)},
	{"Epauliere", "mithril3", "Bloc", Vector3.new(0.16, 0.44, 1.14), CFrame.new(-2.04, 0.66, 0, 0.9903, -0.1392, 0, 0.1392, 0.9903, 0, 0, 0, 1)},
	{"Ceinture", "acier", "Bloc", Vector3.new(2.14, 0.16, 1.18), CFrame.new(0, -0.84, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Boucle", "mithril3", "Bloc", Vector3.new(0.32, 0.26, 0.08), CFrame.new(0, -0.84, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Boucle", "cuir", "Bloc", Vector3.new(0.14, 0.1, 0.04), CFrame.new(0, -0.84, -0.665, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Tassette", "mithril2", "Bloc", Vector3.new(0.64, 0.3, 0.1), CFrame.new(0.46, -1.06, -0.6, 1, 0, 0, 0, 0.9945, -0.1045, 0, 0.1045, 0.9945)},
	{"Tassette", "acier", "Bloc", Vector3.new(0.66, 0.06, 0.12), CFrame.new(0.46, -1.2, -0.62, 1, 0, 0, 0, 0.9945, -0.1045, 0, 0.1045, 0.9945)},
	{"Tassette", "mithril", "Bloc", Vector3.new(0.64, 0.3, 0.1), CFrame.new(-0.46, -1.06, -0.6, 1, 0, 0, 0, 0.9945, -0.1045, 0, 0.1045, 0.9945)},
	{"Tassette", "acier", "Bloc", Vector3.new(0.66, 0.06, 0.12), CFrame.new(-0.46, -1.2, -0.62, 1, 0, 0, 0, 0.9945, -0.1045, 0, 0.1045, 0.9945)},
	{"Gemme", "acier", "Coin", Vector3.new(0.07, 0.2992, 0.1965), CFrame.new(0.085, 0.5975, -0.825, 0, 0.88, -0.4749, 0, -0.4749, -0.88, -1, 0, 0)},
	{"Gemme", "acier", "Coin", Vector3.new(0.07, 0.2992, 0.1615), CFrame.new(0, 0.44, -0.825, 0, 0.88, 0.4749, 0, -0.4749, 0.88, 1, 0, 0)},
	{"Gemme", "acier", "Coin", Vector3.new(0.07, 0.2992, 0.1965), CFrame.new(0.085, 0.2825, -0.825, 0, 0.88, -0.4749, 0, 0.4749, 0.88, 1, 0, 0)},
	{"Gemme", "acier", "Coin", Vector3.new(0.07, 0.2992, 0.1615), CFrame.new(0, 0.44, -0.825, 0, 0.88, 0.4749, 0, 0.4749, -0.88, -1, 0, 0)},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.2254), CFrame.new(0.0075, 0.5614, -0.8935, -0.4995, 0.7505, -0.4327, 0.2398, -0.3602, -0.9015, -0.8325, -0.5541, 0), "lumiere"},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.0519), CFrame.new(-0.0525, 0.4364, -0.8935, 0.4995, 0.7505, 0.4327, -0.2398, -0.3602, 0.9015, 0.8325, -0.5541, 0)},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.0519), CFrame.new(-0.0525, 0.4436, -0.8935, -0.4995, 0.7505, 0.4327, -0.2398, 0.3602, -0.9015, -0.8325, -0.5541, 0)},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.2254), CFrame.new(0.0075, 0.3186, -0.8935, 0.4995, 0.7505, -0.4327, 0.2398, 0.3602, 0.9015, 0.8325, -0.5541, 0)},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.2254), CFrame.new(-0.0075, 0.3186, -0.8935, 0.4995, -0.7505, 0.4327, -0.2398, 0.3602, 0.9015, -0.8325, -0.5541, 0)},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.0519), CFrame.new(0.0525, 0.4436, -0.8935, -0.4995, -0.7505, -0.4327, 0.2398, 0.3602, -0.9015, 0.8325, -0.5541, 0)},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.0519), CFrame.new(0.0525, 0.4364, -0.8935, 0.4995, -0.7505, -0.4327, 0.2398, -0.3602, 0.9015, -0.8325, -0.5541, 0)},
	{"Gemme", "gemme", "Coin", Vector3.new(0.03, 0.13, 0.2254), CFrame.new(-0.0075, 0.5614, -0.8935, -0.4995, -0.7505, 0.4327, -0.2398, -0.3602, -0.9015, 0.8325, -0.5541, 0)},
	{"Veines", "veine", "Bloc", Vector3.new(0.045, 0.44, 0.03), CFrame.new(0.6325, 0.5, -0.6732, -0.8865, 0.4134, 0.2079, 0.4226, 0.9063, 0, -0.1884, 0.0879, -0.9781)},
	{"Veines", "veine", "Bloc", Vector3.new(0.04, 0.242, 0.03), CFrame.new(0.6432, 0.6891, -0.6709, -0.4134, 0.8865, 0.2079, 0.9063, 0.4226, 0, -0.0879, 0.1884, -0.9781)},
	{"Filets", "veine", "Bloc", Vector3.new(0.035, 0.8429, 0.04), CFrame.new(0.5083, -0.2016, -0.676, -0.0194, 0.9903, 0.1378, 0.9903, 0, 0.1392, 0.1378, 0.1392, -0.9806)},
	{"Filets", "veine", "Bloc", Vector3.new(0.035, 0.8429, 0.04), CFrame.new(0.5083, -0.6816, -0.716, -0.0194, 0.9903, 0.1378, 0.9903, 0, 0.1392, 0.1378, 0.1392, -0.9806)},
	{"Plumes", "mithril", "Coin", Vector3.new(0.07, 0.5, 0.12), CFrame.new(1.2009, 1.1158, -0.1226, -0.8246, 0.5455, -0.1499, 0.291, 0.6364, 0.7144, 0.4851, 0.5455, -0.6835)},
	{"Plumes", "mithril", "Coin", Vector3.new(0.07, 0.5, 0.12), CFrame.new(1.1829, 1.2016, -0.2046, 0.8246, 0.5455, 0.1499, -0.291, 0.6364, -0.7144, -0.4851, 0.5455, 0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.66, 0.12), CFrame.new(1.3634, 1.15, 0.221, -0.8246, 0.5455, -0.1499, 0.291, 0.6364, 0.7144, 0.4851, 0.5455, -0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.66, 0.12), CFrame.new(1.3454, 1.2358, 0.139, 0.8246, 0.5455, 0.1499, -0.291, 0.6364, -0.7144, -0.4851, 0.5455, 0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.56, 0.12), CFrame.new(1.4351, 1.1043, 0.4937, -0.8246, 0.5455, -0.1499, 0.291, 0.6364, 0.7144, 0.4851, 0.5455, -0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.56, 0.12), CFrame.new(1.4172, 1.19, 0.4117, 0.8246, 0.5455, 0.1499, -0.291, 0.6364, -0.7144, -0.4851, 0.5455, 0.6835)},
	{"Filets", "veine", "Bloc", Vector3.new(0.035, 0.875, 0.04), CFrame.new(1.361, 1.0173, 0, -0.9903, 0, 0.1392, 0.1392, 0, 0.9903, 0, 1, 0)},
	{"Veines", "veine", "Bloc", Vector3.new(0.045, 0.44, 0.03), CFrame.new(-0.6325, 0.5, -0.6732, -0.8865, -0.4134, -0.2079, -0.4226, 0.9063, 0, 0.1884, 0.0879, -0.9781)},
	{"Veines", "veine", "Bloc", Vector3.new(0.04, 0.242, 0.03), CFrame.new(-0.7673, 0.6299, -0.6445, -0.9448, 0.2532, -0.2079, 0.2588, 0.9659, 0, 0.2008, -0.0538, -0.9781)},
	{"Filets", "veine", "Bloc", Vector3.new(0.035, 0.8429, 0.04), CFrame.new(-0.5083, -0.2016, -0.676, -0.0194, -0.9903, -0.1378, -0.9903, 0, 0.1392, -0.1378, 0.1392, -0.9806)},
	{"Filets", "veine", "Bloc", Vector3.new(0.035, 0.8429, 0.04), CFrame.new(-0.5083, -0.6816, -0.716, -0.0194, -0.9903, -0.1378, -0.9903, 0, 0.1392, -0.1378, 0.1392, -0.9806)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.5, 0.12), CFrame.new(-1.2009, 1.1158, -0.1226, -0.8246, -0.5455, 0.1499, -0.291, 0.6364, 0.7144, -0.4851, 0.5455, -0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.5, 0.12), CFrame.new(-1.1829, 1.2016, -0.2046, 0.8246, -0.5455, -0.1499, 0.291, 0.6364, -0.7144, 0.4851, 0.5455, 0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.66, 0.12), CFrame.new(-1.3634, 1.15, 0.221, -0.8246, -0.5455, 0.1499, -0.291, 0.6364, 0.7144, -0.4851, 0.5455, -0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.66, 0.12), CFrame.new(-1.3454, 1.2358, 0.139, 0.8246, -0.5455, -0.1499, 0.291, 0.6364, -0.7144, 0.4851, 0.5455, 0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.56, 0.12), CFrame.new(-1.4351, 1.1043, 0.4937, -0.8246, -0.5455, 0.1499, -0.291, 0.6364, 0.7144, -0.4851, 0.5455, -0.6835)},
	{"Plumes", "mithril3", "Coin", Vector3.new(0.07, 0.56, 0.12), CFrame.new(-1.4172, 1.19, 0.4117, 0.8246, -0.5455, -0.1499, 0.291, 0.6364, -0.7144, 0.4851, 0.5455, 0.6835)},
	{"Filets", "veine", "Bloc", Vector3.new(0.035, 0.875, 0.04), CFrame.new(-1.361, 1.0173, 0, -0.9903, 0, -0.1392, -0.1392, 0, 0.9903, 0, 1, 0)},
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

local function construire(): Model
	local modele = Instance.new("Model")
	modele.Name = "PlastronMithril"
	modele:SetAttribute("NomAffiche", "Plastron de mithril")

	local racine = invisible("Racine", Vector3.zero)
	racine.Parent = modele
	modele.PrimaryPart = racine

	local lumieres: { [string]: boolean } = {}
	for _, pc in PIECES do
		local nom, cle, forme, taille, cf, marque = pc[1], pc[2], pc[3], pc[4], pc[5], pc[6]
		local cleLumiere = ""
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
			l.Range = 6
			l.Brightness = 1
			l.Shadows = false
			l.Parent = p
		end
		p.Parent = modele
		souder(racine, p)
	end
	return modele
end

return {
	Nom = "Plastron de mithril",
	Format = "Code",
	Taille = Vector3.new(4.2997, 2.6492, 1.7103),
	Centre = Vector3.new(0, 0.0885, -0.0868), -- centre de la boîte englobante dans le repère de Racine
	construire = construire,
}
