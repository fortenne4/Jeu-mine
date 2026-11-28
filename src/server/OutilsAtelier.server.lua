-- Réparer / améliorer ses outils · SCRIPT SERVEUR (refonte de l'économie, phase 2b ; règles : UsureOutils.lua)
-- Deux invites de plus chez Liesel (« InteractionLiesel », la pioche équipée) et chez Brom (« InteractionForge »,
-- l'épée forgée équipée) : « Réparer » (touche R) et « Améliorer » (touche F). Réponse : RemoteEvent « Outils »
-- {ok, message}. Le texte des invites (coût pour CE joueur) est ajusté côté client par OutilsEtat.client.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UsureOutils = require(script.Parent:WaitForChild("UsureOutils"))

local DISTANCE = 12

local remote = Instance.new("RemoteEvent")
remote.Name = "Outils"
remote.Parent = ReplicatedStorage

local derniers: {[Player]: number} = {}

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

local function invite(point: BasePart, nom: string, texte: string, touche: Enum.KeyCode, manette: Enum.KeyCode, decalage: number,
	genre: string, action: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = nom
	prompt.ActionText = texte
	prompt.KeyboardKeyCode = touche
	prompt.GamepadKeyCode = manette
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, decalage)
	prompt:SetAttribute("Outil", genre)
	prompt:SetAttribute("Action", action)
	prompt.Parent = point
	prompt.Triggered:Connect(function(joueur)
		agir(joueur, point, genre, action)
	end)
end

local function installer(nomPoint: string, genre: string, objet: string)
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
		invite(point, "PromptReparer" .. genre, "Réparer " .. objet, Enum.KeyCode.R, Enum.KeyCode.ButtonB, -40, genre, "Reparer")
		invite(point, "PromptAmeliorer" .. genre, "Améliorer " .. objet, Enum.KeyCode.F, Enum.KeyCode.ButtonY, 35, genre, "Ameliorer")
	end)
end

installer("InteractionLiesel", "Pioche", "ma pioche")
installer("InteractionForge", "Epee", "mon épée")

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
