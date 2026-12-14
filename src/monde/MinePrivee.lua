-- Mine privée : une galerie par joueur, construite en Parts (pas en terrain) pour être creusée.
-- Galerie étayée, torches, rail et wagonnet, creusée dans un massif de roche en blocs de 2 studs.
-- Au bout de la galerie, une descente ouverte mène à la zone de minage.
-- 8 couches de minage selon la profondeur (Partage › CouchesMine) : couleur de roche, minerais, pioche requise.
-- Grille virtuelle côté serveur : le massif est plein par défaut, on ne stocke que les cases CREUSÉES ;
-- seules les cases pleines EXPOSÉES (voisines de l'air) existent en Parts (tag « BlocMine », attributs
-- Colonne / Ligne / Couche) ; creuser fait apparaître les voisines.
-- Minerais : nœuds enfouis (le même modèle que la mine publique, Partage › MineraisModeles), créés seulement
-- quand une case voisine est à l'air ; la roche ne paie rien, on casse le nœud à la pioche (tag « Minerai »).
-- Repère local : sol de la galerie à Y = 0, le joueur regarde vers -Z.
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Partage = game:GetService("ReplicatedStorage"):WaitForChild("Partage")
local MineraisModeles = require(Partage:WaitForChild("MineraisModeles"))
local CouchesMine = require(Partage:WaitForChild("CouchesMine"))
local TutoParcours = require(Partage:WaitForChild("TutoParcours")) -- minerais fixes du tutoriel (08/12)
-- Grille du massif et forme du trou d'un coup : partagées avec le client (FrappeLocale, bloc cassé sans attendre)
local G = require(Partage:WaitForChild("GeometrieMine"))
local D = require(script.Parent.Disposition)
local O = require(script.Parent.Outils)
local B = require(script.Parent.Batiments)
local Cercle = require(script.Parent.CercleLumineux)
local DecorsPoches = require(script.Parent.DecorsPoches) -- décors des poches cachées (13/12)
local RocheCouches = require(script.Parent.RocheCouches) -- apparence de la roche par couche (14/12)
local M, C = O.M, O.C

local MinePrivee = {}

MinePrivee.TAILLE_BLOC = G.TAILLE_BLOC
MinePrivee.ZONE_COUP = Vector3.new(4.5, 5.5, 3) -- ancienne zone d'un coup (plus utilisée : trous alignés sur la grille, voir creuser)

local T = MinePrivee.TAILLE_BLOC
local FACTEUR_LARGEUR_TUNNELS = 1.5       -- réduction de largeur, sans changer hauteur ni longueur
local LARGEUR = 32 / FACTEUR_LARGEUR_TUNNELS -- intérieur de la galerie (X)
local LARGEUR_MASSIF = G.LARGEUR_MASSIF   -- intérieur du massif (X)
local HAUTEUR = G.HAUTEUR_GALERIE         -- hauteur de la galerie
local Z_ARRIERE = G.Z_ARRIERE              -- paroi derrière le point d'apparition
local LONGUEUR_GALERIE = 56
local Z_MUR = Z_ARRIERE - LONGUEUR_GALERIE
local Y_BAS = G.Y_BAS                      -- roche-mère au fond du massif (507 m sous la galerie)
-- Marge de roche minable entre la galerie / la descente et la roche-mère (3 blocs) : la galerie est creusée DANS
-- le massif, qui l'entoure sur les côtés, au-dessus et derrière
local Y_HAUT = G.Y_HAUT                    -- 20 : haut du massif (plafond de la galerie 12..14 + 3 blocs)
local Z_AVANT = G.Z_AVANT                  -- 16 : avant du massif (fond arrière de la galerie 8..10 + 3 blocs)
local Z_FOND = G.Z_FOND
local LONGUEUR_PENTE = 32                 -- longueur horizontale de la descente ouverte
local DENIVELE_PENTE = 16 * math.tan(math.rad(35))
local PENTE = DENIVELE_PENTE / LONGUEUR_PENTE
local LARGEUR_PENTE = 48 / FACTEUR_LARGEUR_TUNNELS -- descente ouverte, même réduction que la galerie
local Z_RETOUR = 1.5                      -- cercle de sortie (anneau r 5.5)
local Z_APPARITION = -7

-- Grille : Colonne i (X, 1 = gauche vu du joueur), Ligne j (Y, 1 = bas), Couche k (profondeur, 1 = avant du massif,
-- derrière la galerie). Les cases de la galerie (intérieur, murs, sol, plafond) ne font pas partie du massif.
local NX, NY, NZ = G.NX, G.NY, G.NZ
MinePrivee.COLONNES, MinePrivee.LIGNES, MinePrivee.COUCHES = NX, NY, NZ

-- Repères pour les autres scripts (RemonterMine.server) : repère local de mine.base
MinePrivee.LIMITES = {
	demiLargeur = LARGEUR_MASSIF / 2 + 4,
	zMin = Z_FOND - 10,
	zMax = Z_AVANT + 6,
	yMin = Y_BAS - 15,
	yMax = Y_HAUT + 6,
}

-- Nœuds de minerai enfouis et roche : selon la COUCHE de minage (Partage › CouchesMine, profondeur en m =
-- blocs sous le sol de la galerie). Le massif est découpé en paquets de 3 × 3 × 3 cases : chaque paquet abrite
-- au plus UN nœud, tiré dans les minerais de sa couche (tirage déterministe nouveau à chaque visite).
-- id = clé de MineraisModeles.VISUEL et de Forge.MINERAIS ; pv = CouchesMine.PV.
-- Creuser la roche d'une couche dépend de la Force du joueur (Partage › CouchesMine.FORCE_COUCHES, depuis le 08/12).
local PAQUET = 3
local PI_, PJ_ = NX // PAQUET + 2, NY // PAQUET + 2 -- dimensions de la grille des paquets (clé unique)
local ECHELLE_NOEUD = 0.8 -- le rocher (≈ 3 studs) tient dans sa case de 2 et mord un peu dans la roche autour

local PIERRE = Color3.fromRGB(116, 113, 110)
local PAROI = Color3.fromRGB(70, 66, 64)
local FLAMME = Color3.fromRGB(255, 170, 80)

local mines = {}   -- [joueur] = {modele, apparition, centreRetour, retour}
local occupes = {} -- [index d'emplacement] = true
local visites = 0  -- mines construites sur ce serveur (mélangé à la graine des nœuds)
local dossier

local function emplacement(i)
	local col = (i - 1) % D.MINES_PRIVEES_COLONNES
	local rang = (i - 1) // D.MINES_PRIVEES_COLONNES
	return D.MINES_PRIVEES_ORIGINE + Vector3.new(col * D.MINES_PRIVEES_ECART, 0, -rang * D.MINES_PRIVEES_ECART_Z)
end

-- Roche-mère : couche INMINABLE sur les 6 faces de la zone de minage, derrière au moins 3 blocs de roche minable
-- autour de la galerie et de la descente (MARGE). Pavés presque noirs reconnaissables au premier coup d'œil
-- (aucune couche de minage n'utilise ce matériau ni cette teinte). Ces Parts sont hors de la grille : la pioche
-- n'y retire rien (MinePrivee.creuser ne touche que les cases du massif).
local ROCHE_MERE = Color3.fromRGB(30, 30, 36)
local EPAISSEUR_MERE = 4

local function rocheMere(m, taille, cf, nom)
	local p = O.bloc(m, taille, cf, ROCHE_MERE, M.Pierre, nom)
	p:SetAttribute("Inminable", true)
	return p
end

-- Coque fermée et indestructible : galerie + boîte de roche-mère autour du massif (on ne peut pas tomber dans le vide)
local function coque(m, base)
	local E = EPAISSEUR_MERE
	-- Galerie (creusée dans le massif) : plafond, murs, fond arrière et sol de 2 studs ; ces cases-là sont hors massif
	local longueurGalerie = Z_ARRIERE + 2 - Z_MUR
	local zg = Z_MUR + longueurGalerie / 2
	O.bloc(m, Vector3.new(LARGEUR + 4, 2, longueurGalerie), base * CFrame.new(0, HAUTEUR + 1, zg), PAROI, M.Roche, "Plafond")
	for _, s in {-1, 1} do
		O.bloc(m, Vector3.new(2, HAUTEUR, longueurGalerie), base * CFrame.new(s * (LARGEUR / 2 + 1), HAUTEUR / 2, zg), PAROI, M.Roche, "Mur")
	end
	O.bloc(m, Vector3.new(LARGEUR + 4, 2, longueurGalerie), base * CFrame.new(0, -1, zg), Color3.fromRGB(78, 72, 66), M.Ardoise, "Sol")
	O.bloc(m, Vector3.new(LARGEUR, HAUTEUR, 2), base * CFrame.new(0, HAUTEUR / 2, Z_ARRIERE + 1), PAROI, M.Roche, "FondArriere")
	-- Massif (de Z_AVANT à Z_FOND, de Y_BAS à Y_HAUT) : boîte de roche-mère sur les 6 faces
	local L, H = Z_AVANT - Z_FOND, Y_HAUT - Y_BAS
	local zm, yc = (Z_AVANT + Z_FOND) / 2, (Y_HAUT + Y_BAS) / 2
	for _, s in {-1, 1} do
		rocheMere(m, Vector3.new(E, H + 2 * E, L + 2 * E), base * CFrame.new(s * (LARGEUR_MASSIF / 2 + E / 2), yc, zm), "RocheMereCote")
	end
	rocheMere(m, Vector3.new(LARGEUR_MASSIF, E, L + 2 * E), base * CFrame.new(0, Y_BAS - E / 2, zm), "RocheMereFond")
	rocheMere(m, Vector3.new(LARGEUR_MASSIF, E, L + 2 * E), base * CFrame.new(0, Y_HAUT + E / 2, zm), "RocheMerePlafond")
	rocheMere(m, Vector3.new(LARGEUR_MASSIF, H, E), base * CFrame.new(0, yc, Z_FOND - E / 2), "RocheMereBout")
	rocheMere(m, Vector3.new(LARGEUR_MASSIF, H, E), base * CFrame.new(0, yc, Z_AVANT + E / 2), "RocheMereAvant")
end

-- Moellons irréguliers qui dépassent des parois de la galerie (aspect « roche taillée en blocs »)
local function moellons(m, base, rng)
	for _ = 1, 40 do
		local s = rng:NextNumber(2, 3.6)
		local z = rng:NextNumber(Z_MUR + 1, Z_ARRIERE - 1)
		local teinte = PAROI:Lerp(PIERRE, rng:NextNumber(0, 0.7))
		local cf
		if rng:NextNumber() < 0.7 then
			local cote = if rng:NextNumber() < 0.5 then -1 else 1
			cf = CFrame.new(cote * (LARGEUR / 2 + s / 2 - 0.6), rng:NextNumber(1, HAUTEUR - 1), z)
		else
			cf = CFrame.new(rng:NextNumber(-LARGEUR / 2 + 2, LARGEUR / 2 - 2), HAUTEUR + s / 2 - 0.5, z)
		end
		O.decor(O.bloc(m, Vector3.new(s, s, s), base * cf, teinte, if rng:NextNumber() < 0.5 then M.Ardoise else M.Pierre, "Moellon"))
	end
	for _ = 1, 8 do
		local w = rng:NextNumber(3, 6)
		O.decor(O.bloc(m, Vector3.new(w, 0.06, w * 0.7), base * CFrame.new(rng:NextNumber(-LARGEUR / 2 + 3, LARGEUR / 2 - 3), 0.03, rng:NextNumber(Z_MUR + 2, Z_ARRIERE - 2))
			* CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), C.Terre:Lerp(PAROI, 0.4), M.Terre, "Terre"))
	end
end

local function torche(m, base, cote, z)
	local tige = base * CFrame.new(cote * (LARGEUR / 2 - 1.4), 7, z) * CFrame.Angles(0, 0, cote * math.rad(22))
	O.decor(O.bloc(m, Vector3.new(0.35, 1.6, 0.35), tige, C.Bois, M.Bois, "Torche"))
	local flamme = O.decor(O.bloc(m, Vector3.new(0.5, 0.5, 0.5), tige * CFrame.new(0, 0.95, 0), FLAMME, M.Neon, "Flamme"))
	O.lumiere(flamme, FLAMME, 1.5, 18)
	O.etincelles(flamme, FLAMME, 2)
end

-- Étais tous les 6 studs : deux poteaux, un chapeau et deux jambes de force
local function etais(m, base)
	local x = LARGEUR / 2 - 0.6
	local i = 0
	for z = Z_ARRIERE - 2, Z_MUR + 1, -6 do
		for _, s in {-1, 1} do
			O.bloc(m, Vector3.new(1.2, HAUTEUR, 1.2), base * CFrame.new(s * x, HAUTEUR / 2, z), C.Bois, M.Bois, "Poteau")
			O.decor(O.bloc(m, Vector3.new(0.8, 3.2, 0.8), base * CFrame.new(s * (x - 1.3), HAUTEUR - 1.9, z) * CFrame.Angles(0, 0, s * math.rad(45)),
				C.Bois, M.Bois, "JambeDeForce"))
		end
		O.bloc(m, Vector3.new(LARGEUR, 1.2, 1.4), base * CFrame.new(0, HAUTEUR - 0.6, z), C.BoisFonce, M.Bois, "Chapeau")
		i += 1
		torche(m, base, if i % 2 == 0 then 1 else -1, z)
	end
	torche(m, base, 1, Z_MUR + 2) -- dernier étai éclairé des deux côtés : le mur reste lisible
end

-- Bout de voie étroite, côté droit, avec un petit wagonnet de charbon (65 %)
local ECHELLE_WAGON = 0.65
local function rail(m, base, rng)
	local x, z0, z1 = LARGEUR / 2 - 3.5, -5.5, Z_MUR + 0.5
	local L = z0 - z1
	for _, dx in {-1.6, 1.6} do
		O.decor(O.bloc(m, Vector3.new(0.25, 0.3, L), base * CFrame.new(x + dx, 0.48, (z0 + z1) / 2), Color3.fromRGB(87, 68, 54), M.Rouille, "Rail"))
	end
	for z = z0 - 0.6, z1 + 0.4, -1.8 do
		O.decor(O.bloc(m, Vector3.new(4.2, 0.3, 0.8), base * CFrame.new(x, 0.15, z), Color3.fromRGB(70, 47, 32), M.Planches, "Traverse"))
	end
	O.bloc(m, Vector3.new(4.2, 0.9, 0.8), base * CFrame.new(x, 0.45, z0 + 0.3), C.BoisFonce, M.Bois, "Heurtoir")
	local wagon = B.wagonnet(m, base * CFrame.new(x, 0, -13), Color3.fromRGB(34, 34, 38), rng)
	wagon:ScaleTo(ECHELLE_WAGON)
	wagon:PivotTo(wagon:GetPivot() - Vector3.new(0, 3.1 * (1 - ECHELLE_WAGON), 0)) -- roues sur les rails
end

local function details(m, base, joueur)
	local x = -LARGEUR / 2 + 2
	B.caisse(m, base * CFrame.new(x - 0.1, 0, -9) * CFrame.Angles(0, 0.15, 0))
	B.caisse(m, base * CFrame.new(x, 2.6, -8.9) * CFrame.Angles(0, -0.3, 0), 1.8)
	B.tonneau(m, base * CFrame.new(x, 0, -14.5))
	-- Pioche plantée dans le sol, près du mur
	local p = base * CFrame.new(x + 1.6, 0.6, -16.5) * CFrame.Angles(0, 0.7, 0) * CFrame.Angles(math.rad(35), 0, 0)
	O.decor(O.bloc(m, Vector3.new(0.35, 0.35, 2.6), p, Color3.fromRGB(150, 154, 162), M.Metal, "TetePioche"))
	O.decor(O.bloc(m, Vector3.new(0.3, 3.6, 0.3), p * CFrame.new(0, 1.8, 0), C.Bois, M.Bois, "ManchePioche"))
	-- Toiles d'araignée dans les coins du plafond
	for _, t in {{-1, -4}, {1, 3}} do
		local centre = base * CFrame.new(t[1] * (LARGEUR / 2 - 0.05), HAUTEUR - 0.4, t[2])
		for k = 0, 3 do
			local fil = O.decor(O.bloc(m, Vector3.new(0.04, 0.04, 3.2), centre * CFrame.Angles(k * math.pi / 4, 0, 0), Color3.fromRGB(225, 225, 225), M.Tissu, "Toile"))
			fil.Transparency = 0.35
		end
	end
	-- Panneau au-dessus de la sortie
	local panneau = O.bloc(m, Vector3.new(8, 1.8, 0.3), base * CFrame.new(0, 9.2, Z_ARRIERE - 0.15), C.Bois, M.Planches, "Panneau")
	O.texte(panneau, Enum.NormalId.Front, "Mine de " .. joueur.DisplayName)
end

-- ================= Massif de blocs (grille virtuelle) =================

local function indice(i, j, k)
	return i + (j - 1) * NX + (k - 1) * NX * NY
end

local centreCase = G.centreCase
local dansGrille = G.dansGrille

-- Cases de la galerie (intérieur + murs, sol, plafond, fond arrière) : hors massif, jamais de bloc ni de creusage
local function dansGalerie(c: Vector3)
	return c.Z > Z_MUR and c.Z < Z_ARRIERE + 2 and math.abs(c.X) < LARGEUR / 2 + 2 and c.Y > -2 and c.Y < HAUTEUR + 2
end
local function interieurGalerie(c: Vector3)
	return c.Z > Z_MUR and c.Z < Z_ARRIERE and math.abs(c.X) < LARGEUR / 2 and c.Y > 0 and c.Y < HAUTEUR
end

-- Au départ : une descente ouverte (sol et plafond en pente) au bout de la galerie, à peine plus large qu'elle :
-- la roche minable l'entoure de tous côtés ; tout le reste est plein
local K_OUVERT = (Z_AVANT - Z_MUR + LONGUEUR_PENTE) // T + 1 -- dernière couche k touchée par la descente
local function ouverteAuDepart(c: Vector3)
	local d = Z_MUR - c.Z
	local s = -PENTE * d
	return d >= 0 and d <= LONGUEUR_PENTE and math.abs(c.X) < LARGEUR_PENTE / 2 and c.Y > s and c.Y < s + HAUTEUR
end

local function estPleine(mine, i, j, k)
	if mine.creuses[indice(i, j, k)] then return false end
	local c = centreCase(i, j, k)
	return not dansGalerie(c) and not ouverteAuDepart(c)
end

local VOISINS = {Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1)}

-- Hors grille : roche-mère (jamais de l'air). Dans la galerie : seul son intérieur est de l'air.
local function estAir(mine, i, j, k)
	if not dansGrille(i, j, k) then return false end
	local c = centreCase(i, j, k)
	if dansGalerie(c) then return interieurGalerie(c) end
	return mine.creuses[indice(i, j, k)] == true or ouverteAuDepart(c)
end

local function expose(mine, i, j, k)
	for _, v in VOISINS do
		if estAir(mine, i + v.X, j + v.Y, k + v.Z) then return true end
	end
	return false
end

-- Nœud du paquet (I, J, K) : case et minerai tirés une fois (mémorisés) ; décalage 1 ou 2 dans le paquet,
-- donc deux nœuds ne sont jamais collés
-- Profondeur (m) d'une case, avec une petite ondulation : les limites entre couches ne sont pas des plans parfaits
local coucheCase = G.coucheCase

-- Minerais de chaque couche : {id, chance, pv}
local MINERAIS_COUCHE = {}
for c, couche in CouchesMine.LISTE do
	MINERAIS_COUCHE[c] = {}
	for _, e in couche.minerais do
		table.insert(MINERAIS_COUCHE[c], {id = e[1], chance = e[2], pv = CouchesMine.PV[e[1]] or 2})
	end
end

-- ===== Veines (phase 3 du ressenti du minage, 07/12) =====
-- Les nœuds suivent des filons : un bruit lent (champVeine) dessine des nappes minces dans le massif (PART_VEINE de
-- l'espace). Dans une nappe, un paquet a VEINE[c].dedans fois plus de chances d'avoir un nœud ; ailleurs
-- VEINE[c].dehors fois. Les deux facteurs sont calculés pour que la MOYENNE reste celle de CouchesMine (économie
-- inchangée) : autant de minerai qu'avant, mais groupé ; on suit un filon d'un nœud au suivant. Couches riches en
-- minerais communs (somme des chances élevée) : le groupement est plus faible (une chance ne dépasse pas 1).
-- Le type de minerai est le même dans toute une région (REGION_VEINE cases) : un filon de Charbon reste du Charbon.
-- Autour des nappes (PART_MOUCHETE de l'espace), la roche est mouchetée de la couleur du filon (creerBloc, attribut
-- « Veine », MouchetureRoche.client) : un indice pour savoir où creuser.
local ECHELLE_VEINE = 7 -- cases (taille des ondulations des nappes)
local PART_VEINE = 0.12
local PART_MOUCHETE = 0.16
local GROUPEMENT = 6 -- facteur visé dans les nappes
local REGION_VEINE = 10
-- Seuils du champ (|bruit|) qui donnent ces parts, mesurés sur le bruit lui-même
local SEUIL_VEINE, SEUIL_MOUCHETE = (function()
	local r = Random.new(20261207)
	local valeurs = {}
	for x = 1, 6000 do
		valeurs[x] = math.abs(math.noise(r:NextNumber(0, 500), r:NextNumber(0, 500), r:NextNumber(0, 500)))
	end
	table.sort(valeurs)
	return valeurs[math.floor(6000 * PART_VEINE)], valeurs[math.floor(6000 * PART_MOUCHETE)]
end)()

local function champVeine(mine, i, j, k): number
	local o = mine.decalageVeine
	return math.abs(math.noise(i / ECHELLE_VEINE + o.X, j / ECHELLE_VEINE + o.Y, k / ECHELLE_VEINE + o.Z))
end

local CHANCE_COUCHE = {} -- somme des chances de chaque couche
local VEINE = {} -- [couche] = {dedans, dehors}
for c, liste in MINERAIS_COUCHE do
	local t = 0
	for _, def in liste do t += def.chance end
	CHANCE_COUCHE[c] = t
	local dedans = if t > 0 then math.min(GROUPEMENT, 1 / t) else 1
	VEINE[c] = {dedans = dedans, dehors = (1 - PART_VEINE * dedans) / (1 - PART_VEINE)}
end
MinePrivee.VEINE = VEINE

-- Minerai de la région de cette case (tirage fixe par région et par visite), pondéré par les chances de la couche
local function mineraiRegion(mine, i, j, k)
	local c = coucheCase(i, j, k)
	local liste, total = MINERAIS_COUCHE[c], CHANCE_COUCHE[c]
	if not liste or total <= 0 then return nil end
	-- minerai gardé pour l'objectif débutant « nouveau minerai » : un autre de la couche prend sa place (autant de nœuds)
	local reserve = mine.reserve
	if reserve then
		for _, def in liste do
			if def.id == reserve then total -= def.chance end
		end
		if total <= 1e-6 then return nil end
	end
	local R = REGION_VEINE
	local cle = (i - 1) // R + ((j - 1) // R) * 64 + ((k - 1) // R) * 64 * 512
	local tirage = Random.new(mine.germe + 7919 * cle + 17):NextNumber() * total
	local dernier = nil
	for _, def in liste do
		if def.id == reserve then continue end
		if tirage < def.chance then return def end
		tirage -= def.chance
		dernier = def
	end
	return dernier
end

local function noeudDuPaquet(mine, I, J, K)
	local cle = I + J * PI_ + K * PI_ * PJ_
	local n = mine.paquets[cle]
	if n == nil then
		n = false
		local r = Random.new(mine.germe + cle)
		local i, j, k = I * PAQUET + r:NextInteger(1, 2), J * PAQUET + r:NextInteger(1, 2), K * PAQUET + r:NextInteger(1, 2)
		local tirage = r:NextNumber()
		if dansGrille(i, j, k) then
			local c = coucheCase(i, j, k)
			local facteur = if champVeine(mine, i, j, k) < SEUIL_VEINE then VEINE[c].dedans else VEINE[c].dehors
			if tirage < CHANCE_COUCHE[c] * facteur then
				local def = mineraiRegion(mine, i, j, k)
				if def then n = {indice = indice(i, j, k), def = def} end
			end
		end
		mine.paquets[cle] = n
	end
	return n
end

local function minerai(mine, i, j, k)
	local force = mine.forces[indice(i, j, k)] -- minerai de l'objectif débutant (surprise)
	if force then return force end
	-- Mine du tutoriel : seulement ses minerais fixes (Partage › TutoParcours), aucun nœud tiré au hasard
	if mine.tuto then return mine.tuto[indice(i, j, k)] end
	local n = noeudDuPaquet(mine, (i - 1) // PAQUET, (j - 1) // PAQUET, (k - 1) // PAQUET)
	return if n and n.indice == indice(i, j, k) then n.def else nil
end

local noeuds = {} -- [cœur] = {mine, n, i, j, k} : nœuds visibles, toutes mines confondues

-- Nœud enfoui : le rocher de la mine publique (même construction), réduit ; PV / Type comme là-bas
local function creerNoeud(mine, n, def, cf, i, j, k)
	local visuel = MineraisModeles.VISUEL[def.id]
	local modele, coeur = MineraisModeles.construire(def.id, cf * CFrame.new(0, -1.25 * visuel.taille, 0), Random.new(mine.germe + n), true)
	modele:ScaleTo(ECHELLE_NOEUD)
	for _, p in modele:GetChildren() do
		if p:IsA("BasePart") then p.CanQuery = p == coeur end -- la visée ne touche que le cœur
	end
	coeur:SetAttribute("Type", def.id)
	coeur:SetAttribute("Taille", visuel.taille * ECHELLE_NOEUD)
	coeur:SetAttribute("PV", def.pv)
	coeur:SetAttribute("PVMax", def.pv)
	coeur:SetAttribute("Proprietaire", mine.proprietaire)
	-- PiocheBraise (dégâts) et ViseurPioche.client ; minerais du tuto : toujours faciles (l'Argent est normalement du palier 2)
	coeur:SetAttribute("Palier", if def.tutoIndex then 1 else CouchesMine.palierMinerai(def.id))
	if def.tutoIndex then
		-- minerai du tutoriel : repéré par le guidage (Tutoriel.client), compté par ParcoursTuto, jamais doré,
		-- et cassable même sac plein (PiocheBraise) pour que le tuto ne bloque jamais
		coeur:SetAttribute("TutoIndex", def.tutoIndex)
		coeur:SetAttribute("Dore", false)
		if def.face then
			-- case d'air devant le minerai (monde) : le guidage y mène le joueur, quel que soit le mur ou le sol
			coeur:SetAttribute("TutoDevant", (mine.base * CFrame.new(centreCase(i, j, k) + def.face * T)).Position)
		end
	end
	modele.Parent = mine.massif
	CollectionService:AddTag(coeur, "Minerai")
	noeuds[coeur] = {mine = mine, n = n, i = i, j = j, k = k}
	return modele
end

local function creerBloc(mine, i, j, k)
	local n = indice(i, j, k)
	if mine.blocs[n] then return end
	local cf = mine.base * CFrame.new(centreCase(i, j, k))
	local def = minerai(mine, i, j, k)
	if def then
		mine.blocs[n] = creerNoeud(mine, n, def, cf, i, j, k)
		return
	end
	-- Roche propre à la couche (14/12, RocheCouches) : strates, colonnes, zones d'autres matières, veines
	local indexCouche = coucheCase(i, j, k)
	local couche = CouchesMine.LISTE[indexCouche]
	local teinte, materiau, reflet = RocheCouches.apparence(indexCouche, i, j, k, G.profondeurCase(i, j, k))
	-- près d'un filon : roche mouchetée, un peu teintée de la couleur du minerai (indice pour creuser)
	local filon = if not mine.tuto and champVeine(mine, i, j, k) < SEUIL_MOUCHETE then mineraiRegion(mine, i, j, k) else nil
	local visuel = filon and MineraisModeles.VISUEL[filon.id]
	if visuel then teinte = teinte:Lerp(visuel.couleur, 0.18) end
	local bloc = O.bloc(mine.massif, Vector3.new(T, T, T), cf, teinte, materiau, "BlocMine")
	if reflet > 0 then bloc.Reflectance = reflet end
	-- 13/12 (optimisation) : pas d'ombre projetée. La boîte de roche-mère (coque) ferme le massif sur ses 6 faces et
	-- coupe déjà le soleil ; les lumières de la mine n'ont pas d'ombres. Des milliers de petits blocs dans la carte
	-- d'ombres du soleil ne servaient qu'à coûter des images par seconde.
	bloc.CastShadow = false
	if filon then bloc:SetAttribute("Veine", filon.id) end
	bloc:SetAttribute("Colonne", i)
	bloc:SetAttribute("Ligne", j)
	bloc:SetAttribute("Couche", k)
	bloc:SetAttribute("Palier", couche.palier) -- ViseurPioche.client (affichage seulement)
	if mine.degats[n] then bloc:SetAttribute("Degats", mine.degats[n]) end -- fissures (FissuresBlocs.client)
	CollectionService:AddTag(bloc, "BlocMine")
	mine.blocs[n] = bloc
end

-- 12/12 : couche d'avance. Avant, les cases derrière un bloc n'avaient pas de Part tant qu'il était là : en cassant un
-- bloc d'un coup (pioche avancée), le client le cachait tout de suite (FrappeLocale) et on voyait une image de vide noir
-- avant que le serveur crée les voisines. Maintenant, chaque bloc exposé a déjà ses voisines pleines créées (cachées
-- derrière lui), marquées « Avance » : elles ne comptent pas comme visibles (retirer, FrappeLocale) tant qu'une case
-- d'air ne les touche pas. Pas de minerai d'avance (les repères ne doivent pas montrer un nœud pas encore découvert).
local function avancer(mine, i, j, k)
	for _, v in VOISINS do
		local a, b, c = i + v.X, j + v.Y, k + v.Z
		local n = indice(a, b, c)
		if dansGrille(a, b, c) and not mine.blocs[n] and estPleine(mine, a, b, c) and not minerai(mine, a, b, c) then
			creerBloc(mine, a, b, c)
			local bloc = mine.blocs[n]
			if bloc then bloc:SetAttribute("Avance", true) end
		end
	end
end

-- Case pleine voisine d'une case devenue de l'air : elle devient visible (créée, ou bloc d'avance révélé), et ses
-- propres voisines pleines sont préparées en avance
local ouvrirPoche -- (plus bas) poche cachée atteinte : ses parois et son décor apparaissent

local function exposer(mine, i, j, k)
	if not dansGrille(i, j, k) then return end
	local poche = mine.pocheDe and mine.pocheDe[indice(i, j, k)]
	if poche and not poche.ouverte then ouvrirPoche(mine, poche) end
	if not estPleine(mine, i, j, k) then return end
	local bloc = mine.blocs[indice(i, j, k)]
	if bloc then
		if bloc:GetAttribute("Avance") then bloc:SetAttribute("Avance", nil) end
	else
		creerBloc(mine, i, j, k)
	end
	avancer(mine, i, j, k)
end

-- ===== Poches cachées (13/12) =====
-- Dans chaque couche, POCHES_PAR_COUCHE cavités naturelles sont cachées dans la roche, près de là où l'on creuse
-- (autour de la descente). Leurs cases sont de l'air dès la construction (creuses), mais aucun bloc n'existe autour
-- tant qu'on n'a pas percé dedans : exposer() sur une case de poche l'ouvre (parois créées d'un coup, puis le décor de
-- la couche : monde/DecorsPoches). Forme : sol plat de 5 cases de rayon, murs droits sur 3 cases, voûte de 4 cases.
-- Tirées avec la graine de la visite : d'autres poches à chaque visite. Jamais dans la mine du tutoriel.
local POCHES_PAR_COUCHE = 4
local RAYON_POCHE, VOUTE_POCHE, MURS_POCHE = 5, 4, 3
local function placerPoches(mine)
	mine.pocheDe = {}
	mine.nombrePoches = 0
	if mine.tuto then return end
	local rng = Random.new(mine.germe + 11)
	local centres = {}
	for c, couche in CouchesMine.LISTE do
		local poses, essais = 0, 0
		while poses < POCHES_PAR_COUCHE and essais < 80 do
			essais += 1
			local d = rng:NextNumber(math.max(couche.debut, 8) + 8, couche.fin - 8)
			local i = rng:NextInteger(18, NX - 17)
			local j = math.floor((-d * T - Y_BAS) / T) + 1
			local k = rng:NextInteger(K_OUVERT + 9, K_OUVERT + 42)
			if not dansGrille(i, j - MURS_POCHE - 1, k) or coucheCase(i, j, k) ~= c then continue end
			local libre = true
			for _, x in centres do
				if (x - Vector3.new(i, j, k)).Magnitude < 14 then libre = false break end
			end
			if not libre then continue end
			table.insert(centres, Vector3.new(i, j, k))
			local poche = {i = i, j = j, k = k, couche = c, cellules = {}, ouverte = false}
			for di = -RAYON_POCHE, RAYON_POCHE do
				for dk = -RAYON_POCHE, RAYON_POCHE do
					for dj = -MURS_POCHE, VOUTE_POCHE do
						local h = math.max(dj, 0) / VOUTE_POCHE
						if (di * di + dk * dk) / (RAYON_POCHE * RAYON_POCHE) + h * h <= 1 then
							local n = indice(i + di, j + dj, k + dk)
							mine.creuses[n] = true
							mine.pocheDe[n] = poche
							table.insert(poche.cellules, Vector3.new(i + di, j + dj, k + dk))
						end
					end
				end
			end
			poses += 1
		end
	end
	mine.nombrePoches = #centres
end

ouvrirPoche = function(mine, poche)
	poche.ouverte = true
	for _, c in poche.cellules do
		for _, v in VOISINS do
			local a, b, d = c.X + v.X, c.Y + v.Y, c.Z + v.Z
			if mine.pocheDe[indice(a, b, d)] ~= poche then exposer(mine, a, b, d) end
		end
	end
	local sol = centreCase(poche.i, poche.j - MURS_POCHE, poche.k) - Vector3.new(0, T / 2, 0)
	DecorsPoches.construire(poche.couche, mine.modele, mine.base * CFrame.new(sol), mine.germe + poche.i * 7919 + poche.k * 31)
end

-- Nœud cassé par la pioche (PiocheBraise retire le tag à PV 0 ; la récompense passe par MineraiCasse) :
-- le rocher s'efface, la case devient creusée pour de bon, les voisines apparaissent
CollectionService:GetInstanceRemovedSignal("Minerai"):Connect(function(coeur)
	local info = noeuds[coeur]
	if not info then return end
	noeuds[coeur] = nil
	local mine = info.mine
	if not mine.modele.Parent or not coeur:GetAttribute("Casse") then return end
	local modele = mine.blocs[info.n]
	mine.blocs[info.n] = nil
	mine.creuses[info.n] = true
	if modele then
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") and d ~= coeur then
				d.CanCollide = false
				TweenService:Create(d, TweenInfo.new(0.35), {Transparency = 1, Size = d.Size * 0.5}):Play()
			end
		end
		Debris:AddItem(modele, 1.2)
	end
	for _, v in VOISINS do
		exposer(mine, info.i + v.X, info.j + v.Y, info.k + v.Z)
	end
end)

-- Laisse tourner le serveur pendant la construction d'une mine : au plus BUDGET s de travail d'affilée. Sans pause, chaque
-- entrée dans une mine figeait un instant tous les joueurs du serveur.
local BUDGET = 0.006
local function respirer(debut: number): number
	if os.clock() - debut < BUDGET then return debut end
	task.wait()
	return os.clock()
end

local function massif(mine)
	local f = Instance.new("Folder")
	f.Name = "MurDeBlocs"
	f.Parent = mine.modele
	mine.massif = f
	mine.creuses, mine.blocs, mine.paquets, mine.forces = {}, {}, {}, {}
	mine.degats = {} -- [case] = coups déjà reçus par une roche fendue (CouchesMine.coupsRoche)
	-- Seules les cases autour de la descente ouverte (au bout de la galerie) peuvent être exposées
	local J_PENTE = math.max(1, math.floor((-PENTE * LONGUEUR_PENTE - 6 - Y_BAS) / T))
	local exposees = {}
	local debut = os.clock()
	for k = 1, K_OUVERT + 1 do
		for j = J_PENTE, NY do -- en dessous de la descente ouverte, rien ne peut être exposé
			debut = respirer(debut)
			for i = 1, NX do
				if estPleine(mine, i, j, k) and expose(mine, i, j, k) then
					creerBloc(mine, i, j, k)
					table.insert(exposees, Vector3.new(i, j, k))
				end
			end
		end
	end
	for _, c in exposees do -- couche d'avance (voir avancer)
		avancer(mine, c.X, c.Y, c.Z)
		debut = respirer(debut)
	end
	-- Lueur douce au milieu de la descente (pas de torche dans la roche creusable)
	local lueur = O.decor(O.bloc(mine.modele, Vector3.new(0.2, 0.2, 0.2),
		mine.base * CFrame.new(0, -PENTE * LONGUEUR_PENTE / 2 + 6, Z_MUR - LONGUEUR_PENTE / 2), FLAMME, M.Lisse, "LueurPente"))
	lueur.Transparency = 1
	O.lumiere(lueur, FLAMME, 0.8, 22)
end

-- Retire les cases pleines dont le centre est dans la boîte orientée (repère local), s'il y a au moins
-- un bloc visible dedans ; fait apparaître les voisins devenus exposés. Au plus MAX_PAR_COUP cases.
-- Les cases de minerai restent (le nœud se casse à la pioche). Écart de palier (Partage › CouchesMine) : 1 = case
-- dure (retirée seulement si dur), ≥ 2 = case bloquée. Roche à son niveau : chaque coup compte (mine.degats, attribut
-- « Degats » du bloc) et la case ne part qu'au coup CouchesMine.coupsRoche. Renvoie le premier bloc retiré, le nombre de
-- cases retirées et le premier bloc seulement fendu ; trace reçoit bloquee (couche la plus dure qui bloque),
-- mur (bloc bloqué visible) et resiste (bloc dur visible).
local MAX_PAR_COUP = G.MAX_PAR_COUP
local function retirer(mine, boite: CFrame, taille: Vector3, palier: number, dur: boolean, trace, bonus: number)
	local demi = taille / 2
	local r = demi.Magnitude
	local p = boite.Position
	local i0, i1 = math.max(1, math.ceil((p.X - r + LARGEUR_MASSIF / 2) / T + 0.5)), math.min(NX, math.floor((p.X + r + LARGEUR_MASSIF / 2) / T + 0.5))
	local j0, j1 = math.max(1, math.ceil((p.Y - r - Y_BAS) / T + 0.5)), math.min(NY, math.floor((p.Y + r - Y_BAS) / T + 0.5))
	local k0, k1 = math.max(1, math.ceil((Z_AVANT - p.Z - r) / T + 0.5)), math.min(NZ, math.floor((Z_AVANT - p.Z + r) / T + 0.5))
	-- Tout le trou cède au même coup : celui du bloc visible le plus solide (sinon le trou partirait par
	-- morceaux, roche dense ou non, et ce qui casse ne correspondrait plus à ce que le joueur vise)
	local cases, coups, visible = {}, {}, false
	local coupsTrou, coupsCache = 0, 1
	for k = k0, k1 do
		for j = j0, j1 do
			for i = i0, i1 do
				if #cases < MAX_PAR_COUP and estPleine(mine, i, j, k) then
					local q = boite:PointToObjectSpace(centreCase(i, j, k))
					local partCase = mine.blocs[indice(i, j, k)]
					local aPart = partCase ~= nil and not partCase:GetAttribute("Avance") -- bloc d'avance : pas visible
					if math.abs(q.X) <= demi.X and math.abs(q.Y) <= demi.Y and math.abs(q.Z) <= demi.Z
						and not minerai(mine, i, j, k) then
						local c = coucheCase(i, j, k)
						local ecart = CouchesMine.ecartForce(CouchesMine.LISTE[c].palier, palier) -- palier = Force du joueur (08/12)
						local b = if aPart then partCase else nil
						if ecart >= 2 then
							if b then trace.bloquee, trace.mur = math.max(trace.bloquee or 0, c), trace.mur or b end
						elseif ecart == 1 and not dur then
							trace.resiste = trace.resiste or b
						else
							-- roche dure qui cède (passe « dur », après COUPS_DUR coups) : d'un coup
							local pv = if ecart <= 0 then CouchesMine.coupsRoche(CouchesMine.LISTE[c].palier, palier, i, j, k) else 1
							table.insert(cases, Vector3.new(i, j, k))
							table.insert(coups, if ecart <= 0 then 0 else 1) -- 0 : nombre de coups du trou (plus bas)
							visible = visible or aPart
							if ecart <= 0 and aPart then coupsTrou = math.max(coupsTrou, pv) end
							if ecart <= 0 then coupsCache = math.max(coupsCache, pv) end
						end
					end
				end
			end
		end
	end
	if not visible then return nil, 0, nil end
	if coupsTrou == 0 then coupsTrou = coupsCache end
	for x, v in coups do
		if v == 0 then coups[x] = coupsTrou end
	end
	local premier, fendu, retirees = nil, nil, {}
	for x, c in cases do
		local n = indice(c.X, c.Y, c.Z)
		local recus = (mine.degats[n] or 0) + 1 + bonus -- coup parfait : compte double
		local bloc = mine.blocs[n]
		if recus < coups[x] then
			mine.degats[n] = recus -- la roche se fend, elle tient encore
			if bloc then
				bloc:SetAttribute("Degats", recus)
				fendu = fendu or bloc
			end
		else
			mine.degats[n] = nil
			mine.creuses[n] = true
			mine.blocs[n] = nil
			table.insert(retirees, c)
			if bloc then
				if premier then bloc:Destroy() else premier = bloc; bloc.Parent = nil end
			end
		end
	end
	for _, c in retirees do
		for _, v in VOISINS do
			exposer(mine, c.X + v.X, c.Y + v.Y, c.Z + v.Z)
		end
	end
	mine.dernieres = retirees
	return premier, #retirees, fendu
end

-- ===== Minerai de l'objectif débutant « Trouve un nouveau minerai ! » (14/12) =====
-- Pendant cet objectif (mine.surprise = id), chaque trou creusé compte ; au bout de TROUS_SURPRISE, un bloc que le joueur
-- vient de découvrir, droit devant son trou, devient ce minerai : il le trouve où qu'il creuse. S'il ne le voit pas, un
-- autre arrive TROUS_RAPPEL trous plus tard. tutoIndex 0 : facile à casser et possible sac plein (PiocheBraise).
local TROUS_RAPPEL = 20
local function surprise(mine, joueurLocal: Vector3)
	local id, retirees = mine.surprise, mine.dernieres
	if not id or not retirees or #retirees == 0 then return end
	mine.trousSurprise = (mine.trousSurprise or TutoParcours.TROUS_SURPRISE) - 1
	if mine.trousSurprise > 0 then return end
	local milieu = Vector3.zero
	for _, c in retirees do milieu += centreCase(c.X, c.Y, c.Z) end
	milieu /= #retirees
	local sens = milieu - joueurLocal
	local cible = milieu + (if sens.Magnitude > 1e-3 then sens.Unit else Vector3.new(0, 0, -1)) * T * 1.5
	local choix: Vector3?, meilleur = nil, math.huge
	for _, c in retirees do
		for _, v in VOISINS do
			local i, j, k = c.X + v.X, c.Y + v.Y, c.Z + v.Z
			if dansGrille(i, j, k) and estPleine(mine, i, j, k) and not minerai(mine, i, j, k) and mine.blocs[indice(i, j, k)] then
				local d = (centreCase(i, j, k) - cible).Magnitude
				if d < meilleur then choix, meilleur = Vector3.new(i, j, k), d end
			end
		end
	end
	if not choix then return end -- que du vide ou des minerais autour : au prochain trou
	mine.trousSurprise = TROUS_RAPPEL
	local n = indice(choix.X, choix.Y, choix.Z)
	mine.forces[n] = {id = id, chance = 0, pv = math.min(CouchesMine.PV[id] or 3, 4), tutoIndex = 0}
	mine.degats[n] = nil
	mine.blocs[n]:Destroy()
	mine.blocs[n] = nil
	creerBloc(mine, choix.X, choix.Y, choix.Z)
end

-- « Pioche trop faible » : le client (CoucheMine.client) affiche la pioche requise pour cette couche
local avisMine = Instance.new("RemoteEvent")
avisMine.Name = "AvisMine"
avisMine.Parent = game:GetService("ReplicatedStorage")
local derniersAvis = {}
-- genre « pioche » (couche) / « minerai » (id) : un avis toutes les 1,5 s au plus ; « dur » (0..1) : à chaque coup
function MinePrivee.avertir(joueur, genre: string, valeur: any)
	if genre ~= "dur" then
		local t = os.clock()
		if t - (derniersAvis[joueur] or 0) < 1.5 then return end
		derniersAvis[joueur] = t
	end
	avisMine:FireClient(joueur, genre, valeur)
end
game:GetService("Players").PlayerRemoving:Connect(function(joueur) derniersAvis[joueur] = nil end)

-- Coup de pioche du joueur dans SA mine (serveur autoritaire). Trous alignés sur la grille, assez grands pour passer :
--   * devant : 2 blocs de large × 3 de haut (6 blocs), à hauteur des pieds quand on vise devant soi ;
--   * vers le bas (on vise ses pieds) : 2 × 2 blocs, sur 1 bloc de profondeur, 2 avec une pioche de palier ≥ 4 (Fer).
-- Surpuissance (SURPUISSANCE) : dans une couche plus facile que la pioche (écart = palier pioche − palier couche),
-- chaque coup va plus loin : jusqu'à 4 blocs vers le bas et 3 tranches devant. La largeur reste 2 (coût réseau :
-- c'est la profondeur qui fait descendre vite, pas la largeur). Une vieille couche se traverse donc en quelques coups.
-- On creuse la zone visée par le curseur (sol, plafond ou mur) ; sans roche visée : rien (coup dans le vide).
-- Renvoie le premier bloc retiré (sorti du jeu : l'appelant le détruit après les éclats) et le nombre de blocs retirés
-- (effets plus forts côté client), ou nil puis le bloc qui
-- résiste et true s'il est hors de portée de la pioche (écart de palier ≥ 2). Roche dure (écart 1) : elle cède
-- au bout de CouchesMine.COUPS_DUR coups qui n'ont rien retiré d'autre.
-- 5e valeur : un bloc seulement fendu par ce coup (roche à son niveau, CouchesMine.coupsRoche), même sans bloc retiré.
-- bonus : coups de plus portés par ce coup (1 pour un coup parfait, PiocheBraise.server)
function MinePrivee.creuser(joueur, racine: BasePart, vise: Vector3?, origine: Vector3?, bonus: number?)
	local mine = mines[joueur]
	if not mine or not mine.modele.Parent then return nil end
	local l = mine.base:PointToObjectSpace(racine.Position)
	if math.abs(l.X) > LARGEUR_MASSIF / 2 + 4 or l.Y < Y_BAS - 6 or l.Y > Y_HAUT + 6 or l.Z > Z_AVANT + 6 or l.Z < Z_FOND - 6 then return nil end
	local regard = mine.base:VectorToObjectSpace(racine.CFrame.LookVector) * Vector3.new(1, 0, 1)
	regard = if regard.Magnitude > 1e-3 then regard.Unit else Vector3.new(0, 0, -1)
	local palier = tonumber(joueur:GetAttribute("Force")) or 0 -- 08/12 : la Force ouvre les couches (CouchesMine.ecartForce)
	local normaleVisee: Vector3? = nil -- face du bloc touchée par le viseur (repère local)
	-- Viseur (distance déjà validée) : le serveur refait le rayon tête → point dans SA mine ; on ne garde
	-- que le premier bloc réellement touché (impossible de creuser à travers la roche)
	if vise and origine then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = {mine.modele}
		local trajet = vise - origine
		local hit = if trajet.Magnitude > 0.1 then workspace:Raycast(origine, trajet.Unit * (trajet.Magnitude + 2), params) else nil -- 10/12 : +2 (décalage client/serveur)
		local touche = hit and hit.Instance
		local dansMassif = touche and (touche.Parent == mine.massif or (touche.Parent and touche.Parent.Parent == mine.massif))
		vise = if dansMassif then hit.Position else nil
		normaleVisee = if dansMassif then mine.base:VectorToObjectSpace(hit.Normal) else nil
	end
	-- Forme du trou : Partage › GeometrieMine (même calcul chez le client, qui casse le bloc sans attendre)
	local origineL = if origine then mine.base:PointToObjectSpace(origine) else nil
	local viseL = if vise then mine.base:PointToObjectSpace(vise) else nil
	local boites = G.boites(l, regard, palier, origineL, viseL, normaleVisee)
	local trace = {}
	local function passe(dur: boolean)
		for _, boite in boites do
			local bloc, n, fendu = retirer(mine, boite[1], boite[2], palier, dur, trace, bonus or 0)
			if bloc or fendu then return bloc, n, fendu end
		end
		return nil, 0, nil
	end
	local bloc, nombre, fendu = passe(false)
	if not bloc and not fendu and trace.resiste then
		mine.effort = (mine.effort or 0) + 1
		if mine.effort < CouchesMine.COUPS_DUR then
			MinePrivee.avertir(joueur, "dur", mine.effort / CouchesMine.COUPS_DUR)
			return nil, trace.resiste, false
		end
		bloc, nombre, fendu = passe(true)
	end
	if bloc or fendu then
		if bloc then
			if (mine.effort or 0) > 0 then MinePrivee.avertir(joueur, "dur", 1) end
			mine.effort = 0
			surprise(mine, l)
		end
		return bloc, nil, nil, nombre, fendu
	end
	if trace.bloquee then
		MinePrivee.avertir(joueur, "pioche", trace.bloquee)
		return nil, trace.mur, true
	end
	return nil
end

-- Coup spécial de la pioche (Fracas, Onde de choc : PiocheBraise.server) : la roche autour de la case (i, j, k) cède
-- d'un coup, en cascade du centre vers l'extérieur (un anneau toutes les DELAI_ANNEAU s). rayon : en cases ; boule
-- (distance euclidienne) sinon cube. Seule la roche que la pioche casse à son niveau part (jamais la roche dure ou
-- bloquée, jamais un nœud de minerai : il apparaît, à casser à la pioche). Renvoie la liste des blocs visibles qui
-- vont partir {position, anneau, couleur, materiau} (pour les effets) ; surBloc(bloc) est appelé juste avant que
-- chaque bloc visible disparaisse (trouvailles).
local DELAI_ANNEAU = 0.07
local MAX_FRACAS = 60
function MinePrivee.fracas(joueur, i0: number, j0: number, k0: number, rayon: number, boule: boolean, surBloc: ((BasePart) -> ())?)
	local mine = mines[joueur]
	if not mine or not mine.modele.Parent then return {} end
	local force = tonumber(joueur:GetAttribute("Force")) or 0
	local R = math.ceil(rayon)
	local anneaux: {{Vector3}} = {}
	local visibles = {}
	local total = 0
	for di = -R, R do
		for dj = -R, R do
			for dk = -R, R do
				local d = if boule then math.sqrt(di * di + dj * dj + dk * dk) else math.max(math.abs(di), math.abs(dj), math.abs(dk))
				local i, j, k = i0 + di, j0 + dj, k0 + dk
				if d <= rayon + 1e-3 and total < MAX_FRACAS and dansGrille(i, j, k) and estPleine(mine, i, j, k)
					and not minerai(mine, i, j, k)
					and CouchesMine.ecartForce(CouchesMine.LISTE[coucheCase(i, j, k)].palier, force) <= 0 then
					local a = math.floor(d + 0.5) + 1
					anneaux[a] = anneaux[a] or {}
					table.insert(anneaux[a], Vector3.new(i, j, k))
					total += 1
					local b = mine.blocs[indice(i, j, k)]
					if b then
						table.insert(visibles, {position = b.Position, anneau = a, couleur = b.Color, materiau = b.Material})
					end
				end
			end
		end
	end
	local function retirerAnneau(cases: {Vector3})
		if not mine.modele.Parent or mines[joueur] ~= mine then return end
		local retirees = {}
		for _, c in cases do
			local n = indice(c.X, c.Y, c.Z)
			if estPleine(mine, c.X, c.Y, c.Z) then
				mine.degats[n] = nil
				mine.creuses[n] = true
				local b = mine.blocs[n]
				mine.blocs[n] = nil
				if b then
					if surBloc then pcall(surBloc, b) end
					b:Destroy()
				end
				table.insert(retirees, c)
			end
		end
		for _, c in retirees do
			for _, v in VOISINS do
				exposer(mine, c.X + v.X, c.Y + v.Y, c.Z + v.Z)
			end
		end
	end
	for a = 1, R + 2 do
		local cases = anneaux[a]
		if cases then
			if a == 1 then retirerAnneau(cases) else task.delay((a - 1) * DELAI_ANNEAU, retirerAnneau, cases) end
		end
	end
	return visibles
end

-- Objectif débutant « nouveau minerai » : fonction (joueur) → (id gardé ou nil, objectif en cours ?), posée par
-- ParcoursTuto. mine.reserve : ce minerai n'est plus tiré au hasard ; mine.surprise : il faut le faire apparaître.
MinePrivee.mineraiReserve = nil
local function appliquerReserve(mine, joueur)
	local id, enCours = nil, false
	if MinePrivee.mineraiReserve then id, enCours = MinePrivee.mineraiReserve(joueur) end
	mine.reserve = id
	mine.surprise = if enCours then id else nil
end
-- L'étape du tuto ou l'objectif a changé (ParcoursTuto.publier) : la mine déjà construite suit
function MinePrivee.majReserve(joueur)
	local mine = mines[joueur]
	if mine then appliquerReserve(mine, joueur) end
end

local function construire(joueur, index)
	if not dossier or not dossier.Parent then
		dossier = Instance.new("Folder")
		dossier.Name = "MinesPrivees"
		dossier.Parent = workspace
	end
	local base = CFrame.new(emplacement(index))
	local rng = Random.new(joueur.UserId % 100000 + index)
	local m = Instance.new("Model")
	m.Name = "MinePrivee_" .. joueur.UserId
	m:SetAttribute("Proprietaire", joueur.UserId)
	m:SetAttribute("Emplacement", index)
	m:SetAttribute("Base", base) -- repère local (CoucheMine.client : profondeur et couche)
	O.atomique(m) -- arrive en entier chez le joueur : pas de sol manquant à l'arrivée
	coque(m, base)
	moellons(m, base, rng)
	etais(m, base)
	rail(m, base, rng)
	details(m, base, joueur)
	-- Graine des NŒUDS (la roche ne dépend pas d'elle) : change à chaque visite, sinon on refarme les mêmes nœuds
	visites += 1
	local visite = (os.time() + visites) % 1000
	local mine = {modele = m, base = base, germe = ((joueur.UserId % 1000003) + visite * 1000003) * 131072, proprietaire = joueur.UserId}
	local rv = Random.new(mine.germe + 3)
	mine.decalageVeine = Vector3.new(rv:NextNumber(0, 400), rv:NextNumber(0, 400), rv:NextNumber(0, 400)) -- filons de cette visite
	-- Tutoriel (08/12) : tant que le joueur n'a pas cassé ses premiers minerais, sa mine ne contient QUE ceux qui
	-- restent (ParcoursTuto fournit la liste) : posés autour de la descente, minés de droite à gauche, jamais régénérés une fois cassés
	appliquerReserve(mine, joueur)
	local restants = MinePrivee.mineraisTuto and MinePrivee.mineraisTuto(joueur)
	if restants then
		mine.tuto = {}
		for index, m in TutoParcours.MINERAIS do
			if restants[index] then
				mine.tuto[indice(m.i, math.floor((m.y - Y_BAS) / T) + 1, m.k)] = {id = m.id, chance = 0,
					pv = m.pv or CouchesMine.PV[m.id] or 2, tutoIndex = index, face = m.face}
			end
		end
	end
	massif(mine)
	placerPoches(mine) -- après massif (qui remet les cases creusées à zéro)
	local retour = Cercle.construire(m, base * CFrame.new(0, 0, Z_RETOUR), "CercleRetour", {texte = "Sortie"})
	m.Parent = dossier
	mine.apparition = base * CFrame.new(0, 0, Z_APPARITION) -- au sol, regard vers le massif (-Z)
	mine.retour = retour
	mine.centreRetour = retour:GetAttribute("Centre")
	return mine
end

-- Tutoriel : fonction (joueur) → {[index] = true} des minerais du tuto encore à casser, ou nil (mine normale).
-- Posée par ParcoursTuto (ServerScriptService) ; lue à chaque construction de la mine.
MinePrivee.mineraisTuto = nil

-- Renvoie la mine du joueur (construite au premier appel, réutilisée ensuite). Peut attendre quelques images : la
-- construction est étalée ; un deuxième appel pendant ce temps attend la même mine.
local enConstruction = {}
function MinePrivee.obtenir(joueur)
	while enConstruction[joueur] do task.wait() end
	local mine = mines[joueur]
	if mine and mine.modele.Parent then return mine end
	if mine then occupes[mine.index] = nil end
	local index = 1
	while occupes[index] do index += 1 end
	occupes[index] = true
	enConstruction[joueur] = true
	local ok, resultat = pcall(construire, joueur, index)
	enConstruction[joueur] = nil
	if ok and not joueur.Parent then -- parti pendant la construction : PlayerRemoving est déjà passé
		resultat.modele:Destroy()
		ok, resultat = false, "joueur parti"
	end
	if not ok then
		occupes[index] = nil
		error(resultat, 0)
	end
	mine = resultat
	mine.index = index
	appliquerReserve(mine, joueur) -- l'étape du tuto a pu changer pendant la construction
	mines[joueur] = mine
	return mine
end

function MinePrivee.trouver(joueur)
	return mines[joueur]
end

-- Vrai si ce point est dans la roche pas encore creusée de sa mine (11/12). Le massif est creux (seuls les blocs visibles
-- existent) : un joueur qui passe au travers tomberait jusqu'au fond (RemonterMine.server le ramène).
function MinePrivee.dansRoche(joueur, position: Vector3): boolean
	local mine = mines[joueur]
	if not mine or not mine.modele.Parent then return false end
	local l = mine.base:PointToObjectSpace(position)
	local i, j, k = G.cellule(l.X, l.Y, l.Z)
	return dansGrille(i, j, k) and estPleine(mine, i, j, k)
end

-- Départ du joueur : la mine est détruite et l'emplacement libéré
function MinePrivee.liberer(joueur)
	derniersAvis[joueur] = nil
	local mine = mines[joueur]
	if not mine then return end
	mines[joueur] = nil
	occupes[mine.index] = nil
	mine.modele:Destroy()
end

return MinePrivee
