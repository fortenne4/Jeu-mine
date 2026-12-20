--!strict
-- Boutique Robux · « À LA UNE » (07/12 ; habillage de la maquette d'Owen le 16/12) : carrousel en tête de la boutique (BoutiqueRobux.client).
-- Trois diapos violettes à cadre doré : Trésor de pièces, Rune Divine, Skins exclusifs. Grande icône (ImagesBoutique) ou épée 3D qui
-- tourne (IconesObjets) sur une lueur et des rayons, ruban d'accroche, titre doré, gros bouton. Les flèches et les points font
-- glisser la diapo sur le côté (l'icône de la nouvelle diapo rebondit) ; défilement seul toutes les 6 s, en pause au survol.
-- Visuel seulement : l'achat passe par ctx.acheter (le serveur décide) ; « DÉCOUVRIR » fait défiler jusqu'à la section.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local IconesOffres = require(script.Parent:WaitForChild("IconesOffres"))
local Images = require(script.Parent:WaitForChild("ImagesBoutique"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Offres = require(Partage:WaitForChild("OffresRobux"))
local Panoplies = require(Partage:WaitForChild("Panoplies"))
local T = UI.T

local BLANC = Color3.new(1, 1, 1)
local ENCRE = StyleGloire.ENCRE
local VERT_ROBUX = Color3.fromRGB(78, 206, 54)
local ORANGE = Color3.fromRGB(240, 150, 30)
local ROBUX = "\u{E002}"
local FAST = UI.FAST
local DUREE_DIAPO = 6

type Contexte = {
	defile: ScrollingFrame,
	ordre: number,
	boucles: {Tween},
	acheter: (cle: string) -> (),
	allerA: (ancre: string) -> (),
}

-- cle = offre (OffresRobux) ; aller = section où « DÉCOUVRIR » emmène (sinon achat direct)
local DIAPOS = {
	{cle = "PiecesL", ruban = "MEILLEURE VALEUR", couleur = Color3.fromRGB(214, 40, 40)},
	{cle = "RuneDivine", ruban = "NOUVEAU", couleur = Color3.fromRGB(150, 60, 220), aller = "runes"},
	{skin = true, ruban = "NOUVEAU", couleur = Color3.fromRGB(214, 40, 40), titre = "Skins exclusifs", aller = "skins"},
}

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function texte(props: {[string]: any}): TextLabel
	local max = props.TextSize or 22
	props.TextSize = nil
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.TextScaled = true
	props.Font = props.Font or Style.TITRE
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 7})})
end
local function contour(l: Instance, e: number?)
	creer("UIStroke", {Thickness = e or 2, Color = ENCRE, Transparency = 0.1, Parent = l})
end
local function boucle(boucles: {Tween}, o: Instance, duree: number, props: {[string]: any}, aller: boolean?)
	table.insert(boucles, TweenService:Create(o, TweenInfo.new(duree, if aller == false then Enum.EasingStyle.Linear else Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut, -1, aller ~= false), props))
end

local Module = {}

function Module.monter(ctx: Contexte)
	local boucles = ctx.boucles
	-- cadre : la diapo (coupée aux bords) puis la rangée de points
	local cadre = creer("Frame", {Name = "ALaUne", LayoutOrder = ctx.ordre, Size = UDim2.new(1, -8, 0, 260), BackgroundTransparency = 1, ZIndex = 4,
		Parent = ctx.defile})
	local fond = creer("Frame", {Name = "Fond", Size = UDim2.new(1, 0, 1, -24), BackgroundColor3 = Color3.fromRGB(110, 44, 170), ZIndex = 4, Parent = cadre},
		{coin(0.07), trait(ENCRE, 3.5)})
	StyleGloire.cadreOr(creer("Frame", {Name = "BordOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6),
		BackgroundTransparency = 1, ZIndex = 20, Parent = fond}, {coin(0.065)}), 3)
	local piste = creer("Frame", {Name = "Piste", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 4,
		Parent = fond}, {coin(0.07)})

	type Diapo = {cadre: Frame, bouton: TextButton?, texteBouton: TextLabel?, cle: string?, prix: number?, visuel: UIScale, gain: TextLabel?}
	local diapos: {Diapo} = {}
	local points: {TextButton} = {}

	for i, d in DIAPOS do
		local passe = if d.cle then Offres.pass(d.cle) else nil
		local def: any = passe or (if d.cle then Offres.produit(d.cle) else nil)
		if d.cle and not def then continue end
		local slide = creer("Frame", {Name = "Diapo" .. i, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(if i == 1 then 0 else 1, 0),
			BackgroundColor3 = Color3.fromRGB(120, 48, 186), ZIndex = 4, Parent = piste}, {coin(0.07), creer("UIGradient", {Rotation = 0,
			Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(200, 200, 200)), ColorSequenceKeypoint.new(0.32, BLANC),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 120, 120))})})})
		-- rayons dorés qui tournent derrière le visuel, lueur qui respire
		local roue = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.27, 0.5), Size = UDim2.fromScale(2.2, 2.2),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 4, Parent = slide})
		for k = 0, 9 do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.07, 0, 1, 0),
				Rotation = k * 18, BackgroundColor3 = Color3.fromRGB(255, 220, 140), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 4, Parent = roue},
				{creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})})
		end
		boucle(boucles, roue, 30, {Rotation = 360}, false)
		local lueur = Images.lueur(slide, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.27, 0.5), Size = UDim2.fromScale(1.5, 1.5),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, ImageColor3 = Color3.fromRGB(255, 200, 110), ImageTransparency = 0.2, ZIndex = 4})
		if lueur then boucle(boucles, lueur, 1.8 + i * 0.15, {ImageTransparency = 0.5}) end
		-- étincelles
		for k, p in {{0.08, 0.2, 0.1}, {0.47, 0.16, 0.08}, {0.44, 0.82, 0.07}, {0.12, 0.84, 0.06}, {0.96, 0.14, 0.07}} do
			local e = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(p[3], p[3]),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 7, Parent = slide})
			for _, l in {Vector2.new(0.2, 1), Vector2.new(1, 0.2)} do
				creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(l.X, l.Y),
					BackgroundColor3 = Color3.fromRGB(255, 240, 180), BorderSizePixel = 0, ZIndex = 7, Parent = e}, {coin(0.5)})
			end
			boucle(boucles, creer("UIScale", {Parent = e}), 0.7 + k * 0.2, {Scale = 0.3})
		end

		-- visuel : grande icône de la planche, épée 3D du skin le plus rare, ou ancienne vitrine
		local zone = creer("Frame", {Name = "Visuel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.27, 0.52), Size = UDim2.fromScale(1.08, 1.08),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 6, Parent = slide})
		local echelleVisuel = creer("UIScale", {Parent = zone})
		if d.skin then
			local pano = Panoplies.LISTE[#Panoplies.LISTE]
			local arme = pano and Panoplies.piece(pano, "Epee")
			if arme then
				Icones.epee(arme.modele, zone, {vitesse = 0.7, marge = 0.8})
			end
		else
			local icone = Images.offre(zone, def.cle, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 6})
			if icone then
				boucle(boucles, icone, 1.4, {Position = UDim2.fromScale(0.5, 0.46)})
			else
				IconesOffres.vitrine(zone, def, {estPasse = passe ~= nil, dore = true, boucles = boucles, ordre = i,
					props = {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 6}})
			end
		end

		-- ruban, titre doré, gros bouton
		local r = Style.ruban(slide, {Name = "Ruban", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.69, 0.2), Size = UDim2.fromScale(0.42, 0.2),
			ZIndex = 8}, d.ruban, d.couleur, 26, false)
		boucle(boucles, r, 0.8, {Rotation = 2})
		local titre = texte({Text = d.titre or def.nom, TextSize = 60, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.69, 0.45),
			Size = UDim2.fromScale(0.44, 0.25), ZIndex = 8, Parent = slide})
		StyleGloire.biseau(titre)
		contour(titre, 4)
		-- pièces : montant gagné à ton niveau, en gros sous le titre
		local gain: TextLabel? = nil
		if def and def.genre == "pieces" then
			titre.Position, titre.Size = UDim2.fromScale(0.69, 0.4), UDim2.fromScale(0.44, 0.19)
			local g = texte({Name = "Gain", Text = "", TextSize = 40, TextColor3 = Color3.fromRGB(255, 226, 120), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.69, 0.575), Size = UDim2.fromScale(0.44, 0.13), ZIndex = 8, Parent = slide})
			contour(g, 3)
			gain = g
		end
		-- téléphone : textes un peu moins larges, la flèche de droite ne les recouvre plus
		local largeTitre = titre.Size
		local function ajusterTextes()
			local l = if slide.AbsoluteSize.X < 560 then 0.38 else largeTitre.X.Scale
			titre.Size = UDim2.fromScale(l, largeTitre.Y.Scale)
			if gain then gain.Size = UDim2.fromScale(l, 0.13) end
		end
		slide:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajusterTextes)
		ajusterTextes()
		local vert = not d.aller
		local b = creer("TextButton", {Name = "Bouton", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.69, if gain then 0.79 else 0.75),
			Size = UDim2.fromScale(0.3, if gain then 0.23 else 0.26), BackgroundColor3 = if vert then VERT_ROBUX else ORANGE, ZIndex = 8, Parent = slide},
			{coin(0.3), trait(ENCRE, 3.5), creer("UISizeConstraint", {MaxSize = Vector2.new(300, 70)}),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(215, 215, 215)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 120, 120))})})})
		local anneau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8),
			BackgroundTransparency = 1, ZIndex = 8, Parent = b}, {coin(0.32)})
		StyleGloire.cadreOr(anneau, 3)
		creer("Frame", {Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.36), BackgroundColor3 = BLANC, BackgroundTransparency = 0.72,
			BorderSizePixel = 0, ZIndex = 9, Parent = b}, {coin(0.5)})
		Style.reflet(b, boucles, {z = 10, arrondi = 0.3, force = 0.6, duree = 0.8, pause = 1.4 + i * 0.2})
		local tb = texte({Text = if vert then ROBUX .. " " .. tostring(def.prix) else "DÉCOUVRIR  ›", TextSize = 44, TextColor3 = BLANC,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.84, 0.7), ZIndex = 11, Parent = b})
		contour(tb, 3)
		UI.reactif(b, 1.07)
		b.Activated:Connect(function()
			if d.aller then
				ctx.allerA(d.aller)
			elseif def then
				ctx.acheter(def.cle)
			end
		end)
		table.insert(diapos, {cadre = slide, bouton = if vert then b else nil, texteBouton = if vert then tb else nil, cle = def and def.cle,
			prix = def and def.prix, visuel = echelleVisuel, gain = gain})
	end

	-- points sous la diapo
	local barre = creer("Frame", {Name = "Points", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(0, #diapos * 28, 0, 16),
		BackgroundTransparency = 1, ZIndex = 21, Parent = cadre}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10)})})
	local courant = 1
	local enCours = false
	local derniereAction = os.clock()
	local function peindrePoints()
		for k, p in points do
			TweenService:Create(p, FAST, {Size = UDim2.fromOffset(if k == courant then 18 else 13, if k == courant then 18 else 13),
				BackgroundColor3 = if k == courant then Color3.fromRGB(255, 200, 50) else Color3.fromRGB(140, 104, 80)}):Play()
		end
	end
	-- la diapo actuelle part d'un côté, la nouvelle arrive de l'autre ; son visuel rebondit
	local function montrer(i: number, sens: number)
		if enCours or i == courant or not diapos[i] then return end
		enCours = true
		local ancien, nouveau = diapos[courant], diapos[i]
		nouveau.cadre.Position = UDim2.fromScale(sens, 0)
		local info = TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		TweenService:Create(ancien.cadre, info, {Position = UDim2.fromScale(-sens, 0)}):Play()
		local t = TweenService:Create(nouveau.cadre, info, {Position = UDim2.fromScale(0, 0)})
		t:Play()
		nouveau.visuel.Scale = 0.6
		TweenService:Create(nouveau.visuel, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		courant = i
		peindrePoints()
		t.Completed:Once(function()
			enCours = false
		end)
		UI.jouer("clic")
	end
	for k = 1, #diapos do
		local p = creer("TextButton", {Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(if k == 1 then 18 else 13, if k == 1 then 18 else 13), LayoutOrder = k,
			BackgroundColor3 = if k == 1 then Color3.fromRGB(255, 200, 50) else Color3.fromRGB(140, 104, 80), ZIndex = 21, Parent = barre}, {coin(0.5), trait(ENCRE, 2)})
		p.Activated:Connect(function()
			derniereAction = os.clock()
			montrer(k, if k > courant then 1 else -1)
		end)
		table.insert(points, p)
	end
	local function suivant(sens: number)
		local i = ((courant - 1 + sens) % #diapos) + 1
		montrer(i, sens)
	end
	-- flèches rondes, bord doré, chevron doré
	for _, s in {-1, 1} do
		local f = creer("TextButton", {Name = if s < 0 then "Precedent" else "Suivant", Text = "", AutoButtonColor = false,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(if s < 0 then 0 else 1, if s < 0 then 26 else -26, 0.5, -12), Size = UDim2.fromOffset(44, 44),
			BackgroundColor3 = Color3.fromRGB(60, 34, 18), ZIndex = 22, Parent = cadre}, {coin(0.5), creer("UIGradient", {Rotation = 90,
			Color = ColorSequence.new(BLANC, Color3.fromRGB(150, 150, 150))})})
		StyleGloire.cadreOr(f, 3)
		-- chevron dessiné (deux barres) : le glyphe « › » de la police n'était jamais centré dans le rond (18/12)
		for _, b in {{0.4, 45}, {0.6, -45}} do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, b[1]), Size = UDim2.fromScale(0.36, 0.12),
				Rotation = b[2] * s, BackgroundColor3 = Color3.fromRGB(255, 210, 80), BorderSizePixel = 0, ZIndex = 23, Parent = f},
				{coin(0.5), creer("UIStroke", {Thickness = 1.5, Color = Color3.fromRGB(70, 34, 6)})})
		end
		UI.reactif(f, 1.15)
		f.Activated:Connect(function()
			derniereAction = os.clock()
			UI.pop(f, 0.8)
			suivant(s)
		end)
	end
	local survol = false
	cadre.MouseEnter:Connect(function() survol = true end)
	cadre.MouseLeave:Connect(function() survol = false end)

	-- hauteur proportionnelle à la largeur (pixels « avant UIScale »)
	local function echelle(g: Instance): number
		local e = 1
		local o: Instance? = g
		while o do
			local u = o:FindFirstChildOfClass("UIScale")
			if u then e *= u.Scale end
			o = o.Parent
		end
		return math.max(e, 0.05)
	end
	local function ajuster()
		local l = ctx.defile.AbsoluteWindowSize.X / echelle(ctx.defile)
		if l < 60 then return end
		cadre.Size = UDim2.new(1, -8, 0, math.clamp(math.floor((l - 24) / 3.6), 150, 290) + 24)
	end
	ctx.defile:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(ajuster)
	task.defer(ajuster)

	local ouvert = false
	task.spawn(function()
		while true do
			task.wait(0.5)
			if ouvert and not survol and os.clock() - derniereAction >= DUREE_DIAPO then
				derniereAction = os.clock()
				suivant(1)
			end
		end
	end)

	local api = {cadre = cadre}
	function api.ouvert(o: boolean)
		ouvert = o
		derniereAction = os.clock()
		if o then task.defer(ajuster) end
	end
	function api.peindre(etat: any)
		for _, d in diapos do
			local montant = d.cle and etat and etat.montants and etat.montants[d.cle]
			if d.gain then
				d.gain.Text = if montant then "+" .. UI.milliers(montant) .. " pièces" else ""
			end
			if d.bouton and d.texteBouton and d.cle then
				local possede = etat and ((etat.passes and etat.passes[d.cle]) or (d.cle == "CarnetDore" and etat.carnetDore))
				d.texteBouton.Text = if possede then "✔ POSSÉDÉ" else ROBUX .. " " .. tostring(d.prix)
				d.bouton.BackgroundColor3 = if possede then T.Inactif else VERT_ROBUX
			end
		end
	end
	return api
end

return Module
