-- Boss du village · CLIENT, mort et galerie des spectateurs (module de BossVillage.client) :
-- « Mort »      : UN seul écran « VOUS ÊTES MORT » (remplace l'ancien écran K.O.) avec deux grands choix :
--                 REGARDER LE COMBAT (touche R, croix haut / Y à la manette) ou RETOURNER AU LOBBY (X, croix bas / B).
--                 Compte à rebours (Config.CHOIX_MORT) : sans choix, retour au lobby (comportement d'avant :
--                 réapparition au village ; depuis le 05/12, plus de retour dans ce combat). Souris libérée pendant le choix.
-- « Spectateur » : choix accepté par le serveur : fondu au noir, pose sur la galerie, fondu retour.
-- Sur la galerie (attribut joueur « Spectateur ») : petit panneau à gauche « SPECTATEUR » + bouton
--                 RETOURNER AU LOBBY (X / croix bas), toujours disponible ; le serveur renvoie au village (fondu de
--                 BossCinematique). Fin du combat : bannière et résultats habituels, retour comme les autres.
-- Affichage seulement : le serveur (BossSpectateurs.lua) valide tout.
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Outils = require(script.Parent:WaitForChild("BossOutils"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local creer, coin, trait, texte, T = UI.creer, UI.coin, UI.trait, UI.texte, UI.T

local SANG = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 180)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 50, 40)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 10, 8))})
local SOMBRE = Color3.fromRGB(20, 10, 6)
local BLANC = Color3.new(1, 1, 1)

local Spectateur = {}

function Spectateur.init(ctx)
	local cinema: ScreenGui = ctx.cinema
	local gui: ScreenGui = ctx.gui
	local joueur: Player = ctx.joueur
	local Config = ctx.Config
	local api = {}

	-- Périphérique (indications de touches)
	local function peripherique(): string
		local dernier = UserInputService:GetLastInputType()
		if dernier.Name:sub(1, 7) == "Gamepad" then return "manette" end
		if dernier == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
			and not UserInputService.GamepadEnabled) then return "tactile" end
		return "clavier"
	end
	local TOUCHES = {
		clavier = {regarder = "[R]", lobby = "[X]"},
		manette = {regarder = "[CROIX HAUT]", lobby = "[CROIX BAS]"},
		tactile = {regarder = "", lobby = ""},
	}

	-- Bouton principal façon InterfaceMine (dégradé, reflet, liseré sombre)
	local function bouton(parent: Instance, props: {[string]: any}, couleur: Color3): TextButton
		props.Text, props.AutoButtonColor, props.BackgroundColor3 = "", false, couleur
		props.Parent = parent
		local b = creer("TextButton", props, {coin(0.16), trait(Color3.fromRGB(24, 14, 8), 3),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, BLANC),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(225, 225, 225)), ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 140, 140))})})})
		creer("Frame", {Name = "Reflet", Position = UDim2.fromScale(0.03, 0.06), Size = UDim2.fromScale(0.94, 0.32), BackgroundColor3 = BLANC,
			BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = (props.ZIndex or 1), Parent = b}, {coin(0.5)})
		UI.reactif(b, 1.04)
		return b
	end

	-- ================= Fondu (entrée sur la galerie) =================
	local noir = creer("Frame", {Name = "FonduSpectateur", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 60, Parent = cinema})
	local noirTexte = texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = T.Or, TextTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.05), ZIndex = 61, Parent = noir}, 30)
	local numeroFondu = 0
	local function fondu(entrer: boolean, duree: number)
		numeroFondu += 1
		local n = numeroFondu
		noir.Visible = true
		TweenService:Create(noir, TweenInfo.new(duree), {BackgroundTransparency = if entrer then 0 else 1}):Play()
		TweenService:Create(noirTexte, TweenInfo.new(duree), {TextTransparency = if entrer then 0 else 1}):Play()
		if not entrer then
			task.delay(duree, function()
				if numeroFondu == n then noir.Visible = false end
			end)
		end
	end

	-- ================= Pastille d'attente (choix « Regarder » fait, en attente de réapparition) =================
	local pastille = creer("Frame", {Name = "AttenteGalerie", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96),
		Size = UDim2.fromOffset(380, 40), BackgroundColor3 = T.BoisSombre, BackgroundTransparency = 0.1, Visible = false, ZIndex = 40, Parent = cinema},
		{coin(0.5), trait(T.Or, 2, 0.25)})
	texte({Text = "Tu rejoins la galerie des spectateurs dès ta réapparition…", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin,
		Position = UDim2.fromScale(0.05, 0.18), Size = UDim2.fromScale(0.9, 0.64), ZIndex = 41, Parent = pastille}, 18)
	local numeroAttente = 0
	local function attendre(oui: boolean)
		numeroAttente += 1
		local n = numeroAttente
		pastille.Visible = oui
		if oui then
			UI.pop(pastille, 0.8)
			task.delay(45, function() -- filet : le serveur abandonne au bout de CHOIX_MORT + 15 s
				if numeroAttente == n then pastille.Visible = false end
			end)
		end
	end

	-- ================= Écran de mort : un seul message, deux choix =================
	local ecran: CanvasGroup? = nil
	local numeroEcran = 0
	local ACTION_CHOIX = "BossChoixMort"

	local function fermerChoix(instantane: boolean?)
		local e = ecran
		if not e then return end
		ecran = nil
		numeroEcran += 1
		Curseur.liberer("BossChoixMort", false)
		ContextActionService:UnbindAction(ACTION_CHOIX)
		if instantane then
			e:Destroy()
			return
		end
		TweenService:Create(e, UI.FAST, {GroupTransparency = 1}):Play()
		task.delay(0.2, function() e:Destroy() end)
	end
	api.fermerChoix = fermerChoix

	function api.mort(d)
		if type(d) ~= "table" then d = {} end
		fermerChoix(true)
		numeroEcran += 1
		local n = numeroEcran
		local couleur = if typeof(d.couleur) == "Color3" then d.couleur else T.Rouge
		local galerie = d.galerie ~= false
		local duree = math.clamp(tonumber(d.choix) or Config.CHOIX_MORT or 12, 3, 30)
		local touches = TOUCHES[peripherique()]
		Curseur.liberer("BossChoixMort", true)

		local e = creer("CanvasGroup", {Name = "Mort", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 15,
			Parent = cinema})
		ecran = e
		TweenService:Create(e, TweenInfo.new(0.5), {GroupTransparency = 0}):Play()
		-- voile rouge sombre, plus dense en haut et en bas (le monde reste visible au milieu)
		creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(30, 2, 2), BackgroundTransparency = 0.4, BorderSizePixel = 0,
			ZIndex = 15, Parent = e}, {creer("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 0.1)})})})

		-- Titre
		Outils.epees(e, T.Rouge, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.13), Size = UDim2.fromScale(0.06, 0.06), ZIndex = 16})
		local titre = texte({Text = "VOUS ÊTES MORT", Font = Enum.Font.Fantasy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.25),
			Size = UDim2.fromScale(0.8, 0.12), ZIndex = 16, Parent = e}, 96)
		creer("UIGradient", {Rotation = 90, Color = SANG, Parent = titre})
		creer("UIStroke", {Thickness = 3.5, Color = SOMBRE, Parent = titre})
		local echelleTitre = UI.echelle(titre)
		echelleTitre.Scale = 1.6
		TweenService:Create(echelleTitre, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		local sous = texte({Text = (if d.nom then tostring(d.nom) .. " t'a mis à terre." else "Tu es tombé au combat.") .. "  Que veux-tu faire ?",
			Font = Enum.Font.GothamBlack, TextColor3 = T.Parchemin, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.345),
			Size = UDim2.fromScale(0.7, 0.04), ZIndex = 16, Parent = e}, 26)
		creer("UIStroke", {Thickness = 2, Color = SOMBRE, Parent = sous})

		-- Panneau de bois et de pierre (style des fenêtres du jeu)
		local cadre = creer("Frame", {Name = "Panneau", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromScale(0.7, 0.4),
			BackgroundColor3 = Color3.fromRGB(56, 34, 21), ZIndex = 16, Parent = e}, {coin(0.05), trait(Color3.fromRGB(18, 10, 6), 4),
			creer("UIAspectRatioConstraint", {AspectRatio = 2.25}), creer("UISizeConstraint", {MaxSize = Vector2.new(820, 365)})})
		local echelleCadre = UI.echelle(cadre)
		echelleCadre.Scale = 0.85
		TweenService:Create(echelleCadre, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		local interieur = creer("Frame", {Position = UDim2.fromScale(0.015, 0.035), Size = UDim2.fromScale(0.97, 0.93), BackgroundColor3 = T.Pierre,
			ZIndex = 16, Parent = cadre}, {coin(0.04), trait(Color3.fromRGB(20, 13, 9), 3),
			creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(176, 166, 166)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(236, 220, 206)), ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 170, 150))})})})
		for _, x in {0.03, 0.97} do
			for _, y in {0.06, 0.94} do UI.rivet(interieur, UDim2.fromScale(x, y), 0.05) end
		end

		-- Deux cartes de choix
		local function carte(x: number, couleurCarte: Color3, titreCarte: string, ligne: string, touche: string, icone: (Frame) -> ()): (TextButton, TextLabel)
			local b = bouton(interieur, {Name = titreCarte, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, 0.08),
				Size = UDim2.fromScale(0.44, 0.66), ZIndex = 17}, couleurCarte)
			local zoneIcone = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.34, 0.34),
				SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = Color3.fromRGB(24, 16, 10), BackgroundTransparency = 0.45, ZIndex = 18,
				Parent = b}, {coin(0.5), trait(SOMBRE, 2, 0.3)})
			icone(zoneIcone)
			local l = texte({Text = titreCarte, Font = Enum.Font.GothamBlack, TextColor3 = BLANC, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.63), Size = UDim2.fromScale(0.9, 0.17), ZIndex = 19, Parent = b}, 30)
			creer("UIStroke", {Thickness = 2.5, Color = SOMBRE, Transparency = 0.1, Parent = l})
			local sl = texte({Text = ligne, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(255, 244, 226), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.88, 0.11), ZIndex = 19, Parent = b}, 17)
			creer("UIStroke", {Thickness = 1.5, Color = SOMBRE, Transparency = 0.2, Parent = sl})
			local tl = texte({Text = touche, Font = Enum.Font.GothamBlack, TextColor3 = T.Or, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.93), Size = UDim2.fromScale(0.6, 0.08), ZIndex = 19, Parent = b}, 15)
			creer("UIStroke", {Thickness = 1.5, Color = SOMBRE, Parent = tl})
			return b, l
		end
		-- icône « œil » (amande + iris) / « maison » (toit + mur + porte), dessinées
		local function oeil(z: Frame)
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.42),
				BackgroundColor3 = T.Parchemin, ZIndex = 19, Parent = z}, {coin(0.5), trait(SOMBRE, 2)})
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3),
				BackgroundColor3 = couleur, ZIndex = 20, Parent = z}, {coin(0.5), trait(SOMBRE, 1.5)})
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.13, 0.13),
				BackgroundColor3 = SOMBRE, ZIndex = 21, Parent = z}, {coin(0.5)})
		end
		local function maison(z: Frame)
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.42, 0.42), Rotation = 45,
				BackgroundColor3 = Color3.fromRGB(170, 70, 50), ZIndex = 19, Parent = z}, {trait(SOMBRE, 2)})
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.46, 0.32),
				BackgroundColor3 = T.Parchemin, BorderSizePixel = 0, ZIndex = 20, Parent = z}, {trait(SOMBRE, 2)})
			creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromScale(0.13, 0.2),
				BackgroundColor3 = Color3.fromRGB(90, 56, 34), BorderSizePixel = 0, ZIndex = 21, Parent = z})
		end
		local bRegarder, lRegarder = carte(0.26, if galerie then Color3.fromRGB(196, 140, 44) else T.Inactif, "REGARDER LE COMBAT",
			if galerie then "Depuis la galerie, au-dessus de l'arène" else "Galerie indisponible", touches.regarder, oeil)
		local bLobby = carte(0.74, Color3.fromRGB(70, 110, 160), "RETOURNER AU LOBBY", "Au village · plus de retour dans ce combat",
			touches.lobby, maison)
		bRegarder.Active = galerie
		-- halo doré qui respire autour du choix « Regarder »
		local halo = creer("UIStroke", {Color = T.Or, Thickness = 2, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
		if galerie then
			local cadreHalo = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 17, Parent = bRegarder}, {coin(0.16)})
			halo.Parent = cadreHalo
			TweenService:Create(halo, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Thickness = 5, Transparency = 0.7}):Play()
		end

		-- Compte à rebours : sans choix, retour au lobby
		local jauge = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.9, 0.035),
			BackgroundColor3 = Color3.fromRGB(26, 18, 12), BorderSizePixel = 0, ZIndex = 17, Parent = interieur}, {coin(0.5), trait(SOMBRE, 1.5)})
		local remplie = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Or, BorderSizePixel = 0, ZIndex = 18, Parent = jauge},
			{coin(0.5), UI.degrade(Color3.fromRGB(255, 236, 170), T.OrFonce)})
		local compte = texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(60, 40, 28), AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.9, 0.08), ZIndex = 17, Parent = interieur}, 18)
		TweenService:Create(remplie, TweenInfo.new(duree, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(0, 1)}):Play()

		local choisi = false
		local function choisir(regarder: boolean)
			if choisi or numeroEcran ~= n then return end
			if regarder and not galerie then return end
			choisi = true
			Outils.jouer("clic")
			if regarder then
				lRegarder.Text = "EN ROUTE…"
				UI.pop(bRegarder, 0.9)
				ctx.action:FireServer("Regarder") -- le serveur valide, attend la réapparition puis envoie « Spectateur »
				attendre(true)
			end
			task.delay(if regarder then 0.35 else 0, fermerChoix)
		end
		bRegarder.Activated:Connect(function() choisir(true) end)
		bLobby.Activated:Connect(function() choisir(false) end)
		ContextActionService:BindActionAtPriority(ACTION_CHOIX, function(_, etatEntree, entree)
			if etatEntree ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
			local k = entree.KeyCode
			if k == Enum.KeyCode.R or k == Enum.KeyCode.DPadUp or k == Enum.KeyCode.ButtonY then
				choisir(true)
			else
				choisir(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.R, Enum.KeyCode.DPadUp, Enum.KeyCode.ButtonY,
			Enum.KeyCode.X, Enum.KeyCode.DPadDown, Enum.KeyCode.ButtonB)

		local fin = os.clock() + duree
		task.spawn(function()
			while numeroEcran == n and not choisi do
				local r = math.max(0, math.ceil(fin - os.clock()))
				compte.Text = "Retour au lobby automatique dans " .. r .. " s"
				if r <= 0 then
					choisir(false)
					break
				end
				task.wait(0.2)
			end
		end)
	end

	-- ================= Entrée sur la galerie =================
	function api.entrer(d)
		attendre(false)
		fermerChoix(true)
		noirTexte.Text = "GALERIE DES SPECTATEURS"
		fondu(true, Config.FONDU)
		Outils.jouer("grondement", 0.9, 0.25)
		local _ = d
		task.spawn(function()
			local limite = os.clock() + Config.FONDU + 3
			while joueur:GetAttribute("Spectateur") ~= true and os.clock() < limite do task.wait(0.05) end
			task.wait(0.35) -- laisse l'arène s'afficher sous le noir
			fondu(false, 0.8)
		end)
	end

	function api.annule()
		attendre(false)
		if noir.Visible then fondu(false, 0.4) end
	end

	-- ================= Panneau du spectateur (à gauche) =================
	local panneau = creer("Frame", {Name = "Spectateur", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.42, 0),
		Size = UDim2.fromOffset(250, 124), BackgroundColor3 = Color3.fromRGB(56, 34, 21), Visible = false, Parent = gui},
		{coin(0.1), trait(Color3.fromRGB(18, 10, 6), 3)})
	local fondPanneau = creer("Frame", {Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = T.BoisSombre,
		Parent = panneau}, {coin(0.09), trait(T.Or, 1.5, 0.45), UI.degrade(Color3.fromRGB(255, 240, 225), Color3.fromRGB(150, 130, 120))})
	local titreP = texte({Text = "SPECTATEUR", Font = Enum.Font.GothamBlack, TextColor3 = T.Or, Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, Parent = fondPanneau}, 22)
	UI.dore(titreP, 1.5)
	texte({Text = "Galerie de l'arène · le boss ne peut pas t'atteindre", Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin,
		Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
		Parent = fondPanneau}, 14)
	local bSortir = bouton(fondPanneau, {Name = "Lobby", Position = UDim2.new(0, 10, 1, -48), Size = UDim2.new(1, -20, 0, 40)},
		Color3.fromRGB(70, 110, 160))
	local lSortir = texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = BLANC, Position = UDim2.fromScale(0.05, 0.18),
		Size = UDim2.fromScale(0.9, 0.64), ZIndex = 2, Parent = bSortir}, 18)
	creer("UIStroke", {Thickness = 2, Color = SOMBRE, Parent = lSortir})
	local ACTION_SORTIE = "BossSortieGalerie"
	local demande = false

	local function majSortie()
		local t = TOUCHES[peripherique()].lobby
		lSortir.Text = if demande then "RETOUR…" else (if t ~= "" then t .. "  " else "") .. "RETOURNER AU LOBBY"
	end
	local function sortir()
		if demande or joueur:GetAttribute("Spectateur") ~= true then return end
		demande = true
		bSortir.Active = false
		majSortie()
		Outils.jouer("clic")
		ctx.action:FireServer("Lobby") -- le serveur valide puis envoie « Retour » (fondu + village)
		task.delay(3, function() -- refusé (anti-spam) : on peut réessayer
			if joueur:GetAttribute("Spectateur") == true then
				demande = false
				bSortir.Active = true
				majSortie()
			end
		end)
	end
	bSortir.Activated:Connect(sortir)
	UserInputService.LastInputTypeChanged:Connect(majSortie)

	local function majPanneau()
		local oui = joueur:GetAttribute("Spectateur") == true
		if oui == panneau.Visible then return end
		panneau.Visible = oui
		if oui then
			demande = false
			bSortir.Active = true
			majSortie()
			UI.pop(panneau, 0.85)
			ContextActionService:BindAction(ACTION_SORTIE, function(_, etatEntree)
				if etatEntree == Enum.UserInputState.Begin then sortir() end
				return Enum.ContextActionResult.Sink
			end, false, Enum.KeyCode.X, Enum.KeyCode.DPadDown)
		else
			ContextActionService:UnbindAction(ACTION_SORTIE)
		end
	end
	joueur:GetAttributeChangedSignal("Spectateur"):Connect(majPanneau)
	majPanneau()

	return api
end

return Spectateur
