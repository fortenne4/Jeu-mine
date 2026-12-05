# Recadre les captures de IconesOffres.rendu (fond vert, n carrés rouges = numéro de l'offre) en images 512 × 512.
# python trier.py <dossier des captures> <dossier de sortie> VIP,GrandSac,...  (clés dans l'ordre des numéros)
import sys, os, glob
from PIL import Image
dossier, sortie = sys.argv[1], sys.argv[2]
cles = sys.argv[3].split(",")
def vert(p): return p[1] > 200 and p[0] < 80 and p[2] < 80
def rouge(p): return p[0] > 220 and p[1] < 40 and p[2] < 40
vus = {}
for f in sorted(glob.glob(os.path.join(dossier, "c*.png"))):
    im = Image.open(f).convert("RGB"); W, H = im.size; px = im.load()
    # marqueurs : chercher la ligne contenant du rouge dans le quart bas gauche
    n = 0
    for y in range(H - 1, H // 2, -2):
        xs = [x for x in range(0, W // 2) if rouge(px[x, y])]
        if xs:
            blobs, prev = 0, -10
            for x in xs:
                if x - prev > 2: blobs += 1
                prev = x
            n = blobs; break
    if n == 0 or n in vus: continue
    # carré : segment non vert le plus long sur la ligne du milieu de la zone verte
    my = H // 2
    gx = [x for x in range(W) if vert(px[x, my])]
    if not gx: continue
    x0, x1 = min(gx), max(gx)
    best, start = (0, 0, 0), None
    row = [vert(px[x, my]) for x in range(x0, x1 + 1)] + [True]
    for i, v in enumerate(row):
        if not v and start is None: start = i
        elif v and start is not None:
            if i - start > best[0]: best = (i - start, start, i)
            start = None
    L, a, b = best
    sx0, sx1 = x0 + a, x0 + b
    mx = (sx0 + sx1) // 2
    y = my
    while y > 0 and not vert(px[mx, y - 1]): y -= 1
    box = (sx0, y, sx1, y + (sx1 - sx0))
    if L < 800: print("trop petit", f, n, L); continue
    vus[n] = True
    cle = cles[n - 1]
    im.crop(box).resize((512, 512), Image.LANCZOS).save(os.path.join(sortie, cle + ".png"), optimize=True)
    print(n, cle, box)
print("manquants", [cles[i] for i in range(len(cles)) if (i + 1) not in vus])
