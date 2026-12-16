--!strict
-- Images de la boutique (16/12/2026) · MODULE CLIENT. Planche assets/boutique/planche_boutique.png (outils/boutique/planche_boutique.py),
-- importée sous la communauté LaFamé. Icônes des offres (planche validée par Owen) et des onglets (maquette de la boutique).
-- Sans planche (IMAGE = ""), les fonctions renvoient nil : l'appelant garde son ancien dessin.

local ImagesBoutique = {}

ImagesBoutique.IMAGE = "rbxassetid://92667214302195"

-- icônes 200 x 200, rangées de 5 (voir le script de la planche)
local ICONES: {[string]: number} = {
	poignee = 0, bourse = 1, coffre = 2, tresor = 3, montagne = 4, runeDivine = 5,
	gobelet1 = 6, gobelet2 = 7, gobelet3 = 8, gobelet4 = 9,
	couronne = 10, sacDos = 11, caisse = 12, eclair = 13, eclairSablier = 14,
	livre = 15, couronneHalo = 16, pluie = 17, feu = 18, etoile = 19,
}
-- icônes des onglets, cases de 112 sur la ligne y = 806
local ONGLETS: {[string]: number} = {pieces = 0, rune = 1, casque = 2, ticket = 3, couronne = 4, cadeau = 5, globe = 6, trophee = 7}

-- offre (OffresRobux) → icône. Grand sac : la bourse (demande d'Owen), pas le sac à dos.
local OFFRES: {[string]: string} = {
	VIP = "couronne", GrandSac = "bourse", VenteDistance = "caisse", Boost30 = "eclair", Boost120 = "eclairSablier",
	PiecesXS = "poignee", PiecesS = "bourse", PiecesM = "coffre", PiecesL = "tresor", PiecesXL = "montagne",
	CarnetDore = "livre", Benediction = "couronneHalo", PluieOr = "pluie", FeteRoyale = "feu", RuneDivine = "runeDivine",
	ToursArgile1 = "gobelet1", ToursArgile5 = "gobelet1", ToursCuivre1 = "gobelet2", ToursCuivre5 = "gobelet2",
	ToursArgent1 = "gobelet3", ToursArgent5 = "gobelet3", ToursOr1 = "gobelet4", ToursOr5 = "gobelet4",
}

local function disponible(): boolean
	return ImagesBoutique.IMAGE ~= "" and ImagesBoutique.IMAGE ~= "rbxassetid://0"
end
ImagesBoutique.disponible = disponible

local function image(parent: Instance, offset: Vector2, taille: Vector2, props: {[string]: any}?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = "Image"
	l.BackgroundTransparency = 1
	l.Image = ImagesBoutique.IMAGE
	l.ImageRectOffset, l.ImageRectSize = offset, taille
	l.ScaleType = Enum.ScaleType.Fit
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

function ImagesBoutique.icone(parent: Instance, nom: string, props: {[string]: any}?): ImageLabel?
	local n = ICONES[nom]
	if not n or not disponible() then return nil end
	return image(parent, Vector2.new((n % 5) * 200, (n // 5) * 200), Vector2.new(200, 200), props)
end

function ImagesBoutique.offre(parent: Instance, cle: string, props: {[string]: any}?): ImageLabel?
	local nom = OFFRES[cle]
	return if nom then ImagesBoutique.icone(parent, nom, props) else nil
end

function ImagesBoutique.onglet(parent: Instance, nom: string, props: {[string]: any}?): ImageLabel?
	if nom == "etoile" or nom == "couronneVIP" then
		return ImagesBoutique.icone(parent, if nom == "etoile" then "etoile" else "couronne", props)
	end
	local n = ONGLETS[nom]
	if not n or not disponible() then return nil end
	return image(parent, Vector2.new(n * 112, 806), Vector2.new(112, 112), props)
end

-- lueur ronde blanche (à teinter avec ImageColor3)
function ImagesBoutique.lueur(parent: Instance, props: {[string]: any}?): ImageLabel?
	if not disponible() then return nil end
	local l = image(parent, Vector2.new(896, 800), Vector2.new(128, 128), props)
	l.ScaleType = Enum.ScaleType.Stretch
	return l
end

return ImagesBoutique
