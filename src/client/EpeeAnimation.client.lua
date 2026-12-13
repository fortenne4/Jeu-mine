--!strict
-- Épée · SCRIPT CLIENT : dégainage à l'équipement (coup 0) et combo de 4 coups (droite→gauche, gauche→droite, fendoir à deux mains, coup montant).
-- Attribut local « EpeeGeste » sur le personnage pendant un geste : PiocheDosAnimation n'écrit alors plus le bras.
-- Chaque client anime tous les personnages (C0 décalé de pose * Transform⁻¹, comme PiocheDosAnimation) :
-- le coup du joueur local est joué tout de suite puis relayé par le serveur (RemoteEvent CoupEpee).
-- IK 2 segments (épaule + coude), poignet orienté pour diriger la lame, taille tournée.
-- Deux lames (Général-lion) : garde symétrique devant le torse hors sprint, coups en miroir.
-- Parade : touche F / L2 / bouton tactile maintenu = garde (lame en travers, main gauche sur la lame).
-- Le serveur (Parade.lua, RemoteEvent ParadeEpee) valide et pose « EpeeParade » sur le personnage (vu par tous) ;
-- attribut local « EpeeGarde » sur le LocalPlayer (Hud.client : marche ralentie). Coût : stamina (Stamina.lua).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")

local remote = ReplicatedStorage:WaitForChild("CoupEpee") :: RemoteEvent
local remoteParade = ReplicatedStorage:WaitForChild("ParadeEpee") :: RemoteEvent
local joueur = Players.LocalPlayer
local IK = require(script.Parent:WaitForChild("RigIK"))
local Stamina = require(script.Parent:WaitForChild("Stamina"))
local Curseur = require(script.Parent:WaitForChild("Curseur"))

local FENETRE_COMBO = 1.2 -- s entre deux coups pour enchaîner (même valeur et même règle dans Epee.server)
-- Autres joueurs trop loin, ou hors de l'écran : pas de pose calculée (le bras reprend l'animation normale)
local DISTANCE_POSE, DISTANCE_HORS_ECRAN = 180, 40
local DUREE_LACHER = 0.1 -- s : épée rangée en plein coup, le bras redescend vite

type Coup = {
	duree: number, t: {number}, e: {(number) -> number}, frappe: Vector2, enchainer: number, cache: number,
	son: string, p: {Vector3}, d: {Vector3}, c: {Vector3}, yaw: {number}, pitch: {number}, n: {Vector3},
	nom: string?, deuxMains: number?, -- coups à valider (CoupsEpeeAValider, aperçu Studio)
}

type Bras = IK.Bras
local lisse, sortie, entree = IK.lisse, IK.sortie, IK.entree
local T_COUP, E_COUP, F_COUP = {0, 0.2, 0.47, 0.68, 1}, {sortie, entree, sortie, lisse}, Vector2.new(0.2, 0.72)

local V = Vector3.new
local GARDE_P, GARDE_D, GARDE_C = V(-0.1, -0.45, -0.6), V(-0.1, 0.55, -0.85), V(0.3, -0.6, 0.6)
local HAUT, DROITE = V(0, 1, 0), V(1, 0, 0)

-- Parade : main droite devant la poitrine, lame horizontale vers la gauche, plat face à l'ennemi
local PARADE_P, PARADE_D, PARADE_C = V(-0.55, 0.08, -0.65), V(-1, 0.2, -0.05).Unit, V(0.75, -0.45, 0.35)
local PARADE_N, PARADE_YAW, PARADE_PITCH = V(0, 0.25, -1).Unit, 0.2, 0.04
local GAUCHE_C, DEMI_LAME = V(-0.75, -0.5, 0.35), 1.2 -- coude gauche, main gauche à 1,2 stud sur la lame
local RECUL_P, RECUL_PITCH = V(0.1, 0.12, 0.3), 0.1 -- choc d'un coup paré
local ENTREE_GARDE, SORTIE_GARDE, DUREE_CHOC = 0.14, 0.2, 0.3
local DUREE_MAX_GARDE, RECHARGE_GARDE = 3.8, 0.45 -- serveur : 4 s et 0,3 s
local COUT_GARDE, DRAIN_GARDE, COUT_PARE = 6, 8, 10 -- stamina : lever, par seconde, par coup paré (0 si parfaite)
local RECUL_VITESSE = 14
local SON_CLANG = "rbxassetid://9116652350"
local TEX_ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local ACTION_PARADE = "ParadeEpee"

-- Repère du torse (+X droite, +Y haut, -Z devant) ; positions relatives à l'épaule en longueurs de bras.
-- Coups 1-3, clés : départ (pose actuelle), anticipation, frappe, suivi, garde.
-- Coup 0 = dégainage : hanche gauche, sortie du fourreau, brandi, pause, garde.
local COUPS: {[number]: Coup} = {
	[0] = {
		duree = 0.85, t = {0, 0.3, 0.48, 0.62, 0.8, 1}, e = {sortie, entree, sortie, lisse, lisse},
		frappe = Vector2.new(0.32, 0.8), enchainer = 0.8, cache = 0.3, son = "SonDegainer",
		p = {Vector3.zero, V(-0.6, -0.65, -0.3), V(-0.25, 0.1, -0.75), V(-0.1, 0.85, -0.45), V(-0.1, 0.9, -0.45), GARDE_P},
		d = {Vector3.zero, V(-0.1, -0.45, 0.9), V(-0.6, 0.1, -0.8), V(0, 0.95, -0.3), V(0, 0.95, -0.3), GARDE_D},
		c = {GARDE_C, V(0.8, -0.2, 0.5), V(0.6, -0.6, 0.3), V(0.8, 0.3, 0.3), V(0.8, 0.3, 0.3), GARDE_C},
		yaw = {0, 0.35, 0.15, -0.05, -0.05, 0},
		pitch = {0, -0.1, 0, 0.08, 0.08, 0},
		n = {Vector3.zero, DROITE, DROITE, DROITE, DROITE, DROITE},
	},
	{
		duree = 0.38, t = T_COUP, e = E_COUP, frappe = F_COUP, enchainer = 0.55, cache = 0, son = "SonCoup",
		p = {Vector3.zero, V(0.45, 0.05, 0.05), V(-0.25, -0.05, -0.85), V(-0.85, -0.1, -0.35), GARDE_P},
		d = {Vector3.zero, V(0.8, 0.25, 0.55), V(0.1, 0.05, -1), V(-0.9, -0.05, -0.2), GARDE_D},
		c = {GARDE_C, V(0.8, -0.3, 0.4), V(0.2, -0.9, 0.1), V(0, -0.7, 0.6), GARDE_C},
		yaw = {0, -0.45, 0.05, 0.5, 0},
		pitch = {0, 0, -0.05, -0.08, 0},
		n = {Vector3.zero, HAUT, HAUT, HAUT, DROITE},
	},
	{
		duree = 0.38, t = T_COUP, e = E_COUP, frappe = F_COUP, enchainer = 0.55, cache = 0, son = "SonCoup",
		p = {Vector3.zero, V(-0.85, 0.1, -0.3), V(-0.1, -0.05, -0.85), V(0.55, -0.05, -0.15), GARDE_P},
		d = {Vector3.zero, V(-0.85, 0.3, 0.4), V(0.05, 0.05, -1), V(0.9, 0, 0.3), GARDE_D},
		c = {GARDE_C, V(0.2, -0.9, 0.3), V(0.3, -0.9, 0.2), V(0.8, -0.5, 0.2), GARDE_C},
		yaw = {0, 0.5, 0, -0.45, 0},
		pitch = {0, 0, -0.05, -0.05, 0},
		n = {Vector3.zero, HAUT, HAUT, HAUT, DROITE},
	},
	-- Coup 3 : « Fendoir à deux mains » (validé, ex-touche K de CoupsEpeeAValider), remplace l'ancien coup vertical
	{
		duree = 0.65, t = {0, 0.38, 0.55, 0.75, 1}, e = {sortie, entree, sortie, lisse},
		frappe = Vector2.new(0.38, 0.75), enchainer = 0.55, cache = 0, son = "SonCoup", deuxMains = -0.45,
		p = {Vector3.zero, V(-0.45, 0.75, -0.35), V(-0.4, -0.1, -0.85), V(-0.35, -0.6, -0.6), GARDE_P},
		d = {Vector3.zero, V(0, 0.55, 0.85), V(0, -0.25, -1), V(0, -0.85, -0.5), GARDE_D},
		c = {GARDE_C, V(0.8, 0.2, -0.2), V(0.6, -0.7, 0.1), V(0.5, -0.8, 0.3), GARDE_C},
		yaw = {0, 0.25, 0.3, 0.3, 0},
		pitch = {0, 0.2, -0.2, -0.3, 0},
		n = {Vector3.zero, DROITE, DROITE, DROITE, DROITE},
	},
	-- Coup 4 : « Coup montant » (validé, ex-touche I puis J de CoupsEpeeAValider)
	{
		duree = 0.48, t = {0, 0.3, 0.48, 0.7, 1}, e = {sortie, entree, sortie, lisse},
		frappe = Vector2.new(0.3, 0.72), enchainer = 0.55, cache = 0, son = "SonCoup",
		p = {Vector3.zero, V(0.25, -0.75, 0.2), V(-0.2, 0.1, -0.85), V(-0.15, 0.8, -0.45), GARDE_P},
		d = {Vector3.zero, V(0.15, -0.85, -0.45), V(-0.05, 0.75, -0.65), V(0, 0.95, 0.3), GARDE_D},
		c = {GARDE_C, V(0.7, -0.3, 0.5), V(0.6, -0.7, 0.2), V(0.8, 0.1, 0.3), GARDE_C},
		yaw = {0, -0.3, 0.15, 0.05, 0},
		pitch = {0, -0.12, 0, 0.15, 0},
		n = {Vector3.zero, DROITE, DROITE, DROITE, DROITE},
	},
}

-- ================= État des personnages =================

type Etat = {
	perso: Model, bras: Bras?, coup: Coup?, t: number,
	poids: number, poidsDepart: number, yaw: number, pitch: number, yaw0: number, pitch0: number,
	p0: Vector3, d0: Vector3, n0: Vector3, trail: Trail?, trailOn: boolean, grip: CFrame,
	pieces: {BasePart}, cache: boolean, son: Sound?,
	gauche: Bras?, garde: boolean, parade: boolean, tg: number, sortieG: number, choc: number,
	double: boolean, trailG: Trail?, -- deux lames (Général-lion : modèle « EpeeMainGauche » soudé à la main gauche)
	poidsTenue: number, poidsCourse: number,
	outil: Tool?, lacher: number, -- épée du coup en cours ; temps écoulé depuis qu'elle n'est plus en main
	repos: boolean, essaiBras: number, -- pose suspendue (loin / hors écran) ; prochain essai si le rig est incomplet
	connexion: RBXScriptConnection?,
}

local etats: {[Model]: Etat} = {}

local function etatDe(perso: Model): Etat
	local e = etats[perso]
	if not e then
		e = {
			perso = perso, bras = nil, coup = nil, t = 0, poids = 0, poidsDepart = 0,
			yaw = 0, pitch = 0, yaw0 = 0, pitch0 = 0, p0 = Vector3.zero, d0 = Vector3.zero, n0 = DROITE,
			trail = nil, trailOn = false, grip = CFrame.identity, pieces = {}, cache = false, son = nil,
			gauche = nil, garde = false, parade = false, tg = 0, sortieG = 0, choc = 0,
			double = false, trailG = nil, poidsTenue = 0, poidsCourse = 0,
			outil = nil, lacher = 0, repos = false, essaiBras = 0, connexion = nil,
		}
		etats[perso] = e
	end
	return e :: Etat
end

-- Personnage remplacé ou joueur parti. « Destroying » n'arrive pas chez le client pour un personnage détruit par le
-- serveur : sans cet oubli, chaque mort laissait un personnage de plus dans la boucle.
local function oublier(perso: Model)
	local e = etats[perso]
	if e then
		if e.connexion then
			e.connexion:Disconnect()
		end
		etats[perso] = nil
	end
end

local function trainee(e: Etat, on: boolean)
	if e.trailOn ~= on then
		e.trailOn = on
		local tr = e.trail
		if tr and tr.Parent then
			tr.Enabled = on
		end
		local trG = e.trailG
		if trG and trG.Parent then
			trG.Enabled = on
		end
	end
end

-- Deux lames (07/12) : le bras gauche rejoue le coup du bras droit en miroir (X inversé dans le repère du torse)
local function miroir(v: Vector3): Vector3
	return Vector3.new(-v.X, v.Y, v.Z)
end

local function finirTenue(e: Etat)
	if e.poidsTenue == 0 then return end
	e.poidsTenue = 0
	e.poidsCourse = 0
	IK.relacherBras(e.bras)
	IK.relacherBras(e.gauche)
end

-- Épée cachée tant que la main ne l'a pas saisie au fourreau (dégainage)
local function cacher(e: Etat, on: boolean)
	if e.cache ~= on then
		e.cache = on
		local ltm = if on then 1 else 0
		for _, p in e.pieces do
			p.LocalTransparencyModifier = ltm
		end
	end
end

local function finir(e: Etat)
	trainee(e, false)
	cacher(e, false)
	if e.coup and (e.coup.deuxMains or e.double) then
		IK.relacherBras(e.gauche)
	end
	e.coup = nil
	e.outil = nil
	e.double = false
	e.poids, e.yaw, e.pitch = 0, 0, 0
	e.perso:SetAttribute("EpeeGeste", nil)
	IK.relacherBras(e.bras)
end

-- Pose de départ d'un geste = pose actuelle de la main (repère du torse)
local function saisir(e: Etat, outil: Tool)
	e.grip = outil.Grip.Rotation
	local b = e.bras
	if b then
		if e.poids == 0 then
			IK.relacherBras(b)
		end
		local prise = b.main.CFrame * IK.priseMain(b.main, b.att)
		e.p0 = b.torse.CFrame:PointToObjectSpace(prise.Position)
		local handle = prise * e.grip:Inverse()
		e.d0 = b.torse.CFrame:VectorToObjectSpace(handle.UpVector)
		e.n0 = b.torse.CFrame:VectorToObjectSpace(handle.ZVector)
	end
end

local function demarrerCoup(e: Etat, c: Coup?)
	if not IK.brasValide(e.bras) then
		e.bras = IK.preparerBras(e.perso, "Right")
	end
	local outil = e.perso:FindFirstChildOfClass("Tool")
	if not outil or not outil:GetAttribute("Epee") or not c then
		return
	end
	finirTenue(e)
	if e.coup and (e.coup.deuxMains or e.double) then
		IK.relacherBras(e.gauche)
	end
	local lameG = e.perso:FindFirstChild("EpeeMainGauche")
	e.double = lameG ~= nil
	local trG = lameG and lameG:FindFirstChild("TraineeEpee", true)
	e.trailG = if trG and trG:IsA("Trail") then trG else nil
	if (c.deuxMains or e.double) and not IK.brasValide(e.gauche) then
		e.gauche = IK.preparerBras(e.perso, "Left")
	end
	if e.parade then
		e.parade, e.garde = false, false
		IK.relacherBras(e.gauche)
	end
	trainee(e, false)
	cacher(e, false)
	local tr = outil:FindFirstChild("TraineeEpee", true)
	e.trail = if tr and tr:IsA("Trail") then tr else nil
	saisir(e, outil :: Tool)
	table.clear(e.pieces)
	if c.cache > 0 then
		for _, p in outil:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(e.pieces, p)
			end
		end
		cacher(e, true)
	end
	e.coup = c
	e.outil, e.lacher = outil :: Tool, 0
	e.t = 0
	e.poidsDepart, e.yaw0, e.pitch0 = e.poids, e.yaw, e.pitch
	e.perso:SetAttribute("EpeeGeste", true)
	local son = outil:FindFirstChild(c.son, true)
	e.son = if son and son:IsA("Sound") then son else nil
	if c.cache == 0 and e.son then
		e.son.PlaybackSpeed = 0.9 + math.random() * 0.25
		e.son:Play()
	end
end

local function demarrer(e: Etat, i: number)
	demarrerCoup(e, COUPS[i])
end

-- ================= Garde (parade) =================

local function finirGarde(e: Etat)
	e.garde, e.parade = false, false
	e.poids, e.yaw, e.pitch = 0, 0, 0
	e.perso:SetAttribute("EpeeGeste", nil)
	IK.relacherBras(e.bras)
	IK.relacherBras(e.gauche)
end

-- Lève la garde depuis la pose actuelle (interrompt proprement un coup en cours)
local function leverGarde(e: Etat)
	local outil = e.perso:FindFirstChildOfClass("Tool")
	if not outil or not outil:GetAttribute("Epee") then
		return
	end
	finirTenue(e)
	if not IK.brasValide(e.bras) then
		e.bras = IK.preparerBras(e.perso, "Right")
	end
	if not IK.brasValide(e.gauche) then
		e.gauche = IK.preparerBras(e.perso, "Left")
	end
	if not e.bras then
		return
	end
	if e.coup then
		trainee(e, false)
		cacher(e, false)
		e.coup = nil
	end
	saisir(e, outil :: Tool)
	e.garde, e.parade, e.tg, e.sortieG = true, true, 0, 0
	e.poidsDepart, e.yaw0, e.pitch0 = e.poids, e.yaw, e.pitch
	e.perso:SetAttribute("EpeeGeste", true)
end

local function baisserGarde(e: Etat)
	if e.garde then
		e.garde, e.sortieG = false, 0
	end
end

-- ================= Combo du joueur local =================

local combo, tampon = 0, false
local RECHARGE = 0.5 -- s minimum entre deux coups (le serveur refuse en dessous de 0.45 s)
local dernierCoup = -math.huge

local function lancerLocal(e: Etat)
	tampon = false
	local t = os.clock()
	local outil = e.perso:FindFirstChildOfClass("Tool")
	if t - dernierCoup < RECHARGE or not outil or not outil:GetAttribute("Epee") then
		return
	end
	combo = if t - dernierCoup >= FENETRE_COMBO then 0 else combo
	dernierCoup = t
	combo = combo % #COUPS + 1
	demarrer(e, combo)
	if e.coup then
		remote:FireServer(combo)
	end
end

local function degainer()
	local perso = joueur.Character
	if perso then
		local e = etatDe(perso)
		tampon = false
		combo = 0
		demarrer(e, 0)
		if e.coup then
			remote:FireServer(0)
		end
	end
end

-- ================= Garde du joueur local =================

local voulue, enGarde = false, false
local debutGarde, finGarde = 0, -math.huge

local function ecrireGarde(on: boolean)
	enGarde = on
	joueur:SetAttribute("EpeeGarde", on)
	remoteParade:FireServer(on)
end

local function essayerGarde()
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local outil = perso and perso:FindFirstChildOfClass("Tool")
	if enGarde or not perso or not h or h.Health <= 0 or h.Sit or h.SeatPart or not outil or not outil:GetAttribute("Epee")
		or Curseur.estLibre() or os.clock() - finGarde < RECHARGE_GARDE or not Stamina.consommer(COUT_GARDE) then
		return
	end
	tampon = false
	debutGarde = os.clock()
	leverGarde(etatDe(perso))
	ecrireGarde(true)
end

local function arreterGarde()
	if enGarde then
		finGarde = os.clock()
		ecrireGarde(false)
		local perso = joueur.Character
		local e = perso and etats[perso]
		if e then
			baisserGarde(e)
		end
	end
end

local function presser(on: boolean)
	voulue = on
	if on then
		essayerGarde()
	else
		arreterGarde()
	end
end

local function majGardeLocale(dt: number)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if h and (h.Sit or h.SeatPart) then
		presser(false)
		return
	end
	if not enGarde then
		if voulue then
			essayerGarde()
		end
		return
	end
	Stamina.drainer(DRAIN_GARDE * dt)
	local outil = perso and perso:FindFirstChildOfClass("Tool")
	if Stamina.estEpuise() or os.clock() - debutGarde > DUREE_MAX_GARDE or Curseur.estLibre()
		or not (outil and outil:GetAttribute("Epee")) then
		voulue = false -- relâcher puis represser pour relever la garde
		arreterGarde()
	end
end

-- Touche F, manette (L2) et bouton tactile : liés seulement quand l'épée est en main.
-- Le clic droit reste à la caméra. F sert aussi à la boussole des feux follets : épée en main,
-- la parade est liée en priorité haute et garde F pour elle (Sink).
local function actionParade(_nom: string, etat: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if etat == Enum.UserInputState.Begin then
		presser(true)
	elseif etat == Enum.UserInputState.End or etat == Enum.UserInputState.Cancel then
		presser(false)
	end
	if input and input.KeyCode == Enum.KeyCode.F then
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end

-- ================= Aperçu Studio des coups à valider (CoupsEpeeAValider) =================
-- Studio seulement, épée en main : touches Y, U, J, K = coups 1-4 à valider joué en local (ni dégâts, ni serveur).
-- Action liée avec Sink (Y U J K sont libres ailleurs : le pavé 1-9 sert à la barre d'objets).
local lierApercu = function(_on: boolean) end
local module = RunService:IsStudio() and script.Parent:FindFirstChild("CoupsEpeeAValider")
if module and module:IsA("ModuleScript") then
	local liste: {Coup} = (require :: any)(module)
	local TOUCHES_APERCU = {Enum.KeyCode.Y, Enum.KeyCode.U, Enum.KeyCode.J, Enum.KeyCode.K} -- I et O = zoom de la caméra Roblox
	local TweenService = game:GetService("TweenService")
	local etiquette: TextLabel? = nil
	local numero = 0

	local function afficher(i: number, nom: string)
		local pg = joueur:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return
		end
		local lbl = etiquette
		if not lbl or not lbl.Parent then
			local gui = Instance.new("ScreenGui")
			gui.Name = "ApercuCoupsEpee"
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 50
			local l = Instance.new("TextLabel")
			l.AnchorPoint = Vector2.new(0.5, 0)
			l.Position = UDim2.new(0.5, 0, 0, 70)
			l.Size = UDim2.fromOffset(520, 34)
			l.BackgroundColor3 = Color3.fromRGB(24, 17, 13)
			l.BackgroundTransparency = 0.25
			l.TextColor3 = Color3.fromRGB(255, 214, 120)
			l.Font = Enum.Font.GothamBold
			l.TextSize = 20
			l.Parent = gui
			Instance.new("UICorner").Parent = l
			gui.Parent = pg
			lbl = l
			etiquette = l
		end
		local l = lbl :: TextLabel
		numero += 1
		local n = numero
		l.Text = string.format("Coup à valider n° %d : %s", i, nom)
		l.TextTransparency, l.BackgroundTransparency = 0, 0.25
		task.delay(2.5, function()
			if numero == n and l.Parent then
				TweenService:Create(l, TweenInfo.new(0.4), {TextTransparency = 1, BackgroundTransparency = 1}):Play()
			end
		end)
	end

	local function actionApercu(_nom: string, etat: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
		if etat ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Sink
		end
		local perso = joueur.Character
		local h = perso and perso:FindFirstChildOfClass("Humanoid")
		if not perso or not h or h.Health <= 0 or enGarde then
			return Enum.ContextActionResult.Sink
		end
		for i, k in TOUCHES_APERCU do
			local c = liste[i]
			if input.KeyCode == k and c then
				demarrerCoup(etatDe(perso), c)
				afficher(i, c.nom or "?")
			end
		end
		return Enum.ContextActionResult.Sink
	end

	lierApercu = function(on: boolean)
		if on then
			ContextActionService:BindActionAtPriority("ApercuCoupsEpee", actionApercu, false,
				Enum.ContextActionPriority.High.Value, table.unpack(TOUCHES_APERCU))
		else
			ContextActionService:UnbindAction("ApercuCoupsEpee")
		end
	end
end

local function lierParade(on: boolean)
	lierApercu(on)
	if on then
		local tactile = UserInputService.TouchEnabled
		ContextActionService:BindActionAtPriority(ACTION_PARADE, actionParade, tactile,
			Enum.ContextActionPriority.High.Value, Enum.KeyCode.F, Enum.KeyCode.ButtonL2)
		if tactile then
			ContextActionService:SetTitle(ACTION_PARADE, "Parade")
			ContextActionService:SetPosition(ACTION_PARADE, UDim2.new(1, -235, 1, -95))
		end
	else
		ContextActionService:UnbindAction(ACTION_PARADE)
		presser(false)
	end
end

local function cliquer()
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not h or h.Health <= 0 or enGarde or joueur:GetAttribute("Fige") then
		return -- Fige : découverte d'un minerai en cours (DecouverteMinerai.client)
	end
	local e = etatDe(perso)
	if e.parade then
		tampon = true -- coup lancé à la fin de la sortie de garde
		return
	end
	local c = e.coup
	if c and e.t / c.duree < c.enchainer then
		tampon = true
		return
	end
	lancerLocal(e)
end

local branches: {[Tool]: {RBXScriptConnection}} = {}
local function brancher(o: Instance)
	if o:IsA("Tool") and o:GetAttribute("Epee") and not branches[o] then
		branches[o] = {
			o.Activated:Connect(cliquer),
			o.Equipped:Connect(degainer),
			o.Equipped:Connect(function()
				lierParade(true)
			end),
			o.Unequipped:Connect(function()
				lierParade(false)
			end),
			-- ancienne épée retirée (remplacée, mort) : plus rien ne doit la garder en mémoire
			o.AncestryChanged:Connect(function()
				task.defer(function()
					local liste = branches[o]
					if liste and not o:IsDescendantOf(game) then
						branches[o] = nil
						for _, c in liste do
							c:Disconnect()
						end
					end
				end)
			end),
		}
		if o.Parent and o.Parent == joueur.Character then
			lierParade(true)
		end
	end
end
local function suivreConteneur(c: Instance?)
	if c then
		c.ChildAdded:Connect(brancher)
		for _, o in c:GetChildren() do
			brancher(o)
		end
	end
end
joueur.CharacterAdded:Connect(function(perso)
	tampon = false
	voulue = false
	if enGarde then
		finGarde = os.clock()
		ecrireGarde(false)
	end
	suivreConteneur(perso)
end)
joueur.ChildAdded:Connect(function(o)
	if o:IsA("Backpack") then
		suivreConteneur(o)
	end
end)
suivreConteneur(joueur.Character)
suivreConteneur(joueur:FindFirstChildOfClass("Backpack"))

remote.OnClientEvent:Connect(function(perso: any, i: any)
	if typeof(perso) == "Instance" and perso:IsA("Model") and perso.Parent and perso ~= joueur.Character and COUPS[i] then
		demarrer(etatDe(perso), i)
	end
end)

-- Garde des autres joueurs : attribut répliqué « EpeeParade » posé par le serveur
local function suivrePerso(perso: Model)
	local e = etatDe(perso)
	if e.connexion then
		return -- déjà suivi
	end
	local function maj()
		if perso ~= joueur.Character then
			if perso:GetAttribute("EpeeParade") then
				leverGarde(e)
			else
				baisserGarde(e)
			end
		end
	end
	e.connexion = perso:GetAttributeChangedSignal("EpeeParade"):Connect(maj)
	if perso:GetAttribute("EpeeParade") then
		maj()
	end
end
local persoSuivi: {[Player]: Model} = {}
local function suivreJoueur(p: Player)
	local function suivre(perso: Model)
		local ancien = persoSuivi[p]
		if ancien and ancien ~= perso then
			oublier(ancien)
		end
		persoSuivi[p] = perso
		suivrePerso(perso)
	end
	p.CharacterAdded:Connect(suivre)
	if p.Character then
		suivre(p.Character)
	end
end
Players.PlayerAdded:Connect(suivreJoueur)
Players.PlayerRemoving:Connect(function(p)
	local perso = persoSuivi[p]
	persoSuivi[p] = nil
	if perso then
		oublier(perso)
	end
end)
for _, p in Players:GetPlayers() do
	suivreJoueur(p)
end

-- Coup paré (serveur) : étincelles + clang sur la lame, choc dans la pose, recul et stamina pour soi
local function etincelles(perso: Model, parfaite: boolean)
	local outil = perso:FindFirstChildOfClass("Tool")
	local lame = outil and outil:FindFirstChild("Lame", true)
	local support = if lame and lame:IsA("BasePart") then lame else perso:FindFirstChild("HumanoidRootPart")
	if not (support and support:IsA("BasePart")) then
		return
	end
	local a = Instance.new("Attachment")
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX_ETINCELLE
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 245, 205), Color3.fromRGB(255, 165, 60))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(if parfaite then 0.45 else 0.3, 0)
	pe.Lifetime = NumberRange.new(0.15, 0.35)
	pe.Speed = NumberRange.new(12, 24)
	pe.SpreadAngle = Vector2.new(80, 80)
	pe.Acceleration = V(0, -40, 0)
	pe.Drag = 3
	pe.Rate = 0
	pe.Parent = a
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 220, 150)
	l.Brightness = if parfaite then 6 else 3
	l.Range = 10
	l.Parent = a
	local s = Instance.new("Sound")
	s.SoundId = SON_CLANG
	s.Volume = if parfaite then 0.9 else 0.6
	s.PlaybackSpeed = (if parfaite then 1.25 else 1) * (0.95 + math.random() * 0.1)
	s.RollOffMaxDistance = 80
	s.Parent = a
	a.Parent = support
	pe:Emit(if parfaite then 30 else 16)
	s:Play()
	Debris:AddItem(l, 0.12)
	Debris:AddItem(a, 1.5)
end

remoteParade.OnClientEvent:Connect(function(perso: any, parfaite: any)
	if typeof(perso) ~= "Instance" or not perso:IsA("Model") then
		return
	end
	local p = parfaite == true
	local e = etats[perso]
	if e and e.parade then
		e.choc = DUREE_CHOC
	end
	etincelles(perso, p)
	if perso == joueur.Character then
		if not p then
			Stamina.drainer(COUT_PARE)
		end
		local hrp = perso:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local l = hrp.CFrame.LookVector
			hrp.AssemblyLinearVelocity -= V(l.X, 0, l.Z) * (if p then RECUL_VITESSE * 0.5 else RECUL_VITESSE)
		end
	end
end)

-- ================= Boucle =================

local function cle(liste: {Vector3}, depart: Vector3, i: number): Vector3
	return if i <= 1 then depart else liste[math.min(i, #liste)]
end

local function avancer(e: Etat, dt: number)
	local c = e.coup :: Coup
	local b = e.bras
	e.t += dt
	local u = e.t / c.duree
	if u >= 1 or not b or not IK.brasValide(b) then
		finir(e)
		return
	end
	if e.outil == nil or (e.outil :: Tool).Parent ~= e.perso then
		-- épée rangée ou remplacée en plein coup : ne pas continuer à frapper la main vide
		e.lacher += dt
		tampon = tampon and e.perso ~= joueur.Character
		if e.lacher >= DUREE_LACHER then
			finir(e)
			return
		end
	end
	if tampon and u >= c.enchainer and e.perso == joueur.Character then
		lancerLocal(e)
		return
	end
	if e.cache and u >= c.cache then
		cacher(e, false)
		if e.son then
			e.son:Play()
		end
	end
	trainee(e, u >= c.frappe.X and u <= c.frappe.Y)

	local T = c.t
	local n = #T - 1
	local k = n
	for s = 1, n do
		if u <= T[s + 1] then
			k = s
			break
		end
	end
	local v = c.e[k]((u - T[k]) / (T[k + 1] - T[k]))

	local w = e.poidsDepart + (1 - e.poidsDepart) * lisse(u / 0.12)
	if u > T[n] then
		w *= 1 - lisse((u - T[n]) / (1 - T[n]))
	end
	w *= 1 - lisse(e.lacher / DUREE_LACHER)
	e.poids = w

	local S, L = b.epaule.c0Origine.Position, b.l1 + b.l2
	local p0 = (e.p0 - S) / L
	local q0, q1, q2, q3 = cle(c.p, p0, k - 1), cle(c.p, p0, k), cle(c.p, p0, k + 1), cle(c.p, p0, k + 2)
	local p = 0.5 * ((2 * q1) + (q2 - q0) * v + (2 * q0 - 5 * q1 + 4 * q2 - q3) * (v * v) + (3 * q1 - q0 - 3 * q2 + q3) * (v * v * v))
	q0, q1, q2, q3 = cle(c.d, e.d0, k - 1), cle(c.d, e.d0, k), cle(c.d, e.d0, k + 1), cle(c.d, e.d0, k + 2)
	local d = 0.5 * ((2 * q1) + (q2 - q0) * v + (2 * q0 - 5 * q1 + 4 * q2 - q3) * (v * v) + (3 * q1 - q0 - 3 * q2 + q3) * (v * v * v))
	if d.Magnitude < 1e-3 then
		d = q2
	end
	local pole = c.c[k]:Lerp(c.c[k + 1], v)
	local na, nb = cle(c.n, e.n0, k), c.n[k + 1]
	if na:Dot(nb) < 0 then
		na = -na
	end

	IK.poserBras(b, S + p * L, pole, d.Unit, na:Lerp(nb, v), e.grip, w)
	local dm, g = c.deuxMains, e.gauche
	if e.double and g and IK.brasValide(g) then
		-- seconde lame : même coup, en miroir (les deux lames frappent ensemble)
		local Sg, Lg = g.epaule.c0Origine.Position, g.l1 + g.l2
		IK.poserBras(g, Sg + miroir(p) * Lg, miroir(pole), miroir(d.Unit), miroir(na:Lerp(nb, v)), e.grip, w)
	elseif dm and g and IK.brasValide(g) then
		IK.poserBras(g, S + p * L + d.Unit * dm, GAUCHE_C, d.Unit, na:Lerp(nb, v), e.grip, w * lisse(u / 0.25))
	end

	local ya = if k == 1 then e.yaw0 else c.yaw[k]
	local pa = if k == 1 then e.pitch0 else c.pitch[k]
	e.yaw = ya + (c.yaw[k + 1] - ya) * v
	e.pitch = pa + (c.pitch[k + 1] - pa) * v
	IK.poserTaille(b, e.pitch * w, e.yaw * w)
end

local function avancerGarde(e: Etat, dt: number)
	local b = e.bras
	if not b or not IK.brasValide(b) then
		finirGarde(e)
		return
	end
	e.tg += dt
	local w = e.poidsDepart + (1 - e.poidsDepart) * lisse(e.tg / 0.08)
	if not e.garde then
		e.sortieG += dt
		local s = e.sortieG / SORTIE_GARDE
		if s >= 1 then
			finirGarde(e)
			if tampon and e.perso == joueur.Character then
				lancerLocal(e)
			end
			return
		end
		w *= 1 - lisse(s)
	end
	e.poids = w
	local u = sortie(math.min(e.tg / ENTREE_GARDE, 1))

	local a = 0
	if e.choc > 0 then
		e.choc = math.max(0, e.choc - dt)
		local v = 1 - e.choc / DUREE_CHOC
		a = if v < 0.15 then v / 0.15 else (1 - (v - 0.15) / 0.85) ^ 2
	end

	local S, L = b.epaule.c0Origine.Position, b.l1 + b.l2
	local main = S + (((e.p0 - S) / L):Lerp(PARADE_P, u) + RECUL_P * a) * L
	local d = e.d0:Lerp(PARADE_D, u)
	d = if d.Magnitude < 1e-3 then PARADE_D else d.Unit
	local n0 = if e.n0:Dot(PARADE_N) < 0 then -e.n0 else e.n0
	local n = n0:Lerp(PARADE_N, u)
	IK.poserBras(b, main, GARDE_C:Lerp(PARADE_C, u), d, n, e.grip, w)

	e.yaw = e.yaw0 + (PARADE_YAW - e.yaw0) * u
	e.pitch = e.pitch0 + (PARADE_PITCH - e.pitch0) * u + RECUL_PITCH * a
	IK.poserTaille(b, e.pitch * w, e.yaw * w)

	local g = e.gauche
	if g and IK.brasValide(g) then
		IK.poserBras(g, main + d * DEMI_LAME, GAUCHE_C, d, n, e.grip, w * u)
	end
end

-- Deux lames devant le torse hors sprint, avec un balancement commun pendant la foulée.
local function avancerTenue(e: Etat, dt: number, t: number)
	local perso = e.perso
	local lameG = perso:FindFirstChild("EpeeMainGauche")
	local outil = lameG and perso:FindFirstChildOfClass("Tool")
	local h = outil and perso:FindFirstChildOfClass("Humanoid")
	local r = h and perso:FindFirstChild("HumanoidRootPart")
	if not outil or outil:GetAttribute("Modele") ~= "EpeeLion" or not h or h.Health <= 0 or h.Sit
		or not (r and r:IsA("BasePart")) then
		finirTenue(e)
		return
	end
	if not IK.brasValide(e.bras) or not IK.brasValide(e.gauche) then
		if t < e.essaiBras then
			return -- rig incomplet (personnage qui arrive) : ne pas refouiller tout le modèle à chaque image
		end
		e.essaiBras = t + 0.3
		e.bras = IK.preparerBras(perso, "Right")
		e.gauche = IK.preparerBras(perso, "Left")
	end
	local b, g = e.bras, e.gauche
	if not b or not g then
		finirTenue(e)
		return
	end
	e.poidsTenue = math.min(e.poidsTenue + dt * 9, 1)
	local vitesse = (r.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude
	-- « Court » vient du HUD local ; les autres personnages sont animés d'après leur vitesse répliquée.
	local court = if perso == joueur.Character then joueur:GetAttribute("Court") == true else vitesse > 22
	e.poidsCourse = math.clamp(e.poidsCourse + (if court then dt else -dt) * 7, 0, 1)
	local transition = lisse(e.poidsCourse)
	local foulee = if h.FloorMaterial == Enum.Material.Air then 0 else math.clamp(vitesse / 24, 0, 1)
	local balancement = math.sin(t * 15) * 0.07 * foulee
	local positionMain = V(0.06, -0.33, -0.64):Lerp(V(0.23, -0.52, -0.3), transition)
		+ V(0, balancement * 0.35, balancement)
	local coude = V(0.42, -0.65, 0.5):Lerp(V(0.65, -0.2, 0.65), transition)
	local lame = V(0.03, 0.82, -0.57):Lerp(V(0.15, 0.2, 0.97), transition).Unit
	local prise = outil.Grip.Rotation
	local poidsPose = lisse(e.poidsTenue)
	IK.poserBras(b, b.epaule.c0Origine.Position + positionMain * (b.l1 + b.l2), coude, lame, DROITE, prise, poidsPose, true)
	IK.poserBras(g, g.epaule.c0Origine.Position + miroir(positionMain) * (g.l1 + g.l2), miroir(coude), miroir(lame), -DROITE, prise, poidsPose, true)
end

-- Faut-il calculer la pose ? Toujours pour soi ; pour les autres, seulement s'ils sont assez près et visibles.
local function poseUtile(e: Etat, camera: Camera): boolean
	if e.perso == joueur.Character then
		return true
	end
	local r = e.perso.PrimaryPart
	if not r or not r:IsDescendantOf(workspace) then
		return false
	end
	local d = (r.Position - camera.CFrame.Position).Magnitude
	if d > DISTANCE_POSE then
		return false
	end
	if d <= DISTANCE_HORS_ECRAN then
		return true -- tout près : son ombre ou son épée peut se voir même s'il est hors champ
	end
	local v = camera:WorldToViewportPoint(r.Position)
	local taille = camera.ViewportSize
	local marge = taille.Y * 0.2
	return v.Z > 0 and v.X > -marge and v.X < taille.X + marge and v.Y > -marge and v.Y < taille.Y + marge
end

local function suspendre(e: Etat)
	if e.coup then
		if e.cache and e.son then
			e.son:Play() -- dégainage : on l'entend même sans voir le geste
		end
		finir(e) -- geste non repris ; le son d'un coup est déjà parti
	end
	finirTenue(e)
	if e.parade then
		if not e.garde then
			finirGarde(e)
		elseif not e.repos then
			IK.relacherBras(e.bras)
			IK.relacherBras(e.gauche)
		end
	end
	e.repos = true
end

local derniere = os.clock()
RunService.PreSimulation:Connect(function()
	local t = os.clock()
	local dt = math.min(t - derniere, 0.1)
	derniere = t
	majGardeLocale(dt)
	local camera = workspace.CurrentCamera
	for _, e in etats do
		if camera and not poseUtile(e, camera) then
			suspendre(e)
			continue
		end
		e.repos = false
		if e.coup then
			avancer(e, dt)
		elseif e.parade then
			avancerGarde(e, dt)
		else
			avancerTenue(e, dt, t)
		end
	end
end)
