--!strict
-- Blocs d'avance · SCRIPT CLIENT (13/12, optimisation de la mine).
-- Le serveur prépare, derrière chaque bloc visible de la mine privée, ses voisins pleins (attribut « Avance »,
-- MinePrivee.avancer) pour qu'un bloc cassé d'un coup ne laisse pas voir de vide. Ils sont cachés derrière la paroi :
-- les dessiner ne sert à rien et double le nombre de blocs affichés. Ici on les rend invisibles chez ce joueur
-- (LocalTransparencyModifier = 1 : Roblox ne les dessine pas) ; ils redeviennent visibles dès que le serveur les
-- découvre (attribut retiré), ou tout de suite quand la prédiction de casse ouvre un trou à côté d'eux
-- (FrappeLocale.reveler). Collisions et requêtes ne changent pas.
local CollectionService = game:GetService("CollectionService")

local function suivre(bloc: Instance)
	if not bloc:IsA("BasePart") then return end
	if bloc:GetAttribute("Avance") == true then
		bloc.LocalTransparencyModifier = 1
	end
	bloc:GetAttributeChangedSignal("Avance"):Connect(function()
		if bloc:GetAttribute("Avance") == true then
			bloc.LocalTransparencyModifier = 1
		elseif bloc.LocalTransparencyModifier == 1 and bloc.CanQuery then
			-- découvert par le serveur (un bloc caché par la prédiction a CanQuery = false : on n'y touche pas)
			bloc.LocalTransparencyModifier = 0
		end
	end)
end

CollectionService:GetInstanceAddedSignal("BlocMine"):Connect(suivre)
for _, bloc in CollectionService:GetTagged("BlocMine") do
	suivre(bloc)
end
