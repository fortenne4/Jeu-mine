-- Vitrine des grottes coop · SCRIPT SERVEUR (décor du village)
-- Grande arche « GROTTES COOP » à l'entrée de l'avenue de la gare, entre les deux tableaux de classement :
-- c'est la première chose qu'un joueur voit en apparaissant à la fontaine (il regarde vers la gare).
--   • panneau face à la place : titre, « 10 grottes · 6 boss », mineurs en grotte en ce moment
--     (attribut du workspace MineursEnGrotte, tenu par Grottes.server) et rappel du bouton GROTTES ;
--   • dos du panneau (vu en revenant de la gare) : titre seul ;
--   • deux coffres de butin au pied des piliers, cristaux violets (couleur des cercles des grottes) ;
--   • invite « Aller aux grottes » sous l'arche : même voyage que le bouton GROTTES du menu
--     (ServerStorage › AllerAuxGrottes, refusé pendant le tutoriel). BoutonGrottes.client la cache
--     aux joueurs pour qui le bouton est caché (tutoriel, déjà en grotte).
-- Léger : une trentaine de pièces fixes sans collision (sauf les piliers), deux lumières (les cristaux), deux SurfaceGui.
-- Textes en français : TraductionInterface.client les traduit (modèles « {1} mineurs… » dans traductions_en.json).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Grottes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Grottes"))
local monde = ServerStorage:WaitForChild("Monde")
local D = require(monde:WaitForChild("Disposition"))
local O = require(monde:WaitForChild("Outils"))
local M, C = O.M, O.C

local VIOLET = Color3.fromRGB(178, 118, 255)
local VIOLET_FONCE = Color3.fromRGB(34, 18, 52)
local Z_ARCHE = -D.PLACE_RAYON - 6 -- 6 studs dans l'avenue, avant les classements (z = -44)
local ECART_PILIERS = 10 -- l'avenue fait 14 de large (bordures à ±7,4)
local HAUT_POUTRE = 17.4

local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do task.wait(0.25) end
local carte = workspace:FindFirstChild("Carte")
local village = carte and carte:FindFirstChild("Village")
if not village then
	warn("[VitrineGrottes] Village introuvable")
	return
end
if village:FindFirstChild("VitrineGrottes") then return end

local nbGrottes, nbBoss = #Grottes.NIVEAUX, 0
for _, niveau in Grottes.NIVEAUX do
	if niveau.boss then nbBoss += 1 end
end

local m = O.modele(village, "VitrineGrottes")
-- Repère : sur l'avenue (dessus des pavés à y = 0,44), face à la place (-Z local = vers la fontaine).
local base = CFrame.lookAt(Vector3.new(0, 0.44, Z_ARCHE), Vector3.new(0, 0.44, 0))
local function bloc(nom, taille, position, couleur, materiau, solide)
	local p = O.bloc(m, taille, base * CFrame.new(position), couleur, materiau, nom)
	if not solide then O.decor(p) end
	p.CastShadow = solide == true
	return p
end

-- ===== Piliers, poutre et cristaux =====
for _, s in {-1, 1} do
	local x = s * ECART_PILIERS
	bloc("Socle", Vector3.new(3.4, 1.2, 3.4), Vector3.new(x, 0.6, 0), C.PierreFoncee, M.Ardoise, true)
	bloc("Pilier", Vector3.new(2.4, 15, 2.4), Vector3.new(x, 8.7, 0), C.PierreFoncee, M.Ardoise, true)
	bloc("Lisere", Vector3.new(2.6, 0.35, 2.6), Vector3.new(x, 5, 0), VIOLET, M.Neon)
	bloc("Chapiteau", Vector3.new(3.2, 0.8, 3.2), Vector3.new(x, 16.6, 0), C.PierreFoncee, M.Ardoise)
	local cristal = O.bloc(m, Vector3.new(1.3, 3.2, 1.3),
		base * CFrame.new(x, HAUT_POUTRE + 2.4, 0) * CFrame.Angles(0, math.rad(45), math.rad(8 * s)), VIOLET, M.Neon, "Cristal")
	O.decor(cristal).CastShadow = false
	O.lumiere(cristal, VIOLET, 1.4, 14)
end
bloc("Poutre", Vector3.new(2 * ECART_PILIERS + 3.4, 1.6, 2.2), Vector3.new(0, HAUT_POUTRE, 0), C.PierreFoncee, M.Ardoise)
bloc("LisereePoutre", Vector3.new(2 * ECART_PILIERS + 3.6, 0.3, 2.4), Vector3.new(0, HAUT_POUTRE - 0.75, 0), VIOLET, M.Neon)
-- Seuil lumineux sur les pavés, sous l'arche
bloc("Seuil", Vector3.new(14, 0.06, 0.5), Vector3.new(0, 0.03, 0), VIOLET, M.Neon)

-- ===== Panneau =====
local panneau = bloc("Panneau", Vector3.new(17, 6.2, 0.5), Vector3.new(0, 13.3, 0), C.BoisFonce, M.Planches)
local function texte(parent, nom, y, h, contenu, couleur, police)
	local t = Instance.new("TextLabel")
	t.Name = nom
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(0.04, y)
	t.Size = UDim2.fromScale(0.92, h)
	t.Font = police or Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = contenu
	t.Parent = parent
	return t
end
local function face(cote)
	local g = Instance.new("SurfaceGui")
	g.Name = "Face" .. cote.Name
	g.Face = cote
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.1
	g.MaxDistance = 220
	g.Parent = panneau
	local fond = Instance.new("Frame")
	fond.Size = UDim2.fromScale(1, 1)
	fond.BackgroundColor3 = VIOLET_FONCE
	fond.Parent = g
	local bord = Instance.new("UIStroke")
	bord.Color = C.Or
	bord.Thickness = 6
	bord.Parent = fond
	return fond
end
local avant = face(Enum.NormalId.Front)
texte(avant, "Titre", 0.05, 0.3, "GROTTES COOP", C.Or, Enum.Font.Fantasy)
texte(avant, "Contenu", 0.37, 0.15, nbGrottes .. " grottes · " .. nbBoss .. " boss · butin rare", Color3.fromRGB(236, 226, 210))
local enDirect = texte(avant, "EnDirect", 0.55, 0.15, "", VIOLET)
texte(avant, "Astuce", 0.76, 0.14, "Seul ou entre amis · touche GROTTES dans ton menu", Color3.fromRGB(200, 190, 214), Enum.Font.GothamMedium)
local arriere = face(Enum.NormalId.Back)
texte(arriere, "Titre", 0.12, 0.42, "GROTTES COOP", C.Or, Enum.Font.Fantasy)
texte(arriere, "Contenu", 0.6, 0.22, "Trésors et boss · seul ou entre amis", Color3.fromRGB(236, 226, 210))

local function majEnDirect()
	local n = workspace:GetAttribute("MineursEnGrotte") or 0
	enDirect.Text = if n <= 0 then "Sois le premier à descendre !"
		elseif n == 1 then "1 mineur dans les grottes en ce moment"
		else n .. " mineurs dans les grottes en ce moment"
end
majEnDirect()
workspace:GetAttributeChangedSignal("MineursEnGrotte"):Connect(majEnDirect)

-- ===== Coffres de butin au pied des piliers (côté place) =====
for _, s in {-1, 1} do
	local cf = CFrame.new(s * (ECART_PILIERS - 0.2), 0, -2.9)
	local function piece(nom, taille, position, couleur, materiau)
		local p = O.bloc(m, taille, base * cf * position, couleur, materiau, nom)
		O.decor(p).CastShadow = false
		return p
	end
	piece("Coffre", Vector3.new(2.6, 1.4, 1.7), CFrame.new(0, 0.7, 0), C.Bois, M.Bois)
	for _, bx in {-0.9, 0.9} do
		piece("Cerclage", Vector3.new(0.22, 1.46, 1.76), CFrame.new(bx, 0.7, 0), C.Or, M.Metal)
	end
	piece("Tresor", Vector3.new(2.3, 0.35, 1.4), CFrame.new(0, 1.5, 0), C.Or, M.Neon)
	-- couvercle entrouvert, charnière à l'arrière (+Z local)
	piece("Couvercle", Vector3.new(2.6, 0.5, 1.7), CFrame.new(0, 1.4, 0.85) * CFrame.Angles(math.rad(55), 0, 0) * CFrame.new(0, 0.25, -0.85), C.Bois, M.Bois)
	piece("Gemme", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0.5, 1.85, -0.2) * CFrame.Angles(0.6, 0.7, 0), VIOLET, M.Neon)
end

-- ===== Invite « Aller aux grottes » =====
local signal = ServerStorage:WaitForChild("AllerAuxGrottes", 30)
if not signal then return end
local ancre = bloc("InviteGrottes", Vector3.new(1, 1, 1), Vector3.new(0, 3.2, 0), VIOLET, M.Lisse)
ancre.Transparency = 1
local invite = Instance.new("ProximityPrompt")
invite.Name = "AllerAuxGrottes"
invite.ActionText = "Aller aux grottes"
invite.ObjectText = "Grottes coop"
invite.HoldDuration = 0
invite.MaxActivationDistance = 11
invite.RequiresLineOfSight = false
invite.Parent = ancre
invite.Triggered:Connect(function(joueur)
	if joueur:IsA("Player") and joueur.Parent == Players then signal:Fire(joueur) end
end)
