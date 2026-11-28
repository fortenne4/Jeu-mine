-- Renaissance · SCRIPT CLIENT (refonte de l'économie, phase 3c)
-- Serveur : Renaissance.server.lua (« RenaissanceOuvrir », « RenaissanceAction »). Règles et textes : Partage › Renaissance.
-- Fenêtre ouverte à la statue du roi des mineurs : ce qui est perdu, gardé et gagné ; bouton « RENAÎTRE » à confirmer
-- par un second clic (4 s) pour éviter toute erreur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Renaissance = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Renaissance"))
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Renaissance"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 21
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local VIOLET = Color3.fromRGB(196, 120, 255)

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
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = max})})
end

local F = StyleNain.fenetre(gui, {nom = "Renaissance", titre = "Renaissance", couleur = VIOLET, taille = Vector2.new(0.74, 0.68), max = Vector2.new(920, 540)})
local fenetre = F.contenu
local sousTitre = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 18, Position = UDim2.fromScale(0.04, 0.04), Size = UDim2.fromScale(0.92, 0.08),
	TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})

-- trois colonnes : perdu / gardé / gagné
local function colonne(x: number, titre: string, couleur: Color3, lignes: {string}): {TextLabel}
	local c = StyleNain.carte({Position = UDim2.fromScale(x, 0.15), Size = UDim2.fromScale(0.3, 0.6), Parent = fenetre})
	local bord = c:FindFirstChildOfClass("UIStroke") :: UIStroke
	bord.Color = couleur
	texte({Text = titre, Font = Enum.Font.Fantasy, TextColor3 = couleur, TextSize = 24, Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.9, 0.14), Parent = c})
	local labels = {}
	for i, l in lignes do
		table.insert(labels, texte({Text = "• " .. l, Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromScale(0.06, 0.19 + (i - 1) * 0.16), Size = UDim2.fromScale(0.9, 0.14), Parent = c}))
	end
	return labels
end
colonne(0.035, "TU PERDS", T.Rouge, Renaissance.PERDU)
colonne(0.35, "TU GARDES", T.Vert, Renaissance.GARDE)
local gagne = colonne(0.665, "TU GAGNES", VIOLET, {"", "", "Une nouvelle course vers la Légende, plus rentable"})

local raison = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = T.Or, Position = UDim2.fromScale(0.04, 0.78),
	Size = UDim2.fromScale(0.5, 0.15), TextXAlignment = Enum.TextXAlignment.Left, Parent = fenetre})
local bouton = StyleNain.bouton({Text = "RENAÎTRE", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.965, 0.8),
	Size = UDim2.fromScale(0.38, 0.15), Parent = fenetre}, Color3.fromRGB(130, 70, 190), 28)

local etat: any = nil
local ouvert = false
local confirmation = 0 -- os.clock() du premier clic (0 = pas de confirmation en attente)

local function maj()
	if not etat then return end
	sousTitre.Text = if etat.n > 0 then string.format("%s · ventes +%d %% · prochaine : %s", etat.titre, etat.bonus, etat.titreApres)
		else "Repars de zéro pour devenir un mineur légendaire, encore plus riche."
	gagne[1].Text = if etat.n < etat.max then string.format("• Ventes chez Gaspard : de +%d %% à +%d %%, pour toujours", etat.bonus, etat.bonusApres)
		else "• Bonus maximum atteint"
	gagne[2].Text = if etat.n < etat.max then string.format("• Le titre « %s » au classement", etat.titreApres) else ""
	raison.Text = if etat.possible then "Ta progression repartira de la pioche en bois." else etat.raison
	confirmation = 0
	bouton.Text = "RENAÎTRE"
	bouton.Active = etat.possible
	bouton.AutoButtonColor = etat.possible
	bouton.BackgroundColor3 = if etat.possible then Color3.fromRGB(130, 70, 190) else T.Inactif
end

local function fermerFenetre()
	ouvert = false
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(function()
	ouvert = false
end)

local enCours = false
bouton.Activated:Connect(function()
	if not (etat and etat.possible) or enCours then return end
	if confirmation == 0 or os.clock() - confirmation > 4 then
		confirmation = os.clock()
		bouton.Text = "SÛR ? CLIQUE ENCORE"
		bouton.BackgroundColor3 = T.Rouge
		UI.secouer(bouton, 4)
		task.delay(4.1, function()
			if confirmation ~= 0 and os.clock() - confirmation > 4 then maj() end
		end)
		return
	end
	enCours = true
	local rf = ReplicatedStorage:FindFirstChild("RenaissanceAction")
	local ok, r = pcall(function()
		return (rf :: RemoteFunction):InvokeServer({action = "renaitre"})
	end)
	enCours = false
	if not (ok and type(r) == "table") then return end
	toast(tostring(r.message or ""), r.ok == true)
	if type(r.etat) == "table" then etat = r.etat end
	maj()
	if r.ok then
		UI.jouer("succes")
		UI.celebrer(fenetre, VIOLET, string.upper(Renaissance.titre(etat.n)))
		task.delay(2.2, fermerFenetre)
	end
end)

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("RenaissanceOuvrir", 60)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then return end
		etat = e
		maj()
		if not ouvert then
			ouvert = true
			F.ouvrir()
		end
	end)
end)
