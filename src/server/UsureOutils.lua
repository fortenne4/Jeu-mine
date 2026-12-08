--!strict
-- Bonus des outils · MODULE SERVEUR (ancien module d'usure et d'amélioration)
-- 08/12 : plus d'usure ni de réparation (retirées à la demande de l'équipe) : un outil ne s'abîme plus jamais.
-- Les améliorations sont fermées depuis le 02/12, mais les niveaux déjà acquis (+1 à +5) gardent leur bonus :
-- +BONUS_NIVEAU de force par niveau. Données : profil.outils[cle] = {u, n} (« Pioche:<id> » / « Epee:<id objet> ») ;
-- seul n (niveau) est encore lu, u (ancienne usure) est ignoré (format des données inchangé).
-- Branché sur : PiocheBraise.server (attribut joueur « MultPioche »), Epee.server (dégâts de l'épée × multiplicateur).
-- Attributs joueur publiés : NiveauPioche / NiveauEpee, MultPioche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Pioches = require(Partage:WaitForChild("Pioches"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))

local UsureOutils = {}

UsureOutils.BONUS_NIVEAU = 0.08

-- joueur : la pioche équipée est l'attribut « Pioche » (Boutique.server) ; profil.equipee n'est recopié qu'à la sauvegarde
local function cleEquipee(p: any, genre: string, joueur: Player?): string?
	if genre == "Pioche" then
		local def = Pioches.get(if joueur then (joueur:GetAttribute("Pioche") or p.equipee) else p.equipee)
		return if def then "Pioche:" .. def.id else nil
	end
	local id = p.equipement and p.equipement.Epee
	if not id then return nil end
	for _, o in p.objets do
		if o.id == id and o.type == "Epee" then
			return "Epee:" .. o.id
		end
	end
	return nil
end

local function niveau(p: any, genre: string, joueur: Player?): number?
	local cle = p and cleEquipee(p, genre, joueur)
	if not cle then return nil end
	local e = p.outils[cle]
	return if e then math.clamp(math.floor(tonumber(e.n) or 0), 0, 5) else 0
end

function UsureOutils.multiplicateur(p: any, genre: string, joueur: Player?): number
	return 1 + UsureOutils.BONUS_NIVEAU * (niveau(p, genre, joueur) or 0)
end

function UsureOutils.publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	for _, genre in {"Pioche", "Epee"} do
		joueur:SetAttribute("Niveau" .. genre, niveau(p, genre, joueur))
	end
	joueur:SetAttribute("MultPioche", UsureOutils.multiplicateur(p, "Pioche", joueur))
end

-- Republie à chaque changement du profil (pioche ou épée changée, achat, forge…)
Donnees.surChangement(function(joueur: Player)
	UsureOutils.publier(joueur)
end)

local Players = game:GetService("Players")
local function surJoueur(joueur: Player)
	joueur:GetAttributeChangedSignal("Pioche"):Connect(function()
		UsureOutils.publier(joueur)
	end)
	joueur:GetAttributeChangedSignal("DonneesChargees"):Connect(function()
		UsureOutils.publier(joueur)
	end)
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	surJoueur(j)
end

return UsureOutils
