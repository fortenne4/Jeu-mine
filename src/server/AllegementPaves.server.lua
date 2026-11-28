-- Réduit les petits pavés décoratifs, sans toucher aux dalles principales.
local DIVISEUR_PAVES = 3
local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do
	task.wait(0.25)
end
local carte = workspace:FindFirstChild("Carte")
local village = carte and carte:FindFirstChild("Village")
if not village then
	warn("[AllegementPaves] Village introuvable")
	return
end

local numero = 0
for _, objet in ipairs(village:GetDescendants()) do
	if objet:IsA("BasePart") and objet.Name == "Pave" then
		numero += 1
		if numero % DIVISEUR_PAVES == 0 then
			objet:Destroy()
		end
	end
end
