# Planche d'images de la fenetre « Recompense » (+200 pieces) (16/12/2026) : assets/recompense/planche_recompense.png
# Source : assets/recompense/elements_source.webp (planche ChatGPT, fond bleu nuit) ; maquette : maquette_recompense.webp
# Le fond bleu nuit est retire par remplissage depuis les bords de chaque element (bords adoucis).
# Les rectangles (x, y, largeur, hauteur) de chaque image sont recopies dans src/client/Recompenses.client.lua (PLANCHE).
# Lancer : python outils/recompense/planche_recompense.py
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

RACINE = Path(__file__).resolve().parents[2]
DOSSIER = RACINE / "assets" / "recompense"
src = np.array(Image.open(DOSSIER / "elements_source.webp").convert("RGB")).astype(float)
FOND = src[5, 5]

# boites des elements dans la source (1672 x 941) -> (case dans la planche, echelle)
ELEMENTS = {
    "cadre":   ((28, 24, 732, 906), (0, 0), 0.66),
    "ruban":   ((800, 12, 1614, 208), (470, 0), 0.66),
    "pile":    ((786, 206, 1286, 470), (470, 142), 0.9),
    "piece":   ((1348, 236, 1594, 472), (470, 394), 0.8),
    "pouce":   ((882, 666, 1104, 886), (672, 394), 0.7),
    "etoile":  ((1240, 666, 1476, 884), (832, 394), 0.7),
    "bouton":  ((750, 500, 1312, 640), (0, 590), 0.8),
    "etiquette": ((1348, 490, 1610, 634), (460, 590), 0.8),
}

planche = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))


def detourer(boite, nom):
    x0, y0, x1, y1 = boite
    x0, y0, x1, y1 = x0 - 6, y0 - 6, x1 + 6, y1 + 6
    if nom == "pile":
        y0 = 212  # le bas du ruban (au-dessus) ne doit pas entrer dans la case
    if nom == "ruban":
        y1 = 206  # ni le haut de la pile de pieces dans celle du ruban
    px = src[y0:y1, x0:x1]
    h, w = px.shape[:2]
    d = np.abs(px - FOND).sum(2)
    fond = np.zeros((h, w), bool)
    pile = [(0, x) for x in range(w)] + [(h - 1, x) for x in range(w)] + [(y, 0) for y in range(h)] + [(y, w - 1) for y in range(h)]
    while pile:
        y, x = pile.pop()
        if y < 0 or x < 0 or y >= h or x >= w or fond[y, x] or d[y, x] > 70:
            continue
        fond[y, x] = True
        pile += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    a = np.ones((h, w))
    a[fond] = np.clip((d[fond] - 16) / 54, 0, 1)
    if nom == "cadre":
        a[60:h - 60, 60:w - 60] = 1  # le bois sombre de l'interieur reste opaque
    # couleur sans le fond melange (bords)
    k = np.maximum(a, 0.05)[..., None]
    rgb = np.clip((px - (1 - k) * FOND) / k, 0, 255)
    out = np.dstack([rgb, a * 255]).astype(np.uint8)
    img = Image.fromarray(out, "RGBA")
    return img.crop(img.getbbox())


rects = {}
for nom, (boite, (cx, cy), k) in ELEMENTS.items():
    img = detourer(boite, nom)
    img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
    planche.alpha_composite(img, (cx, cy))
    rects[nom] = (cx, cy, img.width, img.height)

# lueur ronde blanche (128 x 128) et etincelle a 4 branches (96 x 96)
G = 512
lueur = Image.new("L", (G, G), 0)
for r in range(G // 2, 0, -2):
    v = int(255 * (1 - r / (G / 2)) ** 1.6)
    ImageDraw.Draw(lueur).ellipse((G / 2 - r, G / 2 - r, G / 2 + r, G / 2 + r), fill=v)
lueur = lueur.resize((128, 128), Image.LANCZOS)
planche.paste(Image.merge("RGBA", (Image.new("L", (128, 128), 255),) * 3 + (lueur,)), (680, 590))
rects["lueur"] = (680, 590, 128, 128)

et = Image.new("L", (G, G), 0)
d = ImageDraw.Draw(et)
c = G / 2
pts = []
for i in range(8):
    ang = -math.pi / 2 + i * math.pi / 4
    r = 250 if i % 2 == 0 else 46
    pts.append((c + r * math.cos(ang), c + r * math.sin(ang)))
d.polygon(pts, fill=255)
et = et.filter(ImageFilter.GaussianBlur(3)).resize((96, 96), Image.LANCZOS)
planche.paste(Image.merge("RGBA", (Image.new("L", (96, 96), 255),) * 3 + (et,)), (820, 590))
rects["etincelle"] = (820, 590, 96, 96)

# rayon : bande lumineuse fondue (pour les rayons qui tournent), 512 x 48
ray = np.zeros((48, 512))
xs = np.linspace(-1, 1, 512)
ys = np.linspace(-1, 1, 48)
ray = np.outer(np.clip(1 - ys ** 2, 0, 1) ** 1.5, np.clip(1 - np.abs(xs), 0, 1) ** 0.8)
rayon = Image.fromarray((ray * 255).astype(np.uint8), "L")
planche.paste(Image.merge("RGBA", (Image.new("L", (512, 48), 255),) * 3 + (rayon,)), (0, 720))
rects["rayon"] = (0, 720, 512, 48)

planche.save(DOSSIER / "planche_recompense.png")
for nom, r in rects.items():
    print(f"\t{nom} = {{{r[0]}, {r[1]}, {r[2]}, {r[3]}}},")
