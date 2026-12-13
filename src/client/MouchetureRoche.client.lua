--!strict
-- Roche mouchetée · SCRIPT CLIENT (phase 3 du ressenti du minage, 07/12).
-- Près d'un filon de minerai, la roche de la mine privée porte l'attribut « Veine » (MinePrivee.creerBloc) : on y
-- ajoute des paillettes de la couleur du minerai, pour qu'on voie où creuser. Seulement dans SA mine et près du
-- joueur (RAYON), pour garder peu d'instances ; tout est local (Textures, image intégrée à Roblox).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MineraisModeles = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("MineraisModeles"))

local joueur = Players.LocalPlayer
local RAYON = 30 -- studs autour de la caméra
local MARGE = 8 -- on n'enlève qu'un peu plus loin (pas de clignotement en bordure)
local PERIODE = 0.4
local IMAGE = "rbxasset://textures/particles/sparkles_main.dds"
local FACES = Enum.NormalId:GetEnumItems()
local BLANC = Color3.new(1, 1, 1)

local poses: {[BasePart]: {Texture}} = {}

-- 13/12 (optimisation) : paillettes seulement sur les faces tournées vers la caméra au moment de la pose (3 au plus,
-- avant 6 : les faces cachées dans la roche coûtaient autant à dessiner)
local function poser(bloc: BasePart, id: string, oeil: Vector3)
	local visuel = MineraisModeles.VISUEL[id]
	local couleur = if visuel then visuel.couleur:Lerp(BLANC, 0.35) else BLANC
	local r = Random.new((tonumber(bloc:GetAttribute("Colonne")) or 0) * 7349 + (tonumber(bloc:GetAttribute("Ligne")) or 0) * 131
		+ (tonumber(bloc:GetAttribute("Couche")) or 0) * 977)
	local liste = {}
	local versOeil = bloc.CFrame:PointToObjectSpace(oeil)
	for _, face in FACES do
		local normale = Vector3.fromNormalId(face)
		if normale:Dot(versOeil) <= 0 then continue end
		local t = Instance.new("Texture")
		t.Name = "Moucheture"
		t.Texture = IMAGE
		t.Face = face
		t.Color3 = couleur
		-- tuiles plus grandes que la moitié du bloc, décalées au hasard : un à trois éclats par face, pas une grille
		t.StudsPerTileU = r:NextNumber(1.5, 2.6)
		t.StudsPerTileV = r:NextNumber(1.5, 2.6)
		t.OffsetStudsU = r:NextNumber(0, 2.6)
		t.OffsetStudsV = r:NextNumber(0, 2.6)
		t.Transparency = 0.1
		-- bloc caché par la prédiction de casse (FrappeLocale) : les paillettes disparaissent avec lui
		t.LocalTransparencyModifier = bloc.LocalTransparencyModifier
		t.Parent = bloc
		table.insert(liste, t)
	end
	poses[bloc] = liste
end

local function retirer(bloc: BasePart)
	local liste = poses[bloc]
	if not liste then return end
	poses[bloc] = nil
	for _, t in liste do t:Destroy() end
end

-- 13/12 (optimisation) : avant, toutes les 0,4 s on lisait l'attribut de CHAQUE bloc de la mine (des milliers après une
-- longue partie : saccades régulières). Maintenant on ne demande à Roblox que les blocs proches de la caméra.
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Include
while true do
	task.wait(PERIODE)
	local dossier = workspace:FindFirstChild("MinesPrivees")
	local mine = dossier and dossier:FindFirstChild("MinePrivee_" .. joueur.UserId)
	local massif = mine and mine:FindFirstChild("MurDeBlocs")
	local camera = workspace.CurrentCamera
	local centre = if camera then camera.CFrame.Position else nil
	for bloc in poses do
		if not bloc.Parent or not massif or not bloc:IsDescendantOf(massif) or not centre
			or (bloc.Position - centre).Magnitude > RAYON + MARGE or bloc:GetAttribute("Avance") == true then
			retirer(bloc)
		end
	end
	if massif and centre then
		op.FilterDescendantsInstances = {massif}
		for _, bloc in workspace:GetPartBoundsInRadius(centre, RAYON, op) do
			if not poses[bloc] and bloc:GetAttribute("Avance") ~= true then -- bloc d'avance : caché, pas de paillettes
				local id = bloc:GetAttribute("Veine")
				if type(id) == "string" then poser(bloc, id, centre) end
			end
		end
	end
end
