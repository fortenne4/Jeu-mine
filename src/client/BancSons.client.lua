--!strict
-- Banc d'écoute des sons de minage · SCRIPT CLIENT, STUDIO UNIQUEMENT (rien en vrai jeu).
-- Dans la plaine des mobs, à droite de l'arrivée : des dalles au sol. Marcher sur une dalle joue son son.
--  • rangée du fond : les 4 recettes « tycoon » (plusieurs sons superposés) ;
--  • rangées de devant : chaque son seul, avec son nom et son ID, pour comparer couche par couche.
-- Les dalles sont locales (chaque testeur a les siennes). Supprimer ce script quand les sons sont choisis.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

if not RunService:IsStudio() then
	return
end

local joueur = Players.LocalPlayer

-- {id, volume, hauteur (PlaybackSpeed), délai en secondes}
type Couche = {number}
type Dalle = {nom: string, couches: {Couche}, couleur: Color3}

local RECETTES: {Dalle} = {
	{nom = "1. Coup sur la roche", couleur = Color3.fromRGB(170, 160, 146),
		couches = {{9118598279, 0.6, 0.8}, {9117371986, 0.7, 1.1}, {9117841338, 0.5, 1.3}}},
	{nom = "2. Charbon cassé", couleur = Color3.fromRGB(70, 70, 76),
		couches = {{9118587698, 0.7, 1}, {9117841516, 0.6, 0.9}, {9117273906, 0.5, 1.1, 0.08}}},
	{nom = "3. Bronze / Fer cassé", couleur = Color3.fromRGB(255, 154, 60),
		couches = {{9119598174, 0.7, 1}, {1169755927, 0.6, 1.1, 0.05}, {9114595903, 0.4, 1.25, 0.1}}},
	{nom = "4. Or cassé", couleur = Color3.fromRGB(255, 204, 92),
		couches = {{9119598174, 0.7, 1}, {9113728042, 0.6, 1.05, 0.05}, {9119447936, 0.5, 1.1, 0.12}, {9114369623, 0.4, 1.2, 0.2}}},
}

local SEULS: {{number | string}} = {
	{9118598279, "Rock Hit Dirt 14"}, {9117371986, "Pile Rocks 7"}, {9117841338, "Pop Airy 1"},
	{9118587698, "Rock Breaks 3"}, {9117841516, "Pop Airy 2"}, {9117273906, "Pebbles On Wood 5"},
	{9119598174, "Statue Debris 3"}, {1169755927, "Coin Collect"}, {9114595903, "Glass Clinks 9"},
	{9113728042, "Cash Register 1"}, {9119447936, "Wind Chimes 1"}, {9114369623, "Fairy Dust 1"},
	{9118622391, "Rock Impacts 8 (actuel)"}, {9118587701, "Rock Breaks 4 (actuel)"}, {9116652350, "Metal Hits 14 (actuel)"},
}

-- Minerais de valeur (bronze, fer, or) : alternatives pour le moment où le minerai éclate
local VALEUR: {Dalle} = {
	{nom = "V1. Ding cristal", couleur = Color3.fromRGB(140, 214, 255),
		couches = {{9118609567, 0.6, 1}, {9126073001, 0.45, 1, 0.05}}},
	{nom = "V2. Grosse pièce", couleur = Color3.fromRGB(205, 140, 70),
		couches = {{9119598174, 0.6, 1}, {9125509503, 0.6, 1.1, 0.04}}},
	{nom = "V3. Pièces sur bois", couleur = Color3.fromRGB(190, 150, 90),
		couches = {{9118612665, 0.6, 1}, {9113849011, 0.6, 1.05, 0.05}}},
	{nom = "V4. Ka-ching doux", couleur = Color3.fromRGB(255, 204, 92),
		couches = {{9118609567, 0.6, 1}, {9113728049, 0.4, 1.1, 0.06}}},
	{nom = "V5. Scintillement", couleur = Color3.fromRGB(200, 170, 255),
		couches = {{9114604477, 0.5, 1}, {9114369623, 0.45, 1.15, 0.05}, {9126073318, 0.35, 1.2, 0.1}}},
	{nom = "V6. Cloche d'or", couleur = Color3.fromRGB(255, 230, 150),
		couches = {{9118587698, 0.6, 1}, {9119448154, 0.4, 1.1, 0.06}, {9126073026, 0.35, 1, 0.1}}},
	{nom = "V7. Cloche + pièce (en jeu)", couleur = Color3.fromRGB(255, 190, 80),
		couches = {{9118587698, 0.44, 1}, {9119448154, 0.3, 1.1, 0.06}, {9126073026, 0.35, 1, 0.1}, {1169755927, 0.3, 1.2, 0.14}, {9112751536, 0.2, 1, 0.9}}},
}

-- Ramassage : le minerai arrive dans le sac (discret, court, un peu satisfaisant)
local RAMASSAGE: {Dalle} = {
	{nom = "R1. Pop", couleur = Color3.fromRGB(120, 200, 140), couches = {{9117843593, 0.5, 1.3}}},
	{nom = "R2. Bloop", couleur = Color3.fromRGB(110, 190, 220), couches = {{9112751536, 0.4, 1}}},
	{nom = "R3. Petit ding", couleur = Color3.fromRGB(230, 220, 150), couches = {{9126072698, 0.3, 1.2}}},
	{nom = "R4. Pop + ding", couleur = Color3.fromRGB(150, 220, 170), couches = {{9117838079, 0.45, 1.2}, {9126073011, 0.2, 1.3, 0.04}}},
	{nom = "R5. Pièce légère", couleur = Color3.fromRGB(240, 200, 110), couches = {{1169755927, 0.35, 1.2}}},
	{nom = "R6. Petites bulles", couleur = Color3.fromRGB(120, 170, 230), couches = {{9112752570, 0.4, 1}}},
	-- même son de plus en plus aigu selon la rareté (charbon → bronze → fer → or), comme dans les tycoons
	{nom = "R7. Bloop selon rareté", couleur = Color3.fromRGB(180, 140, 255),
		couches = {{9112751536, 0.4, 1}, {9112751536, 0.4, 1.12, 0.35}, {9112751536, 0.4, 1.26, 0.7}, {9112751536, 0.45, 1.5, 1.05}}},
}

local ORIGINE = Vector3.new(5050, 0, 212) -- plaine des mobs (sol à y = 0), à droite de l'arrivée (5000, z 230)

local dossier = Instance.new("Folder")
dossier.Name = "BancSons"
dossier.Parent = workspace

local function jouer(couches: {Couche})
	for _, c in couches do
		task.delay(c[4] or 0, function()
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. c[1]
			s.Volume = c[2]
			s.PlaybackSpeed = c[3]
			s.Parent = SoundService
			SoundService:PlayLocalSound(s)
			task.delay(5, function() s:Destroy() end)
		end)
	end
end

local function texteDessus(p: BasePart, titre: string, sous: string?)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.9, if sous then 0.5 else 0.8)
	t.Position = UDim2.fromScale(0.05, if sous then 0.12 else 0.1)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Text = titre
	t.Parent = g
	if sous then
		local s = t:Clone()
		s.Font = Enum.Font.GothamBold
		s.Size = UDim2.fromScale(0.9, 0.26)
		s.Position = UDim2.fromScale(0.05, 0.64)
		s.TextColor3 = Color3.fromRGB(255, 226, 160)
		s.Text = sous
		s.Parent = g
	end
end

type Zone = {partie: BasePart, couches: {Couche}, couleur: Color3, dessus: boolean}
local zones: {Zone} = {}

local function dalle(centre: Vector3, taille: number, couleur: Color3, couches: {Couche}, titre: string, sous: string?)
	local cadre = Instance.new("Part")
	cadre.Anchored, cadre.CanCollide = true, true
	cadre.Size = Vector3.new(taille + 0.6, 0.3, taille + 0.6)
	cadre.CFrame = CFrame.new(centre + Vector3.new(0, 0.15, 0))
	cadre.Color = Color3.fromRGB(40, 34, 31)
	cadre.Material = Enum.Material.Slate
	cadre.Parent = dossier
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, true
	p.Size = Vector3.new(taille, 0.4, taille)
	-- le haut de la dalle est tourné pour que le texte se lise en arrivant depuis l'arrivée (+Z)
	p.CFrame = CFrame.new(centre + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, math.pi, 0)
	p.Color = couleur:Lerp(Color3.new(0, 0, 0), 0.25)
	p.Material = Enum.Material.SmoothPlastic
	p.Name = titre
	p.Parent = dossier
	texteDessus(p, titre, sous)
	table.insert(zones, {partie = p, couches = couches, couleur = couleur, dessus = false})
end

-- Panneaux en bois, face tournée vers l'arrivée (+Z)
local function panneau(position: Vector3, largeur: number, texte: string)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = Vector3.new(largeur, 6, 0.6)
	p.CFrame = CFrame.new(position)
	p.Color = Color3.fromRGB(64, 40, 25)
	p.Material = Enum.Material.Wood
	p.Parent = dossier
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.LightInfluence = 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.94, 0.8)
	t.Position = UDim2.fromScale(0.03, 0.1)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 204, 92)
	t.Text = texte
	t.Parent = g
end
panneau(ORIGINE + Vector3.new(14, 4, -6), 30, "BANC D'ÉCOUTE DES SONS\nMarche sur une dalle pour l'écouter")
panneau(ORIGINE + Vector3.new(71, 4, -6), 52, "MINERAIS DE VALEUR (éclat)  ·  RAMASSAGE (au sac)")

-- Minerais de valeur : rangée du fond, à droite des recettes
for i, r in VALEUR do
	dalle(ORIGINE + Vector3.new(47 + (i - 1) * 9.5, 0, 0), 8, r.couleur, r.couches, r.nom, "minerai de valeur")
end
-- Ramassage : rangée de devant, sous les minerais de valeur
for i, r in RAMASSAGE do
	dalle(ORIGINE + Vector3.new(46 + (i - 1) * 8, 0, 12), 6.5, r.couleur, r.couches, r.nom, "ramassage")
end

-- Rangée « en jeu » (derrière) : les sons utilisés par le jeu (Partage › SonsMinage). Chaque couche joue une série de
-- 6 coups qui montent (comme en minant sans s'arrêter) ; à droite, les coups sur minerai, le trop dur, l'éclat, le grondement.
do
	local SonsMinage = require(game:GetService("ReplicatedStorage"):WaitForChild("Partage"):WaitForChild("SonsMinage"))
	local function serie(couches: {Couche}): {Couche}
		local r = {}
		for k = 0, 5 do
			local h = 1 + math.min(SonsMinage.MONTEE_MAX, k * SonsMinage.MONTEE_SERIE)
			for _, c in couches do
				table.insert(r, {c[1], c[2], c[3] * h, (c[4] or 0) + k * 0.45})
			end
		end
		return r
	end
	local Couches = require(game:GetService("ReplicatedStorage"):WaitForChild("Partage"):WaitForChild("CouchesMine"))
	panneau(ORIGINE + Vector3.new(60, 4, -22), 60, "EN JEU : CASSE DE ROCHE PAR COUCHE (série de 6 coups)  ·  MINERAIS")
	for i, c in SonsMinage.COUCHES do
		local def = Couches.LISTE[i]
		dalle(ORIGINE + Vector3.new((i - 1) * 9.5, 0, -14), 8, if def then def.couleur else Color3.fromRGB(150, 140, 130),
			serie(c.couches), i .. ". " .. c.nom, "couche (en jeu)")
	end
	local AUTRES = {
		{"Coup minerai métal", SonsMinage.COUP_METAL, Color3.fromRGB(200, 200, 215)},
		{"Coup minerai pierre", SonsMinage.COUP_PIERRE, Color3.fromRGB(150, 140, 130)},
		{"Trop dur", SonsMinage.TROP_DUR, Color3.fromRGB(200, 60, 50)},
		{"Minerai cassé", SonsMinage.ECLAT_MINERAI, Color3.fromRGB(255, 200, 90)},
		{"Gros coup", SonsMinage.GRONDEMENT, Color3.fromRGB(120, 90, 70)},
	}
	for i, a in AUTRES do
		dalle(ORIGINE + Vector3.new((8 + i - 1) * 9.5, 0, -14), 8, a[3], a[2], a[1], "en jeu")
	end
end

-- Rangée du fond : les 4 recettes (grandes dalles)
for i, r in RECETTES do
	dalle(ORIGINE + Vector3.new((i - 1) * 9.5, 0, 0), 8, r.couleur, r.couches, r.nom, "recette")
end
-- Rangées de devant : chaque son seul (petites dalles, 5 par rangée)
for i, s in SEULS do
	local col, rang = (i - 1) % 5, math.floor((i - 1) / 5)
	local id = s[1] :: number
	dalle(ORIGINE + Vector3.new(col * 7, 0, 11 + rang * 7), 5.5, Color3.fromRGB(70, 110, 150),
		{{id, 0.7, 1}}, s[2] :: string, tostring(id))
end

-- ================= Propositions du 02/12 : boss, forge, minage (rangées derrière la rangée « en jeu ») =================
-- Pro Sound Effects uniquement (bibliothèque offerte par Roblox : marche chez tous les collaborateurs).
do
	-- série de coups pour la forge (marteau régulier) et le minage (coups enchaînés, hauteur qui varie un peu)
	local function repete(couches: {Couche}, n: number, ecart: number, hauteurs: {number}?): {Couche}
		local r = {}
		for k = 0, n - 1 do
			local h = if hauteurs then hauteurs[k % #hauteurs + 1] else 1
			for _, c in couches do
				table.insert(r, {c[1], c[2], c[3] * h, (c[4] or 0) + k * ecart})
			end
		end
		return r
	end
	local VARIE = {1, 0.94, 1.05, 0.97, 1.08, 0.92}

	local GROUPES: {{titre: string, sous: string, dalles: {Dalle}}} = {
		{titre = "ANNONCE DU BOSS (la carte arrive en haut de l'écran)", sous = "annonce boss", dalles = {
			{nom = "A1. Cloche d'alarme", couleur = Color3.fromRGB(220, 180, 90), couches = {{9113804436, 0.5, 0.9}}},
			{nom = "A2. Cor grave", couleur = Color3.fromRGB(200, 90, 60), couches = {{9125544480, 0.5, 1}}},
			{nom = "A3. Boum lointain", couleur = Color3.fromRGB(110, 90, 140), couches = {{9125484367, 0.6, 1}}},
			{nom = "A4. Coup tonal", couleur = Color3.fromRGB(90, 140, 200), couches = {{9120113574, 0.6, 1}}},
			{nom = "A5. Cloche + boum", couleur = Color3.fromRGB(230, 150, 80),
				couches = {{9113804573, 0.45, 0.95}, {9125484743, 0.45, 1, 0.02}}},
			{nom = "A6. Cor + coup tonal", couleur = Color3.fromRGB(190, 70, 70),
				couches = {{9125544481, 0.45, 1}, {9120113588, 0.5, 1, 0.05}}},
			{nom = "A7. Éclat magique", couleur = Color3.fromRGB(170, 110, 230), couches = {{9116384799, 0.5, 0.9}}},
		}},
		{titre = "APPARITION DU BOSS (entrée dans l'arène)", sous = "apparition boss", dalles = {
			{nom = "B1. Explosion + rugissement", couleur = Color3.fromRGB(220, 90, 40),
				couches = {{9117876774, 0.5, 0.9}, {9113987603, 0.6, 0.85, 0.3}}},
			{nom = "B2. Boum + éboulement", couleur = Color3.fromRGB(140, 120, 100),
				couches = {{9125484700, 0.7, 1}, {9125869797, 0.6, 0.9, 0.1}, {9125885005, 0.4, 1, 0.3}}},
			{nom = "B3. Souffle + impact", couleur = Color3.fromRGB(90, 120, 170),
				couches = {{9120734333, 0.7, 0.9}, {9125484367, 0.5, 1, 0.05}}},
			{nom = "B4. Rugissement géant", couleur = Color3.fromRGB(150, 60, 50), couches = {{9113980319, 0.7, 0.8}}},
			{nom = "B5. Cor puis explosion", couleur = Color3.fromRGB(200, 70, 50),
				couches = {{9125544480, 0.5, 0.9}, {9117876720, 0.5, 0.9, 0.6}}},
			{nom = "B6. Sol qui tremble + cri", couleur = Color3.fromRGB(120, 100, 80),
				couches = {{9114664564, 0.7, 0.7}, {9119050286, 0.6, 0.9, 0.05}, {9113980680, 0.5, 0.85, 0.4}}},
		}},
		{titre = "FORGE : COUPS D'ENCLUME SEULS (même famille)", sous = "enclume", dalles = {
			{nom = "F1. Enclume claire", couleur = Color3.fromRGB(200, 200, 215), couches = {{9113133597, 0.55, 1}}},
			{nom = "F2. Enclume sourde", couleur = Color3.fromRGB(150, 150, 165), couches = {{9125362690, 0.55, 1}}},
			{nom = "F3. Marteau forgeron 1", couleur = Color3.fromRGB(180, 140, 100), couches = {{9113445305, 0.55, 1}}},
			{nom = "F4. Marteau forgeron 13", couleur = Color3.fromRGB(170, 130, 90), couches = {{9113447191, 0.55, 1}}},
			{nom = "F5. Marteau forgeron 16", couleur = Color3.fromRGB(160, 120, 80), couches = {{9113447467, 0.55, 1}}},
			{nom = "F6. Enclume dehors", couleur = Color3.fromRGB(140, 150, 170), couches = {{9113131247, 0.55, 1}}},
			{nom = "F7. Tintement qui rebondit", couleur = Color3.fromRGB(210, 210, 230), couches = {{9113132724, 0.5, 1}}},
			{nom = "F8. Enclume qui sonne", couleur = Color3.fromRGB(230, 220, 200), couches = {{9125361455, 0.55, 1}}},
		}},
		{titre = "FORGE : SÉRIES PAR PIÈCE (3 coups + finition)", sous = "forge", dalles = {
			{nom = "Épée", couleur = Color3.fromRGB(200, 210, 230),
				couches = (function()
					local r = repete({{9113133597, 0.5, 1.05}}, 3, 0.45, {1, 1.04, 1.08})
					table.insert(r, {9119076604, 0.4, 1, 1.45}) -- « shing » de la lame finie
					return r
				end)()},
			{nom = "Casque", couleur = Color3.fromRGB(170, 170, 185),
				couches = repete({{9125362690, 0.55, 0.95}}, 3, 0.45, {1, 0.97, 1.02})},
			{nom = "Plastron", couleur = Color3.fromRGB(150, 120, 90),
				couches = repete({{9113447191, 0.55, 0.85}, {9113131247, 0.25, 0.8, 0.02}}, 3, 0.5, {1, 0.96, 1})},
			{nom = "Jambières", couleur = Color3.fromRGB(140, 110, 85),
				couches = repete({{9113445305, 0.55, 0.92}}, 3, 0.45, {1, 1.03, 0.97})},
			{nom = "Trempe (eau)", couleur = Color3.fromRGB(110, 170, 210),
				couches = {{9114542880, 0.5, 1}, {9113040409, 0.3, 1.1, 0.05}}},
			{nom = "Coup + trempe", couleur = Color3.fromRGB(150, 180, 200),
				couches = {{9125361455, 0.55, 1}, {9114542880, 0.45, 1, 0.5}}},
		}},
		{titre = "MINAGE DE LA ROCHE (série de 6 coups, discret)", sous = "minage roche", dalles = {
			{nom = "M1. Gravillons", couleur = Color3.fromRGB(150, 140, 125),
				couches = repete({{9114105633, 0.3, 1.3}}, 6, 0.35, VARIE)},
			{nom = "M2. Roche sourde", couleur = Color3.fromRGB(120, 115, 110),
				couches = repete({{9118616114, 0.35, 1.2}}, 6, 0.35, VARIE)},
			{nom = "M3. Pioche dans la terre", couleur = Color3.fromRGB(130, 100, 75),
				couches = repete({{9114084060, 0.3, 1.2}}, 6, 0.35, VARIE)},
			{nom = "M4. Pioche qui tinte", couleur = Color3.fromRGB(160, 160, 170),
				couches = repete({{9114084736, 0.25, 1.1}}, 6, 0.35, VARIE)},
			{nom = "M5. Caillou sec", couleur = Color3.fromRGB(170, 165, 155),
				couches = repete({{9118612665, 0.25, 1.4}}, 6, 0.35, VARIE)},
			{nom = "M6. Schiste", couleur = Color3.fromRGB(100, 100, 110),
				couches = repete({{9119041915, 0.3, 1.3}}, 6, 0.35, VARIE)},
			{nom = "M7. Sourd + cailloux", couleur = Color3.fromRGB(135, 125, 115),
				couches = repete({{9118616398, 0.3, 1.2}, {9117371791, 0.12, 1.4, 0.02}}, 6, 0.35, VARIE)},
			{nom = "M8. Terre tapée", couleur = Color3.fromRGB(140, 110, 80),
				couches = repete({{9118597103, 0.3, 1.3}}, 6, 0.35, VARIE)},
		}},
		-- Propositions du 16/12 pour Balthazar (CinematiqueRunes : aujourd'hui le son « metal » de l'interface, qui déplaît)
		{titre = "BALTHAZAR : LES 3 CLOCHES POSÉES SUR LES RUNES", sous = "cloche posée", dalles = {
			{nom = "C1. Bois sourd", couleur = Color3.fromRGB(120, 84, 54), couches = repete({{9117273906, 0.5, 0.7}}, 3, 0.45)},
			{nom = "C2. Souffle + bois", couleur = Color3.fromRGB(150, 110, 70),
				couches = repete({{9120972444, 0.25, 1.2}, {9117273906, 0.45, 0.75, 0.22}}, 3, 0.45)},
			{nom = "C3. Pop doux", couleur = Color3.fromRGB(200, 170, 220), couches = repete({{9117841338, 0.4, 0.8}}, 3, 0.45)},
			{nom = "C4. Céramique", couleur = Color3.fromRGB(210, 190, 160), couches = repete({{9114595903, 0.35, 0.6}}, 3, 0.45)},
			{nom = "C5. Pierre posée", couleur = Color3.fromRGB(130, 125, 120), couches = repete({{9118598279, 0.4, 1.2}}, 3, 0.45)},
		}},
		{titre = "BALTHAZAR : LES 2 AUTRES RUNES MONTRÉES", sous = "runes montrées", dalles = {
			{nom = "R1. Scintillement magique", couleur = Color3.fromRGB(150, 90, 220), couches = repete({{9125635430, 0.35, 1}}, 2, 0.6)},
			{nom = "R2. Ding cristal", couleur = Color3.fromRGB(120, 200, 255), couches = repete({{9126073026, 0.3, 1}}, 2, 0.6)},
			{nom = "R3. Poussière de fée", couleur = Color3.fromRGB(255, 160, 220), couches = repete({{9114369623, 0.35, 1}}, 2, 0.6)},
			{nom = "R4. Carillon", couleur = Color3.fromRGB(255, 220, 120), couches = repete({{9119447936, 0.3, 1.1}}, 2, 0.6)},
			{nom = "R5. Pop + étincelle", couleur = Color3.fromRGB(180, 140, 255),
				couches = repete({{9117841338, 0.35, 1}, {9126073001, 0.2, 1.2, 0.05}}, 2, 0.6)},
		}},
	}
	for g, groupe in GROUPES do
		local z = -36 - (g - 1) * 14
		panneau(ORIGINE + Vector3.new(#groupe.dalles * 4.75 - 4.75, 4, z - 6), math.max(40, #groupe.dalles * 9.5), groupe.titre)
		for i, d in groupe.dalles do
			dalle(ORIGINE + Vector3.new((i - 1) * 9.5, 0, z), 8, d.couleur, d.couches, d.nom, groupe.sous)
		end
	end
end

-- ================= Panneau cliquable « Sons de Balthazar » (16/12, Studio uniquement) =================
-- Un bouton par proposition : un clic joue le son tel qu'il sonnerait dans la scène des runes.
do
	local PROPOSITIONS = {
		{"CLOCHES POSÉES SUR LES RUNES", 3, 0.45, {
			{"C1. Bois sourd", {{9117273906, 0.5, 0.7}}},
			{"C2. Souffle + bois", {{9120972444, 0.25, 1.2}, {9117273906, 0.45, 0.75, 0.22}}},
			{"C3. Pop doux", {{9117841338, 0.4, 0.8}}},
			{"C4. Céramique", {{9114595903, 0.35, 0.6}}},
			{"C5. Pierre posée", {{9118598279, 0.4, 1.2}}},
		}},
		{"LES 2 AUTRES RUNES MONTRÉES", 2, 0.6, {
			{"R1. Scintillement magique", {{9125635430, 0.35, 1}}},
			{"R2. Ding cristal", {{9126073026, 0.3, 1}}},
			{"R3. Poussière de fée", {{9114369623, 0.35, 1}}},
			{"R4. Carillon", {{9119447936, 0.3, 1.1}}},
			{"R5. Pop + étincelle", {{9117841338, 0.35, 1}, {9126073001, 0.2, 1.2, 0.05}}},
		}},
	}
	local gui = Instance.new("ScreenGui")
	gui.Name = "SonsBalthazar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- outil Studio sous les fenêtres du jeu
	gui.Parent = joueur:WaitForChild("PlayerGui")
	local ouvrir = Instance.new("TextButton")
	ouvrir.Text = "🔊 Sons Balthazar"
	ouvrir.Font = Enum.Font.GothamBlack
	ouvrir.TextSize = 16
	ouvrir.TextColor3 = Color3.new(1, 1, 1)
	ouvrir.BackgroundColor3 = Color3.fromRGB(110, 50, 160)
	ouvrir.Size = UDim2.fromOffset(170, 28)
	ouvrir.AnchorPoint = Vector2.new(0.5, 0)
	ouvrir.Position = UDim2.new(0.8, 0, 0, 1)
	ouvrir.Parent = gui
	Instance.new("UICorner").Parent = ouvrir
	local cadre = Instance.new("Frame")
	cadre.BackgroundColor3 = Color3.fromRGB(30, 20, 14)
	cadre.BackgroundTransparency = 0.05
	cadre.AnchorPoint = Vector2.new(0.5, 0)
	cadre.Position = UDim2.new(0.5, 0, 0, 44)
	cadre.Size = UDim2.fromOffset(250, 0)
	cadre.AutomaticSize = Enum.AutomaticSize.Y
	cadre.Visible = false
	cadre.Parent = gui
	Instance.new("UICorner").Parent = cadre
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = cadre
	local liste = Instance.new("UIListLayout")
	liste.Padding = UDim.new(0, 5)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = cadre
	local ordre = 0
	for _, groupe in PROPOSITIONS do
		ordre += 1
		local titre = Instance.new("TextLabel")
		titre.Text = groupe[1]
		titre.Font = Enum.Font.GothamBlack
		titre.TextSize = 13
		titre.TextColor3 = Color3.fromRGB(255, 204, 92)
		titre.BackgroundTransparency = 1
		titre.Size = UDim2.new(1, 0, 0, 20)
		titre.LayoutOrder = ordre
		titre.Parent = cadre
		for _, p in groupe[4] do
			ordre += 1
			local b = Instance.new("TextButton")
			b.Text = "▶  " .. p[1]
			b.Font = Enum.Font.GothamBold
			b.TextSize = 15
			b.TextXAlignment = Enum.TextXAlignment.Left
			b.TextColor3 = Color3.new(1, 1, 1)
			b.BackgroundColor3 = Color3.fromRGB(70, 46, 32)
			b.Size = UDim2.new(1, 0, 0, 30)
			b.LayoutOrder = ordre
			b.Parent = cadre
			Instance.new("UICorner").Parent = b
			local couches = {}
			for k = 0, groupe[2] - 1 do
				for _, c in p[2] do
					table.insert(couches, {c[1], c[2], c[3], (c[4] or 0) + k * groupe[3]})
				end
			end
			b.Activated:Connect(function()
				jouer(couches)
			end)
		end
	end
	ouvrir.Activated:Connect(function()
		cadre.Visible = not cadre.Visible
	end)
end

-- Marcher sur une dalle : on joue son son une fois, puis il faut en sortir pour la rejouer
RunService.Heartbeat:Connect(function()
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not racine or not racine:IsA("BasePart") then return end
	local pos = racine.Position
	for _, z in zones do
		local local_ = z.partie.CFrame:PointToObjectSpace(pos)
		local demi = z.partie.Size / 2
		local dessus = math.abs(local_.X) <= demi.X and math.abs(local_.Z) <= demi.Z and local_.Y > 0 and local_.Y < 6
		if dessus and not z.dessus then
			jouer(z.couches)
			z.partie.Color = z.couleur:Lerp(Color3.new(1, 1, 1), 0.4)
			z.partie.Material = Enum.Material.Neon
			TweenService:Create(z.partie, TweenInfo.new(0.6), {Color = z.couleur:Lerp(Color3.new(0, 0, 0), 0.25)}):Play()
			task.delay(0.6, function() z.partie.Material = Enum.Material.SmoothPlastic end)
		end
		z.dessus = dessus
	end
end)
