-- Les pommes de pin sont peu visibles loin du point d'apparition.
local DISTANCE_MINIMALE = 120
local DELAI_MAXIMAL = 90

local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < DELAI_MAXIMAL do
	task.wait(0.25)
end
local carte = workspace:FindFirstChild("Carte")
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
