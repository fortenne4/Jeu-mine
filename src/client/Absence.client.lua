-- Gains pendant l'absence · SCRIPT CLIENT (11/12 ; serveur : Absence.server.lua)
-- Au retour du joueur : « TES NAINS ONT MINÉ ! », les pièces gagnées sans lui et un bouton pour les prendre.
-- Fermer la fenêtre les prend aussi (jamais de perte). Attend que rien d'autre ne soit ouvert.
-- 19/12 : la fenêtre EST l'image de la maquette (assets/absence, faite par decoupe_absence.py). Écrits ici : la durée et
-- le montant ; zones cliquables invisibles sur la croix et sur « RÉCUPÉRER ». En anglais : image sans texte, tout est réécrit.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))
local T = UI.T

local joueur = Players.LocalPlayer
local evenement = ReplicatedStorage:WaitForChild("GainsAbsence") :: RemoteEvent
local NOM = "Absence"
local IMAGE_FR = "rbxassetid://128649441152091" -- assets/absence/absence_fr.png
local IMAGE_VIDE = "rbxassetid://89308690536762" -- assets/absence/absence_vide.png
local LARG, HAUT = 1354, 965 -- taille des deux images
local CONTOUR = Color3.fromRGB(45, 18, 6)

-- zone en pixels de l'image → position et taille dans la fenêtre
local function zone(x0: number, y0: number, x1: number, y1: number): (UDim2, UDim2)
	return UDim2.fromScale(x0 / LARG, y0 / HAUT), UDim2.fromScale((x1 - x0) / LARG, (y1 - y0) / HAUT)
end

local function duree(minutes: number): string
	local h = math.floor(minutes / 60)
	if h >= 48 then return string.format("Pendant tes %d jours d'absence, ils ont gagné :", math.floor(h / 24)) end
	if h >= 1 then return string.format("Pendant tes %d h d'absence, ils ont gagné :", h) end
	return "Pendant ton absence, ils ont gagné :"
end

-- Éclaircit la partie de l'image sous un bouton invisible (survol, manette, appui)
local function eclat(b: TextButton, arrondi: number)
	local lueur = UI.creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1,
		ZIndex = b.ZIndex, Parent = b}, {UI.coin(arrondi)})
	local function regler(transparence: number): () -> ()
		return function() lueur.BackgroundTransparency = transparence end
	end
	b.MouseEnter:Connect(regler(0.82))
	b.SelectionGained:Connect(regler(0.82))
	b.MouseLeave:Connect(regler(1))
	b.SelectionLost:Connect(regler(1))
	b.MouseButton1Down:Connect(regler(0.65))
	b.MouseButton1Up:Connect(regler(1))
end

local function montrer(pieces: number, minutes: number, image: string)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Absence"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 21 -- au-dessus du cadeau du jour (20)
	gui.Parent = joueur:WaitForChild("PlayerGui")
	local F = StyleNain.fenetre(gui, {nom = NOM, titre = "Bon retour !", taille = Vector2.new(0.6, 0.72), max = Vector2.new(860, 613)})
	-- on garde de la fenêtre commune l'ouverture, la fermeture (Échap, manette, curseur) et le bouton X
	for _, e in F.cadre:GetChildren() do
		if e ~= F.contenu and e ~= F.fermer and not e:IsA("UISizeConstraint") and not e:IsA("UIScale") then e:Destroy() end
	end
	F.cadre.BackgroundTransparency = 1
	UI.creer("UIAspectRatioConstraint", {AspectRatio = LARG / HAUT, Parent = F.cadre})
	local fenetre = F.contenu
	fenetre:ClearAllChildren()
	fenetre.Position, fenetre.Size, fenetre.BackgroundTransparency = UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 1
	UI.creer("ImageLabel", {Name = "Fond", Image = image, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = fenetre})

	local function ecrit(txt: string, couleur: Color3, tailleMax: number, x0: number, y0: number, x1: number, y1: number): TextLabel
		local l = UI.texte({Text = txt, Font = Enum.Font.FredokaOne, TextColor3 = couleur, ZIndex = 5}, tailleMax)
		l.Position, l.Size = zone(x0, y0, x1, y1)
		UI.creer("UIStroke", {Thickness = 3, Color = CONTOUR, LineJoinMode = Enum.LineJoinMode.Round, Parent = l})
		l.Parent = fenetre
		return l
	end
	if image == IMAGE_VIDE then
		ecrit("BON RETOUR !", T.Or, 60, 400, 112, 964, 194)
		ecrit("TES NAINS ONT MINÉ !", T.Or, 70, 175, 298, 1190, 396)
		ecrit("RÉCUPÉRER", Color3.new(1, 1, 1), 60, 390, 784, 965, 868)
	end
	ecrit(duree(minutes), Color3.fromRGB(255, 240, 214), 40, 175, 424, 1190, 486)
	local montant = ecrit("", Color3.new(1, 1, 1), 90, 590, 556, 1025, 684)
	montant.TextXAlignment = Enum.TextXAlignment.Left
	montant:SetAttribute("PasTraduire", true)
	local compter = UI.compteur(montant, function(n: number): string
		return "+" .. UI.milliers(math.floor(n + 0.5))
	end)

	-- croix rouge de l'image
	local croix = F.fermer
	for _, e in croix:GetChildren() do
		if not e:IsA("UIScale") then e:Destroy() end
	end
	croix.Text, croix.BackgroundTransparency, croix.AutoButtonColor = "", 1, false
	croix.AnchorPoint, croix.ZIndex = Vector2.zero, 20
	croix.Position, croix.Size = zone(1208, 134, 1338, 260)
	eclat(croix, 0.2)
	-- bouton vert de l'image
	local recuperer = UI.creer("TextButton", {Name = "Recuperer", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, ZIndex = 8, Parent = fenetre})
	recuperer.Position, recuperer.Size = zone(296, 750, 1058, 906)
	eclat(recuperer, 0.25)

	F.surFermeture.Event:Once(function()
		evenement:FireServer()
		UI.jouer("recompense")
		task.delay(1, function() gui:Destroy() end)
	end)
	recuperer.Activated:Connect(F.fermerFenetre)
	F.ouvrir()
	compter(0, true)
	task.delay(0.35, compter, pieces)
end

evenement.OnClientEvent:Connect(function(pieces: any, minutes: any)
	if type(pieces) ~= "number" or type(minutes) ~= "number" then return end
	while not joueur:GetAttribute("DonneesChargees") or not joueur.Character do task.wait(0.5) end
	task.wait(6) -- l'écran de chargement se ferme d'abord
	local image = if Langue.actuelle() == "fr" then IMAGE_FR else IMAGE_VIDE
	ContentProvider:PreloadAsync({image}) -- la fenêtre ne s'ouvre pas avec un fond vide
	-- rien d'autre à l'écran (cadeau du jour, guide, choix du tuto avancé)
	local calme = 0
	while calme < 3 do
		local pris = Curseur.estLibre() or joueur:GetAttribute("GuideActif") or joueur:GetAttribute("ChoixTutoAvance")
			or joueur:GetAttribute("CinematiqueArrivee")
		calme = if pris then 0 else calme + 1
		task.wait(0.4)
	end
	montrer(pieces, minutes, image)
end)
