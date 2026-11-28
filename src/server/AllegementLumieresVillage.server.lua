-- Évite deux sources lumineuses de fenêtres presque superposées dans une maison.
-- Les vitres elles-mêmes restent allumées et chaque maison garde sa lumière.
local DISTANCE_DOUBLON = 7
local DELAI_MAXIMAL = 90

local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < DELAI_MAXIMAL do
	task.wait(0.25)
end
local carte = workspace:FindFirstChild("Carte")
local village = carte and carte:FindFirstChild("Village")
local maisons = village and village:FindFirstChild("Maisons")
if not maisons then
	warn("[AllegementLumieresVillage] Maisons introuvables")
	return
end

for _, maison in ipairs(maisons:GetChildren()) do
	if maison:IsA("Model") then
		local lumieres = {}
		for _, objet in ipairs(maison:GetDescendants()) do
			if objet:IsA("PointLight") and objet.Enabled and not objet.Shadows and objet.Parent:IsA("BasePart")
				and objet.Parent.Name:match("^Auberge_.+_VitreAllumee$") then
				table.insert(lumieres, objet)
			end
		end
		local conservees = {}
		for _, lumiere in ipairs(lumieres) do
			local proche = false
			for _, autre in ipairs(conservees) do
				if (lumiere.Parent.Position - autre.Parent.Position).Magnitude <= DISTANCE_DOUBLON then
					proche = true
					break
				end
			end
			if proche then lumiere.Enabled = false else table.insert(conservees, lumiere) end
		end
	end
end
