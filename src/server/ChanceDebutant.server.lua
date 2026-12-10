-- Chance du débutant · SCRIPT SERVEUR (10/12).
-- Temps de jeu cumulé de chaque joueur, sauvegardé dans Donnees.faits.tempsJeu (secondes). Pendant les DUREE premières
-- secondes, l'attribut joueur « ChanceDebutant » (minutes restantes) est posé : filons dorés plus fréquents
-- (FilonsDores.server) et petit message à l'entrée de la mine (ChanceDebutant.client).
-- Anciens joueurs (profil sans tempsJeu mais déjà avancé : Force ou record de profondeur) : pas de chance du débutant.
local Players = game:GetService("Players")
local Donnees = require(script.Parent:WaitForChild("Donnees"))

local DUREE = 30 * 60
local CLE = "tempsJeu"
local PAS = 30 -- secondes entre deux relevés
local FORCE_ANCIEN, RECORD_ANCIEN = 2000, 60

local suivis: {[Player]: number} = {} -- [joueur] = os.clock() du dernier relevé

local function publier(joueur: Player, total: number)
	local reste = if total < DUREE then math.ceil((DUREE - total) / 60) else nil
	if joueur:GetAttribute("ChanceDebutant") ~= reste then joueur:SetAttribute("ChanceDebutant", reste) end
end

-- Ajoute le temps écoulé depuis le dernier relevé ; arrête le suivi après DUREE
local function relever(joueur: Player)
	local depuis = suivis[joueur]
	if not depuis or not Donnees.profil(joueur) then return end
	local ecoule = math.floor(os.clock() - depuis)
	if ecoule < 1 then return end
	suivis[joueur] = depuis + ecoule
	local total = math.min(DUREE, (Donnees.fait(joueur, CLE) or 0) + ecoule)
	Donnees.noterFait(joueur, CLE, total)
	publier(joueur, total)
	if total >= DUREE then suivis[joueur] = nil end
end

local function surJoueur(joueur: Player)
	local p = Donnees.attendre(joueur)
	if not p or not joueur.Parent then return end
	local total = Donnees.fait(joueur, CLE)
	if total == nil then
		local ancien = (tonumber(p.force) or 0) >= FORCE_ANCIEN or (Donnees.fait(joueur, "recordMine") or 0) >= RECORD_ANCIEN
		total = if ancien then DUREE else 0
		Donnees.noterFait(joueur, CLE, total)
	end
	publier(joueur, total)
	if total < DUREE then suivis[joueur] = os.clock() end
end

Players.PlayerAdded:Connect(surJoueur)
for _, joueur in Players:GetPlayers() do
	task.spawn(surJoueur, joueur)
end
Players.PlayerRemoving:Connect(function(joueur)
	relever(joueur)
	suivis[joueur] = nil
end)

while true do
	task.wait(PAS)
	for joueur in suivis do
		relever(joueur)
	end
end
