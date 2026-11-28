-- Remplace visuellement les épées du râtelier par les modèles d'armes du catalogue.
-- Les anciens repères restent présents et invisibles : PiochesMurales les utilise pour son placement.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MODELE_FER = "EpeeFer"
local MODELE_OR = "EpeeOrichalque"
local MODELE_CYAN = "EpeeGivrite"
local NOM_PRESENTOIR = "Forge_EpeesCatalogue"
local LARGEUR_MAX_EPEE = 2.2 -- axes du râtelier espacés de 2,4 studs

local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do task.wait(0.25) end
local carte = workspace:FindFirstChild("Carte")
local forge = carte and carte:FindFirstChild("Forge", true)
if not forge then warn("[EpeesMuralesForge] Forge introuvable") return end
if forge:FindFirstChild(NOM_PRESENTOIR) then return end

local armes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("ArmesVoxels"))
local presentoir = Instance.new("Model")
presentoir.Name = NOM_PRESENTOIR
local nombre = 0
for _, ancienne in forge:GetChildren() do
	if not (ancienne:IsA("Model") and ancienne.Name == "Epee") then continue end
	local lame = ancienne:FindFirstChild("Lame")
	if not (lame and lame:IsA("BasePart")) then continue end
	local id = if lame.Material == Enum.Material.Neon then MODELE_CYAN
		elseif lame.Color.R > 0.9 then MODELE_OR else MODELE_FER
	local ok, epee = pcall(armes.construire, id)
	if not ok or not epee or not epee:IsA("Model") then
		warn("[EpeesMuralesForge] Modèle indisponible : " .. id)
		continue
	end
	local cible, tailleCible = ancienne:GetBoundingBox()
	local boite, taille = epee:GetBoundingBox()
	if taille.Y <= 0 then epee:Destroy() continue end
	-- La lame du catalogue pointe vers le haut ; celles du râtelier pointent vers le bas.
	-- Réduire si nécessaire pour préserver l'espacement des épées et éviter le mur.
	local hauteur = tailleCible.Y
	local facteur = math.min(hauteur / taille.Y, LARGEUR_MAX_EPEE / math.max(taille.X, 0.001))
	epee:ScaleTo(epee:GetScale() * facteur)
	local rotation = lame.CFrame.Rotation * CFrame.Angles(0, 0, math.pi)
	epee:PivotTo(CFrame.new(cible.Position) * rotation)
	boite = epee:GetBoundingBox()
	epee:PivotTo(epee:GetPivot() + (cible.Position - boite.Position))
	for _, objet in epee:GetDescendants() do
		if objet:IsA("BasePart") then
			objet.Anchored = true
			objet.CanCollide, objet.CanTouch, objet.CanQuery = false, false, false
		elseif objet:IsA("Script") or objet:IsA("LocalScript") or objet:IsA("ProximityPrompt") then
			objet:Destroy()
		end
	end
	epee.Name = id
	epee.Parent = presentoir
	for _, piece in ancienne:GetDescendants() do
		if piece:IsA("BasePart") then piece.Transparency = 1 end
	end
	nombre += 1
end
if nombre > 0 then presentoir.Parent = forge else presentoir:Destroy() end
