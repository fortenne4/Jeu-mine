local AvatarEditorService = game:GetService("AvatarEditorService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))

local joueur = Players.LocalPlayer
local gui = UI.creer("ScreenGui", {
	Name = "Recompenses",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 20,
	Parent = joueur:WaitForChild("PlayerGui"),
})
local fenetre = StyleNain.fenetre(gui, {
	nom = "Recompenses",
	titre = "Récompenses",
	taille = Vector2.new(0.7, 0.62),
	max = Vector2.new(680, 370),
})

local accueil = StyleNain.carte({
	Name = "Accueil",
	Position = UDim2.fromScale(0.06, 0.1),
	Size = UDim2.fromScale(0.88, 0.8),
	Parent = fenetre.contenu,
}, true)
UI.dore(
	UI.texte({
		Text = "Soutenir Mine Kingdom",
		Font = Enum.Font.Fantasy,
		Position = UDim2.fromScale(0.08, 0.14),
		Size = UDim2.fromScale(0.84, 0.28),
		Parent = accueil,
	}, 32),
	1.5
)
local recuperer = StyleNain.bouton({
	Name = "Recuperer",
	Text = "Récupérer la récompense",
	Position = UDim2.fromScale(0.14, 0.55),
	Size = UDim2.fromScale(0.72, 0.31),
	Parent = accueil,
}, Color3.fromRGB(49, 109, 67), 22)
local actions = UI.creer("Frame", {
	Name = "Actions",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = fenetre.contenu,
})

local function carte(nom: string, titre: string, pieces: number, y: number)
	local cadre = UI.creer("Frame", {
		Name = nom,
		Position = UDim2.new(0, 10, y, 0),
		Size = UDim2.new(1, -20, 0.44, 0),
		BackgroundColor3 = Color3.fromRGB(94, 58, 34),
		Parent = actions,
	}, { UI.coin(0.09) })
	StyleGloire.bois(cadre)
	StyleGloire.cadreOr(cadre, 1.5)

	UI.texte({
		Text = titre,
		Font = Enum.Font.Fantasy,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 12, 0.07, 0),
		Size = UDim2.new(if nom == "Favori" then 0.55 else 1, -24, 0.28, 0),
		Parent = cadre,
	}, 25)
	local description = UI.texte({
		Text = "",
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 12, 0.36, 0),
		Size = UDim2.new(1, -24, 0.29, 0),
		Parent = cadre,
	}, 16)
	local montant = UI.texte({
		Text = string.format("+%d pièces", pieces),
		Position = UDim2.new(0, 12, 0.68, 0),
		Size = UDim2.new(0.49, -12, 0.25, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = cadre,
	}, 22)
	UI.dore(montant, 1)
	return cadre, description
end

local _, descriptionVote = carte("Aimer", "Aimer le jeu", Recompenses.PIECES_JAIME, 0.04)
descriptionVote.Text = "Vote sur la page du jeu sur Roblox. La vérification du vote est indisponible en jeu."
local carteFavori, descriptionFavori = carte("Favori", "Ajouter le jeu aux favoris", Recompenses.PIECES_FAVORI, 0.52)
local ajouterFavori = StyleNain.bouton({
	Name = "AjouterFavori",
	Text = "Ajouter aux favoris",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.21, 0),
	Size = UDim2.new(0.44, 0, 0.29, 0),
	Parent = carteFavori,
}, Color3.fromRGB(145, 98, 36), 17)
local bouton = StyleNain.bouton({
	Name = "Verifier",
	Text = "Vérifier",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.8, 0),
	Size = UDim2.new(0.44, 0, 0.29, 0),
	Parent = carteFavori,
}, Color3.fromRGB(49, 109, 67), 18)

local remote = ReplicatedStorage:WaitForChild(Recompenses.REMOTE) :: RemoteFunction
local textes = {
	chargement = "Ton profil est en cours de chargement.",
	delai = "Attends quelques secondes avant de réessayer.",
	absent = "Favori introuvable. Vérifie qu’il est visible sur ton profil Roblox.",
	indisponible = "La vérification est indisponible pour le moment.",
	creditee = "Favori vérifié. Récompense ajoutée à ton solde !",
	reclamee = "Tu as déjà reçu cette récompense.",
	invitation = "Ajoute Mine Kingdom aux favoris, puis vérifie ici.",
	manuel = "Ajoute Mine Kingdom aux favoris depuis la page Roblox du jeu.",
}
local verificationEnCours = false
local invitationEnCours = false
local function afficher(etat: string?)
	local disponible = remote:GetAttribute("Disponible") == true
	local reclamee = joueur:GetAttribute("RecompenseFavori") == true or etat == "creditee" or etat == "reclamee"
	descriptionFavori.Text = textes[etat or ""]
		or (if reclamee then textes.reclamee elseif disponible then textes.invitation else textes.indisponible)
	bouton.Interactable = disponible and not reclamee and not verificationEnCours
	bouton.Selectable = bouton.Interactable
	bouton.BackgroundColor3 = if bouton.Interactable then Color3.fromRGB(49, 109, 67) else Color3.fromRGB(89, 77, 65)
	bouton.Text = if reclamee
		then "Réclamé"
		elseif verificationEnCours then "Vérification…"
		elseif disponible then "Vérifier"
		else "Indisponible"
	ajouterFavori.Interactable = not reclamee and not invitationEnCours and not verificationEnCours
	ajouterFavori.Selectable = ajouterFavori.Interactable
end

local function verifier()
	if not bouton.Interactable then
		return
	end
	verificationEnCours = true
	afficher()
	local ok, etat = pcall(function()
		return remote:InvokeServer()
	end)
	verificationEnCours = false
	afficher(if ok then etat else "indisponible")
end
bouton.Activated:Connect(verifier)

local function inviterFavori()
	if not ajouterFavori.Interactable then
		return
	end
	invitationEnCours = true
	afficher()
	local ok = pcall(function()
		AvatarEditorService:PromptSetFavorite(Recompenses.PLACE_ACCUEIL, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		invitationEnCours = false
		afficher("manuel")
	end
end

ajouterFavori.Activated:Connect(inviterFavori)
AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(resultat)
	if not invitationEnCours then
		return
	end
	invitationEnCours = false
	afficher()
	if resultat == Enum.AvatarPromptResult.Success then
		verifier()
	elseif resultat == Enum.AvatarPromptResult.Failed then
		afficher("manuel")
	end
end)
joueur:GetAttributeChangedSignal("RecompenseFavori"):Connect(function()
	afficher()
end)
remote:GetAttributeChangedSignal("Disponible"):Connect(function()
	afficher()
end)
afficher()

local function ouvrirActions()
	accueil.Visible = false
	actions.Visible = true
end
recuperer.Activated:Connect(ouvrirActions)

local rail = RailHUD.bouton({
	nom = "Recompenses",
	ordre = 4,
	icone = "⭐",
	texte = "RÉCOMPENSES",
	couleur = Color3.fromRGB(111, 77, 43),
})
rail.bouton.Activated:Connect(function()
	accueil.Visible = true
	actions.Visible = false
	fenetre.ouvrir()
end)
