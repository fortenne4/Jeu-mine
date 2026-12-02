-- Usure et amélioration des outils · SCRIPT CLIENT (refonte de l'économie, phase 2b)
-- Serveur : UsureOutils.lua (attributs joueur) et OutilsAtelier.server.lua (RemoteEvent « Outils »).
-- * petite plaque au-dessus de la barre d'outils : état de la pioche et de l'épée (« Pioche 87 % +2 ») ;
-- * avis quand un outil est bientôt cassé (20 %) ou cassé (attribut « AlerteUsure »).
-- Réparer / améliorer : choix du dialogue de Liesel et Brom (DialoguePNJ.lua), qui affiche aussi leur réponse (02/12).

local Players = game:GetService("Players")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "OutilsEtat"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local plaque = Instance.new("TextLabel")
plaque.Name = "Usure"
plaque.AnchorPoint = Vector2.new(0.5, 1)
plaque.Position = UDim2.new(0.5, 0, 1, -112)
plaque.Size = UDim2.fromOffset(320, 22)
plaque.BackgroundColor3 = Color3.fromRGB(24, 18, 14)
plaque.BackgroundTransparency = 0.35
plaque.Font = Enum.Font.GothamBold
plaque.TextSize = 14
plaque.TextColor3 = Color3.fromRGB(240, 226, 200)
plaque.RichText = true
plaque.Text = ""
plaque.Parent = gui
local coin = Instance.new("UICorner")
coin.CornerRadius = UDim.new(0.5, 0)
coin.Parent = plaque
-- style « Gloire des mineurs » : plaque de bois sombre sertie d'or (taille et place inchangées)
local Gloire = require(script.Parent:WaitForChild("StyleGloire"))
plaque.BackgroundColor3 = Gloire.BOIS_SOMBRE
plaque.BackgroundTransparency = 0.12
Gloire.cadreOr(plaque, 1.5)

local function morceau(genre: string, nom: string): string?
	local u = joueur:GetAttribute("Usure" .. genre)
	if type(u) ~= "number" then return nil end
	local n = joueur:GetAttribute("Niveau" .. genre) or 0
	local couleur = if u <= 0 then "#ff5a46" elseif u <= 20 then "#ffa04a" else "#f0e2c8"
	local etat = if u <= 0 then "CASSÉE" else string.format("%d %%", u)
	return string.format('%s <font color="%s">%s</font>%s', nom, couleur, etat, if n > 0 then string.format(' <font color="#ffd25a">+%d</font>', n) else "")
end

local function majPlaque()
	local liste = {}
	for _, e in {{"Pioche", "Pioche"}, {"Epee", "Épée"}} do
		local m = morceau(e[1], e[2])
		if m then table.insert(liste, m) end
	end
	plaque.Text = table.concat(liste, "    ·    ")
	plaque.Visible = #liste > 0
end
for _, a in {"UsurePioche", "NiveauPioche", "UsureEpee", "NiveauEpee"} do
	joueur:GetAttributeChangedSignal(a):Connect(majPlaque)
end
majPlaque()

joueur:GetAttributeChangedSignal("AlerteUsure"):Connect(function()
	local a = tostring(joueur:GetAttribute("AlerteUsure") or "")
	local genre, quoi = a:match("^(%a+):(%a+)")
	local nom = if genre == "Pioche" then "Ta pioche" else "Ton épée"
	local chez = if genre == "Pioche" then "Liesel" else "Brom"
	if quoi == "casse" then
		toast(nom .. " est cassée : elle frappe moitié moins fort. Fais-la réparer chez " .. chez .. " !", false)
	elseif quoi == "use" then
		toast(nom .. " est usée (20 %). Pense à la faire réparer chez " .. chez .. ".", false, "info")
	end
end)
