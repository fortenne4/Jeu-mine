--!strict
-- Coup parfait · MODULE CLIENT (07/12, détendu le 08/12). Utilisé par PiocheAnimation.client.
-- De temps en temps (tous les 4 à 6 coups d'une série), un anneau doré apparaît et se resserre sur le viseur en une
-- durée FIXE (DUREE_ANNEAU), quelle que soit la vitesse de la pioche. Un NOUVEAU clic pendant la fenêtre (large :
-- FENETRE_AVANT + FENETRE_APRES ≈ 0,35 s) rend le prochain coup PARFAIT : il compte double sur la roche et frappe
-- × 1,75 un nœud (PiocheBraise.server le valide). Le clic maintenu mine toujours normalement.
-- Aucune punition : un clic trop tôt ou pas de clic du tout, l'anneau s'efface simplement (marteler le bouton
-- ne marche pas : un clic trop tôt « consomme » l'anneau).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local R = {}

local DUREE_ANNEAU = 0.75 -- s : resserrement de l'anneau, toujours le même (lisible)
R.FENETRE_AVANT = 0.2 -- s avant que l'anneau touche le viseur
R.FENETRE_APRES = 0.15 -- s après
local COUPS_MIN, COUPS_MAX = 4, 6 -- coups d'une série entre deux anneaux
local TAILLE_DEPART = 70 -- px : l'anneau part large…
local TAILLE_VISEUR = 22 -- … et se pose sur le rond du viseur (ViseurPioche.client, 20 px)
local OR = Color3.fromRGB(255, 205, 70)
local BLANC = Color3.new(1, 1, 1)

local joueur = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "RythmePioche"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = joueur:WaitForChild("PlayerGui")

-- tout est placé autour du centre de ce calque ; au doigt, il se décale sur le point touché (R.placer)
local calque = Instance.new("Frame")
calque.Size = UDim2.fromScale(1, 1)
calque.BackgroundTransparency = 1
calque.Parent = gui

local function rond(taille: number): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(taille, taille)
	f.BackgroundTransparency = 1
	f.Visible = false
	f.Parent = calque
	Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
	local trait = Instance.new("UIStroke")
	trait.Color = BLANC
	trait.Thickness = 1.5
	trait.Parent = f
	return f, trait
end

local anneau, trait = rond(TAILLE_DEPART)
local eclat, traitEclat = rond(TAILLE_VISEUR) -- onde dorée du coup parfait
traitEclat.Color = OR
traitEclat.Thickness = 3

local texte = Instance.new("TextLabel")
texte.AnchorPoint = Vector2.new(0.5, 1)
texte.Position = UDim2.new(0.5, 0, 0.5, -26)
texte.Size = UDim2.fromOffset(140, 20)
texte.BackgroundTransparency = 1
texte.Font = Enum.Font.GothamBlack
texte.TextSize = 15
texte.TextColor3 = OR
texte.TextStrokeTransparency = 0.4
texte.Text = "PARFAIT !"
texte.Visible = false
texte.Parent = calque

-- cadence (pour garder un clic un peu en avance : R.attendre)
local pret = -math.huge
-- anneau en cours
local debut, cible = 0, -math.huge
local consomme = true -- l'anneau a déjà reçu son clic (réussi ou trop tôt)
local finFondu = 0 -- clic trop tôt : l'anneau s'efface d'ici là
local avant = 0 -- coups avant le prochain anneau
local dernierCoup = -math.huge

local function prochain()
	avant = math.random(COUPS_MIN, COUPS_MAX)
end
prochain()

-- Point de l'écran touché (pixels du viewport)
function R.placer(ecran: Vector2)
	local camera = workspace.CurrentCamera
	local centre = if camera then camera.ViewportSize / 2 else ecran
	calque.Position = UDim2.fromOffset(ecran.X - centre.X, ecran.Y - centre.Y)
end

-- Un coup vient de partir (t0) ; le suivant est permis à tPret. Tous les 4 à 6 coups d'une série : un anneau.
function R.armer(t0: number, tPret: number)
	pret = tPret
	if t0 - dernierCoup > 1.5 then prochain() end -- nouvelle série
	dernierCoup = t0
	if t0 < cible + R.FENETRE_APRES then return end -- un anneau est déjà en cours
	avant -= 1
	if avant <= 0 then
		prochain()
		debut, cible = t0 + 0.05, t0 + 0.05 + DUREE_ANNEAU
		consomme, finFondu = false, 0
	end
end

-- La série accélère la pioche (attribut Vitesse) : l'instant prêt avance avec elle
function R.ajuster(tPret: number)
	if pret ~= -math.huge then pret = tPret end
end

-- Un NOUVEAU clic : tombe-t-il dans la fenêtre de l'anneau ? Trop tôt : l'anneau est perdu (sans autre effet).
function R.clic(t: number): boolean
	if consomme or t < debut or t > cible + R.FENETRE_APRES then return false end
	consomme = true
	if t < cible - R.FENETRE_AVANT then
		finFondu = t + 0.2
		return false
	end
	cible = t -- l'anneau s'arrête là (l'onde dorée part au coup)
	return true
end

-- Le clic arrive un peu en avance sur la cadence : on le garde pour l'instant prêt (le geste part tout seul)
function R.attendre(t: number): boolean
	return pret ~= -math.huge and t < pret and t >= pret - 0.3
end

function R.parfait()
	eclat.Size = UDim2.fromOffset(TAILLE_VISEUR, TAILLE_VISEUR)
	traitEclat.Transparency = 0
	eclat.Visible = true
	TweenService:Create(eclat, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{Size = UDim2.fromOffset(70, 70)}):Play()
	TweenService:Create(traitEclat, TweenInfo.new(0.35), {Transparency = 1}):Play()
	texte.Visible = true
	texte.TextTransparency = 0
	texte.TextStrokeTransparency = 0.4
	texte.Position = UDim2.new(0.5, 0, 0.5, -26)
	TweenService:Create(texte, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{Position = UDim2.new(0.5, 0, 0.5, -44), TextTransparency = 1, TextStrokeTransparency = 1}):Play()
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local perso = joueur.Character
	local outil = perso and perso:FindFirstChildOfClass("Tool")
	local fin = if finFondu > 0 then finFondu else cible + R.FENETRE_APRES
	local actif = outil ~= nil and outil:GetAttribute("PiocheId") ~= nil and t >= debut and t < fin
		and not (consomme and finFondu == 0)
	anneau.Visible = actif
	if not actif then return end
	if finFondu > 0 then
		-- clic trop tôt : l'anneau pâlit et s'efface, sans rien d'autre
		trait.Color = BLANC
		trait.Thickness = 1.5
		trait.Transparency = 0.5 + 0.5 * math.clamp(1 - (finFondu - t) / 0.2, 0, 1)
		return
	end
	local u = math.clamp((t - debut) / (cible - debut), 0, 1)
	local taille = TAILLE_DEPART + (TAILLE_VISEUR - TAILLE_DEPART) * u * u
	anneau.Size = UDim2.fromOffset(taille, taille)
	local dansFenetre = t >= cible - R.FENETRE_AVANT
	trait.Color = OR
	trait.Thickness = if dansFenetre then 2.5 else 1.8
	trait.Transparency = if dansFenetre then 0 else 0.45 - 0.3 * u
end)

return R
