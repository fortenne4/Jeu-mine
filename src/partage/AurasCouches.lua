--!strict
-- Identité de chaque couche pour la découverte et l'aura de profondeur (14/12) :
-- DecouverteCouche.client (cinématique de la 1re fois) et AuraProfondeur.client (aura permanente vue par tous).
-- couleur : teinte de l'onde, du titre et de l'aura ; phrase : sous-titre de la découverte ;
-- particules : "etincelles" | "braises" | "fumee" (textures intégrées de Roblox) ; grave : 0 (aigu) … 1 (très grave).

local rgb = Color3.fromRGB

export type Aura = {couleur: Color3, phrase: string, particules: string, grave: number}

local AurasCouches = {}

AurasCouches.LISTE = {
	[1] = {couleur = rgb(214, 170, 120), phrase = "La terre battue — là où tout commence", particules = "etincelles", grave = 0},
	[2] = {couleur = rgb(236, 192, 120), phrase = "Les falaises de grès — le sable des déserts oubliés", particules = "etincelles", grave = 0.1},
	[3] = {couleur = rgb(196, 212, 232), phrase = "La roche grise — le cœur froid de la montagne", particules = "etincelles", grave = 0.25},
	[4] = {couleur = rgb(255, 136, 56), phrase = "Les orgues de basalte — là où la terre a refroidi", particules = "braises", grave = 0.4},
	[5] = {couleur = rgb(150, 226, 255), phrase = "Le glacier enfoui — un hiver figé depuis mille ans", particules = "etincelles", grave = 0.55},
	[6] = {couleur = rgb(206, 124, 255), phrase = "Les cavernes de cristal — la roche qui chante", particules = "etincelles", grave = 0.7},
	[7] = {couleur = rgb(255, 84, 32), phrase = "Le cœur de magma — la terre en fusion", particules = "braises", grave = 0.85},
	[8] = {couleur = rgb(150, 70, 255), phrase = "Le Néant — là où s'arrête le monde", particules = "fumee", grave = 1},
} :: {[number]: Aura}

AurasCouches.ROMAINS = {"I", "II", "III", "IV", "V", "VI", "VII", "VIII"}

AurasCouches.TEXTURES = {
	etincelles = "rbxasset://textures/particles/sparkles_main.dds",
	braises = "rbxasset://textures/particles/fire_main.dds",
	fumee = "rbxasset://textures/particles/smoke_main.dds",
}

-- Émetteur de particules d'aura autour d'un personnage. force : 0 (aura permanente, discrète) … 1 (découverte)
function AurasCouches.emetteur(couche: number, force: number): ParticleEmitter
	local a = AurasCouches.LISTE[couche] or AurasCouches.LISTE[1]
	local e = Instance.new("ParticleEmitter")
	e.Name = "AuraCouche"
	e.Texture = AurasCouches.TEXTURES[a.particules] or AurasCouches.TEXTURES.etincelles
	e.Color = ColorSequence.new(a.couleur:Lerp(Color3.new(1, 1, 1), 0.35), a.couleur)
	e.LightEmission = 1
	e.LightInfluence = 0
	local taille = if a.particules == "fumee" then 1.2 elseif a.particules == "braises" then 0.6 else 0.45 -- 14/12 : vu en jeu, trop discrète
	taille *= 1 + force * 0.6
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, taille), NumberSequenceKeypoint.new(1, 0)})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, if a.particules == "fumee" then 0.55 else 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(1.2, 2.2)
	e.Speed = NumberRange.new(0.6 + force * 1.5, 1.4 + force * 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, if a.particules == "braises" or a.particules == "fumee" then 1.6 else 0.4, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rate = 8 + couche * 1.2 + force * 40
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	return e
end

return AurasCouches
