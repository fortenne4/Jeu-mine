--!strict
-- Guide de découverte · SCRIPT SERVEUR (scènes : Partage › Guide ; mise en scène : Guide.client.lua)
-- Retient les scènes déjà vues (profil.guide) pour qu'elles ne se rejouent jamais, même après une reconnexion.
-- Attribut joueur publié : « GuideVu » = clés vues, séparées par des virgules. Remote : « GuideVu » (client → serveur : clé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Guide = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Guide"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))

local ev = Instance.new("RemoteEvent")
ev.Name = "GuideVu"
ev.Parent = ReplicatedStorage

local function publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	local cles = {}
	for cle in p.guide do
		table.insert(cles, cle)
	end
	table.sort(cles)
	joueur:SetAttribute("GuideVu", table.concat(cles, ","))
end

ev.OnServerEvent:Connect(function(joueur: Player, cle: any)
	local p = Donnees.profil(joueur)
	if not p or not Guide.existe(cle) or p.guide[cle] then return end
	-- 08/12 : les clés du tutoriel (fin, abandon…) sont écrites par le serveur seul (ParcoursTuto) : un client ne
	-- peut plus finir ni passer le tuto en les envoyant
	if Guide.CLES_TUTO[cle] then return end
	p.guide[cle] = true
	publier(joueur)
	Donnees.notifier(joueur)
end)

-- ================= Cibles du tutoriel =================
-- Avec le streaming, le client ne voit pas toujours les PNJ et les wagons lointains : le serveur publie leurs positions
-- dans ReplicatedStorage › TutoCibles (attributs Vector3) pour les flèches du tutoriel (Tutoriel.client.lua).
local CollectionService = game:GetService("CollectionService")
local cibles = Instance.new("Folder")
cibles.Name = "TutoCibles"
cibles.Parent = ReplicatedStorage

local SERVICES = {Vente = "Gaspard", Outils = "Liesel", Forge = "Brom", Taverne = "Margot"}

local function publierCibles()
	local carte = workspace:FindFirstChild("Carte")
	if not carte then return end
	for _, d in carte:GetDescendants() do
		local service = d:GetAttribute("Service")
		if d:IsA("Model") and type(service) == "string" and SERVICES[service] then
			local racine = d:FindFirstChild("HumanoidRootPart")
			local pos = if racine and racine:IsA("BasePart") then racine.Position else d:GetPivot().Position
			cibles:SetAttribute(SERVICES[service], pos)
		elseif d:IsA("Seat") and d.Name == "SiegeWagon" then
			local mine = carte:FindFirstChild("Mine")
			local gare = mine and mine:FindFirstChild("Gare")
			local caverne = mine and mine:FindFirstChild("Caverne")
			if gare and d:IsDescendantOf(gare) then
				cibles:SetAttribute("Gare", d.Position)
			elseif caverne and d:IsDescendantOf(caverne) and d.Parent and d.Parent:GetAttribute("WagonRetour") then
				cibles:SetAttribute("Quai", d.Position)
			end
		end
	end
	for i, modele in CollectionService:GetTagged("CercleTunnel") do
		local centre = modele:GetAttribute("Centre")
		if typeof(centre) == "Vector3" then
			cibles:SetAttribute("Tunnel" .. i, centre)
			-- par numéro de tunnel (tuto 08/12 : le joueur est guidé vers le tunnel privé n° 1)
			local numero = modele:GetAttribute("Numero")
			if type(numero) == "number" then
				cibles:SetAttribute("TunnelNumero" .. numero, centre)
			end
		end
	end
	-- grands cercles des grottes coop (2e partie du tuto : Brom les présente)
	for i, modele in CollectionService:GetTagged("CercleGrotte") do
		local centre = modele:GetAttribute("Centre")
		if typeof(centre) == "Vector3" then
			cibles:SetAttribute("Grotte" .. i, centre)
		end
	end
end

task.spawn(function()
	local debut = os.clock()
	while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do
		task.wait(0.5)
	end
	task.wait(2)
	publierCibles()
	task.wait(15) -- wagons et cercles posés après coup : une seconde passe
	publierCibles()
end)

local function surJoueur(joueur: Player)
	local p = Donnees.attendre(joueur)
	if p and joueur.Parent then
		publier(joueur)
	end
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	task.spawn(surJoueur, j)
end
