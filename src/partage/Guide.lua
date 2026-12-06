--!strict
-- Guide de découverte · MODULE PARTAGÉ
-- De petites scènes façon cinématique (bandes noires, un nain du village qui parle) qui se jouent UNE SEULE FOIS, au moment
-- où le joueur découvre quelque chose. Ce qui a été vu est sauvegardé (profil.guide, Guide.server.lua) : relancer le jeu ne
-- rejoue rien. Client : Guide.client.lua (déclencheurs et mise en scène).
-- `pnj` = attribut « Service » du nain qui parle (portrait) : Vente = Gaspard, Outils = Liesel, Forge = Brom, Taverne = Margot.

local Guide = {}

export type Scene = {pnj: string, nom: string, role: string, repliques: {string}}

Guide.SCENES = {
	bienvenue = {pnj = "Taverne", nom = "Margot", role = "Maîtresse de la Guilde", repliques = {
		"Bienvenue au village, jeune mineur ! Ici, tout commence avec une pioche et un peu de courage.",
		"Prends le wagon jusqu'à la mine, casse des minerais, puis rapporte-les à Gaspard pour les vendre.",
		"Et passe me voir à la taverne : la Guilde a toujours du travail pour un nain qui n'a pas peur de se salir les mains.",
	}},
	minerai = {pnj = "Vente", nom = "Gaspard", role = "Marchand de minerais", repliques = {
		"Joli coup de pioche ! Ton minerai file tout droit dans ton sac.",
		"Quand il est bien rempli, viens me voir au comptoir. Je paie bien… enfin, honnêtement.",
	}},
	sacPlein = {pnj = "Vente", nom = "Gaspard", role = "Marchand de minerais", repliques = {
		"Ton sac déborde, tu ne ramasses plus rien !",
		"Vends tes minerais à mon comptoir, ou fais-le agrandir chez moi (touche F) pour en porter davantage.",
	}},
	pioche = {pnj = "Outils", nom = "Liesel", role = "Forgeronne de pioches", repliques = {
		"Une pioche toute neuve ! Elle frappe plus fort et creuse plus vite.",
		"Les suivantes demandent aussi des minerais rares : garde-en toujours un peu de côté.",
	}},
	usure = {pnj = "Outils", nom = "Liesel", role = "Forgeronne de pioches", repliques = {
		"Ton outil s'use à force de cogner la roche. Cassé, il ne vaut plus grand-chose !",
		"Viens me parler à mon atelier : je répare ta pioche. Pour l'épée, vois Brom.",
	}},
	carnet = {pnj = "Taverne", nom = "Margot", role = "Maîtresse de la Guilde", repliques = {
		"Ton Passe de combat du Mineur vient de monter d'un niveau ! Tout ce que tu fais le remplit : miner, combattre, forger, pêcher.",
		"Ouvre-le avec le bouton Passe du Mineur et récupère tes récompenses avant la fin de la saison.",
	}},
	grotte = {pnj = "Forge", nom = "Brom", role = "Maître forgeron", repliques = {
		"Les grottes regorgent de trésors… et de monstres qui n'aiment pas les visiteurs.",
		"Si tu tombes là-dedans, tu perds la moitié de ce que tu y as ramassé. Une bonne épée de chez moi, ça aide !",
	}},
	legende = {pnj = "Taverne", nom = "Margot", role = "Maîtresse de la Guilde", repliques = {
		"La pioche Légende… Peu de nains l'ont tenue entre leurs mains. Toute la Guilde en parle !",
		"La statue du roi des mineurs, près de la gare, peut te faire renaître : tu repars de zéro, mais tes ventes rapporteront plus, pour toujours.",
	}},
} :: {[string]: Scene}

-- ================= Tutoriel guidé (Tutoriel.client.lua) =================
-- Étapes du premier parcours : gare → wagonnet → mine privée → 10 minerais → retour → vente → Pioche de Silex,
-- puis 2e partie : retour dans sa mine → 10 minerais avec la Silex → sortie → grands cercles des grottes coop (Brom explique).
-- Les étapes suivent ce que le joueur fait (lieu, minerais cassés, vente) : on ne sauvegarde que les paliers de la 2e partie et la fin (clés ci-dessous).
Guide.CLES_TUTO = {tutoFini = true, tutoPasse = true, tutoSilexAchetee = true, tutoEssai = true} :: {[string]: boolean}
Guide.TUTO_RECOMPENSE = 25 -- pièces offertes à la fin (versées par le serveur, une seule fois, si la Silex est bien achetée)
Guide.TUTO_MINERAIS_MINE = 10 -- minerais à casser dans sa mine privée avant la première vente
Guide.TUTO_MINERAIS_SILEX = 10 -- minerais à casser avec la Silex dans sa mine (2e partie) avant les grottes coop

Guide.SCENES.tutoIntro = {pnj = "Taverne", nom = "Margot", role = "Maîtresse de la Guilde", repliques = {
	"Bienvenue au village, jeune mineur ! Je vais te montrer comment devenir riche… à coups de pioche.",
	"Ton but : miner, vendre, puis t'offrir la Pioche de Silex chez Liesel. Suis simplement les flèches dorées au sol !",
}}
Guide.SCENES.tutoSilex = {pnj = "Outils", nom = "Liesel", role = "Forgeronne de pioches", repliques = {
	"Ta première vraie pioche ! Elle frappe bien plus fort que celle du bûcheron.",
	"Va l'essayer dans ta mine privée : suis les flèches, tu vas sentir la différence !",
}}
Guide.SCENES.tutoFin = {pnj = "Forge", nom = "Brom", role = "Maître forgeron", repliques = {
	"Voici les grottes coop ! Entre dans un de ces grands cercles, seul ou avec jusqu'à trois amis, puis choisis ta profondeur.",
	"Là-dessous, tu combattras des monstres, tu ramasseras des minerais rares et tu feras avancer tes quêtes.",
	"Mais attention : plus le niveau de la grotte est profond, plus les monstres sont coriaces… et plus le butin est beau !",
	"La Guilde t'offre une petite prime. Va voir Margot à la taverne : elle a des quêtes pour toi. Bonne mine !",
}}

function Guide.existe(cle: any): boolean
	return type(cle) == "string" and (Guide.SCENES[cle] ~= nil or Guide.CLES_TUTO[cle] == true)
end

return Guide
