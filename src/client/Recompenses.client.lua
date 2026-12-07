local AvatarEditorService = game:GetService("AvatarEditorService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")
local gui = UI.creer("ScreenGui", {
	Name = "Recompenses",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	-- Le guide de découverte (ordre 40) utilise une zone de clic plein écran.
	DisplayOrder = 41,
	Parent = playerGui,
})
local fenetre = StyleNain.fenetre(gui, {
	nom = "Recompenses",
	titre = "Récompenses",
	taille = Vector2.new(0.7, 0.62),
	max = Vector2.new(680, 360),
})

local carte = StyleNain.carte({
	Name = "Bonus",
	Position = UDim2.fromScale(0.04, 0.07),
	Size = UDim2.fromScale(0.92, 0.86),
	BackgroundColor3 = Color3.fromRGB(78, 48, 28),
	Parent = fenetre.contenu,
}, true)

local function message(nom: string, texte: string, x: number, y: number, hauteur: number, taille: number): TextLabel
	return UI.texte({
		Name = nom,
		Text = texte,
		TextWrapped = true,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(1 - 2 * x, hauteur),
		Parent = carte,
	}, taille)
end

local function medaillon(x: number, rotation: number)
	local badge = UI.creer("Frame", {
		Name = "Jaime",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, 0.25),
		Size = UDim2.fromScale(0.16, 0.36),
		Rotation = rotation,
		BackgroundColor3 = Color3.fromRGB(64, 46, 39),
		Parent = carte,
	}, {
		UI.coin(0.5),
		UI.degrade(Color3.fromRGB(194, 139, 66), Color3.fromRGB(56, 38, 31), 90),
		UI.creer("UIAspectRatioConstraint", { AspectRatio = 1 }),
	})
	StyleGloire.cadreOr(badge, 2.5)
	UI.texte({
		Text = "👍",
		Position = UDim2.fromScale(0.13, 0.1),
		Size = UDim2.fromScale(0.74, 0.76),
		Parent = badge,
	}, 55)
	StyleGloire.cristal(badge, UDim2.fromScale(0.84, 0.16), 8, StyleGloire.OR_CLAIR)
end
medaillon(0.15, -12)
medaillon(0.85, 12)

local couleurVerte = Color3.fromRGB(49, 109, 67)
local couleurGrise = Color3.fromRGB(89, 77, 65)
UI.dore(message("Montant", string.format("+%d pièces", Recompenses.PIECES), 0.25, 0.08, 0.31, 40), 1.5)
local statut = message("Statut", "", 0.08, 0.37, 0.13, 18)
local conseil =
	message("Conseil", "Un J’aime ou un favori sur Roblox aide Mine Kingdom à grandir.", 0.10, 0.52, 0.13, 17)
local recuperer = StyleNain.bouton({
	Name = "Recuperer",
	Position = UDim2.fromScale(0.15, 0.70),
	Size = UDim2.fromScale(0.70, 0.23),
	Parent = carte,
}, couleurVerte, 22)

local aimer = StyleNain.bouton({
	Name = "Aimer",
	Text = "Aimer le jeu",
	Position = UDim2.fromScale(0.08, 0.70),
	Size = UDim2.fromScale(0.40, 0.23),
	Visible = false,
	Parent = carte,
}, Color3.fromRGB(51, 91, 126), 20)
local favori = StyleNain.bouton({
	Name = "Favori",
	Text = "Ajouter aux favoris",
	Position = UDim2.fromScale(0.52, 0.70),
	Size = UDim2.fromScale(0.40, 0.23),
	Visible = false,
	Parent = carte,
}, Color3.fromRGB(145, 98, 36), 20)

local remote = ReplicatedStorage:WaitForChild(Recompenses.REMOTE) :: RemoteFunction
local enCours = false
local reclamee = joueur:GetAttribute(Recompenses.ATTRIBUT) == true
local creditee = false

local function afficher(erreur: string?)
	local pret = joueur:GetAttribute("DonneesChargees") == true
	statut.Text = if creditee
		then string.format("+%d pièces ajoutées !", Recompenses.PIECES)
		elseif reclamee then "Tu as déjà reçu cette récompense."
		elseif erreur then erreur
		elseif pret then "Une récompense à récupérer une seule fois."
		else "Ton profil est en cours de chargement."
	recuperer.Interactable = pret and not reclamee and not enCours
	recuperer.Selectable = recuperer.Interactable
	recuperer.BackgroundColor3 = if recuperer.Interactable then couleurVerte else couleurGrise
	recuperer.Text = if reclamee
		then "Réclamé"
		elseif enCours then "Récupération…"
		else "Récupérer la récompense"
	local afficherSoutien = reclamee and not enCours
	recuperer.Visible = not afficherSoutien
	aimer.Visible = afficherSoutien
	favori.Visible = afficherSoutien
end

local function reclamer()
	if not recuperer.Interactable then
		return
	end
	enCours = true
	afficher()
	local ok, resultat = pcall(function()
		return remote:InvokeServer()
	end)
	enCours = false
	if not ok or resultat == "attente" then
		afficher("Impossible de récupérer la récompense. Réessaie dans un instant.")
		return
	end
	if resultat == "creditee" or resultat == "reclamee" then
		reclamee = true
		creditee = resultat == "creditee"
	end
	afficher()
end

recuperer.Activated:Connect(reclamer)
aimer.Activated:Connect(function()
	conseil.Text = "Sur la page Roblox de Mine Kingdom, clique sur le pouce levé."
end)
favori.Activated:Connect(function()
	local ok = pcall(function()
		AvatarEditorService:PromptSetFavorite(Recompenses.PLACE_ACCUEIL, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		conseil.Text = "Tu peux ajouter Mine Kingdom aux favoris depuis la page Roblox du jeu."
	end
end)
AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(resultat)
	if fenetre.estOuverte() and favori.Visible and resultat == Enum.AvatarPromptResult.Failed then
		conseil.Text = "Tu peux ajouter Mine Kingdom aux favoris depuis la page Roblox du jeu."
	end
end)
joueur:GetAttributeChangedSignal(Recompenses.ATTRIBUT):Connect(function()
	reclamee = joueur:GetAttribute(Recompenses.ATTRIBUT) == true
	afficher()
end)
joueur:GetAttributeChangedSignal("DonneesChargees"):Connect(function()
	afficher()
end)

afficher()
-- Un déclenchement par connexion. Le GUI reste présent après une réapparition.
local ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
while type(ouverture) ~= "number" do
	joueur:GetAttributeChangedSignal(Recompenses.OUVERTURE):Wait()
	ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
end
task.delay(math.max(0, ouverture - workspace:GetServerTimeNow()), function()
	local cadeauDuJour = playerGui:FindFirstChild("Retention")
	if cadeauDuJour then
		local changement = cadeauDuJour:GetAttributeChangedSignal("CadeauDuJourEnCours")
		while cadeauDuJour:GetAttribute("CadeauDuJourEnCours") do
			changement:Wait()
			task.wait() -- La touche Échap qui ferme le cadeau ne doit pas fermer le bonus.
		end
	end
	fenetre.ouvrir()
end)
