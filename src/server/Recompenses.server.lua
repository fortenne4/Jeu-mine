local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Donnees = require(script.Parent.Donnees)
local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))

local CLE_FAVORI = "RecompenseFavori"
local DELAI_VERIFICATION = 15
-- Adresse HTTPS du relais de l'équipe (outils/recompenses/favoris.mjs).
local URL_RELAIS = ""
local NOM_SECRET = "RECOMPENSES_FAVORIS"
local disponible = URL_RELAIS:match("^https://") ~= nil and game.GameId == Recompenses.UNIVERS
local derniereVerification: { [Player]: number } = {}
local enCours: { [Player]: boolean } = {}

local verification = Instance.new("RemoteFunction")
verification.Name = Recompenses.REMOTE
verification:SetAttribute("Disponible", disponible)

verification.OnServerInvoke = function(joueur: Player)
	if Donnees.fait(joueur, CLE_FAVORI) then
		return "reclamee"
	end
	if not disponible then
		return "indisponible"
	end
	local profil = Donnees.profil(joueur)
	if not profil or not joueur:GetAttribute("DonneesChargees") then
		return "chargement"
	end
	local maintenant = os.clock()
	local derniere = derniereVerification[joueur]
	if enCours[joueur] or (derniere and maintenant - derniere < DELAI_VERIFICATION) then
		return "delai"
	end
	derniereVerification[joueur] = maintenant
	enCours[joueur] = true
	local ok, favori = pcall(function()
		local reponse = HttpService:RequestAsync({
			Url = URL_RELAIS,
			Method = "POST",
			Headers = {
				Authorization = HttpService:GetSecret(NOM_SECRET):AddPrefix("Bearer "),
				["Content-Type"] = "application/json",
			},
			Body = HttpService:JSONEncode({ joueur = joueur.UserId }),
		})
		if not reponse.Success then
			return nil
		end
		local resultat = HttpService:JSONDecode(reponse.Body)
		return resultat.favori
	end)
	enCours[joueur] = nil
	if not ok or type(favori) ~= "boolean" or Donnees.profil(joueur) ~= profil then
		return "indisponible"
	end
	if not favori then
		return "absent"
	end
	local stats = joueur:FindFirstChild("leaderstats")
	local pieces = stats and stats:FindFirstChild("Pièces")
	if not (pieces and pieces:IsA("IntValue")) then
		return "chargement"
	end
	if Donnees.fait(joueur, CLE_FAVORI) then
		return "reclamee"
	end
	pieces.Value += Recompenses.PIECES_FAVORI
	Donnees.marquerFait(joueur, CLE_FAVORI)
	joueur:SetAttribute(CLE_FAVORI, true)
	return "creditee"
end
verification.Parent = ReplicatedStorage

local function publierRecompense(joueur: Player)
	local profil = Donnees.attendre(joueur)
	if profil and profil.faits[CLE_FAVORI] then
		joueur:SetAttribute(CLE_FAVORI, true)
	end
end
Players.PlayerAdded:Connect(publierRecompense)
for _, joueur in Players:GetPlayers() do
	task.spawn(publierRecompense, joueur)
end
Players.PlayerRemoving:Connect(function(joueur)
	derniereVerification[joueur] = nil
	enCours[joueur] = nil
end)
