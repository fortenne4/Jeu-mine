-- Généré par blender/armes/armures_minerais.py (95 Parts en jeu, Racine et Centres comprises). Ne pas modifier à la main.
-- Jambières de saphir : assorti(es) au casque et à l'épée du même minerai.
-- Format = "Code" : Parts Roblox construites par construire() (Part bloc + WedgePart), aucun asset importé,
-- donc visible par tous. Aperçu : previews/armes/jambieres_minerais/JambieresSaphir.png
-- Repère : Racine = entre les jambes, au genou (hanches y = +1, chevilles y = -1) ; JambeG x = -0.5, JambeD x = +0.5. Devant = -Z, haut = +Y, droite = +X, unités = studs.

-- clé -> {matériau, r, g, b, reflectance}
local COULEURS = {
	["saphir"] = {"SmoothPlastic", 36, 56, 128, 0.15},
	["saphir2"] = {"SmoothPlastic", 26, 42, 102, 0.15},
	["saphir3"] = {"SmoothPlastic", 52, 82, 166, 0.18},
	["or"] = {"Metal", 206, 166, 78, 0.15},
	["gemme"] = {"Neon", 60, 130, 255, 0},
	["gemme2"] = {"Neon", 150, 190, 255, 0},
	["cuir"] = {"Fabric", 58, 50, 70, 0},
}

-- {nom, clé, forme ("Bloc" | "Coin" = WedgePart), taille, CFrame (repère de Racine), groupe, marque}
local PIECES = {
	{"Dessous", "cuir", "Bloc", Vector3.new(0.96, 1.86, 1), CFrame.new(0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Cuissard", "saphir2", "Bloc", Vector3.new(0.94, 0.78, 0.12), CFrame.new(0.5, 0.54, -0.58, 0.9999, 0.002, -0.0123, -0.0027, 0.9984, -0.0564, 0.0122, 0.0564, 0.9983), "JambeD"},
	{"Cuissard", "or", "Bloc", Vector3.new(1, 0.12, 0.18), CFrame.new(0.5, 0.94, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Cuissard", "saphir2", "Bloc", Vector3.new(0.92, 0.78, 0.12), CFrame.new(1.05, 0.54, 0, -0.0001, -0.0083, 1, 0.0093, 0.9999, 0.0083, -1, 0.0093, 0), "JambeD"},
	{"Genouillere", "or", "Bloc", Vector3.new(0.66, 0.42, 0.16), CFrame.new(0.5, 0.02, -0.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "saphir2", "Bloc", Vector3.new(0.14, 0.4, 0.56), CFrame.new(1.06, 0.02, -0.28, 1, 0.0034, 0.0079, -0.0035, 1, 0.0076, -0.0079, -0.0077, 0.9999), "JambeD"},
	{"Greve", "saphir", "Bloc", Vector3.new(0.92, 0.8, 0.12), CFrame.new(0.5, -0.5, -0.58, 1, -0.0077, -0.0038, 0.0078, 0.9992, 0.0383, 0.0035, -0.0383, 0.9993), "JambeD"},
	{"Greve", "or", "Bloc", Vector3.new(0.14, 0.72, 0.14), CFrame.new(0.5, -0.5, -0.645, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), "JambeD"},
	{"Greve", "saphir2", "Bloc", Vector3.new(0.94, 0.8, 0.12), CFrame.new(1.05, -0.5, 0, 0.0149, 0.0118, 0.9998, -0.0027, 0.9999, -0.0117, -0.9999, -0.0026, 0.0149), "JambeD"},
	{"Mollet", "saphir", "Bloc", Vector3.new(0.92, 0.74, 0.12), CFrame.new(0.5, -0.48, 0.58, 1, 0.0004, 0.0069, 0, 0.9982, -0.0604, -0.0069, 0.0604, 0.9982), "JambeD"},
	{"Cheville", "or", "Bloc", Vector3.new(1, 0.14, 1.14), CFrame.new(0.52, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(0.425, 0.1375, -0.705, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeD"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(0.575, 0.1375, -0.705, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeD"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(0.425, -0.0975, -0.705, 0, 0, 1, 0, -1, 0, 1, 0, 0), "JambeD"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(0.575, -0.0975, -0.705, 0, 0, -1, 0, -1, 0, -1, 0, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(0.5074, 0.1007, -0.7677, -0.4924, 0.7074, -0.507, 0.2897, -0.4161, -0.8619, -0.8207, -0.5713, 0), "JambeD", "lumiere"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(0.4574, 0.0157, -0.7677, 0.4924, 0.7074, 0.507, -0.2897, -0.4161, 0.8619, 0.8207, -0.5713, 0), "JambeD"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(0.4574, 0.0243, -0.7677, -0.4924, 0.7074, 0.507, -0.2897, 0.4161, -0.8619, -0.8207, -0.5713, 0), "JambeD"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(0.5074, -0.0607, -0.7677, 0.4924, 0.7074, -0.507, 0.2897, 0.4161, 0.8619, 0.8207, -0.5713, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(0.4926, -0.0607, -0.7677, 0.4924, -0.7074, 0.507, -0.2897, 0.4161, 0.8619, -0.8207, -0.5713, 0), "JambeD"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(0.5426, 0.0243, -0.7677, -0.4924, -0.7074, -0.507, 0.2897, 0.4161, -0.8619, 0.8207, -0.5713, 0), "JambeD"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(0.5426, 0.0157, -0.7677, 0.4924, -0.7074, -0.507, 0.2897, -0.4161, 0.8619, -0.8207, -0.5713, 0), "JambeD"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(0.4926, 0.1007, -0.7677, -0.4924, -0.7074, 0.507, -0.2897, -0.4161, -0.8619, 0.8207, -0.5713, 0), "JambeD"},
	{"Liseré", "or", "Bloc", Vector3.new(0.05, 0.89, 0.05), CFrame.new(0.5, 0.3, -0.64, 0, 1, 0, 1, 0, 0, 0, 0, -1), "JambeD"},
	{"Liseré", "or", "Bloc", Vector3.new(0.05, 0.89, 0.05), CFrame.new(0.5, -0.22, -0.64, 0, 1, 0, 1, 0, 0, 0, 0, -1), "JambeD"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(0.45, -0.4905, -0.605, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeD"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(0.55, -0.4905, -0.605, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeD"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(0.45, -0.6295, -0.605, 0, 0, 1, 0, -1, 0, 1, 0, 0), "JambeD"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(0.55, -0.6295, -0.605, 0, 0, -1, 0, -1, 0, -1, 0, 0), "JambeD"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(0.5073, -0.5151, -0.6589, -0.4841, 0.6609, -0.5735, 0.3388, -0.4627, -0.8192, -0.8068, -0.5909, 0), "JambeD", "lumiere"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(0.4723, -0.5651, -0.6589, 0.4841, 0.6609, 0.5735, -0.3388, -0.4627, 0.8192, 0.8068, -0.5909, 0), "JambeD"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(0.4723, -0.5549, -0.6589, -0.4841, 0.6609, 0.5735, -0.3388, 0.4627, -0.8192, -0.8068, -0.5909, 0), "JambeD"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(0.5073, -0.6049, -0.6589, 0.4841, 0.6609, -0.5735, 0.3388, 0.4627, 0.8192, 0.8068, -0.5909, 0), "JambeD"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(0.4927, -0.6049, -0.6589, 0.4841, -0.6609, 0.5735, -0.3388, 0.4627, 0.8192, -0.8068, -0.5909, 0), "JambeD"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(0.5277, -0.5549, -0.6589, -0.4841, -0.6609, -0.5735, 0.3388, 0.4627, -0.8192, 0.8068, -0.5909, 0), "JambeD"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(0.5277, -0.5651, -0.6589, 0.4841, -0.6609, -0.5735, 0.3388, -0.4627, 0.8192, -0.8068, -0.5909, 0), "JambeD"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(0.4927, -0.5151, -0.6589, -0.4841, -0.6609, 0.5735, -0.3388, -0.4627, -0.8192, 0.8068, -0.5909, 0), "JambeD"},
	{"Cristaux", "saphir3", "Bloc", Vector3.new(0.17, 0.209, 0.17), CFrame.new(1.1514, 0.6151, 0.0081, 0.6247, 0.7785, -0.0608, -0.7809, 0.6228, -0.0486, 0, 0.0778, 0.997), "JambeD"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(1.3192, 0.7066, -0.0198, -0.9059, -0.1149, -0.4076, 0.422, -0.3237, -0.8468, -0.0347, -0.9392, 0.3417), "JambeD"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(1.2766, 0.6181, 0.0159, 0.9059, -0.1149, 0.4076, -0.422, -0.3237, 0.8468, 0.0347, -0.9392, -0.3417), "JambeD"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(1.2712, 0.7654, -0.0107, -0.401, -0.8432, -0.3581, -0.3208, 0.4954, -0.8073, 0.8581, -0.2088, -0.4691), "JambeD"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(1.2338, 0.681, -0.0597, 0.401, -0.8432, 0.3581, 0.3208, 0.4954, 0.8073, -0.8581, -0.2088, 0.4691), "JambeD"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(1.1818, 0.7366, 0.0159, 0.2129, -0.341, 0.9156, -0.9765, -0.041, 0.2117, -0.0347, -0.9392, -0.3417), "JambeD"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(1.2775, 0.7587, -0.0198, -0.2129, -0.341, -0.9156, 0.9765, -0.041, -0.2117, 0.0347, -0.9392, 0.3417), "JambeD"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(1.3203, 0.6958, 0.0558, -0.2921, 0.2762, -0.9156, -0.2337, -0.949, -0.2117, -0.9274, 0.1521, 0.3417), "JambeD"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(1.2246, 0.6736, 0.0916, 0.2921, 0.2762, 0.9156, 0.2337, -0.949, 0.2117, 0.9274, 0.1521, -0.3417), "JambeD"},
	{"Dessous", "cuir", "Bloc", Vector3.new(0.96, 1.86, 1), CFrame.new(-0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Cuissard", "saphir2", "Bloc", Vector3.new(0.94, 0.78, 0.12), CFrame.new(-0.5, 0.54, -0.58, 0.9999, -0.002, 0.0123, 0.0027, 0.9984, -0.0564, -0.0122, 0.0564, 0.9983), "JambeG"},
	{"Cuissard", "or", "Bloc", Vector3.new(1, 0.12, 0.18), CFrame.new(-0.5, 0.94, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Cuissard", "saphir2", "Bloc", Vector3.new(0.92, 0.78, 0.12), CFrame.new(-1.05, 0.54, 0, -0.0001, 0.0083, -1, -0.0093, 0.9999, 0.0083, 1, 0.0093, 0), "JambeG"},
	{"Genouillere", "or", "Bloc", Vector3.new(0.66, 0.42, 0.16), CFrame.new(-0.5, 0.02, -0.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "saphir2", "Bloc", Vector3.new(0.14, 0.4, 0.56), CFrame.new(-1.06, 0.02, -0.28, 1, -0.0034, -0.0079, 0.0035, 1, 0.0076, 0.0079, -0.0077, 0.9999), "JambeG"},
	{"Greve", "saphir", "Bloc", Vector3.new(0.92, 0.8, 0.12), CFrame.new(-0.5, -0.5, -0.58, 1, 0.0077, 0.0038, -0.0078, 0.9992, 0.0383, -0.0035, -0.0383, 0.9993), "JambeG"},
	{"Greve", "or", "Bloc", Vector3.new(0.14, 0.72, 0.14), CFrame.new(-0.5, -0.5, -0.645, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), "JambeG"},
	{"Greve", "saphir2", "Bloc", Vector3.new(0.94, 0.8, 0.12), CFrame.new(-1.05, -0.5, 0, 0.0149, -0.0118, -0.9998, 0.0027, 0.9999, -0.0117, 0.9999, -0.0026, 0.0149), "JambeG"},
	{"Mollet", "saphir", "Bloc", Vector3.new(0.92, 0.74, 0.12), CFrame.new(-0.5, -0.48, 0.58, 1, -0.0004, -0.0069, 0, 0.9982, -0.0604, 0.0069, 0.0604, 0.9982), "JambeG"},
	{"Cheville", "or", "Bloc", Vector3.new(1, 0.14, 1.14), CFrame.new(-0.52, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(-0.425, 0.1375, -0.705, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeG"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(-0.575, 0.1375, -0.705, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeG"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(-0.425, -0.0975, -0.705, 0, 0, -1, 0, -1, 0, -1, 0, 0), "JambeG"},
	{"Genouillere", "or", "Coin", Vector3.new(0.07, 0.235, 0.15), CFrame.new(-0.575, -0.0975, -0.705, 0, 0, 1, 0, -1, 0, 1, 0, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(-0.5074, 0.1007, -0.7677, -0.4924, -0.7074, 0.507, -0.2897, -0.4161, -0.8619, 0.8207, -0.5713, 0), "JambeG", "lumiere"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(-0.4574, 0.0157, -0.7677, 0.4924, -0.7074, -0.507, 0.2897, -0.4161, 0.8619, -0.8207, -0.5713, 0), "JambeG"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(-0.4574, 0.0243, -0.7677, -0.4924, -0.7074, -0.507, 0.2897, 0.4161, -0.8619, 0.8207, -0.5713, 0), "JambeG"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(-0.5074, -0.0607, -0.7677, 0.4924, -0.7074, 0.507, -0.2897, 0.4161, 0.8619, -0.8207, -0.5713, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(-0.4926, -0.0607, -0.7677, 0.4924, 0.7074, -0.507, 0.2897, 0.4161, 0.8619, 0.8207, -0.5713, 0), "JambeG"},
	{"Genouillere", "gemme", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(-0.5426, 0.0243, -0.7677, -0.4924, 0.7074, 0.507, -0.2897, 0.4161, -0.8619, -0.8207, -0.5713, 0), "JambeG"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.0507), CFrame.new(-0.5426, 0.0157, -0.7677, 0.4924, 0.7074, 0.507, -0.2897, -0.4161, 0.8619, 0.8207, -0.5713, 0), "JambeG"},
	{"Genouillere", "gemme2", "Coin", Vector3.new(0.03, 0.105, 0.1465), CFrame.new(-0.4926, 0.1007, -0.7677, -0.4924, 0.7074, -0.507, 0.2897, -0.4161, -0.8619, -0.8207, -0.5713, 0), "JambeG"},
	{"Liseré", "or", "Bloc", Vector3.new(0.05, 0.89, 0.05), CFrame.new(-0.5, 0.3, -0.64, 0, -1, 0, -1, 0, 0, 0, 0, -1), "JambeG"},
	{"Liseré", "or", "Bloc", Vector3.new(0.05, 0.89, 0.05), CFrame.new(-0.5, -0.22, -0.64, 0, -1, 0, -1, 0, 0, 0, 0, -1), "JambeG"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(-0.45, -0.4905, -0.605, 0, 0, -1, 0, 1, 0, 1, 0, 0), "JambeG"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(-0.55, -0.4905, -0.605, 0, 0, 1, 0, 1, 0, -1, 0, 0), "JambeG"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(-0.45, -0.6295, -0.605, 0, 0, -1, 0, -1, 0, -1, 0, 0), "JambeG"},
	{"Gemmes", "or", "Coin", Vector3.new(0.07, 0.139, 0.1), CFrame.new(-0.55, -0.6295, -0.605, 0, 0, 1, 0, -1, 0, 1, 0, 0), "JambeG"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(-0.5073, -0.5151, -0.6589, -0.4841, -0.6609, 0.5735, -0.3388, -0.4627, -0.8192, 0.8068, -0.5909, 0), "JambeG", "lumiere"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(-0.4723, -0.5651, -0.6589, 0.4841, -0.6609, -0.5735, 0.3388, -0.4627, 0.8192, -0.8068, -0.5909, 0), "JambeG"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(-0.4723, -0.5549, -0.6589, -0.4841, -0.6609, -0.5735, 0.3388, 0.4627, -0.8192, 0.8068, -0.5909, 0), "JambeG"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(-0.5073, -0.6049, -0.6589, 0.4841, -0.6609, 0.5735, -0.3388, 0.4627, 0.8192, -0.8068, -0.5909, 0), "JambeG"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(-0.4927, -0.6049, -0.6589, 0.4841, 0.6609, -0.5735, 0.3388, 0.4627, 0.8192, 0.8068, -0.5909, 0), "JambeG"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(-0.5277, -0.5549, -0.6589, -0.4841, 0.6609, 0.5735, -0.3388, 0.4627, -0.8192, -0.8068, -0.5909, 0), "JambeG"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0401), CFrame.new(-0.5277, -0.5651, -0.6589, 0.4841, 0.6609, 0.5735, -0.3388, -0.4627, 0.8192, 0.8068, -0.5909, 0), "JambeG"},
	{"Gemmes", "gemme", "Coin", Vector3.new(0.03, 0.0711, 0.0819), CFrame.new(-0.4927, -0.5151, -0.6589, -0.4841, 0.6609, -0.5735, 0.3388, -0.4627, -0.8192, -0.8068, -0.5909, 0), "JambeG"},
	{"Cristaux", "saphir3", "Bloc", Vector3.new(0.17, 0.209, 0.17), CFrame.new(-1.1514, 0.6151, 0.0081, 0.6247, -0.7785, 0.0608, 0.7809, 0.6228, -0.0486, 0, 0.0778, 0.997), "JambeG"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(-1.3192, 0.7066, -0.0198, -0.9059, 0.1149, 0.4076, -0.422, -0.3237, -0.8468, 0.0347, -0.9392, 0.3417), "JambeG"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(-1.2766, 0.6181, 0.0159, 0.9059, 0.1149, -0.4076, 0.422, -0.3237, 0.8468, -0.0347, -0.9392, -0.3417), "JambeG"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(-1.2712, 0.7654, -0.0107, -0.401, 0.8432, 0.3581, 0.3208, 0.4954, -0.8073, -0.8581, -0.2088, -0.4691), "JambeG"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(-1.2338, 0.681, -0.0597, 0.401, 0.8432, -0.3581, -0.3208, 0.4954, 0.8073, 0.8581, -0.2088, 0.4691), "JambeG"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(-1.1818, 0.7366, 0.0159, 0.2129, 0.341, -0.9156, 0.9765, -0.041, 0.2117, 0.0347, -0.9392, -0.3417), "JambeG"},
	{"Cristaux", "saphir3", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(-1.2775, 0.7587, -0.0198, -0.2129, 0.341, 0.9156, -0.9765, -0.041, -0.2117, -0.0347, -0.9392, 0.3417), "JambeG"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.1399), CFrame.new(-1.3203, 0.6958, 0.0558, -0.2921, -0.2762, 0.9156, 0.2337, -0.949, -0.2117, 0.9274, 0.1521, 0.3417), "JambeG"},
	{"Cristaux", "gemme2", "Coin", Vector3.new(0.0204, 0.1553, 0.0691), CFrame.new(-1.2246, 0.6736, 0.0916, 0.2921, -0.2762, -0.9156, -0.2337, -0.949, 0.2117, -0.9274, 0.1521, -0.3417), "JambeG"},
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
	modele.Name = "JambieresSaphir"
	modele:SetAttribute("NomAffiche", "Jambières de saphir")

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
		p.Parent = groupes[groupe]
		souder(centres[groupe], p)
	end
	return modele
end

return {
	Nom = "Jambières de saphir",
	Format = "Code",
	Taille = Vector3.new(2.7403, 1.99, 1.4754),
	Centre = Vector3.new(0, 0.005, -0.0723), -- centre de la boîte englobante dans le repère de Racine
	Groupes = GROUPES,
	construire = construire,
}
