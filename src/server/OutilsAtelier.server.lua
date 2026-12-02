-- Réparer / améliorer ses outils · SCRIPT SERVEUR (refonte de l'économie, phase 2b ; règles : UsureOutils.lua)
-- Depuis le 02/12, plus d'invites R / F : ce sont les choix du dialogue de Liesel (« InteractionLiesel », la pioche
-- équipée) et de Brom (« InteractionForge », l'épée forgée équipée) qui demandent l'action (DialoguePNJ.lua côté client).
-- RemoteEvent « Outils » : client → serveur (genre, action) ; serveur → client {ok, message}.
-- Autorisé : Pioche/Reparer, Pioche/Ameliorer, Epee/Reparer. L'amélioration d'épée est refusée (et par UsureOutils).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UsureOutils = require(script.Parent:WaitForChild("UsureOutils"))

local DISTANCE = 16 -- même distance que la fermeture des fenêtres de Liesel et Brom

local remote = Instance.new("RemoteEvent")
remote.Name = "Outils"
remote.Parent = ReplicatedStorage

local derniers: {[Player]: number} = {}
local points: {[string]: BasePart} = {} -- genre → point d'interaction du PNJ (Liesel : Pioche, Brom : Epee)

local function agir(joueur: Player, point: BasePart, genre: string, action: string)
	local t = os.clock()
	if t - (derniers[joueur] or 0) < 0.8 then return end
	derniers[joueur] = t
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine or (racine.Position - point.Position).Magnitude > DISTANCE then return end
	local ok, message
	if action == "Reparer" then
		ok, message = UsureOutils.reparer(joueur, genre)
	else
		ok, message = UsureOutils.ameliorer(joueur, genre)
	end
	remote:FireClient(joueur, {ok = ok, message = message})
end

local function installer(nomPoint: string, genre: string)
	task.spawn(function()
		local debut = os.clock()
		local point = workspace:FindFirstChild(nomPoint, true)
		while not point and os.clock() - debut < 150 do
			task.wait(1)
			point = workspace:FindFirstChild(nomPoint, true)
		end
		if not (point and point:IsA("BasePart")) then
			warn("[Outils] " .. nomPoint .. " introuvable : pas de réparation ni d'amélioration ici.")
			return
		end
		points[genre] = point
	end)
end

installer("InteractionLiesel", "Pioche")
installer("InteractionForge", "Epee")

-- Demande venue du dialogue (choix « Réparer » / « Améliorer ») : tout est revérifié ici
remote.OnServerEvent:Connect(function(joueur: Player, genre: any, action: any)
	if genre ~= "Pioche" and genre ~= "Epee" then return end
	-- 02/12 : plus aucune amélioration (ni épée ni pioche), seulement la réparation
	if action ~= "Reparer" then
		if action == "Ameliorer" then
			remote:FireClient(joueur, {ok = false, message = "Les outils ne s'améliorent plus."})
		end
		return
	end
	local point = points[genre]
	if point and point.Parent then
		agir(joueur, point, genre, action)
	end
end)

-- la pioche équipée change (achat, choix chez Liesel) : force et coûts à republier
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
Players.PlayerRemoving:Connect(function(j)
	derniers[j] = nil
end)
