-- Récompense quotidienne et boosts · SCRIPT CLIENT (refonte de l'économie, phase 3a)
-- Serveur : Quotidien.server.lua (« Quotidien », « QuotidienReclamer ») et Boosts.lua (attributs « BoostVente », « BoostVenteFin »).
-- * fenêtre « Récompense du jour » à la connexion quand une récompense attend : calendrier de 7 jours (déjà pris,
--   aujourd'hui en or, à venir), bouton « Récupérer », célébration ;
-- * bouton « Cadeau du jour » toujours dans le rail du HUD (04/12) : « PRÊT ! » + pastille rouge quand il attend,
--   sinon compte à rebours jusqu'au prochain ; la fenêtre s'ouvre à tout moment pour voir les jours à venir
--   (carte « DEMAIN » en or, bouton « PROCHAIN DANS 5:12:03 ») ;
-- * les boosts actifs (« VENTE ×2 ») s'affichent en bas à droite : BonusActifs.client.lua.
-- Habillage (01/12) repris de la boutique Robux (StyleBoutique / StyleGloire) : cadre ornementé et ombre portée,
-- bannière dorée, ruban de section, cartes à vitrine (socle lumineux, icône dessinée IconesCarnet), jour actuel
-- qui pulse sous des rayons, sceau « pris », bouton lingot qui brille, pluie de pièces. Visuel seulement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain")) -- cadre nain commun (libère aussi la souris)
local RailHUD = require(script.Parent:WaitForChild("RailHUD")) -- bouton « Cadeau du jour »
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Retention"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = joueur:WaitForChild("PlayerGui")
Style.polices(gui) -- LuckiestGuy / FredokaOne, comme la boutique
local toast = UI.toast(gui)

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local ENCRE = StyleGloire.ENCRE
local VERT = Color3.fromRGB(0, 176, 111)
local VIOLET = Color3.fromRGB(190, 110, 255)
local VERT_PRIS = Color3.fromRGB(90, 200, 110)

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
local function contour(l: TextLabel, e: number?)
	creer("UIStroke", {Thickness = e or 2, Color = ENCRE, Transparency = 0.1, Parent = l})
end
local function transparences(...: number): NumberSequence
	local cles = {}
	local n = select("#", ...)
	for i = 1, n do
		table.insert(cles, NumberSequenceKeypoint.new((i - 1) / (n - 1), (select(i, ...))))
	end
	return NumberSequence.new(cles)
end

-- ================= Fenêtre =================
local F = StyleNain.fenetre(gui, {nom = "Quotidien", titre = "Récompense du jour", taille = Vector2.new(0.76, 0.7), max = Vector2.new(980, 580)})
local fenetre = F.contenu
local voile = F.voile
local boucles: {Tween} = {} -- animations en boucle : jouées fenêtre ouverte, en pause sinon

Style.ombreSuivie(F.cadre, F.voile, 1, 0.025)
Style.liseret(F.cadre, {AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 1, -36), ZIndex = 4}, 2.5, 0.02)
Style.coins(F.cadre, 40, 9)

-- ================= Bannière : trésor, titre doré, coffre =================
local banniere = creer("Frame", {Name = "Banniere", Position = UDim2.fromScale(0.015, 0.025), Size = UDim2.fromScale(0.97, 0.2),
	BackgroundColor3 = Color3.fromRGB(96, 52, 26), ZIndex = 4, Parent = fenetre}, {coin(0.2)})
StyleGloire.bois(banniere)
StyleGloire.cadreOr(banniere, 3)
local velours = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.78),
	BackgroundColor3 = Color3.fromRGB(40, 110, 70), ZIndex = 4, Parent = banniere}, {coin(0.3), creer("UIGradient", {Transparency = transparences(1, 0.35, 1)})})
table.insert(boucles, TweenService:Create(velours, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.45}))
local piece = IconesCarnet.piece(banniere)
piece.AnchorPoint, piece.Position, piece.Size, piece.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.075, 0.45), UDim2.fromScale(1.1, 1.1), 6
piece.SizeConstraint = Enum.SizeConstraint.RelativeYY
piece.Rotation = -10
table.insert(boucles, TweenService:Create(piece, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{Rotation = 6, Position = UDim2.fromScale(0.075, 0.38)}))
local tresor = IconesCarnet.tas(banniere, 3)
tresor.AnchorPoint, tresor.Position, tresor.Size, tresor.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.925, 0.46), UDim2.fromScale(1.3, 1.3), 6
tresor.SizeConstraint = Enum.SizeConstraint.RelativeYY
local titreBanniere = texte({Text = "CADEAU DU JOUR", TextSize = 40, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.68, 0.52), ZIndex = 7, Parent = banniere})
StyleGloire.biseau(titreBanniere)
contour(titreBanniere, 3)
local sousTitre = texte({Text = "", Font = Style.CORPS, TextSize = 18, TextColor3 = StyleGloire.SOUS_TITRE, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.66, 0.3), ZIndex = 7, Parent = banniere})
contour(sousTitre, 1.5)
for _, p in {{0.17, 0.25}, {0.83, 0.2}, {0.2, 0.8}, {0.8, 0.78}} do
	StyleGloire.cristal(banniere, UDim2.fromScale(p[1], p[2]), 9, if p[2] < 0.5 then StyleGloire.CRISTAL else StyleGloire.CRISTAL_VIOLET).ZIndex = 6
end
for k, p in {{0.14, 0.12, 0.42}, {0.88, 0.85, 0.36}, {0.6, 0.12, 0.3}} do
	local e = IconesCarnet.etincelle(banniere, UDim2.fromScale(p[1], p[2]), p[3], 8)
	table.insert(boucles, TweenService:Create(e, TweenInfo.new(0.9 + k * 0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{Size = UDim2.fromScale(p[3] * 0.35, p[3] * 0.35), Rotation = 45}))
end
Style.reflet(banniere, boucles, {z = 9, arrondi = 0.2, force = 0.35, duree = 1.4, pause = 3.2})

-- ================= Ruban de section =================
local tete = creer("Frame", {Name = "Section", Position = UDim2.fromScale(0.015, 0.25), Size = UDim2.fromScale(0.97, 0.085), BackgroundTransparency = 1,
	ZIndex = 4, Parent = fenetre})
for _, s in {0, 1} do
	local filet = creer("Frame", {AnchorPoint = Vector2.new(s, 0.5), Position = UDim2.fromScale(s, 0.45), Size = UDim2.new(0.5, 0, 0, 3),
		BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 4, Parent = tete}, {creer("UIGradient", {Color = ColorSequence.new(StyleGloire.OR_CLAIR, StyleGloire.OR_MOYEN),
		Transparency = NumberSequence.new(if s == 0 then 1 else 0, if s == 0 then 0 else 1)})})
	StyleGloire.cristal(filet, UDim2.fromScale(if s == 0 then 0.04 else 0.96, 0.5), 9, StyleGloire.CRISTAL).ZIndex = 5
end
local ruban = Style.ruban(tete, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.42, 1), ZIndex = 5},
	"SÉRIE DE 7 JOURS", Color3.fromRGB(160, 34, 40), 26)
creer("UISizeConstraint", {MinSize = Vector2.new(240, 0), MaxSize = Vector2.new(420, 54), Parent = ruban})

-- ================= Cartes des 7 jours =================
local rangee = creer("Frame", {Position = UDim2.fromScale(0.015, 0.355), Size = UDim2.fromScale(0.97, 0.44), BackgroundTransparency = 1, ZIndex = 4, Parent = fenetre},
	{creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.011, 0), SortOrder = Enum.SortOrder.LayoutOrder})})

-- Icône par jour : la récompense grossit au fil de la série (jour 3 = boost de vente, jour 7 = grand trésor)
local function dessinerIcone(boite: Frame, jour: number)
	if jour == 1 then
		IconesCarnet.piece(boite)
	elseif jour == 3 then
		IconesCarnet.eclair(boite)
	elseif jour == 7 then
		IconesCarnet.tas(boite, 3)
	else
		IconesCarnet.tas(boite, if jour <= 4 then 1 else 2)
	end
end

type Case = {cadre: Frame, voileSombre: Frame, lisOr: UIStroke, lisCouleur: UIStroke, roue: Frame, sceau: Frame, etiquette: Frame,
	texteEtiquette: TextLabel, montant: TextLabel, bonus: TextLabel, echelle: UIScale, pulse: Tween, accent: Color3}
local cases: {Case} = {}
for jour = 1, 7 do
	local grand = jour == 7
	local accent = if grand then Color3.fromRGB(255, 196, 72) elseif jour == 3 then VIOLET else Color3.fromRGB(255, 150, 40)
	local c = creer("Frame", {Name = "Jour" .. jour, LayoutOrder = jour, Size = UDim2.fromScale(if grand then 0.16 else 0.122, if grand then 1 else 0.92),
		BackgroundColor3 = if grand then Color3.fromRGB(84, 56, 26) else Color3.fromRGB(52, 40, 32), ZIndex = 4, Parent = rangee},
		{coin(0.08), trait(ENCRE, 3), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 245, 235), Color3.fromRGB(140, 120, 105))})})
	local echelle = creer("UIScale", {Parent = c})
	-- liserés : or biseauté (jour actuel, et jour 7) ou couleur de l'état
	local lis = creer("Frame", {Name = "Liseret", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1, ZIndex = 10, Parent = c}, {coin(0.07)})
	local lisOr = StyleGloire.cadreOr(lis, 3)
	local lisC = creer("Frame", {Name = "LiseretCouleur", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1, ZIndex = 10, Parent = c}, {coin(0.07)})
	local lisCouleur = trait(accent, 2, 0.2)
	lisCouleur.Parent = lisC
	-- étiquette « JOUR n » en haut
	local etiquette = creer("Frame", {Name = "Etiquette", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.035), Size = UDim2.fromScale(0.86, 0.13),
		BackgroundColor3 = accent, ZIndex = 8, Parent = c}, {coin(0.3), trait(ENCRE, 2), creer("UIGradient", {Rotation = 90,
		Color = ColorSequence.new(BLANC, Color3.fromRGB(160, 160, 160))})})
	local texteEtiquette = texte({Text = "JOUR " .. jour, TextSize = 18, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromScale(0.88, 0.74), ZIndex = 9, Parent = etiquette})
	contour(texteEtiquette, 1.5)
	-- vitrine : fond teinté, halo qui respire, rayons (jour actuel), socle lumineux, icône
	local vitrine = creer("Frame", {Name = "Vitrine", Position = UDim2.fromScale(0.07, 0.19), Size = UDim2.fromScale(0.86, 0.48),
		BackgroundColor3 = accent:Lerp(NOIR, 0.62), ClipsDescendants = true, ZIndex = 5, Parent = c}, {coin(0.1), trait(ENCRE, 2),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 150, 150), BLANC)})})
	local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.9, 0.9),
		SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 5, Parent = vitrine},
		{coin(0.5), creer("UIGradient", {Transparency = transparences(1, 0.35, 1)})})
	table.insert(boucles, TweenService:Create(halo, TweenInfo.new(1.5 + (jour % 3) * 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{BackgroundTransparency = 0.5}))
	local roue = creer("Frame", {Name = "Rayons", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(1.1, 1.1),
		SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = 1, Visible = false, ZIndex = 5, Parent = vitrine})
	for k = 0, 3 do
		creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.1, 1), Rotation = k * 45,
			BackgroundColor3 = StyleGloire.OR_CLAIR, BorderSizePixel = 0, ZIndex = 5, Parent = roue}, {creer("UIGradient", {Rotation = 90,
			Transparency = transparences(1, 0.45, 1)})})
	end
	table.insert(boucles, TweenService:Create(roue, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation = 360}))
	local socle = Style.socle(vitrine, 5, boucles, {Position = UDim2.fromScale(0.5, 0.97), Size = UDim2.fromScale(0.62, 0.22)})
	socle.teinter(accent)
	local boite = IconesCarnet.boite(vitrine, {Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 6})
	dessinerIcone(boite, jour)
	-- sceau « pris » (coche dorée)
	local sceau = IconesCarnet.coche(c)
	sceau.AnchorPoint, sceau.Position, sceau.Size, sceau.ZIndex, sceau.Visible = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.43), UDim2.fromScale(0.62, 0.62), 12, false
	sceau.SizeConstraint = Enum.SizeConstraint.RelativeXX
	-- montant et bonus
	local montant = texte({Text = "", TextSize = 22, TextColor3 = StyleGloire.OR_CLAIR, Position = UDim2.fromScale(0.05, 0.7), Size = UDim2.fromScale(0.9, 0.13),
		ZIndex = 6, Parent = c})
	contour(montant, 2)
	local bonus = texte({Text = "", Font = Style.CORPS, TextSize = 14, TextColor3 = Color3.fromRGB(220, 180, 255), Position = UDim2.fromScale(0.05, 0.84),
		Size = UDim2.fromScale(0.9, 0.11), ZIndex = 6, Parent = c})
	contour(bonus, 1.5)
	-- voile sombre sur les jours déjà pris
	local voileSombre = creer("Frame", {Name = "Pris", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NOIR, BackgroundTransparency = 0.5, Visible = false,
		ZIndex = 11, Parent = c}, {coin(0.08)})
	local pulse = TweenService:Create(echelle, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.06})
	cases[jour] = {cadre = c, voileSombre = voileSombre, lisOr = lisOr, lisCouleur = lisCouleur, roue = roue, sceau = sceau, etiquette = etiquette,
		texteEtiquette = texteEtiquette, montant = montant, bonus = bonus, echelle = echelle, pulse = pulse, accent = accent}
end

-- ================= Bouton lingot =================
local bouton = creer("TextButton", {Name = "Recuperer", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.825),
	Size = UDim2.fromScale(0.4, 0.13), BackgroundColor3 = VERT, ZIndex = 6, Parent = fenetre}, {coin(0.25), trait(ENCRE, 3),
	creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 220, 220)), ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 130, 130))})}),
	creer("UISizeConstraint", {MaxSize = Vector2.new(380, 70)})})
local anneau = creer("Frame", {Name = "AnneauOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 7, 1, 7),
	BackgroundTransparency = 1, ZIndex = 6, Parent = bouton}, {coin(0.28)})
StyleGloire.cadreOr(anneau, 2.5)
creer("Frame", {Name = "Lustre", Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.36), BackgroundColor3 = BLANC,
	BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 7, Parent = bouton}, {coin(0.5)})
local refletBouton = Style.reflet(bouton, boucles, {z = 8, arrondi = 0.25, force = 0.55, duree = 0.9, pause = 1.6})
local texteBouton = texte({Name = "Texte", Text = "RÉCUPÉRER", TextSize = 32, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.88, 0.7), ZIndex = 9, Parent = bouton})
contour(texteBouton, 2.5)
UI.reactif(bouton, 1.06)

-- ================= Bouton « Cadeau du jour » et pastille de boost =================
local railCadeau = RailHUD.bouton({nom = "Cadeau", ordre = 3, icone = "🎁", texte = "CADEAU DU JOUR", couleur = Color3.fromRGB(150, 104, 30),
	sousTitre = "Prends-le avant minuit"})
railCadeau.visible(false)
local cadeau = railCadeau.bouton

-- secondes avant le prochain cadeau : la série change de jour à 0 h UTC (Quotidien.server, os.time() // 86400)
local function resteAvantDemain(): number
	return 86400 - os.time() % 86400
end
local function chrono(r: number): string
	return string.format("%d:%02d:%02d", r // 3600, (r // 60) % 60, r % 60)
end

-- ================= État =================
local etat: any = nil
local function majFenetre()
	if not etat then return end
	local reste = resteAvantDemain()
	sousTitre.Text = if etat.disponible then string.format("Jour %d sur 7 : reviens chaque jour, la récompense grandit !", etat.jour)
		else string.format("Déjà pris aujourd'hui. Jour %d dans %d h %02d min !", etat.jour % 7 + 1, reste // 3600, (reste // 60) % 60)
	local demain = if etat.disponible then 0 else etat.jour % 7 + 1
	for jour, c in cases do
		local r = etat.recompenses[jour]
		c.montant.Text = if r then "+" .. UI.milliers(r.pieces) else ""
		c.bonus.Text = if r and r.boost > 0 then string.format("VENTE ×2 · %d MIN", r.boost // 60) else (if r then "pièces" else "")
		c.bonus.TextColor3 = if r and r.boost > 0 then Color3.fromRGB(220, 180, 255) else StyleGloire.SOUS_TITRE
		-- série de 7 terminée aujourd'hui : demain on repart au jour 1, les 7 cartes restent « prises »
		local pris = jour < etat.jour or (jour == etat.jour and not etat.disponible)
		local actuel = jour == etat.jour and etat.disponible
		local estDemain = jour == demain and not pris
		c.voileSombre.Visible = pris
		c.sceau.Visible = pris
		c.roue.Visible = actuel
		c.lisOr.Enabled = actuel or estDemain or (jour == 7 and not pris)
		c.lisCouleur.Enabled = not c.lisOr.Enabled
		c.lisCouleur.Color = if pris then VERT_PRIS else c.accent
		c.etiquette.BackgroundColor3 = if actuel then VERT elseif estDemain then StyleGloire.OR_MOYEN elseif pris then VERT_PRIS:Lerp(NOIR, 0.3) else c.accent
		c.texteEtiquette.Text = if actuel then "AUJOURD'HUI" elseif estDemain then "DEMAIN" elseif pris then "PRIS" else "JOUR " .. jour
		if actuel and F.estOuverte() then
			c.pulse:Play()
		else
			c.pulse:Pause()
			c.echelle.Scale = 1
		end
	end
	bouton.Active = etat.disponible
	bouton.BackgroundColor3 = if etat.disponible then VERT else T.Inactif
	texteBouton.Text = if etat.disponible then "RÉCUPÉRER" else "PROCHAIN DANS " .. chrono(reste)
	refletBouton.Visible = etat.disponible
	anneau.Visible = etat.disponible
	railCadeau.definir(if etat.disponible then "CADEAU DU JOUR · PRÊT !" else "CADEAU DU JOUR · DANS " .. chrono(reste))
	railCadeau.pastille(if etat.disponible then 1 else 0)
	railCadeau.visible(not voile.Visible)
end

local function ouvrir()
	-- Le bonus de connexion attend la fermeture du cadeau, même si le guide passe d'abord.
	gui:SetAttribute("CadeauDuJourEnCours", true)
	-- le guide de découverte (Guide.client.lua) passe d'abord
	while joueur:GetAttribute("GuideActif") do
		task.wait(0.5)
	end
	F.ouvrir()
	for _, t in boucles do
		t:Play()
	end
	UI.pop(banniere, 0.8)
	railCadeau.visible(false)
	majFenetre()
end
local function fermerFenetre()
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(function()
	gui:SetAttribute("CadeauDuJourEnCours", false)
	for _, t in boucles do
		t:Pause()
	end
	majFenetre()
end)
cadeau.Activated:Connect(ouvrir)

local enCours = false
bouton.Activated:Connect(function()
	if enCours or not (etat and etat.disponible) then return end
	enCours = true
	local rf = ReplicatedStorage:FindFirstChild("QuotidienReclamer")
	local ok, r = pcall(function()
		return (rf :: RemoteFunction):InvokeServer()
	end)
	enCours = false
	if ok and type(r) == "table" then
		toast(tostring(r.message or ""), r.ok == true)
		if r.ok then
			UI.jouer("recuperer")
			UI.celebrer(fenetre, T.Or, "JOUR " .. tostring(r.jour or "") .. " !")
			local c = cases[tonumber(r.jour) or 0]
			if c then
				c.sceau.Visible = true
				c.voileSombre.Visible = true
				UI.pop(c.sceau, 0.5)
			end
			Style.pluiePieces(fenetre, Vector2.new(0.5, 0.6), 30, 40)
			task.delay(1.6, fermerFenetre)
		end
	end
end)

-- Ouverture automatique (08/12) : 10 s après la fin du tutoriel pour un nouveau joueur (attribut « TutoEtape »
-- posé par ParcoursTuto : étape du tuto, « fini », ou « aucun » hors tuto), sinon 10 s après l'apparition sur la carte.
local DELAI_CADEAU = 10
local apparition = os.clock()
if not joueur.Character then
	task.spawn(function()
		joueur.CharacterAdded:Wait()
		apparition = os.clock() -- apparition réelle sur la carte
	end)
end
local function ouvrirPlusTard()
	-- le bonus de connexion (Recompenses.client) attend aussi : il passera après le cadeau, jamais pendant le tuto
	gui:SetAttribute("CadeauDuJourEnCours", true)
	local t0 = os.clock()
	while joueur:GetAttribute("TutoEtape") == nil and os.clock() - t0 < 20 do
		task.wait(0.5)
	end
	local etape = joueur:GetAttribute("TutoEtape")
	if etape ~= nil and etape ~= "aucun" and etape ~= "fini" then
		-- tuto en cours : on attend sa fin (la bannière « TUTORIEL TERMINÉ ! » passe d'abord)
		while joueur.Parent and joueur:GetAttribute("TutoEtape") ~= "fini" and joueur:GetAttribute("TutoEtape") ~= "aucun" do
			joueur:GetAttributeChangedSignal("TutoEtape"):Wait()
		end
		task.wait(DELAI_CADEAU)
		-- 10/12 : la fenêtre « Tuto avancé » passe d'abord (ChoixTutoAvance.client)
		while joueur.Parent and joueur:GetAttribute("ChoixTutoAvance") do
			task.wait(0.5)
		end
		task.wait(1.5)
	else
		task.wait(math.max(0, DELAI_CADEAU - (os.clock() - apparition)))
		-- 10/12 : fenêtre « Tuto avancé » reproposée à la connexion : elle passe d'abord
		if joueur:GetAttribute("ChoixTutoAvance") then
			while joueur.Parent and joueur:GetAttribute("ChoixTutoAvance") do
				task.wait(0.5)
			end
			task.wait(1.5)
		end
	end
	if joueur.Parent and etat and etat.disponible and not F.estOuverte() then
		ouvrir()
	elseif not F.estOuverte() then
		gui:SetAttribute("CadeauDuJourEnCours", false)
	end
end

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("Quotidien", 60)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(nouvel)
			if type(nouvel) ~= "table" or type(nouvel.recompenses) ~= "table" then return end
			local premier = etat == nil
			etat = nouvel
			if premier and etat.disponible then
				task.spawn(ouvrirPlusTard)
			else
				majFenetre()
			end
		end)
	end
end)

-- compte à rebours du prochain cadeau (rail et fenêtre) ; à minuit UTC le cadeau suivant devient disponible
-- (le serveur revérifie tout au moment de « Récupérer »)
task.spawn(function()
	local jourVu = os.time() // 86400
	while true do
		task.wait(1)
		if etat then
			local j = os.time() // 86400
			if j ~= jourVu then
				jourVu = j
				if not etat.disponible then
					etat.jour = etat.jour % 7 + 1
					etat.disponible = true
				end
			end
			if not etat.disponible or not F.estOuverte() then
				majFenetre()
			end
		end
	end
end)
