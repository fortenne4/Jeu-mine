--!strict
-- Offres collectives · MODULE SERVEUR (05/12, phase 1 du plan de monétisation)
-- Un joueur paie, tout le serveur (ou son groupe) en profite, et l'acheteur est annoncé à tous :
-- * « serveur » (Bénédiction du roi, Fête royale) : ventes multipliées pour tous (Boosts.benir) ; la Fête ajoute des
--   feux d'artifice au-dessus du village (client) et une statue dorée de l'acheteur sur la place pendant 30 min ;
-- * « pluie » (Pluie d'or) : pendant 60 s, des pièces tombent autour de CHAQUE joueur (vagues générées ici, dessinées par
--   le client, ramassage revérifié ici : distance, durée, une seule fois) ; chacun gagne selon son palier ;
-- * « groupe » (Butin du groupe) : +50 % de minerais pour l'expédition (Grottes.server « ButinGroupe ») ;
-- * « cor » (Cor de guerre) : +25 % sur le pot du boss du village (BossVillage.server « CorDeGuerre »).
-- Remote « Collectif » (RemoteEvent) — serveur → client : {genre = "annonce", id, cle, offre, par, parId, detail, fete} ·
--   {genre = "pluie", vague = {{id, x, y, z}…}, valeur} · {genre = "pluieFin", total} · {genre = "merci", n} ;
--   client → serveur : {action = "merci", id} · {action = "ramasser", id}.
-- Appelé par Robux.server.lua (verifier avant d'ouvrir l'achat, accorder au reçu). Client : OffresCollectives.client.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Offres = require(Partage:WaitForChild("OffresRobux"))
local Pioches = require(Partage:WaitForChild("Pioches"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Boosts = require(script.Parent:WaitForChild("Boosts"))

local Collectif = {}

local GENRES = {serveur = true, pluie = true, groupe = true, cor = true}
local STATUE_POSITION = Vector3.new(-17, 0, 17) -- bord sud-ouest de la place centrale, tournée vers la fontaine
local DISTANCE_RAMASSAGE = 12 -- studs (à plat) entre le joueur et la pièce, côté serveur
local DUREE_PIECE = 30 -- secondes pendant lesquelles une pièce tombée peut être ramassée

local remote = Instance.new("RemoteEvent")
remote.Name = "Collectif"
remote.Parent = ReplicatedStorage

local rng = Random.new()

local function compteur(joueur: Player): IntValue?
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v else nil
end

local function equipee(joueur: Player): string?
	local e = joueur:GetAttribute("Pioche")
	return if type(e) == "string" then e else nil
end

local function bindable(nom: string): BindableFunction?
	local f = ServerStorage:FindFirstChild(nom)
	return if f and f:IsA("BindableFunction") then f else nil
end

function Collectif.gere(genre: string): boolean
	return GENRES[genre] == true
end

-- ===== Annonces et remerciements =====
local annonces: {[number]: {acheteur: Player, merci: {[Player]: boolean}, n: number}} = {}
local prochaineAnnonce = 0

local function annoncer(acheteur: Player, def: Offres.Produit, detail: string, fete: boolean?)
	prochaineAnnonce += 1
	annonces[prochaineAnnonce] = {acheteur = acheteur, merci = {}, n = 0}
	remote:FireAllClients({genre = "annonce", id = prochaineAnnonce, cle = def.cle, offre = def.nom, par = acheteur.DisplayName,
		parId = acheteur.UserId, detail = detail, fete = fete == true})
	-- on oublie l'annonce au bout de 2 minutes (plus de remerciements possibles)
	local id = prochaineAnnonce
	task.delay(120, function()
		annonces[id] = nil
	end)
end

-- ===== Statue dorée de la Fête royale =====
local statue: Model? = nil

local function dorer(modele: Model)
	for _, o in modele:GetDescendants() do
		if o:IsA("BasePart") then
			o.Anchored = true
			o.CanCollide = false
			o.CanTouch = false
			o.CanQuery = false
			o.Massless = true
			o.Material = Enum.Material.Metal
			o.Color = Color3.fromRGB(255, 196, 64)
			o.Reflectance = 0.25
			if o:IsA("MeshPart") then
				pcall(function() (o :: any).TextureID = "" end)
			end
		elseif o:IsA("SpecialMesh") then
			o.TextureId = ""
		elseif o:IsA("Script") or o:IsA("LocalScript") or o:IsA("ModuleScript") or o:IsA("Decal") or o:IsA("Texture")
			or o:IsA("SurfaceAppearance") or o:IsA("Clothing") or o:IsA("ShirtGraphic") or o:IsA("BodyColors")
			or o:IsA("Sound") or o:IsA("ParticleEmitter") or o:IsA("Light") or o:IsA("Tool") or o:IsA("ForceField") then
			o:Destroy()
		end
	end
end

local function sol(x: number, z: number): number
	local filtre = RaycastParams.new()
	local exclus = {}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(exclus, j.Character) end
	end
	filtre.FilterDescendantsInstances = exclus
	filtre.FilterType = Enum.RaycastFilterType.Exclude
	local r = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -240, 0), filtre)
	return if r then r.Position.Y else 0
end

local function eriger(acheteur: Player, duree: number)
	local perso = acheteur.Character
	if not perso then return end
	if statue then statue:Destroy() end
	local archivable = perso.Archivable
	perso.Archivable = true
	local ok, copie = pcall(perso.Clone, perso)
	perso.Archivable = archivable
	if not ok or not copie then return end
	local m = copie :: Model
	m.Name = "StatueFeteRoyale"
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.PlatformStand = true
	end
	dorer(m)
	local y = sol(STATUE_POSITION.X, STATUE_POSITION.Z)
	-- socle de pierre cerclé d'or, plaque « Offert par … »
	local socle = Instance.new("Part")
	socle.Name = "Socle"
	socle.Anchored = true
	socle.Size = Vector3.new(6, 2.4, 6)
	socle.Material = Enum.Material.Slate
	socle.Color = Color3.fromRGB(92, 88, 84)
	socle.CFrame = CFrame.lookAt(Vector3.new(STATUE_POSITION.X, y + 1.2, STATUE_POSITION.Z), Vector3.new(0, y + 1.2, 0))
	local liseret = Instance.new("Part")
	liseret.Name = "Liseret"
	liseret.Anchored = true
	liseret.CanCollide = false
	liseret.Size = Vector3.new(6.3, 0.3, 6.3)
	liseret.Material = Enum.Material.Metal
	liseret.Color = Color3.fromRGB(255, 196, 64)
	liseret.CFrame = socle.CFrame * CFrame.new(0, 1.05, 0)
	local panneau = Instance.new("SurfaceGui")
	panneau.Face = Enum.NormalId.Front
	panneau.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	panneau.PixelsPerStud = 40
	panneau.LightInfluence = 0
	panneau.Parent = socle
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.TextScaled = true
	texte.Font = Enum.Font.LuckiestGuy
	texte.TextColor3 = Color3.fromRGB(255, 214, 110)
	texte.TextStrokeTransparency = 0.2
	texte.Text = "FÊTE ROYALE\n" .. acheteur.DisplayName
	texte.Parent = panneau
	-- la copie du personnage, debout sur le socle, tournée vers le centre de la place
	local racine = m:FindFirstChild("HumanoidRootPart")
	if racine and racine:IsA("BasePart") then
		m.PrimaryPart = racine
		local hanches = if hum then hum.HipHeight + racine.Size.Y / 2 else 3
		m:PivotTo(CFrame.lookAt(Vector3.new(STATUE_POSITION.X, y + 2.4 + hanches, STATUE_POSITION.Z), Vector3.new(0, y + 2.4 + hanches, 0)))
	end
	-- le socle n'entre dans le modèle qu'une fois la statue posée (PivotTo déplacerait tout)
	socle.Parent = m
	liseret.Parent = m
	m.Parent = workspace
	statue = m
	task.delay(duree, function()
		if statue == m then
			m:Destroy()
			statue = nil
		end
	end)
end

-- ===== Pluie d'or =====
type Piece = {pos: Vector3, fin: number, valeur: number}
local pieces: {[Player]: {[number]: Piece}} = {}
local gagne: {[Player]: number} = {}
local pluieFin = 0
local pluieEnCours = false
local prochainePiece = 0

local function vague(j: Player)
	local racine = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
	local p = Donnees.profil(j)
	if not (racine and racine:IsA("BasePart") and p and j:GetAttribute("DonneesChargees")) then return end
	local total = Offres.PLUIE_VAGUES * Offres.PLUIE_PAR_VAGUE
	local valeur = math.max(1, math.floor(Pioches.gainsMinutes(p.pioches, equipee(j), Offres.PLUIE_MINUTES) / total))
	local liste = {}
	local mes = pieces[j] or {}
	pieces[j] = mes
	for _ = 1, Offres.PLUIE_PAR_VAGUE do
		prochainePiece += 1
		local a = rng:NextNumber() * math.pi * 2
		local r = rng:NextNumber(5, 24)
		local pos = racine.Position + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		mes[prochainePiece] = {pos = pos, fin = os.clock() + DUREE_PIECE, valeur = valeur}
		table.insert(liste, {prochainePiece, math.floor(pos.X * 10) / 10, math.floor(pos.Y * 10) / 10, math.floor(pos.Z * 10) / 10})
	end
	remote:FireClient(j, {genre = "pluie", vague = liste, valeur = valeur})
end

local function lancerPluie(secondes: number)
	pluieFin = math.max(pluieFin, os.clock()) + secondes
	if pluieEnCours then return end
	pluieEnCours = true
	task.spawn(function()
		local pas = 60 / Offres.PLUIE_VAGUES
		while os.clock() < pluieFin do
			for _, j in Players:GetPlayers() do
				task.spawn(vague, j)
			end
			task.wait(pas)
		end
		pluieEnCours = false
		task.wait(DUREE_PIECE)
		if pluieEnCours then return end -- une autre pluie a commencé entre-temps : elle fera le bilan
		local mesure = ServerStorage:FindFirstChild("Mesure") -- flux de pièces « Gameplay » (Mesures.server)
		for j, n in gagne do
			if j.Parent then
				remote:FireClient(j, {genre = "pluieFin", total = n})
				if mesure and mesure:IsA("BindableEvent") then mesure:Fire("piecesJeu", j, {n = n, objet = "Pluie d'or"}) end
			end
		end
		table.clear(gagne)
		table.clear(pieces)
	end)
end

local function ramasser(j: Player, id: any)
	local mes = pieces[j]
	local piece = mes and type(id) == "number" and mes[id]
	if not piece then return end
	if os.clock() > piece.fin then
		mes[id] = nil
		return
	end
	local racine = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
	if not (racine and racine:IsA("BasePart")) then return end
	local ecart = racine.Position - piece.pos
	if Vector2.new(ecart.X, ecart.Z).Magnitude > DISTANCE_RAMASSAGE or math.abs(ecart.Y) > 30 then return end
	local v = compteur(j)
	if not v then return end
	mes[id] = nil
	v.Value += piece.valeur
	gagne[j] = (gagne[j] or 0) + piece.valeur
end

-- ===== Remote client → serveur =====
local derniersMerci: {[Player]: number} = {}
remote.OnServerEvent:Connect(function(j: Player, demande: any)
	if type(demande) ~= "table" then return end
	if demande.action == "ramasser" then
		ramasser(j, demande.id)
	elseif demande.action == "merci" then
		local t = os.clock()
		if t - (derniersMerci[j] or 0) < 0.5 then return end
		derniersMerci[j] = t
		local a = type(demande.id) == "number" and annonces[demande.id]
		if not a or a.acheteur == j or a.merci[j] or not a.acheteur.Parent then return end
		a.merci[j] = true
		a.n += 1
		remote:FireClient(a.acheteur, {genre = "merci", n = a.n, par = j.DisplayName})
	end
end)

Players.PlayerRemoving:Connect(function(j)
	pieces[j] = nil
	gagne[j] = nil
	derniersMerci[j] = nil
end)

-- ===== Appels de Robux.server =====
-- Avant d'ouvrir la fenêtre d'achat : l'offre est-elle possible maintenant ? (message d'erreur sinon)
function Collectif.verifier(joueur: Player, def: Offres.Produit): (boolean, string?)
	if def.genre == "groupe" then
		local f = bindable("ButinGroupe")
		if not (f and f:Invoke(joueur, "verifier")) then
			return false, if joueur:GetAttribute("ButinGroupe") then "Le butin du groupe est déjà actif" else "Seulement pendant une expédition"
		end
	elseif def.genre == "cor" then
		local f = bindable("CorDeGuerre")
		if not (f and f:Invoke(joueur, "verifier")) then
			return false, "Le cor se sonne pendant un combat de boss, ou juste avant"
		end
	end
	return true, nil
end

-- Donne l'offre ; renvoie le message pour l'acheteur, ou nil si c'est devenu impossible (Robux.server compense)
function Collectif.accorder(joueur: Player, def: Offres.Produit): string?
	if def.genre == "serveur" then
		local mult = def.mult or 1.5
		local s = def.s or 900
		Boosts.benir(mult, s, joueur.DisplayName)
		local detail = string.format("Ventes ×%s pour tout le serveur pendant %d min", string.gsub(tostring(mult), "%.", ","), s // 60)
		if def.fete then
			pcall(eriger, joueur, Offres.STATUE_FETE)
		end
		annoncer(joueur, def, detail, def.fete)
		return if def.fete then "Fête royale lancée : merci pour tout le serveur !" else "Bénédiction du roi lancée pour tout le serveur !"
	elseif def.genre == "pluie" then
		lancerPluie(def.s or 60)
		annoncer(joueur, def, "Des pièces tombent autour de chaque mineur : ramasse-les !")
		return "Pluie d'or lancée pour tout le serveur !"
	elseif def.genre == "groupe" then
		local f = bindable("ButinGroupe")
		local ok, membres = false, nil
		if f then ok, membres = f:Invoke(joueur) end
		if not ok then return nil end
		annoncer(joueur, def, string.format("+50 %% de minerais pour son expédition (%d mineurs)", #(membres or {})))
		return "Butin +50 % pour tout ton groupe !"
	elseif def.genre == "cor" then
		local f = bindable("CorDeGuerre")
		local ok, bonus = false, nil
		if f then ok, bonus = f:Invoke(joueur) end
		if not ok then return nil end
		annoncer(joueur, def, string.format("Butin du boss +%d %% pour toute l'arène", bonus or Offres.BONUS_COR))
		return "Le cor de guerre résonne : butin du boss augmenté !"
	end
	return nil
end

return Collectif
