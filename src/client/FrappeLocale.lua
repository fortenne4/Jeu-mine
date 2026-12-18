--!strict
-- Frappe prédite · MODULE CLIENT (phase 1 du ressenti du minage, 07/12).
-- Au moment exact où la pioche du joueur touche (PiocheAnimation.client, T_IMPACT), ce module :
--   1. calcule ce que le serveur va décider (même visée, mêmes règles : Partage › GeometrieMine, CouchesMine) ;
--   2. joue tout de suite le son, les éclats, l'à-coup de caméra et fait disparaître les blocs du trou ;
--   3. envoie la frappe au serveur (FrappePioche : point visé, issue prédite, numéro du coup).
-- Le serveur refait tout et décide. Il ne renvoie pas au joueur les effets déjà joués quand la prédiction est juste.
-- Quand il répond « fin », les blocs cachés à tort (encore présents) réapparaissent.
-- Les blocs ne sont cachés que chez ce joueur (LocalTransparencyModifier, CanQuery locaux). Ils restent solides jusqu'à
-- la réponse du serveur (11/12) : les blocs d'en dessous n'existent pas encore, le joueur passait au travers du sol et
-- tombait dans le massif creux jusqu'au fond quand sa connexion était lente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local G = require(Partage:WaitForChild("GeometrieMine"))
local CouchesMine = require(Partage:WaitForChild("CouchesMine"))
local Force = require(Partage:WaitForChild("Force")) -- la Force fait compter un coup pour plus d'un (comme le serveur)
local SonsMinage = require(Partage:WaitForChild("SonsMinage"))
local Grottes = require(Partage:WaitForChild("Grottes"))
local FissuresBlocs = require(script.Parent:WaitForChild("FissuresBlocs"))

local joueur = Players.LocalPlayer
local frappeEvent = ReplicatedStorage:WaitForChild("FrappePioche") :: RemoteEvent

-- Mêmes valeurs que PiocheBraise.server
local PORTEE = 8 -- VISEE_PORTEE
local TOLERANCE_VISEE = 0.8
local PORTEE_ZONE = 5 -- CONFIG.PORTEE
local MINERAIS_METAL = {Bronze = true, Fer = true, Gold = true, Argent = true, Orichalque = true}
local TROP_DUR = Color3.fromRGB(255, 60, 50)
local DUR = Color3.fromRGB(255, 160, 50)
local BLANC = Color3.new(1, 1, 1)
local OR_PARFAIT = Color3.fromRGB(255, 205, 70)
local RESTAURER_APRES = 0.1 -- marge après « fin » avant de remettre un bloc que le serveur a gardé
local DELAI_MAX = 3 -- sans réponse du serveur, les blocs reviennent

local FrappeLocale = {}

-- ================= Effets locaux (PiocheBraise.client, canal FXLocal) =================
local fxLocal: BindableEvent? = nil
local function fx(...)
	if not fxLocal then
		local braise = script.Parent:FindFirstChild("PiocheBraise")
		local e = braise and braise:FindFirstChild("FXLocal")
		if e and e:IsA("BindableEvent") then fxLocal = e end
	end
	if fxLocal then fxLocal:Fire(...) end
end

-- ================= Blocs cachés en attendant le serveur =================
type Cache = {part: BasePart, collision: boolean, requete: boolean}
type Fendu = {part: BasePart, recus: number, coups: number}
local enAttente: {[number]: {Cache}} = {}
local fendusEnAttente: {[number]: {Fendu}} = {}
local paliers: {[number]: number} = {} -- palier de la pioche au moment du coup (fissures des blocs remis)

local function coupsDe(p: BasePart, palier: number): number
	return CouchesMine.coupsRoche(tonumber(p:GetAttribute("Palier")) or 1, palier,
		tonumber(p:GetAttribute("Colonne")) or 0, tonumber(p:GetAttribute("Ligne")) or 0, tonumber(p:GetAttribute("Couche")) or 0)
end
local numero = 0

-- Ce qui est collé sur le bloc (paillettes : MouchetureRoche.client ; fissures : FissuresBlocs) disparaît avec lui
local function habillage(p: BasePart, cache: boolean)
	for _, x in p:GetChildren() do
		if x:IsA("Decal") then -- Texture hérite de Decal
			x.LocalTransparencyModifier = if cache then 1 else 0
		elseif x:IsA("SurfaceGui") then
			x.Enabled = not cache
		end
	end
end

-- 13/12 : les blocs d'avance sont invisibles chez le joueur (BlocsAvance.client, optimisation) : ceux qui touchent le
-- trou prédit redeviennent visibles tout de suite, sinon on verrait le vide derrière jusqu'à la réponse du serveur
local function reveler(parts: {BasePart})
	local premier = parts[1]
	if not premier then return end
	local mini, maxi = premier.Position, premier.Position
	for _, p in parts do
		mini, maxi = mini:Min(p.Position), maxi:Max(p.Position)
	end
	local marge = Vector3.one * (G.TAILLE_BLOC * 3 - 0.2) -- une case de plus de chaque côté
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = {premier.Parent :: Instance}
	for _, v in workspace:GetPartBoundsInBox(CFrame.new((mini + maxi) / 2), maxi - mini + marge, op) do
		if v:GetAttribute("Avance") == true then
			v.LocalTransparencyModifier = 0
		end
	end
end

local function cacher(parts: {BasePart}): {Cache}
	local liste = {}
	reveler(parts)
	for _, p in parts do
		table.insert(liste, {part = p, collision = p.CanCollide, requete = p.CanQuery})
		p.LocalTransparencyModifier = 1
		p.CanQuery = false
		habillage(p, true)
	end
	return liste
end

local function restaurer(id: number)
	local fendus = fendusEnAttente[id]
	fendusEnAttente[id] = nil
	for _, f in fendus or {} do
		FissuresBlocs.confirmer(f.part, id, f.coups) -- fissures selon le serveur
	end
	local palier = paliers[id] or 0 -- Force au moment du coup
	paliers[id] = nil
	local liste = enAttente[id]
	if not liste then return end
	enAttente[id] = nil
	for _, c in liste do
		local p = c.part
		if p.Parent then -- le serveur l'a gardé : il revient (avec ses vraies fissures)
			p.LocalTransparencyModifier = 0
			p.CanCollide = c.collision
			p.CanQuery = c.requete
			habillage(p, false)
			FissuresBlocs.confirmer(p, id, coupsDe(p, palier))
		end
	end
end

frappeEvent.OnClientEvent:Connect(function(genre: any, id: any)
	if genre == "fin" and type(id) == "number" then
		task.delay(RESTAURER_APRES, restaurer, id)
	end
end)

-- ================= Ce que vise le joueur =================
local function personnages(): {Instance}
	local liste = {}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(liste, j.Character) end
	end
	return liste
end

-- Doigt posé sur le monde (PiocheAnimation.client, 11/12) : point de l'écran, en pixels du viewport. Doigt levé : le
-- point touché reste visé un court instant, le temps que le geste arrive à l'impact.
local doigt: Vector2? = nil
local pointFige: Vector3?, finFige = nil, 0

-- Ce qu'il y a sous un point de l'écran (par défaut le rond du viseur, au centre), à PORTEE studs de la tête au plus
local function pointCentre(perso: Model, ecran: Vector2?, portee: number?): (Vector3?, BasePart?)
	local camera = workspace.CurrentCamera
	if not camera then return nil end
	local centre = ecran or camera.ViewportSize / 2
	local rayon = camera:ViewportPointToRay(centre.X, centre.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {perso}
	local tete = perso:FindFirstChild("Head")
	local longueur = (portee or PORTEE) + (if tete and tete:IsA("BasePart") then (tete.Position - rayon.Origin).Magnitude else 0)
	-- 10/12 : on traverse ce qui n'est pas de la roche ni un minerai (éclats du coup précédent, effets, autres joueurs) :
	-- avant, un éclat posé au sol arrêtait le rayon et le coup partait dans le vide (5-6 coups sans creuser)
	local ignores = {perso}
	for _ = 1, 6 do
		params.FilterDescendantsInstances = ignores
		local hit = workspace:Raycast(rayon.Origin, rayon.Direction * longueur, params)
		if not hit then return nil end
		local partie = hit.Instance
		local solide = partie.Anchored and (partie.CanCollide or CollectionService:HasTag(partie, "Minerai")
			or (partie.Parent ~= nil and partie.Parent:IsA("Model") and partie.Parent.PrimaryPart ~= nil
				and CollectionService:HasTag(partie.Parent.PrimaryPart, "Minerai")))
		local modele = partie:FindFirstAncestorOfClass("Model")
		if solide and not (modele and modele:FindFirstChildOfClass("Humanoid")) then return hit.Position, partie end
		table.insert(ignores, if modele and modele:FindFirstChildOfClass("Humanoid") then modele else partie)
	end
	return nil
end

local function coeurDe(partie: BasePart): BasePart?
	if CollectionService:HasTag(partie, "Minerai") then return partie end
	local m = partie.Parent
	local coeur = m and m:IsA("Model") and m.PrimaryPart
	if coeur and CollectionService:HasTag(coeur, "Minerai") then return coeur end
	return nil
end

local function frappable(coeur: BasePart): boolean
	if not coeur:GetAttribute("Proprietaire") then return true end
	return Grottes.estMembre(coeur, joueur.UserId)
end

-- Copie de mineraiVise (PiocheBraise.server) : rayon exact, puis minerai le plus proche du rayon (tolérance)
local function mineraiVise(perso: Model, origine: Vector3, cible: Vector3): BasePart?
	local trajet = cible - origine
	if trajet.Magnitude < 0.1 then return nil end
	local dir, longueur = trajet.Unit, trajet.Magnitude
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = {perso}
	local hit = workspace:Raycast(origine, dir * (longueur + 0.6), rp)
	local exact = hit and hit.Instance:IsA("BasePart") and coeurDe(hit.Instance)
	if exact and frappable(exact) then return exact end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = {perso}
	local parties = workspace:GetPartBoundsInRadius(origine + dir * (longueur / 2), longueur / 2 + TOLERANCE_VISEE + 4, op)
	local vus: {[BasePart]: boolean} = {}
	local meilleur, score = nil, TOLERANCE_VISEE
	local racine = perso:FindFirstChild("HumanoidRootPart")
	local devant = if racine and racine:IsA("BasePart") then racine.CFrame.LookVector * Vector3.new(1, 0, 1) else nil
	local function aVue(coeur: BasePart): boolean
		local h = workspace:Raycast(origine, coeur.Position - origine, rp)
		return h == nil or (h.Instance:IsA("BasePart") and coeurDe(h.Instance) == coeur)
	end
	for _, partie in parties do
		local coeur = coeurDe(partie)
		if coeur and not vus[coeur] then
			vus[coeur] = true
			if frappable(coeur) and (coeur:GetAttribute("PV") or 1) > 0 then
				local modele = coeur.Parent
				local etendue = if modele and modele:IsA("Model") then modele:GetExtentsSize() else coeur.Size
				local rayon = math.max(etendue.X, etendue.Y, etendue.Z) / 2
				local c = coeur.Position
				local t = math.clamp((c - origine):Dot(dir), 0, longueur + 0.5)
				local ecart = (c - (origine + dir * t)).Magnitude - rayon
				local enFace = devant == nil or devant.Magnitude < 1e-3 or (c - origine):Dot(devant) > 0
				if ecart < score and enFace and (c - origine).Magnitude - rayon <= PORTEE + 1 and aVue(coeur) then
					meilleur, score = coeur, ecart
				end
			end
		end
	end
	return meilleur
end

-- Visée aidée au doigt (11/12 : sur téléphone, presque personne ne finissait les minerais du tuto, il fallait tourner la
-- caméra pour amener le petit rond pile dessus). Si le centre de l'écran ne tombe sur aucun minerai, le coup part vers le
-- minerai le plus proche : à portée, devant le joueur, visible à l'écran, sans roche entre les deux et cassable avec sa
-- Force. Le point renvoyé est sur le minerai : le serveur le valide avec ses règles habituelles.
local function mineraiAide(perso: Model, tete: BasePart): Vector3?
	local camera = workspace.CurrentCamera
	local racine = perso:FindFirstChild("HumanoidRootPart")
	if not camera or not (racine and racine:IsA("BasePart")) then return nil end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = {perso}
	local origine, devant = tete.Position, racine.CFrame.LookVector
	local force = joueur:GetAttribute("Force")
	local point: Vector3?, meilleur = nil, math.huge
	for _, coeur in CollectionService:GetTagged("Minerai") do
		if coeur:IsA("BasePart") then
			local vers = coeur.Position - origine
			local d = vers.Magnitude
			if d < meilleur and d > 0.1 and d < PORTEE + 4 and vers:Dot(devant) > 0 and (coeur:GetAttribute("PV") or 1) > 0
				and frappable(coeur) and CouchesMine.ecartForce(tonumber(coeur:GetAttribute("Palier")) or 1, force) < 2 then
				local _, aLEcran = camera:WorldToViewportPoint(coeur.Position)
				local hit = if aLEcran then workspace:Raycast(origine, vers, rp) else nil
				if hit and hit.Instance:IsA("BasePart") and coeurDe(hit.Instance) == coeur and hit.Distance <= PORTEE then
					point, meilleur = hit.Position, d
				end
			end
		end
	end
	return point
end

local function auDoigt(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Au doigt (11/12) : ce que touche le joueur. « proche » = minerai ou roche de sa mine, à portée ; « loin » = minerai ou
-- roche hors de portée (il faut avancer) ; nil = rien à casser là.
function FrappeLocale.sousPoint(ecran: Vector2): (string?, Vector3?)
	local perso = joueur.Character
	local tete = perso and perso:FindFirstChild("Head")
	if not perso or not (tete and tete:IsA("BasePart")) then return nil end
	local point, partie = pointCentre(perso, ecran, 40)
	if not point or not partie then return nil end
	local cassable = CollectionService:HasTag(partie, "BlocMine")
	if not cassable then
		local coeur = coeurDe(partie)
		cassable = coeur ~= nil and frappable(coeur)
	end
	if (point - tete.Position).Magnitude > PORTEE then return if cassable then "loin" else nil, point end
	-- doigt juste à côté du minerai (sol, paroi) : même tolérance que la frappe
	return if cassable or mineraiVise(perso, tete.Position, point) then "proche" else nil, point
end

function FrappeLocale.toucher(ecran: Vector2?)
	if not ecran and doigt then
		local perso = joueur.Character
		pointFige, finFige = if perso then (pointCentre(perso, doigt)) else nil, os.clock() + 0.7
	end
	doigt = ecran
end

-- Point de l'écran touché en ce moment (nil = aucun doigt sur le monde)
function FrappeLocale.doigt(): Vector2?
	return doigt
end

-- Ce que vise le joueur : le centre de l'écran, ou au doigt le point touché, sinon le minerai proche
local function pointVise(perso: Model): Vector3?
	local centre = pointCentre(perso)
	local tete = perso:FindFirstChild("Head")
	if not auDoigt() or not (tete and tete:IsA("BasePart")) then return centre end
	local touche = if doigt then (pointCentre(perso, doigt)) elseif os.clock() < finFige then pointFige else nil
	if touche and (touche - tete.Position).Magnitude <= PORTEE then return touche end
	if centre and (centre - tete.Position).Magnitude <= PORTEE and mineraiVise(perso, tete.Position, centre) then return centre end
	return mineraiAide(perso, tete) or centre
end

-- ================= Roche de sa mine privée =================
type Mine = {modele: Model, base: CFrame, massif: Instance}

local function maMine(): Mine?
	local dossier = workspace:FindFirstChild("MinesPrivees")
	local modele = dossier and dossier:FindFirstChild("MinePrivee_" .. joueur.UserId)
	local base = modele and modele:GetAttribute("Base")
	local massif = modele and modele:FindFirstChild("MurDeBlocs")
	if modele and modele:IsA("Model") and typeof(base) == "CFrame" and massif then
		return {modele = modele, base = base, massif = massif}
	end
	return nil
end

-- Même décision que MinePrivee.creuser (sans la roche dure qui cède au 17e coup : le serveur s'en charge) :
-- « roche » + blocs à cacher (+ blocs seulement fendus), « fissure » + blocs fendus, « dur », « bloque » ou nil
local function creuser(mine: Mine, racine: BasePart, palier: number, origine: Vector3?, vise: Vector3?, bonus: number?): (string?, {BasePart}, BasePart?, {Fendu})
	local l = mine.base:PointToObjectSpace(racine.Position)
	if math.abs(l.X) > G.LARGEUR_MASSIF / 2 + 4 or l.Y < G.Y_BAS - 6 or l.Y > G.Y_HAUT + 6 or l.Z > G.Z_AVANT + 6 or l.Z < G.Z_FOND - 6 then
		return nil, {}, nil, {}
	end
	local regard = mine.base:VectorToObjectSpace(racine.CFrame.LookVector) * Vector3.new(1, 0, 1)
	regard = if regard.Magnitude > 1e-3 then regard.Unit else Vector3.new(0, 0, -1)
	-- rayon tête → point visé dans SA mine, comme le serveur : seul le premier bloc touché compte
	local viseL, normaleL = nil, nil
	if vise and origine then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = {mine.modele}
		local trajet = vise - origine
		local hit = if trajet.Magnitude > 0.1 then workspace:Raycast(origine, trajet.Unit * (trajet.Magnitude + 2), params) else nil -- 10/12 : +2 (décalage client/serveur)
		local touche = hit and hit.Instance
		local parent = touche and touche.Parent
		if hit and parent and (parent == mine.massif or parent.Parent == mine.massif) then
			viseL = mine.base:PointToObjectSpace(hit.Position)
			normaleL = mine.base:VectorToObjectSpace(hit.Normal)
		end
	end
	local origineL = if origine then mine.base:PointToObjectSpace(origine) else nil
	local boites = G.boites(l, regard, palier, origineL, viseL, normaleL)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = {mine.massif}
	local resiste, mur = nil, nil
	for _, boite in boites do
		local cf, taille = boite[1] :: CFrame, boite[2] :: Vector3
		local demi = taille / 2
		local monde = mine.base * cf
		local retires, fendus = {}, {}
		local aSonNiveau: {BasePart} = {}
		local coupsTrou = 0
		local visible = false
		for _, p in workspace:GetPartBoundsInBox(monde, taille, op) do
			if CollectionService:HasTag(p, "BlocMine") and p.CanQuery and #aSonNiveau < G.MAX_PAR_COUP then
				local q = monde:PointToObjectSpace(p.Position)
				if math.abs(q.X) <= demi.X and math.abs(q.Y) <= demi.Y and math.abs(q.Z) <= demi.Z then
					-- 12/12 : bloc « Avance » (préparé derrière un bloc, MinePrivee.avancer) : ne compte ni pour le nombre de
					-- coups ni comme mur, comme au serveur. 13/12 : et on ne le cache plus d'avance : une pioche avancée creuse
					-- plusieurs tranches d'un coup, et cacher la tranche d'avance laissait voir du vide derrière (rien n'y est
					-- préparé) jusqu'à la réponse du serveur. Il reste affiché ; le serveur l'enlève en même temps qu'il crée
					-- les blocs de derrière, donc plus de trou noir (la tranche du fond part une fraction de seconde après).
					local avance = p:GetAttribute("Avance") == true
					local ecart = CouchesMine.ecartForce(tonumber(p:GetAttribute("Palier")) or 1, palier) -- palier = Force (08/12)
					if ecart >= 2 then
						if not avance then mur = mur or p end
					elseif ecart == 1 then
						if not avance then resiste = resiste or p end
					elseif not avance then
						table.insert(aSonNiveau, p)
						visible = true
						coupsTrou = math.max(coupsTrou, coupsDe(p, palier))
					end
				end
			end
		end
		if not visible then table.clear(aSonNiveau) end
		-- roche à son niveau : tout le trou cède au même coup, celui du bloc le plus solide (comme MinePrivee.retirer ;
		-- coups déjà reçus : serveur + prédits)
		for _, p in aSonNiveau do
			local recus = FissuresBlocs.recus(p) + 1 + (bonus or 0) -- coup parfait : compte double
			if recus >= coupsTrou then
				table.insert(retires, p)
			else
				table.insert(fendus, {part = p, recus = recus, coups = coupsTrou})
			end
		end
		if #retires > 0 then return "roche", retires, nil, fendus end
		if #fendus > 0 then return "fissure", {}, nil, fendus end
	end
	if resiste then return "dur", {}, resiste, {} end
	if mur then return "bloque", {}, mur, {} end
	return nil, {}, nil, {}
end

-- ================= Le coup =================
local serie, dernier = 0, 0
-- 13/12 : rafale = coups de suite qui emportent de la roche sans la fendre (même règle que PiocheBraise.server) :
-- PiocheAnimation n'y met plus de gel, et le son de roche monte d'un cran à chaque bloc (sensation de forage)
local rafale = 0
function FrappeLocale.rafale(): number
	return rafale
end

-- 13/12 : clic maintenu dans sa mine, rien de cassable sous le viseur (le bloc visé vient de partir, le prochain est
-- plus loin que la portée) : on vise tout seul le bloc le plus en face à portée, pour que le minage ne s'arrête pas.
local function blocAPortee(perso: Model, tete: BasePart): Vector3?
	local mine = maMine()
	local camera = workspace.CurrentCamera
	if not mine or not camera then return nil end
	local regard = camera.CFrame.LookVector
	local force = tonumber(joueur:GetAttribute("Force")) or 0
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = {mine.massif}
	local meilleur, score = nil, -math.huge
	for _, p in workspace:GetPartBoundsInRadius(tete.Position, PORTEE - 0.6, op) do
		if p.CanQuery and p.LocalTransparencyModifier < 1 and p:GetAttribute("Avance") ~= true
			and CollectionService:HasTag(p, "BlocMine")
			and CouchesMine.ecartForce(tonumber(p:GetAttribute("Palier")) or 1, force) < 2 then
			local v = p.Position - tete.Position
			local d = v.Magnitude
			if d > 0.5 then
				local face = v.Unit:Dot(regard)
				if face > 0.55 then -- dans un cône d'environ 55° autour du regard
					local s = face * 2 - d / PORTEE
					if s > score then meilleur, score = p, s end
				end
			end
		end
	end
	if not meilleur then return nil end
	-- point sur la face réellement touchée (le serveur refait ce même rayon depuis la tête)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {mine.massif}
	local v = meilleur.Position - tete.Position
	local hit = workspace:Raycast(tete.Position, v.Unit * (v.Magnitude + 1), params)
	return if hit then hit.Position else nil
end

-- Appelée par PiocheAnimation.client au moment de l'impact du geste du joueur local.
-- parfait : clic tombé dans la fenêtre de l'anneau (RythmePioche) ; le serveur le revalide
function FrappeLocale.frapper(outil: Tool, parfait: boolean?): string?
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local tete = perso and perso:FindFirstChild("Head")
	if not perso or not (racine and racine:IsA("BasePart")) or outil.Parent ~= perso then return nil end
	local piocheId = outil:GetAttribute("PiocheId")
	local couleur = outil:GetAttribute("Lueur")
	couleur = if typeof(couleur) == "Color3" then couleur else BLANC
	local palier = tonumber(joueur:GetAttribute("Force")) or 0 -- 08/12 : la Force ouvre les couches (CouchesMine.ecartForce)
	local t = os.clock()
	serie = if t - dernier > 1.2 then 1 else serie + 1
	dernier = t

	local point = pointVise(perso)
	if tete and tete:IsA("BasePart") and (not point or (point - tete.Position).Magnitude > PORTEE) then
		point = blocAPortee(perso, tete) or point -- 13/12 : rien à portée sous le viseur → bloc en face le plus proche
	end
	local origine = if point and tete and tete:IsA("BasePart") and (point - tete.Position).Magnitude <= PORTEE then tete.Position else nil
	local cible = if origine then point else nil

	-- Zone devant le joueur (comme le serveur) : mobs, et minerai le plus proche de la mine publique
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = {perso}
	local zone = racine.CFrame * CFrame.new(0, -0.5, -PORTEE_ZONE / 2)
	local mob: Model? = nil
	local minerai: BasePart?, distMin = nil, math.huge
	for _, partie in workspace:GetPartBoundsInBox(zone, Vector3.new(4, 6, PORTEE_ZONE), op) do
		local modele = partie:FindFirstAncestorOfClass("Model")
		local humain = modele and modele:FindFirstChildOfClass("Humanoid")
		if humain then
			if humain.Health > 0 and not (modele :: Model):GetAttribute("PNJ") and not Players:GetPlayerFromCharacter(modele) then
				mob = modele
			end
		elseif CollectionService:HasTag(partie, "Minerai") and not partie:GetAttribute("Proprietaire") then
			local d = (partie.Position - racine.Position).Magnitude
			if d < distMin then minerai, distMin = partie, d end
		end
	end
	local noeud = if cible and origine then mineraiVise(perso, origine, cible) else nil
	if noeud then minerai = noeud end

	local issue: string? = nil
	local caches: {BasePart} = {}
	local fendus: {Fendu} = {}
	if minerai then
		local position = minerai.Position
		if CouchesMine.ecartForce(tonumber(minerai:GetAttribute("Palier")) or 1, palier) >= 2 then
			issue = "bloque"
			fx("melange", position, SonsMinage.recette(SonsMinage.TROP_DUR))
			fx("impact", position, 0.3, TROP_DUR)
			fx("recul", 0.4)
		else
			issue = "minerai"
			fx("impact", position + Vector3.new(0, minerai.Size.Y / 2, 0), 1, couleur)
			fx("melange", position, SonsMinage.recette(if MINERAIS_METAL[minerai:GetAttribute("Type")] then SonsMinage.COUP_METAL
				else SonsMinage.COUP_PIERRE, SonsMinage.hauteurSerie(serie)))
			fx("recul", 0.9)
		end
	elseif mob then
		issue = "mob"
		local r = mob:FindFirstChild("HumanoidRootPart")
		fx("impact", if r and r:IsA("BasePart") then r.Position else racine.Position + racine.CFrame.LookVector * 3, 1, couleur)
		fx("recul", 0.7)
	else
		local mine = maMine()
		local bloc: BasePart? = nil
		if mine then
			issue, caches, bloc, fendus = creuser(mine, racine, palier, origine, cible,
				(if parfait then 1 else 0) + Force.bonusRoche(joueur:GetAttribute("Force")))
		end
		if issue == "roche" then
			-- le bloc le plus proche du viseur éclate ; les autres du trou disparaissent avec lui
			local premier, dMin = caches[1], math.huge
			local repere = cible or racine.Position
			for _, p in caches do
				local d = (p.Position - repere).Magnitude
				if d < dMin then premier, dMin = p, d end
			end
			local n = #caches
			local avant = FissuresBlocs.recus(premier)
			rafale = if avant > 0 or serie == 1 then 1 else rafale + 1 -- comme le serveur : fendu avant ou pause → on repart à 1
			-- en rafale, chaque bloc sonne un cran plus haut (forage) ; sinon petite variation au hasard
			local hauteur = if rafale >= 2 then SonsMinage.hauteurSerie(rafale) else SonsMinage.hauteurRoche()
			fx("melange", premier.Position, SonsMinage.recette(SonsMinage.couche(premier:GetAttribute("Palier")), hauteur))
			if n >= 8 then
				fx("melange", premier.Position, SonsMinage.recette(SonsMinage.GRONDEMENT, SonsMinage.hauteurSerie(serie), math.min(1.4, 0.6 + n / 30)))
				fx("impact", premier.Position, math.min(1.4, n / 12), couleur)
			end
			-- 18/12 : plus de morceaux qui volent ni de gravats pour la roche (gênaient le joueur, chargeaient l'écran) :
			-- juste le choc. Les minerais gardent leurs éclats (PiocheBraise.server).
			fx("impact", premier.Position, 1.5, couleur)
			if rafale >= 2 then fx("forage", premier.Position, rafale, couleur) end -- 13/12 : étincelles et secousse
			-- le bloc avait déjà été fendu : dernier craquement, le plus aigu, puis il cède
			if avant > 0 then
				fx("melange", premier.Position, SonsMinage.recette(SonsMinage.FISSURE, SonsMinage.hauteurFissure(avant + 1), 0.8))
			end
			fx("recul", if n >= 8 then 1.6 else 1)
		elseif issue == "fissure" then
			rafale = 0
			-- la roche se fend sans céder : choc plus aigu à chaque coup, fissures qui s'étendent, petit sursaut
			local f = fendus[1]
			local repere = cible or racine.Position
			for _, x in fendus do
				if (x.part.Position - repere).Magnitude < (f.part.Position - repere).Magnitude then f = x end
			end
			local position = if cible then cible else f.part.Position
			fx("melange", position, SonsMinage.recette(SonsMinage.FISSURE, SonsMinage.hauteurFissure(f.recus)))
			fx("impact", position, 0.5, couleur)
			-- 18/12 : plus de morceaux de roche qui volent quand elle se fend (le choc juste au-dessus suffit)
			fx("recul", 0.55 + 0.15 * f.recus)
		elseif (issue == "dur" or issue == "bloque") and bloc then
			rafale = 0
			fx("melange", bloc.Position, SonsMinage.recette(SonsMinage.TROP_DUR))
			fx("impact", bloc.Position, 0.3, if issue == "bloque" then TROP_DUR else DUR)
			fx("recul", 0.4)
		else
			-- coup dans le vide : quelques étincelles au sol devant soi
			issue = "vide"
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = personnages()
			local depart = racine.Position + racine.CFrame.LookVector * 3
			local sol = workspace:Raycast(depart + Vector3.new(0, 3, 0), Vector3.new(0, -15, 0), params)
			if sol then fx("vide", sol.Position, 0, couleur) end
		end
	end

	numero += 1
	local id = numero
	if #caches > 0 then
		enAttente[id] = cacher(caches)
	end
	if #fendus > 0 then
		for _, f in fendus do
			FissuresBlocs.predire(f.part, f.recus, f.coups, id)
		end
		fendusEnAttente[id] = fendus
	end
	if #caches > 0 or #fendus > 0 then
		paliers[id] = palier
		task.delay(DELAI_MAX, restaurer, id)
	end
	-- coup parfait : choc grave et tintement, onde dorée, à-coup plus marqué (en plus de l'effet du coup)
	if parfait and (issue == "roche" or issue == "fissure" or issue == "minerai") then
		local ici = cible or (racine.Position + racine.CFrame.LookVector * 3)
		fx("melange", ici, SonsMinage.recette(SonsMinage.PARFAIT))
		fx("impact", ici, 0.45, OR_PARFAIT) -- petite onde : l'effet du coup est déjà joué
		fx("recul", 1.5)
	end
	frappeEvent:FireServer(cible, issue, id, parfait == true)
	return issue -- PiocheAnimation : « roche » = le bloc a cédé (hitstop plus long)
end

-- Aperçu du prochain coup (ApercuCoup.client) : ce que la pioche toucherait si elle frappait maintenant,
-- avec exactement la même visée et les mêmes règles que frapper (rien n'est joué ni envoyé).
-- Renvoie l'issue (« roche », « fissure », « minerai », « dur », « bloque ») et les parties concernées, ou nil.
function FrappeLocale.apercu(outil: Tool): (string?, {BasePart})
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	local tete = perso and perso:FindFirstChild("Head")
	if not perso or not (racine and racine:IsA("BasePart")) or not (tete and tete:IsA("BasePart")) or outil.Parent ~= perso then
		return nil, {}
	end
	-- au doigt, rien n'est visé tant qu'on ne touche pas : le cadre montre seulement le minerai à toucher
	local point = if auDoigt() and not doigt then mineraiAide(perso, tete) else pointVise(perso)
	if not point or (point - tete.Position).Magnitude > PORTEE then return nil, {} end
	local origine = tete.Position
	local noeud = mineraiVise(perso, origine, point)
	if noeud then
		local ecart = CouchesMine.ecartForce(tonumber(noeud:GetAttribute("Palier")) or 1, joueur:GetAttribute("Force"))
		return if ecart >= 2 then "bloque" else "minerai", {noeud}
	end
	local mine = maMine()
	if not mine then return nil, {} end
	local issue, caches, bloc, fendus = creuser(mine, racine, tonumber(joueur:GetAttribute("Force")) or 0, origine, point,
		Force.bonusRoche(joueur:GetAttribute("Force")))
	local parties = table.clone(caches)
	for _, f in fendus do table.insert(parties, f.part) end
	if #parties == 0 and bloc then table.insert(parties, bloc) end
	return issue, parties
end

return FrappeLocale
