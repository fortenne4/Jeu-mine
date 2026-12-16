-- Gobelets des tirages de runes (16/12/2026) · SCRIPT SERVEUR
-- Charge les 4 gobelets 3D (assets/gobelets, importés au nom du groupe LaFamé) dans ReplicatedStorage › GobeletsRunes
-- au démarrage du serveur : ils ne dépendent plus d'un dossier rangé à la main dans la place.
-- Le client (CabinetAmbroise.gobelet) prend celui du tirage payé : Argile, Cuivre, Argent ou Or.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")

local MODELES = {
	Argile = 111581302427869,
	Cuivre = 95815008283506,
	Argent = 104449078438101,
	Or = 111203193862516,
}

local dossier = ReplicatedStorage:FindFirstChild("GobeletsRunes")
if not dossier then
	dossier = Instance.new("Folder")
	dossier.Name = "GobeletsRunes"
	dossier.Parent = ReplicatedStorage
end

for nom, id in MODELES do
	local cible = "Gobelet_" .. nom
	if dossier:FindFirstChild(cible) then
		continue
	end
	task.spawn(function()
		for essai = 1, 3 do
			local ok, paquet = pcall(function()
				return InsertService:LoadAsset(id)
			end)
			if ok and paquet then
				local modele = paquet:FindFirstChild(cible) or paquet:FindFirstChildWhichIsA("Model") or paquet
				modele.Name = cible
				modele.Parent = dossier
				if modele ~= paquet then
					paquet:Destroy()
				end
				return
			end
			warn("[GobeletsRunes] " .. cible .. " non chargé (essai " .. essai .. ") : " .. tostring(paquet))
			task.wait(2 * essai)
		end
	end)
end
