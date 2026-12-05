--!strict
-- Bonus d'amis · SCRIPT SERVEUR (05/12)
-- Chaque ami Roblox présent sur le même serveur donne +5 % sur les ventes chez Gaspard, jusqu'à 5 amis (+25 %).
-- Publie les attributs joueur « BonusAmis » (en %, lu par Marchand.server / Marchand.client / ObjectifPioche.client)
-- et « AmisPresents » (nombre d'amis comptés, affiché par InviterAmi.client). Recalculé à chaque arrivée / départ.
-- Les amitiés sont demandées à Roblox une seule fois par paire (Player:IsFriendsWith, mis en cache ici).

local Players = game:GetService("Players")

local BONUS_PAR_AMI = 5 -- %
local AMIS_MAX = 5

local cache: {[string]: boolean} = {} -- « petitId:grandId » → amis ?

local function cle(a: Player, b: Player): string
	local x, y = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	return x .. ":" .. y
end

local function sontAmis(a: Player, b: Player): boolean
	local k = cle(a, b)
	local v = cache[k]
	if v == nil then
		local ok, r = pcall(a.IsFriendsWith, a, b.UserId)
		if not ok then
			return false -- service Roblox indisponible : on réessaiera au prochain recalcul
		end
		v = r == true
		cache[k] = v
	end
	return v :: boolean
end

local function recalculer(joueur: Player)
	if not joueur.Parent then return end
	local n = 0
	for _, autre in Players:GetPlayers() do
		if autre ~= joueur and autre.Parent and sontAmis(joueur, autre) then
			n += 1
		end
	end
	if not joueur.Parent then return end
	local comptes = math.min(n, AMIS_MAX)
	joueur:SetAttribute("AmisPresents", comptes)
	joueur:SetAttribute("BonusAmis", comptes * BONUS_PAR_AMI)
end

local function toutRecalculer()
	for _, j in Players:GetPlayers() do
		task.spawn(recalculer, j)
	end
end

Players.PlayerAdded:Connect(toutRecalculer)
Players.PlayerRemoving:Connect(function(parti: Player)
	for k in cache do
		local a, b = string.match(k, "^(%d+):(%d+)$")
		if tonumber(a) == parti.UserId or tonumber(b) == parti.UserId then
			cache[k] = nil
		end
	end
	task.defer(toutRecalculer) -- après son départ effectif
end)
toutRecalculer()
