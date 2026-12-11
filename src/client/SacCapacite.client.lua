-- Sac limité · SCRIPT CLIENT (refonte de l'économie, phase 2 ; serveur : Donnees.lua, SacAmelioration.server.lua)
-- * Sac plein (attribut joueur « SacPlein » posé quand un minerai miné ne rentre plus) : notification, au plus
--   une toutes les 6 s ;
-- * réponse de Gaspard à « Agrandir le sac » (RemoteEvent « SacMineur ») : notification ;
-- * texte de l'invite « Agrandir le sac » ajusté au niveau du joueur (places et prix du niveau suivant).
-- L'étiquette « SAC 37/40 » du bouton du sac est dans Sac.client.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local SacMineur = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("SacMineur"))

local joueur = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "SacCapacite"
gui.ResetOnSpawn = false
gui.Parent = joueur:WaitForChild("PlayerGui")
local toast = UI.toast(gui)

local dernierAvis = 0
joueur:GetAttributeChangedSignal("SacPlein"):Connect(function()
	local t = os.clock()
	if t - dernierAvis < 6 then
		return
	end
	dernierAvis = t
	toast("Sac plein ! Va vendre tes minerais chez Gaspard (ou agrandis ton sac).", false)
end)

task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("SacMineur", 60)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(r)
			if type(r) == "table" then
				toast(tostring(r.message or ""), r.ok == true)
			end
		end)
	end
end)

-- Invite de Gaspard : texte selon le niveau du sac de CE joueur (modification locale de l'invite)
local function majInvite(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local suivant = SacMineur.suivant(joueur:GetAttribute("SacNiveau") or 1)
	if suivant then
		prompt.ActionText = string.format("Agrandir le sac (%d places)", suivant.places)
		prompt.ObjectText = string.format("Gaspard · %s pièces", UI.milliers(suivant.prix))
		-- cachée pendant le tutoriel (le serveur refuse aussi : SacAmelioration)
		local etape = joueur:GetAttribute("TutoEtape")
		prompt.Enabled = etape == "aucun" or etape == "fini"
	else
		prompt.ActionText = "Sac au maximum"
		prompt.Enabled = false
	end
end

local invite: Instance? = nil
task.spawn(function()
	local debut = os.clock()
	while not invite and os.clock() - debut < 180 do
		local point = workspace:FindFirstChild("InteractionMarchand", true)
		invite = point and point:FindFirstChild("PromptAgrandirSac")
		if not invite then
			task.wait(2)
		end
	end
	if invite then
		majInvite(invite)
	end
end)
for _, nom in {"SacNiveau", "TutoEtape"} do
	joueur:GetAttributeChangedSignal(nom):Connect(function()
		if invite then
			majInvite(invite)
		end
	end)
end
