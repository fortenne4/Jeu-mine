--!strict
-- Lampe frontale · SCRIPT CLIENT (12/12)
-- Dans sa mine privée seulement, à partir de 10 m de descente (attributs « CoucheMine » et « ProfondeurMine », en
-- mètres, publiés par RemonterMine.server ; s'éteint au-dessus de 9 m pour ne pas clignoter à la limite) : une petite lampe
-- frontale suit le regard (caméra à la 1re personne, CameraMine.client). Volontairement faible et un peu chaude : elle
-- n'éclaire qu'à quelques pas, et elle scintille (souffle irrégulier + petites baisses brèves de temps en temps, comme
-- une vieille lampe à pile). Allumage en deux ou trois clignotements en entrant, extinction en sortant.
-- 12/12 (3e essai) : faisceau serré (30°) qui part du front et suit le regard avec un léger retard, et la mine
-- s'assombrit autour (attribut Lighting « LampeFrontale » lu par LumiereSouterraine) : on voit un vrai rond de lumière.
-- 12/12 (4e essai) : « on doit voir bien mieux le rond » → cône d'ombre à l'écran (vignette) : tout ce qui est hors du
-- faisceau s'assombrit en anneaux doux autour d'un disque clair au centre de la vue, qui scintille avec la lampe. C'est
-- ce qui donne vraiment l'impression d'une lampe sur le crâne (marche avec tous les réglages graphiques). 8 Frames
-- rondes avec un UIStroke extérieur, sous le HUD (DisplayOrder négatif) ; rien n'est créé hors de la mine.
-- Un seul Part local invisible + un SpotLight (faisceau) et un petit PointLight (halo autour du mineur), sans ombres (éclairage ShadowMap : les lampes locales n'en projettent
-- pas) ; mis à jour à chaque image seulement dans la mine. Rien n'est visible des autres joueurs.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local joueur = Players.LocalPlayer

local LUMIERE = 6 -- luminosité de base : un rond franc au centre de la vue (la mine s'assombrit autour, LumiereSouterraine)
local PORTEE = 40 -- studs
local ANGLE = 30 -- degrés : faisceau serré = un rond net au milieu de l'écran, pas tout le mur
local COULEUR = Color3.fromRGB(255, 214, 160) -- ampoule un peu jaune
local DECALAGE = CFrame.new(0, 0.35, -1.6) * CFrame.Angles(math.rad(-4), 0, 0) -- devant le front (hors de la tête et du casque,
-- sinon certains réglages graphiques étouffent la lampe), un peu penché vers le bas
local TACHE = 2.2 -- rond de lumière posé sur la paroi visée (sûr même quand le projecteur est mal rendu)
local ECART_TACHE = 1.3 -- studs entre la paroi et la lueur du rond
local SUIVI = 22 -- vitesse à laquelle le faisceau rattrape le regard (léger retard = lampe portée sur la tête)
local HALO = 0.35 -- toute petite lueur qui touche la pioche en main, sans éclairer les murs
local PORTEE_HALO = 4

-- 13/12 (6e essai, choisi sur rendu dans Studio) : ombre lisse = image de vignette fournie avec Roblox
-- (rbxasset loadingvignette : noir transparent au centre, sombre aux bords), deux fois pour plus de nuit ; halo chaud =
-- 30 disques à peine visibles empilés (rayon décroissant), ce qui donne un dégradé rond sans marches. Les anneaux
-- (UIStroke) du 4e/5e essai se voyaient à peine ou en marches.
local IMAGE_OMBRE = "rbxasset://textures/loading/loadingvignette.png"
local OMBRES = 2
local TAILLE_OMBRE = 1.25 -- fois l'écran (marge : le rond suit le regard avec un léger retard)
local HALO_DISQUES = 30
local HALO_RAYON = 0.42 -- fraction de la hauteur d'écran
local HALO_TRANSPARENCE = 0.98 -- chaque disque : ~45 % de lumière chaude au centre une fois empilés
local COULEUR_HALO = Color3.fromRGB(255, 220, 165)

local LIAISON = "LampeFrontale"
local PROFONDEUR_ALLUMAGE = 10 -- mètres
local PROFONDEUR_EXTINCTION = 9

local support: Part? = nil
local lampe: SpotLight? = nil
local halo: PointLight? = nil
local tache: Part? = nil
local lueurTache: PointLight? = nil
local vignette: ScreenGui? = nil
local cadre: Frame? = nil
local ombres: {ImageLabel} = {}
local disques: {Frame} = {}
local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Exclude
rayon.IgnoreWater = true
local allumee = false
local direction: CFrame? = nil -- orientation lissée du faisceau
local t = 0
local debutAllumage = 0
local prochaineBaisse = 0
local finBaisse = 0
local forceBaisse = 1
local graine = math.random() * 100

local function creer()
	local p = Instance.new("Part")
	p.Name = "LampeFrontale"
	p.Size = Vector3.one * 0.2
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Front
	l.Brightness = 0
	l.Range = PORTEE
	l.Angle = ANGLE
	l.Color = COULEUR
	l.Shadows = false
	l.Parent = p
	local h = Instance.new("PointLight")
	h.Brightness = 0
	h.Range = PORTEE_HALO
	h.Color = COULEUR
	h.Shadows = false
	h.Parent = p
	p.Parent = workspace
	support, lampe, halo = p, l, h
	local q = Instance.new("Part")
	q.Name = "LampeFrontaleTache"
	q.Size = Vector3.one * 0.2
	q.Transparency = 1
	q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
	local lt = Instance.new("PointLight")
	lt.Brightness = 0
	lt.Range = 6
	lt.Color = COULEUR
	lt.Shadows = false
	lt.Parent = q
	q.Parent = workspace
	tache, lueurTache = q, lt

	-- vignette à l'écran : le rond de la lampe dans la vision
	local g = Instance.new("ScreenGui")
	g.Name = "LampeFrontaleVignette"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = -10 -- sous tout le HUD
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local c = Instance.new("Frame")
	c.Name = "Centre"
	c.BackgroundTransparency = 1
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Position = UDim2.fromScale(0.5, 0.5)
	c.Size = UDim2.fromScale(1, 1)
	c.Parent = g
	table.clear(ombres)
	for _ = 1, OMBRES do
		local v = Instance.new("ImageLabel")
		v.Name = "Ombre"
		v.BackgroundTransparency = 1
		v.Image = IMAGE_OMBRE
		v.AnchorPoint = Vector2.new(0.5, 0.5)
		v.Position = UDim2.fromScale(0.5, 0.5)
		v.Size = UDim2.fromScale(TAILLE_OMBRE, TAILLE_OMBRE)
		v.Parent = c
		table.insert(ombres, v)
	end
	table.clear(disques)
	for k = 1, HALO_DISQUES do
		local d = Instance.new("Frame")
		d.Name = "Halo"
		d.BorderSizePixel = 0
		d.BackgroundColor3 = COULEUR_HALO
		d.BackgroundTransparency = 1
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.fromScale(0.5, 0.5)
		d.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local r = HALO_RAYON * (1 - (k - 1) / HALO_DISQUES) ^ 0.8
		d.Size = UDim2.fromScale(2 * r, 2 * r)
		local coin = Instance.new("UICorner")
		coin.CornerRadius = UDim.new(0.5, 0)
		coin.Parent = d
		d.Parent = c
		table.insert(disques, d)
	end
	g.Parent = joueur:WaitForChild("PlayerGui")
	vignette, cadre = g, c
end

local function detruire()
	if support then support:Destroy() end
	if tache then tache:Destroy() end
	if vignette then vignette:Destroy() end
	vignette, cadre = nil, nil
	table.clear(ombres)
	table.clear(disques)
	support, lampe, halo, tache, lueurTache = nil, nil, nil, nil, nil
end

-- Luminosité du moment : souffle lent + frémissement rapide, baisses brèves au hasard, allumage qui clignote
local function intensite(dt: number): number
	t += dt
	local souffle = 1 + 0.07 * math.noise(t * 1.3, graine) + 0.04 * math.noise(t * 9, graine + 7)
	-- petite baisse brève toutes les 3 à 8 s (parfois deux de suite)
	if t >= prochaineBaisse then
		finBaisse = t + 0.05 + math.random() * 0.1
		forceBaisse = 0.3 + math.random() * 0.3
		prochaineBaisse = t + (if math.random() < 0.25 then 0.18 else 3 + math.random() * 5)
	end
	local baisse = if t < finBaisse then forceBaisse else 1
	-- allumage : deux ou trois clignotements pendant 0,6 s
	local depuis = t - debutAllumage
	local allumage = 1
	if depuis < 0.6 then
		allumage = if (depuis < 0.08) or (depuis > 0.18 and depuis < 0.26) then 0.15 elseif depuis < 0.4 then 0.7 else 1
	end
	return LUMIERE * souffle * baisse * allumage
end

local function suivre(dt: number)
	local l, p = lampe, support
	local camera = workspace.CurrentCamera
	if not l or not p or not camera then return end
	local cible = camera.CFrame * DECALAGE
	local d = direction
	if d then
		d = d:Lerp(cible, 1 - math.exp(-SUIVI * dt))
		d = CFrame.new(cible.Position) * d.Rotation
	else
		d = cible
	end
	direction = d
	p.CFrame = d
	local i = intensite(dt)
	l.Brightness = i
	if halo then halo.Brightness = HALO * i / LUMIERE end
	-- rond sur la paroi visée : plus large et plus doux quand elle est loin, rien au-delà de la portée
	local q, lt = tache, lueurTache
	if q and lt then
		local perso = joueur.Character
		rayon.FilterDescendantsInstances = if perso then {perso, p, q} else {p, q}
		local origine = camera.CFrame.Position
		local visee = d.LookVector
		local touche = workspace:Raycast(origine, visee * PORTEE, rayon)
		if touche then
			local distance = touche.Distance
			local f = math.clamp(1 - distance / PORTEE, 0, 1)
			q.Position = touche.Position - visee * math.min(ECART_TACHE + distance * 0.04, distance * 0.5)
			lt.Range = 4.5 + distance * 0.18
			lt.Brightness = TACHE * (0.35 + 0.65 * f) * i / LUMIERE
		else
			lt.Brightness = 0
		end
	end
	-- vignette : le rond suit le léger retard du faisceau sur le regard
	local force = math.clamp(i / LUMIERE, 0, 1.2)
	-- quand la lampe faiblit (scintillement, allumage), le halo baisse avec elle (l'ombre, elle, ne bouge pas)
	local voile = 1 - (1 - HALO_TRANSPARENCE) * math.min(force, 1.1)
	for _, disque in disques do
		disque.BackgroundTransparency = voile
	end
	local c = cadre
	if c then
		local ecart = camera.CFrame:VectorToObjectSpace(d.LookVector)
		local vue = camera.ViewportSize
		local echelle = vue.Y * 0.9
		c.Position = UDim2.new(0.5, ecart.X * echelle, 0.5, -ecart.Y * echelle)
	end
	l.Range = PORTEE * (0.97 + 0.03 * math.noise(t * 2, graine + 3))
end

local function allumer()
	if allumee then return end
	allumee = true
	direction = nil
	creer()
	Lighting:SetAttribute("LampeFrontale", true) -- LumiereSouterraine assombrit la mine autour du faisceau
	debutAllumage = t
	prochaineBaisse = t + 3 + math.random() * 4
	RunService:BindToRenderStep(LIAISON, Enum.RenderPriority.Camera.Value + 1, suivre)
end

local function eteindre()
	if not allumee then return end
	allumee = false
	RunService:UnbindFromRenderStep(LIAISON)
	Lighting:SetAttribute("LampeFrontale", nil)
	detruire()
end

local function actualiser()
	local profondeur = tonumber(joueur:GetAttribute("ProfondeurMine")) or 0
	local seuil = if allumee then PROFONDEUR_EXTINCTION else PROFONDEUR_ALLUMAGE
	if joueur:GetAttribute("CoucheMine") ~= nil and profondeur >= seuil then allumer() else eteindre() end
end

joueur:GetAttributeChangedSignal("CoucheMine"):Connect(actualiser)
joueur:GetAttributeChangedSignal("ProfondeurMine"):Connect(actualiser)
actualiser()
