# Fond en bois de la boutique Robux : planches sombres, veines, nœuds, clous, usure. numpy seul.
# Usage : python outils/boutique/cadre/bois.py assets/boutique/fond_bois.png
import sys, zlib, struct
import numpy as np

L, H, N = 1024, 620, 7
rng = np.random.default_rng(12)
Y, X = np.mgrid[0:H, 0:L].astype(float)

def bruit(x, y, graine):  # bruit de valeur lissé, aux coordonnées données
    t = np.random.default_rng(graine).random((256, 256))
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    g = lambda a, b: t[(yi + b) % 256, (xi + a) % 256]
    return (g(0, 0) * (1 - fx) + g(1, 0) * fx) * (1 - fy) + (g(0, 1) * (1 - fx) + g(1, 1) * fx) * fy

def marche(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

lum = np.zeros((H, L)); chaud = np.zeros((H, L))
bords = np.linspace(0, H, N + 1)
for i in range(N):
    y0, y1 = bords[i], bords[i + 1]
    joint = rng.uniform(0.18, 0.82) * L
    for c in range(2):  # deux planches bout à bout par rangée, joints décalés
        x0, x1 = (0, joint) if c == 0 else (joint, L)
        m = (Y >= y0) & (Y < y1) & (X >= x0) & (X < x1)
        x, y = X[m], Y[m]
        g = int(rng.integers(1 << 30))
        yy = y + 9 * (bruit(x / 150, y / 60, g) - 0.5) + 3 * (bruit(x / 45, y / 25, g + 1) - 0.5)
        noeud = np.zeros_like(x)
        if x1 - x0 > 260 and rng.random() < 0.6:  # nœud : les veines le contournent
            nx, ny = rng.uniform(x0 + 90, x1 - 90), (y0 + y1) / 2 + rng.uniform(-12, 12)
            dx, dy = (x - nx) / 34, (y - ny) / 13
            d2 = dx * dx + dy * dy
            yy = yy + np.sign(y - ny) * -13 * np.exp(-d2 / 3)
            noeud = np.exp(-d2 * 1.6)
            anneaux = 0.5 + 0.5 * np.sin(np.sqrt(d2) * 13)
        else:
            anneaux = 0
        large = bruit(x / 420, yy / 13, g + 2)
        fin = bruit(x / 190, yy / 3.6, g + 3)
        fibre = bruit(x / 38, yy / 1.5, g + 4)
        v = 0.5 + 0.34 * (large - 0.5) + 0.26 * (fin - 0.5) + 0.12 * (fibre - 0.5)
        v -= 0.2 * marche(0.74, 0.86, fin)                          # veines creusées
        v = v - noeud * 0.26 + noeud * 0.13 * anneaux
        v += rng.uniform(-0.07, 0.07)                               # chaque planche a son ton
        v += 0.12 * marche(0.7, 0.9, bruit(x / 70, y / 16, g + 5))  # usure claire
        # chant : reflet en haut, ombre en bas, rainure noire entre les planches
        irr = 1.6 * (bruit(x / 30, y * 0, g + 6) - 0.5)
        h, b, g_, d = y - y0 + irr, y1 - y + irr, x - x0 + irr, x1 - x + irr
        v += 0.2 * np.exp(-((h - 4.5) / 1.6) ** 2) - 0.14 * np.exp(-b / 7)
        if c == 1: v += 0.1 * np.exp(-((g_ - 4) / 1.5) ** 2)
        creux = np.minimum(marche(0.8, 3.2, h), marche(0.8, 3.2, b))
        creux = np.minimum(creux, marche(0.8, 2.6, g_ if c == 1 else d))
        v = v * creux
        for cx in ([x1 - 15] if c == 0 else [x0 + 15]):             # deux clous au joint
            for cy in (y0 + 20, y1 - 20):
                r = np.hypot(x - cx, y - cy)
                tete = 1 - marche(4.2, 5.2, r)
                v = v * (1 - 0.55 * np.exp(-(np.maximum(r - 4, 0) / 3) ** 2) * (1 - tete))
                v = v * (1 - tete) + tete * np.clip(0.36 - 0.045 * ((x - cx) + (y - cy)), 0.1, 0.8)
        lum[m] = v; chaud[m] = rng.uniform(-0.5, 0.5)

lum = np.clip(lum, 0, 1)
ombre = 1 - 0.3 * marche(0.55, 1.05, np.hypot((X / L - 0.5) / 0.62, (Y / H - 0.5) / 0.6))
pts = np.array([0, .25, .5, .75, 1])
rampe = np.array([[14, 7, 3], [40, 23, 12], [66, 39, 20], [94, 57, 29], [130, 84, 45]], float)
img = np.stack([np.interp(lum, pts, rampe[:, k]) for k in range(3)], -1)
img[..., 0] *= 1 + 0.05 * chaud; img[..., 2] *= 1 - 0.12 * chaud
img = np.clip(img * ombre[..., None] + rng.uniform(-1, 1, (H, L, 1)), 0, 255).astype(np.uint8)

brut = b"".join(b"\0" + l.tobytes() for l in img)
bloc = lambda n, d: struct.pack(">I", len(d)) + n + d + struct.pack(">I", zlib.crc32(n + d))
open(sys.argv[1], "wb").write(b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">IIBBBBB", L, H, 8, 2, 0, 0, 0))
    + bloc(b"IDAT", zlib.compress(brut, 9)) + bloc(b"IEND", b""))
