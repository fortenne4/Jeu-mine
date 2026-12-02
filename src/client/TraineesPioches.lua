--!strict
-- Traînées et particules du coup de pioche (02/12), propres à chaque pioche, d'après la maquette validée
-- (traînées des pioches : pousse et fleurs du Bûcheron, silex, vert-de-gris du Cuivre, lave du Volcan,
-- plumes de la Céleste, éclats violets du Néant, gemmes de la Légende…).
-- Appelé par PiocheAnimation.client pour tous les persos visibles (joueur local et relais CoupPioche) :
--   preparer(outil) au début du geste, activer(etat, on) pendant la frappe, suivre(etat, dt) le long du geste,
--   impact(etat, perso) au moment où la pointe touche (T_IMPACT).
-- Tout est local à l'écran (aucun asset importé) : traînées = Trail, particules = petits blocs voxel
-- (Parts ancrées animées ici), donc visibles par tous les collaborateurs.
-- Réglages : STYLES ci-dessous, mêmes chiffres que la maquette (pixels), convertis par PX (1 stud ≈ 36 px).

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local TraineesPioches = {}

local PX = 1 / 36 -- maquette (pixels) → studs
local MAX_PARTICULES = 260 -- plafond pour tout l'écran

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local function hexs(t: {string}): {Color3}
	local r = {}
	for i, h in t do
		r[i] = hex(h)
	end
	return r
end

type Emission = {
	forme: string, couleurs: {Color3}, n: number?, le: number?, vitesse: number, gravite: number,
	taille: number, vie: number, balance: number?, lueur: boolean?, sombre: boolean?,
}
type Style = {ext: Color3, coeur: Color3, bord: Color3?, alpha: number, vie: number, large: number, parts: {Emission}}

local function E(forme: string, couleurs: {string}, o: {[string]: any}): Emission
	local e = table.clone(o) :: any
	e.forme, e.couleurs = forme, hexs(couleurs)
	return e
end

-- clé = id de la pioche (Pioches.lua) ; ext / coeur / bord = couleurs de la traînée (bord : fil fin à la pointe)
-- alpha = opacité, vie = durée (s), large = hauteur de la bande (0..1) ; parts : n = au coup, le = le long du geste
local STYLES: {[string]: Style} = {
	Bois = {ext = rgb(150, 112, 72), coeur = rgb(176, 214, 120), alpha = 0.34, vie = 0.13, large = 0.5, parts = {
		E("herbe", {"#5fbf3a", "#86d94e", "#3f9a2c"}, {n = 6, vitesse = 150, gravite = 260, taille = 7, vie = 0.8, balance = 1}),
		E("feuille", {"#6fcf45", "#9be06a"}, {n = 2, vitesse = 110, gravite = 70, taille = 5, vie = 1.1, balance = 2}),
		E("petale", {"#fff6f0", "#ffe36a", "#ffb3d1"}, {n = 3, vitesse = 100, gravite = 60, taille = 3.2, vie = 1.1, balance = 2}),
		E("copeau", {"#9c7448", "#c49a62"}, {n = 3, vitesse = 130, gravite = 520, taille = 4, vie = 0.5}),
	}},
	Pierre = {ext = rgb(150, 150, 156), coeur = rgb(226, 222, 208), alpha = 0.38, vie = 0.12, large = 0.5, parts = {
		E("eclat", {"#5f5d63", "#8c8a90", "#b4b2b8"}, {n = 6, vitesse = 160, gravite = 560, taille = 5, vie = 0.55}),
		E("etincelle", {"#ffe28a", "#fff4c8"}, {n = 3, vitesse = 270, gravite = 420, taille = 7, vie = 0.3}),
		E("fumee", {"#9a978f"}, {n = 2, vitesse = 35, gravite = -15, taille = 9, vie = 0.6}),
	}},
	Cuivre = {ext = rgb(255, 138, 58), coeur = rgb(255, 214, 170), bord = rgb(70, 200, 170), alpha = 0.5, vie = 0.14, large = 0.55, parts = {
		E("etincelle", {"#ff8a3a", "#ffd2a0"}, {n = 6, vitesse = 280, gravite = 480, taille = 8, vie = 0.32}),
		E("copeau", {"#3fb59a", "#5fd0b4", "#2e8f7a"}, {n = 5, vitesse = 140, gravite = 380, taille = 3.5, vie = 0.7}),
	}},
	Fer = {ext = rgb(120, 130, 150), coeur = rgb(255, 255, 255), alpha = 0.55, vie = 0.14, large = 0.45, parts = {
		E("etincelle", {"#ffffff", "#cfe0ff"}, {n = 9, vitesse = 330, gravite = 520, taille = 9, vie = 0.3}),
		E("copeau", {"#3a3d44", "#5a5e68"}, {n = 4, vitesse = 150, gravite = 600, taille = 2.6, vie = 0.5}),
	}},
	Quartz = {ext = rgb(255, 95, 176), coeur = rgb(255, 224, 240), alpha = 0.6, vie = 0.15, large = 0.6, parts = {
		E("eclat", {"#ff7fc0", "#ffb3da", "#ffe0f0"}, {n = 7, vitesse = 220, gravite = 420, taille = 6, vie = 0.55, lueur = true}),
		E("etoile", {"#b46cff", "#d9b0ff"}, {n = 2, vitesse = 60, gravite = 0, taille = 7, vie = 0.5}),
	}},
	Givre = {ext = rgb(56, 182, 255), coeur = rgb(232, 249, 255), alpha = 0.6, vie = 0.16, large = 0.6, parts = {
		E("eclat", {"#bfe8ff", "#8fd0ff", "#ffffff"}, {n = 5, vitesse = 210, gravite = 460, taille = 5, vie = 0.5, lueur = true}),
		E("flocon", {"#e8f9ff", "#9fdcff"}, {n = 5, vitesse = 100, gravite = 50, taille = 6, vie = 1, balance = 1.5}),
		E("fumee", {"#cdefff"}, {n = 2, vitesse = 30, gravite = 10, taille = 10, vie = 0.7}),
	}},
	Volcan = {ext = rgb(40, 26, 22), coeur = rgb(255, 120, 20), bord = rgb(255, 220, 110), alpha = 0.75, vie = 0.17, large = 0.65, parts = {
		E("goutte", {"#ff7a10", "#ffb020", "#ffd36a"}, {n = 4, vitesse = 140, gravite = 520, taille = 3.5, vie = 0.7, lueur = true}),
		E("braise", {"#ff6a00", "#ffd36a", "#ff9a2a"}, {n = 6, vitesse = 140, gravite = -160, taille = 2.6, vie = 0.8}),
		E("eclat", {"#1e1716", "#352a26"}, {n = 3, vitesse = 150, gravite = 560, taille = 4, vie = 0.5}),
		E("braise", {"#ffb040"}, {le = 0.45, vitesse = 30, gravite = -120, taille = 2, vie = 0.5}),
	}},
	Celeste = {ext = rgb(255, 191, 46), coeur = rgb(255, 252, 240), alpha = 0.7, vie = 0.18, large = 0.65, parts = {
		E("plume", {"#ffffff", "#f4f0e6"}, {n = 2, vitesse = 90, gravite = 40, taille = 8, vie = 1.4, balance = 3}),
		E("etoile", {"#ffd36a", "#fff6d6"}, {n = 5, vitesse = 90, gravite = -20, taille = 5, vie = 0.8}),
		E("point", {"#fff1b8"}, {le = 0.6, vitesse = 20, gravite = -10, taille = 2, vie = 0.5, lueur = true}),
	}},
	Demon = {ext = rgb(30, 4, 6), coeur = rgb(255, 42, 26), bord = rgb(255, 150, 90), alpha = 0.8, vie = 0.18, large = 0.7, parts = {
		E("flamme", {"#ff2a1a", "#ff6a3a"}, {n = 4, vitesse = 90, gravite = -140, taille = 5, vie = 0.55}),
		E("braise", {"#ff2a1a", "#ffb070"}, {n = 5, vitesse = 160, gravite = -120, taille = 2.6, vie = 0.7}),
		E("copeau", {"#141012", "#2a2024"}, {n = 5, vitesse = 90, gravite = 90, taille = 3, vie = 1, balance = 1.5, sombre = true}),
	}},
	Neant = {ext = rgb(10, 2, 18), coeur = rgb(162, 59, 255), bord = rgb(255, 138, 242), alpha = 0.85, vie = 0.2, large = 0.75, parts = {
		E("eclat", {"#a23bff", "#c77dff"}, {n = 5, vitesse = 110, gravite = -30, taille = 4.5, vie = 1, lueur = true, balance = 1}),
		E("point", {"#a23bff", "#c77dff", "#ff8af2"}, {n = 7, vitesse = 110, gravite = -40, taille = 2.2, vie = 0.9, lueur = true}),
		E("onde", {"#ff8af2"}, {n = 1, vitesse = 0, gravite = 0, taille = 6, vie = 0.45}),
		E("point", {"#b45cff"}, {le = 0.8, vitesse = 35, gravite = -30, taille = 1.8, vie = 0.6, lueur = true}),
	}},
	Legende = {ext = rgb(255, 190, 70), coeur = rgb(240, 244, 255), bord = rgb(134, 236, 255), alpha = 0.8, vie = 0.2, large = 0.75, parts = {
		E("gemme", {"#ff3a4a", "#3ad06a", "#3a8aff"}, {n = 6, vitesse = 170, gravite = 300, taille = 3.6, vie = 0.8, lueur = true}),
		E("etoile", {"#ffd36a", "#fff3c4"}, {n = 5, vitesse = 110, gravite = -10, taille = 6, vie = 0.8}),
		E("onde", {"#fff3c4"}, {n = 1, vitesse = 0, gravite = 0, taille = 5, vie = 0.35}),
		E("point", {"#e6f4ff"}, {le = 0.6, vitesse = 20, gravite = -10, taille = 2, vie = 0.5, lueur = true}),
	}},
}
TraineesPioches.STYLES = STYLES

-- ================= Particules (petits blocs) =================

local dossier: Folder? = nil
local function conteneur(): Folder
	if dossier and dossier.Parent then
		return dossier
	end
	local f = Instance.new("Folder")
	f.Name = "VFXPioches"
	f.Parent = Workspace
	dossier = f
	return f
end

local function piece(taille: Vector3, couleur: Color3, neon: boolean, boule: boolean?, coin: boolean?): BasePart
	local p: BasePart
	if coin then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if boule then
			q.Shape = Enum.PartType.Ball
		end
		p = q
	end
	p.Size = taille
	p.Color = couleur
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Massless = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

type Morceau = {p: BasePart, off: CFrame, taille: Vector3, transp: number}
type Particule = {
	morceaux: {Morceau}, pos: Vector3, vel: Vector3, acc: Vector3, age: number, vie: number,
	rot: CFrame, rotVel: Vector3, balance: number, phase: number, axe: Vector3,
	oriente: boolean, grandit: boolean, scintille: boolean, retrecit: boolean, onde: number?,
}

local actives: {Particule} = {}

local function hasard(a: number, b: number): number
	return a + math.random() * (b - a)
end

local function morceau(p: BasePart, off: CFrame?, transp: number?): Morceau
	p.Transparency = transp or 0
	return {p = p, off = off or CFrame.identity, taille = p.Size, transp = transp or 0}
end

-- Construit les blocs d'une particule selon sa forme (k = taille de la maquette en studs)
local function construireForme(forme: string, c: Color3, k: number, lueur: boolean): ({Morceau}, {[string]: boolean})
	local m: {Morceau} = {}
	local f: {[string]: boolean} = {}
	if forme == "herbe" then
		table.insert(m, morceau(piece(Vector3.new(0.05, k * 1.3, 0.05), c, false)))
	elseif forme == "feuille" then
		table.insert(m, morceau(piece(Vector3.new(k * 1.6, 0.03, k * 0.75), c, false)))
	elseif forme == "petale" then
		table.insert(m, morceau(piece(Vector3.new(k * 1.7, 0.035, k * 1.7), c, false)))
		table.insert(m, morceau(piece(Vector3.new(k * 0.7, 0.06, k * 0.7), rgb(255, 210, 58), false)))
	elseif forme == "copeau" then
		table.insert(m, morceau(piece(Vector3.new(k * 1.1, k * 0.5, k * 0.7), c, lueur)))
	elseif forme == "eclat" then
		table.insert(m, morceau(piece(Vector3.new(k * 0.55, k * 1.3, k * 0.85), c, lueur, false, true)))
	elseif forme == "etincelle" then
		table.insert(m, morceau(piece(Vector3.new(0.04, 0.04, k * 1.2), c, true)))
		f.oriente = true
	elseif forme == "point" then
		table.insert(m, morceau(piece(Vector3.one * k * 1.6, c, true, true)))
		f.retrecit = true
	elseif forme == "braise" then
		table.insert(m, morceau(piece(Vector3.one * k * 1.4, c, true, true)))
		f.scintille, f.retrecit = true, true
	elseif forme == "fumee" then
		table.insert(m, morceau(piece(Vector3.one * k * 1.6, c, false, true), nil, 0.72))
		f.grandit = true
	elseif forme == "etoile" then
		local l, e = k * 1.5, 0.035
		table.insert(m, morceau(piece(Vector3.new(l, e, e), c, true)))
		table.insert(m, morceau(piece(Vector3.new(e, l, e), c, true)))
		table.insert(m, morceau(piece(Vector3.new(e, e, l), c, true)))
		f.retrecit = true
	elseif forme == "flocon" then
		for i = 0, 2 do
			table.insert(m, morceau(piece(Vector3.new(k * 1.2, 0.03, 0.03), c, true), CFrame.Angles(0, 0, i * math.pi / 3)))
		end
	elseif forme == "plume" then
		table.insert(m, morceau(piece(Vector3.new(k * 0.4, 0.025, k * 2), c, false)))
		table.insert(m, morceau(piece(Vector3.new(0.025, 0.04, k * 2.3), rgb(214, 182, 96), false)))
	elseif forme == "goutte" then
		table.insert(m, morceau(piece(Vector3.new(k * 0.9, k * 0.9, k * 1.6), c, true, true)))
		f.oriente = true
	elseif forme == "flamme" then
		table.insert(m, morceau(piece(Vector3.new(k * 0.9, k * 1.6, k * 0.9), c, true, true)))
		table.insert(m, morceau(piece(Vector3.one * k * 0.5, rgb(255, 208, 138), true, true), CFrame.new(0, -k * 0.2, 0)))
		f.retrecit = true
	elseif forme == "gemme" then
		table.insert(m, morceau(piece(Vector3.one * k * 0.9, c, true), CFrame.Angles(math.pi / 4, 0, math.pi / 4)))
	elseif forme == "onde" then
		for i = 1, 14 do
			table.insert(m, morceau(piece(Vector3.new(0.07, 0.05, 0.16), c, true)))
		end
		f.onde = true
	end
	return m, f
end

local function emettre(em: Emission, pos: Vector3, nombre: number, haut: Vector3?, arriere: Vector3?)
	local parent = conteneur()
	for _ = 1, nombre do
		if #actives >= MAX_PARTICULES then
			return
		end
		local c = em.couleurs[math.random(1, #em.couleurs)]
		local k = em.taille * PX * hasard(0.75, 1.2)
		local morceaux, f = construireForme(em.forme, c, k, em.lueur == true)
		-- direction : au coup, gerbe vers le haut et vers le joueur ; le long du geste, n'importe où
		local dir: Vector3
		if haut then
			local a = hasard(0, math.pi * 2)
			local ouverture = hasard(0.15, 1.1)
			local lateral = Vector3.new(math.cos(a), 0, math.sin(a)) * math.sin(ouverture)
			dir = (haut * math.cos(ouverture) + lateral + (arriere or Vector3.zero) * 0.45).Unit
		else
			dir = Vector3.new(hasard(-1, 1), hasard(-1, 1), hasard(-1, 1))
			dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.yAxis
		end
		local a = hasard(0, math.pi * 2)
		local part: Particule = {
			morceaux = morceaux, pos = pos, vel = dir * em.vitesse * PX * hasard(0.45, 1),
			acc = Vector3.new(0, -em.gravite * PX, 0), age = 0, vie = em.vie * hasard(0.7, 1.1),
			rot = CFrame.Angles(hasard(0, 6.28), hasard(0, 6.28), hasard(0, 6.28)),
			rotVel = Vector3.new(hasard(-6, 6), hasard(-6, 6), hasard(-6, 6)),
			balance = em.balance or 0, phase = hasard(0, 6.28), axe = Vector3.new(math.cos(a), 0, math.sin(a)),
			oriente = f.oriente == true, grandit = f.grandit == true, scintille = f.scintille == true,
			retrecit = f.retrecit == true, onde = if f.onde then k else nil,
		}
		if part.onde then
			part.vel = Vector3.zero
			part.rot = CFrame.identity
		end
		for _, mo in morceaux do
			mo.p.CFrame = CFrame.new(pos)
			mo.p.Parent = parent
		end
		table.insert(actives, part)
	end
end

local function detruire(p: Particule)
	for _, mo in p.morceaux do
		mo.p:Destroy()
	end
end

RunService.RenderStepped:Connect(function(dt: number)
	if #actives == 0 then
		return
	end
	dt = math.min(dt, 0.1)
	local i = 1
	while i <= #actives do
		local p = actives[i]
		p.age += dt
		if p.age >= p.vie then
			detruire(p)
			actives[i] = actives[#actives]
			actives[#actives] = nil
			continue
		end
		local rel = p.age / p.vie
		local v = p.vel + p.acc * dt
		-- freinage : fort à l'horizontale, plus doux à la verticale (comme la maquette)
		local fh, fv = 0.25 ^ dt, 0.6 ^ dt
		v = Vector3.new(v.X * fh, v.Y * fv, v.Z * fh)
		p.vel = v
		local balancement = p.axe * math.sin(p.age * 7 + p.phase) * p.balance * 18 * PX
		p.pos += (v + balancement) * dt
		if p.balance > 0 then
			p.rot *= CFrame.Angles(math.sin(p.age * 5 + p.phase) * 2.5 * dt, 0, math.cos(p.age * 4 + p.phase) * 2 * dt)
		elseif not p.oriente and not p.onde then
			p.rot *= CFrame.Angles(p.rotVel.X * dt, p.rotVel.Y * dt, p.rotVel.Z * dt)
		end
		local base = CFrame.new(p.pos)
		if p.oriente and v.Magnitude > 0.05 then
			base = CFrame.lookAt(p.pos, p.pos + v)
		else
			base *= p.rot
		end
		local fondu = rel * rel
		local echelle = if p.grandit then 1 + rel * 1.4 elseif p.retrecit then 1 - rel * 0.5 else 1
		for j, mo in p.morceaux do
			local t = mo.transp + (1 - mo.transp) * fondu
			if p.scintille then
				t = math.max(t, 1 - (0.6 + 0.4 * math.sin(p.age * 40 + p.phase)))
			end
			mo.p.Transparency = t
			if echelle ~= 1 then
				mo.p.Size = mo.taille * echelle
			end
			if p.onde then
				-- anneau de petits blocs qui s'ouvre au point d'impact
				local r = (p.onde :: number) + rel * 26 * PX
				local a = (j / #p.morceaux) * math.pi * 2
				mo.p.CFrame = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r)
			else
				mo.p.CFrame = base * mo.off
			end
		end
		i += 1
	end
end)

-- ================= Traînées =================

export type Etat = {style: Style, pointe: Attachment, trails: {Trail}, perso: Model?}
local parOutil: {[Instance]: Etat} = setmetatable({}, {__mode = "k"}) :: any

local function nouvelleTrainee(handle: BasePart, a0: Attachment, posA1: Vector3, couleur: Color3, alpha: number,
	vie: number, lumineuse: boolean, nom: string): Trail
	local a1 = Instance.new("Attachment")
	a1.Name = "VFX_" .. nom
	a1.Position = posA1
	a1.Parent = handle
	local tr = Instance.new("Trail")
	tr.Name = "VFX_" .. nom
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(couleur)
	tr.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1 - alpha),
		NumberSequenceKeypoint.new(0.6, 1 - alpha * 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	tr.WidthScale = NumberSequence.new(1, 0.35)
	tr.Lifetime = vie
	tr.MinLength = 0.02
	tr.LightEmission = if lumineuse then 1 else 0
	tr.LightInfluence = if lumineuse then 0 else 1
	tr.FaceCamera = true
	tr.Enabled = false
	tr.Parent = handle
	return tr
end

-- Prépare (une fois par outil) les traînées de la pioche ; nil si la pioche n'a pas de style (ancienne traînée gardée)
function TraineesPioches.preparer(outil: Instance): Etat?
	local deja = parOutil[outil]
	if deja and deja.pointe.Parent then
		return deja
	end
	local style = STYLES[tostring(outil:GetAttribute("PiocheId"))]
	local handle = outil:FindFirstChild("Handle")
	if not style or not handle or not handle:IsA("BasePart") then
		return nil
	end
	local ancienne = handle:FindFirstChild("TraineePioche")
	if not ancienne or not ancienne:IsA("Trail") or not ancienne.Attachment0 or not ancienne.Attachment1 then
		return nil
	end
	ancienne.Enabled = false
	local pointe = ancienne.Attachment0 :: Attachment
	local pP, pT = pointe.Position, (ancienne.Attachment1 :: Attachment).Position
	-- bande « large » ≈ 1 stud au maximum : petite traînée au bout du fer, pas tout le geste
	local k = math.clamp(style.large * 0.55, 0.1, 0.8)
	local sombre = style.ext.R + style.ext.G + style.ext.B < 0.6
	local trails = {
		nouvelleTrainee(handle, pointe, pP:Lerp(pT, k), style.ext, style.alpha, style.vie, not sombre, "Bande"),
		nouvelleTrainee(handle, pointe, pP:Lerp(pT, k * 0.45), style.coeur, style.alpha * 0.9, style.vie, true, "Coeur"),
	}
	if style.bord then
		table.insert(trails, nouvelleTrainee(handle, pointe, pP:Lerp(pT, k * 0.12), style.bord, style.alpha, style.vie, true, "Fil"))
	end
	local etat: Etat = {style = style, pointe = pointe, trails = trails, perso = nil}
	parOutil[outil] = etat
	return etat
end

function TraineesPioches.activer(etat: Etat?, on: boolean)
	if not etat then
		return
	end
	for _, tr in etat.trails do
		if tr.Parent then
			tr.Enabled = on
		end
	end
end

-- Pendant la frappe : quelques particules qui s'échappent du fer (emissions « le », probabilité par image à 60 i/s)
function TraineesPioches.suivre(etat: Etat?, dt: number)
	if not etat or not etat.pointe.Parent then
		return
	end
	for _, em in etat.style.parts do
		if em.le and math.random() < em.le * dt * 60 then
			emettre(em, etat.pointe.WorldPosition, 1)
		end
	end
end

-- Au moment où la pointe touche : la gerbe propre à la pioche
function TraineesPioches.impact(etat: Etat?, perso: Model?)
	if not etat or not etat.pointe.Parent then
		return
	end
	local pos = etat.pointe.WorldPosition
	local arriere = Vector3.zero
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if racine and racine:IsA("BasePart") then
		local d = racine.Position - pos
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 1e-3 then
			arriere = d.Unit
		end
	end
	for _, em in etat.style.parts do
		if em.n then
			emettre(em, pos, em.n, Vector3.yAxis, arriere)
		end
	end
end

return TraineesPioches
