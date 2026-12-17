from PIL import Image
import numpy as np, math
src = np.array(Image.open('maquette.png').convert('RGBA')).astype(float)
im = src.copy()
def bord(y, x):
    ys = slice(max(0,y-1), y+2)
    return src[ys, x].mean(axis=0)
def efface(x0, y0, x1, y1, img=None):
    img = im if img is None else img
    for y in range(y0, y1):
        a = bord(y, x0 - 1); b = bord(y, x1)
        n = x1 - x0
        for i, x in enumerate(range(x0, x1)):
            t = (i + 1) / (n + 1)
            img[y, x] = a * (1 - t) + b * t
def cercle(cx, cy, r):
    # disque repeint : dégradé vertical (haut, bas) mêlé à un dégradé horizontal (gauche, droite), pris sur la pièce
    def moy(x, y): return src[y - 2:y + 3, x - 2:x + 3].reshape(-1, 4).mean(axis=0)
    haut, bas = moy(cx, cy - r + 6), moy(cx - 40, cy + r - 14)
    gauche, droite = moy(cx - r + 8, cy), moy(cx + r - 8, cy)
    for y in range(cy - r, cy + r + 1):
        w = int(math.sqrt(max(0, r * r - (y - cy) ** 2)))
        for x in range(cx - w, cx + w + 1):
            v = haut + (bas - haut) * ((y - cy + r) / (2 * r))
            h = gauche + (droite - gauche) * ((x - cx + r) / (2 * r))
            im[y, x] = v * 0.5 + h * 0.5
# textes et chiffres variables
efface(485, 72, 1197, 150)   # titre
efface(588, 165, 1092, 212)  # saison
efface(720, 223, 1002, 266)  # compte à rebours (sablier gardé)
cercle(206, 339, 72)         # NIV 7
efface(90, 468, 300, 538)    # XP
efface(334, 462, 396, 514)   # VOIE DORÉE
efface(332, 625, 398, 670)   # VOIE GRATUITE
efface(223, 778, 338, 812)   # RÉCUPÉRÉ
efface(533, 758, 594, 790)   # PRÊT
efface(478, 806, 622, 838)   # RÉCUPÉRER
efface(793, 778, 922, 812)   # VERROUILLÉ
efface(1046, 760, 1384, 798) # DÉBLOQUER LA VOIE DORÉE
efface(1138, 800, 1302, 858) # robux + 499
efface(1456, 760, 1594, 834) # TOUT RÉCUPÉRER
# piste : fond de bois uni (les cartes du jeu défilent par-dessus), plus de lueur du niveau 7 autour
bande = np.median(src[372:700, 1290:1322], axis=1)  # couleur par rangée, prise entre les paliers 10 et 20
for y in range(372, 700):
    im[y, 405:1611] = bande[y - 372]
im[317:372, 405:1611] = np.array([38, 36, 42, 255.0])
im[285:317, 405:1580, 3] = 0
im[698:716, 945:1028] = src[698:716, 868:951]
# 18/12 : légende sans « VERROUILLÉ » (cadenas et cadre effacés)
efface(688, 750, 942, 840)
# 18/12 : trou entre le haut et la piste bouché par du bois sombre (couleur du fond de la légende)
from collections import deque
FOND = np.array([52.0, 28, 10, 255])
vu = np.zeros(im.shape[:2], bool)
file = deque([(300, 700)])
while file:
    y, x = file.popleft()
    if not (192 <= y < 336 and 290 <= x < 1616 or 336 <= y < 392 and 318 <= x < 420) or vu[y, x] or im[y, x, 3] > 20: continue
    vu[y, x] = True
    file.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
from PIL import ImageFilter
masque = np.array(Image.fromarray((vu * 255).astype('uint8')).filter(ImageFilter.MaxFilter(7))) > 0
a = im[..., 3:4] / 255
fusion = im * a + FOND * (1 - a)
fusion[..., 3] = 255
im[masque] = fusion[masque]
out = Image.fromarray(np.clip(im, 0, 255).astype('uint8'), 'RGBA')
out.save('fond_propre.png')
# fond rogné, en deux moitiés (≤ 1024 px chacune)
X0, Y0, X1, Y1 = 0, 23, 1642, 915
fond = out.crop((X0, Y0, X1, Y1))
fond.crop((0, 0, 821, Y1 - Y0)).save('passe_fond_gauche.png')
fond.crop((821, 0, X1 - X0, Y1 - Y0)).save('passe_fond_droite.png')

# pièces : cartes et onglets vides. Intérieur = dégradé vertical entre une bande du haut et une bande du bas
# (prises à droite de la carte, loin du cadenas, sur des paliers à cristaux), le cadre reste celui de la maquette.
def piece(y0, y1, base_x, cartes, w=76, marge=9, haut=(9, 20), bas=None, cols=(38, 68)):
    p = src[y0:y1, base_x:base_x + w].copy()
    h = y1 - y0
    bas = bas or (h - 20, h - 9)
    def bandeau(r0, r1):
        return np.median(np.concatenate([src[y0 + r0:y0 + r1, x + cols[0]:x + cols[1]].reshape(-1, 4) for x in cartes]), axis=0)
    a, b = bandeau(*haut), bandeau(*bas)
    for r in range(marge, h - marge):
        t = (r - marge) / max(1, h - 2 * marge - 1)
        p[r, marge:w - marge] = a * (1 - t) + b * t
    return Image.fromarray(np.clip(p, 0, 255).astype('uint8'), 'RGBA')
XS = [407, 489, 566, 645, 720, 796, 872, 949, 1028, 1105]
pieces = {
 'or': piece(372, 546, XS[1], [XS[k] for k in (1, 3, 4, 8)]),
 'ardoise': piece(548, 701, XS[1], [XS[k] for k in (1, 2, 4, 6, 8)]),
 'onglet': piece(317, 371, XS[1], [XS[1]], marge=8, haut=(8, 12), bas=(42, 46), cols=(52, 68)),
 'onglet_or': piece(308, 375, 949, [949], w=78, marge=12, haut=(12, 18), bas=(50, 55), cols=(55, 66)),
}
for k, v in pieces.items(): v.save('piece_' + k + '.png'); print(k, v.size)
