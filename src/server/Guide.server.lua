--!strict
-- Guide de découverte · SCRIPT SERVEUR (scènes : Partage › Guide ; mise en scène : Guide.client.lua)
-- Retient les scènes déjà vues (profil.guide) pour qu'elles ne se rejouent jamais, même après une reconnexion.
-- Attribut joueur publié : « GuideVu » = clés vues, séparées par des virgules. Remote : « GuideVu » (client → serveur : clé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Guide = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Guide"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))

local ev = Instance.new("RemoteEvent")
ev.Name = "GuideVu"
ev.Parent = ReplicatedStorage

local function publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	local cles = {}
	for cle in p.guide do
		table.insert(cles, cle)
	end
	table.sort(cles)
	joueur:SetAttribute("GuideVu", table.concat(cles, ","))
end

ev.OnServerEvent:Connect(function(joueur: Player, cle: any)
	local p = Donnees.profil(joueur)
	if not p or not Guide.existe(cle) or p.guide[cle] then return end
	p.guide[cle] = true
	publier(joueur)
	Donnees.notifier(joueur)
end)

local function surJoueur(joueur: Player)
	local p = Donnees.attendre(joueur)
	if p and joueur.Parent then
		publier(joueur)
	end
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	task.spawn(surJoueur, j)
end
