-- Retire une partie des petites pierres de relief des maisons éloignées.
-- Les murs porteurs, les chemins et les pièces avec collision restent intacts.
local DISTANCE_MINIMALE = 120
local DIVISEUR_DETAILS = 2
local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do
	task.wait(0.25)
end
local carte = workspace:FindFirstChild("Carte")
local village = carte and carte:FindFirstChild("Village")
local maisons = village and village:FindFirstChild("Maisons")
local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if not (maisons and spawn) then
	warn("[AllegementDetailsVillage] Maisons ou spawn introuvable")
	return
end
local origine = Vector2.new(spawn.Position.X, spawn.Position.Z)
for _, maison in ipairs(maisons:GetChildren()) do
	if maison:IsA("Model") then
		local numero = 0
		for _, detail in ipairs(maison:GetDescendants()) do
			if detail:IsA("BasePart") and detail.Name == "Pierre" and not detail.CanCollide then
				local p = detail.Position
				if (Vector2.new(p.X, p.Z) - origine).Magnitude >= DISTANCE_MINIMALE then
					numero += 1
					if numero % DIVISEUR_DETAILS == 0 then detail:Destroy() end
				end
			end
		end
	end
end
