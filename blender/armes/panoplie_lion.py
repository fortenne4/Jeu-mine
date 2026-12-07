"""Panoplie du Général-lion (id Lion) : pack payant « général de guerre au lion », armure dorée ciselée.

Casque (heaume tête de lion rugissant, cornes d'ivoire, crinière rouge flamboyante), plastron (musculature
ciselée, tête de lion au centre, énormes épaulières, col de fourrure, cape rouge rigide portée par le plastron),
jambières (genouillères à tête de lion, revers de fourrure) et une grande lame dorée EpeeLion (le jeu la tient
dans chaque main). Primitives Roblox (Part bloc / WedgePart), même contrat que les pièces des minerais.

Script autonome : il recharge les helpers des scripts existants (armures_minerais.py, casques_minerais.py,
epees_minerais.py) SANS les modifier (lecture du source, appel final retiré, exec), comme
panoplie_neant_celeste.py.

Génère :
  src/partage/ArmuresVoxels/CasqueLion.lua, PlastronLion.lua, JambieresLion.lua
  src/partage/ArmesVoxels/EpeeLion.lua
  previews/armes/panoplies/Lion/ : SetLion.png (600x700, cadrage de SetNeantite.png, une lame de chaque côté),
      Casque.png, Plastron.png, Jambieres.png, Epee.png (gros plans 3/4, fond sombre).

blender -b --factory-startup --python blender/armes/panoplie_lion.py [-- --controle <dossier>]

Repères : Casque = centre de la tête R15 ; Plastron = centre de l'UpperTorso ; Jambières = entre les jambes au
genou (JambeG / JambeD) ; Épée = Poignee (centre de la prise, lame vers +Y). Devant = -Z, haut = +Y, droite = +X.
"""
import math, os, sys, random, re

ICI = os.path.dirname(os.path.abspath(__file__))
_JEU = os.path.abspath(os.path.join(ICI, '..', '..'))


def _source(nom):
    src = open(os.path.join(ICI, nom), encoding='utf8').read()
    return src.rsplit('\nmain()', 1)[0]


# ---- helpers plastron / jambières / rendu (armures_minerais.py) chargés dans CE module
exec(compile(_source('armures_minerais.py'), os.path.join(ICI, 'armures_minerais.py'), 'exec'), globals())

# ---- helpers de coque de casque (casques_minerais.py) : panneau, dome, murs, bandeau, lames...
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

ID = 'Lion'
NOM_PACK = 'Armure du Général-lion (pack payant)'
SCRIPT = 'blender/armes/panoplie_lion.py'
D_OUT = os.path.join(_JEU, 'previews', 'armes', 'panoplies', ID)

# ================================================================== palette
#  clé : (matériau Roblox, rgb, reflectance, metal, rugosité, émission)
MATS = {
    'or': ('Metal', (214, 160, 52), 0.16, 0.9, 0.3, 0),        # or principal
    'or2': ('Metal', (176, 124, 38), 0.12, 0.9, 0.36, 0),      # or patiné (plus sombre)
    'or3': ('Metal', (246, 206, 108), 0.22, 0.9, 0.24, 0),     # or clair (arêtes, reliefs)
    'bronze': ('Metal', (118, 76, 32), 0.08, 0.9, 0.45, 0),    # gravures
    'bronze2': ('Metal', (70, 44, 20), 0.05, 0.9, 0.5, 0),     # creux, truffe
    'rouge': ('SmoothPlastic', (168, 26, 26), 0, 0, 0.8, 0),   # crinière, cape
    'rouge2': ('SmoothPlastic', (124, 16, 22), 0, 0, 0.8, 0),   # rouge sang
    'bordeaux': ('SmoothPlastic', (78, 10, 18), 0, 0, 0.85, 0),
    'flamme': ('SmoothPlastic', (214, 66, 30), 0, 0, 0.75, 0),   # pointes de la crinière
    'gueule': ('SmoothPlastic', (52, 10, 12), 0, 0, 0.7, 0),       # intérieur de la gueule
    'ivoire': ('SmoothPlastic', (238, 228, 200), 0.05, 0, 0.4, 0),
    'ivoire2': ('SmoothPlastic', (206, 190, 152), 0.05, 0, 0.45, 0),
    'fourrure': ('Fabric', (232, 216, 182), 0, 0, 0.95, 0),
    'fourrure2': ('Fabric', (200, 180, 140), 0, 0, 0.95, 0),
    'cuir': ('Fabric', (64, 40, 26), 0, 0, 0.9, 0),
    'cuir2': ('Fabric', (36, 24, 18), 0, 0, 0.9, 0),
    'rubis': ('SmoothPlastic', (196, 14, 28), 0.3, 0, 0.12, 0),
    'rubis2': ('SmoothPlastic', (236, 58, 62), 0.3, 0, 0.12, 0),
    'ambre': ('Neon', (255, 168, 44), 0, 0, 0.3, 2.2),          # petits yeux de lion
}
LUM = (255, 178, 84)


# ================================================================== helpers de forme
def sz(k, *a):
    return tuple(x * k for x in a)


def meche(nom, base, d, L, w, t, cle, cle2, devant=V(0, 0, -1), monte=0.45, j=3):
    """Mèche de crinière en flamme (3 Parts) : bloc plat + pointe en toit qui remonte (effilée en largeur)."""
    d = Vector(d).normalized()
    base = Vector(base)
    n = Vector(devant)
    n = n - d * n.dot(d)
    if n.length < 1e-4:
        n = V(0, 0, -1)
    n.normalize()
    L1 = L * 0.5
    piece(nom, cle, (w, L1 + w * 0.25, t), base + d * (L1 / 2), jit(repere_y(d, n), j))
    d2 = (d + UP * monte).normalized()
    larg = d2.cross(n)
    if larg.length < 1e-4:
        larg = V(1, 0, 0)
    tente(nom, cle2, base + d * (L1 * 0.9), d2, L - L1 * 0.9, t * 0.92, w * 0.96, larg.normalized())


def croc(base, d, L, w, cle='ivoire', cle2='ivoire2', nom='Crocs'):
    """Croc d'ivoire (3 Parts) : petit prisme + pointe."""
    d = Vector(d).normalized()
    base = Vector(base)
    L1 = L * 0.38
    R = repere_y(d, V(0, 0, -1)) @ rot('Y', 45)
    piece(nom, cle, (w, L1, w), base + d * (L1 / 2), R)
    tente(nom, cle2, base + d * (L1 * 0.95), d, L - L1 * 0.95, w * 0.96, w * 0.96, V(0, 0, -1), R_extra=rot('Y', 45))


def corne(s, cle_fn, pts, larg, nom='Cornes'):
    """Corne en blocs effilés le long d'une polyligne (côté s) ; renvoie le bout et la direction finale."""
    pts = [V(s * p[0], p[1], p[2]) for p in pts]
    for i in range(len(pts) - 1):
        w = larg[i]
        barre(nom, cle_fn(i), pts[i], pts[i + 1], w, w * 0.92, V(0, 0, -1), ext=w * 0.55)
    return pts, (pts[-1] - pts[-2]).normalized()


def tete_lion(c, n, k=1.0, up=UP, rayons=10, cles_r=('or2', 'rouge'), pointu=True, nom='TeteLion',
              lum=False, rubis=False, cle_face='or', cle_clair='or3'):
    """Tête de lion en médaillon (face vers n) : crinière rayonnante + face, museau, truffe, yeux ambrés, crocs."""
    n = Vector(n).normalized()
    R = repere(n, up)
    X, Y = R.col[0], R.col[1]
    c = Vector(c)

    def Q(x, y, z=0.0):
        return c + (X * x + Y * y + n * z) * k
    # crinière : couronne extérieure de losanges (pointe vers l'extérieur) + couronne intérieure décalée
    for i in range(rayons):
        a = math.radians(90 + 360 * i / rayons)
        dr = X * math.cos(a) + Y * math.sin(a)
        losange(nom, cles_r[i % len(cles_r)], c + dr * (0.25 * k) - n * (0.01 * k), n, 0.2 * k, 0.07 * k, up=dr)
        if pointu:
            a2 = a + math.pi / rayons
            dr2 = X * math.cos(a2) + Y * math.sin(a2)
            losange(nom, cles_r[(i + 1) % len(cles_r)] if len(cles_r) > 2 else 'or2',
                    c + dr2 * (0.2 * k) + n * (0.01 * k), n, 0.17 * k, 0.07 * k, up=dr2)
    # visage (octogone : bloc + losange)
    piece(nom, cle_face, sz(k, 0.3, 0.28, 0.1), Q(0, 0, 0.03), R)
    losange(nom, 'or2', Q(0, -0.01, 0.0), n, 0.31 * k, 0.08 * k, up=up)
    for sx in (1, -1):
        barre(nom, cle_clair, Q(sx * 0.02, 0.05, 0.085), Q(sx * 0.15, 0.1, 0.075), 0.05 * k, 0.05 * k, n)
        piece(nom, 'ambre', sz(k, 0.075, 0.035, 0.03), Q(sx * 0.08, 0.03, 0.085), R @ rot('Z', -sx * 14),
              tag='lumiere' if (lum and sx == 1) else None)
        piece(nom, cle_clair, sz(k, 0.09, 0.07, 0.07), Q(sx * 0.055, -0.085, 0.13), R)
        piece(nom, 'ivoire', sz(k, 0.03, 0.07, 0.03), Q(sx * 0.045, -0.14, 0.12), R)
        losange(nom, 'or2', Q(sx * 0.13, 0.14, 0.02), n, 0.09 * k, 0.06 * k, up=up)
    piece(nom, cle_face, sz(k, 0.15, 0.16, 0.1), Q(0, -0.05, 0.1), R @ rot('X', -10))
    piece(nom, cle_clair, sz(k, 0.07, 0.14, 0.05), Q(0, 0.03, 0.12), R)
    piece(nom, 'bronze2', sz(k, 0.11, 0.055, 0.05), Q(0, -0.01, 0.16), R)
    piece(nom, 'gueule', sz(k, 0.15, 0.05, 0.05), Q(0, -0.14, 0.09), R)
    if rubis:
        losange(nom, 'rubis', Q(0, 0.11, 0.075), n, 0.065 * k, 0.04 * k, up=up)


def gemme_simple(c, n, t, up=UP, nom='Gemme'):
    """Rubis serti (3 Parts) : monture or clair, rubis, reflet."""
    n = Vector(n).normalized()
    c = Vector(c)
    losange(nom, 'or3', c, n, t, t * 0.3, up=up)
    losange(nom, 'rubis', c + n * (t * 0.15), n, t * 0.68, t * 0.3, up=up)
    losange(nom, 'rubis2', c + n * (t * 0.3) + Vector(up).normalized() * (t * 0.1), n, t * 0.25, t * 0.12, up=up)


# ================================================================== CASQUE
def casque():
    global P, RND
    P = []
    RND = random.Random(11)
    ors = ['or', 'or2', 'or']

    def coque(c, b):
        return RND.choice(ors)
    DR = 0.1   # coque élargie : le heaume enveloppe toute la tête (coins compris)

    def F(th, y, d=0.0):
        return pm(th, y, DR + d)

    def D(th, ph, d=0.0):
        return pd(th, ph, DR + d)
    C0 = V(CX, CY, CZ)
    # coque : dôme + parois sur les côtés et l'arrière (le devant = gueule du lion)
    dome(coque, ep=0.08, j=1, dr=DR)
    murs(lambda c, r: None if abs(c) <= 60 else coque(c, r), (0.12, -0.15, -0.44), ep=0.08, j=1, dr=DR)
    # ---- gueule rugissante : lèvre supérieure, intérieur sombre, mâchoire inférieure ; joues aux commissures
    for th in (-45, -15, 15):
        panneau('Machoire', 'or2', F(th, 0.0, 0.06), F(th + 30, 0.0, 0.06), F(th, 0.16, 0.02),
                F(th + 30, 0.16, 0.02), 0.08)
        panneau('Gueule', 'gueule', F(th, -0.32, 0.04), F(th + 30, -0.32, 0.04), F(th, 0.02, 0.04),
                F(th + 30, 0.02, 0.04), 0.06)
        panneau('Machoire', 'or', F(th, -0.54, 0.16), F(th + 30, -0.54, 0.16), F(th, -0.3, 0.08),
                F(th + 30, -0.3, 0.08), 0.08)
        barre('Machoire', 'or3', F(th, -0.3, 0.12), F(th + 30, -0.3, 0.12), 0.06, 0.07, normale(th + 15), ext=0.03)
        barre('Machoire', 'or3', F(th, 0.0, 0.1), F(th + 30, 0.0, 0.1), 0.06, 0.07, normale(th + 15), ext=0.03)
    for s in (1, -1):
        a0, a1 = (45, 75) if s > 0 else (-75, -45)
        panneau('Joues', 'or', F(a0, -0.5, 0.1), F(a1, -0.5, 0.08), F(a0, 0.16, 0.04), F(a1, 0.16, 0.02), 0.08)
        barre('Joues', 'or3', F(s * 46, -0.3, 0.1), F(s * 46, 0.0, 0.08), 0.07, 0.08, normale(s * 46))
        # rosace de la charnière de la mâchoire
        losange('Charniere', 'or3', F(s * 62, -0.2, 0.12), normale(s * 62), 0.22, 0.06)
        losange('Charniere', 'rubis', F(s * 62, -0.2, 0.15), normale(s * 62), 0.1, 0.05)
    # crocs : 2 grands + 2 petits en haut, 2 en bas
    for s in (1, -1):
        croc(F(s * 21, 0.01, 0.08), V(0, -1, -0.1), 0.34, 0.09)
        croc(F(s * 8, 0.01, 0.08), V(0, -1, -0.05), 0.16, 0.06)
        croc(F(s * 17, -0.31, 0.12), V(0, 1, -0.15), 0.21, 0.075)
    # ---- museau : arête du nez, coussinets, truffe triangulaire, points de moustache
    barre('Museau', 'or3', D(0, 30, 0.02), V(0, 0.3, -1.0), 0.22, 0.14, V(0, 0.6, -1))
    piece('Museau', 'or', (0.24, 0.16, 0.2), V(0, 0.2, -0.97))
    for s in (1, -1):
        piece('Museau', 'or', (0.25, 0.21, 0.21), V(s * 0.13, 0.1, -0.98), E(ry=s * 22))
        for dx, dy in ((0.11, 0.14), (0.19, 0.11), (0.15, 0.05)):
            rivet('bronze2', V(s * dx, dy, -1.09 + dx * 0.3), V(s * 0.4, 0, -1), t=0.04, nom='Museau')
    piece('Museau', 'bronze2', (0.22, 0.1, 0.12), V(0, 0.27, -1.05))
    piece('Museau', 'bronze2', (0.13, 0.13, 0.11), V(0, 0.22, -1.05), E(rz=45))
    # ---- front : sourcils froncés, yeux ambrés, rides, rubis frontal, oreilles
    for s in (1, -1):
        barre('Front', 'or3', F(s * 11, 0.37, 0.07), F(s * 50, 0.49, 0.06), 0.12, 0.1, normale(s * 30))
        R_oeil = repere(normale(s * 28), UP) @ rot('Z', s * 14)
        piece('Yeux', 'bronze2', (0.25, 0.12, 0.04), F(s * 28, 0.29, 0.02), R_oeil)
        piece('Yeux', 'ambre', (0.17, 0.065, 0.05), F(s * 28, 0.29, 0.04), R_oeil, tag='lumiere' if s == 1 else None)
        a, b = D(s * 4, 28, 0.03), D(s * 11, 42, 0.03)
        barre('Front', 'bronze', a, b, 0.04, 0.04, (a + b) / 2 - C0)
        # tempes : plaque d'or patiné entre le sourcil et la joue
        panneau('Tempes', 'or2', F(s * 30 if s > 0 else -60, 0.14, 0.08), F(60 if s > 0 else -30, 0.14, 0.08),
                F(s * 30 if s > 0 else -60, 0.6, 0.06), F(60 if s > 0 else -30, 0.6, 0.06), 0.08)
    c = D(0, 46, 0.04)
    gemme_longue('or3', 'rubis', c, c - C0, 0.24, 0.15, nom='Gemme', cadre=0.04, cle_gemme2='rubis2', tag=None)
    # bas de la coque : liseré or clair + couvre-nuque en lames
    th = 75
    while th < 285:
        a = th if th <= 180 else th - 360
        panneau('Liseré', 'or3', F(a, -0.5, 0.1), F(a + 30, -0.5, 0.1), F(a, -0.42, 0.1), F(a + 30, -0.42, 0.1),
                0.05)
        th += 30
    lames(lambda c, ri: RND.choice(['or2', 'or']), [(-0.42, 0.3, DR + 0.1, 18, [120, 150, 180, -150, -120], 32)],
          ep=0.07, j=2)
    # ---- cornes d'ivoire recourbées (sortent des tempes, vers l'extérieur puis le haut et l'avant)
    pts = [(0.7, 0.36, 0.12), (1.0, 0.4, 0.2), (1.24, 0.6, 0.26), (1.36, 0.9, 0.18), (1.32, 1.18, 0.0),
           (1.18, 1.38, -0.22)]
    larg = [0.28, 0.24, 0.2, 0.155, 0.12]
    for s in (1, -1):
        ps, d = corne(s, lambda i: ['ivoire2', 'ivoire', 'ivoire2', 'ivoire', 'ivoire2'][i], pts, larg)
        tente('Cornes', 'or3', ps[-1] - d * 0.03, d, 0.2, 0.1, 0.1, V(0, 0, -1), R_extra=rot('Y', 45))
        for i, t in ((1, 0.35), (3, 0.5)):
            a, b = ps[i], ps[i + 1]
            cc = a + (b - a) * t
            barre('Cornes', 'or', cc - (b - a).normalized() * 0.04, cc + (b - a).normalized() * 0.04,
                  larg[i] * 1.2, larg[i] * 1.12, V(0, 0, -1), ext=0)
        losange('Cornes', 'or3', V(s * 0.86, 0.36, 0.12), V(s, 0, 0), 0.36, 0.08)
    # ---- crinière rouge flamboyante : 3 couronnes de mèches superposées autour de la face + cascade sur la nuque
    O = V(0, 0.15, 0.05)
    couronnes = [
        # (z, r0, L, w, t, recul, angles, base, pointe, monte)
        (0.5, 0.8, 0.8, 0.34, 0.11, 0.8, [-34 + 24 * i for i in range(11)], 'bordeaux', 'rouge2', 0.3),
        (0.24, 0.88, 0.86, 0.32, 0.12, 0.4, [-26 + 20 * i for i in range(13)], 'rouge2', 'rouge', 0.4),
        (-0.02, 0.86, 0.62, 0.28, 0.1, 0.2, [-14 + 18 * i for i in range(12)], 'rouge', 'flamme', 0.5),
    ]
    for z, r0, L, w, t, recul, angles, cb, cp, monte in couronnes:
        for a in angles:
            ar = math.radians(a)
            rd = V(math.cos(ar), math.sin(ar), 0)
            # laisse passer les cornes (vers 13° et 167°)
            if z < 0.4 and min(abs(a - 13), abs(a - 167)) < 10:
                continue
            base = O + rd * r0 + V(0, 0, z)
            Lk, rc = L, recul
            if a < 0 or a > 180:      # bas des joues : mèches plus courtes, rabattues vers l'arrière
                Lk, rc = L * 0.75, recul + 0.6
            elif 55 < a < 125:        # sommet : un peu plus court
                Lk = L * 0.82
            elif abs(math.cos(ar)) > 0.8 and z < 0.4:   # côtés : mèches longues qui encadrent la face
                Lk, rc = L * 1.3, recul * 0.5
            meche('Criniere', base, rd + V(0, 0, rc), Lk, w, t, cb, cp, monte=monte)
    # arrière du crâne couvert de mèches (vers l'arrière et le bas) + cascade sur la nuque
    for th_, ph in ((150, 22), (180, 22), (-150, 22), (165, 50), (-165, 50), (180, 74), (180, 48), (125, 44),
                    (-125, 44)):
        base = D(th_, ph, -0.02)
        nrm = (base - C0).normalized()
        meche('Criniere', base, nrm + V(0, -0.5, 0.2), 0.7, 0.34, 0.11, 'rouge2' if ph > 40 else 'bordeaux',
              'rouge', devant=nrm, monte=-0.1)
    for x, Lk in ((-0.42, 0.7), (-0.15, 0.86), (0.15, 0.86), (0.42, 0.7)):
        base = V(x, 0.3, 0.84)
        meche('Criniere', base, V(x * 0.5, -1, 0.6), Lk, 0.3, 0.11, 'rouge2', 'rouge', devant=V(0, 0.5, 1),
              monte=-0.2)
    return dict(MATS)


# ================================================================== PLASTRON / JAMBIÈRES
PARTICULES['braises_lion'] = dict(couleurs=((255, 222, 140), (255, 120, 40)), taux=3, vie=(1.0, 1.8),
                                  vitesse=(0.1, 0.3), taille=0.08, acc=0.4)


def plastron_lion():
    piece('Dessous', 'cuir2', (2.02, 1.66, 1.02), V(0, -0.06, 0))
    piece('Dessous', 'cuir2', (2.04, 0.34, 1.04), V(0, -1.03, 0))   # jupe de cuir sous la ceinture
    # ---- pectoraux ciselés (fond patiné + muscle bombé + liseré + gravures)
    i0 = len(P)
    s = 1
    plaque('Poitrine', 'or2', V(s * 0.5, 0.36, -0.64), R_poit(s), (1.0, 0.86, 0.12), 1)
    c, n = poitrine(s * 0.53, 0.42, -0.02)
    Rp = R_poit(s) @ rot('X', 12)
    piece('Pectoral', 'or', (0.82, 0.6, 0.12), c, Rp)
    # dessous du muscle en biseau (WedgePart retourné) : le pectoral paraît bombé
    piece('Pectoral', 'or2', (0.82, 0.12, 0.16), c + Rp @ V(0, -0.36, -0.02), Rp @ rot('Z', 180), forme='Coin')
    piece('Pectoral', 'or3', (0.78, 0.05, 0.05), c + Rp @ V(0, 0.27, -0.07), Rp)
    piece('Liseré', 'or3', (1.04, 0.1, 0.16), V(s * 0.5, 0.8, -0.66), R_poit(s))
    for (x0, y0), (x1, y1) in (((0.66, 0.66), (0.86, 0.52)), ((0.86, 0.52), (0.84, 0.32))):
        barre('Gravure', 'bronze', poitrine(s * x0, y0, 0.06)[0], poitrine(s * x1, y1, 0.06)[0], 0.04, 0.04, n)
    # ---- abdominaux (6 plaques) + obliques
    for i, y in enumerate((-0.17, -0.4, -0.63)):
        w = 0.44 - 0.03 * i
        R = E(rx=5, ry=-s * 10)
        cc = V(s * 0.27, y, -0.64 - 0.01 * i)
        piece('Abdos', 'or', (w, 0.2, 0.12), cc, jit(R, 1))
        piece('Abdos', 'or3', (w * 0.9, 0.04, 0.04), cc + R @ V(0, 0.075, -0.06), R)
    plaque('Oblique', 'or2', V(s * 0.8, -0.4, -0.5), E(ry=-s * 38), (0.42, 0.76, 0.12), 1)
    plaque('Flanc', 'or2', V(s * 1.06, -0.14, 0.0), E(ry=s * 90), (1.02, 1.28, 0.12), 1)
    # ---- épaulière énorme : dôme + 3 lames en coquille, rebords d'or clair, gravures, rubis, crête de flammes
    Rt = E(rz=-10)
    ct = V(1.36, 1.07, 0)
    piece('Epauliere', 'or', (1.2, 0.22, 1.5), ct, Rt)
    for z in (-0.74, 0.74):
        piece('Epauliere', 'or3', (1.22, 0.14, 0.1), ct + Rt @ V(0, 0.03, z), Rt)
        piece('Gravure', 'bronze', (0.86, 0.03, 0.05), ct + Rt @ V(0.02, 0.115, z * 0.55), Rt)
    piece('Epauliere', 'or2', (0.86, 0.12, 1.16), ct + Rt @ V(-0.08, 0.16, 0), Rt)
    piece('Epauliere', 'or3', (0.88, 0.07, 0.22), ct + Rt @ V(-0.08, 0.24, 0), Rt)
    bout = ct + Rt @ V(0.6, 0, 0)
    for i, (a, w, L) in enumerate(((38, 0.34, 1.46), (64, 0.32, 1.42), (86, 0.3, 1.36))):
        R = E(rz=-a)
        cc = bout + R @ V(w / 2 - 0.05, 0, 0)
        piece('Epauliere', ('or2', 'or', 'or2')[i], (w, 0.16, L), cc, R)
        piece('Epauliere', 'or3', (0.07, 0.19, L + 0.02), cc + R @ V(w / 2 - 0.02, 0, 0), R)
        bout = cc + R @ V(w / 2, 0, 0)
    gemme_simple(ct + Rt @ V(0.44, 0.12, 0), Rt.col[1], 0.3, up=V(0, 0, -1))
    for x, z, L in ((-0.2, -0.4, 0.5), (-0.12, 0.0, 0.72), (-0.2, 0.4, 0.5)):
        tente('Crete', 'or3', ct + Rt @ V(x, 0.2, z), V(0.4, 1, z * 0.6), L, 0.09, 0.34, V(0, 0, 1))
    # ---- tassettes dorées gravées (devant + côté)
    for cc, R, w in ((V(0.43, -1.12, -0.7), E(rx=8), 0.6), (V(1.1, -1.1, -0.05), E(ry=90, rx=-8), 0.56)):
        piece('Tassette', 'or', (w, 0.44, 0.08), cc, R)
        piece('Tassette', 'or3', (w + 0.02, 0.06, 0.1), cc + R @ V(0, -0.22, 0), R)
        piece('Tassette', 'cuir', (0.14, 0.14, 0.06), cc + R @ V(0, 0.24, 0.02), R)
        for sx in (1, -1):
            barre('Gravure', 'bronze', cc + R @ V(sx * 0.18, 0.12, -0.045), cc + R @ V(0, -0.1, -0.045),
                  0.04, 0.03, -R.col[2])
    miroir(i0)
    # ---- arête centrale + tête de lion sculptée au centre du torse
    piece('Arete', 'or3', (0.12, 0.9, 0.12), V(0, 0.35, -0.72), E(ry=45))
    tete_lion(V(0, 0.38, -0.84), V(0, 0, -1), k=1.55, rayons=12, cles_r=('rouge', 'rouge2', 'or3'), lum=True,
              rubis=True)
    piece('Abdos', 'bronze2', (1.3, 0.7, 0.1), V(0, -0.42, -0.58))
    piece('Abdos', 'bronze', (0.06, 0.66, 0.06), V(0, -0.41, -0.68))
    # ---- dos (sous la cape)
    plaque('Dossiere', 'or2', V(0, 0.32, 0.62), E(ry=180), (1.96, 0.94, 0.12), 1)
    piece('Dossiere', 'or2', (1.98, 0.78, 0.12), V(0, -0.4, 0.6), E(rx=-6))
    # ---- col de fourrure crème (2 rangs de touffes)
    for i in range(10):
        a = math.radians(i * 36 + 18)
        rd = V(math.sin(a), 0, -math.cos(a))
        cc = V(0.96 * rd.x, 0.84, 0.74 * rd.z)
        piece('Fourrure', 'fourrure' if i % 2 else 'fourrure2', (0.5, 0.3, 0.34), cc, jit(repere(rd, UP), 10))
    for i in range(6):
        a = math.radians(i * 60)
        rd = V(math.sin(a), 0, -math.cos(a))
        cc = V(0.9 * rd.x, 0.96, 0.7 * rd.z)
        piece('Fourrure', 'fourrure2' if i % 2 else 'fourrure', (0.38, 0.22, 0.28), cc, jit(repere(rd, UP), 14))
    # ---- ceinture de cuir, boucle à rubis, clous dorés
    piece('Ceinture', 'cuir', (2.14, 0.2, 1.18), V(0, -0.84, 0))
    piece('Boucle', 'or', (0.4, 0.32, 0.1), V(0, -0.84, -0.62))
    piece('Boucle', 'or3', (0.3, 0.22, 0.06), V(0, -0.84, -0.66))
    losange('Boucle', 'rubis', V(0, -0.84, -0.7), V(0, 0, -1), 0.13, 0.05)
    for x in (0.5, 0.82, -0.5, -0.82):
        losange('Clous', 'or3', V(x, -0.84, -0.6), V(0, 0, -1), 0.08, 0.04)
    # ---- grande cape rouge sombre : plaques rigides décollées du dos, arrêt au-dessus des genoux
    y_haut, y_bas, rangs = 0.74, -1.72, 4
    h = (y_haut - y_bas) / rangs
    cols = (-1, 0, 1)
    bas = {}
    for r in range(rangs):
        yc = y_haut - h * (r + 0.5)
        z = 0.78 + (y_haut - yc) * 0.1
        for cx in cols:
            f = 1 + 0.06 * r
            w = 0.76 * f
            R = E(rx=-6, ry=cx * 10)
            cc = V(cx * 0.72 * f, yc, z + (0.03 if cx == 0 else 0))
            cle = 'rouge' if (cx == 0) == (r % 2 == 0) else 'rouge2'
            piece('Cape', cle, (w, h * 0.97, 0.08), cc, jit(R, 1.2))
            if cx:
                if r == 0:
                    bas[('h', cx)] = cc + R @ V(cx * w / 2, h / 2, 0)
                if r == rangs - 1:
                    bas[('b', cx)] = cc + R @ V(cx * w / 2, -h / 2, 0)
            if r == rangs - 1:
                g, d_ = cc + R @ V(-w / 2, -h / 2, 0), cc + R @ V(w / 2, -h / 2, 0)
                barre('Cape', 'or', g, d_, 0.08, 0.1, R.col[2], ext=0.02)
                for t in (-0.25, 0.25):
                    tente('Cape', 'bordeaux', cc + R @ V(t * w, -h / 2, 0), -R.col[1], 0.26, 0.07, w * 0.46,
                          R.col[0])
    for cx in (-1, 1):
        barre('Cape', 'or2', bas[('h', cx)], bas[('b', cx)], 0.08, 0.1, V(cx * 0.3, 0, 1), ext=0.04)
        losange('Agrafe', 'or3', V(cx * 0.8, 0.76, 0.86), V(0, 0, 1), 0.24, 0.07)
        losange('Agrafe', 'rubis', V(cx * 0.8, 0.76, 0.9), V(0, 0, 1), 0.11, 0.05)
    piece('Cape', 'or', (2.2, 0.14, 0.16), V(0, 0.76, 0.8))
    # emblème du lion sur la cape (soleil-crinière d'or + rubis)
    ce = V(0, -0.3, 0.78 + (y_haut + 0.3) * 0.1 + 0.08)
    Re = E(rx=-6)
    ne = Re.col[2]
    for i in range(8):
        a = math.radians(90 + 45 * i)
        dr = Re @ V(math.cos(a), math.sin(a), 0)
        L = 0.36 if i % 2 == 0 else 0.26
        barre('Embleme', 'or' if i % 2 == 0 else 'or2', ce + dr * 0.12, ce + dr * (0.12 + L), 0.1, 0.06, ne)
    losange('Embleme', 'or3', ce, ne, 0.26, 0.08, up=Re.col[1])
    losange('Embleme', 'rubis', ce + ne * 0.05, ne, 0.12, 0.05, up=Re.col[1])


def jambe_lion():
    piece('Dessous', 'cuir2', (1.0, 1.86, 1.0), V(CJ, 0, 0))
    # cuissard : fond patiné, muscle bombé, rebord clair, gravure en flamme, côté et arrière
    plaque('Cuissard', 'or2', V(CJ, 0.54, -0.58), E(rx=4), (0.94, 0.78, 0.12), 1)
    piece('Cuissard', 'or', (0.62, 0.6, 0.08), V(CJ, 0.53, -0.655), E(rx=4))
    piece('Cuissard', 'or3', (1.0, 0.1, 0.18), V(CJ, 0.94, -0.6))
    for dy in (0.0, -0.18):
        for sx in (1, -1):
            barre('Gravure', 'bronze', cuisse(sx * 0.2, 0.78 + dy, 0.07)[0], cuisse(0, 0.6 + dy, 0.07)[0], 0.045,
                  0.04, V(0, 0, -1))
    plaque('Cuissard', 'or2', V(CJ + 0.55, 0.54, 0.0), E(ry=90), (0.92, 0.78, 0.12), 1)
    gemme_simple(cote(0.56, -0.05, 0.0)[0], V(1, 0, 0), 0.22)
    piece('Cuissard', 'or2', (0.92, 0.7, 0.1), V(CJ, 0.56, 0.57))
    # genouillère à tête de lion
    piece('Genouillere', 'or2', (0.72, 0.5, 0.14), V(CJ, 0.02, -0.62))
    tete_lion(V(CJ, 0.04, -0.72), V(0, 0, -1), k=1.05, rayons=9, cles_r=('rouge', 'rouge2', 'or3'), lum=True)
    piece('Genouillere', 'or2', (0.14, 0.42, 0.56), V(CJ + 0.56, 0.02, -0.26))
    tente('Genouillere', 'or3', V(CJ + 0.6, 0.06, -0.24), V(1, 0.7, 0), 0.3, 0.06, 0.22, V(0, 0, 1))
    # grève : fond, arête claire, gravures, côté, mollet
    plaque('Greve', 'or', V(CJ, -0.42, -0.58), E(rx=-3), (0.92, 0.64, 0.12), 1)
    piece('Greve', 'or3', (0.12, 0.58, 0.12), V(CJ, -0.42, -0.645), E(ry=45))
    for sx in (1, -1):
        barre('Gravure', 'bronze', greve(sx * 0.1, -0.2, 0.06)[0], greve(sx * 0.3, -0.5, 0.06)[0], 0.04, 0.04,
              V(0, 0, -1))
    plaque('Greve', 'or2', V(CJ + 0.55, -0.42, 0.0), E(ry=90), (0.94, 0.64, 0.12), 1)
    plaque('Mollet', 'or2', V(CJ, -0.42, 0.58), E(rx=3), (0.92, 0.6, 0.12), 1)
    # revers de fourrure crème (pas côté intérieur) + botte dorée
    for dx, dz in ((0.0, -0.6), (0.38, -0.46), (0.6, -0.04), (0.42, 0.42), (0.02, 0.6)):
        rd = V(dx, 0, dz).normalized()
        piece('Fourrure', 'fourrure' if dz < 0 else 'fourrure2', (0.46, 0.24, 0.3), V(CJ + dx, -0.78, dz),
              jit(repere(rd, UP), 9))
    piece('Botte', 'or2', (1.02, 0.16, 1.14), V(CJ + 0.01, -0.92, 0))
    piece('Botte', 'or', (0.9, 0.13, 0.18), V(CJ, -0.93, -0.62))


@armure("Plastron du Général-lion", "Jambières du Général-lion", lumP=(LUM, 6, 0.9), lumJ=(LUM, 3, 0.5),
        particules='braises_lion')
def Lion(t):
    M = dict(MATS)
    if t == 'Plastron':
        plastron_lion()
    else:
        jambe_lion()
    return M


# ================================================================== ÉPÉE (une seule, tenue dans chaque main)
def epee_lion():
    e = Epee('Epee' + ID, 'Lame du Général-lion')
    e.coul('or', 'Metal', (214, 160, 52), 0.16)
    e.coul('orC', 'Metal', (246, 206, 108), 0.22)
    e.coul('orF', 'Metal', (164, 112, 36), 0.12)
    e.coul('orP', 'Metal', (252, 236, 180), 0.25)
    e.coul('bronze', 'Metal', (104, 64, 26), 0.08)
    e.coul('rouge', 'SmoothPlastic', (168, 26, 26), 0.04)
    e.coul('rouge2', 'SmoothPlastic', (120, 16, 22), 0.04)
    e.coul('gueule', 'SmoothPlastic', (52, 10, 12), 0)
    e.coul('ivoire', 'SmoothPlastic', (238, 228, 200), 0.05)
    e.coul('rubis', 'SmoothPlastic', (196, 14, 28), 0.3)
    e.coul('rubisC', 'SmoothPlastic', (236, 58, 62), 0.3)
    e.coul('ambre', 'Neon', (255, 168, 44), 0)
    e.coul('cuir', 'Fabric', (52, 30, 20), 0)
    ep = 0.17
    y0, y1, yp = 1.0, 4.62, 5.32
    # ---- grande lame large dorée : facettes, fils clairs, gouttière gravée
    e.facettes_lame(0.92, y0, y1, ep, 'or', 'orC')
    e.pointe('Pointe', 'orC', 'or', 0.92, y1, yp - y1, ep)
    e.box('Gouttiere', 'orF', 0.26, 3.0, ep + 0.02, 0, 2.7)
    e.box('Gouttiere', 'bronze', 0.11, 2.9, ep + 0.04, 0, 2.7)
    for y in (1.62, 2.16, 2.7, 3.24, 3.78):
        e.box('Gravure', 'orC', 0.1, 0.1, ep + 0.06, 0, y, 0, 45)
    i0 = len(e.pieces)
    e.box('Fil', 'orP', 0.07, y1 - y0, ep + 0.02, 0.46, (y0 + y1) / 2)
    e.seg('Fil', 'orP', 0.46, y1, 0.02, yp - 0.04, 0.07, ep + 0.02)
    # gravures en flammes (crinière qui monte sur la lame) + volutes hautes
    for (xa, ya), (xb, yb) in (((0.17, 1.12), (0.33, 1.56)), ((0.33, 1.56), (0.21, 1.98)),
                               ((0.16, 3.06), (0.31, 3.42)), ((0.31, 3.42), (0.19, 3.76))):
        e.seg('Gravure', 'bronze', xa, ya, xb, yb, 0.05, ep + 0.03)
    # ---- garde : ailes recourbées (griffes) de part et d'autre de la tête de lion
    cy = 0.68
    e.bras('Garde', 'or', 0.2, cy - 0.02, 0.64, 8, 0.22, 0.3, bout=False)
    e.bras('Garde', 'or', 0.8, cy + 0.06, 0.36, 58, 0.18, 0.28, bout=True, cle_bout='orC')
    e.seg('Garde', 'orF', 0.24, cy - 0.13, 0.84, cy - 0.05, 0.06, 0.33)
    e.box('Griffe', 'ivoire', 0.08, 0.08, 0.26, 0.56, cy - 0.17, 0, 45)
    # oreilles, yeux, coussinets, crocs (côté droit, puis miroir)
    e.box('Tete', 'or', 0.13, 0.13, 0.34, 0.2, cy + 0.25, 0, 45)
    e.seg('Tete', 'orC', 0.03, cy + 0.1, 0.22, cy + 0.17, 0.08, 0.42)
    e.box('Yeux', 'ambre', 0.11, 0.05, 0.42, 0.11, cy + 0.06, 0, -12)
    e.box('Museau', 'or', 0.14, 0.12, 0.44, 0.08, cy - 0.14)
    e.box('Crocs', 'ivoire', 0.06, 0.06, 0.42, 0.07, cy - 0.28, 0, 45)
    e.miroir(i0)
    # ---- crinière rayonnante derrière la tête (rouge et or, alternés)
    for i in range(12):
        a = 90 + 30 * i
        ar = math.radians(a)
        long_ = i % 2 == 0
        L = 0.54 if long_ else 0.42
        r = 0.12 + L / 2
        e.box('Criniere', 'rouge' if long_ else 'or', L, 0.17 if long_ else 0.15, 0.26,
              r * math.cos(ar), cy + r * math.sin(ar), 0, a)
        if long_:
            rr = 0.12 + L
            e.box('Criniere', 'rouge2', 0.12, 0.12, 0.24, rr * math.cos(ar), cy + rr * math.sin(ar), 0, a + 45)
    # ---- tête de lion (visible des deux côtés)
    e.box('Tete', 'or', 0.5, 0.46, 0.36, 0, cy)
    e.box('Tete', 'orF', 0.46, 0.46, 0.32, 0, cy - 0.02, 0, 45)
    e.box('Museau', 'orC', 0.1, 0.22, 0.44, 0, cy - 0.02)
    e.box('Museau', 'bronze', 0.16, 0.07, 0.48, 0, cy - 0.09)
    e.box('Gueule', 'gueule', 0.24, 0.1, 0.4, 0, cy - 0.24)
    e.box('Gemme', 'rubis', 0.1, 0.1, 0.44, 0, cy + 0.2, 0, 45)
    # ---- poignée de cuir à liens d'or, bague, pommeau à rubis
    e.box('Bague', 'or', 0.38, 0.12, 0.38, 0, 0.32)
    e.poignee('cuir', 'orF', -0.75, 0.26, larg=0.26, n=5)
    e.box('Pommeau', 'or', 0.36, 0.12, 0.36, 0, -0.81)
    e.losange('Pommeau', 'or', 'orF', 0, -1.02, 0.38, 0.14, 0.2, 0.34, milieu=0.1)
    e.losange('Gemme', 'rubis', 'rubisC', 0, -1.02, 0.2, 0.08, 0.1, 0.4)
    e.lueur = ((255, 190, 90), 7, 1.1)
    e.particules = ((255, 214, 130), 4, 0.13)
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
    # casque
    mats_c = casque()
    cles = {p['cle'] for p in P}
    manque = cles - set(mats_c)
    assert not manque, manque
    mats_c = {k: v for k, v in mats_c.items() if k in cles}
    C_NS['P'] = P
    C_NS['PARTICULES']['braises_lion'] = PARTICULES['braises_lion']
    info = dict(nom='Heaume du Général-lion', lumiere=(LUM, 6, 0.9), particules='braises_lion')
    C_NS['ecrire_lua'](ID, info, mats_c)
    f = os.path.join(D_LUA, 'Casque%s.lua' % ID)
    corriger_entete(f, [('blender/armes/casques_minerais.py', SCRIPT),
                        ('casque de forge (maquette previews/minerais/maquette-casques-epees.png)', NOM_PACK),
                        ('previews/armes/casques_minerais/Casque%s.png' % ID,
                         'previews/armes/panoplies/%s/Casque.png' % ID)])
    stats['Casque'] = (len(P) + 1, ntri(P))
    casque_ps = list(P)
    # plastron + jambières
    data = {}
    for t in ('Plastron', 'Jambieres'):
        mats = generer(ID, t)
        n, tri = ecrire_lua(ID, t, mats)
        stats[t] = (n, tri)
        data[(ID, t)] = (list(P), mats)
        dossier = 'jambieres_minerais' if t == 'Jambieres' else 'plastrons_minerais'
        corriger_entete(os.path.join(D_LUA, t + ID + '.lua'), [
            ('blender/armes/armures_minerais.py', SCRIPT),
            ("assorti(es) au casque et à l'épée du même minerai", NOM_PACK),
            ('previews/armes/%s/%s%s.png' % (dossier, t, ID), 'previews/armes/panoplies/%s/%s.png' % (ID, t))])
    # épée
    e = epee_lion()
    f = os.path.join(D_EPEES, e.id + '.lua')
    open(f, 'w', encoding='utf8', newline='\n').write(e.luau(os.path.basename(__file__)))
    corriger_entete(f, [("-- Reproduit l'épée « %s » de previews/minerais/maquette-casques-epees.png." % e.nom,
                         '-- %s : %s, tenue dans chaque main. Aperçu : previews/armes/panoplies/%s/Epee.png'
                         % (e.nom, NOM_PACK, ID))])
    ps_e, _ = lire_epee(ID)
    stats['Epee'] = (len(e.pieces), ntri(ps_e))
    return data, casque_ps, mats_c, stats


# ================================================================== rendus
def lumieres_chaudes(sc):
    out = []
    for nom, e, depuis, col in (('rim_or', 3.0, (-1.0, 0.5, 0.9), (1.0, 0.78, 0.42)),
                                ('rim_rouge', 2.0, (1.0, 0.3, 0.9), (1.0, 0.36, 0.26))):
        l = bpy.data.lights.new(nom, 'SUN'); l.energy = e; l.color = col; l.angle = math.radians(6)
        o = bpy.data.objects.new(nom, l); sc.collection.objects.link(o)
        o.rotation_euler = (-Vector(r2b(depuis))).to_track_quat('-Z', 'Y').to_euler()
        out.append(o)
    return out


def fond(sc, rgb, force):
    bg = sc.world.node_tree.nodes['Background']
    bg.inputs[0].default_value = rgb + (1,)
    bg.inputs[1].default_value = force


def epees_set(off, prefixe=''):
    """Une lame de chaque côté du mannequin (plantées, plat face à la caméra)."""
    ps, mats = lire_epee(ID)
    for s, ang in ((1, -25), (-1, 25)):
        Rr = rot('Y', ang)
        q = [dict(p, pos=Rr @ p['pos'] + off + V(s * 3.0, 1.12, -0.2), R=Rr @ p['R']) for p in ps]
        construire_blender(q, mats, prefixe=prefixe + ('E' if s > 0 else 'F'))


def set_lion(data, off=V(0, 0, 0)):
    mannequin(list(MANNEQUIN), off)
    ps, mats = data[(ID, 'Plastron')]
    construire_blender(decaler(ps, off + V(0, Y_PLASTRON, 0)), mats, prefixe='P')
    ps, mats = data[(ID, 'Jambieres')]
    construire_blender(decaler(ps, off + V(0, Y_JAMBES, 0)), mats, prefixe='J')
    ps, mats = lire_casque(ID)
    construire_blender(decaler(ps, off + V(0, Y_TETE, 0)), mats, prefixe='C')


def main_lion():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(D_OUT, exist_ok=True)
    data, casque_ps, mats_c, stats = generer_tout()
    for k, (n, t) in stats.items():
        print('STAT_LION', k, 'parts', n, 'tris', t)
    if '--sans-rendu' in sys.argv:
        return
    sc, co, soleils = scene_rendu()
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    # 1. set complet (même cadrage / éclairage que SetNeantite.png, centré pour les deux lames)
    vider()
    set_lion(data)
    epees_set(V(0, 0, 0))
    vue(sc, co, os.path.join(D_OUT, 'Set%s.png' % ID), V(0.0, 2.7, 0), 12.5, res=(600, 700))
    # vues de contrôle (face / profil / dos)
    if '--controle' in sys.argv:
        dc = sys.argv[sys.argv.index('--controle') + 1]
        os.makedirs(dc, exist_ok=True)
        vider()
        set_lion(data)
        for nom, oeil in (('face', (0, 0.1, -1)), ('profil', (1, 0.15, 0)), ('dos', (-0.4, 0.3, 1)),
                          ('dessus', (0.3, 1.0, -0.5)), ('profilG', (-1, 0.1, 0.15))):
            vue(sc, co, os.path.join(dc, nom + '.png'), V(0, 3.0, 0), 13, oeil=oeil, res=(600, 700))
        vider()
        mannequin(['Tete', 'Torse', 'Bassin', 'BrasD', 'BrasG', 'JambeD', 'JambeG'])
        ps, mats = lire_casque(ID)
        construire_blender(decaler(ps, V(0, Y_TETE, 0)), mats)
        for nom, oeil in (('casque_face', (0, 0.05, -1)), ('casque_profil', (1, 0.1, -0.1)),
                          ('casque_dos', (-0.5, 0.3, 1))):
            vue(sc, co, os.path.join(dc, nom + '.png'), V(0, 4.9, 0), 6.5, oeil=oeil, res=(600, 600))
    # 2. gros plans : fond sombre chaud, contre-jours or / rouge
    extra = lumieres_chaudes(sc)
    fond(sc, (0.014, 0.010, 0.008), 2.0)
    vider()
    ps, mats = lire_casque(ID)
    construire_blender(ps, mats)
    vue(sc, co, os.path.join(D_OUT, 'Casque.png'), V(0, 0.45, 0.1), 7.0, oeil=(0.55, 0.25, -1.0), res=(800, 800))
    vider()
    mannequin(['Tete', 'Torse', 'Bassin', 'BrasD', 'BrasG'])
    ps, mats = data[(ID, 'Plastron')]
    construire_blender(decaler(ps, V(0, Y_PLASTRON, 0)), mats)
    vue(sc, co, os.path.join(D_OUT, 'Plastron.png'), V(0, 3.0, 0), 9.0, oeil=(0.7, 0.3, -1.0), res=(800, 800))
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
    vue(sc, co, os.path.join(D_OUT, 'Epee.png'), V(0.4, 2.15, 0), 9.6, oeil=(0.15, 0.12, -1.0), res=(640, 900))
    for k, (n, t) in stats.items():
        print('STAT_LION', k, 'parts', n, 'tris', t)


main_lion()
