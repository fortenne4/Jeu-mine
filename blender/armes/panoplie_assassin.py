"""Tenue de l'Assassin (id Assassin) : pack payant d'entrée « assassin de la Renaissance » (création originale).

Capuche (casque), tunique avec cape courte (plastron), jambières (pantalon + hautes bottes) et une DAGUE, en
primitives Roblox (Part bloc / WedgePart), même contrat que les pièces des minerais. Script autonome : il recharge
les helpers des scripts existants (armures_minerais.py, casques_minerais.py, epees_minerais.py) SANS les modifier
(lecture du source, appel final retiré, exec), comme panoplie_neant_celeste.py.

Génère :
  src/partage/ArmuresVoxels/CasqueAssassin.lua, PlastronAssassin.lua, JambieresAssassin.lua
  src/partage/ArmesVoxels/EpeeAssassin.lua (la dague ; même contrat que les épées)
  previews/armes/panoplies/Assassin/ : SetAssassin.png (600x700, cadrage de SetNeantite.png), Casque.png,
      Plastron.png, Plastron_dos.png, Jambieres.png, Epee.png (gros plans 3/4, fond sombre).

blender -b --factory-startup --python blender/armes/panoplie_assassin.py [-- --controle]

Repères : Casque = centre de la tête R15 ; Plastron = centre de l'UpperTorso ; Jambières = entre les jambes au
genou (JambeG / JambeD) ; Dague = Poignee (centre de la prise, lame vers +Y). Devant = -Z, haut = +Y, droite = +X.
Contraintes : rien ne dépasse |x| > 1.02 sous l'épaule sur le plastron (les bras pendent à x = ±1..2) ; la cape et
les pans de la tunique s'arrêtent au-dessus des genoux et sont décollés du dos (les jambes passent dessous).
"""
import math, os, sys, random, re

ICI = os.path.dirname(os.path.abspath(__file__))
_JEU = os.path.abspath(os.path.join(ICI, '..', '..'))


def _source(nom):
    src = open(os.path.join(ICI, nom), encoding='utf8').read()
    return src.rsplit('\nmain()', 1)[0]


# ---- helpers plastron / jambières / rendu (armures_minerais.py) chargés dans CE module
exec(compile(_source('armures_minerais.py'), os.path.join(ICI, 'armures_minerais.py'), 'exec'), globals())

# ---- helpers de coque de casque (casques_minerais.py) : panneau, dome, murs, lames...
_SRC_C = _source('casques_minerais.py')
_deb, _fin = _SRC_C.index('def panneau('), _SRC_C.index('def gemme(')
exec(compile(_SRC_C[_deb:_fin], 'casques_minerais.py', 'exec'), globals())
C_NS = {'__name__': 'casques_minerais_ns', '__file__': os.path.join(ICI, 'casques_minerais.py')}
exec(compile(_SRC_C, os.path.join(ICI, 'casques_minerais.py'), 'exec'), C_NS)

# ---- classe Epee (epees_minerais.py), échelle 1 (cotes en studs)
E_NS = {'__name__': 'epees_minerais_ns', '__file__': os.path.join(ICI, 'epees_minerais.py')}
exec(compile(open(os.path.join(ICI, 'epees_minerais.py'), encoding='utf8').read(),
             os.path.join(ICI, 'epees_minerais.py'), 'exec'), E_NS)
E_NS['ECHELLE'] = 1.0
Epee = E_NS['Epee']

ID = 'Assassin'
SCRIPT = 'blender/armes/panoplie_assassin.py'
TITRE = "Tenue de l'Assassin (pack payant)"
D_OUT = os.path.join(_JEU, 'previews', 'armes', 'panoplies', ID)

# ================================================================== palette
#  clé : (matériau Roblox, rgb, reflectance, metal, rugosité, émission)
MATS = {
    'blanc': ('Fabric', (226, 220, 206), 0, 0, 0.85, 0),      # blanc cassé
    'blanc2': ('Fabric', (204, 197, 182), 0, 0, 0.9, 0),
    'blanc3': ('Fabric', (240, 236, 226), 0, 0, 0.85, 0),
    'rouge': ('Fabric', (148, 22, 30), 0, 0, 0.8, 0),          # rouge profond
    'rouge2': ('Fabric', (116, 15, 23), 0, 0, 0.85, 0),
    'rouge3': ('Fabric', (172, 34, 40), 0, 0, 0.8, 0),
    'cuir': ('Fabric', (66, 42, 28), 0, 0, 0.75, 0),           # cuir brun foncé
    'cuir2': ('Fabric', (90, 59, 38), 0, 0, 0.7, 0),
    'cuirF': ('Fabric', (42, 27, 19), 0, 0, 0.8, 0),
    'sangle': ('Fabric', (108, 72, 44), 0, 0, 0.7, 0),         # sangles brunes plus claires
    'argent': ('Metal', (204, 208, 216), 0.2, 0.9, 0.28, 0),   # acier argent
    'argent2': ('Metal', (148, 152, 162), 0.15, 0.9, 0.35, 0),
    'ombre': ('SmoothPlastic', (9, 8, 11), 0, 0, 1.0, 0),      # visage dans l'ombre
    'yeux': ('Neon', (255, 72, 52), 0, 0, 0.3, 2),
    'gemme': ('SmoothPlastic', (190, 24, 36), 0.2, 0, 0.15, 0),
    'pantalon': ('Fabric', (48, 44, 50), 0, 0, 0.9, 0),        # pantalon sombre
    'pantalon2': ('Fabric', (36, 33, 38), 0, 0, 0.9, 0),
    'semelle': ('Fabric', (26, 20, 16), 0, 0, 0.9, 0),
}
LUM_YEUX = (255, 70, 50)


def plume(nom, cle, c, n, up, L, w=0.035, ep=0.03, cle_tige=None, angle=0, largeur=None):
    """Plume stylisée (blason inventé) : vexille pleine en amande (2 triangles par côté), tige contrastée,
    petite encoche ; dans le plan de normale n, inclinée de angle degrés."""
    R = repere(n, up) @ rot('Z', angle)
    X, Y, N = R.col[0], R.col[1], R.col[2]
    c = Vector(c)
    wm = largeur if largeur is not None else L * 0.2
    bas, haut = c - Y * (L / 2), c + Y * (L / 2)
    a = bas + Y * (L * 0.18)
    for s in (1, -1):
        m = bas + Y * (L * 0.52) + X * (s * wm)
        triangle(nom, cle, a, haut, m, ep, N)
    # encoche (barbes séparées) sur un côté
    q = bas + Y * (L * 0.42) - X * (wm * 0.55)
    barre(nom, cle_tige or cle, q, q + X * (-wm * 0.5) + Y * (-L * 0.1), w * 0.7, ep * 1.4, N, ext=0)
    barre(nom, cle_tige or cle, bas + N * (ep * 0.3), haut - Y * (L * 0.1) + N * (ep * 0.3), w, ep, N, ext=0)


# ================================================================== CAPUCHE (casque)
# coque un peu plus ample qu'un heaume (tissu) : on redéfinit le gabarit utilisé par pd() / pm()
CX, CY, CZ = 0.0, 0.1, 0.02
RX, RY, RZ = 0.8, 0.92, 0.84
DR = 0.06


def capuche_cowl(c, yh, h, dr, tilt, larg, cle, liser=True):
    """Pan de tissu qui tombe sur le haut du dos (sous la capuche), liseré rouge en bas."""
    n0 = normale(c)
    t = math.radians(tilt)
    bas = (-UP * math.cos(t) + n0 * math.sin(t))
    nn = (n0 * math.cos(t) + UP * math.sin(t))
    haut = pm(c, yh, dr)
    w = 2 * (RX + dr + 0.05) * math.sin(math.radians(larg / 2))
    R = repere(nn, -bas)
    piece('Pelerine', cle, (w, h, 0.07), haut + bas * (h / 2) - nn * 0.035, jit(R, 1))
    if liser:
        piece('Liseré', 'rouge', (w * 1.01, 0.05, 0.08), haut + bas * (h - 0.03) - nn * 0.03, R)


def casque():
    global P, RND
    P = []
    RND = random.Random(11)
    blancs = ['blanc', 'blanc3', 'blanc', 'blanc2']
    FACE = (-30, 0, 30)

    def coque(c, b):
        if b == 'cap':
            return 'blanc'
        return RND.choice(blancs)
    dome(coque, ep=0.09, j=0.3, dr=DR, lats=(0, 22, 44, 64, 80))
    murs(lambda c, r: None if c in FACE else RND.choice(blancs), (0.1, -0.24, -0.6), ep=0.09, j=0.5, dr=DR)
    # ---- visière de tissu : le bord de la capuche avance au-dessus du visage et descend en pointe au
    #      milieu (bec) ; le visage reste dans l'ombre
    TH = 29
    BORD = {-45: (0.24, 0.1), -20: (0.15, 0.19), 0: (-0.02, 0.27), 20: (0.15, 0.19), 45: (0.24, 0.1)}

    def bord(th, plus=0.0):
        y, va = BORD[th]
        return pm(th, y, DR + va + plus)
    ths = sorted(BORD)
    for th0, th1 in zip(ths, ths[1:]):
        cle = 'blanc3' if abs(th0 + th1) < 30 else 'blanc'
        panneau('Visiere', cle, bord(th0), bord(th1), pm(th0, 0.46, DR), pm(th1, 0.46, DR), 0.08, 0.2)
        p0, p1 = bord(th0, 0.02), bord(th1, 0.02)
        nm = normale((th0 + th1) / 2)
        barre('Ourlet', 'blanc3', p0, p1, 0.1, 0.11, nm, ext=0.06)
        barre('Liseré', 'rouge', p0 + V(0, -0.065, 0.02), p1 + V(0, -0.065, 0.02), 0.045, 0.08, nm, ext=0.05)
    # joues : la coque se ferme de part et d'autre du visage ; le bord descend en biais jusqu'au menton
    for s in (1, -1):
        for y0, y1 in ((0.1, -0.24), (-0.24, -0.6)):
            panneau('Joue', RND.choice(blancs), pm(s * 45, y1, DR), pm(s * TH, y1, DR), pm(s * 45, y0, DR),
                    pm(s * TH, y0, DR), 0.09, 0.4)
        haut, bas = pm(s * 34, 0.2, DR + 0.15), pm(s * TH, -0.6, DR + 0.02)
        triangle('Joue', 'blanc', pm(s * 47, 0.24, DR), haut, bas, 0.08, normale(s * 42))
        barre('Ourlet', 'blanc3', haut, bas, 0.09, 0.1, normale(s * 33), ext=0.0)
        barre('Liseré', 'rouge', haut + V(-s * 0.06, -0.06, 0.03), bas + V(-s * 0.06, 0.02, 0.03), 0.04, 0.07,
              normale(s * 33), ext=0.0)
    # visage dans l'ombre + deux petits yeux lumineux
    piece('Ombre', 'ombre', (0.96, 1.0, 0.05), V(0, -0.1, -0.63))
    for s in (1, -1):
        piece('Yeux', 'yeux', (0.13, 0.045, 0.03), V(s * 0.17, -0.04, -0.665), E(rz=s * 14),
              tag='lumiere' if s == 1 else None)
    # dos : la capuche retombe sur le haut du dos (pèlerine) + pointe de tissu au milieu
    for c in (120, 150, 180, -150, -120):
        capuche_cowl(c, -0.46, 0.36, DR + 0.05, -8, 34, RND.choice(['blanc', 'blanc3']))
    # pointe de tissu triangulaire sur la nuque, bordée de rouge
    triangle('Pointe', 'rouge', V(-0.34, -0.26, 0.99), V(0.34, -0.26, 0.99), V(0, -0.98, 1.0), 0.04, V(0, 0, 1))
    triangle('Pointe', 'blanc3', V(-0.28, -0.24, 1.03), V(0.28, -0.24, 1.03), V(0, -0.88, 1.04), 0.04, V(0, 0, 1))
    # devant : plastron de tissu en V sous le menton, fermé par un médaillon d'acier (plume, blason inventé)
    for s in (1, -1):
        p01 = V(s * 0.56, -0.5, -0.74)
        p11 = V(s * 0.03, -0.52, -0.8)
        p00 = V(s * 0.6, -0.72, -0.78)
        p10 = V(s * 0.03, -0.9, -0.84)
        panneau('Pelerine', 'blanc3' if s > 0 else 'blanc', p00, p10, p01, p11, 0.07, 0.5)
        barre('Liseré', 'rouge', p00 + V(0, 0.02, -0.04), p10 + V(0, 0.03, -0.04), 0.05, 0.05, V(0, 0.3, -1), ext=0.04)
    fc = V(0, -0.78, -0.85)
    nf = V(0, 0.25, -1)
    losange('Fermoir', 'argent', fc, nf, 0.24, 0.06)
    losange('Fermoir', 'gemme', fc + nf.normalized() * 0.035, nf, 0.12, 0.04)
    return dict(MATS)


# ================================================================== TUNIQUE + CAPE (plastron)
def torse(x, y, out=0.0):
    """Point (et normale) sur le devant de la tunique (deux pans légèrement en V, arête au centre)."""
    s = 1 if x >= 0 else -1
    R = E(ry=-s * 8)
    c = V(s * 0.5, y, -0.565)
    u = (x - c.x) / R.col[0].x
    n = -R.col[2]
    return c + R.col[0] * u + n * (0.05 + out), n


def bande(nom, cle, a, b, w, ep, out=0.03, ext=0.0):
    """Barre posée sur le devant de la tunique, entre deux points (x, y)."""
    pa, na = torse(a[0], a[1], out)
    pb, nb = torse(b[0], b[1], out)
    barre(nom, cle, pa, pb, w, ep, (na + nb).normalized(), ext=ext)


def drape(nom, cles, c, R, w, h, ep, nplis=3, angle=9, j=1):
    """Panneau de tissu rigide plissé : nplis bandes verticales inclinées en zigzag (facettes)."""
    for k in range(nplis):
        u = (k + 0.5) / nplis - 0.5
        a = angle if k % 2 == 0 else -angle
        q = Vector(c) + R.col[0] * (u * w)
        piece(nom, cles[k % len(cles)], (w / nplis / math.cos(math.radians(angle)) + 0.01, h, ep), q,
              jit(R @ rot('Y', a), j))


def cape(s=-1):
    """Cape courte rouge sur l'épaule gauche (s = -1) : plaques rigides décollées du dos, ourlet en biseau."""
    # dessus de l'épaule (le tissu passe par-dessus) et pan avant fermé par une agrafe
    piece('Cape', 'rouge', (1.0, 0.1, 1.34), V(s * 0.52, 0.875, 0.02), E(rz=-s * 7))
    piece('Cape', 'rouge3', (0.9, 0.06, 1.36), V(s * 0.52, 0.94, 0.02), E(rz=-s * 7))
    p, n = torse(s * 0.71, 0.64, 0.06)
    Rf = repere(n, UP)
    drape('Cape', ['rouge', 'rouge2'], p, Rf, 0.6, 0.46, 0.07, nplis=2, angle=9)
    a, _ = torse(s * 0.41, 0.42, 0.06)
    b, _ = torse(s * 1.01, 0.42, 0.06)
    c, _ = torse(s * 1.01, 0.16, 0.06)
    triangle('Cape', 'rouge2', a, b, c, 0.07, n)
    # liseré crème : bord intérieur + ourlet en biseau
    bande('Liseré', 'blanc3', (s * 0.4, 0.87), (s * 0.4, 0.42), 0.05, 0.05, out=0.1, ext=0.03)
    q1, _ = torse(s * 0.4, 0.42, 0.1)
    q2, _ = torse(s * 1.0, 0.17, 0.1)
    barre('Liseré', 'blanc3', q1, q2, 0.05, 0.05, n, ext=0.03)
    # agrafe d'acier (losange + gemme) qui tient la cape
    ca, na = torse(s * 0.44, 0.5, 0.13)
    losange('Agrafe', 'argent', ca, na, 0.2, 0.06)
    losange('Agrafe', 'gemme', ca + na * 0.035, na, 0.1, 0.04)
    # arrière : 5 rangs de plaques plissées, de plus en plus décollées et larges
    yt, yb = 0.9, -1.6
    zt, zb = 0.69, 1.03
    rangs = 5
    h = (yt - yb) / rangs
    up = V(0, yt - yb, zt - zb).normalized()
    nrm = V(0, zb - zt, yt - yb).normalized()      # vers l'arrière (et un peu vers le haut)
    R = repere(nrm, up)
    for i in range(rangs):
        f = (i + 0.5) / rangs
        y = yt - h * (i + 0.5)
        z = zt + (zb - zt) * f
        w = 1.04 + 0.2 * f
        xc = s * (0.47 + 0.0 * f)
        drape('Cape', ['rouge', 'rouge2', 'rouge3'], V(xc, y, z), R, w, h + 0.03, 0.07, nplis=3, angle=10)
        # liseré crème du bord extérieur
        xe = xc + s * (w / 2 + 0.005)
        piece('Liseré', 'blanc3', (0.05, h + 0.03, 0.09), V(xe, y, z), R)
    # ourlet en biseau : plus long côté extérieur
    zb2 = zb + 0.01
    xin, xout = s * (0.47 - 0.62), s * (0.47 + 0.62)
    a, b, c = V(xin, yb, zb2), V(xout, yb, zb2), V(xout, yb - 0.26, zb2 + 0.04)
    triangle('Cape', 'rouge2', a, b, c, 0.07, V(0, 0, 1))
    barre('Liseré', 'blanc3', V(xin, yb + 0.02, zb2 + 0.03), V(xout, yb - 0.24, zb2 + 0.07), 0.05, 0.05, V(0, 0, 1), ext=0.02)
    piece('Liseré', 'blanc3', (0.05, 0.26, 0.09), V(xout + s * 0.005, yb - 0.13, zb2 + 0.02))
    # haut de la cape : bord roulé qui la relie à l'épaule
    barre('Cape', 'rouge3', V(s * 0.02, 0.9, 0.66), V(s * 1.0, 0.82, 0.66), 0.14, 0.12, V(0, 0.4, 1), ext=0.02)
    # blason brodé (plume crème) au milieu de la cape
    yc = yt - h * 1.45
    zc = zt + (zb - zt) * (1.45 / rangs) + 0.06
    plume('Blason', 'blanc3', V(s * 0.47, yc, zc), nrm, up, 0.86, w=0.05, ep=0.03, cle_tige='rouge2', angle=-s * 24,
          largeur=0.2)


@armure("Tunique de l'Assassin", "Jambières de l'Assassin")
def Assassin(t):
    M = dict(MATS)
    bl = alterne('blanc', 'blanc2', 'blanc3', 'blanc')
    if t == 'Plastron':
        # ---------------- sous-couche + pans de poitrine + ventre (tissu en couches)
        piece('Dessous', 'blanc2', (2.04, 1.68, 1.04), V(0, -0.06, 0))
        for s in (1, -1):
            plaque('Poitrine', bl, V(s * 0.5, 0.42, -0.565), E(ry=-s * 8), (1.0, 0.8, 0.1), 2)
            plaque('Ventre', bl, V(s * 0.5, -0.1, -0.565), E(ry=-s * 8), (0.98, 0.26, 0.1), 2)
            plaque('Ventre', bl, V(s * 0.5, -0.36, -0.575), E(ry=-s * 8, rx=4), (1.0, 0.26, 0.1), 2)
            # liserés rouges : bas de la poitrine, bas du ventre
            bande('Liseré', 'rouge', (s * 0.04, 0.03), (s * 0.98, 0.03), 0.05, 0.05)
        # encolure en V : chemise sombre + revers rouges ; le pan gauche croise jusqu'à la hanche droite
        triangle('Encolure', 'cuirF', torse(-0.36, 0.83, 0.02)[0], torse(0.36, 0.83, 0.02)[0],
                 torse(0, 0.28, 0.02)[0], 0.04, V(0, 0, -1))
        bande('Revers', 'rouge', (-0.38, 0.84), (0.0, 0.26), 0.09, 0.06, out=0.04, ext=0.04)
        bande('Revers', 'rouge', (0.38, 0.84), (0.02, 0.27), 0.09, 0.06, out=0.04, ext=0.04)
        bande('Revers', 'rouge', (0.0, 0.26), (0.34, -0.52), 0.08, 0.05, out=0.04, ext=0.04)
        bande('Revers', 'blanc3', (0.05, 0.24), (0.4, -0.52), 0.05, 0.04, out=0.06, ext=0.0)
        # col montant blanc (sous la capuche)
        piece('Col', 'blanc3', (1.36, 0.18, 0.12), V(0, 0.88, -0.66), E(rx=12))
        piece('Col', 'blanc3', (1.36, 0.18, 0.12), V(0, 0.88, 0.62), E(rx=-12))
        for s in (1, -1):
            piece('Col', 'blanc', (0.12, 0.18, 1.3), V(s * 0.7, 0.88, -0.02), E(rz=-s * 12))
        # ---------------- dos : dossière blanche + liserés
        plaque('Dos', bl, V(0, 0.36, 0.565), E(ry=180), (1.98, 0.84, 0.1), 2)
        plaque('Dos', bl, V(0, -0.24, 0.57), E(ry=180, rx=-4), (2.0, 0.56, 0.1), 2)
        piece('Liseré', 'rouge', (2.0, 0.05, 0.06), V(0, -0.06, 0.62))
        # ---------------- ceinture : large écharpe rouge plissée + ceinture de cuir + boucle à la plume
        for i, (y, cle, a) in enumerate(((-0.6, 'rouge3', 2), (-0.72, 'rouge', -3), (-0.84, 'rouge2', 2))):
            piece('Echarpe', cle, (2.06, 0.14, 1.16 + 0.02 * (i % 2)), V(0, y, 0), E(rz=a * 0.6, rx=a))
        piece('Ceinture', 'cuir', (2.08, 0.1, 1.2), V(0, -0.63, 0))
        for x in (-0.86, -0.55, 0.55, 0.86):
            losange('Rivets', 'argent2', V(x, -0.63, -0.605), V(0, 0, -1), 0.06, 0.03)
        # boucle : écusson d'acier en pointe, émail rouge, plume d'acier (blason inventé)
        bc = V(0, -0.68, -0.64)
        piece('Boucle', 'argent', (0.46, 0.34, 0.06), bc + V(0, 0.06, 0))
        triangle('Boucle', 'argent', bc + V(-0.23, -0.11, -0.03), bc + V(0.23, -0.11, -0.03), bc + V(0, -0.36, -0.03),
                 0.06, V(0, 0, -1))
        piece('Boucle', 'rouge2', (0.36, 0.26, 0.04), bc + V(0, 0.07, -0.025))
        triangle('Boucle', 'rouge2', bc + V(-0.18, -0.06, -0.055), bc + V(0.18, -0.06, -0.055), bc + V(0, -0.27, -0.055),
                 0.03, V(0, 0, -1))
        plume('Boucle', 'argent', bc + V(0, -0.03, -0.075), V(0, 0, -1), UP, 0.42, w=0.03, ep=0.03,
              cle_tige='argent2', angle=-30)
        # noeud de l'écharpe sur la hanche gauche + deux pans qui tombent devant la cuisse
        kn = V(-0.62, -0.74, -0.66)
        piece('Noeud', 'rouge3', (0.24, 0.22, 0.12), kn, E(rz=20))
        for dx, L, a, cle in ((-0.06, 0.66, 8, 'rouge'), (0.1, 0.5, -6, 'rouge2')):
            top = kn + V(dx, -0.06, -0.02)
            R = E(rz=a, rx=8)
            piece('Pans', cle, (0.16, L, 0.05), top - R.col[1] * (L / 2) + V(0, 0, -0.03), R)
            piece('Pans', 'blanc3', (0.17, 0.04, 0.06), top - R.col[1] * (L - 0.03) + V(0, 0, -0.03), R)
        # bourse de cuir sur la hanche droite
        pc = V(0.66, -0.8, -0.7)
        piece('Bourse', 'cuir', (0.3, 0.28, 0.14), pc)
        piece('Bourse', 'cuir2', (0.32, 0.12, 0.16), pc + V(0, 0.1, -0.01), E(rx=-10))
        losange('Bourse', 'argent', pc + V(0, 0.05, -0.095), V(0, 0, -1), 0.06, 0.03)
        # ---------------- pans de la tunique sous l'écharpe (avant : courts ; arrière : jusqu'au-dessus du genou)
        for s in (1, -1):
            # devant : doublure rouge plus longue + pan blanc ourlé de rouge
            piece('Pans', 'rouge2', (0.84, 0.56, 0.05), V(s * 0.47, -1.17, -0.585), E(rx=9))
            piece('Pans', bl(), (0.88, 0.48, 0.07), V(s * 0.48, -1.12, -0.63), E(rx=9))
            piece('Liseré', 'rouge', (0.9, 0.05, 0.08), V(s * 0.48, -1.35, -0.665), E(rx=9))
            piece('Liseré', 'rouge', (0.05, 0.48, 0.08), V(s * 0.065, -1.12, -0.645), E(rx=9))
            # arrière : basques fendues, doublure rouge visible à l'ourlet
            R = E(rx=-12)
            top = V(s * 0.48, -0.9, 0.62)
            L = 0.86
            ctr = top - R.col[1] * (L / 2)
            piece('Basques', bl(), (0.9, L, 0.07), ctr, R)
            piece('Basques', 'rouge2', (0.86, 0.12, 0.05), top - R.col[1] * (L + 0.04) - R.col[2] * 0.02, R)
            piece('Liseré', 'rouge', (0.92, 0.05, 0.09), top - R.col[1] * (L - 0.02), R)
            piece('Liseré', 'rouge', (0.05, L, 0.09), ctr + R.col[0] * (-s * 0.43), R)
        # ---------------- épaulière de cuir (épaule droite) : 3 lames, bord rouge, rivets d'acier
        s = 1
        piece('Epauliere', 'cuir', (1.0, 0.16, 1.24), V(1.05, 0.95, 0), E(rz=-8))
        piece('Epauliere', 'cuir2', (0.7, 0.14, 1.2), V(1.62, 0.91, 0), jit(E(rz=-24), 1))
        piece('Epauliere', 'cuir', (0.46, 0.14, 1.16), V(1.98, 0.7, 0), jit(E(rz=-52), 1))
        piece('Epauliere', 'rouge', (0.08, 0.06, 1.18), V(2.12, 0.53, 0), E(rz=-52))
        piece('Epauliere', 'cuirF', (0.1, 0.2, 1.26), V(1.36, 0.99, 0), E(rz=-14))
        for z in (-0.46, 0.0, 0.46):
            losange('Rivets', 'argent', V(1.62, 0.99, z) + E(rz=-24).col[1] * 0.0, E(rz=-24).col[1], 0.08, 0.04)
            losange('Rivets', 'argent2', V(2.03, 0.76, z), E(rz=-52).col[1], 0.07, 0.04)
        # médaillon d'acier sur l'épaulière (plume)
        mc = V(1.12, 1.04, -0.05)
        nm = E(rz=-8).col[1]
        losange('Medaillon', 'argent', mc, nm, 0.34, 0.05, up=V(0, 0, -1))
        losange('Medaillon', 'rouge2', mc + nm * 0.03, nm, 0.24, 0.03, up=V(0, 0, -1))
        plume('Medaillon', 'argent', mc + nm * 0.05, nm, V(0, 0, -1), 0.24, w=0.025, ep=0.025, cle_tige='argent2', angle=-30)
        # ---------------- baudrier de cuir : épaulière -> hanche gauche, boucle d'acier + dagues de lancer
        bande('Baudrier', 'sangle', (0.7, 0.86), (0.0, 0.2), 0.16, 0.05, out=0.07, ext=0.08)
        bande('Baudrier', 'sangle', (0.0, 0.2), (-0.9, -0.5), 0.16, 0.05, out=0.07, ext=0.08)
        bq, nq = torse(0.42, 0.59, 0.11)
        d = (torse(0.0, 0.2)[0] - torse(0.7, 0.86)[0]).normalized()
        Rq = repere(nq, d)
        piece('Boucle', 'argent', (0.22, 0.2, 0.04), bq, Rq)
        piece('Boucle', 'sangle', (0.16, 0.12, 0.05), bq + nq * 0.005, Rq)
        piece('Boucle', 'argent', (0.03, 0.14, 0.05), bq + nq * 0.01, Rq)
        for k, (x, y) in enumerate(((-0.28, -0.03), (-0.5, -0.2))):
            q, nq2 = torse(x, y, 0.13)
            Rk = repere(nq2, d)
            piece('Etui', 'cuirF', (0.24, 0.1, 0.05), q, Rk)           # passant
            # petite dague de lancer : lame d'acier vers le haut-droite, manche noir
            perp = Rk.col[0] * -1
            barre('Lancer', 'argent', q + perp * 0.02, q + perp * 0.24, 0.07, 0.03, nq2, ext=0)
            tente('Lancer', 'argent', q + perp * 0.24, perp, 0.1, 0.03, 0.07, nq2, rot('Y', 90))
            barre('Lancer', 'cuirF', q - perp * 0.02, q - perp * 0.17, 0.045, 0.04, nq2, ext=0)
        # ---------------- cape courte rouge (épaule gauche)
        cape(-1)
    else:
        # ---------------- pantalon sombre matelassé (bandes verticales) + sangle de cuisse et étui de dague
        piece('Pantalon', 'pantalon', (1.04, 1.06, 1.04), V(CJ, 0.47, 0))
        for k, dx in enumerate((-0.31, 0.0, 0.31)):
            piece('Pantalon', 'pantalon2' if k % 2 else 'pantalon', (0.29, 0.78, 0.05), V(CJ + dx, 0.55, -0.53),
                  jit(I3, 0.6))
        for k, dz in enumerate((-0.24, 0.1)):
            piece('Pantalon', 'pantalon2' if k % 2 == 0 else 'pantalon', (0.05, 0.78, 0.3), V(CJ + 0.53, 0.55, dz),
                  jit(I3, 0.6))
        piece('Sangles', 'sangle', (1.09, 0.09, 1.09), V(CJ, 0.66, 0), E(rz=-4))
        piece('Boucle', 'argent', (0.04, 0.14, 0.13), V(CJ + 0.565, 0.68, -0.22))
        piece('Boucle', 'sangle', (0.05, 0.07, 0.07), V(CJ + 0.57, 0.68, -0.22))
        ec = V(CJ + 0.57, 0.4, 0.14)
        Re = E(rx=-14)
        piece('Etui', 'cuir', (0.08, 0.5, 0.18), ec, Re)
        piece('Etui', 'argent2', (0.09, 0.06, 0.19), ec - Re.col[1] * 0.25, Re)
        piece('Etui', 'cuirF', (0.07, 0.2, 0.08), ec + Re.col[1] * 0.34, Re)
        piece('Etui', 'argent', (0.12, 0.04, 0.14), ec + Re.col[1] * 0.25, Re)
        losange('Etui', 'argent', ec + Re.col[1] * 0.46, V(1, 0, 0), 0.08, 0.06)
        # ---------------- genouillère de cuir : plaque en écusson, aile extérieure, rivets, gemme
        kc = V(CJ, 0.1, -0.6)
        Rk = E(rx=-8)
        piece('Genouillere', 'sangle', (1.07, 0.08, 1.06), V(CJ, 0.02, 0.02))
        piece('Genouillere', 'cuirF', (0.46, 0.3, 0.12), kc, Rk)
        tente('Genouillere', 'cuirF', kc + V(0, 0.14, -0.01), V(0, 1, -0.15), 0.14, 0.48, 0.12, V(0, 0, -1))
        piece('Genouillere', 'cuirF', (0.52, 0.12, 0.12), kc + V(0, -0.19, -0.02), E(rx=6))
        piece('Genouillere', 'argent2', (0.5, 0.035, 0.13), kc + V(0, 0.13, -0.01), Rk)
        piece('Genouillere', 'cuir', (0.12, 0.34, 0.42), V(CJ + 0.55, 0.06, -0.3))
        losange('Genouillere', 'argent', kc + V(0, -0.01, -0.07), V(0, 0.12, -1), 0.1, 0.05)
        for dx in (-0.17, 0.17):
            losange('Rivets', 'argent2', kc + V(dx, -0.19, -0.09), V(0, 0, -1), 0.05, 0.03)
        losange('Rivets', 'argent2', V(CJ + 0.615, 0.06, -0.3), V(1, 0, 0), 0.07, 0.03)
        # ---------------- haute botte de cuir : tige, revers, liseré rouge, laçage, sangles bouclées
        piece('Botte', 'cuir', (1.04, 0.76, 1.06), V(CJ + 0.02, -0.6, 0))
        piece('Botte', 'cuir2', (1.1, 0.2, 1.12), V(CJ + 0.03, -0.18, 0), E(rx=-3))
        piece('Liseré', 'rouge', (1.11, 0.035, 1.13), V(CJ + 0.03, -0.29, 0), E(rx=-3))
        piece('Lacage', 'cuirF', (0.2, 0.5, 0.04), V(CJ + 0.01, -0.58, -0.54))
        for i, y in enumerate((-0.4, -0.52, -0.64, -0.76)):
            piece('Lacage', 'sangle', (0.22, 0.035, 0.03), V(CJ + 0.01, y, -0.565), E(rz=24 if i % 2 else -24))
        for y, a in ((-0.44, 5), (-0.74, -5)):
            piece('Sangles', 'sangle', (1.1, 0.08, 1.1), V(CJ + 0.02, y, 0), E(rz=a))
            piece('Boucle', 'argent', (0.04, 0.14, 0.13), V(CJ + 0.575, y + a * 0.004, -0.2))
            piece('Boucle', 'sangle', (0.05, 0.07, 0.07), V(CJ + 0.58, y + a * 0.004, -0.2))
        # ---------------- pied : cou-de-pied en pente, bout renforcé, garde d'acier, semelle et talon
        piece('Botte', 'cuir', (1.02, 0.16, 0.26), V(CJ + 0.01, -0.74, -0.62), forme='Coin')
        piece('Botte', 'cuirF', (1.04, 0.18, 0.3), V(CJ + 0.01, -0.87, -0.64))
        piece('Botte', 'argent2', (0.56, 0.05, 0.05), V(CJ + 0.01, -0.82, -0.8))
        piece('Semelle', 'semelle', (1.1, 0.07, 1.4), V(CJ + 0.01, -0.965, -0.13))
        piece('Semelle', 'semelle', (1.08, 0.14, 0.3), V(CJ + 0.02, -0.89, 0.42))
    return M


# ================================================================== DAGUE
def dague():
    e = Epee('Epee' + ID, "Dague de l'Assassin")
    e.coul('acier', 'Metal', (176, 182, 192), 0.2)
    e.coul('acierC', 'Metal', (214, 220, 228), 0.25)
    e.coul('acierF', 'Metal', (110, 114, 124), 0.1)
    e.coul('fil', 'Metal', (238, 242, 248), 0.3)
    e.coul('argent', 'Metal', (204, 208, 216), 0.2)
    e.coul('argentF', 'Metal', (140, 144, 154), 0.15)
    e.coul('cuir', 'Fabric', (60, 38, 26), 0)
    e.coul('lien', 'Fabric', (92, 16, 22), 0)
    e.coul('rubis', 'SmoothPlastic', (196, 26, 38), 0.2)
    e.coul('rubisC', 'SmoothPlastic', (236, 70, 76), 0.2)
    e.coul('braise', 'Neon', (255, 60, 50), 0)
    e.coul('ruban', 'Fabric', (148, 22, 30), 0)
    ep = 0.08
    y0, y1, yp = 0.6, 1.5, 2.0          # lame : 1.4 stud
    w = 0.3
    # lame à deux pans (clair / sombre), gorge centrale, fils argentés, pointe effilée
    e.facettes_lame(w, y0, y1, ep, 'acier', 'acierC')
    e.pointe('Pointe', 'acierC', 'acier', w, y1, yp - y1, ep)
    e.box('Gorge', 'acierF', 0.05, 0.78, ep + 0.02, 0, 1.02)
    e.seg('Gorge', 'acierF', 0, 1.41, 0, 1.62, 0.03, ep + 0.02)
    for s in (1, -1):
        e.box('Fil', 'fil', 0.03, y1 - y0, ep + 0.015, s * (w / 2 - 0.005), (y0 + y1) / 2)
        e.seg('Fil', 'fil', s * (w / 2 - 0.005), y1, s * 0.012, yp - 0.04, 0.03, ep + 0.015)
    # talon de lame (ricasso) gravé d'un petit losange rubis
    e.box('Ricasso', 'argent', 0.24, 0.14, ep + 0.04, 0, 0.66)
    e.box('Ricasso', 'rubis', 0.07, 0.07, ep + 0.06, 0, 0.66, 0, 45)
    # garde courte : quillons relevés vers la lame, bouts en losange, gemme au centre
    gy = 0.5
    e.box('Garde', 'argent', 0.34, 0.14, 0.2, 0, gy)
    e.box('Garde', 'argentF', 0.36, 0.04, 0.21, 0, gy - 0.075)
    for s in (1, -1):
        e.seg('Garde', 'argent', s * 0.14, gy, s * 0.36, gy + 0.08, 0.1, 0.16)
        e.seg('Garde', 'argent', s * 0.36, gy + 0.08, s * 0.44, gy + 0.2, 0.08, 0.14)
        e.box('Garde', 'argentF', 0.1, 0.1, 0.16, s * 0.45, gy + 0.23, 0, 45)
    e.losange('Gemme', 'rubis', 'rubisC', 0, gy, 0.14, 0.07, 0.07, 0.24)
    e.tri('Garde', 'argent', -0.08, 0, gy - 0.22, gy - 0.07, 0.17, 'hd')   # languette sur la poignée
    e.tri('Garde', 'argentF', 0, 0.08, gy - 0.22, gy - 0.07, 0.17, 'hg')
    # poignée de cuir lacée de rouge
    e.poignee('cuir', 'lien', -0.36, 0.42, larg=0.16, n=4, angle=26)
    # pommeau : bague, anneau, cristal rubis (porte la lueur), ruban rouge noué
    e.box('Pommeau', 'argent', 0.24, 0.08, 0.22, 0, -0.4)
    e.losange('Pommeau', 'argent', 'argentF', 0, -0.55, 0.26, 0.08, 0.1, 0.2, milieu=0.06)
    e.box('Cristal', 'braise', 0.05, 0.2, 0.235, 0, -0.55)
    e.box('Pommeau', 'rubis', 0.13, 0.13, 0.22, 0, -0.55, 0, 45)
    e.box('Anneau', 'argentF', 0.05, 0.12, 0.08, 0, -0.71)
    e.seg('Ruban', 'ruban', 0, -0.72, -0.12, -0.98, 0.07, 0.04)
    e.seg('Ruban', 'ruban', 0, -0.72, 0.08, -0.92, 0.06, 0.04)
    e.lueur = ((255, 60, 50), 4, 0.6)
    e.trail = (y0, yp)
    return e


# ================================================================== écriture des modules
def corriger_entete(chemin, rempl):
    txt = open(chemin, encoding='utf8').read()
    for a, b in rempl:
        txt = txt.replace(a, b)
    open(chemin, 'w', encoding='utf8', newline='\n').write(txt)


def ntri(ps):
    return sum(12 if p['forme'] == 'Bloc' else 8 for p in ps)


def generer_tout():
    global P
    stats = {}
    mats_c = casque()
    cles = {p['cle'] for p in P}
    mats_c = {k: v for k, v in mats_c.items() if k in cles}
    C_NS['P'] = P
    info = dict(nom="Capuche de l'Assassin", lumiere=(LUM_YEUX, 3, 0.4), particules=None)
    C_NS['ecrire_lua'](ID, info, mats_c)
    f = os.path.join(D_LUA, 'Casque%s.lua' % ID)
    corriger_entete(f, [('blender/armes/casques_minerais.py', SCRIPT),
                        ('casque de forge (maquette previews/minerais/maquette-casques-epees.png)', TITRE),
                        ('previews/armes/casques_minerais/Casque%s.png' % ID,
                         'previews/armes/panoplies/%s/Casque.png' % ID)])
    stats['Casque'] = (len(P) + 1, ntri(P))
    casque_ps = list(P)
    data = {}
    for t in ('Plastron', 'Jambieres'):
        mats = generer(ID, t)
        n, tri = ecrire_lua(ID, t, mats)
        stats[t] = (n, tri)
        data[(ID, t)] = (list(P), mats)
        dossier = 'jambieres_minerais' if t == 'Jambieres' else 'plastrons_minerais'
        corriger_entete(os.path.join(D_LUA, t + ID + '.lua'), [
            ('blender/armes/armures_minerais.py', SCRIPT),
            ("assorti(es) au casque et à l'épée du même minerai", TITRE),
            ('previews/armes/%s/%s%s.png' % (dossier, t, ID), 'previews/armes/panoplies/%s/%s.png' % (ID, t))])
    e = dague()
    f = os.path.join(D_EPEES, e.id + '.lua')
    open(f, 'w', encoding='utf8', newline='\n').write(e.luau(os.path.basename(__file__)))
    corriger_entete(f, [("-- Reproduit l'épée « %s » de previews/minerais/maquette-casques-epees.png." % e.nom,
                         '-- %s : %s, une dague (lame 1.4 stud). Aperçu : previews/armes/panoplies/%s/Epee.png'
                         % (e.nom, TITRE, ID))])
    ps_e, _ = lire_epee(ID)
    stats['Epee'] = (len(e.pieces), ntri(ps_e))
    return data, casque_ps, mats_c, stats


# ================================================================== rendus
def tete_ronde(off):
    """Tête R15 arrondie (comme le mesh Roblox) au lieu du cube du mannequin commun."""
    c = V(0, Y_TETE, 0) + off
    ps = [dict(nom='Tete', cle='mannequin', forme='Bloc', taille=V(*t), pos=c, R=I3)
          for t in ((1.2, 0.9, 0.9), (0.9, 1.2, 0.9), (0.9, 0.9, 1.2), (1.06, 1.06, 1.06))]
    construire_blender(ps, MAT_MANNEQUIN)


def set_assassin(data, off=V(0, 0, 0), dague_pos=V(2.55, 1.98, -0.3)):
    mannequin([n for n in MANNEQUIN if n != 'Tete'], off)
    tete_ronde(off)
    ps, mats = data[(ID, 'Plastron')]
    construire_blender(decaler(ps, off + V(0, Y_PLASTRON, 0)), mats, prefixe='P')
    ps, mats = data[(ID, 'Jambieres')]
    construire_blender(decaler(ps, off + V(0, Y_JAMBES, 0)), mats, prefixe='J')
    ps, mats = lire_casque(ID)
    construire_blender(decaler(ps, off + V(0, Y_TETE, 0)), mats, prefixe='C')
    # dague plantée dans le sol, pointe en bas, à droite du personnage
    ps, mats = lire_epee(ID)
    Rr = rot('Y', -30) @ rot('Z', 186)
    ps = [dict(p, pos=Rr @ p['pos'] + off + dague_pos, R=Rr @ p['R']) for p in ps]
    construire_blender(ps, mats, prefixe='E')


def lumieres_extra(sc):
    out = []
    for nom, e, depuis, col in (('rim_rouge', 2.4, (-1.0, 0.5, 0.9), (1.0, 0.45, 0.4)),
                                ('rim_froid', 1.6, (1.0, 0.3, 0.9), (0.7, 0.8, 1.0))):
        l = bpy.data.lights.new(nom, 'SUN'); l.energy = e; l.color = col; l.angle = math.radians(6)
        o = bpy.data.objects.new(nom, l); sc.collection.objects.link(o)
        o.rotation_euler = (-Vector(r2b(depuis))).to_track_quat('-Z', 'Y').to_euler()
        out.append(o)
    return out


def fond(sc, rgb, force):
    bg = sc.world.node_tree.nodes['Background']
    bg.inputs[0].default_value = rgb + (1,)
    bg.inputs[1].default_value = force


def main_assassin():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(D_OUT, exist_ok=True)
    data, casque_ps, mats_c, stats = generer_tout()
    sc, co, soleils = scene_rendu()
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    # 1. set complet (même cadrage / éclairage que SetNeantite.png)
    vider()
    set_assassin(data)
    vue(sc, co, os.path.join(D_OUT, 'Set%s.png' % ID), V(0.5, 2.7, 0), 12.5, res=(600, 700))
    if '--set' in sys.argv:
        return
    # 2. gros plans : fond sombre chaud, contre-jours rouge / froid
    extra = lumieres_extra(sc)
    fond(sc, (0.011, 0.009, 0.009), 2.0)
    vider()
    tete_ronde(V(0, -Y_TETE, 0))
    ps, mats = lire_casque(ID)
    construire_blender(ps, mats)
    vue(sc, co, os.path.join(D_OUT, 'Casque.png'), V(0, 0.0, -0.1), 5.6, oeil=(0.55, 0.22, -1.0), res=(800, 800))
    vider()
    mannequin(['Torse', 'Bassin', 'BrasD', 'BrasG'])
    tete_ronde(V(0, 0, 0))
    ps, mats = data[(ID, 'Plastron')]
    construire_blender(decaler(ps, V(0, Y_PLASTRON, 0)), mats)
    vue(sc, co, os.path.join(D_OUT, 'Plastron.png'), V(0, 3.0, 0), 8.6, res=(800, 800))
    vue(sc, co, os.path.join(D_OUT, 'Plastron_dos.png'), V(0, 2.8, 0), 8.6, oeil=(-0.7, 0.25, 1.0), res=(800, 800))
    vider()
    mannequin(['Bassin', 'JambeD', 'JambeG'])
    ps, mats = data[(ID, 'Jambieres')]
    construire_blender(decaler(ps, V(0, Y_JAMBES, 0)), mats)
    vue(sc, co, os.path.join(D_OUT, 'Jambieres.png'), V(0, 1.15, 0), 6.0, res=(800, 800))
    vider()
    ps, mats = lire_epee(ID)
    Rr = rot('Y', -30) @ rot('Z', -12)
    ps = [dict(p, pos=Rr @ p['pos'], R=Rr @ p['R']) for p in ps]
    construire_blender(ps, mats)
    vue(sc, co, os.path.join(D_OUT, 'Epee.png'), V(0.15, 0.62, 0), 4.6, oeil=(0.15, 0.12, -1.0), res=(640, 900))
    # vues de contrôle (face / profil / dos / dessous du set)
    if '--controle' in sys.argv:
        for o in extra:
            bpy.data.objects.remove(o, do_unlink=True)
        fond(sc, (0.012, 0.012, 0.014), 2.5)
        vider()
        set_assassin(data)
        dc = os.path.join(D_OUT, 'controle')
        os.makedirs(dc, exist_ok=True)
        for nom, oeil in (('face', (0, 0.1, -1)), ('profil', (1, 0.15, 0)), ('profilG', (-1, 0.15, 0)),
                          ('dos', (-0.4, 0.3, 1)), ('dessus', (0.3, 1.0, -0.5))):
            vue(sc, co, os.path.join(dc, nom + '.png'), V(0, 3.0, 0), 13, oeil=oeil, res=(600, 700))
    for k, (n, t) in stats.items():
        print('STAT_AS', k, 'parts', n, 'tris', t)


main_assassin()
