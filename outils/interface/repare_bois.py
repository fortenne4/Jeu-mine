# Recrée le bois derrière les titres effacés (19/12) : Passe de combat et Récompense du jour, et retire « PRÊT / RÉCUPÉRER »
# de la barre du bas du passe. Les anciens effacements laissaient des traînées.
# Couleurs : prises autour de la zone. Veines : dessinées dans le style du bois peint voisin. La planche suit sa courbe.
# Lancer : blender -b --factory-startup --python outils/interface/repare_bois.py
# Écrit assets/passe/passe_fond_*_v2.png et assets/jour/jour_fond_*_v2.png (les fonds d'origine ne changent pas).
import os
import bpy
import numpy as np

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
A = os.path.join(RACINE, "assets")


def lit(*p):
    i = bpy.data.images.load(os.path.join(A, *p))
    L, H = i.size
    return np.array(i.pixels[:], dtype=np.float32).reshape(H, L, 4)[::-1].copy()


def ecrit(a, *p):
    i = bpy.data.images.new("s", a.shape[1], a.shape[0], alpha=True)
    i.pixels = np.clip(a, 0, 1)[::-1].ravel()
    i.filepath_raw = os.path.join(A, *p)
    i.file_format = "PNG"
    i.save()


def flou(m, r, axe):
    k = np.ones(2 * r + 1) / (2 * r + 1)
    pad = [(0, 0)] * m.ndim
    pad[axe] = (r, r)
    return np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), axe, np.pad(m, pad, mode="edge"))


jour = lit("jour", "jour.png")
hasard = np.random.default_rng(19)


def bruit(h, larg, ex, ey):
    """Bruit lisse étiré : taches de ex × ey pixels, écart type 1."""
    g = hasard.normal(size=(int(h / ey) + 4, int(larg / ex) + 4))
    y, x = np.arange(h) / ey + hasard.random(), np.arange(larg) / ex + hasard.random()
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = y - yi, x - xi
    fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]
    a = g[yi][:, xi] * (1 - fx) + g[yi][:, xi + 1] * fx
    b = g[yi + 1][:, xi] * (1 - fx) + g[yi + 1][:, xi + 1] * fx
    return a * (1 - fy) + b * fy


def detail(h, larg, planches, force=1.0):
    """Veines sur h × larg ; planches = limites relatives, joint sombre fin entre deux planches."""
    d = 0.030 * bruit(h, larg, 150, 7) + 0.030 * bruit(h, larg, 70, 2.6) + 0.018 * bruit(h, larg, 26, 1.2)
    fines = bruit(h, larg, 60, 1.6)
    d -= 0.10 * np.clip(fines - 1.35, 0, 1)  # quelques veines sombres
    r = 1 + d * force
    y = np.arange(h)
    for lim in planches[1:-1]:
        onde = lim * h + 0.8 * bruit(1, larg, 90, 1)[0]
        e = y[:, None] - onde[None]
        r *= 1 - 0.45 * np.exp(-(e / 0.9) ** 2)
        r *= 1 + 0.13 * np.exp(-((e - 2.2) / 0.9) ** 2)
    bord = np.clip(np.minimum(np.arange(larg), np.arange(larg)[::-1]) / 14, 0, 1)[None]
    return 1 + (r - 1) * bord


def diffuse(rect, masque, tours=2500):
    """Couleurs des bords propagées dans la zone masquée (rectangle), puis adoucies loin des bords."""
    z = rect.copy()
    ys, xs = np.where(masque)
    a, b, c, d = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    t = np.linspace(0, 1, b - a)[:, None, None]
    z[a:b, c:d] = flou(z[a - 1, c:d], 12, 0)[None] * (1 - t) + flou(z[b, c:d], 12, 0)[None] * t
    for _ in range(tours):
        s = z[a - 1:b + 1, c - 1:d + 1]
        z[a:b, c:d] = (s[:-2, 1:-1] + s[2:, 1:-1] + s[1:-1, :-2] + s[1:-1, 2:]) / 4
    doux = flou(z, 25, 1)
    prof = np.minimum(np.minimum(np.arange(b - a), np.arange(b - a)[::-1])[:, None] / 8,
        np.minimum(np.arange(d - c), np.arange(d - c)[::-1])[None] / 40)
    w = np.clip(prof, 0, 1)[..., None]
    z[a:b, c:d] = z[a:b, c:d] * (1 - w) + doux[a:b, c:d] * w
    return z


def courbe(points, deg=2):
    c = np.polyfit([p[0] for p in points], [p[1] for p in points], deg)
    return lambda x: np.polyval(c, x)


# ================= Récompense du jour =================
DX, DY = 34, 13  # décalage du fond dans la maquette
JL = 802
fond = np.concatenate([lit("jour", "jour_fond_gauche.png"), lit("jour", "jour_fond_droite.png")], axis=1)


def planche(src, x0, x1, haut, bas, n, zone, joints, force, accent=None):
    """Redresse la planche entre haut(x) et bas(x), efface le texte (zone), remet les veines, renvoie l'image."""
    out = src.copy()
    xs = np.arange(x0, x1)
    v = np.linspace(0, 1, n)
    H, B = haut(xs), bas(xs)
    Y = H[None] + v[:, None] * (B - H)[None]
    yi = np.floor(Y).astype(int)
    f = (Y - yi)[..., None]
    rect = src[yi, xs[None], :3] * (1 - f) + src[yi + 1, xs[None], :3] * f
    if accent:  # accent qui mord sur le bord : on prolonge le bord de chaque côté
        a, b, r0, r1 = accent
        u = np.linspace(0, 1, b - a)[None, :, None]
        rect[r0:r1, a - x0:b - x0] = rect[r0:r1, a - x0 - 1][:, None] * (1 - u) + rect[r0:r1, b - x0][:, None] * u
    m = np.zeros(rect.shape[:2], bool)
    m[zone[2]:zone[3], zone[0] - x0:zone[1] - x0] = True
    z = diffuse(rect, m)
    dt = detail(zone[3] - zone[2], zone[1] - zone[0], joints, force)
    z[zone[2]:zone[3], zone[0] - x0:zone[1] - x0] *= dt[..., None]
    for i, x in enumerate(xs):  # retour sur la courbe
        ys = np.arange(int(np.ceil(H[i])), int(B[i]) + 1)
        q = (ys - H[i]) / (B[i] - H[i]) * (n - 1)
        a = np.clip(np.floor(q).astype(int), 0, n - 2)
        w = (q - a)[:, None]
        change = m[:, i] | ((xs[i] >= accent[0]) & (xs[i] < accent[1]) & (np.arange(n) >= accent[2]) & (np.arange(n) < accent[3]) if accent else False)
        garde = change[a] | change[a + 1]
        out[ys[garde], x, :3] = (z[a, i] * (1 - w) + z[a + 1, i] * w)[garde]
        out[ys[garde], x, 3] = 1
    return out


haut_j = courbe([(490, 78), (520, 74), (560, 67), (600, 65), (640, 61), (680, 59), (720, 58), (800, 56), (880, 56), (920, 57),
    (960, 59), (1000, 61), (1040, 63), (1080, 66), (1120, 70), (1160, 76), (1200, 82)], 4)
bas_j = courbe([(420, 201), (560, 187), (820, 171.5), (1060, 180), (1250, 199)])
j2 = planche(jour, 436, 1250, haut_j, bas_j, 120, (446, 1238, 27, 115), [0, 0.62, 1], 1.0, accent=(508, 552, 10, 27))
# ruban « SÉRIE DE 7 JOURS »
haut_r = courbe([(640, 205), (830, 199), (1050, 203)])
bas_r = courbe([(640, 275), (830, 272), (1050, 276)])
j2 = planche(j2, 618, 1058, haut_r, bas_r, 76, (628, 1048, 9, 72), [0, 1], 0.9, accent=(656, 704, 5, 9))
# baguette du haut : copie de celle du bas, posée sous le contour noir, d'une équerre à l'autre (cadre fermé)
xs = np.arange(436, 1240)
lum = jour[..., :3].mean(axis=2)
bords = []
for x in xs:  # début du reflet clair de la baguette du bas
    y0 = int(round(bas_j(x))) - 5
    bords.append(y0 + 1 + np.argmax(np.diff(lum[y0:y0 + 11, x])))
ligne = np.poly1d(np.polyfit(xs, bords, 4))


def lire(x, y):
    n = int(np.floor(y))
    return jour[n, x, :3] * (1 - (y - n)) + jour[n + 1, x, :3] * (y - n)


def voisine(x):
    """Colonne où le bas de la baguette n'est pas caché par le ruban."""
    if not 572 <= x <= 1100:
        return x
    k = (x - 572) % 240
    return 570 - (k if k < 120 else 240 - k)


G0, G1, EPB = 456, 1218, 20  # bouts (contre les équerres) et épaisseur
for x in range(G0, G1):
    h = haut_j(x) + 3.5
    w = min(1, (x - G0 + 1) / 3, (G1 - x) / 3)
    for y in range(int(h) - 1, int(h) + EPB + 9):
        c, n = np.zeros(3), 0
        for s in (-0.375, -0.125, 0.125, 0.375):
            k = y + s - h
            if k < 0:
                c += j2[y, x, :3] if k < -1 else np.array([0.12, 0.05, 0.03])
            elif k < EPB:
                v = voisine(x) if k >= 11 else x
                c += lire(v, ligne(v) + k)
            else:  # filet sombre puis ombre douce sur la planche
                o = k - EPB
                c += j2[y, x, :3] * (0.22 if o < 1.5 else 1 - 0.45 * np.exp(-(o - 1.5) / 2.5))
        j2[y, x, :3] = c / 4 * w + j2[y, x, :3] * (1 - w)
        j2[y, x, 3] = max(j2[y, x, 3], 1 if y >= h else 0)
l = fond.shape[1]
fond2 = fond.copy()
bloc = j2[DY:DY + 280, DX:DX + l]
fond2[10:280, 410 - 0:1210] = np.where((jour[DY + 10:DY + 280, DX + 410:DX + 1210, 3:] > 0.5), bloc[10:280, 410:1210], fond[10:280, 410:1210])
# sous la bande des titres, on garde le fond actuel (cartes nettoyées)
fond2[262:280] = fond[262:280]
ecrit(fond2[:, :JL], "jour", "jour_fond_gauche_v2.png")
ecrit(fond2[:, JL:], "jour", "jour_fond_droite_v2.png")

# ================= Passe de combat =================
PL = 821
p = np.concatenate([lit("passe", "passe_fond_gauche.png"), lit("passe", "passe_fond_droite.png")], axis=1)
q = p.copy()
haut_p = courbe([(510, 40), (550, 36), (590, 33), (630, 30), (670, 29), (710, 28), (790, 28), (870, 28), (910, 29), (950, 29),
    (990, 30), (1030, 31), (1070, 33), (1110, 36), (1150, 40), (1190, 43)], 4)
bas_p = courbe([(466, 144), (530, 137), (835, 124), (1148, 137), (1212, 144)])
EP = 25  # épaisseur du bord
# bord du haut : profil relevé au centre, là où il est encore intact
prof = np.array([np.median([p[int(round(haut_p(x))) + k, x, :3] for x in range(660, 1000)], axis=0) for k in range(19)])
face = prof[12:18].mean(axis=0)
# bois : profil vertical relevé sur les deux bouts intacts
def bout(x0, x1):
    cols = []
    for x in range(x0, x1):
        a, b = haut_p(x) + EP, bas_p(x) - 2
        y = np.linspace(a, b, 80).round().astype(int)
        cols.append(p[y, x, :3])
    return np.median(cols, axis=0)
bg, bd = flou(bout(462, 483), 4, 0), flou(bout(1200, 1216), 4, 0)
pg = (bg + bd) / 2
pg[:] = pg[12:70].mean(axis=0) * 0.6 + pg * 0.4
v = np.linspace(0, 1, 80)
pg *= (0.62 + 0.38 * np.clip(v / 0.14, 0, 1))[:, None]  # ombre sous le bord
X0, X1 = 485, 1198
larg = X1 - X0
dt = detail(80, larg, [0, 0.55, 1], 1.0)
gr = 1 + 0.03 * bruit(1, larg, 40, 1)[0]
# teinte du bord : suit, colonne par colonne, la partie intacte (au-dessus de y = 49)
teinte = np.ones((larg, 3))
for x in range(X0, X1):
    k = np.arange(44, 48) - haut_p(x)
    k = np.clip(k, 5, 18).round().astype(int)
    teinte[x - X0] = p[44:48, x, :3].mean(axis=0) / prof[k].mean(axis=0)
teinte = np.clip(flou(teinte, 30, 0), 0.6, 1.2)


def couleur(x, y):
    """Couleur de la planche au point (x, y), y réel ; None = on garde l'image."""
    i, a, b = x - X0, haut_p(x) + EP, bas_p(x) - 2
    if y < a:
        k = y - haut_p(x)
        if k < 17:
            c = prof[int(np.clip(k, 0, 18))]
        elif k < 22:
            c = face * 0.55
        else:
            c = face * 0.20
        return c * teinte[i] * gr[i]
    r = np.clip((y - a) / (b - a) * 79, 0, 78.999)
    n, f = int(r), r - int(r)
    lum = 1.0 + 0.10 * np.cos((x - 841) / 360 * np.pi / 2)
    return (pg[n] * dt[n, i] * (1 - f) + pg[n + 1] * dt[n + 1, i] * f) * lum


for x in range(X0, X1):
    for y in range(49, 136):
        metal = x < 495 - (y - 46) * 0.2 or x > 1187 + (y - 46) * 0.2
        if y < haut_p(x) + EP and metal:
            continue
        if y >= 127 and (535 < x < 1138 or p[y, x, 2] > 0.30 and x < 1160):
            continue  # le ruban de la saison et ses équerres
        if y > bas_p(x) - 2:
            continue
        c = np.mean([couleur(x, y + s) for s in (-0.375, -0.125, 0.125, 0.375)], axis=0)
        w = min(1, (x - X0 + 1) / 12, (X1 - x) / 12)
        voisin = p[y, X0 - 2 if x < 841 else X1 + 2, :3]
        q[y, x, :3] = c * w + voisin * (1 - w)
        q[y, x, 3] = 1
u = np.linspace(0, 1, 9)[None, :, None]  # petit trait noir au bout droit de la planche
q[88:112, 1194:1203] = q[88:112, 1193][:, None] * (1 - u) + q[88:112, 1203][:, None] * u
for y in range(137, 145):  # petit point noir sur le ruban
    u = np.linspace(0, 1, 16)[:, None]
    q[y, 870:886] = p[y, 869] * (1 - u) + p[y, 886] * u
# veines sur le ruban de la saison
q[146:186, 592:1088, :3] *= detail(40, 496, [0, 1], 0.8)[..., None]

# ---------- Barre du bas : « PRÊT / RÉCUPÉRER » et sa lueur retirés ----------
def rail(y0, y1):
    """Cadre de fer sous la lueur : morceaux intacts voisins, en miroir."""
    GA, MI, DR = 372, 545, 716
    for x in range(GA, DR):
        gauche, droite = p[y0:y1, 2 * GA - x if 2 * GA - x > 120 else 120], p[y0:y1, min(2 * DR - x, 900)]
        w = np.clip((x - MI) / 24 + 0.5, 0, 1)
        q[y0:y1, x] = gauche * (1 - w) + droite * w
rail(676, 722)
rail(822, 856)
prof_b = np.median(p[721:823, 101:110, :3], axis=1)
prof_b = flou(prof_b, 2, 0)
dt = detail(102, 560, [0, 1], 0.7)
for x in range(374, 934):
    w = min(1, (x - 373) / 8)
    c = prof_b * dt[:, x - 374][:, None]
    q[721:823, x, :3] = c * w + q[721:823, x, :3] * (1 - w)
    q[721:823, x, 3] = 1
# bout droit : miroir du bout gauche, intact
for x in range(905, 953):
    w = min(1, (x - 904) / 8)
    q[719:825, x] = p[719:825, 1025 - x] * w + q[719:825, x] * (1 - w)
u = np.linspace(0, 1, 9)[:, None, None]  # restes d'accents sous « RÉCUPÉRÉ »
q[749:758, 236:338] = p[749, 236:338][None] * (1 - u) + p[757, 236:338][None] * u
ecrit(q[:, :PL], "passe", "passe_fond_gauche_v2.png")
ecrit(q[:, PL:], "passe", "passe_fond_droite_v2.png")
