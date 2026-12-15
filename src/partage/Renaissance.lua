--!strict
-- Renaissance · MODULE PARTAGÉ (refonte de l'économie, phase 3c)
-- Un mineur qui possède la pioche Légende peut « renaître » à la statue du roi des mineurs (avenue de la gare) :
-- il repart de la pioche en bois, sans pièces ni minerais, mais gagne pour toujours +10 % sur ses ventes chez Gaspard
-- (cumulable) et un rang de renaissance affiché dans le classement. Serveur : Renaissance.server.lua ; client : Renaissance.client.lua.

local Renaissance = {}

Renaissance.PIOCHE_REQUISE = "Legende"
Renaissance.BONUS_PAR_RENAISSANCE = 10 -- % de ventes en plus, par renaissance
Renaissance.MAX = 10 -- au-delà, plus de renaissance possible (+100 % au maximum)

Renaissance.PERDU = {"Toutes tes pièces", "Tes pioches (retour à la pioche en bois)", "Les minerais du sac",
	"Les agrandissements du sac", "Les améliorations de tes pioches"}
Renaissance.GARDE = {"Ton équipement forgé, tes épées et tes runes", "Tes quêtes et ton rang de la Guilde", "Ton Passe du Mineur",
	"Ton carnet de pêche et tes fragments", "Ton record de l'arène"}

function Renaissance.bonus(n: number): number
	return math.clamp(n, 0, Renaissance.MAX) * Renaissance.BONUS_PAR_RENAISSANCE
end

-- Chiffres romains pour le titre (« Renaissance III »)
local ROMAINS = {"I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"}
function Renaissance.titre(n: number): string
	return if n <= 0 then "" else "Renaissance " .. (ROMAINS[n] or tostring(n))
end

return Renaissance
