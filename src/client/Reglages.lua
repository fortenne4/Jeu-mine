--!strict
-- Réglages du joueur appliqués chez lui (StarterPlayerScripts › Jeu › Reglages), modifiés par l'écran Paramètres.
--   • Musique : toutes les musiques (sons de SoundService dont le nom commence par « Musique » : ambiance,
--     boss, grottes) passent par le SoundGroup « Musique », dont le volume suit le réglage (0 à 100 %).
--   • VFX : coupés, les particules, traînées et rayons du monde deviennent invisibles (Transparency 1,
--     valeur d'origine gardée et rendue quand on les rallume). Les lumières et l'interface ne changent pas.
--   • Secousses : 2 = normales, 1 = réduites, 0 = aucune. Les secousses de caméra en jeu (minage, boss, grottes)
--     sont multipliées par Reglages.facteurSecousse() (1 / 0,4 / 0) : PiocheBraise, BossOutils.secouer,
--     EvenementsGrotte, MecaniquesGrotte. Les cinématiques filmées (forge, minerai, wagon…) gardent les leurs.
--     Jamais réglé et option Roblox « réduire les mouvements » activée : aucune.
-- Sauvegarde : serveur › Parametres.server (attributs ParamVFX / ParamMusique / ParamSecousses du joueur).
--   local Reglages = require(script.Parent:WaitForChild("Reglages"))
--   Reglages.vfx() ; Reglages.musique() ; Reglages.changer("Musique", 60) ; Reglages.change.Event:Connect(fn)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local joueur = Players.LocalPlayer

local Reglages = {}

-- option Roblox « réduire les mouvements » (pcall : propriété absente sur d'anciennes versions)
local okMouv, mouvementsReduits = pcall(function()
	return (GuiService :: any).ReducedMotionEnabled == true
end)
local etat = {vfx = true, musique = 100, secousses = if okMouv and mouvementsReduits then 0 else 2}
local modifieIci = {vfx = false, musique = false, secousses = false} -- le joueur a déjà touché le réglage : l'attribut (arrivé plus tard) ne l'écrase pas

local changeEvt = Instance.new("BindableEvent")
Reglages.change = changeEvt -- (cle: "VFX" | "Musique" | "Secousses")

-- ================= Musique =================
local groupe = Instance.new("SoundGroup")
groupe.Name = "Musique"
groupe.Volume = 1
groupe.Parent = SoundService
Reglages.groupeMusique = groupe

local function rangerMusique(d: Instance)
	if d:IsA("Sound") and d.Name:sub(1, 7) == "Musique" and d.SoundGroup == nil then
		d.SoundGroup = groupe
	end
end
for _, d in SoundService:GetDescendants() do
	rangerMusique(d)
end
SoundService.DescendantAdded:Connect(rangerMusique)
-- certains scripts renomment / créent le son puis le nomment : on revérifie au changement de nom
SoundService.DescendantAdded:Connect(function(d)
	if d:IsA("Sound") then
		d:GetPropertyChangedSignal("Name"):Connect(function()
			rangerMusique(d)
		end)
	end
end)

local function appliquerMusique()
	groupe.Volume = etat.musique / 100
end

-- ================= VFX =================
local origines: {[Instance]: NumberSequence} = setmetatable({}, {__mode = "k"}) :: any
local gardes: {[Instance]: RBXScriptConnection} = setmetatable({}, {__mode = "k"}) :: any -- les effets détruits partent seuls
local enCours = false -- on modifie nous-mêmes la transparence : ne pas la prendre pour une valeur d'origine

local function estEffet(d: Instance): boolean
	return d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")
end

local INVISIBLE = NumberSequence.new(1)

local erreurSignalee = false
local function couper(d: Instance)
	if origines[d] then
		return
	end
	local e = d :: any
	-- certains effets ne sont pas modifiables par un script du jeu (objets protégés de Roblox) : on les laisse
	local ok, avant = pcall(function()
		local t = e.Transparency
		enCours = true
		e.Transparency = INVISIBLE
		return t
	end)
	enCours = false
	if not ok then
		if not erreurSignalee then
			erreurSignalee = true
			warn("[Reglages] effet laissé tel quel :", d:GetFullName(), avant)
		end
		return
	end
	origines[d] = avant
	-- un script change la transparence pendant que c'est coupé : on retient sa valeur et on garde invisible
	gardes[d] = e:GetPropertyChangedSignal("Transparency"):Connect(function()
		if enCours or etat.vfx then
			return
		end
		origines[d] = e.Transparency
		enCours = true
		e.Transparency = INVISIBLE
		enCours = false
	end)
end

local function rendre(d: Instance)
	local c = gardes[d]
	if c then
		c:Disconnect()
		gardes[d] = nil
	end
	local t = origines[d]
	if t then
		origines[d] = nil
		if d.Parent then
			enCours = true
			pcall(function()
				(d :: any).Transparency = t
			end)
			enCours = false
		end
	end
end

workspace.DescendantAdded:Connect(function(d)
	if not etat.vfx and estEffet(d) then
		couper(d)
	end
end)

local function appliquerVFX()
	if etat.vfx then
		for d in table.clone(origines) do
			rendre(d)
		end
	else
		for _, d in workspace:GetDescendants() do
			if estEffet(d) then
				couper(d)
			end
		end
	end
end

-- ================= Lecture / écriture =================
function Reglages.vfx(): boolean
	return etat.vfx
end

function Reglages.musique(): number
	return etat.musique
end

local FACTEURS_SECOUSSE = {[0] = 0, [1] = 0.4, [2] = 1}
function Reglages.secousses(): number
	return etat.secousses
end
function Reglages.facteurSecousse(): number
	return FACTEURS_SECOUSSE[etat.secousses] or 1
end

local remote: RemoteEvent? = nil
task.spawn(function()
	remote = ReplicatedStorage:WaitForChild("Parametres", 30) :: RemoteEvent?
end)

-- envoi au serveur regroupé (un curseur qu'on fait glisser n'envoie que sa valeur finale)
local aEnvoyer: {[string]: any} = {}
local envoiPrevu = false
local function envoyer(cle: string, valeur: any)
	aEnvoyer[cle] = valeur
	if envoiPrevu then
		return
	end
	envoiPrevu = true
	task.delay(0.5, function()
		envoiPrevu = false
		for k, v in aEnvoyer do
			if remote then
				remote:FireServer(k, v)
			end
			task.wait(0.25) -- cadence acceptée par le serveur
		end
		table.clear(aEnvoyer)
	end)
end

function Reglages.changer(cle: string, valeur: any)
	if cle == "VFX" and type(valeur) == "boolean" then
		modifieIci.vfx = true
		if etat.vfx ~= valeur then
			etat.vfx = valeur
			appliquerVFX()
		end
	elseif cle == "Musique" and type(valeur) == "number" then
		modifieIci.musique = true
		etat.musique = math.clamp(math.floor(valeur + 0.5), 0, 100)
		appliquerMusique()
	elseif cle == "Secousses" and (valeur == 0 or valeur == 1 or valeur == 2) then
		modifieIci.secousses = true
		etat.secousses = valeur
	else
		return
	end
	changeEvt:Fire(cle)
	envoyer(cle, if cle == "VFX" then etat.vfx elseif cle == "Musique" then etat.musique else etat.secousses)
end

-- Valeurs sauvegardées (posées par le serveur au chargement du profil)
local function lireAttributs()
	local v = joueur:GetAttribute("ParamVFX")
	if type(v) == "boolean" and not modifieIci.vfx and v ~= etat.vfx then
		etat.vfx = v
		appliquerVFX()
		changeEvt:Fire("VFX")
	end
	local m = joueur:GetAttribute("ParamMusique")
	if type(m) == "number" and not modifieIci.musique and m ~= etat.musique then
		etat.musique = math.clamp(m, 0, 100)
		appliquerMusique()
		changeEvt:Fire("Musique")
	end
	local s = joueur:GetAttribute("ParamSecousses")
	if (s == 0 or s == 1 or s == 2) and not modifieIci.secousses and s ~= etat.secousses then
		etat.secousses = s
		changeEvt:Fire("Secousses")
	end
end
joueur:GetAttributeChangedSignal("ParamVFX"):Connect(lireAttributs)
joueur:GetAttributeChangedSignal("ParamSecousses"):Connect(lireAttributs)
joueur:GetAttributeChangedSignal("ParamMusique"):Connect(lireAttributs)
lireAttributs()

return Reglages
