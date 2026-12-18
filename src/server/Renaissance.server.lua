--!strict
-- Renaissance · SCRIPT SERVEUR (refonte de l'économie, phase 3c ; règles : Partage › Renaissance ; client : Renaissance.client.lua)
-- Invite « Renaître » (touche E) au pied de la statue du roi des mineurs (StatueMineur.server.lua).
-- Remotes : « RenaissanceOuvrir » (RemoteEvent, serveur → client : état) ; « RenaissanceAction » (RemoteFunction :
-- {action = "renaitre"} → {ok, message, etat}).
-- Publie : attribut joueur « BonusRenaissance » (% de ventes, lu par Marchand.server/client), « Renaissances », et la
-- colonne « Renaissance » du classement (leaderstats).
-- Tests (Studio seulement) : game.ServerStorage.RenaissanceAPI:Invoke("legende", game.Players.TonNom) donne la pioche Légende ;
--   "reset" remet le compteur de renaissances à 0.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Renaissance = require(Partage:WaitForChild("Renaissance"))
local Pioches = require(Partage:WaitForChild("Pioches"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local UsureOutils = require(script.Parent:WaitForChild("UsureOutils"))

local DISTANCE_PROMPT = 12
local DISTANCE_ACTION = 24

local ouvrir = Instance.new("RemoteEvent")
ouvrir.Name = "RenaissanceOuvrir"
ouvrir.Parent = ReplicatedStorage
local action = Instance.new("RemoteFunction")
action.Name = "RenaissanceAction"
action.Parent = ReplicatedStorage

local pointStatue: BasePart? = nil

local function publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	joueur:SetAttribute("Renaissances", p.renaissances)
	joueur:SetAttribute("BonusRenaissance", Renaissance.bonus(p.renaissances))
	local stats = joueur:FindFirstChild("leaderstats")
	if stats then
		local v = stats:FindFirstChild("Renaissance")
		if not (v and v:IsA("IntValue")) then
			v = Instance.new("IntValue")
			v.Name = "Renaissance"
			v.Parent = stats
		end
		(v :: IntValue).Value = p.renaissances
	end
end

-- Peut-il renaître maintenant ? (vrai, "") ou (faux, raison)
local function possible(joueur: Player, p: any): (boolean, string)
	if p.renaissances >= Renaissance.MAX then
		return false, string.format("Tu as atteint la dernière renaissance (%s).", Renaissance.titre(Renaissance.MAX))
	end
	if not p.pioches[Renaissance.PIOCHE_REQUISE] then
		local def = Pioches.get(Renaissance.PIOCHE_REQUISE)
		return false, string.format("Il te faut d'abord la %s.", if def then def.nom else Renaissance.PIOCHE_REQUISE)
	end
	return true, ""
end

local function etat(joueur: Player): {[string]: any}?
	local p = Donnees.profil(joueur)
	if not p then return nil end
	local ok, raison = possible(joueur, p)
	return {n = p.renaissances, bonus = Renaissance.bonus(p.renaissances), bonusApres = Renaissance.bonus(p.renaissances + 1),
		titre = Renaissance.titre(p.renaissances), titreApres = Renaissance.titre(p.renaissances + 1), possible = ok, raison = raison,
		max = Renaissance.MAX}
end

local function procheStatue(joueur: Player): boolean
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	return pointStatue ~= nil and racine ~= nil and racine:IsA("BasePart")
		and (racine.Position - (pointStatue :: BasePart).Position).Magnitude <= DISTANCE_ACTION
end

local function renaitre(joueur: Player): (boolean, string)
	local p = Donnees.profil(joueur)
	if not p or not joueur:GetAttribute("DonneesChargees") then return false, "Patiente un instant…" end
	local ok, raison = possible(joueur, p)
	if not ok then return false, raison end
	local stats = joueur:FindFirstChild("leaderstats")
	local pieces = stats and stats:FindFirstChild("Pièces")
	if not (pieces and pieces:IsA("IntValue")) then return false, "Patiente un instant…" end
	-- Ce qui repart de zéro
	pieces.Value = 0
	p.pieces = 0
	-- on vide les tables au lieu de les remplacer : d'autres scripts gardent une référence (Boutique.server :
	-- possedees[joueur] = profil.pioches). Une nouvelle table laissait la boutique croire aux anciennes pioches (05/12).
	local exclusives = {} -- les pioches exclusives (voie dorée du Passe du Mineur) sont gardées : elles ont été payées
	for _, def in Pioches.EXCLUSIVES do
		if p.pioches[def.id] then table.insert(exclusives, def.id) end
	end
	table.clear(p.pioches)
	p.pioches[Pioches.DEPART] = true
	for _, id in exclusives do
		p.pioches[id] = true
	end
	p.equipee = Pioches.DEPART
	table.clear(p.minerais)
	p.sacNiveau = 1
	for cle in p.outils do
		if string.sub(cle, 1, 7) == "Pioche:" then
			p.outils[cle] = nil
		end
	end
	p.renaissances += 1
	joueur:SetAttribute("Pioche", Pioches.DEPART) -- PiocheBraise remplace l'outil
	Donnees.publierSac(joueur)
	UsureOutils.publier(joueur)
	publier(joueur)
	Donnees.notifier(joueur)
	print(string.format("[Renaissance] %s renaît (%s, +%d %% de ventes)", joueur.Name, Renaissance.titre(p.renaissances),
		Renaissance.bonus(p.renaissances)))
	return true, string.format("%s ! Tes ventes rapportent maintenant +%d %%.", Renaissance.titre(p.renaissances), Renaissance.bonus(p.renaissances))
end

local derniere: {[Player]: number} = {}
action.OnServerInvoke = function(joueur: Player, demande: any)
	local t = os.clock()
	if t - (derniere[joueur] or 0) < 1 then return {ok = false, message = "Doucement !"} end
	derniere[joueur] = t
	if type(demande) ~= "table" or demande.action ~= "renaitre" then
		return {ok = false, message = "Requête invalide"}
	end
	if not procheStatue(joueur) then
		return {ok = false, message = "Approche-toi de la statue du roi des mineurs"}
	end
	local ok, message = renaitre(joueur)
	return {ok = ok, message = message, etat = etat(joueur)}
end

-- ===== Joueurs =====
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
Players.PlayerRemoving:Connect(function(j)
	derniere[j] = nil
end)

-- ===== Invite à la statue =====
task.spawn(function()
	local debut = os.clock()
	local statue: Instance? = nil
	while not statue and os.clock() - debut < 150 do
		local carte = workspace:FindFirstChild("Carte")
		local village = carte and carte:FindFirstChild("Village")
		statue = village and village:FindFirstChild("StatueMineur")
		if not statue then task.wait(1) end
	end
	if not (statue and statue:IsA("Model")) then
		warn("[Renaissance] Statue du roi des mineurs introuvable : pas d'invite de renaissance.")
		return
	end
	local cf, taille = statue:GetBoundingBox()
	local part = Instance.new("Part")
	part.Name = "InteractionRenaissance"
	part.Size = Vector3.one
	part.CFrame = CFrame.new(cf.Position.X, cf.Position.Y - taille.Y / 2 + 3, cf.Position.Z)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = workspace
	pointStatue = part
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptRenaissance"
	prompt.ActionText = "Renaître"
	prompt.ObjectText = "Statue du roi des mineurs"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = DISTANCE_PROMPT
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(joueur)
		local e = etat(joueur)
		if e and joueur:GetAttribute("DonneesChargees") then
			ouvrir:FireClient(joueur, e)
		end
	end)
end)

-- ===== Tests Studio =====
if RunService:IsStudio() then
	local api = Instance.new("BindableFunction")
	api.Name = "RenaissanceAPI"
	api.OnInvoke = function(commande: string, joueur: Player)
		local p = Donnees.profil(joueur)
		if not p then return "joueur ?" end
		if commande == "legende" then
			p.pioches[Renaissance.PIOCHE_REQUISE] = true
		elseif commande == "reset" then
			p.renaissances = 0
			publier(joueur)
		elseif commande == "statue" then
			local perso = joueur.Character
			if perso and pointStatue then perso:PivotTo((pointStatue :: BasePart).CFrame + Vector3.new(0, 0, 6)) end
		else
			return "commandes : legende, reset, statue"
		end
		return string.format("renaissances %d, Légende : %s", p.renaissances, tostring(p.pioches[Renaissance.PIOCHE_REQUISE] == true))
	end
	api.Parent = ServerStorage
end
