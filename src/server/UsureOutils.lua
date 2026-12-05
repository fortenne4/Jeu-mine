--!strict
-- Usure et amélioration des outils · MODULE SERVEUR (refonte de l'économie, phase 2b)
-- Pioches (sauf celle du Bûcheron) et épées forgées s'usent : 1 = neuve … 0 = cassée. Cassé, l'outil garde sa place mais
-- ne frappe plus qu'à MALUS_CASSE de sa force, jusqu'à réparation (Liesel pour les pioches, Brom pour les épées).
-- Améliorations +1 à +5 : +BONUS_NIVEAU de force par niveau, payées en pièces et en minerais, sans échec.
-- Depuis le 02/12, seules les PIOCHES s'améliorent ; une épée déjà améliorée garde son bonus mais n'en gagne plus.
-- Données : profil.outils[cle] = {u = usure, n = niveau}, cle = « Pioche:<id> » ou « Epee:<id objet> » (Donnees.lua).
-- Branché sur : PiocheBraise.server (attribut joueur « MultPioche » + UsureOutils.user), Epee.server (dégâts de l'épée
-- × multiplicateur, usure à chaque coup), OutilsAtelier.server (choix « Réparer » / « Améliorer » du dialogue de Liesel et Brom).
-- Attributs joueur publiés : UsurePioche / UsureEpee (0-100), NiveauPioche / NiveauEpee, MultPioche,
-- ReparationPioche / ReparationEpee (pièces, 0 = rien à réparer), AmeliorationPioche / AmeliorationEpee (texte du coût, "" = max).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Pioches = require(Partage:WaitForChild("Pioches"))
local Offres = require(Partage:WaitForChild("OffresRobux"))
local Forge = require(Partage:WaitForChild("Forge"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))

local UsureOutils = {}

UsureOutils.COUPS = {Pioche = 6000, Epee = 2500} -- coups avant qu'un outil neuf soit cassé
UsureOutils.MALUS_CASSE = 0.5
UsureOutils.BONUS_NIVEAU = 0.08
UsureOutils.NIVEAU_MAX = 5
UsureOutils.SEUIL_ALERTE = 0.2 -- avis « bientôt cassée » (attribut « AlerteUsure »)

-- Réparation d'une pioche (pièces) : ≈ 6 % de ce qu'elle rapporte pendant sa durée de vie
local REPARATION_PIOCHE = {
	Pierre = 15, Cuivre = 40, Fer = 90, Quartz = 200, Givre = 300, Volcan = 380,
	Celeste = 420, Demon = 420, Neant = 380, Legende = 340,
} :: {[string]: number}
-- Amélioration : part du prix de la pioche (niveau 1 à 5) ; les épées ne s'améliorent plus (02/12)
local FACTEUR_PIOCHE = {0.15, 0.3, 0.5, 0.8, 1.2}
local PRIX_BOIS = {15, 40, 90, 200, 400} -- premières améliorations quasi immédiates

type Outil = {genre: string, cle: string, nom: string, pioche: any?, objet: any?}

-- joueur : la pioche équipée est l'attribut « Pioche » (Boutique.server) ; profil.equipee n'est recopié qu'à la sauvegarde
local function outilEquipe(p: any, genre: string, joueur: Player?): Outil?
	if genre == "Pioche" then
		local def = Pioches.get(if joueur then (joueur:GetAttribute("Pioche") or p.equipee) else p.equipee)
		if not def then return nil end
		return {genre = genre, cle = "Pioche:" .. def.id, nom = def.nom, pioche = def}
	else
		local id = p.equipement and p.equipement.Epee
		if not id then return nil end
		for _, o in p.objets do
			if o.id == id and o.type == "Epee" then
				return {genre = genre, cle = "Epee:" .. o.id, nom = o.nom, objet = o}
			end
		end
	end
	return nil
end

local function etat(p: any, cle: string): {u: number, n: number}
	local e = p.outils[cle]
	if not e then
		e = {u = 1, n = 0}
		p.outils[cle] = e
	end
	return e
end

-- La pioche du Bûcheron et l'épée de base ne s'usent pas
local function sUse(o: Outil): boolean
	return not (o.pioche and o.pioche.id == Pioches.DEPART)
end

function UsureOutils.multiplicateur(p: any, genre: string, joueur: Player?): number
	local o = p and outilEquipe(p, genre, joueur)
	if not o then return 1 end
	local e = p.outils[o.cle]
	if not e then return 1 end
	local m = 1 + UsureOutils.BONUS_NIVEAU * e.n
	if sUse(o) and e.u <= 0 then
		m *= UsureOutils.MALUS_CASSE
	end
	return m
end

local function coutReparation(o: Outil, e: {u: number, n: number}): number
	if not sUse(o) or e.u >= 1 then return 0 end
	local plein = if o.pioche then (REPARATION_PIOCHE[o.pioche.id] or 0) else math.max(20, o.objet.valeur)
	return math.max(1, math.ceil(plein * (1 - e.u)))
end

-- coût de l'amélioration suivante : pièces, {[minerai]: quantité} ; nil si déjà au maximum
local function coutAmelioration(o: Outil, e: {u: number, n: number}): (number?, {[string]: number}?)
	local n = e.n + 1
	if n > UsureOutils.NIVEAU_MAX then return nil, nil end
	local mats: {[string]: number} = {}
	if o.pioche then
		local def = o.pioche
		local pieces = if def.prix > 0 then math.floor(def.prix * FACTEUR_PIOCHE[n] / 10 + 0.5) * 10 else PRIX_BOIS[n]
		for id, q in def.materiaux or {} do
			mats[id] = math.ceil(q * n * 0.5)
		end
		return pieces, mats
	end
	-- épée : plus d'amélioration depuis le 02/12 (AmeliorationEpee publié vide)
	return nil, nil
end

local function texteCout(pieces: number, mats: {[string]: number}): string
	local morceaux = {string.format("%d pièces", pieces)}
	local ids = {}
	for id in mats do table.insert(ids, id) end
	table.sort(ids)
	for _, id in ids do
		local m = Forge.MINERAIS[id]
		table.insert(morceaux, string.format("%d %s", mats[id], if m then m.nom else id))
	end
	return table.concat(morceaux, " + ")
end

function UsureOutils.publier(joueur: Player)
	local p = Donnees.profil(joueur)
	if not p then return end
	for _, genre in {"Pioche", "Epee"} do
		local o = outilEquipe(p, genre, joueur)
		if o then
			local e = etat(p, o.cle)
			joueur:SetAttribute("Usure" .. genre, if sUse(o) then math.floor(e.u * 100 + 0.5) else 100)
			joueur:SetAttribute("Niveau" .. genre, e.n)
			joueur:SetAttribute("Reparation" .. genre, coutReparation(o, e))
			local pieces, mats = coutAmelioration(o, e)
			joueur:SetAttribute("Amelioration" .. genre, if pieces and mats then texteCout(pieces, mats) else "")
		else
			for _, a in {"Usure", "Niveau", "Reparation", "Amelioration"} do
				joueur:SetAttribute(a .. genre, nil)
			end
		end
	end
	joueur:SetAttribute("MultPioche", UsureOutils.multiplicateur(p, "Pioche", joueur))
end

-- Un coup donné avec l'outil équipé ; renvoie vrai si l'outil vient de casser (la force change)
function UsureOutils.user(joueur: Player, genre: string): boolean
	local p = Donnees.profil(joueur)
	local o = p and outilEquipe(p, genre, joueur)
	if not (p and o) or not sUse(o) then return false end
	local e = etat(p, o.cle)
	if e.u <= 0 then return false end
	local avant = e.u
	local facteur = if joueur:GetAttribute("PassOutilsRenforces") == true then Offres.MULT_USURE else 1 -- passe Robux « Outils renforcés »
	e.u = math.max(0, e.u - facteur / UsureOutils.COUPS[genre])
	local pct, pctAvant = math.floor(e.u * 100), math.floor(avant * 100)
	if pct ~= pctAvant then
		joueur:SetAttribute("Usure" .. genre, math.floor(e.u * 100 + 0.5))
		joueur:SetAttribute("Reparation" .. genre, coutReparation(o, e))
	end
	if avant > UsureOutils.SEUIL_ALERTE and e.u <= UsureOutils.SEUIL_ALERTE then
		joueur:SetAttribute("AlerteUsure", genre .. ":use:" .. os.clock())
	end
	if e.u <= 0 then
		joueur:SetAttribute("AlerteUsure", genre .. ":casse:" .. os.clock())
		UsureOutils.publier(joueur)
		Donnees.notifier(joueur) -- l'épée est redonnée avec ses dégâts réduits (Epee.server)
		return true
	end
	return false
end

local function bourse(joueur: Player): IntValue?
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v else nil
end

local function nomGenre(genre: string): string
	return if genre == "Pioche" then "pioche" else "épée"
end

function UsureOutils.reparer(joueur: Player, genre: string): (boolean, string)
	local p = Donnees.profil(joueur)
	if not p then return false, "Patiente un instant…" end
	local o = outilEquipe(p, genre, joueur)
	if not o then return false, "Équipe d'abord une épée forgée" end
	local e = etat(p, o.cle)
	local cout = coutReparation(o, e)
	if cout <= 0 then return false, "Ta " .. nomGenre(genre) .. " est comme neuve" end
	local v = bourse(joueur)
	if not v or v.Value < cout then return false, string.format("La réparation coûte %d pièces", cout) end
	v.Value -= cout
	e.u = 1
	UsureOutils.publier(joueur)
	Donnees.notifier(joueur)
	return true, o.nom .. " réparée !"
end

-- Remet à neuf toutes les pioches et épées du joueur, sans frais (récompense du carnet saisonnier)
function UsureOutils.reparerTout(joueur: Player): boolean
	local p = Donnees.profil(joueur)
	if not p then return false end
	for _, e in p.outils do
		e.u = 1
	end
	UsureOutils.publier(joueur)
	Donnees.notifier(joueur)
	return true
end

function UsureOutils.ameliorer(joueur: Player, genre: string): (boolean, string)
	-- 02/12 : les épées ne s'améliorent plus (les niveaux déjà acquis gardent leur bonus, voir multiplicateur)
	if genre ~= "Pioche" then return false, "Les épées ne s'améliorent plus : Brom les forge, il ne les renforce pas" end
	if true then return false, "Les pioches ne s'améliorent plus : Liesel les vend et les répare" end -- 02/12 (bonus déjà acquis gardés)
	local p = Donnees.profil(joueur)
	if not p then return false, "Patiente un instant…" end
	local o = outilEquipe(p, genre, joueur)
	if not o then return false, "Équipe d'abord une épée forgée" end
	local e = etat(p, o.cle)
	local pieces, mats = coutAmelioration(o, e)
	if not pieces or not mats then return false, o.nom .. " est déjà au maximum (+" .. UsureOutils.NIVEAU_MAX .. ")" end
	local v = bourse(joueur)
	if not v or v.Value < pieces then return false, "Il te faut " .. texteCout(pieces, mats) end
	for id, q in mats do
		if (p.minerais[id] or 0) < q then return false, "Il te faut " .. texteCout(pieces, mats) end
	end
	for id, q in mats do
		Donnees.ajouterMinerai(joueur, id, -q)
	end
	v.Value -= pieces
	e.n += 1
	e.u = 1 -- une amélioration remet l'outil à neuf
	UsureOutils.publier(joueur)
	Donnees.notifier(joueur)
	return true, string.format("%s passe à +%d !", o.nom, e.n)
end

-- Republie à chaque changement du profil (pioche ou épée changée, achat, forge…)
Donnees.surChangement(function(joueur: Player)
	UsureOutils.publier(joueur)
end)

return UsureOutils
