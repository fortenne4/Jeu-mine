--!strict
-- Bandeau des couches de minage de la mine privée · SCRIPT CLIENT.
-- En haut de l'écran, dès que le joueur est dans sa mine privée (attribut joueur « CoucheMine », tenu par
-- RemonterMine.server) : « COUCHE 4 · BASALTE · −142 m », une barre de profondeur découpée en couches (repère
-- du joueur) et les minerais de la couche (silhouette « ? » tant qu'il n'en a jamais miné : attribut
-- « MineraisDecouverts »). Grande annonce « Nouvelle couche ! » quand il descend dans une couche plus profonde.
-- « Il te faut une meilleure pioche » quand le serveur refuse une couche ou un minerai (RemoteEvent « AvisMine »).
-- Couches, couleurs et pioche requise : Partage › CouchesMine.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local CouchesMine = require(Partage:WaitForChild("CouchesMine"))
local Forge = require(Partage:WaitForChild("Forge"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local creer, coin, trait, texte, T = UI.creer, UI.coin, UI.trait, UI.texte, UI.T

local joueur = Players.LocalPlayer
local OMBRE = Color3.fromRGB(16, 8, 4)
local LISTE = CouchesMine.LISTE
local MAX = CouchesMine.PROFONDEUR_MAX
local HORS_ECRAN = UDim2.new(0.5, 0, 0, -140)
local EN_PLACE = UDim2.new(0.5, 0, 0, 8)

local gui = creer("ScreenGui", {Name = "CoucheMine", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = true, -- 06/12 : bandeau remonté dans la barre du haut (centre libre)
	Parent = joueur:WaitForChild("PlayerGui")})

-- ===== Bandeau =====
local bandeau = creer("Frame", {Name = "Bandeau", AnchorPoint = Vector2.new(0.5, 0), Position = HORS_ECRAN, Size = UDim2.fromOffset(440, 96),
	BackgroundColor3 = T.Bois, Visible = false, Parent = gui},
	{coin(0.16), trait(OMBRE, 3), UI.degrade(T.CarteClaire, T.BoisSombre, 90)})
local lisere = bandeau:FindFirstChildOfClass("UIStroke") :: UIStroke -- contour, teinté selon la couche
-- style « Gloire des mineurs » : contour doré en relief (la teinte de la couche reste), cristaux aux coins du haut
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
lisere.Color = Gloire.OR_MOYEN
lisere.Thickness = 3
creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(110, 100, 90)), Parent = lisere})
Gloire.cristal(bandeau, UDim2.fromOffset(0, 0), 12)
Gloire.cristal(bandeau, UDim2.new(1, 0, 0, 0), 12, Gloire.CRISTAL_VIOLET)

-- pastille « COUCHE n » à la couleur de la roche
local pastille = creer("Frame", {Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(92, 40), BackgroundColor3 = LISTE[1].couleur,
	Parent = bandeau}, {coin(0.3), trait(OMBRE, 2)})
local pastilleHaut = texte({Text = "COUCHE", Font = Enum.Font.FredokaOne, TextColor3 = T.Parchemin, Position = UDim2.fromScale(0, 0.06),
	Size = UDim2.fromScale(1, 0.36), Parent = pastille}, 12)
creer("UIStroke", {Thickness = 1.5, Color = OMBRE, Parent = pastilleHaut})
local numero = texte({Text = "1", Font = Enum.Font.LuckiestGuy, Position = UDim2.fromScale(0, 0.36), Size = UDim2.fromScale(1, 0.62),
	Parent = pastille}, 24)
UI.dore(numero, 2)

local nom = texte({Text = "TERRE BATTUE", Font = Enum.Font.LuckiestGuy, -- 10/12 : même police que l'annonce TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(112, 6), Size = UDim2.fromOffset(210, 28), Parent = bandeau}, 26)
UI.dore(nom, 2)
local sousTitre = texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Gris, TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(113, 33), Size = UDim2.fromOffset(210, 16), Parent = bandeau}, 13)
creer("UIStroke", {Thickness = 1.2, Color = OMBRE, Parent = sousTitre})
local profondeurTexte = texte({Text = "0 m", Font = Enum.Font.FredokaOne, TextColor3 = T.Parchemin,
	TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(322, 8), Size = UDim2.fromOffset(108, 30), Parent = bandeau}, 24)
creer("UIStroke", {Thickness = 2, Color = OMBRE, Parent = profondeurTexte})

-- barre de profondeur : un segment par couche, repère du joueur
local barre = creer("Frame", {Position = UDim2.fromOffset(10, 56), Size = UDim2.new(1, -20, 0, 10), BackgroundColor3 = T.Fond3D,
	Parent = bandeau}, {coin(0.5), trait(OMBRE, 1.5)})
local DEBUT = LISTE[1].debut
local function fraction(m: number): number
	return math.clamp((m - DEBUT) / (MAX - DEBUT), 0, 1)
end
local segments: {Frame} = {}
for i, c in LISTE do
	local a, b = fraction(math.max(c.debut, DEBUT)), fraction(math.min(c.fin, MAX))
	segments[i] = creer("Frame", {Position = UDim2.fromScale(a, 0), Size = UDim2.fromScale(b - a, 1), BackgroundColor3 = c.couleur,
		BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = barre})
end
local repere = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(6, 18),
	BackgroundColor3 = T.Or, ZIndex = 3, Parent = barre}, {coin(0.5), trait(OMBRE, 1.5)})
-- record de profondeur (attribut « RecordMine », RemonterMine.server) : trait blanc sur la barre et rappel chiffré
local repereRecord = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(3, 14),
	BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Visible = false, Parent = barre}, {trait(OMBRE, 1)})
local recordTexte = texte({Text = "", Font = Enum.Font.GothamBold, TextColor3 = T.Gris, TextXAlignment = Enum.TextXAlignment.Right,
	Position = UDim2.fromOffset(322, 36), Size = UDim2.fromOffset(108, 16), Parent = bandeau}, 12)
creer("UIStroke", {Thickness = 1.2, Color = OMBRE, Parent = recordTexte})

-- minerais de la couche
local rangee = creer("Frame", {Position = UDim2.fromOffset(10, 70), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1,
	Parent = bandeau}, {creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
	VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})})

-- 11/12 : au doigt, une seule ligne (couche, nom, profondeur), et rien pendant le tuto : la carte d'objectif suffit
local TELEPHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch
if TELEPHONE then
	bandeau.Size = UDim2.fromOffset(440, 54)
	pastille.Position = UDim2.fromOffset(10, 7)
	nom.Position = UDim2.fromOffset(112, 13)
	profondeurTexte.Position = UDim2.fromOffset(322, 12)
	for _, o in {sousTitre, barre, rangee, recordTexte} :: {GuiObject} do
		o.Visible = false
	end
end

-- ===== Annonce « Nouvelle couche ! » =====
-- 10/12 : plus grande, polices rondes et épaisses (LuckiestGuy, comme les panneaux « TUNNEL PRIVÉ »)
local annonce = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(760, 150),
	BackgroundTransparency = 1, Visible = false, Parent = gui})
local annonceHaut = texte({Text = "NOUVELLE COUCHE !", Font = Enum.Font.FredokaOne, TextColor3 = T.Parchemin, Size = UDim2.fromScale(1, 0.3),
	Parent = annonce}, 34)
creer("UIStroke", {Thickness = 3, Color = OMBRE, Parent = annonceHaut})
local annonceNom = texte({Text = "", Font = Enum.Font.LuckiestGuy, Position = UDim2.fromScale(0, 0.28), Size = UDim2.fromScale(1, 0.72),
	Parent = annonce}, 88)
UI.dore(annonceNom, 3)
-- chrono de la descente jusqu'à cette couche (RemoteEvent « ChronoMine »)
local annonceChrono = texte({Text = "", Font = Enum.Font.FredokaOne, TextColor3 = T.Parchemin, Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 30), Parent = annonce}, 24)
creer("UIStroke", {Thickness = 2, Color = OMBRE, Parent = annonceChrono})
local echelleAnnonce = creer("UIScale", {Scale = 1, Parent = annonce})

-- ===== « Nouveau record ! » =====
local annonceRecord = texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = T.Or, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 140), Size = UDim2.fromOffset(700, 30), Visible = false, Parent = gui}, 24)
creer("UIStroke", {Thickness = 2.5, Color = OMBRE, Parent = annonceRecord})

-- ===== Avertissement « Pioche trop faible » =====
local avis = texte({Text = "", Font = Enum.Font.GothamBlack, TextColor3 = T.Rouge, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 110), Size = UDim2.fromOffset(700, 26), Visible = false, Parent = gui}, 20)
creer("UIStroke", {Thickness = 2, Color = OMBRE, Parent = avis})

-- ================= Logique =================
local function decouverts(): {[string]: boolean}
	local s = joueur:GetAttribute("MineraisDecouverts")
	local vus = {}
	if type(s) == "string" then
		for id in s:gmatch("[^,]+") do
			vus[id] = true
		end
	end
	return vus
end

local function nomMinerai(id: string): string
	local m = Forge.MINERAIS[id]
	return if m then m.nom else id
end

-- Force qui ouvre cette couche (08/12 : Partage › CouchesMine.FORCE_COUCHES ; 0 = ouverte à tous)
local function forceTexte(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (s:gsub("^ ", ""))
end

local coucheAffichee = 0
local function remplirMinerais(c: number)
	for _, o in rangee:GetChildren() do
		if o:IsA("GuiObject") then
			o:Destroy()
		end
	end
	local vus = decouverts()
	-- du plus fréquent au plus rare
	local liste = table.clone(LISTE[c].minerais)
	table.sort(liste, function(a, b)
		return a[2] > b[2]
	end)
	for i, e in liste do
		local id = e[1] :: string
		local connu = vus[id] == true
		local case = creer("Frame", {LayoutOrder = i, Size = UDim2.fromOffset(if connu then 96 else 44, 22), BackgroundColor3 = T.Fond3D,
			BackgroundTransparency = 0.25, Parent = rangee}, {coin(0.5), trait(OMBRE, 1)})
		local rond = creer("Frame", {Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Parent = case})
		Icones.minerai(id, rond, {silhouette = not connu, vitesse = 0.4, hauteur = 0.35, marge = 0.85})
		texte({Text = if connu then nomMinerai(id) else "?", Font = Enum.Font.GothamBold, TextColor3 = if connu then T.Parchemin else T.Gris,
			TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(25, 2), Size = UDim2.new(1, -28, 1, -4), Parent = case}, 13)
	end
end

local function remplirCouche(c: number)
	local couche = LISTE[c]
	coucheAffichee = c
	numero.Text = tostring(c)
	nom.Text = string.upper(couche.nom)
	pastille.BackgroundColor3 = couche.couleur
	lisere.Color = couche.couleur:Lerp(T.Or, 0.5)
	local requis = CouchesMine.forceRequise(couche.palier)
	sousTitre.Text = string.format("%d – %d m", math.max(0, couche.debut), math.min(couche.fin, MAX))
		.. (if requis > 0 then " · 💪 " .. forceTexte(requis) else "")
	for i, s in segments do
		s.BackgroundTransparency = if i == c then 0 else 0.45
	end
	remplirMinerais(c)
end

local visible = false
local function montrer(oui: boolean)
	oui = oui and not (TELEPHONE and joueur:GetAttribute("TutoActif"))
	if oui == visible then
		return
	end
	visible = oui
	if oui then
		bandeau.Visible = true
		bandeau.Position = HORS_ECRAN
		TweenService:Create(bandeau, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = EN_PLACE}):Play()
	else
		local t = TweenService:Create(bandeau, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = HORS_ECRAN})
		t.Completed:Once(function()
			if not visible then
				bandeau.Visible = false
			end
		end)
		t:Play()
	end
end

local function duree(s: number): string
	if s < 60 then
		return (string.format("%.1f s", s):gsub("%.", ","))
	end
	return string.format("%d min %02d s", s // 60, math.floor(s % 60))
end

-- dernier chrono reçu (il peut arriver juste avant ou juste après le changement de couche)
local dernierChrono: {couche: number, texte: string, t: number}? = nil

-- Son de l'annonce (10/12 : choisi par l'équipe parmi 9 sons) : Bubble Bloop High Pitched Cute 1
local SON_COUCHE = {id = "rbxassetid://9112751536", volume = 0.5}
local sonCouche = creer("Sound", {Name = "SonCouche", Parent = gui})
sonCouche.SoundId, sonCouche.Volume = SON_COUCHE.id, SON_COUCHE.volume
-- Première fois qu'on atteint une couche (plus profonde que le record) : son de découverte en plus du bloop
-- (10/12 : choisi par l'équipe, « Magical Exit Sparkling Pass Bys », volume baissé)
local sonDecouverte = creer("Sound", {Name = "SonDecouverte", SoundId = "rbxassetid://9125635430", Volume = 0.3, Parent = gui})
local function jouerSonCouche(decouverte: boolean?)
	SoundService:PlayLocalSound(sonCouche)
	if decouverte then
		SoundService:PlayLocalSound(sonDecouverte)
	end
end

local jetonAnnonce = 0
local function annoncer(c: number, decouverte: boolean?)
	jetonAnnonce += 1
	local jeton = jetonAnnonce
	local couche = LISTE[c]
	annonceChrono.Text = if dernierChrono and dernierChrono.couche == c and os.clock() - dernierChrono.t < 3 then dernierChrono.texte else ""
	annonceNom.Text = string.upper(couche.nom)
	annonceHaut.Text = string.format("NOUVELLE COUCHE ! · %d", c)
	annonceHaut.TextColor3 = couche.couleur:Lerp(Color3.new(1, 1, 1), 0.55)
	annonce.Visible = true
	-- 10/12 : le texte part tout petit, grossit au-delà de sa taille (plus encore pour une découverte) puis se pose : « pop »
	echelleAnnonce.Scale = 0.15
	local grossit = TweenService:Create(echelleAnnonce, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{Scale = if decouverte then 1.3 else 1.18})
	grossit.Completed:Connect(function(etat)
		if etat == Enum.PlaybackState.Completed and jeton == jetonAnnonce then
			TweenService:Create(echelleAnnonce, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		end
	end)
	grossit:Play()
	jouerSonCouche(decouverte)
	task.delay(2.6, function()
		if jeton == jetonAnnonce then
			annonce.Visible = false
		end
	end)
end

local jetonRecord = 0
local function annoncerRecord(metres: number)
	annonceRecord.Text = string.format("NOUVEAU RECORD ! · −%d m", metres)
	annonceRecord.Visible = true
	UI.secouer(annonceRecord, 4)
	UI.jouer("succes")
	jetonRecord += 1
	local jeton = jetonRecord
	task.delay(2.5, function()
		if jeton == jetonRecord then
			annonceRecord.Visible = false
		end
	end)
end

local plusProfonde = 0 -- couche la plus profonde atteinte pendant cette visite
local recordDepart: number? = nil -- record au début de la descente (l'annonce ne sonne qu'une fois par descente)
local recordAvant = 0 -- record au début de la descente (gardé toute la descente) : une couche plus bas = découverte
local function maj()
	local c = joueur:GetAttribute("CoucheMine")
	local record = joueur:GetAttribute("RecordMine")
	record = if type(record) == "number" then record else 0
	repereRecord.Visible = record > 0
	repereRecord.Position = UDim2.fromScale(fraction(record), 0.5)
	recordTexte.Text = if record > 0 then string.format("record −%d m", record) else ""
	if type(joueur:GetAttribute("ProfondeurMine")) ~= "number" then
		recordDepart = record -- sur le sol de la galerie (ou hors de la mine) : nouvelle descente
		recordAvant = record
	elseif recordDepart and recordDepart > 0 and record > recordDepart then
		recordDepart = nil
		annoncerRecord(record)
	end
	if type(c) ~= "number" or not LISTE[c] then
		montrer(false)
		plusProfonde = 0
		return
	end
	if c ~= coucheAffichee then
		remplirCouche(c)
	end
	if plusProfonde > 0 and c > plusProfonde then
		-- 14/12 : 1re fois dans cette couche → grande cinématique de DecouverteCouche.client à la place de l'annonce
		local maxAvant = joueur:GetAttribute("CoucheMax")
		local decouverte = LISTE[c].debut >= recordAvant or (type(maxAvant) == "number" and c > maxAvant)
			or joueur:GetAttribute("DecouverteEnCours") == c -- 15/12 : cinématique rejouée une fois (couche déjà connue)
		if not decouverte then
			annoncer(c, false)
		end
	end
	plusProfonde = math.max(plusProfonde, c)
	local m = joueur:GetAttribute("ProfondeurMine")
	local metres = if type(m) == "number" then m else 0
	profondeurTexte.Text = string.format("−%d m", metres)
	TweenService:Create(repere, TweenInfo.new(0.3), {Position = UDim2.fromScale(fraction(metres), 0.5)}):Play()
	montrer(true)
end
joueur:GetAttributeChangedSignal("CoucheMine"):Connect(maj)
if TELEPHONE then joueur:GetAttributeChangedSignal("TutoActif"):Connect(maj) end
joueur:GetAttributeChangedSignal("ProfondeurMine"):Connect(maj)
joueur:GetAttributeChangedSignal("RecordMine"):Connect(maj)

-- Chrono : « atteinte en 48,2 s · record ! » ou « atteinte en 1 min 02 s (record : 51,0 s) »
local chronoMine = ReplicatedStorage:WaitForChild("ChronoMine") :: RemoteEvent
chronoMine.OnClientEvent:Connect(function(c: any, temps: any, ancien: any)
	if type(c) ~= "number" or type(temps) ~= "number" then return end
	local t = "atteinte en " .. duree(temps)
	if type(ancien) == "number" then
		t ..= if temps < ancien then " · RECORD ! (avant : " .. duree(ancien) .. ")" else " (record : " .. duree(ancien) .. ")"
	end
	dernierChrono = {couche = c, texte = t, t = os.clock()}
	if annonce.Visible and coucheAffichee == c then
		annonceChrono.Text = t
	end
end)
joueur:GetAttributeChangedSignal("MineraisDecouverts"):Connect(function()
	if coucheAffichee > 0 then
		remplirMinerais(coucheAffichee)
	end
end)
maj()

-- Avertissement du serveur : la roche de cette couche est trop dure pour la pioche
local jetonAvis = 0
local avisMine = ReplicatedStorage:WaitForChild("AvisMine") :: RemoteEvent
avisMine.OnClientEvent:Connect(function(genre: any, c: any)
	local requis, quoi
	if genre == "pioche" and type(c) == "number" and LISTE[c] then
		requis, quoi = CouchesMine.forceRequise(LISTE[c].palier), "cette couche"
	elseif genre == "minerai" and type(c) == "string" then
		requis, quoi = CouchesMine.forceRequise(CouchesMine.palierMinerai(c)), "ce minerai (" .. nomMinerai(c) .. ")"
	else
		return
	end
	-- 08/12 : c'est la Force qui ouvre les couches (tape avec ta pioche pour en gagner)
	avis.Text = string.format("Il te faut 💪 %s de Force pour %s", forceTexte(requis), quoi)
	avis.Visible = true
	UI.secouer(avis, 6)
	jetonAvis += 1
	local jeton = jetonAvis
	task.delay(2.2, function()
		if jeton == jetonAvis then
			avis.Visible = false
		end
	end)
end)

