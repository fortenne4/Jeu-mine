--!strict
-- Parcours du tutoriel principal · MODULE PARTAGÉ (refonte du 07/12)
-- Source unique des étapes, des 4 minerais du tunnel privé et de la recette de la première épée, pour le serveur
-- (ParcoursTuto.lua : progression validée et sauvegardée) et le client (Tutoriel.client : flèches, contours, « ! »,
-- focus des interfaces de Brom, du sac et de Gaspard).
--
-- Déroulement (11/12 : la boucle miner → vendre → devenir plus fort → miner mieux passe avant l'épée) : Margot accueille
-- (scène tutoIntro) → wagonnet → tunnel privé n° 1 → 4 minerais autour de la descente, le dernier en Argent → remontée →
-- tout vendre à Gaspard (de quoi payer la Silex) → Pioche de Silex chez Liesel → retour à la mine, 3 minerais avec la
-- nouvelle pioche → Brom forge l'Épée de charbon (gratuite, 3 charbons) → l'équiper → fin → objectifs débutant.
--
-- Étape sauvegardée dans profil.faits.tuto (nombre, champ existant : pas de changement de format) :
--   1 intro · 2 minage · 3 retour · 4 forge · 5 equiper · 6 vente · 7 fini · 8 pioche · 9 reminer.
-- Ces numéros ne changent jamais (profils sauvegardés) ; l'ordre de jeu est donné par SUITE.
-- Minerais du tuto déjà cassés : profil.faits.tutoMin (masque de bits, 1 bit par minerai : jamais régénérés).
-- Épée du tuto : profil.faits.tutoEpee (identifiant de l'objet forgé) ; première vente faite : faits.tutoVendu (1) ;
-- minerais cassés à l'étape « reminer » : faits.tutoReminer (nombre).
-- Attributs joueur publiés par le serveur : « TutoEtape » (id d'étape, « aucun » hors tuto), « TutoMinerais » (masque),
-- « TutoEpee » (id de l'épée, texte), « TutoReminer » (minerais cassés avec la Silex).

local TutoParcours = {}

TutoParcours.ETAPES = {"intro", "minage", "retour", "forge", "equiper", "vente", "fini", "pioche", "reminer"}
TutoParcours.NUMERO = {} :: {[string]: number}
for i, id in TutoParcours.ETAPES do
	TutoParcours.NUMERO[id] = i
end
TutoParcours.FINI = TutoParcours.NUMERO.fini
-- 12/12 : Brom (forge, équiper) AVANT le retour à la mine avec la Silex : un aller-retour mine → village en moins, et le
-- tuto finit dans la mine, là où commence l'objectif suivant (-20 m). Les transitions de ParcoursTuto ne dépendent pas
-- de l'ordre (chacun fait seulement ce qui lui manque : épée ou minerais) : les tutos commencés avant suivent.
TutoParcours.SUITE = {"intro", "minage", "retour", "vente", "pioche", "forge", "equiper", "reminer", "fini"} -- ordre de jeu
TutoParcours.RANG = {} :: {[string]: number}
for i, id in TutoParcours.SUITE do
	TutoParcours.RANG[id] = i
end
TutoParcours.PIOCHE = "Pierre" -- première pioche achetée pendant le tuto (Silex)
TutoParcours.NB_REMINER = 3 -- minerais à casser avec elle
TutoParcours.AUCUN = "aucun" -- valeur de « TutoEtape » pour un joueur qui ne suit pas le tuto

-- ===== Les 4 minerais du tunnel privé =====
-- 11/12 : 4 au lieu de 7 (33 % des joueurs partaient avant le 7e). Avec le charbon du rocher d'accueil :
-- 6 + 6 + 20 + 20 + 40 = 92 pièces ; Gaspard ajoute sa prime de première vente (ParcoursTuto.surVente) jusqu'au prix de
-- la Silex (150). Pas d'Or au tuto : un minerai rare doit rester une découverte. L'Argent, brillant, finit la série.
-- Posés naturellement tout autour de la descente ouverte (MinePrivee, mode tuto), en surface : rien à creuser.
-- Disposition fixe (08/12) : mur de droite, sol, paroi du fond, mur de gauche, à des profondeurs et hauteurs variées.
-- Ordre = ordre de minage : de droite (index 1) à gauche (index 4), vu depuis l'entrée de la mine.
-- i, k = case de la grille (Partage › GeometrieMine : i colonne, 1 = gauche ; k couche, profondeur) ; y = hauteur du
-- centre dans le repère de la mine (sol de la galerie à 0) : la rangée j en est déduite, même si le fond du massif bouge.
-- face = décalage (di, dj, dk) vers la case d'air devant le minerai (où le guidage amène le joueur).
-- Cases vérifiées contre la forme de la descente (|X| < 16, pente de 35°, sol vers Y = -11 en bas) :
-- toutes exposées, à portée de pioche (hauteur au-dessus du sol entre -1 et 3,5 studs).
TutoParcours.MINERAIS = {
	{id = "Charbon", i = 49, y = -1, k = 38, face = Vector3.new(-1, 0, 0)}, -- mur de droite, mi-pente
	{id = "Bronze", i = 46, y = -9, k = 44, face = Vector3.new(0, 1, 0)}, -- au sol, en bas à droite
	{id = "Bronze", i = 43, y = -7, k = 49, face = Vector3.new(0, 0, -1)}, -- paroi du fond, à droite
	{id = "Argent", i = 36, y = -9, k = 49, face = Vector3.new(0, 0, -1), pv = 4}, -- paroi du fond, à gauche : l'Argent, en dernier
} :: {{id: string, i: number, y: number, k: number, face: Vector3, pv: number?}}
TutoParcours.TOUS = 2 ^ #TutoParcours.MINERAIS - 1 -- masque complet (15)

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

-- Quantités ramassées dans le tunnel (Charbon 1, Bronze 2, Argent 1)
TutoParcours.QUANTITES = {} :: {[string]: number}
for _, m in TutoParcours.MINERAIS do
	TutoParcours.QUANTITES[m.id] = (TutoParcours.QUANTITES[m.id] or 0) + 1
end

-- ===== Première épée =====
-- Forgée par Brom avec 3 charbons (complétés par le serveur s'il en manque), sans pièces. Stats et modèle de l'Épée de charbon normale
-- (Forge.calculer avec la quantité requise), mais seulement QTE_EPEE charbons retirés du sac.
TutoParcours.TYPE_EPEE = "Epee"
TutoParcours.MINERAI_EPEE = "Charbon"
TutoParcours.QTE_EPEE = 3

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
	{id = "profondeur", pieces = 80, metres = 20, sautable = true}, -- 15/12 : 25 → 80 (la Cuivre demandait 5 à 7 min de minage) -- record de profondeur (RemonterMine : faits.recordMine)
	{id = "minerai", pieces = 100}, -- 15/12 : 25 → 100 -- un minerai jamais miné (Donnees.decouvrirMinerai)
	-- 12/12 : la Cuivre AVANT Margot (Margot obligeait à remonter au village en plein minage, puis à redescendre) :
	-- on vend et on achète au village, Margot est à côté. Sauvegardes : voir ParcoursTuto.numeroObjectif (objDebV 3)
	{id = "cuivre", pieces = 40, pioche = "Cuivre", sautable = true}, -- Pioche de Cuivre chez Liesel
	-- 15/12 : prime de mi-chemin (PRIME_CUIVRE) quand pièces + valeur du sac atteignent la moitié du prix
	{id = "margot", pieces = 30}, -- aller voir Margot à la taverne (quêtes de la Guilde)
	-- 11/12 : personne ne trouvait les grottes coop ; Brom les présente (Guide « invitationGrottes ») et la carte guide
	-- jusqu'au grand cercle violet de la caverne. Rempli en arrivant dans une grotte (seul ou en groupe) : fin de la chaîne
	{id = "grotte", pieces = 60},
}
TutoParcours.OBJECTIFS = OBJECTIFS
-- 14/12 : minerai gardé pour « Trouve un nouveau minerai ! ». Le 1er de cette liste que le joueur n'a jamais miné n'apparaît
-- pas dans sa mine avant cet objectif (avant : le Quartz était souvent déjà trouvé, il fallait descendre très bas), puis
-- MinePrivee en fait apparaître un dans la roche qu'il vient d'ouvrir, au bout de TROUS_SURPRISE trous creusés.
TutoParcours.RESERVES = {"Quartz", "Soufre", "Obsidienne", "Givrite"}
TutoParcours.TROUS_SURPRISE = 5
TutoParcours.PRIME_CUIVRE = 20 -- 15/12 : « +20, continue ! » à mi-chemin de la Cuivre (ParcoursTuto, faits.primeCuivre)
TutoParcours.OBJ_FIN = #TutoParcours.OBJECTIFS + 1
local NUMERO_GROTTE = 0
for i, o in OBJECTIFS do
	if o.id == "grotte" then NUMERO_GROTTE = i end
end
TutoParcours.NUMERO_GROTTE = NUMERO_GROTTE

-- 12/12 : grottes coop fermées tant que le tuto ou les objectifs AVANT « Explore une grotte ! » ne sont pas faits
-- (un joueur était allé en grotte avant son « nouveau minerai », puis la carte lui demandait d'y aller alors qu'il
-- l'avait déjà fait). Lit les attributs publiés par ParcoursTuto : « TutoEtape » et « ObjectifDebutant ».
-- Les joueurs hors chaîne (refusée, finie, anciens comptes) ne sont pas concernés.
function TutoParcours.grottesFermees(joueur: Player): boolean
	local e = joueur:GetAttribute("TutoEtape")
	if type(e) == "string" and e ~= "fini" and e ~= TutoParcours.AUCUN then return true end
	local n = joueur:GetAttribute("ObjectifDebutant")
	return type(n) == "number" and NUMERO_GROTTE > 0 and n < NUMERO_GROTTE
end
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
