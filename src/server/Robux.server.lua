--!strict
-- Achats Robux · SCRIPT SERVEUR (refonte de l'économie, phase 4 ; catalogue : Partage › OffresRobux ; client : BoutiqueRobux.client.lua)
-- * Passes (à vie) : vérifiés à la connexion et après un achat → attributs joueur « Pass<cle> » = true, lus par les effets :
--   VIP (Marchand.server/client +20 %, Carnet.lua XP +25 %), GrandSac (Donnees.capaciteSac ×1,5),
--   VenteDistance (Marchand.server « toutVendre » de partout). (OutilsRenforces retiré le 08/12 : plus d'usure.)
-- * Produits : MarketplaceService.ProcessReceipt. Un achat est noté dans profil.recus (PurchaseId) AVANT d'être confirmé et
--   la sauvegarde est forcée : jamais donné deux fois, jamais perdu (Roblox redemande tant que ce n'est pas confirmé).
-- * Passe acheté hors du jeu (page du jeu sur le site) : revérifié à l'ouverture de la boutique (au plus toutes les 30 s).
--   Chaque passe compte une fois pour les mécènes (fait « mecene<cle> »), sauf pour l'équipe du jeu.
-- * Seconde chance : Grottes.server.lua signale le butin perdu à la mort (ServerStorage.ButinPerdu) ; on propose de le
--   racheter pendant OffresRobux.DELAI_SECONDE_CHANCE secondes, seulement si la réapparition n'a pas été proposée
--   (une seule offre payante par mort).
-- * Offres collectives (05/12, genres serveur / pluie / groupe / cor) : Collectif.lua ; chaque achat compte pour les
--   mécènes (Mecenes.lua : cumul du joueur et classements affichés dans la boutique).
-- * Panoplies (07/12, Partage › Panoplies) : produits de genre panoplie (pack ou pièce), pièces permanentes marquées
--   « pn<cle><type> » dans les faits et redonnées à la connexion si absentes du coffre. Codes (table CODES ci-dessous) :
--   une panoplie complète offerte, une fois par compte, 6 essais par minute.
-- Remotes : « RobuxAction » (RemoteFunction) {action = "etat"} → catalogue et état ; {action = "acheter", cle} → ouvre l'achat ;
--   {action = "panoplie", cle, type?} → achat d'un pack (type absent) ou d'une pièce ; {action = "code", code} → code cadeau ;
--   « RobuxMaj » (RemoteEvent, serveur → client) : {genre = "achat", message} | {genre = "butin", n, fin} | {genre = "etat"}.
-- Tests (Studio seulement, sans payer) : game.ServerStorage.RobuxAPI:Invoke("pass", joueur, "VIP")
--   ou :Invoke("produit", joueur, "PiecesM") simulent l'achat ; "butin" simule une mort en grotte (10 Charbon perdus).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Offres = require(Partage:WaitForChild("OffresRobux"))
local Pioches = require(Partage:WaitForChild("Pioches"))
local Donnees = require(script.Parent:WaitForChild("Donnees"))
local Boosts = require(script.Parent:WaitForChild("Boosts"))
local Carnet = require(script.Parent:WaitForChild("Carnet"))
local Collectif = require(script.Parent:WaitForChild("Collectif")) -- offres pour tout le serveur ou le groupe (05/12)
local Mecenes = require(script.Parent:WaitForChild("Mecenes")) -- cumul des Robux dépensés, classements (05/12)
local Panoplies = require(Partage:WaitForChild("Panoplies")) -- tenues Robux (07/12)
local Runes = require(Partage:WaitForChild("Runes")) -- rune Divine et tours gratuits chez Balthazar (16/12)
local choixRune: {[Player]: string} = {} -- pouvoir de la rune Divine choisi avant d'ouvrir l'achat

-- ===== Codes (07/12) =====
-- Code (en majuscules, espaces ignorés) → panoplie complète offerte, une seule fois par compte (fait « code<CODE> »).
-- Gardés ici, côté serveur : le client ne les voit jamais.
local CODES: {[string]: string} = {
	MIRA = "Assassin",
	OWEN = "Lion",
	NOAH = "Samourai",
}
-- 08/12 : codes qui donnent des pièces (une seule fois par compte, même fait « code<CODE> »)
local CODES_PIECES: {[string]: number} = {
	ELIOTT = 2000000,
}

local action = Instance.new("RemoteFunction")
action.Name = "RobuxAction"
action.Parent = ReplicatedStorage
local evMaj = Instance.new("RemoteEvent")
evMaj.Name = "RobuxMaj"
evMaj.Parent = ReplicatedStorage
local butinPerdu = Instance.new("BindableEvent")
butinPerdu.Name = "ButinPerdu"
butinPerdu.Parent = ServerStorage

-- butin en attente de seconde chance : joueur → {minerais, n, fin}
local enAttente: {[Player]: {minerais: {[string]: number}, n: number, fin: number}} = {}

local function equipee(joueur: Player): string?
	local e = joueur:GetAttribute("Pioche")
	return if type(e) == "string" then e else nil
end

local function pieces(joueur: Player): IntValue?
	local stats = joueur:FindFirstChild("leaderstats")
	local v = stats and stats:FindFirstChild("Pièces")
	return if v and v:IsA("IntValue") then v else nil
end

-- Statistiques (Mesures.server : flux de pièces « IAP », entonnoirs « Offre <cle> »)
local function mesurer(genre: string, joueur: Player, valeur: any)
	local m = ServerStorage:FindFirstChild("Mesure")
	if m and m:IsA("BindableEvent") then m:Fire(genre, joueur, valeur) end
end

-- ===== Passes =====
local function donnerPass(joueur: Player, cle: string)
	if joueur:GetAttribute("Pass" .. cle) == true then return end
	joueur:SetAttribute("Pass" .. cle, true)
	if cle == "GrandSac" then
		Donnees.publierSac(joueur)
	end
	evMaj:FireClient(joueur, {genre = "etat"})
end

-- Mécènes : chaque passe compte une seule fois, où qu'il ait été acheté (fenêtre du jeu ou page du jeu sur le site) ;
-- fait du profil « mecene<cle> » = 1 une fois compté
local function equipeDuJeu(joueur: Player): boolean -- propriétaire et admins de la communauté : passes reçus sans payer
	if game.CreatorType == Enum.CreatorType.User then return joueur.UserId == game.CreatorId end
	local ok, rang = pcall(joueur.GetRankInGroup, joueur, game.CreatorId)
	return ok and rang >= 254
end

local function compterPass(joueur: Player, pass: Offres.Pass)
	local cle = "mecene" .. pass.cle
	if not Donnees.attendre(joueur) or Donnees.fait(joueur, cle) or equipeDuJeu(joueur) then return end
	Donnees.noterFait(joueur, cle, 1)
	Mecenes.ajouter(joueur, pass.prix)
end

local function verifierPasses(joueur: Player)
	for _, pass in Offres.PASSES do
		if pass.id > 0 then
			local ok, possede = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, joueur.UserId, pass.id)
			if ok and possede and joueur.Parent then
				donnerPass(joueur, pass.cle)
				compterPass(joueur, pass)
			end
		end
	end
end

-- Passe acheté hors du jeu pendant qu'on joue : revérifié à l'ouverture de la boutique, au plus une fois par 30 s
local derniereVerif: {[Player]: number} = {}
local function reverifierPasses(joueur: Player)
	local t = os.clock()
	if t - (derniereVerif[joueur] or -math.huge) < 30 then return end
	derniereVerif[joueur] = t
	for _, pass in Offres.PASSES do
		if pass.id > 0 and joueur:GetAttribute("Pass" .. pass.cle) ~= true then
			task.spawn(verifierPasses, joueur) -- au moins un passe manque : on interroge Roblox (sans bloquer la boutique)
			return
		end
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur: Player, id: number, achete: boolean)
	local pass = Offres.passParId(id)
	if achete and pass then
		donnerPass(joueur, pass.cle)
		task.spawn(compterPass, joueur, pass)
		mesurer("offre", joueur, {cle = pass.cle, etape = "achetee"})
		evMaj:FireClient(joueur, {genre = "achat", cle = pass.cle, message = pass.nom .. " débloqué, merci !"})
	end
end)

-- ===== Produits =====
-- Pièces données par un achat (ou une compensation) : `minutes` de gains au palier du joueur ; nil si impossible
local MINUTES_COMPENSATION = 15
local function donnerPieces(joueur: Player, p: Donnees.Profil, minutes: number, def: Offres.Produit): number?
	local v = pieces(joueur)
	if not v then return nil end
	local n = Pioches.gainsMinutes(p.pioches, equipee(joueur), minutes)
	v.Value += n
	mesurer("piecesRobux", joueur, {n = n, objet = "Robux " .. def.cle})
	return n
end

-- ===== Panoplies (07/12) =====
-- Marque la pièce comme possédée (définitif) puis la range dans le coffre si elle n'y est pas déjà.
-- Renvoie false seulement si le coffre est plein (la pièce reste acquise : redonnée dès qu'il y a de la place).
local function donnerPiece(joueur: Player, p: Donnees.Profil, pano: Panoplies.Panoplie, piece: Panoplies.Piece): boolean
	local cle = Panoplies.cleFait(pano.cle, piece.type)
	if not p.faits[cle] then
		p.faits[cle] = os.time()
	end
	for _, o in p.objets do
		if o.modele == piece.modele then return true end
	end
	if #p.objets >= Donnees.MAX_OBJETS then return false end
	table.insert(p.objets, {id = tostring(p.prochainId), type = piece.type, modele = piece.modele, rang = nil, nom = piece.nom,
		couleur = pano.couleur:ToHex(), stat = if piece.type == "Epee" then "Dégâts" else "Défense", valeur = piece.valeur,
		composition = {}})
	p.prochainId += 1
	return true
end

-- Donne une pièce (ou tout le pack si piece = nil) ; renvoie le message affiché
local function donnerPanoplie(joueur: Player, pano: Panoplies.Panoplie, piece: Panoplies.Piece?): string?
	local p = Donnees.profil(joueur)
	if not p then return nil end
	local plein = false
	for _, pc in pano.pieces do
		if piece == nil or pc == piece then
			if not donnerPiece(joueur, p, pano, pc) then plein = true end
		end
	end
	Donnees.notifier(joueur)
	local nom = if piece then piece.nom else pano.nom
	if plein then
		return nom .. " acquis ! Coffre plein : libère de la place, il arrivera à ta prochaine connexion."
	end
	return nom .. " débloqué ! Équipe-le depuis ton sac."
end

-- À la connexion : pièces possédées absentes du coffre (coffre plein au moment de l'achat) → redonnées
local function restaurerPanoplies(joueur: Player)
	if not Donnees.attendre(joueur) then return end
	local p = Donnees.profil(joueur)
	if not p then return end
	local change = false
	for _, pano in Panoplies.LISTE do
		for _, pc in pano.pieces do
			if p.faits[Panoplies.cleFait(pano.cle, pc.type)] then
				local present = false
				for _, o in p.objets do
					if o.modele == pc.modele then present = true break end
				end
				if not present and donnerPiece(joueur, p, pano, pc) then change = true end
			end
		end
	end
	if change then Donnees.notifier(joueur) end
end

local function possedees(p: Donnees.Profil?): {[string]: {[string]: boolean}}
	local res = {}
	for _, pano in Panoplies.LISTE do
		local t = {}
		for _, pc in pano.pieces do
			t[pc.type] = p ~= nil and p.faits[Panoplies.cleFait(pano.cle, pc.type)] ~= nil
		end
		res[pano.cle] = t
	end
	return res
end

local function toutPossede(p: Donnees.Profil?, pano: Panoplies.Panoplie, piece: Panoplies.Piece?): boolean
	if not p then return false end
	for _, pc in pano.pieces do
		if (piece == nil or pc == piece) and not p.faits[Panoplies.cleFait(pano.cle, pc.type)] then return false end
	end
	return true
end

-- Code saisi : vrai + message, ou faux + raison
local tentativesCode: {[Player]: {n: number, t: number}} = {}
local function utiliserCode(joueur: Player, brut: any): (boolean, string)
	if type(brut) ~= "string" or #brut > 40 then return false, "Code invalide" end
	local t = os.clock()
	local essai = tentativesCode[joueur]
	if not essai or t - essai.t > 60 then
		essai = {n = 0, t = t}
		tentativesCode[joueur] = essai
	end
	essai.n += 1
	if essai.n > 6 then return false, "Trop d'essais, réessaie dans une minute" end
	local code = string.upper((string.gsub(brut, "%s", "")))
	-- 21/12 : « TOURNAGE » active / coupe le mode tournage (Tournage.server.lua), seulement pour l'équipe du jeu (ou en
	-- Studio). Pour les autres joueurs, le code n'existe pas.
	if code == "TOURNAGE" and (equipeDuJeu(joueur) or RunService:IsStudio()) then
		local actif = joueur:GetAttribute("ModeTournage") ~= true
		joueur:SetAttribute("ModeTournage", actif)
		print(string.format("[Tournage] %s %s le mode tournage", joueur.Name, if actif then "active" else "coupe"))
		return true, if actif then "Mode tournage activé (touche M pour le panneau)" else "Mode tournage coupé"
	end
	local montant = CODES_PIECES[code]
	if montant then
		local p = Donnees.profil(joueur)
		local v = pieces(joueur)
		if not p or not v then return false, "Patiente un instant…" end
		local fait = "code" .. code
		if p.faits[fait] then return false, "Tu as déjà utilisé ce code" end
		p.faits[fait] = os.time()
		v.Value += montant
		mesurer("piecesRobux", joueur, {n = montant, objet = "Code " .. code})
		print(string.format("[Robux] %s utilise le code %s → %d pièces", joueur.Name, code, montant))
		task.spawn(Donnees.sauvegarderMaintenant, joueur)
		return true, string.format("+%s pièces !", tostring(montant))
	end
	local cle = CODES[code]
	local pano = cle and Panoplies.get(cle)
	if not pano then return false, "Ce code n'existe pas" end
	local p = Donnees.profil(joueur)
	if not p then return false, "Patiente un instant…" end
	local fait = "code" .. code
	if p.faits[fait] then return false, "Tu as déjà utilisé ce code" end
	p.faits[fait] = os.time()
	local message = donnerPanoplie(joueur, pano, nil) or (pano.nom .. " débloqué !")
	print(string.format("[Robux] %s utilise le code %s → %s", joueur.Name, code, pano.cle))
	task.spawn(Donnees.sauvegarderMaintenant, joueur)
	return true, message
end

-- Donne le contenu d'un produit ; renvoie le message affiché au joueur, ou nil si impossible maintenant
local function accorder(joueur: Player, def: Offres.Produit): string?
	local p = Donnees.profil(joueur)
	if not p then return nil end
	if def.genre == "boost" then
		Boosts.ajouter(joueur, "vente", def.s or 1800)
		return string.format("Vente ×2 pendant %d min !", (def.s or 1800) // 60)
	elseif def.genre == "pieces" then
		local n = donnerPieces(joueur, p, def.min or 30, def)
		if not n then return nil end
		return string.format("+%s pièces !", tostring(n))
	elseif def.genre == "carnet" then
		Carnet.activerPremium(joueur)
		Carnet.envoyer(joueur)
		return "Voie dorée du Passe du Mineur débloquée pour cette saison !"
	elseif def.genre == "butin" then
		local b = enAttente[joueur]
		enAttente[joueur] = nil
		if b then
			for id, q in b.minerais do
				Donnees.ajouterMinerai(joueur, id, q, true)
			end
			return string.format("Seconde chance : %d minerais récupérés !", b.n)
		end
		-- délai dépassé entre l'achat et son traitement : on compense en pièces plutôt que de perdre l'achat
		local n = donnerPieces(joueur, p, MINUTES_COMPENSATION, def)
		if not n then return nil end
		return string.format("Seconde chance : +%d pièces", n)
	elseif def.genre == "reapparition" then
		-- Grottes.server : nouveau personnage posé dans la grotte, expédition et butin gardés
		local f = ServerStorage:FindFirstChild("ReanimerGrotte")
		if f and f:IsA("BindableFunction") and f:Invoke(joueur) == true then
			return "Te revoilà dans la grotte !"
		end
		-- trop tard (déjà revenu au village, grotte fermée) : on compense en pièces plutôt que de perdre l'achat
		local n = donnerPieces(joueur, p, MINUTES_COMPENSATION, def)
		if not n then return nil end
		return string.format("Trop tard pour réapparaître : +%d pièces", n)
	elseif def.genre == "rune" then
		local pouvoir = choixRune[joueur] or "Force"
		local cle = Runes.cle(pouvoir, #Runes.RARETES)
		p.runes.reserve[cle] = math.min((p.runes.reserve[cle] or 0) + 1, Runes.MAX)
		return string.format("%s Divine ajoutée à ton sac !", Runes.NOMS[pouvoir] or "Rune")
	elseif def.genre == "tours" and def.palier and Runes.TIRAGES[def.palier] then
		p.runes.tours[def.palier] = math.min((p.runes.tours[def.palier] or 0) + (def.n or 1), 1e6)
		return string.format("+%d tour(s) gratuit(s) chez Balthazar (tirage %s) !", def.n or 1, Runes.TIRAGES[def.palier].nom)
	elseif Collectif.gere(def.genre) then
		local message = Collectif.accorder(joueur, def)
		if message then return message end
		-- devenu impossible entre l'ouverture de l'achat et le reçu (expédition finie, combat terminé) : compensation
		local n = donnerPieces(joueur, p, MINUTES_COMPENSATION, def)
		if not n then return nil end
		return string.format("Trop tard pour %s : +%d pièces", def.nom, n)
	end
	return nil
end

MarketplaceService.ProcessReceipt = function(info: any)
	local joueur = Players:GetPlayerByUserId(info.PlayerId)
	local def: any = Offres.produitParId(info.ProductId)
	local pano, piece = Panoplies.parId(info.ProductId) -- tenue Robux (07/12) : pack (piece = nil) ou pièce
	if pano and not def then
		def = {cle = "Panoplie" .. pano.cle .. (if piece then piece.type else ""), prix = if piece then piece.prix else pano.prix}
	end
	if not joueur or not def then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local p = Donnees.profil(joueur)
	if not p or not joueur:GetAttribute("DonneesChargees") then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local recu = tostring(info.PurchaseId)
	if table.find(p.recus, recu) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- déjà donné (sauvegarde précédente ratée)
	end
	local message = if pano then donnerPanoplie(joueur, pano, piece) else accorder(joueur, def)
	if not message then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(p.recus, recu)
	while #p.recus > 50 do
		table.remove(p.recus, 1)
	end
	Mecenes.ajouter(joueur, tonumber(info.CurrencySpent) or def.prix)
	mesurer("offre", joueur, {cle = def.cle, etape = "achetee"})
	Donnees.notifier(joueur)
	evMaj:FireClient(joueur, {genre = "achat", cle = def.cle, message = message})
	print(string.format("[Robux] %s achète %s (%s)", joueur.Name, def.cle, recu))
	if not Donnees.sauvegarderMaintenant(joueur) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- le reçu est noté : rien ne sera donné en double
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- ===== Seconde chance =====
butinPerdu.Event:Connect(function(joueur: Player, minerais: {[string]: number}, n: number)
	if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") or type(minerais) ~= "table" then return end
	local fin = os.time() + Offres.DELAI_SECONDE_CHANCE
	enAttente[joueur] = {minerais = minerais, n = n, fin = fin}
	mesurer("offre", joueur, {cle = "SecondeChance", etape = "proposee"})
	evMaj:FireClient(joueur, {genre = "butin", n = n, fin = fin, maintenant = os.time()})
	task.delay(Offres.DELAI_SECONDE_CHANCE + 15, function() -- marge pour un achat en cours de traitement
		local b = enAttente[joueur]
		if b and b.fin == fin then enAttente[joueur] = nil end
	end)
end)

-- ===== Remote =====
local function etat(joueur: Player): {[string]: any}
	local p = Donnees.profil(joueur)
	local passes = {}
	for _, pass in Offres.PASSES do
		passes[pass.cle] = joueur:GetAttribute("Pass" .. pass.cle) == true
	end
	local montants = {}
	if p then
		for _, def in Offres.PRODUITS do
			if def.genre == "pieces" then
				montants[def.cle] = Pioches.gainsMinutes(p.pioches, equipee(joueur), def.min or 30)
			end
		end
	end
	return {passes = passes, montants = montants, carnetDore = p ~= nil and p.carnet.premium == true,
		tours = if p then table.clone(p.runes.tours) else nil, restreint = joueur:GetAttribute("TiragesRestreints") ~= false,
		mecenes = Mecenes.classements(), mesRobux = p and p.faits.robux or 0, panoplies = possedees(p)}
end

local derniere: {[Player]: number} = {}
action.OnServerInvoke = function(joueur: Player, demande: any)
	local t = os.clock()
	if t - (derniere[joueur] or 0) < 0.4 then return {ok = false, message = "Doucement !"} end
	derniere[joueur] = t
	if type(demande) ~= "table" or not joueur:GetAttribute("DonneesChargees") then
		return {ok = false, message = "Patiente un instant…"}
	end
	if demande.action == "etat" then
		reverifierPasses(joueur)
		return {ok = true, etat = etat(joueur)}
	elseif demande.action == "code" then
		local ok, message = utiliserCode(joueur, demande.code)
		if ok then
			mesurer("offre", joueur, {cle = "Code", etape = "utilise"})
		end
		return {ok = ok, message = message, etat = if ok then etat(joueur) else nil}
	elseif demande.action == "panoplie" and type(demande.cle) == "string" then
		-- pack complet (type = nil) ou une pièce (type = "Casque"…)
		local pano = Panoplies.get(demande.cle)
		if not pano then return {ok = false, message = "Requête invalide"} end
		local piece = if type(demande.type) == "string" then Panoplies.piece(pano, demande.type) else nil
		if demande.type ~= nil and not piece then return {ok = false, message = "Requête invalide"} end
		if toutPossede(Donnees.profil(joueur), pano, piece) then return {ok = false, message = "Tu l'as déjà !"} end
		local id = if piece then piece.id else pano.id
		if id == 0 then return {ok = false, message = "Bientôt disponible !"} end
		MarketplaceService:PromptProductPurchase(joueur, id)
		mesurer("offre", joueur, {cle = "Panoplie" .. pano.cle .. (if piece then piece.type else ""), etape = "fenetre"})
		return {ok = true}
	elseif demande.action == "acheter" and type(demande.cle) == "string" then
		local pass = Offres.pass(demande.cle)
		if pass then
			if joueur:GetAttribute("Pass" .. pass.cle) == true then return {ok = false, message = "Tu l'as déjà !"} end
			if pass.id == 0 then return {ok = false, message = "Bientôt disponible !"} end
			MarketplaceService:PromptGamePassPurchase(joueur, pass.id)
			mesurer("offre", joueur, {cle = pass.cle, etape = "fenetre"})
			return {ok = true}
		end
		local def = Offres.produit(demande.cle)
		if def then
			if def.genre == "carnet" then
				local p = Donnees.profil(joueur)
				if p and p.carnet.premium then return {ok = false, message = "Ta voie dorée est déjà active cette saison"} end
			elseif def.genre == "butin" then
				local b = enAttente[joueur]
				if not b or os.time() > b.fin then return {ok = false, message = "Trop tard, le butin est perdu"} end
			elseif Collectif.gere(def.genre) then
				local possible, message = Collectif.verifier(joueur, def)
				if not possible then return {ok = false, message = message} end
			elseif def.genre == "rune" then
				local pouvoir = demande.pouvoir
				if type(pouvoir) ~= "string" or not Runes.pouvoir(pouvoir) then return {ok = false, message = "Choisis d'abord le pouvoir de ta rune"} end
				choixRune[joueur] = pouvoir
			elseif def.genre == "tours" then
				if joueur:GetAttribute("TiragesRestreints") ~= false then
					return {ok = false, message = "Les tirages au hasard ne sont pas disponibles dans ton pays."}
				end
			elseif def.genre == "reapparition" then
				local offre = joueur:GetAttribute("OffreReapparition")
				if type(offre) ~= "number" or os.time() > offre then return {ok = false, message = "Trop tard pour réapparaître"} end
				if def.id ~= 0 and not joueur:GetAttribute("OffreProlongee") then
					-- le temps de payer dans la fenêtre Roblox : l'offre est prolongée une fois
					joueur:SetAttribute("OffreProlongee", true)
					joueur:SetAttribute("OffreReapparition", offre + Offres.PROLONGATION_REAPPARITION)
				end
			end
			if def.id == 0 then return {ok = false, message = "Bientôt disponible !"} end
			MarketplaceService:PromptProductPurchase(joueur, def.id)
			mesurer("offre", joueur, {cle = def.cle, etape = "fenetre"})
			return {ok = true}
		end
	end
	return {ok = false, message = "Requête invalide"}
end

-- ===== Joueurs =====
Players.PlayerAdded:Connect(function(joueur)
	task.spawn(verifierPasses, joueur)
	task.spawn(restaurerPanoplies, joueur)
end)
for _, j in Players:GetPlayers() do
	task.spawn(verifierPasses, j)
	task.spawn(restaurerPanoplies, j)
end
Players.PlayerRemoving:Connect(function(j)
	tentativesCode[j] = nil
	enAttente[j] = nil
	choixRune[j] = nil
	derniere[j] = nil
	derniereVerif[j] = nil
end)

-- ===== Tests Studio =====
if RunService:IsStudio() then
	local api = Instance.new("BindableFunction")
	api.Name = "RobuxAPI"
	api.OnInvoke = function(commande: string, joueur: Player, cle: any)
		if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") then return "joueur ?" end
		if commande == "pass" and type(cle) == "string" and Offres.pass(cle) then
			donnerPass(joueur, cle)
			return "passe " .. cle .. " donné"
		elseif commande == "produit" and type(cle) == "string" and Offres.produit(cle) then
			local def = Offres.produit(cle) :: Offres.Produit
			if def.genre == "rune" then choixRune[joueur] = choixRune[joueur] or "Chance" end
			if Collectif.gere(def.genre) then
				local possible, refus = Collectif.verifier(joueur, def)
				if not possible then return "refusé : " .. tostring(refus) end
			end
			local message = accorder(joueur, def)
			if message then
				evMaj:FireClient(joueur, {genre = "achat", cle = def.cle, message = message})
				Mecenes.ajouter(joueur, def.prix) -- classement des mécènes en mémoire (Studio)
			end
			return tostring(message)
		elseif commande == "panoplie" and type(cle) == "string" and Panoplies.get(cle) then
			local message = donnerPanoplie(joueur, Panoplies.get(cle) :: Panoplies.Panoplie, nil)
			evMaj:FireClient(joueur, {genre = "achat", cle = "Panoplie" .. cle, message = message})
			return tostring(message)
		elseif commande == "butin" then
			Donnees.ajouterMinerai(joueur, "Charbon", -10)
			butinPerdu:Fire(joueur, {Charbon = 10}, 10)
			return "10 Charbon perdus, seconde chance proposée"
		end
		return "commandes : pass <cle>, produit <cle>, panoplie <cle>, butin"
	end
	api.Parent = ServerStorage
end
