--!strict
-- Épées légères · MODULE SERVEUR (ServerScriptService › Jeu › EpeesLegeres), utilisé par Epee.server
-- Une épée voxel compte 26 à 85 petites pièces soudées : chacune est envoyée à tous les joueurs, puis déplacée à chaque
-- image avec le bras (deux lames du Général-lion : 170 pièces). Ici, les pièces d'une même matière sont fusionnées
-- (UnionAsync, couleurs gardées) : même apparence, 5 à 10 fois moins de pièces.
-- Ne concerne que l'épée tenue en main : les icônes, la forge et la boutique gardent le modèle ArmesVoxels d'origine.
-- Jamais fusionnés : la poignée (Handle), « Lame » (traînée, étincelles de parade) et les pièces qui portent une
-- lumière, des particules ou une attache (« Cristal »). Épées importées (MeshPart) : laissées telles quelles.

local GeometryService = game:GetService("GeometryService")

local EpeesLegeres = {}

local NOM_FUSION = "Fusion"
local OMBRE_MARGE = 0.12 -- studs
local OMBRE_MINI = 0.3 -- studs : une pièce plus petite que ça n'a pas d'ombre visible

local function aPart(p: BasePart, poignee: BasePart): boolean
	if p == poignee or p.Name == "Lame" then
		return true
	end
	for _, c in p:GetChildren() do
		if c:IsA("Light") or c:IsA("Attachment") or c:IsA("ParticleEmitter") then
			return true
		end
	end
	return false
end

local function pieces(racine: Instance): {BasePart}
	local liste: {BasePart} = {}
	for _, p in racine:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(liste, p)
		end
	end
	return liste
end

local function souder(poignee: BasePart, p: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = poignee
	w.Part1 = p
	w.Parent = p
end

-- Retire l'ombre portée des détails dont l'ombre se confond avec celle d'une pièce plus grosse (facettes, arêtes,
-- liens, rivets…) : le contour de l'ombre ne change pas à OMBRE_MARGE près. Seules les boîtes pleines couvrent les autres.
function EpeesLegeres.ombres(racine: Instance)
	local liste = pieces(racine)
	local function volume(p: BasePart): number
		return p.Size.X * p.Size.Y * p.Size.Z
	end
	table.sort(liste, function(a, b)
		return volume(a) > volume(b)
	end)
	local couvrantes: {BasePart} = {}
	for _, p in liste do
		if not p.CastShadow or p:IsA("MeshPart") then
			continue
		end
		local t = p.Size
		local inutile = math.max(t.X, t.Y, t.Z) <= OMBRE_MINI
		for _, q in couvrantes do
			if inutile then
				break
			end
			-- demi-boîte de p mesurée dans le repère de q
			local cf = q.CFrame:ToObjectSpace(p.CFrame)
			local x, y, z = cf.XVector * t.X / 2, cf.YVector * t.Y / 2, cf.ZVector * t.Z / 2
			local r = q.Size / 2 + Vector3.one * OMBRE_MARGE
			inutile = math.abs(cf.X) + math.abs(x.X) + math.abs(y.X) + math.abs(z.X) <= r.X
				and math.abs(cf.Y) + math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y) <= r.Y
				and math.abs(cf.Z) + math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z) <= r.Z
		end
		if inutile then
			p.CastShadow = false
		elseif p:IsA("Part") and p.Shape == Enum.PartType.Block then
			table.insert(couvrantes, p)
		end
	end
end

-- Fusionne les pièces d'un gabarit (hors du monde), matière par matière. ATTEND (calcul de la géométrie).
-- Renvoie true si quelque chose a été fusionné. Une matière qui échoue garde ses pièces d'origine.
-- zone (armures portées, EquipementVisuel) : sépare en plus les pièces par zone (cuisse / tibia…). La pièce fusionnée
-- reste alors dans le même sous-modèle que ses pièces d'origine et porte l'attribut « Zone » ; les pièces invisibles
-- (repères « Racine », « Centre ») sont gardées, et un modèle déjà en CSG n'est pas touché.
function EpeesLegeres.fusionner(racine: Instance, poignee: BasePart, zone: ((BasePart) -> string)?): boolean
	local groupes: {[string]: {BasePart}} = {}
	for _, p in pieces(racine) do
		if p:IsA("MeshPart") or (zone and p:IsA("PartOperation")) then
			return false
		end
		if not aPart(p, poignee) and not (zone and p.Transparency >= 1) then
			local cle = string.format("%s|%.3f|%.3f|%s", p.Material.Name, p.Reflectance, p.Transparency, if zone then zone(p) else "")
			local groupe = groupes[cle] or {}
			groupes[cle] = groupe
			table.insert(groupe, p)
		end
	end
	local fait = false
	for cle, groupe in groupes do
		if #groupe < 2 then
			continue
		end
		local premiere = groupe[1]
		local ok, res = pcall(function()
			return GeometryService:UnionAsync(premiere, {table.unpack(groupe, 2)},
				{SplitApart = false, CollisionFidelity = Enum.CollisionFidelity.Box})
		end)
		if not ok or type(res) ~= "table" or #res == 0 then
			warn("[EpeesLegeres] " .. racine.Name .. " / " .. cle .. " : fusion impossible, pièces d'origine gardées : " .. tostring(res))
			continue
		end
		local ombre = false
		for _, p in groupe do
			ombre = ombre or p.CastShadow
		end
		for _, u in res :: {any} do
			u.Name = NOM_FUSION
			u.UsePartColor = false -- garde la couleur de chaque pièce d'origine
			u.Material, u.Reflectance, u.Transparency = premiere.Material, premiere.Reflectance, premiere.Transparency
			u.CastShadow = ombre
			u.Anchored, u.CanCollide, u.CanQuery, u.CanTouch, u.Massless = false, false, false, false, true
			souder(poignee, u)
			if zone then
				u:SetAttribute("Zone", zone(premiere))
				u.Parent = premiere.Parent
			else
				u.Parent = racine
			end
		end
		for _, p in groupe do
			p:Destroy()
		end
		fait = true
	end
	return fait
end

-- Une épée donnée avant la fin de la fusion reçoit les pièces fusionnées du gabarit, sans changer d'outil (même en main).
function EpeesLegeres.remplacer(racine: Instance, poignee: BasePart, gabarit: Instance, poigneeGabarit: BasePart)
	local anciennes: {BasePart} = {}
	for _, p in pieces(racine) do
		if not aPart(p, poignee) then
			table.insert(anciennes, p)
		end
	end
	for _, p in pieces(gabarit) do
		if not aPart(p, poigneeGabarit) then
			local copie = p:Clone()
			copie:ClearAllChildren()
			copie.CFrame = poignee.CFrame * poigneeGabarit.CFrame:ToObjectSpace(p.CFrame)
			souder(poignee, copie)
			copie.Parent = racine
		end
	end
	for _, p in anciennes do
		p:Destroy()
	end
end

return EpeesLegeres
