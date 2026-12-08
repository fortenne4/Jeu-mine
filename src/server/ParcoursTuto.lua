--!strict
-- Tutoriel principal · MODULE SERVEUR (refonte du 08/12 ; étapes et minerais : Partage › TutoParcours)
-- Le serveur fait foi : l'étape est sauvegardée dans le profil (profil.faits.tuto, champ existant), elle n'avance que
-- quand le serveur a constaté l'action (scène vue, minerai cassé, arrivée au village, épée forgée, épée équipée,
-- minerais vendus). Une reconnexion reprend à la même étape ; aucune ne peut être sautée par le client.
--
-- Qui suit le tuto : un profil neuf (ou sans progression : pioche de départ seule, aucun objet forgé, aucune renaissance,
-- ni « tutoFini » / « tutoPasse » / « tutoSilexAchetee » de l'ancien tuto). Les autres ne le voient jamais.
--
-- Branché sur : MinePrivee (minerais du tuto, hook mineraisTuto), PiocheBraise (événement MineraiCasse),
-- Forge.server (ParcoursTuto.forgerEpee), Marchand.server (ParcoursTuto.etape / surVente), Sac.server (équipement lu
-- dans le profil). Démarré par Tutoriel.server.lua.
--
-- Filets de sécurité (jamais bloqué) : charbon manquant à l'étape forge → complété ; épée du tuto disparue → reforgée ;
-- plus rien à vendre à l'étape vente → les minerais du tuto (bronze et soufre) sont rendus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local TutoParcours = require(Partage:WaitForChild("TutoParcours"))
local Pioches = require(Partage:WaitForChild("Pioches"))
local PrixMinerais = require(Partage:WaitForChild("PrixMinerais"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local MinePrivee = require(ServerStorage:WaitForChild("Monde"):WaitForChild("MinePrivee"))

local ParcoursTuto = {}

local NUM = TutoParcours.NUMERO
local PAS = 0.5 -- période de la boucle de vérification
-- Studio seulement, partie de test non sauvegardée : vrai = le tuto recommence à chaque Play (pour l'essayer).
-- Aucun effet dans le vrai jeu. Remettre à false quand on n'en a plus besoin.
local TEST_STUDIO = false
-- Studio seulement : vrai = pas de tuto du tout (ni cinématique d'arrivée), pour tester le reste plus vite.
-- Le profil n'est pas modifié : remis à false, le tuto reprend où il en était. Aucun effet dans le vrai jeu.
local SANS_TUTO_STUDIO = true
local sansTuto = SANS_TUTO_STUDIO and game:GetService("RunService"):IsStudio()

-- ================= Lecture / écriture de l'état =================
local function numero(p: Donnees.Profil): number?
	local n = p.faits.tuto
	return if type(n) == "number" and n >= 1 and n <= TutoParcours.FINI then n else nil
end

-- Étape en cours (« intro » … « vente »), ou nil si le joueur ne suit pas (ou plus) le tuto
function ParcoursTuto.etape(joueur: Player): string?
	local p = Donnees.profil(joueur)
	local n = p and numero(p)
	if sansTuto or not n or n >= TutoParcours.FINI then return nil end
	return TutoParcours.ETAPES[n]
end

local function masque(p: Donnees.Profil): number
	return math.clamp(math.floor(tonumber(p.faits.tutoMin) or 0), 0, TutoParcours.TOUS)
end

local function publierGuide(joueur: Player, p: Donnees.Profil)
	local cles = {}
	for cle in p.guide do
		table.insert(cles, cle)
	end
	table.sort(cles)
	joueur:SetAttribute("GuideVu", table.concat(cles, ","))
end

local function publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p or not joueur.Parent then return end
	local n = if sansTuto then nil else numero(p)
	joueur:SetAttribute("TutoEtape", if n then TutoParcours.ETAPES[n] else TutoParcours.AUCUN)
	joueur:SetAttribute("TutoMinerais", masque(p))
	local epee = p.faits.tutoEpee
	joueur:SetAttribute("TutoEpee", if type(epee) == "number" then tostring(epee) else nil)
end

local function avancer(joueur: Player, p: Donnees.Profil, id: string)
	p.faits.tuto = NUM[id]
	if id == "fini" then
		p.guide.tutoFini = true -- clé de l'ancien tuto : un joueur qui a fini ne le refait jamais
		publierGuide(joueur, p)
	end
	print(string.format("[Tuto] %s : étape %s", joueur.Name, id))
	publier(joueur)
	Donnees.notifier(joueur)
end

-- ================= Éligibilité =================
local function eligible(p: Donnees.Profil): boolean
	local g = p.guide
	if g.tutoFini or g.tutoPasse or g.tutoSilexAchetee then return false end
	if (p.renaissances or 0) > 0 or #p.objets > 0 then return false end
	if p.equipee ~= Pioches.DEPART then return false end
	for id in p.pioches do
		if id ~= Pioches.DEPART then return false end
	end
	return true
end

-- ================= Épée du tuto =================
local function epeeTuto(p: Donnees.Profil): Donnees.Objet?
	local id = p.faits.tutoEpee
	if type(id) ~= "number" then return nil end
	for _, o in p.objets do
		if o.id == tostring(id) then return o end
	end
	return nil
end

local function creerEpee(joueur: Player, p: Donnees.Profil): Donnees.Objet?
	local res = TutoParcours.recetteEpee()
	if not res then return nil end
	local objet: Donnees.Objet = {id = tostring(p.prochainId), type = res.type, modele = res.modele, rang = res.rang, nom = res.nom,
		couleur = res.couleur:ToHex(), stat = res.stat, valeur = res.valeur, composition = res.composition}
	p.prochainId += 1
	table.insert(p.objets, objet)
	p.faits.tutoEpee = tonumber(objet.id) or 0
	return objet
end

-- Charbon du tuto : complété s'il en manque (vendu ou perdu ailleurs, ex. livraison de quête)
local function completerCharbon(joueur: Player, p: Donnees.Profil)
	local manque = TutoParcours.QTE_EPEE - (p.minerais[TutoParcours.MINERAI_EPEE] or 0)
	if manque > 0 then
		Donnees.ajouterMinerai(joueur, TutoParcours.MINERAI_EPEE, manque, true)
		print(string.format("[Tuto] %s : %d charbon rendu pour la première épée", joueur.Name, manque))
	end
end

-- Forge de la première épée (Forge.server, étape « forge » seulement) : 3 charbons, 0 pièce. Renvoie l'objet créé.
function ParcoursTuto.forgerEpee(joueur: Player): (Donnees.Objet?, string?)
	local p = Donnees.profil(joueur)
	if not p or ParcoursTuto.etape(joueur) ~= "forge" then
		return nil, "Ce n'est pas le moment"
	end
	completerCharbon(joueur, p)
	if not Donnees.ajouterMinerai(joueur, TutoParcours.MINERAI_EPEE, -TutoParcours.QTE_EPEE) then
		return nil, "Patiente un instant…"
	end
	local objet = creerEpee(joueur, p)
	if not objet then
		Donnees.ajouterMinerai(joueur, TutoParcours.MINERAI_EPEE, TutoParcours.QTE_EPEE, true)
		return nil, "Recette introuvable"
	end
	avancer(joueur, p, "equiper")
	return objet, nil
end

-- Vente de minerais réussie chez Gaspard (Marchand.server)
function ParcoursTuto.surVente(joueur: Player)
	local p = Donnees.profil(joueur)
	if p and ParcoursTuto.etape(joueur) == "vente" then
		avancer(joueur, p, "fini")
	end
end

-- ================= Vérifications périodiques =================
local function vivant(joueur: Player): BasePart?
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if humain and humain.Health > 0 and racine and racine:IsA("BasePart") then return racine end
	return nil
end

local function aVendre(p: Donnees.Profil): number
	local n = 0
	for id, q in p.minerais do
		if PrixMinerais.get(id) and q > 0 then n += q end
	end
	return n
end

local function verifier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p or not joueur:GetAttribute("DonneesChargees") then return end
	local etape = ParcoursTuto.etape(joueur)
	if not etape then return end
	if etape == "intro" then
		-- la scène d'accueil a été vue (Guide.client → GuideVu « tutoIntro »)
		if p.guide.tutoIntro then avancer(joueur, p, "minage") end
	elseif etape == "minage" then
		if masque(p) >= TutoParcours.TOUS then avancer(joueur, p, "retour") end
	elseif etape == "retour" then
		-- remonté au village (wagonnet du quai)
		local racine = vivant(joueur)
		if racine and TutoParcours.lieu(racine.Position) == "village" then avancer(joueur, p, "forge") end
	elseif etape == "forge" then
		completerCharbon(joueur, p)
	elseif etape == "equiper" then
		local o = epeeTuto(p)
		if not o then
			o = creerEpee(joueur, p)
			publier(joueur)
			Donnees.notifier(joueur)
		end
		if o and p.equipement.Epee == o.id then avancer(joueur, p, "vente") end
	elseif etape == "vente" then
		if aVendre(p) == 0 then
			for id, q in TutoParcours.QUANTITES do
				if id ~= TutoParcours.MINERAI_EPEE then
					Donnees.ajouterMinerai(joueur, id, q, true)
				end
			end
			print(string.format("[Tuto] %s : minerais du tuto rendus pour la vente", joueur.Name))
		end
	end
end

-- Minerai du tuto cassé (PiocheBraise → MineraiCasse ; Minerais.server le range dans le sac au même moment)
local function surMineraiCasse(joueur: any, coeur: any)
	if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") or typeof(coeur) ~= "Instance" then return end
	local index = coeur:GetAttribute("TutoIndex")
	if type(index) ~= "number" or coeur:GetAttribute("Proprietaire") ~= joueur.UserId then return end
	local p = Donnees.profil(joueur)
	local etape = ParcoursTuto.etape(joueur)
	if not p or (etape ~= "minage" and etape ~= "intro") then return end
	local m = masque(p)
	if TutoParcours.mine(m, index) then return end
	p.faits.tutoMin = m + 2 ^ (index - 1)
	publier(joueur)
	Donnees.notifier(joueur)
end

-- ================= Démarrage =================
local demarre = false
function ParcoursTuto.demarrer()
	if demarre then return end
	demarre = true

	-- mine privée : seulement les minerais du tuto encore à casser, tant que l'étape « minage » n'est pas finie
	MinePrivee.mineraisTuto = function(joueur: Player): {[number]: boolean}?
		local p = Donnees.profil(joueur)
		local n = p and numero(p)
		if sansTuto or not p or not n or n > NUM.minage then return nil end
		local m = masque(p)
		local restants = {}
		for i = 1, #TutoParcours.MINERAIS do
			if not TutoParcours.mine(m, i) then restants[i] = true end
		end
		return restants
	end

	task.spawn(function()
		local ev = ServerStorage:WaitForChild("MineraiCasse", 60)
		if ev and ev:IsA("BindableEvent") then
			ev.Event:Connect(surMineraiCasse)
		else
			warn("[Tuto] MineraiCasse introuvable : les minerais du tuto ne seront pas comptés")
		end
	end)

	local function surJoueur(joueur: Player)
		local p = Donnees.attendre(joueur)
		if not p or not joueur.Parent then return end
		if sansTuto then
			print("[Tuto] Studio : tutoriel désactivé (SANS_TUTO_STUDIO dans ParcoursTuto.lua)")
		elseif TEST_STUDIO and game:GetService("RunService"):IsStudio() and not Donnees.estSauvegarde(joueur) then
			-- Test Studio (partie jamais sauvegardée, Donnees.ARGENT_TEST_STUDIO) : le tuto repart du début à chaque Play
			local faits, guide = p.faits :: any, p.guide :: any
			faits.tuto, faits.tutoMin, faits.tutoEpee = NUM.intro, nil, nil
			guide.tutoFini, guide.tutoIntro = nil, nil
			publierGuide(joueur, p)
			print("[Tuto] Test Studio : tutoriel relancé depuis le début pour " .. joueur.Name)
		elseif not numero(p) and eligible(p) then
			p.faits.tuto = NUM.intro
			Donnees.notifier(joueur)
		end
		publier(joueur)
	end
	Players.PlayerAdded:Connect(surJoueur)
	for _, j in Players:GetPlayers() do
		task.spawn(surJoueur, j)
	end

	-- Test (Studio seulement) : game.ServerStorage.TutoAPI:Invoke("recommencer", game.Players.TonNom) remet le tuto
	-- au début pour ce profil (rejouer ensuite : le client décide au chargement)
	if game:GetService("RunService"):IsStudio() then
		local api = Instance.new("BindableFunction")
		api.Name = "TutoAPI"
		api.OnInvoke = function(commande: string, joueur: Player, valeur: any)
			local p = Donnees.profil(joueur)
			if not p then return "profil introuvable" end
			if commande == "recommencer" then
				local faits, guide = p.faits :: any, p.guide :: any
				faits.tuto, faits.tutoMin, faits.tutoEpee = NUM.intro, nil, nil
				guide.tutoFini, guide.tutoIntro = nil, nil
				publierGuide(joueur, p)
				publier(joueur)
				Donnees.notifier(joueur)
				return "tuto remis au début : relance la partie"
			elseif commande == "etape" then
				-- Studio : sauter à une étape (« forge », « equiper », « vente »…) avec ce que le joueur aurait à ce moment.
				-- La barre de commande a ses propres copies des modules : passer par ce BindableFunction (08/12).
				local id = tostring(valeur)
				local n = NUM[id]
				if not n then return "étape inconnue : " .. id end
				local faits, guide = p.faits :: any, p.guide :: any
				guide.tutoIntro = true
				faits.tutoMin = if n > NUM.minage then TutoParcours.TOUS else 0
				if n > NUM.minage and n <= NUM.forge then
					for idm, q in TutoParcours.QUANTITES do
						Donnees.ajouterMinerai(joueur, idm, math.max(0, q - (p.minerais[idm] or 0)), true)
					end
				end
				faits.tuto = n
				publierGuide(joueur, p)
				publier(joueur)
				Donnees.notifier(joueur)
				return "étape " .. id
			end
			return "commandes : recommencer, etape <id>"
		end
		api.Parent = ServerStorage
	end

	task.spawn(function()
		while true do
			for _, joueur in Players:GetPlayers() do
				local ok, erreur = pcall(verifier, joueur)
				if not ok then warn("[Tuto] Vérification interrompue pour " .. joueur.Name .. " : " .. tostring(erreur)) end
			end
			task.wait(PAS)
		end
	end)
end

return ParcoursTuto
