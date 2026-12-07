--!strict
-- Offres collectives · SCRIPT CLIENT (05/12, phase 1 du plan de monétisation ; serveur : Collectif.lua)
-- 1. Annonce en haut de l'écran quand un joueur offre quelque chose au serveur : portrait, « X offre … », bouton MERCI !
--    (l'acheteur voit les remerciements arriver).
-- 2. Pluie d'or : les pièces envoyées par le serveur tombent autour du joueur (dessinées ici, rien n'est répliqué) ;
--    on les ramasse en passant dessus, le serveur revérifie chaque pièce.
-- 3. Fête royale : feux d'artifice au-dessus du village pendant 45 s (seulement à la surface, près du village).
-- 4. Boutons d'occasion à droite de l'écran : « Cor de guerre » près du cercle du boss ou dans l'arène, « Butin du groupe »
--    pendant une expédition (et rappel « offert par … » une fois payé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local HudDroite = require(script.Parent:WaitForChild("HudDroite"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local IconesOffres = require(script.Parent:WaitForChild("IconesOffres"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Offres = require(Partage:WaitForChild("OffresRobux"))
local ConfigBoss = require(Partage:WaitForChild("BossVillage"))

local joueur = Players.LocalPlayer
local creer, coin, trait = UI.creer, UI.coin, UI.trait

local OR = Color3.fromRGB(255, 204, 92)
local VERT_ROBUX = Color3.fromRGB(0, 176, 111)
local ENCRE = StyleGloire.ENCRE

local gui = Instance.new("ScreenGui")
gui.Name = "OffresCollectives"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.Parent = joueur:WaitForChild("PlayerGui")
Style.polices(gui)
local toast = UI.toast(gui)
-- les annonces passent au-dessus des scènes du guide (DisplayOrder 40) : elles ne durent que 9 s
local guiAnnonces = Instance.new("ScreenGui")
guiAnnonces.Name = "AnnoncesCollectives"
guiAnnonces.ResetOnSpawn = false
guiAnnonces.IgnoreGuiInset = true
guiAnnonces.DisplayOrder = 45
guiAnnonces.Parent = gui.Parent
Style.polices(guiAnnonces)

local remote = ReplicatedStorage:WaitForChild("Collectif") :: RemoteEvent

local function texte(props: {[string]: any}, max: number): TextLabel
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.Font = props.Font or Style.TITRE
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local l = creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max, MinTextSize = 8})})
	creer("UIStroke", {Thickness = 2, Color = ENCRE, Transparency = 0.1, Parent = l})
	return l
end

local function acheter(cle: string)
	local rf = ReplicatedStorage:FindFirstChild("RobuxAction")
	if not (rf and rf:IsA("RemoteFunction")) then return end
	local ok, r = pcall(function()
		return rf:InvokeServer({action = "acheter", cle = cle})
	end)
	if ok and type(r) == "table" and not r.ok and r.message then
		toast(tostring(r.message), false)
	end
end

local function racine(): BasePart?
	local r = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- ================= 1. Annonces =================
local file: {any} = {}
local enCours = false

local function afficherAnnonce(e: any)
	enCours = true
	local moi = e.parId == joueur.UserId
	local carte = creer("Frame", {Name = "Annonce", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), -- sous la carte du boss du village
		Size = UDim2.fromOffset(560, 96), BackgroundColor3 = Color3.fromRGB(70, 40, 18), Parent = guiAnnonces}, {coin(0.18), trait(ENCRE, 3),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 230, 190), Color3.fromRGB(150, 110, 80))}),
		creer("UISizeConstraint", {MaxSize = Vector2.new(560, 96)})})
	carte.Size = UDim2.new(0.92, 0, 0, 96)
	StyleGloire.cadreOr(carte, 2.5)
	local echelle = creer("UIScale", {Scale = 0, Parent = carte})
	-- portrait de l'acheteur
	local portrait = creer("ImageLabel", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(76, 76),
		BackgroundColor3 = Color3.fromRGB(40, 24, 12), Image = "", Parent = carte}, {coin(0.5), trait(OR, 2.5)})
	task.spawn(function()
		local ok, image = pcall(Players.GetUserThumbnailAsync, Players, e.parId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		if ok then portrait.Image = image end
	end)
	local largeurTexte = if moi then -100 else -236
	texte({Text = string.format("%s offre %s !", tostring(e.par), StyleNain.majuscules(tostring(e.offre))), TextColor3 = OR,
		TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(96, 12), Size = UDim2.new(1, largeurTexte, 0, 40), Parent = carte}, 26)
	texte({Text = tostring(e.detail), Font = Style.CORPS, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(96, 54), Size = UDim2.new(1, largeurTexte, 0, 28), Parent = carte}, 18)
	if not moi then
		local b = StyleNain.bouton({Text = "MERCI !", Font = Style.TITRE, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(124, 54), Parent = carte}, VERT_ROBUX, 24)
		UI.reactif(b, 1.06)
		b.Activated:Connect(function()
			if b.Text == "♥" then return end -- déjà remercié (le texte du bouton peut être traduit)
			remote:FireServer({action = "merci", id = e.id})
			b.Text = "♥"
			b.BackgroundColor3 = Color3.fromRGB(200, 60, 90)
			UI.pop(b, 0.7)
			UI.jouer("succes")
		end)
	end
	UI.jouer("succes")
	TweenService:Create(echelle, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	task.delay(9, function()
		local t = TweenService:Create(echelle, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0})
		t.Completed:Once(function()
			carte:Destroy()
			enCours = false
			local suivante = table.remove(file, 1)
			if suivante then afficherAnnonce(suivante) end
		end)
		t:Play()
	end)
end

local function annonce(e: any)
	if enCours then
		table.insert(file, e)
	else
		afficherAnnonce(e)
	end
end

-- remerciements reçus (acheteur) : un seul message toutes les 1,5 s
local mercisEnAttente, dernierMerci = 0, ""
local function merci(e: any)
	mercisEnAttente = math.max(mercisEnAttente, tonumber(e.n) or 0)
	if dernierMerci ~= "" then dernierMerci = tostring(e.par); return end
	dernierMerci = tostring(e.par)
	task.delay(1.5, function()
		toast(string.format("%s te remercie ! ♥ %d merci", dernierMerci, mercisEnAttente), true)
		dernierMerci = ""
	end)
end

-- ================= 2. Pluie d'or =================
type Piece = {part: Part, x: number, z: number, haut: number, sol: number, duree: number, t0: number, id: number, valeur: number, prise: boolean}
local pieces: {[number]: Piece} = {}
local dossierPieces = Instance.new("Folder")
dossierPieces.Name = "PluieOrLocale"
dossierPieces.Parent = workspace

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Exclude

local function exclus()
	local liste: {Instance} = {dossierPieces}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(liste, j.Character) end
	end
	filtre.FilterDescendantsInstances = liste
end

local function nouvellePiece(id: number, x: number, y: number, z: number, valeur: number)
	local bas = workspace:Raycast(Vector3.new(x, y + 4, z), Vector3.new(0, -60, 0), filtre)
	local sol = if bas then bas.Position.Y else y - 3
	local haut = workspace:Raycast(Vector3.new(x, sol + 1, z), Vector3.new(0, 30, 0), filtre)
	local depart = if haut then math.max(sol + 2, haut.Position.Y - 1) else sol + 28
	local p = Instance.new("Part")
	p.Name = "PieceOr"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.3, 2, 2)
	p.Material = Enum.Material.Metal
	p.Color = Color3.fromRGB(255, 196, 50)
	p.Reflectance = 0.3
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = CFrame.new(x, depart, z)
	p.Parent = dossierPieces
	pieces[id] = {part = p, x = x, z = z, haut = depart, sol = sol, duree = math.clamp((depart - sol) / 24, 0.25, 1.3),
		t0 = os.clock(), id = id, valeur = valeur, prise = false}
end

local function eclat(position: Vector3, valeur: number)
	local a = Instance.new("Attachment")
	a.WorldPosition = position
	a.Parent = workspace.Terrain
	local bb = creer("BillboardGui", {Size = UDim2.fromOffset(90, 34), AlwaysOnTop = true, LightInfluence = 0, Parent = a})
	local l = texte({Text = "+" .. valeur, TextColor3 = OR, Size = UDim2.fromScale(1, 1), Parent = bb}, 26)
	TweenService:Create(bb, TweenInfo.new(0.8), {StudsOffsetWorldSpace = Vector3.new(0, 3, 0)}):Play()
	TweenService:Create(l, TweenInfo.new(0.8), {TextTransparency = 1}):Play()
	Debris:AddItem(a, 0.9)
end

RunService.Heartbeat:Connect(function()
	if next(pieces) == nil then return end
	local r = racine()
	local maintenant = os.clock()
	for id, c in pieces do
		local t = maintenant - c.t0
		if c.prise then continue end
		local y
		if t < c.duree then
			y = c.haut - (c.haut - c.sol - 1.2) * (t / c.duree) ^ 2
		else
			y = c.sol + 1.2 + math.sin(maintenant * 3 + id) * 0.25
		end
		local pos = Vector3.new(c.x, y, c.z)
		c.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, maintenant * 4 + id, 0)
		if r and t > c.duree * 0.6 and (r.Position - pos).Magnitude < 7 then
			c.prise = true
			remote:FireServer({action = "ramasser", id = id})
			eclat(pos, c.valeur)
			local tw = TweenService:Create(c.part, TweenInfo.new(0.25), {Size = Vector3.new(0.1, 3, 3), Transparency = 1, CFrame = CFrame.new(r.Position)})
			tw:Play()
			Debris:AddItem(c.part, 0.3)
			pieces[id] = nil
		elseif t > 28 then
			c.part:Destroy()
			pieces[id] = nil
		end
	end
end)

-- ================= 3. Feux d'artifice (Fête royale) =================
local COULEURS_FEUX = {Color3.fromRGB(255, 204, 92), Color3.fromRGB(255, 90, 90), Color3.fromRGB(120, 200, 255),
	Color3.fromRGB(190, 120, 255), Color3.fromRGB(120, 255, 160), Color3.fromRGB(255, 255, 255)}

local function bouquet(centre: Vector3, couleur: Color3)
	local lumiere = Instance.new("Part")
	lumiere.Transparency = 1
	lumiere.Anchored, lumiere.CanCollide, lumiere.CanQuery, lumiere.CanTouch = true, false, false, false
	lumiere.Size = Vector3.new(1, 1, 1)
	lumiere.Position = centre
	lumiere.Parent = dossierPieces
	local pl = creer("PointLight", {Color = couleur, Range = 60, Brightness = 5, Parent = lumiere})
	TweenService:Create(pl, TweenInfo.new(1.2), {Brightness = 0}):Play()
	Debris:AddItem(lumiere, 1.3)
	for _ = 1, 40 do
		local e = Instance.new("Part")
		e.Material = Enum.Material.Neon
		e.Color = couleur
		e.Size = Vector3.new(1.6, 1.6, 1.6)
		e.Anchored, e.CanCollide, e.CanQuery, e.CanTouch, e.CastShadow = true, false, false, false, false
		e.Position = centre
		e.Parent = dossierPieces
		local dir = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
		if dir.Magnitude < 0.05 then dir = Vector3.yAxis end
		local fin = centre + dir.Unit * (26 + math.random() * 14) - Vector3.new(0, 6, 0)
		TweenService:Create(e, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{Position = fin, Transparency = 1, Size = Vector3.new(0.4, 0.4, 0.4)}):Play()
		Debris:AddItem(e, 1.7)
	end
end

local function fusee()
	local depart = Vector3.new(math.random(-60, 60), 8, math.random(-60, 60))
	local hauteur = math.random(70, 110)
	local couleur = COULEURS_FEUX[math.random(1, #COULEURS_FEUX)]
	local f = Instance.new("Part")
	f.Material = Enum.Material.Neon
	f.Color = couleur
	f.Size = Vector3.new(0.8, 3, 0.8)
	f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = true, false, false, false, false
	f.Position = depart
	f.Parent = dossierPieces
	local t = TweenService:Create(f, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = depart + Vector3.new(0, hauteur, 0)})
	t.Completed:Once(function()
		local centre = f.Position
		f:Destroy()
		bouquet(centre, couleur)
	end)
	t:Play()
end

local feuxJusqua = 0
local function feuxArtifice(duree: number)
	local deja = feuxJusqua > os.clock()
	feuxJusqua = math.max(feuxJusqua, os.clock()) + duree
	if deja then return end
	task.spawn(function()
		while os.clock() < feuxJusqua do
			local r = racine()
			-- seulement à la surface, près du village (rien dans la mine, les grottes ou les mines privées)
			if r and r.Position.Y > -20 and r.Position.Y < 200 and Vector2.new(r.Position.X, r.Position.Z).Magnitude < 500 then
				fusee()
			end
			task.wait(0.45 + math.random() * 0.4)
		end
	end)
end

-- ================= 4. Boutons d'occasion =================
local LARGEUR, HAUTEUR, ECART = 270, 62, 10
local pile = creer("Frame", {Name = "Occasions", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(LARGEUR, 0),
	BackgroundTransparency = 1, Visible = false, Parent = gui}, {creer("UIListLayout", {Padding = UDim.new(0, ECART),
	HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder})})
local echellePile = creer("UIScale", {Parent = pile}) :: UIScale
local tactile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function placerPile(nombre: number)
	if nombre == 0 then
		pile.Visible = false
		return
	end
	local ecran = gui.AbsoluteSize
	local hauteur = nombre * (HAUTEUR + ECART) - ECART
	local echelle = if tactile then math.clamp(ecran.Y / 680, 0.6, 0.85) else 1
	local bas = ecran.Y - (if tactile then 120 else 16)
	local obstacles = HudDroite.obstacles(gui, false)
	local bord = ecran.X - 16
	for _, droite in {bord, HudDroite.colonneVoisine(obstacles, bord)} do
		for _, facteur in {1, 0.85, 0.7} do
			local s = echelle * facteur
			local taille = Vector2.new(LARGEUR, hauteur) * s
			local y = HudDroite.creneau(obstacles, droite, taille, ecran.Y * 0.58 - taille.Y / 2, 8, bas)
			if y then
				echellePile.Scale = s
				pile.Size = UDim2.fromOffset(LARGEUR, hauteur)
				pile.Position = UDim2.new(1, droite - ecran.X, 0, y)
				pile.Visible = true
				return
			end
		end
	end
	pile.Visible = false
end

-- `icone` : clé de l'offre dont la vitrine (IconesOffres, même dessin que la fenêtre d'achat Roblox) s'affiche à gauche
local function occasion(ordre: number, titre: string, sousTitre: string, couleur: Color3, cle: string?, icone: string?)
	local cadre = creer(if cle then "TextButton" else "Frame", {Name = cle or "Rappel", LayoutOrder = ordre, Size = UDim2.fromOffset(LARGEUR, HAUTEUR),
		BackgroundColor3 = couleur, Visible = false, Parent = pile}, {coin(0.2), trait(ENCRE, 3),
		creer("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))})})
	if cadre:IsA("TextButton") then
		cadre.Text = ""
		cadre.AutoButtonColor = false
		StyleGloire.cadreOr(cadre, 2.5)
		UI.reactif(cadre, 1.05)
		cadre.Activated:Connect(function()
			acheter(cle :: string)
		end)
	end
	local marge = 10
	local def = Offres.produit(icone or cle or "")
	if def then
		IconesOffres.vitrine(cadre, def, {etiquette = false, props = {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0),
			Size = UDim2.fromOffset(50, 50), ZIndex = 2}})
		marge = 62
	end
	local l1 = texte({Text = titre, Position = UDim2.fromOffset(marge, 5), Size = UDim2.new(1, -marge - 8, 0, 28), Parent = cadre}, 22)
	local l2 = texte({Text = sousTitre, Font = Style.CORPS, Position = UDim2.fromOffset(marge, 33), Size = UDim2.new(1, -marge - 8, 0, 22), Parent = cadre}, 16)
	return cadre, l1, l2
end

local prixCor = (Offres.produit("CorDeGuerre") :: any).prix
local prixButin = (Offres.produit("ButinGroupe") :: any).prix
local boutonCor, _, sousCor = occasion(1, "SONNER LE COR ·  " .. prixCor, "", Color3.fromRGB(150, 40, 30), "CorDeGuerre")
local boutonButin = occasion(2, "BUTIN +50 % ·  " .. prixButin, "Pour tout ton groupe", Color3.fromRGB(40, 110, 60), "ButinGroupe")
local rappelButin, _, sousRappel = occasion(3, "BUTIN +50 % ACTIF", "", Color3.fromRGB(110, 80, 20), nil, "ButinGroupe")
local dossierBoss = ReplicatedStorage:WaitForChild(ConfigBoss.DOSSIER, 30)

local function presDuCercle(r: BasePart?): boolean
	local centre = dossierBoss and dossierBoss:GetAttribute("Cercle")
	local rayon = dossierBoss and tonumber(dossierBoss:GetAttribute("RayonCercle")) or 14
	if not (r and typeof(centre) == "Vector3") then return false end
	local d = r.Position - centre
	return Vector2.new(d.X, d.Z).Magnitude < rayon + 25 and math.abs(d.Y) < 40
end

task.spawn(function()
	while true do
		local r = racine()
		-- Cor de guerre : dans l'arène, ou près du cercle dans les 2 dernières minutes avant le départ
		local voirCor = false
		if dossierBoss then
			local etat = dossierBoss:GetAttribute("Etat")
			local bonus = tonumber(dossierBoss:GetAttribute("BonusPot")) or 0
			local debut = dossierBoss:GetAttribute("DebutBoss")
			local reste = if type(debut) == "number" then debut - workspace:GetServerTimeNow() else math.huge
			if bonus < Offres.BONUS_COR_MAX then
				if etat == "Combat" then
					voirCor = joueur:GetAttribute("DansArene") == true
				elseif etat == "Attente" then
					voirCor = reste <= 120 and reste > 2 and presDuCercle(r)
				end
			end
			sousCor.Text = if bonus > 0 then string.format("Butin du boss +%d %% (déjà +%d %%)", Offres.BONUS_COR, bonus)
				else string.format("Butin du boss +%d %% pour tous", Offres.BONUS_COR)
		end
		boutonCor.Visible = voirCor
		-- Butin du groupe : pendant une expédition
		local enGrotte = joueur:GetAttribute("GrotteDepart") ~= nil
		local offert = joueur:GetAttribute("ButinGroupe")
		boutonButin.Visible = enGrotte and offert == nil
		rappelButin.Visible = enGrotte and type(offert) == "string"
		if type(offert) == "string" then sousRappel.Text = "Offert par " .. offert end
		placerPile((if voirCor then 1 else 0) + (if boutonButin.Visible or rappelButin.Visible then 1 else 0))
		task.wait(0.5)
	end
end)

-- ================= Événements =================
remote.OnClientEvent:Connect(function(e: any)
	if type(e) ~= "table" then return end
	if e.genre == "annonce" then
		annonce(e)
		if e.fete then feuxArtifice(45) end
	elseif e.genre == "pluie" and type(e.vague) == "table" then
		exclus()
		local valeur = tonumber(e.valeur) or 1
		for _, v in e.vague do
			if type(v) == "table" and type(v[1]) == "number" then
				nouvellePiece(v[1], tonumber(v[2]) or 0, tonumber(v[3]) or 0, tonumber(v[4]) or 0, valeur)
			end
		end
	elseif e.genre == "pluieFin" and type(e.total) == "number" and e.total > 0 then
		toast(string.format("Pluie d'or : +%s pièces !", UI.milliers(e.total)), true)
	elseif e.genre == "merci" then
		merci(e)
	end
end)
