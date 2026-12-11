-- Fenêtre « TUTO AVANCÉ » · SCRIPT CLIENT (10/12)
-- À la fin du tutoriel, propose la chaîne des 5 objectifs débutant (Partage › TutoParcours.OBJECTIFS) ou de l'ignorer.
-- Serveur (ParcoursTuto.lua) : attribut joueur « ChoixTutoAvance » = true tant que le joueur n'a pas répondu (fin du tuto,
-- et à chaque connexion jusqu'à la réponse) ; réponse par le RemoteEvent ReplicatedStorage › ChoixTutoAvance :
-- FireServer(true) = accepter, FireServer(false) = ignorer (définitif). Visuel seulement : le serveur revérifie tout.
-- Quand l'ouvrir :
-- * tuto fini pendant la partie : ~0,6 s après la SORTIE de la bannière « TUTORIEL TERMINÉ ! » (Tutoriel.client pose
--   « BanniereTutoFin » puis « TutoFeteFinie ») ; jamais les deux à l'écran en même temps ;
-- * attribut déjà vrai à la connexion : ~5 s après l'apparition du personnage ;
-- * jamais par-dessus une autre fenêtre (registre Curseur) ni pendant le guide de découverte (« GuideActif »).
-- Tutoriel.client (carte d'objectifs) et Retention.client (cadeau du jour) attendent la réponse.
-- Choix obligatoire : pas de croix. Entrée / A = accepter ; B (manette) = « non merci » ; Échap rouvre la fenêtre.
-- Habillage repris du cadeau du jour (Retention.client) : cadre nain, bannière en bois doré, ruban, cartes à vitrine.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local LogosGuilde = require(script.Parent:WaitForChild("LogosGuilde"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Manette = require(script.Parent:WaitForChild("Manette"))
local TutoParcours = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("TutoParcours"))
local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local T = UI.T

local joueur = Players.LocalPlayer
local NOM = "TutoAvance" -- clé de la fenêtre (Curseur, Manette)
local ATTRIBUT = "ChoixTutoAvance"
local SECOURS_BANNIERE = 12 -- attente max du signal de fin de bannière (Tutoriel.client absent)
local PAUSE_APRES_BANNIERE = 0.3 -- + 0,3 s plus bas (attendreCalme) : ~0,6 s après la sortie de la bannière
local DELAI_CONNEXION = 5 -- après l'apparition du personnage

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.new(0, 0, 0)
local ENCRE = StyleGloire.ENCRE
local VERT = Color3.fromRGB(0, 176, 111)

-- ================= Les 5 objectifs (depuis le module partagé) =================
local OBJECTIFS = TutoParcours.OBJECTIFS
local TOTAL = 0
for _, o in OBJECTIFS do
	TOTAL += o.pieces
end

-- Dessin, couleur et texte court de chaque objectif (mêmes logos que la carte d'objectif de Tutoriel.client)
type Vue = {logo: string, couleur: Color3?, accent: Color3, texte: string, badge: string?}
local function vueDe(o: any): Vue
	if o.id == "silex" then
		return {logo = "pioche", couleur = Color3.fromRGB(176, 170, 160), accent = Color3.fromRGB(176, 170, 160), texte = "Pioche de Silex"}
	elseif o.id == "cuivre" then
		return {logo = "pioche", couleur = Color3.fromRGB(222, 124, 70), accent = Color3.fromRGB(222, 124, 70), texte = "Pioche de Cuivre"}
	elseif o.id == "profondeur" then
		return {logo = "descente", accent = Color3.fromRGB(90, 150, 235), texte = string.format("Descends à -%d m", o.metres or 20)}
	elseif o.id == "minerai" then
		return {logo = "pepite", couleur = Color3.fromRGB(120, 210, 255), accent = Color3.fromRGB(190, 110, 255), texte = "Nouveau minerai",
			badge = "?"}
	elseif o.id == "margot" then
		return {logo = "parchemin", accent = Color3.fromRGB(255, 196, 72), texte = "Va voir Margot"}
	end
	return {logo = "etoile", accent = T.Or, texte = ""}
end

-- ================= Petits outils (comme Retention.client) =================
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
local function pasTraduire(racine: Instance)
	if racine:IsA("TextLabel") then
		racine:SetAttribute("PasTraduire", true)
	end
	for _, d in racine:GetDescendants() do
		if d:IsA("TextLabel") then
			d:SetAttribute("PasTraduire", true)
		end
	end
end

-- ================= État =================
local F: any = nil -- fenêtre StyleNain (construite à la première ouverture seulement)
local fenetre: Frame
local banniere: Frame
local boutonOui: TextButton
local boutonNon: TextButton
local definirTotal: (number, boolean?) -> ()
local boucles: {Tween} = {} -- animations en boucle : jouées fenêtre ouverte, en pause sinon
type Carte = {echelle: UIScale}
local cartes: {Carte} = {}

local repondu = false -- un choix a été fait pour cette ouverture
local envoye = false -- réponse envoyée au serveur (une seule fois par session)
local ouvrir: () -> ()

local function envoyer(accepte: boolean)
	if envoye then return end
	envoye = true
	task.spawn(function()
		local ev = ReplicatedStorage:WaitForChild("ChoixTutoAvance", 10)
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer(accepte)
		end
	end)
end

-- Centre d'un bouton, en fraction de la scène (pour la gerbe d'étincelles)
local function centreDans(o: GuiObject, scene: GuiObject): Vector2
	local c = o.AbsolutePosition + o.AbsoluteSize / 2 - scene.AbsolutePosition
	local t = scene.AbsoluteSize
	if t.X <= 0 or t.Y <= 0 then
		return Vector2.new(0.5, 0.5)
	end
	return Vector2.new(c.X / t.X, c.Y / t.Y)
end

local function repondre(accepte: boolean)
	if repondu or envoye or not F then return end
	repondu = true
	boutonOui.Active = false
	boutonNon.Active = false
	if accepte then
		UI.jouer("recompense")
		UI.pop(boutonOui, 1.15)
		local c = centreDans(boutonOui, fenetre)
		UI.gerbe(fenetre, T.Or, 26, c)
		UI.gerbe(fenetre, Color3.fromRGB(120, 255, 170), 12, c)
		UI.celebrer(fenetre, T.Or)
		task.delay(1, function()
			F.fermerFenetre()
			envoyer(true)
		end)
	else
		UI.jouer("clic")
		UI.pop(boutonNon, 0.85)
		task.delay(0.15, function()
			F.fermerFenetre()
			envoyer(false)
		end)
	end
end

-- ================= Construction (une seule fois) =================
local function construire()
	-- 11/12 : la Silex s'achète pendant le tuto ; le serveur saute alors ce but, la fenêtre ne l'affiche pas
	-- (OBJECTIFS garde ses 5 numéros : ils sont dans les sauvegardes)
	local pioche = joueur:GetAttribute("Pioche")
	if pioche and pioche ~= Pioches.DEPART then
		local restants = {}
		TOTAL = 0
		for _, o in OBJECTIFS do
			if o.id ~= "silex" then
				table.insert(restants, o)
				TOTAL += o.pieces
			end
		end
		OBJECTIFS = restants
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "ChoixTutoAvance"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 22 -- au-dessus du cadeau du jour (20)
	gui.Parent = joueur:WaitForChild("PlayerGui")
	Style.polices(gui)

	F = StyleNain.fenetre(gui, {nom = NOM, titre = "Nouveau défi", taille = Vector2.new(0.74, 0.72), max = Vector2.new(940, 580)})
	F.fermer.Visible = false -- il faut choisir : pas de croix
	fenetre = F.contenu
	Style.ombreSuivie(F.cadre, F.voile, 1, 0.025)
	Style.liseret(F.cadre, {AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 1, -36), ZIndex = 4}, 2.5, 0.02)
	Style.coins(F.cadre, 40, 9)

	-- ===== Bannière : sceau « 2 », titre doré, pioche =====
	banniere = creer("Frame", {Name = "Banniere", Position = UDim2.fromScale(0.015, 0.025), Size = UDim2.fromScale(0.97, 0.22),
		BackgroundColor3 = Color3.fromRGB(96, 52, 26), ZIndex = 4, Parent = fenetre}, {coin(0.2)})
	StyleGloire.bois(banniere)
	StyleGloire.cadreOr(banniere, 3)
	local velours = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.8),
		BackgroundColor3 = Color3.fromRGB(200, 90, 30), ZIndex = 4, Parent = banniere}, {coin(0.3), creer("UIGradient", {Transparency = transparences(1, 0.35, 1)})})
	table.insert(boucles, TweenService:Create(velours, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.5}))
	-- sceau de cire « 2 » : c'est le 2e tuto
	local zoneSceau = creer("Frame", {Name = "Sceau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.075, 0.5), Size = UDim2.fromScale(1.15, 1.15),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Rotation = -8, ZIndex = 6, Parent = banniere})
	LogosGuilde.sceau(zoneSceau, Color3.fromRGB(176, 36, 36), "2")
	pasTraduire(zoneSceau)
	table.insert(boucles, TweenService:Create(zoneSceau, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{Rotation = 6, Position = UDim2.fromScale(0.075, 0.44)}))
	-- pioche dorée qui se balance
	local zonePioche = creer("Frame", {Name = "Pioche", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.925, 0.5), Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Rotation = 10, ZIndex = 6, Parent = banniere})
	LogosGuilde.creer("pioche", zonePioche, T.Or)
	table.insert(boucles, TweenService:Create(zonePioche, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Rotation = -14}))
	local titre = texte({Text = "TUTO AVANCÉ", TextSize = 46, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.05), Size = UDim2.fromScale(0.68, 0.56), ZIndex = 7, Parent = banniere})
	StyleGloire.biseau(titre)
	contour(titre, 3)
	local sousTitre = texte({Text = "Deviens un vrai mineur !", Font = Style.CORPS, TextSize = 22, TextColor3 = StyleGloire.SOUS_TITRE,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromScale(0.64, 0.3), ZIndex = 7, Parent = banniere})
	contour(sousTitre, 1.5)
	for _, p in {{0.17, 0.25}, {0.83, 0.2}, {0.2, 0.8}, {0.8, 0.78}} do
		StyleGloire.cristal(banniere, UDim2.fromScale(p[1], p[2]), 9, if p[2] < 0.5 then StyleGloire.CRISTAL else StyleGloire.CRISTAL_VIOLET).ZIndex = 6
	end
	for k, p in {{0.14, 0.12, 0.42}, {0.87, 0.86, 0.36}, {0.62, 0.1, 0.3}} do
		local e = IconesCarnet.etincelle(banniere, UDim2.fromScale(p[1], p[2]), p[3], 8)
		table.insert(boucles, TweenService:Create(e, TweenInfo.new(0.9 + k * 0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{Size = UDim2.fromScale(p[3] * 0.35, p[3] * 0.35), Rotation = 45}))
	end
	Style.reflet(banniere, boucles, {z = 9, arrondi = 0.2, force = 0.35, duree = 1.4, pause = 3.2})

	-- ===== Ruban « 5 ÉTAPES » =====
	local tete = creer("Frame", {Name = "Section", Position = UDim2.fromScale(0.015, 0.265), Size = UDim2.fromScale(0.97, 0.08), BackgroundTransparency = 1,
		ZIndex = 4, Parent = fenetre})
	for _, s in {0, 1} do
		local filet = creer("Frame", {AnchorPoint = Vector2.new(s, 0.5), Position = UDim2.fromScale(s, 0.45), Size = UDim2.new(0.5, 0, 0, 3),
			BackgroundColor3 = BLANC, BorderSizePixel = 0, ZIndex = 4, Parent = tete}, {creer("UIGradient", {Color = ColorSequence.new(StyleGloire.OR_CLAIR, StyleGloire.OR_MOYEN),
			Transparency = NumberSequence.new(if s == 0 then 1 else 0, if s == 0 then 0 else 1)})})
		StyleGloire.cristal(filet, UDim2.fromScale(if s == 0 then 0.04 else 0.96, 0.5), 9, StyleGloire.CRISTAL).ZIndex = 5
	end
	local ruban = Style.ruban(tete, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.36, 1), ZIndex = 5},
		string.format("%d ÉTAPES", #OBJECTIFS), Color3.fromRGB(176, 70, 30), 26)
	creer("UISizeConstraint", {MinSize = Vector2.new(200, 0), MaxSize = Vector2.new(380, 52), Parent = ruban})

	-- ===== Les 5 cartes illustrées =====
	local rangee = creer("Frame", {Name = "Etapes", Position = UDim2.fromScale(0.015, 0.36), Size = UDim2.fromScale(0.97, 0.4), BackgroundTransparency = 1,
		ZIndex = 4, Parent = fenetre}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.005, 0), SortOrder = Enum.SortOrder.LayoutOrder})})
	local nb = #OBJECTIFS
	local largeur = (0.98 - (nb - 1) * 0.035) / nb -- cartes + flèches + espacements = 98 % de la rangée
	for i, o in OBJECTIFS do
		local vue = vueDe(o)
		local accent = vue.accent
		if i > 1 then
			-- flèche dorée entre deux cartes
			local fleche = creer("Frame", {Name = "Fleche" .. i, LayoutOrder = i * 2 - 1, Size = UDim2.fromScale(0.025, 0.2), BackgroundTransparency = 1,
				Rotation = -90, ZIndex = 5, Parent = rangee})
			LogosGuilde.creer("chevron", fleche, StyleGloire.OR_CLAIR)
		end
		local c = creer("Frame", {Name = "Etape" .. i, LayoutOrder = i * 2, Size = UDim2.fromScale(largeur, 0.96),
			BackgroundColor3 = Color3.fromRGB(52, 40, 32), ZIndex = 4, Parent = rangee},
			{coin(0.08), trait(ENCRE, 3), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 245, 235), Color3.fromRGB(140, 120, 105))})})
		local echelle = creer("UIScale", {Parent = c})
		local lis = creer("Frame", {Name = "Liseret", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8),
			BackgroundTransparency = 1, ZIndex = 10, Parent = c}, {coin(0.07)})
		trait(accent, 2, 0.2).Parent = lis
		-- vitrine : fond teinté, halo qui respire, socle lumineux, dessin qui se balance
		local vitrine = creer("Frame", {Name = "Vitrine", Position = UDim2.fromScale(0.07, 0.06), Size = UDim2.fromScale(0.86, 0.58),
			BackgroundColor3 = accent:Lerp(NOIR, 0.62), ClipsDescendants = true, ZIndex = 5, Parent = c}, {coin(0.1), trait(ENCRE, 2),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 150, 150), BLANC)})})
		local halo = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.9, 0.9),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 5, Parent = vitrine},
			{coin(0.5), creer("UIGradient", {Transparency = transparences(1, 0.35, 1)})})
		table.insert(boucles, TweenService:Create(halo, TweenInfo.new(1.4 + (i % 3) * 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{BackgroundTransparency = 0.5}))
		local socle = Style.socle(vitrine, 5, boucles, {Position = UDim2.fromScale(0.5, 0.98), Size = UDim2.fromScale(0.62, 0.2)})
		socle.teinter(accent)
		local zone = creer("Frame", {Name = "Dessin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.72, 0.72),
			BackgroundTransparency = 1, Rotation = if i % 2 == 0 then 6 else -6, ZIndex = 6, Parent = vitrine},
			{creer("UIAspectRatioConstraint", {AspectRatio = 1})})
		LogosGuilde.creer(vue.logo, zone, vue.couleur)
		table.insert(boucles, TweenService:Create(zone, TweenInfo.new(1.3 + i * 0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{Rotation = if i % 2 == 0 then -6 else 6}))
		if vue.badge then
			local p = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.84, 0.18), Size = UDim2.fromScale(0.38, 0.38),
				BackgroundColor3 = BLANC, ZIndex = 20, Parent = zone}, {coin(0.5), trait(ENCRE, 2),
				creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 140), Color3.fromRGB(230, 130, 20))})})
			local l = texte({Text = vue.badge, Font = Style.CORPS, TextSize = 30, TextColor3 = Color3.fromRGB(60, 26, 4), Size = UDim2.fromScale(1, 1),
				ZIndex = 21, Parent = p})
			pasTraduire(l)
		end
		-- numéro de l'étape (pastille dorée à cheval sur le coin)
		local numero = creer("Frame", {Name = "Numero", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.1, 0.05), Size = UDim2.fromScale(0.28, 0.28),
			SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundColor3 = BLANC, ZIndex = 12, Parent = c}, {coin(0.5), trait(ENCRE, 2.5)})
		StyleGloire.fondOr(numero)
		local chiffre = texte({Text = tostring(i), TextSize = 24, TextColor3 = Color3.fromRGB(70, 34, 8), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 13, Parent = numero})
		pasTraduire(chiffre)
		-- ce qu'il faut faire (2-3 mots)
		local quoi = texte({Text = vue.texte, Font = Style.CORPS, TextSize = 20, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.fromScale(0.92, 0.18), TextWrapped = true, ZIndex = 6, Parent = c})
		contour(quoi, 1.5)
		-- gain de l'étape : petite pièce + « +20 »
		local gain = creer("Frame", {Name = "Gain", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.85), Size = UDim2.fromScale(0.9, 0.12),
			BackgroundTransparency = 1, ZIndex = 6, Parent = c})
		local petitePiece = creer("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.4, 0.5), Size = UDim2.fromScale(1, 1),
			SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 7, Parent = gain})
		LogosGuilde.creer("piece", petitePiece)
		local montant = texte({Text = "+" .. UI.milliers(o.pieces), TextSize = 22, TextColor3 = StyleGloire.OR_CLAIR, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0.43, 0.5), Size = UDim2.fromScale(0.55, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7, Parent = gain})
		contour(montant, 2)
		pasTraduire(montant)
		table.insert(cartes, {echelle = echelle})
	end

	-- ===== Récompense totale =====
	local plaque = creer("Frame", {Name = "Total", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.775), Size = UDim2.fromScale(0.34, 0.085),
		BackgroundColor3 = Color3.fromRGB(70, 42, 20), ZIndex = 5, Parent = fenetre}, {coin(0.35), creer("UISizeConstraint", {MaxSize = Vector2.new(320, 60)})})
	StyleGloire.bois(plaque)
	StyleGloire.cadreOr(plaque, 2.5)
	local grossePiece = IconesCarnet.piece(plaque)
	grossePiece.AnchorPoint, grossePiece.Position, grossePiece.Size, grossePiece.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.16, 0.45), UDim2.fromScale(1.5, 1.5), 7
	grossePiece.SizeConstraint = Enum.SizeConstraint.RelativeYY
	grossePiece.Rotation = -10
	table.insert(boucles, TweenService:Create(grossePiece, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{Rotation = 8, Position = UDim2.fromScale(0.16, 0.36)}))
	local total = texte({Text = "", TextSize = 40, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.6, 0.54),
		Size = UDim2.fromScale(0.66, 0.86), ZIndex = 8, Parent = plaque})
	StyleGloire.biseau(total)
	contour(total, 2.5)
	pasTraduire(total)
	definirTotal = UI.compteur(total, function(n: number): string
		return "+" .. UI.milliers(math.floor(n + 0.5))
	end)
	local e = IconesCarnet.etincelle(plaque, UDim2.fromScale(0.93, 0.18), 0.6, 9)
	table.insert(boucles, TweenService:Create(e, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{Size = UDim2.fromScale(0.2, 0.2), Rotation = 45}))

	-- ===== Boutons =====
	local principal = UI.boutonPrincipal({Name = "Accepter", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.44, 0.93),
		Size = UDim2.fromScale(0.44, 0.115), BackgroundColor3 = VERT, ZIndex = 6, Parent = fenetre}, boucles)
	principal.definir("C'EST PARTI !", VERT, true)
	boutonOui = principal.bouton
	creer("UISizeConstraint", {MaxSize = Vector2.new(400, 70), Parent = boutonOui})
	local anneau = creer("Frame", {Name = "AnneauOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 7, 1, 7),
		BackgroundTransparency = 1, ZIndex = 6, Parent = boutonOui}, {coin(0.26)})
	StyleGloire.cadreOr(anneau, 2.5)

	boutonNon = creer("TextButton", {Name = "Ignorer", Text = "NON MERCI", Font = Style.CORPS, TextScaled = true, TextColor3 = T.Gris,
		AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.84, 0.93), Size = UDim2.fromScale(0.2, 0.075),
		BackgroundColor3 = Color3.fromRGB(58, 46, 38), ZIndex = 6, Parent = fenetre}, {coin(0.3), trait(Color3.fromRGB(110, 110, 118), 2),
		creer("UITextSizeConstraint", {MaxTextSize = 18, MinTextSize = 7}), creer("UISizeConstraint", {MaxSize = Vector2.new(190, 44)}),
		creer("UIPadding", {PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)})})
	UI.reactif(boutonNon, 1.05)
	boutonNon.MouseEnter:Connect(function()
		boutonNon.TextColor3 = T.Parchemin
	end)
	boutonNon.MouseLeave:Connect(function()
		boutonNon.TextColor3 = T.Gris
	end)

	boutonOui.Activated:Connect(function()
		repondre(true)
	end)
	boutonNon.Activated:Connect(function()
		repondre(false)
	end)

	-- Entrée = accepter ; A sans bouton sélectionné = accepter (B : Manette ferme la fenêtre → « non merci », plus bas)
	UserInputService.InputBegan:Connect(function(input, traite)
		if traite or not F.estOuverte() or repondu then return end
		local k = input.KeyCode
		if k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter then
			repondre(true)
		elseif k == Enum.KeyCode.ButtonA and GuiService.SelectedObject == nil then
			repondre(true)
		end
	end)

	F.surFermeture.Event:Connect(function()
		for _, t in boucles do
			t:Pause()
		end
		if repondu then return end
		-- fermée sans choix : Échap → on rouvre (il faut choisir) ; bouton B de la manette → « non merci »
		if UserInputService:IsKeyDown(Enum.KeyCode.Escape) then
			task.defer(function()
				if not envoye and joueur:GetAttribute(ATTRIBUT) == true then
					ouvrir()
				end
			end)
		else
			repondu = true
			UI.jouer("clic")
			envoyer(false)
		end
	end)
end

-- ================= Ouverture =================
ouvrir = function()
	if envoye then return end
	if not F then
		construire()
	end
	if F.estOuverte() then return end
	repondu = false
	boutonOui.Active = true
	boutonNon.Active = true
	F.ouvrir()
	for _, t in boucles do
		t:Play()
	end
	UI.pop(banniere, 0.8)
	-- les cartes arrivent une à une, puis le total compte jusqu'à la somme
	for i, c in cartes do
		c.echelle.Scale = 0
		TweenService:Create(c.echelle, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.15 + i * 0.09), {Scale = 1}):Play()
	end
	definirTotal(0, true)
	task.delay(0.15 + #cartes * 0.09 + 0.3, function()
		if F.estOuverte() then
			definirTotal(TOTAL)
			UI.jouer("recuperer")
		end
	end)
	if Manette.active() then
		GuiService.SelectedObject = boutonOui
	end
end

-- ================= Quand ouvrir =================
-- Fin du tuto vue pendant cette partie (TutoEtape passe d'une étape en cours à « fini ») ou déjà finie à la connexion
local function enCours(e: any): boolean
	return e ~= nil and e ~= TutoParcours.AUCUN and e ~= "fini"
end
local tutoVuEnCours = enCours(joueur:GetAttribute("TutoEtape"))
joueur:GetAttributeChangedSignal("TutoEtape"):Connect(function()
	if enCours(joueur:GetAttribute("TutoEtape")) then
		tutoVuEnCours = true
	end
end)

local apparition = os.clock()
if not joueur.Character then
	task.spawn(function()
		joueur.CharacterAdded:Wait()
		apparition = os.clock()
	end)
end

-- Rien d'autre à l'écran : aucune autre fenêtre (hors surbrillance du tuto) et pas de guide de découverte
local function calme(): boolean
	return not Curseur.autreQue(NOM, "Focus") and not joueur:GetAttribute("GuideActif")
end
local function attendreCalme()
	while joueur.Parent and joueur:GetAttribute(ATTRIBUT) == true and not calme() do
		task.wait(0.3)
	end
end

-- Fin de la bannière « TUTORIEL TERMINÉ ! » (10/12) : Tutoriel.client pose « BanniereTutoFin » pendant la bannière, puis
-- « TutoFeteFinie » quand elle est repartie. Secours si le tuto client ne fête rien (reconnexion…) : 12 s sans bannière,
-- ou bannière restée affichée trop longtemps.
local function attendreFinBanniere()
	local t0 = os.clock()
	while joueur.Parent and not joueur:GetAttribute("TutoFeteFinie") do
		local ecoule = os.clock() - t0
		if ecoule > SECOURS_BANNIERE + (if joueur:GetAttribute("BanniereTutoFin") then 10 else 0) then
			break
		end
		task.wait(0.1)
	end
end

local enAttente = false
local function tenter()
	if enAttente or envoye or joueur:GetAttribute(ATTRIBUT) ~= true then return end
	if F and F.estOuverte() then return end
	enAttente = true
	task.spawn(function()
		while joueur.Parent and not joueur.Character do
			task.wait(0.5)
		end
		-- 11/12 : on ne regarde plus si « fini » est déjà arrivé (cet attribut suit « ChoixTutoAvance » de peu : la
		-- fenêtre s'ouvrait alors sous la bannière) ; un tuto vu en cours dans cette partie suffit
		if tutoVuEnCours then
			-- Tutoriel.client attend la fermeture du comptoir, puis montre « TUTORIEL TERMINÉ ! » : on attend que la
			-- bannière soit complètement repartie (attribut « TutoFeteFinie »), plus une petite pause
			attendreCalme()
			attendreFinBanniere()
			task.wait(PAUSE_APRES_BANNIERE)
		else
			task.wait(math.max(0, DELAI_CONNEXION - (os.clock() - apparition)))
		end
		attendreCalme()
		task.wait(0.3)
		attendreCalme()
		enAttente = false
		if joueur.Parent and not envoye and joueur:GetAttribute(ATTRIBUT) == true and calme() then
			ouvrir()
		elseif joueur.Parent and not envoye and joueur:GetAttribute(ATTRIBUT) == true then
			tenter() -- une fenêtre s'est ouverte entre-temps : on réessaie
		end
	end)
end

joueur:GetAttributeChangedSignal(ATTRIBUT):Connect(function()
	if joueur:GetAttribute(ATTRIBUT) == true then
		tenter()
	elseif F and F.estOuverte() and not repondu then
		-- réponse déjà enregistrée ailleurs : on ferme sans rien renvoyer
		repondu = true
		F.fermerFenetre()
	end
end)
tenter()
