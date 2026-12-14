--!strict
-- Aura des pioches en mouvement · SCRIPT CLIENT (14/12, fluidité entre joueurs).
-- Avant, le serveur animait lui-même l'aura de chaque pioche : jusqu'à 18 coques dessoudées puis ressoudées toutes les
-- 0,12 s, des éclairs, une lumière et des pièces motorisées par la physique. Chaque soudure refaite oblige Roblox à
-- recalculer tout le corps du joueur chez tout le monde : on voyait les autres saccader. Maintenant le serveur pose
-- une aura immobile (AuraPioche) et chaque joueur l'anime chez lui, sans jamais toucher aux soudures :
--   • coques qui ondulent (taille et transparence), éclairs, lumière qui respire ;
--   • ailes, auréole, vortex, cercles de runes : Motor6D.Transform (attributs « Tourne » et « Bat » du moteur).
-- Au-delà de PORTEE, l'aura est figée et ses coques et son contour sont cachés (de loin, on ne les distingue pas).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Coques = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("CoquesPioches"))

local PORTEE = 70 -- studs : aura animée
local SORTIE = 80 -- studs : aura coupée (écart avec PORTEE : pas de clignotement à la limite)
local PERIODE_TRI = 0.3 -- s entre deux mesures de distance
local PERIODE_ONDE = 0.12 -- s entre deux ondulations (même rythme qu'avant)
local COQUES_PAR_ONDE = 12

type Coque = {piece: BasePart, opaque: number, couche: number, pos: Vector3, taille: Vector3}
type Moteur = {joint: Motor6D, tourne: number?, bat: number?}
type Eclair = {arc: Beam, a0: Attachment, a1: Attachment}
type Aura = {
	volume: BasePart, graine: Vector3, flammes: boolean, proche: boolean, aRelire: boolean, t: number,
	coques: {Coque}, vivantes: {Coque}, connues: {[Instance]: boolean}, moteurs: {Moteur}, eclairs: {Eclair},
	lumiere: PointLight?, lien: RBXScriptConnection,
}

local auras: {[BasePart]: Aura} = {}

local function hasardDans(taille: Vector3): Vector3
	return Vector3.new((math.random() - 0.5) * taille.X, (math.random() - 0.5) * taille.Y, (math.random() - 0.5) * taille.Z)
end

-- Range les pièces de l'aura (elles peuvent arriver en plusieurs fois par le réseau)
local function relire(a: Aura)
	a.aRelire = false
	for _, d in a.volume:GetDescendants() do
		if a.connues[d] then
			continue
		end
		if d:IsA("BasePart") and d:GetAttribute("Coque") then
			a.connues[d] = true
			local couche, pos, taille = d:GetAttribute("CoucheCoque"), d:GetAttribute("Repere"), d:GetAttribute("TaillePiece")
			local opaque = d:GetAttribute("Opaque")
			local c: Coque = {
				piece = d, opaque = if type(opaque) == "number" then opaque else d.Transparency,
				couche = if type(couche) == "number" then couche else 1,
				pos = if typeof(pos) == "Vector3" then pos else Vector3.zero,
				taille = if typeof(taille) == "Vector3" then taille else d.Size,
			}
			table.insert(a.coques, c)
			if c.couche > 1 and typeof(taille) == "Vector3" then
				table.insert(a.vivantes, c)
			end
			if not a.proche then
				d.Transparency = 1
			end
		elseif d:IsA("Motor6D") then
			a.connues[d] = true
			local tourne, bat = d:GetAttribute("Tourne"), d:GetAttribute("Bat")
			table.insert(a.moteurs, {joint = d, tourne = if type(tourne) == "number" then tourne else nil,
				bat = if type(bat) == "number" then bat else nil})
		elseif d:IsA("Beam") and string.sub(d.Name, 1, 6) == "Eclair" and d.Attachment0 and d.Attachment1 then
			a.connues[d] = true
			table.insert(a.eclairs, {arc = d, a0 = d.Attachment0 :: Attachment, a1 = d.Attachment1 :: Attachment})
		elseif d:IsA("PointLight") then
			a.connues[d] = true
			a.lumiere = d
		end
	end
end

local function montrer(a: Aura, proche: boolean)
	a.proche = proche
	for _, c in a.coques do
		c.piece.Transparency = if proche then c.opaque else 1
	end
	for _, e in a.eclairs do
		e.arc.Enabled = false
	end
	local outil = a.volume.Parent
	local contour = outil and outil:FindFirstChild("ContourAura")
	if contour and contour:IsA("Highlight") then
		contour.Enabled = proche
	end
end

local function ajouter(volume: Instance)
	if not volume:IsA("BasePart") or auras[volume] then
		return
	end
	local a: Aura = {
		volume = volume, graine = Vector3.new(math.random(), math.random(), math.random()) * 500,
		flammes = volume:GetAttribute("Flammes") == true, proche = true, aRelire = true, t = math.random() * 10,
		coques = {}, vivantes = {}, connues = {}, moteurs = {}, eclairs = {}, lumiere = nil, lien = nil :: any,
	}
	a.lien = volume.DescendantAdded:Connect(function()
		a.aRelire = true
	end)
	auras[volume] = a
end

local function retirer(volume: Instance)
	local a = auras[volume :: BasePart]
	if a then
		a.lien:Disconnect()
		auras[volume :: BasePart] = nil
	end
end

CollectionService:GetInstanceAddedSignal(Coques.TAG):Connect(ajouter)
CollectionService:GetInstanceRemovedSignal(Coques.TAG):Connect(retirer)
for _, v in CollectionService:GetTagged(Coques.TAG) do
	ajouter(v)
end

local function onduler(a: Aura)
	if #a.vivantes > 0 then
		a.t += 0.15 * (if a.flammes then 2 else 1)
		for _ = 1, math.min(COQUES_PAR_ONDE, #a.vivantes) do
			local c = a.vivantes[math.random(#a.vivantes)]
			local seuil = Coques.COUCHES[c.couche].seuil
			local n = Coques.bruit(c.pos, c.couche, a.t, a.graine)
			c.piece.Size = (Coques.taille(c.taille, c.couche, math.max(n, seuil), a.flammes))
			c.piece.Transparency = if n >= seuil * 0.8 then c.opaque else 1
		end
	end
	for _, e in a.eclairs do
		local visible = math.random() < 0.6
		e.arc.Enabled = visible
		if visible then
			e.a0.Position = hasardDans(a.volume.Size)
			e.a1.Position = e.a0.Position + hasardDans(Vector3.one * 1.5)
			e.arc.CurveSize0 = (math.random() - 0.5) * 1.2
			e.arc.CurveSize1 = (math.random() - 0.5) * 1.2
		end
	end
end

local prochainTri, prochaineOnde = 0, 0
RunService.PreSimulation:Connect(function()
	if next(auras) == nil then
		return
	end
	local t = os.clock()
	local camera = workspace.CurrentCamera
	local trier, onde = t >= prochainTri, t >= prochaineOnde
	if trier then
		prochainTri = t + PERIODE_TRI
	end
	if onde then
		prochaineOnde = t + PERIODE_ONDE
	end
	for volume, a in auras do
		local outil = volume.Parent
		local porteur = outil and outil.Parent
		if not porteur or not porteur:IsA("Model") or not camera then
			continue -- pioche rangée dans le sac
		end
		if a.aRelire then
			relire(a)
		end
		if trier then
			local d = (volume.Position - camera.CFrame.Position).Magnitude
			local proche = d < (if a.proche then SORTIE else PORTEE)
			if proche ~= a.proche then
				montrer(a, proche)
			end
		end
		if not a.proche then
			continue
		end
		for _, m in a.moteurs do
			if m.tourne then
				m.joint.Transform = CFrame.Angles(t * m.tourne % (2 * math.pi), 0, 0)
			elseif m.bat then
				-- battement d'ailes entre -10° et +18°, un aller-retour toutes les 1,4 s
				m.joint.Transform = CFrame.Angles(m.bat * math.rad(4 + 14 * math.sin(t * math.pi / 0.7)), 0, 0)
			end
		end
		if onde then
			onduler(a)
		end
		local l = a.lumiere
		if l then
			local mini, maxi = l:GetAttribute("Mini"), l:GetAttribute("Maxi")
			if type(mini) == "number" and type(maxi) == "number" then
				l.Brightness = mini + (maxi - mini) * (0.5 - 0.5 * math.cos(t * math.pi / 0.9))
			end
		end
	end
end)
