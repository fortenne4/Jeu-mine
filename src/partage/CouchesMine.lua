--!strict
-- Couches de minage de la mine privée (ReplicatedStorage › Partage › CouchesMine).
-- Source unique : MinePrivee (couleur de la roche, minerais enfouis, palier de pioche requis), PiocheBraise (minerais),
-- RemonterMine.server (attribut joueur « CoucheMine ») et CoucheMine.client (bandeau à l'écran).
-- Profondeur en mètres sous le sol de la galerie : 1 bloc de 2 studs = 1 m (fond du massif ≈ 507 m).
-- minerais : {id, chance} ; chance = probabilité qu'un paquet de 3 × 3 × 3 cases abrite ce minerai
-- (somme < 1 par couche). palier = numéro de la couche ; depuis le 08/12, c'est la FORCE du joueur (Partage › Force) qui
-- ouvre une couche (FORCE_COUCHES plus bas), plus le palier de la pioche.

local Pioches = require(script.Parent:WaitForChild("Pioches"))

local rgb = Color3.fromRGB
local M = Enum.Material

export type Couche = {
	nom: string,
	debut: number,
	fin: number,
	couleur: Color3,
	couleur2: Color3,
	materiau: Enum.Material,
	palier: number,
	minerais: {{any}},
}

local CouchesMine = {}

-- Épaisseur des couches × 1,5 le 08/12 (avant : ≈ 45 m chacune, massif de 338 m) : on reste plus longtemps dans chacune.
CouchesMine.LISTE = {
	{nom = "Terre battue", debut = -10, fin = 60, couleur = rgb(122, 94, 68), couleur2 = rgb(96, 72, 52), materiau = M.Ground,
		palier = 1, minerais = {{"Quartz", 0.04}, {"Soufre", 0.09}, {"Charbon", 0.2}}},
	{nom = "Grès", debut = 60, fin = 128, couleur = rgb(186, 150, 98), couleur2 = rgb(150, 116, 74), materiau = M.Sandstone,
		palier = 2, minerais = {{"Argent", 0.04}, {"Quartz", 0.07}, {"Soufre", 0.08}, {"Charbon", 0.12}}},
	{nom = "Roche grise", debut = 128, fin = 195, couleur = rgb(124, 122, 120), couleur2 = rgb(92, 90, 90), materiau = M.Slate,
		palier = 3, minerais = {{"Obsidienne", 0.03}, {"Argent", 0.08}, {"Quartz", 0.08}}},
	{nom = "Basalte", debut = 195, fin = 255, couleur = rgb(62, 60, 66), couleur2 = rgb(44, 42, 48), materiau = M.Basalt,
		palier = 4, minerais = {{"Givrite", 0.06}, {"Obsidienne", 0.07}, {"Argent", 0.05}}},
	{nom = "Glacier", debut = 255, fin = 323, couleur = rgb(150, 192, 218), couleur2 = rgb(104, 150, 186), materiau = M.Glacier,
		palier = 5, minerais = {{"Rubis", 0.035}, {"Emeraude", 0.035}, {"Givrite", 0.08}}},
	{nom = "Cristaux", debut = 323, fin = 383, couleur = rgb(96, 72, 128), couleur2 = rgb(64, 48, 92), materiau = M.Slate,
		palier = 6, minerais = {{"Lunarite", 0.02}, {"Rubis", 0.05}, {"Emeraude", 0.05}}},
	{nom = "Magma", debut = 383, fin = 450, couleur = rgb(78, 38, 28), couleur2 = rgb(48, 26, 22), materiau = M.CrackedLava,
		palier = 7, minerais = {{"Diamant", 0.008}, {"Lunarite", 0.02}, {"Magmaite", 0.04}}},
	{nom = "Néant", debut = 450, fin = 600, couleur = rgb(30, 20, 42), couleur2 = rgb(16, 10, 26), materiau = M.Basalt,
		palier = 8, minerais = {{"Neantite", 0.008}, {"Orichalque", 0.012}, {"Diamant", 0.015}}},
} :: {Couche}

-- PV des nœuds de minerai dans la mine privée (même échelle que la mine publique : Charbon 2 … Or 8)
CouchesMine.PV = {
	Charbon = 2, Soufre = 2, Quartz = 3, Argent = 4, Obsidienne = 6, Givrite = 6, Emeraude = 8, Rubis = 8,
	Lunarite = 11, Magmaite = 11, Diamant = 15, Orichalque = 15, Neantite = 18,
} :: {[string]: number}

CouchesMine.PROFONDEUR_MAX = 507 -- fond du massif (m)

-- ===== Paliers : quelle pioche ouvre quelle couche (serveur autoritaire : MinePrivee.creuser, PiocheBraise) =====
-- Écart = palier requis (couche ou minerai) − palier de la pioche :
--   ≤ 0 : normal ; 1 : presque impossible (roche : COUPS_DUR coups par zone ; minerai : dégâts × FACTEUR_DUR) ;
--   ≥ 2 : impossible (le coup ne fait rien, avis « Il te faut une meilleure pioche »).
-- Palier d'un minerai = la 1re couche où il apparaît (minerais hors couches, ex. mine publique : palier 1).
CouchesMine.PALIERS_PIOCHES = {
	Bois = 1, Pierre = 2, Cuivre = 3, Fer = 4, Quartz = 4, Givre = 5,
	Volcan = 6, Celeste = 7, Demon = 8, Neant = 8, Legende = 8,
} :: {[string]: number}
CouchesMine.COUPS_DUR = 17
CouchesMine.FACTEUR_DUR = 0.1

-- ===== Surpuissance (MinePrivee.creuser, fiche de Liesel) : une pioche plus forte que la couche creuse plus loin =====
-- Avance = palier de la pioche − palier de la couche. Par avance : {blocs vers le bas, tranches devant}.
-- La largeur du trou ne change pas (2) : la descente va plus vite sans multiplier les blocs à créer.
-- Au plus 2 × 2 × 8 = 32 blocs par coup (MinePrivee.MAX_PAR_COUP = 40) ; pas de dégâts de chute dans le jeu.
CouchesMine.SURPUISSANCE = {
	[1] = {2, 2},
	[2] = {3, 2},
	[3] = {4, 3},
	[4] = {6, 3},
	[5] = {6, 3},
	[6] = {8, 3}, -- et au-delà
} :: {[number]: {number}}

local function surpuissance(avance: number): {number}?
	if avance < 1 then return nil end
	return CouchesMine.SURPUISSANCE[math.min(avance, #CouchesMine.SURPUISSANCE)]
end

-- Blocs retirés vers le bas en un coup (1 si la pioche ne domine pas la couche)
function CouchesMine.profondeurCoup(avance: number): number
	local s = surpuissance(avance)
	return if s then s[1] else 1
end

-- Tranches retirées devant en un coup (1 si la pioche ne domine pas la couche)
function CouchesMine.tranchesCoup(avance: number): number
	local s = surpuissance(avance)
	return if s then s[2] else 1
end

-- ===== Roche qui se fend (MinePrivee.retirer, FrappeLocale.client, FissuresBlocs.client) =====
-- Un bloc de roche « à ton niveau » (pioche du même palier que la couche) se fend avant de céder : COUPS_NIVEAU coups,
-- un de plus dans la roche dense (zones de quelques blocs, DENSE_SEUIL sur un bruit lent, même calcul partout).
-- Une pioche plus forte que la couche la casse d'un coup. La roche trop dure (écart 1) garde COUPS_DUR.
CouchesMine.COUPS_NIVEAU = 2
CouchesMine.COUPS_DENSE = 1 -- en plus, roche dense
CouchesMine.DENSE_SEUIL = 0.18 -- ≈ 30 % de la roche
CouchesMine.DENSE_ECHELLE = 4.3 -- taille des zones denses (cases)

function CouchesMine.dense(i: number, j: number, k: number): boolean
	local e = CouchesMine.DENSE_ECHELLE
	return math.noise(i / e + 0.37, j / e + 0.61, k / e + 0.13) > CouchesMine.DENSE_SEUIL
end

-- ===== Force par couche (08/12) : la Force du joueur (attribut « Force ») ouvre les couches et accélère le creusage =====
-- Force demandée par couche (index = palier). En dessous : roche « dure » (très lente) tant qu'on a au moins
-- FRACTION_DUR de la Force demandée, sinon impossible (avis « Il te faut 💪 N de Force »).
-- Accélération proportionnelle : chaque × PAS_AVANCE de la Force demandée = un cran de surpuissance de plus
-- (SURPUISSANCE : trou plus profond et plus long). Couche à 0 : on compte à partir de FORCE_MIN_AVANCE.
CouchesMine.FORCE_COUCHES = {0, 300, 2000, 20000, 80000, 300000, 1000000, 3000000}
CouchesMine.FRACTION_DUR = 1 / 3
CouchesMine.PAS_AVANCE = 3
CouchesMine.FORCE_MIN_AVANCE = 50

function CouchesMine.forceRequise(palier: number): number
	local l = CouchesMine.FORCE_COUCHES
	return l[math.clamp(math.floor(palier), 1, #l)]
end

-- Écart d'une couche (ou d'un minerai) de ce palier pour cette Force : ≤ 0 = cassable (−avance : 0, −1, −2… plus la
-- Force dépasse la demande, plus c'est négatif) ; 1 = très dur ; 2 = impossible. Même sens que l'ancien écart de pioche.
function CouchesMine.ecartForce(palier: number, force: any): number
	local f = math.max(0, tonumber(force) or 0)
	local requis = CouchesMine.forceRequise(palier)
	if f >= requis then
		local base = math.max(requis, CouchesMine.FORCE_MIN_AVANCE)
		if f < base * CouchesMine.PAS_AVANCE then return 0 end
		return -math.floor(math.log(f / base) / math.log(CouchesMine.PAS_AVANCE) + 1e-9)
	end
	return if f >= requis * CouchesMine.FRACTION_DUR then 1 else 2
end

-- Coups pour casser la case (i, j, k) d'une couche de palier palierCouche avec cette Force
function CouchesMine.coupsRoche(palierCouche: number, force: any, i: number, j: number, k: number): number
	if CouchesMine.ecartForce(palierCouche, force) < 0 then return 1 end
	return CouchesMine.COUPS_NIVEAU + (if CouchesMine.dense(i, j, k) then CouchesMine.COUPS_DENSE else 0)
end

CouchesMine.PALIERS_MINERAIS = {} :: {[string]: number}
for _, c in CouchesMine.LISTE do
	for _, e in c.minerais do
		CouchesMine.PALIERS_MINERAIS[e[1]] = CouchesMine.PALIERS_MINERAIS[e[1]] or c.palier
	end
end

function CouchesMine.palierPioche(id: any): number
	return CouchesMine.PALIERS_PIOCHES[id] or 1
end

function CouchesMine.palierMinerai(id: any): number
	return CouchesMine.PALIERS_MINERAIS[id] or 1
end

-- Écart entre un palier requis et la pioche (≤ 0 normal, 1 dur, ≥ 2 impossible)
function CouchesMine.ecart(requis: number, piocheId: any): number
	return requis - CouchesMine.palierPioche(piocheId)
end

-- Pioche la moins chère qui atteint ce palier (nil au palier 1 : toutes conviennent)
function CouchesMine.piocheRequise(palier: number): any
	if palier <= 1 then
		return nil
	end
	for _, p in Pioches.LISTE do
		if CouchesMine.palierPioche(p.id) >= palier then
			return p
		end
	end
	return nil
end

-- Index de la couche à cette profondeur (m), toujours entre 1 et #LISTE
function CouchesMine.index(profondeur: number): number
	for i, c in CouchesMine.LISTE do
		if profondeur < c.fin then
			return i
		end
	end
	return #CouchesMine.LISTE
end

function CouchesMine.get(profondeur: number): Couche
	return CouchesMine.LISTE[CouchesMine.index(profondeur)]
end

return CouchesMine
