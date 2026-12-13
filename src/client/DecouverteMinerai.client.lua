-- Découverte d'un minerai · SCRIPT CLIENT (01/12)
-- La première fois que le joueur mine un minerai, une courte animation plein écran le lui présente.
-- Commun à Légendaire : RevelationMinerai (puits de lumière ; dès Épique, une roche cède d'abord sous les coups).
-- Mythique et Divin : CinematiqueMinerai.
-- Aucune modification serveur : on compare l'attribut joueur « MineraisDecouverts » (tenu par Donnees.lua) avant /
-- après. Le premier remplissage de l'attribut (chargement du profil) ne déclenche rien.
-- Visuel seulement : rien n'est envoyé au serveur, l'écran ne bloque pas le jeu (aucun clic intercepté).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Forge = require(Partage:WaitForChild("Forge"))
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Revelation = require(script.Parent:WaitForChild("RevelationMinerai"))
local Cinematique = require(script.Parent:WaitForChild("CinematiqueMinerai"))

local joueur = Players.LocalPlayer
local creer = UI.creer

local gui = creer("ScreenGui", {Name = "DecouverteMinerai", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = joueur:WaitForChild("PlayerGui")})

-- Les 3 minerais les plus rares (Mythique, Divin) : cinématique, qui affiche elle-même le grand titre final
local function jouer(id: string)
	local _, rang, couleur = PrixMinerais.rarete(id)
	if rang < 6 then
		Revelation.jouer(id, gui)
	else
		Cinematique.jouer(id, couleur)
	end
	-- Diamant, Orichalque, Néantite : son « succès » une fois la cinématique finie (le minerai est dans le sac)
	if rang >= 6 then
		UI.jouer("trophee")
	end
end

-- ================= Joueur figé =================
-- Attribut « Fige » (Minerais.server) : plus de déplacement ni de saut le temps du popup / de la cinématique.
-- Les coups de pioche et d'épée sont refusés par le serveur et ne partent pas ici (PiocheAnimation, EpeeAnimation).
local function controles(): any
	local module = joueur:FindFirstChild("PlayerScripts") and joueur.PlayerScripts:FindFirstChild("PlayerModule")
	if not module then return nil end
	local ok, c = pcall(function()
		return (require(module :: any) :: any):GetControls()
	end)
	return if ok then c else nil
end
local controlesCoupes = false
local function majFige()
	local fige = joueur:GetAttribute("Fige") == true
	if fige == controlesCoupes then return end
	local c = controles()
	if not c then return end
	controlesCoupes = fige
	pcall(function()
		if fige then c:Disable() else c:Enable() end
	end)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if fige and h then
		h:Move(Vector3.zero) -- arrêt net
	end
end
joueur:GetAttributeChangedSignal("Fige"):Connect(majFige)
majFige()

-- ================= File d'attente =================
-- Plusieurs découvertes d'un coup (butin de boss…) : jouées l'une après l'autre.
local file: {string} = {}
local enCours = false
local function lancer()
	if enCours then return end
	enCours = true
	task.spawn(function()
		while #file > 0 do
			local id = table.remove(file, 1) :: string
			local ok, err = pcall(jouer, id)
			if not ok then
				warn("[DecouverteMinerai] " .. tostring(err))
			end
		end
		enCours = false
	end)
end

-- ================= Détection =================
local function lire(): {[string]: boolean}?
	local s = joueur:GetAttribute("MineraisDecouverts")
	if type(s) ~= "string" then
		return nil
	end
	local vus = {}
	for id in s:gmatch("[^,]+") do
		vus[id] = true
	end
	return vus
end

local connus = lire() -- nil tant que le profil n'est pas chargé : le premier remplissage ne déclenche rien
local dejaJoues: {[string]: boolean} = {}
joueur:GetAttributeChangedSignal("MineraisDecouverts"):Connect(function()
	local vus = lire()
	if not vus then return end
	if connus then
		local nouveaux = {}
		for id in vus do
			if not connus[id] and Forge.MINERAIS[id] then
				table.insert(nouveaux, id)
			end
		end
		-- du plus commun au plus rare : la plus belle animation en dernier
		table.sort(nouveaux, function(a, b)
			local _, ra = PrixMinerais.rarete(a)
			local _, rb = PrixMinerais.rarete(b)
			return ra < rb
		end)
		for _, id in nouveaux do
			if not dejaJoues[id] then -- jamais deux fois dans la session, même si l'attribut est republié
				dejaJoues[id] = true
				table.insert(file, id)
			end
		end
		lancer()
	end
	connus = vus
end)

-- Minerais de test de la plaine (Studio) déjà découverts : le serveur demande de rejouer l'animation
local test = ReplicatedStorage:WaitForChild("DecouverteTest", 30)
if test and test:IsA("RemoteEvent") then
	test.OnClientEvent:Connect(function(id: any)
		if type(id) == "string" and Forge.MINERAIS[id] then
			table.insert(file, id)
			lancer()
		end
	end)
end
