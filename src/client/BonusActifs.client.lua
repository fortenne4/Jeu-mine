--!strict
-- Bonus actifs · SCRIPT CLIENT (04/12, remplace la pastille « VENTE ×2 · 9:41 » du rail)
-- En bas à droite de l'écran : un médaillon par bonus actif (logo dessiné IconesCarnet + compte à rebours en
-- blanc cerné de noir). Plusieurs bonus s'empilent de bas en haut. Le médaillon apparaît avec un « pop », pulse
-- doucement, clignote dans les 30 dernières secondes et disparaît en rétrécissant.
-- Source : attributs joueur publiés par Boosts.lua (« BoostVente » = multiplicateur, « BoostVenteFin » = os.time de fin).
-- Ajouter un bonus : une ligne dans BONUS (attribut, attribut de fin, logo, couleur du halo).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))

local joueur = Players.LocalPlayer

-- source : où lire les attributs (le joueur par défaut ; workspace pour un bonus de tout le serveur)
type Def = {attribut: string, fin: string, logo: (Frame) -> Frame, couleur: Color3, source: Instance?}
local BONUS: {Def} = {
	{attribut = "BoostVente", fin = "BoostVenteFin", logo = IconesCarnet.eclair, couleur = Color3.fromRGB(190, 110, 255)},
	-- Bénédiction du roi / Fête royale (Boosts.benir, offres collectives) : ventes ×1,5 ou ×2 pour tout le serveur
	{attribut = "BenedictionMult", fin = "BenedictionFin", logo = IconesCarnet.couronne, couleur = Color3.fromRGB(255, 196, 64), source = workspace},
}

local TAILLE = 66
local MARGE = 16
local MARGE_TACTILE = 190 -- au-dessus du bouton de saut sur téléphone

local gui = Instance.new("ScreenGui")
gui.Name = "BonusActifs"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 6
gui.Parent = joueur:WaitForChild("PlayerGui")

local pile = Instance.new("Frame")
pile.Name = "Pile"
pile.AnchorPoint = Vector2.new(1, 1)
pile.Size = UDim2.fromOffset(TAILLE + 12, 420)
pile.BackgroundTransparency = 1
pile.Parent = gui
local echellePile = Instance.new("UIScale")
echellePile.Parent = pile
local interface = joueur:WaitForChild("PlayerGui")
local function ajusterBonus()
	echellePile.Scale = (interface:GetAttribute("CoteIconeHUD") or TAILLE) / TAILLE
end
interface:GetAttributeChangedSignal("CoteIconeHUD"):Connect(ajusterBonus)
ajusterBonus()
local liste = Instance.new("UIListLayout")
liste.FillDirection = Enum.FillDirection.Vertical
liste.VerticalAlignment = Enum.VerticalAlignment.Bottom -- le premier en bas, les suivants au-dessus
liste.HorizontalAlignment = Enum.HorizontalAlignment.Right
liste.Padding = UDim.new(0, 10)
liste.SortOrder = Enum.SortOrder.LayoutOrder
liste.Parent = pile

local TACTILE = UserInputService.PreferredInput == Enum.PreferredInput.Touch -- figé au lancement (téléphone)
local function placer()
	local tactile = TACTILE
	pile.Position = UDim2.new(1, -MARGE, 1, -(if tactile then MARGE_TACTILE else MARGE))
end
placer()
UserInputService.LastInputTypeChanged:Connect(placer)

type Medaillon = {cadre: Frame, echelle: UIScale, chrono: TextLabel, halo: Frame, souffle: Tween, sortie: boolean}
local actifs: {[Def]: Medaillon} = {}
local ordre = 0

local function creerMedaillon(def: Def): Medaillon
	ordre += 1
	local cadre = Instance.new("Frame")
	cadre.Name = def.attribut
	cadre.LayoutOrder = -ordre -- le plus récent au-dessus des autres
	cadre.Size = UDim2.fromOffset(TAILLE, TAILLE)
	cadre.BackgroundColor3 = StyleGloire.BOIS_SOMBRE
	cadre.Parent = pile
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0.26, 0)
	coin.Parent = cadre
	local degrade = Instance.new("UIGradient")
	degrade.Rotation = 90
	degrade.Color = ColorSequence.new(def.couleur:Lerp(Color3.new(0, 0, 0), 0.45), StyleGloire.BOIS_SOMBRE)
	degrade.Parent = cadre
	StyleGloire.cadreOr(cadre, 2.5)
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0
	echelle.Parent = cadre
	-- halo de couleur qui respire derrière le logo
	local halo = Instance.new("Frame")
	halo.Name = "Halo"
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.44)
	halo.Size = UDim2.fromScale(0.95, 0.95)
	halo.BackgroundColor3 = def.couleur
	halo.BackgroundTransparency = 0.55
	halo.BorderSizePixel = 0
	halo.Parent = cadre
	local rond = Instance.new("UICorner")
	rond.CornerRadius = UDim.new(0.5, 0)
	rond.Parent = halo
	local fondu = Instance.new("UIGradient")
	fondu.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1)})
	fondu.Parent = halo
	local souffle = TweenService:Create(halo, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{BackgroundTransparency = 0.15, Size = UDim2.fromScale(1.08, 1.08)})
	souffle:Play()
	-- logo
	local boite = IconesCarnet.boite(cadre, {Position = UDim2.fromScale(0.5, 0.43), Size = UDim2.fromScale(0.84, 0.84), ZIndex = 2})
	def.logo(boite)
	-- compte à rebours : blanc, cerné de noir, à cheval sur le bord bas
	local chrono = Instance.new("TextLabel")
	chrono.Name = "Chrono"
	chrono.AnchorPoint = Vector2.new(0.5, 0.5)
	chrono.Position = UDim2.new(0.5, 0, 1, -4)
	chrono.Size = UDim2.new(1, 10, 0, 22)
	chrono.BackgroundTransparency = 1
	chrono.Font = Enum.Font.GothamBlack
	chrono.TextSize = 17
	chrono.TextColor3 = Color3.new(1, 1, 1)
	chrono.Text = ""
	chrono.ZIndex = 20
	chrono.Parent = cadre
	local cerne = Instance.new("UIStroke")
	cerne.Color = Color3.new(0, 0, 0)
	cerne.Thickness = 2.2
	cerne.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	cerne.Parent = chrono
	TweenService:Create(echelle, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	return {cadre = cadre, echelle = echelle, chrono = chrono, halo = halo, souffle = souffle, sortie = false}
end

local function retirer(def: Def, m: Medaillon)
	if m.sortie then return end
	m.sortie = true
	actifs[def] = nil
	m.souffle:Cancel()
	local t = TweenService:Create(m.echelle, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0})
	t.Completed:Once(function()
		m.cadre:Destroy()
	end)
	t:Play()
end

local function format(reste: number): string
	if reste >= 3600 then
		return string.format("%d:%02d:%02d", reste // 3600, (reste // 60) % 60, reste % 60)
	end
	return string.format("%d:%02d", reste // 60, reste % 60)
end

local function maj()
	local maintenant = os.time()
	for _, def in BONUS do
		local source = def.source or joueur
		local mult, fin = source:GetAttribute(def.attribut), source:GetAttribute(def.fin)
		local reste = if type(mult) == "number" and type(fin) == "number" then fin - maintenant else 0
		local m = actifs[def]
		if reste > 0 then
			if not m then
				m = creerMedaillon(def)
				actifs[def] = m
			end
			local med = m :: Medaillon
			med.chrono.Text = format(reste)
			-- dernières 30 s : le médaillon clignote
			if reste <= 30 then
				med.cadre.BackgroundTransparency = if reste % 2 == 0 then 0.35 else 0
			end
		elseif m then
			retirer(def, m)
		end
	end
end

for _, def in BONUS do
	local source = def.source or joueur
	source:GetAttributeChangedSignal(def.attribut):Connect(maj)
	source:GetAttributeChangedSignal(def.fin):Connect(maj)
end
while true do
	maj()
	task.wait(1)
end
