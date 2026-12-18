local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Donnees = require(script.Parent.Donnees)
local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))

-- Conserve la clé de la version qui attachait le bonus au favori.
local CLE_RECOMPENSE = "RecompenseFavori"

-- 18/12 : il faut être dans le groupe (communauté) pour récupérer. Liste fraîche (GetGroupsAsync), IsInGroup en repli.
-- Le J'aime ne peut pas être vérifié par un jeu Roblox : seul le client l'exige (bouton à cliquer d'abord).
local function estDansGroupe(joueur: Player): boolean
	local ok, groupes = pcall(GroupService.GetGroupsAsync, GroupService, joueur.UserId)
	if ok and type(groupes) == "table" then
		for _, g in groupes do
			if g.Id == Recompenses.GROUPE then
				return true
			end
		end
	end
	local ok2, oui = pcall(joueur.IsInGroup, joueur, Recompenses.GROUPE)
	return ok2 and oui == true
end

local reclamer = Instance.new("RemoteFunction")
reclamer.Name = Recompenses.REMOTE

reclamer.OnServerInvoke = function(joueur: Player)
	local ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
	if type(ouverture) ~= "number" or workspace:GetServerTimeNow() < ouverture then
		return "attente"
	end
	if not joueur:GetAttribute("DonneesChargees") or not Donnees.profil(joueur) then
		return "chargement"
	end
	if Donnees.fait(joueur, CLE_RECOMPENSE) then
		return "reclamee"
	end
	if not estDansGroupe(joueur) then
		return "groupe"
	end
	local stats = joueur:FindFirstChild("leaderstats")
	local pieces = stats and stats:FindFirstChild("Pièces")
	if not (pieces and pieces:IsA("IntValue")) then
		return "chargement"
	end
	pieces.Value += Recompenses.PIECES
	Donnees.marquerFait(joueur, CLE_RECOMPENSE)
	joueur:SetAttribute(Recompenses.ATTRIBUT, true)
	return "creditee"
end
reclamer.Parent = ReplicatedStorage

local function publierRecompense(joueur: Player)
	joueur:SetAttribute(Recompenses.OUVERTURE, workspace:GetServerTimeNow() + Recompenses.DELAI)
	local profil = Donnees.attendre(joueur)
	if profil and profil.faits[CLE_RECOMPENSE] then
		joueur:SetAttribute(Recompenses.ATTRIBUT, true)
	end
end

Players.PlayerAdded:Connect(publierRecompense)
for _, joueur in Players:GetPlayers() do
	task.spawn(publierRecompense, joueur)
end
