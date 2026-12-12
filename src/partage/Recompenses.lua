return {
	REMOTE = "ReclamerRecompense",
	ATTRIBUT = "RecompenseUniquePrise",
	OUVERTURE = "RecompenseOuverture",
	PLACE_ACCUEIL = 103474431839210,
	DELAI = 180,
	PIECES = 200,
	-- 12/12 : demande de favori (aucune récompense n'en dépend : les 200 pièces restent offertes à tous)
	REMOTE_FAVORI = "ResultatFavori",
	FAVORI_FAIT = "FavoriFait", -- attribut joueur : le jeu est dans ses favoris (accepté ici ou déjà fait)
	FAVORI_REFUS = "FavoriRefus", -- attribut joueur : nombre de parties où il a dit « plus tard »
	REFUS_MAX = 3, -- au-delà, on ne redemande plus
}
