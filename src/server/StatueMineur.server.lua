-- Statue du roi des mineurs : un nain en bronze couronné qui lève sa pioche dorée, sur un socle de pierre posé
-- sur une plateforme, dans l'herbe à l'ouest de l'avenue de la gare (entre ses deux lampadaires). Quatre lanternes
-- sur des bornes de pierre l'éclairent la nuit (lueur + projecteur tourné vers la statue).
-- Le nain sculpté et les pièces d'or viennent de blender/statue_roi.py (assets/StatueRoi.fbx), ou de sa v2 modelée et allégée
-- blender/statue_roi_v2_jeu.py (assets/StatueRoiV2.fbx, avec les grappes de cristaux) : MeshParts « RoiNain_… »
-- importées dans ServerStorage › Modeles3D). Sans cet import, l'ancien nain en blocs est construit à la place.
local POSITION = Vector3.new(-22, 0, -66)   -- x, z au sol (la hauteur est lue sur le terrain)
local PLATEFORME = 0.5                       -- épaisseur de la plateforme sous le socle (le socle monte d'autant)
local LARGEUR_PLATEFORME = 9                 -- la marche du socle fait 8 de large
-- Boîte englobante du modèle 3D dans son repère Blender (pieds du nain à l'origine), affichée par statue_roi.py :
-- de y = -4,712 (pièces sur la plateforme) à y = 12,989 (pointe de la pioche). Sert à le recaler et à le mettre à l'échelle.
local HAUTEUR_MODELE = 12.989 + 4.712
local PIEDS_AU_DESSUS_DU_BAS = 4.712
local VERSION_STATUE = 3                     -- 2 : plateforme + nain sculpté (16/12) ; 3 : nain modelé v2 + grappes de cristaux (18/12)
local REGARD = Vector3.new(0, 0, -66)       -- la statue regarde l'avenue
local COULEUR_BRONZE = Color3.fromRGB(150, 108, 62)
local COULEUR_BRONZE_FONCE = Color3.fromRGB(104, 74, 44)
local COULEUR_LUMIERE = Color3.fromRGB(255, 176, 90)
local PORTEE_LUMIERE = 16
local INTENSITE_LUMIERE = 1.4
local ECART_BORNES = 5.2 -- distance des bornes au centre du socle (coins)

local ServerStorage = game:GetService("ServerStorage")
local monde = ServerStorage:WaitForChild("Monde")
local O = require(monde:WaitForChild("Outils"))
local Lampadaires = require(monde:WaitForChild("Lampadaires"))
local Modeles3D = require(monde:WaitForChild("Modeles3D"))
local M, C = O.M, O.C

local COULEURS_CRISTAUX = {
	Color3.fromRGB(82, 200, 235), Color3.fromRGB(119, 156, 247),
	Color3.fromRGB(153, 117, 229), Color3.fromRGB(87, 220, 214),
}
local HAUTEURS_CRISTAUX = {1.0, 1.25, 1.1, 1.35}

-- Remplace aussi les anciens cubes déjà présents dans une place sauvegardée.
-- Chaque cristal est marqué individuellement : relancer le script ne crée pas de doublons.
local function actualiserCristaux(statue)
	local socle = statue:FindFirstChild("Socle")
	local corniche = socle and socle:FindFirstChild("Corniche")
	if not (corniche and corniche:IsA("BasePart")) then return end
	local cristaux = {}
	for _, objet in socle:GetChildren() do
		if objet:IsA("BasePart") and objet.Name == "Cristal" then table.insert(cristaux, objet) end
	end
	table.sort(cristaux, function(a, b)
		local pa = corniche.CFrame:PointToObjectSpace(a.Position)
		local pb = corniche.CFrame:PointToObjectSpace(b.Position)
		if math.abs(pa.X - pb.X) > 0.1 then return pa.X < pb.X end
		return pa.Z < pb.Z
	end)
	for indexCristal, cristal in cristaux do
		if cristal:GetAttribute("CristalFacetteV1") then continue end
		local point = corniche.CFrame:PointToObjectSpace(cristal.Position)
		local sx, sz = if point.X < 0 then -1 else 1, if point.Z < 0 then -1 else 1
		local hauteur = HAUTEURS_CRISTAUX[(indexCristal - 1) % #HAUTEURS_CRISTAUX + 1]
		local couleur = COULEURS_CRISTAUX[(indexCristal - 1) % #COULEURS_CRISTAUX + 1]
		local largeur = 0.46 + 0.03 * (indexCristal % 2)
		local axe = corniche.CFrame * CFrame.new(point.X, corniche.Size.Y / 2 + 0.02, point.Z)
			* CFrame.Angles(math.rad(5 * sz), math.rad(22.5 * indexCristal), math.rad(-5 * sx))
		cristal.Size = Vector3.new(largeur, hauteur * 0.72, largeur)
		cristal.CFrame = axe * CFrame.new(0, hauteur * 0.36, 0)
		cristal.Color, cristal.Material = couleur, Enum.Material.Glass
		cristal.Transparency, cristal.Reflectance = 0.18, 0.12
		O.decor(cristal)
		local taillePointe = largeur * 0.68
		local pointe = O.decor(O.bloc(cristal, Vector3.one * taillePointe,
			axe * CFrame.new(0, hauteur * 0.72, 0)
				* CFrame.Angles(0, 0, math.rad(35.264)) * CFrame.Angles(math.rad(-45), 0, 0),
			couleur, Enum.Material.Glass, "PointeCristal"))
		pointe.Transparency, pointe.Reflectance = 0.12, 0.15
		local lumiere = Instance.new("PointLight")
		lumiere.Name = "LueurCristal"
		lumiere.Color, lumiere.Brightness, lumiere.Range, lumiere.Shadows = couleur, 0.3, 5, false
		lumiere.Parent = cristal
		cristal:SetAttribute("CristalFacetteV1", true)
	end
end

-- Pose le nain sculpté (MeshParts « RoiNain_<Teinte> ») les pieds sur `pied`. Renvoie false sans import.
local TEINTES_3D = {
	Corps = {COULEUR_BRONZE, Enum.Material.Metal},
	Patine = {COULEUR_BRONZE_FONCE, Enum.Material.Metal},
	Or = {C.Or, Enum.Material.Metal},
	Pieces = {C.Or, Enum.Material.Metal},
	PiecesSocle = {C.Or, Enum.Material.Metal},
	Gemmes = {Color3.fromRGB(196, 38, 52), Enum.Material.Glass},
	Lampe = {Color3.fromRGB(255, 226, 150), Enum.Material.Neon},
	-- grappes de cristaux de la v2 (statue_roi_v2.py) : verre teinté, cœur néon visible au travers
	Cristaux = {Color3.fromRGB(120, 215, 255), Enum.Material.Glass},
	CoeurCristal = {Color3.fromRGB(120, 90, 255), Enum.Material.Neon},
}
local COULEUR_LUEUR_CRISTAL = Color3.fromRGB(140, 170, 255)
local COINS_CRISTAUX = 2.82 -- grappes aux coins de la corniche (comme COINS_CRISTAUX de statue_roi_v2.py)

-- Lueur et quelques étincelles au-dessus de chaque grappe sculptée (peu de particules : léger pour les joueurs)
local function lueursCristaux(parent: Instance, pied: CFrame)
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			local porteur = O.bloc(parent, Vector3.new(0.2, 0.2, 0.2), pied * CFrame.new(sx * COINS_CRISTAUX, 0.9, sz * COINS_CRISTAUX),
				COULEUR_LUEUR_CRISTAL, M.Lisse, "LueurCristaux")
			porteur.Transparency = 1
			O.decor(porteur)
			porteur.CanQuery, porteur.CanTouch = false, false
			local lumiere = Instance.new("PointLight")
			lumiere.Color, lumiere.Brightness, lumiere.Range, lumiere.Shadows = COULEUR_LUEUR_CRISTAL, 0.9, 7, false
			lumiere.Parent = porteur
			local etincelles = Instance.new("ParticleEmitter")
			etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			etincelles.Color = ColorSequence.new(Color3.fromRGB(170, 230, 255), Color3.fromRGB(170, 130, 255))
			etincelles.LightEmission = 1
			etincelles.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.22),
				NumberSequenceKeypoint.new(1, 0)})
			etincelles.Transparency = NumberSequence.new(0.15)
			etincelles.Lifetime = NumberRange.new(1, 1.8)
			etincelles.Rate = 3
			etincelles.Speed = NumberRange.new(0.2, 0.6)
			etincelles.SpreadAngle = Vector2.new(180, 180)
			etincelles.Acceleration = Vector3.new(0, 0.4, 0)
			etincelles.Parent = porteur
		end
	end
end

local function poserStatue3D(parent: Instance, pied: CFrame): boolean
	local pieces = Modeles3D.pieces("RoiNain")
	if not pieces or #pieces == 0 then return false end
	local mn, mx = Modeles3D.boite(pieces)
	local unites = (mx.Y - mn.Y) / HAUTEUR_MODELE -- unités de l'import par stud
	local lampe
	for _, p in pieces do
		if Modeles3D.teinte(p) == "Lampe" then lampe = p end
	end
	if unites <= 0 or not lampe then
		warn("[StatueMineur] import RoiNain incomplet : nain en blocs")
		return false
	end
	-- l'avant du nain : du centre vers la lampe de sa couronne, arrondi à l'axe le plus proche
	local centre = (mn + mx) / 2
	local v = lampe.Position - centre
	local avant = if math.abs(v.X) > math.abs(v.Z) then Vector3.new(math.sign(v.X), 0, 0) else Vector3.new(0, 0, math.sign(v.Z))
	local droite = Vector3.new(-avant.Z, 0, avant.X) -- = axe Y × (-avant)
	local S = CFrame.fromMatrix(Vector3.new(centre.X, mn.Y + PIEDS_AU_DESSUS_DU_BAS * unites, centre.Z), droite, Vector3.yAxis, -avant)
	Modeles3D.poser(pieces, S, pied, 1 / unites, parent, function(c, teinte)
		local reglage = TEINTES_3D[teinte] or TEINTES_3D.Corps
		c.Color, c.Material = reglage[1], reglage[2]
		if teinte == "Cristaux" then c.Transparency, c.Reflectance = 0.25, 0.15 end
		c.CanCollide, c.CanTouch, c.CanQuery = false, false, false
		-- les pièces d'or, gemmes et lampe sont petites : pas d'ombre (moins de calcul pour les joueurs)
		c.CastShadow = teinte == "Corps" or teinte == "Patine" or teinte == "Or"
	end)
	-- une seule boîte invisible arrête les joueurs (au lieu de collisions sur les maillages détaillés)
	local bloc = O.bloc(parent, Vector3.new(4.4, 8.6, 3.8), pied * CFrame.new(0, 4.3, -0.1), COULEUR_BRONZE, M.Metal, "CollisionNain")
	bloc.Transparency, bloc.CastShadow, bloc.CanTouch, bloc.CanQuery = 1, false, false, false
	return true
end

local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do task.wait(0.25) end
local village = workspace:FindFirstChild("Carte") and workspace.Carte:FindFirstChild("Village")
if not village then warn("[StatueMineur] Village introuvable") return end
local statueExistante = village:FindFirstChild("StatueMineur")
-- Une statue déjà enregistrée dans la place est gardée si elle est à jour ; sinon (ancienne version, ou nain en blocs
-- alors que le modèle 3D est maintenant importé) elle est reconstruite.
if statueExistante then
	local aJour = statueExistante:GetAttribute("VersionStatue") == VERSION_STATUE
		and (statueExistante:GetAttribute("Statue3D") == true or not Modeles3D.pieces("RoiNain"))
	if aJour then actualiserCristaux(statueExistante) return end
end
local statue = Instance.new("Model")
statue.Name = "StatueMineur"
statue:SetAttribute("VersionStatue", VERSION_STATUE)

local rayons = RaycastParams.new()
rayons.RespectCanCollide = true
rayons.FilterType = Enum.RaycastFilterType.Exclude
rayons.FilterDescendantsInstances = {statue, statueExistante}
local function hauteurSol(x, z)
	local impact = workspace:Raycast(Vector3.new(x, 12, z), Vector3.new(0, -30, 0), rayons)
	return impact and impact.Position.Y
end
local y = hauteurSol(POSITION.X, POSITION.Z)
if not y then warn("[StatueMineur] Sol introuvable") return end
-- Repère de la statue : -Z local = face avant (vers l'avenue), +X = droite de la statue
local solStatue = CFrame.lookAt(Vector3.new(POSITION.X, y, POSITION.Z), Vector3.new(REGARD.X, y, REGARD.Z))
local base = solStatue * CFrame.new(0, PLATEFORME, 0) -- le socle repose sur la plateforme

-- ===== Plateforme et socle =====
local socle = O.modele(statue, "Socle")
O.bloc(socle, Vector3.new(LARGEUR_PLATEFORME, PLATEFORME, LARGEUR_PLATEFORME), solStatue * CFrame.new(0, PLATEFORME / 2, 0),
	C.Pierre, M.Ardoise, "Plateforme")
O.bloc(socle, Vector3.new(8, 0.8, 8), base * CFrame.new(0, 0.2, 0), C.PierreFoncee, M.Ardoise, "Marche")
O.bloc(socle, Vector3.new(6.4, 0.5, 6.4), base * CFrame.new(0, 0.85, 0), C.Pierre, M.Ardoise, "Plinthe")
O.bloc(socle, Vector3.new(5.6, 3, 5.6), base * CFrame.new(0, 2.6, 0), C.PierreClaire, M.Calcaire, "Fut")
O.bloc(socle, Vector3.new(6.4, 0.6, 6.4), base * CFrame.new(0, 4.4, 0), C.Pierre, M.Ardoise, "Corniche")
local plaque = O.bloc(socle, Vector3.new(5, 1.5, 0.2), base * CFrame.new(0, 2.7, -2.85), COULEUR_BRONZE_FONCE, M.Metal, "Plaque")
O.texte(plaque, Enum.NormalId.Front, "AU ROI DES MINEURS")
-- Cristaux aux quatre coins de la corniche : grappes sculptées si le modèle 3D v2 les contient (plus bas),
-- sinon cristaux en blocs.
local function cristauxEnBlocs()
	for _, sx in {-1, 1} do
		for _, sz in {-1, 1} do
			O.decor(O.bloc(socle, Vector3.new(0.6, 0.9, 0.6),
				base * CFrame.new(sx * 2.9, 5.1, sz * 2.9), C.Cristal, M.Neon, "Cristal"))
		end
	end
	actualiserCristaux(statue)
end

-- ===== Le roi des mineurs : un nain en bronze dans le style des PNJ nains (formes rondes),
-- debout sur la corniche (y = 4.7), la pioche dorée brandie au-dessus de la tête =====
local mineur = O.modele(statue, "RoiNain")
local pied = base * CFrame.new(0, 4.7, 0)
local function boule(taille, cf, nom, couleur, materiau)
	return O.ellipsoide(mineur, taille, pied * cf, couleur or COULEUR_BRONZE, materiau or M.Metal, nom)
end
local function cyl(hauteur, diametre, cf, nom, couleur, materiau)
	return O.cylindre(mineur, hauteur, diametre, pied * cf, couleur or COULEUR_BRONZE, materiau or M.Metal, nom)
end
local function piece(taille, cf, nom, couleur, materiau)
	return O.bloc(mineur, taille, pied * cf, couleur or COULEUR_BRONZE, materiau or M.Metal, nom)
end
-- ancien nain en blocs : gardé si le modèle 3D n'est pas importé (ou pas accessible)
local function nainEnBlocs()
	local OR, FONCE = C.Or, COULEUR_BRONZE_FONCE
	-- grosses bottes rondes et jambes courtes
	for _, sx in {-1, 1} do
		boule(Vector3.new(1.9, 1.3, 2.4), CFrame.new(sx * 0.9, 0.6, -0.25), "Botte", FONCE)
		cyl(0.45, 1.65, CFrame.new(sx * 0.9, 1.3, 0), "ReversBotte", FONCE)
		cyl(1, 1.4, CFrame.new(sx * 0.85, 1.9, 0), "Jambe")
	end
	-- jupe de cuir, ventre rond, torse large, ceinture à boucle dorée et bretelles
	cyl(1.3, 3.7, CFrame.new(0, 2.6, 0), "Jupe", FONCE)
	boule(Vector3.new(4, 3.6, 3.4), CFrame.new(0, 4, -0.2), "Ventre")
	boule(Vector3.new(4.4, 2.6, 3), CFrame.new(0, 5.3, 0), "Torse")
	cyl(0.5, 3.95, CFrame.new(0, 3.1, 0), "Ceinture", FONCE)
	piece(Vector3.new(0.95, 0.75, 0.25), CFrame.new(0, 3.1, -1.98), "Boucle", OR)
	for _, sx in {-1, 1} do
		piece(Vector3.new(0.3, 2.4, 0.15), CFrame.new(sx * 0.85, 4.45, -1.82) * CFrame.Angles(math.rad(-12), 0, math.rad(4 * sx)), "Bretelle", FONCE)
		-- épaulières de métal, liseré et rivet dorés
		boule(Vector3.new(1.9, 1.35, 2.1), CFrame.new(sx * 2.05, 6.05, 0) * CFrame.Angles(0, 0, math.rad(-14 * sx)), "Epauliere", FONCE)
		boule(Vector3.new(2, 0.3, 2.2), CFrame.new(sx * 2.15, 5.6, 0) * CFrame.Angles(0, 0, math.rad(-14 * sx)), "LisereEpauliere", OR)
		boule(Vector3.new(0.28, 0.28, 0.28), CFrame.new(sx * 2.25, 6.55, -0.75), "Rivet", OR)
	end
	-- tête : gros nez, sourcils broussailleux, moustache et longue barbe
	boule(Vector3.new(2, 2.1, 2), CFrame.new(0, 7.1, 0), "Tete")
	boule(Vector3.new(0.6, 0.6, 0.7), CFrame.new(0, 7.05, -1.02), "Nez")
	for _, sx in {-1, 1} do
		boule(Vector3.new(0.22, 0.22, 0.22), CFrame.new(sx * 0.42, 7.32, -0.92), "Oeil", C.PierreFoncee)
		boule(Vector3.new(0.75, 0.3, 0.4), CFrame.new(sx * 0.45, 7.58, -0.88) * CFrame.Angles(0, 0, math.rad(-12 * sx)), "Sourcil", FONCE)
		boule(Vector3.new(1.05, 0.42, 0.55), CFrame.new(sx * 0.45, 6.78, -1.02) * CFrame.Angles(0, 0, math.rad(18 * sx)), "Moustache", FONCE)
	end
	boule(Vector3.new(2.4, 2.5, 1.4), CFrame.new(0, 5.95, -1.3), "Barbe", FONCE)
	boule(Vector3.new(1.5, 1.7, 1), CFrame.new(0, 4.75, -1.78), "PointeBarbe", FONCE)
	piece(Vector3.new(0.5, 0.3, 0.3), CFrame.new(0, 4.35, -2.05), "AnneauBarbe", OR)
	-- casque de mineur à lampe, ceint d'une couronne de roi
	boule(Vector3.new(2.3, 1.5, 2.3), CFrame.new(0, 7.95, 0), "Casque", FONCE)
	cyl(0.2, 2.55, CFrame.new(0, 7.75, 0), "BordCasque", FONCE)
	piece(Vector3.new(0.6, 0.55, 0.3), CFrame.new(0, 8.05, -1.1), "SupportLampe", OR)
	local lampe = piece(Vector3.new(0.4, 0.4, 0.15), CFrame.new(0, 8.05, -1.28), "LampeCasque", Color3.fromRGB(255, 226, 150), M.Neon)
	O.decor(lampe)
	cyl(0.35, 2.05, CFrame.new(0, 8.45, 0), "Couronne", OR)
	for k = 0, 5 do
		local fleuron = CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0, 8.82, -0.98)
		piece(Vector3.new(0.34, 0.34, 0.12), fleuron * CFrame.Angles(0, 0, math.rad(45)), "Fleuron", OR)
		boule(Vector3.new(0.2, 0.2, 0.2), fleuron * CFrame.new(0, 0.3, 0), "Perle", OR)
	end
	-- bras gauche le long du corps, poing serré
	boule(Vector3.new(1.25, 2, 1.25), CFrame.new(-2.35, 5, 0) * CFrame.Angles(0, 0, math.rad(-8)), "BrasGauche")
	boule(Vector3.new(1.35, 1.8, 1.35), CFrame.new(-2.55, 3.55, -0.25), "AvantBrasGauche")
	cyl(0.5, 1.5, CFrame.new(-2.55, 3.3, -0.25), "BrassardGauche", FONCE)
	boule(Vector3.new(1.2, 1.15, 1.2), CFrame.new(-2.6, 2.55, -0.35), "PoingGauche")
	-- bras droit levé, la pioche brandie au-dessus de la tête
	local epaule = CFrame.new(2.2, 5.9, 0) * CFrame.Angles(0, 0, math.rad(-20))
	boule(Vector3.new(1.25, 2, 1.25), epaule * CFrame.new(0, 0.95, 0), "BrasDroit")
	boule(Vector3.new(1.35, 1.8, 1.35), epaule * CFrame.new(0, 2.6, 0), "AvantBrasDroit")
	cyl(0.5, 1.5, epaule * CFrame.new(0, 2.85, 0), "BrassardDroit", FONCE)
	local main = epaule * CFrame.new(0, 3.75, 0)
	boule(Vector3.new(1.2, 1.15, 1.2), main, "PoingDroit")
	-- pioche : manche penché au-dessus de la tête, fer doré perpendiculaire au manche
	local manche = main * CFrame.Angles(0, 0, math.rad(48))
	cyl(5.2, 0.4, manche * CFrame.new(0, 1.4, 0), "Manche", C.BoisFonce, M.Bois)
	local fer = manche * CFrame.new(0, 3.9, 0)
	piece(Vector3.new(1, 1, 0.85), fer, "FerDouille", C.Fer)
	for _, sens in {-1, 1} do
		piece(Vector3.new(1.6, 0.65, 0.6), fer * CFrame.new(sens * 1.25, -0.08, 0) * CFrame.Angles(0, 0, math.rad(-10 * sens)), "FerBras", OR)
		piece(Vector3.new(1, 0.42, 0.42), fer * CFrame.new(sens * 2.4, -0.4, 0) * CFrame.Angles(0, 0, math.rad(-22 * sens)), "FerPointe", OR)
	end
end
local grappesSculptees = false
if poserStatue3D(mineur, pied) then
	statue:SetAttribute("Statue3D", true)
	for _, p in Modeles3D.pieces("RoiNain") do
		if Modeles3D.teinte(p) == "Cristaux" then grappesSculptees = true end
	end
else
	nainEnBlocs()
end
if grappesSculptees then lueursCristaux(socle, pied) else cristauxEnBlocs() end
for _, p in mineur:GetDescendants() do
	if p:IsA("BasePart") then p.CanQuery, p.CanTouch = false, false end
end

-- ===== Bornes à lanterne aux quatre coins, projecteurs tournés vers la statue =====
local cible = (base * CFrame.new(0, 9, 0)).Position
for _, sx in {-1, 1} do
	for _, sz in {-1, 1} do
		local local_ = Vector3.new(sx * ECART_BORNES, 0, sz * ECART_BORNES)
		local monde_ = (base * CFrame.new(local_)).Position
		local h = hauteurSol(monde_.X, monde_.Z) or y
		local borne = O.modele(statue, "Borne")
		local sol = CFrame.new(monde_.X, h, monde_.Z) * base.Rotation
		O.bloc(borne, Vector3.new(1.3, 0.4, 1.3), sol * CFrame.new(0, 0.2, 0), C.PierreFoncee, M.Ardoise, "Pied")
		O.bloc(borne, Vector3.new(0.9, 2.2, 0.9), sol * CFrame.new(0, 1.5, 0), C.Pierre, M.Ardoise, "Pilier")
		O.bloc(borne, Vector3.new(1.2, 0.3, 1.2), sol * CFrame.new(0, 2.75, 0), C.PierreFoncee, M.Ardoise, "Chapeau")
		-- dessous du socle de la lanterne : -0,55 sous son origine
		local lanterne = Lampadaires.lanterne(borne, sol * CFrame.new(0, 2.9 + 0.55, 0), COULEUR_LUMIERE, PORTEE_LUMIERE)
		lanterne.Name = "Lanterne"
		for _, objet in lanterne:GetDescendants() do
			if objet:IsA("BasePart") then
				objet.Anchored, objet.CanCollide, objet.CanTouch, objet.CanQuery = true, false, false, false
			elseif objet:IsA("PointLight") then
				objet.Color, objet.Range, objet.Brightness, objet.Shadows = COULEUR_LUMIERE, PORTEE_LUMIERE, INTENSITE_LUMIERE, false
			end
		end
		-- projecteur invisible posé sur la borne, qui éclaire la statue de bas en haut
		local origine = sol.Position + Vector3.yAxis * 3.2
		local porteur = O.bloc(borne, Vector3.new(0.2, 0.2, 0.2), CFrame.lookAt(origine, cible), C.Fer, M.Lisse, "Projecteur")
		porteur.Transparency = 1
		O.decor(porteur)
		porteur.CanQuery = false
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 55
		spot.Range = 16
		spot.Brightness = 2.2
		spot.Color = COULEUR_LUMIERE
		spot.Shadows = false
		spot.Parent = porteur
	end
end

if statueExistante then statueExistante:Destroy() end -- ancienne version enregistrée dans la place
statue.Parent = village
