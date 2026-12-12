local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Donnees = require(script.Parent.Donnees)
local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))

-- Clé historique de la récompense (déjà utilisée quand le bonus était lié au favori) : pas de double paiement.
local CLE_RECOMPENSE = "RecompenseFavori"

local reclamer = Instance.new("RemoteFunction")
reclamer.Name = Recompenses.REMOTE

-- 12/12 : les 200 pièces se débloquent en mettant le jeu en favori (une fois par profil ; déjà reçues = pas de double)
local CLE_FAVORI = "FavoriFait"
local function crediter(joueur: Player): string
	if Donnees.fait(joueur, CLE_RECOMPENSE) then
		return "reclamee"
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

-- Récupérer les pièces quand le jeu était déjà dans ses favoris (vérifié par le client auprès de Roblox)
reclamer.OnServerInvoke = function(joueur: Player)
	if not joueur:GetAttribute("DonneesChargees") or not Donnees.profil(joueur) then
		return "chargement"
	end
	if not Donnees.fait(joueur, CLE_FAVORI) then
		return "favori"
	end
	return crediter(joueur)
end
reclamer.Parent = ReplicatedStorage

-- Demande de favori (12/12) : le client dit ce qu'a donné la fenêtre ; on le garde pour ne plus redemander
-- « ok » / « deja » : favori fait, plus jamais demandé · « refus » : une partie de plus sans favori (une fois par partie)
local CLE_REFUS = "FavoriRefus"
local refusCompte: {[Player]: boolean} = {}
local resultatFavori = Instance.new("RemoteEvent")
resultatFavori.Name = Recompenses.REMOTE_FAVORI
resultatFavori.OnServerEvent:Connect(function(joueur: Player, resultat: any)
	if not Donnees.profil(joueur) then return end
	if resultat == "ok" or resultat == "deja" then
		if not Donnees.fait(joueur, CLE_FAVORI) then
			Donnees.marquerFait(joueur, CLE_FAVORI)
		end
		joueur:SetAttribute(Recompenses.FAVORI_FAIT, true)
		-- accepté dans la fenêtre : les pièces tombent tout de suite (« deja » : bouton RÉCUPÉRER)
		if resultat == "ok" then crediter(joueur) end
	elseif resultat == "refus" and not refusCompte[joueur] and not Donnees.fait(joueur, CLE_FAVORI) then
		refusCompte[joueur] = true
		local n = math.min((Donnees.fait(joueur, CLE_REFUS) or 0) + 1, Recompenses.REFUS_MAX)
		Donnees.noterFait(joueur, CLE_REFUS, n)
		joueur:SetAttribute(Recompenses.FAVORI_REFUS, n)
	end
end)
resultatFavori.Parent = ReplicatedStorage
Players.PlayerRemoving:Connect(function(joueur)
	refusCompte[joueur] = nil
end)

local function publierRecompense(joueur: Player)
	joueur:SetAttribute(Recompenses.OUVERTURE, workspace:GetServerTimeNow() + Recompenses.DELAI)
	local profil = Donnees.attendre(joueur)
	if profil and profil.faits[CLE_RECOMPENSE] then
		joueur:SetAttribute(Recompenses.ATTRIBUT, true)
	end
	if profil then
		if profil.faits[CLE_FAVORI] then joueur:SetAttribute(Recompenses.FAVORI_FAIT, true) end
		joueur:SetAttribute(Recompenses.FAVORI_REFUS, profil.faits[CLE_REFUS] or 0)
	end
end

Players.PlayerAdded:Connect(publierRecompense)
for _, joueur in Players:GetPlayers() do
	task.spawn(publierRecompense, joueur)
end
