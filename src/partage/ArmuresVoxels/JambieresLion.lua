-- Généré par blender/armes/panoplie_lion.py (131 Parts en jeu, Racine et Centres comprises). Ne pas modifier à la main.
-- Jambières du Général-lion : Armure du Général-lion (pack payant).
-- Format = "Code" : Parts Roblox construites par construire() (Part bloc + WedgePart), aucun asset importé,
-- donc visible par tous. Aperçu : previews/armes/panoplies/Lion/Jambieres.png
-- Repère : Racine = entre les jambes, au genou (hanches y = +1, chevilles y = -1) ; JambeG x = -0.5, JambeD x = +0.5. Devant = -Z, haut = +Y, droite = +X, unités = studs.

-- clé -> {matériau, r, g, b, reflectance}
local COULEURS = {
	["or"] = {"Metal", 214, 160, 52, 0.16},
	["or2"] = {"Metal", 176, 124, 38, 0.12},
	["or3"] = {"Metal", 246, 206, 108, 0.22},
	["bronze"] = {"Metal", 118, 76, 32, 0.08},
	["bronze2"] = {"Metal", 70, 44, 20, 0.05},
	["rouge"] = {"SmoothPlastic", 168, 26, 26, 0},
	["rouge2"] = {"SmoothPlastic", 124, 16, 22, 0},
	["gueule"] = {"SmoothPlastic", 52, 10, 12, 0},
	["ivoire"] = {"SmoothPlastic", 238, 228, 200, 0.05},
	["fourrure"] = {"Fabric", 232, 216, 182, 0},
	["fourrure2"] = {"Fabric", 200, 180, 140, 0},
	["cuir2"] = {"Fabric", 36, 24, 18, 0},
	["rubis"] = {"SmoothPlastic", 196, 14, 28, 0.3},
	["rubis2"] = {"SmoothPlastic", 236, 58, 62, 0.3},
	["ambre"] = {"Neon", 255, 168, 44, 0},
}

-- {nom, clé, forme ("Bloc" | "Coin" = WedgePart), taille, CFrame (repère de Racine), groupe, marque}
local PIECES = {
	{"Dessous", "cuir2", "Bloc", Vector3.new(1, 1.86, 1), CFrame.new(0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Cuissard", "or2", "Bloc", Vector3.new(0.94, 0.78, 0.12), CFrame.new(0.5, 0.54, -0.58, 0.9999, -0.0127, -0.0088, 0.0121, 0.9981, -0.0597, 0.0096, 0.0595, 0.9982), "JambeD"},
	{"Cuissard", "or", "Bloc", Vector3.new(0.62, 0.6, 0.08), CFrame.new(0.5, 0.53, -0.655, 1, 0, 0, 0, 0.9976, -0.0698, 0, 0.0698, 0.9976), "JambeD"},
	{"Cuissard", "or3", "Bloc", Vector3.new(1, 0.1, 0.18), CFrame.new(0.5, 0.94, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(0.6, 0.69, -0.71, 0.669, -0.7433, 0, -0.7433, -0.669, 0, 0, 0, -1), "JambeD"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(0.4, 0.69, -0.71, 0.669, 0.7433, 0, 0.7433, -0.669, 0, 0, 0, -1), "JambeD"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(0.6, 0.51, -0.71, 0.669, -0.7433, 0, -0.7433, -0.669, 0, 0, 0, -1), "JambeD"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(0.4, 0.51, -0.71, 0.669, 0.7433, 0, 0.7433, -0.669, 0, 0, 0, -1), "JambeD"},
	{"Cuissard", "or2", "Bloc", Vector3.new(0.92, 0.78, 0.12), CFrame.new(1.05, 0.54, 0, 0.0021, -0.0148, 0.9999, 0.0118, 0.9998, 0.0147, -0.9999, 0.0117, 0.0022), "JambeD"},
	{"Gemme", "or3", "Bloc", Vector3.new(0.22, 0.22, 0.066), CFrame.new(1.11, 0.56, -0.05, 0, 0, 1, 0.7071, 0.7071, 0, -0.7071, 0.7071, 0), "JambeD"},
	{"Gemme", "rubis", "Bloc", Vector3.new(0.1496, 0.1496, 0.066), CFrame.new(1.143, 0.56, -0.05, 0, 0, 1, 0.7071, 0.7071, 0, -0.7071, 0.7071, 0), "JambeD"},
	{"Gemme", "rubis2", "Bloc", Vector3.new(0.055, 0.055, 0.0264), CFrame.new(1.176, 0.582, -0.05, 0, 0, 1, 0.7071, 0.7071, 0, -0.7071, 0.7071, 0), "JambeD"},
	{"Cuissard", "or2", "Bloc", Vector3.new(0.92, 0.7, 0.1), CFrame.new(0.5, 0.56, 0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "or2", "Bloc", Vector3.new(0.72, 0.5, 0.14), CFrame.new(0.5, 0.02, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.5, 0.3025, -0.7095, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.5718, 0.2373, -0.7305, -0.4226, 0.9063, 0, 0.9063, 0.4226, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.6687, 0.2411, -0.7095, -0.0872, 0.9962, 0, 0.9962, 0.0872, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.6819, 0.145, -0.7305, 0.2588, 0.9659, 0, 0.9659, -0.2588, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.7585, 0.0856, -0.7095, 0.5736, 0.8192, 0, 0.8192, -0.5736, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.7068, 0.0035, -0.7305, 0.8192, 0.5736, 0, 0.5736, -0.8192, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.7273, -0.0912, -0.7095, 0.9659, 0.2588, 0, 0.2588, -0.9659, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.635, -0.1209, -0.7305, 0.9962, -0.0872, 0, -0.0872, -0.9962, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.5898, -0.2067, -0.7095, 0.9063, -0.4226, 0, -0.4226, -0.9063, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.5, -0.17, -0.7305, 0.7071, -0.7071, 0, -0.7071, -0.7071, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.4102, -0.2067, -0.7095, 0.4226, -0.9063, 0, -0.9063, -0.4226, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.365, -0.1209, -0.7305, 0.0872, -0.9962, 0, -0.9962, -0.0872, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.2727, -0.0912, -0.7095, -0.2588, -0.9659, 0, -0.9659, 0.2588, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.2932, 0.0035, -0.7305, -0.5736, -0.8192, 0, -0.8192, 0.5736, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.2415, 0.0856, -0.7095, -0.8192, -0.5736, 0, -0.5736, 0.8192, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.3181, 0.145, -0.7305, -0.9659, -0.2588, 0, -0.2588, 0.9659, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(0.3313, 0.2411, -0.7095, -0.9962, 0.0872, 0, 0.0872, 0.9962, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(0.4282, 0.2373, -0.7305, -0.9063, 0.4226, 0, 0.4226, 0.9063, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or", "Bloc", Vector3.new(0.315, 0.294, 0.105), CFrame.new(0.5, 0.04, -0.7515, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or2", "Bloc", Vector3.new(0.3255, 0.3255, 0.084), CFrame.new(0.5, 0.0295, -0.72, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0525, 0.1991, 0.0525), CFrame.new(0.4108, 0.1187, -0.804, -0.359, -0.9309, -0.0668, -0.9333, 0.3581, 0.0257, 0, 0.0716, -0.9974), "JambeD"},
	{"TeteLion", "ambre", "Bloc", Vector3.new(0.0787, 0.0367, 0.0315), CFrame.new(0.416, 0.0715, -0.8092, -0.9703, -0.2419, 0, -0.2419, 0.9703, 0, 0, 0, -1), "JambeD", "lumiere"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0945, 0.0735, 0.0735), CFrame.new(0.4423, -0.0492, -0.8565, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "ivoire", "Bloc", Vector3.new(0.0315, 0.0735, 0.0315), CFrame.new(0.4527, -0.107, -0.846, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or2", "Bloc", Vector3.new(0.0945, 0.0945, 0.063), CFrame.new(0.3635, 0.187, -0.741, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0525, 0.1991, 0.0525), CFrame.new(0.5893, 0.1187, -0.804, -0.359, 0.9309, 0.0668, 0.9333, 0.3581, 0.0257, 0, 0.0716, -0.9974), "JambeD"},
	{"TeteLion", "ambre", "Bloc", Vector3.new(0.0787, 0.0367, 0.0315), CFrame.new(0.584, 0.0715, -0.8092, -0.9703, 0.2419, 0, 0.2419, 0.9703, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0945, 0.0735, 0.0735), CFrame.new(0.5577, -0.0492, -0.8565, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "ivoire", "Bloc", Vector3.new(0.0315, 0.0735, 0.0315), CFrame.new(0.5472, -0.107, -0.846, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or2", "Bloc", Vector3.new(0.0945, 0.0945, 0.063), CFrame.new(0.6365, 0.187, -0.741, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "or", "Bloc", Vector3.new(0.1575, 0.168, 0.105), CFrame.new(0.5, -0.0125, -0.825, -1, 0, 0, 0, 0.9848, 0.1736, 0, 0.1736, -0.9848), "JambeD"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0735, 0.147, 0.0525), CFrame.new(0.5, 0.0715, -0.846, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "bronze2", "Bloc", Vector3.new(0.1155, 0.0578, 0.0525), CFrame.new(0.5, 0.0295, -0.888, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"TeteLion", "gueule", "Bloc", Vector3.new(0.1575, 0.0525, 0.0525), CFrame.new(0.5, -0.107, -0.8145, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"Genouillere", "or2", "Bloc", Vector3.new(0.14, 0.42, 0.56), CFrame.new(1.06, 0.02, -0.26, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "or3", "Coin", Vector3.new(0.06, 0.3, 0.11), CFrame.new(1.2229, 0.146, -0.295, 0.5735, 0.8192, 0, -0.8192, 0.5735, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "or3", "Coin", Vector3.new(0.06, 0.3, 0.11), CFrame.new(1.2229, 0.146, -0.185, -0.5735, 0.8192, 0, 0.8192, 0.5735, 0, 0, 0, -1), "JambeD"},
	{"Greve", "or", "Bloc", Vector3.new(0.92, 0.64, 0.12), CFrame.new(0.5, -0.42, -0.58, 0.9999, 0.0116, 0.0092, -0.0122, 0.9975, 0.0693, -0.0084, -0.0694, 0.9976), "JambeD"},
	{"Greve", "or3", "Bloc", Vector3.new(0.12, 0.58, 0.12), CFrame.new(0.5, -0.42, -0.645, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), "JambeD"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.04, 0.4006, 0.04), CFrame.new(0.7, -0.35, -0.7, 0.8321, 0.5547, 0, 0.5547, -0.8321, 0, 0, 0, -1), "JambeD"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.04, 0.4006, 0.04), CFrame.new(0.3, -0.35, -0.7, 0.8321, -0.5547, 0, -0.5547, -0.8321, 0, 0, 0, -1), "JambeD"},
	{"Greve", "or2", "Bloc", Vector3.new(0.94, 0.64, 0.12), CFrame.new(1.05, -0.42, 0, -0.0123, 0.0096, 0.9999, 0.0025, 1, -0.0095, -0.9999, 0.0024, -0.0123), "JambeD"},
	{"Mollet", "or2", "Bloc", Vector3.new(0.92, 0.6, 0.12), CFrame.new(0.5, -0.42, 0.58, 0.9998, -0.0105, -0.0165, 0.0096, 0.9985, -0.0544, 0.017, 0.0542, 0.9984), "JambeD"},
	{"Fourrure", "fourrure", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(0.5, -0.78, -0.6, -0.9854, -0.0687, -0.1556, -0.0585, 0.9959, -0.069, 0.1597, -0.0589, -0.9854), "JambeD"},
	{"Fourrure", "fourrure", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(0.88, -0.78, -0.46, -0.7768, 0.0755, 0.6252, 0.1266, 0.9912, 0.0376, -0.6169, 0.1083, -0.7796), "JambeD"},
	{"Fourrure", "fourrure", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(1.1, -0.78, -0.04, -0.0349, 0.0118, 0.9993, 0.0611, 0.9981, -0.0096, -0.9975, 0.0608, -0.0355), "JambeD"},
	{"Fourrure", "fourrure2", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(0.92, -0.78, 0.42, 0.7291, -0.0207, 0.6841, -0.0725, 0.9916, 0.1073, -0.6806, -0.1278, 0.7214), "JambeD"},
	{"Fourrure", "fourrure2", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(0.52, -0.78, 0.6, 0.989, 0.1414, -0.0441, -0.1383, 0.9881, 0.0673, 0.0531, -0.0604, 0.9968), "JambeD"},
	{"Botte", "or2", "Bloc", Vector3.new(1.02, 0.16, 1.14), CFrame.new(0.51, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Botte", "or", "Bloc", Vector3.new(0.9, 0.13, 0.18), CFrame.new(0.5, -0.93, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Dessous", "cuir2", "Bloc", Vector3.new(1, 1.86, 1), CFrame.new(-0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Cuissard", "or2", "Bloc", Vector3.new(0.94, 0.78, 0.12), CFrame.new(-0.5, 0.54, -0.58, 0.9999, 0.0127, 0.0088, -0.0121, 0.9981, -0.0597, -0.0096, 0.0595, 0.9982), "JambeG"},
	{"Cuissard", "or", "Bloc", Vector3.new(0.62, 0.6, 0.08), CFrame.new(-0.5, 0.53, -0.655, 1, 0, 0, 0, 0.9976, -0.0698, 0, 0.0698, 0.9976), "JambeG"},
	{"Cuissard", "or3", "Bloc", Vector3.new(1, 0.1, 0.18), CFrame.new(-0.5, 0.94, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(-0.6, 0.69, -0.71, 0.669, 0.7433, 0, 0.7433, -0.669, 0, 0, 0, -1), "JambeG"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(-0.4, 0.69, -0.71, 0.669, -0.7433, 0, -0.7433, -0.669, 0, 0, 0, -1), "JambeG"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(-0.6, 0.51, -0.71, 0.669, 0.7433, 0, 0.7433, -0.669, 0, 0, 0, -1), "JambeG"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.045, 0.3141, 0.04), CFrame.new(-0.4, 0.51, -0.71, 0.669, -0.7433, 0, -0.7433, -0.669, 0, 0, 0, -1), "JambeG"},
	{"Cuissard", "or2", "Bloc", Vector3.new(0.92, 0.78, 0.12), CFrame.new(-1.05, 0.54, 0, 0.0021, 0.0148, -0.9999, -0.0118, 0.9998, 0.0147, 0.9999, 0.0117, 0.0022), "JambeG"},
	{"Gemme", "or3", "Bloc", Vector3.new(0.22, 0.22, 0.066), CFrame.new(-1.11, 0.56, -0.05, 0, 0, -1, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0), "JambeG"},
	{"Gemme", "rubis", "Bloc", Vector3.new(0.1496, 0.1496, 0.066), CFrame.new(-1.143, 0.56, -0.05, 0, 0, -1, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0), "JambeG"},
	{"Gemme", "rubis2", "Bloc", Vector3.new(0.055, 0.055, 0.0264), CFrame.new(-1.176, 0.582, -0.05, 0, 0, -1, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0), "JambeG"},
	{"Cuissard", "or2", "Bloc", Vector3.new(0.92, 0.7, 0.1), CFrame.new(-0.5, 0.56, 0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "or2", "Bloc", Vector3.new(0.72, 0.5, 0.14), CFrame.new(-0.5, 0.02, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.5, 0.3025, -0.7095, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.5718, 0.2373, -0.7305, -0.4226, -0.9063, 0, -0.9063, 0.4226, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.6687, 0.2411, -0.7095, -0.0872, -0.9962, 0, -0.9962, 0.0872, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.6819, 0.145, -0.7305, 0.2588, -0.9659, 0, -0.9659, -0.2588, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.7585, 0.0856, -0.7095, 0.5736, -0.8192, 0, -0.8192, -0.5736, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.7068, 0.0035, -0.7305, 0.8192, -0.5736, 0, -0.5736, -0.8192, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.7273, -0.0912, -0.7095, 0.9659, -0.2588, 0, -0.2588, -0.9659, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.635, -0.1209, -0.7305, 0.9962, 0.0872, 0, 0.0872, -0.9962, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.5898, -0.2067, -0.7095, 0.9063, 0.4226, 0, 0.4226, -0.9063, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.5, -0.17, -0.7305, 0.7071, 0.7071, 0, 0.7071, -0.7071, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.4102, -0.2067, -0.7095, 0.4226, 0.9063, 0, 0.9063, -0.4226, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.365, -0.1209, -0.7305, 0.0872, 0.9962, 0, 0.9962, -0.0872, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.2727, -0.0912, -0.7095, -0.2588, 0.9659, 0, 0.9659, 0.2588, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.2932, 0.0035, -0.7305, -0.5736, 0.8192, 0, 0.8192, 0.5736, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge2", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.2415, 0.0856, -0.7095, -0.8192, 0.5736, 0, 0.5736, 0.8192, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.3181, 0.145, -0.7305, -0.9659, 0.2588, 0, 0.2588, 0.9659, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.21, 0.21, 0.0735), CFrame.new(-0.3313, 0.2411, -0.7095, -0.9962, -0.0872, 0, -0.0872, 0.9962, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "rouge", "Bloc", Vector3.new(0.1785, 0.1785, 0.0735), CFrame.new(-0.4282, 0.2373, -0.7305, -0.9063, -0.4226, 0, -0.4226, 0.9063, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or", "Bloc", Vector3.new(0.315, 0.294, 0.105), CFrame.new(-0.5, 0.04, -0.7515, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or2", "Bloc", Vector3.new(0.3255, 0.3255, 0.084), CFrame.new(-0.5, 0.0295, -0.72, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0525, 0.1991, 0.0525), CFrame.new(-0.4108, 0.1187, -0.804, -0.359, 0.9309, 0.0668, 0.9333, 0.3581, 0.0257, 0, 0.0716, -0.9974), "JambeG"},
	{"TeteLion", "ambre", "Bloc", Vector3.new(0.0787, 0.0367, 0.0315), CFrame.new(-0.416, 0.0715, -0.8092, -0.9703, 0.2419, 0, 0.2419, 0.9703, 0, 0, 0, -1), "JambeG", "lumiere"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0945, 0.0735, 0.0735), CFrame.new(-0.4423, -0.0492, -0.8565, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "ivoire", "Bloc", Vector3.new(0.0315, 0.0735, 0.0315), CFrame.new(-0.4527, -0.107, -0.846, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or2", "Bloc", Vector3.new(0.0945, 0.0945, 0.063), CFrame.new(-0.3635, 0.187, -0.741, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0525, 0.1991, 0.0525), CFrame.new(-0.5893, 0.1187, -0.804, -0.359, -0.9309, -0.0668, -0.9333, 0.3581, 0.0257, 0, 0.0716, -0.9974), "JambeG"},
	{"TeteLion", "ambre", "Bloc", Vector3.new(0.0787, 0.0367, 0.0315), CFrame.new(-0.584, 0.0715, -0.8092, -0.9703, -0.2419, 0, -0.2419, 0.9703, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0945, 0.0735, 0.0735), CFrame.new(-0.5577, -0.0492, -0.8565, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "ivoire", "Bloc", Vector3.new(0.0315, 0.0735, 0.0315), CFrame.new(-0.5472, -0.107, -0.846, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or2", "Bloc", Vector3.new(0.0945, 0.0945, 0.063), CFrame.new(-0.6365, 0.187, -0.741, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "or", "Bloc", Vector3.new(0.1575, 0.168, 0.105), CFrame.new(-0.5, -0.0125, -0.825, -1, 0, 0, 0, 0.9848, 0.1736, 0, 0.1736, -0.9848), "JambeG"},
	{"TeteLion", "or3", "Bloc", Vector3.new(0.0735, 0.147, 0.0525), CFrame.new(-0.5, 0.0715, -0.846, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "bronze2", "Bloc", Vector3.new(0.1155, 0.0578, 0.0525), CFrame.new(-0.5, 0.0295, -0.888, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"TeteLion", "gueule", "Bloc", Vector3.new(0.1575, 0.0525, 0.0525), CFrame.new(-0.5, -0.107, -0.8145, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"Genouillere", "or2", "Bloc", Vector3.new(0.14, 0.42, 0.56), CFrame.new(-1.06, 0.02, -0.26, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "or3", "Coin", Vector3.new(0.06, 0.3, 0.11), CFrame.new(-1.2229, 0.146, -0.295, 0.5735, -0.8192, 0, 0.8192, 0.5735, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "or3", "Coin", Vector3.new(0.06, 0.3, 0.11), CFrame.new(-1.2229, 0.146, -0.185, -0.5735, -0.8192, 0, -0.8192, 0.5735, 0, 0, 0, -1), "JambeG"},
	{"Greve", "or", "Bloc", Vector3.new(0.92, 0.64, 0.12), CFrame.new(-0.5, -0.42, -0.58, 0.9999, -0.0116, -0.0092, 0.0122, 0.9975, 0.0693, 0.0084, -0.0694, 0.9976), "JambeG"},
	{"Greve", "or3", "Bloc", Vector3.new(0.12, 0.58, 0.12), CFrame.new(-0.5, -0.42, -0.645, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), "JambeG"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.04, 0.4006, 0.04), CFrame.new(-0.7, -0.35, -0.7, 0.8321, -0.5547, 0, -0.5547, -0.8321, 0, 0, 0, -1), "JambeG"},
	{"Gravure", "bronze", "Bloc", Vector3.new(0.04, 0.4006, 0.04), CFrame.new(-0.3, -0.35, -0.7, 0.8321, 0.5547, 0, 0.5547, -0.8321, 0, 0, 0, -1), "JambeG"},
	{"Greve", "or2", "Bloc", Vector3.new(0.94, 0.64, 0.12), CFrame.new(-1.05, -0.42, 0, -0.0123, -0.0096, -0.9999, -0.0025, 1, -0.0095, 0.9999, 0.0024, -0.0123), "JambeG"},
	{"Mollet", "or2", "Bloc", Vector3.new(0.92, 0.6, 0.12), CFrame.new(-0.5, -0.42, 0.58, 0.9998, 0.0105, 0.0165, -0.0096, 0.9985, -0.0544, -0.017, 0.0542, 0.9984), "JambeG"},
	{"Fourrure", "fourrure", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(-0.5, -0.78, -0.6, -0.9854, 0.0687, 0.1556, 0.0585, 0.9959, -0.069, -0.1597, -0.0589, -0.9854), "JambeG"},
	{"Fourrure", "fourrure", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(-0.88, -0.78, -0.46, -0.7768, -0.0755, -0.6252, -0.1266, 0.9912, 0.0376, 0.6169, 0.1083, -0.7796), "JambeG"},
	{"Fourrure", "fourrure", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(-1.1, -0.78, -0.04, -0.0349, -0.0118, -0.9993, -0.0611, 0.9981, -0.0096, 0.9975, 0.0608, -0.0355), "JambeG"},
	{"Fourrure", "fourrure2", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(-0.92, -0.78, 0.42, 0.7291, 0.0207, -0.6841, 0.0725, 0.9916, 0.1073, 0.6806, -0.1278, 0.7214), "JambeG"},
	{"Fourrure", "fourrure2", "Bloc", Vector3.new(0.46, 0.24, 0.3), CFrame.new(-0.52, -0.78, 0.6, 0.989, -0.1414, 0.0441, 0.1383, 0.9881, 0.0673, -0.0531, -0.0604, 0.9968), "JambeG"},
	{"Botte", "or2", "Bloc", Vector3.new(1.02, 0.16, 1.14), CFrame.new(-0.51, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Botte", "or", "Bloc", Vector3.new(0.9, 0.13, 0.18), CFrame.new(-0.5, -0.93, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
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
	modele.Name = "JambieresLion"
	modele:SetAttribute("NomAffiche", "Jambières du Général-lion")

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
			l.Color = Color3.fromRGB(255, 178, 84)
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
	Nom = "Jambières du Général-lion",
	Format = "Code",
	Taille = Vector3.new(2.7259, 1.99, 1.6832),
	Centre = Vector3.new(0, -0.005, -0.0726), -- centre de la boîte englobante dans le repère de Racine
	Groupes = GROUPES,
	construire = construire,
}
