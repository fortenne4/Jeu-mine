--!strict
-- Pop-up d'ouverture de coffre / trésor (StarterPlayerScripts › Jeu › PopupCoffre).
-- Un vrai coffre 3D (Parts en ViewportFrame : planches veinées, ferrures usées, poignées, serrure, trésor, traces de sa
-- grotte) tremble et son couvercle bascule, dans la même lumière que la découverte d'un minerai (RevelationMinerai.puits :
-- rai du plafond, poussière, sursaut à l'ouverture). Puis le panneau arrive, habillé comme la boutique (cadre doré, gemmes
-- aux coins, ruban du titre), et les récompenses sortent du coffre une à une en cartes (pièce / minerai 3D) avec un
-- compteur qui monte. Bouton « Récupérer » (souris, tactile, manette A, Entrée, B) + fermeture auto après 6 s.
-- Si un coffre arrive pendant qu'un autre est affiché : il est mis en file et s'affiche juste après.
--   local PopupCoffre = require(script.Parent:WaitForChild("PopupCoffre"))
--   PopupCoffre.afficher({titre = "Coffre de l'Abîme", theme = "Abime",
--       recompenses = {{genre = "pieces", n = 80}, {genre = "minerai", id = "Gold", n = 2}}})
-- Interface construite une seule fois (au premier coffre), puis réutilisée ; seules les cartes sont recréées.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local Icones = require(script.Parent:WaitForChild("IconesObjets"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))
local Style = require(script.Parent:WaitForChild("StyleBoutique"))
local StyleGloire = require(script.Parent:WaitForChild("StyleGloire"))
local IconesCarnet = require(script.Parent:WaitForChild("IconesCarnet"))
local Images = require(script.Parent:WaitForChild("ImagesBoutique"))
local Revelation = require(script.Parent:WaitForChild("RevelationMinerai"))
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Pioches = require(Partage:WaitForChild("Pioches"))
local MineraisModeles = require(Partage:WaitForChild("MineraisModeles"))

local T, creer, coin, trait = UI.T, UI.creer, UI.coin, UI.trait

-- genre = "pieces" | "minerai" (id = minerai) | "epee" (id = modèle ArmesVoxels ; rarete / couleur facultatives)
export type Recompense = {genre: string, n: number?, id: string?, nom: string?, rarete: string?, couleur: Color3?}
export type Options = {titre: string?, theme: string?, sousTitre: string?, recompenses: {Recompense}?}

local PopupCoffre = {}

local DUREE_AUTO = 6 -- secondes avant fermeture automatique (après la dernière carte)
local NOMS_MINERAIS = {Charbon = "Charbon", Bronze = "Bronze", Fer = "Fer", Gold = "Or"}

-- accent / lueur : couleurs de la lumière ; ruban : bandeau du titre
type Theme = {accent: Color3, lueur: Color3, ruban: Color3, sous: string}
local THEMES: {[string]: Theme} = {
	Abime = {accent = Color3.fromRGB(150, 110, 255), lueur = Color3.fromRGB(255, 214, 120), ruban = Color3.fromRGB(104, 62, 200),
		sous = "Remonté des profondeurs de l'Abîme"},
	Sanctuaire = {accent = Color3.fromRGB(80, 230, 255), lueur = Color3.fromRGB(200, 248, 255), ruban = Color3.fromRGB(24, 122, 170),
		sous = "Les gardiens sont vaincus"},
	Fonderie = {accent = Color3.fromRGB(255, 130, 40), lueur = Color3.fromRGB(255, 196, 96), ruban = Color3.fromRGB(196, 74, 22),
		sous = "Le creuset royal a parlé"},
	Maudit = {accent = Color3.fromRGB(230, 90, 210), lueur = Color3.fromRGB(255, 212, 110), ruban = Color3.fromRGB(158, 36, 128),
		sous = "L'Exécuteur maudit est tombé"},
	Abysses = {accent = Color3.fromRGB(60, 220, 230), lueur = Color3.fromRGB(190, 255, 245), ruban = Color3.fromRGB(14, 122, 134),
		sous = "Le Léviathan retourne aux abysses"},
	Astres = {accent = Color3.fromRGB(130, 160, 255), lueur = Color3.fromRGB(255, 236, 170), ruban = Color3.fromRGB(58, 78, 190),
		sous = "Le Gardien des astres s'éteint"},
	Defaut = {accent = T.Or, lueur = Color3.fromRGB(255, 220, 120), ruban = Color3.fromRGB(150, 54, 206), sous = "Trésor découvert !"},
}

local ENCRE = StyleGloire.ENCRE
local BRUN = Color3.fromRGB(64, 38, 20) -- cartes de la boutique
local CREME = Color3.fromRGB(255, 240, 214)
local BLANC = Color3.new(1, 1, 1)

local function tw(o: Instance, info: TweenInfo, props: {[string]: any}): Tween
	local t = TweenService:Create(o, info, props)
	t:Play()
	return t
end
local function ti(d: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, rep: number?, rev: boolean?, delai: number?): TweenInfo
	return TweenInfo.new(d, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false, delai or 0)
end

-- Éclaircit le haut, assombrit le bas (relief des cartes et du cadre)
local function relief(bas: number): UIGradient
	return UI.degrade(BLANC, Color3.fromRGB(bas, bas, bas))
end
-- Texte de la boutique : police ronde, cerné d'encre
local function ecrit(props: {[string]: any}, tailleMax: number, cerne: number): TextLabel
	props.Font = props.Font or Style.TITRE
	local l = UI.texte(props, tailleMax)
	creer("UIStroke", {Thickness = cerne, Color = ENCRE, LineJoinMode = Enum.LineJoinMode.Round, Parent = l})
	return l
end
-- ================= Coffre 3D (Parts dans un ViewportFrame) =================
-- Construit une fois par thème (gabarit), puis cloné à chaque pop-up. Repère : base du coffre en (0,0,0), face avant vers +Z,
-- charnière du couvercle sur l'arête arrière du haut (axe X).
type Theme3D = {bois: Color3, boisMat: Enum.Material, fer: Color3, ferMat: Enum.Material, garn: Color3, garnMat: Enum.Material,
	gemme: Color3, lueur: Color3, piece: Color3, ambiant: Color3, lumiere: Color3}
local THEMES3D: {[string]: Theme3D} = {
	Abime = {bois = Color3.fromRGB(58, 40, 38), boisMat = Enum.Material.WoodPlanks, fer = Color3.fromRGB(42, 40, 48), ferMat = Enum.Material.Metal,
		garn = Color3.fromRGB(238, 180, 64), garnMat = Enum.Material.Foil, gemme = Color3.fromRGB(170, 110, 255), lueur = Color3.fromRGB(255, 150, 60),
		piece = Color3.fromRGB(246, 190, 70), ambiant = Color3.fromRGB(150, 110, 125), lumiere = Color3.fromRGB(255, 196, 150)},
	Sanctuaire = {bois = Color3.fromRGB(206, 188, 152), boisMat = Enum.Material.Wood, fer = Color3.fromRGB(168, 172, 170), ferMat = Enum.Material.Slate,
		garn = Color3.fromRGB(214, 226, 238), garnMat = Enum.Material.Metal, gemme = Color3.fromRGB(80, 230, 255), lueur = Color3.fromRGB(150, 245, 255),
		piece = Color3.fromRGB(240, 210, 120), ambiant = Color3.fromRGB(130, 150, 165), lumiere = Color3.fromRGB(232, 246, 255)},
	Fonderie = {bois = Color3.fromRGB(86, 50, 34), boisMat = Enum.Material.WoodPlanks, fer = Color3.fromRGB(56, 54, 56), ferMat = Enum.Material.CorrodedMetal,
		garn = Color3.fromRGB(206, 114, 62), garnMat = Enum.Material.Metal, gemme = Color3.fromRGB(255, 120, 40), lueur = Color3.fromRGB(255, 162, 60),
		piece = Color3.fromRGB(248, 186, 70), ambiant = Color3.fromRGB(165, 110, 90), lumiere = Color3.fromRGB(255, 208, 165)},
	Maudit = {bois = Color3.fromRGB(44, 30, 42), boisMat = Enum.Material.WoodPlanks, fer = Color3.fromRGB(34, 30, 40), ferMat = Enum.Material.Metal,
		garn = Color3.fromRGB(240, 182, 62), garnMat = Enum.Material.Foil, gemme = Color3.fromRGB(220, 40, 90), lueur = Color3.fromRGB(255, 190, 90),
		piece = Color3.fromRGB(246, 194, 72), ambiant = Color3.fromRGB(150, 105, 130), lumiere = Color3.fromRGB(255, 214, 190)},
	Abysses = {bois = Color3.fromRGB(40, 66, 70), boisMat = Enum.Material.WoodPlanks, fer = Color3.fromRGB(40, 90, 96), ferMat = Enum.Material.CorrodedMetal,
		garn = Color3.fromRGB(176, 152, 98), garnMat = Enum.Material.Metal, gemme = Color3.fromRGB(90, 255, 230), lueur = Color3.fromRGB(120, 255, 235),
		piece = Color3.fromRGB(240, 206, 110), ambiant = Color3.fromRGB(100, 150, 160), lumiere = Color3.fromRGB(200, 250, 255)},
	Astres = {bois = Color3.fromRGB(26, 28, 70), boisMat = Enum.Material.WoodPlanks, fer = Color3.fromRGB(30, 34, 80), ferMat = Enum.Material.Metal,
		garn = Color3.fromRGB(236, 196, 96), garnMat = Enum.Material.Foil, gemme = Color3.fromRGB(170, 120, 255), lueur = Color3.fromRGB(255, 236, 170),
		piece = Color3.fromRGB(246, 200, 90), ambiant = Color3.fromRGB(110, 110, 170), lumiere = Color3.fromRGB(230, 225, 255)},
	Defaut = {bois = Color3.fromRGB(150, 96, 54), boisMat = Enum.Material.WoodPlanks, fer = Color3.fromRGB(70, 64, 60), ferMat = Enum.Material.Metal,
		garn = Color3.fromRGB(240, 182, 62), garnMat = Enum.Material.Foil, gemme = Color3.fromRGB(235, 55, 70), lueur = Color3.fromRGB(255, 214, 110),
		piece = Color3.fromRGB(246, 194, 72), ambiant = Color3.fromRGB(150, 120, 95), lumiere = Color3.fromRGB(255, 232, 195)},
}
local LARG, PROF, HAUT, RAYON, EP = 4, 2.6, 1.9, 1.3, 0.18
local CHARNIERE = CFrame.new(0, HAUT, -PROF / 2)
local SOL3D = -0.26 -- le sol, sous les pieds du coffre
local NOIR = Color3.new(0, 0, 0)
local DIR_LUMIERE = Vector3.new(0.6, -1, -0.8).Unit -- repère caméra : vient d'en haut à gauche

local function bloc(parent: Instance, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material, forme: Enum.PartType?, transp: number?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if forme then
		p.Shape = forme
	end
	p.Size, p.CFrame, p.Color, p.Material, p.Transparency = taille, cf, couleur, mat, transp or 0
	p.Parent = parent
	return p
end
local function rivet(parent: Instance, pos: Vector3, th: Theme3D)
	-- rondelle sombre puis tête bombée : le rivet se détache de la ferrure
	bloc(parent, Vector3.new(0.17, 0.17, 0.05), CFrame.new(pos), th.fer:Lerp(NOIR, 0.45), Enum.Material.Metal)
	bloc(parent, Vector3.new(0.12, 0.12, 0.12), CFrame.new(pos), th.garn:Lerp(BLANC, 0.15), th.garnMat, Enum.PartType.Ball)
end
-- pièce frappée : disque, puis cœur plus clair en léger relief des deux côtés
local function pieceOr(parent: Instance, cf: CFrame, couleur: Color3)
	bloc(parent, Vector3.new(0.08, 0.46, 0.46), cf, couleur:Lerp(NOIR, 0.16), Enum.Material.Metal, Enum.PartType.Cylinder)
	bloc(parent, Vector3.new(0.1, 0.33, 0.33), cf, couleur:Lerp(BLANC, 0.18), Enum.Material.Foil, Enum.PartType.Cylinder)
end
-- gemme taillée : deux blocs croisés (facettes) et une table claire
local function gemme3D(parent: Instance, cf: CFrame, t: number, couleur: Color3)
	bloc(parent, Vector3.new(t, t * 0.8, t), cf, couleur, Enum.Material.Glass)
	bloc(parent, Vector3.new(t, t * 0.8, t), cf * CFrame.Angles(0, math.rad(45), 0), couleur:Lerp(NOIR, 0.18), Enum.Material.Glass)
	bloc(parent, Vector3.new(t * 0.62, t * 0.9, t * 0.62), cf * CFrame.Angles(0, math.rad(22), 0), couleur:Lerp(BLANC, 0.45), Enum.Material.Neon)
end
-- anneau de métal (poignées) : segments posés en cercle dans le plan XY de cf ; de a0 à a1 (degrés)
local function anneau3D(parent: Instance, cf: CFrame, rayon: number, ep: number, a0: number, a1: number, n: number, couleur: Color3, mat: Enum.Material)
	local pas = (a1 - a0) / n
	local long = 2 * rayon * math.sin(math.rad(pas / 2)) + ep * 0.45
	for i = 1, n do
		bloc(parent, Vector3.new(long, ep, ep), cf * CFrame.Angles(0, 0, math.rad(a0 + (i - 0.5) * pas)) * CFrame.new(0, rayon, 0),
			couleur:Lerp(BLANC, (i % 2) * 0.06), mat, Enum.PartType.Cylinder)
	end
end

-- Traces propres à chaque grotte : ce que le coffre a ramassé là où il dormait. m = caisse, cv = couvercle, scene = sol.
local HABILLAGE: {[string]: (Instance, Instance, Instance, Theme3D, Random) -> ()} = {
	-- fond de l'eau : balanes agglutinées, algues qui pendent, vert-de-gris
	Abysses = function(m, cv, _scene, _th, r)
		for _, g in {{-1.72, 0.3}, {1.62, 0.42}, {0.62, 0.24}} do
			for _ = 1, 5 do
				local t = r:NextNumber(0.13, 0.27)
				local p = Vector3.new(g[1] + r:NextNumber(-0.22, 0.22), g[2] + r:NextNumber(-0.16, 0.22), PROF / 2 + 0.06)
				bloc(m, Vector3.new(0.16, t, t), CFrame.new(p) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(186, 184, 166):Lerp(NOIR, r:NextNumber(0, 0.25)),
					Enum.Material.Slate, Enum.PartType.Cylinder)
				bloc(m, Vector3.new(0.18, t * 0.42, t * 0.42), CFrame.new(p) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(44, 46, 44),
					Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			end
		end
		for _, a in {{-1.5, 1.0}, {-0.62, 0.55}, {1.55, 0.8}, {1.86, 1.15}} do
			local y, x = HAUT, a[1]
			for k = 1, math.floor(a[2] / 0.18) do
				y -= 0.18
				x += math.sin(k * 1.4) * 0.045
				bloc(m, Vector3.new(0.13 - k * 0.008, 0.21, 0.035), CFrame.new(x, y, PROF / 2 + 0.13) * CFrame.Angles(0, 0, math.sin(k * 1.4) * 0.3),
					Color3.fromRGB(44, 92, 58):Lerp(Color3.fromRGB(92, 138, 70), (k % 3) / 4), Enum.Material.Grass)
			end
		end
		for _ = 1, 7 do
			bloc(cv, Vector3.new(r:NextNumber(0.18, 0.4), 0.03, 0.14), CFrame.new(r:NextNumber(-1.7, 1.7), HAUT + 0.17, PROF / 2 + 0.01),
				Color3.fromRGB(84, 156, 132), Enum.Material.CorrodedMetal)
		end
	end,
	-- pierre humide du sanctuaire : mousse dans les angles, petites pousses de cristal
	Sanctuaire = function(m, _cv, scene, th, r)
		for _ = 1, 14 do
			local s = if r:NextNumber() < 0.5 then -1 else 1
			bloc(m, Vector3.new(r:NextNumber(0.14, 0.4), r:NextNumber(0.08, 0.2), 0.07), CFrame.new(s * r:NextNumber(1.2, 1.95), r:NextNumber(0.02, 0.42), PROF / 2 + 0.1),
				Color3.fromRGB(88, 122, 62):Lerp(Color3.fromRGB(130, 158, 84), r:NextNumber()), Enum.Material.Grass)
		end
		for k = 1, 4 do
			bloc(scene, Vector3.new(0.14, 0.3 + k * 0.1, 0.14), CFrame.new(-2.15 - k * 0.1, SOL3D + 0.14, 1.1 - k * 0.2) * CFrame.Angles(0.2, k, 0.15 * k), th.gemme, Enum.Material.Neon)
		end
	end,
	-- fonderie : braises dans les joints, bois roussi, gouttes de métal figées
	Fonderie = function(m, _cv, _scene, th, r)
		for _, y in {HAUT / 3, 2 * HAUT / 3} do
			for _ = 1, 4 do
				bloc(m, Vector3.new(r:NextNumber(0.15, 0.4), 0.035, 0.03), CFrame.new(r:NextNumber(-1.7, 1.7), y, PROF / 2 + 0.005), th.gemme, Enum.Material.Neon)
			end
		end
		for _ = 1, 5 do
			local h = r:NextNumber(0.14, 0.4)
			bloc(m, Vector3.new(0.1, h, 0.08), CFrame.new(r:NextNumber(-1.8, 1.8), HAUT - 0.18 - h / 2, PROF / 2 + 0.06), th.garn, Enum.Material.Metal)
		end
	end,
	-- Cœur maudit : chaîne brisée qui pend devant la caisse, fentes pourpres
	Maudit = function(m, _cv, _scene, th, r)
		for k = 0, 8 do
			local u = k / 8
			bloc(m, Vector3.new(0.24, 0.1, if k % 2 == 0 then 0.1 else 0.05), CFrame.new(-1.9 + u * 1.45, 1.35 - math.sin(u * math.pi * 0.9) * 0.62, PROF / 2 + 0.17)
				* CFrame.Angles(0, 0, -math.cos(u * math.pi * 0.9) * 0.8), Color3.fromRGB(96, 92, 104):Lerp(NOIR, (k % 2) * 0.35), Enum.Material.Metal)
		end
		for _ = 1, 4 do
			bloc(m, Vector3.new(0.035, r:NextNumber(0.2, 0.45), 0.03), CFrame.new(r:NextNumber(0.5, 1.8), r:NextNumber(0.5, 1.4), PROF / 2 + 0.005)
				* CFrame.Angles(0, 0, r:NextNumber(-0.5, 0.5)), th.gemme, Enum.Material.Neon)
		end
	end,
	-- Abîme : cristaux qui ont poussé contre la caisse
	Abime = function(_m, _cv, scene, th, r)
		for _, c in {{-2.25, 0.95}, {2.3, 0.7}} do
			for k = 1, 5 do
				local h = r:NextNumber(0.35, 1.05)
				bloc(scene, Vector3.new(0.2, h, 0.2), CFrame.new(c[1] + r:NextNumber(-0.18, 0.18), SOL3D + h * 0.42, c[2] + r:NextNumber(-0.35, 0.35))
					* CFrame.Angles(r:NextNumber(-0.35, 0.35), k, r:NextNumber(-0.35, 0.35)), th.gemme:Lerp(BLANC, r:NextNumber(0, 0.35)),
					if k % 2 == 0 then Enum.Material.Neon else Enum.Material.Glass)
			end
		end
	end,
	-- Astres : constellation d'or incrustée dans la façade
	Astres = function(m, _cv, _scene, th, _r)
		local pts = {{-1.78, 1.45}, {-1.5, 0.95}, {-1.72, 0.45}, {0.62, 0.42}, {0.9, 0.9}, {0.6, 1.42}, {1.62, 1.5}, {1.72, 0.7}}
		for k, p in pts do
			local t = if k % 3 == 0 then 0.15 else 0.1
			bloc(m, Vector3.new(t, t, 0.04), CFrame.new(p[1], p[2], PROF / 2 + 0.01) * CFrame.Angles(0, 0, math.rad(45)), th.lueur, Enum.Material.Neon)
			local s = pts[k + 1]
			if s and k ~= 3 and k ~= 6 then
				local d = Vector3.new(s[1] - p[1], s[2] - p[2], 0)
				bloc(m, Vector3.new(d.Magnitude, 0.02, 0.03), CFrame.new((p[1] + s[1]) / 2, (p[2] + s[2]) / 2, PROF / 2 + 0.003)
					* CFrame.Angles(0, 0, math.atan2(d.Y, d.X)), th.garn, Enum.Material.Metal)
			end
		end
	end,
	-- trésor du Pharaon : sable amassé au pied
	Defaut = function(_m, _cv, scene, _th, r)
		for k = 1, 9 do
			local t = r:NextNumber(0.5, 1.1)
			bloc(scene, Vector3.new(t, 0.34, t * 0.7), CFrame.new(-2.2 + k * 0.45, SOL3D, r:NextNumber(1.3, 1.5)) * CFrame.Angles(r:NextNumber(-0.2, 0.2), k, r:NextNumber(-0.2, 0.2)),
				Color3.fromRGB(206, 170, 108):Lerp(NOIR, r:NextNumber(0, 0.15)), Enum.Material.Sand)
		end
	end,
}

local gabarits: {[string]: Model} = {}
local function gabarit(nomTheme: string): Model
	local deja = gabarits[nomTheme]
	if deja then
		return deja
	end
	local th = THEMES3D[nomTheme] or THEMES3D.Defaut
	local scene = Instance.new("Model")
	scene.Name = "Scene"
	local m = Instance.new("Model")
	m.Name = "Coffre"
	m.Parent = scene
	local W, D, H = LARG, PROF, HAUT
	local sombre = th.bois:Lerp(NOIR, 0.55)
	local fonce = Color3.fromRGB(14, 8, 4)
	local use = th.fer:Lerp(BLANC, 0.3) -- arêtes du fer polies par l'usage
	local rnd = Random.new(42)

	-- caisse : fond + 4 parois. Façade et dos en planches inégales (teinte, épaisseur et joints différents), fil du bois,
	-- nœuds, clous ; côtés en planches entières
	bloc(m, Vector3.new(W, EP, D), CFrame.new(0, EP / 2, 0), sombre, th.boisMat)
	local coupes = {{-0.55}, {0.72}, {-0.3}}
	for i = 0, 2 do
		local hp, y = H / 3, (i + 0.5) * H / 3
		for _, s in {1, -1} do
			local x0 = -W / 2
			for _, x1 in {coupes[i + 1][1], W / 2} do
				local c = th.bois:Lerp(if rnd:NextNumber() < 0.5 then BLANC else NOIR, rnd:NextNumber(0.02, 0.15))
				local saillie = rnd:NextNumber(0, 0.035)
				bloc(m, Vector3.new(x1 - x0 - 0.03, hp - 0.03, EP + saillie), CFrame.new((x0 + x1) / 2, y, s * (D / 2 - EP / 2 + saillie / 2)), c, th.boisMat)
				local face = s * (D / 2 + saillie + 0.002)
				if s == 1 then -- le dos ne se voit jamais de près
					for _ = 1, 4 do -- fil du bois : traits fins, longs et irréguliers
						local l = rnd:NextNumber(0.25, 0.8)
						bloc(m, Vector3.new(l, 0.014, 0.01), CFrame.new(rnd:NextNumber(x0 + 0.1 + l / 2, x1 - 0.1 - l / 2), y + rnd:NextNumber(-0.24, 0.24), face)
							* CFrame.Angles(0, 0, rnd:NextNumber(-0.025, 0.025)), c:Lerp(NOIR, 0.42), Enum.Material.SmoothPlastic)
					end
					local xn, yn = rnd:NextNumber(x0 + 0.3, x1 - 0.3), y + rnd:NextNumber(-0.12, 0.12)
					bloc(m, Vector3.new(0.012, 0.13, 0.19), CFrame.new(xn, yn, face) * CFrame.Angles(0, math.rad(90), 0), c:Lerp(NOIR, 0.38), Enum.Material.Wood, Enum.PartType.Cylinder)
					bloc(m, Vector3.new(0.02, 0.06, 0.06), CFrame.new(xn, yn, face) * CFrame.Angles(0, math.rad(90), 0), c:Lerp(NOIR, 0.7), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
					for _, xc in {x0 + 0.2, x1 - 0.09} do -- clous aux bouts des planches
						bloc(m, Vector3.new(0.06, 0.06, 0.06), CFrame.new(xc, y, face), th.fer:Lerp(NOIR, 0.3), Enum.Material.Metal, Enum.PartType.Ball)
					end
				end
				x0 = x1
			end
		end
		for _, x in {W / 2 - EP / 2, -W / 2 + EP / 2} do
			bloc(m, Vector3.new(EP, hp - 0.03, D - 2 * EP), CFrame.new(x, y, 0), th.bois:Lerp(NOIR, 0.14 + (i % 2) * 0.07), th.boisMat)
			for _ = 1, 3 do
				local l = rnd:NextNumber(0.4, 1)
				bloc(m, Vector3.new(0.01, 0.014, l), CFrame.new(x + (if x > 0 then 1 else -1) * (EP / 2 + 0.002), y + rnd:NextNumber(-0.22, 0.22), rnd:NextNumber(-0.5, 0.5)),
					sombre, Enum.Material.SmoothPlastic)
			end
		end
	end
	-- âme sombre derrière les joints (aucun jour entre les planches)
	for _, z in {D / 2 - EP * 0.6, -D / 2 + EP * 0.6} do
		bloc(m, Vector3.new(W - 0.05, H - 0.04, EP * 0.6), CFrame.new(0, H / 2, z), sombre:Lerp(NOIR, 0.5), Enum.Material.SmoothPlastic)
	end

	-- trésor : lit d'or sombre, monticule de pièces frappées, lingots, coupe, perles, gemmes
	local fondInt = W - 2 * EP - 0.04
	bloc(m, Vector3.new(fondInt, 1.1, D - 2 * EP - 0.04), CFrame.new(0, H - 0.78, 0), th.piece:Lerp(NOIR, 0.45), Enum.Material.Metal)
	bloc(m, Vector3.new(2.3, 0.46, 1.4), CFrame.new(0.15, H - 0.16, 0) * CFrame.Angles(0, 0.2, 0), th.piece:Lerp(NOIR, 0.35), Enum.Material.Metal)
	bloc(m, Vector3.new(1.2, 0.44, 0.9), CFrame.new(-0.3, H + 0.06, 0) * CFrame.Angles(0, -0.3, 0), th.piece:Lerp(NOIR, 0.25), Enum.Material.Metal)
	for _ = 1, 58 do
		local x, z = rnd:NextNumber(-1.66, 1.66), rnd:NextNumber(-0.98, 0.98)
		local bosse = math.max(0, 1 - (x / 1.7) ^ 2 - (z / 1.05) ^ 2)
		pieceOr(m, CFrame.new(x, H - 0.2 + bosse * 0.52, z) * CFrame.Angles(rnd:NextNumber(-0.55, 0.55), rnd:NextNumber(0, 6.28), math.rad(90) + rnd:NextNumber(-0.55, 0.55)),
			th.piece:Lerp(if rnd:NextNumber() < 0.35 then NOIR else BLANC, rnd:NextNumber(0, 0.2)))
	end
	for k = 0, 2 do -- lingots croisés
		bloc(m, Vector3.new(0.72, 0.17, 0.3), CFrame.new(1.05 - k * 0.06, H + 0.16 + k * 0.15, -0.25 + k * 0.1) * CFrame.Angles(0.06, 0.5 + k * 0.75, 0.05), th.piece:Lerp(BLANC, 0.1 + k * 0.05), Enum.Material.Metal)
	end
	do -- coupe d'or penchée
		local cf = CFrame.new(-1.12, H + 0.3, -0.2) * CFrame.Angles(0.15, 0, 0.38)
		for _, a in {{-0.28, 0.06, 0.34}, {-0.12, 0.28, 0.1}, {0.06, 0.1, 0.26}, {0.2, 0.22, 0.44}, {0.33, 0.06, 0.5}} do
			bloc(m, Vector3.new(a[2], a[3], a[3]), cf * CFrame.new(0, a[1], 0) * CFrame.Angles(0, 0, math.rad(90)), th.garn:Lerp(BLANC, a[1] * 0.4 + 0.12), Enum.Material.Metal, Enum.PartType.Cylinder)
		end
		bloc(m, Vector3.new(0.08, 0.4, 0.4), cf * CFrame.new(0, 0.34, 0) * CFrame.Angles(0, 0, math.rad(90)), fonce, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		bloc(m, Vector3.new(0.1, 0.1, 0.1), cf * CFrame.new(0, 0.2, 0.21), th.gemme, Enum.Material.Neon, Enum.PartType.Ball)
	end
	for k = 0, 15 do -- collier de perles qui retombe par-dessus le bord
		local u = k / 15
		local p = if u < 0.45 then Vector3.new(0.35 + u * 0.75, H + 0.34 - u * 0.42, 0.35 + u * 1.95)
			else Vector3.new(0.69 + math.sin((u - 0.45) * 5.7) * 0.22, H + 0.15 - math.sin((u - 0.45) * 5.7) * 0.5, D / 2 + 0.13)
		bloc(m, Vector3.new(0.12, 0.12, 0.12), CFrame.new(p), Color3.fromRGB(240, 234, 222), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	local gemmes = {{-0.55, 0.55, 0.32, th.gemme}, {0.35, 0.42, 0.26, Color3.fromRGB(60, 190, 110)}, {-1.35, 0.5, 0.22, Color3.fromRGB(80, 140, 240)},
		{1.4, 0.45, 0.26, th.gemme:Lerp(BLANC, 0.2)}, {-0.1, -0.3, 0.3, Color3.fromRGB(214, 60, 78)}}
	for k, g in gemmes do
		local x, z = g[1] :: number, g[2] :: number
		local bosse = math.max(0, 1 - (x / 1.7) ^ 2 - (z / 1.05) ^ 2)
		gemme3D(m, CFrame.new(x, H + 0.04 + bosse * 0.46, z) * CFrame.Angles(0.4, k, 0.3), g[3] :: number, g[4] :: Color3)
	end

	-- ferrures : bandes verticales aux arêtes usées, taches de rouille, cerclages, coins, pieds, charnières
	for _, x in {-1.15, 1.15} do
		for _, s in {1, -1} do
			local z = s * (D / 2 + 0.06)
			bloc(m, Vector3.new(0.32, H, 0.07), CFrame.new(x, H / 2, z), th.fer, th.ferMat)
			for _, dx in {-0.15, 0.15} do
				bloc(m, Vector3.new(0.025, H - 0.3, 0.075), CFrame.new(x + dx, H / 2, z), use, Enum.Material.Metal)
			end
			for _, y in {0.42, 0.95, 1.48} do
				rivet(m, Vector3.new(x, y, z + s * 0.04), th)
			end
			for _ = 1, 3 do
				bloc(m, Vector3.new(rnd:NextNumber(0.06, 0.16), rnd:NextNumber(0.08, 0.22), 0.074), CFrame.new(x + rnd:NextNumber(-0.07, 0.07), rnd:NextNumber(0.35, 1.6), z),
					Color3.fromRGB(122, 74, 46):Lerp(th.fer, 0.35), Enum.Material.CorrodedMetal)
			end
		end
		-- charnière : charnon en trois anneaux et son axe
		for k = -1, 1 do
			bloc(m, Vector3.new(0.15, 0.22, 0.22), CFrame.new(x + k * 0.17, H, -D / 2 - 0.08), th.fer:Lerp(BLANC, if k == 0 then 0.15 else 0.02), th.ferMat, Enum.PartType.Cylinder)
		end
		bloc(m, Vector3.new(0.62, 0.1, 0.1), CFrame.new(x, H, -D / 2 - 0.08), use, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	bloc(m, Vector3.new(W + 0.08, 0.2, D + 0.1), CFrame.new(0, 0.13, 0), th.fer, th.ferMat)
	bloc(m, Vector3.new(W + 0.09, 0.03, D + 0.11), CFrame.new(0, 0.225, 0), use, Enum.Material.Metal)
	-- lisière haute : moulure à deux niveaux, ombre portée sur le bois juste dessous
	for _, s in {1, -1} do
		bloc(m, Vector3.new(W + 0.1, 0.2, 0.2), CFrame.new(0, H - 0.1, s * (D / 2 - 0.01)), th.garn, th.garnMat)
		bloc(m, Vector3.new(W + 0.12, 0.05, 0.24), CFrame.new(0, H - 0.02, s * (D / 2 - 0.01)), th.garn:Lerp(BLANC, 0.22), th.garnMat)
		bloc(m, Vector3.new(0.2, 0.2, D + 0.06), CFrame.new(s * (W / 2 - 0.05), H - 0.1, 0), th.garn:Lerp(NOIR, 0.08), th.garnMat)
		bloc(m, Vector3.new(W, 0.06, 0.02), CFrame.new(0, H - 0.23, s * (D / 2 + 0.035)), sombre:Lerp(NOIR, 0.6), Enum.Material.SmoothPlastic, nil, 0.35)
	end
	for _, x in {-W / 2, W / 2} do
		for _, z in {-D / 2, D / 2} do
			local sx, sz = math.sign(x), math.sign(z)
			bloc(m, Vector3.new(0.24, H + 0.02, 0.24), CFrame.new(x, H / 2, z), th.garn:Lerp(NOIR, 0.1), th.garnMat)
			bloc(m, Vector3.new(0.05, H - 0.1, 0.05), CFrame.new(x + sx * 0.11, H / 2, z + sz * 0.11), th.garn:Lerp(BLANC, 0.3), th.garnMat) -- arête polie
			for _, y in {0.24, H - 0.3} do -- sabots de coin
				bloc(m, Vector3.new(0.44, 0.34, 0.08), CFrame.new(x - sx * 0.12, y, z + sz * 0.11), th.garn, th.garnMat)
				bloc(m, Vector3.new(0.08, 0.34, 0.44), CFrame.new(x + sx * 0.11, y, z - sz * 0.12), th.garn, th.garnMat)
				rivet(m, Vector3.new(x - sx * 0.2, y, z + sz * 0.16), th)
			end
			bloc(m, Vector3.new(0.42, 0.14, 0.42), CFrame.new(x * 0.95, -0.03, z * 0.92), th.garn:Lerp(NOIR, 0.3), th.garnMat)
			bloc(m, Vector3.new(0.32, 0.32, 0.32), CFrame.new(x * 0.95, -0.1, z * 0.92), th.garn:Lerp(NOIR, 0.42), th.garnMat, Enum.PartType.Ball) -- pied boule
		end
		-- poignée de portage : platine, deux pattes, anneau qui pend
		local s = math.sign(x)
		bloc(m, Vector3.new(0.07, 0.5, 1), CFrame.new(x + s * 0.03, 1.12, 0), th.fer, th.ferMat)
		for _, z in {-0.38, 0.38} do
			bloc(m, Vector3.new(0.2, 0.17, 0.15), CFrame.new(x + s * 0.12, 1.2, z), th.garn:Lerp(NOIR, 0.15), th.garnMat)
			bloc(m, Vector3.new(0.1, 0.1, 0.1), CFrame.new(x + s * 0.08, 0.98, z), th.garn, th.garnMat, Enum.PartType.Ball)
		end
		anneau3D(m, CFrame.new(x + s * 0.16, 1.2, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(6), 0, 0), 0.38, 0.11, 90, 270, 9, use, Enum.Material.Metal)
	end
	for k = 0, 7 do
		rivet(m, Vector3.new(-1.75 + k * 0.5, H - 0.1, D / 2 + 0.1), th)
	end

	-- serrure : platine à deux niveaux, volutes, entrée de clé sous son cache, gemme sertie
	local zs = D / 2 + 0.09
	bloc(m, Vector3.new(0.84, 0.94, 0.07), CFrame.new(0, H - 0.54, zs - 0.02), th.garn:Lerp(NOIR, 0.35), th.garnMat)
	bloc(m, Vector3.new(0.72, 0.82, 0.1), CFrame.new(0, H - 0.54, zs), th.garn, th.garnMat)
	for _, s in {-1, 1} do
		bloc(m, Vector3.new(0.3, 0.3, 0.06), CFrame.new(s * 0.44, H - 0.5, zs) * CFrame.Angles(0, 0, math.rad(45)), th.garn:Lerp(NOIR, 0.2), th.garnMat)
		for _, y in {H - 0.22, H - 0.86} do
			bloc(m, Vector3.new(0.09, 0.09, 0.09), CFrame.new(s * 0.28, y, zs + 0.05), th.garn:Lerp(BLANC, 0.3), th.garnMat, Enum.PartType.Ball)
		end
		bloc(m, Vector3.new(0.03, 0.6, 0.02), CFrame.new(s * 0.2, H - 0.56, zs + 0.05), th.garn:Lerp(NOIR, 0.45), th.garnMat) -- filet gravé
	end
	bloc(m, Vector3.new(0.5, 0.18, 0.05), CFrame.new(0, H - 1.02, zs), th.garn:Lerp(NOIR, 0.2), th.garnMat)
	bloc(m, Vector3.new(0.05, 0.28, 0.28), CFrame.new(0, H - 0.69, zs + 0.04) * CFrame.Angles(0, math.rad(90), 0), th.garn:Lerp(BLANC, 0.25), th.garnMat, Enum.PartType.Cylinder)
	bloc(m, Vector3.new(0.06, 0.15, 0.15), CFrame.new(0, H - 0.67, zs + 0.05) * CFrame.Angles(0, math.rad(90), 0), fonce, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	bloc(m, Vector3.new(0.07, 0.17, 0.06), CFrame.new(0, H - 0.79, zs + 0.05), fonce, Enum.Material.SmoothPlastic)
	bloc(m, Vector3.new(0.3, 0.3, 0.06), CFrame.new(0, H - 0.34, zs + 0.04) * CFrame.Angles(0, 0, math.rad(45)), th.garn:Lerp(BLANC, 0.2), th.garnMat)
	bloc(m, Vector3.new(0.2, 0.2, 0.1), CFrame.new(0, H - 0.34, zs + 0.06) * CFrame.Angles(0, 0, math.rad(45)), th.gemme, Enum.Material.Neon)

	-- couvercle bombé (demi-cylindre de planches), pivot = charnière arrière
	local cv = Instance.new("Model")
	cv.Name = "Couvercle"
	cv.Parent = m
	local N = 9
	local function corde(r: number): number
		return 2 * r * math.sin(math.pi / (2 * N)) * 1.08
	end
	local seg = corde(RAYON)
	local function surArc(x: number, theta: number, r: number): CFrame
		return CFrame.new(x, H, 0) * CFrame.Angles(math.rad(theta), 0, 0) * CFrame.new(0, r, 0)
	end
	local velours = th.gemme:Lerp(NOIR, 0.72) -- doublure de tissu, assortie à la gemme
	for i = 1, N do
		local theta = -90 + (i - 0.5) * 180 / N
		local c = th.bois:Lerp(if i % 2 == 0 then BLANC else NOIR, rnd:NextNumber(0.03, 0.13))
		bloc(cv, Vector3.new(W - 0.04, EP, seg), surArc(0, theta, RAYON - EP / 2), c, th.boisMat)
		for _ = 1, 3 do
			local l = rnd:NextNumber(0.3, 1)
			bloc(cv, Vector3.new(l, 0.012, 0.014), surArc(rnd:NextNumber(-1.35, 1.35), theta + rnd:NextNumber(-6, 6), RAYON + 0.002), c:Lerp(NOIR, 0.42), Enum.Material.SmoothPlastic)
		end
		bloc(cv, Vector3.new(W - 2 * EP - 0.02, 0.05, corde(RAYON - EP)), surArc(0, theta, RAYON - EP - 0.02), velours:Lerp(BLANC, (i % 2) * 0.04), Enum.Material.Fabric)
		if i < N then
			bloc(cv, Vector3.new(W - 0.02, 0.03, 0.05), surArc(0, -90 + i * 180 / N, RAYON + 0.005), sombre:Lerp(NOIR, 0.4), Enum.Material.SmoothPlastic)
		end
		for _, x in {-W / 2 + 0.1, W / 2 - 0.1} do
			bloc(cv, Vector3.new(0.26, 0.08, seg), surArc(x, theta, RAYON + 0.03), th.garn, th.garnMat)
			bloc(cv, Vector3.new(0.05, 0.1, seg), surArc(x + math.sign(x) * 0.1, theta, RAYON + 0.04), th.garn:Lerp(BLANC, 0.28), th.garnMat)
		end
		for _, x in {-1.15, 1.15} do
			bloc(cv, Vector3.new(0.32, 0.06, seg), surArc(x, theta, RAYON + 0.025), th.fer, th.ferMat)
			bloc(cv, Vector3.new(0.14, 0.05, corde(RAYON - EP - 0.06)), surArc(x, theta, RAYON - EP - 0.06), sombre, th.boisMat) -- membrure intérieure
			for _, dx in {-0.15, 0.15} do
				bloc(cv, Vector3.new(0.025, 0.07, seg), surArc(x + dx, theta, RAYON + 0.026), use, Enum.Material.Metal)
			end
		end
	end
	for _, x in {-W / 2 + EP / 2 + 0.02, W / 2 - EP / 2 - 0.02} do
		-- flanc en escalier (style voxel)
		for k = 0, 8 do
			local ym = (k + 0.5) * RAYON / 9
			local zh = math.sqrt(RAYON * RAYON - ym * ym)
			bloc(cv, Vector3.new(EP, RAYON / 9 + 0.01, 2 * zh - 0.04), CFrame.new(x, H + ym, 0), th.bois:Lerp(NOIR, 0.12 + (k // 3 % 2) * 0.06), th.boisMat)
		end
	end
	for _, x in {-1.15, 1.15} do
		for _, theta in {-60, -20, 20, 60} do
			bloc(cv, Vector3.new(0.13, 0.13, 0.13), CFrame.new(surArc(x, theta, RAYON + 0.07).Position), th.garn:Lerp(BLANC, 0.15), th.garnMat, Enum.PartType.Ball)
		end
	end
	for _, z in {D / 2 + 0.02, -D / 2 - 0.02} do
		bloc(cv, Vector3.new(W + 0.08, 0.17, 0.12), CFrame.new(0, H + 0.09, z), th.garn, th.garnMat)
		bloc(cv, Vector3.new(W + 0.09, 0.04, 0.13), CFrame.new(0, H + 0.16, z), th.garn:Lerp(BLANC, 0.25), th.garnMat)
	end
	-- moraillon articulé qui retombe sur la serrure
	bloc(cv, Vector3.new(0.4, 0.15, 0.15), CFrame.new(0, H + 0.17, D / 2 + 0.12), th.garn:Lerp(NOIR, 0.2), th.garnMat, Enum.PartType.Cylinder)
	bloc(cv, Vector3.new(0.3, 0.46, 0.07), CFrame.new(0, H - 0.04, D / 2 + 0.17), th.garn:Lerp(BLANC, 0.1), th.garnMat)
	bloc(cv, Vector3.new(0.14, 0.14, 0.14), CFrame.new(0, H - 0.2, D / 2 + 0.21), th.gemme, Enum.Material.Neon, Enum.PartType.Ball)

	-- au sol : cailloux contre la caisse et quelques pièces tombées
	for _ = 1, 13 do
		local t = rnd:NextNumber(0.12, 0.36)
		local a = rnd:NextNumber(0, math.pi * 2)
		bloc(scene, Vector3.new(t, t * 0.7, t * 0.85), CFrame.new(math.cos(a) * rnd:NextNumber(2.4, 2.75), SOL3D + t * 0.25, math.sin(a) * rnd:NextNumber(1.65, 2))
			* CFrame.Angles(rnd:NextNumber(-0.4, 0.4), a * 3, rnd:NextNumber(-0.4, 0.4)), Color3.fromRGB(92, 84, 78):Lerp(NOIR, rnd:NextNumber(0, 0.35)), Enum.Material.Slate)
	end
	for _, p in {{-1.5, 1.8, 0.05}, {-1.12, 2.0, -0.06}, {1.0, 1.85, 0.04}, {1.9, 1.7, 0.08}, {2.45, 0.6, -0.05}} do
		pieceOr(scene, CFrame.new(p[1], SOL3D + 0.06, p[2]) * CFrame.Angles(p[3], p[1], math.rad(90) + p[3]), th.piece)
	end
	local habiller = HABILLAGE[nomTheme]
	if habiller then
		habiller(m, cv, scene, th, rnd)
	end

	cv.WorldPivot = CHARNIERE
	m.WorldPivot = CFrame.new()
	gabarits[nomTheme] = scene
	return scene
end

-- Scène 3D active (une seule à la fois)
type Volant = {p: BasePart, v: Vector3, w: Vector3, age: number}
type Etat3D = {scene: Model?, coffre: Model?, couvercle: Model?, conn: RBXScriptConnection?, angle: NumberValue, tremble: NumberValue,
	volants: {Volant}, t: number, puits: Revelation.Puits?, coups: number, rupture: number?, sortie: number?}
local S: Etat3D = {scene = nil, coffre = nil, couvercle = nil, conn = nil, angle = Instance.new("NumberValue"),
	tremble = Instance.new("NumberValue"), volants = {}, t = 0, puits = nil, coups = 0, rupture = nil, sortie = nil}

local function projeter(cam: Camera, vp: GuiObject, p: Vector3): (number, number)
	local l = cam.CFrame:PointToObjectSpace(p)
	local th = math.tan(math.rad(cam.FieldOfView) / 2)
	local asp = vp.AbsoluteSize.X / math.max(vp.AbsoluteSize.Y, 1)
	local z = math.max(-l.Z, 0.01)
	return 0.5 + (l.X / z) / (th * asp) / 2, 0.5 - (l.Y / z) / th / 2
end

local function arreter3D()
	if S.conn then
		S.conn:Disconnect()
		S.conn = nil
	end
	for _, v in S.volants do
		v.p:Destroy()
	end
	table.clear(S.volants)
	if S.scene then
		S.scene:Destroy()
	end
	if S.puits then
		S.puits.detruire()
	end
	S.scene, S.coffre, S.couvercle, S.puits = nil, nil, nil, nil
	S.coups, S.rupture, S.sortie = 0, nil, nil
	S.angle.Value, S.tremble.Value = 0, 0
end

local CIBLE = Vector3.new(0, 2.0, 0)
local function placerCamera(vp: ViewportFrame, cam: Camera, t: number)
	local a = math.rad(26) + math.sin(t * 0.55) * math.rad(8)
	local h = math.rad(19)
	local cf = CFrame.lookAt(CIBLE + Vector3.new(math.sin(a) * math.cos(h), math.sin(h), math.cos(a) * math.cos(h)) * 13.2, CIBLE)
	cam.CFrame = cf
	vp.LightDirection = cf:VectorToWorldSpace(DIR_LUMIERE)
end

-- Installe le coffre du thème dans le ViewportFrame et lance la boucle d'animation (caméra, lumière, tremblement, couvercle, pièces)
local function demarrer3D(vp: ViewportFrame, monde: WorldModel, cam: Camera, nomTheme: string, fond: Frame, avant: Frame)
	arreter3D()
	local th = THEMES3D[nomTheme] or THEMES3D.Defaut
	vp.Ambient, vp.LightColor = th.ambiant:Lerp(NOIR, 0.12), th.lumiere -- ombres un peu plus franches : le relief se lit
	local theme = THEMES[nomTheme] or THEMES.Defaut
	local puits = Revelation.puits(fond, avant, theme.lueur, theme.accent)
	local scene = gabarit(nomTheme):Clone()
	scene.Parent = monde
	local coffre = scene:FindFirstChild("Coffre") :: Model
	local couvercle = coffre:FindFirstChild("Couvercle") :: Model
	S.scene, S.coffre, S.couvercle, S.puits, S.t = scene, coffre, couvercle, puits, 0
	local pose, angle = -1, 99 -- dernière pose appliquée : le coffre, lourd et immobile, n'est déplacé que s'il bouge
	local hasard = Random.new()
	S.conn = RunService.RenderStepped:Connect(function(dt)
		S.t += dt
		local t = S.t
		placerCamera(vp, cam, t)
		-- lumière : posée au pied du coffre, qui sort doucement de l'ombre
		local vis = if S.sortie then 1 - math.clamp((t - S.sortie) / 0.35, 0, 1) else 1
		local _, ySol = projeter(cam, vp, Vector3.new(0, SOL3D, 0.4))
		local sol = (vp.AbsolutePosition.Y + ySol * vp.AbsoluteSize.Y - fond.AbsolutePosition.Y) / math.max(fond.AbsoluteSize.Y, 1)
		puits.maj(t, sol, S.coups, if S.rupture then t - S.rupture else -1, vis)
		local e = if S.rupture then 1 else 0.2 + 0.7 * (1 - (1 - math.clamp(t / 0.8, 0, 1)) ^ 3)
		vp.ImageColor3 = Color3.new(e, e, e)
		vp.ImageTransparency = 1 - vis
		local tr = S.tremble.Value
		local ang = S.angle.Value - math.rad(9) * tr * math.abs(math.sin(t * 37))
		if tr > 0 or pose ~= 0 or ang ~= angle then
			local base = CFrame.identity
			if tr > 0 then
				base = CFrame.new(hasard:NextNumber(-1, 1) * 0.07 * tr, math.abs(math.sin(t * 31)) * 0.1 * tr, 0)
					* CFrame.Angles(0, 0, math.sin(t * 47) * math.rad(4) * tr)
			end
			if tr > 0 or pose ~= 0 then
				coffre:PivotTo(base)
			end
			couvercle:PivotTo(base * CHARNIERE * CFrame.Angles(ang, 0, 0))
			pose, angle = tr, ang
		end
		for i = #S.volants, 1, -1 do
			local v = S.volants[i]
			v.age += dt
			if v.age > 1.5 then
				v.p:Destroy()
				table.remove(S.volants, i)
			else
				v.v += Vector3.new(0, -26 * dt, 0)
				v.p.CFrame = CFrame.new(v.p.Position + v.v * dt) * v.p.CFrame.Rotation * CFrame.Angles(v.w.X * dt, v.w.Y * dt, v.w.Z * dt)
				if v.age > 1.1 then
					v.p.Transparency = (v.age - 1.1) / 0.4
				end
			end
		end
	end)
end

-- Ouverture : pièces et gemmes qui jaillissent
local function jaillir(nomTheme: string)
	local th = THEMES3D[nomTheme] or THEMES3D.Defaut
	local scene = S.scene
	if not scene then
		return
	end
	local hasard = Random.new()
	for k = 1, 18 do
		local gemme = k % 6 == 0
		local p = if gemme
			then bloc(scene, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, HAUT + 0.3, 0), th.gemme:Lerp(BLANC, hasard:NextNumber(0, 0.3)), Enum.Material.Neon)
			else bloc(scene, Vector3.new(0.1, 0.5, 0.5), CFrame.new(hasard:NextNumber(-1.2, 1.2), HAUT + 0.3, hasard:NextNumber(-0.6, 0.6)),
				th.piece:Lerp(BLANC, hasard:NextNumber(0, 0.3)), Enum.Material.Foil, Enum.PartType.Cylinder)
		table.insert(S.volants, {p = p, v = Vector3.new(hasard:NextNumber(-3.2, 3.2), hasard:NextNumber(8, 12.5), hasard:NextNumber(-1, 3)),
			w = Vector3.new(hasard:NextNumber(-12, 12), hasard:NextNumber(-12, 12), hasard:NextNumber(-12, 12)), age = hasard:NextNumber(0, 0.15)})
	end
end

-- Son d'impact (déjà utilisé par BossOutils) pour le couvercle qui claque
local sonImpact = creer("Sound", {Name = "UI_PopupCoffreImpact", SoundId = "rbxasset://sounds/swordslash.wav", Volume = 0.4, Parent = SoundService})
local function impact(vitesse: number)
	sonImpact.PlaybackSpeed = vitesse * (0.95 + math.random() * 0.1)
	SoundService:PlayLocalSound(sonImpact)
end

-- ================= Construction (une seule fois) =================
type Elements = {
	gui: ScreenGui, voile: TextButton, fond: Frame, avant: Frame, racine: Frame, echelle: UIScale, coffre: Frame, vp: ViewportFrame,
	camera: Camera, monde: WorldModel, bouche: Frame, boucheLueur: ImageLabel, plaque: Frame, plaqueEchelle: UIScale, parure: Frame?,
	sous: TextLabel, rangee: Frame, bouton: UI.BoutonPrincipal, barre: Frame, barreFond: Frame, boucles: {Tween},
}
local E: Elements? = nil

local function construire(): Elements
	local joueur = Players.LocalPlayer
	local boucles: {Tween} = {}
	local gui = creer("ScreenGui", {Name = "PopupCoffre", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 70, Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = joueur:WaitForChild("PlayerGui")})

	-- Voile sombre (bloque les clics vers le monde), puis la lumière : derrière le coffre (fond) et devant lui (avant)
	local voile = creer("TextButton", {Name = "Voile", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Revelation.VOILE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Parent = gui})
	local fond = creer("Frame", {Name = "LumiereFond", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = gui})
	local avant = creer("Frame", {Name = "LumiereAvant", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = gui})

	-- Racine carrée centrée (s'adapte du téléphone à l'écran large)
	local racine = creer("Frame", {Name = "Racine", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.94), BackgroundTransparency = 1, ZIndex = 3, Parent = gui},
		{creer("UIAspectRatioConstraint", {AspectRatio = 1}), creer("UISizeConstraint", {MaxSize = Vector2.new(700, 700)})})
	local echelle = UI.echelle(racine)

	-- ===== Le coffre 3D (ViewportFrame + WorldModel) =====
	local coffre = creer("Frame", {Name = "Coffre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24),
		Size = UDim2.fromScale(0.9, 0.58), BackgroundTransparency = 1, ZIndex = 5, Parent = racine})
	local vp = creer("ViewportFrame", {Name = "Coffre3D", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2,
		Ambient = Color3.fromRGB(150, 120, 95), LightColor = Color3.fromRGB(255, 232, 195), Parent = coffre}) :: ViewportFrame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.Parent = vp
	vp.CurrentCamera = camera
	local monde = Instance.new("WorldModel")
	monde.Parent = vp
	-- ouverture (point d'où sortent les cartes) + lueur douce posée sur le trésor
	local bouche = creer("Frame", {Name = "Bouche", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.14), BackgroundTransparency = 1, Visible = false, ZIndex = 3, Parent = coffre})
	local boucheLueur = creer("ImageLabel", {Name = "Lueur", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.7, 3.2), BackgroundTransparency = 1, Image = Revelation.LUEUR, ImageTransparency = 0.55, Parent = bouche})
	UI.boucle(boucheLueur, ti(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {ImageTransparency = 0.72}, boucles)

	-- ===== Panneau des récompenses : cadre doré de la boutique =====
	local plaque = creer("Frame", {Name = "Plaque", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.71),
		Size = UDim2.fromScale(0.96, 0.39), BackgroundTransparency = 1, Visible = false, ZIndex = 8, Parent = racine})
	local plaqueEchelle = UI.echelle(plaque)
	Style.ombreFille(plaque, 0.06)
	local cadre = creer("Frame", {Name = "Cadre", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 196, 60), BorderSizePixel = 0,
		ZIndex = 1, Parent = plaque}, {coin(0.06), trait(ENCRE, 4), creer("UIGradient", {Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BLANC), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 200, 150)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 110, 50))})})})
	creer("Frame", {Name = "Rainure", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, Parent = cadre},
		{coin(0.05), trait(Color3.fromRGB(150, 84, 16), 2)})
	local interieur = creer("Frame", {Name = "Interieur", Position = UDim2.fromOffset(11, 11), Size = UDim2.new(1, -22, 1, -22),
		BackgroundColor3 = Color3.fromRGB(48, 29, 16), BorderSizePixel = 0, ZIndex = 2, Parent = cadre}, {coin(0.045), trait(ENCRE, 3), relief(165)})
	creer("Frame", {Name = "FiletOr", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, Parent = interieur},
		{coin(0.04), trait(Color3.fromRGB(214, 150, 50), 1.5, 0.35)})
	-- lueur chaude au centre, derrière les cartes
	creer("ImageLabel", {Name = "Chaleur", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromScale(1.3, 1.7),
		BackgroundTransparency = 1, Image = Revelation.LUEUR, ImageColor3 = Color3.fromRGB(255, 170, 70), ImageTransparency = 0.78, Parent = interieur})
	interieur.ClipsDescendants = true

	local sous = ecrit({Name = "SousTitre", Font = Style.CORPS, TextColor3 = CREME, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.205), Size = UDim2.fromScale(0.86, 0.095), ZIndex = 4, Parent = plaque}, 22, 1.5)
	-- filet d'or et son losange entre le sous-titre et les cartes
	creer("Frame", {Name = "Filet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.29), Size = UDim2.new(0.8, 0, 0, 2),
		BackgroundColor3 = StyleGloire.OR_MOYEN, BorderSizePixel = 0, ZIndex = 3, Parent = plaque}, {creer("UIGradient", {Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})})
	StyleGloire.fondOr(creer("Frame", {Name = "Losange", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.29), Size = UDim2.fromOffset(9, 9),
		Rotation = 45, BorderSizePixel = 0, ZIndex = 4, Parent = plaque}, {trait(ENCRE, 1.5)}))
	local rangee = creer("Frame", {Name = "Rangee", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.355),
		Size = UDim2.fromScale(0.93, 0.505), BackgroundTransparency = 1, ZIndex = 6, Parent = plaque},
		{creer("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.025, 0), SortOrder = Enum.SortOrder.LayoutOrder})})

	-- Bouton Récupérer (cerclé d'or, à cheval sur le bas du cadre) + barre de fermeture automatique
	local bouton = UI.boutonPrincipal({Name = "Recuperer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.905),
		Size = UDim2.fromScale(0.42, 0.085), BackgroundColor3 = T.Vert, Visible = false, Selectable = true, ZIndex = 9, Parent = racine}, boucles)
	bouton.definir("RÉCUPÉRER", T.Vert, true)
	bouton.texte.Font = Style.TITRE
	bouton.texte.Position = UDim2.fromScale(0.5, 0.54) -- cette police se pose un peu haut
	StyleGloire.cadreOr(creer("Frame", {Name = "AnneauOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8),
		BackgroundTransparency = 1, Parent = bouton.bouton}, {coin(0.24)}), 3)
	local barreFond = creer("Frame", {Name = "Minuteur", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.975),
		Size = UDim2.fromScale(0.34, 0.011), BackgroundColor3 = Color3.fromRGB(20, 12, 8), BackgroundTransparency = 0.3, BorderSizePixel = 0,
		Visible = false, ZIndex = 9, Parent = racine}, {coin(0.5), trait(StyleGloire.OR_SOMBRE, 1.5)})
	local barre = creer("Frame", {Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Parent = barreFond}, {coin(0.5)})
	StyleGloire.fondOr(barre)

	return {gui = gui, voile = voile, fond = fond, avant = avant, racine = racine, echelle = echelle, coffre = coffre, vp = vp, camera = camera,
		monde = monde, bouche = bouche, boucheLueur = boucheLueur, plaque = plaque, plaqueEchelle = plaqueEchelle, parure = nil, sous = sous,
		rangee = rangee, bouton = bouton, barre = barre, barreFond = barreFond, boucles = boucles}
end

-- Ruban du titre et gemmes des coins, refaits à chaque coffre (couleurs du thème)
local function parer(e: Elements, titre: string, nomTheme: string)
	local parure = creer("Frame", {Name = "Parure", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = e.plaque})
	Style.coins(parure, 30, 1, THEMES3D[nomTheme].gemme)
	local _, bande = Style.ruban(parure, {Name = "Titre", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.015),
		Size = UDim2.fromScale(0.9, 0.29), ZIndex = 6}, titre, THEMES[nomTheme].ruban, 46)
	StyleGloire.cadreOr(creer("Frame", {Name = "BordOr", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 4, 1, 4),
		BackgroundTransparency = 1, ZIndex = 10, Parent = bande}, {coin(0.24)}), 2.5)
	e.parure = parure
end

-- ================= Icône de pièces (18/12 : la pièce unique du jeu, image) =================
local function iconePieces(parent: Instance)
	UI.imagePiece({AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 2, Parent = parent})
end

-- ================= État =================
local ouvert = false
local session = 0
local fermeture = false -- animation de fermeture en cours
local pret = false -- bouton visible : Entrée / B / clic ferment
local file: {Options} = {}
local cartes: {Instance} = {}
local ACTION = "PopupCoffreRecuperer"

local fermer: () -> ()

-- Carte d'une récompense (créée invisible dans la rangée ; révélée plus tard)
type Carte = {fente: Frame, carte: Frame, liseret: Frame, montant: TextLabel, valeur: NumberValue, n: number, couleur: Color3, niveau: number}
local function creerCarte(e: Elements, r: Recompense, ordre: number, proportion: number): Carte
	local genre = r.genre
	local n = math.max(0, math.floor(tonumber(r.n) or 0))
	local nom, rarete, couleur = "Pièces", "Trésor", T.Or
	local visuel = if genre == "minerai" and r.id then MineraisModeles.VISUEL[r.id] else nil
	if genre == "minerai" and r.id then
		nom = r.nom or NOMS_MINERAIS[r.id] or r.id
		rarete = if visuel then visuel.rarete else "Minerai"
		couleur = (Pioches.RARETES :: any)[rarete] or T.Or
	elseif genre == "epee" then
		nom = r.nom or "Épée"
		rarete = r.rarete or "Légendaire"
		couleur = r.couleur or (Pioches.RARETES :: any)[rarete] or T.Or
	elseif r.nom then
		nom = r.nom
	end
	local niveau = if genre == "epee" then 6 else UI.NIVEAUX[rarete] or 3

	local fente = creer("Frame", {Name = "Fente", LayoutOrder = ordre, Size = UDim2.fromScale(0.3, 1), BackgroundTransparency = 1,
		Parent = e.rangee}, {creer("UIAspectRatioConstraint", {AspectRatio = proportion})})
	local carte = creer("Frame", {Name = "Carte", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = BRUN, BorderSizePixel = 0, Visible = false, Parent = fente}, {coin(0.08), trait(ENCRE, 3), relief(140)})
	UI.echelle(carte)
	local liseret = creer("Frame", {Name = "Liseret", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -7, 1, -7),
		BackgroundTransparency = 1, ZIndex = 5, Parent = carte}, {coin(0.075)})
	-- visuel : lueur de la rareté, objet, éclats (comme les offres de la boutique)
	local zone = creer("Frame", {Name = "Visuel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.37), Size = UDim2.fromScale(0.5, 0.5),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = 2, Parent = carte})
	Images.lueur(zone, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5),
		ImageColor3 = couleur, ImageTransparency = 0.3, ZIndex = 1})
	local objet = creer("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = zone})
	if genre == "minerai" and r.id and visuel then
		Icones.minerai(r.id, objet, {vitesse = 1.1, marge = 0.78})
	elseif genre == "epee" and r.id then
		local vp = Icones.creer(objet)
		Icones.definir(vp, "epee", r.id, {vitesse = 1.1, marge = 0.8, hauteur = 0.1})
	else
		iconePieces(objet)
	end
	for k, p in {{0.02, 0.2, 0.2}, {1, 0.12, 0.15}, {0.98, 0.86, 0.13}} do
		local eclat = IconesCarnet.etincelle(zone, UDim2.fromScale(p[1], p[2]), p[3], 3, couleur:Lerp(BLANC, 0.65))
		tw(UI.echelle(eclat), ti(0.7 + k * 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 0.35})
	end
	-- rareté : petit ruban de sa couleur à cheval sur le haut de la carte (assombri pour que le blanc reste lisible)
	Style.ruban(carte, {Name = "Rarete", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.03), Size = UDim2.fromScale(0.98, 0.2),
		ZIndex = 6}, Revelation.majuscules(rarete), couleur:Lerp(NOIR, 0.3), 20, false)
	ecrit({Text = nom, TextColor3 = CREME, Position = UDim2.fromScale(0.05, 0.625), Size = UDim2.fromScale(0.9, 0.13), ZIndex = 3, Parent = carte}, 24, 2)
	local montant = ecrit({Text = "+0", TextColor3 = BLANC, Position = UDim2.fromScale(0.05, 0.755), Size = UDim2.fromScale(0.9, 0.2), ZIndex = 3,
		Parent = carte}, 36, 2.5)
	montant:SetAttribute("PasTraduire", true)
	StyleGloire.biseau(montant)
	local valeur = Instance.new("NumberValue")
	valeur.Parent = carte
	valeur.Changed:Connect(function(v)
		montant.Text = "+" .. UI.milliers(v)
	end)
	table.insert(cartes, fente)
	return {fente = fente, carte = carte, liseret = liseret, montant = montant, valeur = valeur, n = n, couleur = couleur, niveau = niveau}
end

-- Fait sortir une carte du coffre (vol en arc depuis l'ouverture) puis lance son compteur
local function reveler(e: Elements, c: Carte, rang: number)
	local f = c.fente
	local bouche = e.bouche
	local dx = (bouche.AbsolutePosition.X + bouche.AbsoluteSize.X / 2 - (f.AbsolutePosition.X + f.AbsoluteSize.X / 2)) / math.max(f.AbsoluteSize.X, 1)
	local dy = (bouche.AbsolutePosition.Y + bouche.AbsoluteSize.Y / 2 - (f.AbsolutePosition.Y + f.AbsoluteSize.Y / 2)) / math.max(f.AbsoluteSize.Y, 1)
	local carte = c.carte
	local ech = UI.echelle(carte)
	carte.Position = UDim2.fromScale(0.5 + dx, 0.5 + dy)
	carte.Rotation = (math.random() - 0.5) * 50
	ech.Scale = 0.15
	carte.Visible = true
	local vol = ti(0.5, Enum.EasingStyle.Back)
	tw(carte, vol, {Position = UDim2.fromScale(0.5, 0.5), Rotation = 0})
	tw(ech, vol, {Scale = 1})
	UI.jouer("ouvrir", 1.5 + rang * 0.1)
	task.delay(0.42, function()
		if not carte.Parent then
			return
		end
		UI.rarete(c.liseret, c.couleur, math.max(c.niveau, 3), nil)
		UI.gerbe(f, c.couleur, 10)
		UI.jouer("metal", 0.9 + rang * 0.12)
		UI.pop(carte, 1.18)
		tw(c.valeur, ti(0.8, Enum.EasingStyle.Quad), {Value = c.n})
		task.delay(0.82, function()
			if carte.Parent then
				c.montant.Text = "+" .. UI.milliers(c.n)
				UI.pop(c.montant, 1.35)
				UI.jouer("clic", 1.3)
			end
		end)
	end)
end

local function remettre(e: Elements)
	arreter3D()
	e.bouche.Visible = false
	e.plaque.Visible = false
	if e.parure then
		e.parure:Destroy()
		e.parure = nil
	end
	e.bouton.bouton.Visible = false
	e.barreFond.Visible = false
	e.barre.Size = UDim2.fromScale(1, 1)
	for _, c in cartes do
		c:Destroy()
	end
	table.clear(cartes)
end

local function deroule(e: Elements, o: Options, maSession: number)
	local nomTheme = if THEMES[o.theme or ""] then o.theme :: string else "Defaut"
	local theme = THEMES[nomTheme]
	local actif = function()
		return ouvert and session == maSession
	end
	remettre(e)
	parer(e, Revelation.majuscules(o.titre or "Trésor"), nomTheme)
	e.sous.Text = o.sousTitre or theme.sous
	e.boucheLueur.ImageColor3 = theme.lueur
	local cs: {Carte} = {}
	local liste: {Recompense} = {}
	for _, r in o.recompenses or {} do
		if type(r) == "table" and (tonumber(r.n) or 0) > 0 then
			table.insert(liste, r)
		end
	end
	for i, r in liste do
		table.insert(cs, creerCarte(e, r, i, if #liste > 3 then 0.8 else 1)) -- cartes plus larges quand il y a la place
	end

	-- entrée : la mine s'assombrit, le rai tombe du plafond sur le coffre
	e.gui.Enabled = true
	demarrer3D(e.vp, e.monde, e.camera, nomTheme, e.fond, e.avant)
	e.voile.BackgroundTransparency = 1
	tw(e.voile, UI.DOUX, {BackgroundTransparency = 0.34})
	e.echelle.Scale = 0.86
	tw(e.echelle, ti(0.6, Enum.EasingStyle.Quart), {Scale = 1})
	for _, t in e.boucles do
		t:Play()
	end
	UI.jouer("ouvrir", 0.8)
	task.wait(0.45)

	-- anticipation : le coffre tremble de plus en plus
	for k = 1, 3 do
		if not actif() then return end
		UI.jouer("metal", 0.55 + k * 0.15)
		S.tremble.Value = 0.35 + k * 0.22
		S.coups = k
		task.wait(0.26)
		S.tremble.Value = 0
		task.wait(0.16 - k * 0.03)
	end
	if not actif() then return end

	-- ouverture : couvercle qui bascule en arrière, sursaut de lumière (puits), poussière, pièces qui sautent
	-- position à l'écran de l'ouverture du coffre 3D (pour la lueur et le départ des cartes)
	local bx, by = projeter(e.camera, e.vp, Vector3.new(0, HAUT + 0.15, 0))
	e.bouche.Position = UDim2.fromScale(bx, by)
	e.bouche.Visible = true
	tw(S.angle, ti(0.55, Enum.EasingStyle.Back), {Value = -math.rad(112)})
	S.rupture = S.t
	jaillir(nomTheme)
	UI.jouer("ouvrir", 0.6)
	impact(0.7)
	task.delay(0.1, function()
		UI.jouer("succes", 0.85)
	end)
	UI.secouer(e.coffre, 8)

	-- le panneau se déroule sous le coffre
	task.wait(0.35)
	if not actif() then return end
	e.plaque.Visible = true
	e.plaqueEchelle.Scale = 0.6
	tw(e.plaqueEchelle, ti(0.4, Enum.EasingStyle.Back), {Scale = 1})
	UI.jouer("metal", 0.7)
	task.wait(0.45)

	-- récompenses une à une
	for i, c in cs do
		if not actif() then return end
		reveler(e, c, i)
		task.wait(0.42)
	end
	task.wait(if #cs > 0 then 0.6 else 0.1)
	if not actif() then return end

	-- bouton + minuteur
	local b = e.bouton.bouton
	b.Visible = true
	UI.pop(b, 0.5)
	UI.jouer("clic", 1.1)
	pret = true
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = b
	end
	e.barreFond.Visible = true
	e.barre.Size = UDim2.fromScale(1, 1)
	tw(e.barre, ti(DUREE_AUTO, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(0, 1)})
	task.wait(DUREE_AUTO)
	if actif() then
		fermer()
	end
end

local function lancer(o: Options)
	local e = E or construire()
	if not E then
		E = e
		e.bouton.bouton.Activated:Connect(function()
			if pret then
				UI.jouer("clic", 0.9)
				fermer()
			end
		end)
	end
	ouvert = true
	pret = false
	session += 1
	Curseur.liberer("PopupCoffre", true)
	ContextActionService:BindActionAtPriority(ACTION, function(_, etat)
		if etat == Enum.UserInputState.Begin and pret then
			fermer()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Return, Enum.KeyCode.KeypadEnter, Enum.KeyCode.ButtonB)
	task.spawn(deroule, e, o, session)
end

fermer = function()
	local e = E
	if not ouvert or not e then
		return
	end
	ouvert = false
	pret = false
	session += 1
	local maSession = session
	fermeture = true
	ContextActionService:UnbindAction(ACTION)
	Curseur.liberer("PopupCoffre", false)
	if GuiService.SelectedObject == e.bouton.bouton then
		GuiService.SelectedObject = nil
	end
	-- les cartes s'envolent vers le haut (vers la bourse), puis tout s'efface
	for i, f in cartes do
		local c = f:FindFirstChild("Carte")
		if c and c:IsA("Frame") then
			tw(c, ti(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0, false, i * 0.04), {Position = UDim2.fromScale(0.5, -2.2)})
		end
	end
	UI.jouer("ouvrir", 1.3)
	tw(e.echelle, ti(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.12), {Scale = 0.8})
	tw(e.voile, ti(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.12), {BackgroundTransparency = 1})
	S.sortie = S.t -- la lumière et le coffre s'éteignent ensemble
	task.delay(0.45, function()
		if ouvert or session ~= maSession then
			return
		end
		fermeture = false
		e.gui.Enabled = false
		for _, t in e.boucles do
			t:Pause()
		end
		remettre(e)
		local suivant = table.remove(file, 1)
		if suivant then
			lancer(suivant)
		end
	end)
end

-- Affiche le pop-up (ou le met en file si un coffre est déjà affiché)
function PopupCoffre.afficher(o: Options)
	if type(o) ~= "table" then
		return
	end
	if ouvert or fermeture or #file > 0 then
		table.insert(file, o)
		return
	end
	lancer(o)
end

function PopupCoffre.fermer()
	fermer()
end

return PopupCoffre
