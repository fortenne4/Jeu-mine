--!strict
-- Runes de Balthazar, maître des runes · catalogue partagé (14/12/2026)
-- 4 pouvoirs × 5 raretés. Le serveur tire (Runes.server.lua), l'écran affiche (Runes.client.lua) : les chances montrées
-- au joueur sont exactement celles de TIRAGES, il n'y a pas d'autre réglage ailleurs.
-- Une rune = une clé « Pouvoir_rareté » (« Force_3 » = Force épique, niveau 1) ou « Pouvoir_rareté_niveau » (« Force_3_2 » : niveau 2).
-- Le joueur en garde autant qu'il veut dans son sac, mais n'en équipe qu'une seule.
-- Fusion (16/12) : 2 runes identiques → la même rune au niveau suivant (+1 % par niveau), jusqu'au niveau 3. La rareté ne change pas.

export type Pouvoir = {id: string, nom: string, effet: string, valeurs: {number}}
export type Rarete = {nom: string, couleur: Color3}
export type Tirage = {nom: string, couleur: Color3, prix: number, chances: {number}}

local Runes = {}

-- Planche des 20 runes importée sur Roblox ("rbxassetid://…", image assets/runes/planche_runes.png) : rendu exact et léger.
-- Vide : le jeu dessine les runes lui-même (RunesModeles.lua), un peu moins finement.
Runes.IMAGE = "rbxassetid://101886980670170"
-- Boutons du cabinet (trèfle « Mes chances » à gauche, pierres « Mes runes » à droite, 512 × 512 chacun) :
-- assets/runes/boutons_runes.png, à importer une fois sur Roblox. Vide : les anciens boutons dessinés.
Runes.IMAGE_BOUTONS = "rbxassetid://82825980681028"
-- Grimoire « Mes runes » et sac (16/12) : assets/runes/grimoire_runes.png (outils/runes/planche_grimoire.py), à importer une fois.
-- Les 20 runes entières, sans l'étiquette « +x % » (192 × 192 chacune, 5 raretés × 4 pouvoirs depuis le coin haut gauche),
-- puis, en y = 800, les signes des 4 pouvoirs (160 × 160) et le cadenas (x = 640). Vide : l'ancienne planche, coupée en bas.
Runes.IMAGE_GRIMOIRE = "rbxassetid://90454704260313"
-- Fenêtre « Mes chances » (16/12, maquette d'Owen) : assets/runes/planche_chances.png (outils/runes/planche_chances.py) :
-- cadre, ruban, plaques des 4 tirages, losanges des 5 raretés. Vide : l'ancien habillage dessiné.
Runes.IMAGE_CHANCES = "rbxassetid://112071181701807"
Runes.PLACES = 1 -- runes équipées en même temps (case « Rune » du sac)
Runes.MAX = 99 -- exemplaires gardés par rune (au-delà, rien n'est ajouté)
Runes.FUSION = 2 -- runes identiques (même rareté, même niveau) → 1 du niveau suivant
Runes.NIVEAU_MAX = 3 -- niveau 1 (tirée), 2 et 3 (fusions)
Runes.BONUS_NIVEAU = 1 -- points de % ajoutés par niveau (Épique 9 % → 10 % → 11 %)

Runes.RARETES = {
	{nom = "Commune", couleur = Color3.fromHex("b9b3d6")},
	{nom = "Rare", couleur = Color3.fromHex("3fa9ff")},
	{nom = "Épique", couleur = Color3.fromHex("c770ff")},
	{nom = "Légendaire", couleur = Color3.fromHex("ff9a1f")},
	{nom = "Divine", couleur = Color3.fromHex("ffd84a")},
} :: {Rarete}

-- valeurs : bonus en % pour chaque rareté
Runes.POUVOIRS = {
	{id = "Force", nom = "Force", effet = "de Force gagnée à chaque coup", valeurs = {3, 6, 9, 14, 20}},
	{id = "Vente", nom = "Vente", effet = "de pièces sur tes ventes", valeurs = {4, 8, 12, 20, 30}},
	{id = "Chance", nom = "Chance", effet = "de chances d'avoir 2 minerais", valeurs = {3, 6, 9, 14, 20}},
	{id = "Bourse", nom = "Bourse", effet = "de place dans ton sac", valeurs = {5, 10, 15, 25, 40}},
} :: {Pouvoir}

-- phrases entières, une par pouvoir : la traduction les reconnaît (outils/traduction)
Runes.NOMS = {Force = "Rune de Force", Vente = "Rune de Vente", Chance = "Rune de Chance", Bourse = "Rune de Bourse"} :: {[string]: string}
Runes.EFFETS = {Force = "+%d %% de Force gagnée à chaque coup", Vente = "+%d %% de pièces sur tes ventes",
	Chance = "+%d %% de chances d'avoir 2 minerais", Bourse = "+%d %% de place dans ton sac"} :: {[string]: string}

-- Le joueur choisit son tirage, donc son prix : plus il est cher, meilleures sont les chances. chances : en %, total 100.
-- Aucune Force demandée. La première rune est offerte sur le premier tirage.
Runes.TIRAGES = {
	{nom = "Argile", couleur = Color3.fromHex("c98a5e"), prix = 500, chances = {75, 22, 3, 0, 0}},
	{nom = "Cuivre", couleur = Color3.fromHex("ff8f4d"), prix = 2_500, chances = {45, 40, 13, 2, 0}},
	{nom = "Argent", couleur = Color3.fromHex("cfd8ea"), prix = 7_500, chances = {15, 45, 30, 9, 1}},
	{nom = "Or", couleur = Color3.fromHex("ffcf4a"), prix = 20_000, chances = {0, 35, 42, 19, 4}},
} :: {Tirage}

-- Pays où Roblox interdit les tirages payants (PolicyService.ArePaidRandomItemsRestricted) : le joueur choisit sa rune et la
-- paie un prix fixe, sans hasard.
Runes.PRIX_FIXES = {700, 5_000, 25_000, 120_000, 600_000}

local parId: {[string]: Pouvoir} = {}
for _, p in Runes.POUVOIRS do
	parId[p.id] = p
end

function Runes.cle(pouvoir: string, rarete: number, niveau: number?): string
	return if niveau and niveau > 1 then pouvoir .. "_" .. rarete .. "_" .. niveau else pouvoir .. "_" .. rarete
end

-- « Force_3 » → "Force", 3, 1 ; « Force_3_2 » → "Force", 3, 2 ; nil si la clé n'existe pas (client, vieille sauvegarde)
function Runes.lire(cle: any): (string?, number?, number)
	if type(cle) ~= "string" or #cle > 16 then
		return nil, nil, 1
	end
	local pouvoir, r, n = cle:match("^(%a+)_(%d)_(%d)$")
	local court = pouvoir == nil -- « Force_3 » : niveau 1 ; « Force_3_1 » n'existe pas (une seule clé par rune)
	if court then
		pouvoir, r = cle:match("^(%a+)_(%d)$")
	end
	local rarete, niveau = tonumber(r), if court then 1 else tonumber(n) or 0
	if not (pouvoir and rarete and parId[pouvoir] and Runes.RARETES[rarete]) or niveau < 1 or niveau > Runes.NIVEAU_MAX
		or (not court and niveau == 1) then
		return nil, nil, 1
	end
	return pouvoir, rarete, niveau
end

-- Rune équipée, gardée dans le profil sous forme d'un nombre (portees[pouvoir]) : rareté + 10 × (niveau − 1).
-- Les anciens profils (3 = épique) restent valables : niveau 1.
function Runes.code(rarete: number, niveau: number): number
	return rarete + 10 * (niveau - 1)
end

-- portees[pouvoir] → clé de la rune (« Force_3_2 »), nil si le nombre ne correspond à aucune rune
function Runes.clePortee(pouvoir: any, code: any): string?
	if type(pouvoir) ~= "string" or type(code) ~= "number" or code ~= math.floor(code) then return nil end
	local cle = Runes.cle(pouvoir, code % 10, math.floor(code / 10) + 1)
	return if Runes.lire(cle) then cle else nil
end

function Runes.pouvoir(id: string): Pouvoir
	return parId[id]
end

function Runes.valeur(pouvoir: string, rarete: number, niveau: number?): number
	local p = parId[pouvoir]
	return if p and p.valeurs[rarete] then p.valeurs[rarete] + ((niveau or 1) - 1) * Runes.BONUS_NIVEAU else 0
end

-- Attribut du joueur qui porte le bonus (en %), lu par le minage, la vente et le sac
function Runes.attribut(pouvoir: string): string
	return "BonusRune" .. pouvoir
end

-- Bonus publié par le serveur, borné au maximum du catalogue
function Runes.bonus(joueur: Player, pouvoir: string): number
	local n = joueur:GetAttribute(Runes.attribut(pouvoir))
	local p = parId[pouvoir]
	return if type(n) == "number" and p then math.clamp(n, 0, Runes.valeur(pouvoir, #p.valeurs, Runes.NIVEAU_MAX)) else 0
end

return Runes
