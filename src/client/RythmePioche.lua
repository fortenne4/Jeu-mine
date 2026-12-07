--!strict
-- Rythme du coup de pioche · MODULE CLIENT (07/12). Utilisé par PiocheAnimation.client.
-- Après chaque coup, un anneau se resserre sur le viseur ; il touche le rond du viseur au moment où la pioche est
-- prête. Cliquer à cet instant (de FENETRE_AVANT avant à FENETRE_APRES après) donne un COUP PARFAIT : le coup compte
-- double sur la roche et frappe × 1,75 un nœud (PiocheBraise.server le valide). Le clic maintenu mine toujours, mais
-- jamais en parfait : il faut relâcher et recliquer en rythme. Un clic trop tôt (avant la fenêtre) rate le coup
-- parfait de ce cycle : marteler le bouton ne marche pas.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local R = {}

R.FENETRE_AVANT = 0.12 -- s avant l'instant prêt
R.FENETRE_APRES = 0.1 -- s après
local TAILLE_DEPART = 64 -- px : l'anneau part large…
local TAILLE_VISEUR = 22 -- … et se pose sur le rond du viseur (ViseurPioche.client, 20 px)
local DUREE_RESTE = 0.35 -- s : l'anneau reste un instant après l'instant prêt, puis s'efface
local OR = Color3.fromRGB(255, 205, 70)
local BLANC = Color3.new(1, 1, 1)
local ROUGE_RATE = Color3.fromRGB(200, 90, 80)

local joueur = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "RythmePioche"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = joueur:WaitForChild("PlayerGui")

local function rond(taille: number): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(taille, taille)
	f.BackgroundTransparency = 1
	f.Visible = false
	f.Parent = gui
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
texte.Parent = gui

local debut, pret = 0, -math.huge
local rate = false -- un clic est tombé trop tôt pendant ce cycle
local finRate = 0

-- Un coup vient de partir : l'anneau se resserre jusqu'à l'instant où le suivant est permis
function R.armer(t0: number, tPret: number)
	debut, pret = t0, tPret
	rate = false
end

-- La série accélère la pioche pendant le resserrement (attribut Vitesse) : l'instant prêt avance avec elle
function R.ajuster(tPret: number)
	if pret ~= -math.huge then pret = tPret end
end

-- Un clic : tombe-t-il dans la fenêtre du coup parfait ? (seulement en rythme : un coup vient d'avoir lieu).
-- Trop tôt pendant que l'anneau se resserre : le coup parfait de ce cycle est perdu.
function R.clic(t: number): boolean
	if pret == -math.huge then return false end
	local ecart = t - pret
	if ecart < -R.FENETRE_AVANT and t > debut then
		rate = true
		finRate = t + 0.25
		return false
	end
	return not rate and ecart >= -R.FENETRE_AVANT and ecart <= R.FENETRE_APRES
end

-- Le clic arrive en avance mais assez près : on le garde pour l'instant prêt (le geste part tout seul)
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
	local actif = outil ~= nil and outil:GetAttribute("PiocheId") ~= nil and t < pret + DUREE_RESTE and pret > debut
	anneau.Visible = actif
	if not actif then return end
	local u = math.clamp((t - debut) / (pret - debut), 0, 1)
	local taille = TAILLE_DEPART + (TAILLE_VISEUR - TAILLE_DEPART) * u * u
	anneau.Size = UDim2.fromOffset(taille, taille)
	local dansFenetre = t >= pret - R.FENETRE_AVANT and t <= pret + R.FENETRE_APRES
	trait.Color = if rate then ROUGE_RATE elseif dansFenetre then OR else BLANC
	trait.Thickness = if dansFenetre and not rate then 2.5 else 1.5
	if rate and t < finRate then
		trait.Transparency = 0.2
		return
	end
	-- discret pendant le resserrement, net dans la fenêtre, puis il s'efface
	trait.Transparency = if dansFenetre then 0.05 elseif t > pret then math.clamp((t - pret) / DUREE_RESTE, 0.3, 1) else 0.6 - 0.3 * u
end)

return R
