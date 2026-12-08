-- Style nain · MODULE CLIENT
-- Habillage commun des fenêtres et boutons récents (carnet, boutique, renaissance, cadeau du jour, guide) pour qu'ils
-- aient la même empreinte que le reste du jeu : cadre de bois sombre cerclé de fer, équerres et rivets, plaque de titre
-- gravée à l'or, intérieur de pierre chaude, boutons comme des lingots.
-- Écrans étroits (téléphone en paysage) : les fenêtres prennent presque tout l'écran.
--
-- StyleNain.fenetre(gui, {nom, titre, couleur?, taille?, max?}) → {voile, cadre, contenu, fermer, ouvrir(), fermerFenetre(),
--   estOuverte(), surFermeture (BindableEvent)} ; les enfants se posent dans `contenu` (échelle 0..1).
-- StyleNain.bouton(props, couleur) → TextButton « lingot » ; StyleNain.carte(props, dore?) → Frame de pierre rivetée.
-- StyleNain.estMobile() : écran tactile sans clavier, ou écran bas (< 520 px).

local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Manette = require(script.Parent:WaitForChild("Manette"))
local T = UI.T

local StyleNain = {}

local BOIS_CADRE = Color3.fromRGB(62, 38, 22)
local BOIS_SOMBRE = Color3.fromRGB(28, 17, 10)
local ENCRE = Color3.fromRGB(18, 10, 6)

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end

-- Majuscules avec accents (string.upper ne touche que l'ASCII)
local ACCENTS = {["à"] = "À", ["â"] = "Â", ["ä"] = "Ä", ["ç"] = "Ç", ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë", ["î"] = "Î",
	["ï"] = "Ï", ["ô"] = "Ô", ["ö"] = "Ö", ["ù"] = "Ù", ["û"] = "Û", ["ü"] = "Ü"}
function StyleNain.majuscules(t: string): string
	local r = string.upper(t)
	for min, maj in ACCENTS do
		r = string.gsub(r, min, maj)
	end
	return r
end

-- téléphone figé au lancement : la disposition ne change plus en cours de partie (ex. touche clavier dans l'émulateur)
local TELEPHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
function StyleNain.estMobile(): boolean
	local cam = workspace.CurrentCamera
	local h = if cam then cam.ViewportSize.Y else 1000
	return TELEPHONE or (h > 0 and h < 520)
end

-- Grain du bois (bandes claires / sombres irrégulières)
local function grain(rotation: number): UIGradient
	local cles = {}
	for i = 0, 10 do
		local v = if i % 2 == 0 then 1 - (i * 7 % 13) / 60 else 0.78 + (i * 5 % 9) / 60
		table.insert(cles, ColorSequenceKeypoint.new(i / 10, Color3.new(v, v * 0.96, v * 0.92)))
	end
	return creer("UIGradient", {Rotation = rotation, Color = ColorSequence.new(cles)})
end

-- Équerre de fer rivetée dans un coin (ax, ay = 0 ou 1)
local function equerre(parent: Instance, ax: number, ay: number)
	local e = creer("Frame", {AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, if ax == 0 then -4 else 4, ay, if ay == 0 then -4 else 4),
		Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, ZIndex = 8, Parent = parent})
	local fer = Color3.fromRGB(120, 120, 128)
	local function bande(pos: UDim2, taille: UDim2)
		creer("Frame", {Position = pos, Size = taille, BackgroundColor3 = fer, BorderSizePixel = 0, ZIndex = 8, Parent = e},
			{trait(T.FerSombre, 1.5), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(220, 220, 228), Color3.fromRGB(80, 80, 88))})})
	end
	bande(UDim2.new(ax, if ax == 0 then 0 else -34, ay, if ay == 0 then 0 else -10), UDim2.fromOffset(34, 10))
	bande(UDim2.new(ax, if ax == 0 then 0 else -10, ay, if ay == 0 then 0 else -34), UDim2.fromOffset(10, 34))
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(ax, if ax == 0 then 5 else -5, ay, if ay == 0 then 5 else -5),
		Size = UDim2.fromOffset(7, 7), BackgroundColor3 = T.Rivet, ZIndex = 9, Parent = e}, {coin(0.5), trait(T.FerSombre, 1)})
end

export type Fenetre = {
	voile: Frame,
	cadre: Frame,
	contenu: Frame,
	fermer: TextButton,
	titre: TextLabel,
	ouvrir: () -> (),
	fermerFenetre: () -> (),
	estOuverte: () -> boolean,
	surFermeture: BindableEvent,
}

function StyleNain.fenetre(gui: ScreenGui, o: {nom: string, titre: string, couleur: Color3?, taille: Vector2?, max: Vector2?}): Fenetre
	local accent = o.couleur or T.Or
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- les enfants s'affichent toujours au-dessus de leur cadre
	local taille = o.taille or Vector2.new(0.84, 0.76)
	local maxi = o.max or Vector2.new(1000, 580)
	local voile = creer("Frame", {Name = "Voile" .. o.nom, Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Voile, BackgroundTransparency = 0.35,
		Visible = false, Active = true, ZIndex = 1, Parent = gui},
		{creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0.05)})})})
	local cadre = creer("Frame", {Name = "Fenetre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromScale(taille.X, taille.Y), BackgroundColor3 = BOIS_CADRE, ZIndex = 2, Parent = voile},
		{coin(0.025), trait(ENCRE, 4), grain(8)})
	local contrainte = creer("UISizeConstraint", {MinSize = Vector2.new(320, 240), MaxSize = maxi, Parent = cadre})
	-- liseré intérieur clair (bois patiné) puis intérieur de pierre chaude
	local contenu = creer("Frame", {Name = "Contenu", Position = UDim2.new(0, 14, 0, 30), Size = UDim2.new(1, -28, 1, -44),
		BackgroundColor3 = Color3.fromRGB(46, 36, 30), ClipsDescendants = false, ZIndex = 3, Parent = cadre},
		{coin(0.02), trait(Color3.fromRGB(150, 104, 60), 1.5, 0.35), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(170, 158, 150)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(235, 218, 200)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 190, 140))})})})
	-- bandes de fer haut et bas
	UI.bandeFer(cadre, UDim2.new(0, 40, 0, 6), UDim2.new(1, -80, 0, 12), 6)
	UI.bandeFer(cadre, UDim2.new(0, 40, 1, -14), UDim2.new(1, -80, 0, 10), 6)
	for _, c in {{0, 0}, {1, 0}, {0, 1}, {1, 1}} do
		equerre(cadre, c[1], c[2])
	end
	-- plaque de titre gravée, à cheval sur le bord
	local plaque = creer("Frame", {Name = "Plaque", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(0.42, 0, 0, 46), BackgroundColor3 = BOIS_SOMBRE, ZIndex = 10, Parent = cadre},
		{coin(0.2), trait(accent, 3), creer("UISizeConstraint", {MinSize = Vector2.new(220, 40), MaxSize = Vector2.new(460, 52)}),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(110, 76, 44), Color3.fromRGB(40, 24, 14))})})
	UI.rivet(plaque, UDim2.new(0, 12, 0.5, 0), 0.22)
	UI.rivet(plaque, UDim2.new(1, -12, 0.5, 0), 0.22)
	local titre = UI.texte({Text = StyleNain.majuscules(o.titre), Font = Enum.Font.Fantasy, TextColor3 = accent, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(1, -44, 0.8, 0), ZIndex = 11, Parent = plaque}, 34)
	UI.dore(titre, 2)
	-- bouton de fermeture : sceau de fer à cœur rouge
	local fermer = creer("TextButton", {Name = "Fermer", Text = "X", Font = Enum.Font.Fantasy, TextScaled = true, TextColor3 = T.Parchemin,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.fromRGB(170, 44, 32),
		AutoButtonColor = true, ZIndex = 12, Parent = cadre}, {coin(0.5), trait(Color3.fromRGB(130, 130, 138), 4),
		creer("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)})})
	UI.reactif(fermer, 1.08)

	local ouvert = false
	local surFermeture = Instance.new("BindableEvent")
	local function ajuster()
		local mobile = StyleNain.estMobile()
		cadre.Size = if mobile then UDim2.fromScale(0.94, 0.82) else UDim2.fromScale(taille.X, taille.Y)
		cadre.Position = if mobile then UDim2.fromScale(0.5, 0.56) else UDim2.fromScale(0.5, 0.53)
		contrainte.MaxSize = if mobile then Vector2.new(4000, 4000) else maxi
	end
	local function fermerFenetre()
		if not ouvert then return end
		ouvert = false
		voile.Visible = false
		Curseur.liberer(o.nom, false)
		Manette.fermee(o.nom)
		surFermeture:Fire()
	end
	local function ouvrir()
		ajuster()
		if ouvert then return end
		ouvert = true
		voile.Visible = true
		Curseur.liberer(o.nom, true)
		Manette.ouverte(o.nom, cadre, fermerFenetre)
		UI.pop(cadre, 0.9)
		UI.jouer("page")
	end
	fermer.Activated:Connect(fermerFenetre)
	UserInputService.InputBegan:Connect(function(input, traite)
		if not traite and ouvert and input.KeyCode == Enum.KeyCode.Escape then
			fermerFenetre()
		end
	end)
	return {voile = voile, cadre = cadre, contenu = contenu, fermer = fermer, titre = titre, ouvrir = ouvrir, fermerFenetre = fermerFenetre,
		estOuverte = function() return ouvert end, surFermeture = surFermeture}
end

-- Bouton « lingot » : dégradé métallique, trait d'encre, texte cerné
function StyleNain.bouton(props: {[string]: any}, couleur: Color3, tailleTexte: number?): TextButton
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.BackgroundColor3 = couleur
	props.AutoButtonColor = true
	local b = creer("TextButton", props, {coin(0.25), trait(ENCRE, 3),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 220, 220)), ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 140, 140))})}),
		creer("UITextSizeConstraint", {MaxTextSize = tailleTexte or 26}),
		creer("UIPadding", {PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}),
		creer("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Thickness = 2, Color = ENCRE, Transparency = 0.2})})
	UI.reactif(b, 1.04)
	return b
end

-- Carte de pierre sombre au bord de fer, deux rivets en haut (dore : bois doré pour les offres de prestige)
function StyleNain.carte(props: {[string]: any}, dore: boolean?): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or (if dore then Color3.fromRGB(92, 64, 28) else Color3.fromRGB(58, 46, 38))
	local c = creer("Frame", props, {coin(0.08), trait(if dore then T.Or else Color3.fromRGB(110, 110, 118), 2),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 245, 235), Color3.fromRGB(150, 130, 115))})})
	UI.rivet(c, UDim2.new(0, 9, 0, 9), 0.06)
	UI.rivet(c, UDim2.new(1, -9, 0, 9), 0.06)
	return c
end

return StyleNain
