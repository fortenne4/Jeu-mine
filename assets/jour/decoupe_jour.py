# Découpe de la maquette « Récompense du jour » (18/12) : fond sans textes ni icônes, pièce et éclair détourés.
from PIL import Image
import numpy as np
from collections import deque
src = np.array(Image.open('jour.png').convert('RGBA')).astype(float)
im = src.copy()
def bord(y, x):
    return src[max(0, y - 1):y + 2, x].mean(axis=0)
def efface(x0, y0, x1, y1):
    for y in range(y0, y1):
        a, b = bord(y, x0 - 1), bord(y, x1)
        n = x1 - x0
        for i, x in enumerate(range(x0, x1)):
            t = (i + 1) / (n + 1)
            im[y, x] = a * (1 - t) + b * t
# titre : planche bombée, repeinte colonne par colonne entre son bord haut (+11) et y = 186 ; couleurs du haut et du bas
# lissées sur 61 colonnes (sinon rayures verticales)
XS = range(448, 1240)
hauts = {x: int(np.argmax(src[40:200, x, 3] > 200)) + 40 + 11 for x in XS}
A = np.array([src[hauts[x] - 1:hauts[x] + 1, x].mean(axis=0) for x in XS]); B = np.array([src[186:190, x].mean(axis=0) for x in XS])
k = np.ones(61) / 61
lisse = lambda M: np.stack([np.convolve(np.pad(M[:, c], 30, mode='edge'), k, mode='valid') for c in range(4)], axis=1)
A, B = lisse(A), lisse(B)
for i, x in enumerate(XS):
    haut = hauts[x]
    for y in range(haut, 186):
        t = (y - haut + 1) / (186 - haut + 1)
        im[y, x] = A[i] * (1 - t) + B[i] * t
efface(624, 216, 1056, 270)  # série
efface(636, 196, 662, 216)
efface(586, 744, 1078, 840)  # texte du bouton
CARTES = [(89, 287), (331, 504), (546, 718), (753, 930), (964, 1144), (1177, 1352), (1387, 1581)]
# intérieur de carte propre : celui du jour 1 effacé, recopié (à la bonne taille) dans les 7 cartes, coins coupés
efface(93, 364, 283, 676)
propre = Image.fromarray(np.clip(im[364:676, 89:288], 0, 255).astype('uint8'), 'RGBA')
for x0, x1 in CARTES:
    bas = 681 if x0 == 1387 else 676
    w, h = x1 + 1 - x0, bas - 364
    p = np.array(propre.resize((w, h), Image.BILINEAR)).astype(float)
    C = 12
    for yy in range(h):
        for xx in range(w):
            if min(xx, w - 1 - xx) + min(yy, h - 1 - yy) < C: continue
            im[364 + yy, x0 + xx] = p[yy, xx]
    efface(x0 + 8, 303, x1 - 8, 350)   # « JOUR n »
ys, xs = np.where(im[..., 3] > 8)
X0, Y0, X1, Y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
print('cadre', X0, Y0, X1, Y1)
fond = Image.fromarray(np.clip(im, 0, 255).astype('uint8'), 'RGBA').crop((X0, Y0, X1, Y1))
fond.save('jour_fond.png')
m = (X1 - X0) // 2
fond.crop((0, 0, m, Y1 - Y0)).save('jour_fond_gauche.png')
fond.crop((m, 0, X1 - X0, Y1 - Y0)).save('jour_fond_droite.png')
print('moitie', m, Y1 - Y0)

# Détourage : on remplit depuis le bord tout ce qui n'est pas le contour sombre de l'icône
def detoure(box, seuil=95, nom=''):
    x0, y0, x1, y1 = box
    p = src[y0:y1, x0:x1].copy()
    h, w = p.shape[:2]
    lum = p[..., :3].mean(axis=2)
    fondm = np.zeros((h, w), bool)
    f = deque([(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)])
    while f:
        y, x = f.popleft()
        if y < 0 or x < 0 or y >= h or x >= w or fondm[y, x] or lum[y, x] < seuil: continue
        fondm[y, x] = True
        f.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
    # bord adouci : pixels du contour au contact du fond à moitié transparents
    a = np.where(fondm, 0, 255).astype(float)
    from PIL import ImageFilter
    a = np.array(Image.fromarray(a.astype('uint8')).filter(ImageFilter.GaussianBlur(0.7))).astype(float)
    a = np.where(fondm, np.minimum(a, 0), a)
    p[..., 3] = a
    ys, xs = np.where(a > 10)
    out = Image.fromarray(np.clip(p, 0, 255).astype('uint8'), 'RGBA').crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    out.save(nom); print(nom, out.size)
detoure((100, 388, 280, 552), nom='icone_piece.png')
detoure((340, 395, 498, 550), nom='icone_boost.png')
