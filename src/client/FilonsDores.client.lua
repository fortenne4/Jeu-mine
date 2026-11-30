--!strict
-- Filons dorés · SCRIPT CLIENT : un nœud de minerai « Dore » (FilonsDores.server) scintille d'or et éclaire la roche
-- autour de lui, pour qu'on le repère de loin dans sa mine. Effet local, rien de répliqué.

local CollectionService = game:GetService("CollectionService")

local OR = Color3.fromRGB(255, 206, 72)

local function decorer(coeur: Instance)
	if not coeur:IsA("BasePart") or coeur:GetAttribute("Dore") ~= true or coeur:FindFirstChild("LueurDoree") then return end
	local lumiere = Instance.new("PointLight")
	lumiere.Name = "LueurDoree"
	lumiere.Color = OR
	lumiere.Brightness = 1.6
	lumiere.Range = 12
	lumiere.Shadows = false
	lumiere.Parent = coeur
	local p = Instance.new("ParticleEmitter")
	p.Name = "ScintillementDore"
	p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	p.Color = ColorSequence.new(OR, Color3.fromRGB(255, 250, 210))
	p.LightEmission = 1
	p.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0)})
	p.Transparency = NumberSequence.new(0.1, 1)
	p.Lifetime = NumberRange.new(0.6, 1.2)
	p.Rate = 7
	p.Speed = NumberRange.new(0.5, 1.5)
	p.SpreadAngle = Vector2.new(180, 180)
	p.Parent = coeur
end

local function suivre(coeur: Instance)
	decorer(coeur)
	coeur:GetAttributeChangedSignal("Dore"):Connect(function()
		decorer(coeur)
	end)
end

CollectionService:GetInstanceAddedSignal("Minerai"):Connect(suivre)
for _, coeur in CollectionService:GetTagged("Minerai") do
	suivre(coeur)
end
