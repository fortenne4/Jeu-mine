--!strict
-- Célébration d'une pioche achetée chez Liesel · MODULE CLIENT (10/12, refaite le 14/12 : « Évolution », maquette choisie)
-- Plein écran : l'ANCIENNE pioche 3D tourne de plus en plus vite, une vague de lumière la remonte du manche à la tête et
-- la change bloc par bloc en la NOUVELLE (petits cubes à sa couleur) ; puis « NOUVELLE PIOCHE ! », le nom à la couleur de
-- la rareté et la Force par coup avant → après. Ni flash blanc ni rayons. Se ferme toute seule, au clic / toucher ou à
-- n'importe quelle touche de FERMETURE. Purement visuel : l'achat a déjà été validé par le serveur (Boutique.server).
-- Les pioches ne bougent pas : c'est la caméra de la vue 3D qui tourne autour (seuls les blocs de la vague changent à
-- chaque image), donc léger même sur téléphone.
-- CelebrationPioche.jouer(idPioche, idAvant, surFin?)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local PiochesVoxels = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("PiochesVoxels"))
local Force = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Force"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))

local creer, texte = UI.creer, UI.texte
local T = UI.T
local T_REVEAL = 1.55 -- la nouvelle pioche est complète : textes et son
local DUREE = 4.6
local MIN_AVANT_FERMER = 0.8
local FERMETURE = {[Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true,
	[Enum.KeyCode.ButtonB] = true} :: {[Enum.KeyCode]: boolean}
local ENCRE = Color3.fromRGB(27, 15, 10)
local PENCHE = CFrame.Angles(-0.32, 0, 0) -- tête penchée vers la droite de l'écran
local DISTANCE = 19 -- caméra ↔ pioche (5,3 studs de haut, champ de 30°)
local BAS, HAUT, BANDE = -3, 3, 0.45 -- trajet de la vague (le long du manche) et son épaisseur
local NB_ECLATS = 40
-- « Magie douce » (14/12) : un seul son calé sur l'animation (nappe qui gonfle avec la vague, harpe à T_REVEAL), créé par
-- outils/sons_pioche/sons.py et importé dans le groupe du jeu. Changer la durée de l'animation = refaire le son.
local VOLUME_SON = 0.3
local modeleSon = creer("Sound", {Name = "UI_EvolutionPioche", SoundId = "rbxassetid://135014174909074", Volume = VOLUME_SON, Parent = SoundService})

local CelebrationPioche = {}

local function multTexte(n: number): string
	local r = math.floor(n * 10 + 0.5) / 10
	local t = if r == math.floor(r) then tostring(math.floor(r)) else string.format("%.1f", r)
	return (t:gsub("%.", ","))
end

-- avancement 0 → 1 de l'instant « a » pendant « d » secondes
local function part(t: number, a: number, d: number): number
	return math.clamp((t - a) / d, 0, 1)
end
local function doux(k: number): number
	return k * k * (3 - 2 * k)
end
local function sortie(k: number): number
	return 1 - (1 - k) ^ 3
end
local function vague(t: number): number
	return BAS + (HAUT - BAS) * doux(part(t, 0.45, 1))
end

type Bloc = {p: BasePart, y: number, taille: Vector3, couleur: Color3, transparence: number}

-- Blocs d'une pioche, du bas du manche à la tête
local function blocs(modele: Model): {Bloc}
	local l: {Bloc} = {}
	for _, p in modele:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(l, {p = p, y = p.Position.Y, taille = p.Size, couleur = p.Color, transparence = p.Transparency})
			p.CFrame = PENCHE * p.CFrame
		end
	end
	table.sort(l, function(a, b) return a.y < b.y end)
	return l
end

local gui: ScreenGui? = nil
local enCours: (() -> ())? = nil

function CelebrationPioche.jouer(idPioche: string, idAvant: string?, surFin: (() -> ())?)
	local def = Pioches.get(idPioche)
	if not def then
		if surFin then surFin() end
		return
	end
	if enCours then
		enCours()
	end
	if not gui then
		gui = creer("ScreenGui", {Name = "CelebrationPioche", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 35,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui")})
	end
	local couleur = Pioches.RARETES[def.rarete] or T.Or
	local avant, apres = Force.multPioche(idAvant), Force.multPioche(def.id)

	local voile = creer("TextButton", {Name = "Voile", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(52, 35, 30), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui})

	-- ===== Vue 3D : les deux pioches au même endroit, et les cubes de lumière =====
	local vue = creer("ViewportFrame", {Name = "Vue", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2,
		Ambient = Color3.fromRGB(150, 142, 150), LightColor = Color3.fromRGB(255, 244, 226), Parent = voile})
	local camera = creer("Camera", {FieldOfView = 30, Parent = vue})
	vue.CurrentCamera = camera
	local ancien = if idAvant and idAvant ~= def.id then PiochesVoxels.construire(idAvant) else nil
	local nouveau = PiochesVoxels.construire(def.id)
	local blocsAncien: {Bloc} = if ancien then blocs(ancien) else {}
	local blocsNouveau: {Bloc} = if nouveau then blocs(nouveau) else {}
	for _, b in blocsNouveau do
		b.p.Transparency = 1
	end
	if ancien then ancien.Parent = vue end
	if nouveau then nouveau.Parent = vue end
	type Eclat = {p: BasePart, t0: number, angle: number, y: number, taille: number}
	local eclats: {Eclat} = {}
	for _ = 1, NB_ECLATS do
		local t0 = 0.5 + math.random() * 0.9
		local p = creer("Part", {Name = "Eclat", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Color = def.lueur, Material = Enum.Material.Neon, Transparency = 1, Size = Vector3.one * 0.1, Parent = vue})
		table.insert(eclats, {p = p, t0 = t0, angle = math.random() * math.pi * 2, y = vague(t0), taille = 0.12 + math.random() * 0.12})
	end

	-- ===== Textes (cachés jusqu'à la nouvelle pioche) =====
	local function ligne(txt: string, police: Enum.Font, c: Color3, y: number, h: number, maxi: number, contour: number): TextLabel
		local l = texte({Text = txt, Font = police, TextColor3 = c, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromScale(0.94, h), Visible = false, ZIndex = 6, Parent = voile}, maxi)
		creer("UIStroke", {Thickness = contour, Color = ENCRE, Parent = l})
		return l
	end
	local titre = ligne("NOUVELLE PIOCHE !", Enum.Font.LuckiestGuy, Color3.fromRGB(255, 215, 106), 0.1, 0.09, 60, 4)
	local nom = ligne(def.nom, Enum.Font.LuckiestGuy, couleur, 0.76, 0.12, 90, 5)
	-- Force : petite étiquette sombre arrondie, « Force ×ancienne → ×nouvelle », la nouvelle en vert (comme la maquette).
	-- Trois textes côte à côte : seul le mot « Force » passe par la traduction, et l'étiquette épouse leur largeur.
	local hauteurEcran = if gui and gui.AbsoluteSize.Y > 0 then gui.AbsoluteSize.Y else 720
	local tailleForce = math.clamp(math.floor(hauteurEcran * 0.042 + 0.5), 16, 44)
	local force = creer("Frame", {Name = "Force", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.87),
		Size = UDim2.fromOffset(0, math.floor(tailleForce * 1.8)), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = ENCRE,
		BorderSizePixel = 0, Visible = false, ZIndex = 6, Parent = voile}, {UI.coin(0.5),
		creer("UIPadding", {PaddingLeft = UDim.new(0, tailleForce), PaddingRight = UDim.new(0, tailleForce)}),
		creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, math.floor(tailleForce * 0.3))})})
	local function morceau(txt: string, c: Color3, ordre: number): TextLabel
		return creer("TextLabel", {Text = txt, Font = Enum.Font.FredokaOne, TextSize = tailleForce, TextColor3 = c, LayoutOrder = ordre,
			BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), ZIndex = 7, Parent = force})
	end
	morceau("Force", Color3.fromRGB(246, 233, 214), 1)
	morceau("×" .. multTexte(avant) .. " →", Color3.fromRGB(246, 233, 214), 2)
	local nouvelle = morceau("×" .. multTexte(avant), Color3.fromRGB(140, 224, 106), 3) -- monte jusqu'à la nouvelle Force
	local suite = ligne("Touche pour continuer", Enum.Font.FredokaOne, T.Parchemin, 0.95, 0.04, 24, 2)

	local fini = false
	local function montrer(l: GuiObject, delai: number)
		task.delay(delai, function()
			if fini then return end
			l.Visible = true
			local e = UI.echelle(l)
			e.Scale = 0.5
			TweenService:Create(e, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		end)
	end

	-- ===== Déroulement =====
	local iAncien, iNouveau = 1, 1 -- premiers blocs que la vague n'a pas encore quittés
	local revele = false
	local debut = os.clock() -- après la construction : elle ne mange pas le début de l'animation
	local function teinter(b: Bloc, s: number)
		local e = math.clamp(1 - math.abs(b.y - s) / BANDE, 0, 1)
		b.p.Color = b.couleur:Lerp(def.lueur, e)
		b.p.Size = b.taille * (1 + e * 0.25)
	end
	local function poser(b: Bloc)
		b.p.Color, b.p.Size, b.p.Transparency = b.couleur, b.taille, b.transparence
	end
	local function image()
		local t = os.clock() - debut
		-- caméra : trois tours (accélère, puis freine sur la nouvelle), puis un léger balancement
		local tour = (part(t, 0.1, 0.95) ^ 3 + sortie(part(t, 1.05, 0.6))) * 3 * math.pi + 0.35 * math.sin((t - T_REVEAL) * 1.5)
		local gros = (0.35 + 0.65 * sortie(part(t, 0, 0.25))) * (1 + math.sin(part(t, T_REVEAL, 0.35) * math.pi) * 0.14)
		local centre = Vector3.new(0, -0.45 - math.sin(part(t, 0, T_REVEAL) * math.pi) * 0.4, 0)
		local dir = CFrame.Angles(0, -tour, 0) * Vector3.new(0.98, 0.2, 0)
		camera.CFrame = CFrame.lookAt(centre + dir * (DISTANCE / gros), centre)
		vue.LightDirection = camera.CFrame:VectorToWorldSpace(Vector3.new(0.5, -0.8, -0.9))

		if t < T_REVEAL then
			local s = vague(t)
			while blocsAncien[iAncien] and blocsAncien[iAncien].y < s do
				blocsAncien[iAncien].p.Transparency = 1
				iAncien += 1
			end
			for i = iAncien, #blocsAncien do
				if blocsAncien[i].y > s + BANDE then break end
				teinter(blocsAncien[i], s)
			end
			while blocsNouveau[iNouveau] and blocsNouveau[iNouveau].y < s - BANDE do
				poser(blocsNouveau[iNouveau])
				iNouveau += 1
			end
			for i = iNouveau, #blocsNouveau do
				local b = blocsNouveau[i]
				if b.y >= s then break end
				b.p.Transparency = b.transparence
				teinter(b, s)
			end
		elseif not revele then
			revele = true
			if ancien then ancien:Destroy() end
			for i = iNouveau, #blocsNouveau do
				poser(blocsNouveau[i])
			end
			montrer(titre, 0)
			montrer(nom, 0.1)
			montrer(force, 0.3)
			montrer(suite, 1)
		end

		if revele then
			local txt = "×" .. multTexte(avant + (apres - avant) * sortie(part(t, T_REVEAL + 0.5, 0.5)))
			if nouvelle.Text ~= txt then nouvelle.Text = txt end
		end

		for _, e in eclats do
			local a = t - e.t0
			if a >= 0 and a <= 0.6 then
				local r = 0.5 + a * 4.2
				e.p.Transparency = 0
				e.p.Size = Vector3.one * e.taille * (1 - a / 0.6 * 0.95)
				e.p.CFrame = PENCHE * CFrame.new(math.cos(e.angle) * r, e.y + a * 0.8 - a * a * 3, math.sin(e.angle) * r)
			elseif a > 0.6 and e.p.Transparency == 0 then
				e.p.Transparency = 1
			end
		end
	end

	local son = modeleSon:Clone()
	son.Parent = SoundService
	local connexions: {RBXScriptConnection} = {}
	local function fermer()
		if fini then return end
		fini = true
		enCours = nil
		for _, c in connexions do c:Disconnect() end
		local info = TweenInfo.new(0.25)
		TweenService:Create(voile, info, {BackgroundTransparency = 1}):Play()
		TweenService:Create(vue, info, {ImageTransparency = 1}):Play()
		for _, l in {titre, nom, force, suite} :: {GuiObject} do
			l.Visible = false
		end
		Debris:AddItem(voile, 0.3)
		TweenService:Create(son, info, {Volume = 0}):Play() -- fermée avant la fin : le son s'efface avec elle
		Debris:AddItem(son, 0.3)
		if surFin then task.delay(0.25, surFin) end
	end
	enCours = fermer
	local function demander()
		if os.clock() - debut >= MIN_AVANT_FERMER then fermer() end
	end
	image()
	son:Play()
	TweenService:Create(voile, TweenInfo.new(0.25), {BackgroundTransparency = 0.12}):Play()
	table.insert(connexions, RunService.RenderStepped:Connect(image))
	table.insert(connexions, voile.Activated:Connect(demander))
	-- Pas la touche E / X : elle fermerait aussi la boutique
	table.insert(connexions, UserInputService.InputBegan:Connect(function(input)
		if FERMETURE[input.KeyCode] then
			demander()
		end
	end))
	task.delay(DUREE, fermer)
end

return CelebrationPioche
