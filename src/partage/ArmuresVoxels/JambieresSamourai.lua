-- Généré par blender/armes/panoplie_samourai.py (89 Parts en jeu, Racine et Centres comprises). Ne pas modifier à la main.
-- Jambières du Samouraï : Armure du Samouraï (pack premium).
-- Format = "Code" : Parts Roblox construites par construire() (Part bloc + WedgePart), aucun asset importé,
-- donc visible par tous. Aperçu : previews/armes/panoplies/Samourai/Jambieres.png
-- Repère : Racine = entre les jambes, au genou (hanches y = +1, chevilles y = -1) ; JambeG x = -0.5, JambeD x = +0.5. Devant = -Z, haut = +Y, droite = +X, unités = studs.

-- clé -> {matériau, r, g, b, reflectance}
local COULEURS = {
	["laque"] = {"SmoothPlastic", 24, 22, 27, 0.18},
	["laque2"] = {"SmoothPlastic", 33, 30, 36, 0.16},
	["or"] = {"Metal", 206, 160, 72, 0.2},
	["or2"] = {"Metal", 160, 118, 50, 0.15},
	["or3"] = {"Metal", 236, 198, 112, 0.25},
	["creme"] = {"Fabric", 224, 210, 178, 0},
	["rouge"] = {"Fabric", 136, 24, 30, 0},
	["cuir"] = {"Fabric", 84, 56, 36, 0},
	["tissu"] = {"Fabric", 30, 28, 36, 0},
}

-- {nom, clé, forme ("Bloc" | "Coin" = WedgePart), taille, CFrame (repère de Racine), groupe, marque}
local PIECES = {
	{"Dessous", "tissu", "Bloc", Vector3.new(1, 1.9, 1.04), CFrame.new(0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.14, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.38, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.62, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.86, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.04, 0.1), CFrame.new(0.5, 0.63, -0.6, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.08, 0.26, 0.92), CFrame.new(1.06, 0.74, 0, 0.9903, -0.1392, 0, 0.1392, 0.9903, 0, 0, 0, 1), "JambeD"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.3168, 0.26, 0.08), CFrame.new(0.18, 0.52, -0.58, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(0.18, 0.55, -0.64, -0.7071, 0.7071, 0, 0.6971, 0.6971, 0.1676, 0.1185, 0.1185, -0.9859), "JambeD"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.3168, 0.26, 0.08), CFrame.new(0.5, 0.52, -0.58, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(0.5, 0.55, -0.64, -0.7071, 0.7071, 0, 0.6971, 0.6971, 0.1676, 0.1185, 0.1185, -0.9859), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.3168, 0.26, 0.08), CFrame.new(0.82, 0.52, -0.58, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(0.82, 0.55, -0.64, -0.7071, 0.7071, 0, 0.6971, 0.6971, 0.1676, 0.1185, 0.1185, -0.9859), "JambeD"},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.04, 0.1), CFrame.new(0.5, 0.41, -0.61, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.08, 0.26, 0.92), CFrame.new(1.06, 0.52, 0, 0.9903, -0.1392, 0, 0.1392, 0.9903, 0, 0, 0, 1), "JambeD"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.14, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(0.14, 0.33, -0.65, -0.7071, 0.7071, 0, 0.6971, 0.6971, 0.1676, 0.1185, 0.1185, -0.9859), "JambeD"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.38, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(0.38, 0.33, -0.65, -0.7071, 0.7071, 0, 0.6971, 0.6971, 0.1676, 0.1185, 0.1185, -0.9859), "JambeD"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.62, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(0.62, 0.33, -0.65, -0.7071, 0.7071, 0, 0.6971, 0.6971, 0.1676, 0.1185, 0.1185, -0.9859), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(0.86, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(0.86, 0.33, -0.65, -0.7071, 0.7071, 0, 0.6971, 0.6971, 0.1676, 0.1185, 0.1185, -0.9859), "JambeD"},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.04, 0.1), CFrame.new(0.5, 0.19, -0.62, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeD"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.08, 0.26, 0.92), CFrame.new(1.06, 0.3, 0, 0.9903, -0.1392, 0, 0.1392, 0.9903, 0, 0, 0, 1), "JambeD"},
	{"Genou", "or", "Bloc", Vector3.new(0.7, 0.48, 0.06), CFrame.new(0.5, 0.02, -0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genou", "laque", "Bloc", Vector3.new(0.6, 0.4, 0.1), CFrame.new(0.5, 0.02, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genou", "or3", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(0.5, 0.02, -0.66, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"Genou", "or3", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(0.5, 0.02, -0.66, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"Genou", "rouge", "Bloc", Vector3.new(0.07, 0.07, 0.03), CFrame.new(0.5, 0.02, -0.68, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeD"},
	{"Genou", "rouge", "Bloc", Vector3.new(0.07, 0.07, 0.03), CFrame.new(0.5, 0.02, -0.68, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"Genou", "laque2", "Bloc", Vector3.new(0.1, 0.42, 0.64), CFrame.new(1.06, 0.02, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Suneate", "laque", "Bloc", Vector3.new(0.28, 0.7, 0.1), CFrame.new(0.19, -0.52, -0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Suneate", "laque", "Bloc", Vector3.new(0.28, 0.7, 0.1), CFrame.new(0.5, -0.52, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Suneate", "laque2", "Bloc", Vector3.new(0.28, 0.7, 0.1), CFrame.new(0.81, -0.52, -0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Suneate", "or", "Bloc", Vector3.new(0.04, 0.66, 0.12), CFrame.new(0.5, -0.52, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Suneate", "or2", "Bloc", Vector3.new(1, 0.06, 0.15), CFrame.new(0.5, -0.24, -0.585, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Suneate", "or2", "Bloc", Vector3.new(1, 0.06, 0.15), CFrame.new(0.5, -0.8, -0.585, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Suneate", "laque2", "Bloc", Vector3.new(0.1, 0.72, 0.92), CFrame.new(1.06, -0.52, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Mollet", "cuir", "Bloc", Vector3.new(0.9, 0.62, 0.08), CFrame.new(0.5, -0.5, 0.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Cordons", "rouge", "Bloc", Vector3.new(0.04, 0.26, 0.05), CFrame.new(1.125, -0.3, -0.12, 1, 0, 0, 0, 0.766, -0.6428, 0, 0.6428, 0.766), "JambeD"},
	{"Cordons", "rouge", "Bloc", Vector3.new(0.04, 0.26, 0.05), CFrame.new(1.125, -0.3, -0.12, 1, 0, 0, 0, 0.766, 0.6428, 0, -0.6428, 0.766), "JambeD"},
	{"Cheville", "creme", "Bloc", Vector3.new(1.04, 0.14, 1.06), CFrame.new(0.5, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Dessous", "tissu", "Bloc", Vector3.new(1, 1.9, 1.04), CFrame.new(-0.5, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.14, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.38, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.62, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.86, 0.74, -0.57, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.04, 0.1), CFrame.new(-0.5, 0.63, -0.6, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.08, 0.26, 0.92), CFrame.new(-1.06, 0.74, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903, 0, 0, 0, 1), "JambeG"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.3168, 0.26, 0.08), CFrame.new(-0.18, 0.52, -0.58, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(-0.18, 0.55, -0.64, -0.7071, -0.7071, 0, -0.6971, 0.6971, 0.1676, -0.1185, 0.1185, -0.9859), "JambeG"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.3168, 0.26, 0.08), CFrame.new(-0.5, 0.52, -0.58, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(-0.5, 0.55, -0.64, -0.7071, -0.7071, 0, -0.6971, 0.6971, 0.1676, -0.1185, 0.1185, -0.9859), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.3168, 0.26, 0.08), CFrame.new(-0.82, 0.52, -0.58, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(-0.82, 0.55, -0.64, -0.7071, -0.7071, 0, -0.6971, 0.6971, 0.1676, -0.1185, 0.1185, -0.9859), "JambeG"},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.04, 0.1), CFrame.new(-0.5, 0.41, -0.61, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.08, 0.26, 0.92), CFrame.new(-1.06, 0.52, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903, 0, 0, 0, 1), "JambeG"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.14, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(-0.14, 0.33, -0.65, -0.7071, -0.7071, 0, -0.6971, 0.6971, 0.1676, -0.1185, 0.1185, -0.9859), "JambeG"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.38, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(-0.38, 0.33, -0.65, -0.7071, -0.7071, 0, -0.6971, 0.6971, 0.1676, -0.1185, 0.1185, -0.9859), "JambeG"},
	{"Haidate", "laque", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.62, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(-0.62, 0.33, -0.65, -0.7071, -0.7071, 0, -0.6971, 0.6971, 0.1676, -0.1185, 0.1185, -0.9859), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.24, 0.26, 0.08), CFrame.new(-0.86, 0.3, -0.59, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Rivets", "or3", "Bloc", Vector3.new(0.06, 0.06, 0.03), CFrame.new(-0.86, 0.33, -0.65, -0.7071, -0.7071, 0, -0.6971, 0.6971, 0.1676, -0.1185, 0.1185, -0.9859), "JambeG"},
	{"Liseré", "or", "Bloc", Vector3.new(1, 0.04, 0.1), CFrame.new(-0.5, 0.19, -0.62, 1, 0, 0, 0, 0.9848, -0.1736, 0, 0.1736, 0.9848), "JambeG"},
	{"Haidate", "laque2", "Bloc", Vector3.new(0.08, 0.26, 0.92), CFrame.new(-1.06, 0.3, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903, 0, 0, 0, 1), "JambeG"},
	{"Genou", "or", "Bloc", Vector3.new(0.7, 0.48, 0.06), CFrame.new(-0.5, 0.02, -0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genou", "laque", "Bloc", Vector3.new(0.6, 0.4, 0.1), CFrame.new(-0.5, 0.02, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genou", "or3", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(-0.5, 0.02, -0.66, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"Genou", "or3", "Bloc", Vector3.new(0.16, 0.16, 0.04), CFrame.new(-0.5, 0.02, -0.66, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"Genou", "rouge", "Bloc", Vector3.new(0.07, 0.07, 0.03), CFrame.new(-0.5, 0.02, -0.68, -1, 0, 0, 0, 1, 0, 0, 0, -1), "JambeG"},
	{"Genou", "rouge", "Bloc", Vector3.new(0.07, 0.07, 0.03), CFrame.new(-0.5, 0.02, -0.68, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"Genou", "laque2", "Bloc", Vector3.new(0.1, 0.42, 0.64), CFrame.new(-1.06, 0.02, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Suneate", "laque", "Bloc", Vector3.new(0.28, 0.7, 0.1), CFrame.new(-0.19, -0.52, -0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Suneate", "laque", "Bloc", Vector3.new(0.28, 0.7, 0.1), CFrame.new(-0.5, -0.52, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Suneate", "laque2", "Bloc", Vector3.new(0.28, 0.7, 0.1), CFrame.new(-0.81, -0.52, -0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Suneate", "or", "Bloc", Vector3.new(0.04, 0.66, 0.12), CFrame.new(-0.5, -0.52, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Suneate", "or2", "Bloc", Vector3.new(1, 0.06, 0.15), CFrame.new(-0.5, -0.24, -0.585, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Suneate", "or2", "Bloc", Vector3.new(1, 0.06, 0.15), CFrame.new(-0.5, -0.8, -0.585, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Suneate", "laque2", "Bloc", Vector3.new(0.1, 0.72, 0.92), CFrame.new(-1.06, -0.52, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Mollet", "cuir", "Bloc", Vector3.new(0.9, 0.62, 0.08), CFrame.new(-0.5, -0.5, 0.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Cordons", "rouge", "Bloc", Vector3.new(0.04, 0.26, 0.05), CFrame.new(-1.125, -0.3, -0.12, 1, 0, 0, 0, 0.766, -0.6428, 0, 0.6428, 0.766), "JambeG"},
	{"Cordons", "rouge", "Bloc", Vector3.new(0.04, 0.26, 0.05), CFrame.new(-1.125, -0.3, -0.12, 1, 0, 0, 0, 0.766, 0.6428, 0, -0.6428, 0.766), "JambeG"},
	{"Cheville", "creme", "Bloc", Vector3.new(1.04, 0.14, 1.06), CFrame.new(-0.5, -0.92, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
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
	modele.Name = "JambieresSamourai"
	modele:SetAttribute("NomAffiche", "Jambières du Samouraï")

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
	Nom = "Jambières du Samouraï",
	Format = "Code",
	Taille = Vector3.new(2.29, 1.94, 1.285),
	Centre = Vector3.new(0, -0.02, -0.0525), -- centre de la boîte englobante dans le repère de Racine
	Groupes = GROUPES,
	construire = construire,
}
