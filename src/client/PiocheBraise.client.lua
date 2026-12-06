-- Pioches · SCRIPT CLIENT
-- Où : StarterPlayer > StarterPlayerScripts > LocalScript
-- Ce que seul ton écran voit quand une pioche frappe : secousse de caméra et petit flash.
-- (L'aura de chaque pioche est celle réglée dans l'Atelier 3D : AuraPioche côté serveur.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local fxEvent = ReplicatedStorage:WaitForChild("PiocheFX")

local BLANC = Color3.new(1, 1, 1)

-- ================= Secousse et flash =================

local secousse = 0

local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "PiocheFlash"
flash.Parent = Lighting

local function eclair(force: number, couleur: Color3)
	flash.TintColor = BLANC:Lerp(couleur, math.clamp(force * 0.25, 0, 0.6))
	flash.Brightness = 0.05 * force
	flash.Contrast = 0.06 * force
	TweenService:Create(flash, TweenInfo.new(0.3 + 0.1 * force), {
		TintColor = BLANC,
		Brightness = 0,
		Contrast = 0,
	}):Play()
end

-- ================= Effets du minage (fabriqués ici, plus côté serveur) =================
-- Le serveur (PiocheBraise.server) n'envoie qu'un petit message aux joueurs proches ; chaque client crée ses propres
-- éclats, ondes, particules, sons et surbrillance : rien n'est répliqué ni simulé par le serveur.
local Debris = game:GetService("Debris")
local POUSSIERE = Color3.fromRGB(120, 108, 96)
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local MAX_ECLATS_ACTIFS = 40 -- au-delà, on n'ajoute plus de morceaux (minage très rapide à plusieurs)

local dossierFX = Instance.new("Folder")
dossierFX.Name = "EffetsPioche"
dossierFX.Parent = workspace
local eclatsActifs = 0

local function effetPart(props: {[string]: any}): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for cle, valeur in props do
		(p :: any)[cle] = valeur
	end
	p.Parent = dossierFX
	return p
end

local function ancre(position: Vector3, duree: number): Part
	local p = effetPart({Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), Position = position})
	Debris:AddItem(p, duree)
	return p
end

local function emettre(parent: Instance, props: {[string]: any}, n: number)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.Rate = 0
	for cle, valeur in props do
		(e :: any)[cle] = valeur
	end
	e.Parent = parent
	e:Emit(n)
end

local function etincelles(att: Attachment, couleur: Color3, n: number, vitesse: NumberRange?)
	emettre(att, {Texture = TEX_ETINCELLE, Color = ColorSequence.new(BLANC, couleur), Size = NumberSequence.new(0.16, 0),
		Lifetime = NumberRange.new(0.4, 0.9), Speed = vitesse or NumberRange.new(8, 18), SpreadAngle = Vector2.new(75, 75),
		Acceleration = Vector3.new(0, -25, 0)}, n)
end

local function poussiere(att: Attachment, n: number)
	emettre(att, {Texture = TEX_FUMEE, LightEmission = 0, Color = ColorSequence.new(POUSSIERE), Size = NumberSequence.new(0.6, 2.2),
		Transparency = NumberSequence.new(0.45, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(80, 80), Acceleration = Vector3.new(0, 1, 0), RotSpeed = NumberRange.new(-40, 40)}, n)
end

local function son(position: Vector3, id: string, volume: number, vitesse: number?)
	local a = ancre(position, 4)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = vitesse or 1
	s.RollOffMaxDistance = 90
	s.Parent = a
	s:Play()
end

local function proximite(position: Vector3, portee: number): number
	local camera = workspace.CurrentCamera
	return math.clamp(1 - (position - camera.CFrame.Position).Magnitude / portee, 0, 1)
end

local function impact(position: Vector3, force: number, couleur: Color3)
	local proche = proximite(position, 80)
	if proche > 0 then
		secousse = math.max(secousse, force * proche)
		-- (flash d'écran retiré : retour d'un joueur, trop fort ; la fonction eclair reste disponible)
	end
	if proximite(position, 140) <= 0 then return end
	-- onde de choc
	local rayon, duree = 2.5 + 1.5 * force, 0.3 + 0.1 * force
	local o = effetPart({Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), Color = couleur, Transparency = 0.2,
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))})
	TweenService:Create(o, TweenInfo.new(duree, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = Vector3.new(0.12, rayon * 2, rayon * 2),
		Transparency = 1}):Play()
	Debris:AddItem(o, duree + 0.1)
	-- étincelles, poussière, lueur
	local a = ancre(position, 2)
	local att = Instance.new("Attachment")
	att.Parent = a
	etincelles(att, couleur, math.floor(18 * force))
	poussiere(att, math.floor(4 * force))
	-- (lueur PointLight au point d'impact retirée : retour d'un joueur, lumière trop forte à chaque coup)
end

local function eclats(position: Vector3, taille: Vector3, couleurBloc: Color3, materiau: Enum.Material, couleur: Color3)
	local proche = proximite(position, 140)
	if proche > 0 and eclatsActifs < MAX_ECLATS_ACTIFS and typeof(taille) == "Vector3" then
		local cote = math.max(taille.X, taille.Y, taille.Z)
		for _ = 1, if proche > 0.6 then 8 else 4 do
			local t = (0.2 + math.random() * 0.3) * math.min(cote, 4)
			local e = Instance.new("Part")
			e.Size = Vector3.new(t, t, t)
			e.CFrame = CFrame.new(position + Vector3.new((math.random() - 0.5) * taille.X, (math.random() - 0.5) * taille.Y,
				(math.random() - 0.5) * taille.Z)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			e.Color = if typeof(couleurBloc) == "Color3" then couleurBloc else POUSSIERE
			e.Material = if typeof(materiau) == "EnumItem" then materiau else Enum.Material.Slate
			e.CanQuery = false
			e.CanTouch = false
			e.CastShadow = false
			e.TopSurface = Enum.SurfaceType.Smooth
			e.BottomSurface = Enum.SurfaceType.Smooth
			e.Parent = dossierFX
			e.AssemblyLinearVelocity = Vector3.new(math.random(-16, 16), math.random(16, 30), math.random(-16, 16))
			e.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10))
			eclatsActifs += 1
			task.delay(1.2, function()
				if e.Parent then
					TweenService:Create(e, TweenInfo.new(0.5), {Transparency = 1, Size = e.Size * 0.3}):Play()
				end
			end)
			task.delay(1.8, function()
				eclatsActifs -= 1
				e:Destroy()
			end)
		end
	end
	impact(position, 1.5, couleur)
end

-- surbrillance du minerai qui se fissure : une seule par client, déplacée de bloc en bloc
local fissure = Instance.new("Highlight")
fissure.Name = "FissureMinerai"
fissure.OutlineColor = BLANC
fissure.DepthMode = Enum.HighlightDepthMode.Occluded
fissure.Enabled = false
fissure.Parent = dossierFX

fxEvent.OnClientEvent:Connect(function(genre: string, position: any, a: any, b: any, c: any, d: any)
	if typeof(position) ~= "Vector3" then return end
	if genre == "impact" then
		impact(position, tonumber(a) or 1, if typeof(b) == "Color3" then b else Color3.fromRGB(255, 220, 160))
	elseif genre == "eclats" then
		eclats(position, a, b, c, if typeof(d) == "Color3" then d else BLANC)
	elseif genre == "vide" then
		if proximite(position, 100) <= 0 then return end
		local att = Instance.new("Attachment")
		att.Parent = ancre(position, 1.5)
		etincelles(att, if typeof(b) == "Color3" then b else BLANC, 10, NumberRange.new(3, 7))
	elseif genre == "son" and type(a) == "string" then
		son(position, a, tonumber(b) or 0.6, tonumber(c))
	elseif genre == "melange" and type(a) == "table" then
		for _, couche in a do
			task.delay(tonumber(couche[4]) or 0, son, position, couche[1], couche[2], couche[3])
		end
	elseif genre == "fissure" then
		local usure = tonumber(a) or 1
		if typeof(c) == "Instance" and c:IsA("BasePart") and c.Parent and usure < 1 then
			fissure.Adornee = c
			fissure.FillColor = if typeof(b) == "Color3" then b else BLANC
			fissure.FillTransparency = 1 - 0.12 * usure -- voile très léger (avant 0,5 : trop lumineux) ; le contour montre l'usure
			fissure.OutlineTransparency = 1 - 0.8 * usure
			fissure.Enabled = true
		else
			fissure.Enabled = false
			fissure.Adornee = nil
		end
	end
end)

RunService:BindToRenderStep("PiocheSecousse", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if secousse < 0.01 then
		secousse = 0
		return
	end
	local camera = workspace.CurrentCamera
	local t = os.clock() * 30
	local rx = math.noise(t, 0.31) * secousse * 0.04
	local ry = math.noise(0.73, t) * secousse * 0.04
	local rz = math.noise(t, t * 0.5) * secousse * 0.02
	camera.CFrame = camera.CFrame * CFrame.Angles(rx, ry, rz)
	secousse *= math.exp(-dt * 6)
end)
