--!strict
-- Épée · SCRIPT SERVEUR
-- Donne l'outil « Épée » et relaie les coups. Épée en main = l'épée forgée équipée (sac, slot Epee),
-- construite avec Partage.ArmesVoxels.construire(objet.modele) (EpeeFer si le modèle n'existe pas encore) ;
-- sinon l'épée de base (Forge.EPEE_BASE). Attributs de l'outil : Epee, Degats, Modele, ObjetId.
-- Les coups sont animés par chaque client (EpeeAnimation.client) : le serveur ne fait que valider la
-- cadence, calculer le combo (1-2-3-4, le 3e (fendoir) frappe plus fort), prévenir les autres clients et déclencher le hook ServerStorage.CoupEpee (joueur, coup, outil).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Forge = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Forge"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local UsureOutils = require(script.Parent:WaitForChild("UsureOutils")) -- usure et améliorations (refonte de l'économie)
local EpeesLegeres = require(script.Parent:WaitForChild("EpeesLegeres")) -- moins de pièces, même apparence
local Parade = require(script.Parent:WaitForChild("Parade")) -- crée le RemoteEvent ParadeEpee (garde à la touche F)

local NOM_OUTIL = "Épée"
local CADENCE_MIN = 0.45 -- recharge minimale entre deux coups (le client attend RECHARGE = 0.5 s)
local TOLERANCE_RESEAU = 0.2 -- s : un coup arrivé en avance est accepté, mais cette avance est retenue sur le suivant
local SON_COUP = "rbxasset://sounds/swordslash.wav"
local SON_DEGAINER = "rbxasset://sounds/unsheath.wav"

local remote = Instance.new("RemoteEvent")
remote.Name = "CoupEpee"
remote.Parent = ReplicatedStorage

local hook = Instance.new("BindableEvent")
hook.Name = "CoupEpee"
hook.Parent = ServerStorage

local function piece(nom: string, taille: Vector3, y: number, couleur: Color3, matiere: Enum.Material, parent: Instance, racine: BasePart?): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.CFrame = CFrame.new(0, y, 0)
	p.Color = couleur
	p.Material = matiere
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if racine then
		local w = Instance.new("WeldConstraint")
		w.Part0 = racine
		w.Part1 = p
		w.Parent = p
	end
	p.Parent = parent
	return p
end

local function modeleSecours(): Model
	local m = Instance.new("Model")
	local bois, fer = Color3.fromRGB(92, 60, 38), Color3.fromRGB(200, 205, 215)
	local poignee = piece("Poignee", Vector3.new(0.22, 0.9, 0.22), 0, bois, Enum.Material.Wood, m)
	piece("Pommeau", Vector3.new(0.32, 0.25, 0.32), -0.55, fer, Enum.Material.Metal, m, poignee)
	piece("Garde", Vector3.new(1.1, 0.22, 0.3), 0.55, fer, Enum.Material.Metal, m, poignee)
	piece("Lame", Vector3.new(0.42, 2.8, 0.12), 2.06, fer, Enum.Material.Metal, m, poignee)
	m.PrimaryPart = poignee
	return m
end

local function modeleEpee(id: string): Model
	local partage = ReplicatedStorage:WaitForChild("Partage")
	local dossier = partage:FindFirstChild("ArmesVoxels") or partage:WaitForChild("ArmesVoxels", 3)
	if dossier and dossier:IsA("ModuleScript") then
		local ok, m = pcall(function()
			local armes = require(dossier) :: any
			return armes.construire(if armes.existe(id) then id else Forge.EPEE_BASE.modele)
		end)
		if ok and typeof(m) == "Instance" and m:IsA("Model") and (m.PrimaryPart or m:FindFirstChild("Poignee", true)) then
			return m
		end
		warn("[Epee] ArmesVoxels.construire(\"" .. id .. "\") indisponible, lame de secours")
	end
	return modeleSecours()
end

local function attache(lame: BasePart, nom: string, y: number): Attachment
	local a = lame:FindFirstChild(nom)
	if a and a:IsA("Attachment") then
		return a
	end
	local n = Instance.new("Attachment")
	n.Name = nom
	n.Position = Vector3.new(0, y, 0)
	n.Parent = lame
	return n
end

local gabarits: {[string]: Tool} = {}

local function creerGabarit(id: string): Tool
	local m = modeleEpee(id)
	local poignee = (m.PrimaryPart or m:FindFirstChild("Poignee", true)) :: BasePart
	local tool = Instance.new("Tool")
	tool.Name = NOM_OUTIL
	tool.ToolTip = "Clic : attaquer (combo x4)"
	tool.CanBeDropped = false
	tool.Grip = CFrame.Angles(0, math.rad(90), 0)
	tool:SetAttribute("Epee", true)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	poignee.Name = "Handle"
	poignee.Parent = tool
	for _, c in m:GetChildren() do
		c.Parent = tool
	end
	m:Destroy()
	EpeesLegeres.ombres(tool)

	local lame = tool:FindFirstChild("Lame", true)
	if lame and lame:IsA("BasePart") then
		local trail = Instance.new("Trail")
		trail.Name = "TraineeEpee"
		trail.Attachment0 = attache(lame, "TrailA", -lame.Size.Y / 2)
		trail.Attachment1 = attache(lame, "TrailB", lame.Size.Y / 2)
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
		trail.LightEmission = 1
		trail.Brightness = 2
		trail.Lifetime = 0.15
		trail.MinLength = 0.05
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.WidthScale = NumberSequence.new(1, 0.5)
		trail.Enabled = false
		trail.Parent = lame
	end

	local son = Instance.new("Sound")
	son.Name = "SonCoup"
	son.SoundId = SON_COUP
	son.Volume = 0.45
	son.RollOffMaxDistance = 60
	son.Parent = poignee
	local degainer = son:Clone()
	degainer.Name = "SonDegainer"
	degainer.SoundId = SON_DEGAINER
	degainer.Volume = son.Volume * 0.375 -- dégainage bien plus discret que les coups
	degainer.Parent = poignee
	return tool
end

-- Épée équipée dans le sac (objet forgé de type Epee), sinon l'épée de base
local function choix(joueur: Player): (string, number, string, string)
	local p = Donnees.profil(joueur)
	local id = p and p.equipement.Epee
	if p and id then
		for _, o in p.objets do
			if o.id == id and o.type == "Epee" then
				-- dégâts × niveau d'amélioration (UsureOutils ; plus d'usure depuis le 08/12) ; « +n » ajouté au nom
				local niveau = (p.outils["Epee:" .. o.id] or {n = 0}).n
				local nom = if niveau > 0 then string.format("%s +%d", o.nom, niveau) else o.nom
				return o.modele, math.floor(o.valeur * UsureOutils.multiplicateur(p, "Epee") + 0.5), nom, o.id
			end
		end
	end
	local b = Forge.EPEE_BASE
	return b.modele, b.valeur, b.nom, ""
end

-- Panoplie Général-lion (07/12, Partage › Panoplies, deuxMains) : une seconde lame, décorative, soudée à la main gauche
-- tant que l'épée est en main (même prise que la main droite : LeftGripAttachment × Grip). Les coups restent ceux de l'épée.
local MODELES_DEUX_MAINS: {[string]: boolean} = {EpeeLion = true}
local lamesGauches: {[string]: Model} = {}
local function creerLameGauche(modele: string): Model
	local gabarit = modeleEpee(modele)
	for _, d in gabarit:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, false, false, false, true
		end
	end
	gabarit.Name = "EpeeMainGauche"
	EpeesLegeres.ombres(gabarit)
	-- traînée de la seconde lame, allumée par EpeeAnimation.client pendant la frappe
	local lame = gabarit:FindFirstChild("Lame", true)
	if lame and lame:IsA("BasePart") then
		local trail = Instance.new("Trail")
		trail.Name = "TraineeEpee"
		trail.Attachment0 = attache(lame, "TrailA", -lame.Size.Y / 2)
		trail.Attachment1 = attache(lame, "TrailB", lame.Size.Y / 2)
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
		trail.LightEmission = 1
		trail.Brightness = 2
		trail.Lifetime = 0.15
		trail.MinLength = 0.05
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.WidthScale = NumberSequence.new(1, 0.5)
		trail.Enabled = false
		trail.Parent = lame
	end
	return gabarit
end
local function mainGauche(outil: Tool, modele: string)
	local copie: Model? = nil
	local function retirer()
		if copie then
			copie:Destroy()
			copie = nil
		end
	end
	outil.Equipped:Connect(function()
		retirer()
		local perso = outil.Parent
		local main = perso and perso:FindFirstChild("LeftHand")
		if not (main and main:IsA("BasePart")) then return end
		local gabarit = lamesGauches[modele] or creerLameGauche(modele)
		lamesGauches[modele] = gabarit
		local m = gabarit:Clone()
		local poignee = (m.PrimaryPart or m:FindFirstChild("Poignee", true)) :: BasePart?
		if not poignee then
			m:Destroy()
			return
		end
		local prise = main:FindFirstChild("LeftGripAttachment")
		local w = Instance.new("Weld")
		w.Part0 = main
		w.Part1 = poignee
		w.C0 = if prise and prise:IsA("Attachment") then prise.CFrame else CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0)
		w.C1 = outil.Grip
		w.Parent = poignee
		m.Parent = perso
		copie = m
	end)
	outil.Unequipped:Connect(retirer)
	outil.Destroying:Connect(retirer)
end

-- Donne l'épée voulue ; remplace l'ancienne si elle a changé (et la remet en main si elle y était)
local function donner(joueur: Player)
	local sac = joueur:WaitForChild("Backpack")
	local modele, valeur, nom, idObjet = choix(joueur)
	local gabarit = gabarits[modele] or creerGabarit(modele)
	gabarits[modele] = gabarit
	local perso = joueur.Character
	local cle = idObjet .. "|" .. modele .. "|" .. valeur
	local enMain = false
	for _, conteneur in {sac, perso} do
		for _, t in (conteneur :: Instance):GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Epee") then
				if t:GetAttribute("Cle") == cle then
					return
				end
				enMain = enMain or t.Parent == perso
				t:Destroy()
			end
		end
	end
	local outil = gabarit:Clone()
	outil.ToolTip = string.format("%s · %d dégâts · Clic : attaquer (combo x4)", nom, valeur)
	outil:SetAttribute("Cle", cle)
	outil:SetAttribute("Degats", valeur)
	outil:SetAttribute("Modele", modele)
	outil:SetAttribute("ObjetId", idObjet)
	if MODELES_DEUX_MAINS[modele] then
		mainGauche(outil, modele)
	end
	outil.Parent = sac
	local h = enMain and perso and perso:FindFirstChildOfClass("Humanoid")
	if h then
		h:EquipTool(outil)
	end
end

-- Fusion des gabarits en arrière-plan au démarrage du serveur (épée de base d'abord). Rien n'attend : une épée donnée
-- avant est construite en pièces, puis allégée sur place dès que son gabarit est prêt.
task.spawn(function()
	local dossier = ReplicatedStorage:WaitForChild("Partage"):WaitForChild("ArmesVoxels")
	local ids = (require(dossier) :: any).liste() :: {string}
	local base = table.find(ids, Forge.EPEE_BASE.modele)
	if base then
		table.insert(ids, 1, table.remove(ids, base) :: string)
	end
	for _, id in ids do
		local ok, err = pcall(function()
			local outil = creerGabarit(id)
			local poignee = outil:FindFirstChild("Handle") :: BasePart
			if not EpeesLegeres.fusionner(outil, poignee) then
				return
			end
			gabarits[id] = outil
			if MODELES_DEUX_MAINS[id] then
				local gauche = creerLameGauche(id)
				EpeesLegeres.fusionner(gauche, gauche.PrimaryPart :: BasePart)
				lamesGauches[id] = gauche
			end
			for _, joueur in Players:GetPlayers() do
				for _, conteneur in {joueur:FindFirstChildOfClass("Backpack"), joueur.Character} :: {Instance} do
					for _, t in conteneur:GetChildren() do
						local h = t:FindFirstChild("Handle")
						if t:IsA("Tool") and t:GetAttribute("Modele") == id and h and h:IsA("BasePart") and not t:FindFirstChild("Fusion") then
							EpeesLegeres.remplacer(t, h, outil, poignee)
						end
					end
				end
			end
		end)
		if not ok then
			warn("[Epee] " .. id .. " non allégée (elle garde ses pièces d'origine) : " .. tostring(err))
		end
		task.wait()
	end
end)

local prochains: {[Player]: number} = {} -- heure à partir de laquelle le coup suivant est dû
local degaines: {[Player]: number} = {} -- dernier dégainage relayé (0,8 s mini : pas de spam de son chez tout le monde)
local combos: {[Player]: {n: number, t: number}} = {}
local FENETRE_COMBO = 1.2 -- s entre deux coups pour enchaîner le combo (même valeur dans EpeeAnimation.client)

remote.OnServerEvent:Connect(function(joueur: Player, coup: any)
	if coup ~= 0 and coup ~= 1 and coup ~= 2 and coup ~= 3 and coup ~= 4 then
		return
	end
	if joueur:GetAttribute("Fige") then return end -- découverte d'un minerai en cours (Minerais.server)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not h or h.Health <= 0 then
		return
	end
	local outil = perso:FindFirstChildOfClass("Tool")
	if not outil or not outil:GetAttribute("Epee") then
		return
	end
	local t = os.clock()
	if coup == 0 then
		combos[joueur] = nil -- épée ressortie : le combo repart au coup 1, comme chez le joueur
		if t - (degaines[joueur] or 0) < 0.8 then
			return
		end
		degaines[joueur] = t
	end
	if coup > 0 then
		-- Le client frappe au plus toutes les 0,5 s, mais le réseau peut rapprocher deux messages : on compare à
		-- l'heure due, pas au dernier message reçu. La moyenne reste d'un coup par CADENCE_MIN au plus.
		local du = prochains[joueur] or 0
		if t < du - TOLERANCE_RESEAU then
			return
		end
		prochains[joueur] = math.max(t, du) + CADENCE_MIN
		Parade.finir(joueur) -- frapper baisse la garde
	end
	if coup > 0 then
		-- Combo calculé ici (1 → 2 → 3 → 4 → 1, remis à 1 après une pause) : la valeur du client est ignorée
		local c = combos[joueur]
		local n = if c and t - c.t < FENETRE_COMBO then c.n % 4 + 1 else 1
		combos[joueur] = {n = n, t = t}
		coup = n
	end
	for _, p in Players:GetPlayers() do
		if p ~= joueur then
			remote:FireClient(p, perso, coup)
		end
	end
	if coup > 0 then
		hook:Fire(joueur, coup, outil)
	end
end)

local function surJoueur(joueur: Player)
	joueur.CharacterAdded:Connect(function()
		donner(joueur)
	end)
	if joueur.Character then
		task.spawn(donner, joueur)
	end
	if Donnees.attendre(joueur) and joueur.Character then
		donner(joueur)
	end
end

-- Forge, équiper / retirer (Sac.server notifie) : l'épée en main suit
Donnees.surChangement(function(joueur: Player)
	if joueur.Parent and joueur.Character then
		task.spawn(donner, joueur)
	end
end)

Players.PlayerAdded:Connect(surJoueur)
Players.PlayerRemoving:Connect(function(joueur)
	prochains[joueur] = nil
	degaines[joueur] = nil
	combos[joueur] = nil
end)
for _, joueur in Players:GetPlayers() do
	task.spawn(surJoueur, joueur)
end
