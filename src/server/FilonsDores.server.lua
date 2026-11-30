-- Filons dorés · SCRIPT SERVEUR.
-- Dans les mines privées, CHANCE des nœuds de minerai qui apparaissent sont « dorés » (attribut « Dore ») : ils brillent
-- (FilonsDores.client) et donnent un minerai de plus quand on les casse (PiocheBraise.server ajoute 1 à « BonusSerie »,
-- lu par Minerais.server), avec « FILON DORÉ ! ×2 » à l'écran. Ne change ni quels minerais apparaissent ni combien
-- (chances de CouchesMine, travail de Noah) : seulement le butin d'un nœud sur cinquante.
-- Économie : + CHANCE de minerais en moyenne (≈ +2 %), négligeable sur le rythme (outils/SimulationEconomie.ps1).

local CollectionService = game:GetService("CollectionService")

local CHANCE = 0.02
local tirage = Random.new()

local function surNoeud(coeur: Instance)
	-- nœud de mine privée : attribut « Proprietaire » posé avant le tag (MinePrivee, creerNoeud)
	if coeur:IsA("BasePart") and coeur:GetAttribute("Proprietaire") ~= nil and coeur:GetAttribute("Dore") == nil then
		coeur:SetAttribute("Dore", tirage:NextNumber() < CHANCE)
	end
end

CollectionService:GetInstanceAddedSignal("Minerai"):Connect(surNoeud)
for _, coeur in CollectionService:GetTagged("Minerai") do
	surNoeud(coeur)
end
