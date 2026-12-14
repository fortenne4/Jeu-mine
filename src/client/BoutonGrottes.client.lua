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
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Focus = require(script.Parent:WaitForChild("Focus"))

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

-- Objectif « Explore une grotte ! » (14/12) : focus sur ce bouton (sur MENU d'abord quand le rail est replié), qui emmène
-- devant les cercles ; la suite (grotte de niveau 1) est dans InterfaceGrottes.client. Rien dans la caverne : les flèches
-- mènent au cercle. « Quitter » le cache une minute.
local PROPRIO = "grottes"
local PAUSE_QUITTER = 60
task.spawn(function()
	local menu = rail.bouton.Parent and rail.bouton.Parent:FindFirstChild("MenuRail")
	local pause, calme = 0, 0
	local function quitter()
		pause = os.clock() + PAUSE_QUITTER
		Focus.retirer(PROPRIO)
	end
	while true do
		task.wait(0.2)
		local perso = joueur.Character
		local r = perso and perso:FindFirstChild("HumanoidRootPart")
		local lieu = if r and r:IsA("BasePart") then TutoParcours.lieu(r.Position) else "grotte"
		local cam = workspace.CurrentCamera
		local qui = Focus.proprietaire()
		local voulu = numeroGrotte > 0 and joueur:GetAttribute("ObjectifDebutant") == numeroGrotte and (lieu == "village" or lieu == "mine")
			and os.clock() > pause and os.clock() - dernier > 8 -- le voyage est en cours après un appui
			and not Curseur.autreQue("Focus") and joueur:GetAttribute("GuideActif") ~= true
			and not (cam and cam.CameraType == Enum.CameraType.Scriptable) and (qui == nil or qui == PROPRIO)
		-- 3 s de calme d'abord : « BIEN JOUÉ ! » et la scène de Brom passent avant
		calme = if voulu then calme + 0.2 else 0
		if voulu and calme >= 3 then
			if Focus.visible(rail.bouton) then
				Focus.montrer(PROPRIO, rail.bouton, "Va aux grottes : des trésors t'attendent !", {quitter = quitter})
			elseif menu and Focus.visible(menu) then
				Focus.montrer(PROPRIO, menu :: GuiObject, "Ouvre le menu.", {quitter = quitter})
			else
				Focus.retirer(PROPRIO)
			end
		elseif not voulu and qui == PROPRIO then
			Focus.retirer(PROPRIO)
		end
	end
end)

-- entrée / sortie de grotte : un coup d'œil par seconde suffit
while true do
	task.wait(1)
	maj()
end
