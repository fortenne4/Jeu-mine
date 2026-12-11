--!strict
-- Guide de découverte · MODULE PARTAGÉ
-- De petites scènes façon cinématique (bandes noires, un nain du village qui parle) qui se jouent UNE SEULE FOIS, au moment
-- où le joueur découvre quelque chose. Ce qui a été vu est sauvegardé (profil.guide, Guide.server.lua) : relancer le jeu ne
-- rejoue rien. Client : Guide.client.lua (déclencheurs et mise en scène).
-- `pnj` = attribut « Service » du nain qui parle (portrait) : Vente = Gaspard, Outils = Liesel, Forge = Brom, Taverne = Margot.

local Guide = {}

export type Scene = {pnj: string, nom: string, role: string, repliques: {string}, auto: number?} -- auto : réplique passée toute seule après N s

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
		"Chaque nouvelle pioche te rend plus fort !",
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
-- 08/12 : refonte du tuto (étapes contrôlées par le serveur : Partage › TutoParcours, ParcoursTuto.lua).
-- Clés de profil.guide gardées pour l'ancien tuto : un joueur qui a « tutoFini » ou « tutoPasse » ne le refait jamais.
-- Ces clés sont écrites par le serveur seulement (Guide.server refuse qu'un client les envoie).
Guide.CLES_TUTO = {tutoFini = true, tutoPasse = true, tutoSilexAchetee = true, tutoEssai = true} :: {[string]: boolean}

-- 11/12 : jouée quand l'objectif « Explore une grotte ! » commence (après la pioche de Cuivre)
Guide.SCENES.invitationGrottes = {pnj = "Forge", nom = "Brom", role = "Maître forgeron", repliques = {
	"Avec cette pioche, tu es prêt pour les grottes ! Il y a des trésors… et des monstres.",
	"Appuie sur GROTTES dans ton menu, puis entre dans le grand cercle violet. Seul ou avec des amis !",
}}

Guide.SCENES.tutoIntro = {pnj = "Taverne", nom = "Margot", role = "Maîtresse de la Guilde", auto = 2.2, repliques = {
	-- 10/12 : une seule réplique très courte (public jeune), jouée juste après le rocher d'accueil (premier coup de pioche)
	"Super coup de pioche ! Suis les flèches dorées !",
}}

function Guide.existe(cle: any): boolean
	return type(cle) == "string" and (Guide.SCENES[cle] ~= nil or Guide.CLES_TUTO[cle] == true)
end

return Guide
