--!strict
-- Manette · MODULE CLIENT (console Xbox / PlayStation, PC avec manette)
-- Où : StarterPlayer > StarterPlayerScripts > Jeu
-- Aide commune aux fenêtres pour qu'elles se jouent à la manette :
--  • Manette.active() : la dernière entrée vient d'une manette.
--  • Manette.ouverte(cle, racine, fermer) : une fenêtre s'ouvre. Manette active → son premier bouton est sélectionné
--    (le joueur navigue au stick / à la croix, A valide). B ferme la dernière fenêtre ouverte.
--    sansSelection : petite fenêtre qui s'ouvre en pleine partie (fragment de carte…) ; B la ferme mais on ne sélectionne
--    rien, sinon le stick déplacerait la sélection au lieu du personnage.
--  • Manette.fermee(cle) : la fenêtre se ferme, sa sélection est rendue.
-- Une fenêtre qui choisit déjà son bouton (SelectedObject dans la racine) garde son choix.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Manette = {}

type Entree = {cle: string, racine: Instance, fermer: () -> (), sansSelection: boolean?}
local pile: {Entree} = {}

function Manette.active(): boolean
	local t = UserInputService:GetLastInputType()
	return string.sub(t.Name, 1, 7) == "Gamepad"
end

-- Le bouton est-il vraiment à l'écran (lui, ses parents et son ScreenGui) ?
local function visible(o: GuiObject): boolean
	if o.AbsoluteSize.X <= 0 or o.AbsoluteSize.Y <= 0 then
		return false
	end
	local p: Instance? = o
	while p do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		elseif p:IsA("LayerCollector") then
			return p.Enabled
		end
		p = p.Parent
	end
	return false
end

-- Premier bouton sélectionnable de la racine, en lisant de haut en bas puis de gauche à droite.
-- Le bouton de fermeture passe en dernier : B ferme déjà.
function Manette.premierBouton(racine: Instance): GuiObject?
	local meilleur: GuiObject? = nil
	local score = math.huge
	local liste = racine:GetDescendants()
	table.insert(liste, racine)
	for _, d in liste do
		if d:IsA("GuiButton") and d.Selectable and d.Active ~= false and visible(d) then
			local p = d.AbsolutePosition
			local s = math.floor(p.Y / 24) * 100000 + p.X
			if d.Name == "Fermer" then
				s += 1e9
			end
			if s < score then
				meilleur, score = d, s
			end
		end
	end
	return meilleur
end

local function selectionDans(racine: Instance): boolean
	local sel = GuiService.SelectedObject
	return sel ~= nil and (sel == racine or sel:IsDescendantOf(racine)) and visible(sel)
end

-- Sélectionne le premier bouton de la racine (manette active), sauf si la sélection y est déjà.
function Manette.selectionner(racine: Instance, force: boolean?)
	if not (force or Manette.active()) or selectionDans(racine) then
		return
	end
	local b = Manette.premierBouton(racine)
	if b then
		GuiService.SelectedObject = b
	end
end

function Manette.ouverte(cle: string, racine: Instance, fermer: () -> (), sansSelection: boolean?)
	for i = #pile, 1, -1 do
		if pile[i].cle == cle then
			table.remove(pile, i)
		end
	end
	table.insert(pile, {cle = cle, racine = racine, fermer = fermer, sansSelection = sansSelection})
	if sansSelection then
		return
	end
	-- les fenêtres arrivent avec un fondu / un pop : on attend que les boutons aient leur taille
	task.delay(0.12, function()
		local haut = pile[#pile]
		if haut and haut.cle == cle then
			Manette.selectionner(racine)
		end
	end)
end

function Manette.fermee(cle: string)
	for i = #pile, 1, -1 do
		local e = pile[i]
		if e.cle == cle then
			table.remove(pile, i)
			local sel = GuiService.SelectedObject
			if sel and (sel == e.racine or sel:IsDescendantOf(e.racine)) then
				GuiService.SelectedObject = nil
			end
		end
	end
	-- la fenêtre de dessous reprend la main
	local haut = pile[#pile]
	if haut and not haut.sansSelection then
		task.defer(Manette.selectionner, haut.racine)
	end
end

function Manette.ouvertes(): number
	return #pile
end

-- B : ferme la dernière fenêtre ouverte (même si Roblox a déjà traité l'appui pour quitter la sélection)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.ButtonB or UserInputService:GetFocusedTextBox() then
		return
	end
	local haut = pile[#pile]
	if haut then
		haut.fermer()
	end
end)

-- On prend la manette pendant qu'une fenêtre est ouverte : on lui donne tout de suite un bouton
UserInputService.LastInputTypeChanged:Connect(function()
	local haut = pile[#pile]
	if haut and not haut.sansSelection and Manette.active() then
		Manette.selectionner(haut.racine)
	end
end)

return Manette
