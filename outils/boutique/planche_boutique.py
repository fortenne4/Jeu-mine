# Planche d'images de la boutique (16/12/2026) : assets/boutique/planche_boutique.png (1024 x 1024)
# Sources : assets/boutique/icones_source.webp (planche d'icones a fond transparent, 5 x 4)
#           assets/boutique/maquette_boutique.webp (maquette validee : on y prend les icones des onglets)
# Disposition (lue par src/client/StyleBoutique.lua, IMAGES) :
#   icones 200 x 200, de gauche a droite et de haut en bas, 5 par ligne :
#     0 poignee, 1 bourse, 2 coffre, 3 tresor, 4 montagne, 5 rune divine, 6-9 gobelets argile/cuivre/argent/or,
#     10 couronne VIP, 11 sac a dos (inutilise), 12 caisse a portail, 13 eclair, 14 eclair + sablier,
#     15 livre dore, 16 couronne au halo, 17 pluie de pieces, 18 feu d'artifice, 19 etoile (dessinee ici)
#   ligne y = 806, cases de 112 : icones des onglets pieces, rune, casque, ticket, couronne, cadeau, globe, trophee
#   lueur ronde blanche 128 x 128 en (896, 800)
# Lancer : python outils/boutique/planche_boutique.py
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

RACINE = Path(__file__).resolve().parents[2]
DOSSIER = RACINE / "assets" / "boutique"
planche = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))

# ---- icones de la planche source : lignes et colonnes detectees par la transparence ----
src = Image.open(DOSSIER / "icones_source.webp").convert("RGBA")
a = np.array(src)[..., 3] > 30


def plages(v):
    r, s = [], None
    for i, x in enumerate(v):
        if x and s is None:
            s = i
        if not x and s is not None:
            r.append((s, i))
            s = None
    if s is not None:
        r.append((s, len(v)))
    return [p for p in r if p[1] - p[0] > 40]


lignes, colonnes = plages(a.any(1)), plages(a.any(0))


def poser(img, x, y, case, marge):
    img = img.crop(img.getbbox())
    k = (case - 2 * marge) / max(img.size)
    img = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
    planche.alpha_composite(img, (x + (case - img.width) // 2, y + (case - img.height) // 2))


n = 0
for (y0, y1) in lignes:
    for (x0, x1) in colonnes:
        bloc = src.crop((x0, y0, x1, y1))
        if bloc.getbbox() is None or np.array(bloc)[..., 3].max() < 40:
            continue
        poser(bloc, (n % 5) * 200, (n // 5) * 200, 200, 6)
        n += 1
print("icones :", n)

# ---- 19 : etoile doree a facettes (onglet A la une) ----
G = 800
et = Image.new("RGBA", (G, G), (0, 0, 0, 0))
d = ImageDraw.Draw(et)
cx, cy = G / 2, G / 2 + 30
pts = []
for k in range(10):
    r = 360 if k % 2 == 0 else 165
    ang = -math.pi / 2 + k * math.pi / 5
    pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
d.polygon(pts, fill=(52, 26, 8, 255))
interieur = []
for k in range(10):
    r = 318 if k % 2 == 0 else 140
    ang = -math.pi / 2 + k * math.pi / 5
    interieur.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
for k in range(10):  # facettes : une moitie claire, une moitie foncee par branche
    p1, p2 = interieur[k], interieur[(k + 1) % 10]
    clair = k % 2 == 0
    d.polygon([(cx, cy), p1, p2], fill=(255, 214, 64, 255) if clair else (236, 150, 22, 255))
# reflet en haut a gauche
reflet = Image.new("RGBA", (G, G), (0, 0, 0, 0))
ImageDraw.Draw(reflet).ellipse((250, 170, 420, 300), fill=(255, 250, 210, 150))
reflet = reflet.filter(ImageFilter.GaussianBlur(30))
masque = Image.new("L", (G, G), 0)
ImageDraw.Draw(masque).polygon(interieur, fill=255)
et.alpha_composite(Image.composite(reflet, Image.new("RGBA", (G, G), (0, 0, 0, 0)), masque))
poser(et, 800, 600, 200, 14)

# ---- icones des onglets, prises dans la maquette (fond violet des onglets retire) ----
maq = Image.open(DOSSIER / "maquette_boutique.webp").convert("RGBA")
ONGLETS = [  # boites dans la maquette (1672 x 941)
    (86, 238, 166, 303),   # pieces
    (89, 318, 165, 397),   # rune
    (83, 411, 182, 479),   # casque
    (83, 491, 179, 555),   # ticket
    (86, 566, 177, 629),   # couronne
    (88, 639, 175, 715),   # cadeau
    (95, 721, 169, 795),   # globe
    (85, 799, 179, 872),   # trophee
]


def fond(px):
    r, g, b = int(px[0]), int(px[1]), int(px[2])
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    return 22 <= lum <= 125 and b - r >= 8 and b - g >= 22


for k, boite in enumerate(ONGLETS):
    img = maq.crop(boite)
    px = np.array(img)
    h, w = px.shape[:2]
    vu = np.zeros((h, w), bool)
    pile = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    while pile:
        x, y = pile.pop()
        if x < 0 or y < 0 or x >= w or y >= h or vu[y, x] or not fond(px[y, x]):
            continue
        vu[y, x] = True
        pile += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    # on ne garde que l'icone : les morceaux detaches (filets dores du bord des onglets) sont effaces
    plein = ~vu
    for y in list(range(0, 12)) + list(range(h - 12, h)):  # filets : lignes presque pleines au bord de la boite
        if plein[y].mean() > 0.8:
            plein[y] = False
            vu[y] = True
    etiquette = np.zeros((h, w), int)
    tailles = [0]
    for y in range(h):
        for x in range(w):
            if plein[y, x] and etiquette[y, x] == 0:
                num = len(tailles)
                etiquette[y, x] = num
                pile2, t = [(x, y)], 0
                while pile2:
                    cx2, cy2 = pile2.pop()
                    t += 1
                    for nx, ny in ((cx2 + 1, cy2), (cx2 - 1, cy2), (cx2, cy2 + 1), (cx2, cy2 - 1)):
                        if 0 <= nx < w and 0 <= ny < h and plein[ny, nx] and etiquette[ny, nx] == 0:
                            etiquette[ny, nx] = num
                            pile2.append((nx, ny))
                tailles.append(t)
    garder = [i for i, t in enumerate(tailles) if i > 0 and t >= 0.15 * max(tailles)]
    vu = ~np.isin(etiquette, garder)
    alpha = np.where(vu, 0, 255).astype(np.uint8)
    alpha = np.array(Image.fromarray(alpha).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6)))
    px[..., 3] = alpha
    poser(Image.fromarray(px), k * 112, 806, 112, 4)

# ---- lueur ronde (blanche, teintee en jeu) : case 128 en (896, 800) ----
yy, xx = np.mgrid[0:128, 0:128]
r = np.sqrt((xx - 63.5) ** 2 + (yy - 63.5) ** 2) / 63.5
lueur = np.zeros((128, 128, 4), np.uint8)
lueur[..., :3] = 255
lueur[..., 3] = (np.clip(1 - r, 0, 1) ** 1.6 * 255).astype(np.uint8)
planche.alpha_composite(Image.fromarray(lueur), (896, 800))

planche.save(DOSSIER / "planche_boutique.png")
print("ecrit", DOSSIER / "planche_boutique.png")
