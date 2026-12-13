# Rappels du cadeau du jour · ROBOT (11/12)
# Lancé toutes les heures par GitHub (.github/workflows/rappels-cadeau.yml). Lit la mémoire partagée « RappelsCadeau »
# remplie par le jeu (Quotidien.server.lua : clé = UserId, valeur = {du, jour}), envoie la notification Roblox à chaque
# joueur dont l'heure est passée, puis efface son rappel. Roblox ne la livre qu'aux 13 ans et plus qui ont accepté,
# et au plus une par jour et par joueur.
# Secrets GitHub : ROBLOX_CLE_API (clé Open Cloud : memory-store.sorted-map:read + write, user.user-notification:write,
# limitée à l'expérience) et ROBLOX_MESSAGE_ID (« Copy Asset ID » du texte de notification, avec un paramètre {jour}).
# Essai sans rien envoyer : python envoyer_rappels.py --essai
# 13/12 : GitHub ne lançait la tâche horaire que 2 fois en 2 jours. Le robot tourne maintenant en boucle : un passage
# toutes les PAUSE secondes pendant DUREE secondes (variables d'environnement ROBLOX_DUREE / ROBLOX_PAUSE), relancé
# toutes les 2 h par GitHub ; une seule boucle à la fois (concurrency du workflow), donc un lancement sauté ne coupe rien.
# Joueur sans notifications acceptées (refus FAILED_PRECONDITION de Roblox) : rappel effacé, compté à part.
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

UNIVERS = os.environ.get("ROBLOX_UNIVERS", "10778593185")
CARTE = "RappelsCadeau"
BASE = f"https://apis.roblox.com/cloud/v2/universes/{UNIVERS}/memory-store/sorted-maps/{CARTE}/items"
ESSAI = "--essai" in sys.argv


def appel(methode, url, cle, corps=None):
    donnees = json.dumps(corps).encode() if corps is not None else None
    req = urllib.request.Request(url, data=donnees, method=methode,
                                 headers={"x-api-key": cle, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            texte = r.read().decode() or "{}"
            return r.status, json.loads(texte)
    except urllib.error.HTTPError as e:
        return e.code, {"erreur": e.read().decode(errors="replace")[:300]}


def rappels(cle):
    jeton = None
    while True:
        url = BASE + "?maxPageSize=200" + (f"&pageToken={urllib.parse.quote(jeton)}" if jeton else "")
        code, rep = appel("GET", url, cle)
        if code != 200:
            raise SystemExit(f"Lecture des rappels impossible ({code}) : {rep}")
        for item in rep.get("memoryStoreSortedMapItems") or rep.get("items") or []:
            yield item
        jeton = rep.get("nextPageToken")
        if not jeton:
            return


def valeur(item):
    v = item.get("value")
    if isinstance(v, str):
        try:
            v = json.loads(v)
        except ValueError:
            v = {}
    return v if isinstance(v, dict) else {}


def passage(cle, message):
    maintenant = time.time()
    envoyes = attente = echecs = sans_accord = 0
    for item in rappels(cle):
        ident = item.get("id") or item.get("path", "").rsplit("/", 1)[-1]
        v = valeur(item)
        du = v.get("du") or 0
        if not ident.isdigit() or du > maintenant:
            attente += 1
            continue
        corps = {
            "source": {"universe": f"universes/{UNIVERS}"},
            "payload": {
                "type": "MOMENT",
                "messageId": message,
                "parameters": {"jour": {"stringValue": str(int(v.get("jour") or 1))}},
                "joinExperience": {"launchData": "rappelCadeau"},
                "analyticsData": {"category": "Cadeau du jour"},
            },
        }
        if ESSAI:
            print(f"[essai] {ident} : jour {corps['payload']['parameters']['jour']['stringValue']}")
            continue
        code, rep = appel("POST", f"https://apis.roblox.com/cloud/v2/users/{ident}/notifications", cle, corps)
        if code == 429 or code >= 500:
            echecs += 1  # on réessaiera à l'heure suivante
            print(f"{ident} : réessai plus tard ({code})")
            continue
        if code != 200 and "not opted in" in json.dumps(rep):
            sans_accord += 1  # n'a pas accepté les notifications du jeu : rien à faire
        elif code != 200:
            echecs += 1
            print(f"{ident} : refusé ({code}) {rep}")
        else:
            envoyes += 1
        appel("DELETE", f"{BASE}/{urllib.parse.quote(ident)}", cle)  # envoyé ou refusé pour de bon : on l'efface
    print(time.strftime("%H:%M UTC", time.gmtime()) + f" · envoyés : {envoyes} · en attente : {attente}"
          f" · sans notifications acceptées : {sans_accord} · échecs : {echecs}", flush=True)


def main():
    cle = os.environ.get("ROBLOX_CLE_API")
    message = os.environ.get("ROBLOX_MESSAGE_ID")
    if not cle or not message:
        print("Secrets ROBLOX_CLE_API / ROBLOX_MESSAGE_ID absents : rien à faire.")
        return
    duree = int(os.environ.get("ROBLOX_DUREE") or 0)
    pause = max(60, int(os.environ.get("ROBLOX_PAUSE") or 600))
    fin = time.time() + duree
    while True:
        try:
            passage(cle, message)
        except SystemExit as e:  # lecture impossible : on réessaie au passage suivant
            print(e, flush=True)
        if ESSAI or time.time() + pause > fin:
            return
        time.sleep(pause)


if __name__ == "__main__":
    main()
