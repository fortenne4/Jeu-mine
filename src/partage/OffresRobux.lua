--!strict
-- Offres Robux · MODULE PARTAGÉ (refonte de l'économie, phase 4)
-- `id` : identifiant du passe (Game Pass) ou du produit (Developer Product) créé sur le Creator Hub (expérience « Jeu mine »,
-- communauté Jeu Mine Studio, créés le 05/12). Une offre à `id = 0` reste affichée mais « bientôt disponible ».
-- `prix` doit rester égal au prix du Creator Hub (seul le prix du Creator Hub est réellement payé ; tarification gérée désactivée).
-- Serveur : Robux.server.lua ; client : BoutiqueRobux.client.lua. Tests Studio : game.ServerStorage.RobuxAPI (voir le serveur).

local OffresRobux = {}

export type Pass = {cle: string, nom: string, id: number, prix: number, icone: string, lignes: {string}}
export type Produit = {cle: string, nom: string, id: number, prix: number, icone: string, genre: string,
	s: number?, min: number?, cache: boolean?, mult: number?, fete: boolean?, lignes: {string}}

-- Avantages à vie. Attribut joueur posé quand le passe est possédé : « Pass<cle> » = true.
OffresRobux.PASSES = {
	{cle = "VIP", nom = "Mineur VIP", id = 2107502375, prix = 399, icone = "👑",
		lignes = {"+20 % sur toutes tes ventes", "+25 % d'XP du Passe du Mineur"}},
	{cle = "GrandSac", nom = "Grand sac", id = 2108810089, prix = 249, icone = "🎒",
		lignes = {"Sac 50 % plus grand", "à tous les niveaux"}},
	{cle = "VenteDistance", nom = "Vente à distance", id = 2108864115, prix = 299, icone = "📦",
		lignes = {"Vends tout ton sac", "de n'importe où"}},
	{cle = "OutilsRenforces", nom = "Outils renforcés", id = 2108366215, prix = 199, icone = "🔧",
		lignes = {"Pioches et épées", "s'usent 2 fois moins vite"}},
} :: {Pass}

-- Achats consommables. genre : boost (vente ×2, `s` secondes) · pieces (`min` minutes de gains au palier de la
-- meilleure pioche) · carnet (voie dorée de la saison en cours) · butin (seconde chance après une mort en grotte, `cache` :
-- proposé seulement à ce moment-là).
OffresRobux.PRODUITS = {
	{cle = "Boost30", nom = "Vente ×2 · 30 min", id = 3740214515, prix = 49, icone = "⚡", genre = "boost", s = 30 * 60,
		lignes = {"Toutes tes ventes doublées", "pendant 30 minutes"}},
	{cle = "Boost120", nom = "Vente ×2 · 2 h", id = 3740214749, prix = 149, icone = "⚡", genre = "boost", s = 120 * 60,
		lignes = {"Toutes tes ventes doublées", "pendant 2 heures"}},
	{cle = "PiecesS", nom = "Bourse de pièces", id = 3740214934, prix = 79, icone = "◉", genre = "pieces", min = 30,
		lignes = {"30 min de gains", "à ton niveau"}},
	{cle = "PiecesM", nom = "Coffre de pièces", id = 3740215139, prix = 249, icone = "◉", genre = "pieces", min = 120,
		lignes = {"2 h de gains", "à ton niveau"}},
	{cle = "PiecesL", nom = "Trésor de pièces", id = 3740215258, prix = 699, icone = "◉", genre = "pieces", min = 420,
		lignes = {"7 h de gains", "à ton niveau"}},
	{cle = "CarnetDore", nom = "Voie dorée du Passe du Mineur", id = 3740215299, prix = 499, icone = "📖", genre = "carnet",
		lignes = {"Deux récompenses par niveau", "pour toute la saison"}},
	{cle = "SecondeChance", nom = "Seconde chance", id = 3740215445, prix = 39, icone = "💎", genre = "butin", cache = true,
		lignes = {"Récupère les minerais", "perdus dans la grotte"}},
	-- 05/12 : mort en grotte → réapparaître dans la grotte (expédition et butin gardés), proposé pendant DELAI_REAPPARITION
	{cle = "Reapparition", nom = "Réapparition", id = 3740215486, prix = 49, icone = "💖", genre = "reapparition", cache = true,
		lignes = {"Reviens dans la grotte", "sans rien perdre"}},
	-- 05/12 · offres collectives (Collectif.lua) : l'acheteur est annoncé à tout le serveur, les autres en profitent
	{cle = "Benediction", nom = "Bénédiction du roi", id = 3740215532, prix = 199, icone = "👑", genre = "serveur", mult = 1.5, s = 15 * 60,
		lignes = {"Ventes ×1,5 pour tout le serveur", "pendant 15 minutes"}},
	{cle = "PluieOr", nom = "Pluie d'or", id = 3740215678, prix = 299, icone = "◉", genre = "pluie", s = 60,
		lignes = {"Des pièces tombent du ciel", "pour tous les joueurs"}},
	{cle = "FeteRoyale", nom = "Fête royale", id = 3740215711, prix = 999, icone = "🎆", genre = "serveur", mult = 2, s = 30 * 60, fete = true,
		lignes = {"Ventes ×2 pour tous 30 min", "feux d'artifice et ta statue d'or"}},
	{cle = "ButinGroupe", nom = "Butin du groupe +50 %", id = 3740215750, prix = 79, icone = "💰", genre = "groupe", cache = true,
		lignes = {"+50 % de minerais", "pour toute l'expédition"}},
	{cle = "CorDeGuerre", nom = "Cor de guerre", id = 3740215788, prix = 99, icone = "📯", genre = "cor", cache = true,
		lignes = {"+25 % sur le butin du boss", "pour toute l'arène"}},
} :: {Produit}

-- Effets des passes, lus par Marchand.server/client, ObjectifPioche.client (VIP), Carnet (XP), Donnees (sac), UsureOutils
OffresRobux.BONUS_VENTE_VIP = 20 -- %
OffresRobux.BONUS_XP_VIP = 0.25
OffresRobux.MULT_SAC = 1.5
OffresRobux.MULT_USURE = 0.5
OffresRobux.MULT_VENTE_MAX = 4 -- plafond du boost de vente personnel + bénédiction du serveur
OffresRobux.DELAI_SECONDE_CHANCE = 30 -- secondes pour racheter son butin après une mort en grotte
OffresRobux.DELAI_REAPPARITION = 15 -- secondes pour choisir de réapparaître dans la grotte (la réapparition au village attend)
OffresRobux.PROLONGATION_REAPPARITION = 30 -- secondes ajoutées une fois quand l'achat est lancé (fenêtre Roblox ouverte)
-- Offres collectives (Collectif.lua)
OffresRobux.PLUIE_MINUTES = 6 -- une pluie d'or rapporte à chacun ≈ 6 min de gains à son palier, s'il ramasse tout
OffresRobux.PLUIE_VAGUES = 15 -- une vague de pièces toutes les 4 s pendant 60 s
OffresRobux.PLUIE_PAR_VAGUE = 5
OffresRobux.BONUS_BUTIN_GROUPE = 0.5 -- +50 % de minerais en moyenne pour l'expédition
OffresRobux.BONUS_COR = 25 -- % ajoutés au pot du boss par cor, cumulables
OffresRobux.BONUS_COR_MAX = 100
OffresRobux.STATUE_FETE = 30 * 60 -- secondes de présence de la statue dorée de l'acheteur sur la place

-- Boost de vente personnel (×2) et bénédiction du serveur (×1,5 / ×2) : leurs bonus S'ADDITIONNENT (×2 et ×2 → ×3),
-- pour que les offres ne s'empilent pas en ×4 et plus. Même calcul côté serveur (Boosts.mult) et client (Marchand, ObjectifPioche).
function OffresRobux.multVente(perso: number, serveur: number): number
	return math.min(1 + math.max(perso - 1, 0) + math.max(serveur - 1, 0), OffresRobux.MULT_VENTE_MAX)
end

-- Bénédiction du serveur active (attributs de workspace posés par Boosts.benir) : multiplicateur, 1 sinon
function OffresRobux.multServeur(): number
	local m, fin = workspace:GetAttribute("BenedictionMult"), workspace:GetAttribute("BenedictionFin")
	if type(m) == "number" and type(fin) == "number" and fin > os.time() then
		return math.clamp(m, 1, 3)
	end
	return 1
end

-- Boost de vente personnel actif lu dans les attributs du joueur (« BoostVente », « BoostVenteFin », Boosts.publier)
function OffresRobux.multVenteJoueur(joueur: Player): number
	local m, fin = joueur:GetAttribute("BoostVente"), joueur:GetAttribute("BoostVenteFin")
	local perso = if type(m) == "number" and type(fin) == "number" and fin > os.time() then m else 1
	return OffresRobux.multVente(perso, OffresRobux.multServeur())
end

function OffresRobux.pass(cle: string): Pass?
	for _, p in OffresRobux.PASSES do
		if p.cle == cle then return p end
	end
	return nil
end

function OffresRobux.produit(cle: string): Produit?
	for _, p in OffresRobux.PRODUITS do
		if p.cle == cle then return p end
	end
	return nil
end

function OffresRobux.produitParId(id: number): Produit?
	if id == 0 then return nil end
	for _, p in OffresRobux.PRODUITS do
		if p.id == id then return p end
	end
	return nil
end

function OffresRobux.passParId(id: number): Pass?
	if id == 0 then return nil end
	for _, p in OffresRobux.PASSES do
		if p.id == id then return p end
	end
	return nil
end

return OffresRobux
