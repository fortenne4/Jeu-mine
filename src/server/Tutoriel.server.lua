--!strict
-- Tutoriel principal · SCRIPT SERVEUR : démarre la progression contrôlée du tuto (logique : ParcoursTuto.lua ;
-- étapes : Partage › TutoParcours ; guidage à l'écran : Tutoriel.client.lua).
require(script.Parent:WaitForChild("ParcoursTuto")).demarrer()
