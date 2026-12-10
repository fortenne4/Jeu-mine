--!strict
-- Parcours du tutoriel principal · MODULE PARTAGÉ (refonte du 07/12)
-- Source unique des étapes, des 7 minerais du tunnel privé et de la recette de la première épée, pour le serveur
-- (ParcoursTuto.lua : progression validée et sauvegardée) et le client (Tutoriel.client : flèches, contours, « ! »,
-- focus des interfaces de Brom, du sac et de Gaspard).
--
-- Déroulement : Margot accueille (scène tutoIntro) → wagonnet → tunnel privé n° 1 → 7 minerais posés autour de la descente, de droite à gauche →
-- sortie du tunnel → wagonnet du quai → Brom forge l'Épée de charbon (gratuite, 3 charbons) → l'équiper dans le sac →
-- vendre le reste à Gaspard → fin → chaîne des objectifs débutant (OBJECTIFS, plus bas), puis plus aucun guidage.
--
-- Étape sauvegardée dans profil.faits.tuto (nombre, champ existant : pas de changement de format) :
--   1 intro · 2 minage · 3 retour · 4 forge · 5 equiper · 6 vente · 7 fini.
-- Minerais du tuto déjà cassés : profil.faits.tutoMin (masque de bits, 1 bit par minerai : jamais régénérés).
-- Épée du tuto : profil.faits.tutoEpee (identifiant de l'objet forgé).
-- Attributs joueur publiés par le serveur : « TutoEtape » (id d'étape, « aucun » hors tuto), « TutoMinerais » (masque),
-- « TutoEpee » (id de l'épée, texte).

local TutoParcours = {}

TutoParcours.ETAPES = {"intro", "minage", "retour", "forge", "equiper", "vente", "fini"}
TutoParcours.NUMERO = {} :: {[string]: number}
for i, id in TutoParcours.ETAPES do
	TutoParcours.NUMERO[id] = i
end
TutoParcours.FINI = TutoParcours.NUMERO.fini
TutoParcours.AUCUN = "aucun" -- valeur de « TutoEtape » pour un joueur qui ne suit pas le tuto

-- ===== Les 7 minerais du tunnel privé =====
-- Posés naturellement tout autour de la descente ouverte (MinePrivee, mode tuto), en surface : rien à creuser.
-- Disposition fixe (08/12) : mur de droite, sol, paroi du fond, mur de gauche, à des profondeurs et hauteurs variées.
-- Ordre = ordre de minage : de droite (index 1) à gauche (index 7), vu depuis l'entrée de la mine.
-- i, k = case de la grille (Partage › GeometrieMine : i colonne, 1 = gauche ; k couche, profondeur) ; y = hauteur du
-- centre dans le repère de la mine (sol de la galerie à 0) : la rangée j en est déduite, même si le fond du massif bouge.
-- face = décalage (di, dj, dk) vers la case d'air devant le minerai (où le guidage amène le joueur).
-- Cases vérifiées contre la forme de la descente (|X| < 16, pente de 35°, sol vers Y = -11 en bas) :
-- toutes exposées, à portée de pioche (hauteur au-dessus du sol entre -1 et 3,5 studs).
TutoParcours.MINERAIS = {
	{id = "Charbon", i = 49, y = -1, k = 38, face = Vector3.new(-1, 0, 0)}, -- mur de droite, mi-pente
	{id = "Soufre", i = 46, y = -9, k = 44, face = Vector3.new(0, 1, 0)}, -- au sol, en bas à droite
	{id = "Bronze", i = 43, y = -7, k = 49, face = Vector3.new(0, 0, -1)}, -- paroi du fond, à droite
	{id = "Charbon", i = 40, y = -3, k = 36, face = Vector3.new(0, 1, 0)}, -- au sol, en haut de la pente
	{id = "Soufre", i = 36, y = -9, k = 49, face = Vector3.new(0, 0, -1)}, -- paroi du fond, à gauche, bas
	{id = "Bronze", i = 34, y = -7, k = 41, face = Vector3.new(0, 1, 0)}, -- au sol, à gauche
	{id = "Charbon", i = 32, y = 1, k = 36, face = Vector3.new(1, 0, 0)}, -- mur de gauche
}
TutoParcours.TOUS = 2 ^ #TutoParcours.MINERAIS - 1 -- masque complet (127)

function TutoParcours.mine(masque: number?, index: number): boolean
	return math.floor((masque or 0) / 2 ^ (index - 1)) % 2 == 1
end

-- Prochain minerai à miner (le plus à droite qui reste), ou nil
function TutoParcours.prochain(masque: number?): number?
	for i = 1, #TutoParcours.MINERAIS do
		if not TutoParcours.mine(masque, i) then
			return i
		end
	end
	return nil
end

function TutoParcours.nombreMines(masque: number?): number
	local n = 0
	for i = 1, #TutoParcours.MINERAIS do
		if TutoParcours.mine(masque, i) then
			n += 1
		end
	end
	return n
end

-- Quantités ramassées pendant le tuto (Charbon 3, Soufre 2, Bronze 2)
TutoParcours.QUANTITES = {} :: {[string]: number}
for _, m in TutoParcours.MINERAIS do
	TutoParcours.QUANTITES[m.id] = (TutoParcours.QUANTITES[m.id] or 0) + 1
end

-- ===== Première épée =====
-- Forgée par Brom avec les 3 charbons du tuto, sans pièces. Stats et modèle de l'Épée de charbon normale
-- (Forge.calculer avec la quantité requise), mais seulement QTE_EPEE charbons retirés du sac.
TutoParcours.TYPE_EPEE = "Epee"
TutoParcours.MINERAI_EPEE = "Charbon"
TutoParcours.QTE_EPEE = TutoParcours.QUANTITES.Charbon

local Forge = require(script.Parent:WaitForChild("Forge"))

function TutoParcours.recetteEpee(): any
	local t = Forge.TYPES[TutoParcours.TYPE_EPEE]
	local res = Forge.calculer(TutoParcours.TYPE_EPEE, {{TutoParcours.MINERAI_EPEE, t.requis}})
	if not res then return nil end
	local r = table.clone(res :: any)
	r.prix = 0
	r.total = TutoParcours.QTE_EPEE
	r.composition = {{TutoParcours.MINERAI_EPEE, TutoParcours.QTE_EPEE}}
	return r
end

-- ===== Objectifs débutant (10/12) : la chaîne qui prend le relais du tuto =====
-- Après « TUTORIEL TERMINÉ ! », la même carte d'objectif enchaîne ces 5 buts courts, chacun récompensé par le serveur
-- (pièces, ParcoursTuto.lua). Progression dans profil.faits.objDeb (1 … OBJ_FIN ; OBJ_FIN = chaîne finie), point de
-- départ du « nouveau minerai » dans profil.faits.objDebMin (nombre de minerais découverts à ce moment-là).
-- Attribut joueur publié : « ObjectifDebutant » (numéro en cours, OBJ_FIN quand c'est fini, nil hors chaîne).
-- sautable : déjà rempli quand il devient le but en cours → sauté sans récompense (pioche déjà achetée, record atteint).
export type Objectif = {id: string, pieces: number, pioche: string?, metres: number?, sautable: boolean?}
local OBJECTIFS: {Objectif} = {
	-- 10/12 : la Cuivre passe en DERNIER : à la fin du tuto on n'a de quoi acheter que la Silex ; les objectifs du
	-- milieu font miner (≈ 1 min 30) le temps de gagner le reste
	{id = "silex", pieces = 20, pioche = "Pierre", sautable = true}, -- Pioche de Silex chez Liesel
	{id = "profondeur", pieces = 25, metres = 20, sautable = true}, -- record de profondeur (RemonterMine : faits.recordMine)
	{id = "minerai", pieces = 25}, -- un minerai jamais miné (Donnees.decouvrirMinerai)
	{id = "margot", pieces = 30}, -- aller voir Margot à la taverne (quêtes de la Guilde)
	{id = "cuivre", pieces = 40, pioche = "Cuivre", sautable = true}, -- Pioche de Cuivre chez Liesel : fin de la chaîne
}
TutoParcours.OBJECTIFS = OBJECTIFS
TutoParcours.OBJ_FIN = #TutoParcours.OBJECTIFS + 1
TutoParcours.DISTANCE_MARGOT = 14 -- studs : « Va voir Margot » est rempli à cette distance

-- ===== Lieux (même découpage que l'ancien tutoriel) =====
-- village, caverne (grande mine sous la montagne, tunnels et quai), mine (mine privée), grotte (expédition)
function TutoParcours.lieu(p: Vector3): string
	if p.X > 1000 then return "mine" end
	if p.X < -1800 then return "grotte" end
	if p.Y < -20 and p.Y > -120 and p.X > -115 and p.X < 115 and p.Z > -520 and p.Z < -195 then return "caverne" end
	return "village"
end

return TutoParcours
