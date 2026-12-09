--!strict
-- Langue du joueur (ReplicatedStorage › Partage › Langue) : jeu en français ou en anglais.
--   • Langue choisie : réglage du joueur (écran Paramètres, attribut ParamLangue « fr » / « en »),
--     sinon la langue de son compte Roblox : français si elle commence par « fr », anglais sinon.
--   • Langue.t(texte) rend le texte français traduit dans la langue du joueur (inchangé en français).
--     Le script client TraductionInterface l'applique tout seul à TOUTE l'interface (PlayerGui,
--     panneaux 3D, invites E, messages système du chat) : on continue d'écrire les textes en français.
--   • Dictionnaire : Langue › Anglais (fichier GÉNÉRÉ par outils/traduction, ne pas modifier à la main).
--     Il contient les phrases exactes et des modèles à trous : « Vendu {1} minerais » traduit
--     « Vendu 12 minerais » ; les morceaux des trous (noms de minerais…) sont traduits eux aussi.
--   • Nouveau texte ajouté au jeu : relancer outils/traduction (voir README, section Langues).
-- Usage (client) :
--   local Langue = require(ReplicatedStorage.Partage.Langue)
--   Langue.actuelle() --> "fr" | "en" ; Langue.t("Bonjour") ; Langue.changer("en") ; Langue.change.Event:Connect(fn)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Langue = {}

local changeEvt = Instance.new("BindableEvent")
Langue.change = changeEvt

local LANGUES = {fr = true, en = true}

-- ================= Langue du joueur =================
local choisie: string? = nil -- réglage explicite du joueur (prioritaire)

local function langueCompte(): string
	local code = ""
	pcall(function()
		code = game:GetService("LocalizationService").RobloxLocaleId
	end)
	if code == "" then
		local j = Players.LocalPlayer
		if j then
			code = j.LocaleId
		end
	end
	return if string.lower(string.sub(code, 1, 2)) == "fr" then "fr" else "en"
end

local compte = if RunService:IsClient() then langueCompte() else "fr"

function Langue.actuelle(): string
	return choisie or compte
end

-- Change la langue chez ce joueur (l'écran Paramètres l'envoie aussi au serveur pour la sauvegarde)
function Langue.changer(code: string)
	if not LANGUES[code] or code == Langue.actuelle() and choisie ~= nil then
		return
	end
	local avant = Langue.actuelle()
	choisie = code
	if avant ~= code then
		changeEvt:Fire(code)
	end
end

if RunService:IsClient() then
	local j = Players.LocalPlayer
	local function lire()
		local v = j:GetAttribute("ParamLangue")
		if type(v) == "string" and LANGUES[v] and choisie == nil then
			Langue.changer(v)
		end
	end
	j:GetAttributeChangedSignal("ParamLangue"):Connect(lire)
	lire()
end

-- ================= Outils texte (UTF-8) =================
local MAJ_ACCENTS = {
	["à"] = "À", ["â"] = "Â", ["ä"] = "Ä", ["ç"] = "Ç", ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë",
	["î"] = "Î", ["ï"] = "Ï", ["ô"] = "Ô", ["ö"] = "Ö", ["ù"] = "Ù", ["û"] = "Û", ["ü"] = "Ü", ["ÿ"] = "Ÿ",
	["œ"] = "Œ", ["æ"] = "Æ",
}
local function majuscules(t: string): string
	local r = string.upper(t)
	for min, maj in MAJ_ACCENTS do
		r = string.gsub(r, min, maj)
	end
	return r
end

local function estLettre(cp: number): boolean
	if cp < 128 then
		local c = string.char(cp)
		return string.match(c, "[%w{}%%]") ~= nil
	end
	return cp >= 0xC0 and cp <= 0x24F -- lettres latines accentuées
end

-- sépare « ★ Texte ! » en (« ★ », « Texte », « ! ») : symboles, emoji et espaces des deux bords
local function bords(t: string): (string, string, string)
	local debut: number?, fin: number? = nil, nil
	local ok = pcall(function()
		for pos, cp in utf8.codes(t) do
			if estLettre(cp) then
				if not debut then
					debut = pos
				end
				fin = pos + #utf8.char(cp) - 1
			end
		end
	end)
	if not ok or not debut or not fin then
		return "", t, ""
	end
	return string.sub(t, 1, debut - 1), string.sub(t, debut, fin), string.sub(t, fin + 1)
end

local function rogner(t: string): string
	return (string.match(t, "^%s*(.-)%s*$") or t)
end

local function estMajuscules(t: string): boolean
	return string.find(t, "%l") == nil and string.find(t, "%u") ~= nil
end

local function echapper(t: string): string
	return (string.gsub(t, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- ================= Dictionnaire (chargé à la première traduction) =================
type Modele = {motif: string, cible: string, poids: number, maj: boolean}

local exact: {[string]: string} = {}
local exactMaj: {[string]: string} = {}
local modeles: {Modele} = {}
local pret = false

local function lettres(t: string): number
	local n = 0
	for _ in string.gmatch(t, "%a") do
		n += 1
	end
	return n
end

local function preparer()
	if pret then
		return
	end
	local ok, dico = pcall(require, script:WaitForChild("Anglais", 10) :: ModuleScript)
	-- require peut céder la main. Le premier appel qui reprend remplit le dictionnaire.
	if pret then
		return
	end
	pret = true
	if not ok or type(dico) ~= "table" then
		warn("[Langue] dictionnaire anglais introuvable :", dico)
		return
	end
	for fr, en in dico :: {[string]: string} do
		if string.find(fr, "{%d+}") then
			-- modèle à trous : partie fixe assez longue pour ne pas tout attraper
			local fixe = string.gsub(fr, "{%d+}", "")
			if lettres(fixe) >= 4 then
				for _, variante in {false, true} do
					local source = if variante then majuscules(fr) else fr
					if variante and source == fr then
						continue
					end
					local motif = "^" .. echapper(source) .. "$"
					local ordre: {number} = {}
					motif = string.gsub(motif, "{(%d+)}", function(n)
						table.insert(ordre, tonumber(n) :: number)
						return "(.-)"
					end)
					-- plus long morceau fixe : recherche simple avant le motif (rapide, écarte presque tous les modèles)
					local cle = ""
					for morceau in string.gmatch(source .. "{0}", "(.-){%d+}") do
						if #morceau > #cle then
							cle = morceau
						end
					end
					local m: any = {motif = motif, cible = if variante then majuscules(en) else en, poids = #fixe, maj = variante, ordre = ordre,
						cle = cle}
					table.insert(modeles, m)
				end
			end
		else
			exact[fr] = en
			local r = rogner(fr)
			if r ~= fr and exact[r] == nil then
				exact[r] = rogner(en)
			end
			exactMaj[majuscules(r)] = majuscules(rogner(en))
		end
	end
	table.sort(modeles, function(a, b)
		if a.poids ~= b.poids then
			return a.poids > b.poids
		end
		return not a.maj and b.maj
	end)
end

-- ================= Traduction =================
local cache: {[string]: string} = {}
local tailleCache = 0

local traduireTexte: (string, number) -> string?

local function morceauExact(t: string): string?
	local v = exact[t]
	if v then
		return v
	end
	if estMajuscules(t) then
		-- string.upper ne met pas en majuscules les lettres accentuées.
		local normalise = majuscules(t)
		return exact[normalise] or exactMaj[normalise]
	end
	return nil
end

local function parModele(t: string, profondeur: number): string?
	local majus = estMajuscules(t)
	for _, m in modeles do
		if m.maj and not majus then
			continue
		end
		local cle = (m :: any).cle :: string
		if cle ~= "" and not string.find(t, cle, 1, true) then
			continue
		end
		local captures = {string.match(t, m.motif)}
		if #captures > 0 then
			local ordre = (m :: any).ordre :: {number}
			local valeurs: {[string]: string} = {}
			for i, cap in captures do
				local num = ordre[i]
				local trad = if profondeur < 3 then traduireTexte(cap, profondeur + 1) else nil
				valeurs[tostring(num)] = trad or cap
			end
			return (string.gsub(m.cible, "{(%d+)}", function(n)
				return valeurs[n] or ""
			end))
		end
	end
	return nil
end

-- essaie la phrase entière, puis sans les symboles des bords, puis par modèle
local function essai(t: string, profondeur: number): string?
	local v = morceauExact(t)
	if v then
		return v
	end
	local avant, coeur, apres = bords(t)
	if coeur ~= t and coeur ~= "" then
		v = morceauExact(coeur)
		if v then
			return avant .. v .. apres
		end
	end
	v = parModele(t, profondeur)
	if v then
		return v
	end
	if coeur ~= t and coeur ~= "" then
		v = parModele(coeur, profondeur)
		if v then
			return avant .. v .. apres
		end
	end
	-- nombre devant (« 250 FER », « 3 Rubis ») : on traduit le reste
	local nombre, reste = string.match(t, "^([%d%s%.,%+%-]+)(.+)$")
	if nombre and reste and string.find(reste, "%a") and not string.find(nombre, "^%s*$") then
		v = essai(reste, profondeur)
		if v then
			return nombre .. v
		end
	end
	-- nombre derrière (« Quantité : 12 », « Niveau 3 ») : on traduit le début
	local debut, fin = string.match(t, "^(.-)(%s*[:=]?%s*[%d%s%.,%+%-/%%]+)$")
	if debut and fin and debut ~= "" and string.find(fin, "%d") and string.find(debut, "%a") then
		v = essai(debut, profondeur)
		if v then
			return v .. fin
		end
	end
	return nil
end

-- traduit chaque morceau séparé par un motif (balises, lignes, points médians) ; nil si rien n'a changé
local function parMorceaux(t: string, separateur: string, profondeur: number): string?
	if not string.find(t, separateur) then
		return nil
	end
	local change = false
	local morceaux = {}
	local pos = 1
	while true do
		local a, b = string.find(t, separateur, pos)
		local morceau = string.sub(t, pos, (a or 0) - 1)
		if not a then
			morceau = string.sub(t, pos)
		end
		if string.find(morceau, "%a") then
			local tr = traduireTexte(morceau, profondeur)
			if tr and tr ~= morceau then
				change = true
				morceau = tr
			end
		end
		table.insert(morceaux, morceau)
		if not a then
			break
		end
		table.insert(morceaux, string.sub(t, a :: number, b :: number))
		pos = (b :: number) + 1
	end
	return if change then table.concat(morceaux) else nil
end

traduireTexte = function(t: string, profondeur: number): string?
	if not string.find(t, "%a") then
		return nil
	end
	local v = essai(t, profondeur)
	if v then
		return v
	end
	if profondeur >= 3 then
		return nil
	end
	-- texte composé : balises de texte riche, lignes, séparateurs « · »
	return parMorceaux(t, "<[^>]+>", profondeur) or parMorceaux(t, "\n", profondeur)
		or parMorceaux(t, "%s+·%s+", profondeur) or parMorceaux(t, "%s+[•|/]%s+", profondeur)
end

-- Traduit un texte français dans la langue du joueur (inchangé s'il est en français ou inconnu)
function Langue.t(texte: string): string
	if type(texte) ~= "string" or texte == "" or Langue.actuelle() == "fr" then
		return texte
	end
	local c = cache[texte]
	if c then
		return c
	end
	preparer()
	if Langue.actuelle() == "fr" then
		return texte
	end
	local r = traduireTexte(texte, 0) or texte
	if tailleCache > 5000 then
		table.clear(cache)
		tailleCache = 0
	end
	cache[texte] = r
	tailleCache += 1
	return r
end

return Langue
