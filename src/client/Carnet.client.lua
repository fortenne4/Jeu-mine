-- Carnet saisonnier · SCRIPT CLIENT (refonte de l'économie, phase 3b ; habillage « Gloire des mineurs » le 30/11)
-- Serveur : Carnet.lua et CarnetJeu.server.lua (remote « CarnetAction », événement « CarnetMaj », attributs « Carnet… »).
-- * bouton « Carnet » dans le rail du HUD (RailHUD) : niveau, barre d'XP, pastille rouge des récompenses à récupérer ;
-- * fenêtre au style nain (StyleNain) : médaillon du niveau à rayons tournants, titre de saison doré, compte à rebours,
--   barre d'XP rivetée avec reflet qui balaie ;
-- * 30 paliers sur deux voies : voie libre (pierre et fer) et voie dorée (bande d'or, reflet qui balaie, étincelles,
--   cartes cerclées d'or au liseré tournant). Rail central avec médaillons des niveaux, colonne du niveau en cours éclairée ;
-- * logos dessinés (IconesCarnet) : pièce d'or gravée, tas de pièces selon le montant, vente ×2, enclume ; minerais en 3D
--   (IconesObjets, vrais modèles du jeu) ;
-- * états : récupérable (halo qui pulse, étiquette « PRÊT »), verrouillé (voilé + cadenas), récupéré (sceau coché) ;
-- * récupération : sceaux qui tombent, gerbe sur chaque carte et pièces qui volent jusqu'au médaillon.
-- Les cartes sont des boutons (souris, tactile, manette) : carte prête = « Tout récupérer », carte dorée verrouillée = achat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Dessins = require(script.Parent:WaitForChild("IconesCarnet"))
local Forge = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Forge"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CarnetSaison"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 19
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local NIVEAUX = 30
local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local OR_PALE = Color3.fromRGB(255, 232, 160)
local ENCRE = Color3.fromRGB(18, 10, 6)
-- couleur de chaque genre de récompense (liseré, halo du socle, texte)
local TEINTES = {
	pieces = T.Or,
	minerais = Color3.fromRGB(120, 205, 255),
	boost = Color3.fromRGB(196, 130, 255),
	reparation = Color3.fromRGB(130, 226, 140),
}
local GRAND = Color3.fromRGB(255, 140, 40)

-- nom affiché d'un minerai → identifiant (le serveur n'envoie que le texte « 3 Fer + 2 Or »)
local NOM_VERS_ID: {[string]: string} = {}
for id, m in Forge.MINERAIS do
	NOM_VERS_ID[(m :: any).nom or id] = id
end

local function creer(classe: string, props: {[string]: any}, enfants: {Instance}?): any
	return UI.creer(classe, props, enfants)
end
local function coin(r: number): UICorner
	return creer("UICorner", {CornerRadius = UDim.new(r, 0)})
end
local function trait(c: Color3, e: number, tr: number?): UIStroke
	return creer("UIStroke", {Color = c, Thickness = e, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
-- Polices : LuckiestGuy (titres, niveaux, montants : grosse, ronde, très lisible), FredokaOne (phrases)
local POLICE = Enum.Font.LuckiestGuy
local CORPS = Enum.Font.FredokaOne
local function texte(props: {[string]: any}): TextLabel
	local max = math.floor((props.TextSize or 22) * 1.35)
	props.TextSize = nil
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.TextScaled = true
	local f = props.Font
	props.Font = if f == Enum.Font.GothamBold then CORPS elseif f == nil or f == Enum.Font.GothamBlack or f == Enum.Font.Fantasy then POLICE else f
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 7})})
end
local function cerne(l: TextLabel, e: number?)
	creer("UIStroke", {Thickness = e or 2, Color = ENCRE, Transparency = 0, LineJoinMode = Enum.LineJoinMode.Round, Parent = l})
end
-- Ombre portée d'un texte (copie sombre décalée, suit le texte)
local function ombreTexte(l: TextLabel, dx: number?, dy: number?)
	local o = l:Clone()
	for _, e in o:GetChildren() do
		if not e:IsA("UITextSizeConstraint") then e:Destroy() end
	end
	o.Name = "Ombre"
	o.TextColor3 = Color3.new(0, 0, 0)
	o.TextTransparency = 0.45
	o.Position = l.Position + UDim2.fromOffset(dx or 2, dy or 4)
	o.ZIndex = math.max(0, l.ZIndex - 1)
	o.Parent = l.Parent
	l:GetPropertyChangedSignal("Text"):Connect(function()
		o.Text = l.Text
	end)
	l:GetPropertyChangedSignal("Visible"):Connect(function()
		o.Visible = l.Visible
	end)
end
local function degradeT(cles: {{number}}, rotation: number?): UIGradient
	local k = {}
	for _, c in cles do
		table.insert(k, NumberSequenceKeypoint.new(c[1], c[2]))
	end
	return creer("UIGradient", {Rotation = rotation or 0, Transparency = NumberSequence.new(k)})
end
-- bande de lumière transparente (reflet qui balaie : on fait glisser son Offset de -1 à 1)
local function bandeReflet(force: number): UIGradient
	return degradeT({{0, 1}, {0.4, 1}, {0.5, 1 - force}, {0.6, 1}, {1, 1}}, 18)
end
local function duree(s: number): string
	s = math.max(0, s)
	local j, h = s // 86400, (s % 86400) // 3600
	if j > 0 then return string.format("%d j %d h", j, h) end
	return string.format("%d h %02d min", h, (s % 3600) // 60)
end

-- Boucles infinies (rayons, reflets, étincelles, pulsation) : jouées seulement fenêtre ouverte
local boucles: {Tween} = {}
local function boucle(o: Instance, info: TweenInfo, props: {[string]: any})
	UI.boucle(o, info, props, boucles)
end
local function infiniLent(d: number, delai: number?): TweenInfo
	return TweenInfo.new(d, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, delai or 0)
end

-- ================= Bouton du HUD =================
local rail = RailHUD.bouton({nom = "Carnet", ordre = 1, icone = "⭐", texte = "PASSE DU MINEUR · NIV 0"})
rail.visible(false)
local bouton = rail.bouton

-- ================= Fenêtre =================
local F = StyleNain.fenetre(gui, {nom = "Carnet", titre = "Passe de combat du Mineur", max = Vector2.new(1100, 620)})
local fenetre = F.contenu
local COL_G = 0.125 -- largeur de la colonne de gauche (médaillon, bannières des voies)
F.titre.Font = POLICE

-- ombre portée de la fenêtre (deux couches, suit la taille du cadre)
do
	local ombres = {}
	for k, tr in {0.45, 0.75} do
		ombres[k] = creer("Frame", {Name = "OmbreFenetre", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = NOIR, BackgroundTransparency = tr,
			BorderSizePixel = 0, ZIndex = 1, Parent = F.voile}, {coin(0.04)})
	end
	local function suivre()
		local a = F.cadre.AbsoluteSize
		for k, o in ombres do
			o.Position = F.cadre.Position + UDim2.fromOffset(6 * k, 10 * k)
			o.Size = UDim2.fromOffset(a.X + 10 * k, a.Y + 10 * k)
		end
	end
	F.cadre:GetPropertyChangedSignal("AbsoluteSize"):Connect(suivre)
	F.cadre:GetPropertyChangedSignal("Position"):Connect(suivre)
	suivre()
end

-- liseré d'or biseauté autour du bois, coins ornés (médaillon d'or, gemme rouge, volutes), rangées de rivets d'or
do
	local cadre = F.cadre
	local lis = creer("Frame", {Name = "LisereOr", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1,
		ZIndex = 7, Parent = cadre}, {coin(0.022)})
	StyleGloire.cadreOr(lis, 2)
	for _, c in {{0, 0}, {1, 0}, {0, 1}, {1, 1}} do
		local o = Dessins.boite(cadre, {Name = "CoinOrne", Position = UDim2.new(c[1], if c[1] == 0 then 16 else -16, c[2], if c[2] == 0 then 16 else -16),
			Size = UDim2.fromOffset(40, 40), ZIndex = 10})
		for k = 0, 3 do -- volutes
			local a = k * math.pi / 2 + math.pi / 4
			Dessins.forme(o, 0.5 + math.cos(a) * 0.36, 0.5 + math.sin(a) * 0.36, 0.3, 0.3, BLANC, 1, {coin(0.5), trait(StyleGloire.OR_MOYEN, 2)}).BackgroundTransparency = 1
		end
		StyleGloire.biseau(Dessins.forme(o, 0.5, 0.5, 0.66, 0.66, BLANC, 2, {coin(0.18), trait(ENCRE, 2)}, 45), 45)
		Dessins.forme(o, 0.5, 0.5, 0.34, 0.34, Color3.fromRGB(220, 40, 50), 3, {coin(0.25), trait(Color3.fromRGB(70, 6, 12), 1.5),
			creer("UIGradient", {Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 200, 200), Color3.fromRGB(120, 30, 30))})}, 45)
		Dessins.forme(o, 0.43, 0.43, 0.1, 0.1, BLANC, 4, {coin(0.5)}).BackgroundTransparency = 0.2
	end
	for _, x in {0, 1} do
		for k = 1, 5 do
			local r = UI.rivet(cadre, UDim2.new(x, if x == 0 then 7 else -7, 0.12 + k * 0.13, 0), 0.016)
			r.BackgroundColor3 = StyleGloire.OR_CLAIR
		end
	end
end

-- fond : moellons de pierre, lueur chaude en haut, vignette sombre sur les bords
do
	local fond = creer("Frame", {Name = "FondPierre", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 0,
		Parent = fenetre}, {coin(0.02)})
	local rangs = 7
	for r = 0, rangs - 1 do
		local y = r / rangs
		creer("Frame", {Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = NOIR, BackgroundTransparency = 0.8,
			BorderSizePixel = 0, ZIndex = 0, Parent = fond})
		creer("Frame", {Position = UDim2.new(0, 0, y, 2), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = BLANC, BackgroundTransparency = 0.93,
			BorderSizePixel = 0, ZIndex = 0, Parent = fond})
		for k = 0, 6 do
			creer("Frame", {Position = UDim2.fromScale((k + (r % 2) * 0.5) / 6.5, y), Size = UDim2.new(0, 2, 1 / rangs, 0), BackgroundColor3 = NOIR,
				BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 0, Parent = fond})
		end
	end
	creer("Frame", {Name = "Lueur", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.9, 0.45),
		BackgroundColor3 = Color3.fromRGB(255, 170, 70), BorderSizePixel = 0, ZIndex = 0, Parent = fond},
		{coin(0.5), degradeT({{0, 0.7}, {1, 1}}, 90)})
	for _, v in {{0, 0, 1, 0.14, 90, false}, {0, 0.86, 1, 0.14, 90, true}, {0, 0, 0.06, 1, 0, false}, {0.94, 0, 0.06, 1, 0, true}} do
		creer("Frame", {Name = "Vignette", Position = UDim2.fromScale(v[1], v[2]), Size = UDim2.fromScale(v[3], v[4]), BackgroundColor3 = NOIR,
			BorderSizePixel = 0, ZIndex = 0, Parent = fond}, {degradeT(if v[6] then {{0, 1}, {1, 0.35}} else {{0, 0.35}, {1, 1}}, v[5])})
	end
end

-- ---------- Médaillon du niveau (rayons tournants, anneau d'or, cœur de bois) ----------
local medaillon = creer("Frame", {Name = "Medaillon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(COL_G / 2 + 0.008, 0.125),
	Size = UDim2.fromScale(0.2, 0.2), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 4, Parent = fenetre})
local rayons = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.55, 1.55),
	BackgroundTransparency = 1, ZIndex = 1, Parent = medaillon})
for k = 0, 5 do
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.12, 1),
		Rotation = k * 30, BackgroundColor3 = OR_PALE, BorderSizePixel = 0, ZIndex = 1, Parent = rayons},
		{degradeT({{0, 1}, {0.3, 0.55}, {0.5, 1}, {0.7, 0.55}, {1, 1}}, 90)})
end
boucle(rayons, infiniLent(14), {Rotation = 360})
local anneau = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	ZIndex = 2, Parent = medaillon}, {coin(0.5), trait(ENCRE, 3)})
StyleGloire.fondOr(anneau, 55)
local coeur = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78),
	BackgroundColor3 = Color3.fromRGB(70, 40, 20), ZIndex = 3, Parent = medaillon}, {coin(0.5), trait(StyleGloire.OR_SOMBRE, 2)})
StyleGloire.bois(coeur)
for k = 0, 7 do -- petits rivets d'or tout autour
	local a = k / 8 * math.pi * 2
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.445, 0.5 + math.sin(a) * 0.445),
		Size = UDim2.fromScale(0.07, 0.07), BackgroundColor3 = OR_PALE, ZIndex = 4, Parent = medaillon}, {coin(0.5), trait(ENCRE, 1)})
end
texte({Text = "NIVEAU", TextSize = 13, TextColor3 = StyleGloire.SOUS_TITRE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.29),
	Size = UDim2.fromScale(0.56, 0.14), ZIndex = 5, Parent = medaillon})
local badge = texte({Text = "0", TextSize = 50, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58),
	Size = UDim2.fromScale(0.6, 0.44), ZIndex = 5, Parent = medaillon})
UI.dore(badge, 3)
StyleGloire.cristal(medaillon, UDim2.fromScale(0.5, 0.97), 12, StyleGloire.CRISTAL)

-- ---------- Titre de saison et compte à rebours ----------
local X0 = COL_G + 0.015
-- bannière de bois sous le titre (bords d'or, queues fendues)
do
	local ban = creer("Frame", {Name = "Banniere", Position = UDim2.fromScale(X0 - 0.005, 0.012), Size = UDim2.fromScale(0.6, 0.095),
		BackgroundColor3 = Color3.fromRGB(110, 56, 24), ZIndex = 0, Parent = fenetre}, {coin(0.2), trait(ENCRE, 2.5)})
	StyleGloire.bois(ban)
	for _, y in {0.1, 0.9} do
		local l = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, y), Size = UDim2.new(0.96, 0, 0, 2),
			BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 0, Parent = ban})
		StyleGloire.biseau(l)
	end
	-- queue fendue à droite
	local q = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromScale(0.05, 0.84),
		BackgroundTransparency = 1, ZIndex = 0, Parent = ban})
	Dessins.triangle(q, 0.5, 0.25, 1, 0.5, Color3.fromRGB(80, 40, 16), 0, "hg")
	Dessins.triangle(q, 0.5, 0.75, 1, 0.5, Color3.fromRGB(80, 40, 16), 0, "bg")
end
local sousTitre = texte({Text = "", TextSize = 34, TextColor3 = BLANC, Position = UDim2.fromScale(X0 + 0.012, 0.02),
	Size = UDim2.fromScale(0.56, 0.08), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Parent = fenetre})
UI.dore(sousTitre, 3)
ombreTexte(sousTitre)
local plaqueTemps = creer("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.99, 0.022), Size = UDim2.fromScale(0.25, 0.075),
	BackgroundColor3 = Color3.fromRGB(34, 22, 14), Parent = fenetre}, {coin(0.3)})
StyleGloire.cadreOr(plaqueTemps, 2)
-- petite horloge dessinée
local horloge = Dessins.boite(plaqueTemps, {Position = UDim2.fromScale(0.1, 0.5), Size = UDim2.fromScale(0.7, 0.7)})
Dessins.forme(horloge, 0.5, 0.5, 0.92, 0.92, T.Parchemin, 1, {coin(0.5), trait(StyleGloire.OR_MOYEN, 2)})
Dessins.forme(horloge, 0.5, 0.36, 0.1, 0.34, ENCRE, 2, {coin(0.5)})
Dessins.forme(horloge, 0.62, 0.5, 0.28, 0.1, ENCRE, 2, {coin(0.5)})
local temps = texte({Text = "", TextSize = 18, TextColor3 = StyleGloire.SOUS_TITRE, Position = UDim2.fromScale(0.2, 0.12),
	Size = UDim2.fromScale(0.76, 0.76), TextXAlignment = Enum.TextXAlignment.Left, Parent = plaqueTemps})

-- ---------- Barre d'XP rivetée ----------
local casse = creer("Frame", {Position = UDim2.fromScale(X0, 0.118), Size = UDim2.fromScale(0.99 - X0, 0.08), BackgroundColor3 = T.Fer,
	Parent = fenetre}, {coin(0.5), trait(ENCRE, 2), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(210, 210, 218)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(130, 130, 138)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 60, 66))})})})
local fondXP = creer("Frame", {Position = UDim2.new(0, 14, 0.2, 0), Size = UDim2.new(1, -28, 0.6, 0), BackgroundColor3 = Color3.fromRGB(16, 12, 10),
	ClipsDescendants = true, Parent = casse}, {coin(0.5), trait(NOIR, 1.5, 0.3)})
UI.rivet(casse, UDim2.new(0, 7, 0.5, 0), 0.32)
UI.rivet(casse, UDim2.new(1, -7, 0.5, 0), 0.32)
for k = 1, 9 do -- graduations
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(k / 10, 0), Size = UDim2.new(0, 2, 0.3, 0),
		BackgroundColor3 = BLANC, BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 4, Parent = fondXP})
end
local barreXP = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = BLANC, ZIndex = 2, Parent = fondXP}, {coin(0.5)})
StyleGloire.biseau(barreXP)
local refletXP = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, ZIndex = 3, Parent = barreXP}, {coin(0.5)})
local gReflet = bandeReflet(0.75)
gReflet.Parent = refletXP
gReflet.Offset = Vector2.new(-1, 0)
boucle(gReflet, TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 0.8), {Offset = Vector2.new(1, 0)})
creer("Frame", {Position = UDim2.fromScale(0.02, 0.1), Size = UDim2.fromScale(0.96, 0.3), BackgroundColor3 = BLANC, BackgroundTransparency = 0.7,
	BorderSizePixel = 0, ZIndex = 3, Parent = barreXP}, {coin(0.5)})
-- braise au bout de la barre
local braise = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromScale(1, 1),
	SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(255, 240, 190), ZIndex = 5, Parent = barreXP},
	{coin(0.5), trait(T.Braise, 3, 0.35)})
boucle(braise, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.5})
local texteXP = texte({Text = "", TextSize = 18, Size = UDim2.fromScale(0.98, 1.05), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52), ZIndex = 6, Parent = fondXP})
cerne(texteXP, 2.5)
texte({Text = "Mine, combats, rends des quêtes, forge, pêche : tout fait progresser ton Passe du Mineur.", Font = Enum.Font.GothamBold, TextSize = 13,
	TextColor3 = StyleGloire.SOUS_TITRE, Position = UDim2.fromScale(X0, 0.203), Size = UDim2.fromScale(0.99 - X0, 0.04), TextXAlignment = Enum.TextXAlignment.Left,
	Parent = fenetre})

-- ---------- Voies ----------
local ZONE_Y, ZONE_H = 0.255, 0.585
local LIBRE_H, RAIL_Y = 0.43, 0.5 -- dans la zone : voie libre 0 → 0.43, rail au centre, voie dorée 0.57 → 1

-- bannières à gauche
local banLibre = creer("Frame", {Position = UDim2.fromScale(0.008, ZONE_Y), Size = UDim2.fromScale(COL_G - 0.004, ZONE_H * LIBRE_H),
	BackgroundColor3 = Color3.fromRGB(66, 62, 64), Parent = fenetre}, {coin(0.1), trait(ENCRE, 2.5), creer("UIGradient", {Rotation = 90,
	Color = ColorSequence.new(Color3.fromRGB(235, 235, 240), Color3.fromRGB(120, 116, 120))})})
UI.rivet(banLibre, UDim2.new(0, 8, 0, 8), 0.06)
UI.rivet(banLibre, UDim2.new(1, -8, 0, 8), 0.06)
local tl = texte({Text = "VOIE\nLIBRE", TextSize = 24, Position = UDim2.fromScale(0.06, 0.16), Size = UDim2.fromScale(0.88, 0.5),
	Parent = banLibre})
cerne(tl, 2.5)
ombreTexte(tl, 1, 3)
texte({Text = "gratuite", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = T.Gris, Position = UDim2.fromScale(0.06, 0.68),
	Size = UDim2.fromScale(0.88, 0.18), Parent = banLibre})

local banDore = creer("Frame", {Position = UDim2.fromScale(0.008, ZONE_Y + ZONE_H * (1 - LIBRE_H)), Size = UDim2.fromScale(COL_G - 0.004, ZONE_H * LIBRE_H),
	Parent = fenetre}, {coin(0.1), trait(ENCRE, 2.5)})
StyleGloire.fondOr(banDore, 70)
local banReflet = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANC, ZIndex = 2, Parent = banDore}, {coin(0.1)})
local gBan = bandeReflet(0.8)
gBan.Rotation = 60
gBan.Parent = banReflet
gBan.Offset = Vector2.new(-1, 0)
boucle(gBan, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 1.4), {Offset = Vector2.new(1, 0)})
local couronneBan = Dessins.couronne(banDore)
couronneBan.Position = UDim2.fromScale(0.5, 0.17)
couronneBan.Size = UDim2.fromScale(0.34, 0.34)
couronneBan.ZIndex = 3
local td = texte({Text = "VOIE\nDORÉE", TextSize = 24, TextColor3 = BLANC, Position = UDim2.fromScale(0.06, 0.34),
	Size = UDim2.fromScale(0.88, 0.42), ZIndex = 4, Parent = banDore})
creer("UIStroke", {Thickness = 2.5, Color = Color3.fromRGB(90, 40, 4), LineJoinMode = Enum.LineJoinMode.Round, Parent = td})
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 240), Color3.fromRGB(255, 220, 130)), Parent = td})
local etatDore = texte({Text = "", TextSize = 13, TextColor3 = Color3.fromRGB(60, 30, 6), Position = UDim2.fromScale(0.06, 0.78), Size = UDim2.fromScale(0.88, 0.16),
	ZIndex = 4, Parent = banDore})
local cadenasBan = Dessins.cadenas(banDore)
cadenasBan.AnchorPoint = Vector2.new(1, 1)
cadenasBan.Position = UDim2.new(1, 6, 1, 6)
cadenasBan.Size = UDim2.fromScale(0.36, 0.36)
cadenasBan.ZIndex = 5
for k, pos in {UDim2.fromScale(0.12, 0.12), UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.16, 0.86)} do
	local e = Dessins.etincelle(banDore, pos, 0.16, 6)
	local s = creer("UIScale", {Scale = 0.2, Parent = e})
	boucle(s, TweenInfo.new(0.9 + k * 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, k * 0.3), {Scale = 1})
end

-- lueur d'or derrière la voie dorée (déborde de la piste, pulse doucement)
local lueurDoree = creer("Frame", {Name = "LueurDoree", Position = UDim2.fromScale(0, ZONE_Y + ZONE_H * (1 - LIBRE_H) - 0.06),
	Size = UDim2.fromScale(1, ZONE_H * LIBRE_H + 0.12), BackgroundColor3 = Color3.fromRGB(255, 190, 60), BorderSizePixel = 0, ZIndex = 0,
	Parent = fenetre}, {degradeT({{0, 1}, {0.5, 0.55}, {1, 1}}, 90)})
boucle(lueurDoree, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.45})

-- piste qui défile
local defile = creer("ScrollingFrame", {Position = UDim2.fromScale(X0, ZONE_Y), Size = UDim2.fromScale(0.99 - X0, ZONE_H), BackgroundColor3 = NOIR,
	BackgroundTransparency = 0.55, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 8, ScrollBarImageColor3 = T.Or,
	HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar, CanvasSize = UDim2.fromOffset(NIVEAUX * 110 + 8, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.None, ElasticBehavior = Enum.ElasticBehavior.Always, Selectable = false, Parent = fenetre},
	{coin(0.04), trait(ENCRE, 2)})
-- bande de pierre (voie libre) et bande d'or (voie dorée)
creer("Frame", {Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(1, LIBRE_H), BackgroundColor3 = Color3.fromRGB(52, 46, 44), BorderSizePixel = 0,
	ZIndex = 0, Parent = defile}, {creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(200, 196, 200), Color3.fromRGB(120, 110, 110))})})
local bandeDore = creer("Frame", {Position = UDim2.fromScale(0, 1 - LIBRE_H), Size = UDim2.fromScale(1, LIBRE_H), BackgroundColor3 = Color3.fromRGB(120, 78, 22),
	BorderSizePixel = 0, ZIndex = 0, Parent = defile})
do -- vagues d'or (fixes ; le mouvement vient du reflet qui balaie)
	local cles = {}
	for k = 0, 12 do
		table.insert(cles, ColorSequenceKeypoint.new(k / 12, if k % 2 == 0 then Color3.fromRGB(160, 128, 96) else Color3.fromRGB(255, 232, 186)))
	end
	creer("UIGradient", {Rotation = 0, Color = ColorSequence.new(cles), Parent = bandeDore})
end
-- liserés dorés de la bande
for _, y in {0, 1} do
	local l = creer("Frame", {AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 3), BorderSizePixel = 0,
		BackgroundColor3 = BLANC, ZIndex = 2, Parent = bandeDore})
	StyleGloire.biseau(l)
end
-- rail central
local railFond = creer("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, RAIL_Y), Size = UDim2.new(1, 0, 0.04, 0),
	BackgroundColor3 = Color3.fromRGB(24, 20, 18), BorderSizePixel = 0, ZIndex = 2, Parent = defile}, {trait(ENCRE, 1.5)})
local railPlein = creer("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 3, Parent = railFond})
StyleGloire.biseau(railPlein)
-- colonne du niveau en cours (faisceau doré)
local faisceau = creer("Frame", {Size = UDim2.new(0, 110, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 220, 140), BorderSizePixel = 0, ZIndex = 1,
	Visible = false, Parent = defile}, {degradeT({{0, 1}, {0.5, 0.6}, {1, 1}}, 0)})
boucle(faisceau, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.5})
-- reflet qui balaie la voie dorée (par-dessus les cartes, ne capte pas les clics)
local balayage = creer("Frame", {Position = UDim2.fromScale(0, 1 - LIBRE_H), Size = UDim2.fromScale(1, LIBRE_H), BackgroundColor3 = BLANC,
	BorderSizePixel = 0, ZIndex = 30, Parent = defile})
local gBalayage = degradeT({{0, 1}, {0.46, 1}, {0.5, 0.72}, {0.54, 1}, {1, 1}}, 25)
gBalayage.Parent = balayage
gBalayage.Offset = Vector2.new(-1, 0)
boucle(gBalayage, TweenInfo.new(5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 1.2), {Offset = Vector2.new(1, 0)})
-- étincelles dans la voie dorée
local alea = Random.new(23)
for _ = 1, 16 do
	local e = Dessins.etincelle(defile, UDim2.fromScale(alea:NextNumber(0.01, 0.99), 1 - LIBRE_H + alea:NextNumber(0.04, LIBRE_H - 0.04)),
		alea:NextNumber(0.025, 0.045), 31)
	local s = creer("UIScale", {Scale = 0, Parent = e})
	boucle(s, TweenInfo.new(alea:NextNumber(0.7, 1.3), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, alea:NextNumber(0, 2.5)),
		{Scale = 1})
	e.Rotation = alea:NextNumber(0, 45)
end

-- ---------- Bas de fenêtre ----------
local bas = creer("Frame", {Position = UDim2.fromScale(0.015, 0.865), Size = UDim2.fromScale(0.97, 0.115), BackgroundTransparency = 1, Parent = fenetre})
local recuperer = UI.boutonPrincipal({Name = "Recuperer", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromScale(0.34, 1), Parent = bas}, boucles)
local noteDoree = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = OR_PALE, Size = UDim2.fromScale(0.6, 1),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = bas})
cerne(noteDoree)
-- achat de la voie dorée (produit Robux « CarnetDore », BoutiqueRobux / Robux.server.lua)
local acheter = UI.boutonPrincipal({Name = "AcheterDore", Size = UDim2.fromScale(0.44, 1), Visible = false, Parent = bas}, boucles)
acheter.definir("DÉBLOQUER LA VOIE DORÉE", T.Or, true)
-- habillage des deux boutons : police ronde, anneau d'or extérieur, logo à gauche
for _, bp in {recuperer, acheter} do
	bp.texte.Font = POLICE
	local anneauOr = creer("Frame", {Name = "AnneauOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8, 1, 8), BackgroundTransparency = 1, ZIndex = 0, Parent = bp.bouton}, {coin(0.26)})
	StyleGloire.cadreOr(anneauOr, 3)
end
recuperer.texte.Position = UDim2.fromScale(0.56, 0.5)
recuperer.texte.Size = UDim2.fromScale(0.78, 0.6)
local tasBouton = Dessins.tas(recuperer.bouton, 2)
tasBouton.Position = UDim2.fromScale(0.1, 0.5)
tasBouton.Size = UDim2.fromScale(0.95, 0.95)
tasBouton.ZIndex = 4
acheter.texte.Position = UDim2.fromScale(0.56, 0.5)
acheter.texte.Size = UDim2.fromScale(0.78, 0.56)
local couronneBouton = Dessins.couronne(acheter.bouton)
couronneBouton.Position = UDim2.fromScale(0.1, 0.48)
couronneBouton.Size = UDim2.fromScale(0.8, 0.8)
couronneBouton.ZIndex = 4
local acheterDore = acheter.bouton
local function lancerAchat()
	local rf = ReplicatedStorage:FindFirstChild("RobuxAction")
	if not (rf and rf:IsA("RemoteFunction")) then return end
	local ok, r = pcall(function()
		return rf:InvokeServer({action = "acheter", cle = "CarnetDore"})
	end)
	if ok and type(r) == "table" and not r.ok and r.message then
		toast(r.message, false)
	end
end
acheterDore.Activated:Connect(lancerAchat)

-- ================= Cartes des paliers =================
type Carte = {bouton: TextButton, dore: boolean, grand: boolean, i: number, zone: Frame, socle: Frame, dessin: Instance?, cle: string?,
	vps: {ViewportFrame}, texte: TextLabel, voile: Frame, cadenas: Frame, coche: Frame, halo: Frame, haloTrait: UIStroke, etiquette: Frame,
	liseret: UIStroke?, etat: string}
type Colonne = {cadre: Frame, noeud: Frame, numero: TextLabel, libre: Carte, dore: Carte}
local colonnes: {Colonne} = {}
local largeur = 110
local pretes: {Carte} = {}
local surCarte: (Carte) -> ()

local function carte(parent: Instance, i: number, dore: boolean): Carte
	local grand = i % 10 == 0
	local y = if dore then 1 - LIBRE_H + 0.035 else 0.045
	-- halo « prêt » (derrière la carte)
	local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, y, -3), Size = UDim2.new(1, -2, LIBRE_H - 0.06, 6),
		BackgroundColor3 = OR_PALE, BackgroundTransparency = 0.82, Visible = false, ZIndex = 2, Parent = parent}, {coin(0.14)})
	local haloTrait = trait(T.Or, 4, 0.3)
	haloTrait.Parent = halo
	local b = creer("TextButton", {Name = if dore then "Doree" else "Libre", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, y, 0), Size = UDim2.new(1, -10, LIBRE_H - 0.06, 0), ZIndex = 3, Selectable = true,
		BackgroundColor3 = if dore then Color3.fromRGB(128, 86, 30) elseif grand then Color3.fromRGB(78, 50, 34) else Color3.fromRGB(62, 52, 46),
		Parent = parent}, {coin(0.12), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 230)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(200, 184, 168)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 104, 94))})})})
	-- liseré intérieur (or pour la voie dorée, fer pour la libre)
	creer("Frame", {Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ZIndex = 1, Parent = b},
		{coin(0.11), trait(if dore then OR_PALE else Color3.fromRGB(150, 150, 158), 1, if dore then 0.35 else 0.6)})
	-- socle lumineux derrière l'icône
	local socle = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromScale(0.62, 0.62),
		SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = T.Or, BackgroundTransparency = 0.72, ZIndex = 2, Parent = b},
		{coin(0.5), trait(T.Or, 2, 0.6)})
	local zone = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.37), Size = UDim2.fromScale(0.86, 0.58),
		BackgroundTransparency = 1, ZIndex = 4, Parent = b})
	-- plaque du montant
	local plaque = creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -8, 0.3, 0),
		BackgroundColor3 = Color3.fromRGB(20, 12, 8), BackgroundTransparency = 0.25, ZIndex = 5, Parent = b},
		{coin(0.3), trait(if dore then StyleGloire.OR_MOYEN else Color3.fromRGB(90, 90, 98), 1, 0.3)})
	local t = texte({Text = "", TextSize = 22, Size = UDim2.new(1, -6, 0.92, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 6, Parent = plaque})
	cerne(t, 2.5)
	-- états : voile, cadenas, sceau coché, étiquette « PRÊT »
	local voile = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 6, 6), BackgroundTransparency = 0.45,
		Visible = false, ZIndex = 10, Parent = b}, {coin(0.12)})
	local cadenas = Dessins.cadenas(b)
	cadenas.Size = UDim2.fromScale(0.5, 0.5)
	cadenas.Position = UDim2.fromScale(0.5, 0.42)
	cadenas.ZIndex = 11
	cadenas.Visible = false
	local coche = Dessins.coche(b)
	coche.AnchorPoint = Vector2.new(1, 0)
	coche.Position = UDim2.new(1, 4, 0, -4)
	coche.Size = UDim2.fromScale(0.36, 0.36)
	coche.ZIndex = 12
	coche.Visible = false
	local etiquette = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.78, 0, 0, 22),
		BackgroundColor3 = BLANC, Visible = false, ZIndex = 13, Parent = b}, {coin(0.5), trait(ENCRE, 1.5)})
	StyleGloire.fondOr(etiquette, 90)
	local pret = texte({Text = "PRÊT !", TextSize = 14, TextColor3 = BLANC, Size = UDim2.fromScale(0.92, 0.95), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55), ZIndex = 14, Parent = etiquette})
	cerne(pret, 2)
	-- liseré de rareté : couleur du genre (voie libre), or au reflet tournant (voie dorée), braise pour les grands paliers
	local liseret = UI.rarete(b, if grand then GRAND elseif dore then T.Or else Color3.fromRGB(110, 110, 118), if grand then 5 elseif dore then 3 else 1,
		boucles)
	if grand then
		for _, p in {UDim2.fromScale(0.06, 0.06), UDim2.fromScale(0.94, 0.62)} do
			local e = Dessins.etincelle(b, p, 0.14, 9, Color3.fromRGB(255, 220, 160))
			local s = creer("UIScale", {Scale = 0.3, Parent = e})
			boucle(s, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.05), {Scale = 1.1})
		end
	end
	local c: Carte = {bouton = b, dore = dore, grand = grand, i = i, zone = zone, socle = socle, dessin = nil, cle = nil, vps = {}, texte = t,
		voile = voile, cadenas = cadenas, coche = coche, halo = halo, haloTrait = haloTrait, etiquette = etiquette, liseret = liseret, etat = ""}
	UI.reactif(b, 1.05)
	b.Activated:Connect(function()
		surCarte(c)
	end)
	return c
end

for i = 1, NIVEAUX do
	local grand = i % 10 == 0
	local col = creer("Frame", {Name = "Palier" .. i, Position = UDim2.fromOffset(4 + (i - 1) * largeur, 0), Size = UDim2.new(0, largeur, 1, 0),
		BackgroundTransparency = 1, ZIndex = 3, Parent = defile})
	if grand then -- lueur de braise derrière les grands paliers
		creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = GRAND, BorderSizePixel = 0, ZIndex = 1, Parent = col},
			{degradeT({{0, 1}, {0.5, 0.72}, {1, 1}}, 0)})
	end
	local noeud = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, RAIL_Y),
		Size = UDim2.fromScale(if grand then 0.15 else 0.12, if grand then 0.15 else 0.12), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = T.FerSombre, ZIndex = 6, Parent = col}, {coin(0.5), trait(ENCRE, 2)})
	creer("UIGradient", {Rotation = 55, Color = ColorSequence.new(BLANC, Color3.fromRGB(150, 150, 150)), Parent = noeud})
	local numero = texte({Text = tostring(i), TextSize = if grand then 22 else 17, Size = UDim2.fromScale(0.9, 0.9),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = 7, Parent = noeud})
	cerne(numero, 2)
	if grand then
		StyleGloire.cristal(noeud, UDim2.fromScale(0.5, -0.05), 9, StyleGloire.CRISTAL_VIOLET)
	end
	colonnes[i] = {cadre = col, noeud = noeud, numero = numero, libre = carte(col, i, false), dore = carte(col, i, true)}
end

-- Place colonnes et piste selon la hauteur disponible (cartes un peu plus hautes que larges, lisibles sur téléphone)
local etat: any = nil
local function disposer()
	local h = defile.AbsoluteSize.Y - defile.ScrollBarThickness
	if h <= 0 then return end
	largeur = math.clamp(math.floor(h * LIBRE_H * 0.86), 78, 124)
	defile.CanvasSize = UDim2.fromOffset(NIVEAUX * largeur + 8, 0)
	for i, col in colonnes do
		col.cadre.Position = UDim2.fromOffset(4 + (i - 1) * largeur, 0)
		col.cadre.Size = UDim2.new(0, largeur, 1, 0)
	end
	faisceau.Size = UDim2.new(0, largeur, 1, 0)
	if etat then
		local n = etat.niveau
		local frac = if etat.besoin > 0 then math.clamp(etat.dans / etat.besoin, 0, 1) else 0
		railPlein.Size = UDim2.new(0, math.max(0, 4 + (math.min(n, NIVEAUX) - 0.5 + (if n < NIVEAUX then frac else 0.5)) * largeur), 1, 0)
		faisceau.Position = UDim2.fromOffset(4 + math.min(n, NIVEAUX - 1) * largeur, 0)
		faisceau.Visible = n < NIVEAUX
	end
end
defile:GetPropertyChangedSignal("AbsoluteSize"):Connect(disposer)

-- ================= Icônes des récompenses =================
-- Taille du tas de pièces selon le montant (comparé aux autres récompenses de pièces de la saison)
local seuils = {math.huge, math.huge}
local function calculerSeuils()
	local montants = {}
	for _, p in etat.paliers do
		for _, r in {p.libre, p.dore} do
			if r.icone == "pieces" and type(r.pieces) == "number" then
				table.insert(montants, r.pieces)
			end
		end
	end
	table.sort(montants)
	if #montants >= 3 then
		seuils = {montants[math.ceil(#montants / 3)], montants[math.ceil(#montants * 2 / 3)]}
	end
end

local function minerais(txt: string): {{id: string?, nom: string}}
	local liste = {}
	for morceau in string.gmatch(txt, "[^+]+") do
		local nom = string.match(morceau, "^%s*%d+%s+(.-)%s*$")
		if nom then
			table.insert(liste, {id = NOM_VERS_ID[nom], nom = nom})
		end
	end
	return liste
end

local function dessiner(c: Carte, r: any)
	local taille = 1
	if r.icone == "pieces" then
		local n = r.pieces or 0
		taille = if c.grand then 3 elseif n > seuils[2] then 3 elseif n > seuils[1] then 2 else 1
	end
	local cle = tostring(r.icone) .. "|" .. tostring(r.texte) .. "|" .. taille
	if c.cle == cle then return end
	c.cle = cle
	if c.dessin then c.dessin:Destroy() end
	table.clear(c.vps)
	local teinte = TEINTES[r.icone] or T.Or
	local d: Instance
	if r.icone == "pieces" then
		d = if taille == 1 and not c.grand and r.pieces and r.pieces < seuils[1] * 0.75 then Dessins.piece(c.zone) else Dessins.tas(c.zone, taille)
		c.texte.Text = UI.milliers(r.pieces or 0)
		c.texte.TextColor3 = OR_PALE
	elseif r.icone == "minerais" then
		local liste = minerais(r.texte or "")
		d = Dessins.boite(c.zone)
		for k, m in liste do
			if k > 2 then break end
			local def = Forge.MINERAIS[m.id or ""]
			local vp = Icones.creer(d)
			vp.ZIndex = k + 1
			if k == 2 then
				vp.AnchorPoint = Vector2.new(1, 1)
				vp.Position = UDim2.fromScale(1.05, 1.05)
				vp.Size = UDim2.fromScale(0.62, 0.62)
			elseif #liste > 1 then
				vp.Size = UDim2.fromScale(0.86, 0.86)
			end
			if m.id and Icones.definir(vp, "minerai", m.id, {vitesse = 0, marge = 0.8, hauteur = 0.35}) then
				table.insert(c.vps, vp)
			else
				vp:Destroy()
				local g = Dessins.gemme(d, if def then (def :: any).couleur else teinte)
				if k == 2 then
					g.AnchorPoint = Vector2.new(1, 1)
					g.Position = UDim2.fromScale(1.05, 1.05)
					g.Size = UDim2.fromScale(0.62, 0.62)
				end
			end
		end
		if #liste == 0 then Dessins.gemme(d, teinte) end
		Dessins.etincelle(d, UDim2.fromScale(0.86, 0.12), 0.26, 20)
		Dessins.etincelle(d, UDim2.fromScale(0.1, 0.7), 0.16, 20)
		c.texte.Text = r.texte or ""
		c.texte.TextColor3 = Color3.fromRGB(200, 236, 255)
	elseif r.icone == "boost" then
		d = Dessins.eclair(c.zone)
		c.texte.Text = if type(r.boost) == "number" then string.format("×2 · %d min", r.boost // 60) else (r.texte or "")
		c.texte.TextColor3 = Color3.fromRGB(226, 200, 255)
	else
		d = Dessins.enclume(c.zone)
		c.texte.Text = "Remise à neuf"
		c.texte.TextColor3 = Color3.fromRGB(200, 250, 200)
	end
	c.dessin = d
	c.socle.BackgroundColor3 = teinte
	;(c.socle:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = teinte
	if not c.dore and not c.grand and c.liseret then
		c.liseret.Color = teinte:Lerp(Color3.fromRGB(90, 90, 98), 0.45)
	end
end

-- État d'une carte : "pret", "pris", "verrou" (voie dorée non achetée) ou "futur" (niveau pas encore atteint)
local function peindre(c: Carte, r: any, debloque: boolean, pris: boolean, verrou: boolean)
	dessiner(c, r)
	local e = if pris then "pris" elseif verrou then "verrou" elseif debloque then "pret" else "futur"
	for _, vp in c.vps do -- seuls les minerais à récupérer tournent
		local v = Icones.vue(vp)
		if v then v.vitesse = if e == "pret" then 0.7 else 0 end
	end
	if c.etat == e then return end
	c.etat = e
	c.voile.Visible = e ~= "pret"
	c.voile.BackgroundTransparency = if e == "pris" then 0.58 elseif e == "verrou" then 0.4 else 0.5
	c.cadenas.Visible = e == "verrou"
	c.coche.Visible = e == "pris"
	c.halo.Visible = e == "pret"
	c.etiquette.Visible = e == "pret"
	c.socle.BackgroundTransparency = if e == "pret" then 0.55 else 0.8
	local i = table.find(pretes, c)
	if e == "pret" and not i then
		table.insert(pretes, c)
	elseif e ~= "pret" and i then
		table.remove(pretes, i)
	end
end

-- Pulsation partagée des cartes prêtes (une seule valeur animée, appliquée aux seules cartes prêtes)
local pulse = Instance.new("NumberValue")
boucle(pulse, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Value = 1})
local noeudEnCours: Frame? = nil
pulse.Changed:Connect(function(p)
	for _, c in pretes do
		c.haloTrait.Transparency = 0.05 + p * 0.6
		c.haloTrait.Thickness = 3 + (1 - p) * 3
		c.etiquette.Position = UDim2.new(0.5, 0, 0, -3 * (1 - p))
	end
	if noeudEnCours then
		UI.echelle(noeudEnCours).Scale = 1 + (1 - p) * 0.14
	end
end)

-- ================= État =================
local ouvert = false
local majFenetre: () -> ()

local function majBouton()
	local n = joueur:GetAttribute("CarnetNiveau")
	if type(n) ~= "number" then return end
	rail.visible(true)
	local dans, besoin = joueur:GetAttribute("CarnetXP") or 0, joueur:GetAttribute("CarnetBesoin") or 0
	local attente = joueur:GetAttribute("CarnetAReclamer") or 0
	rail.definir(string.format("PASSE DU MINEUR · NIV %d", n))
	rail.barre(if besoin > 0 then math.clamp(dans / besoin, 0, 1) else 1)
	rail.pastille(attente)
	if ouvert and etat and etat.niveau == n then
		etat.dans, etat.besoin = dans, besoin
		majFenetre()
	end
end

local function majTemps()
	if not etat then return end
	local reste = etat.fin - (etat.maintenant + (os.clock() - (etat.recu or os.clock())))
	sousTitre.Text = string.format("Saison %d · %s", etat.saison, etat.nom)
	temps.Text = "Fin dans " .. duree(math.floor(reste))
end

function majFenetre()
	if not etat then return end
	majTemps()
	badge.Text = tostring(etat.niveau)
	local frac = if etat.besoin > 0 then math.clamp(etat.dans / etat.besoin, 0, 1) else 1
	TweenService:Create(barreXP, UI.DOUX, {Size = UDim2.fromScale(frac, 1)}):Play()
	braise.Visible = frac > 0.02 and frac < 1
	texteXP.Text = if etat.besoin > 0 then string.format("%s / %s XP  ·  niveau %d", UI.milliers(etat.dans), UI.milliers(etat.besoin), etat.niveau + 1)
		else "Passe du Mineur terminé ! Bravo, mineur."
	calculerSeuils()
	local attente = 0
	noeudEnCours = nil
	for i, col in colonnes do
		local p = etat.paliers[i]
		if p then
			local debloque = i <= etat.niveau
			col.noeud.BackgroundColor3 = if debloque then T.Or elseif i == etat.niveau + 1 then Color3.fromRGB(120, 70, 30) else T.FerSombre
			col.numero.TextColor3 = if debloque then Color3.fromRGB(60, 30, 6) else T.Parchemin
			;(col.numero:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if debloque then Color3.fromRGB(255, 240, 190) else ENCRE
			if i == etat.niveau + 1 then
				noeudEnCours = col.noeud
			else
				UI.echelle(col.noeud).Scale = 1
			end
			peindre(col.libre, p.libre, debloque, i <= etat.libre, false)
			peindre(col.dore, p.dore, debloque, etat.premium and i <= etat.dore, not etat.premium)
			if debloque and i > etat.libre then attente += 1 end
			if debloque and etat.premium and i > etat.dore then attente += 1 end
		end
	end
	disposer()
	recuperer.definir(if attente > 0 then string.format("TOUT RÉCUPÉRER (%d)", attente) else "RIEN À RÉCUPÉRER", T.Vert, attente > 0)
	noteDoree.Text = if etat.premium then "Voie dorée active : chaque niveau te donne deux récompenses." else ""
	acheterDore.Visible = not etat.premium
	cadenasBan.Visible = not etat.premium
	etatDore.Text = if etat.premium then "ACTIVE" else "verrouillée"
end

local function action(demande: {[string]: any}): any
	local rf = ReplicatedStorage:FindFirstChild("CarnetAction")
	if not (rf and rf:IsA("RemoteFunction")) then return nil end
	local ok, r = pcall(function()
		return rf:InvokeServer(demande)
	end)
	return if ok and type(r) == "table" then r else nil
end

local function recevoir(e: any)
	if type(e) == "table" and type(e.paliers) == "table" then
		local avant = etat and etat.niveau
		etat = e
		etat.recu = os.clock()
		majFenetre()
		if ouvert and avant and etat.niveau > avant then
			UI.pop(medaillon, 0.7)
			local col = colonnes[math.clamp(etat.niveau, 1, NIVEAUX)]
			if col then UI.pop(col.noeud, 0.4) end
		end
	end
end

-- ================= Animation de récupération =================
local function pieceVolante(couleur: Color3, gemme: boolean): Frame
	local p = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = BLANC, ZIndex = 40,
		Rotation = if gemme then 45 else 0, Parent = fenetre}, {coin(if gemme then 0.15 else 0.5), trait(ENCRE, 1.5)})
	if gemme then
		creer("UIGradient", {Rotation = 0, Color = ColorSequence.new(couleur:Lerp(BLANC, 0.6), couleur:Lerp(NOIR, 0.3)), Parent = p})
	else
		StyleGloire.biseau(p, 55)
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), BackgroundTransparency = 1,
			ZIndex = 41, Parent = p}, {coin(0.5), trait(StyleGloire.OR_SOMBRE, 1.2, 0.2)})
	end
	return p
end

local function centreDans(o: GuiObject): Vector2
	return o.AbsolutePosition + o.AbsoluteSize / 2 - fenetre.AbsolutePosition
end

local function volerVersMedaillon(c: Carte, r: any, retard: number)
	local depart = centreDans(c.bouton)
	local arrivee = centreDans(medaillon)
	local nb = if r.icone == "pieces" then 6 else 3
	local teinte = TEINTES[r.icone] or T.Or
	for k = 1, nb do
		task.delay(retard + k * 0.04, function()
			local p = pieceVolante(teinte, r.icone ~= "pieces")
			p.Position = UDim2.fromOffset(depart.X, depart.Y)
			local ecart = Vector2.new(math.random(-50, 50), math.random(-60, -15))
			local t1 = TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{Position = UDim2.fromOffset(depart.X + ecart.X, depart.Y + ecart.Y), Rotation = p.Rotation + 90})
			t1:Play()
			t1.Completed:Wait()
			local t2 = TweenService:Create(p, TweenInfo.new(0.42 + math.random() * 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{Position = UDim2.fromOffset(arrivee.X, arrivee.Y), Size = UDim2.fromOffset(12, 12), Rotation = p.Rotation + 180})
			t2:Play()
			t2.Completed:Wait()
			p:Destroy()
			UI.pop(medaillon, 0.92)
			if k % 2 == 1 then UI.jouer("clic", 1.3 + k * 0.06) end
		end)
	end
end

-- Sceaux qui tombent sur les cartes récupérées, gerbe et pièces qui volent vers le médaillon
local function animerRecuperation(avantLibre: number, avantDore: number)
	local n = 0
	for i, col in colonnes do
		local p = etat.paliers[i]
		for _, v in {{col.libre, p and p.libre, i > avantLibre and i <= etat.libre},
			{col.dore, p and p.dore, etat.premium and i > avantDore and i <= etat.dore}} do
			local c, r, nouveau = v[1], v[2], v[3]
			if nouveau and r and n < 14 then
				local retard = n * 0.09
				n += 1
				task.delay(retard, function()
					UI.pop(c.bouton, 1.18)
					UI.pop(c.coche, 2.2)
					UI.gerbe(c.bouton, TEINTES[r.icone] or T.Or, 12)
				end)
				volerVersMedaillon(c, r, retard + 0.1)
			end
		end
	end
end

-- ================= Ouverture / fermeture =================
local function jouerBoucles(oui: boolean)
	for _, t in boucles do
		if oui then t:Play() else t:Pause() end
	end
end

local function fermerFenetre()
	ouvert = false
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(function()
	ouvert = false
	jouerBoucles(false)
end)

local function ouvrir()
	if ouvert then return end
	local r = action({action = "ouvrir"})
	if not (r and r.ok) then
		if r and r.message ~= "" then toast(r.message, false) end
		return
	end
	recevoir(r.etat)
	ouvert = true
	F.ouvrir()
	jouerBoucles(true)
	disposer()
	-- se placer sur le premier palier à récupérer, sinon sur le niveau en cours
	local cible = math.clamp(math.min(etat.libre + 1, etat.niveau + 1), 1, NIVEAUX)
	defile.CanvasPosition = Vector2.new(math.max(0, (cible - 2) * largeur), 0)
end
jouerBoucles(false)

bouton.Activated:Connect(function()
	if ouvert then fermerFenetre() else ouvrir() end
end)

local enCours = false
local function toutRecuperer()
	if enCours or not etat then return end
	if not recuperer.bouton.Active then
		UI.secouer(recuperer.bouton, 5)
		return
	end
	enCours = true
	local avantLibre, avantDore = etat.libre, etat.dore
	local r = action({action = "reclamer"})
	enCours = false
	if not r then return end
	toast(tostring(r.message or ""), r.ok == true)
	recevoir(r.etat)
	if r.ok then
		UI.jouer("recuperer")
		UI.tampon(fenetre, if (r.nombre or 0) > 1 then "RÉCOMPENSES !" else "RÉCOMPENSE !", 0.5)
		animerRecuperation(avantLibre, avantDore)
	end
end
recuperer.bouton.Activated:Connect(toutRecuperer)

function surCarte(c: Carte)
	if c.etat == "pret" then
		toutRecuperer()
	elseif c.etat == "verrou" then
		UI.jouer("clic")
		UI.secouer(c.cadenas, 4)
		lancerAchat()
	else
		UI.secouer(c.bouton, 4)
	end
end

-- ================= Mises à jour =================
for _, nom in {"CarnetNiveau", "CarnetXP", "CarnetBesoin", "CarnetAReclamer"} do
	joueur:GetAttributeChangedSignal(nom):Connect(majBouton)
end
majBouton()

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("CarnetMaj", 60)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then return end
		if type(e.monte) == "number" then
			toast(string.format("Passe du Mineur : niveau %d atteint ! Une récompense t'attend.", e.monte), true)
			UI.jouer("succes")
			UI.pop(bouton, 0.6)
			if e.grand then
				UI.celebrer(bouton, T.Or)
			end
			if ouvert then
				local r = action({action = "ouvrir"})
				if r and r.ok then recevoir(r.etat) end
			end
		else
			recevoir(e)
		end
	end)
end)

-- compte à rebours (texte seulement : les cartes ne sont repeintes qu'à un vrai changement)
task.spawn(function()
	while true do
		task.wait(1)
		if ouvert then
			majTemps()
		end
	end
end)
