--!strict
-- Aperçu du coup de pioche · SCRIPT CLIENT (07/12).
-- Un cadre fin, posé sur la face visée, entoure exactement ce que le prochain coup va toucher
-- (FrappeLocale.apercu : même visée et mêmes règles que la frappe) : les blocs du trou dans sa mine privée, ou le nœud de minerai visé.
-- Blanc = roche, doré = minerai, orange = très dur, rouge = hors de portée de la pioche.
-- Le cadre glisse d'une case à l'autre pour suivre le viseur ; il n'existe que chez ce joueur (dans la caméra).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FrappeLocale = require(script.Parent:WaitForChild("FrappeLocale"))

local joueur = Players.LocalPlayer

local PERIODE = 1 / 20 -- calcul de l'aperçu (s)
local LISSAGE = 30 -- vitesse du glissement du cadre
local ECART = 0.06 -- le cadre flotte juste devant la face visée
local RETRAIT = 0.14 -- et reste un peu en dedans de ses bords : au fond d'un trou, les parois ne le cachent pas
local EPAISSEUR = 0.02

local COULEURS = {
	roche = Color3.new(1, 1, 1),
	fissure = Color3.new(1, 1, 1),
	minerai = Color3.fromRGB(255, 215, 90),
	dur = Color3.fromRGB(255, 160, 50),
	bloque = Color3.fromRGB(255, 60, 50),
}

local boite = Instance.new("Part")
boite.Name = "ApercuCoup"
boite.Anchored = true
boite.CanCollide = false
boite.CanQuery = false
boite.CanTouch = false
boite.CastShadow = false
boite.Transparency = 1
boite.Size = Vector3.one

local cadre = Instance.new("SelectionBox")
cadre.Adornee = boite
cadre.LineThickness = 0.012 -- discret : un fil, pas une bordure
cadre.Color3 = COULEURS.roche
cadre.SurfaceColor3 = COULEURS.roche
cadre.Transparency = 0.55
cadre.SurfaceTransparency = 0.97
cadre.Visible = false
cadre.Parent = boite

-- cible du cadre (là où il doit aller) et état courant (là où il est)
local cibleCF: CFrame? = nil
local cibleTaille = Vector3.one
local visible = false
local prochain = 0

-- Boîte qui contient toutes les parties, dans l'orientation de la première (les blocs d'une mine sont alignés)
local function englober(parties: {BasePart}): (CFrame, Vector3)
	local premiere = parties[1]
	local parent = premiere.Parent
	if #parties == 1 and parent and parent:IsA("Model") and parent.PrimaryPart == premiere then
		local cf, taille = parent:GetBoundingBox()
		return cf, taille
	end
	local repere = premiere.CFrame.Rotation + premiere.Position
	local mini, maxi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in parties do
		local c = repere:PointToObjectSpace(p.Position)
		local demi = p.Size / 2
		mini = mini:Min(c - demi)
		maxi = maxi:Max(c + demi)
	end
	return repere * CFrame.new((mini + maxi) / 2), maxi - mini
end

-- Face de la boîte tournée vers la caméra, en cadre plat (une boîte 3D se cacherait dans les arêtes du trou)
local function faceVisible(cf: CFrame, taille: Vector3, camera: Camera): (CFrame, Vector3)
	local loc = cf:PointToObjectSpace(camera.CFrame.Position)
	local demi = taille / 2
	local rx, ry, rz = math.abs(loc.X) / demi.X, math.abs(loc.Y) / demi.Y, math.abs(loc.Z) / demi.Z
	local function bord(v: number): number
		return math.max(0.4, v - RETRAIT)
	end
	if rx >= ry and rx >= rz then
		local s = if loc.X >= 0 then 1 else -1
		return cf * CFrame.new(s * (demi.X + ECART), 0, 0), Vector3.new(EPAISSEUR, bord(taille.Y), bord(taille.Z))
	elseif ry >= rz then
		local s = if loc.Y >= 0 then 1 else -1
		return cf * CFrame.new(0, s * (demi.Y + ECART), 0), Vector3.new(bord(taille.X), EPAISSEUR, bord(taille.Z))
	end
	local s = if loc.Z >= 0 then 1 else -1
	return cf * CFrame.new(0, 0, s * (demi.Z + ECART)), Vector3.new(bord(taille.X), bord(taille.Y), EPAISSEUR)
end

local function calculer(camera: Camera)
	local perso = joueur.Character
	local outil = perso and perso:FindFirstChildOfClass("Tool")
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	if not outil or not outil:GetAttribute("PiocheId") or not humain or humain.Health <= 0 then
		visible = false
		return
	end
	local issue, parties = FrappeLocale.apercu(outil)
	if not issue or #parties == 0 then
		visible = false
		return
	end
	local cf, taille = englober(parties)
	if game:GetService("CollectionService"):HasTag(parties[1], "Minerai") then
		-- nœud de minerai : boîte calée sur ses pièces VISIBLES seulement (sa zone de frappe invisible est plus grosse
		-- que le caillou et faisait un carré trop large), à peine plus grande que le minerai
		local modele = parties[1].Parent
		if modele and modele:IsA("Model") then
			local visibles: {BasePart} = {}
			for _, d in modele:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.5 then -- ni zone de frappe invisible ni halo translucide
					table.insert(visibles, d)
				end
			end
			if #visibles > 0 then
				local repere = (modele.PrimaryPart or visibles[1]).CFrame
				local mini, maxi = Vector3.one * math.huge, -Vector3.one * math.huge
				for _, p in visibles do
					-- coins de chaque pièce dans le repère du nœud (pièces tournées comprises)
					local demi = p.Size / 2
					for _, sx in {-1, 1} do
						for _, sy in {-1, 1} do
							for _, sz in {-1, 1} do
								local c = repere:PointToObjectSpace(p.CFrame:PointToWorldSpace(Vector3.new(sx * demi.X, sy * demi.Y, sz * demi.Z)))
								mini = mini:Min(c)
								maxi = maxi:Max(c)
							end
						end
					end
				end
				cf, taille = repere * CFrame.new((mini + maxi) / 2), maxi - mini
			end
		end
		taille += Vector3.one * 0.2 -- un peu plus grand que le minerai
	else
		cf, taille = faceVisible(cf, taille, camera)
	end
	local couleur = COULEURS[issue] or COULEURS.roche
	cadre.Color3 = couleur
	cadre.SurfaceColor3 = couleur
	if not visible or not cibleCF or (taille - cibleTaille):Abs().Magnitude > 6 or (taille.X <= EPAISSEUR) ~= (cibleTaille.X <= EPAISSEUR)
		or (taille.Y <= EPAISSEUR) ~= (cibleTaille.Y <= EPAISSEUR) then
		boite.CFrame, boite.Size = cf, taille -- apparaît directement à sa place (ou change de face)
	end
	cibleCF, cibleTaille = cf, taille
	visible = true
end

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	if boite.Parent ~= camera then boite.Parent = camera end
	local t = os.clock()
	if t >= prochain then
		prochain = t + PERIODE
		local ok = pcall(calculer, camera)
		if not ok then visible = false end
	end
	cadre.Visible = visible and camera.CameraType == Enum.CameraType.Custom
	if visible and cibleCF then
		local a = 1 - math.exp(-LISSAGE * dt)
		boite.CFrame = boite.CFrame:Lerp(cibleCF, a)
		boite.Size = boite.Size:Lerp(cibleTaille, a)
	end
end)
