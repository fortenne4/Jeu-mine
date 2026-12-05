--!strict
-- Barre « Prochaine pioche » · SCRIPT CLIENT.
-- Sur le rail du HUD (RailHUD), en tête : la prochaine pioche à acheter chez Liesel et où on en est.
--   * barre dorée : les pièces qu'on a ;
--   * barre pâle derrière : pièces + valeur du sac au comptoir de Gaspard (avec les bonus de vente).
-- Texte : « FER · 62 % », puis « FER · VENDS TON SAC » quand le sac suffit à combler l'écart, puis « FER · PRÊTE ! »
-- (pastille) quand on peut l'acheter. Un clic affiche le détail en chiffres.
-- Données : leaderstats « Pièces », attributs « PiocheSuivante » et « SacValeur » (Donnees.publierSac, serveur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pioches = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Pioches"))
local Offres = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("OffresRobux"))
local UI = require(script.Parent:WaitForChild("InterfaceMine"))
local RailHUD = require(script.Parent:WaitForChild("RailHUD"))
local StyleNain = require(script.Parent:WaitForChild("StyleNain"))

local joueur = Players.LocalPlayer
local toast = UI.toast(joueur:WaitForChild("PlayerGui") :: any)

local BOIS = Color3.fromRGB(74, 46, 26)
local OR = Color3.fromRGB(176, 128, 30)
-- toujours : reste affichée quand le rail est replié (téléphone) — c'est le but du moment
local rail = RailHUD.bouton({nom = "ObjectifPioche", ordre = 0, icone = "⛏", texte = "PIOCHE", couleur = BOIS, toujours = true})
rail.visible(false)

local pieces: IntValue? = nil

-- mêmes bonus que le comptoir (Marchand.client / Marchand.server) : Guilde + renaissance + VIP, puis boost de vente
local function avecBonus(base: number): number
	local guilde = math.clamp(tonumber(joueur:GetAttribute("BonusGuilde")) or 0, 0, 100)
	local renaissance = math.clamp(tonumber(joueur:GetAttribute("BonusRenaissance")) or 0, 0, 1000)
	local vip = if joueur:GetAttribute("PassVIP") == true then Offres.BONUS_VENTE_VIP else 0
	local amis = math.clamp(tonumber(joueur:GetAttribute("BonusAmis")) or 0, 0, 25) -- BonusAmis.server
	local boost = Offres.multVenteJoueur(joueur) -- boost perso + bénédiction du serveur (comme Marchand.server)
	return math.floor(base * (1 + (guilde + renaissance + vip + amis) / 100) * boost)
end

local function nomCourt(def: any): string
	-- « Pioche de Fer » → « FER », « Pioche Céleste » → « CÉLESTE »
	local n = string.match(def.nom, "^Pioche d[eu]s?%s+(.+)$") or string.match(def.nom, "^Pioche d'(.+)$")
		or string.match(def.nom, "^Pioche%s+(.+)$") or def.nom
	return StyleNain.majuscules(n)
end

local function etat(): (any, number, number)
	local def = Pioches.get(joueur:GetAttribute("PiocheSuivante"))
	local argent = if pieces then pieces.Value else 0
	local sac = avecBonus(tonumber(joueur:GetAttribute("SacValeur")) or 0)
	return def, argent, sac
end

local function maj()
	local def, argent, sac = etat()
	if not def or not pieces then
		rail.visible(false)
		return
	end
	rail.visible(true)
	local prix = math.max(1, def.prix)
	rail.barre(argent / prix, (argent + sac) / prix)
	local nom = nomCourt(def)
	if argent >= prix then
		rail.definir(nom .. " · PRÊTE !")
		rail.pastille(1)
		rail.bouton.BackgroundColor3 = OR
	elseif argent + sac >= prix then
		rail.definir(nom .. " · VENDS TON SAC")
		rail.pastille(0)
		rail.bouton.BackgroundColor3 = BOIS
	else
		rail.definir(string.format("%s · %d %%", nom, math.floor(argent / prix * 100)))
		rail.pastille(0)
		rail.bouton.BackgroundColor3 = BOIS
	end
end

rail.bouton.Activated:Connect(function()
	local def, argent, sac = etat()
	if not def then return end
	local msg = string.format("%s : %s / %s pièces", def.nom, UI.milliers(argent), UI.milliers(def.prix))
	if argent >= def.prix then
		msg ..= ". Va la chercher chez Liesel !"
	elseif sac > 0 then
		msg ..= string.format(" (+%s dans ton sac : vends-le chez Gaspard)", UI.milliers(sac))
	end
	toast(msg, true, "info")
end)

for _, nom in {"PiocheSuivante", "SacValeur", "BonusGuilde", "BonusRenaissance", "PassVIP", "BoostVente", "BoostVenteFin", "BonusAmis"} do
	joueur:GetAttributeChangedSignal(nom):Connect(maj)
end
workspace:GetAttributeChangedSignal("BenedictionMult"):Connect(maj) -- bénédiction du serveur (offres collectives)

task.spawn(function()
	local stats = joueur:WaitForChild("leaderstats", 60)
	local v = stats and stats:WaitForChild("Pièces", 60)
	if v and v:IsA("IntValue") then
		pieces = v
		v.Changed:Connect(maj)
	end
	maj()
end)

-- le boost de vente expire sans que rien ne change : on revérifie de temps en temps
while true do
	task.wait(30)
	maj()
end
