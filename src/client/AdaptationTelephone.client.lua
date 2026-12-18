--!strict
-- Adaptation téléphone · SCRIPT CLIENT
-- Le HUD est dessiné en pixels pour un écran d'ordinateur (~700 à 1000 px de haut). Sur un téléphone en paysage
-- (~360 à 430 px de haut), ces éléments prennent presque tout l'écran et se chevauchent.
-- Sur écran tactile SANS clavier seulement (téléphone, tablette), on pose un UIScale « EchelleTelephone » sur chaque
-- élément de premier niveau des interfaces : il rétrécit autour de son point d'ancrage (un élément calé à droite reste
-- calé à droite). Sur ordinateur, ce script ne fait rien.
--
-- Ne sont PAS réduits :
-- * les interfaces de EXCLUES (déjà adaptées au téléphone, cinématiques, écrans de chargement) ;
-- * les éléments plein écran ou déjà proportionnels à l'écran (Size en Scale ≥ 0,5) : voiles, fenêtres, cinématiques ;
-- * les éléments qui ont déjà leur propre UIScale (leur script gère déjà la taille, ex. annonce du boss) ;
-- * tout ce qui porte l'attribut « TailleLibre » (sur l'interface ou l'élément).

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")

local HAUTEUR_REFERENCE = 680 -- hauteur d'écran pour laquelle le HUD est dessiné
local ECHELLE_MIN, ECHELLE_MAX = 0.6, 0.85
local NOM = "EchelleTelephone"

local EXCLUES: {[string]: boolean} = {
	SacHUD = true, RailHUD = true, Parametres = true, BonusActifs = true, Emplacements = true, -- taille commune du HUD
	DialoguePNJ = true, Ombre = true, GuideDecouverte = true, -- dialogues déjà adaptés
	ChargementGrotte = true, CinematiqueCasque = true, CinematiqueMineraiEcran = true, CinematiqueForge = true,
	CinematiqueWagon = true, BossVillageCinema = true, RenduOffre = true, ApercuCoupsEpee = true, FlouSac = true,
}

local function estTelephone(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function facteur(): number
	local cam = workspace.CurrentCamera
	local h = if cam then cam.ViewportSize.Y else HAUTEUR_REFERENCE
	return math.clamp(h / HAUTEUR_REFERENCE, ECHELLE_MIN, ECHELLE_MAX)
end

local echelles: {UIScale} = {}

local function adapter(o: Instance)
	if not o:IsA("GuiObject") or o:GetAttribute("TailleLibre") then return end
	local t = o.Size
	if t.X.Scale >= 0.5 or t.Y.Scale >= 0.5 then return end -- plein écran ou déjà proportionnel
	local existant = o:FindFirstChildOfClass("UIScale")
	if existant and existant.Name ~= NOM then return end -- taille déjà gérée par son script
	local e = existant or Instance.new("UIScale")
	e.Name = NOM
	e.Scale = facteur()
	e.Parent = o
	table.insert(echelles, e)
end

local function suivreInterface(g: Instance)
	if not g:IsA("ScreenGui") or EXCLUES[g.Name] or g:GetAttribute("TailleLibre") then return end
	for _, enfant in g:GetChildren() do
		adapter(enfant)
	end
	g.ChildAdded:Connect(function(enfant)
		task.defer(adapter, enfant) -- laisser le script créateur régler la taille d'abord
	end)
end

local function majEchelles()
	local s = facteur()
	for i = #echelles, 1, -1 do
		local e = echelles[i]
		if e.Parent then
			e.Scale = s
		else
			table.remove(echelles, i)
		end
	end
end

if estTelephone() then
	-- laisser les autres scripts créer leurs interfaces, puis suivre celles qui arrivent ensuite
	task.defer(function()
		for _, g in playerGui:GetChildren() do
			suivreInterface(g)
		end
		playerGui.ChildAdded:Connect(function(g)
			task.defer(suivreInterface, g)
		end)
	end)
	local function suivreCamera()
		local cam = workspace.CurrentCamera
		if cam then
			cam:GetPropertyChangedSignal("ViewportSize"):Connect(majEchelles)
		end
		majEchelles()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(suivreCamera)
	suivreCamera()
end
