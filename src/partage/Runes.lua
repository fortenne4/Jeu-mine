--!strict
-- Runes de Balthazar, maître des runes · catalogue partagé (14/12/2026)
-- 4 pouvoirs × 5 raretés. Le serveur tire (Runes.server.lua), l'écran affiche (Runes.client.lua) : les chances montrées
-- au joueur sont exactement celles de TIRAGES, il n'y a pas d'autre réglage ailleurs.
-- Une rune = une clé « Pouvoir_rareté » (« Force_3 » = Force épique). Le joueur en garde autant qu'il veut dans son sac, mais n'en équipe qu'une seule.

export type Pouvoir = {id: string, nom: string, effet: string, valeurs: {number}}
export type Rarete = {nom: string, couleur: Color3}
export type Tirage = {nom: string, couleur: Color3, prix: number, chances: {number}}

local Runes = {}

-- Planche des 20 runes importée sur Roblox ("rbxassetid://…", image assets/runes/planche_runes.png) : rendu exact et léger.
-- Vide : le jeu dessine les runes lui-même (RunesModeles.lua), un peu moins finement.
Runes.IMAGE = "rbxassetid://101886980670170"
Runes.PLACES = 1 -- runes équipées en même temps (case « Rune » du sac)
Runes.MAX = 99 -- exemplaires gardés par rune (au-delà, rien n'est ajouté)
Runes.FUSION = 3 -- runes identiques → 1 de la rareté suivante
Runes.FUSION_MAX = 3 -- dernière rareté fusionnable (Épique → Légendaire) : les Divines ne viennent que des gobelets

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

function Runes.cle(pouvoir: string, rarete: number): string
	return pouvoir .. "_" .. rarete
end

-- « Force_3 » → "Force", 3 ; nil si la clé n'existe pas (donnée reçue d'un client ou d'une vieille sauvegarde)
function Runes.lire(cle: any): (string?, number?)
	if type(cle) ~= "string" or #cle > 16 then
		return nil, nil
	end
	local pouvoir, r = cle:match("^(%a+)_(%d)$")
	local rarete = tonumber(r)
	if not (pouvoir and rarete and parId[pouvoir] and Runes.RARETES[rarete]) then
		return nil, nil
	end
	return pouvoir, rarete
end

function Runes.pouvoir(id: string): Pouvoir
	return parId[id]
end

function Runes.valeur(pouvoir: string, rarete: number): number
	local p = parId[pouvoir]
	return p and p.valeurs[rarete] or 0
end

-- Attribut du joueur qui porte le bonus (en %), lu par le minage, la vente et le sac
function Runes.attribut(pouvoir: string): string
	return "BonusRune" .. pouvoir
end

-- Bonus publié par le serveur, borné au maximum du catalogue
function Runes.bonus(joueur: Player, pouvoir: string): number
	local n = joueur:GetAttribute(Runes.attribut(pouvoir))
	local p = parId[pouvoir]
	return if type(n) == "number" and p then math.clamp(n, 0, p.valeurs[#p.valeurs]) else 0
end

return Runes
