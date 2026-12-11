-- Gains pendant l'absence · SCRIPT CLIENT (11/12 ; serveur : Absence.server.lua)
-- Au retour du joueur : « TES NAINS ONT MINÉ ! », les pièces gagnées sans lui et un bouton pour les prendre.
-- Fermer la fenêtre les prend aussi (jamais de perte). Attend que rien d'autre ne soit ouvert.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local T = UI.T

local joueur = Players.LocalPlayer
local evenement = ReplicatedStorage:WaitForChild("GainsAbsence") :: RemoteEvent
local NOM = "Absence"

local function duree(minutes: number): string
	local h = math.floor(minutes / 60)
	if h >= 48 then return string.format("Pendant tes %d jours d'absence, ils ont gagné :", math.floor(h / 24)) end
	if h >= 1 then return string.format("Pendant tes %d h d'absence, ils ont gagné :", h) end
	return "Pendant ton absence, ils ont gagné :"
end

local function montrer(pieces: number, minutes: number)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Absence"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 21 -- au-dessus du cadeau du jour (20)
	gui.Parent = joueur:WaitForChild("PlayerGui")
	local boucles: {Tween} = {}
	local F = StyleNain.fenetre(gui, {nom = NOM, titre = "Bon retour !", taille = Vector2.new(0.44, 0.52), max = Vector2.new(620, 420)})
	local fenetre = F.contenu
	UI.texte({Text = "TES NAINS ONT MINÉ !", Font = Enum.Font.FredokaOne, TextColor3 = T.Or, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.07), Size = UDim2.fromScale(0.9, 0.17), ZIndex = 5, Parent = fenetre}, 44)
	UI.texte({Text = duree(minutes), Font = Enum.Font.GothamBold, TextColor3 = T.Parchemin, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.fromScale(0.86, 0.1), ZIndex = 5, Parent = fenetre}, 22)
	local piece = IconesCarnet.piece(fenetre)
	piece.AnchorPoint, piece.Position, piece.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.27, 0.54), UDim2.fromScale(0.24, 0.24)
	piece.SizeConstraint = Enum.SizeConstraint.RelativeYY
	piece.ZIndex = 5
	local montant = UI.texte({Text = "", Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.38, 0.54), Size = UDim2.fromScale(0.5, 0.22), TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5, Parent = fenetre}, 60)
	montant:SetAttribute("PasTraduire", true)
	local compter = UI.compteur(montant, function(n: number): string
		return "+" .. UI.milliers(math.floor(n + 0.5))
	end)
	local principal = UI.boutonPrincipal({Name = "Recuperer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.84),
		Size = UDim2.fromScale(0.62, 0.19), ZIndex = 6, Parent = fenetre}, boucles)
	principal.definir("RÉCUPÉRER", T.Vert, true)

	F.surFermeture.Event:Once(function()
		evenement:FireServer()
		UI.jouer("recompense")
		for _, t in boucles do t:Cancel() end
		task.delay(1, function() gui:Destroy() end)
	end)
	principal.bouton.Activated:Connect(F.fermerFenetre)
	F.ouvrir()
	for _, t in boucles do t:Play() end
	compter(0, true)
	task.delay(0.35, compter, pieces)
end

evenement.OnClientEvent:Connect(function(pieces: any, minutes: any)
	if type(pieces) ~= "number" or type(minutes) ~= "number" then return end
	while not joueur:GetAttribute("DonneesChargees") or not joueur.Character do task.wait(0.5) end
	task.wait(6) -- l'écran de chargement se ferme d'abord
	-- rien d'autre à l'écran (cadeau du jour, guide, choix du tuto avancé)
	local calme = 0
	while calme < 3 do
		local pris = Curseur.estLibre() or joueur:GetAttribute("GuideActif") or joueur:GetAttribute("ChoixTutoAvance")
			or joueur:GetAttribute("CinematiqueArrivee")
		calme = if pris then 0 else calme + 1
		task.wait(0.4)
	end
	montrer(pieces, minutes)
end)
