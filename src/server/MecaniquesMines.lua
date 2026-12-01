-- Mécaniques et dangers des niveaux 9 et 10 · MODULE SERVEUR (appelé par Grottes.server après la création des mobs)
--   * Niveau 9 (GrotteSoleil) : porter des barils de poudre de la poudrière à l'éboulement, allumer la mèche, s'éloigner ;
--     coulées de sable annoncées qui ralentissent et repoussent.
--   * Niveau 10 (GrotteTempetes) : démarrer la foreuse et la défendre contre des vagues (les monstres proches l'abîment,
--     elle attend les joueurs) ; rails électrifiés annoncés, abris de bois.
-- Le trésor (pièces) est donné une seule fois par joueur et par expédition. Serveur autoritaire : appartenance au groupe,
-- distance, état et dégâts sont vérifiés ici. Tout s'arrête quand l'expédition se termine.
--   MecaniquesMines.preparer(exp) -- exp : {grotte, niveau, joueurs, mobs, fini}
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Grottes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Grottes"))
local MobsGrotte = require(script.Parent:WaitForChild("MobsGrotte"))
local CarteNaine = require(script.Parent:WaitForChild("CarteNaine"))

local MecaniquesMines = {}

-- ===== Réglages =====
local PORTEE = 14 -- distance maximale d'une action (studs)
local PIECES_TRESOR = {[9] = 1500, [10] = 2200} :: {[number]: number}
-- niveau 9 : barils à poser selon la taille de l'expédition (1 à 4)
local BARILS = {2, 3, 4, 5}
local DUREE_MECHE, RAYON_EXPLOSION, DEGATS_EXPLOSION = 6, 15, 70
local SABLE_REPOS, SABLE_ALERTE, SABLE_DUREE = {7, 11}, 1.6, 3
-- vitesse visée (studs/s), force par unité de masse. Mesuré en jeu : à 1200, un joueur immobile recule d'environ 8 studs/s
-- et celui qui marche contre le sable avance encore, deux fois moins vite (à 1500 il ne peut plus avancer)
local SABLE_POUSSEE, SABLE_FORCE = 11, 1200
-- niveau 10
local DUREE_FORAGE, VAGUE_TOUTES, REPOS_FOREUSE = 60, 13, 10
local PV_FOREUSE, USURE_PAR_MOB, RAYON_USURE, RAYON_DEFENSE = 100, 3.2, 13, 45
local RAIL_REPOS, RAIL_ALERTE, RAIL_DUREE, DEGATS_RAIL, RAYON_ABRI = {7, 10}, 2, 0.9, 35, 3.6

local CYAN, ETEINT = Color3.fromRGB(80, 214, 255), Color3.fromRGB(44, 50, 68)
local rng = Random.new()

local function plat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function fini(exp): boolean
	return exp.fini or exp.grotte.detruite or not exp.grotte.modele.Parent
end

local function vivant(j: Player): (BasePart?, Humanoid?)
	local perso = j.Character
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if j.Parent and hum and hum.Health > 0 and racine and racine:IsA("BasePart") then return racine, hum end
	return nil, nil
end

-- membre vivant de l'expédition, encore dans la grotte (proche de son centre)
local function present(exp, j: Player): (BasePart?, Humanoid?)
	if not table.find(exp.joueurs, j) then return nil, nil end
	local racine, hum = vivant(j)
	if racine and (racine.Position - exp.grotte.centre).Magnitude < exp.grotte.rayon + 120 then return racine, hum end
	return nil, nil
end

local function dire(exp, texte: string, seul: Player?)
	local dossier = ReplicatedStorage:FindFirstChild("Grottes")
	local message = dossier and dossier:FindFirstChild("Message")
	if not message or not message:IsA("RemoteEvent") then return end
	for _, j in if seul then {seul} else exp.joueurs do
		if j.Parent then message:FireClient(j, texte) end
	end
end

local function attendre(exp, duree: number): boolean
	local limite = os.clock() + duree
	while os.clock() < limite do
		if fini(exp) then return false end
		task.wait(math.min(0.2, math.max(0, limite - os.clock())))
	end
	return not fini(exp)
end

-- Invite sur une ancre ; action(joueur) n'est appelée que pour un membre présent et assez proche
local function inviter(exp, ancre: BasePart, objet: string, action: string, maintien: number, faire: (Player) -> ()): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ObjectText, p.ActionText, p.HoldDuration = objet, action, maintien
	p.KeyboardKeyCode, p.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonX
	p.MaxActivationDistance, p.RequiresLineOfSight = 11, false
	p.Parent = ancre
	p.Triggered:Connect(function(j)
		local racine = present(exp, j)
		if p.Enabled and racine and not fini(exp) and (racine.Position - ancre.Position).Magnitude < PORTEE then faire(j) end
	end)
	return p
end

-- Retire le bouchon et ouvre l'accès au coffre (une récompense par joueur)
local function ouvrirTresor(exp, meca: Instance)
	local bouchon = meca:FindFirstChild("Bouchon", true)
	if bouchon then
		for _, p in bouchon:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{Transparency = 1, CFrame = p.CFrame - Vector3.new(0, 3, 0)}):Play()
			end
		end
		Debris:AddItem(bouchon, 1)
	end
	local ancre = meca:FindFirstChild("AncreCoffre", true)
	if not ancre or not ancre:IsA("BasePart") then return end
	local pieces = PIECES_TRESOR[exp.niveau.id] or 0
	local recus: {[number]: boolean} = {}
	inviter(exp, ancre, "Trésor", "Ouvrir", 0.6, function(j)
		if recus[j.UserId] then
			dire(exp, "Tu as déjà pris ta part du trésor", j)
			return
		end
		recus[j.UserId] = true
		CarteNaine.crediter(j, pieces)
		dire(exp, string.format("Trésor trouvé : +%d pièces !", pieces), j)
	end)
end

-- ================= Niveau 9 : barils de poudre =================
local function modeleBaril(parent: Instance, cf: CFrame, soude: BasePart?)
	local m = Instance.new("Model")
	m.Name = "BarilPoudre"
	local function piece(taille: Vector3, dx: number, couleur: Color3, materiau: Enum.Material)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size, p.Color, p.Material = taille, couleur, materiau
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2) * CFrame.new(dx, 0, 0)
		if soude then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = soude, p
			w.Parent = p
		else
			p.Anchored = true
		end
		p.Parent = m
	end
	piece(Vector3.new(2.2, 1.7, 1.7), 0, Color3.fromRGB(158, 52, 44), Enum.Material.WoodPlanks)
	piece(Vector3.new(0.2, 1.85, 1.85), -0.75, Color3.fromRGB(78, 76, 80), Enum.Material.Metal)
	piece(Vector3.new(0.2, 1.85, 1.85), 0.75, Color3.fromRGB(78, 76, 80), Enum.Material.Metal)
	m.Parent = parent
	return m
end

local function poudre(exp, meca: Instance, taille: number)
	local aPoudre = meca:FindFirstChild("AncrePoudre", true)
	local aEboulement = meca:FindFirstChild("AncreEboulement", true)
	local aMeche = meca:FindFirstChild("AncreMeche", true)
	if not (aPoudre and aEboulement and aMeche) then
		warn("[MecaniquesMines] poudrière ou éboulement introuvable")
		return
	end
	local requis, poses, allumee = BARILS[taille] or BARILS[1], 0, false
	local porteurs: {[Player]: Model} = {}
	local charge = Instance.new("Folder")
	charge.Name = "Charge"
	charge.Parent = meca

	local function lacher(j: Player)
		local m = porteurs[j]
		porteurs[j] = nil
		if m then m:Destroy() end
	end
	inviter(exp, aPoudre, "Poudrière", "Prendre un baril", 0.4, function(j)
		if porteurs[j] or allumee then return end
		if poses >= requis then
			dire(exp, "Il y a assez de barils : allume la mèche", j)
			return
		end
		local racine = vivant(j)
		if racine then
			-- rangé dans la grotte, pas dans le personnage (sinon il apparaît dans le portrait du HUD)
			porteurs[j] = modeleBaril(meca, racine.CFrame * CFrame.new(0, 0.2, -2), racine)
			dire(exp, "Porte le baril jusqu'à l'éboulement", j)
		end
	end)
	local invitePose, inviteMeche
	local function actualiser()
		invitePose.ObjectText = string.format("Éboulement (%d/%d barils)", poses, requis)
		invitePose.Enabled = not allumee and poses < requis
		inviteMeche.Enabled = not allumee and poses >= requis
	end
	invitePose = inviter(exp, aEboulement :: BasePart, "Éboulement", "Poser un baril", 0.4, function(j)
		if allumee or poses >= requis then return end
		if not porteurs[j] then
			dire(exp, "Il faut un baril de la poudrière", j)
			return
		end
		lacher(j)
		poses += 1
		modeleBaril(charge, (aEboulement :: BasePart).CFrame * CFrame.new((poses - (requis + 1) / 2) * 2.1, -0.9, 3))
		dire(exp, if poses >= requis then "Tout est prêt : allume la mèche !" else string.format("Barils posés : %d/%d", poses, requis))
		actualiser()
	end)
	inviteMeche = inviter(exp, aMeche :: BasePart, "Mèche", "Allumer", 0.8, function()
		if allumee or poses < requis then return end
		allumee = true
		actualiser()
		dire(exp, string.format("La mèche brûle : éloigne-toi, %d secondes !", DUREE_MECHE))
		local cible = (aEboulement :: BasePart).Position
		local feu = Instance.new("Part")
		feu.Name, feu.Shape, feu.Size = "Etincelle", Enum.PartType.Ball, Vector3.one
		feu.Color, feu.Material = Color3.fromRGB(255, 170, 60), Enum.Material.Neon
		feu.Anchored, feu.CanCollide, feu.CanQuery, feu.CanTouch = true, false, false, false
		feu.Position = (aMeche :: BasePart).Position - Vector3.new(0, 1.8, 0)
		Instance.new("Sparkles", feu)
		feu.Parent = charge
		TweenService:Create(feu, TweenInfo.new(DUREE_MECHE, Enum.EasingStyle.Linear), {Position = cible - Vector3.new(0, 1.4, 0)}):Play()
		task.spawn(function()
			if not attendre(exp, DUREE_MECHE) then return end
			local boum = Instance.new("Explosion")
			boum.Position, boum.BlastRadius, boum.BlastPressure, boum.DestroyJointRadiusPercent = cible, 14, 0, 0
			boum.ExplosionType = Enum.ExplosionType.NoCraters
			boum.Parent = workspace
			for _, j in table.clone(exp.joueurs) do
				local racine, hum = present(exp, j)
				if racine and hum and (racine.Position - cible).Magnitude < RAYON_EXPLOSION then hum:TakeDamage(DEGATS_EXPLOSION) end
			end
			charge:Destroy()
			ouvrirTresor(exp, meca)
			dire(exp, "L'éboulement a sauté : le trésor est accessible !")
		end)
	end)
	actualiser()

	-- un joueur mort, parti ou sorti de la grotte perd son baril (il peut en reprendre un)
	while not fini(exp) do
		for j in table.clone(porteurs) do
			if allumee or not present(exp, j) or not porteurs[j].Parent then lacher(j) end
		end
		task.wait(0.3)
	end
	for j in table.clone(porteurs) do lacher(j) end
end

-- Pousse un joueur : contrainte courte, appliquée par le client qui simule son personnage
local function pousser(racine: BasePart, vitesse: Vector3)
	local attache = racine:FindFirstChild("RootAttachment")
	if not attache or racine:FindFirstChild("PousseeSable") then return end
	local lv = Instance.new("LinearVelocity")
	lv.Name = "PousseeSable"
	lv.Attachment0 = attache :: Attachment
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis, lv.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	lv.PlaneVelocity = Vector2.new(vitesse.X, vitesse.Z)
	lv.MaxForce = racine.AssemblyMass * SABLE_FORCE
	lv.Parent = racine
	Debris:AddItem(lv, 0.3)
end

local function coulee(exp, m: Instance)
	local alerte, source = m:FindFirstChild("Alerte"), m:FindFirstChild("Source")
	local sable = source and source:FindFirstChild("Sable")
	if not (alerte and alerte:IsA("BasePart") and sable and sable:IsA("ParticleEmitter")) then return end
	local rayon = alerte:GetAttribute("Rayon") or 6
	while attendre(exp, rng:NextNumber(SABLE_REPOS[1], SABLE_REPOS[2])) do
		alerte.Transparency = 0.55
		if not attendre(exp, SABLE_ALERTE) then return end
		alerte.Transparency = 0.85
		sable.Enabled = true
		local limite = os.clock() + SABLE_DUREE
		while os.clock() < limite and not fini(exp) do
			for _, j in table.clone(exp.joueurs) do
				local racine = present(exp, j)
				local v = racine and racine.Position - alerte.Position
				if racine and v and plat(v).Magnitude < rayon and v.Y > -2 and v.Y < 12 then
					local d = plat(v)
					pousser(racine, (if d.Magnitude > 0.2 then d.Unit else Vector3.xAxis) * SABLE_POUSSEE)
				end
			end
			task.wait(0.15)
		end
		if sable.Parent then sable.Enabled = false end
		alerte.Transparency = 1
	end
end

-- ================= Niveau 10 : la foreuse =================
local function foreuse(exp, meca: Instance, taille: number)
	local ancre = meca:FindFirstChild("AncreForeuse", true)
	local machine = meca:FindFirstChild("Foreuse")
	if not (ancre and ancre:IsA("BasePart") and machine) then
		warn("[MecaniquesMines] foreuse introuvable")
		return
	end
	local tete = machine:FindFirstChild("Tete")
	local entrees: {Vector3} = {}
	for _, e in meca:GetChildren() do
		if e.Name == "EntreeVague" and e:IsA("BasePart") and (e.Position - ancre.Position).Magnitude > 14 then table.insert(entrees, e.Position) end
	end
	if #entrees == 0 then
		for _, p in exp.grotte.pointsMobs or {} do table.insert(entrees, p) end
	end
	local marche, terminee, reprise = false, false, 0
	local progres, pv = 0, PV_FOREUSE

	local function jauge()
		for k = 1, 5 do
			local p = machine:FindFirstChild("Jauge" .. k)
			if p and p:IsA("BasePart") then p.Color = if progres >= DUREE_FORAGE * k / 5 - 0.01 then CYAN else ETEINT end
		end
	end
	local function tourner(oui: boolean)
		if not tete then return end
		if oui then CollectionService:AddTag(tete, "Rotatif") else CollectionService:RemoveTag(tete, "Rotatif") end
		for _, p in machine:GetChildren() do
			if p.Name == "Boule" and p:IsA("BasePart") then p.Color = if oui then CYAN else ETEINT end
		end
	end
	-- monstres vivants à moins de `rayon` de la machine
	local function monstres(rayon: number): number
		local n = 0
		for _, m in (exp.mobs and exp.mobs.mobs) or {} do
			if not m.mort and (m.pos - ancre.Position).Magnitude < rayon then n += 1 end
		end
		return n
	end
	local invite
	invite = inviter(exp, ancre, "Foreuse", "Démarrer", 0.6, function(j)
		if marche or terminee then return end
		if os.clock() < reprise then
			dire(exp, "La foreuse refroidit…", j)
			return
		end
		marche, pv = true, PV_FOREUSE
		invite.Enabled = false
		tourner(true)
		dire(exp, "La foreuse démarre : protège-la des monstres !")
	end)
	tourner(false)
	jauge()

	local prochaineVague, absent = 0, 0
	local PAS = 0.5
	while not fini(exp) and not terminee do
		task.wait(PAS)
		if not marche then
			prochaineVague, absent = os.clock() + 3, 0
			continue
		end
		local defenseurs = 0
		for _, j in exp.joueurs do
			local racine = present(exp, j)
			if racine and (racine.Position - ancre.Position).Magnitude < RAYON_DEFENSE then defenseurs += 1 end
		end
		absent = if defenseurs == 0 then absent + PAS else 0
		if defenseurs > 0 then progres += PAS end
		pv -= USURE_PAR_MOB * monstres(RAYON_USURE) / Grottes.difficulte(taille).nombre * PAS
		if pv <= 0 or absent >= 12 then
			marche, progres = false, progres / 2
			reprise = os.clock() + REPOS_FOREUSE
			invite.Enabled = true
			tourner(false)
			dire(exp, if pv <= 0 then "La foreuse est tombée en panne : relance-la !" else "La foreuse s'est arrêtée : plus personne ne la protège")
		elseif progres >= DUREE_FORAGE then
			terminee = true
		elseif os.clock() >= prochaineVague and #entrees > 0 then
			prochaineVague = os.clock() + VAGUE_TOUTES
			-- vagues plafonnées : jamais plus de 4 + 2 par joueur autour de la machine
			if exp.mobs and exp.mobs.actif and defenseurs > 0 and monstres(60) < 4 + taille * 2 then
				MobsGrotte.groupe(exp.mobs, entrees[rng:NextInteger(1, #entrees)], 1 + taille)
			end
		end
		jauge()
	end
	if terminee and not fini(exp) then
		tourner(false)
		invite:Destroy()
		ouvrirTresor(exp, meca)
		dire(exp, "La foreuse a percé la paroi : le trésor est accessible !")
	end
end

local function rail(exp, t: Instance)
	local segments, courants, abris = {}, {}, {}
	for _, p in t:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name == "Segment" then table.insert(segments, p)
			elseif p.Name == "Courant" then table.insert(courants, p)
			elseif p.Name == "Abri" then table.insert(abris, p.Position) end
		end
	end
	local function montrer(transparence: number)
		for _, p in courants do p.Transparency = transparence end
	end
	while attendre(exp, rng:NextNumber(RAIL_REPOS[1], RAIL_REPOS[2])) do
		for k = 1, 4 do -- alerte : la voie clignote
			montrer(if k % 2 == 1 then 0.45 else 0.85)
			if not attendre(exp, RAIL_ALERTE / 4) then return end
		end
		montrer(0)
		local touches: {[Player]: boolean} = {}
		local limite = os.clock() + RAIL_DUREE
		while os.clock() < limite and not fini(exp) do
			for _, j in table.clone(exp.joueurs) do
				local racine, hum = present(exp, j)
				if racine and hum and not touches[j] then
					local protege = false
					for _, a in abris do
						if plat(racine.Position - a).Magnitude < RAYON_ABRI and math.abs(racine.Position.Y - a.Y) < 6 then protege = true end
					end
					for _, s in if protege then {} else segments do
						local l = s.CFrame:PointToObjectSpace(racine.Position)
						if math.abs(l.X) < s.Size.X / 2 and math.abs(l.Z) < s.Size.Z / 2 and l.Y > -1 and l.Y < 6 then
							touches[j] = true
							hum:TakeDamage(DEGATS_RAIL)
							break
						end
					end
				end
			end
			task.wait(0.1)
		end
		montrer(1)
	end
end

-- ================= Démarrage =================
local function lancer(nom: string, f, ...)
	task.spawn(function(...)
		local ok, err = xpcall(f, debug.traceback, ...)
		if not ok then warn("[MecaniquesMines] " .. nom .. " : " .. tostring(err)) end
	end, ...)
end

function MecaniquesMines.preparer(exp)
	local id = exp.niveau.id
	if id ~= 9 and id ~= 10 then return end
	local modele = exp.grotte.modele
	local taille = math.clamp(modele:GetAttribute(Grottes.ATTRIBUT_TAILLE) or 1, 1, Grottes.MAX_JOUEURS)
	local meca = modele:FindFirstChild(if id == 9 then "MecaniquePoudre" else "MecaniqueForeuse", true)
	if not meca then
		warn("[MecaniquesMines] mécanique absente (niveau " .. id .. ")")
	else
		lancer(meca.Name, if id == 9 then poudre else foreuse, exp, meca, taille)
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("Model") and d.Name == "CouleeSable" then lancer("coulée", coulee, exp, d) end
		if d:IsA("Model") and d.Name == "Troncon" then lancer("rail", rail, exp, d) end
	end
end

return MecaniquesMines
