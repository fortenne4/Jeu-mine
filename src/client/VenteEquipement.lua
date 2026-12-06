--!strict
-- Reprise de l'équipement chez Gaspard · MODULE CLIENT (06/12)
-- Choix « Vendre mon équipement » du dialogue de Gaspard (Marchand.client) : à gauche, les épées et pièces d'armure
-- forgées du joueur (vrais modèles 3D, rareté, prix) ; à droite, la fiche de l'objet choisi et VENDRE (deux appuis :
-- vendre puis confirmer). Prix de reprise = minerais de l'objet au prix de Gaspard, bonus de vente compris (les pièces
-- payées à la forge ne sont pas rendues). Le serveur (Marchand.server, actions « objets » / « vendreObjet ») calcule et
-- vérifie tout ; ici on n'affiche que ses réponses. Même fenêtre que le comptoir (InterfaceMine.fenetre).
--   local Vente = require(script.Parent:WaitForChild("VenteEquipement")) ; Vente.ouvrir(positionGaspard)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Pioches = require(Partage:WaitForChild("Pioches"))
local Forge = require(Partage:WaitForChild("Forge"))
local ArmesVoxels = require(Partage:WaitForChild("ArmesVoxels"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local fnAction = ReplicatedStorage:WaitForChild("MarchandAction") :: RemoteFunction

local Vente = {}

type Objet = {id: string, type: string, modele: string?, nom: string, couleur: string, stat: string, valeur: number,
	composition: {{any}}, prix: number, equipe: boolean}

local joueur = Players.LocalPlayer
local T = UI.T
local creer, coin, trait, texte, jouer, pop, milliers = UI.creer, UI.coin, UI.trait, UI.texte, UI.jouer, UI.pop, UI.milliers
local DISTANCE_FERMETURE = 16
local EPEE_3D = "EpeeFer"
local ARMURES = {Casque = true, Plastron = true, Jambieres = true}
local COULEUR_VENDRE = Color3.fromRGB(70, 170, 80)
local COULEUR_CONFIRMER = Color3.fromRGB(214, 150, 40)
local DELAI_CONFIRMATION = 4 -- s pour confirmer après le premier appui sur VENDRE

local function arrondir(c: Color3): Color3
	local function q(x: number)
		return math.floor(x * 255 / 12 + 0.5) * 12
	end
	return Color3.fromRGB(math.min(255, q(c.R)), math.min(255, q(c.G)), math.min(255, q(c.B)))
end

local function couleurObjet(o: Objet): Color3
	local ok, c = pcall(Color3.fromHex, o.couleur)
	return if ok then c else T.Gris
end

-- Rareté : celle du minerai le plus rare de la composition (objets uniques à part)
local function rarete(o: Objet): (string, Color3)
	if o.modele == "CasqueMagma" then
		return "Mythique", Pioches.RARETES.Mythique or T.Or
	elseif o.modele == "EpeeDesAstres" then
		return "Céleste", T.Or
	end
	local meilleur, niveau = "Commun", 0
	for _, e in o.composition do
		local id = if type(e) == "table" then e[1] else nil
		if type(id) == "string" then
			local r = Forge.rarete(id)
			local n = UI.NIVEAUX[r] or 1
			if n > niveau then
				meilleur, niveau = r, n
			end
		end
	end
	return meilleur, Pioches.RARETES[meilleur] or T.Gris
end

-- Vrai modèle 3D (comme le sac) : épée dédiée, sinon épée de fer teintée ; armure ArmuresVoxels ; lingot en dernier recours
local function icone(vp: ViewportFrame, o: Objet, vitesse: number)
	local opts: any = {teinte = arrondir(couleurObjet(o)), marge = 0.85, vitesse = vitesse}
	if o.type == "Epee" and o.modele and ArmesVoxels.existe(o.modele) then
		opts.teinte, opts.hauteur = nil, 0.1
		Icones.definir(vp, "epee", o.modele, opts)
	elseif o.type == "Epee" then
		opts.hauteur = 0.1
		Icones.definir(vp, "epee", EPEE_3D, opts)
	elseif ARMURES[o.type] then
		opts.hauteur, opts.angle = 0.2, 0.45
		Icones.definir(vp, "armure", o.modele or o.type, opts)
	else
		opts.hauteur = 0.45
		Icones.definir(vp, "lingot", arrondir(couleurObjet(o)):ToHex(), opts)
	end
end

local function nomMinerai(id: string): string
	local d = Forge.MINERAIS[id]
	return if d then d.nom else id
end

-- ================= Fenêtre (construite au premier appel) =================
type Interface = {F: UI.Fenetre, rafraichir: (string?) -> (), objets: {Objet}, position: Vector3?}
local I: Interface? = nil

local function construire(): Interface
	if I then
		return I
	end
	local gui = creer("ScreenGui", {Name = "RepriseEquipement", ResetOnSpawn = false, IgnoreGuiInset = true,
		DisplayOrder = 10, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = joueur:WaitForChild("PlayerGui")})
	local F = UI.fenetre(gui, {nom = "Gaspard", role = "MARCHAND · REPRISE DE L'ÉQUIPEMENT", service = "Vente",
		couleur = Color3.fromRGB(120, 210, 255), repliques = {"Une lame qui dort au fond d'un sac, ça ne rapporte rien. Montre-moi ça.",
			"Je reprends tout ce qui sort de la forge de Brom. Au prix des minerais, pas un sou de plus !",
			"Fais de la place dans ton sac : Gaspard rachète.", "Hmm, du beau travail... Brom ne rate jamais une soudure."}})
	local boucles = F.boucles
	local majBourse = UI.bourse(F.droite)
	local message = UI.toast(gui)
	local bourse = F.droite:FindFirstChild("Bourse") :: Frame?

	-- ---------- Gauche : l'équipement du sac ----------
	local gauche = creer("Frame", {Name = "Gauche", Size = UDim2.fromScale(0.58, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = F.contenu})
	texte({Text = "TON ÉQUIPEMENT", Font = Enum.Font.GothamBlack, TextColor3 = T.Or, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.02, 0), Size = UDim2.fromScale(0.55, 0.065), ZIndex = 3, Parent = gauche}, 18)
	local resume = texte({Font = Enum.Font.GothamBold, TextColor3 = T.Gris, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromScale(0.45, 0), Size = UDim2.fromScale(0.53, 0.065), ZIndex = 3, Parent = gauche}, 15)
	local liste = creer("ScrollingFrame", {Name = "Liste", Position = UDim2.fromScale(0, 0.075), Size = UDim2.fromScale(1, 0.925),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = T.OrFonce,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 3, Parent = gauche}, {
		creer("UIPadding", {PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4)}),
	})
	local grille = creer("UIGridLayout", {CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = liste})
	local function tailleCases()
		local l = math.max(60, (liste.AbsoluteSize.X - 12 - 16) / 3)
		grille.CellSize = UDim2.fromOffset(l, l * 1.22)
	end
	liste:GetPropertyChangedSignal("AbsoluteSize"):Connect(tailleCases)
	tailleCases()

	-- État vide
	local vide = UI.panneau({Name = "Vide", Position = UDim2.fromScale(0, 0.075), Size = UDim2.fromScale(0.985, 0.925),
		BackgroundColor3 = Color3.fromRGB(36, 28, 24), Visible = false, ZIndex = 6, Parent = gauche}, 0.06)
	local videIcone = creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.45, 0.45),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 7, Parent = vide})
	local vpVide = Icones.creer(videIcone)
	vpVide.ZIndex = 7
	Icones.definir(vpVide, "epee", EPEE_3D, {silhouette = true, vitesse = 0.5, hauteur = 0.1})
	local videTitre = texte({Text = "Aucun équipement à vendre", Font = Enum.Font.Fantasy, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.9, 0.13), ZIndex = 7, Parent = vide}, 32)
	UI.dore(videTitre)
	texte({Text = "Les épées et armures forgées chez Brom apparaissent ici.\nGaspard les rachète au prix de leurs minerais.",
		Font = Enum.Font.Merriweather, TextColor3 = T.Parchemin, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.75), Size = UDim2.fromScale(0.86, 0.17), ZIndex = 7, Parent = vide}, 16)

	-- ---------- Droite : fiche ----------
	local fiche = UI.panneau({Name = "Fiche", Position = UDim2.fromScale(0.6, 0), Size = UDim2.fromScale(0.4, 1),
		BackgroundColor3 = Color3.fromRGB(44, 34, 28), ZIndex = 3, Parent = F.contenu}, 0.05)
	creer("UIPadding", {PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0), PaddingTop = UDim.new(0.03, 0),
		PaddingBottom = UDim.new(0.03, 0), Parent = fiche})
	local scene = creer("Frame", {Name = "Scene", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0.6, 0.36), BackgroundColor3 = T.Fond3D, ZIndex = 4, Parent = fiche}, {coin(0.1), trait(T.OrFonce, 2)})
	local traitScene = scene:FindFirstChildOfClass("UIStroke") :: UIStroke
	local vpDetail = Icones.creer(scene)
	vpDetail.ZIndex = 5
	local nom = texte({Font = Enum.Font.Fantasy, Position = UDim2.fromScale(0, 0.38), Size = UDim2.fromScale(1, 0.09), TextWrapped = true,
		ZIndex = 4, Parent = fiche}, 26)
	UI.dore(nom)
	local sousTitre = texte({Font = Enum.Font.GothamBold, TextColor3 = T.Gris, Position = UDim2.fromScale(0, 0.475), Size = UDim2.fromScale(1, 0.055),
		ZIndex = 4, Parent = fiche}, 15)
	local compo = texte({Font = Enum.Font.Merriweather, TextColor3 = T.Parchemin, TextWrapped = true, Position = UDim2.fromScale(0, 0.54),
		Size = UDim2.fromScale(1, 0.1), ZIndex = 4, Parent = fiche}, 15)
	local prix = texte({Font = Enum.Font.GothamBlack, TextColor3 = T.Or, Position = UDim2.fromScale(0, 0.65), Size = UDim2.fromScale(1, 0.08),
		ZIndex = 4, Parent = fiche}, 26)
	local avis = texte({Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(255, 170, 120), TextWrapped = true,
		Position = UDim2.fromScale(0, 0.735), Size = UDim2.fromScale(1, 0.08), ZIndex = 4, Parent = fiche}, 14)
	local principal = UI.boutonPrincipal({Name = "Vendre", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.16), BackgroundColor3 = COULEUR_VENDRE, ZIndex = 4, Parent = fiche}, boucles)
	local bouton = principal.bouton

	local interface: Interface = {F = F, rafraichir = function() end, objets = {}, position = nil}
	local selection: string? = nil
	local confirmation = 0 -- os.clock() du premier appui sur VENDRE (0 = pas en attente)
	local enAttente = false
	local cartes: {[string]: {bouton: TextButton, trait: UIStroke}} = {}

	local function objetChoisi(): Objet?
		for _, o in interface.objets do
			if o.id == selection then
				return o
			end
		end
		return nil
	end

	local function majFiche()
		local o = objetChoisi()
		fiche.Visible = o ~= nil
		if not o then
			return
		end
		local r, c = rarete(o)
		icone(vpDetail, o, 0.8)
		traitScene.Color = c
		nom.Text = o.nom
		sousTitre.Text = string.format("%s · %s %d · %s", (Forge.TYPES[o.type] and Forge.TYPES[o.type].nom) or o.type, o.stat, o.valeur, r)
		sousTitre.TextColor3 = c
		local morceaux = {}
		for _, e in o.composition do
			if type(e) == "table" and type(e[1]) == "string" and type(e[2]) == "number" then
				table.insert(morceaux, string.format("%d %s", e[2], nomMinerai(e[1])))
			end
		end
		compo.Text = if #morceaux > 0 then "Forgé avec : " .. table.concat(morceaux, " + ") else "Objet unique, sans minerais"
		prix.Text = if o.prix > 0 then "+" .. milliers(o.prix) .. " pièces" else "Invendable"
		local attente = confirmation > 0 and os.clock() - confirmation < DELAI_CONFIRMATION
		avis.Text = if o.prix <= 0 then "Gaspard ne reprend pas les objets uniques."
			elseif o.equipe then "Tu le portes : il sera retiré avant la vente."
			else "Les pièces payées à la forge ne sont pas rendues."
		if enAttente then
			principal.definir("…", COULEUR_VENDRE, false)
		elseif o.prix <= 0 then
			principal.definir("INVENDABLE", COULEUR_VENDRE, false)
		elseif attente then
			principal.definir("CONFIRMER ?", COULEUR_CONFIRMER, true)
		else
			principal.definir("VENDRE", COULEUR_VENDRE, true)
		end
	end

	local function choisir(id: string?)
		if id ~= selection then
			confirmation = 0
		end
		selection = id
		for cle, c in cartes do
			c.trait.Thickness = if cle == id then 4 else 2
			c.trait.Transparency = if cle == id then 0 else 0.35
		end
		majFiche()
	end

	local function reconstruire(garder: string?)
		for _, c in cartes do
			c.bouton:Destroy()
		end
		table.clear(cartes)
		local total = 0
		for i, o in interface.objets do
			local _, c = rarete(o)
			total += o.prix
			local b = creer("TextButton", {Name = o.id, Text = "", AutoButtonColor = false, LayoutOrder = i,
				BackgroundColor3 = Color3.fromRGB(40, 32, 28), ZIndex = 4, Parent = liste}, {coin(0.1)})
			local tr = trait(c, 2, 0.35)
			tr.Parent = b
			local cadre = creer("Frame", {Position = UDim2.fromScale(0.08, 0.04), Size = UDim2.fromScale(0.84, 0.64), BackgroundColor3 = T.Fond3D,
				ZIndex = 5, Parent = b}, {coin(0.12)})
			local vp = Icones.creer(cadre)
			vp.ZIndex = 6
			icone(vp, o, 0)
			texte({Text = o.nom, Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, TextWrapped = true,
				Position = UDim2.fromScale(0.04, 0.69), Size = UDim2.fromScale(0.92, 0.17), ZIndex = 5, Parent = b}, 13)
			texte({Text = if o.prix > 0 then milliers(o.prix) .. " pièces" else "Invendable", Font = Enum.Font.GothamBlack,
				TextColor3 = if o.prix > 0 then T.Or else T.Gris, Position = UDim2.fromScale(0.04, 0.85), Size = UDim2.fromScale(0.92, 0.12),
				ZIndex = 5, Parent = b}, 13)
			if o.equipe then
				local pastille = creer("Frame", {Name = "Equipe", BackgroundColor3 = Color3.fromRGB(60, 130, 200), AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromScale(0.97, 0.02), Size = UDim2.fromScale(0.46, 0.12), ZIndex = 7, Parent = b}, {coin(0.4)})
				texte({Text = "ÉQUIPÉ", Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), Position = UDim2.fromScale(0.08, 0.1),
					Size = UDim2.fromScale(0.84, 0.8), ZIndex = 8, Parent = pastille}, 11)
			end
			UI.reactif(b, 1.04)
			b.Activated:Connect(function()
				jouer("clic")
				choisir(o.id)
			end)
			cartes[o.id] = {bouton = b, trait = tr}
		end
		local n = #interface.objets
		resume.Text = if n > 0 then string.format("%d objet%s · %s pièces", n, if n > 1 then "s" else "", milliers(total)) else ""
		vide.Visible = n == 0
		local cible = garder
		if not (cible and cartes[cible]) then
			cible = if n > 0 then interface.objets[1].id else nil
		end
		choisir(cible)
	end

	local function recevoir(rep: any)
		if type(rep) == "table" and type(rep.objets) == "table" then
			local l: {Objet} = {}
			for _, o in rep.objets do
				if type(o) == "table" and type(o.id) == "string" and type(o.prix) == "number" and type(o.composition) == "table" then
					table.insert(l, o :: any)
				end
			end
			interface.objets = l
			reconstruire(selection)
		end
	end

	interface.rafraichir = function()
		local ok, rep = pcall(function()
			return fnAction:InvokeServer({action = "objets"})
		end)
		if ok then
			recevoir(rep)
		end
	end

	bouton.Activated:Connect(function()
		local o = objetChoisi()
		if not (bouton.Active and o and not enAttente) then
			return
		end
		if confirmation == 0 or os.clock() - confirmation >= DELAI_CONFIRMATION then
			jouer("clic", 1.2)
			confirmation = os.clock()
			pop(bouton, 0.9)
			majFiche()
			task.delay(DELAI_CONFIRMATION, function()
				if confirmation > 0 and os.clock() - confirmation >= DELAI_CONFIRMATION - 0.05 then
					confirmation = 0
					majFiche()
				end
			end)
			return
		end
		confirmation = 0
		enAttente = true
		majFiche()
		local ok, rep = pcall(function()
			return fnAction:InvokeServer({action = "vendreObjet", id = o.id})
		end)
		enAttente = false
		if ok and type(rep) == "table" then
			message(tostring(rep.message), rep.ok == true)
			if rep.ok then
				jouer("succes", 1.1)
				UI.celebrer(scene, (select(2, rarete(o))))
				UI.tampon(fiche, "VENDU !", 0.3, 0.16)
				pop(F.racine, 0.98)
				if bourse then
					pop(bourse, 1.15)
				end
				jouer("metal", 1.6)
			else
				jouer("clic", 0.6)
				UI.secouer(bouton)
			end
			recevoir(rep)
		else
			message("Gaspard n'a pas répondu, réessaie", false)
			UI.secouer(bouton)
			majFiche()
		end
	end)

	-- Pièces : bourse
	task.spawn(function()
		local stats = joueur:WaitForChild("leaderstats", 30)
		local v = stats and stats:WaitForChild("Pièces", 30)
		if not (v and v:IsA("IntValue")) then
			return
		end
		majBourse(v.Value, true)
		v.Changed:Connect(function(n)
			majBourse(n)
		end)
	end)

	-- On s'éloigne de Gaspard ou on meurt : la fenêtre se ferme
	task.spawn(function()
		while true do
			task.wait(0.3)
			if F.estOuverte() then
				local perso = joueur.Character
				local racine = perso and perso:FindFirstChild("HumanoidRootPart")
				local humanoid = perso and perso:FindFirstChildOfClass("Humanoid")
				local pos = interface.position
				if not (racine and racine:IsA("BasePart") and humanoid and humanoid.Health > 0 and pos)
					or (racine.Position - pos).Magnitude > DISTANCE_FERMETURE then
					F.fermerFenetre()
				end
			end
		end
	end)

	I = interface
	return interface
end

function Vente.estOuverte(): boolean
	return I ~= nil and (I :: Interface).F.estOuverte()
end

function Vente.ouvrir(position: Vector3)
	local i = construire()
	i.position = position
	i.F.ouvrir()
	i.rafraichir()
end

return Vente
