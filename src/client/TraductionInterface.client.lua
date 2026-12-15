--!strict
-- Traduction automatique de l'interface · SCRIPT CLIENT (StarterPlayerScripts › Jeu)
-- Tous les textes du jeu sont écrits en français dans le code. Si le joueur joue en anglais (voir Partage › Langue),
-- ce script remplace chaque texte affiché par sa traduction, au moment où il apparaît ou change :
--   • PlayerGui : TextLabel, TextButton, TextBox (texte d'aide seulement : jamais ce que le joueur tape) ;
--   • monde : panneaux 3D (BillboardGui / SurfaceGui) et invites « E » (ProximityPrompt) ;
--   • chat : messages système (ex. annonces de minerais rares).
-- Le texte français d'origine est gardé : changer de langue dans les Paramètres remet tout en place.
-- Pour garder un texte tel quel (pseudo d'un joueur…) : attribut PasTraduire = true sur l'objet.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Langue = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Langue"))

local joueur = Players.LocalPlayer

-- propriétés de texte à traduire selon la classe
local PROPRIETES: {[string]: {string}} = {
	TextLabel = {"Text"},
	TextButton = {"Text"},
	TextBox = {"PlaceholderText"},
	ProximityPrompt = {"ActionText", "ObjectText"},
}

-- par propriété : objet → texte français d'origine / texte posé par ce script
local originaux: {[string]: {[Instance]: string}} = {}
local poses: {[string]: {[Instance]: string}} = {}
for _, liste in PROPRIETES do
	for _, prop in liste do
		originaux[prop] = setmetatable({}, {__mode = "k"}) :: any
		poses[prop] = setmetatable({}, {__mode = "k"}) :: any
	end
end

local function appliquer(obj: Instance, prop: string)
	local o = obj :: any
	local actuel = o[prop] :: string
	if poses[prop][obj] == actuel then
		return -- c'est notre propre traduction qui vient d'être posée
	end
	originaux[prop][obj] = actuel
	poses[prop][obj] = nil
	if obj:GetAttribute("PasTraduire") then
		return
	end
	local traduit = Langue.t(actuel)
	if traduit ~= actuel then
		poses[prop][obj] = traduit
		o[prop] = traduit
	end
end

local suivis: {[Instance]: boolean} = setmetatable({}, {__mode = "k"}) :: any

-- 16/12 : la traduction automatique de Roblox est coupée partout : sinon elle traduisait au hasard une partie des textes
-- (selon la langue du compte), même chez un joueur qui a choisi le français → fenêtres moitié français, moitié anglais.
-- Ce script reste le seul à traduire.
local function couperAutoRoblox(obj: Instance)
	if obj:IsA("GuiBase2d") then
		(obj :: GuiBase2d).AutoLocalize = false
	elseif obj:IsA("ProximityPrompt") then
		pcall(function()
			(obj :: any).AutoLocalize = false
		end)
	end
end

local function suivre(obj: Instance)
	couperAutoRoblox(obj)
	local liste = PROPRIETES[obj.ClassName]
	if not liste or suivis[obj] then
		return
	end
	suivis[obj] = true
	for _, prop in liste do
		appliquer(obj, prop)
		obj:GetPropertyChangedSignal(prop):Connect(function()
			appliquer(obj, prop)
		end)
	end
end

-- ===== Interface du joueur =====
local playerGui = joueur:WaitForChild("PlayerGui")
playerGui.DescendantAdded:Connect(suivre)
for _, d in playerGui:GetDescendants() do
	suivre(d)
end

-- ===== Monde : panneaux 3D et invites =====
local function dansLeMonde(d: Instance)
	if d:IsA("LayerCollector") then
		couperAutoRoblox(d)
	end
	if PROPRIETES[d.ClassName] and (d:IsA("ProximityPrompt") or d:FindFirstAncestorWhichIsA("LayerCollector")) then
		suivre(d)
	end
end
workspace.DescendantAdded:Connect(dansLeMonde)
task.spawn(function()
	for i, d in workspace:GetDescendants() do
		dansLeMonde(d)
		if i % 4000 == 0 then
			task.wait() -- grande carte : on étale le premier passage
		end
	end
end)

-- ===== Chat : messages système =====
-- (un seul OnIncomingMessage possible : aucun autre script du jeu ne l'utilise)
TextChatService.OnIncomingMessage = function(message: TextChatMessage)
	if message.TextSource ~= nil or Langue.actuelle() == "fr" then
		return nil
	end
	local traduit = Langue.t(message.Text)
	if traduit == message.Text then
		return nil
	end
	local p = Instance.new("TextChatMessageProperties")
	p.Text = traduit
	return p
end

-- ===== Changement de langue (écran Paramètres) =====
Langue.change.Event:Connect(function()
	for obj in table.clone(suivis) do
		if not obj.Parent then
			continue
		end
		local o = obj :: any
		for _, prop in PROPRIETES[obj.ClassName] do
			local origine = originaux[prop][obj]
			if origine then
				-- repart du texte français d'origine (si le jeu ne l'a pas changé entre-temps)
				if poses[prop][obj] == o[prop] or poses[prop][obj] == nil then
					poses[prop][obj] = nil
					if o[prop] ~= origine then
						o[prop] = origine -- déclenche appliquer() qui traduit dans la nouvelle langue
					else
						appliquer(obj, prop)
					end
				end
			end
		end
	end
end)
