--!strict
-- Runes dans le sac · MODULE CLIENT (14/12/2026 ; écran : Sac.client.lua ; règles : Partage › Runes ; serveur : Runes.server.lua)
-- Une seule rune équipée, dans la case « Rune » ; les autres sont des cases de l'onglet « Runes ».
-- Module séparé : Sac.client.lua est tout près de la limite de Luau (200 variables locales par script).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Runes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Runes"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local RunesModeles = require(script.Parent:WaitForChild("RunesModeles"))

export type Etat = {portees: {[string]: number}, reserve: {[string]: number}}

local creer, coin, trait = UI.creer, UI.coin, UI.trait
local DISCRET = Color3.fromRGB(164, 152, 140)
local NIVEAUX = {1, 3, 4, 5, 7} -- niveau de lueur de chaque rareté, sur l'échelle du sac

local SacRunes = {}
SacRunes.etat = nil :: Etat?

-- Rune équipée (« Force_3 »), nil si la case est vide
function SacRunes.portee(): string?
	local e = SacRunes.etat
	for pouvoir, code in (if e then e.portees else {}) :: {[string]: number} do
		return Runes.clePortee(pouvoir, code)
	end
	return nil
end

-- La case se débloque avec la première rune
function SacRunes.debloquee(): boolean
	local e = SacRunes.etat
	return e ~= nil and (next(e.portees) ~= nil or next(e.reserve) ~= nil)
end

function SacRunes.nombre(rune: string): number
	local e = SacRunes.etat
	return if e then e.reserve[rune] or 0 else 0
end

-- Sélection du sac (« R » : rune équipée, « r:Force_3 » : rune rangée) → clé de la rune
function SacRunes.selectionnee(selection: string?): string?
	if selection == "R" then return SacRunes.portee() end
	return if selection and selection:sub(1, 2) == "r:" then selection:sub(3) else nil
end

function SacRunes.rarete(rune: string): (string, Color3, number)
	local _, r = Runes.lire(rune)
	local n = r or 1
	return Runes.RARETES[n].nom, Runes.RARETES[n].couleur, NIVEAUX[n]
end

-- Runes rangées : {clé, nom, exemplaires, ordre}, la plus rare d'abord
function SacRunes.liste(): {{rune: string, nom: string, n: number, ordre: number}}
	local l = {}
	for i, p in Runes.POUVOIRS do
		for rang = 1, #Runes.RARETES do
			for niveau = Runes.NIVEAU_MAX, 1, -1 do
				local rune = Runes.cle(p.id, rang, niveau)
				local n = SacRunes.nombre(rune)
				if n > 0 then table.insert(l, {rune = rune, nom = Runes.NOMS[p.id], n = n, ordre = 4900 - rang * 30 - niveau * 5 + i}) end
			end
		end
	end
	return l
end

-- Image d'une rune posée à la place d'une icône 3D (même cadre)
function SacRunes.dessin(vp: ViewportFrame, rune: string)
	vp.Visible = false
	RunesModeles.icone(vp.Parent :: Instance, rune, {Name = "ImageRune", Entiere = true, AnchorPoint = vp.AnchorPoint, Position = vp.Position, Size = vp.Size, ZIndex = vp.ZIndex})
end

-- ===== Emplacement « Rune » =====
local image: Frame, cadenas: Frame
local affichee: string? = nil

function SacRunes.emplacement(fond: Frame)
	image = creer("Frame", {Name = "Image", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94),
		BackgroundTransparency = 1, Parent = fond})
	cadenas = creer("Frame", {Name = "Cadenas", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = fond})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.28, 0.28),
		BackgroundTransparency = 1, Parent = cadenas}, {coin(0.5), trait(DISCRET, 2.5, 0.5)})
	creer("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.4, 0.3),
		BackgroundColor3 = DISCRET, BackgroundTransparency = 0.45, Parent = cadenas}, {coin(0.25)})
	SacRunes.image = image
end
SacRunes.image = nil :: Frame?

-- Cadenas, « + » ou rune équipée ; renvoie la rune équipée
function SacRunes.majEmplacement(fond: Frame): string?
	local rune, libre = SacRunes.portee(), SacRunes.debloquee()
	cadenas.Visible = not libre
	fond.BackgroundTransparency = if libre then 0.1 else 0.45
	local voulue = rune or (if libre then "vide" else nil)
	if affichee ~= voulue then
		affichee = voulue
		image:ClearAllChildren()
		if rune then
			RunesModeles.icone(image, rune, {Size = UDim2.fromScale(1, 1), Entiere = true})
		elseif libre then
			for k = 0, 1 do
				creer("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.34, 0, 0, 4), Rotation = k * 90,
					BackgroundColor3 = DISCRET, BorderSizePixel = 0, Parent = image}, {coin(0.5)})
			end
		end
	end
	return rune
end

-- ===== Panneau de détail =====
local grande: Frame, effet: TextLabel

function SacRunes.detail(scene: Frame, contenu: Frame)
	grande = creer("Frame", {Name = "Rune", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.8, 0.8),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Visible = false, Parent = scene})
	effet = UI.texte({Font = Enum.Font.GothamBlack, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.06, 0.685), Size = UDim2.fromScale(0.88, 0.125), Visible = false, Parent = contenu}, 24)
end

-- Affiche la rune choisie (nil : rien) ; renvoie nom, bonus en texte, part du bonus maximal, conseil
function SacRunes.majDetail(rune: string?, equipee: boolean): (string, string, number, string)
	grande.Visible, effet.Visible = rune ~= nil, rune ~= nil
	grande:ClearAllChildren()
	local p, r, niveau = Runes.lire(rune)
	if not (rune and p and r) then return "", "", 0, "" end
	RunesModeles.icone(grande, rune, {Size = UDim2.fromScale(1, 1), Detail = true, Entiere = true})
	local valeur = Runes.valeur(p, r, niveau)
	effet.Text = string.format(Runes.EFFETS[p], valeur)
	local fusion = niveau < Runes.NIVEAU_MAX and SacRunes.nombre(rune) + (if equipee then 1 else 0) >= Runes.FUSION
	return Runes.NOMS[p], "+" .. valeur .. " %", valeur / Runes.valeur(p, #Runes.RARETES, Runes.NIVEAU_MAX),
		if fusion then "2 identiques : fusionne-les chez Balthazar" else ""
end

-- Équipe ou retire ; renvoie nil si tout va bien, sinon le message à montrer
function SacRunes.demander(equiper: boolean, rune: string): string?
	local fn = ReplicatedStorage:FindFirstChild("RunesAction")
	if not (fn and fn:IsA("RemoteFunction")) then return "Le sac ne répond pas, réessaie" end
	local ok, rep = pcall(fn.InvokeServer, fn, if equiper then "equiper" else "retirer", if equiper then rune else (Runes.lire(rune)))
	if not ok or type(rep) ~= "table" then return "Le sac ne répond pas, réessaie" end
	if not rep.ok then return tostring(rep.message) end
	SacRunes.etat = {portees = rep.etat.portees, reserve = rep.etat.reserve}
	return nil
end

return SacRunes
