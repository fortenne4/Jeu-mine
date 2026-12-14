--!strict
-- Apparence de la roche de la mine privée, couche par couche (14/12) : appelé par MinePrivee.creerBloc.
-- Avant, une couche = une matière et deux couleurs mélangées par un bruit fin : on ne sentait pas la géologie.
-- Maintenant chaque couche a son identité, sans aucune pièce en plus (seulement couleur, matière et reflet du bloc) :
--   • strates : bandes horizontales ondulées de teintes différentes (Terre, Grès, Roche grise, Glacier, Magma) ;
--   • colonnes : le Basalte change de teinte par colonnes verticales de 2 × 2 blocs (orgues basaltiques) ;
--   • zones : poches d'une autre matière (boue, gravier, calcaire, neige tassée, lave craquelée…) ;
--   • veines : fines nappes qui traversent la roche (quartz blanc, oxyde de fer, améthyste, fissures de glace…) ;
--   • la roche s'assombrit en descendant dans la couche, et se mêle à la couche voisine près des frontières.
-- Tout dépend seulement de la position : même roche à chaque visite. La dureté (palier) ne change pas : c'est
-- toujours G.coucheCase qui décide de la couche réelle d'une case.

local Partage = game:GetService("ReplicatedStorage"):WaitForChild("Partage")
local CouchesMine = require(Partage:WaitForChild("CouchesMine"))

local rgb = Color3.fromRGB
local M = Enum.Material
local noise = math.noise
local NOIR = rgb(0, 0, 0)

type Zone = {materiau: Enum.Material, couleur: Color3, seuil: number, echelle: number, montee: number?, reflet: number?}
type Veine = {materiau: Enum.Material, couleur: Color3, largeur: number, echelle: number, reflet: number?, region: number?}
type Style = {
	materiau: Enum.Material,
	palette: {Color3}, -- teintes des strates (ou des colonnes), la 1re est la teinte « moyenne » de la couche
	strates: number, -- épaisseur moyenne d'une strate (m) ; 0 = pas de strates
	ondulation: number, -- amplitude des vagues des strates (m)
	colonnes: boolean?,
	zones: {Zone},
	veine: Veine?,
	assombrir: number, -- assombrissement au fond de la couche (0 … 1)
	reflet: number?,
}

local STYLES: {Style} = {
	-- 1 · Terre battue : couches d'argile brune, poches de boue humide et de gravier
	{
		materiau = M.Ground, strates = 3.5, ondulation = 4,
		palette = {rgb(128, 98, 70), rgb(108, 80, 56), rgb(142, 110, 78), rgb(96, 72, 52), rgb(120, 90, 62)},
		zones = {
			{materiau = M.Mud, couleur = rgb(70, 54, 40), seuil = 0.3, echelle = 5},
			{materiau = M.Pebble, couleur = rgb(124, 112, 98), seuil = 0.38, echelle = 3.2},
		},
		assombrir = 0.18,
	},
	-- 2 · Grès : strates très marquées ocre, crème et rouille, veines d'oxyde de fer
	{
		materiau = M.Sandstone, strates = 2.2, ondulation = 3,
		palette = {rgb(204, 166, 108), rgb(186, 140, 88), rgb(222, 190, 140), rgb(178, 118, 76), rgb(214, 178, 126), rgb(196, 150, 102)},
		zones = {{materiau = M.Limestone, couleur = rgb(226, 208, 170), seuil = 0.35, echelle = 4}},
		veine = {materiau = M.Sandstone, couleur = rgb(150, 72, 44), largeur = 0.03, echelle = 8},
		assombrir = 0.14,
	},
	-- 3 · Roche grise : ardoise en grandes strates, zones fracturées, veines de quartz blanc
	{
		materiau = M.Slate, strates = 5, ondulation = 6,
		palette = {rgb(126, 124, 122), rgb(110, 110, 112), rgb(138, 134, 128), rgb(100, 100, 104)},
		zones = {
			{materiau = M.Rock, couleur = rgb(118, 116, 112), seuil = 0.25, echelle = 5},
			{materiau = M.Cobblestone, couleur = rgb(96, 94, 94), seuil = 0.42, echelle = 3},
		},
		veine = {materiau = M.Marble, couleur = rgb(224, 222, 216), largeur = 0.03, echelle = 8, reflet = 0.05},
		assombrir = 0.2,
	},
	-- 4 · Basalte : orgues (colonnes de teintes), joints horizontaux, rares filets d'olivine verte
	{
		materiau = M.Basalt, strates = 0, ondulation = 0, colonnes = true,
		palette = {rgb(66, 64, 72), rgb(56, 54, 62), rgb(76, 72, 80), rgb(48, 46, 54), rgb(62, 60, 64)},
		zones = {{materiau = M.Rock, couleur = rgb(82, 80, 86), seuil = 0.4, echelle = 4}},
		veine = {materiau = M.Slate, couleur = rgb(86, 112, 74), largeur = 0.02, echelle = 7, region = 0.4},
		assombrir = 0.15,
	},
	-- 5 · Glacier : strates de glace bleutée, neige tassée, glace profonde brillante, fissures claires
	{
		materiau = M.Glacier, strates = 3, ondulation = 5, reflet = 0.04,
		palette = {rgb(160, 202, 226), rgb(138, 184, 214), rgb(186, 220, 238), rgb(118, 164, 200)},
		zones = {
			{materiau = M.Snow, couleur = rgb(232, 242, 250), seuil = 0.3, echelle = 4},
			{materiau = M.Ice, couleur = rgb(88, 140, 198), seuil = 0.38, echelle = 5, reflet = 0.12},
		},
		veine = {materiau = M.Ice, couleur = rgb(214, 242, 255), largeur = 0.03, echelle = 8, reflet = 0.15},
		assombrir = 0.25,
	},
	-- 6 · Cristaux : roche violette, poches sombres, marbre lilas, veines d'améthyste brillantes
	{
		materiau = M.Slate, strates = 0, ondulation = 0,
		palette = {rgb(98, 74, 132), rgb(82, 60, 116), rgb(110, 84, 146), rgb(70, 52, 100)},
		zones = {
			{materiau = M.Basalt, couleur = rgb(54, 40, 76), seuil = 0.28, echelle = 5},
			{materiau = M.Marble, couleur = rgb(176, 150, 214), seuil = 0.42, echelle = 3, reflet = 0.08},
		},
		veine = {materiau = M.Marble, couleur = rgb(196, 138, 240), largeur = 0.03, echelle = 7, reflet = 0.18},
		assombrir = 0.2,
	},
	-- 7 · Magma : roche brûlée en strates, lave craquelée de plus en plus présente en descendant, soufre
	{
		materiau = M.Basalt, strates = 4, ondulation = 6,
		palette = {rgb(70, 40, 32), rgb(54, 32, 28), rgb(84, 46, 34), rgb(44, 28, 26)},
		zones = {
			{materiau = M.CrackedLava, couleur = rgb(98, 44, 30), seuil = 0.42, echelle = 4.5, montee = 0.45},
			{materiau = M.Sand, couleur = rgb(176, 150, 60), seuil = 0.5, echelle = 2.5},
		},
		veine = {materiau = M.CrackedLava, couleur = rgb(214, 92, 30), largeur = 0.025, echelle = 8},
		assombrir = 0,
	},
	-- 8 · Néant : roche presque noire et violacée, veines de verre sombre qui brillent, de plus en plus noire
	{
		materiau = M.Basalt, strates = 0, ondulation = 0,
		palette = {rgb(36, 24, 50), rgb(28, 18, 40), rgb(44, 30, 60), rgb(22, 14, 32)},
		zones = {{materiau = M.Slate, couleur = rgb(50, 36, 72), seuil = 0.3, echelle = 5}},
		veine = {materiau = M.Marble, couleur = rgb(122, 62, 204), largeur = 0.03, echelle = 7, reflet = 0.25},
		assombrir = 0.3,
	},
}

local RocheCouches = {}
RocheCouches.STYLES = STYLES

-- Nombre pseudo-aléatoire stable dans [0, 1[ pour un entier
local function hachage(n: number): number
	return (n * 0.6180339887 + 0.137) % 1
end

local function teinteDe(style: Style, choix: number): Color3
	local p = style.palette
	return p[math.floor(choix * #p) % #p + 1]
end

-- Couleur, matière et reflet d'un bloc de roche de la couche `index` à la case (i, j, k), profondeur `prof` (m)
function RocheCouches.apparence(index: number, i: number, j: number, k: number, prof: number): (Color3, Enum.Material, number)
	local style = STYLES[index]
	local couche = CouchesMine.LISTE[index]
	if not style or not couche then
		return rgb(120, 116, 110), M.Slate, 0
	end
	local avance = math.clamp((prof - couche.debut) / math.max(1, couche.fin - couche.debut), 0, 1)
	local materiau = style.materiau
	local reflet = style.reflet or 0

	-- teinte de fond : strates, colonnes ou nuances lentes
	local couleur: Color3
	if style.colonnes then
		local cellule = math.floor(i / 2) * 31 + math.floor(k / 2) * 17
		couleur = teinteDe(style, hachage(cellule))
		-- joints horizontaux des orgues, décalés d'une colonne à l'autre
		if (j + cellule % 5) % 7 == 0 then couleur = couleur:Lerp(NOIR, 0.25) end
	elseif style.strates > 0 then
		local y = prof + noise(i * 0.05, k * 0.05, 9.1) * style.ondulation
		local bande = math.floor(y / style.strates)
		couleur = teinteDe(style, hachage(bande))
		-- bord de strate un peu plus sombre (on lit mieux les couches)
		local dans = (y / style.strates) % 1
		if dans < 0.12 then couleur = couleur:Lerp(NOIR, 0.12) end
	else
		local lent = noise(i * 0.08 + 1.3, j * 0.08, k * 0.08) + 0.5
		couleur = teinteDe(style, math.clamp(lent, 0, 0.999))
	end

	-- grain fin (comme avant) : évite les aplats
	local grain = math.clamp(noise(i * 0.31, j * 0.27, k * 0.33) + 0.5, 0, 1)
	couleur = couleur:Lerp(style.palette[#style.palette], grain * 0.25)

	-- zones d'une autre matière
	for z, zone in style.zones do
		local e = zone.echelle
		local n = noise(i / e + z * 7.31, j / e + 2.9, k / e + z * 1.7)
		if n > zone.seuil - (zone.montee or 0) * avance then
			materiau = zone.materiau
			couleur = couleur:Lerp(zone.couleur, 0.7)
			reflet = zone.reflet or reflet
		end
	end

	-- veines : fines nappes là où un bruit lent passe par zéro
	local veine = style.veine
	if veine then
		-- seulement dans certaines régions (bruit très lent) : quelques belles veines, pas un réseau partout
		local e = veine.echelle
		local region = noise(i / 14 + 3.7, j / 14 + 8.2, k / 14 + 0.9)
		if region > (veine.region or 0.2) and math.abs(noise(i / e + 5.3, j / e + 1.1, k / e + 2.7)) < veine.largeur then
			materiau = veine.materiau
			couleur = veine.couleur:Lerp(couleur, 0.15)
			reflet = veine.reflet or reflet
		end
	end

	-- près des frontières, la roche se mêle à la couche voisine (plus de ligne droite entre deux couches)
	local voisine: Style? = nil
	local melange = 0
	if prof - couche.debut < 2.5 and STYLES[index - 1] then
		voisine, melange = STYLES[index - 1], 0.4 * (1 - (prof - couche.debut) / 2.5)
	elseif couche.fin - prof < 2.5 and STYLES[index + 1] then
		voisine, melange = STYLES[index + 1], 0.4 * (1 - (couche.fin - prof) / 2.5)
	end
	if voisine and melange > 0 then couleur = couleur:Lerp(voisine.palette[1], melange) end

	-- plus sombre au fond de la couche : on sent qu'on descend
	couleur = couleur:Lerp(NOIR, style.assombrir * avance)
	return couleur, materiau, reflet
end

return RocheCouches
