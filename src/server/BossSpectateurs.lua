-- Boss du village · SPECTATEURS (module serveur, utilisé par BossVillage.server).
-- À sa mort dans l'arène, un mineur reçoit « Mort » : choix « Retourner au lobby » (réapparition au village, comme
-- avant) ou « Regarder le combat ». S'il choisit de regarder (action « Regarder », validée ici : mort dans CE
-- combat, depuis moins de CHOIX_MORT + 3 s, pas revenu au combat), le serveur attend sa réapparition, lui envoie
-- « Spectateur » (fondu au noir) et le pose FONDU s plus tard sur la galerie des spectateurs de l'arène
-- (Monde › GalerieSpectateurs : attributs GalerieY / GalerieRayonInt / GalerieRayonExt du modèle de l'arène).
-- Un spectateur n'est PAS dans c.joueurs ni dans la liste des cibles de MobsGrotte : le boss ne le vise pas, ses
-- attaques de zone ne le touchent pas, ses coups d'épée ne blessent rien (MobsGrotte exige h.joueurs), il ne
-- compte pas dans « mineurs debout ». En plus : ForceField invisible (aucun TakeDamage), et s'il quitte la galerie
-- (saut, glitch) il y est reposé. Attributs joueur : Spectateur = true, DansArene = true (ambiance, musique,
-- barre de PV du boss). « Lobby » le renvoie au village à tout moment ; à la fin du combat il est renvoyé comme
-- les combattants (fermer) et reçoit, comme tout inscrit, la bannière et les résultats habituels.
local Spectateurs = {}

local deps: {[string]: any} = {}
local rng = Random.new()
local DELAI_REPOS = 1 -- s entre deux remises sur la galerie

-- dependances : {evenement, Config, vivant, poser, renvoyer}
function Spectateurs.init(dependances: {[string]: any})
	deps = dependances
end

local function plat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- État spectateurs d'un combat (créé à la première utilisation)
local function etat(c)
	if not c.spect then
		c.spect = {morts = {}, attente = {}, transit = {}, liste = {}, repos = {}}
	end
	return c.spect
end

local function galerie(c): (number?, number?, number?)
	local a = c.arene
	if not a then return nil end
	local y, ri, re = a:GetAttribute("GalerieY"), a:GetAttribute("GalerieRayonInt"), a:GetAttribute("GalerieRayonExt")
	if type(y) ~= "number" or type(ri) ~= "number" or type(re) ~= "number" then return nil end
	return y, ri, re
end

local function point(c): CFrame
	local y, ri, re = galerie(c)
	local a = rng:NextNumber(0, 2 * math.pi)
	local r = ((ri :: number) + (re :: number)) / 2
	local pos = Vector3.new(c.centre.X + math.sin(a) * r, y :: number, c.centre.Z - math.cos(a) * r)
	return CFrame.lookAt(pos, Vector3.new(c.centre.X, pos.Y, c.centre.Z))
end

local function proteger(perso: Model?, oui: boolean)
	if not perso then return end
	local ff = perso:FindFirstChild("BouclierSpectateur")
	if oui and not ff then
		ff = Instance.new("ForceField")
		ff.Name = "BouclierSpectateur"
		ff.Visible = false
		ff.Parent = perso
	elseif not oui and ff then
		ff:Destroy()
	end
end

function Spectateurs.est(c, j: Player): boolean
	return c ~= nil and c.spect ~= nil and c.spect.liste[j] == true
end

-- Mort dans l'arène (combat toujours en cours) : propose le choix
function Spectateurs.proposer(c, j: Player)
	if not j.Parent then return end
	local s = etat(c)
	s.morts[j] = os.clock()
	deps.evenement:FireClient(j, "Mort", {nom = c.def.nom, couleur = c.def.couleur, choix = deps.Config.CHOIX_MORT,
		galerie = galerie(c) ~= nil})
end

-- Action « Regarder » (validée)
function Spectateurs.demander(c, j: Player)
	if not c or c.fini or c.ferme then return end
	local s = etat(c)
	local t = s.morts[j]
	if not t or os.clock() - t > deps.Config.CHOIX_MORT + 3 then return end
	if c.joueurs[j] or s.liste[j] or s.transit[j] or not galerie(c) then return end
	s.morts[j] = nil
	s.attente[j] = os.clock()
end

-- Retire le statut (bouclier, attribut) ; DansArene est retiré par renvoyer ou par l'appelant
local function sortir(c, j: Player)
	local s = etat(c)
	s.liste[j], s.attente[j], s.transit[j], s.repos[j] = nil, nil, nil, nil
	proteger(j.Character, false)
	if j.Parent then j:SetAttribute("Spectateur", nil) end
end

-- Action « Lobby » : retour au village quand on veut
function Spectateurs.quitter(c, j: Player, i: number)
	if not c or c.ferme or not Spectateurs.est(c, j) then return end
	sortir(c, j)
	deps.renvoyer(j, i)
end

-- Joueur parti du jeu
function Spectateurs.oublier(c, j: Player)
	if not c or not c.spect then return end
	local s = c.spect
	s.morts[j], s.attente[j], s.transit[j], s.liste[j], s.repos[j] = nil, nil, nil, nil, nil
end

-- Fin du combat (fermer) : renvoie les spectateurs au village comme les combattants ; renvoie le dernier rang utilisé
function Spectateurs.fermer(c, i: number): number
	if not c.spect then return i end
	local s = c.spect
	for j in s.liste do
		if j.Parent then
			sortir(c, j)
			i += 1
			deps.renvoyer(j, i)
		end
	end
	for j in s.transit do
		if j.Parent then deps.evenement:FireClient(j, "SpectateurAnnule", {}) end
	end
	table.clear(s.liste)
	table.clear(s.attente)
	table.clear(s.transit)
	table.clear(s.morts)
	return i
end

local function annuler(c, j: Player)
	local s = etat(c)
	s.transit[j] = nil
	if j.Parent then deps.evenement:FireClient(j, "SpectateurAnnule", {}) end
end

-- Fondu chez le joueur puis pose sur la galerie FONDU s plus tard
local function installer(c, j: Player)
	local s = etat(c)
	s.transit[j] = true
	deps.evenement:FireClient(j, "Spectateur", {nom = c.def.nom})
	task.delay(deps.Config.FONDU, function()
		if not s.transit[j] then return end
		if not j.Parent or c.fini or c.ferme or c.joueurs[j] or not galerie(c) then
			annuler(c, j)
			return
		end
		local perso = deps.vivant(j)
		if not perso then
			annuler(c, j)
			return
		end
		proteger(perso, true)
		if deps.poser(j, point(c)) and s.transit[j] and not c.ferme and not c.joueurs[j] then
			s.transit[j] = nil
			s.liste[j] = true
			j:SetAttribute("Spectateur", true)
			j:SetAttribute("DansArene", true)
		else
			proteger(perso, false)
			annuler(c, j)
		end
	end)
end

-- À chaque pas du serveur, pendant tout le combat (fin comprise)
function Spectateurs.maj(c)
	local s = c.spect
	if not s or c.ferme then return end
	local maintenant = os.clock()
	-- choix « Regarder » : on attend la réapparition (au village) pour poser le joueur sur la galerie
	for j, t in s.attente do
		if not j.Parent or c.fini or c.joueurs[j] or maintenant - t > deps.Config.CHOIX_MORT + 15 then
			s.attente[j] = nil
			if j.Parent and not c.joueurs[j] then deps.evenement:FireClient(j, "SpectateurAnnule", {}) end
		elseif deps.vivant(j) and j:GetAttribute("DansArene") ~= true then
			s.attente[j] = nil
			installer(c, j)
		end
	end
	-- spectateurs : protégés, gardés sur la galerie
	local y, ri, re = galerie(c)
	for j in s.liste do
		if not j.Parent then
			s.liste[j] = nil
			continue
		end
		local perso, racine = deps.vivant(j)
		if not perso then -- réinitialisé : il réapparaît au village
			sortir(c, j)
			j:SetAttribute("DansArene", nil)
			continue
		end
		proteger(perso, true)
		if not y then continue end
		local p = racine.Position
		local d = plat(p - c.centre).Magnitude
		local dy = p.Y - y
		if d > re + 300 or math.abs(dy) > 400 then -- emmené ailleurs par un autre système
			sortir(c, j)
			j:SetAttribute("DansArene", nil)
		elseif (dy < -5 or dy > 30 or d < ri - 2.5 or d > re + 2.5) and maintenant - (s.repos[j] or 0) > DELAI_REPOS then
			s.repos[j] = maintenant
			task.spawn(deps.poser, j, point(c))
		end
	end
end

return Spectateurs
