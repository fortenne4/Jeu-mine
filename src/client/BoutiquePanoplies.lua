--!strict
-- Boutique · PANOPLIES ET CODES (07/12) · ModuleScript client, monté par BoutiqueRobux.client.lua sous les offres.
-- Catalogue : Partage › Panoplies. Serveur : Robux.server.lua ({action = "panoplie", cle, type?} et {action = "code", code}).
-- * Une grande vitrine par panoplie : mannequin 3D qui tourne (vraies pièces ArmuresVoxels / ArmesVoxels) sur un socle
--   lumineux, rareté, défense totale et dégâts, les 4 pièces à l'unité (icône 3D, prix) et le pack complet avec l'économie.
-- * « Code secret » : champ de saisie + bouton ; un code valide débloque une panoplie (le serveur décide de tout).
-- Visuel seulement : prix, possession et achats viennent du serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Panoplies = require(Partage:WaitForChild("Panoplies"))
local T = UI.T

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local ENCRE = StyleGloire.ENCRE
local VERT_ROBUX = Color3.fromRGB(0, 176, 111)
local ROBUX = "\u{E002}"
local FAST = UI.FAST

local Module = {}

export type Contexte = {
	defile: ScrollingFrame, -- liste défilante de la boutique
	ordre: number, -- LayoutOrder de départ (4 valeurs utilisées)
	boucles: {Tween}, -- animations jouées fenêtre ouverte
	scene: GuiObject, -- fenêtre (célébration)
	action: (demande: {[string]: any}) -> any,
	toast: (string, boolean, string?) -> (),
	rafraichir: () -> (),
	section: (ordre: number, titre: string, couleur: Color3) -> Frame, -- ruban de section (renvoie la grille, inutile ici)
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
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 6})})
end
local function contour(l: Instance, e: number?)
	creer("UIStroke", {Thickness = e or 2, Color = ENCRE, Transparency = 0.1, Parent = l})
end
local function degrade(haut: Color3, bas: Color3, rotation: number?): UIGradient
	return creer("UIGradient", {Rotation = rotation or 90, Color = ColorSequence.new(haut, bas)})
end

-- ================= Mannequin 3D =================
local GRIS = Color3.fromRGB(62, 66, 78)
local POSES: {[string]: CFrame} = {Casque = CFrame.new(0, 3.6, 0), Plastron = CFrame.new(0, 2.2, 0), Jambieres = CFrame.new()}
local MAIN_D = CFrame.new(1.5, 0.95, -0.3) * CFrame.Angles(math.rad(-28), 0, math.rad(-8))
local MAIN_G = CFrame.new(-1.5, 0.95, -0.3) * CFrame.Angles(math.rad(-28), 0, math.rad(8))

local armuresMod: any = nil
local armesMod: any = nil
local function modules(): (any, any)
	if armuresMod == nil then
		local ok, m = pcall(require, Partage:WaitForChild("ArmuresVoxels") :: any)
		armuresMod = if ok then m else false
	end
	if armesMod == nil then
		local ok, m = pcall(require, Partage:WaitForChild("ArmesVoxels") :: any)
		armesMod = if ok then m else false
	end
	return armuresMod, armesMod
end

local function figer(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Trail") or d:IsA("Beam") then
			d:Destroy()
		end
	end
end

local function mannequin(pano: Panoplies.Panoplie): Model
	local m = Instance.new("Model")
	m.Name = "Mannequin"
	local function bloc(taille: Vector3, cf: CFrame)
		creer("Part", {Size = taille, CFrame = cf, Color = GRIS, Material = Enum.Material.SmoothPlastic, Anchored = true,
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth, Parent = m})
	end
	bloc(Vector3.new(1.15, 1.15, 1.15), CFrame.new(0, 3.6, 0))
	bloc(Vector3.new(2, 1.6, 1), CFrame.new(0, 2.2, 0))
	bloc(Vector3.new(2, 0.4, 1), CFrame.new(0, 1.2, 0))
	for _, s in {-1, 1} do
		bloc(Vector3.new(1, 2, 1), CFrame.new(1.5 * s, 2, 0))
		bloc(Vector3.new(1, 2.2, 1), CFrame.new(0.5 * s, -0.1, 0))
	end
	local armures, armes = modules()
	for _, pc in pano.pieces do
		local ok, piece = pcall(function(): Model?
			if pc.type == "Epee" then
				return if armes and armes.existe(pc.modele) then armes.construire(pc.modele) else nil
			end
			return if armures and armures.existe(pc.modele) then armures.construire(pc.modele) else nil
		end)
		if ok and piece then
			figer(piece)
			if pc.type == "Epee" then
				piece:PivotTo(MAIN_D)
				piece.Parent = m
				if pano.deuxMains then
					local g = piece:Clone()
					g:PivotTo(MAIN_G)
					g.Parent = m
				end
			else
				piece:PivotTo(POSES[pc.type] or CFrame.new())
				piece.Parent = m
			end
		end
	end
	return m
end

-- ================= Vitrines =================
type Vitrine = {pano: Panoplies.Panoplie, vp: ViewportFrame, camera: Camera, centre: Vector3, distance: number, angle: number,
	pret: boolean, boutonsPieces: {[string]: {bouton: TextButton, texte: TextLabel, sceau: TextLabel}},
	boutonPack: TextButton, textePack: TextLabel, barre: Frame, economie: Frame, carte: Frame}

function Module.monter(ctx: Contexte)
	local vitrines: {Vitrine} = {}
	local ouvert = false

	local function acheter(cle: string, typeObjet: string?)
		local r = ctx.action({action = "panoplie", cle = cle, type = typeObjet})
		if r and not r.ok and r.message then
			ctx.toast(r.message, false)
		end
	end

	ctx.section(ctx.ordre, "SKINS EXCLUSIFS", Color3.fromRGB(150, 22, 34)):Destroy()
	local liste = creer("Frame", {Name = "Panoplies", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = ctx.ordre + 1, ZIndex = 4, Parent = ctx.defile},
		{creer("UIListLayout", {Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder})})

	for rang, pano in Panoplies.LISTE do
		local defense, degats = 0, 0
		for _, pc in pano.pieces do
			if pc.type == "Epee" then degats = pc.valeur else defense += pc.valeur end
		end
		local clair = pano.accent:Lerp(BLANC, 0.35)
		local carte = creer("Frame", {Name = pano.cle, LayoutOrder = rang, Size = UDim2.new(1, -8, 0, 380), BackgroundColor3 = pano.fond,
			ZIndex = 4, Parent = liste}, {coin(0.045), trait(ENCRE, 4),
			creer("UIGradient", {Rotation = 25, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, pano.fond:Lerp(BLANC, 0.12)),
				ColorSequenceKeypoint.new(0.45, pano.fond), ColorSequenceKeypoint.new(1, pano.fond:Lerp(NOIR, 0.55))})})})
		-- liseré intérieur couleur de la panoplie qui respire, cadre or pour le plus rare
		local lis = creer("Frame", {Name = "Liseret", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ZIndex = 12, Parent = carte}, {coin(0.04)})
		local lisTrait = trait(pano.accent, 2.5, 0.1)
		lisTrait.Parent = lis
		table.insert(ctx.boucles, TweenService:Create(lisTrait, TweenInfo.new(1.4 + rang * 0.2, Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut, -1, true), {Transparency = 0.6}))
		Style.reflet(carte, ctx.boucles, {z = 11, arrondi = 0.045, force = 0.18, duree = 1.6, pause = 3.5 + rang * 0.6, rotation = 30})

		-- ----- Scène 3D (gauche) -----
		local scene = creer("Frame", {Name = "Scene", Position = UDim2.fromScale(0.012, 0.03), Size = UDim2.fromScale(0.34, 0.94),
			BackgroundColor3 = pano.fond:Lerp(NOIR, 0.6), ClipsDescendants = true, ZIndex = 5, Parent = carte},
			{coin(0.06), trait(ENCRE, 3)})
		-- halo de la couleur de la panoplie derrière le mannequin, qui pulse
		local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(1.1, 1.1),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = pano.lueur, BackgroundTransparency = 0.55, ZIndex = 5, Parent = scene},
			{coin(0.5), creer("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1)})})})
		table.insert(ctx.boucles, TweenService:Create(halo, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{BackgroundTransparency = 0.8, Size = UDim2.fromScale(0.95, 0.95)}))
		-- rayons qui tournent lentement
		local rayons = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(1.6, 1.6),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, ZIndex = 5, Parent = scene})
		for k = 0, 5 do
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.06, 0, 1, 0),
				Rotation = k * 30, BackgroundColor3 = pano.lueur, BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 5, Parent = rayons},
				{creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})})
		end
		table.insert(ctx.boucles, TweenService:Create(rayons, TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
			{Rotation = 360}))
		Style.socle(scene, 6, ctx.boucles, {Position = UDim2.fromScale(0.5, 0.99), Size = UDim2.fromScale(0.85, 0.2)})
		local vp = creer("ViewportFrame", {Name = "Mannequin", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7,
			Ambient = Color3.fromRGB(150, 140, 135), LightColor = Color3.fromRGB(255, 244, 226), LightDirection = Vector3.new(-0.6, -1, 0.8),
			Parent = scene})
		local camera = creer("Camera", {FieldOfView = 32, Parent = vp})
		vp.CurrentCamera = camera
		local chargement = texte({Text = "…", TextSize = 40, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.5, 0.2), ZIndex = 8, Parent = scene})
		chargement.Name = "Chargement"
		-- rareté (coin haut gauche de la scène)
		local badge = creer("Frame", {Name = "Rarete", Position = UDim2.fromScale(0.05, 0.035), Size = UDim2.fromScale(0.5, 0.085),
			BackgroundColor3 = pano.accent, ZIndex = 9, Parent = scene}, {coin(0.4), trait(ENCRE, 2.5), degrade(BLANC, Color3.fromRGB(150, 150, 150))})
		local tBadge = texte({Text = pano.rarete, TextSize = 18, TextColor3 = BLANC, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = badge})
		contour(tBadge, 2)
		Style.reflet(badge, ctx.boucles, {z = 11, arrondi = 0.4, force = 0.6, duree = 0.8, pause = 2 + rang * 0.4})

		-- ----- Fiche (droite) -----
		local fiche = creer("Frame", {Name = "Fiche", Position = UDim2.fromScale(0.37, 0.035), Size = UDim2.fromScale(0.615, 0.93),
			BackgroundTransparency = 1, ZIndex = 5, Parent = carte})
		local titre = texte({Text = "✦ " .. pano.titre .. " ✦", TextSize = 20, TextColor3 = clair, Size = UDim2.fromScale(1, 0.08),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = fiche})
		contour(titre, 2)
		local nom = texte({Text = StyleNain.majuscules(pano.nom), TextSize = 44, TextColor3 = BLANC, Position = UDim2.fromScale(0, 0.075),
			Size = UDim2.fromScale(1, 0.15), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = fiche})
		StyleGloire.biseau(nom)
		contour(nom, 3)
		local desc = texte({Text = pano.lignes[1] .. " · " .. pano.lignes[2], Font = Style.CORPS, TextSize = 18,
			Position = UDim2.fromScale(0, 0.23), Size = UDim2.fromScale(1, 0.07), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = fiche})
		contour(desc, 1.5)
		-- jetons de stats
		for k, info in {{"🛡 DÉFENSE  " .. UI.milliers(defense), Color3.fromRGB(50, 110, 190)},
			{"⚔ DÉGÂTS  " .. UI.milliers(degats) .. (if pano.deuxMains then " ×2 LAMES" else ""), Color3.fromRGB(190, 50, 40)}} do
			local jeton = creer("Frame", {Position = UDim2.fromScale((k - 1) * 0.36, 0.315), Size = UDim2.fromScale(0.34, 0.08),
				BackgroundColor3 = info[2], ZIndex = 6, Parent = fiche}, {coin(0.4), trait(ENCRE, 2.5), degrade(BLANC, Color3.fromRGB(140, 140, 140))})
			local tj = texte({Text = info[1], TextSize = 18, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
				Size = UDim2.fromScale(0.9, 0.8), ZIndex = 7, Parent = jeton})
			contour(tj, 2)
		end

		-- 4 pièces à l'unité
		local boutonsPieces = {}
		for k, typeObjet in Panoplies.ORDRE_TYPES do
			local pc = Panoplies.piece(pano, typeObjet)
			if not pc then continue end
			local tuile = creer("Frame", {Name = typeObjet, Position = UDim2.fromScale((k - 1) * 0.25, 0.42), Size = UDim2.new(0.25, -8, 0.36, 0),
				BackgroundColor3 = pano.fond:Lerp(NOIR, 0.45), ZIndex = 6, Parent = fiche}, {coin(0.1), trait(ENCRE, 2.5)})
			local lisT = trait(pano.accent, 1.5, 0.55)
			lisT.Parent = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -5, 1, -5),
				BackgroundTransparency = 1, ZIndex = 7, Parent = tuile}, {coin(0.09)})
			local zoneIcone = creer("Frame", {Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.5), BackgroundTransparency = 1,
				ZIndex = 7, Parent = tuile})
			local icone = if typeObjet == "Epee" then Icones.epee(pc.modele, zoneIcone, {vitesse = 0.8, marge = 0.85})
				else Icones.armure(pc.modele, zoneIcone, nil, {vitesse = 0.8, marge = 0.9})
			icone.ZIndex = 8
			local tn = texte({Text = pc.nom, Font = Style.CORPS, TextSize = 14, Position = UDim2.fromScale(0.05, 0.53), Size = UDim2.fromScale(0.9, 0.13),
				ZIndex = 8, Parent = tuile})
			contour(tn, 1.5)
			local ts = texte({Text = (if typeObjet == "Epee" then "⚔ " else "🛡 ") .. UI.milliers(pc.valeur), TextSize = 14, TextColor3 = clair,
				Position = UDim2.fromScale(0.05, 0.655), Size = UDim2.fromScale(0.9, 0.1), ZIndex = 8, Parent = tuile})
			contour(ts, 1.5)
			local b = creer("TextButton", {Name = "Acheter", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 0.965), Size = UDim2.fromScale(0.88, 0.19), BackgroundColor3 = VERT_ROBUX, ZIndex = 8, Parent = tuile},
				{coin(0.3), trait(ENCRE, 2.5), degrade(BLANC, Color3.fromRGB(140, 140, 140))})
			local tb = texte({Text = ROBUX .. " " .. pc.prix, TextSize = 18, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.9, 0.75), ZIndex = 9, Parent = b})
			contour(tb, 2)
			local sceau = texte({Text = "✔", TextSize = 30, TextColor3 = Color3.fromRGB(120, 230, 120), AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(0.97, 0.03), Size = UDim2.fromScale(0.3, 0.2), Visible = false, ZIndex = 9, Parent = tuile})
			contour(sceau, 2)
			UI.reactif(b, 1.06)
			b.Activated:Connect(function()
				acheter(pano.cle, typeObjet)
			end)
			local echelle = creer("UIScale", {Parent = tuile})
			tuile.MouseEnter:Connect(function()
				TweenService:Create(echelle, FAST, {Scale = 1.05}):Play()
				TweenService:Create(lisT, FAST, {Transparency = 0}):Play()
			end)
			tuile.MouseLeave:Connect(function()
				TweenService:Create(echelle, FAST, {Scale = 1}):Play()
				TweenService:Create(lisT, FAST, {Transparency = 0.55}):Play()
			end)
			boutonsPieces[typeObjet] = {bouton = b, texte = tb, sceau = sceau}
		end

		-- pack complet : grand lingot doré + économie barrée
		local unites = Panoplies.prixUnites(pano)
		local remise = math.floor((1 - pano.prix / unites) * 100 + 0.5)
		local pack = creer("TextButton", {Name = "Pack", Text = "", AutoButtonColor = false, Position = UDim2.fromScale(0, 0.815),
			Size = UDim2.fromScale(0.66, 0.17), BackgroundColor3 = VERT_ROBUX, ZIndex = 7, Parent = fiche},
			{coin(0.3), trait(ENCRE, 3), degrade(BLANC, Color3.fromRGB(120, 120, 120))})
		local anneau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8),
			BackgroundTransparency = 1, ZIndex = 7, Parent = pack}, {coin(0.32)})
		local anneauTrait = StyleGloire.cadreOr(anneau, 3)
		table.insert(ctx.boucles, TweenService:Create(anneauTrait, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{Thickness = 5}))
		creer("Frame", {Position = UDim2.fromScale(0.03, 0.1), Size = UDim2.fromScale(0.94, 0.35), BackgroundColor3 = BLANC,
			BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 8, Parent = pack}, {coin(0.5)})
		Style.reflet(pack, ctx.boucles, {z = 9, arrondi = 0.3, force = 0.6, duree = 0.9, pause = 1.6 + rang * 0.3})
		local textePack = texte({Text = "", TextSize = 30, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53),
			Size = UDim2.fromScale(0.92, 0.72), ZIndex = 10, Parent = pack})
		contour(textePack, 2.5)
		UI.reactif(pack, 1.04)
		pack.Activated:Connect(function()
			acheter(pano.cle, nil)
		end)
		local economie = creer("Frame", {Name = "Economie", Position = UDim2.fromScale(0.69, 0.815), Size = UDim2.fromScale(0.31, 0.17),
			BackgroundTransparency = 1, ZIndex = 7, Parent = fiche})
		local avant = texte({Text = "Au détail : " .. ROBUX .. " " .. unites, Font = Style.CORPS, TextSize = 16, TextColor3 = Color3.fromRGB(205, 190, 175),
			Size = UDim2.fromScale(1, 0.42), ZIndex = 8, Parent = economie})
		contour(avant, 1.5)
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.9, 0, 0, 2),
			BackgroundColor3 = Color3.fromRGB(230, 60, 60), BorderSizePixel = 0, ZIndex = 9, Parent = avant})
		local etiquette = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.8, 0.54),
			BackgroundColor3 = Color3.fromRGB(214, 40, 40), Rotation = -4, ZIndex = 8, Parent = economie},
			{coin(0.3), trait(ENCRE, 2.5), degrade(BLANC, Color3.fromRGB(150, 150, 150))})
		local te = texte({Text = "-" .. remise .. " %", TextSize = 26, TextColor3 = BLANC, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = etiquette})
		StyleGloire.biseau(te)
		contour(te, 2.5)
		table.insert(ctx.boucles, TweenService:Create(etiquette, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{Rotation = 4}))

		table.insert(vitrines, {pano = pano, vp = vp, camera = camera, centre = Vector3.new(0, 2, 0), distance = 14, angle = rang * 1.3,
			pret = false, boutonsPieces = boutonsPieces, boutonPack = pack, textePack = textePack, barre = anneau, economie = economie,
			carte = carte})
	end

	-- ================= Code secret =================
	ctx.section(ctx.ordre + 2, "CODE SECRET", Color3.fromRGB(70, 40, 130)):Destroy()
	local panneau = creer("Frame", {Name = "Code", LayoutOrder = ctx.ordre + 3, Size = UDim2.new(1, -8, 0, 130), BackgroundColor3 = Color3.fromRGB(34, 26, 46),
		ZIndex = 4, Parent = ctx.defile}, {coin(0.12), trait(ENCRE, 4),
		creer("UIGradient", {Rotation = 15, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 70, 170)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(60, 36, 96)), ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 16, 34))})})})
	StyleGloire.cadreOr(creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -10, 1, -10),
		BackgroundTransparency = 1, ZIndex = 9, Parent = panneau}, {coin(0.11)}), 2)
	Style.reflet(panneau, ctx.boucles, {z = 8, arrondi = 0.12, force = 0.2, duree = 1.4, pause = 4, rotation = 15})
	local cle = texte({Text = "🗝", TextSize = 60, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.07, 0.5), Size = UDim2.fromScale(0.1, 0.8),
		ZIndex = 6, Parent = panneau})
	table.insert(ctx.boucles, TweenService:Create(cle, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Rotation = 15}))
	local tCode = texte({Text = "TU AS UN CODE ?", TextSize = 28, TextColor3 = BLANC, Position = UDim2.fromScale(0.13, 0.1), Size = UDim2.fromScale(0.3, 0.42),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = panneau})
	StyleGloire.biseau(tCode)
	contour(tCode, 2.5)
	local retour = texte({Text = "Entre-le ici pour débloquer une récompense.", Font = Style.CORPS, TextSize = 16, Position = UDim2.fromScale(0.13, 0.52),
		Size = UDim2.fromScale(0.3, 0.36), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = panneau})
	contour(retour, 1.5)
	local champ = creer("Frame", {Position = UDim2.fromScale(0.45, 0.2), Size = UDim2.fromScale(0.32, 0.6), BackgroundColor3 = Color3.fromRGB(16, 12, 22),
		ZIndex = 6, Parent = panneau}, {coin(0.3), trait(ENCRE, 3)})
	local lisChamp = trait(Color3.fromRGB(170, 120, 255), 2, 0.4)
	lisChamp.Parent = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6),
		BackgroundTransparency = 1, ZIndex = 7, Parent = champ}, {coin(0.3)})
	local saisie: TextBox = creer("TextBox", {Name = "Saisie", Text = "", PlaceholderText = "Entre un code…", ClearTextOnFocus = false,
		Font = Style.TITRE, TextScaled = true, TextColor3 = BLANC, PlaceholderColor3 = Color3.fromRGB(140, 120, 170), BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.62), ZIndex = 8, Parent = champ},
		{creer("UITextSizeConstraint", {MaxTextSize = 26, MinTextSize = 8})})
	saisie.Focused:Connect(function()
		TweenService:Create(lisChamp, FAST, {Transparency = 0, Thickness = 3}):Play()
	end)
	saisie.FocusLost:Connect(function()
		TweenService:Create(lisChamp, FAST, {Transparency = 0.4, Thickness = 2}):Play()
	end)
	local valider = creer("TextButton", {Name = "Valider", Text = "", AutoButtonColor = false, Position = UDim2.fromScale(0.79, 0.2),
		Size = UDim2.fromScale(0.18, 0.6), BackgroundColor3 = Color3.fromRGB(230, 170, 40), ZIndex = 6, Parent = panneau},
		{coin(0.3), trait(ENCRE, 3), degrade(BLANC, Color3.fromRGB(140, 120, 100))})
	local tValider = texte({Text = "VALIDER", TextSize = 26, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.86, 0.7), ZIndex = 8, Parent = valider})
	contour(tValider, 2.5)
	Style.reflet(valider, ctx.boucles, {z = 7, arrondi = 0.3, force = 0.6, duree = 0.8, pause = 2.2})
	UI.reactif(valider, 1.06)
	local enCours = false
	local function envoyer()
		local code = saisie.Text
		if enCours or #code == 0 then return end
		enCours = true
		local r = ctx.action({action = "code", code = code})
		enCours = false
		if r and r.ok then
			saisie.Text = ""
			retour.Text = tostring(r.message or "Code accepté !")
			retour.TextColor3 = Color3.fromRGB(140, 240, 140)
			ctx.toast(tostring(r.message or "Code accepté !"), true)
			UI.jouer("succes")
			UI.celebrer(ctx.scene, T.Or, "DÉBLOQUÉ !")
			Style.pluiePieces(ctx.scene, Vector2.new(0.5, 0.6), 30, 40)
			ctx.rafraichir()
		else
			retour.Text = tostring(r and r.message or "Réessaie dans un instant")
			retour.TextColor3 = Color3.fromRGB(255, 120, 110)
			UI.jouer("metal")
			-- le champ tremble
			local x = champ.Position
			for k = 1, 4 do
				TweenService:Create(champ, TweenInfo.new(0.04), {Position = x + UDim2.fromOffset(if k % 2 == 0 then -6 else 6, 0)}):Play()
				task.wait(0.04)
			end
			champ.Position = x
		end
	end
	valider.Activated:Connect(envoyer)
	saisie.FocusLost:Connect(function(entree)
		if entree then envoyer() end
	end)

	-- ================= Hauteur des cartes =================
	-- Proportions fixes (largeur / hauteur) calculées à la main : un UIAspectRatioConstraint sur une hauteur 0 écrasait
	-- les cartes à rien. La hauteur est en pixels « avant UIScale » de la fenêtre, d'où la division par l'échelle.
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
	local function ajusterHauteurs()
		local l = ctx.defile.AbsoluteWindowSize.X / echelle(ctx.defile)
		if l < 60 then return end
		local largeur = l - 24
		for _, v in vitrines do
			v.carte.Size = UDim2.new(1, -8, 0, math.floor(largeur / 2.25))
		end
		panneau.Size = UDim2.new(1, -8, 0, math.clamp(math.floor(largeur / 6.5), 90, 150))
	end
	ctx.defile:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(ajusterHauteurs)
	task.defer(ajusterHauteurs)

	-- ================= Rotation des mannequins =================
	local function construire(v: Vitrine)
		if v.pret then return end
		v.pret = true
		task.spawn(function()
			local m = mannequin(v.pano)
			local cf, taille = m:GetBoundingBox()
			v.centre = cf.Position
			local rayon = math.max(taille.Y * 0.5, taille.X * 0.42)
			v.distance = rayon / math.tan(math.rad(v.camera.FieldOfView / 2)) * 1.05
			m.Parent = v.vp
			local ch = v.vp.Parent and v.vp.Parent:FindFirstChild("Chargement")
			if ch then ch:Destroy() end
		end)
	end
	local function visibleDansListe(g: GuiObject): boolean
		local d = ctx.defile
		local haut, bas = d.AbsolutePosition.Y, d.AbsolutePosition.Y + d.AbsoluteWindowSize.Y
		return g.AbsolutePosition.Y + g.AbsoluteSize.Y > haut and g.AbsolutePosition.Y < bas
	end
	RunService.RenderStepped:Connect(function(dt)
		if not ouvert then return end
		for _, v in vitrines do
			if visibleDansListe(v.carte) then
				construire(v)
				v.angle += dt * 0.55
				local pos = v.centre + Vector3.new(math.sin(v.angle) * v.distance, v.distance * 0.12, -math.cos(v.angle) * v.distance)
				v.camera.CFrame = CFrame.lookAt(pos, v.centre)
			end
		end
	end)

	local api = {}
	function api.ouvert(o: boolean)
		ouvert = o
		if o then task.defer(ajusterHauteurs) end
	end
	function api.peindre(etat: any)
		local poss = etat and etat.panoplies or {}
		for _, v in vitrines do
			local p = poss[v.pano.cle] or {}
			local tout = true
			for typeObjet, b in v.boutonsPieces do
				local a = p[typeObjet] == true
				tout = tout and a
				local pc = Panoplies.piece(v.pano, typeObjet)
				b.texte.Text = if a then "POSSÉDÉ" else ROBUX .. " " .. (if pc then pc.prix else 0)
				b.bouton.BackgroundColor3 = if a then T.Inactif else VERT_ROBUX
				b.sceau.Visible = a
			end
			v.textePack.Text = if tout then "✔ PANOPLIE COMPLÈTE" else "PACK COMPLET  " .. ROBUX .. " " .. v.pano.prix
			v.boutonPack.BackgroundColor3 = if tout then T.Inactif else VERT_ROBUX
			v.barre.Visible = not tout
			v.economie.Visible = not tout
		end
	end
	return api
end

return Module
