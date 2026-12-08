--!strict
-- Musique d'ambiance en continu (surface, village, mine) : 4 morceaux calmes joués l'un après l'autre,
-- dans un ordre mélangé, avec un fondu entre deux morceaux.
-- Elle s'efface quand une autre musique prend le relais : arène de boss (attribut DansArene,
-- voir MusiqueBoss.client) ou grottes (leurs propres nappes, voir SonsGrotte.client).
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer

local MORCEAUX = {
	"rbxassetid://83946824978420", -- Forest of Soft Echoes (forêt calme, rêveuse)
	"rbxassetid://138384771239589", -- Cozy Tavern Ambience VII (taverne chaleureuse)
	"rbxassetid://86527726786738", -- Hearthside Whispers (coin du feu)
	"rbxassetid://105420708838818", -- Autumn Vale Records (village paisible)
}
local VOLUME = 0.22
local FONDU = TweenInfo.new(2.5, Enum.EasingStyle.Sine)
local FONDU_MORCEAU = 3 -- secondes de fondu sortant avant la fin d'un morceau

local son = Instance.new("Sound")
son.Name = "MusiqueAmbiance"
son.Volume = 0
son.Looped = false
son.Parent = SoundService

-- même détection que SonsGrotte.client : boîtes Centre / DemiTaille des modèles de workspace.Grottes
local function dansUneGrotte(): boolean
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local g = workspace:FindFirstChild("Grottes")
	if not (racine and g) then
		return false
	end
	local pos = racine.Position
	for _, m in g:GetChildren() do
		local c, d = m:GetAttribute("Centre"), m:GetAttribute("DemiTaille")
		if typeof(c) == "Vector3" and typeof(d) == "Vector3" then
			local r = pos - c
			if math.abs(r.X) < d.X and math.abs(r.Y) < d.Y and math.abs(r.Z) < d.Z then
				return true
			end
		end
	end
	return false
end

local function audible(): boolean
	-- la cinématique d'arrivée a sa propre musique douce
	return joueur:GetAttribute("DansArene") ~= true and joueur:GetAttribute("CinematiqueArrivee") ~= true
		and not dansUneGrotte()
end

local tweenEnCours: Tween? = nil
local function fondre(cible: number)
	if tweenEnCours then
		tweenEnCours:Cancel()
	end
	local t = TweenService:Create(son, FONDU, {Volume = cible})
	tweenEnCours = t
	t:Play()
end

-- ordre mélangé, sans rejouer deux fois de suite le même morceau
local file: {string} = {}
local dernier: string? = nil
local function suivant(): string
	if #file == 0 then
		file = table.clone(MORCEAUX)
		for i = #file, 2, -1 do
			local j = math.random(i)
			file[i], file[j] = file[j], file[i]
		end
		if file[1] == dernier and #file > 1 then
			file[1], file[#file] = file[#file], file[1]
		end
	end
	local id = table.remove(file, 1) :: string
	dernier = id
	return id
end

local actif = false
task.spawn(function()
	while true do
		son.SoundId = suivant()
		son.TimePosition = 0
		son:Play()
		if not son.IsLoaded then
			son.Loaded:Wait()
		end
		actif = audible()
		if actif then
			fondre(VOLUME)
		end
		-- on attend la fin du morceau (le fondu sortant commence un peu avant)
		while son.IsPlaying and son.TimeLength - son.TimePosition > FONDU_MORCEAU do
			task.wait(0.5)
		end
		fondre(0)
		task.wait(FONDU_MORCEAU)
		son:Stop()
		task.wait(2) -- court silence entre deux morceaux
	end
end)

-- coupe la musique dans les grottes et l'arène, la rend en surface
while true do
	task.wait(0.8)
	local doitJouer = audible()
	if doitJouer ~= actif and son.IsPlaying and son.TimeLength - son.TimePosition > FONDU_MORCEAU then
		actif = doitJouer
		fondre(if doitJouer then VOLUME else 0)
	end
end
