"""Aperçus 3D : cinq idées de chemin entre le quai des profondeurs, les tunnels privés et les grottes coop.

Maquette simplifiée (rien n'est exporté vers le jeu), aux vraies positions : monde/Disposition.lua, monde/Mine.lua,
server/Grottes.server.lua. Repère Blender : X = X Roblox, Y = -(Z Roblox) - 425, Z = hauteur ; centre de la caverne en (0, 0).

blender -b --factory-startup --python blender/chemins_caverne.py -- [numéros des idées] [--rapide]
Sortie : previews/chemins/ (une planche par idée : vue d'ensemble, vue du joueur à la sortie du quai, vue vers le coop, puis les gros plans)
"""
import math
import os
import random
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SORTIE = os.path.join(RACINE, 'previews', 'chemins')
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
RAPIDE = '--rapide' in ARGS
CHOIX = [int(a) for a in ARGS if a.isdigit()] or [1, 4]  # idées retenues ; 2, 3 et 5 restent disponibles

ANGLES = [math.radians(-62.5 + 25 * i) for i in range(6)]
CERCLES = [Vector((55.5 * math.sin(a), 55.5 * math.cos(a))) for a in ANGLES]
R_CERCLE = 5.5
SORTIE_GARE = Vector((-13.45, -14.5))
COOP = Vector((37, -9))  # milieu du bord de la dalle des grottes
COOP_CERCLES = [Vector((48.75, 0.6)), Vector((48.75, -18.6))]
R_COOP = 7.9

# ---------------------------------------------------------------- matériaux

MATS = {}


def mat(nom, couleur, rugosite=0.8, metal=0.0, emission=0.0, grain=0.0):
    """Couleur sRGB 0-255. grain : variation de teinte par bruit."""
    if nom in MATS:
        return nom
    lin = [((c / 255 + 0.055) / 1.055) ** 2.4 if c > 10 else c / 255 / 12.92 for c in couleur] + [1]
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n['Principled BSDF']
    b.inputs['Base Color'].default_value = lin
    b.inputs['Roughness'].default_value = rugosite
    b.inputs['Metallic'].default_value = metal
    if emission:
        b.inputs['Emission Color'].default_value = lin
        b.inputs['Emission Strength'].default_value = emission
    if grain:
        coord = n.new('ShaderNodeTexCoord')
        bruit = n.new('ShaderNodeTexNoise')
        bruit.inputs['Scale'].default_value = grain
        bruit.inputs['Detail'].default_value = 6
        rampe = n.new('ShaderNodeValToRGB')
        rampe.color_ramp.elements[0].position = 0.3
        rampe.color_ramp.elements[1].position = 0.7
        rampe.color_ramp.elements[0].color = [c * 0.55 for c in lin[:3]] + [1]
        rampe.color_ramp.elements[1].color = [min(1, c * 1.3) for c in lin[:3]] + [1]
        l.new(coord.outputs['Object'], bruit.inputs['Vector'])
        l.new(bruit.outputs[0], rampe.inputs['Fac'])
        l.new(rampe.outputs['Color'], b.inputs['Base Color'])
    MATS[nom] = m
    return nom


def materiaux():
    mat('sol', (104, 92, 100), grain=0.12)
    mat('roche', (112, 104, 112), grain=0.2)
    mat('rocheF', (78, 72, 84), grain=0.2)
    mat('pierre1', (150, 142, 150), grain=0.8)
    mat('pierre2', (128, 120, 132), grain=0.8)
    mat('pierre3', (108, 101, 114), grain=0.8)
    mat('dalle1', (172, 162, 160), 0.6, grain=0.5)
    mat('dalle2', (146, 137, 142), 0.6, grain=0.5)
    mat('sombre', (56, 51, 64), 0.6, grain=0.6)
    mat('terre', (112, 84, 62), 1.0, grain=0.5)
    mat('bois', (122, 84, 54), grain=1.2)
    mat('boisC', (156, 114, 76), grain=1.2)
    mat('boisF', (74, 50, 36), grain=1.2)
    mat('toit', (84, 62, 62), grain=1.0)
    mat('fer', (70, 70, 78), 0.5, 0.6)
    mat('rouille', (126, 86, 64), 0.6, 0.4)
    mat('or', (226, 172, 74), 0.35, 0.75)
    mat('noir', (8, 8, 11))
    mat('feuille', (84, 130, 50), grain=2)
    mat('feuilleF', (56, 96, 36), grain=2)
    mat('rose', (222, 92, 138))
    mat('orange', (242, 164, 50))
    mat('mauve', (142, 130, 232))
    mat('blanc', (240, 228, 196))
    mat('bordeaux', (128, 32, 48))
    mat('banniere', (104, 62, 168))
    mat('lueur', (255, 178, 84), emission=1.6)
    mat('braise', (255, 112, 36), emission=1.4)
    mat('anneau', (255, 250, 236), emission=1.0)
    mat('bleu', (40, 150, 255), emission=1.3)
    mat('violet', (150, 70, 255), emission=1.3)
    mat('cristalB', (90, 190, 255), 0.15, emission=0.35)
    mat('cristalV', (160, 96, 255), 0.15, emission=0.35)
    mat('turquoise', (60, 205, 190), emission=0.5)
    mat('peau', (232, 184, 140))
    mat('acier', (150, 146, 144), 0.35, 0.8)
    mat('gravier', (98, 90, 94), 1.0, grain=1.5)
    mat('bleuD', (60, 160, 240), emission=0.9)
    mat('violetD', (160, 90, 245), emission=0.9)
    mat('charbon', (34, 33, 40), 0.5)
    mat('eau', (70, 190, 200), 0.1, emission=0.4)


# ---------------------------------------------------------------- géométrie (un maillage par matériau)

LOTS = {}


def ajouter(m, sommets, faces):
    s, f = LOTS.setdefault(m, ([], []))
    base = len(s)
    s.extend(sommets)
    f.extend([tuple(base + i for i in face) for face in faces])


def bloc(m, centre, taille, rz=0.0, rx=0.0, ry=0.0, repere=None):
    r = Matrix.Translation(Vector(centre)) @ Euler((rx, ry, rz)).to_matrix().to_4x4()
    if repere is not None:
        r = repere @ r
    x, y, z = (t / 2 for t in taille)
    s = [tuple(r @ Vector((a * x, b * y, c * z))) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    ajouter(m, s, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])


def cylindre(m, centre, r1, h, r2=None, n=20, repere=None, rx=0.0, ry=0.0, rz=0.0):
    """Base posée sur centre, axe Z ; r2 : rayon du haut."""
    r2 = r1 if r2 is None else r2
    t = Matrix.Translation(Vector(centre)) @ Euler((rx, ry, rz)).to_matrix().to_4x4()
    if repere is not None:
        t = repere @ t
    s = []
    for z, r in ((0, r1), (h, r2)):
        s += [tuple(t @ Vector((r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n), z))) for k in range(n)]
    f = [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
    ajouter(m, s, f + [tuple(reversed(range(n))), tuple(range(n, 2 * n))])


def anneau(m, centre, r1, r2, z=0.1, h=0.12, n=64):
    """Couronne plate entre les rayons r1 et r2."""
    s, f = [], []
    for k in range(n):
        a = 2 * math.pi * k / n
        for r, zz in ((r1, z), (r2, z), (r2, z + h), (r1, z + h)):
            s.append((centre[0] + r * math.cos(a), centre[1] + r * math.sin(a), zz))
    for k in range(n):
        a, b = 4 * k, 4 * ((k + 1) % n)
        f += [(a + i, b + i, b + (i + 1) % 4, a + (i + 1) % 4) for i in range(4)]
    ajouter(m, s, f)


def plaque(m, points, z, h=0.08):
    """Polygone plat (points 2D) épaissi vers le haut."""
    n = len(points)
    s = [(p[0], p[1], z) for p in points] + [(p[0], p[1], z + h) for p in points]
    ajouter(m, s, [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)])


def poser_lots(nom):
    objets = []
    for m, (s, f) in LOTS.items():
        me = bpy.data.meshes.new(f'{nom}_{m}')
        me.from_pydata(s, [], f)
        me.materials.append(MATS[m])
        me.update()
        o = bpy.data.objects.new(me.name, me)
        bpy.context.collection.objects.link(o)
        objets.append(o)
    LOTS.clear()
    return objets


def texte(t, position, taille, rz=0.0, m='lueur'):
    cu = bpy.data.curves.new(t, 'FONT')
    cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude = t, taille, 'CENTER', 'CENTER', 0.04
    cu.materials.append(MATS[m])
    o = bpy.data.objects.new(t, cu)
    o.location, o.rotation_euler = position, (math.pi / 2, 0, rz)
    bpy.context.collection.objects.link(o)


def lumiere(position, couleur, puissance, rayon=0.5):
    d = bpy.data.lights.new('L', 'POINT')
    d.color, d.energy, d.shadow_soft_size = [c / 255 for c in couleur], puissance * 2.5, rayon
    d.use_shadow = puissance > 1000  # petites lanternes sans ombre : le tampon d'ombres d'EEVEE déborde sinon
    o = bpy.data.objects.new('L', d)
    o.location = position
    bpy.context.collection.objects.link(o)
    return o


# ---------------------------------------------------------------- tracés

def courbe(*pts, pas=0.5):
    """Catmull-Rom passant par les points, rééchantillonnée à pas constant : [(point, tangente)]."""
    p = [Vector(q) for q in pts]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    brut = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for k in range(40):
            t = k / 40
            brut.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    brut.append(p[-2])
    sortie, reste = [], 0.0
    for a, b in zip(brut, brut[1:]):
        L = (b - a).length
        if L < 1e-6:
            continue
        while reste <= L:
            sortie.append((a.lerp(b, reste / L), (b - a) / L))
            reste += pas
        reste -= L
    return sortie


def arc(r, a0, a1, n=12):
    return [(r * math.sin(a0 + (a1 - a0) * k / n), r * math.cos(a0 + (a1 - a0) * k / n)) for k in range(n + 1)]


def vers_cercle(depart, i, jeu=0.5):
    """Point au bord du cercle i, en venant de depart."""
    c = CERCLES[i]
    return c + (Vector(depart) - c).normalized() * (R_CERCLE + jeu)


OCCUPE = {}


def libre(p, d):
    """Vrai (et réserve la place) si aucune pierre n'est à moins de d ; évite cercles, dalle coop et quai."""
    if any((p - c).length < R_CERCLE + 0.4 for c in CERCLES) or (p.x > 36.6 and -28.5 < p.y < 10.5):
        return False
    if -22.5 < p.x < 4.5 and p.y < -14:
        return False
    cx, cy = math.floor(p.x / 2), math.floor(p.y / 2)
    for i in range(cx - 1, cx + 2):
        for j in range(cy - 1, cy + 2):
            if any((p - q).length < d for q in OCCUPE.get((i, j), ())):
                return False
    OCCUPE.setdefault((cx, cy), []).append(p)
    return True


def paver(trace, largeur, taille=1.5, mats=('pierre1', 'pierre2', 'pierre3'), bord=None, rng=None, desordre=0.08, lit='sombre'):
    """Rangées de pavés le long du tracé, lit de pose dessous et bordure facultative."""
    rng = rng or random.Random(1)
    n = max(1, round(largeur / taille))
    l = largeur / n
    saut = max(1, round(taille / 0.5))
    ruban(trace, largeur + 0.5, lit, 0.0, 0.07)
    for k, (p, t) in enumerate(trace[::saut]):
        cote = Vector((-t.y, t.x))
        angle = math.atan2(t.y, t.x)
        for j in range(n):
            q = p + cote * ((j + 0.5) * l - largeur / 2) + t * (0.5 * taille * (j % 2))
            if libre(q, min(l, taille) * 0.8):
                h = 0.2 + rng.random() * 0.06
                bloc(rng.choice(mats), (q.x, q.y, h / 2 + 0.03), (taille - 0.14, l - 0.14, h),
                     rz=angle + rng.uniform(-desordre, desordre))
    if bord:
        for s in (-1, 1):
            for p, t in trace[::2]:
                q = p + Vector((-t.y, t.x)) * s * (largeur / 2 + 0.3)
                if libre(q, 0.7):
                    bloc(bord, (q.x, q.y, 0.17), (0.98, 0.4, 0.34), rz=math.atan2(t.y, t.x))


def ruban(trace, largeur, m, z, h):
    g, d = [], []
    for p, t in trace:
        c = Vector((-t.y, t.x)) * largeur / 2
        g.append(p + c)
        d.append(p - c)
    for a, b, c, e in zip(g, g[1:], d[1:], d):
        milieu = (a + c) / 2
        if all((milieu - q).length > R_CERCLE for q in CERCLES) and not (milieu.x > 37 and -28.5 < milieu.y < 10.5):
            plaque(m, [a, e, c, b], z, h)


# ---------------------------------------------------------------- accessoires

def repere(x, y, rz=0.0, z=0.0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z')


def fleurs(r, lx, ly, z, rng):
    bloc('feuille', (0, 0, z + 0.25), (lx, ly, 0.5), repere=r)
    bloc('feuilleF', (lx * 0.1, -ly * 0.1, z + 0.6), (lx * 0.55, ly * 0.5, 0.4), repere=r)
    for _ in range(int(6 + 3 * max(lx, ly))):
        bloc(rng.choice(('rose', 'orange', 'mauve', 'blanc')),
             (rng.uniform(-lx, lx) * 0.45, rng.uniform(-ly, ly) * 0.45, z + rng.uniform(0.55, 0.9)), (0.28, 0.28, 0.28), repere=r)


def lanterne_fleurie(x, y, rng, eclaire=True):
    r = repere(x, y, rng.uniform(-0.3, 0.3))
    bloc('boisC', (0, 0, 0.7), (1.8, 1.8, 1.4), repere=r)
    for z in (0.15, 1.28):
        bloc('boisF', (0, 0, z), (1.95, 1.95, 0.22), repere=r)
    fleurs(r, 1.7, 1.7, 1.4, rng)
    bloc('fer', (0, 0, 2.6), (0.2, 0.2, 1.6), repere=r)
    lanterne(r, 3.9)
    if eclaire:
        lumiere((x, y, 5.2), (255, 176, 96), 220)


def lanterne(r, z, m='lueur'):
    bloc(m, (0, 0, z), (0.6, 0.6, 0.9), repere=r)
    for zz in (-0.55, 0.55):
        bloc('fer', (0, 0, z + zz), (1, 1, 0.18), repere=r)
    for a in (-0.42, 0.42):
        for b in (-0.42, 0.42):
            bloc('fer', (a, b, z), (0.12, 0.12, 1), repere=r)


def lampadaire(x, y, rng, eclaire=True):
    r = repere(x, y, rng.uniform(0, 6))
    bloc('pierre3', (0, 0, 0.3), (1.2, 1.2, 0.6), repere=r)
    bloc('boisF', (0, 0, 2.9), (0.4, 0.4, 5), repere=r)
    bloc('boisF', (0.6, 0, 5.2), (1.7, 0.3, 0.3), repere=r)
    lanterne(r @ Matrix.Translation((1.2, 0, 0)), 4.3)
    if eclaire:
        lumiere((x, y, 5.8), (255, 176, 96), 200)


def brasero(x, y, s=1.0, eclaire=True):
    bloc('pierre3', (x, y, 1.6 * s), (2.4 * s, 2.4 * s, 3.2 * s))
    cylindre('fer', (x, y, 3.2 * s), 1.4 * s, 0.8 * s, 1.8 * s, 12)
    cylindre('braise', (x, y, 4 * s), 1.4 * s, 0.15, n=12)
    for dx, h in ((-0.5, 1.6), (0.1, 2.5), (0.6, 1.4)):
        cylindre('braise', (x + dx * s, y, 4.1 * s), 0.55 * s, h * s, 0.02, 5)
    if eclaire:
        lumiere((x, y, 7 * s), (255, 140, 64), 420)


def cristal(x, y, h, m, rng, incl=0.25):
    cylindre(m, (x, y, -0.2), h * 0.17, h * 0.75, h * 0.2, 6, rx=rng.uniform(-incl, incl), ry=rng.uniform(-incl, incl))
    LOT = Matrix.Translation((x, y, 0))
    cylindre(m, (0, 0, h * 0.55), h * 0.2, h * 0.4, 0.01, 6, repere=LOT)


def touffe_cristaux(x, y, h, m, rng):
    for k in range(rng.randint(3, 5)):
        a, d = rng.uniform(0, 6.28), 0 if k == 0 else h * rng.uniform(0.25, 0.5)
        hh = h if k == 0 else h * rng.uniform(0.35, 0.65)
        ix, iy = math.cos(a) * 0.45 * (k > 0), math.sin(a) * 0.45 * (k > 0)
        t = Matrix.Translation((x + math.cos(a) * d, y + math.sin(a) * d, -0.2)) @ Euler((-iy, ix, rng.uniform(0, 1))).to_matrix().to_4x4()
        cylindre(m, (0, 0, 0), hh * 0.13, hh * 0.7, hh * 0.17, 6, repere=t)
        cylindre(m, (0, 0, hh * 0.7), hh * 0.17, hh * 0.35, 0.01, 6, repere=t)


def champignons(x, y, rng, m='turquoise'):
    for k in range(rng.randint(3, 4)):
        a, d = rng.uniform(0, 6.28), 0 if k == 0 else rng.uniform(0.8, 1.6)
        h = rng.uniform(1.6, 2.3) if k == 0 else rng.uniform(0.6, 1.3)
        px, py = x + math.cos(a) * d, y + math.sin(a) * d
        cylindre('blanc', (px, py, 0), h * 0.12, h, h * 0.09, 8)
        cylindre(m, (px, py, h), h * 0.5, h * 0.3, h * 0.12, 12)


def wagonnet(x, y, rz, rng, charge='fleurs', s=1.15, z=0.0):
    r = repere(x, y, rz, z) @ Matrix.Scale(s, 4)
    for a in (-1, 1):
        for b in (-1, 1):
            cylindre('fer', (a * 1.35, b * 1.35, 0.7), 0.65, 0.3, n=14, repere=r, ry=math.pi / 2)
    bloc('rouille', (0, 0, 1.9), (2.6, 4.2, 1.8), repere=r)
    for b in (-1.5, 0, 1.5):
        bloc('fer', (0, b, 1.9), (2.75, 0.2, 1.7), repere=r)
    bloc('fer', (0, 0, 2.8), (2.9, 4.5, 0.2), repere=r)
    if charge == 'fleurs':
        fleurs(r, 2.3, 3.8, 2.85, rng)
    else:
        p = r @ Vector((0, 0, 2.6))
        for k in range(6):
            t = r @ Matrix.Translation((rng.uniform(-0.8, 0.8), rng.uniform(-1.5, 1.5), 2.7)) @ Euler((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0)).to_matrix().to_4x4()
            h = rng.uniform(1.2, 2.2)
            cylindre(charge, (0, 0, 0), 0.3, h * 0.6, 0.35, 6, repere=t)
            cylindre(charge, (0, 0, h * 0.6), 0.35, h * 0.4, 0.01, 6, repere=t)


def statue(x, y, cible):
    """Guerrier nain de pierre appuyé sur son marteau, tourné vers cible (2D)."""
    d = Vector(cible) - Vector((x, y))
    r = repere(x, y, math.atan2(d.y, d.x) - math.pi / 2) @ Matrix.Scale(0.85, 4)
    bloc('sombre', (0, 0, 0.9), (4.2, 4.2, 1.8), repere=r)
    bloc('or', (0, 0, 1.75), (4.4, 4.4, 0.25), repere=r)
    for s in (-1, 1):
        bloc('pierre3', (s * 0.75, 0.1, 2.7), (1.1, 1.5, 1.7), repere=r)
        bloc('pierre2', (s * 1.95, 0, 6.2), (1.5, 1.8, 1.1), repere=r)
        bloc('pierre1', (s * 1.8, 0.4, 5), (0.9, 0.9, 1.7), rx=0.4, repere=r)
        bloc('or', (s * 1.35, 0.1, 8.5), (0.9, 0.5, 0.5), repere=r)
        cylindre('or', (s * 1.75, 0.1, 8.5), 0.3, 1.5, 0.05, 8, repere=r)
        bloc('lueur', (s * 0.4, 0.95, 7.5), (0.3, 0.1, 0.18), repere=r)
    bloc('pierre1', (0, 0, 5), (3, 1.9, 3), repere=r)
    bloc('or', (0, 0, 4), (3.1, 2.05, 0.4), repere=r)
    bloc('pierre1', (0, 0.05, 7.3), (1.8, 1.7, 1.5), repere=r)
    bloc('dalle1', (0, 1, 6.2), (1.6, 0.6, 1.8), repere=r)
    bloc('sombre', (0, 0.05, 8.3), (2.1, 2, 0.8), repere=r)
    bloc('or', (0, 0.05, 7.95), (2.2, 2.1, 0.2), repere=r)
    bloc('boisF', (0, 1.7, 3.6), (0.35, 0.35, 3.6), repere=r)
    bloc('sombre', (0, 1.7, 2.4), (2, 1, 1.1), repere=r)
    bloc('pierre1', (0, 1.6, 5), (1.2, 0.8, 0.7), repere=r)


def banniere(x, y, rz=0.0):
    r = repere(x, y, rz)
    bloc('pierre3', (0, 0, 0.35), (1.3, 1.3, 0.7), repere=r)
    bloc('boisF', (0, 0, 4), (0.35, 0.35, 7.4), repere=r)
    bloc('or', (0, 0, 7.4), (2.8, 0.3, 0.3), repere=r)
    bloc('banniere', (0, -0.2, 5.5), (2.2, 0.1, 3.6), repere=r)
    bloc('banniere', (0, -0.2, 3.7), (1.55, 0.1, 1.55), ry=math.pi / 4, repere=r)
    bloc('or', (0, -0.28, 5.6), (0.9, 0.1, 0.9), ry=math.pi / 4, repere=r)


def barriere(a, b):
    a, b = Vector(a), Vector(b)
    L, d = (b - a).length, (b - a).normalized()
    rz = math.atan2(d.y, d.x)
    n = max(1, round(L / 2.4))
    for k in range(n + 1):
        p = a + d * L * k / n
        bloc('boisF', (p.x, p.y, 0.8), (0.35, 0.35, 1.6), rz=rz)
    c = (a + b) / 2
    for z in (0.65, 1.25):
        bloc('bois', (c.x, c.y, z), (L, 0.18, 0.25), rz=rz)


def panneau(x, y, fleches):
    bloc('boisF', (x, y, 2.6), (0.45, 0.45, 5.2))
    for k, (libelle, sens, m) in enumerate(fleches):
        z = 4.6 - k * 1.35
        bloc('boisC', (x + sens * 1.2, y - 0.3, z), (4.4, 0.25, 1.05))
        bloc('boisC', (x + sens * 3.4, y - 0.3, z), (0.75, 0.25, 0.75), ry=math.pi / 4)
        texte(libelle, (x + sens * 1.3, y - 0.46, z), 0.72, m=m)


def joueur(x, y, rz=0.0):
    r = repere(x, y, rz)
    for s in (-1, 1):
        bloc('fer', (s * 0.5, 0, 1), (0.95, 0.95, 2), repere=r)
        bloc('peau', (s * 1.5, 0, 3), (0.95, 0.95, 2), repere=r)
    bloc('bordeaux', (0, 0, 3), (2, 1, 2), repere=r)
    bloc('peau', (0, 0, 4.6), (1.2, 1.2, 1.2), repere=r)
    bloc('boisF', (0, 0, 5.15), (1.35, 1.35, 0.4), repere=r)


# ---------------------------------------------------------------- décor commun (caverne, gare, portes, grottes)

def caverne():
    rng = random.Random(7)
    cylindre('sol', (0, -5, -1), 96, 1, n=96)
    # parois : blocs de roche irréguliers, ouvertes au sud pour la caméra et devant les portes
    for rang in range(3):
        for k in range(150):
            a = math.radians(-100 + 226 * k / 149)
            if rang == 0 and any(abs(a - b) < 0.105 for b in ANGLES):
                continue
            if 1.22 < a < 1.95 and rang == 0:
                continue
            r = 74 + rang * 3 + rng.uniform(-1.5, 2.5)
            h = rng.uniform(13, 20)
            bloc(rng.choice(('roche', 'rocheF')), (r * math.sin(a), r * math.cos(a), rang * 12 + 4),
                 (rng.uniform(5, 8), rng.uniform(6, 10), h), rz=-a + rng.uniform(-0.4, 0.4), rx=rng.uniform(-0.12, 0.12))

    for k in range(26):
        a = math.radians(124 + k * 1.5)
        for rang in range(2):
            rr = 78 + rang * 4 + rng.uniform(-1.5, 2)
            bloc(rng.choice(('roche', 'rocheF')), (rr * math.sin(a), rr * math.cos(a), rang * 12 + 4), (7, 8, rng.uniform(13, 18)),
                 rz=-a + rng.uniform(-0.4, 0.4))

    # portes des tunnels privés et leurs cercles
    for i, a in enumerate(ANGLES):
        r = Matrix.Rotation(-a, 4, 'Z') @ Matrix.Translation((0, 67, 0))
        for s in (-1, 1):
            bloc('roche', (s * 8.4, 3, 10), (6, 5, 22), repere=r)
            bloc('boisF', (s * 5.6, 0, 7), (1.8, 1.8, 14), repere=r)
            lanterne(r @ Matrix.Translation((s * 7.8, -0.8, 0)), 9)
        bloc('roche', (0, 3, 19), (11, 5, 8), repere=r)
        bloc('noir', (0, 3.2, 7), (10, 4, 14), repere=r)
        bloc('boisF', (0, 0, 15), (13.4, 2, 2), repere=r)
        bloc('bleu', (0, -1.05, 15), (9, 0.2, 0.35), repere=r)
        bloc('boisF', (0, -0.9, 17.7), (9, 0.4, 2.6), repere=r)
        bloc('bois', (0, -2.2, 0.25), (9.4, 6.5, 0.5), repere=r)
        p = r @ Vector((0, -1.2, 17.7))
        texte('Tunnel ' + ('I', 'II', 'III', 'IV', 'V', 'VI')[i], p, 1.8, rz=-a)
        anneau('anneau', CERCLES[i], R_CERCLE - 0.45, R_CERCLE, 0.12)

    # grottes coop : dalle, deux grands cercles, portail de pierre
    bloc('sombre', (47.5, -9, 0.1), (21, 38, 0.6))
    for c in COOP_CERCLES:
        anneau('anneau', c, R_COOP - 0.6, R_COOP, 0.42)
        anneau('anneau', c, R_COOP - 1.7, R_COOP - 1.5, 0.42)
        for k in range(8):
            a = (k + 0.5) * math.pi / 4
            bloc('violet', (c.x + math.cos(a) * (R_COOP + 1), c.y + math.sin(a) * (R_COOP + 1), 0.45), (0.5, 1.5, 0.1), rz=a)
    for k in range(3):
        bloc('pierre3', (59.2 + k * 1.1, -9, 0.4 + k * 0.2), (1.2, 14, 0.8 + k * 0.4))
    bloc('noir', (65.5, -9, 10), (2, 16, 20))
    for s in (-1, 1):
        for k in range(6):
            bloc(('pierre2', 'pierre3')[k % 2], (63, -9 + s * 8.6, 1.5 + k * 3), (4.3, 4.2 + (k % 2) * 0.4, 3))
        bloc('violet', (61, -9 + s * 6.4, 8), (0.3, 0.3, 14))
        touffe_cristaux(60, -9 + s * 13, 5, 'cristalV', rng)
    for k in range(9):
        a = math.pi * k / 8
        bloc(('pierre1', 'pierre2')[k % 2], (63, -9 + math.cos(a) * 8.6, 17.5 + math.sin(a) * 7), (4.4, 3.8, 3.6), rx=a)
    bloc('rocheF', (70, -9, 13), (8, 44, 30))
    bloc('sombre', (61.5, -9, 29), (0.6, 27, 4.2))
    texte('GROTTES PROFONDES', (61.1, -9, 29), 2.5, rz=-math.pi / 2)

    # piliers coupés bas (et pont retiré) pour ne pas cacher la vue
    for s in (-1, 1):
        bloc('roche', (s * 32, -39, 2), (11, 11, 6), rz=rng.uniform(0, 1.5))
    # quai des profondeurs
    bloc('bois', (-13.45, -39, 0.1), (16.5, 38, 0.5))
    for k in range(13):
        bloc('boisF', (-13.45, -20.2 - k * 3.1, 0.36), (16.4, 0.12, 0.04))
    s = [(-21.7, -20, 0), (-5.2, -20, 0), (-5.2, -14, 0), (-21.7, -14, 0), (-21.7, -20, 0.35), (-5.2, -20, 0.35)]
    ajouter('bois', s, [(0, 3, 2, 1), (4, 5, 2, 3), (0, 1, 5, 4), (0, 4, 3), (1, 2, 5)])
    for x in (-20.5, -6.4):
        for y in (-54.9, -39, -23.1):
            bloc('boisF', (x, y, 6.2), (0.9, 0.9, 11.7))
            for k in range(8):
                bloc(('feuille', 'rose', 'feuille', 'orange')[k % 4], (x + 0.5 * math.cos(k * 1.3), y + 0.5 * math.sin(k * 1.3), 1 + k * 0.8),
                     (0.6, 0.6, 0.7) if k % 2 == 0 else (0.3, 0.3, 0.3))
    pente = math.atan2(5.64, 9.25)
    for c in (-1, 1):
        bloc('toit', (-13.45 + c * 4.63, -39, 14.9), (10.9, 41, 0.6), ry=c * pente)
        bloc('boisF', (-13.45 + c * 7.05, -39, 12.2), (1, 38, 1))
    for y in (-58.1, -19.9):
        ajouter('bois', [(-22.2, y, 12), (-4.7, y, 12), (-13.45, y, 17.3)], [(0, 1, 2)])
    bloc('boisF', (-13.45, -19.3, 11.4), (14, 0.45, 2.6))
    t = texte('QUAI DES PROFONDEURS', (-13.45, -19.0, 11.4), 1.25, rz=math.pi)
    for a, b in (((-21.45, -20.2), (-18, -20.2)), ((-8.9, -20.2), (-5.6, -20.2)), ((-21.45, -20.2), (-21.45, -57.8))):
        barriere(a, b)
    for x in (-23.3, -3.6):
        lanterne_fleurie(x, -15.5, rng)
    # voie, wagon et butoir
    bloc('terre', (0, -46, 0.05), (9, 52, 0.2))
    for k in range(17):
        bloc('boisF', (0, -21 - k * 3, 0.25), (7.4, 1.1, 0.4))
    for x in (-2.5, 2.5):
        bloc('rouille', (x, -46, 0.7), (0.35, 52, 0.5))
    bloc('boisC', (0, -24, 4.4), (6, 7.2, 3.4))
    bloc('noir', (0, -24, 6.12), (5.2, 6.4, 0.05))
    bloc('fer', (0, -24, 2.4), (5.2, 6.4, 0.6))
    for k in range(8):
        bloc(('bordeaux', 'blanc')[k % 2], (-3.06 + k * 0.875, -19.6, 3), (0.875, 0.5, 0.8))
    for x in (-2.5, 2.5):
        bloc('rouille', (x, -19.6, 1.5), (0.6, 0.6, 2.7))

    brasero(24, -29)
    brasero(-44, -21)
    for dx, dy, h in ((0, 0, 24), (6, 4, 14), (-6, 5, 13), (5, -6, 11), (-5, -6, 9)):
        touffe_cristaux(-66 + dx, -24 + dy, h, 'cristalV' if h != 14 else 'cristalB', rng)
    cylindre('eau', (66, -54, 0.02), 14, 0.12, n=40)
    for k in range(5):  # champignons entre les portes
        a = math.radians(-50 + k * 25)
        champignons(63 * math.sin(a), 63 * math.cos(a), rng)
    return poser_lots('caverne')


def ambiance():
    sc = bpy.context.scene
    w = bpy.data.worlds.new('Monde')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.23, 0.19, 0.34, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.38
    sc.world = w
    d = bpy.data.lights.new('Soleil', 'SUN')
    d.energy, d.color, d.angle = 0.9, (1, 0.9, 0.84), 0.25
    o = bpy.data.objects.new('Soleil', d)
    o.rotation_euler = (math.radians(28), math.radians(18), 0)
    bpy.context.collection.objects.link(o)
    lumiere((-12, -30, 24), (255, 170, 90), 9000, 4)
    lumiere((0, 40, 30), (110, 180, 255), 14000, 5)
    lumiere((46, -8, 20), (190, 120, 255), 9000, 4)
    lumiere((-60, -15, 20), (180, 110, 255), 9000, 4)
    for eng in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            continue
    sc.eevee.taa_render_samples = 16 if RAPIDE else 64
    sc.render.resolution_x, sc.render.resolution_y = (960, 540) if RAPIDE else (1920, 1080)
    sc.render.image_settings.file_format = 'PNG'
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.exposure = 0.55


def hors_coop(q):
    """Vrai hors de la dalle des grottes coop."""
    return q.x < 36.8 or q.y > 10.6


def orient(t):
    """Angle d'un repère dont l'axe Y local suit la direction t."""
    return math.atan2(t[1], t[0]) - math.pi / 2


def texte_sol(t, x, y, z, taille, direction, m='or'):
    cu = bpy.data.curves.new(t, 'FONT')
    cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude = t, taille, 'CENTER', 'CENTER', 0.03
    cu.materials.append(MATS[m])
    o = bpy.data.objects.new(t, cu)
    o.location, o.rotation_euler = (x, y, z), (0, 0, orient(direction))
    bpy.context.collection.objects.link(o)


def filet(trace, decalage, m, largeur=0.3):
    """Incrustation lumineuse continue le long du tracé, au ras des pavés."""
    for p, t in trace:
        q = p + Vector((-t.y, t.x)) * decalage
        if all((q - c).length > R_CERCLE + 0.3 for c in CERCLES) and hors_coop(q):
            bloc(m, (q.x, q.y, 0.26), (0.56, largeur, 0.14), rz=math.atan2(t.y, t.x))


def arche(x, y, direction, largeur, libelle, lueur, m_texte, hauteur=9.5):
    """Portique de mine à franchir dans le sens de direction ; l'enseigne fait face à l'arrivant."""
    r = repere(x, y, orient(direction))
    for s in (-1, 1):
        px = s * (largeur / 2 + 0.6)
        bloc('pierre3', (px, 0, 0.6), (1.7, 1.7, 1.2), repere=r)
        bloc('or', (px, 0, 1.25), (1.8, 1.8, 0.18), repere=r)
        bloc('boisF', (px, 0, hauteur / 2), (0.9, 0.9, hauteur), repere=r)
        bloc('boisF', (px - s * 1.1, 0, hauteur - 1.2), (0.5, 0.6, 3), ry=s * math.pi / 4, repere=r)
        for k in range(7):
            bloc(('feuille', 'rose', 'feuilleF', 'mauve')[k % 4], (px + 0.5 * math.cos(k * 1.5), 0.5 * math.sin(k * 1.5), 1.8 + k * 0.75),
                 (0.65, 0.65, 0.7) if k % 2 == 0 else (0.32, 0.32, 0.32), repere=r)
        bloc('fer', (px - s * 1.9, -0.1, hauteur - 0.9), (0.1, 0.1, 1), repere=r)
        lanterne(r @ Matrix.Translation((px - s * 1.9, -0.1, 0)), hauteur - 2, lueur)
    bloc('boisF', (0, 0, hauteur + 0.3), (largeur + 4, 1.1, 1), repere=r)
    for s in (-1, 1):
        bloc('toit', (0, s * 0.75, hauteur + 1.25), (largeur + 4.6, 1.9, 0.3), rx=-s * 0.55, repere=r)
    bloc('boisC', (0, -0.75, hauteur - 0.2), (largeur * 0.95, 0.3, 1.9), repere=r)
    for zz in (-1.1, 0.7):
        bloc('or', (0, -0.78, hauteur + zz), (largeur * 0.98, 0.36, 0.16), repere=r)
    texte(libelle, r @ Vector((0, -0.95, hauteur - 0.2)), min(1.25, largeur * 1.35 / len(libelle)), rz=orient(direction), m=m_texte)
    c = r @ Vector((0, -1, hauteur - 2))
    lumiere(c, (90, 170, 255) if 'bleu' in lueur else (180, 110, 255), 260)


def banc(x, y, face):
    """Banc entre deux bacs fleuris, comme à la gare ; on s'y assied tourné vers face."""
    rng = random.Random(int(x * 10 + y))
    r = repere(x, y, orient((face[0] - x, face[1] - y)))
    for yy in (-0.6, 0, 0.6):
        bloc('boisC', (0, yy, 1.5), (4.6, 0.5, 0.35), repere=r)
    bloc('boisF', (0, 0, 1.2), (4.4, 0.4, 0.3), repere=r)
    for s in (-1, 1):
        rr = r @ Matrix.Translation((s * 3.1, 0, 0))
        bloc('pierre2', (0, 0, 1), (1.9, 1.9, 2), repere=rr)
        bloc('pierre3', (0, 0, 1.95), (2.15, 2.15, 0.25), repere=rr)
        fleurs(rr, 1.6, 1.6, 2, rng)


def massif(C, rayon, a0, a1, rng, epaisseur=2.2):
    """Massif fleuri en arc de cercle, bordé de pierre."""
    n = max(3, round(rayon * abs(a1 - a0) / 1.5))
    pas = rayon * abs(a1 - a0) / n
    for k in range(n):
        a = a0 + (a1 - a0) * (k + 0.5) / n
        r = repere(C.x + rayon * math.cos(a), C.y + rayon * math.sin(a), a - math.pi / 2)
        for s in (-1, 1):
            bloc(('pierre1', 'pierre2', 'pierre3')[k % 3], (0, s * epaisseur / 2, 0.4), (pas, 0.5, 0.9), repere=r)
        bloc('terre', (0, 0, 0.3), (pas + 0.1, epaisseur - 0.4, 0.6), repere=r)
        bloc('feuille' if k % 2 else 'feuilleF', (0, 0, 0.85), (pas * 0.95, epaisseur - 0.7, rng.uniform(0.45, 0.8)), repere=r)
        for _ in range(5):
            bloc(rng.choice(('rose', 'orange', 'mauve', 'blanc')),
                 (rng.uniform(-0.5, 0.5) * pas, rng.uniform(-0.33, 0.33) * epaisseur, rng.uniform(1.2, 1.45)), (0.3, 0.3, 0.3), repere=r)
    for a in (a0, a1):
        bloc('pierre3', (C.x + rayon * math.cos(a), C.y + rayon * math.sin(a), 0.5), (epaisseur + 0.5, 0.5, 1.1), rz=a)


def borne(x, y, m):
    """Petite borne de pierre coiffée d'un cristal lumineux."""
    cylindre('pierre3', (x, y, 0), 0.75, 1.3, 0.6, 8)
    cylindre('or', (x, y, 1.3), 0.7, 0.18, n=8)
    cylindre(m, (x, y, 1.45), 0.25, 0.6, 0.38, 6)
    cylindre(m, (x, y, 2.05), 0.38, 0.8, 0.01, 6)


def cristal_flottant(x, y, z, h, m):
    cylindre(m, (x, y, z - h * 0.55), 0.01, h * 0.55, h * 0.24, 6)
    cylindre(m, (x, y, z), h * 0.24, h * 0.45, 0.01, 6)


def caisse(x, y, t=2.0, rz=0.0, z=0.0):
    r = repere(x, y, rz, z)
    bloc('boisC', (0, 0, t / 2), (t, t, t), repere=r)
    for a in (-1, 1):
        for b in (-1, 1):
            bloc('boisF', (a * t * 0.46, b * t * 0.46, t / 2), (0.25, 0.25, t + 0.06), repere=r)
        bloc('boisF', (0, 0, t / 2 + a * t * 0.46), (t + 0.06, t + 0.06, 0.2), repere=r)


def tonneau(x, y):
    cylindre('bois', (x, y, 0), 0.85, 1.25, 1.02, 14)
    cylindre('bois', (x, y, 1.25), 1.02, 1.25, 0.85, 14)
    for z in (0.35, 1.2, 2.0):
        cylindre('fer', (x, y, z), 1.04, 0.16, n=14)


def tas(x, y, mats, rng, n=16, rayon=2.2):
    for _ in range(n):
        a, d = rng.uniform(0, 6.28), rayon * rng.random() ** 0.7
        t = rng.uniform(0.7, 1.4)
        bloc(rng.choice(mats), (x + d * math.cos(a), y + d * math.sin(a), 0.3 + (1 - d / rayon) * 1.3), (t, t, t * 0.8),
             rz=rng.uniform(0, 3), rx=rng.uniform(-0.6, 0.6), ry=rng.uniform(-0.6, 0.6))


def grue(x, y, rz):
    """Petite grue de bois ; la flèche part vers +Y local."""
    r = repere(x, y, rz)
    bloc('pierre3', (0, 0, 0.5), (3.4, 3.4, 1), repere=r)
    bloc('boisF', (0, 0, 5.2), (0.9, 0.9, 9), repere=r)
    bloc('bois', (0, 2.6, 9.6), (0.7, 8, 0.7), repere=r)
    bloc('boisF', (0, 1.7, 7.9), (0.5, 0.5, 4.4), rx=-0.85, repere=r)
    bloc('pierre2', (0, -1.6, 9), (1.5, 1.2, 1.3), repere=r)
    cylindre('fer', (-0.55, 0, 2.6), 0.9, 1.1, n=14, repere=r, ry=math.pi / 2)
    bloc('fer', (0, 6, 7.7), (0.12, 0.12, 3.6), repere=r)
    bloc('rouille', (0, 6, 5.5), (1.7, 1.7, 1.2), repere=r)
    for k in range(4):
        bloc('cristalB', (-0.4 + (k % 2) * 0.8, 5.6 + (k // 2) * 0.8, 6.4), (0.5, 0.5, 1.2), rx=0.3 * (k - 1.5), repere=r)
    lanterne(r @ Matrix.Translation((0, 1.2, 0)), 8.3)


def guirlande(a, b, z, m, creux=1.1):
    """Cordon de lampions entre deux mâts."""
    a, b = Vector((*a, z)), Vector((*b, z))
    n = max(5, round((b - a).length / 1.5))
    pts = [a.lerp(b, k / n) - Vector((0, 0, creux * 4 * (k / n) * (1 - k / n))) for k in range(n + 1)]
    for k, (p, q) in enumerate(zip(pts, pts[1:])):
        d, c = q - p, (p + q) / 2
        bloc('boisF', c, (d.length, 0.07, 0.07), rz=math.atan2(d.y, d.x), ry=-math.asin(d.z / d.length))
        if k:
            bloc(m, p - Vector((0, 0, 0.3)), (0.36, 0.36, 0.45), rz=0.6)


def mat_lampion(x, y, m, rng):
    r = repere(x, y, rng.uniform(0, 1))
    bloc('pierre3', (0, 0, 0.35), (1.3, 1.3, 0.7), repere=r)
    bloc('boisF', (0, 0, 3.6), (0.45, 0.45, 6.6), repere=r)
    bloc('or', (0, 0, 5.9), (0.6, 0.6, 0.2), repere=r)
    lanterne(r, 7.5, m)


ROMAINS = ('I', 'II', 'III', 'IV', 'V', 'VI')


# ---------------------------------------------------------------- les cinq idées

def idee_etoile():
    """1. Place de l'étoile : rose des vents et cristal flottant, allées numérotées à filet bleu, allée coop violette."""
    rng = random.Random(11)
    C = Vector((0, 6))
    R = 12
    for k in range(64):  # anneau extérieur réservé avant les allées
        q = C + R * Vector((math.cos(2 * math.pi * k / 64), math.sin(2 * math.pi * k / 64)))
        OCCUPE.setdefault((math.floor(q.x / 2), math.floor(q.y / 2)), []).append(q)
    cylindre('sombre', (C.x, C.y, 0), R, 0.15, n=64)
    anneau('or', C, R - 0.5, R, 0.1, 0.25)
    anneau('bleuD', C, R - 0.95, R - 0.7, 0.1, 0.2)
    for j, (r0, n) in enumerate(((10.1, 34), (8.4, 28))):
        for k in range(n):
            a = 2 * math.pi * (k + 0.5 * (j % 2)) / n
            bloc(('dalle1', 'dalle2', 'pierre1')[(k + j) % 3], (C.x + r0 * math.cos(a), C.y + r0 * math.sin(a), 0.16),
                 (1.55, 2 * math.pi * r0 / n - 0.15, 0.24), rz=a)
    anneau('or', C, 7.2, 7.5, 0.1, 0.22)
    for tour, (long, m1, m2) in enumerate(((5.6, 'dalle1', 'pierre3'), (7.1, 'or', 'bordeaux'))):
        for k in range(4):
            a = k * math.pi / 2 + (math.pi / 4 if tour == 0 else 0)
            pointe = C + long * Vector((math.cos(a), math.sin(a)))
            for s, m in ((-1, m1), (1, m2)):
                creux = C + 2.6 * Vector((math.cos(a + s * math.pi / 4), math.sin(a + s * math.pi / 4)))
                plaque(m, [C, pointe, creux] if s > 0 else [C, creux, pointe], 0.15, 0.08 + tour * 0.05)
    # monument central : socle à degrés, griffes d'or, cristal flottant
    for rr, z, h, m in ((2.5, 0.15, 0.4, 'pierre3'), (2.0, 0.55, 0.4, 'pierre1'), (1.5, 0.95, 0.6, 'sombre')):
        cylindre(m, (C.x, C.y, z), rr, h, n=8)
    cylindre('or', (C.x, C.y, 1.5), 1.6, 0.2, n=8)
    cylindre('bleuD', (C.x, C.y, 1.65), 0.9, 0.15, n=8)
    for k in range(4):
        g = repere(C.x, C.y, k * math.pi / 2 + math.pi / 4)
        bloc('or', (0, 1.5, 2.2), (0.3, 0.3, 1.5), rx=-0.3, repere=g)
        bloc('or', (0, 1.55, 3.2), (0.25, 0.25, 0.9), rx=0.5, repere=g)
    cristal_flottant(C.x, C.y, 5.3, 5, 'cristalB')
    for k in range(4):
        a = k * math.pi / 2 + 0.3
        cristal_flottant(C.x + 2.1 * math.cos(a), C.y + 2.1 * math.sin(a), 4.7 + 0.5 * (k % 2), 1.4, 'cristalV')
    lumiere((C.x, C.y - 1.5, 5), (100, 190, 255), 500)

    def bord_place(cible):
        return C + (Vector(cible) - C).normalized() * R

    entree = bord_place((-12, -8))
    arrivee = courbe(SORTIE_GARE, (-12, -10), entree)
    paver(arrivee, 8, bord='dalle1', rng=rng)
    for s in (-1, 1):
        filet(arrivee, s * 3.2, 'or', 0.25)
    coop = courbe(bord_place(COOP), (24, -3), COOP)
    paver(coop, 7.5, bord='dalle1', rng=rng)
    for s in (-1, 1):
        filet(coop, s * 2.9, 'violetD', 0.38)
    for i in range(6):
        allee = courbe(bord_place(CERCLES[i]), vers_cercle(C, i, 1.9))
        d = (CERCLES[i] - C).normalized()
        paver(allee, 4.8, bord='dalle2', rng=rng)
        filet(allee[7:], 0, 'bleuD', 0.34)
        # médaillon numéroté au départ
        m = C + d * (R + 2.2)
        cylindre('or', (m.x, m.y, 0.1), 1.55, 0.3, n=24)
        cylindre('sombre', (m.x, m.y, 0.1), 1.3, 0.36, n=24)
        texte_sol(ROMAINS[i], m.x, m.y, 0.5, 1.5, d)
        # seuil en demi-lune et deux bornes devant le cercle
        vers = math.atan2(-d.y, -d.x)
        for k in range(-5, 6):
            a = vers + k * 0.22
            q = CERCLES[i] + 6.75 * Vector((math.cos(a), math.sin(a)))
            bloc(('dalle1', 'dalle2')[k % 2], (q.x, q.y, 0.15), (1.6, 1.38, 0.28), rz=a)
            q = CERCLES[i] + 7.75 * Vector((math.cos(a), math.sin(a)))
            bloc('or', (q.x, q.y, 0.17), (0.25, 1.72, 0.32), rz=a)
        for s in (-1, 1):
            q = CERCLES[i] + 7.1 * Vector((math.cos(vers + s * 1.42), math.sin(vers + s * 1.42)))
            borne(q.x, q.y, 'bleuD')

    # entre les allées : lanternes fleuries et cristaux ; grands intervalles : banc adossé à un massif
    angles = sorted(math.atan2(v.y, v.x) for v in [CERCLES[i] - C for i in range(6)] + [COOP - C, entree - C])
    for k, a in enumerate(angles):
        b = angles[(k + 1) % len(angles)] + (2 * math.pi if k == len(angles) - 1 else 0)
        m = (a + b) / 2
        u = Vector((math.cos(m), math.sin(m)))
        if b - a < 1.0:
            q = C + u * (R + 5.4)
            lanterne_fleurie(q.x, q.y, rng)
            q = C + u * (R + 13)
            touffe_cristaux(q.x, q.y, 2.4, 'cristalB', rng)
            for _ in range(3):
                z = q + Vector((rng.uniform(-2, 2), rng.uniform(-2, 2)))
                bloc('pierre3', (z.x, z.y, 0.25), (0.8, 0.7, 0.6), rz=rng.uniform(0, 3))
        else:
            q = C + u * (R + 2.2)
            banc(q.x, q.y, C)
            demi = min(0.5, (b - a) / 2 - 0.33)
            massif(C, R + 5.2, m - demi, m + demi, rng)
            if b - a > 1.5:
                for s in (-1, 1):
                    q = C + (R + 2) * Vector((math.cos(m + s * 0.45), math.sin(m + s * 0.45)))
                    lanterne_fleurie(q.x, q.y, rng)
    # allée coop : portique, bannières et bornes violettes
    p, t = coop[24]
    arche(p.x, p.y, t, 8.6, 'GROTTES COOP', 'violetD', 'violet')
    for k in (36, 47):
        p, t = coop[k] if k < len(coop) else coop[-4]
        for s in (-1, 1):
            q = p + Vector((-t.y, t.x)) * s * 5.4
            banniere(q.x, q.y, -0.5)
    for s in (-1, 1):
        borne(35.6, -9 + s * 5.2, 'violetD')


def idee_royale():
    """2. Voie royale : large allée bordée d'or, braseros et statues, éventail devant les portes, bannières vers le coop."""
    rng = random.Random(22)
    F = Vector((0, 24))
    allee = courbe(SORTIE_GARE, (-12, -4), (-4, 10), F)
    for s in (-1, 1):
        for p, t in allee[2:-8]:
            q = p + Vector((-t.y, t.x)) * s * 4.75
            bloc('or', (q.x, q.y, 0.2), (0.62, 0.35, 0.4), rz=math.atan2(t.y, t.x))
    for p, t in allee[2:-6:]:
        bloc('or', (p.x, p.y, 0.2), (0.56, 0.3, 0.22), rz=math.atan2(t.y, t.x))
        OCCUPE.setdefault((math.floor(p.x / 2), math.floor(p.y / 2)), [])
    paver(allee, 9, 2.2, ('dalle1', 'dalle2'), rng=rng, desordre=0)
    # demi-lune où l'allée s'ouvre en éventail
    cylindre('sombre', (F.x, F.y, 0), 8, 0.14, n=48)
    anneau('or', F, 7.6, 8, 0.1, 0.25)
    for r0, n in ((6.4, 22), (4.3, 15), (2.3, 8)):
        for k in range(n):
            a = 2 * math.pi * k / n
            bloc(('dalle1', 'dalle2')[k % 2], (F.x + r0 * math.cos(a), F.y + r0 * math.sin(a), 0.2), (1.9, 2 * math.pi * r0 / n - 0.15, 0.22), rz=a)
    cylindre('or', (F.x, F.y, 0.1), 1.2, 0.3, n=6)
    for k in range(60):
        a = 2 * math.pi * k / 60
        for r0 in (7.8, 6.6):
            q = F + r0 * Vector((math.cos(a), math.sin(a)))
            OCCUPE.setdefault((math.floor(q.x / 2), math.floor(q.y / 2)), []).append(q)
    for i in range(6):
        d = (CERCLES[i] - F).normalized()
        paver(courbe(F + d * 8, vers_cercle(F, i)), 4.5, 2.0, ('dalle1', 'dalle2'), bord='or', rng=rng, desordre=0)
    # allée coop
    depart = Vector((-5.5, 2))
    coop = courbe(depart, (6, -3), (20, -8), COOP)
    paver(coop, 7, 2.0, ('dalle2', 'pierre2'), bord='or', rng=rng, desordre=0)
    for p, t in (coop[30], coop[50], coop[70]):
        for s in (-1, 1):
            q = p + Vector((-t.y, t.x)) * s * 5.2
            banniere(q.x, q.y)
    # statues et braseros en alternance, hors du carrefour avec l'allée coop
    for k, (i, genre) in enumerate(((8, 'statue'), (53, 'brasero'), (64, 'statue'))):
        if i >= len(allee):
            continue
        p, t = allee[i]
        for s in (-1, 1):
            q = p + Vector((-t.y, t.x)) * s * 8
            if genre == 'statue':
                statue(q.x, q.y, p)
            else:
                brasero(q.x, q.y, 0.85)


def veine(pts, largeur, m, rng):
    """Fissure lumineuse irrégulière, lèvres de roche sombre et cristaux sur les bords."""
    tr = courbe(*pts, pas=1.3)
    axe, L = [], len(tr)
    for k, (p, t) in enumerate(tr):
        ecart = 0 if k in (0, L - 1) else rng.uniform(-0.75, 0.75)
        axe.append((p + Vector((-t.y, t.x)) * ecart, t, largeur * rng.uniform(0.55, 1.25)))
    for marge, matiere, z, h in ((0.55, 'noir', 0.0, 0.06), (0.0, m, 0.02, 0.1)):
        for (a, ta, la), (b, tb, lb) in zip(axe, axe[1:]):
            na, nb = Vector((-ta.y, ta.x)) * (la / 2 + marge), Vector((-tb.y, tb.x)) * (lb / 2 + marge)
            plaque(matiere, [a + na, a - na, b - nb, b + nb], z, h)
    for k in range(3, L - 2):
        p, t, la = axe[k]
        n = Vector((-t.y, t.x))
        if rng.random() < 0.3:  # petite branche
            s = rng.choice((-1, 1))
            q = p + (n * s + t * rng.uniform(0.2, 0.9)).normalized() * rng.uniform(1.4, 3)
            c = t * la * 0.22
            plaque(m, [p + c, p - c, q] if s < 0 else [p - c, p + c, q], 0.02, 0.09)
        if rng.random() < 0.34:
            q = p + n * rng.choice((-1, 1)) * rng.uniform(1.3, 2.1)
            touffe_cristaux(q.x, q.y, rng.uniform(0.9, 2.2), 'cristalB' if m == 'bleu' else 'cristalV', rng)
    return [a for a, _, _ in axe]


def idee_veines():
    """3. Veines de cristal : fissures bleues vers les tunnels privés, violettes vers les grottes coop."""
    rng = random.Random(33)
    S = SORTIE_GARE + Vector((0, 1.5))
    tronc = Vector((-9, 8))
    for dx in (-0.8, 0.8):
        veine([S + Vector((dx, 0)), (-13 + dx, -2), tronc + Vector((dx, 0))], 1.3, 'bleu', rng)
    milieux = [(-28, 18), (-21, 28), (-11, 30), (2, 30), (12, 25), (20, 18)]
    for i in range(6):
        pts = veine([tronc, milieux[i], vers_cercle(milieux[i], i, 0.2)], 0.95, 'bleu', rng)
        for k in (len(pts) // 3, 3 * len(pts) // 4):
            lumiere((pts[k].x, pts[k].y, 2), (70, 160, 255), 90)
    for dy in (-1.5, 1.5):
        pts = veine([S + Vector((1.5, 0)), (0, -9 + dy), (18, -11 + dy), COOP + Vector((0, dy))], 1.5, 'violet', rng)
        for k in (len(pts) // 3, 2 * len(pts) // 3):
            lumiere((pts[k].x, pts[k].y, 2), (170, 90, 255), 160)
    for x, y, m in ((-17, 3, 'cristalB'), (-2, -3, 'cristalV'), (33, -2.5, 'cristalV'), (33, -16, 'cristalV')):
        touffe_cristaux(x, y, 4, m, rng)


VOIES = []


def voie(tr, rng, largeur=6.5):
    """Plancher et rails à ras du sol ; les planches et longrines s'effacent là où une voie déjà posée passe."""
    ruban(tr, largeur + 2.2, 'gravier', 0.0, 0.05)

    def degage(q, marge):
        return all((q - p).length > l / 2 + marge for v, l in VOIES for p, _ in v) \
            and all((q - c).length > R_CERCLE + 0.4 for c in CERCLES) and hors_coop(q)

    for k, (p, t) in enumerate(tr[::2]):
        n = Vector((-t.y, t.x))
        if degage(p, -0.4):
            bloc(('bois', 'boisC', 'bois', 'boisF')[(k * 7 + k // 3) % 4], (p.x, p.y, 0.12), (0.9, largeur + rng.uniform(-0.25, 0.25), 0.2),
                 rz=math.atan2(t.y, t.x) + rng.uniform(-0.015, 0.015))
            if k % 3 == 0:
                for s in (-1, 1):
                    q = p + n * s * 1.7
                    bloc('fer', (q.x, q.y, 0.25), (0.5, 0.95, 0.12), rz=math.atan2(t.y, t.x))
        for s in (-1, 1):
            q = p + n * s * (largeur / 2 + 0.2)
            if degage(q, 0.25):
                bloc('boisF', (q.x, q.y, 0.17), (1.02, 0.4, 0.36), rz=math.atan2(t.y, t.x))
            q = p + n * s * (largeur / 2 + rng.uniform(0.6, 1.1))
            if rng.random() < 0.6 and degage(q, 0.5):
                e = rng.uniform(0.25, 0.6)
                bloc('pierre3', (q.x, q.y, e * 0.3), (e, e, e * 0.7), rz=rng.uniform(0, 3))
    for s in (-1, 1):
        for p, t in tr:
            q = p + Vector((-t.y, t.x)) * s * 1.7
            if all((q - c).length > R_CERCLE for c in CERCLES) and hors_coop(q):
                bloc('acier', (q.x, q.y, 0.29), (0.56, 0.24, 0.16), rz=math.atan2(t.y, t.x))
    VOIES.append((tr, largeur))


def idee_rails():
    """4. Anciens rails : plaque tournante, embranchements, voie de garage avec train et grue, quais numérotés."""
    rng = random.Random(44)
    VOIES.clear()
    R = 45
    T, RT = Vector((-3, 7)), 7.2
    axe = math.radians(80)
    u = Vector((math.cos(axe), math.sin(axe)))
    v = Vector((-u.y, u.x))
    VOIES.append(([(T, u)], 2 * RT))  # rien ne recouvre la plaque tournante

    # plaque tournante
    cylindre('gravier', (T.x, T.y, 0), RT + 1.2, 0.06, n=48)
    cylindre('sombre', (T.x, T.y, 0), RT, 0.12, n=64)
    anneau('or', T, RT - 0.35, RT, 0.1, 0.26)
    anneau('acier', T, RT - 1.0, RT - 0.75, 0.1, 0.22)
    n = 13
    for k in range(n):
        d = (k - (n - 1) / 2) * 0.9
        demi = math.sqrt(max(0, (RT - 1.2) ** 2 - (abs(d) + 0.45) ** 2))
        q = T + u * d
        bloc(('bois', 'boisC', 'bois', 'boisF')[(k * 3) % 4], (q.x, q.y, 0.2), (0.84, 2 * demi, 0.2), rz=axe)
    for s in (-1, 1):
        q = T + v * s * 1.7
        bloc('acier', (q.x, q.y, 0.33), (2 * RT - 2.6, 0.24, 0.16), rz=axe)
    cylindre('or', (T.x, T.y, 0.2), 1.15, 0.2, n=8)
    cylindre('bleuD', (T.x, T.y, 0.2), 0.75, 0.26, n=8)
    for k in range(12):
        a = axe + (k + 0.5) * math.pi / 6
        q = T + (RT + 0.55) * Vector((math.cos(a), math.sin(a)))
        bloc('pierre1', (q.x, q.y, 0.12), (0.9, 1.6, 0.22), rz=a)

    # voies
    nord = T + u * RT
    entree = T - u * RT
    voie(courbe(*arc(R, ANGLES[0] - 0.08, ANGLES[5] + 0.08, 18)), rng)
    voie(courbe(SORTIE_GARE, (-12.6, -9.5), (-6.8, -5.8), entree), rng)
    voie(courbe(nord, (-0.8, 20), (-0.3, 27)), rng)
    for s in (-1, 1):
        voie(courbe((-0.3, 26), (s * 1.6, 34), (s * 6.5, 40.6), (s * 11.5, 43.3), (s * 16, 42)), rng, 5.5)
    sortie_coop = T + Vector((math.cos(-0.45), math.sin(-0.45))) * RT
    coop = courbe(sortie_coop, (11, -1), (22, -7.5), COOP)
    voie(coop, rng)
    garage = courbe(T + Vector((-RT, 0.6)), (-19, 9), (-33, 6.5))
    voie(garage, rng, 5.6)

    # quais de bois numérotés devant les cercles
    for i in range(6):
        d = -CERCLES[i].normalized()
        vers = math.atan2(d.y, d.x)
        for k in range(-8, 9):
            a = vers + k * 0.17
            q = CERCLES[i] + 7.0 * Vector((math.cos(a), math.sin(a)))
            if q.length > R + 3.4:
                bloc(('bois', 'boisC', 'boisF')[k % 3], (q.x, q.y, 0.13), (2.1, 1.1, 0.22), rz=a)
        a = vers + 1.62
        q = CERCLES[i] + 7.3 * Vector((math.cos(a), math.sin(a)))
        r = repere(q.x, q.y, orient(-d))
        bloc('pierre3', (0, 0, 0.35), (1.3, 1.3, 0.7), repere=r)
        bloc('boisF', (0, 0, 3), (0.45, 0.45, 5.4), repere=r)
        bloc('boisC', (0, -0.35, 4.2), (2.3, 0.25, 1.9), repere=r)
        for z in (3.2, 5.2):
            bloc('or', (0, -0.37, z), (2.4, 0.3, 0.14), repere=r)
        texte(ROMAINS[i], r @ Vector((0, -0.52, 4.2)), 1.5, rz=orient(-d))
        lanterne(r, 6.3, 'bleuD')

    # portiques et guirlandes : bleu vers les tunnels, violet vers le coop
    arche(-0.7, 21, (0.05, 1), 7.6, 'TUNNELS PRIVÉS', 'bleuD', 'bleu')
    p, t = coop[16]
    arche(p.x, p.y, t, 7.6, 'GROTTES COOP', 'violetD', 'violet')
    for cote in (-1, 1):
        mats = []
        for k in (26, 42, 56):
            p, t = coop[min(k, len(coop) - 3)]
            q = p + Vector((-t.y, t.x)) * cote * 5
            mat_lampion(q.x, q.y, 'violetD', rng)
            mats.append((q.x, q.y))
        for a, b in zip(mats, mats[1:]):
            guirlande(a, b, 6.9, 'violetD')
        mats = [(cote * 7.2, 25), (cote * 12.5, 35.5), (cote * 24, 32.8), (cote * 33.5, 23.2)]
        for x, y in mats:
            mat_lampion(x, y, 'bleuD', rng)
        for a, b in zip(mats, mats[1:]):
            guirlande(a, b, 6.9, 'bleuD')

    # îlot fleuri entre les deux branches
    ilot = repere(0, 38.6)
    bloc('pierre2', (0, 0, 0.4), (3.2, 1.9, 0.8), repere=ilot)
    fleurs(ilot, 2.8, 1.5, 0.8, rng)
    for s, t in ((-1, 'I  II  III'), (1, 'IV  V  VI')):
        bloc('boisF', (0, 0.6, 2.6), (0.35, 0.35, 4), repere=ilot)
        bloc('boisC', (s * 1.75, 0.35, 3.9), (3.2, 0.22, 1.1), repere=ilot)
        bloc('boisC', (s * 3.35, 0.35, 3.9), (0.78, 0.22, 0.78), ry=math.pi / 4, repere=ilot)
        texte(t, ilot @ Vector((s * 1.85, 0.2, 3.9)), 0.8, m='bleu')

    # dépôt : train à quai, grue, tas de minerai, caisses, tonneaux
    for k, charge in ((14, 'fleurs'), (25, 'cristalB'), (36, 'cristalV')):
        p, t = garage[k]
        wagonnet(p.x, p.y, orient(t), rng, charge, z=0.1)
    for k in (19.5, 30.5):
        p, t = garage[int(k)]
        bloc('fer', (p.x, p.y, 1.4), (1.2, 0.25, 0.25), rz=math.atan2(t.y, t.x))
    p, t = garage[-1]
    fin = repere(p.x, p.y, orient(t))
    for k in range(6):
        bloc(('bordeaux', 'blanc')[k % 2], (-2.2 + k * 0.88, 0, 2.2), (0.88, 0.5, 0.8), repere=fin)
    for x in (-1.7, 1.7):
        bloc('rouille', (x, 0, 1), (0.5, 0.5, 2), repere=fin)
    grue(-25, 17, math.pi)
    tas(-19.5, 16, ('charbon', 'charbon', 'sombre'), rng)
    tas(-30.5, 14.5, ('cristalB', 'pierre3', 'cristalB'), rng, 14, 2)
    for x, y, t, rz, z in ((-17, -0.5, 2.2, 0.1, 0), (-19.5, -0.3, 2, -0.2, 0), (-18.2, -0.4, 1.7, 0.5, 2.15)):
        caisse(x, y, t, rz, z)
    tonneau(-22, 0.2)
    tonneau(-24.2, 0.8)
    lampadaire(-28, 1, rng)
    lampadaire(-15, 14.5, rng)
    barriere((-34.5, 0.5), (-34.5, 13))

    # coin repos face à la plaque tournante, levier et lanternes fleuries
    banc(9, 14.5, T)
    massif(T, 17.5, 0.28, 0.82, rng)
    r = repere(6.2, 0.2 - 3.4)
    bloc('fer', (0, 0, 0.3), (1.6, 1.2, 0.6), repere=r)
    bloc('boisF', (0, 0, 1.7), (0.25, 0.25, 2.8), ry=0.35, repere=r)
    cylindre('bordeaux', (0.45, 0, 2.9), 0.35, 0.6, n=10, repere=r)
    for x, y in ((-11.5, 15), (2.2, -6.2), (8.5, 8.2), (-13.3, 1.2)):
        lanterne_fleurie(x, y, rng)
    wagonnet(24, 9, 0.9, rng, 'cristalV')
    touffe_cristaux(28, 11, 3.4, 'cristalV', rng)
    wagonnet(-20, 27, -0.5, rng, 'fleurs')
    touffe_cristaux(18.5, 24, 3, 'cristalB', rng)


def sentier(tr, largeur, rng):
    ruban(tr, largeur, 'terre', 0.0, 0.08)
    for p, t in tr:
        n = Vector((-t.y, t.x))
        for _ in range(3):
            q = p + n * rng.uniform(-0.44, 0.44) * largeur
            s = rng.uniform(1.1, 1.8)
            if libre(q, 1.55):
                cylindre(rng.choice(('pierre1', 'pierre2', 'dalle2')), (q.x, q.y, 0.02), s * 0.52, rng.uniform(0.15, 0.22), s * 0.47,
                         rng.randint(6, 8), rz=rng.uniform(0, 3))
        for s in (-1, 1):  # cailloux de bordure
            if rng.random() < 0.4:
                q = p + n * s * (largeur / 2 + rng.uniform(0, 0.5))
                if libre(q, 0.6):
                    e = rng.uniform(0.35, 0.7)
                    bloc('pierre3', (q.x, q.y, e * 0.3), (e, e, e * 0.7), rz=rng.uniform(0, 3))


def idee_sentier():
    """5. Sentier aux lanternes : boucle de terre et de pierres plates, plus un raccourci vers le coop."""
    rng = random.Random(55)
    R = 45
    boucle = courbe(SORTIE_GARE, (-18, -5), (-32, 2), (-41, 12), *arc(R, ANGLES[0] + 0.05, ANGLES[5], 14), (39, 14), (35, 4), (34, -5), COOP)
    raccourci = courbe((-14, -11), (0, -8), (14, -12), (26, -8), COOP)
    sentier(boucle, 5.5, rng)
    sentier(raccourci, 5, rng)
    for i in range(6):
        d = CERCLES[i].normalized()
        ruban(courbe(d * (R + 2), d * (R + 4.6)), 4, 'terre', 0.0, 0.08)
    for k, (p, t) in enumerate(boucle[34:-10]):  # du côté intérieur : les cercles restent dégagés
        n = Vector((-t.y, t.x))
        q = p - n * 4.4
        if k % 30 == 0:
            lampadaire(q.x, q.y, rng, eclaire=k % 60 == 0)
        elif k % 30 in (9, 21):
            r = repere(q.x, q.y, math.atan2(t.y, t.x))
            fleurs(r, 2.4, 1.3, 0.0, rng)
        elif k % 30 == 15:
            champignons(q.x, q.y, rng, rng.choice(('turquoise', 'mauve')))
        elif k % 60 == 3:
            f = q + t * 5
            barriere(q, f)
    for k, (p, t) in enumerate(raccourci[10:-8]):
        n = Vector((-t.y, t.x))
        if k % 24 == 10:
            q = p + n * 4
            lampadaire(q.x, q.y, rng)
        elif k % 24 == 17:
            q = p - n * 3.9
            fleurs(repere(q.x, q.y, math.atan2(t.y, t.x)), 2.6, 1.4, 0.0, rng)
        elif k % 24 == 22:
            q = p + n * 3.8
            champignons(q.x, q.y, rng)


IDEES = {
    1: ('1_place_etoile', idee_etoile),
    2: ('2_voie_royale', idee_royale),
    3: ('3_veines_cristal', idee_veines),
    4: ('4_anciens_rails', idee_rails),
    5: ('5_sentier_lanternes', idee_sentier),
}


# ---------------------------------------------------------------- rendus

VUES = {
    'ensemble': ((5, -78, 92), (5, 7, 0), 25),
    'joueur': ((-16.5, -17.5, 9.5), (1, 24, 0.5), 19),
    'coop': ((-17, -4, 12), (40, -8.5, 3), 21),
}


VUES_DETAIL = {
    1: {'centre': ((-17, 0, 12), (1, 8, 1), 23), 'tunnel': ((-4, 22, 8.5), (-16, 60, 4), 21)},
    4: {'centre': ((1, -13, 15), (-10, 11, 0), 21), 'tunnel': ((-0.5, 12, 8), (-1, 46, 4), 20)},
}


def camera(position, cible, focale):
    cam = bpy.data.cameras.new('Cam')
    cam.lens, cam.clip_end = focale, 600
    o = bpy.data.objects.new('Cam', cam)
    o.location = position
    o.rotation_euler = (Vector(cible) - Vector(position)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(o)
    bpy.context.scene.camera = o


def lire(chemin):
    im = bpy.data.images.load(chemin)
    px = np.empty(len(im.pixels), np.float32)
    im.pixels.foreach_get(px)
    return px.reshape(im.size[1], im.size[0], 4)


def planche(vues, sortie):
    """Vue d'ensemble en grand, les autres dessous à demi-taille, deux par ligne (la ligne 0 d'une image Blender est en bas)."""
    grand, *petits = (lire(v) for v in vues)
    petits = [(p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4 for p in petits]
    lignes = [np.concatenate(petits[k:k + 2], 1) for k in range(0, len(petits), 2)]
    total = np.concatenate(lignes[::-1] + [grand], 0)
    im = bpy.data.images.new('planche', total.shape[1], total.shape[0])
    im.pixels.foreach_set(total.astype(np.float32).ravel())
    im.filepath_raw, im.file_format = sortie, 'JPEG'
    im.save(quality=90)


def main():
    os.makedirs(SORTIE, exist_ok=True)
    temporaire = tempfile.mkdtemp()
    for numero in CHOIX:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        MATS.clear()
        LOTS.clear()
        OCCUPE.clear()
        materiaux()
        ambiance()
        caverne()
        nom, construire = IDEES[numero]
        construire()
        joueur(-11.5, -6, -0.35)
        poser_lots(nom)
        rendus = []
        for vue, (pos, cible, focale) in {**VUES, **VUES_DETAIL.get(numero, {})}.items():
            camera(pos, cible, focale)
            rendus.append(os.path.join(temporaire, f'{nom}_{vue}.png'))
            bpy.context.scene.render.filepath = rendus[-1]
            bpy.ops.render.render(write_still=True)
        planche(rendus, os.path.join(SORTIE, nom + '.jpg'))
        print('PLANCHE', nom)


main()
