--!strict
-- Style « Gloire des mineurs » · MODULE CLIENT (30/11).
-- Habillage commun du HUD : bois sombre, cadre doré biseauté, médaillons cerclés d'or, petits cristaux, gemmes rouges.
-- Ne change jamais la taille ni la place d'un élément : on ne fait qu'habiller ce qui existe (RailHUD, HUD des PV, sac,
-- suivi de la Guilde, barre d'objets, bandeau des couches…).
--
-- StyleGloire.biseau(parent, rotation?)        → UIGradient « or » (clair en haut, bronze en bas) sur un fond ou un UIStroke
-- StyleGloire.cadreOr(parent, epaisseur)       → UIStroke doré biseauté (contour)
-- StyleGloire.fondOr(parent, rotation?)        → fond doré biseauté (BackgroundColor3 blanc + dégradé)
-- StyleGloire.cristal(parent, position, taille, couleur?) → petit losange de cristal
-- StyleGloire.bois(parent)                     → dégradé de bois sombre (clair en haut) sur un fond teinté

local StyleGloire = {}

StyleGloire.OR_CLAIR = Color3.fromRGB(255, 226, 140)
StyleGloire.OR_MOYEN = Color3.fromRGB(214, 158, 58)
StyleGloire.OR_SOMBRE = Color3.fromRGB(110, 68, 20)
StyleGloire.TITRE = Color3.fromRGB(255, 214, 120)
StyleGloire.SOUS_TITRE = Color3.fromRGB(236, 222, 196)
StyleGloire.CRISTAL = Color3.fromRGB(120, 205, 255)
StyleGloire.CRISTAL_VIOLET = Color3.fromRGB(190, 120, 255)
StyleGloire.BOIS_SOMBRE = Color3.fromRGB(30, 18, 10)
StyleGloire.BOIS = Color3.fromRGB(74, 46, 26)
StyleGloire.ENCRE = Color3.fromRGB(18, 10, 6)

local function nouveau(classe: string, props: {[string]: any}): any
	local o = Instance.new(classe)
	for k, v in props do
		if k ~= "Parent" then (o :: any)[k] = v end
	end
	o.Parent = props.Parent
	return o
end

function StyleGloire.biseau(parent: Instance, rotation: number?): UIGradient
	return nouveau("UIGradient", {Rotation = rotation or 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, StyleGloire.OR_CLAIR), ColorSequenceKeypoint.new(0.45, StyleGloire.OR_MOYEN),
		ColorSequenceKeypoint.new(1, StyleGloire.OR_SOMBRE),
	}), Parent = parent})
end

function StyleGloire.cadreOr(parent: Instance, epaisseur: number): UIStroke
	local s = nouveau("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = epaisseur, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent})
	StyleGloire.biseau(s)
	return s
end

function StyleGloire.fondOr(parent: GuiObject, rotation: number?): UIGradient
	parent.BackgroundColor3 = Color3.new(1, 1, 1)
	return StyleGloire.biseau(parent, rotation)
end

function StyleGloire.bois(parent: Instance): UIGradient
	return nouveau("UIGradient", {Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 210, 190)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 130, 112)), ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 76, 66))}),
		Parent = parent})
end

function StyleGloire.cristal(parent: Instance, position: UDim2, taille: number, couleur: Color3?): Frame
	local c = nouveau("Frame", {Name = "Cristal", AnchorPoint = Vector2.new(0.5, 0.5), Position = position,
		Size = UDim2.fromOffset(taille, taille), Rotation = 45, BackgroundColor3 = couleur or StyleGloire.CRISTAL, ZIndex = 9, Parent = parent})
	nouveau("UIStroke", {Color = Color3.fromRGB(20, 40, 70), Thickness = 1, Parent = c})
	nouveau("UIGradient", {Rotation = 135, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170)), Parent = c})
	return c
end

return StyleGloire
