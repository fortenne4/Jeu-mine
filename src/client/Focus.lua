--!strict
-- Focus · MODULE CLIENT réutilisable (08/12, créé pour le tutoriel)
-- Assombrit tout l'écran sauf UN élément d'interface, éclairé et entouré d'un contour orange qui respire, avec une bulle
-- de consigne et une flèche qui rebondit vers lui. Tant que le focus est là :
--   • seul l'élément éclairé reçoit les clics / touchers (les voiles sombres autour absorbent tout le reste) ;
--   • les touches d'action (E, F, B, Tab, 1-9, boutons de manette…) sont bloquées, sauf celles autorisées ;
--   • à la manette, la sélection reste sur l'élément éclairé (A l'active) ;
--   • la souris est libérée (Curseur).
-- Si l'élément disparaît (fenêtre fermée, cinématique), le voile s'efface tout seul et revient quand il réapparaît :
-- l'écran n'est jamais figé. Une autre fenêtre ouverte par-dessus la cible (cadeau, récompense…) efface aussi le voile
-- le temps qu'on la ferme. Plusieurs scripts s'en servent : chacun s'identifie par un « propriétaire ».
--
-- API :
--   Focus.montrer(proprio, cible, texte, options?)  options = {touches = {Enum.KeyCode}?, quitter = fonction?}
--      touches : touches laissées libres ; quitter : affiche un bouton « Quitter » cliquable au-dessus du voile.
--      Appelé de nouveau avec une autre cible : le trou glisse jusqu'à elle (« déplacer le focus »).
--   Focus.retirer(proprio?)   retire le focus (seulement s'il appartient à proprio, quand il est donné)
--   Focus.proprietaire()      propriétaire du focus actif, ou nil
--   Focus.visible(objet)      vrai si un GuiObject est réellement affiché à l'écran

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local Curseur = require(script.Parent:WaitForChild("Curseur"))

local joueur = Players.LocalPlayer

local Focus = {}

local ORANGE = Color3.fromRGB(255, 150, 40)
local JAUNE = Color3.fromRGB(255, 226, 40) -- contour, flèche et onde (jaune vif, 08/12)
local ENCRE = Color3.fromRGB(18, 10, 6)
local PARCHEMIN = Color3.fromRGB(255, 240, 214)
local OMBRE = 0.42 -- transparence des voiles (0 = noir complet)
local MARGE = 10 -- pixels autour de l'élément éclairé
local DEBORD = 400 -- les voiles débordent de l'écran (barre du haut, encoches) : rien ne reste clair autour
local ACTION_BLOCAGE = "FocusBloqueTouches"
local TOUCHES_BLOQUEES = {
	Enum.KeyCode.E, Enum.KeyCode.F, Enum.KeyCode.Q, Enum.KeyCode.R, Enum.KeyCode.G, Enum.KeyCode.B, Enum.KeyCode.Tab,
	Enum.KeyCode.Backspace, Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
	Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine, Enum.KeyCode.Zero,
	Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.DPadUp,
	Enum.KeyCode.DPadDown,
}

-- ================= Interface =================
local gui = Instance.new("ScreenGui")
gui.Name = "FocusTuto"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 900 -- au-dessus de toutes les fenêtres du jeu
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui:SetAttribute("TailleLibre", true) -- AdaptationTelephone : rien à redimensionner
gui.Parent = joueur:WaitForChild("PlayerGui")

local function voile(nom: string): TextButton
	local b = Instance.new("TextButton")
	b.Name = nom
	b.Text = ""
	b.AutoButtonColor = false
	b.Active = true -- absorbe clics et touchers
	b.BorderSizePixel = 0
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BackgroundTransparency = 1
	b.Selectable = false
	b.ZIndex = 1
	b.Parent = gui
	return b
end
local voiles = {haut = voile("Haut"), bas = voile("Bas"), gauche = voile("Gauche"), droite = voile("Droite")}

local cadre = Instance.new("Frame")
cadre.Name = "Contour"
cadre.BackgroundTransparency = 1
cadre.ZIndex = 2
cadre.Parent = gui
local coinCadre = Instance.new("UICorner")
coinCadre.CornerRadius = UDim.new(0, 10)
coinCadre.Parent = cadre
local contour = Instance.new("UIStroke")
contour.Color = JAUNE
contour.Thickness = 6
contour.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
contour.Parent = cadre

-- onde jaune qui part du contour et s'élargit en s'effaçant (attire l'œil, toutes les ~1,1 s)
local onde = Instance.new("Frame")
onde.Name = "Onde"
onde.BackgroundTransparency = 1
onde.ZIndex = 2
onde.Parent = gui
local coinOnde = Instance.new("UICorner")
coinOnde.CornerRadius = UDim.new(0, 14)
coinOnde.Parent = onde
local traitOnde = Instance.new("UIStroke")
traitOnde.Color = JAUNE
traitOnde.Thickness = 4
traitOnde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
traitOnde.Parent = onde

local bulle = Instance.new("Frame")
bulle.Name = "Bulle"
bulle.AnchorPoint = Vector2.new(0.5, 0)
bulle.Size = UDim2.fromOffset(330, 0)
bulle.AutomaticSize = Enum.AutomaticSize.Y
bulle.BackgroundColor3 = Color3.fromRGB(52, 32, 18)
bulle.BackgroundTransparency = 0.05
bulle.ZIndex = 3
bulle.Parent = gui
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = bulle
	local s = Instance.new("UIStroke")
	s.Color = JAUNE
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = bulle
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.Parent = bulle
end
local texteBulle = Instance.new("TextLabel")
texteBulle.Name = "Consigne"
texteBulle.BackgroundTransparency = 1
texteBulle.Size = UDim2.new(1, 0, 0, 0)
texteBulle.AutomaticSize = Enum.AutomaticSize.Y
texteBulle.Font = Enum.Font.GothamBold
texteBulle.TextSize = 19
texteBulle.TextWrapped = true
texteBulle.TextColor3 = PARCHEMIN
texteBulle.Text = ""
texteBulle.ZIndex = 4
texteBulle.Parent = bulle
do
	local s = Instance.new("UIStroke")
	s.Color = ENCRE
	s.Thickness = 1.2
	s.Transparency = 0.3
	s.Parent = texteBulle
end

local fleche = Instance.new("TextLabel")
fleche.Name = "Fleche"
fleche.AnchorPoint = Vector2.new(0.5, 0.5)
fleche.Size = UDim2.fromOffset(90, 90)
fleche.BackgroundTransparency = 1
fleche.Font = Enum.Font.GothamBlack
fleche.TextSize = 76
fleche.TextColor3 = JAUNE
fleche.Text = "▼"
fleche.ZIndex = 4
fleche:SetAttribute("PasTraduire", true)
fleche.Parent = gui
do
	local s = Instance.new("UIStroke")
	s.Color = ENCRE
	s.Thickness = 4
	s.Parent = fleche
	local g = Instance.new("UIGradient") -- jaune clair en haut, plus chaud en bas
	g.Color = ColorSequence.new(Color3.fromRGB(255, 250, 170), Color3.fromRGB(255, 190, 20))
	g.Rotation = 90
	g.Parent = fleche
end
local echelleFleche = Instance.new("UIScale")
echelleFleche.Parent = fleche

-- Bouton « Quitter » (08/12) : toujours cliquable au-dessus du voile quand le propriétaire donne options.quitter
-- (ex. forge : sortir de la fenêtre sans forger). Sans lui, la croix de la fenêtre restait sous le voile : bloqué.
local boutonQuitter = Instance.new("TextButton")
boutonQuitter.Name = "Quitter"
boutonQuitter.AnchorPoint = Vector2.new(1, 0)
boutonQuitter.Position = UDim2.new(1, -16, 0, 64)
boutonQuitter.Size = UDim2.fromOffset(150, 44)
boutonQuitter.BackgroundColor3 = Color3.fromRGB(52, 32, 18)
boutonQuitter.AutoButtonColor = true
boutonQuitter.Font = Enum.Font.GothamBlack
boutonQuitter.TextSize = 20
boutonQuitter.TextColor3 = PARCHEMIN
boutonQuitter.Text = "Quitter" -- traduit (« Leave »)
boutonQuitter.ZIndex = 5
boutonQuitter.Visible = false
boutonQuitter.Parent = gui
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = boutonQuitter
	local s = Instance.new("UIStroke")
	s.Color = JAUNE
	s.Thickness = 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = boutonQuitter
end

-- ================= État =================
local proprio: string? = nil
local cible: GuiObject? = nil
local touchesLibres: {[Enum.KeyCode]: boolean} = {}
local rect: {x0: number, y0: number, x1: number, y1: number}? = nil -- trou affiché (lissé)
local affiche = false
local bloque = false
local apparition = 0 -- 0 → 1 au moment où le voile apparaît
local quitter: (() -> ())? = nil
local couverte = false -- une autre fenêtre passe par-dessus la cible (voir plus bas)

boutonQuitter.Activated:Connect(function()
	local f = quitter
	if f then
		task.spawn(f)
	end
end)

-- Vrai si l'objet est réellement affiché : toute la chaîne visible, ScreenGui activée, dans le PlayerGui
function Focus.visible(objet: Instance?): boolean
	if not objet or not objet:IsDescendantOf(joueur.PlayerGui) then return false end
	local o: Instance? = objet
	while o and o ~= joueur.PlayerGui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") and not (o :: any).Enabled then return false end
		o = o.Parent
	end
	local g = objet :: GuiObject
	return g.AbsoluteSize.X > 1 and g.AbsoluteSize.Y > 1
end

-- Repère (08/12) : AbsolutePosition est mesuré depuis le dessous de la barre du haut de Roblox, même dans une
-- ScreenGui qui l'ignore, alors que les positions en pixels du voile partent du coin de SA ScreenGui. On mesure
-- donc l'origine réelle du voile avec un cadre invisible posé en (0, 0), et on la soustrait : le trou tombe pile
-- sur la cible quelle que soit la barre (Studio, PC, téléphone). Avant : trou ~60 px trop haut (forge, sac).
local origine = Instance.new("Frame")
origine.Name = "Origine"
origine.BackgroundTransparency = 1
origine.Size = UDim2.fromOffset(0, 0)
origine.Parent = gui

-- Cible dans une liste qui défile (sac, inventaire) : la liste défile jusqu'à elle, et le trou est coupé aux bords
-- visibles de la liste. Quel que soit le contenu du sac du joueur, l'élément visé est toujours trouvé et montré.
local function zoneVisible(objet: GuiObject): (Vector2, Vector2)
	local pos, taille = objet.AbsolutePosition, objet.AbsoluteSize
	local x0, y0, x1, y1 = pos.X, pos.Y, pos.X + taille.X, pos.Y + taille.Y
	local o = objet.Parent
	while o and o:IsA("GuiObject") do
		if o:IsA("ScrollingFrame") then
			local sf = o :: ScrollingFrame
			local fp, ft = sf.AbsolutePosition, sf.AbsoluteWindowSize
			-- défilement automatique jusqu'à la cible
			local dy = 0
			if y0 < fp.Y then dy = y0 - fp.Y - 6 elseif y1 > fp.Y + ft.Y then dy = y1 - (fp.Y + ft.Y) + 6 end
			local dx = 0
			if x0 < fp.X then dx = x0 - fp.X - 6 elseif x1 > fp.X + ft.X then dx = x1 - (fp.X + ft.X) + 6 end
			if dx ~= 0 or dy ~= 0 then
				sf.CanvasPosition += Vector2.new(dx, dy)
			end
			x0, y0 = math.max(x0, fp.X), math.max(y0, fp.Y)
			x1, y1 = math.min(x1, fp.X + ft.X), math.min(y1, fp.Y + ft.Y)
		end
		o = o.Parent
	end
	return Vector2.new(x0, y0), Vector2.new(math.max(0, x1 - x0), math.max(0, y1 - y0))
end

local function bloquer(actif: boolean)
	if actif == bloque then return end
	bloque = actif
	if actif then
		local liste = {}
		for _, k in TOUCHES_BLOQUEES do
			if not touchesLibres[k] then table.insert(liste, k) end
		end
		ContextActionService:BindActionAtPriority(ACTION_BLOCAGE, function()
			return Enum.ContextActionResult.Sink
		end, false, 3000, table.unpack(liste))
	else
		ContextActionService:UnbindAction(ACTION_BLOCAGE)
	end
	Curseur.liberer("Focus", actif)
end

local function montrerVoile(oui: boolean)
	if oui == affiche then return end
	affiche = oui
	gui.Enabled = oui
	bloquer(oui)
	if oui then
		apparition = 0
	end
end

-- Cible cachée par une AUTRE fenêtre (cadeau du jour, récompense, quête… ouverte par-dessus) : le voile, au-dessus de
-- tout, aurait aussi bloqué les boutons de cette fenêtre, et la cible était inaccessible dessous → joueur bloqué (08/12).
-- On regarde ce qui est le plus haut au centre de la cible : un élément cliquable (Active ou bouton) d'une autre
-- ScreenGui → le voile s'efface le temps que cette fenêtre soit fermée, puis revient.
local function estCouverte(c: GuiObject): boolean
	local pg = joueur:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local ecranCible = c:FindFirstAncestorWhichIsA("LayerCollector")
	local centre = c.AbsolutePosition + c.AbsoluteSize / 2
	for _, o in pg:GetGuiObjectsAtPosition(centre.X, centre.Y) do
		if not o:IsDescendantOf(gui) and (o.Active or o:IsA("GuiButton")) then
			if o == c or o:IsDescendantOf(c) or o:FindFirstAncestorWhichIsA("LayerCollector") == ecranCible then
				return false
			end
			return true
		end
	end
	return false
end

task.spawn(function()
	while true do
		task.wait(0.2)
		local c = cible
		local ok, res = pcall(function()
			return proprio ~= nil and c ~= nil and Focus.visible(c) and estCouverte(c :: GuiObject)
		end)
		couverte = ok and res == true
	end
end)

-- ================= Boucle d'affichage =================
local temps = 0
RunService.RenderStepped:Connect(function(dt)
	temps += dt
	local c = cible
	if not proprio or not c or not Focus.visible(c) or couverte then
		montrerVoile(false)
		boutonQuitter.Visible = false
		rect = nil
		return
	end
	boutonQuitter.Visible = quitter ~= nil
	montrerVoile(true)
	apparition = math.min(1, apparition + dt * 4)
	local pos, taille = zoneVisible(c)
	pos -= origine.AbsolutePosition
	local vise = {x0 = pos.X - MARGE, y0 = pos.Y - MARGE, x1 = pos.X + taille.X + MARGE, y1 = pos.Y + taille.Y + MARGE}
	local r = rect
	if not r then
		r = table.clone(vise)
	else
		local a = math.min(1, dt * 12) -- le trou glisse vers la nouvelle cible
		r.x0 += (vise.x0 - r.x0) * a
		r.y0 += (vise.y0 - r.y0) * a
		r.x1 += (vise.x1 - r.x1) * a
		r.y1 += (vise.y1 - r.y1) * a
	end
	rect = r
	local ecran = gui.AbsoluteSize
	local W, H = ecran.X, ecran.Y
	local ombre = 1 - (1 - OMBRE) * apparition
	local D = DEBORD
	voiles.haut.Position, voiles.haut.Size = UDim2.fromOffset(-D, -D), UDim2.fromOffset(W + 2 * D, math.max(0, r.y0 + D))
	voiles.bas.Position, voiles.bas.Size = UDim2.fromOffset(-D, r.y1), UDim2.fromOffset(W + 2 * D, math.max(0, H - r.y1 + D))
	voiles.gauche.Position, voiles.gauche.Size = UDim2.fromOffset(-D, r.y0), UDim2.fromOffset(math.max(0, r.x0 + D), math.max(0, r.y1 - r.y0))
	voiles.droite.Position, voiles.droite.Size = UDim2.fromOffset(r.x1, r.y0), UDim2.fromOffset(math.max(0, W - r.x1 + D), math.max(0, r.y1 - r.y0))
	for _, v in voiles do
		v.BackgroundTransparency = ombre
	end
	-- contour jaune vif, épais, qui respire
	cadre.Position, cadre.Size = UDim2.fromOffset(r.x0, r.y0), UDim2.fromOffset(r.x1 - r.x0, r.y1 - r.y0)
	local pulse = 0.5 + 0.5 * math.sin(temps * 4)
	contour.Thickness = 5 + 3 * pulse
	contour.Transparency = 0
	contour.Color = JAUNE:Lerp(Color3.new(1, 1, 0.85), 0.35 * pulse)
	-- onde qui s'élargit depuis le contour
	local phase = (temps / 1.1) % 1
	local e = 4 + 26 * phase
	onde.Position, onde.Size = UDim2.fromOffset(r.x0 - e, r.y0 - e), UDim2.fromOffset(r.x1 - r.x0 + 2 * e, r.y1 - r.y0 + 2 * e)
	traitOnde.Transparency = 0.15 + 0.85 * phase
	traitOnde.Thickness = 5 - 3 * phase
	-- bulle et flèche : sous l'élément s'il y a de la place, sinon au-dessus
	local cx = math.clamp((r.x0 + r.x1) / 2, 180, math.max(180, W - 180))
	local hauteurBulle = bulle.AbsoluteSize.Y
	local dessous = r.y1 + 110 + hauteurBulle < H - 10
	-- grosse flèche qui pique vers la cible (rebond franc + petit écrasement à l'impact)
	local cycle = math.abs(math.sin(temps * 3.4))
	local rebond = cycle * 16
	echelleFleche.Scale = 1 + 0.12 * (1 - cycle) * (1 - cycle)
	if dessous then
		fleche.Text = "▲"
		fleche.Position = UDim2.fromOffset((r.x0 + r.x1) / 2, r.y1 + 38 + rebond)
		bulle.Position = UDim2.fromOffset(cx, r.y1 + 92)
	else
		fleche.Text = "▼"
		fleche.Position = UDim2.fromOffset((r.x0 + r.x1) / 2, r.y0 - 38 - rebond)
		bulle.Position = UDim2.fromOffset(cx, math.max(8, r.y0 - 92 - hauteurBulle))
	end
	bulle.Visible = texteBulle.Text ~= ""
	-- manette : la sélection reste sur l'élément éclairé
	local t = UserInputService:GetLastInputType()
	if (t == Enum.UserInputType.Gamepad1 or t == Enum.UserInputType.Gamepad2) and c:IsA("GuiButton") and GuiService.SelectedObject ~= c then
		c.Selectable = true
		GuiService.SelectedObject = c
	end
end)

-- ================= API =================
function Focus.montrer(qui: string, objet: GuiObject, texte: string, options: {touches: {Enum.KeyCode}?, quitter: (() -> ())?}?)
	local libres = {}
	if options and options.touches then
		for _, k in options.touches do
			libres[k] = true
		end
	end
	local changeTouches = false
	for k in libres do
		if not touchesLibres[k] then changeTouches = true end
	end
	for k in touchesLibres do
		if not libres[k] then changeTouches = true end
	end
	if changeTouches and bloque then
		bloquer(false)
		touchesLibres = libres
		bloquer(affiche)
	else
		touchesLibres = libres
	end
	if cible ~= objet then
		if proprio == nil then rect = nil end
		cible = objet
		TweenService:Create(fleche, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {TextSize = 76}):Play()
	end
	proprio = qui
	texteBulle.Text = texte
	quitter = options and options.quitter
end

function Focus.retirer(qui: string?)
	if qui and proprio ~= qui then return end
	proprio, cible = nil, nil
	quitter = nil
	boutonQuitter.Visible = false
	texteBulle.Text = ""
	local sel = GuiService.SelectedObject
	if sel and not sel:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	montrerVoile(false)
	rect = nil
end

function Focus.proprietaire(): string?
	return proprio
end

return Focus
