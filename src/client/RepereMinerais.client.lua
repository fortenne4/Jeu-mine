--!strict
-- Repère des minerais · SCRIPT CLIENT (07/12)
-- Quand on s'approche d'un minerai minable (tag « Minerai »), il est entouré d'un contour jaune-orangé : on distingue
-- tout de suite un minerai d'un simple bloc de roche. Le contour apparaît en fondu à PORTEE studs et disparaît en
-- s'éloignant. Seuls les MAX minerais les plus proches sont entourés : Roblox n'affiche qu'environ 31 Highlight à la
-- fois (auras, mobs, tutoriel…), on en garde donc un petit lot réutilisé.
-- Contour « Occluded » : un minerai encore enfoui dans la roche n'est pas trahi à travers les murs.
-- Tout est local : rien n'est envoyé au serveur.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer

local TAG = "Minerai"
local PORTEE = 14 -- studs : au-delà, plus de contour
local FONDU = 4 -- studs de fondu avant PORTEE
local MAX = 4 -- minerais entourés en même temps
local INTERVALLE = 0.25 -- secondes entre deux recherches des plus proches (10/12 : 0,15 → 0,25, optimisation)
local COULEUR = Color3.fromRGB(255, 176, 40)
local OPACITE_MIN = 0.05 -- transparence du contour tout près

local dossier = Instance.new("Folder")
dossier.Name = "RepereMinerais"
dossier.Parent = workspace -- créé côté client : jamais répliqué

type Repere = {contour: Highlight, cible: Instance?, transparence: number}
local reperes: {Repere} = {}
for i = 1, MAX do
	local h = Instance.new("Highlight")
	h.Name = "ContourMinerai" .. i
	h.FillTransparency = 1
	h.OutlineColor = COULEUR
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = dossier
	reperes[i] = {contour = h, cible = nil, transparence = 1}
end

-- le modèle entier du minerai (rocher + cristaux) si le cœur tagué en fait partie, sinon le cœur seul
local function objetDe(coeur: Instance): Instance
	local parent = coeur.Parent
	if parent and parent:IsA("Model") and parent ~= workspace then
		return parent
	end
	return coeur
end

local function positionDe(o: Instance): Vector3?
	if o:IsA("BasePart") then return o.Position end
	if o:IsA("Model") then return o:GetPivot().Position end
	return nil
end

local function racine(): BasePart?
	local perso = joueur.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

type Candidat = {objet: Instance, distance: number}
local voulus: {Candidat} = {}

local function chercher()
	table.clear(voulus)
	local r = racine()
	if not r then return end
	local moi = r.Position
	for _, coeur in CollectionService:GetTagged(TAG) do
		if not coeur:GetAttribute("PNJ") and coeur:IsDescendantOf(workspace) then
			local pv = coeur:GetAttribute("PV")
			local p = positionDe(coeur)
			if p and (type(pv) ~= "number" or pv > 0) then
				local d = (p - moi).Magnitude
				if d < PORTEE then
					table.insert(voulus, {objet = objetDe(coeur), distance = d})
				end
			end
		end
	end
	table.sort(voulus, function(a, b) return a.distance < b.distance end)
end

local prochaine = 0
RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock()
	if t >= prochaine then
		prochaine = t + INTERVALLE
		chercher()
		-- chaque minerai garde son contour d'une recherche à l'autre (pas de clignotement)
		local garde: {[Instance]: number} = {}
		for i = 1, math.min(MAX, #voulus) do
			garde[voulus[i].objet] = voulus[i].distance
		end
		local libres: {Repere} = {}
		for _, rp in reperes do
			if rp.cible and garde[rp.cible] then
				garde[rp.cible] = nil
			else
				rp.cible = nil
				table.insert(libres, rp)
			end
		end
		for objet in garde do
			local rp = table.remove(libres)
			if not rp then break end
			rp.cible = objet
			rp.transparence = 1
			rp.contour.OutlineTransparency = 1
			rp.contour.Adornee = objet
		end
	end
	-- fondu selon la distance, lissé à chaque image
	local r = racine()
	local alpha = 1 - math.exp(-10 * dt)
	for _, rp in reperes do
		local cible = rp.cible
		local voulu = 1
		if cible and cible.Parent and r then
			local p = positionDe(cible)
			if p then
				local d = (p - r.Position).Magnitude
				voulu = OPACITE_MIN + (1 - OPACITE_MIN) * math.clamp((d - (PORTEE - FONDU)) / FONDU, 0, 1)
			end
		end
		rp.transparence += (voulu - rp.transparence) * alpha
		if rp.transparence > 0.98 and voulu >= 1 then
			rp.transparence = 1
		end
		local visible = rp.transparence < 0.99
		rp.contour.OutlineTransparency = rp.transparence
		if rp.contour.Enabled ~= visible then
			rp.contour.Enabled = visible
		end
		if not visible and not rp.cible and rp.contour.Adornee then
			rp.contour.Adornee = nil
		end
	end
end)
