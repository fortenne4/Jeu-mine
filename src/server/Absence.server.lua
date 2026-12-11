-- Gains pendant l'absence · SCRIPT SERVEUR (11/12 ; client : Absence.client.lua)
-- Une raison de revenir demain (rétention J1 proche de 0 %) : les nains du joueur continuent de miner sans lui.
-- 1 minute de gains (Pioches.gainsMinutes, même barème que le cadeau du jour) par tranche de MINUTES_PAR_GAIN minutes
-- d'absence, plafonnée à MAX_HEURES : 8 h d'absence = 12 min de minage (Silex ≈ 900 pièces, de quoi payer la Cuivre).
-- Sauvegardé dans profil.faits (champ existant) : « vuLe » = dernière présence (os.time), « absGain » = pièces en attente
-- (gardées tant que le joueur ne les a pas prises). Jamais pendant le tuto.
-- RemoteEvent « GainsAbsence » : serveur → client (pièces, minutes d'absence) ; client → serveur : récupérer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Pioches = require(Partage:WaitForChild("Pioches"))
local TutoParcours = require(Partage:WaitForChild("TutoParcours"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))

local MIN_MINUTES = 60
local MAX_HEURES = 8
local MINUTES_PAR_GAIN = 40
local PERIODE = 30 -- secondes entre deux mises à jour de « vuLe »

local evenement = Instance.new("RemoteEvent")
evenement.Name = "GainsAbsence"
evenement.Parent = ReplicatedStorage

local function tutoEnCours(p: any): boolean
	local n = p.faits.tuto
	return type(n) == "number" and n ~= TutoParcours.FINI
end

local suivis: {[Player]: boolean} = {} -- absence déjà comptée : « vuLe » peut être mis à jour

local function surJoueur(joueur: Player)
	local p = Donnees.attendre(joueur) :: any
	if not p or not joueur.Parent then return end
	local maintenant = os.time()
	local vu = tonumber(p.faits.vuLe)
	local minutes = if vu then (maintenant - vu) / 60 else 0
	p.faits.vuLe = maintenant
	suivis[joueur] = true
	if tutoEnCours(p) then return end
	if minutes >= MIN_MINUTES then
		local comptees = math.min(minutes, MAX_HEURES * 60)
		local gain = Pioches.gainsMinutes(p.pioches, p.equipee, comptees / MINUTES_PAR_GAIN)
		-- un gain laissé en attente n'est pas perdu, mais ne s'accumule pas sans fin
		p.faits.absGain = math.max(tonumber(p.faits.absGain) or 0, gain)
	end
	local attente = tonumber(p.faits.absGain) or 0
	if attente > 0 then evenement:FireClient(joueur, attente, math.floor(minutes)) end
end

evenement.OnServerEvent:Connect(function(joueur: Player)
	local p = Donnees.profil(joueur) :: any
	local gain = p and tonumber(p.faits.absGain) or 0
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	if gain <= 0 or not (v and v:IsA("IntValue")) then return end
	p.faits.absGain = nil -- une seule fois
	v.Value += gain
	Donnees.notifier(joueur)
	local mesure = ServerStorage:FindFirstChild("Mesure")
	if mesure and mesure:IsA("BindableEvent") then mesure:Fire("piecesJeu", joueur, {n = gain, objet = "Absence"}) end
end)

Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	task.spawn(surJoueur, j)
end
Players.PlayerRemoving:Connect(function(joueur) suivis[joueur] = nil end)

while true do
	task.wait(PERIODE)
	for joueur in suivis do
		local p = Donnees.profil(joueur) :: any
		if p then p.faits.vuLe = os.time() end
	end
end
