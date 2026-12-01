"""Maquettes des lieux importants des grottes des niveaux 9 (Tombeau du Soleil) et 10 (Citadelle des Tempêtes).

Rien n'est exporté vers le jeu : le plan des grottes change à chaque expédition (GrotteGenerateur), seuls ces lieux sont fixes.
1 unité = 1 stud, Z haut, la caméra regarde vers +Y. Salles : rayon 24 à 33. Mobs à leur taille finale (mobs/exporte_nouveaux.py).

blender -b --factory-startup --python blender/grottes_apercu.py -- [soleil] [tempetes] [numéros des lieux] [--rapide]
Sortie : previews/grottes/<theme>.jpg (lieu principal en grand, puis les quatre autres). Avec des numéros : pas de planche,
seulement previews/grottes/essai_<theme>_<numéro>.png
"""
import contextlib
import math
import os
import random
import sys
import tempfile

import bpy
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, 'mobs'))
import apercu_mobs as A  # noqa: E402
import mobs_soleil as MS  # noqa: E402
import mobs_tempetes as MT  # noqa: E402

SORTIE = os.path.join(ICI, '..', 'previews', 'grottes')
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
RAPIDE = '--rapide' in ARGS
NUMEROS = [int(a) for a in ARGS if a.isdigit()]
ECHELLE = {'GardienChacal': .75, 'GolemTonnerre': .75, 'PharaonSoleil': .62, 'RoiTempetes': .62}
rot, TAU = A.rot, math.tau

# clé : (couleur, émission, opacité, grain)
COULEURS = dict(
    S1=('c79a5e', 0, 1, 1), S2=('b08149', 0, 1, 1), S3=('95683a', 0, 1, 1), S4=('744c2c', 0, 1, 1), S5=('dcb679', 0, 1, 1),
    SA=('e0b468', 0, 1, 1), OR=('f2bb42', 0, 1, 0), OF=('b27d2a', 0, 1, 0), LA=('2a58b8', 0, 1, 0), TU=('2fa6a0', 0, 1, 0),
    NO=('2b2c38', 0, 1, 0), BO=('7a5234', 0, 1, 1), BC=('a5774a', 0, 1, 1), BF=('4c3426', 0, 1, 1), TO=('d8c49a', 0, 1, 0),
    TR=('a33a32', 0, 1, 0), VE=('5f8a3c', 0, 1, 0), OS=('e6dcc0', 0, 1, 0), FE=('5b616d', 0, 1, 0),
    R1=('515a70', 0, 1, 1), R2=('687289', 0, 1, 1), R3=('3a4256', 0, 1, 1), R4=('272d3d', 0, 1, 1), R5=('8690a8', 0, 1, 1),
    N1=('8c99b8', 0, 1, 0), N2=('adb9d4', 0, 1, 0), N3=('66728f', 0, 1, 0), N4=('d3dcee', 0, 1, 0),
    CU=('c2703a', 0, 1, 0), T1=('2d2470', 0, 1, 0), T2=('45308f', 0, 1, 0), AC=('9aa5bb', 0, 1, 0), EA=('2c4a78', .15, 1, 0),
    A1=('4a5670', 0, 1, 0), A2=('66748f', 0, 1, 0), A3=('2e3649', 0, 1, 0), A4=('1d2231', 0, 1, 0),
    GL=('ff6a1e', 1.5, 1, 0), GS=('ffb02e', 1.5, 1, 0), LU=('8fd0ff', 1.3, 1, 0), GF=('3fd2ff', 1.6, 1, 0), GB=('d8f8ff', 1.8, 1, 0),
    GV=('a45cff', 1.4, 1, 0), RS=('ffd98a', .9, .2, 0), RF=('ffe9a8', 2.2, .85, 0), CS=('e8bd72', .12, .62, 0), PL=('9fc4ff', .5, .3, 0),
    CI=('5b6fae', .7, 1, 0))


def mat(cle):
    if cle not in A.MATS:
        couleur, lueur, alpha, grain = COULEURS[cle]
        m = bpy.data.materials.new(cle)
        m.use_nodes = True
        n, l = m.node_tree.nodes, m.node_tree.links
        b = n['Principled BSDF']
        c = A.lineaire(couleur)
        b.inputs['Base Color'].default_value = c
        b.inputs['Roughness'].default_value = .35 if cle in ('OR', 'CU', 'AC', 'EA') else .85
        if lueur:
            b.inputs['Emission Color'].default_value = c
            b.inputs['Emission Strength'].default_value = lueur
        if alpha < 1:
            b.inputs['Alpha'].default_value = alpha
            m.surface_render_method = 'BLENDED'
        if grain:
            co, br, ra = n.new('ShaderNodeTexCoord'), n.new('ShaderNodeTexNoise'), n.new('ShaderNodeValToRGB')
            br.inputs['Scale'].default_value, br.inputs['Detail'].default_value = .35, 5
            ra.color_ramp.elements[0].position, ra.color_ramp.elements[1].position = .3, .7
            ra.color_ramp.elements[0].color = [v * .72 for v in c[:3]] + [1]
            ra.color_ramp.elements[1].color = [min(1, v * 1.2) for v in c[:3]] + [1]
            l.new(co.outputs['Object'], br.inputs['Vector'])
            l.new(br.outputs[0], ra.inputs['Fac'])
            l.new(ra.outputs['Color'], b.inputs['Base Color'])
        A.MATS[cle] = m
    return A.MATS[cle]


class Lieu(A.Kit):
    """Kit des mobs + repères locaux (en), terrain, lumières et mobs."""

    def __init__(self, graine):
        super().__init__()
        self.T, self.ech, self.rng = Matrix.Identity(4), 1.0, random.Random(graine)

    @contextlib.contextmanager
    def en(self, x=0, y=0, z=0, rz=0, s=1.0, rx=0, ry=0):
        avant = self.T, self.ech
        self.T = self.T @ Matrix.Translation((x, y, z)) @ (rot('Z', rz) @ rot('Y', ry) @ rot('X', rx)).to_4x4() @ Matrix.Scale(s, 4)
        self.ech *= s
        yield
        self.T, self.ech = avant

    def box(self, c, taille, cle, os_='x', R=None, forme=None):
        R3 = self.T.to_3x3() * (1 / self.ech)
        super().box(self.T @ Vector(c), Vector(taille) * self.ech, cle, os_, R3 @ (R or Matrix.Identity(3)), forme)

    def b(self, x, y, z, l, p, h, cle, rz=0, rx=0, ry=0):
        """Boîte posée sur z (l = X, p = Y, h = hauteur)."""
        self.box((x, y, z + h / 2), (l, p, h), cle, 'x', rot('Z', rz) @ rot('Y', ry) @ rot('X', rx))

    def fut(self, x, y, z, r, h, cle):
        """Cylindre debout posé sur z."""
        self.box((x, y, z + h / 2), (h, 2 * r, 2 * r), cle, 'x', rot('Y', -90), 'Cyl')

    def barre(self, a, b, l, cle, e=None):
        self.beam(a, b, l, e or l, cle, 'x')

    def lampe(self, x, y, z, couleur, puissance, rayon=.6):
        p = self.T @ Vector((x, y, z))
        d = bpy.data.lights.new('L', 'POINT')
        d.color, d.energy, d.shadow_soft_size = A.lineaire(couleur)[:3], puissance, rayon
        d.use_shadow = puissance > 4000
        o = bpy.data.objects.new('L', d)
        o.location = p
        bpy.context.collection.objects.link(o)

    def terrain(self, fn, demi, cle, n=90, y0=0):
        """Sol en relief : fn(x, y) -> hauteur ou None (trou)."""
        s, f, idx = [], [], {}
        pas = 2 * demi / n
        for i in range(n + 1):
            for j in range(n + 1):
                x, y = -demi + i * pas, y0 - demi + j * pas
                h = fn(x, y)
                if h is not None:
                    idx[i, j] = len(s)
                    s.append((x, y, h))
        for i in range(n):
            for j in range(n):
                q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if all(k in idx for k in q):
                    f.append([idx[k] for k in q])
        me = bpy.data.meshes.new('Terrain')
        me.from_pydata(s, [], f)
        me.materials.append(mat(cle))
        me.update()
        bpy.context.collection.objects.link(bpy.data.objects.new('Terrain', me))

    def mob(self, m, x, y, rz=0, pose='repos', z=0):
        """rz = 0 : regarde la caméra."""
        e = ECHELLE.get(m['NAME'], 1.0)
        for o in A.construire(m, m['POSES'].get(pose, {}) if 'POSES' in m else {})[0]:
            o.matrix_world = Matrix.Translation((x, y, z)) @ rot('Z', rz).to_4x4() @ Matrix.Scale(e, 4)

    def joueur(self, x, y, rz=180, z=0):
        self.mob(dict(A.JOUEUR, PALETTE=dict(G='c8793a', H='f0d2a8'), NAME='J'), x, y, rz, z=z)

    def poser(self):
        lots = {}
        for c, t, cle, _, R, forme in self.boites:
            s, f = lots.setdefault(cle, ([], []))
            base = len(s)
            if forme == 'Cyl':
                n = 20
                for x in (-.5, .5):
                    for k in range(n):
                        a = TAU * k / n
                        s.append(c + R @ Vector((x * t.x, math.cos(a) * t.y / 2, math.sin(a) * t.z / 2)))
                f += [tuple(range(base, base + n)), tuple(range(base + n, base + 2 * n))]
                f += [(base + k, base + (k + 1) % n, base + n + (k + 1) % n, base + n + k) for k in range(n)]
            else:
                s += [c + R @ Vector((q.x * t.x, q.y * t.y, q.z * t.z)) for q in A.COINS]
                f += [tuple(base + i for i in face) for face in A.FACES]
        for cle, (s, f) in lots.items():
            me = bpy.data.meshes.new(cle)
            me.from_pydata([tuple(p) for p in s], [], f)
            me.materials.append(mat(cle))
            me.update()
            A.bm_normales(me)
            o = bpy.data.objects.new(cle, me)
            if COULEURS[cle][2] < 1:
                o.visible_shadow = False
            bpy.context.collection.objects.link(o)


# ================================================================ décor commun

def parois(L, rayon, cles, hauteur=34, a0=-28, a1=208, strates=True, portes=(), penche=.42):
    """Paroi de roche en arc (0° = +X, 90° = fond) ; portes = angles laissés ouverts (demi-largeur 11°)."""
    r = L.rng
    n = int((a1 - a0) / 4.2)
    for k in range(n + 1):
        a = a0 + (a1 - a0) * k / n
        bas = 15 if any(abs(a - p) < 11 for p in portes) else -2
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        z, i = bas, 0
        while z < hauteur:
            h = r.uniform(3.2, 5) if strates else r.uniform(9, 17)
            d = rayon + 3 + r.uniform(-1.2, 1.4) - max(0, z - hauteur * .55) * penche
            L.b(d * ca, d * sa, z, 7.5, rayon * .105 + 1.6, h + .4, cles[i % len(cles)] if strates else r.choice(cles), rz=a + r.uniform(-6, 6))
            z += h
            i += 1


def couloir(L, cles, demi=10, longueur=62, hauteur=20, strates=True):
    r = L.rng
    for s in (-1, 1):
        y = -22
        while y < longueur:
            z, i = -2, 0
            p = r.uniform(4, 6)
            while z < hauteur:
                h = r.uniform(3, 4.6) if strates else r.uniform(7, 12)
                recul = max(0, z - hauteur * .5) * .5
                L.b(s * (demi + 3.4 - recul + r.uniform(-.7, .7)), y, z, 7, p + 1.2, h + .3, cles[i % len(cles)] if strates else r.choice(cles), rz=r.uniform(-5, 5))
                z += h
                i += 1
            y += p


def eboulis(L, n, r0, r1, cles, tmax=2.2, a0=0, a1=360):
    for _ in range(n):
        a, d, t = math.radians(L.rng.uniform(a0, a1)), L.rng.uniform(r0, r1), L.rng.uniform(.5, tmax)
        L.b(d * math.cos(a), d * math.sin(a), -t * .25, t, t * .8, t * .8, L.rng.choice(cles), L.rng.uniform(0, 90), L.rng.uniform(-25, 25), L.rng.uniform(-25, 25))


def brasero(L, x, y, z=0, feu=('GL', 'GS'), pied='S3', couleur='ffa040', force=1500, s=1.0):
    with L.en(x, y, z, s=s):
        L.b(0, 0, 0, 1.8, 1.8, .6, pied)
        L.b(0, 0, .6, 1.1, 1.1, 2.6, pied)
        L.fut(0, 0, 3.1, 1.3, .7, 'OF' if pied.startswith('S') else 'A3')
        for dx, dy, l, h, c in ((0, 0, 1.2, 1.2, 0), (.3, .2, .8, 2.0, 1), (-.35, -.1, .7, 1.7, 1), (0, -.2, .4, 2.7, 1)):
            L.b(dx, dy, 3.7, l, l, h, feu[c], rz=35 * l)
        L.lampe(0, 0, 6.4, couleur, force * (.45 if pied.startswith('S') else .8))


def caisses(L, x, y, rz=0):
    with L.en(x, y, rz=rz):
        for cx, cy, cz, t, a in ((0, 0, 0, 2.2, 5), (2.5, .3, 0, 2.0, -12), (1.2, .1, 2.2, 1.7, 25)):
            L.b(cx, cy, cz, t, t, t, 'BC', a)
            for z in (.06, t - .32):
                L.b(cx, cy, cz + z, t + .12, t + .12, .26, 'BF', a)
        L.fut(-2.4, .4, 0, 1.0, 2.6, 'BO')
        for z in (.4, 1.9):
            L.fut(-2.4, .4, z, 1.06, .22, 'FE')


def tente(L, x, y, rz, toile, bande):
    with L.en(x, y, rz=rz):
        for s in (-1, 1):
            for k in range(6):
                L.box((s * 2.1, -3.1 + k * 1.24, 2.4), (.16, 1.26, 6.3), bande if k % 2 else toile, 'x', rot('Y', -s * 41))
        for yy in (-3.8, 3.8):
            L.barre((0, yy, 0), (0, yy, 5.2), .25, 'BO')
        L.barre((0, -4.2, 4.85), (0, 4.2, 4.85), .25, 'BO')
        L.b(0, .5, 0, 2.2, 4.2, .5, 'TR')


def eclair(L, pts, l):
    MT.eclair(L, pts, l, 'x')


def foudre(L, a, b, l=.5, ecart=1.6, n=7):
    """Arc de foudre irrégulier entre deux points."""
    a, b = Vector(a), Vector(b)
    pts = [a.lerp(b, k / n) + (Vector([L.rng.uniform(-ecart, ecart) for _ in range(3)]) if 0 < k < n else Vector()) for k in range(n + 1)]
    for p, q in zip(pts, pts[1:]):
        L.barre(p, q, l, 'GF')
        L.barre(p, q, l * .55, 'GB', l * 1.15)


# ================================================================ NIVEAU 9 : Tombeau du Soleil

GRES = ('S3', 'S1', 'S2', 'S5', 'S2', 'S4')


def dune(x, y, a=.7):
    return a * (math.sin(x * .17 + y * .06) + .6 * math.sin(y * .21 - x * .1 + 1)) - a * .8


def glyphes(L, x, y, z, n, pas=.95, cle='GS', rz=0, axe='v'):
    """Suite de hiéroglyphes lumineux en relief (face -Y)."""
    with L.en(x, y, z, rz):
        for i in range(n):
            u = i * pas
            px, pz = (0, u) if axe == 'v' else (u, 0)
            g = (i * 7 + n) % 4
            if g == 0:
                L.box((px, 0, pz), (.5, .14, .14), cle)
                L.box((px, 0, pz + .25), (.14, .14, .4), cle)
            elif g == 1:
                L.box((px, 0, pz + .1), (.36, .14, .36), cle, 'x', rot('Y', 45))
            elif g == 2:
                L.box((px - .15, 0, pz + .1), (.13, .14, .55), cle)
                L.box((px + .15, 0, pz + .1), (.13, .14, .55), cle)
            else:
                L.disque((px, 0, pz + .1), .24, .14, 'Y', cle, 'x')


def obelisque(L, x, y, h=12, rz=0, penche=0, z=0):
    with L.en(x, y, z, rz, ry=penche):
        L.b(0, 0, -.6, 3.4, 3.4, 1.6, 'S3')
        L.b(0, 0, 1, 2.8, 2.8, .5, 'OR')
        for k in range(4):
            t = 2.3 - .22 * k
            L.b(0, 0, 1.5 + k * h * .23, t, t, h * .23 + .02, 'S5' if k % 2 else 'S1')
        L.b(0, 0, 1.5 + h * .92, 1.3, 1.3, .7, 'OR')
        L.b(0, 0, 2.2 + h * .92, .75, .75, .8, 'OR')
        glyphes(L, 0, -1.2, 2.4, int(h * .75))


def colonne(L, x, y, h=17, cassee=False, z=0):
    with L.en(x, y, z):
        L.b(0, 0, -.5, 4.4, 4.4, 1.5, 'S3')
        haut = h * .5 if cassee else h
        L.fut(0, 0, 1, 1.55, haut, 'S1')
        for k, c in enumerate(('OR', 'LA', 'TU')):
            L.fut(0, 0, 1.4 + k * .55, 1.68, .5, c)
            if not cassee:
                L.fut(0, 0, haut - 1.2 - k * .55, 1.68, .5, c)
        if not cassee:
            for k in range(8):  # chapiteau en lotus
                R = rot('Z', 45 * k)
                L.barre(R @ Vector((1.3, 0, haut + .2)), R @ Vector((2.5, 0, haut + 2.3)), 1.0, ('TU', 'OR')[k % 2], .4)
            L.b(0, 0, haut + 2.1, 4.2, 4.2, 1.0, 'S5')
        else:
            L.b(.4, .2, haut + .6, 2.1, 2.0, .9, 'S2', 20, 12, 8)


def sarcophage(L, x, y, z=0, rz=0, debout=False, s=1.0):
    with L.en(x, y, z, rz, s, rx=0 if debout else -90):
        for (l, z0, h) in ((2.2, 0, 1.2), (2.8, 1.2, 2.6), (3.4, 3.8, 1.6), (2.0, 5.4, 1.7)):
            L.b(0, 0, z0, l, 1.5, h, 'OR')
            L.b(0, -.1, z0 + .15, l - .5, 1.5, h - .3, 'LA' if z0 < 5 else 'OR')
        for k in range(4):
            L.b(0, -.2, 1.2 + k * .65, 2.2, 1.5, .3, ('OR', 'TU')[k % 2])
        L.b(0, -.2, 5.5, 1.2, 1.6, 1.2, 'OF')
        for sx in (-1, 1):
            L.box((sx * .3, -1.02, 6.2), (.32, .1, .14), 'GS')
            L.barre((sx * 1.4, -.9, 4.6), (-sx * .5, -1.0, 3.6), .35, 'OR')
            for k in range(4):
                L.b(sx * .95, -.15, 5.2 + k * .42, .5, 1.6, .42, ('OR', 'LA')[k % 2])


def chacal_assis(L, x, y, rz=0, s=1.0, z=0):
    """Grande statue de chacal couché sur son socle."""
    with L.en(x, y, z, rz, s):
        L.b(0, 1, -.5, 5.2, 11, 3, 'S2')
        L.b(0, 1, 2.3, 5.5, 11.3, .5, 'OR')
        glyphes(L, -1.8, -4.6, 1.0, 5, axe='h')
        L.b(0, 2.2, 2.8, 3.4, 7.4, 2.8, 'NO')
        for sx in (-1, 1):
            L.b(sx * 1.2, -3, 2.8, 1.0, 4.4, 1.0, 'NO')
            L.b(sx * 1.2, -4.6, 2.8, 1.15, 1.1, .7, 'OR')
            L.b(sx * 1.75, 4.4, 2.8, 1.1, 3, 2, 'NO')
        L.b(0, -1.4, 4.2, 2.7, 2.8, 4.4, 'NO', rx=8)
        L.b(0, -1.9, 6.2, 3.1, 3.1, 1.0, 'OR', rx=8)
        L.b(0, -1.9, 5.5, 2.95, 3.0, .6, 'LA', rx=8)
        L.b(0, -2.2, 8, 2.2, 2.6, 2.2, 'NO')
        L.b(0, -4.6, 8.1, 1.4, 3.6, 1.2, 'NO')
        L.b(0, -6.5, 8.8, .8, .5, .6, 'OF')
        for sx in (-1, 1):
            L.box((sx * .65, -3.55, 9.4), (.55, .12, .25), 'LU')
            L.barre((sx * .75, -1.8, 10), (sx * 1.05, -1.7, 11.5), 1.1, 'NO', .5)
            L.barre((sx * 1.05, -1.7, 11.4), (sx * 1.2, -1.7, 12.2), .55, 'NO', .4)
            L.barre((sx * .78, -2.1, 10.2), (sx * 1.0, -2.0, 11.3), .5, 'OR', .2)


def palmier(L, x, y, h=9):
    with L.en(x, y, dune(x, y) - .3, L.rng.uniform(0, 90)):
        for k in range(6):
            L.b(.12 * k * k * .5, 0, k * h / 6, 1.0 - .07 * k, 1.0 - .07 * k, h / 6 + .1, ('BO', 'BC')[k % 2], rz=20 * k)
        for k in range(8):
            R = rot('Z', 45 * k)
            o = Vector((1.5, 0, h))
            L.barre(o, o + R @ Vector((2.4, 0, .7)), .8, 'VE', .2)
            L.barre(o + R @ Vector((2.4, 0, .7)), o + R @ Vector((4.4, 0, -1.2)), .65, 'VE', .2)


def or_en_tas(L, x, y, r, n=60):
    for _ in range(n):
        a, d = L.rng.uniform(0, TAU), r * L.rng.random() ** .6
        t = L.rng.uniform(.3, .75)
        L.b(x + d * math.cos(a), y + d * math.sin(a), max(0, (1 - d / r)) * r * .5, t, t, t * .5, L.rng.choice(('OR', 'OR', 'OF', 'GS', 'LU', 'TU')),
            L.rng.uniform(0, 90), L.rng.uniform(-30, 30))


def soleil_gouffre():
    L = Lieu(1)
    R = 20.5
    L.terrain(lambda x, y: None if x * x + y * y < R * R else dune(x, y), 46, 'SA', 120)
    L.terrain(lambda x, y: -15 + 3.2 * (math.hypot(x, y) / 22) ** 2 + .5 * math.sin(math.hypot(x, y) * 1.4 + 2 * math.atan2(y, x)) if math.hypot(x, y) < 23 else None, 24, 'SA', 80)
    parois(L, 37, GRES, 40)
    for k in range(46):  # bord du gouffre
        a = 360 * k / 46
        for i in range(4):
            d = R + 1.0 + L.rng.uniform(-.4, .5) - i * .25
            L.b(d * math.cos(math.radians(a)), d * math.sin(math.radians(a)), -3.6 - i * 3.9, 2.6, 3.2, 4.0, GRES[(i + k // 9) % 5], a + L.rng.uniform(-5, 5))
    # pilier central et pyramide à degrés
    for i in range(5):
        L.b(0, 0, -17 + i * 3.4, 19 - i * .2, 19 - i * .2, 3.5, GRES[i], rz=3 * (i % 2))
    L.b(0, 0, 0, 20.5, 20.5, .6, 'S5')
    for i in range(7):
        t = 15.5 - i * 2.05
        L.b(0, 0, .6 + i * 1.75, t, t, 1.75, ('S1', 'S5')[i % 2])
        L.b(0, 0, 2.15 + i * 1.75, t + .2, t + .2, .25, 'OR' if i % 2 else 'S3')
    L.b(0, -7.9, .6, 3.2, 1, 4.6, 'OR')
    L.b(0, -8.2, .6, 2.1, 1, 3.7, 'NO')
    for i in range(6):
        L.b(0, -7.2 + i * 1.02, 5.2 + i * 1.75 - 3.4, 2.4, 1.5, 1.2, 'OR' if i % 2 else 'S5')
    for k in range(4):
        with L.en(rz=90 * k):
            glyphes(L, -5.6, -7.82, 1.2, 4, axe='h')
            glyphes(L, 2.8, -7.82, 1.2, 4, axe='h')
    L.b(0, 0, 12.8, 1.9, 1.9, 1.4, 'OR')
    L.orbe((0, 0, 17.2), 2.6, 'GS', 'x')
    L.anneau((0, 0, 17.2), 3.3, .4, .4, 'Y', 'OR', 'x', 20)
    L.rayons((0, 0, 17.2), 3.5, 5.6, .7, .3, 'OR', 'x', 12, alterne=.6)
    L.lampe(0, -2, 19, 'ffc060', 9000, 1.5)
    L.box((0, 0, 34), (5.0, 5.0, 32), 'RS', 'x', rot('Z', 45))
    L.box((0, 0, 34), (2.4, 2.4, 32), 'RS')
    # ponts de dalles et bornes
    for a in (-90, 30, 150):
        with L.en(rz=a + 90):
            for k in range(6):
                L.b(L.rng.uniform(-.15, .15), -10.6 - k * 1.95, -.55 + .12 * (k % 2), 5.2, 1.8, .8, ('S5', 'S1')[k % 2], L.rng.uniform(-2, 2))
            for sx in (-1, 1):
                for yy in (-11, -21.5):
                    L.b(sx * 3.1, yy, -.8, 1.1, 1.1, 3.4, 'S3')
                    L.b(sx * 3.1, yy, 2.6, 1.3, 1.3, .3, 'OR')
                    L.box((sx * 3.1, yy, 3.4), (.7, .7, .7), 'GS', 'x', rot('X', 45) @ rot('Y', 45))
    # cascades de sable
    for a, l in ((62, 5), (118, 4), (172, 4.5), (8, 4.5)):
        with L.en(rz=a - 90):
            for k in range(4):
                L.b(-l / 2 + (k + .5) * l / 4, 33.6 - .2 * (k % 2), -1, l / 4 * .92, .5, 24 - L.rng.uniform(0, 3), 'CS')
            for k in range(5):
                L.b(-l / 2 + (k + .5) * l / 5, 20.4, -15, l / 5 * .9, .4, 15.4, 'CS')
            for k in range(7):
                L.b(L.rng.uniform(-.4, .4), 20.8 + k * 1.9, dune(0, 0) + .25, l, 2.1, .5, 'SA')
    for a, h, p in ((-28, 11, 4), (205, 12, -5), (50, 13, 0), (130, 13, 3), (90, 14, 0)):
        x, y = 28 * math.cos(math.radians(a)), 28 * math.sin(math.radians(a))
        obelisque(L, x, y, h, penche=p)
    for x, y in ((-30, 4), (31, 9), (-24, 22)):
        palmier(L, x, y)
    for x, y in ((-7, -27), (7, -27), (26, 18), (-27, 16)):
        brasero(L, x, y, dune(x, y))
    eboulis(L, 60, 23, 35, ('S2', 'S3', 'S5'))
    L.joueur(0, -26.5, z=.2)
    L.mob(MS.MOMIE, 2.2, -15.5, 8, 'attaque', .3)
    L.mob(MS.SCARABEE, 23, -10, -40, z=.2)
    L.mob(MS.ESPRIT, -15, -9, 25, 'attaque', 1.5)
    L.mob(MS.MOMIE, -25, -7, 40, z=.2)
    return L, ((-9, -58, 27), (0, 2, 3.5), 25)


def soleil_camp():
    L = Lieu(2)
    L.terrain(lambda x, y: dune(x, y, .9), 40, 'SA')
    parois(L, 27, GRES, 30, portes=(90,))
    # porte du tombeau à demi ensablée
    with L.en(0, 25):
        for sx in (-1, 1):
            for k in range(5):
                L.b(sx * 7.2, 0, -1 + k * 3.2, 4.6 - .25 * k, 4, 3.25, ('S5', 'S1')[k % 2])
            glyphes(L, sx * 7.2, -2.2, 1.5, 13)
        L.b(0, 0, 14.6, 20, 4.6, 2.6, 'S1')
        L.b(0, 0, 17.2, 21, 5, .8, 'OR')
        L.disque((0, -2.6, 16), 1.9, .5, 'Y', 'OR', 'x')
        L.disque((0, -2.9, 16), 1.3, .4, 'Y', 'GS', 'x')
        for sx in (-1, 1):
            for k in range(4):
                L.barre((sx * 1.8, -2.6, 16.5 - k * .45), (sx * (8 - k), -2.6, 16.9 - k * .75), .42, ('OR', 'LA')[k % 2], .3)
        L.b(0, 5, -1, 11, 1, 16, 'NO')
        L.lampe(0, 1, 8, 'ffb050', 2500)
    chacal_assis(L, -13.5, 14, 28, 1.0, -1.6)
    with L.en(14.5, 15, -3.4, -25, rx=-6, ry=14):
        chacal_assis(L, 0, 0, 0, 1.0)
    tente(L, -13, -3, 62, 'TO', 'TR')
    tente(L, 13.5, 1, -58, 'TO', 'LA')
    for x, y, h in ((-4.5, 8.5, 5), (4.5, 8.5, 5)):
        L.barre((x, y, 0), (x, y, h + 1.4), .35, 'BO')
        L.b(x, y, h + .6, .8, .8, 1, 'GS')
        L.lampe(x, y - .8, h + 1, 'ffb060', 700)
    L.barre((-4.5, 8.5, 6.2), (4.5, 8.5, 6.2), .12, 'BF')
    brasero(L, 0, 1.5, .0, s=1.15, force=2600)
    for a in range(0, 360, 60):
        L.b(4 * math.cos(math.radians(a)), 1.5 + 4 * math.sin(math.radians(a)), -.4, 1.5, 1.1, 1.2, 'S3', a)
    caisses(L, -6, -8, 15)
    caisses(L, 8, -7.5, -20)
    with L.en(7.2, 5.5, rz=-20):  # table et carte
        L.b(0, 0, 2.1, 4.4, 2.6, .3, 'BC')
        for sx in (-1.9, 1.9):
            for sy in (-1, 1):
                L.b(sx, sy, 0, .3, .3, 2.2, 'BF')
        L.b(0, 0, 2.4, 3.2, 1.9, .06, 'OS', 8)
        L.box((.5, .1, 2.5), (1.2, .12, .06), 'TR', 'x', rot('Z', 30))
        L.b(-1.6, .6, 2.4, .45, .45, .9, 'GS')
    for x, y, a in ((-9, 6, 20), (-8.2, 6.3, -15), (10.8, 8, 10)):  # pelles
        L.barre((x, y, 0), (x + .5, y + .2, 4.2), .2, 'BO')
        L.b(x, y, -.2, .9, .2, 1.1, 'FE', a)
    with L.en(-2, 12.5, .1, 12):
        for k in range(5):
            L.b(0, -k * 1.5, -.2, 5.5, 1.3, .4, ('S5', 'S1')[k % 2], L.rng.uniform(-4, 4))
    palmier(L, -19, 4, 10)
    palmier(L, 20, 8, 9)
    eboulis(L, 45, 12, 25, ('S2', 'S3', 'S5'), 1.8)
    L.joueur(-1.5, -5, 160, .1)
    return L, ((-5, -27, 13), (0, 8, 4.6), 23)


def soleil_galerie():
    L = Lieu(3)
    L.terrain(lambda x, y: dune(x, y, .25), 64, 'SA', 80)
    couloir(L, GRES, 10.5, 60, 21)
    for k in range(34):
        L.b(L.rng.uniform(-.2, .2), -20 + k * 2.25, -.12, 6.6, 2.1, .4, ('S5', 'S1', 'S2')[k % 3], L.rng.uniform(-2, 2))
        for sx in (-1, 1):
            if k % 2 == 0:
                L.b(sx * 3.8, -20 + k * 2.25, -.1, .5, 2.6, .5, 'OR')
    for i in range(6):
        y = -6 + i * 10
        for sx in (-1, 1):
            colonne(L, sx * 8.2, y, 13, cassee=(i, sx) in ((1, 1), (4, -1)))
            if i < 5:
                # niche et sarcophage debout
                L.b(sx * 10.4, y + 5, 0, 1.4, 5.4, 10, 'NO')
                for dy in (-2.9, 2.9):
                    L.b(sx * 9.9, y + 5 + dy, 0, 2, .9, 10.4, 'S5')
                L.b(sx * 9.9, y + 5, 10.2, 2.2, 7, 1.2, 'OR')
                if (i, sx) != (0, 1):
                    sarcophage(L, sx * 9.2, y + 5, .3, -sx * 90, debout=True)
        if i in (0, 2, 4):
            for sx in (-1, 1):
                brasero(L, sx * 5.4, y + (3 if sx > 0 else 7), s=.85, force=1300)
        if i in (1, 3, 5):
            L.b(0, y, 15.4, 20, 2.4, 1.6, 'S5')
            L.b(0, y, 17, 20, 2.6, .4, 'OR')
            L.disque((0, y - 1.4, 16.2), 1.1, .3, 'Y', 'GS', 'x')
            for sx in (-1, 1):
                for k in range(3):
                    L.barre((sx * 1.2, y - 1.35, 16.6 - k * .4), (sx * (6 - k), y - 1.35, 16.8 - k * .5), .34, ('OR', 'LA', 'TU')[k], .2)
    obelisque(L, -6.2, 9.5, 8)
    obelisque(L, 5.8, 17, 9, penche=5)
    obelisque(L, -5.6, 31, 9)
    # sarcophage ouvert d'où sort une momie
    with L.en(6.0, 4.5, .2, 60):
        L.b(0, 0, 0, 3.6, 8, 1.6, 'OR')
        L.b(0, 0, .5, 2.6, 7, 1.3, 'NO')
    sarcophage(L, 8.2, .5, 1.6, 35, s=.95)
    L.b(0, 55, 0, 12, 1, 14, 'GS')
    L.lampe(0, 50, 9, 'ffc060', 12000, 2)
    L.box((0, 20, 12), (2.2, 2.2, 28), 'RS', 'x', rot('Y', 18))
    eboulis(L, 30, 4, 10, ('S2', 'S3'), 1.2)
    L.joueur(-3.6, 2.5, 190)
    L.mob(MS.CHACAL, -.5, 27, 2)
    L.mob(MS.MOMIE, 4.2, 13, 12, 'attaque')
    L.mob(MS.MOMIE, -5.2, 17, -14)
    return L, ((.5, -11, 12), (0, 20, 5), 21)


def miroir(L, x, y, vers, z=0):
    """Grand miroir d'or orientable, tourné vers la direction `vers` (degrés, 0 = -Y)."""
    with L.en(x, y, z, vers):
        L.fut(0, 0, -.3, 2.6, 1.0, 'S3')
        L.fut(0, 0, .7, 2.1, .5, 'OR')
        L.b(0, .5, 1.2, .9, .9, 3.2, 'OF')
        for sx in (-1, 1):
            L.ligne([(0, .5, 4), (sx * 2.2, .4, 4.4), (sx * 3.0, 0, 7)], .5, .5, 'OR', 'x')
            L.barre((sx * 2.2, 0, 1.4), (sx * 3.6, 0, 1.4), .3, 'BO')
        L.disque((0, 0, 7), 2.7, .5, 'Y', 'OR', 'x')
        L.disque((0, -.2, 7), 2.25, .4, 'Y', 'LU', 'x')
        L.rayons((0, .1, 7), 2.7, 4.0, .6, .3, 'OR', 'x', 12, alterne=.55)


def soleil_miroirs():
    L = Lieu(4)
    L.terrain(lambda x, y: dune(x, y, .35), 42, 'SA')
    parois(L, 29, GRES, 34, portes=(90,))
    for r, c in ((13, 'S5'), (12.4, 'OR'), (11.8, 'S1'), (5, 'OR'), (4.5, 'LA')):
        L.fut(0, 4, -.6 + (13 - r) * .015, r, .75, c)
    for k in range(12):
        R = rot('Z', 30 * k)
        p = R @ Vector((8.6, 0, .35)) + Vector((0, 4, 0))
        L.box(p, (6, .35, .12), 'OR' if k % 3 else 'GS', 'x', R)
    # porte-soleil et chambre au trésor
    with L.en(0, 27):
        for sx in (-1, 1):
            L.b(sx * 7, 0, -1, 4, 4.5, 17, 'S5')
            glyphes(L, sx * 7, -2.4, 2, 14, cle='GS' if sx > 0 else 'LU')
            L.b(sx * 5.6, 1.2, 0, 2.6, 1.0, 14, 'OR')
            L.b(sx * 5.5, 1.0, 2, 1.8, 1.0, 9, 'LA')
        L.b(0, 0, 15.5, 19, 5, 3, 'S1')
        L.b(0, 0, 18.5, 20, 5.4, .8, 'OR')
        L.disque((0, -2.7, 17), 2.4, .5, 'Y', 'OR', 'x')
        L.disque((0, -3.0, 17), 1.7, .5, 'Y', 'GS', 'x')
        L.b(0, 12, -1, 16, 1, 16, 'S3')
        L.lampe(0, 5, 8, 'ffc860', 5000)
    or_en_tas(L, -1.5, 33, 4.2, 110)
    or_en_tas(L, 3.4, 30.5, 2.2, 45)
    sarcophage(L, 0, 37, 0, 0, debout=True, s=1.2)
    # les trois miroirs et le trajet de la lumière
    m1, m2, m3 = (-17, 1), (15.5, -2), (-9.5, 18)
    miroir(L, *m1, 62)
    miroir(L, *m2, -68)
    miroir(L, *m3, 60)
    trajet = [(-21, 3, 36), (m1[0], m1[1], 7), (m2[0], m2[1], 7), (m3[0], m3[1], 7), (0, 24.2, 16.6)]
    for p, q in zip(trajet, trajet[1:]):
        L.barre(p, q, .5, 'RF')
        L.barre(p, q, 1.5, 'RS')
    for x, y in (m1, m2, m3):
        L.lampe(x, y - 1.5, 7.5, 'ffe0a0', 1300)
    L.box((-21, 3, 37), (4.5, 4.5, 1), 'RF')
    for a in (12, 40, 140, 168):
        colonne(L, 24.5 * math.cos(math.radians(a)), 4 + 22 * math.sin(math.radians(a)), 16, cassee=a == 40)
    for x, y in ((-7.5, 22), (7.5, 22), (21, -9)):
        brasero(L, x, y, force=1200)
    chacal_assis(L, 13, 19, -20, .75, -.6)
    eboulis(L, 40, 15, 27, ('S2', 'S3', 'S5'), 1.6)
    L.joueur(8, -4.5, 150)
    L.mob(MS.SCARABEE, -5, -3, 20)
    L.mob(MS.ESPRIT, 15, 11, -25, z=2)
    return L, ((5, -33, 18), (-.5, 10, 6), 23)


def soleil_boss():
    L = Lieu(5)
    L.terrain(lambda x, y: dune(x, y, .4), 48, 'SA')
    parois(L, 34, GRES, 46, penche=.08)
    for r, c in ((26, 'S3'), (25.4, 'S5'), (19, 'OR'), (18.4, 'S1'), (9, 'OR'), (8.5, 'LA')):
        L.fut(0, 0, -.7 + (26 - r) * .012, r, .8, c)
    for k in range(16):  # mosaïque : moitié soleil, moitié lune
        R = rot('Z', 22.5 * k)
        L.box(R @ Vector((13.6, 0, .34)), (8, .6, .12), 'GS' if 4 < k < 13 else 'LU', 'x', R)
    L.disque((0, 0, .36), 4.5, .1, 'Z', 'GS', 'x')
    # estrade, trône, soleil mural
    for k in range(5):
        L.b(0, 25 + k * .9, -.2 + k * 1.1, 26 - k * 2.6, 12 - k * 1.6, 1.1, ('S5', 'S1')[k % 2])
        L.b(0, 19.05 + k * 1.7, .75 + k * 1.1, 26 - k * 2.6, .2, .16, 'OR')
    with L.en(0, 29.5, 5.2):
        L.b(0, 0, 0, 7.5, 5, 3, 'OR')
        L.b(0, 1.9, 3, 7.5, 1.3, 11, 'OR')
        L.b(0, 1.2, 3.5, 5.4, .5, 9, 'LA')
        for sx in (-1, 1):
            L.b(sx * 3.4, -.2, 3, 1.2, 4.6, 2.2, 'OF')
            L.b(sx * 3.4, -2.7, 4.4, 1.5, 1.5, 1.6, 'OR')
            L.ligne([(sx * 3.4, 1.9, 13), (sx * 5.2, 1.9, 16), (sx * 4.4, 1.9, 19)], .9, .9, 'OR', 'x')
        glyphes(L, 0, .85, 5, 7)
    c = (0, 31.5, 26)
    L.disque(c, 6.2, .9, 'Y', 'GL', 'x')
    L.disque((0, 31, 26), 4.6, .9, 'Y', 'GS', 'x')
    L.anneau((0, 31, 26), 7.4, 1.4, 1.2, 'Y', 'OR', 'x', 28)
    L.anneau((0, 30.6, 26), 9.2, .8, .8, 'Y', 'LU', 'x', 16, 100, 260)
    L.rayons((0, 31.2, 26), 8.2, 14, 1.8, .8, 'OR', 'x', 20, alterne=.6)
    L.lampe(0, 22, 26, 'ffc870', 7000, 3)
    for a in (-8, 18, 44, 136, 162, 188):
        colonne(L, 28 * math.cos(math.radians(a)), 28 * math.sin(math.radians(a)), 22, cassee=a in (-8, 162))
    chacal_assis(L, -17, 21, 25, 1.25)
    chacal_assis(L, 17, 21, -25, 1.25)
    for a in (-20, 4, 31, 149, 176, 200):
        brasero(L, 24 * math.cos(math.radians(a)), 24 * math.sin(math.radians(a)), feu=('GL', 'GS'), s=1.2, force=2000)
    for a in (58, 122):
        with L.en(rz=a - 90):
            for k in range(4):
                L.b(-2 + k * 1.1, 31, 0, 1.0, .5, 27 - k, 'CS')
    eboulis(L, 30, 26, 32, ('S2', 'S3'), 2)
    L.mob(MS.PHARAON, 0, 6, 0)
    L.joueur(-7.5, -19, 195)
    L.joueur(7, -20.5, 168)
    return L, ((-5, -52, 17), (0, 12, 12), 26)


# ================================================================ NIVEAU 10 : Citadelle des Tempêtes

BASALTE = ('R1', 'R3', 'R3', 'R4', 'R2')


def nuages(L, n, zone, z, t0=2.5, t1=5.5, cles=('N1', 'N2', 'N3', 'N4')):
    """zone(rng) -> (x, y) ; amas de blocs de nuage."""
    for _ in range(n):
        x, y = zone(L.rng)
        t = L.rng.uniform(t0, t1)
        L.box((x, y, z + L.rng.uniform(-.8, .8)), (t, t * L.rng.uniform(.7, 1.1), t * .6), L.rng.choice(cles), 'x', rot('Z', L.rng.uniform(0, 90)) @ rot('X', L.rng.uniform(-9, 9)))


def anneau_zone(r0, r1, a0=0, a1=360):
    def zone(rng):
        a, d = math.radians(rng.uniform(a0, a1)), math.sqrt(rng.uniform(r0 * r0, r1 * r1))
        return d * math.cos(a), d * math.sin(a)
    return zone


def mur(L, x, y, l, h, rz=0, z=0, casse=True, ep=2.2):
    """Mur de moellons à créneaux, en partie écroulé."""
    r = L.rng
    with L.en(x, y, z, rz):
        n = max(1, round(l / 2.2))
        for k in range(n):
            u = -l / 2 + (k + .5) * l / n
            hh = h * (r.uniform(.45, 1) if casse else 1)
            zz, i = -1, 0
            while zz < hh:
                L.b(u + (.5 if i % 2 else 0), r.uniform(-.1, .1), zz, l / n + .02, ep + r.uniform(-.2, .2), 1.5, r.choice(('R1', 'R2', 'R5', 'R1')))
                zz += 1.5
                i += 1
            if k % 2 == 0 and hh > h * .9:
                L.b(u, 0, zz, l / n, ep + .4, 1.5, 'R2')


def banniere(L, x, y, z, rz=0, h=7, l=3):
    with L.en(x, y, z, rz):
        L.barre((-l / 2 - .5, 0, 0), (l / 2 + .5, 0, 0), .3, 'OR')
        for k in range(5):
            hh = h * (.65 + .35 * L.rng.random())
            L.b(-l / 2 + (k + .5) * l / 5, 0, -hh, l / 5 * .98, .14, hh, ('T1', 'T2')[k % 2])
        L.box((0, -.15, -h * .32), (1.3, .12, 1.3), 'OR', 'x', rot('Y', 45))
        eclair(L, [(.25, -.3, -h * .2), (-.2, -.3, -h * .3), (.2, -.3, -h * .34), (-.2, -.3, -h * .46)], .22)


def paratonnerre(L, x, y, h=16, z=0, actif=True, rz=0):
    with L.en(x, y, z, rz):
        L.fut(0, 0, -.4, 3.2, 1.2, 'R2')
        L.fut(0, 0, .8, 2.5, .8, 'A1')
        for k in range(4):
            with L.en(rz=90 * k + 45):
                L.barre((2.4, 0, .8), (.6, 0, 4.4), .5, 'A2')
        L.fut(0, 0, 1.4, .55, h - 3, 'A3')
        for k in range(5):
            L.fut(0, 0, 4.4 + k * (h - 9) / 5, 1.5 - .13 * k, .5, 'CU')
        L.fut(0, 0, h - 2.4, 1.2, .5, 'A2')
        L.orbe((0, 0, h - .6), 1.7, 'GF' if actif else 'A1', 'x')
        L.barre((0, 0, h), (0, 0, h + 4), .35, 'CU')
        for k in range(3):
            with L.en(rz=120 * k):
                L.barre((0, 0, h + .6), (1.6, 0, h + 2.6), .25, 'CU')
        L.barre((1.6, -1.7, 1.2), (2.4, -2.9, 3.2), .3, 'BO')
        if actif:
            L.lampe(0, -1.5, h, '60d0ff', 2600)


def ilot(L, x, y, z, t, cristal=True):
    with L.en(x, y, z, L.rng.uniform(0, 90)):
        for k in range(4):
            s = t * (1 - .24 * k)
            L.b(L.rng.uniform(-.3, .3), L.rng.uniform(-.3, .3), -k * t * .28, s, s * .9, t * .3, ('R2', 'R1', 'R3', 'R4')[k], 15 * k)
        if cristal:
            for dx, h in ((0, 2.4), (.9, 1.5), (-.8, 1.3)):
                L.b(dx, 0, t * .25, .6, .6, h, 'GV' if t > 4 else 'GF', 45, ry=dx * 14)


def arche(L, x, y, l=12, h=13, rz=0, cassee=False):
    with L.en(x, y, rz=rz):
        for sx in (-1, 1):
            for k in range(int(h * .6 / 2)):
                L.b(sx * l / 2, L.rng.uniform(-.1, .1), -1 + k * 2, 2.8 - .1 * (k % 2), 2.8, 2.02, ('R1', 'R2')[k % 2])
            L.b(sx * l / 2, 0, h * .6 - 1, 3.4, 3.4, .8, 'R5')
        n = 11
        for k in range(n):
            if cassee and k in (6, 7, 8):
                continue
            a = math.pi * (k + .5) / n
            L.box((l / 2 * math.cos(a), 0, h * .6 + l * .42 * math.sin(a)), (2.4, 2.6, l * .16), ('R2', 'R5')[k % 2], 'x', rot('Y', -math.degrees(a)))
        if not cassee:
            L.box((0, -1.4, h * .6 + l * .42), (1.2, .4, 1.2), 'GV', 'x', rot('Y', 45))


def pluie(L, n, x0, x1, y0, y1, h):
    for _ in range(n):
        x, y, z = L.rng.uniform(x0, x1), L.rng.uniform(y0, y1), L.rng.uniform(2, h)
        L.barre((x, y, z), (x + .35, y, z - 2.2), .06, 'PL')


def tempete_gouffre():
    L = Lieu(11)
    R = 21
    L.terrain(lambda x, y: None if x * x + y * y < R * R else .25 * math.sin(x * .5) * math.cos(y * .4), 46, 'R1', 120)
    parois(L, 38, BASALTE, 44, strates=False)
    for k in range(50):
        a = 360 * k / 50
        for i in range(3):
            d = R + 1.1 + L.rng.uniform(-.5, .5)
            L.b(d * math.cos(math.radians(a)), d * math.sin(math.radians(a)), -5 - i * 5, 2.8, 3.1, L.rng.uniform(4.6, 5.4), L.rng.choice(BASALTE), a + L.rng.uniform(-6, 6))
    nuages(L, 330, anneau_zone(5, 21), -9, 3, 6)
    nuages(L, 60, anneau_zone(8, 20), -6.4, 2, 3.6, ('N2', 'N4', 'N1'))
    for x, y in ((-11, -9), (12, -4), (2, 15)):
        L.lampe(x, y, -5, '7a60ff', 5000, 2)
    # tour centrale brisée
    for k in range(4):
        L.fut(0, 0, -16 + k * 4, 8.4 - .2 * k, 4.05, ('R3', 'R1')[k % 2])
    L.fut(0, 0, -.2, 9.2, .7, 'R5')
    for k in range(9):
        r = 5.6 - .12 * k
        n = 16
        for i in range(n):
            if k == 8 and i in (1, 2, 3, 8, 9) or k == 7 and i in (2, 3):
                continue
            with L.en(rz=360 * (i + .5 * (k % 2)) / n):
                L.b(r, 0, .5 + k * 2.1, 2, TAU * r / n * 1.02, 2.12, L.rng.choice(('R1', 'R2', 'R5')))
    for k in (2, 5):
        L.anneau((0, 0, .5 + k * 2.1), 6.6, .6, .5, 'Z', 'CU', 'x', 24)
    L.b(0, -5.8, .5, 3.6, 2.4, 5.6, 'A3')
    L.b(0, -6.3, .5, 2.6, 2, 4.6, 'GF')
    for a in (-40, 40, 130, 220):
        with L.en(rz=a):
            L.b(0, -6.2, 9.4, 1.1, 1, 3, 'GV')
    for k in range(4):
        with L.en(rz=90 * k + 20):
            L.ligne([(4.8, 0, 19), (5.8, 0, 22), (3.8, 0, 25.4)], [1.2, .8], 1, 'A3', 'x')
    L.orbe((0, 0, 24.4), 3.2, 'GF', 'x')
    L.orbe((0, 0, 24.4), 2.6, 'GB', 'x')
    L.anneau((0, 0, 24.4), 4.6, .4, .4, 'Z', 'GV', 'x', 20)
    L.lampe(0, -4, 25, '70d8ff', 22000, 2)
    for p in ((-7, 4, 46), (9, 8, 46)):
        foudre(L, p, (0, 0, 26), .7, 2.4, 9)
    banniere(L, -2.9, -6.6, 15.5, -10, 7, 2.4)
    banniere(L, 3.2, -6.5, 15.5, 12, 8, 2.4)
    # ponts à chaînes
    for a in (-90, 35, 145):
        with L.en(rz=a + 90):
            for k in range(8):
                if a != 35 or k != 4:
                    L.b(L.rng.uniform(-.12, .12), -9.8 - k * 1.55, -.5 - .35 * math.sin(math.pi * k / 7), 4.8, 1.4, .5, ('R5', 'R2')[k % 2], L.rng.uniform(-2, 2))
            for sx in (-1, 1):
                for yy in (-9.2, -22):
                    L.b(sx * 2.9, yy, -.8, 1.2, 1.2, 4.6, 'R3')
                    L.box((sx * 2.9, yy, 4.4), (.8, .8, .8), 'GF', 'x', rot('X', 45) @ rot('Y', 45))
                for k in range(8):
                    y0, y1 = -9.2 - k * 1.6, -10.8 - k * 1.6
                    f = lambda u: 3 - 1.1 * math.sin(math.pi * u / 8)
                    L.barre((sx * 2.9, y0, f(k)), (sx * 2.9, y1, f(k + 1)), .24, 'A3')
    for x, y, z, t in ((-15, 5, 5, 5), (15, 11, 8, 6), (-12, -13, 1, 3.4), (13, -12, 3, 4), (-21, 17, 14, 6), (23, 4, 15, 4.5), (6, 19, 13, 4)):
        ilot(L, x, y, z, t)
    mur(L, -27, 6, 14, 8, 70)
    mur(L, 28, 8, 14, 9, -70)
    arche(L, 0, 31, 12, 13)
    for x, y in ((-7, -27), (7, -27), (26, -10), (-27, -8)):
        brasero(L, x, y, feu=('GF', 'GB'), pied='R3', couleur='60d0ff', force=1800)
    eboulis(L, 60, 24, 36, BASALTE)
    nuages(L, 60, anneau_zone(29, 36, 10, 170), 33, 3, 7)
    L.joueur(0, -26.5, 180)
    L.mob(MT.WYVERNE, -15, -2, 35, 'attaque', 9)
    L.mob(MT.CHEVALIER, 1, -15, 0, 'attaque', -.1)
    L.mob(MT.SPECTRE, 14.5, -8.5, -28, 'attaque', 5)
    return L, ((9, -60, 28), (0, 2, 7), 25)


def tempete_camp():
    L = Lieu(12)
    L.terrain(lambda x, y: .3 * math.sin(x * .4) * math.cos(y * .35), 40, 'R1')
    parois(L, 27, BASALTE, 32, strates=False, portes=(90,))
    with L.en(0, 24):  # porte fortifiée
        for sx in (-1, 1):
            L.fut(sx * 9, 0, -1, 3.6, 17, 'R1')
            for z in (4, 10):
                L.fut(sx * 9, 0, z, 3.8, .7, 'R5')
            for k in range(8):
                with L.en(sx * 9, 0, 16, 45 * k):
                    L.b(3.3, 0, 0, 1.2, 1.6, 1.8, 'R2')
            L.b(sx * 9, -3.6, 6.6, 1, .4, 2.6, 'GF')
            banniere(L, sx * 9, -4.1, 15, 0, 6, 2.6)
        L.b(0, 0, 11.5, 12, 4, 4.2, 'R2')
        for k in range(5):
            L.b(-4.8 + k * 2.4, 0, 15.7, 1.4, 4.2, 1.6, 'R5')
        for k in range(6):  # herse levée
            L.barre((-4.5 + k * 1.8, -.6, 8.2), (-4.5 + k * 1.8, -.6, 12), .35, 'A3')
        L.box((0, -2.2, 13.6), (2, .5, 2), 'OR', 'x', rot('Y', 45))
        L.box((0, -2.5, 13.6), (1.2, .4, 1.2), 'GV', 'x', rot('Y', 45))
        L.b(0, 8, -1, 13, 1, 14, 'CI')
        L.lampe(0, 4, 7, '6f90ff', 4000)
    paratonnerre(L, -10.5, 9, 18)
    foudre(L, (-15, 12, 38), (-10.5, 9, 22), .55, 1.8)
    tente(L, 12.5, 2, -55, 'TO', 'T2')
    mur(L, -18, -4, 13, 5.5, 75)
    mur(L, 19.5, -8, 10, 5, -70)
    brasero(L, 1, 1.5, feu=('GL', 'GS'), pied='R3', couleur='ffa050', force=2600, s=1.15)
    for a in range(30, 390, 60):
        L.b(1 + 4 * math.cos(math.radians(a)), 1.5 + 4 * math.sin(math.radians(a)), -.4, 1.5, 1.1, 1.2, 'R5', a)
    caisses(L, 8, -7, -20)
    caisses(L, -13, 0, 25)
    with L.en(7.5, 8.5, rz=-15):  # râtelier d'armes
        for sx in (-2, 2):
            L.b(sx, 0, 0, .4, .4, 3.6, 'BF')
        L.b(0, 0, 2.8, 4.8, .4, .4, 'BO')
        for k in range(4):
            x = -1.5 + k
            L.barre((x, -.8, 0), (x, 0, 5.2), .18, 'BO')
            L.b(x, .05, 5.1, .5, .2, 1.1, 'AC')
    for x, y, l in ((-4, -6, 5), (5, -1.5, 3.4), (-5, 13, 4)):
        L.fut(x, y, .05, l / 2, .22, 'EA')
    for k in range(6):
        L.b(L.rng.uniform(-.3, .3), 9 + k * 2, -.1, 6, 1.8, .4, ('R5', 'R2')[k % 2], L.rng.uniform(-4, 4))
    for x, y in ((-4.8, 17), (4.8, 17)):
        L.barre((x, y, 0), (x, y, 5), .35, 'BF')
        L.b(x, y, 5, .9, .9, 1.1, 'GF')
        L.lampe(x, y - 1, 5.5, '70d0ff', 800)
    nuages(L, 34, anneau_zone(21, 26, 20, 160), 25, 3, 6)
    pluie(L, 150, -20, 20, -8, 22, 26)
    eboulis(L, 50, 13, 25, BASALTE, 1.8)
    L.joueur(-2, -5.5, 165)
    return L, ((5, -27, 13), (-.5, 8, 6), 23)


def tempete_galerie():
    L = Lieu(13)
    L.terrain(lambda x, y: .15 * math.sin(x * .6) * math.cos(y * .4), 64, 'R3', 80)
    couloir(L, BASALTE, 12.5, 60, 23, strates=False)
    for k in range(34):
        for i in range(3):
            if L.rng.random() > .12:
                L.b(-2.5 + i * 2.5, -20 + k * 2.25, -.15, 2.4, 2.15, .45, L.rng.choice(('R5', 'R2', 'R1')), L.rng.uniform(-2, 2))
    for i in range(6):
        y = -4 + i * 10
        arche(L, 0, y, 17, 15, cassee=i in (1, 4))
        for sx in (-1, 1):
            if (i + sx) % 3:  # fenêtre ouverte sur l'orage
                L.b(sx * 10.9, y + 5, 4.2, .8, 4.6, 7.5, 'CI')
                for dy in (-2.6, 2.6):
                    L.b(sx * 10.4, y + 5 + dy, 3.4, 1.4, .8, 9, 'R5')
                L.b(sx * 10.4, y + 5, 3, 1.6, 6.4, 1, 'R5')
                L.b(sx * 10.4, y + 5, 11.9, 1.6, 6.4, 1, 'R5')
                L.b(sx * 10.4, y + 5, 4, .5, .4, 8, 'A3')
                eclair(L, [(sx * 10.3, y + 4, 11), (sx * 10.3, y + 5.2, 9), (sx * 10.3, y + 4.6, 8), (sx * 10.3, y + 6, 5)], .35)
                L.lampe(sx * 8.5, y + 5, 8, '7c98ff', 1500)
            else:
                banniere(L, sx * 9.6, y + 5, 12, -sx * 90, 8, 3.2)
        if i % 2 == 0:
            for sx in (-1, 1):
                brasero(L, sx * 5.8, y + 2.5, feu=('GF', 'GB'), pied='R2', couleur='60d0ff', s=.85, force=1200)
    with L.en(-6, 9.5, 0, 25):  # statue de chevalier brisée
        L.b(0, 0, -.4, 4, 4, 2.2, 'R5')
        for sx in (-1, 1):
            L.b(sx * .8, 0, 1.8, 1.1, 1.4, 4, 'R2')
        L.b(0, 0, 5.8, 3, 1.8, 2.2, 'R2', ry=6)
    L.b(-3.4, 6, 0, 2.2, 2, 2.2, 'R2', 30, 40, 10)
    for x, y, l in ((2, -8, 4.4), (-3, 1, 3.2), (3.4, 13, 3.6), (-1, 24, 4.4)):
        L.fut(x, y, .16, l / 2, .22, 'EA')
    for y in (6, 36):
        for k in range(6):
            t = L.rng.uniform(1, 2.6)
            L.b(5 + L.rng.uniform(-2, 2), y + L.rng.uniform(-2, 2), 0, t, t, t, L.rng.choice(('R1', 'R2', 'R5')), 30 * k, 15, 20)
    L.b(0, 58, 0, 13, 1, 16, 'GF')
    L.lampe(0, 52, 9, '70c8ff', 14000, 2)
    pluie(L, 110, -5, 5, -6, 34, 19)
    L.joueur(3.4, 1.5, 172)
    L.mob(MT.CHEVALIER, -3.2, 13, -10, 'attaque')
    L.mob(MT.CHEVALIER, 5, 19, 12)
    L.mob(MT.SPECTRE, .5, 30, 2, 'attaque', 5)
    return L, ((-.5, -12, 12), (0, 20, 5.5), 21)


def tempete_rods():
    L = Lieu(14)
    L.terrain(lambda x, y: .2 * math.sin(x * .4) * math.cos(y * .35), 42, 'R1')
    parois(L, 30, BASALTE, 36, strates=False, portes=(90,))
    for r, c in ((14, 'R3'), (13.3, 'R5'), (10, 'CU'), (9.5, 'R2'), (4.6, 'CU'), (4.1, 'A4')):
        L.fut(0, 3, -.6 + (14 - r) * .015, r, .75, c)
    L.disque((0, 3, .42), 2.8, .12, 'Z', 'GF', 'x')
    with L.en(0, 28):  # porte scellée et trésor
        for sx in (-1, 1):
            L.b(sx * 7.6, 0, -1, 4.4, 4.6, 17, 'R2')
            for z in (3, 8, 13):
                L.b(sx * 7.6, 0, z, 4.8, 5, .8, 'CU')
            L.b(sx * 7.6, -2.5, 4.4, .8, .4, 8, 'GF')
            L.b(sx * 5.2, .6, 0, 1.2, 1.2, 14, 'A2')
            for z in (2, 6, 10):
                L.b(sx * 4.8, .2, z, 1.2, 1, 2, 'A1')
        L.b(0, 0, 15.5, 20, 5, 3.2, 'R1')
        L.b(0, 0, 18.7, 21, 5.4, .8, 'CU')
        for k, x in enumerate((-4.4, 0, 4.4)):
            L.disque((x, -2.7, 17.1), 1.3, .5, 'Y', 'CU', 'x')
            L.disque((x, -3.0, 17.1), .9, .5, 'Y', 'GF' if k < 2 else 'A4', 'x')
        L.b(0, 12, -1, 17, 1, 16, 'R4')
        L.lampe(0, 5, 8, 'a070ff', 5000)
    for _ in range(30):
        x, y = L.rng.uniform(-4.5, 4.5), L.rng.uniform(31, 37)
        h = L.rng.uniform(1, 3.6)
        L.b(x, y, -.2, h * .3, h * .3, h, L.rng.choice(('GV', 'GV', 'GF', 'OR')), 45, L.rng.uniform(-22, 22), L.rng.uniform(-22, 22))
    with L.en(0, 32.5):
        L.b(0, 0, 0, 4, 2.6, 2, 'BO')
        L.b(0, 1, 2, 4, 2.4, 1, 'BC', rx=-50)
        L.b(0, -.1, 1.7, 3.4, 2, .6, 'OR')
        for sx in (-1.6, 0, 1.6):
            L.b(sx, 0, 0, .35, 2.75, 2.05, 'CU')
    pos = ((-16.5, 3, True), (16, 0, True), (-9.5, 19, False))
    for x, y, actif in pos:
        paratonnerre(L, x, y, 14, actif=actif, rz=20 if x > 0 else -30)
        a, b = Vector((x, y, .22)), Vector((x * .22, 3 + (y - 3) * .22, .22))
        L.barre(a, b, 1.1, 'A3', .3)
        L.barre(a + Vector((0, 0, .1)), b + Vector((0, 0, .1)), .45, 'GF' if actif else 'CU', .3)
        if actif:
            foudre(L, (x * 1.15, y + 3, 40), (x, y, 18), .5, 1.6)
    L.barre((0, 7.4, .3), (0, 26, .3), 1.1, 'A3', .3)
    L.barre((0, 7.4, .42), (0, 26, .42), .45, 'GF', .3)
    foudre(L, (-16.5, 3, 13.6), (16, 0, 13.6), .4, 1.6, 12)
    mur(L, 22, 13, 12, 8, -50)
    mur(L, -23, 12, 11, 7, 55)
    banniere(L, 18.8, 10.4, 10, -50, 6, 2.6)
    for x, y in ((-6.2, 23), (6.2, 23), (21, -9)):
        brasero(L, x, y, feu=('GF', 'GB'), pied='R3', couleur='60d0ff', force=1300)
    for x, y, l in ((-7, -7, 4), (9, -8, 3.2)):
        L.fut(x, y, .06, l / 2, .25, 'EA')
    nuages(L, 36, anneau_zone(22, 28, 15, 165), 29, 3, 6)
    pluie(L, 110, -20, 20, -6, 24, 26)
    eboulis(L, 45, 16, 28, BASALTE, 1.7)
    L.joueur(8.5, -5.5, 150)
    L.mob(MT.GOLEM, -8.5, 5, 18)
    return L, ((6, -34, 18), (-.5, 10, 7.2), 23)


def tempete_boss():
    L = Lieu(15)
    L.terrain(lambda x, y: None if math.hypot(x, y) > 31.5 else 0, 40, 'R1', 110)
    parois(L, 41, BASALTE, 48, strates=False)
    for r, c in ((31.5, 'R3'), (30.6, 'R2'), (23, 'CU'), (22.3, 'R5'), (10.5, 'CU'), (9.9, 'A3')):
        L.fut(0, 0, -.9 + (32 - r) * .012, r, 1.0, c)
    for k in range(54):
        a = math.radians(360 * k / 54)
        L.b(31.2 * math.cos(a), 31.2 * math.sin(a), -9 - L.rng.uniform(0, 3), 2.6, 3.7, 9.4, L.rng.choice(BASALTE), math.degrees(a))
    nuages(L, 260, anneau_zone(33, 42), -4, 3, 6.5)
    nuages(L, 50, anneau_zone(33, 40), -1.2, 2, 4, ('N2', 'N4'))
    for k in range(12):
        with L.en(rz=30 * k + 15):
            eclair(L, [(11.5, 0, .25), (14, 1, .25), (16.5, -1, .25), (19, .8, .25), (21.5, 0, .25)], .5)
    L.disque((0, 0, .2), 6.5, .12, 'Z', 'GV', 'x')
    L.disque((0, 0, .24), 5.6, .12, 'Z', 'A3', 'x')
    # estrade et trône de lames brisées
    for k in range(4):
        L.b(0, 25 + k * .8, 0 + k * 1.2, 22 - k * 2.6, 11 - k * 1.7, 1.2, ('R5', 'R2')[k % 2])
    with L.en(0, 28, 4.6):
        L.b(0, 0, 0, 7, 4.6, 3, 'A3')
        L.b(0, 1.8, 3, 6.4, 1.2, 8, 'A1')
        L.b(0, 1.1, 4, 4.2, .4, 6, 'T2')
        for sx in (-1, 1):
            L.b(sx * 3.3, -.2, 3, 1.1, 4.2, 2, 'A2')
            L.box((sx * 3.3, -2.4, 5), (1.1, 1.1, 1.1), 'GV', 'x', rot('X', 45) @ rot('Y', 45))
        for k in range(11):
            R = rot('Y', -75 + 15 * k)
            o, h = Vector((0, 2.4, 8)), 8 + 2.4 * (k % 2)
            q = lambda u: o + R @ Vector((0, 0, u))
            L.barre(q(2), q(h), 1.1, 'AC', .3)
            L.barre(q(2.4), q(h - 1), .3, 'GV' if k % 2 else 'GF', .42)
            L.box(q(h + .1), (.75, .3, .75), 'AC', 'x', R @ rot('Y', 45))
    L.lampe(0, 22, 14, 'a070ff', 9000, 2)
    # cercle de pylônes reliés par la foudre
    sommets = []
    for a in (-18, 12, 42, 138, 168, 198):
        x, y = 27 * math.cos(math.radians(a)), 27 * math.sin(math.radians(a))
        paratonnerre(L, x, y, 15)
        sommets.append((x, y, 14.6))
    for i, j in ((0, 1), (1, 2), (3, 4), (4, 5)):
        foudre(L, sommets[i], sommets[j], .4, 1.3)
    for sx in (-1, 1):
        mur(L, sx * 16.5, 26, 9, 10, -sx * 28)
        banniere(L, sx * 15.4, 24.2, 11, -sx * 28, 8, 3.2)
    # œil du cyclone au plafond
    for k in range(5):
        r = 9 + k * 4.2
        for i in range(16 + 4 * k):
            with L.en(0, 6, 43 - k * 1.5, 360 * i / (16 + 4 * k) + 9 * k):
                t = L.rng.uniform(3.2, 5.2)
                L.box((r, 0, 0), (t, TAU * r / (16 + 4 * k) * 1.05, 2.4), L.rng.choice(('N1', 'N2', 'N3', 'N3')), 'x', rot('Y', 14))
    L.lampe(0, 4, 38, '90b8ff', 26000, 4)
    foudre(L, (-6, 12, 42), (-12, 21, 1), .7, 2.6, 9)
    foudre(L, (8, 10, 42), (14, 17, 1), .7, 2.6, 9)
    for x, y, z, t in ((-35, 6, 8, 5), (35, 12, 12, 6), (-29, 27, 18, 6), (28, 29, 20, 5)):
        ilot(L, x, y, z, t)
    eboulis(L, 26, 24, 30, BASALTE, 1.8)
    L.mob(MT.ROI, 0, 6, 0)
    L.joueur(-7.5, -19, 195)
    L.joueur(7, -20.5, 168)
    return L, ((5, -55, 18), (0, 12, 14), 25)


# ================================================================ rendus

THEMES = dict(
    soleil=dict(lieux=[soleil_gouffre, soleil_camp, soleil_galerie, soleil_miroirs, soleil_boss], fond='8f857c', force=.95,
                cle=('fff1dc', 2.5), contre=('8fb4ff', 1.5)),
    tempetes=dict(lieux=[tempete_gouffre, tempete_camp, tempete_galerie, tempete_rods, tempete_boss], fond='46557e', force=1.1,
                  cle=('dbe5ff', 2.4), contre=('9a78ff', 1.4)))


def rendre(th, lieu, largeur, hauteur, chemin):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    A.MATS.clear()
    sc = bpy.context.scene
    w = bpy.data.worlds.new('M')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = A.lineaire(th['fond'])
    w.node_tree.nodes['Background'].inputs[1].default_value = th['force']
    sc.world = w
    sc.render.engine = 'BLENDER_EEVEE'
    sc.eevee.taa_render_samples = 12 if RAPIDE else 48
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.exposure = .1
    for (couleur, force), angles in ((th['cle'], (38, 0, -28)), (th['contre'], (-52, 0, 30))):
        d = bpy.data.lights.new('S', 'SUN')
        d.color, d.energy, d.angle = A.lineaire(couleur)[:3], force, .15
        o = bpy.data.objects.new('S', d)
        o.rotation_euler = [math.radians(v) for v in angles]
        bpy.context.collection.objects.link(o)
    L, (pos, cible, focale) = lieu()
    print('LIEU', lieu.__name__, len(L.boites), 'pieces de decor')
    L.poser()
    cam = bpy.data.cameras.new('Cam')
    cam.lens, cam.clip_end = focale, 500
    o = bpy.data.objects.new('Cam', cam)
    o.location = pos
    o.rotation_euler = (Vector(cible) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(o)
    sc.camera = o
    k = .5 if RAPIDE else 1
    sc.render.resolution_x, sc.render.resolution_y = int(largeur * k), int(hauteur * k)
    sc.render.image_settings.file_format = 'PNG'
    sc.render.filepath = chemin
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(chemin)
    px = A.np.empty(len(im.pixels), A.np.float32)
    im.pixels.foreach_get(px)
    return px.reshape(im.size[1], im.size[0], 4).copy()


if __name__ == '__main__':
    os.makedirs(SORTIE, exist_ok=True)
    tmp = os.path.join(tempfile.mkdtemp(), 'r.png')
    for nom in [t for t in THEMES if t in ARGS] or list(THEMES):
        th = THEMES[nom]
        if NUMEROS:
            for i in NUMEROS:
                rendre(th, th['lieux'][i - 1], 1200, 800, os.path.join(SORTIE, f'essai_{nom}_{i}.png'))
            continue
        images = [rendre(th, lieu, *((2400, 1300) if i == 0 else (1200, 800)), tmp) for i, lieu in enumerate(th['lieux'])]
        A.enregistrer([[images[0]], images[1:3], images[3:5]], os.path.join(SORTIE, nom + '.jpg'))
