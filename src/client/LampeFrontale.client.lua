--!strict
-- Lampe frontale · SCRIPT CLIENT (12/12)
-- Dans sa mine privée seulement, à partir de 10 m de descente (attributs « CoucheMine » et « ProfondeurMine », en
-- mètres, publiés par RemonterMine.server ; s'éteint au-dessus de 9 m pour ne pas clignoter à la limite) : une petite lampe
-- frontale suit le regard (caméra à la 1re personne, CameraMine.client). Volontairement faible et un peu chaude : elle
-- n'éclaire qu'à quelques pas, et elle scintille (souffle irrégulier + petites baisses brèves de temps en temps, comme
-- une vieille lampe à pile). Allumage en deux ou trois clignotements en entrant, extinction en sortant.
-- Un seul Part local invisible + un SpotLight (faisceau) et un petit PointLight (halo autour du mineur), sans ombres (éclairage ShadowMap : les lampes locales n'en projettent
-- pas) ; mis à jour à chaque image seulement dans la mine. Rien n'est visible des autres joueurs.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer

local LUMIERE = 5 -- luminosité de base (12/12 : 1,1 puis 2,4 ne se remarquaient pas assez à côté des torches à 1,5)
local PORTEE = 30 -- studs
local ANGLE = 52 -- degrés : faisceau assez serré, on voit le rond de lumière
local COULEUR = Color3.fromRGB(255, 214, 160) -- ampoule un peu jaune
local DECALAGE = CFrame.new(0, 0.25, 0.1) -- juste au-dessus des yeux
local HALO = 0.9 -- petite lueur tout autour du mineur (une vraie lampe éclaire aussi ses mains et la paroi d'à côté)
local PORTEE_HALO = 9

local LIAISON = "LampeFrontale"
local PROFONDEUR_ALLUMAGE = 10 -- mètres
local PROFONDEUR_EXTINCTION = 9

local support: Part? = nil
local lampe: SpotLight? = nil
local halo: PointLight? = nil
local allumee = false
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
end

local function detruire()
	if support then support:Destroy() end
	support, lampe, halo = nil, nil, nil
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
	p.CFrame = camera.CFrame * DECALAGE
	local i = intensite(dt)
	l.Brightness = i
	if halo then halo.Brightness = HALO * i / LUMIERE end
	l.Range = PORTEE * (0.97 + 0.03 * math.noise(t * 2, graine + 3))
end

local function allumer()
	if allumee then return end
	allumee = true
	creer()
	debutAllumage = t
	prochaineBaisse = t + 3 + math.random() * 4
	RunService:BindToRenderStep(LIAISON, Enum.RenderPriority.Camera.Value + 1, suivre)
end

local function eteindre()
	if not allumee then return end
	allumee = false
	RunService:UnbindFromRenderStep(LIAISON)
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
