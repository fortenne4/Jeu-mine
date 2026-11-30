-- Récompense quotidienne et boosts · SCRIPT CLIENT (refonte de l'économie, phase 3a)
-- Serveur : Quotidien.server.lua (« Quotidien », « QuotidienReclamer ») et Boosts.lua (attributs « BoostVente », « BoostVenteFin »).
-- * fenêtre « Récompense du jour » à la connexion quand une récompense attend : calendrier de 7 jours (déjà pris,
--   aujourd'hui en or, à venir), bouton « Récupérer », célébration ;
-- * bouton « Cadeau du jour » dans le rail du HUD tant qu'elle n'est pas prise ;
-- * pastille « VENTE ×2 · 9:41 » pendant un boost.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain")) -- cadre nain commun (libère aussi la souris)
local RailHUD = require(script.Parent:WaitForChild("RailHUD")) -- bouton « Cadeau du jour » et pastille de boost
local T = UI.T

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Retention"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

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
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or T.Parchemin
	return creer("TextLabel", props, {creer("UITextSizeConstraint", {MaxTextSize = props.TextSize or 22})})
end

-- ================= Fenêtre =================
local F = StyleNain.fenetre(gui, {nom = "Quotidien", titre = "Récompense du jour", taille = Vector2.new(0.66, 0.56), max = Vector2.new(880, 460)})
local fenetre = F.contenu
local voile = F.voile
local sousTitre = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 18, Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.1),
	ZIndex = 3, Parent = fenetre})
local rangee = creer("Frame", {Position = UDim2.fromScale(0.04, 0.2), Size = UDim2.fromScale(0.92, 0.5), BackgroundTransparency = 1, ZIndex = 3, Parent = fenetre},
	{creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.012, 0), SortOrder = Enum.SortOrder.LayoutOrder})})
local cases = {}
for jour = 1, 7 do
	local c = creer("Frame", {Name = "Jour" .. jour, LayoutOrder = jour, Size = UDim2.fromScale(0.13, 1), BackgroundColor3 = T.Carte, ZIndex = 3, Parent = rangee},
		{coin(0.12)})
	local s = trait(T.FerSombre, 2)
	s.Parent = c
	local titre = texte({Text = "JOUR " .. jour, TextSize = 16, Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.18), ZIndex = 4, Parent = c})
	local icone = texte({Text = if jour == 7 then "🎁" else "◉", TextColor3 = T.Or, TextSize = 40, Position = UDim2.fromScale(0.1, 0.24), Size = UDim2.fromScale(0.8, 0.32),
		ZIndex = 4, Parent = c})
	local montant = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 18, Position = UDim2.fromScale(0.05, 0.6), Size = UDim2.fromScale(0.9, 0.16), ZIndex = 4, Parent = c})
	local bonus = texte({Text = "", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(140, 220, 255), Position = UDim2.fromScale(0.05, 0.78),
		Size = UDim2.fromScale(0.9, 0.17), ZIndex = 4, Parent = c})
	cases[jour] = {cadre = c, trait = s, titre = titre, icone = icone, montant = montant, bonus = bonus}
end
local bouton = StyleNain.bouton({Text = "RÉCUPÉRER", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.77),
	Size = UDim2.fromScale(0.42, 0.17), ZIndex = 3, Parent = fenetre}, T.Vert, 30)

-- ================= Bouton « Cadeau du jour » et pastille de boost =================
local railCadeau = RailHUD.bouton({nom = "Cadeau", ordre = 3, icone = "🎁", texte = "CADEAU DU JOUR", couleur = Color3.fromRGB(150, 104, 30),
	sousTitre = "Prends-le avant minuit"})
railCadeau.visible(false)
local cadeau = railCadeau.bouton
local puce = RailHUD.puce({nom = "Boost", ordre = 5, couleur = Color3.fromRGB(140, 220, 255)})

-- ================= État =================
local etat: any = nil
local function majFenetre()
	if not etat then return end
	sousTitre.Text = if etat.disponible then string.format("Série : jour %d sur 7. Reviens chaque jour, la récompense grandit !", etat.jour)
		else "Déjà pris aujourd'hui. Reviens demain pour le jour suivant !"
	for jour, c in cases do
		local r = etat.recompenses[jour]
		c.montant.Text = if r then UI.milliers(r.pieces) .. " ◉" else ""
		c.bonus.Text = if r and r.boost > 0 then string.format("Vente ×2 %d min", r.boost // 60) else ""
		local pris = jour < etat.jour or (jour == etat.jour and not etat.disponible)
		local actuel = jour == etat.jour and etat.disponible
		c.cadre.BackgroundColor3 = if actuel then Color3.fromRGB(110, 78, 30) elseif pris then Color3.fromRGB(40, 70, 44) else T.Carte
		c.trait.Color = if actuel then T.Or elseif pris then T.Vert else T.FerSombre
		c.trait.Thickness = if actuel then 4 else 2
		c.icone.Text = if pris then "✔" elseif jour == 7 then "🎁" else "◉"
		c.icone.TextColor3 = if pris then T.Vert else T.Or
	end
	bouton.Visible = etat.disponible
	railCadeau.visible(etat.disponible and not voile.Visible)
end

local function ouvrir()
	-- le guide de découverte (Guide.client.lua) passe d'abord
	while joueur:GetAttribute("GuideActif") do
		task.wait(0.5)
	end
	F.ouvrir()
	railCadeau.visible(false)
	majFenetre()
end
local function fermerFenetre()
	F.fermerFenetre()
end
F.surFermeture.Event:Connect(majFenetre)
cadeau.Activated:Connect(ouvrir)

local enCours = false
bouton.Activated:Connect(function()
	if enCours then return end
	enCours = true
	local rf = ReplicatedStorage:FindFirstChild("QuotidienReclamer")
	local ok, r = pcall(function()
		return (rf :: RemoteFunction):InvokeServer()
	end)
	enCours = false
	if ok and type(r) == "table" then
		toast(tostring(r.message or ""), r.ok == true)
		if r.ok then
			UI.jouer("succes")
			UI.celebrer(fenetre, T.Or, "JOUR " .. tostring(r.jour or "") .. " !")
			task.delay(1.6, fermerFenetre)
		end
	end
end)

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("Quotidien", 60)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(nouvel)
			if type(nouvel) ~= "table" or type(nouvel.recompenses) ~= "table" then return end
			local premier = etat == nil
			etat = nouvel
			if premier and etat.disponible then
				ouvrir()
			else
				majFenetre()
			end
		end)
	end
end)

-- pastille de boost : compte à rebours
task.spawn(function()
	while true do
		local fin = joueur:GetAttribute("BoostVenteFin")
		local mult = joueur:GetAttribute("BoostVente")
		if type(fin) == "number" and type(mult) == "number" then
			local reste = math.max(0, fin - os.time())
			puce.definir(string.format("VENTE ×%d · %d:%02d", mult, reste // 60, reste % 60))
			puce.visible(reste > 0)
		else
			puce.visible(false)
		end
		task.wait(1)
	end
end)
