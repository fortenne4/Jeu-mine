# Écran de chargement (ReplicatedFirst › ChargementJeu) : assemble UNE seule image (un seul import sous LaFamé)
# avec tout ce que l'écran affiche, à partir des rendus de blender/chargement/wagon_lanterne.py :
#   caisse + mât, roue (qui tourne), reflet de la lanterne sur chaque roue (fixe), lanterne, 2 halos de lumière.
# Sortie : assets/chargement/chargement_wagon.png (1024 x 512) + atlas.json (zones et tailles pour le code).
# Les zones (ImageRectOffset / ImageRectSize) sont recopiées dans la table ATLAS de ChargementJeu.client.lua.
# Lancer depuis la racine du dépôt : python assets/chargement/atlas.py
import json, os
import numpy as np
from PIL import Image

ICI = os.path.dirname(os.path.abspath(__file__))
REND = os.path.join(ICI, "..", "..", "blender", "chargement", "out")
P = json.load(open(os.path.join(REND, "points.json")))
E2 = 0.418            # échelle des rendus (300 px par unité Blender) vers l'image : 2 fois la taille d'affichage
R_ROUE = 125          # demi-côté du carré découpé autour de chaque roue, en px de rendu


def rendu(nom):
    return Image.open(os.path.join(REND, nom)).convert("RGBA")


def reduit(im, w=None, h=None):
    w = w or round(im.width * E2)
    h = h or round(im.height * E2)
    return im.resize((w, h), Image.LANCZOS)


def carre_roue(nom, cle):
    x, y = P[cle]
    return rendu(nom).crop((round(x - R_ROUE), round(y - R_ROUE), round(x + R_ROUE), round(y + R_ROUE)))


# caisse + mât (sans roues)
CADRE = (60, 34, 1236, 986)
caisse = reduit(rendu("caisse.png").crop(CADRE))
# roue « plate » (éclairage d'ambiance seul) : elle tourne ; la lumière de la lanterne est un reflet fixe à part
T_ROUE = round(2 * R_ROUE * E2)
plate = carre_roue("roue_plate.png", "roue_ar")
roue = reduit(plate, T_ROUE, T_ROUE)
pa = np.asarray(plate, np.float32) / 255
reflets = []
for nom in ("roue_ar", "roue_av"):
    la = np.asarray(carre_roue(nom + ".png", nom), np.float32) / 255
    diff = np.clip(la[..., :3] * la[..., 3:] - pa[..., :3] * pa[..., 3:], 0, 1)
    al = diff.max(axis=2, keepdims=True)
    col = np.where(al > 1e-4, diff / np.maximum(al, 1e-4), 0)
    reflets.append(reduit(Image.fromarray((np.concatenate([col, al], axis=2) * 255).astype(np.uint8), "RGBA"), T_ROUE, T_ROUE))
# lanterne : découpée autour du point d'accroche (pivot), qui tombe à (48, 4) px de rendu dans la découpe
px, py = P["pivot"]
DL = (round(px - 48), round(py - 4), round(px + 48), round(py + 200))
lanterne = reduit(rendu("lanterne.png").crop(DL))


def halo(taille, stops, pic):
    # disque blanc dont l'opacité suit une décroissance douce (la couleur orange est donnée par ImageColor3)
    y, x = np.mgrid[0:taille, 0:taille].astype(np.float32)
    c = (taille - 1) / 2
    d = np.sqrt((x - c) ** 2 + (y - c) ** 2) / (taille / 2)
    a = np.interp(d, [s[0] for s in stops], [s[1] / pic for s in stops], right=0)
    im = np.zeros((taille, taille, 4), np.uint8)
    im[..., :3] = 255
    im[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(im, "RGBA")


# grand halo : lumière forte près de la lanterne, qui s'éteint doucement (opacité réelle = pic, via ImageTransparency)
halo_large = halo(256, [(0, .42), (.04, .30), (.10, .18), (.20, .09), (.35, .04), (.58, .013), (.75, .005), (.9, .0015), (1, 0)], .42)
halo_doux = halo(128, [(0, 1), (.15, .55), (.4, .2), (.7, .05), (1, 0)], 1)

atlas = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
zones = {}


def pose(nom, im, x, y):
    atlas.alpha_composite(im, (x, y))
    zones[nom] = {"offset": [x, y], "taille": [im.width, im.height]}


pose("caisse", caisse, 4, 4)
pose("roue", roue, 506, 4)
pose("reflet_ar", reflets[0], 618, 4)
pose("reflet_av", reflets[1], 730, 4)
pose("lanterne", lanterne, 842, 4)
pose("halo_large", halo_large, 506, 120)
pose("halo_doux", halo_doux, 772, 120)
atlas.save(os.path.join(ICI, "chargement_wagon.png"))

# positions d'affichage (px d'un écran de 720 px de haut) : moitié de la taille dans l'image
E1 = E2 / 2
def aff(x, y): return [round((x - CADRE[0]) * E1, 2), round((y - CADRE[1]) * E1, 2)]
zones["affichage"] = {
    "caisse": [round(caisse.width / 2, 2), round(caisse.height / 2, 2)], "roue": round(T_ROUE / 2, 2),
    "roue_ar": aff(*P["roue_ar"]), "roue_av": aff(*P["roue_av"]), "pivot": aff(px, py),
    "lanterne": [round(lanterne.width / 2, 2), round(lanterne.height / 2, 2)],
    "lanterne_pivot": [round((px - DL[0]) * E1, 2), round((py - DL[1]) * E1, 2)],
    "verre_sous_pivot": round((P["verre"][1] - py) * E1, 2),
}
json.dump(zones, open(os.path.join(ICI, "atlas.json"), "w"), indent=1)
print(json.dumps(zones))
