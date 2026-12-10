-- Filons dorés · SCRIPT SERVEUR.
-- Dans les mines privées, CHANCE des nœuds de minerai qui apparaissent sont « dorés » (attribut « Dore ») : ils brillent
-- (FilonsDores.client) et donnent un minerai de plus quand on les casse (PiocheBraise.server ajoute 1 à « BonusSerie »,
-- lu par Minerais.server), avec « FILON DORÉ ! ×2 » à l'écran. Ne change ni quels minerais apparaissent ni combien
-- (chances de CouchesMine, travail de Noah) : seulement le butin d'un nœud sur cinquante.
-- Économie : + CHANCE de minerais en moyenne (≈ +2 %), négligeable sur le rythme (outils/SimulationEconomie.ps1) ;
-- +10 % pendant les 30 premières minutes d'un joueur.

-- Chance du débutant (10/12) : pendant les 30 premières minutes de jeu (attribut joueur « ChanceDebutant », posé par
-- ChanceDebutant.server), CHANCE_DEBUTANT au lieu de CHANCE dans SA mine.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local CHANCE = 0.02
local CHANCE_DEBUTANT = 0.10
local tirage = Random.new()

local function surNoeud(coeur: Instance)
	-- nœud de mine privée : attribut « Proprietaire » posé avant le tag (MinePrivee, creerNoeud)
	local proprietaire = coeur:GetAttribute("Proprietaire")
	if coeur:IsA("BasePart") and proprietaire ~= nil and coeur:GetAttribute("Dore") == nil then
		local joueur = if type(proprietaire) == "number" then Players:GetPlayerByUserId(proprietaire) else nil
		local chance = if joueur and joueur:GetAttribute("ChanceDebutant") ~= nil then CHANCE_DEBUTANT else CHANCE
		coeur:SetAttribute("Dore", tirage:NextNumber() < chance)
	end
end

CollectionService:GetInstanceAddedSignal("Minerai"):Connect(surNoeud)
for _, coeur in CollectionService:GetTagged("Minerai") do
	surNoeud(coeur)
end
