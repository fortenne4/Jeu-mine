--!strict
-- Sons de minage (ReplicatedStorage › Partage › SonsMinage) : une seule source pour le jeu (PiocheBraise.server) et le
-- banc d'écoute de Studio (BancSons.client, dalles dans la plaine des mobs) pour comparer à l'oreille.
-- Principes (retours du 30/11) :
--   * base commune « goutte » (Pop Airy), le son le plus apprécié ; chaque couche change la hauteur et ajoute une
--     petite texture discrète (terre, cailloux, verre, clochettes…) : on reconnaît la couche sans regarder ;
--   * plus de sons « réalistes » agressifs (métal frappé, béton qui casse) : volumes bas, aigus adoucis ;
--   * montée de hauteur pendant une série de coups (MONTEE_SERIE) : chaque coup enchaîné sonne un peu plus haut, comme
--     une gamme qui monte, puis ça retombe à la pause. Petite variation aléatoire pour ne pas sonner robotique.
-- Sons de la bibliothèque Pro Sound Effects offerte par Roblox (marchent chez tous les collaborateurs).
-- Une recette = liste de {id, volume, hauteur (PlaybackSpeed), délai en s}.

local SonsMinage = {}

export type Couche = {number}

local POP_1 = 9117841338 -- Pop Airy 1
local POP_2 = 9117841516 -- Pop Airy 2 (la « goutte d'eau »)
local TERRE = 9118598279 -- Rock Hit Dirt 14
local TAS = 9117371986 -- Pile Rocks 7
local CAILLOUX = 9117273906 -- Pebbles On Wood 5
local VERRE = 9114595903 -- Glass Clinks 9
local CARILLON = 9119447936 -- Wind Chimes 1
local FEE = 9114369623 -- Fairy Dust 1
local CLOCHETTES = 9119448154 -- Sparkle Bell Tree Wind Chimes 2
local DING = 9126073026 -- Synth Sparkle Bell Tone Ding
local PIECE = 1169755927 -- Coin Collect (Everyedit, libre d'utilisation)

-- Bloc de roche cassé, par couche (index de CouchesMine.LISTE).
-- Choix du 02/12 : « M1 Gravillons » du banc d'écoute pour toutes les couches, bruit de fond discret façon jeu de
-- blocs ; la hauteur varie un peu à chaque coup (hauteurRoche) au lieu de monter pendant la série.
local GRAVILLONS = 9114105633 -- Dirt Impacts 9
local ROCHE = {{GRAVILLONS, 0.4, 1.3}} -- volume 0,3 → 0,4 (+ un tiers, retour du 02/12)
SonsMinage.COUCHES = {
	{nom = "Terre battue", couches = ROCHE},
	{nom = "Grès", couches = ROCHE},
	{nom = "Roche grise", couches = ROCHE},
	{nom = "Basalte", couches = ROCHE},
	{nom = "Glacier", couches = ROCHE},
	{nom = "Cristaux", couches = ROCHE},
	{nom = "Magma", couches = ROCHE},
	{nom = "Néant", couches = ROCHE},
} :: {{nom: string, couches: {Couche}}}

-- Coup sur un minerai (avant qu'il casse) : « tink » doux pour les métaux, goutte sourde pour les autres
SonsMinage.COUP_METAL = {{VERRE, 0.3, 0.85}, {POP_1, 0.25, 1.3}} :: {Couche}
SonsMinage.COUP_PIERRE = {{POP_2, 0.45, 0.85}} :: {Couche}
-- Roche ou minerai trop dur : coup sourd et grave (avant : métal frappé, trop agressif)
SonsMinage.TROP_DUR = {{TERRE, 0.35, 0.6}, {POP_1, 0.2, 0.5}} :: {Couche}
-- Minerai cassé : goutte grave + clochettes + ding + pièce (avant : béton qui casse)
SonsMinage.ECLAT_MINERAI = {{POP_2, 0.5, 0.8}, {CLOCHETTES, 0.22, 1.1, 0.05}, {DING, 0.26, 1, 0.09}, {PIECE, 0.26, 1.2, 0.13}} :: {Couche}
-- Gros coup de la surpuissance (8 blocs et plus) : grondement doux, ajouté à la recette de la couche
SonsMinage.GRONDEMENT = {{POP_1, 0.4, 0.5}, {TAS, 0.16, 0.7, 0.03}} :: {Couche}

-- Roche qui se fend sans céder : choc sourd de cailloux, plus aigu à chaque fissure (hauteurFissure), puis le bloc
-- casse avec sa recette de couche et un dernier craquement (FISSURE à hauteurFissure(coups))
SonsMinage.FISSURE = {{TERRE, 0.32, 0.95}, {CAILLOUX, 0.16, 1.15, 0.02}} :: {Couche}

-- Trouvailles dans la roche (PiocheBraise.server → PiocheBraise.client) : pépite, géode, éclat de minerai du filon
SonsMinage.PEPITE = {{PIECE, 0.35, 1.1}, {DING, 0.16, 1.35, 0.05}} :: {Couche}
SonsMinage.GEODE = {{CLOCHETTES, 0.3, 1}, {DING, 0.3, 1, 0.08}, {PIECE, 0.35, 1, 0.12}, {PIECE, 0.3, 1.25, 0.24}} :: {Couche}
-- Coup parfait (anneau du viseur, PiocheAnimation.client) : choc grave et tintement clair par-dessus le coup
SonsMinage.PARFAIT = {{POP_1, 0.4, 0.55}, {DING, 0.22, 1.15, 0.02}} :: {Couche}
SonsMinage.ECLAT_FILON = {{POP_2, 0.4, 1.05}, {CLOCHETTES, 0.18, 1.2, 0.04}} :: {Couche}

-- Coups spéciaux (08/12) : chaque anneau de la cascade sonne un demi-ton plus haut (hauteur × 1,06 ^ anneau),
-- grondement à l'ouverture, carillon à la fin
SonsMinage.SPECIAL_DEPART = {{POP_1, 0.5, 0.45}, {TAS, 0.3, 0.6, 0.02}} :: {Couche}
SonsMinage.SPECIAL_ANNEAU = {{GRAVILLONS, 0.4, 1}, {POP_2, 0.28, 0.8}} :: {Couche}
SonsMinage.SPECIAL_FIN = {{CLOCHETTES, 0.25, 1}, {DING, 0.2, 1.2, 0.05}} :: {Couche}
-- Géode : tintements qui montent pendant qu'elle tremble, puis ouverture selon la rareté
SonsMinage.GEODE_TREMBLE = {{VERRE, 0.25, 1.2}} :: {Couche}
SonsMinage.GEODE_OUVRE = {
	commune = {{POP_2, 0.45, 0.9}, {PIECE, 0.35, 1}, {CLOCHETTES, 0.2, 1.1, 0.06}},
	rare = {{POP_1, 0.5, 0.7}, {CARILLON, 0.3, 1}, {DING, 0.3, 1.1, 0.05}, {PIECE, 0.35, 1.1, 0.1}},
	epique = {{POP_1, 0.6, 0.5}, {TAS, 0.3, 0.7, 0.02}, {FEE, 0.4, 1}, {CARILLON, 0.35, 0.9, 0.06},
		{DING, 0.35, 1.2, 0.1}, {PIECE, 0.4, 1, 0.15}, {PIECE, 0.35, 1.3, 0.3}},
} :: {[string]: {Couche}}

-- Rareté du minerai cassé (08/12), par rang (PrixMinerais.rarete : 1 = Commun … 7 = Divin), en plus d'ECLAT_MINERAI :
-- on reconnaît la rareté à l'oreille avant de lire son nom
SonsMinage.RARETE = {
	{}, -- Commun : rien de plus
	{{DING, 0.18, 1.3, 0.04}},
	{{CARILLON, 0.25, 1.1, 0.03}, {DING, 0.2, 1.4, 0.08}},
	{{CARILLON, 0.3, 0.95, 0.03}, {FEE, 0.3, 1.1, 0.06}, {DING, 0.25, 1.5, 0.12}},
	{{POP_1, 0.45, 0.55}, {FEE, 0.35, 1}, {CARILLON, 0.35, 0.9, 0.05}, {DING, 0.3, 1.2, 0.1}, {DING, 0.25, 1.6, 0.2}},
	{{POP_1, 0.55, 0.45}, {TAS, 0.3, 0.6, 0.02}, {FEE, 0.4, 0.9}, {CARILLON, 0.4, 0.8, 0.05}, {DING, 0.35, 1, 0.1},
		{DING, 0.3, 1.35, 0.22}, {DING, 0.3, 1.8, 0.34}},
	{{POP_1, 0.6, 0.4}, {TAS, 0.35, 0.55, 0.02}, {FEE, 0.45, 0.8}, {CARILLON, 0.45, 0.75, 0.05}, {CLOCHETTES, 0.4, 1, 0.1},
		{DING, 0.35, 1, 0.12}, {DING, 0.35, 1.25, 0.26}, {DING, 0.35, 1.5, 0.4}, {DING, 0.35, 2, 0.54}},
} :: {{Couche}}
-- Compteur de butin de la série : un tic par minerai ou pièces gagnés, un demi-ton plus haut à chaque fois
SonsMinage.TIC_BUTIN = {{PIECE, 0.22, 1}} :: {Couche}

SonsMinage.MONTEE_SERIE = 0.025 -- + 2,5 % de hauteur par coup enchaîné…
SonsMinage.MONTEE_MAX = 0.2 -- … jusqu'à + 20 %
SonsMinage.VARIATION = 0.04 -- ± 4 % au hasard à chaque coup

-- Recette prête à jouer : ids « rbxassetid:// », hauteur × facteur (série, hasard), volume × gain
function SonsMinage.recette(couches: {Couche}, hauteur: number?, gain: number?): {{any}}
	local r = {}
	for _, c in couches do
		table.insert(r, {"rbxassetid://" .. c[1], c[2] * (gain or 1), c[3] * (hauteur or 1), c[4] or 0})
	end
	return r
end

-- Facteur de hauteur pour le n-ième coup d'une série (1 = premier coup)
function SonsMinage.hauteurSerie(serie: number): number
	local montee = math.min(SonsMinage.MONTEE_MAX, math.max(0, serie - 1) * SonsMinage.MONTEE_SERIE)
	return (1 + montee) * (1 + (math.random() * 2 - 1) * SonsMinage.VARIATION)
end

-- Hauteur d'un coup sur la roche : petite variation au hasard (± 8 %), sans montée, pour rester en fond
function SonsMinage.hauteurRoche(): number
	return 0.92 + math.random() * 0.16
end

-- Hauteur du n-ième coup sur un même bloc (1 = première fissure) : la tension monte jusqu'à la casse
function SonsMinage.hauteurFissure(n: number): number
	return (0.82 + 0.14 * math.max(0, n - 1)) * (1 + (math.random() * 2 - 1) * SonsMinage.VARIATION)
end

function SonsMinage.couche(index: any): {Couche}
	local c = SonsMinage.COUCHES[tonumber(index) or 1] or SonsMinage.COUCHES[1]
	return c.couches
end

return SonsMinage
