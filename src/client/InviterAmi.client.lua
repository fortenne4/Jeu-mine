--!strict
-- Inviter un ami · SCRIPT CLIENT (05/12)
-- Bouton « INVITER UN AMI » dans le rail du HUD : ouvre la fenêtre d'invitation Roblox (SocialService).
-- Chaque ami Roblox sur le serveur donne +5 % sur les ventes chez Gaspard, 5 amis au plus (+25 %) :
-- calcul et attributs « BonusAmis » / « AmisPresents » par BonusAmis.server.lua. Le sous-titre du bouton les affiche.

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))

local joueur = Players.LocalPlayer
local AMIS_MAX = 5

local gui = Instance.new("ScreenGui")
gui.Name = "InviterAmi"
gui.ResetOnSpawn = false
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

-- ordre 1 comme le Passe du mineur : RailHUD départage par nom, le bouton se range juste en dessous
local rail = RailHUD.bouton({nom = "InviterAmi", ordre = 1, icone = "👥", texte = "INVITER UN AMI · +5 % PAR AMI",
	couleur = Color3.fromRGB(40, 86, 130)})

local function maj()
	local n = tonumber(joueur:GetAttribute("AmisPresents")) or 0
	local bonus = tonumber(joueur:GetAttribute("BonusAmis")) or 0
	if n > 0 then
		rail.definir(string.format("INVITER UN AMI · %d/%d AMIS · VENTE +%d %%", n, AMIS_MAX, bonus))
	else
		rail.definir("INVITER UN AMI · +5 % PAR AMI")
	end
end
joueur:GetAttributeChangedSignal("AmisPresents"):Connect(maj)
joueur:GetAttributeChangedSignal("BonusAmis"):Connect(maj)
maj()

local enCours = false
rail.bouton.Activated:Connect(function()
	if enCours then return end
	enCours = true
	local ok, peut = pcall(SocialService.CanSendGameInviteAsync, SocialService, joueur)
	if ok and peut then
		UI.jouer("clic")
		pcall(SocialService.PromptGameInvite, SocialService, joueur)
	else
		toast("Les invitations ne sont pas disponibles pour ton compte ici.", false)
	end
	enCours = false
end)

-- un ami arrive : petit message de remerciement
local avant = tonumber(joueur:GetAttribute("AmisPresents")) or 0
joueur:GetAttributeChangedSignal("AmisPresents"):Connect(function()
	local n = tonumber(joueur:GetAttribute("AmisPresents")) or 0
	if n > avant then
		toast(string.format("Un ami est là ! Ventes +%d %% (%d/%d amis)", tonumber(joueur:GetAttribute("BonusAmis")) or 0, n, AMIS_MAX), true)
		UI.jouer("succes")
	end
	avant = n
end)
