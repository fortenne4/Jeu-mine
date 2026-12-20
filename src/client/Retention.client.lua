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
local ImagesBoutique = require(script.Parent:WaitForChild("ImagesBoutique")) -- poignée, bourse, coffre… de la boutique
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
-- 18/12 : la fenêtre EST la maquette « Récompense du jour » (assets/jour, découpée par assets/jour/decoupe_jour.py) :
-- cadre de fer, planche de titre entre les cristaux, 7 cartes dorées, bouton « Récupérer » ; titres, étiquettes, icônes
-- et montants effacés de l'image puis réécrits ici (traduits, à jour). Icônes : pièce et éclair détourés de la maquette.
local IMG_GAUCHE = "rbxassetid://134579430298743" -- jour_fond_gauche_v2.png (802 × 877)
local IMG_DROITE = "rbxassetid://74402739331375" -- jour_fond_droite_v2.png (803 × 877)
local LARG, HAUT, DX, DY = 1605, 877, 34, 13 -- taille du fond, et décalage du rognage dans la maquette (1672 × 941)
local function Z(x0: number, y0: number, x1: number, y1: number): (UDim2, UDim2)
	return UDim2.fromScale((x0 - DX) / LARG, (y0 - DY) / HAUT), UDim2.fromScale((x1 - x0) / LARG, (y1 - y0) / HAUT)
end
local CREME = Color3.fromRGB(255, 244, 222)
local BRUN = Color3.fromRGB(58, 26, 6)

local F = StyleNain.fenetre(gui, {nom = "Quotidien", titre = "Récompense du jour", taille = Vector2.new(0.8, 0.74), max = Vector2.new(1300, 711)})
local fenetre = F.contenu
local voile = F.voile
local boucles: {Tween} = {} -- animations en boucle : jouées fenêtre ouverte, en pause sinon
-- on garde de la fenêtre commune l'ouverture, la fermeture (Échap, manette, curseur) et le bouton X ; l'habillage vient de l'image
for _, e in F.cadre:GetChildren() do
	if e ~= F.contenu and e ~= F.fermer and not e:IsA("UISizeConstraint") and not e:IsA("UIScale") then
		e:Destroy()
	end
end
F.cadre.BackgroundTransparency = 1
creer("UIAspectRatioConstraint", {AspectRatio = LARG / HAUT, Parent = F.cadre})
for _, e in fenetre:GetChildren() do
	e:Destroy()
end
fenetre.Position, fenetre.Size, fenetre.BackgroundTransparency = UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 1
creer("ImageLabel", {Name = "FondGauche", Image = IMG_GAUCHE, BackgroundTransparency = 1, Size = UDim2.fromScale(802 / LARG, 1), ZIndex = 1,
	Parent = fenetre})
creer("ImageLabel", {Name = "FondDroite", Image = IMG_DROITE, BackgroundTransparency = 1, Position = UDim2.fromScale(802 / LARG, 0),
	Size = UDim2.fromScale(803 / LARG, 1), ZIndex = 1, Parent = fenetre})
do -- croix rouge de l'image = bouton de fermeture
	local f = F.fermer
	for _, e in f:GetChildren() do
		if not e:IsA("UIScale") then e:Destroy() end
	end
	f.Text, f.BackgroundTransparency, f.AutoButtonColor, f.AnchorPoint, f.ZIndex = "", 1, false, Vector2.new(0, 0), 20
	f.Position, f.Size = Z(1497, 125, 1625, 237)
end
local function ecrit(txt: string, x0: number, y0: number, x1: number, y1: number, props: {[string]: any}?): TextLabel
	local p = props or {}
	p.Text = txt
	p.ZIndex = p.ZIndex or 5
	p.Parent = p.Parent or fenetre
	p.Position, p.Size = Z(x0, y0, x1, y1)
	return texte(p)
end
local function cerneBrun(l: TextLabel, e: number)
	creer("UIStroke", {Thickness = e, Color = BRUN, LineJoinMode = Enum.LineJoinMode.Round, Parent = l})
end

-- titre et ruban
local titre = ecrit("RÉCOMPENSE DU JOUR", 500, 78, 1190, 174, {TextSize = 90})
StyleGloire.biseau(titre)
cerneBrun(titre, 4)
UI.courber(titre, 690, 96, 22, 70) -- suit l'arrondi de la planche
cerneBrun(ecrit("SÉRIE DE 7 JOURS", 650, 220, 1035, 266, {TextSize = 52, TextColor3 = CREME}), 3)

-- ================= Cartes des 7 jours (cases de l'image) =================
local CARTES = {{89, 287}, {331, 504}, {546, 718}, {753, 930}, {964, 1144}, {1177, 1352}, {1387, 1581}}
local ICONES_JOURS = {"poignee", "poignee", "bourse", "bourse", "coffre", "coffre", "montagne"} -- 18/12 : jour 6 = même coffre que le jour 5
type Case = {cadre: Frame, voileSombre: Frame, sceau: Frame, texteEtiquette: TextLabel, imagePieces: ImageLabel, imageBoost: ImageLabel, montant: TextLabel, unite: TextLabel,
	tag: Frame, texteTag: TextLabel, lueur: UIStroke, echelle: UIScale, pulse: Tween}
local cases: {Case} = {}
for jour, cx in CARTES do
	local x0, x1 = cx[1], cx[2]
	-- zone de la carte entière (étiquette comprise) : voile, sceau, lueur du jour actuel
	local c = creer("Frame", {Name = "Jour" .. jour, BackgroundTransparency = 1, ZIndex = 7, Parent = fenetre}) -- au-dessus des icônes (coche visible)
	c.Position, c.Size = Z(x0 - 10, 293, x1 + 10, 686)
	local lueur = creer("UIStroke", {Thickness = 4, Color = Color3.fromRGB(255, 236, 120), Transparency = 1, Parent = creer("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = c}, {coin(0.06)})})
	table.insert(boucles, TweenService:Create(lueur, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Thickness = 7}))
	local texteEtiquette = ecrit("JOUR " .. jour, x0 + 10, 306, x1 - 10, 348, {TextSize = 44, TextColor3 = CREME, ZIndex = 6})
	cerneBrun(texteEtiquette, 3)
	-- icône du jour : poignée, bourse, coffre, trésor, montagne de pièces de la boutique (ça grossit au fil de la série)
	local icone = creer("Frame", {BackgroundTransparency = 1, ZIndex = 6, Parent = fenetre})
	icone.Position, icone.Size = Z(x0 + 6, 370, x1 - 6, 516)
	local imagePieces = ImagesBoutique.icone(icone, ICONES_JOURS[jour], {Size = UDim2.fromScale(1, 1), ZIndex = 6})
		or creer("ImageLabel", {Image = UI.IMAGE_TAS, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1),
		ZIndex = 6, Parent = icone})
	local imageBoost = creer("ImageLabel", {Image = IconesCarnet.IMAGE_BOOST, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 6, Parent = icone})
	local echelle = creer("UIScale", {Parent = icone})
	local montant = ecrit("", x0 + 6, 525, x1 - 6, 575, {TextSize = 56, TextColor3 = CREME, ZIndex = 6})
	cerneBrun(montant, 3)
	local unite = ecrit("pièces", x0 + 6, 579, x1 - 6, 615, {TextSize = 36, TextColor3 = CREME, ZIndex = 6})
	cerneBrun(unite, 2.5)
	-- étiquette violette du boost (comme le jour 7 de la maquette)
	local tag = creer("Frame", {Name = "BonusVente", BackgroundColor3 = Color3.fromRGB(120, 20, 200), ZIndex = 6, Visible = false, Parent = fenetre},
		{coin(0.25), creer("UIStroke", {Thickness = 2, Color = Color3.fromRGB(200, 150, 255)}), creer("UIGradient", {Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 170))})})
	tag.Position, tag.Size = Z(x0 + 8, 630, x1 - 8, 670)
	local texteTag = texte({Text = "", TextSize = 30, TextColor3 = BLANC, Size = UDim2.fromScale(0.94, 0.8), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = 7, Parent = tag})
	contour(texteTag, 1.5)
	-- jour pris : voile sombre et coche
	local voileSombre = creer("Frame", {BackgroundColor3 = NOIR, BackgroundTransparency = 0.45, Visible = false, ZIndex = 8, Parent = c}, {coin(0.06)})
	voileSombre.Position, voileSombre.Size = UDim2.fromScale(0.04, 0.02), UDim2.fromScale(0.92, 0.96)
	local sceau = IconesCarnet.coche(c)
	sceau.AnchorPoint, sceau.Position, sceau.Size, sceau.ZIndex, sceau.Visible = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.38), UDim2.fromScale(0.55, 0.55), 9, false
	sceau.SizeConstraint = Enum.SizeConstraint.RelativeXX
	local pulse = TweenService:Create(echelle, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.1})
	cases[jour] = {cadre = c, voileSombre = voileSombre, sceau = sceau, texteEtiquette = texteEtiquette, imagePieces = imagePieces,
		imageBoost = imageBoost, montant = montant,
		unite = unite, tag = tag, texteTag = texteTag, lueur = lueur, echelle = echelle, pulse = pulse}
end

-- ================= Bouton « Récupérer » (bouton d'or de l'image) =================
-- Zone cliquable posée sur le bouton de l'image : il grossit au survol, s'enfonce au clic, un halo d'or pulse quand le
-- cadeau attend ; grisé avec le compte à rebours sinon.
local bouton = creer("TextButton", {Name = "Recuperer", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, ZIndex = 8,
	Selectable = true, Parent = fenetre})
bouton.Position, bouton.Size = Z(500, 724, 1186, 868)
local anneau = creer("Frame", {Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.97, 0.86),
	BackgroundColor3 = Color3.fromRGB(255, 236, 140), BackgroundTransparency = 0.85, ZIndex = 7, Parent = bouton},
	{coin(0.2), creer("UIStroke", {Thickness = 4, Color = Color3.fromRGB(255, 240, 150)})})
table.insert(boucles, TweenService:Create(anneau, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{BackgroundTransparency = 0.97, Size = UDim2.fromScale(1.0, 0.92)}))
local grise = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.74),
	BackgroundColor3 = Color3.fromRGB(46, 30, 18), BackgroundTransparency = 0.12, Visible = false, ZIndex = 8, Parent = bouton}, {coin(0.18),
	creer("UIStroke", {Thickness = 2, Color = Color3.fromRGB(150, 100, 40), Transparency = 0.3})})
local survolB = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.78),
	BackgroundColor3 = BLANC, BackgroundTransparency = 1, ZIndex = 8, Parent = bouton}, {coin(0.2)})
local refletBouton = Style.reflet(survolB, boucles, {z = 8, arrondi = 0.2, force = 0.5, duree = 0.9, pause = 1.6})
local texteBouton = texte({Name = "Texte", Text = "RÉCUPÉRER", TextSize = 84, TextColor3 = BRUN, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.58), ZIndex = 9, Parent = bouton})
local traitBouton = creer("UIStroke", {Thickness = 2, Color = Color3.fromRGB(255, 236, 160), LineJoinMode = Enum.LineJoinMode.Round, Parent = texteBouton})
local echelleBouton = creer("UIScale", {Parent = bouton})
local function pousser(s: number)
	TweenService:Create(echelleBouton, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = s}):Play()
end
bouton.MouseEnter:Connect(function()
	if bouton.Active then
		pousser(1.05)
		survolB.BackgroundTransparency = 0.88
	end
end)
bouton.MouseLeave:Connect(function()
	pousser(1)
	survolB.BackgroundTransparency = 1
end)
bouton.MouseButton1Down:Connect(function()
	if bouton.Active then pousser(0.95) end
end)
bouton.MouseButton1Up:Connect(function()
	pousser(if bouton.Active then 1.05 else 1)
end)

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
	local demain = if etat.disponible then 0 else etat.jour % 7 + 1
	for jour, c in cases do
		local r = etat.recompenses[jour]
		local pieces = if r then r.pieces or 0 else 0
		local boost = if r then r.boost or 0 else 0
		-- pièces (avec l'étiquette violette s'il y a aussi un boost), ou boost seul (éclair)
		c.imagePieces.Visible = pieces > 0 or boost <= 0
		c.imageBoost.Visible = not c.imagePieces.Visible
		c.montant.Text = if pieces > 0 then "+" .. UI.milliers(pieces) elseif boost > 0 then "Vente ×2" else ""
		c.unite.Text = if pieces > 0 then "pièces" elseif boost > 0 then string.format("%d min", boost // 60) else ""
		c.tag.Visible = pieces > 0 and boost > 0
		c.texteTag.Text = string.format("VENTE ×2 · %d MIN", boost // 60)
		-- série de 7 terminée aujourd'hui : demain on repart au jour 1, les 7 cartes restent « prises »
		local pris = jour < etat.jour or (jour == etat.jour and not etat.disponible)
		local actuel = jour == etat.jour and etat.disponible
		local estDemain = jour == demain and not pris
		c.voileSombre.Visible = pris
		c.sceau.Visible = pris
		c.lueur.Transparency = if actuel then 0 elseif estDemain then 0.5 else 1
		c.texteEtiquette.Text = if actuel then "AUJOURD'HUI" elseif estDemain then "DEMAIN" elseif pris then "PRIS" else "JOUR " .. jour
		if actuel and F.estOuverte() then
			c.pulse:Play()
		else
			c.pulse:Pause()
			c.echelle.Scale = 1
		end
	end
	bouton.Active = etat.disponible
	texteBouton.Text = if etat.disponible then "RÉCUPÉRER" else "PROCHAIN DANS " .. chrono(reste)
	-- grisé : texte crème cerné de brun sur fond sombre (avant : crème cerné de crème, illisible)
	texteBouton.TextColor3 = if etat.disponible then BRUN else CREME
	traitBouton.Color = if etat.disponible then Color3.fromRGB(255, 236, 160) else BRUN
	traitBouton.Thickness = if etat.disponible then 2 else 3
	texteBouton.Size = if etat.disponible then UDim2.fromScale(0.72, 0.58) else UDim2.fromScale(0.8, 0.42)
	grise.Visible = not etat.disponible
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
