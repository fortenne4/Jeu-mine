-- Généré par blender/armes/panoplie_assassin.py (91 Parts en jeu, Racine et Centres comprises). Ne pas modifier à la main.
-- Jambières de l'Assassin : Tenue de l'Assassin (pack payant).
-- Format = "Code" : Parts Roblox construites par construire() (Part bloc + WedgePart), aucun asset importé,
-- donc visible par tous. Aperçu : previews/armes/panoplies/Assassin/Jambieres.png
-- Repère : Racine = entre les jambes, au genou (hanches y = +1, chevilles y = -1) ; JambeG x = -0.5, JambeD x = +0.5. Devant = -Z, haut = +Y, droite = +X, unités = studs.

-- clé -> {matériau, r, g, b, reflectance}
local COULEURS = {
	["rouge"] = {"Fabric", 148, 22, 30, 0},
	["cuir"] = {"Fabric", 66, 42, 28, 0},
	["cuir2"] = {"Fabric", 90, 59, 38, 0},
	["cuirF"] = {"Fabric", 42, 27, 19, 0},
	["sangle"] = {"Fabric", 108, 72, 44, 0},
	["argent"] = {"Metal", 204, 208, 216, 0.2},
	["argent2"] = {"Metal", 148, 152, 162, 0.15},
	["pantalon"] = {"Fabric", 48, 44, 50, 0},
	["pantalon2"] = {"Fabric", 36, 33, 38, 0},
	["semelle"] = {"Fabric", 26, 20, 16, 0},
}

-- {nom, clé, forme ("Bloc" | "Coin" = WedgePart), taille, CFrame (repère de Racine), groupe, marque}
local PIECES = {
	{"Pantalon", "pantalon", "Bloc", Vector3.new(1.04, 1.06, 1.04), CFrame.new(0.5, 0.47, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Pantalon", "pantalon", "Bloc", Vector3.new(0.29, 0.78, 0.05), CFrame.new(0.19, 0.55, -0.53, 1, 0.0059, -0.0032, -0.0059, 0.9999, 0.0103, 0.0033, -0.0103, 0.9999), "JambeD"},
	{"Pantalon", "pantalon2", "Bloc", Vector3.new(0.29, 0.78, 0.05), CFrame.new(0.5, 0.55, -0.53, 1, -0.004, -0.0042, 0.004, 1, 0.0022, 0.0042, -0.0022, 1), "JambeD"},
	{"Pantalon", "pantalon", "Bloc", Vector3.new(0.29, 0.78, 0.05), CFrame.new(0.81, 0.55, -0.53, 1, 0.001, -0.0091, -0.0009, 1, 0.0052, 0.0091, -0.0052, 0.9999), "JambeD"},
	{"Pantalon", "pantalon2", "Bloc", Vector3.new(0.05, 0.78, 0.3), CFrame.new(1.03, 0.55, -0.24, 1, 0.0029, 0.0025, -0.0029, 1, 0.0034, -0.0025, -0.0034, 1), "JambeD"},
	{"Pantalon", "pantalon", "Bloc", Vector3.new(0.05, 0.78, 0.3), CFrame.new(1.03, 0.55, 0.1, 0.9999, -0.0105, -0.001, 0.0105, 0.9999, 0.0087, 0.0009, -0.0087, 1), "JambeD"},
	{"Sangles", "sangle", "Bloc", Vector3.new(1.09, 0.09, 1.09), CFrame.new(0.5, 0.66, 0, 0.9976, 0.0698, 0, -0.0698, 0.9976, 0, 0, 0, 1), "JambeD"},
	{"Boucle", "argent", "Bloc", Vector3.new(0.04, 0.14, 0.13), CFrame.new(1.065, 0.68, -0.22, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Boucle", "sangle", "Bloc", Vector3.new(0.05, 0.07, 0.07), CFrame.new(1.07, 0.68, -0.22, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Etui", "cuir", "Bloc", Vector3.new(0.08, 0.5, 0.18), CFrame.new(1.07, 0.4, 0.14, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeD"},
	{"Etui", "argent2", "Bloc", Vector3.new(0.09, 0.06, 0.19), CFrame.new(1.07, 0.1574, 0.2005, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeD"},
	{"Etui", "cuirF", "Bloc", Vector3.new(0.07, 0.2, 0.08), CFrame.new(1.07, 0.7299, 0.0577, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeD"},
	{"Etui", "argent", "Bloc", Vector3.new(0.12, 0.04, 0.14), CFrame.new(1.07, 0.6426, 0.0795, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeD"},
	{"Etui", "argent", "Bloc", Vector3.new(0.08, 0.08, 0.06), CFrame.new(1.07, 0.8463, 0.0287, 0, 0, 1, 0.7071, 0.7071, 0, -0.7071, 0.7071, 0), "JambeD"},
	{"Genouillere", "sangle", "Bloc", Vector3.new(1.07, 0.08, 1.06), CFrame.new(0.5, 0.02, 0.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "cuirF", "Bloc", Vector3.new(0.46, 0.3, 0.12), CFrame.new(0.5, 0.1, -0.6, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903), "JambeD"},
	{"Genouillere", "cuirF", "Coin", Vector3.new(0.48, 0.14, 0.06), CFrame.new(0.5, 0.3137, -0.5907, -1, 0, 0, 0, 0.9889, -0.1483, 0, -0.1483, -0.9889), "JambeD"},
	{"Genouillere", "cuirF", "Coin", Vector3.new(0.48, 0.14, 0.06), CFrame.new(0.5, 0.3048, -0.6501, 1, 0, 0, 0, 0.9889, 0.1483, 0, -0.1483, 0.9889), "JambeD"},
	{"Genouillere", "cuirF", "Bloc", Vector3.new(0.52, 0.12, 0.12), CFrame.new(0.5, -0.09, -0.62, 1, 0, 0, 0, 0.9945, -0.1045, 0, 0.1045, 0.9945), "JambeD"},
	{"Genouillere", "argent2", "Bloc", Vector3.new(0.5, 0.035, 0.13), CFrame.new(0.5, 0.23, -0.61, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903), "JambeD"},
	{"Genouillere", "cuir", "Bloc", Vector3.new(0.12, 0.34, 0.42), CFrame.new(1.05, 0.06, -0.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Genouillere", "argent", "Bloc", Vector3.new(0.1, 0.1, 0.05), CFrame.new(0.5, 0.09, -0.67, -0.7071, 0.7071, 0, 0.7021, 0.7021, 0.1191, 0.0842, 0.0842, -0.9929), "JambeD"},
	{"Rivets", "argent2", "Bloc", Vector3.new(0.05, 0.05, 0.03), CFrame.new(0.33, -0.09, -0.69, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"Rivets", "argent2", "Bloc", Vector3.new(0.05, 0.05, 0.03), CFrame.new(0.67, -0.09, -0.69, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0, 0, 0, -1), "JambeD"},
	{"Rivets", "argent2", "Bloc", Vector3.new(0.07, 0.07, 0.03), CFrame.new(1.115, 0.06, -0.3, 0, 0, 1, 0.7071, 0.7071, 0, -0.7071, 0.7071, 0), "JambeD"},
	{"Botte", "cuir", "Bloc", Vector3.new(1.04, 0.76, 1.06), CFrame.new(0.52, -0.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Botte", "cuir2", "Bloc", Vector3.new(1.1, 0.2, 1.12), CFrame.new(0.53, -0.18, 0, 1, 0, 0, 0, 0.9986, 0.0523, 0, -0.0523, 0.9986), "JambeD"},
	{"Liseré", "rouge", "Bloc", Vector3.new(1.11, 0.035, 1.13), CFrame.new(0.53, -0.29, 0, 1, 0, 0, 0, 0.9986, 0.0523, 0, -0.0523, 0.9986), "JambeD"},
	{"Lacage", "cuirF", "Bloc", Vector3.new(0.2, 0.5, 0.04), CFrame.new(0.51, -0.58, -0.54, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(0.51, -0.4, -0.565, 0.9135, 0.4067, 0, -0.4067, 0.9135, 0, 0, 0, 1), "JambeD"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(0.51, -0.52, -0.565, 0.9135, -0.4067, 0, 0.4067, 0.9135, 0, 0, 0, 1), "JambeD"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(0.51, -0.64, -0.565, 0.9135, 0.4067, 0, -0.4067, 0.9135, 0, 0, 0, 1), "JambeD"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(0.51, -0.76, -0.565, 0.9135, -0.4067, 0, 0.4067, 0.9135, 0, 0, 0, 1), "JambeD"},
	{"Sangles", "sangle", "Bloc", Vector3.new(1.1, 0.08, 1.1), CFrame.new(0.52, -0.44, 0, 0.9962, -0.0872, 0, 0.0872, 0.9962, 0, 0, 0, 1), "JambeD"},
	{"Boucle", "argent", "Bloc", Vector3.new(0.04, 0.14, 0.13), CFrame.new(1.075, -0.42, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Boucle", "sangle", "Bloc", Vector3.new(0.05, 0.07, 0.07), CFrame.new(1.08, -0.42, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Sangles", "sangle", "Bloc", Vector3.new(1.1, 0.08, 1.1), CFrame.new(0.52, -0.74, 0, 0.9962, 0.0872, 0, -0.0872, 0.9962, 0, 0, 0, 1), "JambeD"},
	{"Boucle", "argent", "Bloc", Vector3.new(0.04, 0.14, 0.13), CFrame.new(1.075, -0.76, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Boucle", "sangle", "Bloc", Vector3.new(0.05, 0.07, 0.07), CFrame.new(1.08, -0.76, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Botte", "cuir", "Coin", Vector3.new(1.02, 0.16, 0.26), CFrame.new(0.51, -0.74, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Botte", "cuirF", "Bloc", Vector3.new(1.04, 0.18, 0.3), CFrame.new(0.51, -0.87, -0.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Botte", "argent2", "Bloc", Vector3.new(0.56, 0.05, 0.05), CFrame.new(0.51, -0.82, -0.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Semelle", "semelle", "Bloc", Vector3.new(1.1, 0.07, 1.4), CFrame.new(0.51, -0.965, -0.13, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Semelle", "semelle", "Bloc", Vector3.new(1.08, 0.14, 0.3), CFrame.new(0.52, -0.89, 0.42, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeD"},
	{"Pantalon", "pantalon", "Bloc", Vector3.new(1.04, 1.06, 1.04), CFrame.new(-0.5, 0.47, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Pantalon", "pantalon", "Bloc", Vector3.new(0.29, 0.78, 0.05), CFrame.new(-0.19, 0.55, -0.53, 1, -0.0059, 0.0032, 0.0059, 0.9999, 0.0103, -0.0033, -0.0103, 0.9999), "JambeG"},
	{"Pantalon", "pantalon2", "Bloc", Vector3.new(0.29, 0.78, 0.05), CFrame.new(-0.5, 0.55, -0.53, 1, 0.004, 0.0042, -0.004, 1, 0.0022, -0.0042, -0.0022, 1), "JambeG"},
	{"Pantalon", "pantalon", "Bloc", Vector3.new(0.29, 0.78, 0.05), CFrame.new(-0.81, 0.55, -0.53, 1, -0.001, 0.0091, 0.0009, 1, 0.0052, -0.0091, -0.0052, 0.9999), "JambeG"},
	{"Pantalon", "pantalon2", "Bloc", Vector3.new(0.05, 0.78, 0.3), CFrame.new(-1.03, 0.55, -0.24, 1, -0.0029, -0.0025, 0.0029, 1, 0.0034, 0.0025, -0.0034, 1), "JambeG"},
	{"Pantalon", "pantalon", "Bloc", Vector3.new(0.05, 0.78, 0.3), CFrame.new(-1.03, 0.55, 0.1, 0.9999, 0.0105, 0.001, -0.0105, 0.9999, 0.0087, -0.0009, -0.0087, 1), "JambeG"},
	{"Sangles", "sangle", "Bloc", Vector3.new(1.09, 0.09, 1.09), CFrame.new(-0.5, 0.66, 0, 0.9976, -0.0698, 0, 0.0698, 0.9976, 0, 0, 0, 1), "JambeG"},
	{"Boucle", "argent", "Bloc", Vector3.new(0.04, 0.14, 0.13), CFrame.new(-1.065, 0.68, -0.22, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Boucle", "sangle", "Bloc", Vector3.new(0.05, 0.07, 0.07), CFrame.new(-1.07, 0.68, -0.22, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Etui", "cuir", "Bloc", Vector3.new(0.08, 0.5, 0.18), CFrame.new(-1.07, 0.4, 0.14, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeG"},
	{"Etui", "argent2", "Bloc", Vector3.new(0.09, 0.06, 0.19), CFrame.new(-1.07, 0.1574, 0.2005, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeG"},
	{"Etui", "cuirF", "Bloc", Vector3.new(0.07, 0.2, 0.08), CFrame.new(-1.07, 0.7299, 0.0577, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeG"},
	{"Etui", "argent", "Bloc", Vector3.new(0.12, 0.04, 0.14), CFrame.new(-1.07, 0.6426, 0.0795, 1, 0, 0, 0, 0.9703, 0.2419, 0, -0.2419, 0.9703), "JambeG"},
	{"Etui", "argent", "Bloc", Vector3.new(0.08, 0.08, 0.06), CFrame.new(-1.07, 0.8463, 0.0287, 0, 0, -1, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0), "JambeG"},
	{"Genouillere", "sangle", "Bloc", Vector3.new(1.07, 0.08, 1.06), CFrame.new(-0.5, 0.02, 0.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "cuirF", "Bloc", Vector3.new(0.46, 0.3, 0.12), CFrame.new(-0.5, 0.1, -0.6, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903), "JambeG"},
	{"Genouillere", "cuirF", "Coin", Vector3.new(0.48, 0.14, 0.06), CFrame.new(-0.5, 0.3137, -0.5907, -1, 0, 0, 0, 0.9889, -0.1483, 0, -0.1483, -0.9889), "JambeG"},
	{"Genouillere", "cuirF", "Coin", Vector3.new(0.48, 0.14, 0.06), CFrame.new(-0.5, 0.3048, -0.6501, 1, 0, 0, 0, 0.9889, 0.1483, 0, -0.1483, 0.9889), "JambeG"},
	{"Genouillere", "cuirF", "Bloc", Vector3.new(0.52, 0.12, 0.12), CFrame.new(-0.5, -0.09, -0.62, 1, 0, 0, 0, 0.9945, -0.1045, 0, 0.1045, 0.9945), "JambeG"},
	{"Genouillere", "argent2", "Bloc", Vector3.new(0.5, 0.035, 0.13), CFrame.new(-0.5, 0.23, -0.61, 1, 0, 0, 0, 0.9903, 0.1392, 0, -0.1392, 0.9903), "JambeG"},
	{"Genouillere", "cuir", "Bloc", Vector3.new(0.12, 0.34, 0.42), CFrame.new(-1.05, 0.06, -0.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Genouillere", "argent", "Bloc", Vector3.new(0.1, 0.1, 0.05), CFrame.new(-0.5, 0.09, -0.67, -0.7071, -0.7071, 0, -0.7021, 0.7021, 0.1191, -0.0842, 0.0842, -0.9929), "JambeG"},
	{"Rivets", "argent2", "Bloc", Vector3.new(0.05, 0.05, 0.03), CFrame.new(-0.33, -0.09, -0.69, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"Rivets", "argent2", "Bloc", Vector3.new(0.05, 0.05, 0.03), CFrame.new(-0.67, -0.09, -0.69, -0.7071, -0.7071, 0, -0.7071, 0.7071, 0, 0, 0, -1), "JambeG"},
	{"Rivets", "argent2", "Bloc", Vector3.new(0.07, 0.07, 0.03), CFrame.new(-1.115, 0.06, -0.3, 0, 0, -1, -0.7071, 0.7071, 0, 0.7071, 0.7071, 0), "JambeG"},
	{"Botte", "cuir", "Bloc", Vector3.new(1.04, 0.76, 1.06), CFrame.new(-0.52, -0.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Botte", "cuir2", "Bloc", Vector3.new(1.1, 0.2, 1.12), CFrame.new(-0.53, -0.18, 0, 1, 0, 0, 0, 0.9986, 0.0523, 0, -0.0523, 0.9986), "JambeG"},
	{"Liseré", "rouge", "Bloc", Vector3.new(1.11, 0.035, 1.13), CFrame.new(-0.53, -0.29, 0, 1, 0, 0, 0, 0.9986, 0.0523, 0, -0.0523, 0.9986), "JambeG"},
	{"Lacage", "cuirF", "Bloc", Vector3.new(0.2, 0.5, 0.04), CFrame.new(-0.51, -0.58, -0.54, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(-0.51, -0.4, -0.565, 0.9135, -0.4067, 0, 0.4067, 0.9135, 0, 0, 0, 1), "JambeG"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(-0.51, -0.52, -0.565, 0.9135, 0.4067, 0, -0.4067, 0.9135, 0, 0, 0, 1), "JambeG"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(-0.51, -0.64, -0.565, 0.9135, -0.4067, 0, 0.4067, 0.9135, 0, 0, 0, 1), "JambeG"},
	{"Lacage", "sangle", "Bloc", Vector3.new(0.22, 0.035, 0.03), CFrame.new(-0.51, -0.76, -0.565, 0.9135, 0.4067, 0, -0.4067, 0.9135, 0, 0, 0, 1), "JambeG"},
	{"Sangles", "sangle", "Bloc", Vector3.new(1.1, 0.08, 1.1), CFrame.new(-0.52, -0.44, 0, 0.9962, 0.0872, 0, -0.0872, 0.9962, 0, 0, 0, 1), "JambeG"},
	{"Boucle", "argent", "Bloc", Vector3.new(0.04, 0.14, 0.13), CFrame.new(-1.075, -0.42, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Boucle", "sangle", "Bloc", Vector3.new(0.05, 0.07, 0.07), CFrame.new(-1.08, -0.42, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Sangles", "sangle", "Bloc", Vector3.new(1.1, 0.08, 1.1), CFrame.new(-0.52, -0.74, 0, 0.9962, -0.0872, 0, 0.0872, 0.9962, 0, 0, 0, 1), "JambeG"},
	{"Boucle", "argent", "Bloc", Vector3.new(0.04, 0.14, 0.13), CFrame.new(-1.075, -0.76, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Boucle", "sangle", "Bloc", Vector3.new(0.05, 0.07, 0.07), CFrame.new(-1.08, -0.76, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Botte", "cuir", "Coin", Vector3.new(1.02, 0.16, 0.26), CFrame.new(-0.51, -0.74, -0.62, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Botte", "cuirF", "Bloc", Vector3.new(1.04, 0.18, 0.3), CFrame.new(-0.51, -0.87, -0.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Botte", "argent2", "Bloc", Vector3.new(0.56, 0.05, 0.05), CFrame.new(-0.51, -0.82, -0.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Semelle", "semelle", "Bloc", Vector3.new(1.1, 0.07, 1.4), CFrame.new(-0.51, -0.965, -0.13, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
	{"Semelle", "semelle", "Bloc", Vector3.new(1.08, 0.14, 0.3), CFrame.new(-0.52, -0.89, 0.42, 1, 0, 0, 0, 1, 0, 0, 0, 1), "JambeG"},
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
	modele.Name = "JambieresAssassin"
	modele:SetAttribute("NomAffiche", "Jambières de l'Assassin")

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
	Nom = "Jambières de l'Assassin",
	Format = "Code",
	Taille = Vector3.new(2.26, 2, 1.4),
	Centre = Vector3.new(0, 0, -0.13), -- centre de la boîte englobante dans le repère de Racine
	Groupes = GROUPES,
	construire = construire,
}
