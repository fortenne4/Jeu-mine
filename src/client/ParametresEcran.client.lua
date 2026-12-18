--!strict
-- Écran Paramètres · SCRIPT CLIENT (bouton roue dentée en haut à droite de l'écran)
-- Où : StarterPlayer > StarterPlayerScripts > Jeu
-- Un clic sur la roue ouvre un panneau en bois et or, à gauche du bouton :
--   • VFX : interrupteur (effets visuels allumés / coupés)
--   • Musique : curseur de volume 0-100 %, et bouton muet (rend le volume d'avant au second clic)
--   • Langue : FR / EN (par défaut, la langue du compte Roblox ; voir Partage › Langue)
--   • Secousses : NORMALES / RÉDUITES / AUCUNE (tremblement de la caméra en jeu ; voir Reglages)
-- Les réglages sont appliqués par Reglages.lua et sauvegardés par serveur › Parametres.server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local joueur = Players.LocalPlayer
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
local Reglages = require(script.Parent:WaitForChild("Reglages"))
local Manette = require(script.Parent:WaitForChild("Manette"))
local Curseur = require(script.Parent:WaitForChild("Curseur")) -- panneau ouvert : souris libre, même en 1re personne (08/12)
local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))

local T = UI.T
local creer, coin, trait, texte = UI.creer, UI.coin, UI.trait, UI.texte

local LARGEUR, HAUTEUR = 300, 492 -- panneau (14/12 : + ligne AURA), en pixels à l'échelle 1
local tailleBouton = 52
local Y_HAUT = 64 -- pixels depuis le haut : coin haut droit, sous la barre Roblox (le panneau des quêtes est plus bas à droite)
local DOUX = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RESSORT = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local gui = creer("ScreenGui", {Name = "Parametres", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = joueur:WaitForChild("PlayerGui")})
local facteurPanneau = 1

-- ================= Bouton roue dentée =================
local bouton = creer("TextButton", {Name = "Bouton", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, Y_HAUT), Size = UDim2.fromOffset(tailleBouton, tailleBouton), BackgroundColor3 = T.Bois, ZIndex = 2,
	Parent = gui}, {coin(0.5), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 130, 115))})})
local cadreBouton = Gloire.cadreOr(bouton, 3)
local roue = texte({Name = "Roue", Text = "⚙", Font = Enum.Font.GothamBlack, TextColor3 = T.Or, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(0.78, 0.78), ZIndex = 3, Parent = bouton}, 60)
UI.dore(roue, 1.5)
UI.reactif(bouton, 1.08, roue)

-- ================= Panneau =================
local panneau = creer("Frame", {Name = "Panneau", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(tailleBouton + 22), 0, Y_HAUT),
	Size = UDim2.fromOffset(LARGEUR, HAUTEUR), BackgroundColor3 = T.Bois, Visible = false, ZIndex = 10, Parent = gui}, {coin(0.08)})
Gloire.cadreOr(panneau, 3)
Gloire.bois(panneau)
local echellePanneau = creer("UIScale", {Parent = panneau})
creer("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16),
	Parent = panneau})

local titre = texte({Name = "Titre", Text = "PARAMÈTRES", Font = Enum.Font.Fantasy, TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(1, -40, 0, 30), ZIndex = 11, Parent = panneau}, 28)
UI.dore(titre, 2)
local fermer = UI.boutonFermer({Name = "Fermer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, 0),
	Size = UDim2.fromOffset(38, 38), ZIndex = 12, Parent = panneau})
creer("Frame", {Name = "Filet", Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Gloire.OR_MOYEN,
	BorderSizePixel = 0, ZIndex = 11, Parent = panneau}, {creer("UIGradient", {Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1)})})})

-- Ligne de réglage : carte sombre avec un libellé à gauche
local function ligne(nom: string, y: number, libelle: string, sousTitre: string): Frame
	local carte = UI.panneau({Name = nom, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 68), ZIndex = 11, Parent = panneau}, 0.14)
	texte({Name = "Libelle", Text = libelle, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 8), Size = UDim2.new(0.5, 0, 0, 22), ZIndex = 12, Parent = carte}, 20)
	texte({Name = "Aide", Text = sousTitre, Font = Enum.Font.GothamMedium, TextColor3 = T.Gris, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 32), Size = UDim2.new(0.55, 0, 0, 14), ZIndex = 12, Parent = carte}, 13)
	return carte
end

-- ----- VFX : interrupteur -----
local carteVFX = ligne("VFX", 50, "VFX", "Particules et traînées")
local interrupteur = creer("Frame", {Name = "Interrupteur", BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(84, 34), BackgroundColor3 = T.Vert, ZIndex = 12, Parent = carteVFX},
	{coin(0.5), trait(T.BoisSombre, 2), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))})})
local etatVFX = texte({Name = "Etat", Text = "OUI", Font = Enum.Font.GothamBlack, Position = UDim2.fromScale(0.08, 0.2),
	Size = UDim2.fromScale(0.5, 0.6), ZIndex = 13, Parent = interrupteur}, 16)
creer("UIStroke", {Thickness = 1.5, Color = T.BoisSombre, Parent = etatVFX})
local bille = creer("Frame", {Name = "Bille", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.78, 0.5),
	Size = UDim2.fromOffset(26, 26), BackgroundColor3 = T.Parchemin, ZIndex = 14, Parent = interrupteur},
	{coin(0.5), trait(T.BoisSombre, 1.5), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 175, 150))})})
-- zone de clic transparente par-dessus la bille et le texte (sinon la bille garde le clic pour elle)
local zoneVFX = creer("TextButton", {Name = "Zone", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 15,
	Parent = interrupteur})
UI.reactif(zoneVFX, 1.05, bille)

local function majVFX(anime: boolean)
	local on = Reglages.vfx()
	local info = if anime then DOUX else TweenInfo.new(0)
	TweenService:Create(bille, info, {Position = UDim2.fromScale(if on then 0.78 else 0.22, 0.5)}):Play()
	TweenService:Create(interrupteur, info, {BackgroundColor3 = if on then T.Vert else T.Inactif}):Play()
	etatVFX.Text = if on then "OUI" else "NON"
	etatVFX.Position = UDim2.fromScale(if on then 0.08 else 0.42, 0.2)
end
zoneVFX.Activated:Connect(function()
	UI.jouer("clic")
	Reglages.changer("VFX", not Reglages.vfx())
end)

-- ----- Musique : curseur + muet -----
local carteMusique = ligne("Musique", 128, "MUSIQUE", "")
local pourcent = texte({Name = "Pourcent", Text = "100 %", Font = Enum.Font.GothamBlack, TextColor3 = T.Or, TextXAlignment = Enum.TextXAlignment.Right,
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(70, 22), ZIndex = 12, Parent = carteMusique}, 20)
local muet = creer("TextButton", {Name = "Muet", Text = "🔊", Font = Enum.Font.GothamBlack, TextScaled = true, AutoButtonColor = false,
	BackgroundColor3 = T.BoisSombre, Position = UDim2.fromOffset(7, 31), Size = UDim2.fromOffset(33, 33), ZIndex = 12, Parent = carteMusique},
	{coin(0.3), trait(Gloire.OR_SOMBRE, 1.5)})
UI.reactif(muet, 1.1)
local rail = creer("TextButton", {Name = "Rail", Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
	Position = UDim2.new(0, 48, 0, 28), Size = UDim2.new(1, -64, 0, 40), ZIndex = 12, Parent = carteMusique})
local piste = creer("Frame", {Name = "Piste", Position = UDim2.fromOffset(0, 14),
	Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Gloire.ENCRE, ZIndex = 12, Parent = rail}, {coin(0.5), trait(Gloire.OR_SOMBRE, 1.5)})
local rempli = creer("Frame", {Name = "Rempli", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Or, BorderSizePixel = 0, ZIndex = 13,
	Parent = piste}, {coin(0.5), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Gloire.OR_CLAIR, Gloire.OR_MOYEN)})})
local poignee = creer("Frame", {Name = "Poignee", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5),
	Size = UDim2.fromOffset(22, 22), BackgroundColor3 = T.Parchemin, ZIndex = 14, Parent = rail},
	{coin(0.5), trait(Gloire.OR_SOMBRE, 2), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 180, 140))})})

local function majMusique()
	local v = Reglages.musique()
	rempli.Size = UDim2.fromScale(v / 100, 1)
	poignee.Position = UDim2.fromScale(v / 100, 0.5)
	pourcent.Text = v .. " %"
	muet.Text = if v == 0 then "🔇" elseif v < 50 then "🔉" else "🔊"
end

local volumeAvantMuet = 100
muet.Activated:Connect(function()
	UI.jouer("clic")
	local v = Reglages.musique()
	if v > 0 then
		volumeAvantMuet = v
		Reglages.changer("Musique", 0)
	else
		Reglages.changer("Musique", if volumeAvantMuet > 0 then volumeAvantMuet else 100)
	end
end)

-- glisser sur le rail (souris ou doigt)
local glisse: InputObject? = nil
local function placerCurseur(x: number)
	local largeur = rail.AbsoluteSize.X
	if largeur <= 0 then
		return
	end
	local v = math.clamp((x - rail.AbsolutePosition.X) / largeur, 0, 1) * 100
	if math.floor(v + 0.5) ~= Reglages.musique() then
		Reglages.changer("Musique", v)
	end
end
rail.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		glisse = input
		placerCurseur(input.Position.X)
		TweenService:Create(UI.echelle(poignee), DOUX, {Scale = 1.25}):Play()
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not glisse then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement or (input.UserInputType == Enum.UserInputType.Touch and input == glisse) then
		placerCurseur(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if glisse and (input == glisse or input.UserInputType == Enum.UserInputType.MouseButton1) then
		glisse = nil
		TweenService:Create(UI.echelle(poignee), DOUX, {Scale = 1}):Play()
	end
end)
-- manette / clavier : flèches gauche-droite quand le rail est sélectionné
UserInputService.InputBegan:Connect(function(input)
	if panneau.Visible and game:GetService("GuiService").SelectedObject == rail then
		if input.KeyCode == Enum.KeyCode.DPadRight or input.KeyCode == Enum.KeyCode.Right then
			Reglages.changer("Musique", Reglages.musique() + 10)
		elseif input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.Left then
			Reglages.changer("Musique", Reglages.musique() - 10)
		end
	end
end)

-- ----- Langue : deux boutons FR / EN -----
local carteLangue = ligne("Langue", 206, "LANGUE", "Français ou anglais")
local boutonsLangue: {[string]: TextButton} = {}
for i, code in {"fr", "en"} do
	local b = creer("TextButton", {Name = string.upper(code), Text = string.upper(code), Font = Enum.Font.GothamBlack, TextSize = 18,
		TextColor3 = T.Parchemin, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12 - (2 - i) * 62, 0.5, 0),
		Size = UDim2.fromOffset(56, 34), BackgroundColor3 = T.Inactif, ZIndex = 12, Parent = carteLangue}, {coin(0.3), trait(T.BoisSombre, 2)})
	b:SetAttribute("PasTraduire", true)
	UI.reactif(b, 1.06)
	b.Activated:Connect(function()
		UI.jouer("clic")
		if Langue.actuelle() ~= code then
			Langue.changer(code)
			local remote = ReplicatedStorage:FindFirstChild("Parametres")
			if remote and remote:IsA("RemoteEvent") then
				remote:FireServer("Langue", code)
			end
		end
	end)
	boutonsLangue[code] = b
end
local function majLangue()
	for code, b in boutonsLangue do
		local actif = Langue.actuelle() == code
		b.BackgroundColor3 = if actif then T.Vert else T.Inactif
		b.TextColor3 = if actif then Color3.new(1, 1, 1) else T.Parchemin
	end
end
Langue.change.Event:Connect(majLangue)
majLangue()

-- ----- Secousses : trois boutons -----
local carteSecousses = ligne("Secousses", 284, "SECOUSSES", "Tremblement de la caméra")
carteSecousses.Size = UDim2.new(1, 0, 0, 96)
local NIVEAUX: {{niveau: number, nom: string}} = {{niveau = 2, nom = "NORMALES"}, {niveau = 1, nom = "RÉDUITES"},
	{niveau = 0, nom = "AUCUNE"}}
local boutonsSecousses: {[number]: TextButton} = {}
for i, n in NIVEAUX do
	local niveau, nom = n.niveau, n.nom
	local b = creer("TextButton", {Name = nom, Text = nom, Font = Enum.Font.GothamBlack, TextScaled = true,
		TextColor3 = T.Parchemin, AutoButtonColor = false, Position = UDim2.new((i - 1) / 3, if i == 1 then 10 else 4, 0, 54),
		Size = UDim2.new(1 / 3, -14, 0, 32), BackgroundColor3 = T.Inactif, ZIndex = 12, Parent = carteSecousses},
		{coin(0.3), trait(T.BoisSombre, 2), creer("UITextSizeConstraint", {MaxTextSize = 15}),
		creer("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7)})})
	UI.reactif(b, 1.06)
	b.Activated:Connect(function()
		UI.jouer("clic")
		Reglages.changer("Secousses", niveau)
	end)
	boutonsSecousses[niveau] = b
end
local function majSecousses()
	for niveau, b in boutonsSecousses do
		local actif = Reglages.secousses() == niveau
		b.BackgroundColor3 = if actif then T.Vert else T.Inactif
		b.TextColor3 = if actif then Color3.new(1, 1, 1) else T.Parchemin
	end
end

-- ----- Aura de profondeur (14/12) : montrer aux autres l'aura de sa couche la plus profonde -----
local carteAura = ligne("Aura", 388, "AURA", "Ta couche la plus profonde")
local boutonsAura: {[boolean]: TextButton} = {}
for i, on in {true, false} do
	local b = creer("TextButton", {Name = if on then "Oui" else "Non", Text = if on then "OUI" else "NON", Font = Enum.Font.GothamBlack,
		TextSize = 18, TextColor3 = T.Parchemin, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12 - (2 - i) * 62, 0.5, 0), Size = UDim2.fromOffset(56, 34), BackgroundColor3 = T.Inactif, ZIndex = 12,
		Parent = carteAura}, {coin(0.3), trait(T.BoisSombre, 2)})
	UI.reactif(b, 1.06)
	b.Activated:Connect(function()
		UI.jouer("clic")
		joueur:SetAttribute("ParamAura", on) -- tout de suite chez soi ; le serveur le sauvegarde et le montre aux autres
		local remote = ReplicatedStorage:FindFirstChild("Parametres")
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer("Aura", on)
		end
	end)
	boutonsAura[on] = b
end
local function majAura()
	local on = joueur:GetAttribute("ParamAura") ~= false
	for v, b in boutonsAura do
		local actif = v == on
		b.BackgroundColor3 = if actif then T.Vert else T.Inactif
		b.TextColor3 = if actif then Color3.new(1, 1, 1) else T.Parchemin
	end
end
joueur:GetAttributeChangedSignal("ParamAura"):Connect(majAura)
majAura()

Reglages.change.Event:Connect(function(cle: string)
	if cle == "VFX" then
		majVFX(true)
	elseif cle == "Secousses" then
		majSecousses()
	else
		majMusique()
	end
end)
majVFX(false)
majMusique()
majSecousses()

-- ================= Ouvrir / fermer =================
local ouvert = false
local function basculer(etat: boolean)
	if etat == ouvert then
		return
	end
	ouvert = etat
	Curseur.liberer("Parametres", etat)
	TweenService:Create(roue, RESSORT, {Rotation = if etat then 90 else 0}):Play()
	cadreBouton.Thickness = if etat then 4 else 3
	if etat then
		Manette.ouverte("Parametres", panneau, function()
			basculer(false)
		end)
		UI.jouer("page")
		panneau.Visible = true
		echellePanneau.Scale = facteurPanneau * 0.85
		panneau.Position = UDim2.new(1, -(tailleBouton + 6), 0, Y_HAUT)
		TweenService:Create(echellePanneau, RESSORT, {Scale = facteurPanneau}):Play()
		TweenService:Create(panneau, RESSORT, {Position = UDim2.new(1, -(tailleBouton + 22), 0, Y_HAUT)}):Play()
	else
		Manette.fermee("Parametres")
		UI.jouer("clic")
		local t = TweenService:Create(echellePanneau, DOUX, {Scale = facteurPanneau * 0.85})
		TweenService:Create(panneau, DOUX, {Position = UDim2.new(1, -(tailleBouton + 6), 0, Y_HAUT)}):Play()
		t:Play()
		t.Completed:Connect(function()
			if not ouvert then
				panneau.Visible = false
			end
		end)
	end
end
bouton.Activated:Connect(function()
	basculer(not ouvert)
end)
fermer.Activated:Connect(function()
	basculer(false)
end)
-- Touche P (08/12) : ouvrir / fermer sans viser l'engrenage (en 1re personne la souris est bloquée au centre)
UserInputService.InputBegan:Connect(function(input, traite)
	if not traite and input.KeyCode == Enum.KeyCode.P then
		basculer(not ouvert)
	end
end)

-- ================= Petits écrans =================
local interface = joueur:WaitForChild("PlayerGui")
local function ajuster()
	tailleBouton = interface:GetAttribute("CoteIconeHUD") or 52
	bouton.Size = UDim2.fromOffset(tailleBouton, tailleBouton)
	panneau.Position = UDim2.new(1, -(tailleBouton + 22), 0, Y_HAUT)
	local vp = gui.AbsoluteSize
	if vp.X <= 0 or vp.Y <= 0 then return end
	facteurPanneau = math.clamp(math.min((vp.Y - Y_HAUT - 10) / HAUTEUR,
		(vp.X - tailleBouton - 32) / LARGEUR), 0.15, 1)
	echellePanneau.Scale = facteurPanneau
end
interface:GetAttributeChangedSignal("CoteIconeHUD"):Connect(ajuster)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)
ajuster()
