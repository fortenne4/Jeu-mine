-- Généré par blender/armes/panoplie_samourai.py (208 Parts en jeu, Racine comprise). Ne pas modifier à la main.
-- Plastron du Samouraï : Armure du Samouraï (pack premium).
-- Format = "Code" : Parts Roblox construites par construire() (Part bloc + WedgePart), aucun asset importé,
-- donc visible par tous. Aperçu : previews/armes/panoplies/Samourai/Plastron.png
-- Repère : Racine = centre de l'UpperTorso R15. Devant = -Z, haut = +Y, droite = +X, unités = studs.

-- clé -> {matériau, r, g, b, reflectance}
local COULEURS = {
	["laque"] = {"SmoothPlastic", 24, 22, 27, 0.18},
	["laque2"] = {"SmoothPlastic", 33, 30, 36, 0.16},
	["laque3"] = {"SmoothPlastic", 54, 50, 58, 0.14},
	["or"] = {"Metal", 206, 160, 72, 0.2},
	["or2"] = {"Metal", 160, 118, 50, 0.15},
	["or3"] = {"Metal", 236, 198, 112, 0.25},
	["orSombre"] = {"Metal", 96, 70, 38, 0.1},
	["creme"] = {"Fabric", 224, 210, 178, 0},
	["creme2"] = {"Fabric", 196, 180, 148, 0},
	["rouge"] = {"Fabric", 136, 24, 30, 0},
	["rouge2"] = {"Fabric", 96, 16, 22, 0},
	["tissu"] = {"Fabric", 30, 28, 36, 0},
	["ambre"] = {"Neon", 255, 164, 52, 0},
}

-- {nom, clé, forme ("Bloc" | "Coin" = WedgePart), taille, CFrame (repère de Racine), marque ("lumiere")}
local PIECES = {
	{"Dessous", "tissu", "Bloc", Vector3.new(2.02, 1.66, 1.02), CFrame.new(0, -0.06, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Munaita", "laque", "Bloc", Vector3.new(2, 0.32, 0.1), CFrame.new(0, 0.64, -0.59, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Munaita", "or", "Bloc", Vector3.new(2.04, 0.07, 0.13), CFrame.new(0, 0.8, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Munaita", "or2", "Bloc", Vector3.new(2.02, 0.04, 0.12), CFrame.new(0, 0.49, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Dossiere", "laque", "Bloc", Vector3.new(2, 0.32, 0.1), CFrame.new(0, 0.64, 0.59, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Dossiere", "or", "Bloc", Vector3.new(2.04, 0.07, 0.13), CFrame.new(0, 0.8, 0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Do", "laque2", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, 0.36, -0.6, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, 0.2478, -0.6279, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.46, 0.3684, -0.6594, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.72, 0.3684, -0.6594, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.96, 0.3684, -0.6594, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.46, 0.3684, -0.6594, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.72, 0.3684, -0.6594, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.96, 0.3684, -0.6594, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Do", "laque", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, 0.36, 0.6, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, 0.2478, 0.6279, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Do", "laque2", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(1.06, 0.36, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(1.0879, 0.2478, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Do", "laque2", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(-1.06, 0.36, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(-1.0879, 0.2478, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Do", "laque2", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, 0.11, -0.612, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, -0.0022, -0.6399, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.46, 0.1184, -0.6714, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.72, 0.1184, -0.6714, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.96, 0.1184, -0.6714, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.46, 0.1184, -0.6714, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.72, 0.1184, -0.6714, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.96, 0.1184, -0.6714, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Do", "laque2", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, 0.11, 0.612, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, -0.0022, 0.6399, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Do", "laque2", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(1.072, 0.11, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(1.0999, -0.0022, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Do", "laque", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(-1.072, 0.11, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(-1.0999, -0.0022, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Do", "laque2", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, -0.14, -0.624, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, -0.2522, -0.6519, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.46, -0.1316, -0.6834, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.72, -0.1316, -0.6834, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.96, -0.1316, -0.6834, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.46, -0.1316, -0.6834, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.72, -0.1316, -0.6834, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.96, -0.1316, -0.6834, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Do", "laque", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, -0.14, 0.624, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, -0.2522, 0.6519, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Do", "laque", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(1.084, -0.14, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(1.1119, -0.2522, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Do", "laque2", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(-1.084, -0.14, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(-1.1119, -0.2522, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Do", "laque", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, -0.39, -0.636, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, -0.5022, -0.6639, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.46, -0.3816, -0.6954, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.72, -0.3816, -0.6954, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(0.96, -0.3816, -0.6954, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.46, -0.3816, -0.6954, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.72, -0.3816, -0.6954, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.1736, 0.03), CFrame.new(-0.96, -0.3816, -0.6954, -1, 0, 0, 0, 0.9903, 0.1392, 0, 0.1392, -0.9903)},
	{"Do", "laque", "Bloc", Vector3.new(2.2, 0.28, 0.1), CFrame.new(0, -0.39, 0.636, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Liseré", "or", "Bloc", Vector3.new(2.22, 0.045, 0.12), CFrame.new(0, -0.5022, 0.6639, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903)},
	{"Do", "laque", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(1.096, -0.39, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(1.1239, -0.5022, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Do", "laque", "Bloc", Vector3.new(1.3, 0.28, 0.1), CFrame.new(-1.096, -0.39, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.32, 0.045, 0.12), CFrame.new(-1.1239, -0.5022, 0, 0, 0.1392, -0.9903, 0, 0.9903, 0.1392, 1, 0, 0)},
	{"Embleme", "laque3", "Bloc", Vector3.new(0.5, 0.5, 0.05), CFrame.new(0, 0, -0.69, -1, 0, 0, 0, 1, 0, 0, 0, -1)},
	{"Embleme", "laque3", "Bloc", Vector3.new(0.5, 0.5, 0.05), CFrame.new(0, 0, -0.69, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(-0.2404, 0.0781, -0.71, -0.9511, 0.309, 0, 0.309, 0.9511, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(-0.1486, 0.2045, -0.71, -0.5878, 0.809, 0, 0.809, 0.5878, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(0, 0.2528, -0.71, 0, 1, 0, 1, 0, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(0.1486, 0.2045, -0.71, 0.5878, 0.809, 0, 0.809, -0.5878, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(0.2404, 0.0781, -0.71, 0.9511, 0.309, 0, 0.309, -0.9511, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(0.2404, -0.0781, -0.71, 0.9511, -0.309, 0, -0.309, -0.9511, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(0.1486, -0.2045, -0.71, 0.5878, -0.809, 0, -0.809, -0.5878, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(0, -0.2528, -0.71, 0, -1, 0, -1, 0, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(-0.1486, -0.2045, -0.71, -0.5878, -0.809, 0, -0.809, 0.5878, 0, 0, 0, -1)},
	{"Embleme", "or", "Bloc", Vector3.new(0.065, 0.2154, 0.06), CFrame.new(-0.2404, -0.0781, -0.71, -0.9511, -0.309, 0, -0.309, 0.9511, 0, 0, 0, -1)},
	{"Embleme", "or2", "Bloc", Vector3.new(0.3, 0.3, 0.04), CFrame.new(0, 0, -0.72, -1, 0, 0, 0, 1, 0, 0, 0, -1)},
	{"Embleme", "or2", "Bloc", Vector3.new(0.3, 0.3, 0.04), CFrame.new(0, 0, -0.72, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1)},
	{"Embleme", "or3", "Bloc", Vector3.new(0.17, 0.17, 0.04), CFrame.new(0, 0, -0.75, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1)},
	{"Embleme", "ambre", "Bloc", Vector3.new(0.1, 0.1, 0.04), CFrame.new(0, 0, -0.775, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "lumiere"},
	{"Cordons", "or", "Bloc", Vector3.new(0.11, 0.11, 0.04), CFrame.new(0.62, 0.68, -0.66, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1)},
	{"Cordons", "rouge", "Bloc", Vector3.new(0.06, 0.3413, 0.05), CFrame.new(0.69, 0.81, -0.585, -0.8897, 0.4497, 0.0787, 0.4084, 0.7067, 0.5777, 0.2042, 0.5461, -0.8124)},
	{"Watagami", "laque", "Bloc", Vector3.new(0.5, 0.08, 1.12), CFrame.new(0.86, 0.85, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Watagami", "or", "Bloc", Vector3.new(0.52, 0.06, 0.06), CFrame.new(0.86, 0.87, -0.56, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Cordons", "or", "Bloc", Vector3.new(0.11, 0.11, 0.04), CFrame.new(-0.62, 0.68, -0.66, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1)},
	{"Cordons", "rouge", "Bloc", Vector3.new(0.06, 0.3413, 0.05), CFrame.new(-0.69, 0.81, -0.585, -0.8897, -0.4497, -0.0787, -0.4084, 0.7067, 0.5777, -0.2042, 0.5461, -0.8124)},
	{"Watagami", "laque", "Bloc", Vector3.new(0.5, 0.08, 1.12), CFrame.new(-0.86, 0.85, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Watagami", "or", "Bloc", Vector3.new(0.52, 0.06, 0.06), CFrame.new(-0.86, 0.87, -0.56, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Col", "laque2", "Bloc", Vector3.new(1.52, 0.14, 0.1), CFrame.new(0, 0.88, -0.68, 1, 0, 0, 0, 0.9659, -0.2588, 0, 0.2588, 0.9659)},
	{"Col", "laque2", "Bloc", Vector3.new(1.52, 0.14, 0.1), CFrame.new(0, 0.88, 0.68, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Col", "laque2", "Bloc", Vector3.new(0.1, 0.14, 1.36), CFrame.new(0.74, 0.88, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659, 0, 0, 0, 1)},
	{"Col", "laque2", "Bloc", Vector3.new(0.1, 0.14, 1.36), CFrame.new(-0.74, 0.88, 0, 0.9659, -0.2588, 0, 0.2588, 0.9659, 0, 0, 0, 1)},
	{"Col", "or", "Bloc", Vector3.new(1.54, 0.04, 0.12), CFrame.new(0, 0.945, -0.7, 1, 0, 0, 0, 0.9659, -0.2588, 0, 0.2588, 0.9659)},
	{"Sode", "orSombre", "Bloc", Vector3.new(0.86, 0.1, 1.42), CFrame.new(1.81, 0.95, 0, 0.9945, 0.1045, 0, -0.1045, 0.9945, 0, 0, 0, 1)},
	{"Sode", "or3", "Bloc", Vector3.new(0.88, 0.07, 0.07), CFrame.new(1.81, 0.96, -0.72, 0.9945, 0.1045, 0, -0.1045, 0.9945, 0, 0, 0, 1)},
	{"Sode", "or3", "Bloc", Vector3.new(0.88, 0.07, 0.07), CFrame.new(1.81, 0.96, 0.72, 0.9945, 0.1045, 0, -0.1045, 0.9945, 0, 0, 0, 1)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(1.9, 1.005, -0.4, -0.9945, 0, 0.1045, 0.1045, 0, 0.9945, 0, 1, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(1.9, 1.005, -0.4, -0.7032, 0.7032, 0.1045, 0.0739, -0.0739, 0.9945, 0.7071, 0.7071, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(1.9, 1.005, 0.4, -0.9945, 0, 0.1045, 0.1045, 0, 0.9945, 0, 1, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(1.9, 1.005, 0.4, -0.7032, 0.7032, 0.1045, 0.0739, -0.0739, 0.9945, 0.7071, 0.7071, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.1812, 0.751, 0.46, 0, -0.0872, 0.9962, 0, 0.9962, 0.0872, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.1838, 0.7512, 0, 0, -0.0872, 0.9962, 0, 0.9962, 0.0872, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.1731, 0.7503, -0.46, 0, -0.0872, 0.9962, 0, 0.9962, 0.0872, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(2.1942, 0.6116, 0, 0, -0.0872, 0.9962, 0, 0.9962, 0.0872, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.18, 0.7509, -0.23, 0, -0.0872, 0.9962, 0, 0.9962, 0.0872, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.18, 0.7509, 0.23, 0, -0.0872, 0.9962, 0, 0.9962, 0.0872, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.2069, 0.4782, 0.46, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.2063, 0.4781, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.2277, 0.4811, -0.46, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(2.2514, 0.343, 0, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.2299, 0.4814, -0.23, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.2299, 0.4814, 0.23, 0, -0.1392, 0.9903, 0, 0.9903, 0.1392, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.2556, 0.2072, 0.46, 0, -0.1908, 0.9816, 0, 0.9816, 0.1908, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.262, 0.2084, 0, 0, -0.1908, 0.9816, 0, 0.9816, 0.1908, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.2566, 0.2074, -0.46, 0, -0.1908, 0.9816, 0, 0.9816, 0.1908, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(2.3085, 0.0749, 0, 0, -0.1908, 0.9816, 0, 0.9816, 0.1908, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.2798, 0.2119, -0.23, 0, -0.1908, 0.9816, 0, 0.9816, 0.1908, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.2798, 0.2119, 0.23, 0, -0.1908, 0.9816, 0, 0.9816, 0.1908, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.3142, -0.0614, 0.46, 0, -0.2419, 0.9703, 0, 0.9703, 0.2419, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.3314, -0.0572, 0, 0, -0.2419, 0.9703, 0, 0.9703, 0.2419, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(2.3171, -0.0607, -0.46, 0, -0.2419, 0.9703, 0, 0.9703, 0.2419, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(2.3655, -0.1929, 0, 0, -0.2419, 0.9703, 0, 0.9703, 0.2419, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.3297, -0.0576, -0.23, 0, -0.2419, 0.9703, 0, 0.9703, 0.2419, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(2.3297, -0.0576, 0.23, 0, -0.2419, 0.9703, 0, 0.9703, 0.2419, -1, 0, 0)},
	{"Sode", "orSombre", "Bloc", Vector3.new(0.86, 0.1, 1.42), CFrame.new(-1.81, 0.95, 0, 0.9945, -0.1045, 0, 0.1045, 0.9945, 0, 0, 0, 1)},
	{"Sode", "or3", "Bloc", Vector3.new(0.88, 0.07, 0.07), CFrame.new(-1.81, 0.96, -0.72, 0.9945, -0.1045, 0, 0.1045, 0.9945, 0, 0, 0, 1)},
	{"Sode", "or3", "Bloc", Vector3.new(0.88, 0.07, 0.07), CFrame.new(-1.81, 0.96, 0.72, 0.9945, -0.1045, 0, 0.1045, 0.9945, 0, 0, 0, 1)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(-1.9, 1.005, -0.4, -0.9945, 0, -0.1045, -0.1045, 0, 0.9945, 0, 1, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(-1.9, 1.005, -0.4, -0.7032, 0.7032, -0.1045, -0.0739, 0.0739, 0.9945, 0.7071, 0.7071, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(-1.9, 1.005, 0.4, -0.9945, 0, -0.1045, -0.1045, 0, 0.9945, 0, 1, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(-1.9, 1.005, 0.4, -0.7032, 0.7032, -0.1045, -0.0739, 0.0739, 0.9945, 0.7071, 0.7071, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.1756, 0.7505, 0.46, 0, 0.0872, 0.9962, 0, 0.9962, -0.0872, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.1618, 0.7493, 0, 0, 0.0872, 0.9962, 0, 0.9962, -0.0872, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.1705, 0.75, -0.46, 0, 0.0872, 0.9962, 0, 0.9962, -0.0872, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(-2.1942, 0.6116, 0, 0, 0.0872, 0.9962, 0, 0.9962, -0.0872, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.18, 0.7509, -0.23, 0, 0.0872, 0.9962, 0, 0.9962, -0.0872, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.18, 0.7509, 0.23, 0, 0.0872, 0.9962, 0, 0.9962, -0.0872, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.2078, 0.4783, 0.46, 0, 0.1392, 0.9903, 0, 0.9903, -0.1392, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.228, 0.4811, 0, 0, 0.1392, 0.9903, 0, 0.9903, -0.1392, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.2138, 0.4791, -0.46, 0, 0.1392, 0.9903, 0, 0.9903, -0.1392, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(-2.2514, 0.343, 0, 0, 0.1392, 0.9903, 0, 0.9903, -0.1392, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.2299, 0.4814, -0.23, 0, 0.1392, 0.9903, 0, 0.9903, -0.1392, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.2299, 0.4814, 0.23, 0, 0.1392, 0.9903, 0, 0.9903, -0.1392, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.268, 0.2096, 0.46, 0, 0.1908, 0.9816, 0, 0.9816, -0.1908, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.2725, 0.2105, 0, 0, 0.1908, 0.9816, 0, 0.9816, -0.1908, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.2621, 0.2085, -0.46, 0, 0.1908, 0.9816, 0, 0.9816, -0.1908, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(-2.3085, 0.0749, 0, 0, 0.1908, 0.9816, 0, 0.9816, -0.1908, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.2798, 0.2119, -0.23, 0, 0.1908, 0.9816, 0, 0.9816, -0.1908, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.2798, 0.2119, 0.23, 0, 0.1908, 0.9816, 0, 0.9816, -0.1908, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.3125, -0.0619, 0.46, 0, 0.2419, 0.9703, 0, 0.9703, -0.2419, -1, 0, 0)},
	{"Sode", "laque2", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.3119, -0.062, 0, 0, 0.2419, 0.9703, 0, 0.9703, -0.2419, -1, 0, 0)},
	{"Sode", "laque", "Bloc", Vector3.new(0.4278, 0.3069, 0.1), CFrame.new(-2.3315, -0.0571, -0.46, 0, 0.2419, 0.9703, 0, 0.9703, -0.2419, -1, 0, 0)},
	{"Liseré", "or", "Bloc", Vector3.new(1.42, 0.05, 0.13), CFrame.new(-2.3655, -0.1929, 0, 0, 0.2419, 0.9703, 0, 0.9703, -0.2419, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.3297, -0.0576, -0.23, 0, 0.2419, 0.9703, 0, 0.9703, -0.2419, -1, 0, 0)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.045, 0.24, 0.12), CFrame.new(-2.3297, -0.0576, 0.23, 0, 0.2419, 0.9703, 0, 0.9703, -0.2419, -1, 0, 0)},
	{"Ceinture", "creme", "Bloc", Vector3.new(2.18, 0.22, 1.24), CFrame.new(0, -0.68, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Ceinture", "creme2", "Bloc", Vector3.new(2.2, 0.04, 1.26), CFrame.new(0, -0.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)},
	{"Noeud", "creme2", "Bloc", Vector3.new(0.18, 0.2, 0.14), CFrame.new(-0.5, -0.68, -0.68, 0.7071, -0.7071, 0, 0.7071, 0.7071, 0, 0, 0, 1)},
	{"Noeud", "creme", "Bloc", Vector3.new(0.32, 0.14, 0.08), CFrame.new(-0.68, -0.64, -0.68, 0.9272, -0.3746, 0, 0.3746, 0.9272, 0, 0, 0, 1)},
	{"Noeud", "creme", "Bloc", Vector3.new(0.32, 0.14, 0.08), CFrame.new(-0.32, -0.64, -0.68, 0.9272, 0.3746, 0, -0.3746, 0.9272, 0, 0, 0, 1)},
	{"Noeud", "creme2", "Bloc", Vector3.new(0.12, 0.42, 0.06), CFrame.new(-0.58, -0.93, -0.8, 0.9781, -0.2079, 0, 0.2079, 0.9781, 0, 0, 0, 1)},
	{"Noeud", "creme", "Bloc", Vector3.new(0.12, 0.36, 0.06), CFrame.new(-0.42, -0.9, -0.8, 0.9703, 0.2419, 0, -0.2419, 0.9703, 0, 0, 0, 1)},
	{"Pompon", "or", "Bloc", Vector3.new(0.12, 0.12, 0.05), CFrame.new(0.78, -0.72, -0.64, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1)},
	{"Pompon", "rouge", "Bloc", Vector3.new(0.06, 0.433, 0.05), CFrame.new(0.84, -0.91, -0.77, 0.943, 0.2978, -0.1487, 0.3328, -0.8437, 0.4212, 0, -0.4467, -0.8947)},
	{"Pompon", "rouge", "Bloc", Vector3.new(0.15, 0.13, 0.15), CFrame.new(0.91, -1.13, -0.87, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071)},
	{"Pompon", "rouge2", "Coin", Vector3.new(0.16, 0.28, 0.07), CFrame.new(0.91, -1.32, -0.835, 1, 0, 0, 0, -1, 0, 0, 0, -1)},
	{"Pompon", "rouge2", "Coin", Vector3.new(0.16, 0.28, 0.07), CFrame.new(0.91, -1.32, -0.905, -1, 0, 0, 0, -1, 0, 0, 0, 1)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(0.52, -0.931, -0.5933, -1, 0, 0, 0, 0.9877, 0.1564, 0, 0.1564, -0.9877)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(0.52, -1.048, -0.6219, -1, 0, 0, 0, 0.9877, 0.1564, 0, 0.1564, -0.9877)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(0.52, -0.9217, -0.6526, -1, 0, 0, 0, 0.9877, 0.1564, 0, 0.1564, -0.9877)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(0.52, -1.183, -0.6392, -1, 0, 0, 0, 0.9659, 0.2588, 0, 0.2588, -0.9659)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(0.52, -1.2963, -0.6799, -1, 0, 0, 0, 0.9659, 0.2588, 0, 0.2588, -0.9659)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(0.52, -1.1675, -0.6972, -1, 0, 0, 0, 0.9659, 0.2588, 0, 0.2588, -0.9659)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(0.52, -1.4333, -0.6853, -1, 0, 0, 0, 0.9336, 0.3584, 0, 0.3584, -0.9336)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(0.52, -1.5417, -0.7376, -1, 0, 0, 0, 0.9336, 0.3584, 0, 0.3584, -0.9336)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(0.52, -1.4118, -0.7413, -1, 0, 0, 0, 0.9336, 0.3584, 0, 0.3584, -0.9336)},
	{"Kusazuri", "laque", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(-0.52, -0.931, -0.5933, -1, 0, 0, 0, 0.9877, 0.1564, 0, 0.1564, -0.9877)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(-0.52, -1.048, -0.6219, -1, 0, 0, 0, 0.9877, 0.1564, 0, 0.1564, -0.9877)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(-0.52, -0.9217, -0.6526, -1, 0, 0, 0, 0.9877, 0.1564, 0, 0.1564, -0.9877)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(-0.52, -1.183, -0.6392, -1, 0, 0, 0, 0.9659, 0.2588, 0, 0.2588, -0.9659)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(-0.52, -1.2963, -0.6799, -1, 0, 0, 0, 0.9659, 0.2588, 0, 0.2588, -0.9659)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(-0.52, -1.1675, -0.6972, -1, 0, 0, 0, 0.9659, 0.2588, 0, 0.2588, -0.9659)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(-0.52, -1.4333, -0.6853, -1, 0, 0, 0, 0.9336, 0.3584, 0, 0.3584, -0.9336)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(-0.52, -1.5417, -0.7376, -1, 0, 0, 0, 0.9336, 0.3584, 0, 0.3584, -0.9336)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(-0.52, -1.4118, -0.7413, -1, 0, 0, 0, 0.9336, 0.3584, 0, 0.3584, -0.9336)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(0.52, -0.931, 0.5933, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(0.52, -1.048, 0.6219, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(0.52, -0.9217, 0.6526, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(0.52, -1.183, 0.6392, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(0.52, -1.2963, 0.6799, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(0.52, -1.1675, 0.6972, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Kusazuri", "laque", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(0.52, -1.4333, 0.6853, 1, 0, 0, 0, 0.9336, 0.3584, 0, -0.3584, 0.9336)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(0.52, -1.5417, 0.7376, 1, 0, 0, 0, 0.9336, 0.3584, 0, -0.3584, 0.9336)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(0.52, -1.4118, 0.7413, 1, 0, 0, 0, 0.9336, 0.3584, 0, -0.3584, 0.9336)},
	{"Kusazuri", "laque", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(-0.52, -0.931, 0.5933, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(-0.52, -1.048, 0.6219, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(-0.52, -0.9217, 0.6526, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877)},
	{"Kusazuri", "laque2", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(-0.52, -1.183, 0.6392, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(-0.52, -1.2963, 0.6799, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(-0.52, -1.1675, 0.6972, 1, 0, 0, 0, 0.9659, 0.2588, 0, -0.2588, 0.9659)},
	{"Kusazuri", "laque", "Bloc", Vector3.new(0.98, 0.29, 0.1), CFrame.new(-0.52, -1.4333, 0.6853, 1, 0, 0, 0, 0.9336, 0.3584, 0, -0.3584, 0.9336)},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.045, 0.12), CFrame.new(-0.52, -1.5417, 0.7376, 1, 0, 0, 0, 0.9336, 0.3584, 0, -0.3584, 0.9336)},
	{"Lacets", "rouge", "Bloc", Vector3.new(0.05, 0.17, 0.03), CFrame.new(-0.52, -1.4118, 0.7413, 1, 0, 0, 0, 0.9336, 0.3584, 0, -0.3584, 0.9336)},
	{"Agemaki", "or", "Bloc", Vector3.new(0.12, 0.12, 0.05), CFrame.new(0, 0.3, 0.69, 0.7071, -0.7071, 0, 0.7071, 0.7071, 0, 0, 0, 1)},
	{"Agemaki", "rouge", "Bloc", Vector3.new(0.14, 0.14, 0.08), CFrame.new(0, 0.2, 0.7, 0.7071, -0.7071, 0, 0.7071, 0.7071, 0, 0, 0, 1)},
	{"Agemaki", "rouge", "Bloc", Vector3.new(0.34, 0.12, 0.05), CFrame.new(0.2, 0.28, 0.71, 0.8829, -0.4695, 0, 0.4695, 0.8829, 0, 0, 0, 1)},
	{"Agemaki", "rouge2", "Bloc", Vector3.new(0.08, 0.5, 0.05), CFrame.new(0.13, -0.06, 0.71, 0.9703, -0.2419, 0, 0.2419, 0.9703, 0, 0, 0, 1)},
	{"Agemaki", "rouge", "Bloc", Vector3.new(0.34, 0.12, 0.05), CFrame.new(-0.2, 0.28, 0.71, 0.8829, 0.4695, 0, -0.4695, 0.8829, 0, 0, 0, 1)},
	{"Agemaki", "rouge2", "Bloc", Vector3.new(0.08, 0.5, 0.05), CFrame.new(-0.13, -0.06, 0.71, 0.9703, 0.2419, 0, -0.2419, 0.9703, 0, 0, 0, 1)},
}

local function materiau(nom: string): Enum.Material
	local ok, m = pcall(function()
		return (Enum.Material :: any)[nom]
	end)
	return if ok and typeof(m) == "EnumItem" then m else Enum.Material.SmoothPlastic
end

local function particules(parent: BasePart)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Scintillement"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 236, 180), Color3.fromRGB(255, 170, 60))
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 2
	e.Lifetime = NumberRange.new(0.8, 1.5)
	e.Speed = NumberRange.new(0.05, 0.2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 0.2, 0)
	e.Drag = 0.6
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.07),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Parent = parent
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
	modele.Name = "PlastronSamourai"
	modele:SetAttribute("NomAffiche", "Plastron du Samouraï")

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
			l.Color = Color3.fromRGB(255, 168, 70)
			l.Range = 6
			l.Brightness = 0.9
			l.Shadows = false
			l.Parent = p
			particules(p)
		end
		p.Parent = modele
		souder(racine, p)
	end
	return modele
end

return {
	Nom = "Plastron du Samouraï",
	Format = "Code",
	Taille = Vector3.new(4.8693, 2.6312, 1.7778),
	Centre = Vector3.new(0, -0.271, -0.0872), -- centre de la boîte englobante dans le repère de Racine
	construire = construire,
}
