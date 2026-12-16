-- Inscription en cristaux « LA GRANDE MINE » au-dessus du portail : le serveur pose une version par langue
-- (modèles « Texte_fr », « Texte_en », tag InscriptionLangue, attribut Langue ; voir Mine.preparerEnseigne).
-- Ici, chez ce joueur seulement, on rend invisibles celles qui ne sont pas dans sa langue (LocalTransparencyModifier).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))

local TAG = "InscriptionLangue"

local function regler(piece: Instance, cachee: boolean)
	if piece:IsA("BasePart") then
		piece.LocalTransparencyModifier = if cachee then 1 else 0
	end
end

local function appliquer(modele: Instance)
	local cachee = modele:GetAttribute("Langue") ~= Langue.actuelle()
	for _, d in modele:GetDescendants() do
		regler(d, cachee)
	end
end

local suivis = {}

local function suivre(modele: Instance)
	if suivis[modele] then
		return
	end
	-- avec StreamingEnabled, des pièces peuvent arriver après le modèle
	suivis[modele] = modele.DescendantAdded:Connect(function(d)
		regler(d, modele:GetAttribute("Langue") ~= Langue.actuelle())
	end)
	appliquer(modele)
end

for _, m in CollectionService:GetTagged(TAG) do
	suivre(m)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(suivre)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(m)
	if suivis[m] then
		suivis[m]:Disconnect()
	end
	suivis[m] = nil
end)

Langue.change.Event:Connect(function()
	for m in suivis do
		appliquer(m)
	end
end)
