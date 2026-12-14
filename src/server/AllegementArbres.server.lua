-- 14/12 : moins d'arbres au fond de la carte. Tous les arbres à moins de RAYON_VILLAGE de la fontaine (place, forge,
-- boutiques, rivière) sont gardés ; au-delà, PART_RETIREE d'entre eux disparaissent. On retire d'abord ceux qui sont
-- collés à un autre arbre : la forêt s'éclaircit partout pareil, sans trou. Mêmes arbres retirés sur tous les serveurs.
local RAYON_VILLAGE = 170 -- studs autour de la fontaine (0, 0)
local PART_RETIREE = 0.3 -- 0 = on garde tout, 1 = plus aucun arbre au fond
local VOISIN_MAX = 60 -- studs : au-delà, deux arbres ne sont plus considérés comme voisins

-- Les pommes de pin sont peu visibles loin du point d'apparition.
local DISTANCE_MINIMALE = 120
local DELAI_MAXIMAL = 90

local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < DELAI_MAXIMAL do
	task.wait(0.25)
end
local carte = workspace:FindFirstChild("Carte")

local ESPECES = {Pin = true, Sapin = true, Saule = true}
local function eclaircir(racine: Instance)
	local total = 0
	local fond: {{modele: Model, p: Vector2, garde: boolean}} = {}
	for _, m in racine:GetDescendants() do
		if m:IsA("Model") and ESPECES[m.Name] then
			total += 1
			local pos = m:GetPivot().Position
			local p = Vector2.new(pos.X, pos.Z)
			if p.Magnitude > RAYON_VILLAGE then
				table.insert(fond, {modele = m, p = p, garde = true})
			end
		end
	end
	local paires: {{a: number, b: number, d: number}} = {}
	for a = 1, #fond do
		for b = a + 1, #fond do
			local d = (fond[a].p - fond[b].p).Magnitude
			if d < VOISIN_MAX then
				table.insert(paires, {a = a, b = b, d = d})
			end
		end
	end
	table.sort(paires, function(x, y)
		return x.d < y.d
	end)
	local quota = math.floor(#fond * PART_RETIREE)
	local retires = 0
	for _, paire in paires do
		if retires >= quota then
			break
		end
		local a, b = fond[paire.a], fond[paire.b]
		if a.garde and b.garde then
			-- le plus éloigné du village des deux s'en va
			local parti = if a.p.Magnitude > b.p.Magnitude then a else b
			parti.garde = false
			parti.modele:Destroy()
			retires += 1
		end
	end
	print(string.format("[AllegementArbres] %d arbres sur la carte, dont %d au fond : %d retirés, %d restants",
		total, #fond, retires, total - retires))
end
if carte then
	local ok, err = pcall(eclaircir, carte)
	if not ok then
		warn("[AllegementArbres] arbres non éclaircis :", err)
	end
end
workspace:SetAttribute("ArbresEclaircis", true) -- attendu par ArbresLointains.client

local village = carte and carte:FindFirstChild("Village")
local bosquets = village and village:FindFirstChild("Bosquets")
local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if not (bosquets and spawn) then
	warn("[AllegementArbres] Bosquets ou spawn introuvable")
	return
end

local origine = Vector2.new(spawn.Position.X, spawn.Position.Z)
for _, arbre in ipairs(bosquets:GetChildren()) do
	if arbre:IsA("Model") and (arbre.Name == "Pin" or arbre.Name == "Sapin") then
		local position = arbre:GetPivot().Position
		if (Vector2.new(position.X, position.Z) - origine).Magnitude >= DISTANCE_MINIMALE then
			for _, detail in ipairs(arbre:GetChildren()) do
				if detail:IsA("BasePart") and detail.Name:match("_Pommes$") then
					detail:Destroy()
				elseif detail:IsA("BasePart") and not detail.CanCollide then
					-- Les aiguilles conservent leur forme, sans multiplier les ombres lointaines.
					detail.CastShadow = false
				end
			end
		end
	end
end
