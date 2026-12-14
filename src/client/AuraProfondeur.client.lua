--!strict
-- Aura de profondeur · SCRIPT CLIENT (14/12).
-- Chaque joueur porte une aura discrète à la couleur de la couche la plus profonde qu'il a atteinte (attribut
-- « CoucheMax », RemonterMine.server ; Partage › AurasCouches). Tout le monde la voit, au village comme ailleurs :
-- on reconnaît d'un coup d'œil qui est descendu jusqu'au Magma ou au Néant. Rien pour la Terre battue (couche 1).
-- Réglage « AURA » de l'écran Paramètres (attribut « ParamAura », faux = cachée pour tous). Chez soi, l'aura est
-- cachée dans sa mine (vue à la 1re personne : des particules devant les yeux gêneraient le minage).
-- Le réglage VFX coupe aussi ces particules (Reglages.client, comme tous les effets du monde).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AurasCouches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("AurasCouches"))

local moi = Players.LocalPlayer
local NOM = "AuraProfondeur"

local function retirer(perso: Model?)
	local v = perso and perso:FindFirstChild(NOM)
	if v then v:Destroy() end
end

local function maj(joueur: Player)
	local perso = joueur.Character
	if not perso then return end
	local couche = joueur:GetAttribute("CoucheMax")
	local montree = joueur:GetAttribute("ParamAura") ~= false
	local dansMine = joueur == moi and joueur:GetAttribute("CoucheMine") ~= nil
	if type(couche) ~= "number" or couche < 2 or not montree or dansMine then
		retirer(perso)
		return
	end
	local actuel = perso:FindFirstChild(NOM)
	if actuel and actuel:GetAttribute("Couche") == couche then return end
	retirer(perso)
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine then return end
	local volume = Instance.new("Part")
	volume.Name = NOM
	volume.Size = Vector3.new(3, 5, 3)
	volume.Transparency = 1
	volume.CanCollide, volume.CanQuery, volume.CanTouch, volume.Massless, volume.CastShadow = false, false, false, true, false
	volume.RootPriority = -127 -- pièce locale : ne doit jamais devenir la racine du corps d'un autre joueur (saccades)
	volume.CFrame = racine.CFrame
	volume:SetAttribute("Couche", couche)
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0, soudure.Part1 = volume, racine
	soudure.Parent = volume
	AurasCouches.emetteur(couche, 0).Parent = volume
	volume.Parent = perso
end

local function suivre(joueur: Player)
	for _, cle in {"CoucheMax", "ParamAura", "CoucheMine"} do
		joueur:GetAttributeChangedSignal(cle):Connect(function() maj(joueur) end)
	end
	joueur.CharacterAdded:Connect(function(perso)
		perso:WaitForChild("HumanoidRootPart", 10)
		maj(joueur)
	end)
	if joueur.Character then task.spawn(maj, joueur) end
end

Players.PlayerAdded:Connect(suivre)
for _, j in Players:GetPlayers() do suivre(j) end
