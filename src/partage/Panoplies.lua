--!strict
-- Panoplies Robux · MODULE PARTAGÉ (07/12)
-- Trois tenues complètes (casque, plastron, jambières, arme) achetables en pack ou pièce par pièce, uniquement en Robux.
-- Modèles 3D : Partage › ArmuresVoxels (<Type><cle>) et ArmesVoxels (Epee<cle>), générés par blender/armes/panoplie_<x>.py.
-- Serveur : Robux.server.lua (achats = Developer Products de genre « panoplie », codes) ; client : BoutiquePanoplies.lua.
-- `id` : produit créé sur le Creator Hub (15 produits créés le 07/12, tarification gérée désactivée) ; 0 = « bientôt disponible ».
-- `prix` doit rester égal au prix du Creator Hub.
-- Les pièces obtenues sont permanentes : gardées après une renaissance, refusées par Gaspard (composition vide = prix 0),
-- et redonnées à la connexion si elles ont disparu du coffre (fait « pn<cle><type> »).
-- Équilibrage (07/12) : défense totale 410 / 430 / 450, juste au-dessus du set de néantite (≈ 400) et au plafond de
-- réduction (75 % à 450, Grottes.lua) ; plastron > jambières > casque. Dégâts au-dessus de la néantite (576), sous l'Épée des astres (900).

local Panoplies = {}

export type Piece = {type: string, modele: string, nom: string, valeur: number, prix: number, id: number}
export type Panoplie = {cle: string, nom: string, titre: string, rarete: string, prix: number, id: number, lignes: {string},
	couleur: Color3, fond: Color3, accent: Color3, lueur: Color3, deuxMains: boolean?, pieces: {Piece}}

Panoplies.ORDRE_TYPES = {"Casque", "Plastron", "Jambieres", "Epee"}

Panoplies.LISTE = {
	{cle = "Assassin", nom = "Tenue de l'Assassin", titre = "L'OMBRE BLANCHE", rarete = "LÉGENDAIRE", prix = 499, id = 3741162214,
		lignes = {"Capuche, tunique et cape rouge", "Dague rapide et précise"},
		couleur = Color3.fromRGB(236, 230, 218), fond = Color3.fromRGB(58, 20, 24), accent = Color3.fromRGB(196, 32, 42),
		lueur = Color3.fromRGB(255, 90, 90),
		pieces = {
			{type = "Casque", modele = "CasqueAssassin", nom = "Capuche de l'Assassin", valeur = 105, prix = 149, id = 3741162419},
			{type = "Plastron", modele = "PlastronAssassin", nom = "Tunique de l'Assassin", valeur = 170, prix = 199, id = 3741162556},
			{type = "Jambieres", modele = "JambieresAssassin", nom = "Jambières de l'Assassin", valeur = 135, prix = 149, id = 3741162662},
			{type = "Epee", modele = "EpeeAssassin", nom = "Dague de l'Assassin", valeur = 600, prix = 179, id = 3741162757},
		}},
	{cle = "Lion", nom = "Armure du Général-lion", titre = "LE ROI CONQUÉRANT", rarete = "MYTHIQUE", prix = 799, id = 3741162262,
		lignes = {"Heaume à crinière de feu", "Deux lames, une dans chaque main"},
		couleur = Color3.fromRGB(226, 172, 60), fond = Color3.fromRGB(70, 30, 12), accent = Color3.fromRGB(255, 196, 64),
		lueur = Color3.fromRGB(255, 150, 40), deuxMains = true,
		pieces = {
			{type = "Casque", modele = "CasqueLion", nom = "Heaume du Général-lion", valeur = 110, prix = 229, id = 3741162858},
			{type = "Plastron", modele = "PlastronLion", nom = "Cuirasse du Général-lion", valeur = 180, prix = 299, id = 3741162965},
			{type = "Jambieres", modele = "JambieresLion", nom = "Jambières du Général-lion", valeur = 140, prix = 229, id = 3741163083},
			{type = "Epee", modele = "EpeeLion", nom = "Lames jumelles du Lion", valeur = 700, prix = 279, id = 3741163185},
		}},
	{cle = "Samourai", nom = "Armure du Samouraï", titre = "LE DÉMON D'OR", rarete = "DIVIN", prix = 1199, id = 3741162302,
		lignes = {"Kabuto à bois de cerf, masque de démon", "Katana à lame courbe"},
		couleur = Color3.fromRGB(30, 28, 32), fond = Color3.fromRGB(16, 14, 20), accent = Color3.fromRGB(232, 186, 74),
		lueur = Color3.fromRGB(255, 196, 90),
		pieces = {
			{type = "Casque", modele = "CasqueSamourai", nom = "Kabuto du Samouraï", valeur = 115, prix = 349, id = 3741163299},
			{type = "Plastron", modele = "PlastronSamourai", nom = "Plastron du Samouraï", valeur = 190, prix = 449, id = 3741163396},
			{type = "Jambieres", modele = "JambieresSamourai", nom = "Jambières du Samouraï", valeur = 145, prix = 349, id = 3741163525},
			{type = "Epee", modele = "EpeeSamourai", nom = "Katana du Samouraï", valeur = 800, prix = 399, id = 3741163638},
		}},
} :: {Panoplie}

function Panoplies.get(cle: string): Panoplie?
	for _, p in Panoplies.LISTE do
		if p.cle == cle then return p end
	end
	return nil
end

function Panoplies.piece(pano: Panoplie, typeObjet: string): Piece?
	for _, pc in pano.pieces do
		if pc.type == typeObjet then return pc end
	end
	return nil
end

-- Pièce d'un modèle 3D (ex. « EpeeLion ») : panoplie et pièce, nil sinon
function Panoplies.parModele(modele: string): (Panoplie?, Piece?)
	for _, p in Panoplies.LISTE do
		for _, pc in p.pieces do
			if pc.modele == modele then return p, pc end
		end
	end
	return nil
end

-- Produit Robux d'un id : panoplie, et pièce (nil = pack complet)
function Panoplies.parId(id: number): (Panoplie?, Piece?)
	if id == 0 then return nil end
	for _, p in Panoplies.LISTE do
		if p.id == id then return p, nil end
		for _, pc in p.pieces do
			if pc.id == id then return p, pc end
		end
	end
	return nil
end

-- Clé de « faits » qui marque une pièce possédée (≤ 24 caractères)
function Panoplies.cleFait(cle: string, typeObjet: string): string
	return "pn" .. cle .. typeObjet
end

-- Somme des prix à l'unité (pour afficher l'économie du pack)
function Panoplies.prixUnites(p: Panoplie): number
	local s = 0
	for _, pc in p.pieces do
		s += pc.prix
	end
	return s
end

return Panoplies
