--!strict
-- Bruit de pièces à chaque gain d'argent : vente chez Gaspard, cadeau du jour, carnet de saison, quêtes, coffres…
-- Un seul endroit : on écoute la valeur leaderstats « Pièces » (écrite par le serveur) et on joue
-- « Coin Throws 1 » dès qu'elle augmente. Les dépenses (baisse) ne font rien.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local joueur = Players.LocalPlayer

local son = Instance.new("Sound")
son.Name = "UI_pieces"
son.SoundId = "rbxassetid://9113849579" -- Coin Throws 1 (Pro Sound Effects)
son.Volume = 0.5
son.Parent = SoundService

local ATTENTE_CHARGEMENT = 6 -- s : le profil qui se charge remplit les pièces d'un coup, ce n'est pas un gain
local ECART_MIN = 0.25 -- s entre deux bruits (plusieurs gains d'affilée = un seul bruit)

local stats = joueur:WaitForChild("leaderstats", 60)
local v = stats and stats:WaitForChild("Pièces", 60)
if not (v and v:IsA("IntValue")) then
	return
end
local pieces = v :: IntValue
local debut = os.clock()
local avant = pieces.Value
local dernierSon = 0

pieces.Changed:Connect(function(valeur: number)
	local gain = valeur > avant
	avant = valeur
	if not gain or os.clock() - debut < ATTENTE_CHARGEMENT then
		return
	end
	if os.clock() - dernierSon < ECART_MIN then
		return
	end
	dernierSon = os.clock()
	son.PlaybackSpeed = 0.95 + math.random() * 0.1
	SoundService:PlayLocalSound(son)
end)
