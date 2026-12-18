--!strict
-- Carnet saisonnier · MODULE SERVEUR (refonte de l'économie, phase 3b)
-- Règles et barèmes : Partage › CarnetSaison. Événements de jeu et remotes : CarnetJeu.server.lua.
-- profil.carnet = {saison, xp, libre, dore, premium} : `libre` et `dore` = dernier niveau récupéré sur chaque voie
-- (on récupère dans l'ordre, « Tout récupérer » prend tout ce qui est débloqué). Nouvelle saison : tout repart de zéro,
-- voie dorée comprise.
-- Attributs joueur publiés : « CarnetNiveau », « CarnetXP » (dans le niveau), « CarnetBesoin » (XP du niveau suivant,
-- 0 au maximum), « CarnetAReclamer » (récompenses débloquées non récupérées), lus par Carnet.client.lua.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local CarnetSaison = require(Partage:WaitForChild("CarnetSaison"))
local Offres = require(Partage:WaitForChild("OffresRobux")) -- bonus d'XP du passe VIP
local Pioches = require(Partage:WaitForChild("Pioches"))
local Forge = require(Partage:WaitForChild("Forge"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Boosts = require(script.Parent:WaitForChild("Boosts"))
local UsureOutils = require(script.Parent:WaitForChild("UsureOutils"))

local Carnet = {}

local evMaj = Instance.new("RemoteEvent")
evMaj.Name = "CarnetMaj" -- serveur → client : état complet (ouverture, récupération) ou {monte = niveau} au passage de niveau
evMaj.Parent = ReplicatedStorage

type Rec = {genre: string, min: number?, part: number?, s: number?, id: string?}

-- Carnet du joueur, remis à zéro si la saison a changé
local function carnet(joueur: Player): any
	local p = Donnees.profil(joueur)
	if not p then return nil, nil end
	local numero = CarnetSaison.saison()
	if p.carnet.saison ~= numero then
		p.carnet = {saison = numero, xp = 0, libre = 0, dore = 0, premium = false}
	end
	return p.carnet, p
end

local function equipee(joueur: Player): string?
	local e = joueur:GetAttribute("Pioche")
	return if type(e) == "string" then e else nil
end

-- Prochaine pioche non possédée qui demande des minerais
local function prochainePioche(p: any): any
	for _, def in Pioches.LISTE do
		if not p.pioches[def.id] and def.materiaux then
			return def
		end
	end
	return nil
end

-- Contenu concret d'une récompense pour ce joueur : {texte, icone, pieces?, minerais?, boost?, pioche?}
local function concret(joueur: Player, p: any, r: Rec): {[string]: any}
	if r.genre == "pioche" then
		-- seulement une pioche exclusive (jamais une pioche de la boutique) ; déjà possédée : les pièces du palier
		local def = Pioches.get(r.id)
		if def and def.exclusive and not p.pioches[def.id] then
			return {texte = def.nom, icone = "pioche", pioche = def.id}
		end
		r = {genre = "pieces", min = r.min or 10}
	end
	if r.genre == "minerais" then
		local def = prochainePioche(p)
		if def then
			local mats, morceaux = {}, {}
			for id, n in def.materiaux do
				local q = math.max(1, math.ceil(n * (r.part or 0.2)))
				mats[id] = q
				local m = Forge.MINERAIS[id]
				table.insert(morceaux, string.format("%d %s", q, if m then m.nom else id))
			end
			table.sort(morceaux)
			return {texte = table.concat(morceaux, " + "), icone = "minerais", minerais = mats, pour = def.nom or def.id}
		end
		r = {genre = "pieces", min = r.min or 10} -- repli : autant de pièces qu'un palier de pièces du même niveau
	end
	if r.genre == "pieces" then
		local n = Pioches.gainsMinutes(p.pioches, equipee(joueur), r.min or 10)
		return {texte = string.format("%d pièces", n), icone = "pieces", pieces = n}
	elseif r.genre == "boost" then
		local s = r.s or 600
		return {texte = string.format("Vente ×2 · %d min", s // 60), icone = "boost", boost = s}
	end
	return {texte = "Vente ×2 · 15 min", icone = "boost", boost = 15 * 60} -- ancienne réparation (08/12 : plus d'usure)
end

function Carnet.publier(joueur: Player)
	local c = carnet(joueur)
	if not c then return end
	local n, dans, besoin = CarnetSaison.niveau(c.xp)
	local attente = math.max(0, n - c.libre) + (if c.premium then math.max(0, n - c.dore) else 0)
	joueur:SetAttribute("CarnetNiveau", n)
	joueur:SetAttribute("CarnetXP", dans)
	joueur:SetAttribute("CarnetBesoin", besoin)
	joueur:SetAttribute("CarnetAReclamer", attente)
end

-- État complet pour l'écran du carnet
function Carnet.etat(joueur: Player): {[string]: any}?
	local c, p = carnet(joueur)
	if not c then return nil end
	local numero, nom, fin = CarnetSaison.saison()
	local n, dans, besoin = CarnetSaison.niveau(c.xp)
	local paliers = {}
	for i = 1, CarnetSaison.NIVEAUX do
		paliers[i] = {libre = concret(joueur, p, CarnetSaison.LIBRE[i]), dore = concret(joueur, p, CarnetSaison.DORE[i])}
		paliers[i].libre.minerais, paliers[i].dore.minerais = nil, nil -- le client n'a besoin que du texte
	end
	return {saison = numero, nom = nom, fin = fin, maintenant = os.time(), xp = c.xp, niveau = n, dans = dans, besoin = besoin,
		libre = c.libre, dore = c.dore, premium = c.premium, paliers = paliers}
end

function Carnet.envoyer(joueur: Player)
	local e = Carnet.etat(joueur)
	if e then evMaj:FireClient(joueur, e) end
end

-- XP gagnée par une action de jeu
function Carnet.gagner(joueur: Player, xp: number)
	local c = carnet(joueur)
	if not c or not joueur:GetAttribute("DonneesChargees") or xp <= 0 then return end
	if joueur:GetAttribute("PassVIP") == true then
		xp *= 1 + Offres.BONUS_XP_VIP -- passe Robux « Mineur VIP »
	end
	local avant = CarnetSaison.niveau(c.xp)
	c.xp = math.min(c.xp + math.floor(xp), CarnetSaison.xpTotal())
	local apres = CarnetSaison.niveau(c.xp)
	Carnet.publier(joueur)
	if apres > avant then
		evMaj:FireClient(joueur, {monte = apres, grand = CarnetSaison.grandPalier(apres)})
		Donnees.notifier(joueur)
	end
end

local function donner(joueur: Player, p: any, r: Rec, pieces: IntValue): string
	local k = concret(joueur, p, r)
	if k.pieces then
		pieces.Value += k.pieces
	elseif k.minerais then
		for id, q in k.minerais do
			Donnees.ajouterMinerai(joueur, id, q, true) -- hors limite du sac : une récompense n'est jamais perdue
		end
	elseif k.boost then
		Boosts.ajouter(joueur, "vente", k.boost)
	elseif k.pioche then
		p.pioches[k.pioche] = true -- même table que la boutique de Liesel (Boutique.server) : équipable depuis chez elle
		joueur:SetAttribute("Pioche", k.pioche) -- équipée tout de suite (PiocheBraise remplace l'outil, Donnees la sauvegarde)
		Donnees.publierSac(joueur)
	end
	return k.texte
end

-- Récupère toutes les récompenses débloquées (voie dorée comprise si achetée)
function Carnet.reclamer(joueur: Player): (boolean, string, number)
	local c, p = carnet(joueur)
	if not c or not joueur:GetAttribute("DonneesChargees") then return false, "Patiente un instant…", 0 end
	local stats = joueur:FindFirstChild("leaderstats")
	local pieces = stats and stats:FindFirstChild("Pièces")
	if not (pieces and pieces:IsA("IntValue")) then return false, "Patiente un instant…", 0 end
	local n = CarnetSaison.niveau(c.xp)
	local textes, nombre = {}, 0
	while c.libre < n do
		c.libre += 1
		table.insert(textes, donner(joueur, p, CarnetSaison.LIBRE[c.libre], pieces))
		nombre += 1
	end
	while c.premium and c.dore < n do
		c.dore += 1
		table.insert(textes, donner(joueur, p, CarnetSaison.DORE[c.dore], pieces))
		nombre += 1
	end
	if nombre == 0 then
		return false, "Rien à récupérer : continue à jouer pour monter de niveau !", 0
	end
	Carnet.publier(joueur)
	Donnees.notifier(joueur)
	local message = if nombre <= 3 then table.concat(textes, " · ") else string.format("%d récompenses récupérées !", nombre)
	return true, message, nombre
end

-- Voie dorée (phase 4 : achat Robux ; en Studio : commande de test)
function Carnet.activerPremium(joueur: Player): boolean
	local c = carnet(joueur)
	if not c then return false end
	c.premium = true
	Carnet.publier(joueur)
	Donnees.notifier(joueur)
	return true
end

return Carnet
