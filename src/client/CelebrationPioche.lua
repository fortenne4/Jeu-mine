--!strict
-- Célébration d'une pioche achetée chez Liesel · MODULE CLIENT (10/12)
-- Plein écran, 3 s : la pioche 3D en grand, « NOUVELLE PIOCHE ! », la Force par coup avant → après (Partage › Force),
-- confettis et son. Se ferme toute seule, au clic / toucher ou à n'importe quelle touche. Purement visuel : l'achat
-- a déjà été validé par le serveur (Boutique.server).
-- CelebrationPioche.jouer(idPioche, idAvant, surFin?)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local Force = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Force"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))

local creer, coin, texte, jouer = UI.creer, UI.coin, UI.texte, UI.jouer
local T = UI.T
local DUREE = 3.2
local MIN_AVANT_FERMER = 0.5
local FERMETURE = {[Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true,
	[Enum.KeyCode.ButtonB] = true} :: {[Enum.KeyCode]: boolean}

local CelebrationPioche = {}

local function multTexte(n: number): string
	local r = math.floor(n * 10 + 0.5) / 10
	local t = if r == math.floor(r) then tostring(math.floor(r)) else string.format("%.1f", r)
	return (t:gsub("%.", ","))
end

local gui: ScreenGui? = nil
local enCours: (() -> ())? = nil

local function confettis(parent: GuiObject, couleurs: {Color3}, n: number)
	for _ = 1, n do
		local t = 0.008 + math.random() * 0.01
		local x = math.random()
		local e = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, -0.05 - math.random() * 0.3),
			Size = UDim2.fromScale(t, t * 1.8), SizeConstraint = Enum.SizeConstraint.RelativeYY, BorderSizePixel = 0,
			Rotation = math.random(0, 360), BackgroundColor3 = couleurs[math.random(#couleurs)], ZIndex = 2, Parent = parent})
		local duree = 1.6 + math.random() * 1.4
		TweenService:Create(e, TweenInfo.new(duree, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.25, 1.08), Rotation = e.Rotation + math.random(-540, 540),
		}):Play()
		Debris:AddItem(e, duree + 0.1)
	end
end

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
		local g = creer("ScreenGui", {Name = "CelebrationPioche", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 35,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui")})
		Style.polices(g)
		gui = g
	end
	local couleur = Pioches.RARETES[def.rarete] or T.Or
	local avant, apres = Force.multPioche(idAvant), Force.multPioche(def.id)

	local voile = creer("TextButton", {Name = "Voile", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = T.Voile, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui})
	-- Cadre centré, à l'échelle de la hauteur d'écran (tient sur un téléphone en paysage, 390 px de haut)
	local cadre = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94),
		BackgroundTransparency = 1, ZIndex = 3, Parent = voile}, {creer("UIAspectRatioConstraint", {AspectRatio = 1})})
	local echelle = UI.echelle(cadre)
	echelle.Scale = 0.3

	local rayons = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(1.1, 1.1),
		BackgroundTransparency = 1, ZIndex = 3, Parent = cadre})
	for i = 1, 10 do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.07, 1),
			Rotation = i * 18, BorderSizePixel = 0, BackgroundColor3 = couleur:Lerp(Color3.new(1, 1, 1), 0.5), ZIndex = 3, Parent = rayons}, {
			creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1)})}),
		})
	end
	TweenService:Create(rayons, TweenInfo.new(DUREE + 1, Enum.EasingStyle.Linear), {Rotation = 90}):Play()
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = couleur, BackgroundTransparency = 0.55, ZIndex = 3, Parent = cadre}, {coin(0.5),
		creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})})})

	local titre = texte({Text = "NOUVELLE PIOCHE !", Font = Enum.Font.Fantasy, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(1, 0.13), ZIndex = 6, Parent = cadre}, 80)
	UI.dore(titre, 3)
	local nom = texte({Text = def.nom, Font = Enum.Font.GothamBlack, TextColor3 = couleur, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.15), Size = UDim2.fromScale(0.9, 0.07), ZIndex = 6, Parent = cadre}, 40)
	creer("UIStroke", {Thickness = 2.5, Color = Color3.fromRGB(24, 12, 6), Parent = nom})

	local scene = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.46, 0.46),
		BackgroundTransparency = 1, ZIndex = 4, Parent = cadre})
	local vue = Icones.creer(scene)
	vue.ZIndex = 5
	Icones.definir(vue, "pioche", def.id, {vitesse = 5, marge = 0.95, hauteur = 0.15})
	local echelleVue = UI.echelle(vue)
	echelleVue.Scale = 0.2

	local force = texte({Text = "💪 ×" .. multTexte(avant), Font = Enum.Font.Fantasy, TextColor3 = T.Or, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromScale(0.8, 0.15), ZIndex = 6, Parent = cadre}, 90)
	creer("UIStroke", {Thickness = 3, Color = Color3.fromRGB(36, 18, 8), Parent = force})
	local compare = texte({Text = "Force par coup : ×" .. multTexte(avant) .. "  →  ×" .. multTexte(apres), Font = Enum.Font.GothamBlack,
		TextColor3 = T.Vert, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.835), Size = UDim2.fromScale(0.9, 0.07),
		ZIndex = 6, Parent = cadre}, 40)
	creer("UIStroke", {Thickness = 2, Color = Color3.fromRGB(10, 30, 12), Parent = compare})
	texte({Text = "Touche pour continuer", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, TextTransparency = 0.3,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.93), Size = UDim2.fromScale(0.6, 0.045), ZIndex = 6, Parent = cadre}, 22)

	-- Entrée : voile, cadre qui rebondit, pioche qui jaillit en tournant vite puis ralentit
	TweenService:Create(voile, TweenInfo.new(0.25), {BackgroundTransparency = 0.25}):Play()
	TweenService:Create(echelle, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	TweenService:Create(echelleVue, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	jouer("recompense")
	confettis(voile, {couleur, T.Or, Color3.new(1, 1, 1), def.lueur, Color3.fromRGB(92, 204, 100)}, 70)
	task.delay(0.15, UI.celebrer, scene, couleur)

	local debut = os.clock()
	local fini = false
	local connexions: {RBXScriptConnection} = {}
	local function fermer()
		if fini then return end
		fini = true
		enCours = nil
		for _, c in connexions do c:Disconnect() end
		TweenService:Create(voile, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
		TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0}):Play()
		Debris:AddItem(voile, 0.3)
		if surFin then task.delay(0.25, surFin) end
	end
	enCours = fermer
	local function demander()
		if os.clock() - debut >= MIN_AVANT_FERMER then fermer() end
	end
	table.insert(connexions, voile.Activated:Connect(demander))
	-- Pas la touche E / X : elle fermerait aussi la boutique
	table.insert(connexions, UserInputService.InputBegan:Connect(function(input)
		if FERMETURE[input.KeyCode] then
			demander()
		end
	end))

	-- Le chiffre passe de l'ancien multiplicateur au nouveau, avec un pop
	task.delay(0.7, function()
		if fini then return end
		force.Text = "💪 ×" .. multTexte(apres)
		UI.pop(force, 1.6)
		jouer("succes", 1.2)
		local v = Icones.vue(vue)
		if v then v.vitesse = 0.9 end
		UI.gerbe(cadre, T.Or, 18, Vector2.new(0.5, 0.75))
	end)
	task.delay(1.4, function()
		if not fini then confettis(voile, {couleur, T.Or, Color3.new(1, 1, 1)}, 40) end
	end)
	task.delay(DUREE, fermer)
end

return CelebrationPioche
