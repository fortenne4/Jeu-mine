-- Agrandir le sac chez Gaspard · SCRIPT SERVEUR (refonte de l'économie, phase 2)
-- Une 2e invite (« Agrandir le sac », touche F) sur le point d'interaction de Gaspard (« InteractionMarchand »,
-- posé par Marchand.server.lua). Le serveur vérifie les pièces, passe au niveau suivant (Partage.SacMineur)
-- et répond par le RemoteEvent « SacMineur » {ok, message} (affiché par SacCapacite.client.lua).
-- Le texte de l'invite (places et prix du niveau suivant) est ajusté chez chaque joueur par SacCapacite.client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SacMineur = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("SacMineur"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local ParcoursTuto = require(script.Parent:WaitForChild("ParcoursTuto")) -- tutoriel : l'argent de la première vente va à la Silex (11/12)

local MONNAIE = "Pièces"
local DISTANCE = 12

local remote = Instance.new("RemoteEvent")
remote.Name = "SacMineur"
remote.Parent = ReplicatedStorage

local function compteur(joueur: Player): IntValue?
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild(MONNAIE)
	return if v and v:IsA("IntValue") then v else nil
end

local derniers: {[Player]: number} = {}

local function agrandir(joueur: Player, point: BasePart)
	local t = os.clock()
	if t - (derniers[joueur] or 0) < 0.8 then
		return
	end
	derniers[joueur] = t
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine or (racine.Position - point.Position).Magnitude > DISTANCE then
		return
	end
	local p = Donnees.profil(joueur)
	if not p then
		remote:FireClient(joueur, {ok = false, message = "Patiente un instant…"})
		return
	end
	if ParcoursTuto.etape(joueur) then
		-- même prix que la pioche de Silex (150) : un débutant y perdrait l'argent de sa première vente
		remote:FireClient(joueur, {ok = false, message = "Suis d'abord les conseils du tutoriel"})
		return
	end
	local suivant = SacMineur.suivant(p.sacNiveau)
	if not suivant then
		remote:FireClient(joueur, {ok = false, message = "Ton sac est déjà le plus grand du royaume !"})
		return
	end
	local pieces = compteur(joueur)
	if not pieces or pieces.Value < suivant.prix then
		remote:FireClient(joueur, {ok = false, message = string.format("Il te faut %d pièces pour un sac de %d places", suivant.prix, suivant.places)})
		return
	end
	pieces.Value -= suivant.prix
	p.sacNiveau += 1
	Donnees.notifier(joueur)
	Donnees.publierSac(joueur)
	remote:FireClient(joueur, {ok = true, message = string.format("Sac agrandi : %d places !", suivant.places)})
end

task.spawn(function()
	local debut = os.clock()
	local point = workspace:FindFirstChild("InteractionMarchand", true)
	while not point and os.clock() - debut < 150 do
		task.wait(1)
		point = workspace:FindFirstChild("InteractionMarchand", true)
	end
	if not (point and point:IsA("BasePart")) then
		warn("[Sac] Point d'interaction de Gaspard introuvable : pas d'agrandissement du sac.")
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptAgrandirSac"
	prompt.ActionText = "Agrandir le sac"
	prompt.ObjectText = "Gaspard"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, -40)
	prompt.Parent = point
	prompt.Triggered:Connect(function(joueur)
		agrandir(joueur, point :: BasePart)
	end)
end)

Players.PlayerRemoving:Connect(function(j)
	derniers[j] = nil
end)
