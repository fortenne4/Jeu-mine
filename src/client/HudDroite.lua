--!strict
-- Réserve un créneau pour les offres et l'annonce du boss parmi les éléments du HUD droit.
local HudDroite = {}
local ECART = 12

type Rectangle = {gauche: number, haut: number, droite: number, bas: number}

function HudDroite.obstacles(gui: ScreenGui, avecOffres: boolean): {Rectangle}
	local rectangles: {Rectangle} = {}
	local pg = gui.Parent
	if not pg then return rectangles end
	local origine = gui.AbsolutePosition
	local function ajouter(o: Instance?)
		if not o or not o:IsA("GuiObject") or o.AbsoluteSize.Y <= 0 then return end
		local sg = o:FindFirstAncestorOfClass("ScreenGui")
		if not sg or not sg.Enabled then return end
		local parent: Instance? = o
		while parent and parent ~= sg do
			if parent:IsA("GuiObject") and not parent.Visible then return end
			parent = parent.Parent
		end
		local pos, taille = o.AbsolutePosition - origine, o.AbsoluteSize
		local rect = {gauche = pos.X, haut = pos.Y, droite = pos.X + taille.X, bas = pos.Y + taille.Y}
		-- Les cristaux du suivi et le chrono des bonus peuvent dépasser de leur cadre.
		local function agrandir(cadre: GuiObject)
			for _, enfant in cadre:GetChildren() do
				if enfant:IsA("GuiObject") and enfant.Visible then
					local p, s = enfant.AbsolutePosition - origine, enfant.AbsoluteSize
					rect.gauche, rect.haut = math.min(rect.gauche, p.X), math.min(rect.haut, p.Y)
					rect.droite, rect.bas = math.max(rect.droite, p.X + s.X), math.max(rect.bas, p.Y + s.Y)
					agrandir(enfant)
				end
			end
		end
		agrandir(o)
		table.insert(rectangles, rect)
	end
	local function element(interface: string, nom: string): Instance?
		local ecran = pg:FindFirstChild(interface)
		return ecran and ecran:FindFirstChild(nom)
	end
	ajouter(element("Parametres", "Bouton"))
	ajouter(element("SuiviQuetes", "Panneau"))
	ajouter(element("ReliquesMagmaHUD", "Compteur"))
	local remonter = pg:FindFirstChild("RemonterMine")
	ajouter(remonter and remonter:FindFirstChildOfClass("TextButton"))
	local bonus = element("BonusActifs", "Pile")
	if bonus then
		for _, medaillon in bonus:GetChildren() do ajouter(medaillon) end
	end
	if avecOffres then ajouter(element("OffresCollectives", "Occasions")) end
	return rectangles
end

function HudDroite.creneau(obstacles: {Rectangle}, droite: number, taille: Vector2, voulu: number, haut: number, bas: number): number?
	local dernier = bas - taille.Y
	if dernier < haut or droite - taille.X < 8 then return nil end
	voulu = math.clamp(voulu, haut, dernier)
	local coupe: {Rectangle} = {}
	local candidats = {voulu, haut, dernier}
	for _, o in obstacles do
		if droite + ECART > o.gauche and droite - taille.X < o.droite + ECART then
			table.insert(coupe, o)
			table.insert(candidats, o.haut - ECART - taille.Y)
			table.insert(candidats, o.bas + ECART)
		end
	end
	local meilleur: number? = nil
	for _, y in candidats do
		if y < haut or y > dernier or (meilleur and math.abs(y - voulu) >= math.abs(meilleur - voulu)) then continue end
		local occupe = false
		for _, o in coupe do
			if y < o.bas + ECART and y + taille.Y > o.haut - ECART then
				occupe = true
				break
			end
		end
		if not occupe then meilleur = y end
	end
	return meilleur
end

function HudDroite.colonneVoisine(obstacles: {Rectangle}, droite: number): number
	for _, o in obstacles do droite = math.min(droite, o.gauche - ECART) end
	return droite
end

return HudDroite
