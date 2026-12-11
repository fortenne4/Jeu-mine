-- Vitrine des grottes coop · SCRIPT SERVEUR (décor du village)
-- Entrée de caverne au bord de l'avenue de la gare (pelouse à droite en montant, en face de la statue dorée) :
-- tertre de rochers percé d'une bouche sombre qui luit en violet (la couleur des cercles des grottes), cadre de
-- mine en bois avec l'enseigne « GROTTES COOP », cristaux violets qui sortent de la roche, wagonnet de butin sur
-- deux bouts de rail, lanterne, et panneau d'affichage en parchemin :
--   • « N grottes · M boss », mineurs en expédition en direct (attribut du workspace MineursEnGrotte, tenu par
--     Grottes.server), « Seul ou entre amis » ;
--   • invite « Aller aux grottes » devant la bouche : même voyage que le bouton GROTTES du menu
--     (ServerStorage › AllerAuxGrottes, refusé pendant le tutoriel). BoutonGrottes.client la cache
--     aux joueurs pour qui le bouton est caché (tutoriel, déjà en grotte).
-- Léger : une cinquantaine de pièces fixes, deux lumières (la bouche et la lanterne), deux SurfaceGui.
-- Textes en français : TraductionInterface.client les traduit (modèles « {1} mineurs… » dans traductions_en.json).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Grottes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Grottes"))
local monde = ServerStorage:WaitForChild("Monde")
local O = require(monde:WaitForChild("Outils"))
local Lampadaires = require(monde:WaitForChild("Lampadaires"))
local M, C = O.M, O.C

local CENTRE = Vector3.new(20, 0, -64) -- pelouse à droite de l'avenue, entre les classements et la gare
local VISEE = Vector3.new(2, 0, -36) -- la bouche regarde l'avenue, vers la place
local VIOLET = Color3.fromRGB(178, 118, 255)
local ROCHE = {Color3.fromRGB(78, 72, 68), Color3.fromRGB(64, 60, 58), Color3.fromRGB(92, 85, 78)}
local MOUSSE = Color3.fromRGB(74, 104, 58)
local K = 1.3 -- échelle de la caverne (rochers, bouche, cadre, cristaux) ; wagonnet et panneau restent à taille humaine
local PARCHEMIN = Color3.fromRGB(226, 206, 160)
local ENCRE = Color3.fromRGB(58, 38, 24)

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

-- hauteur de la pelouse sous le tertre
local filtre = RaycastParams.new()
filtre.RespectCanCollide = true
local sol = workspace:Raycast(CENTRE + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), filtre)
local y = if sol and math.abs(sol.Position.Y) < 4 then sol.Position.Y else 0.2
local base = CFrame.lookAt(Vector3.new(CENTRE.X, y, CENTRE.Z), Vector3.new(VISEE.X, y, VISEE.Z)) -- -Z local = l'avant

local m = O.modele(village, "VitrineGrottes")
local function piece(nom, taille, cf, couleur, materiau, solide)
	local p = O.bloc(m, taille, base * cf, couleur, materiau, nom)
	if not solide then O.decor(p) end
	return p
end
-- pièce de la caverne : position et taille multipliées par K
local function cav(nom, taille, position, rotation, couleur, materiau, solide)
	return piece(nom, taille * K, CFrame.new(position * K) * (rotation or CFrame.identity), couleur, materiau, solide)
end

-- ===== Tertre de rochers (arrière et côtés de la bouche) =====
local rng = Random.new(4242)
local ROCHERS = {
	-- {taille, position, rotation Y (°), inclinaison (°)} : un dôme irrégulier autour de la bouche
	{Vector3.new(6.5, 6.8, 6), Vector3.new(0, 3.2, 2.8), 8, 6},
	{Vector3.new(5, 5.4, 5.5), Vector3.new(-4.3, 2.5, 1.6), -18, 10},
	{Vector3.new(5.4, 4.8, 5), Vector3.new(4.4, 2.2, 1.8), 24, -8},
	{Vector3.new(4.4, 3.4, 4.2), Vector3.new(-7, 1.5, 0), 35, 12},
	{Vector3.new(4, 3, 3.8), Vector3.new(7.2, 1.3, 0.2), -30, -14},
	{Vector3.new(4.8, 4.2, 4.6), Vector3.new(-2, 6.6, 3.4), 40, 14},
	{Vector3.new(4.2, 3.6, 4.2), Vector3.new(2.8, 6.2, 3.2), -12, -10},
	{Vector3.new(3.2, 2.6, 3.2), Vector3.new(0.4, 8.8, 3.8), 20, 18},
	{Vector3.new(5, 4, 4.6), Vector3.new(-5.2, 3.4, 4.6), -8, -6},
	{Vector3.new(5, 4.4, 4.6), Vector3.new(5.4, 3.6, 4.4), 15, 8},
	{Vector3.new(6, 3, 5), Vector3.new(0, 1.4, 6.4), 0, 4},
	{Vector3.new(2.6, 2, 2.4), Vector3.new(-3.4, 0.9, -1.4), 50, 20},
	{Vector3.new(2.4, 1.8, 2.2), Vector3.new(3.6, 0.8, -1.3), -40, -18},
}
for i, r in ROCHERS do
	cav("Rocher", r[1], r[2], CFrame.Angles(math.rad(r[4]), math.rad(r[3]), math.rad(r[4] * 0.6)), ROCHE[(i - 1) % #ROCHE + 1], M.Roche, true)
end
-- mousse et touffes d'herbe sur le dessus
for _, t in {{Vector3.new(4.6, 0.5, 4), Vector3.new(-2, 8.8, 3.4), 40}, {Vector3.new(3.6, 0.45, 3.4), Vector3.new(2.8, 8.1, 3.2), -12},
	{Vector3.new(2.6, 0.4, 2.4), Vector3.new(0.4, 10.2, 3.8), 20}, {Vector3.new(3.4, 0.4, 3), Vector3.new(-7, 3.3, 0.2), 35}} do
	cav("Mousse", t[1], t[2], CFrame.Angles(0, math.rad(t[3]), 0), MOUSSE, Enum.Material.LeafyGrass)
end
-- petits cailloux au pied
for _ = 1, 7 do
	local x = rng:NextNumber(-9, 9)
	if math.abs(x) > 4 then
		local t = rng:NextNumber(0.8, 1.8)
		piece("Caillou", Vector3.new(t, t * 0.6, t), CFrame.new(x, t * 0.25, rng:NextNumber(-4, -1.6)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0.3),
			ROCHE[rng:NextInteger(1, #ROCHE)], M.Roche)
	end
end

-- ===== Bouche de la caverne : fond sombre et lueur violette au loin =====
cav("Bouche", Vector3.new(4.6, 5.2, 0.6), Vector3.new(0, 2.6, -0.2), nil, Color3.fromRGB(10, 7, 14), M.Lisse)
-- pas de plaque lumineuse (elle faisait écran) : quelques éclats de cristal au fond, et la lumière
for i, e in {{-1.2, 0.5, 1.1}, {0.9, 0.4, 0.8}, {0.1, 0.35, 0.6}, {-0.4, 1.4, 0.5}} do
	local eclat = cav("Eclat", Vector3.new(e[3] * 0.45, e[3], e[3] * 0.45), Vector3.new(e[1], e[2], -0.6),
		CFrame.Angles(0, math.rad(45), math.rad(i * 17 - 30)), VIOLET, M.Neon)
	if i == 1 then O.lumiere(eclat, VIOLET, 1.3, 16) end
end

-- ===== Cadre de mine en bois et enseigne =====
for _, s in {-1, 1} do
	cav("Poteau", Vector3.new(0.9, 6.4, 0.9), Vector3.new(s * 2.85, 3.2, -0.9), nil, C.BoisFonce, M.Bois, true)
	cav("Jambe", Vector3.new(0.5, 2.4, 0.5), Vector3.new(s * 2.1, 5.3, -0.9), CFrame.Angles(0, 0, math.rad(s * 45)), C.BoisFonce, M.Bois)
end
cav("Linteau", Vector3.new(7.2, 0.9, 1.1), Vector3.new(0, 6.75, -0.9), nil, C.BoisFonce, M.Bois)
local enseigne = cav("Enseigne", Vector3.new(6.4, 1.7, 0.25), Vector3.new(0, 7.9, -1.2), nil, C.Bois, M.Planches)
for _, s in {-1, 1} do
	cav("Chaine", Vector3.new(0.12, 0.6, 0.12), Vector3.new(s * 2.6, 7.2, -1.2), nil, C.Fer or Color3.fromRGB(60, 60, 64), M.Metal)
end
do
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0.3
	g.MaxDistance = 160
	g.Parent = enseigne
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Fantasy
	t.TextScaled = true
	t.TextColor3 = C.Or
	t.Text = "GROTTES COOP"
	t.Parent = g
	local contour = Instance.new("UIStroke")
	contour.Color = Color3.fromRGB(40, 22, 12)
	contour.Thickness = 3
	contour.Parent = t
	local marge = Instance.new("UIPadding")
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.1, 0)
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	marge.Parent = t
end
-- lanterne posée sur le rocher de droite (vu de l'avenue : à gauche de la bouche)
Lampadaires.lanterne(m, base * CFrame.new(7.2 * K, 3 * K, 0.2 * K), nil, 12)

-- ===== Cristaux violets qui sortent de la roche =====
local CRISTAUX = {
	{Vector3.new(-3.6, 5.6, 0.2), 2.6, -25, 20},
	{Vector3.new(-4.6, 4.6, -0.6), 1.6, -50, 35},
	{Vector3.new(3.8, 4.8, 0), 2.2, 30, -22},
	{Vector3.new(1.4, 9.4, 2.8), 2.8, 10, 12},
	{Vector3.new(6.6, 2.8, -1.2), 1.5, 55, -30},
	{Vector3.new(-6.4, 2.6, -1.4), 1.3, -60, 28},
}
for _, c in CRISTAUX do
	local h = c[2]
	local cf = CFrame.Angles(math.rad(c[4] * 0.4), math.rad(c[3]), math.rad(c[4]))
	cav("Cristal", Vector3.new(h * 0.42, h, h * 0.42), c[1], cf.Rotation * CFrame.Angles(0, math.rad(45), 0), VIOLET, M.Neon)
end

-- ===== Rails et wagonnet de butin =====
for _, s in {-1, 1} do
	piece("Rail", Vector3.new(0.18, 0.18, 6), CFrame.new(s * 0.75, 0.09, -3.6), Color3.fromRGB(70, 66, 64), M.Metal)
end
for i = 0, 3 do
	piece("Traverse", Vector3.new(2.2, 0.14, 0.45), CFrame.new(0, 0.05, -1.4 - i * 1.4), C.BoisFonce, M.Bois)
end
do
	local w = CFrame.new(0, 0, -5) * CFrame.Angles(0, math.rad(8), 0)
	piece("Wagonnet", Vector3.new(2.3, 1.2, 1.8), w * CFrame.new(0, 1.05, 0), Color3.fromRGB(64, 58, 56), M.Metal)
	piece("Bord", Vector3.new(2.5, 0.2, 2), w * CFrame.new(0, 1.7, 0), Color3.fromRGB(96, 70, 44), M.Bois)
	piece("Or", Vector3.new(2, 0.45, 1.5), w * CFrame.new(0, 1.85, 0), Color3.fromRGB(214, 168, 64), M.Metal)
	for _, n in {{-0.5, 0.25}, {0.3, -0.4}, {0.7, 0.45}} do
		piece("Pepite", Vector3.new(0.35, 0.3, 0.35), w * CFrame.new(n[1], 2.12, n[2]) * CFrame.Angles(0.4, n[1] * 3, 0.2), C.Or, M.Neon)
	end
	piece("Gemme", Vector3.new(0.55, 0.55, 0.55), w * CFrame.new(0.5, 2.25, 0.2) * CFrame.Angles(0.6, 0.7, 0), VIOLET, M.Neon)
	piece("Gemme", Vector3.new(0.4, 0.4, 0.4), w * CFrame.new(-0.6, 2.15, -0.3) * CFrame.Angles(0.3, 1.2, 0.5), C.Cristal, M.Neon)
	for _, sx in {-0.75, 0.75} do
		for _, sz in {-0.6, 0.6} do
			local roue = O.disque(m, 0.25, 0.75, base * w * CFrame.new(sx, 0.38, sz) * CFrame.Angles(0, math.rad(90), 0),
				Color3.fromRGB(40, 38, 38), M.Metal, "Roue")
			O.decor(roue)
		end
	end
end

-- ===== Panneau d'affichage (parchemin) =====
local PANNEAU = CFrame.new(-8.2, 0, -4.6) * CFrame.Angles(0, math.rad(28), 0)
for _, s in {-1, 1} do
	piece("PiedPanneau", Vector3.new(0.4, 4.4, 0.4), PANNEAU * CFrame.new(s * 1.9, 2.2, 0.1), C.BoisFonce, M.Bois, true)
end
piece("CadrePanneau", Vector3.new(4.2, 2.9, 0.25), PANNEAU * CFrame.new(0, 3, 0.15), C.BoisFonce, M.Planches)
piece("ToitPanneau", Vector3.new(4.6, 0.25, 0.9), PANNEAU * CFrame.new(0, 4.55, 0) * CFrame.Angles(math.rad(-12), 0, 0), C.ToitRouge or C.BoisFonce, M.Tuiles)
local affiche = piece("Affiche", Vector3.new(3.7, 2.45, 0.05), PANNEAU * CFrame.new(0, 3, 0), PARCHEMIN, M.Lisse)
local enDirect
do
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 70
	g.LightInfluence = 0.6
	g.MaxDistance = 90
	g.Parent = affiche
	local function ligne(nom, posY, h, texte, couleur, police)
		local t = Instance.new("TextLabel")
		t.Name = nom
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.06, posY)
		t.Size = UDim2.fromScale(0.88, h)
		t.Font = police or Enum.Font.Merriweather
		t.TextScaled = true
		t.TextColor3 = couleur or ENCRE
		t.Text = texte
		t.Parent = g
		return t
	end
	ligne("Titre", 0.06, 0.24, "Expéditions", Color3.fromRGB(96, 40, 120), Enum.Font.Fantasy)
	ligne("Contenu", 0.34, 0.16, nbGrottes .. " grottes · " .. nbBoss .. " boss · butin rare")
	enDirect = ligne("EnDirect", 0.54, 0.16, "", Color3.fromRGB(120, 50, 150))
	ligne("Astuce", 0.76, 0.14, "Seul ou entre amis", ENCRE, Enum.Font.Merriweather)
end
local function majEnDirect()
	local n = workspace:GetAttribute("MineursEnGrotte") or 0
	enDirect.Text = if n <= 0 then "Sois le premier à descendre !"
		elseif n == 1 then "1 mineur dans les grottes en ce moment"
		else n .. " mineurs dans les grottes en ce moment"
end
majEnDirect()
workspace:GetAttributeChangedSignal("MineursEnGrotte"):Connect(majEnDirect)

-- ===== Invite « Aller aux grottes » devant la bouche =====
local signal = ServerStorage:WaitForChild("AllerAuxGrottes", 30)
if not signal then return end
local ancre = piece("InviteGrottes", Vector3.new(1, 1, 1), CFrame.new(0, 3, -2.2), VIOLET, M.Lisse)
ancre.Transparency = 1
local invite = Instance.new("ProximityPrompt")
invite.Name = "AllerAuxGrottes"
invite.ActionText = "Aller aux grottes"
invite.ObjectText = "Grottes coop"
invite.HoldDuration = 0
invite.MaxActivationDistance = 10
invite.RequiresLineOfSight = false
invite.Parent = ancre
invite.Triggered:Connect(function(joueur)
	if joueur:IsA("Player") and joueur.Parent == Players then signal:Fire(joueur) end
end)
