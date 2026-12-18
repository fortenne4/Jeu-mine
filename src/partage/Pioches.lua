--!strict
-- Catalogue des pioches vendues par Liesel (ReplicatedStorage › Partage › Pioches).
-- Le serveur s'en sert pour les prix et les stats (il fait foi) ; le client seulement pour l'affichage.
-- Les identifiants suivent les modèles voxel de blender/pioches (PiocheGivre, PiocheVolcan...).

export type Pioche = {
	id: string,
	nom: string,
	rarete: string,
	prix: number,
	puissance: number, -- PV retirés à un minerai par coup
	recharge: number, -- secondes entre deux coups
	materiaux: {[string]: number}?, -- plus utilisé depuis le 28/11 : les pioches ne coûtent que des pièces
	description: string,
	lueur: Color3, -- flammes, aura, pièces néon de la pioche
	lueur2: Color3, -- couleur chaude des flammes
	metal: Color3, -- tête de la pioche (aperçu)
	manche: Color3,
	exclusive: string?, -- d'où vient une pioche hors boutique (ex. « Passe du Mineur ») : jamais achetable
}

local Pioches = {}

Pioches.RARETES = {
	Commun = Color3.fromRGB(184, 188, 198),
	["Peu commun"] = Color3.fromRGB(86, 200, 92),
	Rare = Color3.fromRGB(79, 141, 255),
	["Épique"] = Color3.fromRGB(179, 92, 255),
	["Légendaire"] = Color3.fromRGB(255, 154, 60),
	Mythique = Color3.fromRGB(255, 72, 96),
	Divin = Color3.fromRGB(255, 206, 72),
	Exclusive = Color3.fromRGB(46, 230, 130), -- pioches hors boutique (voie dorée du Passe du Mineur)
}

-- Dans l'ordre de progression : il faut posséder la précédente pour acheter la suivante.
-- Refonte de l'économie (coffre : « Refonte economie ») : seulement des pièces (28/11), prix calés sur les minerais par
-- rareté ; Légende ≈ 100 h de minage pour un joueur gratuit (outils/SimulationEconomie.ps1).
Pioches.LISTE = {
	{
		-- Pioche de départ, offerte (modèles 3D blender/pioches : Bois, Pierre, Cuivre, Fer, Quartz...)
		id = "Bois", nom = "Pioche du Bûcheron", rarete = "Commun", prix = 0, puissance = 1, recharge = 0.6,
		description = "Ta première pioche : une branche de chêne aux pointes durcies au feu, liée par une corde. Une pousse y a repris racine.",
		lueur = Color3.fromRGB(201, 169, 106), lueur2 = Color3.fromRGB(143, 116, 66),
		metal = Color3.fromRGB(130, 88, 47), manche = Color3.fromRGB(110, 72, 38),
	},
	{
		id = "Pierre", nom = "Pioche de Silex", rarete = "Commun", prix = 150, puissance = 1.4, recharge = 0.58, -- 10/12 : achetable juste après le tuto (≈ 600 pièces), pas la Cuivre en plus
		description = "Deux lames de silex taillé, serrées dans une mâchoire de bois par des lanières de cuir.",
		lueur = Color3.fromRGB(176, 170, 160), lueur2 = Color3.fromRGB(107, 68, 35),
		metal = Color3.fromRGB(91, 88, 86), manche = Color3.fromRGB(192, 154, 102),
	},
	{
		id = "Cuivre", nom = "Pioche de Cuivre", rarete = "Peu commun", prix = 300, puissance = 2, recharge = 0.57, -- 15/12 : 400 → 300 (1 joueur sur 5 l'achetait) ; 12/12 : 575 → 400 (2 allers-retours avec un sac de 50, 4 joueurs sur 11 l'achetaient) ; 10/12 : casse l'Argent en 1 coup dès 1 000 de Force (2 × 2,0 = 4 PV) ; 575 = Silex achetée à la fin du tuto + ≈ 1 min 30 de minage
		description = "Coulée d'une seule pièce. Ses rivets brillent encore, le vert-de-gris gagne les creux.",
		lueur = Color3.fromRGB(255, 138, 58), lueur2 = Color3.fromRGB(75, 161, 137),
		metal = Color3.fromRGB(189, 101, 50), manche = Color3.fromRGB(173, 134, 86),
	},
	{
		id = "Fer", nom = "Pioche de Fer", rarete = "Peu commun", prix = 1500, puissance = 2.3, recharge = 0.56,
		description = "Forgée au marteau : un pic, une herminette, et des tranchants d'acier trempé.",
		lueur = Color3.fromRGB(159, 196, 255), lueur2 = Color3.fromRGB(221, 227, 234),
		metal = Color3.fromRGB(50, 53, 60), manche = Color3.fromRGB(53, 36, 26),
	},
	{
		id = "Quartz", nom = "Pioche de Quartz", rarete = "Rare", prix = 6500, puissance = 2.6, recharge = 0.54,
		description = "Le quartz rose d'un premier filon, serti dans l'acier. Une améthyste veille au centre.",
		lueur = Color3.fromRGB(255, 95, 176), lueur2 = Color3.fromRGB(138, 62, 224),
		metal = Color3.fromRGB(152, 162, 177), manche = Color3.fromRGB(53, 36, 26),
	},
	{
		id = "Givre", nom = "Pioche de Givre", rarete = "Rare", prix = 18000, puissance = 2.9, recharge = 0.53,
		description = "Forgée dans la glace des sommets. Le minerai gèle et se fend deux fois plus vite.",
		lueur = Color3.fromRGB(140, 215, 255), lueur2 = Color3.fromRGB(60, 140, 255),
		metal = Color3.fromRGB(176, 214, 236), manche = Color3.fromRGB(70, 84, 104),
	},
	{
		id = "Volcan", nom = "Pioche du Volcan", rarete = "Épique", prix = 57000, puissance = 3.4, recharge = 0.5,
		description = "Une tête de basalte où coule encore la lave. Rien ne lui résiste longtemps.",
		lueur = Color3.fromRGB(255, 90, 20), lueur2 = Color3.fromRGB(200, 30, 10),
		metal = Color3.fromRGB(46, 38, 36), manche = Color3.fromRGB(74, 42, 26),
	},
	{
		id = "Celeste", nom = "Pioche Céleste", rarete = "Légendaire", prix = 150000, puissance = 4.5, recharge = 0.46,
		description = "Tombée d'une étoile filante au-dessus de la mine. Légère comme une plume.",
		lueur = Color3.fromRGB(255, 232, 150), lueur2 = Color3.fromRGB(120, 200, 255),
		metal = Color3.fromRGB(236, 230, 214), manche = Color3.fromRGB(196, 160, 90),
	},
	{
		id = "Demon", nom = "Pioche du Démon", rarete = "Légendaire", prix = 315000, puissance = 6, recharge = 0.42,
		description = "Ses cornes murmurent la nuit. Elle a soif de cristaux.",
		lueur = Color3.fromRGB(255, 40, 60), lueur2 = Color3.fromRGB(140, 0, 20),
		metal = Color3.fromRGB(34, 26, 30), manche = Color3.fromRGB(80, 20, 24),
	},
	{
		id = "Neant", nom = "Pioche du Néant", rarete = "Mythique", prix = 795000, puissance = 8, recharge = 0.38,
		description = "Elle ne frappe pas la roche : elle l'efface.",
		lueur = Color3.fromRGB(170, 80, 255), lueur2 = Color3.fromRGB(70, 20, 160),
		metal = Color3.fromRGB(26, 20, 40), manche = Color3.fromRGB(44, 30, 64),
	},
	{
		id = "Legende", nom = "Pioche de Légende", rarete = "Divin", prix = 1590000, puissance = 12, recharge = 0.32,
		description = "Le chef-d'œuvre de Liesel. On dit que la montagne s'ouvre d'elle-même devant elle.",
		lueur = Color3.fromRGB(255, 206, 72), lueur2 = Color3.fromRGB(255, 140, 20),
		metal = Color3.fromRGB(250, 214, 110), manche = Color3.fromRGB(120, 40, 36),
	},
} :: {Pioche}

-- 18/12 : pioches exclusives, hors progression de la boutique (pas de rang, pas de prix). Elles ne s'obtiennent qu'ailleurs :
-- la Dragon de Jade est la récompense du niveau 30 de la voie dorée du Passe du Mineur (CarnetSaison.DORE, donnée par
-- Carnet.lua). Boutique.server refuse de les vendre ; Liesel les montre et permet seulement de les équiper si on les possède.
-- Force ×160 (Partage › Force) = 2 × la Légende ; dégâts et cadence de la Légende (choix d'Owen : pas de bonus de dégâts).
Pioches.EXCLUSIVES = {
	{
		id = "Dragon", nom = "Pioche du Dragon de Jade", rarete = "Exclusive", prix = 0, puissance = 12, recharge = 0.32,
		exclusive = "Passe du Mineur",
		description = "Une aile de jade, un croc d'ivoire et deux yeux qui brûlent de flammes vertes. Elle ne se forge pas : elle se mérite.",
		lueur = Color3.fromRGB(61, 255, 138), lueur2 = Color3.fromRGB(10, 154, 64),
		metal = Color3.fromRGB(35, 153, 90), manche = Color3.fromRGB(13, 74, 48),
	},
} :: {Pioche}

-- Boutique (vitrine de Liesel) : la progression, puis les exclusives
Pioches.TOUTES = table.clone(Pioches.LISTE)
for _, p in Pioches.EXCLUSIVES do
	table.insert(Pioches.TOUTES, p)
end

Pioches.DEPART = "Bois"

local parId: {[string]: Pioche} = {}
local rang: {[string]: number} = {}
for i, p in Pioches.LISTE do
	parId[p.id] = p
	rang[p.id] = i
end
for _, p in Pioches.EXCLUSIVES do
	parId[p.id] = p -- pas de rang : hors progression (precedente = nil, meilleurRang l'ignore)
end

-- Vrai si la pioche peut être achetée chez Liesel (faux pour les exclusives et les ids inconnus)
function Pioches.achetable(id: any): boolean
	local p = if type(id) == "string" then parId[id] else nil
	return p ~= nil and p.exclusive == nil and rang[p.id] ~= nil
end

function Pioches.get(id: any): Pioche?
	if type(id) ~= "string" then
		return nil
	end
	return parId[id]
end

-- Pioche à posséder avant de pouvoir acheter celle-ci (nil pour la première)
function Pioches.precedente(id: string): Pioche?
	local r = rang[id]
	return if r and r > 1 then Pioches.LISTE[r - 1] else nil
end

-- Pièces gagnées par heure de minage selon le rang de la pioche (Bois … Légende), d'après outils/SimulationEconomie.ps1.
-- Sert à doser les récompenses qui doivent rester utiles du début à la fin (cadeau du jour, carnet saisonnier).
Pioches.GAINS_HEURE = {2460, 4490, 7410, 13450, 14180, 17490, 19050, 22150, 23910, 26890, 29000}

-- Rang (1 = Bois) de la meilleure pioche possédée ; `equipee` compte aussi
function Pioches.meilleurRang(possedees: {[string]: boolean}, equipee: string?): number
	local meilleur = 1
	for i, def in Pioches.LISTE do
		if possedees[def.id] or equipee == def.id then
			meilleur = math.max(meilleur, i)
		end
	end
	return meilleur
end

-- Pièces correspondant à `minutes` de minage au palier de la meilleure pioche, arrondies à la dizaine
function Pioches.gainsMinutes(possedees: {[string]: boolean}, equipee: string?, minutes: number): number
	local parHeure = Pioches.GAINS_HEURE[Pioches.meilleurRang(possedees, equipee)] or Pioches.GAINS_HEURE[#Pioches.GAINS_HEURE]
	return math.max(30, math.floor(parHeure * minutes / 60 / 10 + 0.5) * 10)
end

return Pioches
