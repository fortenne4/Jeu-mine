--!strict
-- Icônes des offres Robux · MODULE CLIENT (05/12). Une seule source pour le dessin de chaque offre :
-- * la vitrine des cartes de la boutique (BoutiqueRobux.client.lua) ;
-- * les images des passes et produits sur le Creator Hub (rendues en Studio avec IconesOffres.rendu, puis importées),
--   pour que la fenêtre d'achat de Roblox montre le même dessin que le HUD.
-- Aucun emoji : dessins IconesCarnet ou vrais modèles 3D IconesObjets.
--   IconesOffres.vitrine(parent, def, {estPasse = true, dore = true, boucles = boucles, props = {...}}) → vitrine, boite, accent
--   IconesOffres.rendu(cle, numero?)  -- Studio : affiche l'image carrée de l'offre en plein écran sur fond vert (capture d'écran)
--   IconesOffres.rendu(nil)  -- retire l'image

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local ModelesOffres = require(script.Parent:WaitForChild("ModelesOffres"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local Offres = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("OffresRobux"))

local IconesOffres = {}

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local ENCRE = StyleGloire.ENCRE
local BRUN = Color3.fromRGB(56, 26, 6)

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end

-- Couleur d'accent et étiquette de coin par genre d'offre (les passes utilisent « pass »)
IconesOffres.GENRES = {
	pass = {Color3.fromRGB(255, 196, 72), "À VIE"},
	boost = {Color3.fromRGB(190, 110, 255), "BOOST"},
	pieces = {Color3.fromRGB(255, 150, 40), "PIÈCES"},
	carnet = {Color3.fromRGB(255, 214, 90), "SAISON"},
	serveur = {Color3.fromRGB(255, 120, 60), "SERVEUR"},
	pluie = {Color3.fromRGB(255, 120, 60), "SERVEUR"},
	butin = {Color3.fromRGB(90, 170, 255), "GROTTE"},
	reapparition = {Color3.fromRGB(255, 90, 140), "GROTTE"},
	groupe = {Color3.fromRGB(70, 190, 100), "GROUPE"},
	cor = {Color3.fromRGB(220, 60, 45), "ARÈNE"},
}

local function genreDe(def: any, estPasse: boolean): {any}
	return IconesOffres.GENRES[if estPasse then "pass" else def.genre] or IconesOffres.GENRES.pieces
end

-- Livre de la voie dorée (Passe du Mineur)
local function livre(parent: Instance): Frame
	local b = IconesCarnet.boite(parent)
	local f = IconesCarnet.forme
	f(b, 0.52, 0.94, 0.72, 0.08, NOIR, 1, {coin(0.5)}).BackgroundTransparency = 0.6
	f(b, 0.55, 0.52, 0.62, 0.78, Color3.fromRGB(250, 238, 210), 2, {coin(0.08), trait(BRUN, 2)}) -- pages
	for k = 1, 5 do
		f(b, 0.83, 0.2 + k * 0.1, 0.05, 0.012, Color3.fromRGB(190, 170, 140), 3)
	end
	f(b, 0.62, 0.9, 0.07, 0.16, Color3.fromRGB(70, 150, 255), 3, {trait(Color3.fromRGB(10, 30, 70), 1)}) -- marque-page
	f(b, 0.47, 0.49, 0.62, 0.8, Color3.fromRGB(160, 30, 44), 4, {coin(0.08), trait(BRUN, 2.5), creer("UIGradient", {Rotation = 60,
		Color = ColorSequence.new(BLANC, Color3.fromRGB(120, 120, 120))})}) -- couverture de cuir
	StyleGloire.biseau(f(b, 0.19, 0.49, 0.08, 0.8, BLANC, 5, {trait(BRUN, 1.5)}), 0) -- dos doré
	local cadre = f(b, 0.5, 0.49, 0.42, 0.6, BLANC, 5, {coin(0.12)})
	cadre.BackgroundTransparency = 1
	StyleGloire.cadreOr(cadre, 2)
	for _, p in {{0.22, 0.14}, {0.72, 0.14}, {0.22, 0.84}, {0.72, 0.84}} do
		StyleGloire.biseau(f(b, p[1], p[2], 0.1, 0.1, BLANC, 6, {coin(0.2), trait(BRUN, 1.2)}, 45), 45)
	end
	f(b, 0.5, 0.49, 0.17, 0.17, Color3.fromRGB(255, 200, 40), 6, {coin(0.2), trait(BRUN, 1.5), creer("UIGradient", {Rotation = 60,
		Color = ColorSequence.new(BLANC, Color3.fromRGB(150, 150, 150))})}, 45)
	f(b, 0.47, 0.45, 0.05, 0.05, BLANC, 7, {coin(0.5)}).BackgroundTransparency = 0.2
	f(b, 0.33, 0.3, 0.04, 0.36, BLANC, 7, {coin(0.5)}, 8).BackgroundTransparency = 0.65
	IconesCarnet.etincelle(b, UDim2.fromScale(0.86, 0.12), 0.26, 9)
	return b
end

local function petitePiece(boite: Frame, x: number, y: number, taille: number, z: number)
	local p = IconesCarnet.piece(boite)
	p.AnchorPoint, p.Position, p.Size, p.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(taille, taille), z
end

-- Pastille de texte sur l'icône (« 30 MIN », « 2 H », « ×1,5 ») : distingue des offres au même dessin.
-- Au-dessus de tous les calques des dessins IconesCarnet (ZIndex 13 et 14). x, y : centre ; l, h : taille (fractions de l'icône)
local function pastille(boite: Frame, texte: string, couleur: Color3, x: number, y: number, l: number, h: number)
	local p = IconesCarnet.forme(boite, x, y, l, h, couleur, 13, {coin(0.45), trait(ENCRE, 2.5),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(165, 165, 165))})})
	local t = creer("TextLabel", {Text = texte, TextScaled = true, Font = Style.TITRE, TextColor3 = BLANC, BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.84, 0.76), ZIndex = 14, Parent = p})
	local contourTexte: UIStroke = creer("UIStroke", {Thickness = 2, Color = ENCRE, Parent = t})
	local contourPastille = p:FindFirstChildOfClass("UIStroke")
	-- le contour suit la taille de l'icône (vitrine de boutique ou image de 900 px du Creator Hub)
	local function epaisseur()
		local h = p.AbsoluteSize.Y
		if h > 0 then
			contourTexte.Thickness = math.clamp(h / 18, 1.5, 6)
			if contourPastille then contourPastille.Thickness = math.clamp(h / 14, 2, 8) end
		end
	end
	p:GetPropertyChangedSignal("AbsoluteSize"):Connect(epaisseur)
	epaisseur()
end

local TAS = {PiecesS = 1, PiecesM = 2, PiecesL = 3}
-- Dessine l'icône d'une offre (passe ou produit) dans une boîte IconesCarnet
function IconesOffres.dessiner(boite: Frame, def: any)
	-- 07/12 : vrai modèle 3D (ModelesOffres) pour les offres de la boutique ; pastilles gardées par-dessus
	if ModelesOffres.existe(def.cle) then
		local vp = Icones.offre(def.cle, boite, {vitesse = 0.5, hauteur = 0.32, marge = 0.78})
		vp.ZIndex = 2
		vp.Ambient = Color3.fromRGB(140, 130, 122)
		vp.LightColor = Color3.fromRGB(255, 244, 225)
		if def.genre == "boost" then
			local s = def.s or 1800
			pastille(boite, if s >= 3600 then string.format("%d H", s // 3600) else string.format("%d MIN", s // 60), Color3.fromRGB(150, 70, 230),
				0.19, 0.84, 0.42, 0.26)
		elseif def.cle == "Benediction" then
			pastille(boite, "×" .. (string.gsub(tostring(def.mult or 1.5), "%.", ",")), Color3.fromRGB(235, 100, 40), 0.76, 0.86, 0.44, 0.24)
		end
		return
	end
	if def.cle == "VIP" then
		IconesCarnet.couronne(boite)
	elseif def.cle == "GrandSac" then
		Icones.bourse(boite, {vitesse = 0.7, hauteur = 0.2, marge = 0.85}).ZIndex = 2
	elseif def.cle == "VenteDistance" then
		Icones.lingot(Color3.fromRGB(255, 196, 60), boite, {vitesse = 0.7, hauteur = 0.35}).ZIndex = 2
		petitePiece(boite, 0.8, 0.78, 0.42, 3)
	elseif def.cle == "OutilsRenforces" then
		IconesCarnet.enclume(boite)
	elseif def.genre == "boost" then
		IconesCarnet.eclair(boite)
		-- durée (30 min et 2 h ont le même éclair) : à la place du sablier, le bandeau « ×2 » reste visible
		local s = def.s or 1800
		pastille(boite, if s >= 3600 then string.format("%d H", s // 3600) else string.format("%d MIN", s // 60), Color3.fromRGB(150, 70, 230),
			0.19, 0.78, 0.42, 0.31)
	elseif def.genre == "pieces" then
		IconesCarnet.tas(boite, TAS[def.cle] or 1)
	elseif def.genre == "carnet" then
		livre(boite)
	elseif def.cle == "Benediction" then
		IconesCarnet.couronne(boite) -- même couronne que le VIP : la pastille dit le multiplicateur
		pastille(boite, "×" .. (string.gsub(tostring(def.mult or 1.5), "%.", ",")), Color3.fromRGB(235, 100, 40), 0.72, 0.85, 0.5, 0.26)
	elseif def.genre == "pluie" then
		IconesCarnet.tas(boite, 3)
		for k, p in {{0.2, 0.15}, {0.5, 0.05}, {0.8, 0.18}} do
			petitePiece(boite, p[1], p[2], 0.22, 3 + k)
		end
	elseif def.cle == "FeteRoyale" then
		IconesCarnet.couronne(boite)
		for k, p in {{0.12, 0.2, 0.34}, {0.88, 0.16, 0.3}, {0.5, 0.02, 0.28}, {0.85, 0.85, 0.24}} do
			IconesCarnet.etincelle(boite, UDim2.fromScale(p[1], p[2]), p[3], 6 + k)
		end
	elseif def.genre == "butin" then -- Seconde chance : la gemme bleue du panneau « SECONDE CHANCE »
		IconesCarnet.gemme(boite, Color3.fromRGB(120, 205, 255))
		IconesCarnet.etincelle(boite, UDim2.fromScale(0.84, 0.16), 0.28, 8)
	elseif def.genre == "reapparition" then -- Réapparition : gemme de vie rose
		IconesCarnet.gemme(boite, Color3.fromRGB(255, 110, 160))
		IconesCarnet.etincelle(boite, UDim2.fromScale(0.16, 0.2), 0.26, 8)
		IconesCarnet.etincelle(boite, UDim2.fromScale(0.86, 0.72), 0.22, 9)
	elseif def.genre == "groupe" then -- Butin du groupe : vrai minerai d'or et pièces
		Icones.minerai("Gold", boite, {vitesse = 0.6, hauteur = 0.3, marge = 0.85}).ZIndex = 2
		petitePiece(boite, 0.2, 0.8, 0.3, 3)
		petitePiece(boite, 0.82, 0.78, 0.34, 4)
	elseif def.genre == "cor" then -- Cor de guerre : vraie épée du jeu
		Icones.epee("EpeeFer", boite, {vitesse = 0, marge = 0.8, hauteur = 0.04}).ZIndex = 2
		IconesCarnet.etincelle(boite, UDim2.fromScale(0.82, 0.18), 0.3, 8)
	else
		IconesCarnet.gemme(boite)
	end
end

export type OptionsVitrine = {
	estPasse: boolean?,
	dore: boolean?, -- rayons qui tournent et liseré d'or (offres de prestige)
	boucles: {Tween}?, -- animations lancées à l'ouverture de la boutique (sinon lancées tout de suite)
	ordre: number?, -- décale les rythmes d'une carte à l'autre
	etiquette: boolean?, -- étiquette de coin (« À VIE »…), vrai par défaut
	carre: boolean?, -- image carrée sans arrondi (rendu Creator Hub)
	props: {[string]: any}?,
}

-- Vitrine d'une offre : fond sombre teinté, halo qui respire, rayons (prestige), socle lumineux, icône, étiquette
function IconesOffres.vitrine(parent: Instance, def: any, opts: OptionsVitrine?): (Frame, Frame, Color3)
	local o: OptionsVitrine = opts or {}
	local genre = genreDe(def, o.estPasse == true)
	local accent: Color3 = genre[1]
	local ordre = o.ordre or 0
	local boucles: {Tween} = o.boucles or {}
	local props = table.clone(o.props or {})
	props.Name = props.Name or "Vitrine"
	props.BackgroundColor3 = accent:Lerp(NOIR, 0.8) -- 07/12 : fond plus profond, l'objet 3D ressort
	props.ZIndex = props.ZIndex or 5
	props.Parent = parent
	local enfants = {creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 150, 150), BLANC)})}
	if not o.carre then
		table.insert(enfants, coin(0.1))
		table.insert(enfants, trait(ENCRE, 2))
	end
	local vitrine = creer("Frame", props, enfants)
	local z = vitrine.ZIndex
	-- faisceau de lumière qui tombe d'en haut sur l'objet (projecteur de vitrine)
	creer("Frame", {Name = "Faisceau", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.55, 0.95),
		BackgroundColor3 = accent:Lerp(BLANC, 0.6), BorderSizePixel = 0, ZIndex = z, Parent = vitrine}, {creer("UIGradient", {Rotation = 90,
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.7, 0.88), NumberSequenceKeypoint.new(1, 1)})}),
		coin(0.5)}) -- un seul UIGradient par cadre : les bords adoucis viennent de l'arrondi
	local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.9, 0.9),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = z, Parent = vitrine}, {coin(0.5),
		creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1)})})})
	table.insert(boucles, TweenService:Create(halo, TweenInfo.new(1.5 + (ordre % 3) * 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{BackgroundTransparency = 0.5}))
	if o.dore then
		local roue = creer("Frame", {Name = "Rayons", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.95, 0.95),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = z, Parent = vitrine})
		for k = 0, 3 do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.1, 1), Rotation = k * 45,
				BackgroundColor3 = accent:Lerp(BLANC, 0.5), BorderSizePixel = 0, ZIndex = z, Parent = roue}, {creer("UIGradient", {Rotation = 90,
				Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1)})})})
		end
		table.insert(boucles, TweenService:Create(roue, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation = 360}))
	end
	local socle = Style.socle(vitrine, z, boucles, {Position = UDim2.fromScale(0.5, 0.97), Size = UDim2.fromScale(0.56, 0.22)})
	socle.teinter(accent)
	local boite = IconesCarnet.boite(vitrine, {Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.86, 0.86), ZIndex = z + 1})
	IconesOffres.dessiner(boite, def)
	if o.etiquette ~= false then
		local tag = creer("Frame", {Name = "Etiquette", Position = UDim2.fromScale(-0.03, 0.06), Size = UDim2.fromScale(0.4, 0.2), BackgroundColor3 = accent,
			ZIndex = z + 3, Parent = vitrine}, {coin(0.3), trait(ENCRE, 2), creer("UIGradient", {Rotation = 90,
			Color = ColorSequence.new(BLANC, Color3.fromRGB(160, 160, 160))})})
		local tagTexte = creer("TextLabel", {Text = genre[2], TextScaled = true, Font = Style.TITRE, TextColor3 = BLANC, BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.86, 0.72), ZIndex = z + 4, Parent = tag},
			{creer("UITextSizeConstraint", {MaxTextSize = 15, MinTextSize = 7})})
		creer("UIStroke", {Thickness = 1.5, Color = ENCRE, Transparency = 0.1, Parent = tagTexte})
	end
	if not o.boucles then
		for _, t in boucles do
			t:Play()
		end
	end
	return vitrine, boite, accent
end

-- Offres dorées (prestige) : passes, voie dorée, fête royale — comme dans la boutique
function IconesOffres.estDoree(def: any, estPasse: boolean): boolean
	return estPasse or def.genre == "carnet" or def.fete == true
end

-- ===== Rendu des images du Creator Hub (Studio) =====
-- Image carrée de 900 px au centre de l'écran sur fond vert pur (#00FF00), au-dessus de tout le HUD, animations figées
-- (halo au plus visible). La capture est recadrée sur ce qui n'est pas vert, puis réduite à 512 × 512.
local ecranRendu: ScreenGui? = nil
-- `numero` (facultatif) : autant de petits carrés rouges en bas à gauche, pour reconnaître l'offre sur une capture en rafale.
function IconesOffres.rendu(cle: string?, numero: number?)
	if ecranRendu then
		ecranRendu:Destroy()
		ecranRendu = nil
	end
	if not cle then return end
	local def, estPasse = Offres.pass(cle), true
	if not def then
		def, estPasse = Offres.produit(cle) :: any, false
	end
	assert(def, "offre inconnue : " .. tostring(cle))
	local ecran = creer("ScreenGui", {Name = "RenduOffre", IgnoreGuiInset = true, DisplayOrder = 10000, ResetOnSpawn = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui")})
	Style.polices(ecran)
	creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 255, 0), BorderSizePixel = 0, Parent = ecran})
	for k = 1, numero or 0 do
		creer("Frame", {Position = UDim2.new(0, 40 + k * 24, 1, -60), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.fromRGB(255, 0, 0),
			BorderSizePixel = 0, ZIndex = 3, Parent = ecran})
	end
	local boucles: {Tween} = {}
	IconesOffres.vitrine(ecran, def, {estPasse = estPasse, dore = IconesOffres.estDoree(def, estPasse), boucles = boucles, etiquette = false, carre = true,
		props = {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(900, 900), ZIndex = 2,
			ClipsDescendants = true}})
	ecranRendu = ecran
end

return IconesOffres
