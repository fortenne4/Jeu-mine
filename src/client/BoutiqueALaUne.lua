--!strict
-- Boutique Robux · « À LA UNE » (07/12) : grand carrousel en tête de la boutique (BoutiqueRobux.client).
-- Une diapo par offre mise en avant (skins exclusifs, VIP, trésor de pièces, fête royale, voie dorée) : fond teinté qui
-- respire, rayons qui tournent, grande vitrine (IconesOffres) ou épée 3D qui tourne (IconesObjets), pastille, titre,
-- 2 lignes et gros bouton prix. Défile seule toutes les 6 s (pause au survol), flèches et points cliquables.
-- Visuel seulement : l'achat passe par ctx.acheter (le serveur décide), « DÉCOUVRIR » fait défiler jusqu'aux skins.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local IconesOffres = require(script.Parent:WaitForChild("IconesOffres"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Offres = require(Partage:WaitForChild("OffresRobux"))
local Panoplies = require(Partage:WaitForChild("Panoplies"))
local T = UI.T

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local ENCRE = StyleGloire.ENCRE
local VERT_ROBUX = Color3.fromRGB(0, 176, 111)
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

-- Diapos : cle = offre (OffresRobux) ou nil pour la diapo des skins ; pastille = accroche
local DIAPOS = {
	{skin = true, pastille = "NOUVEAU", titre = "SKINS EXCLUSIFS", couleur = Color3.fromRGB(200, 36, 52),
		lignes = {"Assassin · Général-lion · Samouraï", "Armure complète et arme légendaire"}},
	{cle = "VIP", pastille = "LE PLUS POPULAIRE"},
	{cle = "PiecesL", pastille = "MEILLEURE VALEUR"},
	{cle = "FeteRoyale", pastille = "POUR TOUT LE SERVEUR"},
	{cle = "CarnetDore", pastille = "SAISON EN COURS"},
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
	local cadre = creer("Frame", {Name = "ALaUne", LayoutOrder = ctx.ordre, Size = UDim2.new(1, -8, 0, 240), BackgroundColor3 = Color3.fromRGB(20, 14, 10),
		ZIndex = 4, Parent = ctx.defile}, {coin(0.06), trait(ENCRE, 4)})
	StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6),
		BackgroundTransparency = 1, ZIndex = 20, Parent = cadre}, {coin(0.055)}), 2.5)
	local piste = creer("Frame", {Name = "Piste", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 4,
		Parent = cadre}, {coin(0.06)})
	-- ClipsDescendants coupe les diapos qui glissent ; chaque diapo a ses propres coins arrondis

	type Diapo = {cadre: Frame, bouton: TextButton?, texteBouton: TextLabel?, cle: string?, prix: number?}
	local diapos: {Diapo} = {}
	local points: {Frame} = {}

	for i, d in DIAPOS do
		local passe = if d.cle then Offres.pass(d.cle) else nil
		local def: any = passe or (if d.cle then Offres.produit(d.cle) else nil)
		if d.cle and not def then continue end
		local estPasse = passe ~= nil
		local accent: Color3 = d.couleur or IconesOffres.GENRES[if estPasse then "pass" else def.genre][1]
		local slide = creer("Frame", {Name = "Diapo" .. i, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(if i == 1 then 0 else 1, 0),
			BackgroundColor3 = accent:Lerp(NOIR, 0.55), ZIndex = 4, Parent = piste}, {coin(0.06), creer("UIGradient", {Rotation = 20,
			Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 60, 60)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(200, 200, 200)),
				ColorSequenceKeypoint.new(1, BLANC)})})})
		-- rayons qui tournent derrière le visuel, halo qui respire
		local roue = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.77, 0.5), Size = UDim2.fromScale(1.9, 1.9),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 4, Parent = slide})
		for k = 0, 7 do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.08, 0, 1, 0),
				Rotation = k * 22.5, BackgroundColor3 = accent:Lerp(BLANC, 0.35), BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 4, Parent = roue},
				{creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})})
		end
		boucle(boucles, roue, 26, {Rotation = 360}, false)
		local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.77, 0.5), Size = UDim2.fromScale(1.15, 1.15),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = accent:Lerp(BLANC, 0.25), BackgroundTransparency = 0.2, ZIndex = 4, Parent = slide},
			{coin(0.5), creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.85),
				NumberSequenceKeypoint.new(1, 1)}), Offset = Vector2.zero})})
		boucle(boucles, halo, 1.8 + i * 0.15, {BackgroundTransparency = 0.55})
		-- paillettes
		for k, p in {{0.58, 0.18, 0.12}, {0.95, 0.25, 0.09}, {0.62, 0.82, 0.08}, {0.93, 0.8, 0.11}} do
			local e = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(p[3], p[3]),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = 45, BackgroundColor3 = StyleGloire.OR_CLAIR, ZIndex = 7, Parent = slide}, {coin(0.15)})
			boucle(boucles, e, 0.8 + k * 0.22, {Size = UDim2.fromScale(p[3] * 0.3, p[3] * 0.3), BackgroundTransparency = 0.6})
		end

		-- visuel : épée 3D du skin le plus rare ou vitrine de l'offre
		if d.skin then
			local pano = Panoplies.LISTE[#Panoplies.LISTE]
			local arme = pano and Panoplies.piece(pano, "Epee")
			local zone = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.77, 0.5), Size = UDim2.fromScale(0.95, 0.95),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 6, Parent = slide})
			if arme then
				Icones.epee(arme.modele, zone, {vitesse = 0.7, marge = 0.8})
			end
		else
			local vitrine, boite = IconesOffres.vitrine(slide, def, {estPasse = estPasse, dore = true, boucles = boucles, ordre = i,
				props = {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.77, 0.5), Size = UDim2.fromScale(0.78, 0.78),
					SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 6}})
			vitrine.Rotation = -4
			boucle(boucles, vitrine, 2.4, {Rotation = 4})
			boucle(boucles, boite, 1.2, {Position = boite.Position + UDim2.fromScale(0, -0.04)})
		end

		-- textes : pastille, titre, lignes
		local pastille = creer("Frame", {Name = "Pastille", Position = UDim2.fromScale(0.045, 0.1), Size = UDim2.fromScale(0.3, 0.14), BackgroundColor3 = accent,
			ZIndex = 8, Parent = slide}, {coin(0.5), trait(ENCRE, 2.5), creer("UISizeConstraint", {MaxSize = Vector2.new(250, 34)})})
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(170, 170, 170)), Parent = pastille})
		local tp = texte({Text = d.pastille, TextSize = 20, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.fromScale(0.86, 0.72), ZIndex = 9, Parent = pastille})
		contour(tp, 2)
		boucle(boucles, pastille, 0.7, {Rotation = 2})
		Style.reflet(pastille, boucles, {z = 10, arrondi = 0.5, force = 0.6, duree = 0.7, pause = 2 + i * 0.3})
		local titre = texte({Text = d.titre or StyleNain.majuscules(def.nom), TextSize = 52, TextColor3 = BLANC, Position = UDim2.fromScale(0.045, 0.27),
			Size = UDim2.fromScale(0.54, 0.27), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Parent = slide})
		StyleGloire.biseau(titre)
		contour(titre, 3.5)
		local lignes = d.lignes or (def and def.lignes) or {}
		local l1 = texte({Text = lignes[1] or "", Font = Style.CORPS, TextSize = 22, TextColor3 = StyleGloire.OR_CLAIR, Position = UDim2.fromScale(0.045, 0.54),
			Size = UDim2.fromScale(0.52, 0.11), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Parent = slide})
		contour(l1, 2)
		local l2 = texte({Text = lignes[2] or "", Font = Style.CORPS, TextSize = 18, TextColor3 = StyleGloire.SOUS_TITRE, Position = UDim2.fromScale(0.045, 0.645),
			Size = UDim2.fromScale(0.52, 0.09), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8, Parent = slide})
		contour(l2, 1.5)

		-- gros bouton : prix (offre) ou « DÉCOUVRIR » (skins)
		local b = creer("TextButton", {Name = "Bouton", Text = "", AutoButtonColor = false, Position = UDim2.fromScale(0.045, 0.76),
			Size = UDim2.fromScale(0.3, 0.17), BackgroundColor3 = if d.skin then Color3.fromRGB(214, 150, 40) else VERT_ROBUX, ZIndex = 8, Parent = slide},
			{coin(0.3), trait(ENCRE, 3), creer("UISizeConstraint", {MaxSize = Vector2.new(260, 54)}),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 220, 220)), ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 130, 130))})})})
		local anneau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8),
			BackgroundTransparency = 1, ZIndex = 8, Parent = b}, {coin(0.32)})
		local anneauTrait = StyleGloire.cadreOr(anneau, 3)
		boucle(boucles, anneauTrait, 0.8, {Thickness = 1.2})
		creer("Frame", {Position = UDim2.fromScale(0.05, 0.1), Size = UDim2.fromScale(0.9, 0.34), BackgroundColor3 = BLANC, BackgroundTransparency = 0.78,
			BorderSizePixel = 0, ZIndex = 9, Parent = b}, {coin(0.5)})
		Style.reflet(b, boucles, {z = 10, arrondi = 0.3, force = 0.6, duree = 0.8, pause = 1.4 + i * 0.2})
		local tb = texte({Text = if d.skin then "DÉCOUVRIR  ›" else ROBUX .. " " .. tostring(def.prix), TextSize = 30, TextColor3 = BLANC,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.72), ZIndex = 11, Parent = b})
		contour(tb, 2.5)
		UI.reactif(b, 1.07)
		b.Activated:Connect(function()
			if d.skin then
				ctx.allerA("skins")
			elseif def then
				ctx.acheter(def.cle)
			end
		end)
		table.insert(diapos, {cadre = slide, bouton = if d.skin then nil else b, texteBouton = if d.skin then nil else tb, cle = def and def.cle,
			prix = def and def.prix})
	end

	-- points et flèches
	local barre = creer("Frame", {Name = "Points", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -12), Size = UDim2.new(0, #diapos * 22, 0, 12),
		BackgroundTransparency = 1, ZIndex = 21, Parent = cadre}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8)})})
	local courant = 1
	local enCours = false
	local derniereAction = os.clock()
	local function montrer(i: number, sens: number)
		if enCours or i == courant or not diapos[i] then return end
		enCours = true
		local ancien, nouveau = diapos[courant].cadre, diapos[i].cadre
		nouveau.Position = UDim2.fromScale(sens, 0)
		local info = TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		TweenService:Create(ancien, info, {Position = UDim2.fromScale(-sens, 0)}):Play()
		local t = TweenService:Create(nouveau, info, {Position = UDim2.fromScale(0, 0)})
		t:Play()
		courant = i
		for k, p in points do
			TweenService:Create(p, FAST, {Size = UDim2.fromOffset(if k == i then 26 else 10, 10),
				BackgroundColor3 = if k == i then StyleGloire.OR_CLAIR else Color3.fromRGB(120, 110, 100)}):Play()
		end
		t.Completed:Once(function()
			enCours = false
		end)
		UI.jouer("clic")
	end
	for k = 1, #diapos do
		local p = creer("TextButton", {Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(if k == 1 then 26 else 10, 10), LayoutOrder = k,
			BackgroundColor3 = if k == 1 then StyleGloire.OR_CLAIR else Color3.fromRGB(120, 110, 100), ZIndex = 21, Parent = barre}, {coin(0.5), trait(ENCRE, 2)})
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
	for _, s in {-1, 1} do
		local f = creer("TextButton", {Name = if s < 0 then "Precedent" else "Suivant", Text = if s < 0 then "‹" else "›", Font = Style.TITRE, TextScaled = true,
			TextColor3 = BLANC, AutoButtonColor = false, AnchorPoint = Vector2.new(if s < 0 then 0 else 1, 0.5),
			Position = UDim2.new(if s < 0 then 0 else 1, if s < 0 then 8 else -8, 0.5, 0), Size = UDim2.fromOffset(34, 34),
			BackgroundColor3 = Color3.fromRGB(30, 22, 16), BackgroundTransparency = 0.25, ZIndex = 21, Parent = cadre}, {coin(0.5), trait(StyleGloire.OR_MOYEN, 2)})
		UI.reactif(f, 1.15)
		f.Activated:Connect(function()
			derniereAction = os.clock()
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
		cadre.Size = UDim2.new(1, -8, 0, math.clamp(math.floor((l - 24) / 2.7), 170, 300))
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
