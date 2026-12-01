"""Maquettes, version « vraies mines » : niveau 9 (puits en gradins, tombeau enfoui) et niveau 10 (faille électrique, viaduc).

Reprend les outils de grottes_apercu.py et les codes des grottes du jeu (roche naturelle, cadres de bois, rails, lanternes,
stalactites, cristaux, champignons). Rien n'est exporté vers le jeu. 1 unité = 1 stud, la caméra regarde vers +Y.

blender -b --factory-startup --python blender/grottes_mines.py -- [soleil] [tempetes] [--rapide]
Sortie : previews/grottes/mine_<theme>.jpg (grande zone ; galerie, mécanique ; boss, plan du niveau)
"""
import math
import os
import sys
import tempfile

import bpy
from mathutils import Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import grottes_apercu as G  # noqa: E402

A, MS, MT, rot, TAU = G.A, G.MS, G.MT, G.rot, math.tau
G.COULEURS.update(
    K1=('6e5844', 0, 1, 1), K2=('87694c', 0, 1, 1), K3=('4d3e33', 0, 1, 1), KS=('a98253', 0, 1, 1),  # niveau 9 : roche brune, sable
    Q1=('4a5064', 0, 1, 1), Q2=('60687f', 0, 1, 1), Q3=('33384a', 0, 1, 1), QS=('525a70', 0, 1, 1),  # niveau 10 : ardoise bleutée
    RO=('78422a', 0, 1, 0), FO=('0d0e14', 0, 1, 0), CH=('3f9fa8', .7, 1, 0))
ROCHES = dict(K=('K1', 'K2', 'K3'), Q=('Q1', 'Q2', 'Q3'))


def bruit(x, y, z, f=.12):
    v = Vector((x, y, z))
    return noise.noise(v * f) + .45 * noise.noise(v * f * 2.7)


def maillage(points, nu, nv, cle):
    """Nappe de nu × nv points ; pas d'ombre portée : les parois laissent passer l'éclairage général."""
    f = [(i * nv + j, i * nv + j + 1, (i + 1) * nv + j + 1, (i + 1) * nv + j) for i in range(nu - 1) for j in range(nv - 1)]
    me = bpy.data.meshes.new('Roche')
    me.from_pydata(points, [], f)
    me.materials.append(G.mat(cle))
    o = bpy.data.objects.new('Roche', me)
    o.visible_shadow = False
    bpy.context.collection.objects.link(o)


def voute(rx, ry, h, cle, a0=-35, a1=215, bas=-3, amp=3.4, cy=0):
    """Caverne naturelle ouverte vers la caméra."""
    nu, nv, pts = 90, 30, []
    for i in range(nu):
        a = math.radians(a0 + (a1 - a0) * i / (nu - 1))
        for j in range(nv):
            t = j / (nv - 1)
            r = (1 - t ** 3.2) ** .5
            x, y, z = rx * r * math.cos(a), cy + ry * r * math.sin(a), bas + (h - bas) * t
            d = 1 + amp * bruit(x, y, z) / rx
            pts.append((x * d, cy + (y - cy) * d, z + bruit(x, y, z + 40) * 1.6 * t))
    maillage(pts, nu, nv, cle)


def tunnel(demi, h, y0, y1, cle, courbe=lambda y: 0):
    nu, nv, pts = 70, 26, []
    for i in range(nu):
        y = y0 + (y1 - y0) * i / (nu - 1)
        for j in range(nv):
            a = math.pi * j / (nv - 1)
            x, z = demi * math.copysign(abs(math.cos(a)) ** .7, math.cos(a)), h * math.sin(a) ** .6 - 1
            d = 1 + .24 * bruit(x, y, z, .17)
            pts.append((courbe(y) + x * d, y, z * d))
    maillage(pts, nu, nv, cle)


def cone(L, x, y, z, r, h, cle, sens=1):
    """Stalagmite (sens 1) ou stalactite (sens -1)."""
    for k in range(5):
        t = r * (1 - k / 5) ** 1.25 * 2
        L.box((x + L.rng.uniform(-.1, .1), y, z + sens * h * (k + .5) / 5), (t, t, h / 5 + .15), cle, 'x', rot('Z', 31 * k))


def concretions(L, n, rx, ry, haut, cles, a0=0, a1=180, sol=lambda x, y: 0):
    for _ in range(n):
        a, d = math.radians(L.rng.uniform(a0, a1)), L.rng.uniform(.8, .93)
        x, y = rx * d * math.cos(a), ry * d * math.sin(a)
        cone(L, x, y, sol(x, y) - .5, L.rng.uniform(.7, 1.5), L.rng.uniform(3, 8), L.rng.choice(cles))
        a, d = math.radians(L.rng.uniform(a0, a1)), L.rng.uniform(.2, .75)
        cone(L, rx * d * math.cos(a), ry * d * math.sin(a), haut * (1 - d ** 4 * .4), L.rng.uniform(.8, 1.6), L.rng.uniform(5, 10), L.rng.choice(cles), -1)


def cristaux(L, x, y, z, h, cle, n=5, rz=0):
    for k in range(n):
        hh = h * (1 if k == 0 else L.rng.uniform(.4, .75))
        L.b(x + (0 if k == 0 else L.rng.uniform(-.3, .3) * h), y + L.rng.uniform(-.1, .1) * h, z - .4, hh * .2, hh * .2, hh, cle, rz + 45 * k,
            0 if k == 0 else L.rng.uniform(-28, 28), L.rng.uniform(-28, 28) if k else 0)


def champignons(L, x, y, z=0):
    for _ in range(4):
        dx, dy, h = L.rng.uniform(-1.4, 1.4), L.rng.uniform(-1, 1), L.rng.uniform(.8, 2.4)
        L.fut(x + dx, y + dy, z, .14, h, 'OS')
        L.fut(x + dx, y + dy, z + h, h * .42, .35, 'CH')


def lanterne(L, x, y, z, force=900, couleur='ffac58', cle='GS'):
    L.box((x, y, z), (.65, .65, .9), cle)
    for dz in (-.55, .55):
        L.box((x, y, z + dz), (1, 1, .2), 'FE')
    L.barre((x, y, z + .6), (x, y, z + 1.9), .1, 'FE')
    L.lampe(x, y - .8, z - .3, couleur, force)


def cadre(L, x, y, z, l, h, rz=0, lampe=True, **k):
    with L.en(x, y, z, rz):
        for s in (-1, 1):
            L.barre((s * (l / 2 + .4), 0, -1), (s * (l / 2 - .1), 0, h), .95, 'BO')
            L.barre((s * (l / 2 - .2), 0, h - 2.4), (s * (l / 2 - 2.4), 0, h), .5, 'BF')
        L.b(0, 0, h - .1, l + 2, 1.15, 1, 'BF')
        for dx in (-1.7, 0, 1.6):
            L.b(dx, 1.6, h + .9, .7, 4.4, .2, 'BC')
        if lampe:
            lanterne(L, l / 2 - 2.6, 0, h - 2.2, **k)


def rails(L, pts):
    """Voie qui passe par les points (x, y, z) ; traverses tous les 1,9 stud."""
    pts = [Vector(p) for p in pts]
    for a, b in zip(pts, pts[1:]):
        d = b - a
        lat = Vector((-d.y, d.x, 0)).normalized()
        rz = math.degrees(math.atan2(d.y, d.x))
        n = max(1, int(d.length / 1.9))
        for k in range(n):
            p = a.lerp(b, (k + .5) / n)
            L.box(p + Vector((0, 0, .15)), (.8, 5, .35), 'BF' if k % 3 else 'BO', 'x', rot('Z', rz + L.rng.uniform(-3, 3)))
        for s in (-1.6, 1.6):
            L.barre(a + lat * s + Vector((0, 0, .5)), b + lat * s + Vector((0, 0, .5)), .28, 'FE')


def wagonnet(L, x, y, z=0, rz=0, charge=None, s=1.0):
    with L.en(x, y, z + .6, rz, s):
        for a in (-1.6, 1.6):
            for b in (-1.3, 1.3):
                L.disque((a, b, .6), .65, .3, 'X', 'FE', 'x')
        L.b(0, 0, 1, 3, 4.4, 2, 'RO')
        for yy in (-1.7, 0, 1.7):
            L.b(0, yy, .95, 3.2, .25, 2.1, 'FE')
        L.b(0, 0, 2.95, 3.3, 4.7, .25, 'FE')
        for k in range(9 if charge else 0):
            t = L.rng.uniform(.7, 1.2)
            L.b(L.rng.uniform(-1, 1), L.rng.uniform(-1.6, 1.6), 2.8, t, t, t, charge if k % 2 else 'K3', 30 * k, 20, 15)


def baril(L, x, y, z=0, s=1.0):
    with L.en(x, y, z, s=s):
        L.fut(0, 0, 0, .9, 2.4, 'TR')
        for zz in (.2, 1.1, 2.0):
            L.fut(0, 0, zz, .96, .2, 'FE')
        L.box((0, -.93, 1.4), (.7, .1, .7), 'GS', 'x', rot('Y', 45))
        L.barre((0, 0, 2.4), (.3, 0, 3.1), .1, 'OS')


def echafaudage(L, x, y, z, l, p, h, rz=0):
    with L.en(x, y, z, rz):
        for sx in (-1, 1):
            for sy in (-1, 1):
                L.b(sx * l / 2, sy * p / 2, -.5, .5, .5, h + 1.2, 'BO')
            L.barre((sx * l / 2, -p / 2, 0), (sx * l / 2, p / 2, h), .3, 'BF')
        L.barre((-l / 2, -p / 2, 0), (l / 2, -p / 2, h), .3, 'BF')
        for k in range(int(l / 1.1)):
            L.b(-l / 2 + .55 + k * 1.1, 0, h, 1, p + .6, .3, ('BC', 'BO')[k % 2])
        for k in range(int(h)):
            L.b(0, -p / 2 - .3, k + .5, 1.6, .2, .2, 'BC')
        for sx in (-.8, .8):
            L.b(sx, -p / 2 - .3, 0, .2, .2, h, 'BO')


def veine(L, pts, cle, l=.35):
    for a, b in zip(pts, pts[1:]):
        L.barre(a, b, l * L.rng.uniform(.6, 1.3), cle)


def sable_qui_tombe(L, x, y, z0, z1, l=2.4):
    for k in range(3):
        L.b(x + (k - 1) * l / 3, y + .15 * (k % 2), z0, l / 3 * .85, .35, z1 - z0, 'CS')
    for k in range(4):
        L.fut(x, y, z0 - .4 + k * .35, l * (1.5 - .33 * k), .45, 'KS')


def eboulis(L, n, rx, ry, cles, sol=lambda x, y: 0, r0=.3):
    for _ in range(n):
        a, d, t = L.rng.uniform(0, TAU), L.rng.uniform(r0, .92), L.rng.uniform(.4, 1.9)
        x, y = rx * d * math.cos(a), ry * d * math.sin(a)
        L.b(x, y, sol(x, y) - t * .3, t, t * .8, t * .8, L.rng.choice(cles), L.rng.uniform(0, 90), L.rng.uniform(-25, 25), 12)


def porte_tombeau(L, x, y, z, s=1.0, rx=0, ry=0):
    with L.en(x, y, z, 0, s, rx, ry):
        for sx in (-1, 1):
            L.b(sx * 4.6, 0, -2, 2.8, 2.6, 11, 'S2')
            G.glyphes(L, sx * 4.6, -1.4, .8, 7)
        L.b(0, 0, 9, 12.6, 3, 1.9, 'S1')
        L.disque((0, -1.7, 9.95), .8, .3, 'Y', 'GS', 'x')
        L.b(0, .6, -1, 6.6, .8, 10, 'FO')


# ================================================================ NIVEAU 9 : la mine du Soleil enfoui

def gradins(x, y):
    r = math.hypot(x, y * 1.08) + 1.6 * bruit(x, y, 3, .1)
    for rayon, z in ((23.5, 0), (16.5, -5), (9.5, -10)):
        if r > rayon:
            return z + .35 * bruit(x, y, 8, .3)
    return -15 + .4 * bruit(x, y, 5, .3)


def puits():
    L = G.Lieu(21)
    L.terrain(gradins, 42, 'K2', 150)
    voute(38, 36, 34, 'K1')
    # rampes de bois en spirale, d'un gradin au suivant
    for a0, r, z in ((-70, 22.6, 0), (20, 15.6, -5), (120, 9.0, -10)):
        for k in range(15):
            t = k / 14
            a = math.radians(a0 + t * (46 + (22.6 - r) * 2.5))
            zz = z + .3 - 5.1 * t
            x, y = (r - .5 * t) * math.cos(a), (r - .5 * t) * math.sin(a)
            L.box((x, y, zz), (4.6, 1.5, .35), ('BC', 'BO')[k % 2], 'x', rot('Z', math.degrees(a)))
            if k % 3 == 0:
                L.b(x * .9, y * .9, zz - 5 * (1 - t) - .3, .5, .5, 5 * (1 - t) + 2.8, 'BF')
    # voie qui fait le tour du premier gradin
    tour = [(26.5 * math.cos(math.radians(a)), 25.5 * math.sin(math.radians(a)), .1) for a in range(-34, 215, 12)]
    rails(L, tour)
    wagonnet(L, *tour[4][:2], 0, 30, 'GS')
    wagonnet(L, *tour[16][:2], 0, -15, 'LU')
    for a in (35, 78, 108, 148):
        x, y = 29.5 * math.cos(math.radians(a)), 29.5 * math.sin(math.radians(a))
        with L.en(x, y, rz=a - 90):
            L.b(0, 2.6, -1, 8, 1, 9.5, 'FO')
        cadre(L, x, y, 0, 8, 9, a - 90, force=1300)
    # grue de mine au-dessus du puits
    with L.en(-21.5, 12, 0, -28):
        for s in (-1.6, 1.6):
            L.barre((s, 0, -.5), (0, 0, 14), .8, 'BO')
        L.barre((0, 2, 11), (0, -15, 16.5), .9, 'BC')
        L.barre((0, 5, 0), (0, 1.5, 12), .6, 'BF')
        L.disque((0, 0, 4), 1.4, 2.6, 'X', 'RO', 'x')
        L.barre((0, -14.5, 16.3), (0, -14.5, 2), .16, 'FE')
        L.b(0, -14.5, .4, 2.6, 2.6, 1.7, 'RO')
        L.b(0, -14.5, 1.9, 1.6, 1.6, 1, 'GS', 30)
    echafaudage(L, 14, 11, -5, 6, 3, 5, -40)
    echafaudage(L, -13.4, -3, -10, 5, 3, 5, 75)
    # au fond : le haut du tombeau, à peine dégagé
    porte_tombeau(L, 0, 7.6, -14.6, .85, rx=-5, ry=4)
    for x, y, t in ((-5, 4, 0), (4.6, 2.5, 20)):
        L.b(x, y, -15.4, 2, 2, 5 if t == 0 else 2.4, 'S1', t, 8, -10)
    L.lampe(0, 2, -9, 'ffb850', 2600)
    for x, y, z in ((-3.5, -1.5, -14.8), (9, -11.5, -9.8), (-20, -3, .3), (19, -8, -4.8)):
        L.barre((x, y, z), (x, y, z + 4.2), .35, 'BO')
        lanterne(L, x, y, z + 4.6, 1100)
    for a, z, c in ((15, 3, 'GS'), (62, 5, 'LU'), (128, 4, 'GS'), (170, 3, 'LU')):
        x, y = 33 * math.cos(math.radians(a)), 31 * math.sin(math.radians(a))
        cristaux(L, x * .97, y * .97, 0, 4.5, c)
    sable_qui_tombe(L, 20, 12.5, -4.6, 25, 2.2)
    sable_qui_tombe(L, -6, 20.5, -4.6, 27, 1.8)
    concretions(L, 11, 36, 34, 31, ('K1', 'K3'), 5, 175)
    eboulis(L, 70, 30, 28, ('K1', 'K2', 'K3'), gradins)
    champignons(L, -27, -5)
    L.joueur(4, -27, 172, .3)
    L.joueur(-13, -13.5, 200, -4.8)
    L.mob(MS.MOMIE, 12, -8, -20, 'attaque', -9.8)
    L.mob(MS.SCARABEE, -8, 11, 20, z=-9.8)
    L.mob(MS.CHACAL, -1.5, 1, 0, z=-14.8)
    L.mob(MS.ESPRIT, 17, 4, -20, z=-3)
    return L, ((6, -44, 30), (0, 1, -4.5), 22)


def galerie_sable():
    L = G.Lieu(22)
    cb = lambda y: 2.6 * math.sin(y * .07)
    L.terrain(lambda x, y: .5 * bruit(x, y, 1, .2) + max(0, abs(x - cb(y)) - 5) * .3, 50, 'KS', 110, 18)
    tunnel(10.5, 13.5, -14, 62, 'K1', cb)
    rails(L, [(cb(y), y, .1) for y in range(-14, 60, 5)])
    for i, y in enumerate(range(5, 62, 8)):
        cadre(L, cb(y), y, 0, 12, 9.6, L.rng.uniform(-4, 4), i % 2 == 0, force=1300)
    wagonnet(L, cb(8), 8, 0, -8, 'GS')
    with L.en(6.2, 15.5, .6, 35, ry=68):
        wagonnet(L, 0, 0)
    # la galerie a crevé le mur d'un couloir du tombeau
    with L.en(cb(22) - 8.6, 22, 0, 62):
        L.b(0, 1.5, -1, 8, 1, 8, 'FO')
        for k in range(16):
            for s in (-1, 1):
                if k < 5:
                    L.b(s * (3.6 + L.rng.uniform(0, 1.2)), .5, k * 1.5 - .5, 2.6, 1.6, 1.45, ('S1', 'S2')[k % 2])
        G.glyphes(L, -4.4, -.5, 1, 5)
        L.lampe(0, -1, 4, 'ffb040', 1200)
    G.sarcophage(L, -5.6, 13.6, .7, 62, s=.75)
    sable_qui_tombe(L, 6.8, 5, .4, 12, 1.5)
    G.caisses(L, 6.2, 24, 20)
    for x, y, c in ((-7.6, 3, 'GS'), (8.4, 11, 'LU'), (-5.5, 34, 'GS'), (9.5, 33, 'GS')):
        cristaux(L, x, y, .6, 2.8, c, rz=20)
        L.lampe(x * .8, y - 1, 2.5, 'ffb040' if c == 'GS' else '80c8ff', 350)
    for k in range(9):
        cone(L, L.rng.uniform(-5, 6), 4 + 5 * k, 12.6, .6, L.rng.uniform(1.4, 3), 'K3', -1)
    eboulis(L, 40, 8, 40, ('K1', 'K3', 'K2'), lambda x, y: .4)
    L.joueur(-2.2, 2.5, 190, .2)
    L.mob(MS.MOMIE, 3.6, 18.5, 5, 'attaque', .3)
    L.mob(MS.SCARABEE, 1.5, 31, 0, z=.3)
    return L, ((1, -11, 8), (.6, 18, 4.2), 21)


def salle_poudre():
    L = G.Lieu(23)
    sol = lambda x, y: .5 * bruit(x, y, 2, .18)
    L.terrain(sol, 40, 'K2', 100)
    voute(30, 25, 21, 'K1')
    # l'éboulement à faire sauter : rochers et sable, fissures qui laissent passer la lueur du trésor
    with L.en(8, 19):
        L.b(0, 4, -1, 14, 1, 13, 'GS')
        for _ in range(75):
            x, t = L.rng.uniform(-7, 7), L.rng.uniform(1.8, 3.6)
            z = L.rng.uniform(-.5, 10.5) * (1 - (abs(x) / 9) ** 2)
            L.b(x, L.rng.uniform(-1.6, 1.6) - (10 - z) * .22, z, t, t, t, L.rng.choice(('K1', 'K2', 'K3', 'S2')), L.rng.uniform(0, 90), L.rng.uniform(-30, 30), 15)
        for k in range(5):
            L.fut(L.rng.uniform(-4, 4), -4 + .4 * k, -.3, 3.4 - .4 * k, .6, 'KS')
        veine(L, [(-3, -4.4, 2), (-1.4, -3.7, 4.2), (-2, -3.2, 5.6), (-.4, -2.8, 7.6)], 'GS', .5)
        veine(L, [(2.5, -4.2, 2.6), (1.4, -3.6, 4.6), (2.8, -3, 6.6)], 'GS', .4)
        L.lampe(0, -6, 5, 'ffc050', 1800)
    cadre(L, 8, 13.2, 0, 14, 11.5, force=900)
    for x, y in ((6, 11.6), (8.4, 11), (10.6, 11.7)):
        baril(L, x, y, .1)
    # mèche allumée jusqu'au détonateur
    meche = [(8.4, 10, .3), (5, 7.5, .3), (4.4, 4, .3), (.8, 1.8, .3), (-2.4, -1.4, .3)]
    veine(L, meche, 'TR', .35)
    veine(L, meche[2:4], 'GL', .5)
    L.orbe((2.8, 3, .8), .8, 'GS', 'x')
    L.lampe(2.8, 2, 2, 'ff9040', 900)
    L.b(-3, -2, 0, 1.6, 1.2, 1.4, 'BO')
    L.b(-3, -2, 1.4, .2, .2, 1, 'FE')
    L.b(-3, -2, 2.3, 1.6, .25, .25, 'FE')
    # poudrière, de l'autre côté de la salle
    with L.en(-18.5, 10, 0, 32):
        cadre(L, 0, 0, 0, 9, 8, force=1100)
        L.b(0, 4.2, -1, 9.5, 1, 9.5, 'FO')
        for k in range(7):
            baril(L, -3 + (k % 4) * 2, 1.4 + .3 * (k % 2), 2.5 if k > 3 else 0, .95)
        L.b(0, -.9, 6.4, 4.4, .3, 1.4, 'BC')
        L.box((0, -1.1, 7.1), (.8, .1, .8), 'GL', 'x', rot('Y', 45))
    rails(L, [(-24, -8, .1), (-12, -7, .1), (2, -9, .1), (16, -5, .1), (27, 0, .1)])
    wagonnet(L, 16.5, -4.8, 0, 74, 'LU')
    echafaudage(L, 20, 8, 0, 6, 3.4, 5.5, -40)
    L.b(-6.5, 16, -.5, 2.2, 2.2, 5.5, 'S1', 20, 0, 12)
    cristaux(L, -8, 19, 0, 4, 'LU')
    cristaux(L, 24, 2, 0, 3.4, 'GS')
    L.lampe(-8, 16, 3, '80c8ff', 700)
    sable_qui_tombe(L, -11, 14, .3, 17, 1.7)
    concretions(L, 9, 28, 23, 22.5, ('K1', 'K3'), 25, 160)
    eboulis(L, 40, 24, 18, ('K1', 'K3', 'K2'), sol)
    L.joueur(-8.5, 4, 120, .2)
    baril(L, -7, 2.8, 2.2, .85)
    L.joueur(-5.2, -3.6, 160, .1)
    L.mob(MS.MOMIE, -14, -1.5, -30, 'attaque', .2)
    L.mob(MS.SCARABEE, 13, 2.5, -35, z=.2)
    return L, ((-3, -29, 14), (0, 6, 4.4), 23)


def boss_soleil():
    L = G.Lieu(24)

    def sol(x, y):
        r = math.hypot(x / 1.12, y) + 1.3 * bruit(x, y, 4, .12)
        return .3 * bruit(x, y, 6, .3) + (0 if r < 20 else 4 if r < 26 else 8)
    L.terrain(sol, 46, 'KS', 150)
    voute(39, 35, 37, 'K1')
    # vestige du tombeau : disque solaire fendu et colonnes pris dans la roche
    with L.en(0, 27, 15.5, rx=-8, ry=11):
        L.disque((0, 0, 0), 7, 1.4, 'Y', 'S2', 'x')
        L.disque((0, -.6, 0), 4.6, 1, 'Y', 'GS', 'x')
        L.anneau((0, -.7, 0), 6, .7, .8, 'Y', 'OF', 'x', 18, 20, 330)
        L.rayons((0, 0, 0), 7, 10.5, 1.4, 1, 'S1', 'x', 11, -80, 95, .65)
    L.lampe(0, 18, 16, 'ffb850', 6500, 2)
    for k in range(26):
        L.b(L.rng.uniform(-9, 9), 27 + L.rng.uniform(-2, 2), 6 + L.rng.uniform(0, 5), 3.4, 3, 3.4, L.rng.choice(('K1', 'K2', 'K3')), 20 * k, 15, 20)
    G.colonne(L, -16, 20, 9, True, 4)
    G.colonne(L, 17, 18, 11, True, 4)
    G.sarcophage(L, 13, 15.5, 4.6, 30, s=.9)
    # étais, échafaudages et rampes qui descendent dans la fosse
    for a in (20, 62, 118, 160):
        x, y = 32.5 * math.cos(math.radians(a)), 28.5 * math.sin(math.radians(a))
        with L.en(x, y, 8, a - 90):
            L.b(0, 2.2, -1, 8, 1, 9, 'FO')
        cadre(L, x, y, 8, 8, 8.6, a - 90, force=1500)
    for sx in (-1, 1):
        for k in range(9):
            L.box((sx * (20.4 + .75 * k), -4 + .2 * k, .3 + .47 * k), (.95, 5, .3), ('BC', 'BO')[k % 2])
        echafaudage(L, sx * 24.5, 9, 4, 5, 4, 6, -sx * 60)
        lanterne(L, sx * 24.5, 6.5, 12, 1500)
    for a in (-28, 5, 45, 135, 175, 208):
        x, y = 24 * math.cos(math.radians(a)), 21.5 * math.sin(math.radians(a))
        L.barre((x, y, sol(x, y)), (x, y, sol(x, y) + 4), .35, 'BO')
        lanterne(L, x, y, sol(x, y) + 4.5, 1000)
    wagonnet(L, -27, -5, 8, 60, 'GS')
    sable_qui_tombe(L, -11, 16.5, .4, 31, 2.6)
    sable_qui_tombe(L, 24, 14, 4.4, 28, 2)
    for x, y, c in ((-29, 12, 'LU'), (30, 8, 'GS'), (-20, 23, 'GS'), (22, 23, 'LU')):
        cristaux(L, x, y, 7.6, 5.5, c)
        L.lampe(x * .9, y - 2, 11, 'ffb040' if c == 'GS' else '80c8ff', 900)
    concretions(L, 10, 36, 32, 34, ('K1', 'K3'), 10, 170, sol)
    eboulis(L, 50, 24, 20, ('K1', 'K2', 'K3'), sol, .55)
    L.mob(MS.PHARAON, 0, 6, 0, z=.2)
    L.joueur(-8, -15.5, 200, .2)
    L.joueur(9, -14.5, 165, .2)
    return L, ((-6, -45, 20), (0, 8, 9.5), 24)


# ================================================================ NIVEAU 10 : la faille des Tempêtes

def bords(y):
    return -9.5 + 2.2 * bruit(1, y, 0, .09) * 2, 9.5 + 2.2 * bruit(7, y, 0, .09) * 2


def faille():
    L = G.Lieu(31)

    def sol(x, y):
        g, d = bords(y)
        return .4 * bruit(x, y, 2, .25) if x < g else 7 + .4 * bruit(x, y, 4, .25) if x > d else None
    L.terrain(sol, 52, 'Q2', 170, 12)
    tunnel(27, 34, -34, 66, 'Q1')
    voute(30, 12, 38, 'Q1', -10, 190, -22, 3, 54)
    for k in range(70):  # parois de la faille
        y = -36 + k * 1.45
        g, d = bords(y)
        for x, haut in ((g - 1.4, 0), (d + 1.4, 7)):
            for i in range(4):
                L.b(x + L.rng.uniform(-.6, .4), y, haut - .3 - (i + 1) * 6, 3.4, 2, 6.2, L.rng.choice(ROCHES['Q']), L.rng.uniform(-12, 12))
    G.nuages(L, 170, lambda r: (r.uniform(-9, 9), r.uniform(-30, 58)), -14, 3, 5.5)
    for y in (-14, 8, 32):
        L.lampe(0, y, -8, '7a68ff', 3800, 2)
    # viaduc en bois qui traverse la faille en biais
    a, b = Vector((-13, -12, .5)), Vector((13.5, 27, 7.6))
    d = b - a
    rz = math.degrees(math.atan2(d.y, d.x))
    n = 24
    for k in range(n):
        if k not in (10, 17):
            L.box(a.lerp(b, (k + .5) / n), (1.75, 6.4, .5), ('BC', 'BO')[k % 2], 'x', rot('Z', rz + L.rng.uniform(-2, 2)))
    for t in (.16, .34, .52, .7, .86):
        p = a.lerp(b, t)
        with L.en(p.x, p.y, 0, rz):
            for s in (-1, 1):
                L.barre((0, s * 2.6, p.z), (0, s * 5, -18), .85, 'BO')
            for z in (-3, -9):
                L.barre((0, -4.2, z), (0, 4.2, z - 3), .45, 'BF')
                L.barre((0, 4.2, z), (0, -4.2, z - 3), .45, 'BF')
            L.b(0, 0, p.z - 1.2, 1, 7, .9, 'BF')
            for s in (-3.3, 3.3):
                L.b(0, s, p.z, .4, .4, 3, 'BF')
    rails(L, [(-21, -27, .2), (-19, -18, .2), tuple(a + Vector((0, 0, .2))), tuple(b + Vector((0, 0, .2))), (19, 34, 7.2), (19, 50, 7.2)])
    m = a.lerp(b, .62)
    wagonnet(L, m.x, m.y, m.z, rz - 90, 'GF')
    # passerelle étroite : le second chemin
    for k in range(13):
        t = k / 12
        L.box((-10 + 20.5 * t, 40, 7 * t - 1.6 * math.sin(math.pi * t) + .2), (1.4, 3.2, .3), ('BC', 'BO')[k % 2], 'x', rot('Y', -19))
    # cristaux chargés : la foudre saute d'une paroi à l'autre
    pts = []
    for x, y, z, h, c in ((-20, 4, 0, 9, 'GF'), (21, 10, 7, 8, 'GF'), (-19, 30, 0, 8, 'GV'), (21, -10, 7, 6, 'GV'), (-21, -9, 0, 5, 'GF')):
        cristaux(L, x, y, z, h, c, 7)
        L.lampe(x * .85, y - 2, z + 5, '60d0ff' if c == 'GF' else 'a070ff', 2400)
        pts.append((x, y, z + h - .5))
    G.foudre(L, pts[0], pts[1], .45, 1.7, 9)
    G.foudre(L, pts[2], pts[1], .35, 1.5, 9)
    for x, y, z, r in ((-19, 14, 0, -70), (21, 20, 7, 70), (-17, 47, 0, -50)):
        with L.en(x, y, z, r):
            L.b(0, 2.4, -1, 8, 1, 9, 'FO')
        cadre(L, x, y, z, 8, 8.6, r, force=1300)
    echafaudage(L, 15, 4, 7, 5, 3.4, 5, -80)
    G.caisses(L, -15, -18, 20)
    for x, y, z in ((-12.5, -4, 0), (13, 16, 7), (-12.5, 22, 0), (13.4, -3, 7)):
        L.barre((x, y, z), (x, y, z + 4), .35, 'BO')
        lanterne(L, x, y, z + 4.5, 1100)
    for _ in range(26):
        cone(L, L.rng.uniform(-17, 17), L.rng.uniform(-6, 56), 33, L.rng.uniform(.8, 1.8), L.rng.uniform(4, 10), L.rng.choice(('Q1', 'Q3')), -1)
    for _ in range(50):
        s, t = L.rng.choice((-1, 1)), L.rng.uniform(.5, 2)
        L.b(s * L.rng.uniform(14, 24), L.rng.uniform(-24, 50), (7 if s > 0 else 0) - .3, t, t, t * .8, L.rng.choice(ROCHES['Q']), 40 * t, 15, 20)
    champignons(L, -15.5, -9)
    L.joueur(-15.4, -14.5, 205, .5)
    p = a.lerp(b, .3)
    L.mob(MT.CHEVALIER, p.x, p.y, -25, 'attaque', p.z + .3)
    L.mob(MT.WYVERNE, 2, 17, 10, 'attaque', 11)
    L.mob(MT.GOLEM, -15.5, 11, 10, z=.1)
    L.mob(MT.SPECTRE, 15.5, -1.5, -20, z=8.4)
    return L, ((-9, -42, 21), (1, 9, 3.5), 22)


def galerie_cuivre():
    L = G.Lieu(32)
    cb = lambda y: -2.4 * math.sin(y * .06)
    L.terrain(lambda x, y: .5 * bruit(x, y, 1, .2) + max(0, abs(x - cb(y)) - 6) * .25, 50, 'Q2', 110, 18)
    tunnel(12, 14, -14, 62, 'Q1', cb)
    # deux voies côte à côte ; celle de droite est sous tension
    rails(L, [(cb(y) - 3.6, y, .1) for y in range(-14, 60, 5)])
    rails(L, [(cb(y) + 3.6, y, .1) for y in range(-14, 60, 5)])
    for y in range(6, 34, 5):
        eclair_pts = [(cb(y) + 2 + 1.5 * (k % 2) + .25 * k, y + k, .9 + .5 * (k % 2)) for k in range(6)]
        G.eclair(L, eclair_pts, .28)
    L.lampe(cb(14) + 3.6, 12, 2, '60d8ff', 1500)
    L.lampe(cb(27) + 3.6, 26, 2, '60d8ff', 1500)
    for i, y in enumerate(range(5, 62, 9)):
        cadre(L, cb(y), y, 0, 15.5, 10.2, L.rng.uniform(-3, 3), i % 2 == 0, force=1200)
        for s in (-1, 1):  # isolateurs et câbles de cuivre
            L.b(cb(y) + s * 6.8, y - .8, 7.2, .8, .8, 1.2, 'CU')
            if y < 50:
                L.barre((cb(y) + s * 6.8, y - .8, 7.8), (cb(y + 4.5) + s * 6.9, y + 3.7, 6.9), .2, 'CU')
                L.barre((cb(y + 4.5) + s * 6.9, y + 3.7, 6.9), (cb(y + 9) + s * 6.8, y + 8.2, 7.8), .2, 'CU')
    wagonnet(L, cb(13) - 3.6, 13, 0, 4, 'GV')
    wagonnet(L, cb(24) + 3.6, 24, 0, -3)
    # abri de bois : on s'y met quand la décharge arrive
    with L.en(cb(7) - 9.2, 7, .4, -70):
        for x in (-2.6, 2.6):
            L.b(x, 0, 0, .7, .7, 6.4, 'BO')
        L.b(0, 1, 6.4, 7, 4, .5, 'BC')
        L.b(0, 1.6, 0, 5, 2, .5, 'BC')
    for x, y, c in ((8.6, 5, 'GF'), (-8, 20, 'GV'), (9, 18, 'GV'), (7.5, 36, 'GF')):
        cristaux(L, x, y, .5, 3.4, c, 6)
        L.lampe(x * .8, y - 1, 3, '60d0ff' if c == 'GF' else 'a070ff', 600)
    for k in range(9):
        cone(L, L.rng.uniform(-6, 6), 4 + 5 * k, 13, .6, L.rng.uniform(1.4, 3), 'Q3', -1)
    eboulis(L, 34, 9, 40, ROCHES['Q'], lambda x, y: .4)
    L.joueur(cb(1) - 4, 1.5, 185, .2)
    L.mob(MT.CHEVALIER, cb(19) - 1.2, 18, 0, 'attaque', .3)
    L.mob(MT.SPECTRE, cb(30) + 1, 30, 0, 'attaque', 1.5)
    return L, ((1.2, -11, 8.4), (-1.2, 18, 4.2), 21)


def salle_foreuse():
    L = G.Lieu(33)
    sol = lambda x, y: .5 * bruit(x, y, 2, .18)
    L.terrain(sol, 42, 'Q2', 100)
    voute(33, 24, 22, 'Q1')
    # la foreuse attaque une paroi pleine de cristaux
    with L.en(0, 4, .3, 0):
        for s in (-1, 1):
            L.b(s * 3.4, 0, 0, 1.8, 10, 2, 'A4')
            for k in range(6):
                L.disque((s * 3.4, -4 + 1.6 * k, 1), .8, 2, 'X', 'FE', 'x')
        L.b(0, -.6, 1.8, 5.6, 8.4, 3.6, 'RO')
        L.b(0, -3, 5.4, 4.2, 3.4, 2.6, 'A1')
        L.b(0, -4.8, 6, 3, .2, 1.3, 'GS')
        for k in range(4):
            L.b(0, -3.6 + 2 * k, 1.7, 5.9, .4, 3.8, 'CU')
        for s in (-1.5, 1.5):
            with L.en(s, 1.6, 5.4):
                L.fut(0, 0, 0, .4, 3, 'A3')
                for k in range(4):
                    L.fut(0, 0, .3 + .65 * k, .95 - .1 * k, .35, 'CU')
                L.orbe((0, 0, 3.5), 1.0, 'GF', 'x')
        for k in range(6):  # tête de forage
            L.disque((0, 4.8 + k * .95, 3.6), 2.9 - .46 * k, 1, 'Y', ('AC', 'A2')[k % 2], 'x')
        L.lampe(0, 0, 10, '60d0ff', 1800)
    for _ in range(70):
        x, t = L.rng.uniform(-10, 10), L.rng.uniform(1.8, 3.6)
        L.b(x, 17 + L.rng.uniform(-1, 1.5), L.rng.uniform(-.5, 11) * (1 - (abs(x) / 13) ** 2), t, t, t, L.rng.choice(ROCHES['Q']), 37 * t, 20, 15)
    for k in range(11):
        cristaux(L, L.rng.uniform(-8, 8), 14.8, L.rng.uniform(.5, 8), 2.6, ('GF', 'GV')[k % 2], 3)
    for k in range(10):
        a = TAU * k / 10
        L.barre((1.4 * math.cos(a), 13.4, 3.8 + 1.4 * math.sin(a)), (3.8 * math.cos(a), 11.2, 3.8 + 3.4 * math.sin(a)), .16, 'GS')
    L.lampe(0, 11, 6, '9080ff', 2600)
    # trois jauges sur la machine : la progression du forage
    for k in range(5):
        L.box((-2 + k, -3.1, 9.2), (.8, .3, .6), 'GF' if k < 3 else 'A4')
    # câble depuis un grand cristal, et barricades des défenseurs
    cristaux(L, -20, 10, 0, 8, 'GF', 8)
    L.lampe(-18, 7, 5, '60d0ff', 2200)
    veine(L, [(-18, 9, .6), (-13, 6.5, .5), (-9, 7, .5), (-4, 5, 2.6)], 'CU', .5)
    G.eclair(L, [(-19, 9, 5.5), (-14, 8, 7.5), (-9, 6.5, 6.8), (-1.6, 5.6, 9)], .35)
    for x, y, r in ((-9, -7, 18), (9, -7.5, -20), (14, 3, -70)):
        with L.en(x, y, 0, r):
            for k in range(3):
                L.b(0, 0, .5 + 1.2 * k, 7, .4, .9, ('BC', 'BO')[k % 2], L.rng.uniform(-2, 2))
            for s in (-2.8, 0, 2.8):
                L.barre((s, -1.6, 0), (s, .4, 4.4), .5, 'BF')
    for x, y, r in ((24, 11, -62), (-25, -1, 80), (13, 17.5, -22)):
        with L.en(x, y, 0, r):
            L.b(0, 2.2, -1, 8, 1, 9, 'FO')
        cadre(L, x, y, 0, 8, 8.4, r, force=1000)
    rails(L, [(-28, -10, .1), (-14, -12, .1), (2, -12.5, .1), (16, -11, .1), (29, -6, .1)])
    wagonnet(L, 20, -9.8, 0, 72, 'GV')
    concretions(L, 9, 31, 22, 23.5, ('Q1', 'Q3'), 15, 165)
    eboulis(L, 40, 27, 18, ROCHES['Q'], sol, .5)
    L.joueur(-7.5, -3.6, 30, .2)
    L.joueur(8.5, -4, -25, .2)
    L.joueur(4.8, 1.5, 180, .2)
    L.mob(MT.GOLEM, 19, 1, 60, 'attaque', .2)
    L.mob(MT.CHEVALIER, -17, 2, -60, 'attaque', .2)
    return L, ((-19, -23, 14), (2, 6, 4.2), 22)


def boss_tempetes():
    L = G.Lieu(34)
    demi = lambda y: 12 + 1.6 * bruit(3, y, 0, .12) * 2 + max(0, y - 14) * .35
    L.terrain(lambda x, y: .35 * bruit(x, y, 2, .25) if abs(x) < demi(y) else None, 46, 'Q2', 170, 6)
    tunnel(36, 41, -40, 48, 'Q1')
    voute(37, 14, 41, 'Q1', 0, 180, -22, 3, 32)
    for k in range(56):  # flancs de l'éperon rocheux
        y = -38 + k * 1.45
        for s in (-1, 1):
            for i in range(3):
                L.b(s * (demi(y) - .8 - i * 1.2), y, -5.8 - i * 5, 3.6, 2, 5.6, L.rng.choice(ROCHES['Q']), L.rng.uniform(-10, 10))
    G.nuages(L, 210, lambda r: (r.choice((-1, 1)) * r.uniform(14, 34), r.uniform(-26, 40)), -11, 3, 6)
    for s in (-1, 1):
        L.lampe(s * 22, 4, -4, '7a68ff', 5000, 2)
    # géode géante derrière le roi
    for k in range(26):
        a = math.radians(-12 + 204 * k / 25)
        r = 13.5
        L.b(r * math.cos(a), 33, 5 + r * math.sin(a), 4, 5, 4, L.rng.choice(ROCHES['Q']), 0, 0, 25 * k)
    for k in range(30):
        a, r = math.radians(L.rng.uniform(5, 175)), L.rng.uniform(5, 11)
        x, z = r * math.cos(a), 4 + r * math.sin(a)
        h = L.rng.uniform(3, 7)
        L.barre((x * 1.1, 35, z), (x * .75, 35 - h, 4 + (z - 4) * .8), h * .2, ('GV', 'GF', 'GV')[k % 3])
    L.lampe(0, 26, 12, 'a070ff', 9000, 3)
    rails(L, [(-3, y, .2) for y in range(-34, 1, 6)])
    with L.en(-9.5, 9, .8, 25, ry=62):
        wagonnet(L, 0, 0)
    # plateformes d'échafaudage de chaque côté : refuges reliés par des passerelles
    for s in (-1, 1):
        for y, z in ((-9, 2), (11, 4)):
            x = s * 23
            for k in range(7):
                L.b(x - 3.3 + 1.1 * k, y, z, 1, 7, .4, ('BC', 'BO')[k % 2])
            for dx in (-3, 3):
                for dy in (-3, 3):
                    L.barre((x + dx, y + dy, z + 2.8), (x + dx, y + dy, -18), .6, 'BO')
            for dz in (-4, -9):
                L.barre((x - 3, y - 3, z + dz), (x + 3, y - 3, z + dz - 4), .4, 'BF')
            for k in range(6):
                L.box((s * (12.6 + 1.2 * k), y, .3 + z * (k + 1) / 7), (1, 2.8, .3), ('BC', 'BO')[k % 2])
            lanterne(L, x + s * 3, y - 3, z + 3.4, 1500)
    pts = []
    for x, y, h in ((-30, -2, 9), (30, 2, 10), (-31, 20, 8), (31, 22, 8)):
        cone(L, x, y, -16, 3.6, 18, 'Q3')
        cristaux(L, x, y, 0, h, 'GF', 6)
        L.lampe(x * .85, y - 2, 5, '60d0ff', 2400)
        pts.append((x, y, h))
    G.foudre(L, pts[0], pts[2], .4, 1.6)
    G.foudre(L, pts[1], pts[3], .4, 1.6)
    G.foudre(L, pts[2], (-5, 30, 15), .45, 1.8)
    G.foudre(L, pts[3], (5, 30, 15), .45, 1.8)
    for _ in range(24):
        cone(L, L.rng.uniform(-24, 24), L.rng.uniform(-4, 32), 39, L.rng.uniform(1, 2.2), L.rng.uniform(5, 12), L.rng.choice(('Q1', 'Q3')), -1)
    eboulis(L, 30, 10, 22, ROCHES['Q'], r0=.6)
    L.mob(MT.ROI, 0, 11, 0, z=.2)
    L.joueur(-5, -13, 195, .2)
    L.joueur(23, -10, 150, 2.4)
    return L, ((8, -39, 19), (0, 7, 8), 22)


# ================================================================ plans des niveaux

def plan(graine, salles, liens, roche, titre):
    """Schéma : salles (nom, x, z, rayon, couleur) vues de face, reliées par des galeries."""
    L = G.Lieu(graine)
    L.b(0, 4, -26, 90, 1, 56, 'FO')
    pos = {s[0]: s for s in salles}
    for a, b in liens:
        p, q = Vector((pos[a][1], 0, pos[a][2])), Vector((pos[b][1], 0, pos[b][2]))
        L.barre(p, q, 2.6, roche)
        for k in range(1, int((q - p).length / 1.6)):
            L.box(p.lerp(q, k * 1.6 / (q - p).length) - Vector((0, 1.5, 0)), (.5, .2, .5), 'BC')

    def texte(t, x, z, taille, couleur='ffffff'):
        A.texte(t, (x, -4, z), taille, couleur).rotation_euler = (math.pi / 2, 0, 0)
    for nom, x, z, r, cle in salles:
        L.disque((x, 0, z), r + .6, 3, 'Y', roche, 'x')
        L.disque((x, -1, z), r, 3, 'Y', cle, 'x')
        texte(nom, x, z - r - 2.4, 1.5)
    texte(titre, 0, 20.2, 2.0, 'ffe08a')
    return L, ((0, -70, 0), (0, 0, 0), 36 * 70 / 66 * .8)


def plan_soleil():
    return plan(41, [('Arrivée', -25, 13, 3, 'GS'), ('Gradin 1', -7, 11, 4.4, 'K2'), ('Gradin 2', 5, 3.5, 4, 'K2'), ('Gradin 3', -6, -4.5, 3.6, 'K2'),
                     ('Poudrière', 22, 9, 3, 'TR'), ('Éboulement et trésor', 22, -5, 3, 'OR'), ('Tombeau : boss', 4, -14.5, 4.6, 'GL')],
                [('Arrivée', 'Gradin 1'), ('Gradin 1', 'Gradin 2'), ('Gradin 2', 'Gradin 3'), ('Gradin 3', 'Tombeau : boss'), ('Gradin 1', 'Poudrière'),
                 ('Gradin 2', 'Éboulement et trésor'), ('Poudrière', 'Éboulement et trésor')], 'K1', 'Niveau 9 : on descend (vu de côté)')


def plan_tempetes():
    return plan(42, [('Arrivée', -29, 0, 3, 'GS'), ('Rive basse', -14, -8.5, 3.8, 'Q2'), ('Rive haute', -14, 9.5, 3.8, 'Q2'), ('Viaduc', -1, 0, 3.2, 'BC'),
                     ('Foreuse et trésor', 10, -9.5, 3.6, 'GV'), ('Galerie sous tension', 10, 9.5, 3.6, 'GF'), ('Éperon : boss', 27, 0, 4.6, 'GL')],
                [('Arrivée', 'Rive basse'), ('Arrivée', 'Rive haute'), ('Rive basse', 'Viaduc'), ('Rive haute', 'Viaduc'), ('Rive basse', 'Foreuse et trésor'),
                 ('Rive haute', 'Galerie sous tension'), ('Viaduc', 'Galerie sous tension'), ('Viaduc', 'Foreuse et trésor'),
                 ('Foreuse et trésor', 'Éperon : boss'), ('Galerie sous tension', 'Éperon : boss')], 'Q1', 'Niveau 10 : deux rives parallèles (vu du dessus)')


THEMES = dict(
    soleil=dict(lieux=[puits, galerie_sable, salle_poudre, boss_soleil, plan_soleil], fond='7c6c60', force=.8, cle=('ffe6c4', 1.7), contre=('8fb4ff', 1.0)),
    tempetes=dict(lieux=[faille, galerie_cuivre, salle_foreuse, boss_tempetes, plan_tempetes], fond='55628a', force=.85, cle=('dbe5ff', 1.6),
                  contre=('9a78ff', .8)))

if __name__ == '__main__':
    os.makedirs(G.SORTIE, exist_ok=True)
    tmp = os.path.join(tempfile.mkdtemp(), 'r.png')
    for nom in [t for t in THEMES if t in G.ARGS] or list(THEMES):
        th = THEMES[nom]
        im = [G.rendre(th, lieu, *((2400, 1300) if i == 0 else (1200, 800)), tmp) for i, lieu in enumerate(th['lieux'])]
        A.enregistrer([[im[0]], im[1:3], im[3:5]], os.path.join(G.SORTIE, 'mine_' + nom + '.jpg'))
