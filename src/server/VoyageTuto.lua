-- Trajets directs du tutoriel · MODULE SERVEUR (11/12)
-- Entonnoir du 10/12 : 34 joueurs cassaient un minerai, 24 seulement arrivaient dans leur mine. Pendant le tuto on ne
-- traverse donc plus la grande caverne à pied (quai → tunnel, puis tunnel → quai) :
--   * aller : le wagon de la gare dépose directement dans la mine privée (DepartWagon.server) ;
--   * retour : « Remonter » (RemonterMine.server) ou le cercle « Sortie » (CerclesTunnels.server) ramène au village.
-- Une fois le tuto fini, les trajets habituels reviennent (caverne, tunnels, wagon du quai).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local monde = ServerStorage:WaitForChild("Monde")
local D = require(monde:WaitForChild("Disposition"))
local MinePrivee = require(monde:WaitForChild("MinePrivee"))
local accesMine = require(script.Parent:WaitForChild("AccesMine"))

local VoyageTuto = {}

-- Arrivée au village : quai de la gare, face au wagon (même endroit que le retour en wagon)
VoyageTuto.SOL_GARE = Vector3.new(-9.5, 2.2, D.RAIL_DEBUT.Z - 28)
local REGARD_GARE = Vector3.new(D.RAIL_DEBUT.X, 0, VoyageTuto.SOL_GARE.Z)
local FONDU = 0.45 -- l'écran passe au noir avant la téléportation
local FLUX_LIMITE = 3 -- attente max du chargement de la zone d'arrivée

local VERS_MINE = {minage = true, reminer = true} -- étapes du tuto (TutoEtape) qui se jouent dans sa mine
local VERS_VILLAGE = {retour = true, vente = true, pioche = true, forge = true, equiper = true}

function VoyageTuto.vaALaMine(joueur: Player): boolean
	return VERS_MINE[joueur:GetAttribute("TutoEtape") or ""] == true
end

function VoyageTuto.vaAuVillage(joueur: Player): boolean
	return VERS_VILLAGE[joueur:GetAttribute("TutoEtape") or ""] == true
end

local function vivant(joueur: Player)
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if humain and humain.Health > 0 and racine and racine:IsA("BasePart") then return perso, racine, humain end
	return nil
end

-- Charge la zone d'arrivée, puis y pose le joueur (debout sur « sol »). Faux s'il est mort, parti, ou zone pas chargée.
local function deposer(joueur: Player, sol: CFrame): boolean
	local fini, pret = false, false
	task.spawn(function()
		pret = pcall(joueur.RequestStreamAroundAsync, joueur, sol.Position, FLUX_LIMITE)
		fini = true
	end)
	local debut = os.clock()
	while not fini and os.clock() - debut < FLUX_LIMITE + 0.5 and joueur.Parent do task.wait(0.05) end
	local perso, racine, humain = vivant(joueur)
	if not pret or not perso then return false end
	if humain.Sit then humain.Sit = false end
	local hauteur = if humain.RigType == Enum.HumanoidRigType.R6 then 3 else humain.HipHeight + racine.Size.Y / 2
	perso:PivotTo(sol + Vector3.new(0, hauteur + 0.1, 0))
	racine.AssemblyLinearVelocity = Vector3.zero
	return true
end

local enCours: {[Player]: boolean} = {}

-- Fondu au noir tenu jusqu'à l'arrivée (CinematiqueWagon : « direct » avec attente, puis « arrive »)
local function voyager(joueur: Player, trajet: () -> boolean): boolean
	if enCours[joueur] or not vivant(joueur) then return false end
	enCours[joueur] = true
	local voyage = ReplicatedStorage:FindFirstChild("VoyageWagon")
	if voyage then voyage:FireClient(joueur, "direct", true) end
	task.wait(FONDU)
	local ok, resultat = pcall(trajet)
	if not ok then warn("[VoyageTuto] Trajet interrompu : " .. tostring(resultat)) end
	enCours[joueur] = nil
	if voyage and joueur.Parent then voyage:FireClient(joueur, "arrive") end
	return ok and resultat == true
end

local function prevenirQuetes(joueur: Player, sens: string)
	local quete = ServerStorage:FindFirstChild("QueteEvenement") -- étape « Wagon pris » (Mesures), Guilde des Mineurs
	if quete and quete:IsA("BindableEvent") then quete:Fire("wagon", joueur, sens) end
end

function VoyageTuto.versMine(joueur: Player): boolean
	return voyager(joueur, function()
		prevenirQuetes(joueur, "aller")
		local mine = MinePrivee.obtenir(joueur)
		if not deposer(joueur, mine.apparition) then return false end
		accesMine.autoriser(joueur, joueur.Character :: Model)
		return true
	end)
end

function VoyageTuto.versVillage(joueur: Player): boolean
	return voyager(joueur, function()
		local sol = VoyageTuto.SOL_GARE
		if not deposer(joueur, CFrame.lookAt(sol, Vector3.new(REGARD_GARE.X, sol.Y, REGARD_GARE.Z))) then return false end
		accesMine.retirer(joueur)
		MinePrivee.liberer(joueur) -- comme la sortie par le cercle : reconstruite au prochain passage
		prevenirQuetes(joueur, "retour")
		return true
	end)
end

return VoyageTuto
