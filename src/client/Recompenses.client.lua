local AvatarEditorService = game:GetService("AvatarEditorService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Recompenses = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Recompenses"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))

local joueur = Players.LocalPlayer
local gui = UI.creer("ScreenGui", {
	Name = "Recompenses",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 35,
	Parent = joueur:WaitForChild("PlayerGui"),
})
local fenetre = StyleNain.fenetre(gui, {
	nom = "Recompenses",
	titre = "Récompenses",
	taille = Vector2.new(0.7, 0.62),
	max = Vector2.new(640, 350),
})

local function carte(nom: string)
	return StyleNain.carte({
		Name = nom,
		Position = UDim2.fromScale(0.05, 0.08),
		Size = UDim2.fromScale(0.9, 0.84),
		Parent = fenetre.contenu,
	}, true)
end

local function message(cadre: Frame, nom: string, texte: string, y: number, hauteur: number, taille: number): TextLabel
	return UI.texte({
		Name = nom,
		Text = texte,
		TextWrapped = true,
		Position = UDim2.fromScale(0.08, y),
		Size = UDim2.fromScale(0.84, hauteur),
		Parent = cadre,
	}, taille)
end

local couleurVerte = Color3.fromRGB(49, 109, 67)
local couleurGrise = Color3.fromRGB(89, 77, 65)
local accueil = carte("Accueil")
UI.dore(message(accueil, "Montant", string.format("+%d pièces", Recompenses.PIECES), 0.08, 0.29, 34), 1.5)
local statut = message(accueil, "Statut", "", 0.39, 0.18, 17)
local recuperer = StyleNain.bouton({
	Name = "Recuperer",
	Text = "Récupérer la récompense",
	Position = UDim2.fromScale(0.14, 0.62),
	Size = UDim2.fromScale(0.72, 0.27),
	Parent = accueil,
}, couleurVerte, 22)

local soutien = carte("Soutien")
soutien.Visible = false
local confirmation = message(soutien, "Confirmation", "", 0.07, 0.25, 30)
UI.dore(confirmation, 1.5)
local conseil = message(
	soutien,
	"Conseil",
	"Pour soutenir Mine Kingdom, tu peux aussi laisser un J’aime sur sa page Roblox.",
	0.35,
	0.24,
	17
)
local ajouterFavori = StyleNain.bouton({
	Name = "AjouterFavori",
	Text = "Ajouter aux favoris",
	Position = UDim2.fromScale(0.14, 0.65),
	Size = UDim2.fromScale(0.72, 0.25),
	Parent = soutien,
}, Color3.fromRGB(145, 98, 36), 20)

local remote = ReplicatedStorage:WaitForChild(Recompenses.REMOTE) :: RemoteFunction
local enCours = false
local reclamee = joueur:GetAttribute(Recompenses.ATTRIBUT) == true

local function proposerSoutien(creditRecupere: boolean)
	confirmation.Text = if creditRecupere
		then string.format("+%d pièces ajoutées !", Recompenses.PIECES)
		else "Tu as déjà reçu cette récompense."
	accueil.Visible = false
	soutien.Visible = true
end

local function afficher(erreur: string?)
	local pret = joueur:GetAttribute("DonneesChargees") == true
	statut.Text = if reclamee
		then "Tu as déjà reçu cette récompense."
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
	end
	afficher()
	if reclamee and fenetre.estOuverte() then
		proposerSoutien(resultat == "creditee")
	end
end

recuperer.Activated:Connect(reclamer)
joueur:GetAttributeChangedSignal(Recompenses.ATTRIBUT):Connect(function()
	reclamee = joueur:GetAttribute(Recompenses.ATTRIBUT) == true
	afficher()
end)
joueur:GetAttributeChangedSignal("DonneesChargees"):Connect(function()
	afficher()
end)

ajouterFavori.Activated:Connect(function()
	local ok = pcall(function()
		AvatarEditorService:PromptSetFavorite(Recompenses.PLACE_ACCUEIL, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		conseil.Text = "Tu peux ajouter Mine Kingdom aux favoris depuis la page Roblox du jeu."
	end
end)

afficher()
-- Un déclenchement par connexion. Le GUI reste présent après une réapparition.
local ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
while type(ouverture) ~= "number" do
	joueur:GetAttributeChangedSignal(Recompenses.OUVERTURE):Wait()
	ouverture = joueur:GetAttribute(Recompenses.OUVERTURE)
end
task.delay(math.max(0, ouverture - workspace:GetServerTimeNow()), function()
	if reclamee then
		proposerSoutien(false)
	end
	fenetre.ouvrir()
end)
