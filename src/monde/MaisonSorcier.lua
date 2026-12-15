--[[ Maison de Balthazar, maître des runes (14/12/2026)
	La maison existait déjà : c'est l'entrepôt ouest, près de la gare (Village.lua, modèle « Entrepot »). On la garde telle
	quelle et on l'habille : tuiles et volets violets, vitres bleutées, pierres de runes, cristaux et bannières, plus un stand
	à enseigne devant la porte, comme chez Gaspard et Liesel. Balthazar se tient derrière son comptoir.
	Appelé par Runes.server.lua au lancement, une fois la carte prête : marche aussi sur la carte figée. ]]
local O = require(script.Parent.Outils)
local B = require(script.Parent.Batiments)
local M3 = require(script.Parent.Modeles3D)
local C, M = O.C, O.M

local MaisonSorcier = {}

local VIOLET = Color3.fromRGB(92, 54, 148)
local VIOLET_SOMBRE = Color3.fromRGB(58, 36, 98)
local ROBE, ROBE_SOMBRE = Color3.fromRGB(44, 72, 150), Color3.fromRGB(32, 52, 112) -- robe bleue, comme dans son cabinet (CinematiqueRunes)
local BLEU_LUEUR = Color3.fromRGB(96, 170, 255)
local PIERRE = Color3.fromRGB(92, 88, 104)
local Y_ENSEIGNE, Z_ENSEIGNE = 11.6, -1.55 -- mêmes cotes que Village.enseigneStand

-- Teintes reprises par morceau (modèle Blender : fin du nom de la pièce ; version en blocs : nom de la pièce)
local TEINTES: {[string]: {any}} = {
	Tuiles = {Color3.fromRGB(86, 62, 132)}, TuilesClaires = {Color3.fromRGB(112, 82, 164)}, TuilesSombres = {Color3.fromRGB(60, 42, 98)},
	Toit = {Color3.fromRGB(86, 62, 132)}, Faitage = {Color3.fromRGB(60, 42, 98)},
	Volets = {Color3.fromRGB(52, 78, 138)}, Volet = {Color3.fromRGB(52, 78, 138)},
	VitreAllumee = {Color3.fromRGB(176, 130, 255)},
	Fleurs = {Color3.fromRGB(150, 90, 220)}, FleursClaires = {Color3.fromRGB(190, 170, 255)},
}

-- Signes inventés (aucune lettre réelle) : segments {x1, y1, x2, y2} dans un carré de −1 à 1
local SIGNES = {
	{{-0.6, -0.2, 0, 0.6}, {0, 0.6, 0.6, -0.2}, {-0.6, -0.8, 0, 0}, {0, 0, 0.6, -0.8}}, -- Force : double chevron
	{{0, 0.8, 0.6, 0}, {0.6, 0, 0, -0.8}, {0, -0.8, -0.6, 0}, {-0.6, 0, 0, 0.8}, {0, 0.25, 0, -0.25}}, -- Vente : losange
	{{0, 0.85, 0, -0.85}, {-0.7, 0, 0.7, 0}, {-0.35, 0.35, 0.35, -0.35}, {-0.35, -0.35, 0.35, 0.35}}, -- Chance : étoile
	{{-0.55, 0.3, -0.55, -0.7}, {-0.55, -0.7, 0.55, -0.7}, {0.55, -0.7, 0.55, 0.3}, {-0.55, 0.3, 0, 0.75}, {0, 0.75, 0.55, 0.3}}, -- Bourse : sac
}
local COULEURS = {Color3.fromRGB(255, 120, 70), Color3.fromRGB(255, 205, 80), Color3.fromRGB(96, 226, 130), BLEU_LUEUR}

-- cf : centre de la face gravée, -Z vers le spectateur
local function signe(m, cf, taille, n)
	local r = taille / 2
	for _, s in SIGNES[n] do
		local dx, dy = (s[3] - s[1]) * r, (s[4] - s[2]) * r
		O.decor(O.bloc(m, Vector3.new(math.sqrt(dx * dx + dy * dy) + 0.06, 0.12, 0.08),
			cf * CFrame.new((s[1] + s[3]) / 2 * r, (s[2] + s[4]) / 2 * r, 0) * CFrame.Angles(0, 0, math.atan2(dy, dx)), COULEURS[n], M.Neon, "Signe"))
	end
end

-- Pierre dressée à pans, gravée d'un signe
local function pierreDressee(parent, cf, h, n)
	local m = O.modele(parent, "PierreRune")
	O.bloc(m, Vector3.new(h * 0.62, h * 0.18, h * 0.5), cf * CFrame.new(0, h * 0.07, 0), PIERRE:Lerp(C.PierreFoncee, 0.5), M.Ardoise, "Socle")
	O.bloc(m, Vector3.new(h * 0.46, h * 0.78, h * 0.26), cf * CFrame.new(0, h * 0.5, 0), PIERRE, M.Ardoise, "Pierre")
	O.decor(O.bloc(m, Vector3.new(h * 0.326, h * 0.326, h * 0.255), cf * CFrame.new(0, h * 0.89, 0) * CFrame.Angles(0, 0, math.pi / 4), PIERRE, M.Ardoise, "Pointe"))
	signe(m, cf * CFrame.new(0, h * 0.56, -h * 0.14), h * 0.36, n)
	return m
end

-- Gobelet de cuivre retourné (le même que dans le tirage)
local function gobelet(m, cf)
	O.decor(O.cylindre(m, 0.16, 0.8, cf * CFrame.new(0, 0.08, 0), C.Or, M.Metal, "Bord"))
	O.decor(O.cylindre(m, 0.5, 0.72, cf * CFrame.new(0, 0.38, 0), Color3.fromRGB(181, 98, 47), M.Metal, "Gobelet"))
	O.decor(O.cylindre(m, 0.22, 0.54, cf * CFrame.new(0, 0.72, 0), Color3.fromRGB(181, 98, 47), M.Metal, "Gobelet"))
	O.decor(O.cylindre(m, 0.1, 0.34, cf * CFrame.new(0, 0.9, 0), C.Or, M.Metal, "Pied"))
end

local function enseigne(parent, e, texte, l)
	local g = O.modele(parent, "EnseigneRunes")
	for _, x in {-l / 2, l / 2} do
		O.bloc(g, Vector3.new(0.7, Y_ENSEIGNE + 1.9, 0.7), e * CFrame.new(x, (Y_ENSEIGNE + 1.9) / 2, -1.2), C.BoisFonce, M.Bois, "PoteauEnseigne")
		O.decor(O.bloc(g, Vector3.new(0.8, 0.8, 0.8), e * CFrame.new(x, Y_ENSEIGNE + 2.4, -1.2) * CFrame.Angles(math.pi / 4, 0, math.pi / 4), C.CristalViolet, M.Neon, "Pommeau"))
	end
	local planche = O.bloc(g, Vector3.new(l + 1.6, 2.7, 0.45), e * CFrame.new(0, Y_ENSEIGNE, Z_ENSEIGNE), C.BoisFonce, M.Planches, "Enseigne")
	O.texte(planche, Enum.NormalId.Front, texte)
	for _, y in {Y_ENSEIGNE - 1.5, Y_ENSEIGNE + 1.5} do
		O.decor(O.bloc(g, Vector3.new(l + 2, 0.32, 0.6), e * CFrame.new(0, y, Z_ENSEIGNE), VIOLET, M.Tissu, "Lisere"))
	end
	for _, s in {-1, 1} do
		O.decor(O.bloc(g, Vector3.new(1.3, 0.18, 0.18), e * CFrame.new(s * (l / 2 + 0.55), Y_ENSEIGNE - 0.35, -1.4), C.Fer, M.Metal, "Bras"))
		B.suspension(g, (e * CFrame.new(s * (l / 2 + 1.1), Y_ENSEIGNE - 0.4, -1.4)).Position, 0.8, C.CristalViolet, 16)
	end
end

-- Chapeau pointu et bâton de cristal, ajoutés au nain. Dans les groupes « Tete » et « Buste » : ils suivent ses mouvements.
local function habiller(pnj, cf)
	local tete, buste = pnj:FindFirstChild("Tete"), pnj:FindFirstChild("Buste")
	local crane = tete and (tete:FindFirstChild("Gaspard_Tete_Peau") or tete:FindFirstChildWhichIsA("BasePart")) or pnj:FindFirstChild("Head")
	if not crane then return end
	local parent = tete or pnj
	local t = CFrame.new(crane.Position) * cf.Rotation * CFrame.new(0, 0.4, 0.08)
	O.decor(O.cylindre(parent, 0.12, 2.75, t, ROBE_SOMBRE, M.Tissu, "ChapeauBord"))
	O.decor(O.cylindre(parent, 0.28, 1.74, t * CFrame.new(0, 0.18, 0), C.Or, M.Metal, "ChapeauRuban"))
	local c = t * CFrame.new(0, 0.1, 0)
	for k = 0, 9 do -- cône en anneaux, qui se courbe vers l'arrière
		c *= CFrame.new(0, 0.24, 0) * CFrame.Angles(math.rad(if k > 2 then 5 else 1), 0, math.rad(if k > 4 then -5 else 0))
		O.decor(O.cylindre(parent, 0.28, 1.64 - k * 0.16, c, ROBE, M.Tissu, "Chapeau"))
	end
	O.decor(O.ellipsoide(parent, Vector3.new(0.3, 0.3, 0.3), c * CFrame.new(0, 0.22, 0), C.Or, M.Metal, "ChapeauBout"))
	O.decor(O.bloc(parent, Vector3.new(0.34, 0.34, 0.12), t * CFrame.new(0, 0.2, -0.9) * CFrame.Angles(0, 0, math.pi / 4), BLEU_LUEUR, M.Neon, "ChapeauGemme"))
	-- la hache de Gaspard devient un bâton : lames retirées, cristal à la place
	local lames = buste and buste:FindFirstChild("Gaspard_Buste_Metal")
	if lames then
		local p = CFrame.new(lames.Position) * cf.Rotation
		for _, nom in {"Gaspard_Buste_Metal", "Gaspard_Buste_Acier"} do
			local piece = buste:FindFirstChild(nom)
			if piece then piece:Destroy() end
		end
		for k, a in {0, 0.6, -0.6} do
			O.decor(O.bloc(buste, Vector3.new(0.34, if k == 1 then 1.5 else 0.9, 0.34), p * CFrame.Angles(0, 0.5, a - 0.5) * CFrame.new(0, if k == 1 then 0.45 else 0.35, 0),
				C.CristalViolet, if k == 1 then M.Neon else M.Verre, "BatonCristal"))
		end
	end
	-- le nom passe au-dessus du chapeau
	local nom = crane:FindFirstChild("Etiquette")
	if nom and nom:IsA("BillboardGui") then nom.StudsOffset = Vector3.new(0, 3.4, 0) end
end

local function trouverMaison(village)
	local choix
	for _, d in village:GetDescendants() do
		if d:IsA("Model") and d.Name == "Entrepot" and typeof(d:GetAttribute("Accueil")) == "Vector3" then
			if not choix or d:GetAttribute("Accueil").X < choix:GetAttribute("Accueil").X then choix = d end
		end
	end
	return choix
end

-- Renvoie le PNJ (attribut Service = "Runes") et sa place au sol, ou nil si la maison est introuvable
function MaisonSorcier.construire(village): (Model?, CFrame?)
	local ancien = village:FindFirstChild("MaisonSorcier")
	if ancien then ancien:Destroy() end
	local maison = trouverMaison(village)
	if not maison then
		warn("[MaisonSorcier] entrepôt ouest introuvable : pas de maître des runes")
		return nil
	end

	-- ===== La maison : mêmes murs, nouvelles couleurs =====
	for _, p in maison:GetDescendants() do
		if p:IsA("BasePart") then
			local t = TEINTES[p.Name] or TEINTES[M3.teinte(p)]
			if t then p.Color = t[1] end
		elseif p:IsA("PointLight") then
			p.Color = Color3.fromRGB(186, 150, 255)
		end
	end

	-- ===== Le stand, devant la porte (la façade regarde l'avenue, vers l'est) =====
	local accueil = maison:GetAttribute("Accueil")
	local centre = Vector3.new(accueil.X + 3, 0, accueil.Z) -- façade à 6,4 studs derrière, comme les autres boutiques
	local filtre = RaycastParams.new()
	filtre.RespectCanCollide = true
	filtre.FilterType = Enum.RaycastFilterType.Include
	filtre.FilterDescendantsInstances = {workspace.Terrain}
	local sol = workspace:Raycast(centre + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), filtre)
	local y = if sol and math.abs(sol.Position.Y) < 6 then sol.Position.Y else 0.2
	local e = CFrame.lookAt(Vector3.new(centre.X, y, centre.Z), Vector3.new(centre.X + 10, y, centre.Z)) -- -Z = l'avant

	-- place nette : caisse de l'entrepôt contre le poteau, lampadaires d'allée et végétation sous le stand
	local vus = {}
	for _, p in workspace:GetPartBoundsInBox(e * CFrame.new(0, 5, 1.5), Vector3.new(25, 9, 9)) do
		local a = p
		while a.Parent and a.Parent ~= village and a.Parent.Parent ~= village and a.Parent ~= workspace do a = a.Parent end
		if vus[a] or not a:IsA("Model") or a == maison or not a:IsDescendantOf(village) then continue end
		vus[a] = true
		local _, taille = a:GetBoundingBox()
		if math.max(taille.X, taille.Z) > 12 then continue end -- bâtiment ou grand ensemble : on n'y touche pas
		local dossier = a.Parent.Name
		if a.Name == "Caisse" or a.Name == "Tonneau" or dossier == "Nature" or dossier == "Bosquets" then
			a:Destroy()
		elseif a:FindFirstChildWhichIsA("Light", true) then -- lampadaire : on l'écarte sur le côté, il éclaire toujours
			local l = e:PointToObjectSpace(a:GetPivot().Position)
			if math.abs(l.X) < 7.4 then
				a:PivotTo(a:GetPivot() + e:VectorToWorldSpace(Vector3.new((if l.X >= 0 then 8.6 else -8.6) - l.X, 0, math.min(l.Z, -0.8) - l.Z)))
			end
		end
	end

	local m = O.modele(village, "MaisonSorcier")
	B.echoppe(m, e, 10, VIOLET)
	enseigne(m, e, "MAÎTRE DES RUNES", 10)
	-- tapis du comptoir, trois gobelets et quelques runes
	O.decor(O.bloc(m, Vector3.new(5.6, 0.08, 2.9), e * CFrame.new(0, 3.6, 0), VIOLET_SOMBRE, M.Tissu, "Tapis"))
	O.decor(O.bloc(m, Vector3.new(5.6, 1.5, 0.08), e * CFrame.new(0, 2.85, -1.46), VIOLET_SOMBRE, M.Tissu, "Tapis"))
	signe(m, e * CFrame.new(0, 2.85, -1.52), 1, 3)
	for k = -1, 1 do
		gobelet(m, e * CFrame.new(k * 1.5, 3.64, -0.2))
	end
	for k, x in {-4.2, 4.2} do
		local pierre = e * CFrame.new(x, 4.15, 0) * CFrame.Angles(0, -x * 0.06, 0)
		O.decor(O.bloc(m, Vector3.new(0.9, 1.2, 0.35), pierre, PIERRE, M.Ardoise, "Rune"))
		signe(m, pierre * CFrame.new(0, 0, -0.2), 0.8, if k == 1 then 1 else 4)
	end

	-- de chaque côté : grande pierre gravée et cristaux ; bannières sur mât
	for s = -1, 1, 2 do
		pierreDressee(m, e * CFrame.new(s * 8.6, 0, 2.6) * CFrame.Angles(0, s * 0.22, 0), 5, if s < 0 then 2 else 4)
		B.cristal(m, e * CFrame.new(s * 6.9, 0, 4.6), 2.6, C.CristalViolet, Random.new(7 + s), 14)
		local mat = e * CFrame.new(s * 11, 0, 4.4)
		O.bloc(m, Vector3.new(0.45, 10, 0.45), mat * CFrame.new(0, 5, 0), C.BoisFonce, M.Bois, "Mat")
		O.decor(O.bloc(m, Vector3.new(2.6, 0.22, 0.22), mat * CFrame.new(0, 9.4, -0.3), C.BoisFonce, M.Bois, "Traverse"))
		O.decor(O.bloc(m, Vector3.new(2.2, 4.6, 0.12), mat * CFrame.new(0, 7, -0.35), VIOLET, M.Tissu, "Banniere"))
		O.decor(O.bloc(m, Vector3.new(2.2, 0.3, 0.14), mat * CFrame.new(0, 4.7, -0.35), C.Or, M.Tissu, "Galon"))
		signe(m, mat * CFrame.new(0, 7.1, -0.46), 1.4, if s < 0 then 1 else 3)
	end

	-- cristal qui flotte au-dessus de l'enseigne : le repère du maître des runes, visible depuis la gare
	local flottant = O.modele(m, "CristalRunes")
	local coeur = O.decor(O.bloc(flottant, Vector3.new(1.3, 1.3, 1.3), e * CFrame.new(0, 16.4, Z_ENSEIGNE) * CFrame.Angles(math.rad(45), 0, math.rad(35)), C.CristalViolet, M.Neon, "Coeur"))
	for k = 1, 3 do
		local a = k / 3 * math.pi * 2
		O.decor(O.bloc(flottant, Vector3.new(0.4, 0.6, 0.18), e * CFrame.new(math.cos(a) * 1.7, 16.4, Z_ENSEIGNE + math.sin(a) * 1.7), BLEU_LUEUR, M.Neon, "Eclat"))
	end
	flottant.PrimaryPart = coeur
	flottant:SetAttribute("Amplitude", 0.4)
	O.lumiere(coeur, C.CristalViolet, 1.4, 22)
	O.lucioles(coeur, C.CristalViolet, 3)
	O.tag(O.atomique(flottant), "Flottant")

	-- ===== Balthazar =====
	local place = e * CFrame.new(0, 0, 2.6)
	local pnj = B.pnj(m, place, "Balthazar", "Maître des runes", {
		modele = "Gaspard", haut = ROBE, bas = Color3.fromRGB(30, 40, 78), bottes = Color3.fromRGB(48, 36, 52),
		barbe = Color3.fromRGB(232, 230, 236), cheveux = Color3.fromRGB(222, 220, 228), peau = Color3.fromRGB(232, 188, 162),
		fourrure = Color3.fromRGB(206, 200, 222), lueur = BLEU_LUEUR, ceinture = Color3.fromRGB(60, 40, 84),
		tablier = ROBE_SOMBRE, barbeLongue = true, avatar = false,
	})
	pnj:SetAttribute("Service", "Runes")
	habiller(pnj, place)
	return pnj, place
end

return MaisonSorcier
