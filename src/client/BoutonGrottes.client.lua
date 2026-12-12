--!strict
-- Bouton « GROTTES » du rail · SCRIPT CLIENT (11/12)
-- Personne ne trouvait les grottes coop : un appui emmène devant les deux grands cercles violets de la caverne
-- (Grottes.server, remote « Aller » : fondu au noir, VoyageTuto.versGrottes). Caché pendant le tuto et dans une grotte ;
-- pastille « 1 » pendant l'objectif débutant « Explore une grotte ! » (Partage › TutoParcours).
-- L'invite « Aller aux grottes » de la vitrine du village (VitrineGrottes.server) suit la même règle.
-- 12/12 : caché aussi avant l'objectif « Explore une grotte ! » (TutoParcours.grottesFermees ; le serveur refuse aussi).
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(6)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TutoParcours = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("TutoParcours"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))

local joueur = Players.LocalPlayer
local aller = ReplicatedStorage:WaitForChild("Grottes"):WaitForChild("Aller") :: RemoteEvent

-- ordre 0 : en tête du rail, sous le menu
local rail = RailHUD.bouton({nom = "Grottes", ordre = 0, icone = "💎", texte = "GROTTES COOP · TRÉSORS ET BOSS",
	couleur = Color3.fromRGB(92, 52, 140)})

local numeroGrotte = 0
for i, o in TutoParcours.OBJECTIFS do
	if o.id == "grotte" then numeroGrotte = i end
end

local function dansGrotte(): boolean
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return r ~= nil and r:IsA("BasePart") and TutoParcours.lieu(r.Position) == "grotte"
end

local visible: boolean?, pastille: number? = nil, nil
local function maj()
	-- le rail ne se réarrange que si quelque chose change
	-- 12/12 : caché aussi tant que les objectifs avant « Explore une grotte ! » ne sont pas faits
	local v = not TutoParcours.grottesFermees(joueur) and not dansGrotte()
	local n = if numeroGrotte > 0 and joueur:GetAttribute("ObjectifDebutant") == numeroGrotte then 1 else 0
	if v ~= visible then visible = v; rail.visible(v) end
	if n ~= pastille then pastille = n; rail.pastille(n) end
	local carte = workspace:FindFirstChild("Carte")
	local village = carte and carte:FindFirstChild("Village")
	local vitrine = village and village:FindFirstChild("VitrineGrottes")
	local ancre = vitrine and vitrine:FindFirstChild("InviteGrottes")
	local invite = ancre and ancre:FindFirstChild("AllerAuxGrottes")
	if invite and invite:IsA("ProximityPrompt") and invite.Enabled ~= v then invite.Enabled = v end
end
joueur:GetAttributeChangedSignal("TutoEtape"):Connect(maj)
joueur:GetAttributeChangedSignal("ObjectifDebutant"):Connect(maj)
maj()

local dernier = -math.huge
rail.bouton.Activated:Connect(function()
	if os.clock() - dernier < 4 then return end
	dernier = os.clock()
	UI.jouer("clic")
	aller:FireServer()
end)

-- entrée / sortie de grotte : un coup d'œil par seconde suffit
while true do
	task.wait(1)
	maj()
end
