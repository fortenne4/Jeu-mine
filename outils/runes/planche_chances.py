# Planche d'images de la fenetre « Mes chances » de Balthazar (16/12/2026) : assets/runes/planche_chances.png (1024 x 1024)
# Source : assets/runes/chances_elements_source.webp (planche ChatGPT, fond bleu nuit) ; maquette : maquette_mes_chances.webp
# On garde le cadre, le ruban, les 4 plaques des tirages (SANS les trophees : demande d'Owen, les gobelets du jeu se posent
# dessus) et les 5 losanges des raretes. Les icones des pouvoirs restent celles du jeu (RunesModeles).
# Les rectangles (x, y, largeur, hauteur) sont recopies dans src/client/Runes.client.lua (CHANCES).
# Lancer : python outils/runes/planche_chances.py
from pathlib import Path
from PIL import Image
import numpy as np

RACINE = Path(__file__).resolve().parents[2]
DOSSIER = RACINE / "assets" / "runes"
src = np.array(Image.open(DOSSIER / "chances_elements_source.webp").convert("RGB")).astype(float)
FOND = src[5, 5]

planche = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))


def detourer(x0, y0, x1, y1, marge=6, opaque=None):
    x0, y0, x1, y1 = x0 - marge, y0 - marge, x1 + marge, y1 + marge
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
    if opaque:
        a[opaque:h - opaque, opaque:w - opaque] = 1
    k = np.maximum(a, 0.05)[..., None]
    rgb = np.clip((px - (1 - k) * FOND) / k, 0, 255)
    return np.dstack([rgb, a * 255])


def image(arr):
    img = Image.fromarray(arr.astype(np.uint8), "RGBA")
    return img.crop(img.getbbox())


rects = {}


def poser(nom, img, x, y, k):
    img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
    planche.alpha_composite(img, (x, y))
    rects[nom] = (x, y, img.width, img.height)


poser("cadre", image(detourer(34, 304, 790, 832, opaque=60)), 0, 0, 0.66)
poser("ruban", image(detourer(40, 84, 804, 256)), 0, 362, 0.66)

# plaques : on coupe sous le trophee, puis le haut du bord (cache par le pied du trophee) est refait avec le bas retourne
PLAQUES = [(828, 1028), (1038, 1236), (1246, 1442), (1452, 1652)]
for i, (x0, x1) in enumerate(PLAQUES):
    arr = detourer(x0, 436, x1, 604, marge=0)
    h, w = arr.shape[:2]
    # retire les lignes du haut restees du trophee (au-dessus du bord de la plaque)
    # le bord du haut est horizontal : chaque ligne cachee est refaite en fondant ses deux bords visibles (gauche, droite)
    c0, c1 = int(w * 0.24), int(w * 0.76)
    hh = int(h * 0.3)
    t = np.linspace(0, 1, c1 - c0)[None, :, None]
    arr[:hh, c0:c1] = arr[:hh, c0 - 1:c0] * (1 - t) + arr[:hh, c1:c1 + 1] * t
    img = image(arr)
    poser(f"plaque{i + 1}", img, 520 + (i % 3) * 168, (i // 3) * 150, 0.8)

# losanges des raretes : commune, rare, epique, legendaire, divine
LOSANGES = [(850, 986), (1014, 1148), (1178, 1312), (1338, 1476), (1502, 1640)]
for i, (x0, x1) in enumerate(LOSANGES):
    poser(f"losange{i + 1}", image(detourer(x0, 672, x1, 820)), 690 + (i % 3) * 110, 150 + (i // 3) * 92, 0.55)

planche.save(DOSSIER / "planche_chances.png")
for nom, r in rects.items():
    print(f"\t{nom} = {{{r[0]}, {r[1]}, {r[2]}, {r[3]}}},")
