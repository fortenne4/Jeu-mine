--!strict
-- Rappels du cadeau du jour · SCRIPT CLIENT (11/12)
-- Juste après avoir pris le cadeau du jour (le joueur sait qu'il y en a un demain), on lui propose une fois par session
-- la fenêtre Roblox « Activer les notifications » (texte imposé par Roblox ; jamais montrée aux moins de 13 ans, à ceux qui
-- ont déjà accepté, ni plus d'une fois tous les 30 jours : Roblox décide). Le rappel lui-même est rangé par
-- Quotidien.server et envoyé par le robot GitHub (outils/notifications/envoyer_rappels.py). 13/12 : aussi au premier objectif débutant réussi.
if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")

local joueur = Players.LocalPlayer
local etat = ReplicatedStorage:WaitForChild("Quotidien") :: RemoteEvent
local propose = ReplicatedStorage:WaitForChild("RappelPropose") :: RemoteEvent

local ATTENTE = 4 -- laisse finir la célébration du cadeau
local disponibleAvant = false
local demande = false

local function proposer()
	if demande then return end
	demande = true
	task.wait(ATTENTE)
	-- pas par-dessus une scène de guide
	local t0 = os.clock()
	while joueur:GetAttribute("GuideActif") and os.clock() - t0 < 30 do
		task.wait(0.5)
	end
	local ok, peut = pcall(ExperienceNotificationService.CanPromptOptInAsync, ExperienceNotificationService)
	if ok and peut then
		propose:FireServer()
		pcall(ExperienceNotificationService.PromptOptIn, ExperienceNotificationService)
	end
end

-- 13/12 : seuls 12 joueurs en 7 jours voyaient la demande (il fallait revenir prendre un 2e cadeau). Elle est aussi
-- proposée au premier objectif débutant réussi (« ObjectifDebutant » qui avance, récompense en pièces) : un joueur
-- accroché, à un moment calme. Pas à la fin du tuto : c'est là que les joueurs partent (entonnoir du 12/12).
-- Toujours une seule fois par partie.
local objectifAvant = joueur:GetAttribute("ObjectifDebutant")
joueur:GetAttributeChangedSignal("ObjectifDebutant"):Connect(function()
	local o = joueur:GetAttribute("ObjectifDebutant")
	if type(o) == "number" and type(objectifAvant) == "number" and objectifAvant >= 2 and o > objectifAvant then -- le 1er (Silex) est sauté à la fin du tuto
		task.spawn(proposer)
	end
	objectifAvant = o
end)

etat.OnClientEvent:Connect(function(e)
	if type(e) ~= "table" then return end
	local dispo = e.disponible == true
	-- cadeau qui vient d'être pris pendant cette partie
	if disponibleAvant and not dispo then task.spawn(proposer) end
	disponibleAvant = dispo
end)
