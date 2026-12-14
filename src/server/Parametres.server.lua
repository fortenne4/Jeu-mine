--!strict
-- Paramètres du joueur (écran Paramètres, à droite de l'écran : voir client › Parametres.client)
--   • VFX     : effets visuels (particules, traînées, rayons) allumés ou coupés
--   • Musique : volume de la musique, de 0 à 100 %
--   • Secousses : 2 normales, 1 réduites, 0 aucune (clé ParamSecousses ; absente = choix du client, qui suit
--     l'option Roblox « réduire les mouvements »)
--   • Langue  : « fr » ou « en » (clé ParamLangue : 1 = français, 2 = anglais ; absente = langue du compte Roblox)
-- Sauvegardés dans le profil (Donnees, clés « faits » ParamVFX et ParamMusique : pas de changement de format)
-- et recopiés en attributs du joueur (ParamVFX, ParamMusique) que le client lit au chargement.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Donnees = require(script.Parent:WaitForChild("Donnees"))

local CADENCE = 0.2 -- s minimum entre deux changements enregistrés par joueur

local remote = Instance.new("RemoteEvent")
remote.Name = "Parametres"
remote.Parent = ReplicatedStorage

local function charger(joueur: Player)
	local p = Donnees.attendre(joueur)
	if not p or not joueur.Parent then
		return
	end
	local vfx = p.faits.ParamVFX
	local musique = p.faits.ParamMusique
	joueur:SetAttribute("ParamVFX", if vfx == nil then true else vfx ~= 0)
	joueur:SetAttribute("ParamMusique", if musique == nil then 100 else math.clamp(musique, 0, 100))
	-- 14/12 : aura de profondeur visible par les autres (AuraProfondeur.client) ; absente = montrée
	local aura = p.faits.ParamAura
	joueur:SetAttribute("ParamAura", if aura == nil then true else aura ~= 0)
	local secousses = p.faits.ParamSecousses
	if secousses == 0 or secousses == 1 or secousses == 2 then
		joueur:SetAttribute("ParamSecousses", secousses)
	end
	local langue = p.faits.ParamLangue
	if langue == 1 or langue == 2 then
		joueur:SetAttribute("ParamLangue", if langue == 1 then "fr" else "en")
	end
end

Players.PlayerAdded:Connect(charger)
for _, j in Players:GetPlayers() do
	task.spawn(charger, j)
end

local derniers: {[Player]: number} = {}
Players.PlayerRemoving:Connect(function(j)
	derniers[j] = nil
end)

remote.OnServerEvent:Connect(function(joueur: Player, cle: unknown, valeur: unknown)
	local maintenant = os.clock()
	if maintenant - (derniers[joueur] or 0) < CADENCE then
		return
	end
	derniers[joueur] = maintenant
	if cle == "VFX" and type(valeur) == "boolean" then
		joueur:SetAttribute("ParamVFX", valeur)
		Donnees.noterFait(joueur, "ParamVFX", if valeur then 1 else 0)
	elseif cle == "Musique" and type(valeur) == "number" and valeur == valeur then
		local v = math.clamp(math.floor(valeur + 0.5), 0, 100)
		joueur:SetAttribute("ParamMusique", v)
		Donnees.noterFait(joueur, "ParamMusique", v)
	elseif cle == "Secousses" and (valeur == 0 or valeur == 1 or valeur == 2) then
		joueur:SetAttribute("ParamSecousses", valeur)
		Donnees.noterFait(joueur, "ParamSecousses", valeur)
	elseif cle == "Aura" and type(valeur) == "boolean" then
		joueur:SetAttribute("ParamAura", valeur)
		Donnees.noterFait(joueur, "ParamAura", if valeur then 1 else 0)
	elseif cle == "Langue" and (valeur == "fr" or valeur == "en") then
		joueur:SetAttribute("ParamLangue", valeur)
		Donnees.noterFait(joueur, "ParamLangue", if valeur == "fr" then 1 else 2)
	end
end)
