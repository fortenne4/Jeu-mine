-- Mode tournage · SCRIPT SERVEUR (21/12 ; client : Tournage.client.lua)
-- Activé par le code secret « TOURNAGE » (Robux.server.lua), seulement pour l'équipe du jeu (propriétaire / admins du
-- groupe, rang ≥ 254) ou en Studio : attribut joueur « ModeTournage » (jamais sauvegardé).
-- Ici : téléports vers les lieux du trajet de la vidéo, refusés sans l'attribut. Rien d'autre (ni pièces, ni objets).
-- Remote : « TournageAction » (RemoteEvent client → serveur) {action = "teleport", lieu = <clé de LIEUX>}.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Lieux : un PNJ (on se place devant lui, tourné vers lui) ou un point fixe de la carte (Disposition.lua)
local LIEUX: {[string]: {pnj: string?, point: Vector3?, regard: Vector3?}} = {
	Place = {point = Vector3.new(0, 4, 22), regard = Vector3.new(0, 4, 0)},
	Gaspard = {pnj = "Gaspard"},
	Liesel = {pnj = "Liesel"},
	Brom = {pnj = "Brom"},
	Balthazar = {pnj = "Balthazar"},
	Margot = {pnj = "Margot"},
	Gare = {point = Vector3.new(0, 4, -88), regard = Vector3.new(0, 4, -100)}, -- D.RAIL_DEBUT
	Boss = {point = Vector3.new(0, 4, 128), regard = Vector3.new(0, 4, 151)}, -- D.CERCLE_BOSS
}

local remote = Instance.new("RemoteEvent")
remote.Name = "TournageAction"
remote.Parent = ReplicatedStorage

local function sol(p: Vector3, ignorer: Instance): Vector3
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {ignorer}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local r = workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	return if r then r.Position + Vector3.new(0, 3.5, 0) else p
end

local function pnj(nom: string): Model?
	for _, d in workspace:GetDescendants() do
		if d.Name == nom and d:IsA("Model") then
			return d
		end
	end
	return nil
end

local dernier: {[Player]: number} = {}
remote.OnServerEvent:Connect(function(joueur: Player, demande: any)
	if joueur:GetAttribute("ModeTournage") ~= true or type(demande) ~= "table" or demande.action ~= "teleport" then
		return
	end
	if os.clock() - (dernier[joueur] or 0) < 1 then
		return
	end
	dernier[joueur] = os.clock()
	local lieu = type(demande.lieu) == "string" and LIEUX[demande.lieu]
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (lieu and perso and racine) then
		return
	end
	local depart, regard
	if lieu.pnj then
		local m = pnj(lieu.pnj)
		if not m then
			return
		end
		local cf = m:GetPivot()
		depart, regard = cf.Position + cf.LookVector * 9, cf.Position
	else
		depart, regard = lieu.point :: Vector3, lieu.regard :: Vector3
	end
	depart = sol(depart, perso)
	perso:PivotTo(CFrame.lookAt(depart, Vector3.new(regard.X, depart.Y, regard.Z)))
end)

Players.PlayerRemoving:Connect(function(j)
	dernier[j] = nil
end)
