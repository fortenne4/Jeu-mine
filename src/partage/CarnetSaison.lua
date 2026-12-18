--!strict
-- Carnet saisonnier · MODULE PARTAGÉ (refonte de l'économie, phase 3b)
-- Une saison dure 28 jours, à partir d'un lundi 0 h UTC. Toute action de jeu donne de l'expérience de carnet (XP) ;
-- 30 niveaux, chacun débloque une récompense sur la voie libre (gratuite) et une sur la voie dorée (achetée en
-- Robux, phase 4). Les récompenses non récupérées sont perdues à la fin de la saison : le compte à rebours pousse à revenir.
-- Serveur : Carnet.lua (logique) et CarnetJeu.server.lua (événements, remotes) ; client : Carnet.client.lua.

local CarnetSaison = {}

CarnetSaison.DEBUT = 1795392000 -- lundi 23 novembre 2026, 0 h UTC : début de la saison 1
CarnetSaison.DUREE = 28 * 86400
CarnetSaison.NIVEAUX = 30
CarnetSaison.NOMS = {"Les Veines d'Ambre", "Le Givre Profond", "Le Cœur de Magma", "La Nuit Céleste", "L'Écho du Néant"}

-- XP gagnée par action (le minage dépend du prix du minerai : 1 pour le Charbon … 7 pour la Néantite)
CarnetSaison.XP = {
	mob = 4, -- mob vaincu en grotte
	boss = 60, -- boss vaincu
	contrat = 40, -- contrat du jour de la Guilde rendu
	histoire = 80, -- quête de La Veine d'Étoile ou du Pic Doré rendue
	forger = 25, -- objet forgé chez Brom
	pioche = 30, -- nouvelle pioche achetée
	sortie = 20, -- expédition terminée (+ 1 par tranche de 10 m de profondeur)
	poisson = 8, -- poisson pêché
	cadeau = 50, -- cadeau du jour récupéré
}
function CarnetSaison.xpMinerai(prix: number?): number
	return 1 + math.floor((prix or 0) / 125) -- prix relevés le 07/12 : Charbon 1, Néantite 9 (XP du carnet inchangée)
end

-- XP pour passer du niveau n − 1 au niveau n (10 500 XP au total).
function CarnetSaison.xpNiveau(n: number): number
	if n <= 10 then
		return 100 + 25 * (n - 1)
	elseif n <= 16 then
		return 350 + 10 * (n - 11)
	end
	return 400 + 5 * (n - 16)
end

-- Niveau atteint, XP dans le niveau en cours et XP demandée pour le suivant (0 au niveau maximum)
function CarnetSaison.niveau(xp: number): (number, number, number)
	local n = 0
	while n < CarnetSaison.NIVEAUX and xp >= CarnetSaison.xpNiveau(n + 1) do
		xp -= CarnetSaison.xpNiveau(n + 1)
		n += 1
	end
	return n, xp, if n < CarnetSaison.NIVEAUX then CarnetSaison.xpNiveau(n + 1) else 0
end

function CarnetSaison.xpTotal(): number
	local t = 0
	for n = 1, CarnetSaison.NIVEAUX do
		t += CarnetSaison.xpNiveau(n)
	end
	return t
end

-- Numéro de la saison en cours, son nom et son heure de fin (os.time)
function CarnetSaison.saison(t: number?): (number, string, number)
	local maintenant = t or os.time()
	local numero = math.max(1, (maintenant - CarnetSaison.DEBUT) // CarnetSaison.DUREE + 1)
	local nom = CarnetSaison.NOMS[(numero - 1) % #CarnetSaison.NOMS + 1]
	return numero, nom, CarnetSaison.DEBUT + numero * CarnetSaison.DUREE
end

-- Récompenses. Genres :
--   pieces     : `min` minutes de gains au palier de la meilleure pioche possédée (comme le cadeau du jour) ;
--   minerais   : `part` des minerais demandés par la prochaine pioche à acheter (repli : 10 min de pièces) ;
--   boost      : vente ×2 pendant `s` secondes ;
--   pioche     : la pioche exclusive `id` (Partage › Pioches.EXCLUSIVES) ; déjà possédée : `min` minutes de pièces à la place ;
-- (08/12 : l'ancienne récompense « outils remis à neuf » est devenue un boost de vente de 15 min : plus d'usure.)
-- Les paliers 10, 20 et 30 sont des « grands » paliers (mis en avant à l'écran).
type Recompense = {genre: string, min: number?, part: number?, s: number?, id: string?}
local function P(min: number): Recompense return {genre = "pieces", min = min} end
local function M(part: number): Recompense return {genre = "minerais", part = part} end
local function B(min: number): Recompense return {genre = "boost", s = min * 60} end
local R: Recompense = B(15) -- ancienne réparation (08/12)

CarnetSaison.LIBRE = {
	P(8), M(0.2), B(10), P(10), R, M(0.25), P(10), B(15), M(0.25), P(30),
	R, P(12), M(0.3), B(15), P(30), M(0.3), R, P(15), B(20), P(40),
	M(0.35), P(15), R, B(20), P(45), M(0.4), P(20), B(30), M(0.4), P(60),
} :: {Recompense}

CarnetSaison.DORE = {
	P(15), B(15), M(0.3), P(20), B(20), R, P(25), M(0.35), B(25), {genre = "pioche", id = "Dragon"},
	M(0.4), P(25), B(30), R, P(60), M(0.45), P(30), B(30), M(0.5), P(90),
	P(35), M(0.5), B(40), R, P(90), M(0.6), P(40), B(45), M(0.6), P(150),
} :: {Recompense}
-- 18/12 : niveau 10 de la voie dorée = la Pioche du Dragon de Jade, exclusive (introuvable en boutique et à la forge)

-- 18/12 : montants de pièces linéaires. Les P(x) des listes ne servent plus qu'à placer les paliers de pièces : chaque
-- palier donne `minutesPieces(n)` minutes de gains (10 au niveau 1, +2 par niveau ; ×2 aux grands paliers 10/20/30 ;
-- ×1,5 sur la voie dorée). Les minerais ont la même valeur en repli (pas de prochaine pioche à acheter).
function CarnetSaison.minutesPieces(n: number, dore: boolean?): number
	local m = 10 + 2 * (n - 1)
	if n % 10 == 0 then m *= 2 end
	if dore then m *= 1.5 end
	return math.floor(m + 0.5)
end
for n = 1, CarnetSaison.NIVEAUX do
	CarnetSaison.LIBRE[n].min = if CarnetSaison.LIBRE[n].genre == "boost" then nil else CarnetSaison.minutesPieces(n, false)
	CarnetSaison.DORE[n].min = if CarnetSaison.DORE[n].genre == "boost" then nil else CarnetSaison.minutesPieces(n, true)
end

function CarnetSaison.grandPalier(n: number): boolean
	return n % 10 == 0
end

return CarnetSaison
