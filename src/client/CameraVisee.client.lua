-- Caméra de visée (tous supports) :
--  • 3e personne : souris bloquée au centre (sur le viseur), le personnage se tourne vers où regarde la caméra,
--    caméra légèrement décalée sur l'épaule. On vise donc avec la souris / le stick / le doigt, et les coups
--    (épée, pioche) partent toujours vers le viseur.
--  • 1re personne : champ de vision élargi.
--  • Interface ouverte (Curseur.estLibre) : souris libre, en 1re comme en 3e personne.
--  • PC : maintenir Alt libère la souris le temps de cliquer un bouton du HUD (caméra verrouillée ou libre, 1re personne comprise).
--  • Rien n'est forcé pendant les cinématiques (caméra Scriptable), assis (wagon, banc) ou mort.
--  • Caméra « libre » (bouton en bas à gauche, touche C, croix gauche manette ; voir VerrouCamera.client) :
--    attribut CameraVerrouillee = false sur le LocalPlayer → caméra Roblox classique (souris libre, pas de
--    décalage d'épaule). Pendant un verrou de boss (Ctrl), le personnage reste tourné vers la caméra.
--    En 1re personne (mine privée, zoom à fond), la souris est libre aussi ; clic droit tenu pour regarder autour.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Curseur = require(script.Parent:WaitForChild("Curseur"))

local joueur = Players.LocalPlayer
local reglages = UserSettings():GetService("UserGameSettings")

local FOV_PREMIERE = 100 -- 1re personne : champ de vision large (vertical ; +8 en course, plafond Roblox 120)
local FOV_TROISIEME = 70 -- 3e personne : valeur Roblox par défaut
local DECALAGE_EPAULE = 1.75 -- comme le Shift Lock de Roblox
local SEUIL_PREMIERE = 1 -- distance caméra → cible sous laquelle on est en 1re personne

-- Le Shift Lock de Roblox ferait doublon (décalage ajouté deux fois) : on le coupe
pcall(function()
	joueur.DevEnableMouseLock = false
end)

-- 1re personne (08/12) : la caméra de Roblox rebloque la souris au centre à chaque image, même si on la remet en
-- Default. Le moyen prévu par Roblox : un bouton visible avec Modal = true libère la souris en 1re personne. Il est
-- visible seulement quand une interface est ouverte (Curseur.estLibre) ou qu'Alt est tenu.
local guiModal = Instance.new("ScreenGui")
guiModal.Name = "CurseurModal"
guiModal.ResetOnSpawn = false
guiModal:SetAttribute("TailleLibre", true)
guiModal.Parent = joueur:WaitForChild("PlayerGui")
local boutonModal = Instance.new("TextButton")
boutonModal.Name = "Modal"
boutonModal.Text = ""
boutonModal.BackgroundTransparency = 1
boutonModal.Size = UDim2.fromOffset(1, 1)
boutonModal.Position = UDim2.new(1, -1, 1, -1)
boutonModal.Selectable = false
boutonModal.Modal = true
boutonModal.Visible = false
boutonModal.Parent = guiModal

-- Les annonces cliquables ne sont pas des fenêtres bloquantes : libérer seulement
-- la souris, sans suspendre la pioche, le tutoriel ou les dialogues via Curseur.
local playerGui = joueur:WaitForChild("PlayerGui")
local annonces = {
	BossVillage = true, BossVillageCinema = true, GrottesNotifs = true,
	AnnoncesCollectives = true, CelebrationPioche = true, CinematiqueMineraiEcran = true,
	Recompenses = true, Retention = true, ChoixTutoAvance = true,
}
local candidats = {}
local function suivreBouton(o)
	if not o:IsA("GuiButton") or o == boutonModal then return end
	local ecran = o:FindFirstAncestorOfClass("ScreenGui")
	if not ecran then return end
	local parent = o
	while parent and parent ~= playerGui do
		local nom = string.lower(parent.Name)
		if annonces[ecran.Name] or nom:match("^popup") or nom:match("^voile") or parent:GetAttribute("Popup") then
			candidats[o] = ecran
			return
		end
		parent = parent.Parent
	end
end
playerGui.DescendantAdded:Connect(suivreBouton)
playerGui.DescendantRemoving:Connect(function(o) candidats[o] = nil end)
for _, o in playerGui:GetDescendants() do suivreBouton(o) end

local function popupVisible()
	for bouton, ecran in candidats do
		if not ecran.Enabled or not bouton.Active or not bouton.Interactable then continue end
		if bouton.AbsoluteSize.X <= 0 or bouton.AbsoluteSize.Y <= 0 then continue end
		local o = bouton
		while o and o ~= ecran do
			if o:IsA("GuiObject") and (not o.Visible or not o.Interactable) then break end
			if o:IsA("CanvasGroup") and o.GroupTransparency >= 1 then break end
			o = o.Parent
		end
		if o == ecran then return true end
	end
	return false
end

local sourisPopup = false
local altTenu = false
local clicDroitTenu = false
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
		altTenu = true
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		clicDroitTenu = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
		altTenu = false
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		clicDroitTenu = false
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	altTenu = false
	clicDroitTenu = false
end)

local etaitPremiere: boolean? = nil
local typeAvant: Enum.CameraType? = nil
local decalageEcrit = false
local iconeCachee = false
local verrouilleeAvant = true
local rotationForcee = false -- caméra libre : rotation imposée pendant un verrou de boss

-- Verrou de boss actif ? (le réticule « PointVital » de VerrouBoss.client n'est allumé que pendant le verrou)
local pointVital: BillboardGui? = nil
local function verrouBossActif(): boolean
	if not pointVital or not pointVital.Parent then
		local pg = joueur:FindFirstChildOfClass("PlayerGui")
		local gui = pg and pg:FindFirstChild("VerrouBoss")
		local p = gui and gui:FindFirstChild("PointVital")
		pointVital = if p and p:IsA("BillboardGui") then p else nil
	end
	return pointVital ~= nil and pointVital.Enabled
end

local function miseAJour(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	sourisPopup = UserInputService.MouseEnabled and popupVisible()
	local libre = Curseur.estLibre() or sourisPopup

	local custom = camera.CameraType == Enum.CameraType.Custom
	local zoom = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	local premiere = zoom < SEUIL_PREMIERE

	-- FOV : seulement aux changements (1re ↔ 3e, ou retour d'une cinématique), pour laisser
	-- le Hud ajouter son bonus de course par-dessus
	if custom then
		if premiere ~= etaitPremiere or typeAvant ~= Enum.CameraType.Custom then
			camera.FieldOfView = if premiere then FOV_PREMIERE else FOV_TROISIEME
		end
		etaitPremiere = premiere
	end
	typeAvant = camera.CameraType

	local vivant = humain ~= nil and humain.Health > 0
	local assis = humain ~= nil and (humain.Sit or humain.SeatPart ~= nil)
	local verrouillee = joueur:GetAttribute("CameraVerrouillee") ~= false -- verrouillée par défaut
	local viserLibre = custom and vivant and not assis and not libre
	local viser = viserLibre and verrouillee

	-- Passage en caméra libre : on rend une fois la main à la caméra de Roblox (souris, rotation),
	-- ensuite on n'y touche plus (clic droit pour tourner, comme dans un jeu Roblox classique)
	if verrouillee ~= verrouilleeAvant then
		verrouilleeAvant = verrouillee
		rotationForcee = false
		if not verrouillee then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			pcall(function()
				reglages.RotationType = Enum.RotationType.MovementRelative
			end)
		end
	end

	-- Souris : libre dans les interfaces (et avec Alt), bloquée au centre sinon
	local cacherIcone = false
	-- Alt : aussi en caméra libre (en 1re personne, Roblox bloque la souris au centre : on ne pouvait plus cliquer le HUD)
	-- Caméra libre en 1re personne (08/12) : la souris est un curseur (mines privées, zoom à fond). Clic droit tenu =
	-- regarder autour, comme en 3e personne.
	local souris = libre or (altTenu and viserLibre) or (viserLibre and not verrouillee and premiere and not clicDroitTenu)
	if boutonModal.Visible ~= souris then
		boutonModal.Visible = souris
	end
	if souris then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	elseif viserLibre and not verrouillee then
		-- caméra libre : verrou de boss (Ctrl) → le personnage fait toujours face à la cible
		local face = verrouBossActif()
		if face or rotationForcee then
			pcall(function()
				reglages.RotationType = if face then Enum.RotationType.CameraRelative else Enum.RotationType.MovementRelative
			end)
			rotationForcee = face
		end
	elseif viser then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		cacherIcone = true -- le viseur du centre de l'écran sert de curseur
		-- le personnage regarde dans la direction de la caméra (ce que fait le Shift Lock)
		pcall(function()
			reglages.RotationType = Enum.RotationType.CameraRelative
		end)
	elseif not custom then
		-- cinématique (caméra Scriptable) : la caméra de Roblox ne gère plus la souris, on la libère
		-- (bouton « Passer », écrans de chargement…)
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
	if cacherIcone ~= iconeCachee then
		iconeCachee = cacherIcone
		UserInputService.MouseIconEnabled = not cacherIcone
	end

	-- Décalage d'épaule en 3e personne, nul en 1re (il s'efface en zoomant)
	if humain then
		local cible = 0
		if viser and not premiere then
			cible = DECALAGE_EPAULE * math.clamp((zoom - SEUIL_PREMIERE) / 4, 0, 1)
		end
		local actuel = humain.CameraOffset
		if cible > 0 or decalageEcrit then
			local x = actuel.X + (cible - actuel.X) * (1 - math.exp(-12 * dt))
			if math.abs(x - cible) < 0.01 then
				x = cible
			end
			humain.CameraOffset = Vector3.new(x, actuel.Y, actuel.Z)
			decalageEcrit = x ~= 0
		end
	end
end

-- Juste après la caméra de Roblox (qui remet souris et rotation à chaque image)
RunService:BindToRenderStep("CameraVisee", Enum.RenderPriority.Camera.Value + 1, miseAJour)
-- 12/12 : filet en toute fin d'image : une fenêtre ouverte (récompenses…) libère toujours la souris, même en
-- 1re personne forcée dans sa mine où la caméra de Roblox la rebloquait parfois au centre
RunService:BindToRenderStep("CameraViseeCurseur", Enum.RenderPriority.Last.Value, function()
	if sourisPopup or Curseur.estLibre() then
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = true
		end
	end
end)

joueur.CharacterAdded:Connect(function()
	decalageEcrit = false
end)
