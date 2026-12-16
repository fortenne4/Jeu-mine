--!strict
-- Runes de Balthazar · SCRIPT SERVEUR (14/12/2026 ; règles et chances : Partage › Runes ; écran : Runes.client.lua)
-- Habille la maison du sorcier (Monde › MaisonSorcier), pose l'invite « Voir les runes » et décide de tout :
--   tirer     : prend le prix du tirage choisi (1 à 4), tire 3 runes aux chances affichées et les garde dans le profil (« attente ») ;
--   choisir   : mélange les 3 runes sous les gobelets (chaque gobelet a 1 chance sur 3) et met celle du gobelet choisi dans le sac ;
--   equiper, retirer (une seule rune équipée, depuis le sac ou chez Balthazar), toutFusionner (2 identiques → niveau suivant), acheter (rune choisie à prix fixe, là où les tirages payants sont interdits).
-- Joueur parti avant d'avoir choisi : un gobelet est ouvert au hasard à son retour, la rune payée n'est jamais perdue.
-- Remotes : « RunesOuvrir » (serveur → client : état, position), « RunesAction » (RemoteFunction), « RuneAnnonce » (tous).
-- Publie les attributs BonusRuneForce / Vente / Chance / Bourse (en %), lus par PiocheBraise, Marchand et Donnees.
-- Tests (Studio seulement) : game.ServerStorage.RunesAPI:Invoke("rune", game.Players.TonNom, "Force_5") donne une rune ;
--   "reset", joueur remet les runes à zéro (premier tirage offert compris).

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Runes = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Runes"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local ParcoursTuto = require(script.Parent:WaitForChild("ParcoursTuto"))

local DISTANCE_PROMPT = 12
local DISTANCE_ACTION = 24
local DELAI = 0.25
local DELAI_ANNONCE = 6 -- le joueur découvre sa rune avant les autres

local ouvrir = Instance.new("RemoteEvent")
ouvrir.Name = "RunesOuvrir"
ouvrir.Parent = ReplicatedStorage
local annonce = Instance.new("RemoteEvent")
annonce.Name = "RuneAnnonce"
annonce.Parent = ReplicatedStorage
local action = Instance.new("RemoteFunction")
action.Name = "RunesAction"
action.Parent = ReplicatedStorage

local hasard = Random.new()
local pointAmbroise: BasePart? = nil
local restreints: {[Player]: boolean} = {}
local derniere: {[Player]: number} = {}

local function publier(joueur: Player, p: Donnees.Profil)
	for _, pouvoir in Runes.POUVOIRS do
		local cle = Runes.clePortee(pouvoir.id, p.runes.portees[pouvoir.id])
		local _, rarete, niveau = Runes.lire(cle)
		joueur:SetAttribute(Runes.attribut(pouvoir.id), if rarete then Runes.valeur(pouvoir.id, rarete, niveau) else 0)
	end
	Donnees.publierSac(joueur) -- la rune de Bourse agrandit le sac
end

local function ajouterReserve(p: Donnees.Profil, cle: string)
	p.runes.reserve[cle] = math.min((p.runes.reserve[cle] or 0) + 1, Runes.MAX)
end

local function retirerReserve(p: Donnees.Profil, cle: string, n: number)
	local reste = (p.runes.reserve[cle] or 0) - n
	p.runes.reserve[cle] = if reste > 0 then reste else nil
end

-- Range dans le sac toutes les runes équipées
local function toutRanger(p: Donnees.Profil)
	for pouvoir, code in p.runes.portees do
		local cle = Runes.clePortee(pouvoir, code)
		if cle then ajouterReserve(p, cle) end
	end
	p.runes.portees = {}
end

-- Profil d'avant la règle « une seule rune » : la plus rare reste équipée, les autres retournent dans le sac
local function uneSeule(p: Donnees.Profil)
	local garde: string?, n, mieux = nil, 0, 0
	for pouvoir, rarete in p.runes.portees do
		n += 1
		if rarete > mieux then garde, mieux = pouvoir, rarete end
	end
	if garde and n > Runes.PLACES then
		toutRanger(p)
		retirerReserve(p, Runes.clePortee(garde, mieux) or "", 1)
		p.runes.portees[garde] = mieux
	end
end

local function etat(joueur: Player, p: Donnees.Profil): {[string]: any}
	return {offerte = not p.runes.offerte, restreint = restreints[joueur] ~= false,
		portees = table.clone(p.runes.portees), reserve = table.clone(p.runes.reserve), tirages = p.runes.tirages,
		tours = table.clone(p.runes.tours)}
end

local function tirerRune(chances: {number}): string
	local x = hasard:NextNumber() * 100
	local rarete = 1
	for i, c in chances do
		if c > 0 then
			rarete = i
			if x < c then break end
			x -= c
		end
	end
	return Runes.cle(Runes.POUVOIRS[hasard:NextInteger(1, #Runes.POUVOIRS)].id, rarete)
end

local function bourse(joueur: Player): IntValue?
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v else nil
end

local function payer(joueur: Player, prix: number): boolean
	local v = bourse(joueur)
	if not v or v.Value < prix then return false end
	v.Value -= prix
	local mesure = ServerStorage:FindFirstChild("Mesure")
	if prix > 0 and mesure and mesure:IsA("BindableEvent") then
		mesure:Fire("depense", joueur, {n = prix, objet = "Runes"})
	end
	return true
end

local function celebrer(joueur: Player, cle: string)
	local _, rarete = Runes.lire(cle)
	if not rarete or rarete < 4 then return end
	task.spawn(Donnees.sauvegarderMaintenant, joueur) -- rune précieuse : écrite tout de suite
	task.delay(DELAI_ANNONCE, function()
		if joueur.Parent then annonce:FireAllClients(joueur.DisplayName, cle) end
	end)
end

-- Tirage payé mais jamais choisi (déconnexion, écran fermé) : un gobelet est ouvert au hasard
local function solderAttente(joueur: Player, p: Donnees.Profil): string?
	local attente = p.runes.attente
	if not attente then return nil end
	p.runes.attente = nil
	local cle = attente[hasard:NextInteger(1, 3)]
	ajouterReserve(p, cle)
	return cle
end

type Reponse = {[string]: any}
local ACTIONS: {[string]: (Player, Donnees.Profil, any) -> Reponse} = {}

function ACTIONS.tirer(joueur, p, numero)
	local t = if type(numero) == "number" then Runes.TIRAGES[numero] else nil
	if not t then return {ok = false, message = "Requête invalide"} end
	local gratuit = numero == 1 and not p.runes.offerte
	if restreints[joueur] ~= false then
		return {ok = false, message = "Ici, choisis directement ta rune."}
	end
	local oubliee = solderAttente(joueur, p)
	-- tour gratuit acheté en boutique (Robux.server, 16/12) : utilisé avant les pièces
	local tour = not gratuit and (p.runes.tours[numero] or 0) > 0
	if not payer(joueur, if gratuit or tour then 0 else t.prix) then
		return {ok = false, message = "Pas assez de pièces"}
	end
	if gratuit then p.runes.offerte = true end
	if tour then p.runes.tours[numero] -= 1 end
	p.runes.tirages += 1
	local runes = {tirerRune(t.chances), tirerRune(t.chances), tirerRune(t.chances)}
	p.runes.attente = runes
	return {ok = true, runes = runes, oubliee = oubliee}
end

function ACTIONS.choisir(joueur, p, gobelet)
	local attente = p.runes.attente
	if not attente then return {ok = false, message = "Il n'y a rien sous les gobelets."} end
	if type(gobelet) ~= "number" or (gobelet ~= 1 and gobelet ~= 2 and gobelet ~= 3) then
		return {ok = false, message = "Requête invalide"}
	end
	local contenu = table.clone(attente)
	for i = 3, 2, -1 do
		local j = hasard:NextInteger(1, i)
		contenu[i], contenu[j] = contenu[j], contenu[i]
	end
	p.runes.attente = nil
	local cle = contenu[gobelet]
	ajouterReserve(p, cle)
	celebrer(joueur, cle)
	return {ok = true, contenu = contenu}
end

function ACTIONS.equiper(joueur, p, cle)
	local pouvoir, rarete, niveau = Runes.lire(cle)
	if not (pouvoir and rarete) or (p.runes.reserve[cle] or 0) < 1 then
		return {ok = false, message = "Tu n'as pas cette rune."}
	end
	retirerReserve(p, cle, 1)
	toutRanger(p) -- une seule rune équipée : la nouvelle prend la place de l'ancienne
	p.runes.portees[pouvoir] = Runes.code(rarete, niveau)
	publier(joueur, p)
	return {ok = true}
end

function ACTIONS.retirer(joueur, p, pouvoir)
	local cle = if type(pouvoir) == "string" then Runes.clePortee(pouvoir, p.runes.portees[pouvoir]) else nil
	if not cle then return {ok = false, message = "Cette rune n'est pas équipée."} end
	p.runes.portees[pouvoir] = nil
	ajouterReserve(p, cle)
	publier(joueur, p)
	return {ok = true}
end

-- Fusionne tout ce qui peut l'être, niveau par niveau : 2 runes identiques du sac → 1 du niveau suivant.
-- La rune équipée compte aussi : avec une copie identique dans le sac, elle monte d'un niveau et reste équipée.
function ACTIONS.toutFusionner(joueur, p)
	local fusions, meilleure, equipeeChange = 0, nil :: string?, false
	for niveau = 1, Runes.NIVEAU_MAX - 1 do
		for pouvoir, code in p.runes.portees do
			local cle = Runes.clePortee(pouvoir, code)
			local _, rarete, n = Runes.lire(cle)
			if cle and rarete and n == niveau and (p.runes.reserve[cle] or 0) >= Runes.FUSION - 1 then
				retirerReserve(p, cle, Runes.FUSION - 1)
				p.runes.portees[pouvoir] = Runes.code(rarete, niveau + 1)
				fusions += 1
				equipeeChange = true
				meilleure = Runes.cle(pouvoir, rarete, niveau + 1)
			end
		end
		for _, pouvoir in Runes.POUVOIRS do
			for rarete = 1, #Runes.RARETES do
				local cle = Runes.cle(pouvoir.id, rarete, niveau)
				local paires = math.floor((p.runes.reserve[cle] or 0) / Runes.FUSION)
				if paires > 0 then
					retirerReserve(p, cle, paires * Runes.FUSION)
					local nouvelle = Runes.cle(pouvoir.id, rarete, niveau + 1)
					for _ = 1, paires do ajouterReserve(p, nouvelle) end
					fusions += paires
					meilleure = nouvelle
				end
			end
		end
	end
	if fusions == 0 then return {ok = false, message = "Il faut 2 runes identiques pour fusionner."} end
	if equipeeChange then publier(joueur, p) end
	task.spawn(Donnees.sauvegarderMaintenant, joueur)
	return {ok = true, fusions = fusions, rune = meilleure}
end

function ACTIONS.acheter(joueur, p, cle)
	if restreints[joueur] == false then return {ok = false, message = "Requête invalide"} end
	local _, rarete = Runes.lire(cle)
	if not rarete then return {ok = false, message = "Requête invalide"} end
	local gratuit = rarete == 1 and not p.runes.offerte
	if not payer(joueur, if gratuit then 0 else Runes.PRIX_FIXES[rarete]) then
		return {ok = false, message = "Pas assez de pièces"}
	end
	p.runes.offerte = true
	ajouterReserve(p, cle)
	celebrer(joueur, cle)
	return {ok = true, rune = cle}
end

local function proche(joueur: Player): boolean
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	return pointAmbroise ~= nil and racine ~= nil and racine:IsA("BasePart")
		and (racine.Position - (pointAmbroise :: BasePart).Position).Magnitude <= DISTANCE_ACTION
end

action.OnServerInvoke = function(joueur: Player, nom: any, valeur: any)
	local t = os.clock()
	if t - (derniere[joueur] or 0) < DELAI then return {ok = false, message = "Doucement !"} end
	derniere[joueur] = t
	local p = Donnees.profil(joueur)
	if not p or not joueur:GetAttribute("DonneesChargees") then return {ok = false, message = "Patiente un instant…"} end
	local faire = if type(nom) == "string" then ACTIONS[nom] else nil
	if not faire then return {ok = false, message = "Requête invalide"} end
	-- le tirage déjà payé se termine même si le joueur a été bousculé loin du stand ; on s'équipe depuis son sac, n'importe où
	if nom ~= "choisir" and nom ~= "equiper" and nom ~= "retirer" and not proche(joueur) then return {ok = false, message = "Approche-toi de Balthazar"} end
	if ParcoursTuto.etape(joueur) ~= nil then return {ok = false, message = "Termine d'abord ton apprentissage."} end
	local reponse = faire(joueur, p, valeur)
	reponse.etat = etat(joueur, p)
	if reponse.ok then Donnees.notifier(joueur) end
	return reponse
end

-- ===== Joueurs =====
local function lirePolitique(joueur: Player)
	for essai = 1, 4 do
		local ok, infos = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, joueur)
		if ok and type(infos) == "table" then
			restreints[joueur] = infos.ArePaidRandomItemsRestricted == true
			joueur:SetAttribute("TiragesRestreints", restreints[joueur]) -- lu par Robux.server (tours de runes en boutique)
			return
		end
		if RunService:IsStudio() then
			restreints[joueur] = false
			joueur:SetAttribute("TiragesRestreints", false)
			return
		end
		task.wait(2 * essai)
		if not joueur.Parent then return end
	end
	-- réponse inconnue : on reste prudent (vente à prix fixe, sans hasard)
end

local function surJoueur(joueur: Player)
	task.spawn(lirePolitique, joueur)
	local p = Donnees.attendre(joueur)
	if p and joueur.Parent then
		uneSeule(p)
		solderAttente(joueur, p)
		publier(joueur, p)
		Donnees.notifier(joueur) -- le sac affiche les runes (Sac.server.lua)
	end
end
Players.PlayerAdded:Connect(surJoueur)
for _, j in Players:GetPlayers() do
	task.spawn(surJoueur, j)
end
Players.PlayerRemoving:Connect(function(j)
	derniere[j], restreints[j] = nil, nil
end)

if RunService:IsStudio() then
	local api = Instance.new("BindableFunction")
	api.Name = "RunesAPI"
	api.Parent = ServerStorage
	api.OnInvoke = function(commande: any, joueur: any, valeur: any)
		local p = Donnees.profil(joueur)
		if not p then return "profil pas prêt" end
		if commande == "rune" and Runes.lire(valeur) then
			ajouterReserve(p, valeur)
		elseif commande == "reset" then
			p.runes = {reserve = {}, portees = {}, attente = nil, offerte = false, tirages = 0, tours = {0, 0, 0, 0}}
			publier(joueur, p)
		else
			return "commandes : rune, reset"
		end
		Donnees.notifier(joueur)
		return "ok"
	end
end

-- ===== La maison, le stand et l'invite =====
local debut = os.clock()
while not workspace:GetAttribute("MondeConstruit") and os.clock() - debut < 90 do
	task.wait(0.25)
end
local carte = workspace:FindFirstChild("Carte")
local village = carte and carte:FindFirstChild("Village")
if not village then
	warn("[Runes] Village introuvable : pas de maître des runes.")
	return
end
local MaisonSorcier = require(ServerStorage:WaitForChild("Monde"):WaitForChild("MaisonSorcier")) :: any
local pnj, place = MaisonSorcier.construire(village)
if not (pnj and place) then return end

local point = Instance.new("Part")
point.Name = "InteractionRunes"
point.Size = Vector3.one
point.CFrame = place * CFrame.new(0, 3, 0)
point.Anchored = true
point.CanCollide, point.CanTouch, point.CanQuery = false, false, false
point.CastShadow = false
point.Transparency = 1
point.Parent = workspace
pointAmbroise = point

local prompt = Instance.new("ProximityPrompt")
prompt.Name = "PromptRunes"
prompt.ActionText = "Voir les runes"
prompt.ObjectText = "Balthazar · Maître des runes"
prompt.KeyboardKeyCode = Enum.KeyCode.E
prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
prompt.HoldDuration = 0
prompt.MaxActivationDistance = DISTANCE_PROMPT
prompt.RequiresLineOfSight = false
prompt.UIOffset = Vector2.new(0, -115)
prompt:SetAttribute("Theme", "Boutique") -- dessinée par Boutique.client.lua, comme celles de Gaspard et Liesel
prompt.Parent = point
prompt.Triggered:Connect(function(joueur)
	local p = Donnees.profil(joueur)
	if p and joueur:GetAttribute("DonneesChargees") and ParcoursTuto.etape(joueur) == nil then
		ouvrir:FireClient(joueur, etat(joueur, p), point.Position)
	end
end)
print(string.format("[Runes] Balthazar est installé (interaction en %s)", tostring(point.Position)))
