-- Usure et amélioration des outils · SCRIPT CLIENT (refonte de l'économie, phase 2b)
-- Serveur : UsureOutils.lua (attributs joueur) et OutilsAtelier.server.lua (invites, RemoteEvent « Outils »).
-- * petite plaque au-dessus de la barre d'outils : état de la pioche et de l'épée (« Pioche 87 % +2 ») ;
-- * avis quand un outil est bientôt cassé (20 %) ou cassé (attribut « AlerteUsure ») et réponses de Liesel / Brom ;
-- * texte des invites « Réparer » / « Améliorer » ajusté au coût pour ce joueur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("Outils", 60)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(r)
			if type(r) == "table" then
				toast(tostring(r.message or ""), r.ok == true)
			end
		end)
	end
end)

-- ===== Invites de Liesel et Brom : coût pour ce joueur =====
local invites: {ProximityPrompt} = {}
local function majInvite(prompt: ProximityPrompt)
	local genre, action = prompt:GetAttribute("Outil"), prompt:GetAttribute("Action")
	local objet = if genre == "Pioche" then "ma pioche" else "mon épée"
	if action == "Reparer" then
		local cout = joueur:GetAttribute("Reparation" .. tostring(genre))
		prompt.ActionText = "Réparer " .. objet
		prompt.ObjectText = if type(cout) == "number" and cout > 0 then UI.milliers(cout) .. " pièces" else "Comme neuve"
		prompt.Enabled = type(cout) == "number" and cout > 0
	else
		local cout = joueur:GetAttribute("Amelioration" .. tostring(genre))
		local n = (joueur:GetAttribute("Niveau" .. tostring(genre)) or 0) + 1
		prompt.ActionText = string.format("Améliorer %s (+%d)", objet, n)
		prompt.ObjectText = if type(cout) == "string" then cout else ""
		prompt.Enabled = type(cout) == "string" and cout ~= ""
	end
end
local function majInvites()
	for _, p in invites do
		if p.Parent then majInvite(p) end
	end
end
for _, a in {"ReparationPioche", "ReparationEpee", "AmeliorationPioche", "AmeliorationEpee", "NiveauPioche", "NiveauEpee"} do
	joueur:GetAttributeChangedSignal(a):Connect(majInvites)
end
task.spawn(function()
	local debut = os.clock()
	while #invites < 4 and os.clock() - debut < 180 do
		table.clear(invites)
		for _, nom in {"InteractionLiesel", "InteractionForge"} do
			local point = workspace:FindFirstChild(nom, true)
			if point then
				for _, p in point:GetChildren() do
					if p:IsA("ProximityPrompt") and p:GetAttribute("Outil") then
						table.insert(invites, p)
					end
				end
			end
		end
		if #invites < 4 then task.wait(2) end
	end
	majInvites()
end)

