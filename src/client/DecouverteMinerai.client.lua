-- Découverte d'un minerai · SCRIPT CLIENT (01/12)
-- La première fois que le joueur mine un minerai, une courte animation plein écran le lui présente :
-- éclair de lumière, rayons blancs qui tournent, traits de lumière qui filent, puis le vrai minerai 3D (IconesObjets)
-- qui jaillit au centre avec « NOUVEAU MINERAI ! », son nom et sa rareté.
-- Plus le minerai est rare (PrixMinerais.rarete : 1 = Commun … 7 = Divin), plus c'est fort : plus de rayons et de
-- traits, onde de choc, étincelles, secousse, flash blanc, et rayons arc-en-ciel pour le Divin.
-- Aucune modification serveur : on compare l'attribut joueur « MineraisDecouverts » (tenu par Donnees.lua) avant /
-- après. Le premier remplissage de l'attribut (chargement du profil) ne déclenche rien.
-- Visuel seulement : rien n'est envoyé au serveur, l'écran ne bloque pas le jeu (aucun clic intercepté).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Forge = require(Partage:WaitForChild("Forge"))
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Cinematique = require(script.Parent:WaitForChild("CinematiqueMinerai"))

local joueur = Players.LocalPlayer
local creer = UI.creer

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local ENCRE = StyleGloire.ENCRE
local TITRE = Enum.Font.LuckiestGuy
local CORPS = Enum.Font.FredokaOne
local ARC_EN_CIEL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 70)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(120, 255, 120)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 210, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 110, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 90, 200))})

local gui = creer("ScreenGui", {Name = "DecouverteMinerai", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = joueur:WaitForChild("PlayerGui")})

local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function transparences(...: number): NumberSequence
	local cles = {}
	local n = select("#", ...)
	for i = 1, n do
		table.insert(cles, NumberSequenceKeypoint.new((i - 1) / (n - 1), (select(i, ...))))
	end
	return NumberSequence.new(cles)
end
local function tween(objet: Instance, duree: number, props: {[string]: any}, style: Enum.EasingStyle?, sens: Enum.EasingDirection?): Tween
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local function texte(props: {[string]: any}, max: number, epaisseur: number): TextLabel
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.Font = props.Font or TITRE
	props.TextColor3 = props.TextColor3 or BLANC
	props.TextTransparency = 1
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 8}),
		creer("UIStroke", {Thickness = epaisseur, Color = ENCRE, Transparency = 1})})
end
local function montrerTexte(l: TextLabel, duree: number)
	tween(l, duree, {TextTransparency = 0})
	local s = l:FindFirstChildOfClass("UIStroke")
	if s then
		tween(s, duree, {Transparency = 0.05})
	end
end
local function cacherTexte(l: TextLabel, duree: number)
	tween(l, duree, {TextTransparency = 1})
	local s = l:FindFirstChildOfClass("UIStroke")
	if s then
		tween(s, duree, {Transparency = 1})
	end
end

-- ================= Une animation =================
-- surCinematique : joué par-dessus la cinématique (CinematiqueMinerai) : on garde le flash et les textes, mais pas
-- le fond sombre ni le minerai au centre (c'est le personnage qui le lève dans la scène).
local function popup(id: string, surCinematique: boolean?)
	local def = Forge.MINERAIS[id]
	local nom = if def and def.nom then tostring(def.nom) else id
	local nomRarete, rang, couleur = PrixMinerais.rarete(id)
	local divin = rang >= 7
	-- durée pendant laquelle le minerai reste à l'écran
	local tenue = if surCinematique then Cinematique.DUREE - Cinematique.T_CLIMAX + 0.5 else 1.4 + rang * 0.28

	local racine = creer("Frame", {Name = "Decouverte", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NOIR, BackgroundTransparency = 1,
		Active = false, ZIndex = 1, Parent = gui})
	-- scène carrée centrée (les positions y restent rondes quel que soit l'écran)
	local scene = creer("Frame", {Name = "Scene", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromScale(0.9, 0.9), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 2,
		Visible = not surCinematique, Parent = racine})

	-- fond qui s'assombrit un peu (plus pour les raretés hautes), vignette teintée
	if not surCinematique then
		tween(racine, 0.25, {BackgroundTransparency = math.clamp(0.82 - rang * 0.05, 0.45, 0.8)})
	end
	local vignette = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = couleur, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1,
		Parent = racine}, {creer("UIGradient", {Rotation = 90, Transparency = transparences(0.2, 1, 1, 0.2)})})
	tween(vignette, 0.3, {BackgroundTransparency = math.clamp(0.75 - rang * 0.06, 0.3, 0.7)})

	-- flash d'apparition : teinté, puis blanc plein écran pour Mythique / Divin
	local flash = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = if rang >= 6 then BLANC else couleur:Lerp(BLANC, 0.5),
		BackgroundTransparency = if rang >= 6 then 0 elseif rang >= 3 then 0.45 else 0.75, BorderSizePixel = 0, ZIndex = 20, Parent = racine})
	if surCinematique then
		flash.BackgroundTransparency = 0.6 -- sur la cinématique : flash court et léger, l'image reste lisible
	end
	tween(flash, if surCinematique then 0.2 else 0.35 + rang * 0.05, {BackgroundTransparency = 1})

	-- halo derrière le minerai
	local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 0),
		BackgroundColor3 = couleur:Lerp(BLANC, 0.25), BorderSizePixel = 0, ZIndex = 3, Parent = scene},
		{coin(0.5), creer("UIGradient", {Transparency = transparences(1, 0.2, 1)})})
	tween(halo, 0.5, {Size = UDim2.fromScale(0.42 + rang * 0.03, 0.42 + rang * 0.03)}, Enum.EasingStyle.Back)

	-- rayons blancs qui tournent (une deuxième roue colorée en sens inverse dès Épique)
	local roues: {Frame} = {}
	local function roue(n: number, couleurRayon: Color3, z: number, sens: number, epaisseur: number)
		local r = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.2),
			BackgroundTransparency = 1, ZIndex = z, Parent = scene})
		for k = 0, n - 1 do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(epaisseur, 1),
				Rotation = k * 180 / n + (k % 2) * 4, BackgroundColor3 = if divin then BLANC else couleurRayon, BackgroundTransparency = 0.1,
				BorderSizePixel = 0, ZIndex = z, Parent = r}, {creer("UIGradient", {Rotation = 90, Color = if divin then ARC_EN_CIEL else nil,
				Transparency = transparences(1, 0.55, 0.05, 0.55, 1)})})
		end
		tween(r, 0.45, {Size = UDim2.fromScale(1.05 + rang * 0.06, 1.05 + rang * 0.06)}, Enum.EasingStyle.Back)
		tween(r, tenue + 1, {Rotation = sens * (30 + rang * 14)}, Enum.EasingStyle.Linear)
		table.insert(roues, r)
	end
	roue(3 + rang, BLANC, 2, 1, 0.035 + rang * 0.003)
	if rang >= 4 then
		roue(2 + rang, couleur:Lerp(BLANC, 0.3), 2, -1, 0.05)
	end

	-- traits de lumière qui filent du centre vers les bords, pendant toute l'animation
	local actif = true
	task.spawn(function()
		local cadence = 0.11 - rang * 0.011
		while actif do
			for _ = 1, 1 + rang // 3 do
				local a = math.random() * math.pi * 2
				local d0 = 0.12 + math.random() * 0.06
				local long = 0.08 + math.random() * 0.06 + rang * 0.01
				local trait = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * d0, 0.5 + math.sin(a) * d0),
					Size = UDim2.fromScale(long, 0.006 + math.random() * 0.004), Rotation = math.deg(a),
					BackgroundColor3 = if math.random() < 0.6 then BLANC else couleur:Lerp(BLANC, 0.4), BackgroundTransparency = 0.05, BorderSizePixel = 0,
					ZIndex = 4, Parent = scene}, {coin(0.5), creer("UIGradient", {Transparency = transparences(1, 0, 0.6)})})
				local d1 = 0.55 + math.random() * 0.25
				local duree = 0.45 + math.random() * 0.25
				tween(trait, duree, {Position = UDim2.fromScale(0.5 + math.cos(a) * d1, 0.5 + math.sin(a) * d1), BackgroundTransparency = 1,
					Size = UDim2.fromScale(long * 1.6, 0.003)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(trait, duree + 0.05)
			end
			task.wait(math.max(cadence, 0.03))
		end
	end)

	-- ondes de choc (Épique : une, Mythique / Divin : deux)
	local function onde(retard: number)
		task.delay(retard, function()
			local o = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.15, 0.15),
				BackgroundTransparency = 1, ZIndex = 5, Parent = scene}, {coin(0.5)})
			local s = creer("UIStroke", {Color = couleur:Lerp(BLANC, 0.4), Thickness = 10, Parent = o})
			tween(o, 0.7, {Size = UDim2.fromScale(1.3, 1.3)}, Enum.EasingStyle.Quart)
			tween(s, 0.7, {Transparency = 1, Thickness = 1}, Enum.EasingStyle.Quart)
			Debris:AddItem(o, 0.75)
		end)
	end
	if rang >= 4 then onde(0.15) end
	if rang >= 6 then onde(0.4) end

	-- le minerai 3D jaillit
	local socle = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.36 + rang * 0.02, 0.36 + rang * 0.02),
		BackgroundTransparency = 1, ZIndex = 6, Parent = scene})
	local echelle = creer("UIScale", {Scale = 0.05, Parent = socle})
	local vp = Icones.minerai(id, socle, {vitesse = 1.4 + rang * 0.15, marge = 0.85, hauteur = 0.25})
	vp.ZIndex = 6
	socle.Rotation = -25
	tween(echelle, 0.42, {Scale = 1}, Enum.EasingStyle.Back)
	tween(socle, 0.5, {Rotation = 0}, Enum.EasingStyle.Back)
	-- léger flottement pendant la tenue
	task.delay(0.5, function()
		if socle.Parent then
			TweenService:Create(socle, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{Position = UDim2.fromScale(0.5, 0.47)}):Play()
		end
	end)

	-- étincelles autour (Légendaire et plus)
	if rang >= 5 then
		for k = 1, rang * 2 do
			task.delay(0.2 + k * 0.08, function()
				if not scene.Parent then return end
				local a = math.random() * math.pi * 2
				local d = 0.18 + math.random() * 0.17
				local e = IconesCarnet.etincelle(scene, UDim2.fromScale(0.5 + math.cos(a) * d, 0.5 + math.sin(a) * d), 0.01, 7,
					if divin then ARC_EN_CIEL.Keypoints[math.random(1, 6)].Value else couleur:Lerp(BLANC, 0.6))
				local taille = 0.05 + math.random() * 0.05
				tween(e, 0.3, {Size = UDim2.fromScale(taille, taille), Rotation = 45}, Enum.EasingStyle.Back)
				task.delay(0.45, function()
					tween(e, 0.3, {Size = UDim2.fromScale(0, 0), Rotation = 90})
				end)
				Debris:AddItem(e, 0.8)
			end)
		end
	end

	-- secousse de la scène (Légendaire et plus)
	if rang >= 5 then
		task.spawn(function()
			local force = 0.004 * (rang - 3)
			for k = 1, 10 do
				if not scene.Parent then return end
				local f = force * (1 - k / 11)
				scene.Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * f * 2, 0.44 + (math.random() - 0.5) * f * 2)
				task.wait(0.03)
			end
			scene.Position = UDim2.fromScale(0.5, 0.44)
		end)
	end

	-- textes : « NOUVEAU MINERAI ! », le nom, la rareté
	local entete = texte({Text = "NOUVEAU MINERAI !", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.14), Size = UDim2.fromScale(0.7, 0.07),
		ZIndex = 8, Parent = racine}, 46, 3)
	StyleGloire.biseau(entete)
	local titre = texte({Text = string.upper(nom), TextColor3 = couleur:Lerp(BLANC, 0.15), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.79),
		Size = UDim2.fromScale(0.7, 0.1), ZIndex = 8, Parent = racine}, 72, 4)
	if divin then
		creer("UIGradient", {Color = ARC_EN_CIEL, Parent = titre})
	end
	local badge = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.875), Size = UDim2.fromScale(0.2, 0.05),
		BackgroundColor3 = couleur, BackgroundTransparency = 1, ZIndex = 8, Parent = racine},
		{coin(0.4), creer("UISizeConstraint", {MinSize = Vector2.new(150, 30), MaxSize = Vector2.new(280, 46)}),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(150, 150, 150))})})
	local badgeTrait = creer("UIStroke", {Color = ENCRE, Thickness = 2.5, Transparency = 1, Parent = badge})
	local texteBadge = texte({Text = string.upper(nomRarete), Font = TITRE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromScale(0.88, 0.74), ZIndex = 9, Parent = badge}, 28, 2)
	local echelleTitre = creer("UIScale", {Scale = 1.8, Parent = titre})
	local echelleEntete = creer("UIScale", {Scale = 0.6, Parent = entete})

	task.delay(0.12, function()
		montrerTexte(entete, 0.25)
		tween(echelleEntete, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
	end)
	task.delay(0.32, function()
		montrerTexte(titre, 0.2)
		tween(echelleTitre, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
	end)
	task.delay(0.48, function()
		tween(badge, 0.2, {BackgroundTransparency = 0})
		tween(badgeTrait, 0.2, {Transparency = 0})
		montrerTexte(texteBadge, 0.2)
		UI.pop(badge, 0.6)
	end)

	-- sons : ping (plus grave pour les raretés hautes), choc métallique dès Épique
	UI.jouer("succes", 1.15 - rang * 0.06)
	if rang >= 4 then
		task.delay(0.15, function()
			UI.jouer("metal", 0.8)
		end)
	end

	-- sortie : le minerai rétrécit, tout s'efface
	task.wait(tenue)
	actif = false
	local sortie = 0.35
	tween(echelle, sortie, {Scale = 0}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	tween(vp, sortie, {ImageTransparency = 1})
	tween(halo, sortie, {Size = UDim2.fromScale(0, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, r in roues do
		tween(r, sortie, {Size = UDim2.fromScale(0, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	for _, l in {entete, titre, texteBadge} do
		cacherTexte(l, sortie)
	end
	tween(badge, sortie, {BackgroundTransparency = 1})
	tween(badgeTrait, sortie, {Transparency = 1})
	tween(racine, sortie, {BackgroundTransparency = 1})
	tween(vignette, sortie, {BackgroundTransparency = 1})
	task.wait(sortie + 0.05)
	racine:Destroy()
end

-- Les 3 minerais les plus rares (Mythique, Divin) : cinématique, qui affiche elle-même le grand titre final
local function jouer(id: string)
	local _, rang, couleur = PrixMinerais.rarete(id)
	if rang < 6 then
		popup(id)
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
