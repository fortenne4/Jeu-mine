# Mobs du niveau 10 « Citadelle des Tempêtes » (grottes coop) : chevalier foudroyé, spectre d'orage, golem du tonnerre,
# wyverne d'orage et le boss, le Roi des Tempêtes. Thème : acier sombre, nuages d'orage, foudre cyan, néant violet.
# Unités = studs, Z haut, devant = -Y, gauche = +X. Aperçus : apercu_mobs.py. Pas encore exportés vers le jeu.
import math

from mathutils import Vector

from mobs_soleil import cote, rot, squelette

FOUDRE, BLANC, NEANT = '3fd2ff', 'd8f8ff', 'a45cff'
ACIER = dict(A1='4a5670', A2='66748f', A3='2e3649', A4='1d2231')
NUAGE = dict(N1='8c99b8', N2='adb9d4', N3='66728f', N4='ccd6ea')


def eclair(K, pts, l, os_, coeur=True):
    """Éclair en zigzag : barres cyan qui s'affinent, cœur blanc."""
    n = len(pts) - 1
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        s = l * (1 - .55 * i / n)
        K.beam(a, b, s, s, 'GF', os_)
        if coeur:
            K.beam(a, b, s * .5, s * 1.15, 'GB', os_)


def cape(K, os_, y, z0, z1, x0, x1, n, cles, recul=.6, dents=(0, .9, .3, 1.2, .5, 1.0, .2)):
    """Cape en lés verticaux, bas déchiré."""
    for i in range(n):
        t = (i + .5) / n
        haut = x0 * (2 * t - 1)
        bas = x1 * (2 * t - 1)
        fin = z0 + dents[i % len(dents)] * (z1 - z0) * .18
        milieu = (z0 + z1) / 2
        l = 2 * x1 / n * 1.05
        K.beam((haut, y, z1), ((haut + bas) / 2, y + recul * .45, milieu), 2 * x0 / n * 1.12, .16, cles[i % len(cles)], os_)
        K.beam(((haut + bas) / 2, y + recul * .45, milieu), (bas, y + recul, fin), l, .16, cles[i % len(cles)], os_)


# ================================================================ Chevalier foudroyé (~8,5 studs)

def chevalier(K):
    for sx, s in K.sides():
        P = cote(K, sx)
        b = 'leg.' + s
        P(-1.0, .55, .12, 1.2, 0, .55, 'A3', b)
        P(-1.3, -1.0, .35, .97, 0, .38, 'A2', b)
        P(-.55, .55, .18, 1.14, .55, 2.0, 'A1', b)
        P(-.72, -.55, .4, .92, .6, 2.1, 'A2', b)
        P(-.8, .4, .25, 1.07, 1.95, 2.5, 'A2', b)
        K.beam((.66 * sx, -.7, 2.2), (.75 * sx, -1.25, 2.75), .25, .25, 'A3', b)
        P(-.55, .55, .12, 1.2, 2.4, 3.8, 'A3', b)
        P(-.66, -.5, .25, 1.07, 2.6, 3.6, 'A1', b)
        P(-.74, -.7, .58, .74, .8, 1.8, 'GF', b)
        b = 'arm.' + s
        for k, (x1, z0, z1, c) in enumerate(((2.95, 6.1, 7.0, 'A2'), (3.05, 5.7, 6.1, 'A1'), (2.9, 5.35, 5.7, 'A3'))):
            P(-.95 + .08 * k, .95 - .08 * k, 1.45 + .1 * k, x1, z0, z1, c, b)
        P(-.98, .98, 1.45, 2.98, 6.05, 6.17, 'OR', b)
        for x, y, h in ((1.9, 0, 1.0), (2.5, .1, 1.5), (2.95, 0, 1.1)):
            K.beam((x * sx, y, 6.85), ((x + .5) * sx, y + .15, 6.9 + h), .32, .36, 'A3', b)
        P(-.45, .45, 1.65, 2.6, 4.5, 5.5, 'A4', b)
        b = 'fore.' + s
        P(-.58, .58, 1.55, 2.68, 3.2, 4.7, 'A1', b)
        P(-.66, .66, 1.47, 2.76, 4.2, 4.6, 'A2', b)
        P(-.64, -.56, 1.95, 2.25, 3.35, 4.15, 'GF', b)
        P(-.5, .5, 1.65, 2.58, 2.6, 3.25, 'A3', b)
    # bassin : tassettes, tabard déchiré
    K.span(-.8, .75, -1.3, 1.3, 3.6, 4.15, 'A4', 'hips')
    K.span(-.9, -.75, -.4, .4, 3.6, 4.2, 'OR', 'hips')
    K.box((0, -.94, 3.9), (.38, .1, .38), 'GV', 'hips', rot('Y', 45))
    K.sym(-.75, .65, 1.1, 1.42, 2.9, 3.8, 'A1', 'hips')
    for x, z in ((-.45, 1.9), (-.15, 1.5), (.15, 1.75), (.45, 1.35)):
        K.span(-.95, -.83, x - .16, x + .16, z, 3.65, 'T1' if x < 0 else 'T2', 'hips')
    # torse : plastron fendu d'où sort la foudre
    K.span(-.65, .65, -1.1, 1.1, 4.1, 5.1, 'A4', 'torso')
    for z in (4.2, 4.55, 4.9):
        K.span(-.78, .72, -1.18, 1.18, z, z + .25, 'A3', 'torso')
    K.span(-.9, .8, -1.5, 1.5, 5.1, 6.8, 'A1', 'torso')
    K.sym(-1.08, -.9, .12, 1.3, 5.3, 6.55, 'A2', 'torso')
    K.sym(-1.0, .85, 1.0, 1.55, 6.55, 7.0, 'A3', 'torso')
    K.span(-.95, .85, -.95, .95, 6.75, 7.1, 'OR', 'torso')
    eclair(K, [(.05, -1.1, 6.5), (-.25, -1.12, 6.05), (.2, -1.12, 5.8), (-.15, -1.1, 5.15)], .24, 'torso')
    K.beam((.2, -1.1, 5.85), (.85, -1.12, 5.5), .12, .12, 'GF', 'torso')
    K.beam((-.22, -1.1, 6.05), (-.95, -1.12, 6.3), .12, .12, 'GF', 'torso')
    cape(K, 'cape', .95, .9, 6.8, 1.25, 1.75, 6, ('T1', 'T2'), recul=1.0)
    # heaume : fente lumineuse, ailes d'acier, crête d'éclair
    b = 'head'
    K.span(-.8, .8, -.75, .75, 7.1, 8.4, 'A1', b)
    K.span(-.65, .65, -.6, .6, 8.4, 8.7, 'A2', b)
    K.span(-.95, -.78, -.6, .6, 7.1, 8.35, 'A2', b)
    K.span(-1.05, -.9, -.1, .1, 7.0, 8.45, 'A3', b)
    K.sym(-1.0, -.93, .12, .56, 7.78, 7.98, 'GF', b)
    for z in (7.2, 7.4):
        K.sym(-.99, -.93, .18, .42, z, z + .09, 'A4', b)
    for sx, _ in K.sides():
        for k in range(3):
            K.beam((.75 * sx, 0, 7.75 + k * .22), ((1.55 + .1 * k) * sx, .5 + k * .12, 8.5 + k * .5), .16, .34, ('A2', 'A1', 'OR')[k], b)
    eclair(K, [(0, -.55, 8.65), (0, -.25, 9.25), (0, .15, 9.0), (0, .35, 9.8), (0, .8, 9.4), (0, 1.1, 9.9)], .3, b)
    # lance de foudre et pavois brisé
    b, x = 'arme', -2.1
    K.beam((x, -.15, .4), (x, -.15, 8.2), .26, .26, 'A4', b)
    for z in (.5, 2.2, 3.6, 6.9):
        K.box((x, -.15, z), (.42, .42, .22), 'OR', b)
    K.box((x, -.15, 8.35), (.75, .4, .5), 'A2', b)
    K.beam((x - .3, -.15, 8.3), (x - .75, -.15, 9.0), .2, .25, 'A2', b)
    K.beam((x + .3, -.15, 8.3), (x + .75, -.15, 9.0), .2, .25, 'A2', b)
    eclair(K, [(x, -.15, 8.5), (x - .25, -.15, 9.3), (x + .2, -.15, 9.5), (x - .05, -.15, 10.9)], .42, b)
    b = 'fore.L'
    K.span(-1.35, -1.05, 1.0, 3.5, 2.2, 5.8, 'A3', b)
    K.span(-1.35, -1.05, 1.35, 3.15, 1.4, 2.2, 'A3', b)
    K.span(-1.35, -1.05, 1.0, 2.5, 5.8, 6.3, 'A3', b)
    K.span(-1.45, -1.3, 1.25, 3.25, 2.3, 5.6, 'A1', b)
    for x0, x1, z0, z1 in ((.95, 1.2, 2.1, 6.35), (3.3, 3.55, 2.1, 5.85), (1.2, 3.3, 2.1, 2.35)):
        K.span(-1.5, -1.02, x0, x1, z0, z1, 'OR', b)
    eclair(K, [(2.6, -1.52, 5.6), (2.0, -1.54, 4.5), (2.6, -1.54, 4.1), (1.9, -1.52, 2.6)], .28, b)
    K.box((2.25, -1.55, 4.3), (.6, .14, .6), 'GV', b, rot('Y', 45))


CHEVALIER = dict(
    NAME='ChevalierFoudroye', TITRE='Chevalier foudroyé',
    PALETTE=dict(ACIER, OR='c99a45', T1='2b2f6b', T2='3a2a6a', GF=FOUDRE, GB=BLANC, GV=NEANT),
    GLOW={'GF', 'GB', 'GV'}, METAL=('A1', 'A2', 'A3', 'OR'), NOSTUD=('GF', 'GB', 'GV', 'T1', 'T2', 'OR'), build=chevalier,
    BONES=squelette(3.8, 4.1, 7.0, (2.05, 6.3), (2.1, 4.7), .65) + [('cape', (0, .9, 6.8), 'torso'), ('arme', (-2.1, -.15, 2.9), 'fore.R')],
    POSES=dict(repos={'arm.R': (0, 5, 0), 'arme': (0, -5, 0), 'arm.L': (-10, -6, 0), 'fore.L': (-10, 0, 0), 'cape': (6, 0, 0), 'leg.L': (-6, 0, 0), 'leg.R': (6, 0, 0)},
               attaque={'torso': (8, 0, 14), 'head': (-4, 0, -12), 'arm.R': (-35, 42, 0), 'fore.R': (-30, 0, 0), 'arme': (42, -74, 0), 'arm.L': (-28, -22, 0), 'fore.L': (-12, 0, 0),
                        'cape': (28, 0, 0), 'leg.L': (-30, 0, 0), 'leg.R': (26, 0, 0), 'root_loc': (0, 0, -.2)}))


# ================================================================ Spectre d'orage, volant (~10 studs)

def spectre(K):
    # traîne : nuages qui s'affinent, lambeaux
    for i, (x, y, z, l, h) in enumerate(((.5, 1.5, .5, .5, .6), (.1, 1.2, 1.1, .9, .75), (-.2, .8, 1.8, 1.35, .9), (.1, .4, 2.6, 1.8, 1.0), (0, .1, 3.5, 2.2, 1.1))):
        K.box((x, y, z), (l, l, h), ('N3', 'N1')[i % 2], 'body', rot('Z', 25 * i))
        if i > 1:
            K.box((x + l * .45, y - .1, z + .1), (l * .5, l * .5, h * .7), 'N2', 'body', rot('Z', 45))
            K.box((x - l * .45, y + .1, z - .15), (l * .45, l * .45, h * .6), 'N3', 'body', rot('Z', 20))
    for x, y, z in ((-1.3, -.3, 1.4), (-.7, -.6, .9), (0, -.7, 1.6), (.7, -.6, .7), (1.3, -.3, 1.5)):
        K.beam((x * .8, y - .25, 4.1), (x, y, z), .5, .14, 'T1' if x < 0 else 'T2', 'body')
    # buste : manteau ouvert sur un cœur de foudre
    K.span(-.8, .8, -1.35, 1.35, 3.9, 6.2, 'T1', 'body')
    K.sym(-1.05, .7, .75, 1.6, 4.0, 6.3, 'T2', 'body')
    K.sym(-1.1, -.95, .7, .9, 4.0, 6.2, 'A2', 'body')
    K.span(-.9, -.78, -.65, .65, 4.2, 6.0, 'EY', 'body')
    for z in (4.5, 5.0, 5.5):
        K.sym(-1.0, -.88, .15, .68, z, z + .16, 'OS', 'body')
    K.orbe((0, -.98, 5.1), .5, 'GF', 'body')
    eclair(K, [(0, -1.05, 5.0), (.22, -1.08, 4.6), (-.15, -1.08, 4.4), (.1, -1.05, 3.8)], .2, 'body')
    # épaules de nuage
    for sx, _ in K.sides():
        for x, y, z, t, k in ((1.9, 0, 6.2, 1.5, 'N1'), (2.5, .2, 6.5, 1.15, 'N2'), (1.6, .5, 6.75, 1.1, 'N3'), (2.2, -.6, 6.0, .95, 'N4'), (2.9, -.1, 6.0, .8, 'N3')):
            K.box((x * sx, y, z), (t, t, t * .8), k, 'body', rot('Z', 30 * x))
        eclair(K, [(2.2 * sx, .1, 6.9), (2.7 * sx, .2, 7.5), (2.4 * sx, .2, 7.8), (3.1 * sx, .3, 8.6)], .22, 'body')
    # capuche, crâne sombre, yeux et gueule de foudre, bois d'éclairs
    b = 'head'
    K.span(-.6, .9, -.95, .95, 6.5, 8.6, 'T1', b)
    K.span(-1.1, .5, -1.1, 1.1, 8.1, 8.75, 'T2', b)
    K.sym(-1.1, .6, .75, 1.12, 6.5, 8.2, 'T2', b)
    K.span(.3, 1.4, -.6, .6, 8.0, 8.9, 'T1', b)
    K.span(1.2, 2.0, -.35, .35, 7.9, 8.5, 'T2', b)
    K.span(-.8, -.5, -.75, .75, 6.6, 8.1, 'EY', b)
    K.span(-.92, -.75, -.6, .6, 6.95, 8.0, 'OS', b)
    K.sym(-1.0, -.88, .1, .52, 7.45, 7.78, 'EY', b)
    for sx, _ in K.sides():
        K.box((.31 * sx, -1.02, 7.62), (.4, .08, .17), 'GF', b, rot('Y', -20 * sx))
        eclair(K, [(.7 * sx, 0, 8.6), (1.3 * sx, 0, 9.3), (1.1 * sx, .1, 9.7), (1.9 * sx, .1, 10.6)], .26, b)
        K.beam((1.2 * sx, 0, 9.5), (1.9 * sx, -.1, 9.5), .13, .13, 'GF', b)
    K.span(-.98, -.88, -.42, .42, 6.98, 7.2, 'GF', b)
    for x in (-.28, 0, .28):
        K.span(-1.03, -.95, x - .05, x + .05, 6.98, 7.2, 'OS', b)
    # bras de nuage et griffes d'éclair
    for sx, s in K.sides():
        b = 'arm.' + s
        K.beam((2.2 * sx, 0, 6.0), (3.2 * sx, -.3, 4.7), .8, .8, 'T1', b)
        K.box((3.2 * sx, -.3, 4.7), (1.0, 1.0, .8), 'N1', b, rot('Z', 30))
        b = 'fore.' + s
        K.beam((3.2 * sx, -.3, 4.7), (3.5 * sx, -1.5, 3.6), .75, .75, 'N3', b)
        for k in range(3):
            K.box(((3.25 + .1 * k) * sx, -.5 - .4 * k, 4.5 - .35 * k), (.95 - .1 * k, .4, .5), 'A2', b, rot('X', 40))
        K.box((3.5 * sx, -1.65, 3.45), (.9, .9, .7), 'A3', b)
        for k, dx in enumerate((-.38, -.13, .13, .38)):
            q = (3.5 + dx) * sx
            eclair(K, [(q, -1.95, 3.3), (q + dx * .3, -2.5, 3.25), (q + dx * .2, -2.7, 2.8), (q + dx * .5, -3.4, 2.4)], .19, b, coeur=False)


SPECTRE = dict(
    NAME='SpectreOrage', TITRE="Spectre d'orage",
    PALETTE=dict(NUAGE, T1='23264f', T2='34387a', A2=ACIER['A2'], A3=ACIER['A3'], OS='c3cbe0', EY='0b0d18', GF=FOUDRE, GB=BLANC),
    GLOW={'GF', 'GB'}, METAL=('A2', 'A3'), NOSTUD=('GF', 'GB', 'EY', 'OS', 'T1', 'T2', 'N1', 'N2', 'N3', 'N4'), build=spectre,
    BONES=[('root', (0, 0, 0), None), ('body', (0, 0, 4.5), 'root'), ('head', (0, 0, 6.5), 'body')]
    + [x for sx, s in ((1, 'L'), (-1, 'R')) for x in (('arm.' + s, (2.2 * sx, 0, 6.0), 'body'), ('fore.' + s, (3.2 * sx, -.3, 4.7), 'arm.' + s))],
    POSES=dict(repos={'root_loc': (0, 0, 1.2), 'body': (4, 0, 0)},
               attaque={'root_loc': (0, 0, 1.4), 'body': (20, 0, 0), 'head': (-14, 0, 0), 'arm.L': (-75, 0, -8), 'arm.R': (-75, 0, 8), 'fore.L': (-30, 0, 0), 'fore.R': (-30, 0, 0)}))


# ================================================================ Golem du tonnerre, colosse (~15 studs)

def bobine(K, x, y, z, h, r, os_):
    """Pylône : noyau, spires de cuivre, boule de foudre."""
    K.box((x, y, z + h / 2), (r * .9, r * .9, h), 'R4', os_)
    n = max(2, int(h / .55))
    for k in range(n):
        s = r * (1.75 - .5 * k / n)
        K.box((x, y, z + h * (k + .5) / n), (s, s, h / n * .55), 'CU', os_, rot('Z', 22 * k))
    K.box((x, y, z + h + .12), (r * 1.5, r * 1.5, .25), 'A2', os_)
    K.orbe((x, y, z + h + .25 + r * .7), r * 1.15, 'GF', os_)


def golem(K):
    for sx, s in K.sides():
        P = cote(K, sx)
        b = 'leg.' + s
        P(-2.0, 1.4, .4, 3.0, 0, 1.2, 'R4', b)
        for x0 in (.5, 1.35, 2.2):
            P(-2.5, -2.0, x0, x0 + .7, 0, .85, 'R3', b)
        P(-1.3, 1.2, .7, 2.8, 1.2, 3.2, 'R1', b)
        P(-1.6, -1.25, .9, 2.6, 2.4, 3.8, 'R2', b)
        P(-1.45, 1.35, .6, 2.9, 1.5, 2.0, 'CU', b)
        P(-1.5, 1.4, .45, 3.0, 3.2, 5.6, 'R3', b)
        eclair(K, [(1.5 * sx, -1.56, 5.4), (1.9 * sx, -1.58, 4.8), (1.5 * sx, -1.58, 4.5), (1.8 * sx, -1.56, 3.9)], .2, b, coeur=False)
        b = 'arm.' + s
        P(-2.1, 2.1, 3.7, 7.0, 9.6, 12.6, 'R1', b)
        P(-1.7, 1.7, 4.1, 6.6, 12.6, 13.1, 'R2', b)
        P(-2.25, 2.25, 3.65, 7.15, 10.2, 10.8, 'A2', b)
        for y in (-1.6, 0, 1.6):
            P(y - .2, y + .2, 7.1, 7.35, 10.3, 10.7, 'CU', b)
        bobine(K, 5.4 * sx, .2, 13.0, 2.2, .75, b)
        K.beam((4.2 * sx, 1.0, 12.8), (3.7 * sx, 1.6, 14.2), .6, .6, 'R4', b)
        K.beam((6.6 * sx, -.6, 12.4), (7.7 * sx, -.7, 13.4), .55, .55, 'R4', b)
        P(-1.4, 1.4, 4.2, 6.6, 7.2, 9.8, 'R3', b)
        eclair(K, [(5.1 * sx, -1.46, 9.5), (5.7 * sx, -1.48, 8.8), (5.2 * sx, -1.48, 8.4), (5.5 * sx, -1.46, 7.5)], .22, b, coeur=False)
        b = 'fore.' + s
        P(-1.8, 1.8, 3.9, 6.9, 4.4, 7.2, 'R1', b)
        for z in (4.9, 5.6, 6.3):
            P(-1.95, 1.95, 3.75, 7.05, z, z + .34, 'CU', b)
        P(-1.95, -1.8, 5.1, 5.7, 4.6, 7.0, 'GF', b)
        P(-2.4, 2.2, 3.5, 7.3, 1.4, 4.4, 'A1', b)                        # poing-marteau
        P(-2.6, 2.4, 3.3, 7.5, 1.1, 1.8, 'A2', b)
        P(-2.6, 2.4, 3.3, 7.5, 3.8, 4.3, 'A2', b)
        P(-2.6, -2.35, 4.6, 6.2, 2.1, 3.5, 'A4', b)
        eclair(K, [(5.7 * sx, -2.65, 3.5), (5.1 * sx, -2.68, 2.9), (5.7 * sx, -2.68, 2.7), (5.1 * sx, -2.65, 2.1)], .26, b)
    # bassin et torse fendu autour d'un réacteur de foudre
    K.span(-1.7, 1.5, -2.9, 2.9, 5.1, 6.4, 'R4', 'hips')
    K.span(-1.85, 1.65, -3.0, 3.0, 5.7, 6.1, 'A2', 'hips')
    K.box((0, -1.95, 5.8), (1.0, .3, 1.0), 'A1', 'hips', rot('Y', 45))
    K.box((0, -2.1, 5.8), (.5, .2, .5), 'GV', 'hips', rot('Y', 45))
    K.span(-1.6, 1.5, -2.6, 2.6, 6.3, 8.2, 'R3', 'torso')
    K.span(-2.2, 2.1, -4.0, 4.0, 8.1, 12.5, 'R1', 'torso')
    K.sym(-2.6, -2.2, 1.7, 3.7, 8.6, 12.0, 'R2', 'torso')
    K.span(-2.5, -2.2, -1.7, 1.7, 11.6, 12.3, 'R2', 'torso')
    c = (0, -2.3, 10.0)
    K.disque(c, 1.75, .6, 'Y', 'A4', 'torso')
    K.anneau((0, -2.6, 10.0), 1.5, .5, .4, 'Y', 'CU', 'torso', 16)
    K.disque((0, -2.55, 10.0), 1.1, .5, 'Y', 'GF', 'torso')
    K.orbe((0, -2.8, 10.0), .75, 'GB', 'torso')
    for a in range(45, 360, 90):
        q = Vector(c) + rot('Y', a) @ Vector((0, -.4, 1.75))
        K.box(q, (.5, .5, .9), 'A2', 'torso', rot('Y', a))
    for x0, z0, x1, z1 in ((1.7, 11.0, 3.4, 11.8), (1.7, 9.0, 3.4, 8.4), (-1.7, 11.0, -3.4, 11.6), (-1.7, 9.0, -3.4, 8.6)):
        K.beam((x0, -2.66, z0), (x1, -2.66, z1), .16, .16, 'GF', 'torso')
    K.span(2.1, 2.7, -2.8, 2.8, 8.6, 12.0, 'R4', 'torso')
    for x, h in ((0, 3.2), (-1.9, 2.2), (1.9, 2.2)):
        bobine(K, x, 2.9, 11.2, h, .65 if x else .85, 'torso')
    for x, y, z, a in ((2.6, .6, 12.4, 20), (-2.5, .9, 12.4, -15)):
        K.box((x, y, z + .4), (1.2, 1.2, 1.2), 'R2', 'torso', rot('Y', a))
    # tête enfoncée, regard de foudre, cornes de roche
    b = 'head'
    K.span(-2.9, -.2, -1.5, 1.5, 12.2, 14.2, 'R1', b)
    K.span(-2.5, -.5, -1.2, 1.2, 14.2, 14.6, 'R2', b)
    K.span(-3.2, -2.8, -1.65, 1.65, 13.4, 13.9, 'R4', b)
    K.span(-3.0, -2.85, -1.2, 1.2, 12.9, 13.4, 'EY', b)
    for sx, _ in K.sides():
        K.box((.66 * sx, -3.05, 13.15), (.75, .14, .26), 'GF', b, rot('Y', -16 * sx))
        K.ligne([(1.4 * sx, -1.6, 13.8), (2.3 * sx, -1.9, 14.5), (2.4 * sx, -2.3, 15.7)], [.8, .5], .6, 'R4', b)
    K.span(-3.3, -2.6, -1.3, 1.3, 11.8, 12.7, 'R3', b)
    for x in (-.8, -.27, .27, .8):
        K.span(-3.38, -3.1, x - .14, x + .14, 12.4, 12.85, 'A2', b)
    # fragments de roche en orbite
    for k in range(6):
        a = math.radians(60 * k + 20)
        x, y, z = 8.6 * math.cos(a), 5.6 * math.sin(a), 8.2 + 1.8 * math.sin(2.3 * k)
        t = .7 + .25 * (k % 3)
        K.box((x, y, z), (t, t, t * 1.2), 'R2' if k % 2 else 'R3', 'orbite', rot('X', 35 * k) @ rot('Z', 25 * k))
        K.box((x, y, z - t), (.22, .22, .5), 'GV' if k % 2 else 'GF', 'orbite', rot('Z', 45))


GOLEM = dict(
    NAME='GolemTonnerre', TITRE='Golem du tonnerre',
    PALETTE=dict(R1='596379', R2='76819a', R3='444c60', R4='2d3343', A1='39435a', A2='8793ab', A4='1b202d', CU='c2703a', EY='0b0d16',
                 GF=FOUDRE, GB=BLANC, GV=NEANT),
    GLOW={'GF', 'GB', 'GV'}, METAL=('A1', 'A2', 'CU'), NOSTUD=('GF', 'GB', 'GV', 'EY', 'CU', 'A4'), build=golem,
    BONES=squelette(5.6, 6.3, 12.4, (4.6, 11.4), (5.4, 7.2), 1.7) + [('orbite', (0, 0, 8.5), 'root')],
    POSES=dict(repos={'arm.L': (-4, -5, 0), 'arm.R': (-4, 5, 0), 'fore.L': (-12, 0, 0), 'fore.R': (-12, 0, 0), 'leg.L': (-4, 0, 0), 'leg.R': (4, 0, 0)},
               attaque={'torso': (-8, 0, 10), 'head': (12, 0, -6), 'arm.R': (-150, -22, 0), 'fore.R': (-28, 0, 0), 'arm.L': (-30, -30, 0), 'fore.L': (-40, 0, 0),
                        'leg.L': (-20, 0, 0), 'leg.R': (14, 0, 0), 'orbite': (0, 0, 35)}))


# ================================================================ Wyverne d'orage, volante (~18 studs d'envergure)

def wyverne(K):
    b = 'body'
    for y0, y1, x, z0, z1, k in ((-2.4, 1.6, 1.35, 4.2, 6.6, 'D1'), (-2.0, 1.2, 1.0, 6.6, 7.0, 'D2'), (1.4, 3.2, 1.05, 4.5, 6.3, 'D1'), (-2.6, -2.2, 1.0, 4.5, 6.3, 'D3')):
        K.span(y0, y1, -x, x, z0, z1, k, b)
    for i in range(5):
        K.span(-2.2 + i * .95, -1.4 + i * .95, -.85, .85, 3.95 - .05 * (i % 2), 4.3, 'V1', b)
    for i in range(6):
        y = -2.1 + i * .95
        K.beam((0, y, 6.8 - .12 * max(0, i - 3)), (0, y + .55, 8.0 - .25 * abs(i - 1.5)), .3, .5, 'GF' if i % 2 else 'D4', b)
    K.sym(-1.5, .6, 1.33, 1.45, 5.0, 5.25, 'GF', b)
    K.sym(-.6, -.35, 1.33, 1.45, 5.2, 6.1, 'GF', b)
    # cou et tête cornue
    b = 'neck'
    for k, (y, z, t) in enumerate(((-2.8, 6.0, 1.7), (-3.6, 6.7, 1.5), (-4.3, 7.5, 1.35))):
        K.box((0, y, z), (t, 1.3, t), ('D1', 'D3')[k % 2], b, rot('X', 40))
        K.beam((0, y + .3, z + .6), (0, y + .9, z + 1.5), .24, .36, 'D4', b)
    b = 'head'
    K.span(-6.2, -4.2, -.95, .95, 7.5, 9.0, 'D1', b)
    K.span(-8.0, -6.1, -.65, .65, 7.8, 8.6, 'D1', b)
    K.span(-8.15, -7.6, -.5, .5, 8.4, 8.8, 'D2', b)
    K.span(-6.5, -4.6, -.75, .75, 8.95, 9.2, 'D2', b)
    K.sym(-6.35, -5.4, .9, 1.08, 8.55, 8.8, 'D4', b)
    K.sym(-6.2, -5.6, .93, 1.05, 8.25, 8.52, 'GF', b)
    K.sym(-8.2, -8.1, .15, .35, 8.35, 8.5, 'EY', b)
    for y in (-7.8, -7.3, -6.8):
        K.sym(y, y + .2, .48, .64, 7.45, 7.85, 'TE', b)
    for sx, _ in K.sides():
        K.ligne([(.7 * sx, -4.8, 8.9), (1.3 * sx, -3.7, 9.8), (1.5 * sx, -2.5, 10.1), (1.3 * sx, -1.6, 10.9)], [.55, .42, .28], .45, 'CO', b)
        K.ligne([(.95 * sx, -5.0, 8.1), (1.7 * sx, -4.2, 8.3), (2.0 * sx, -3.4, 8.8)], [.4, .25], .34, 'CO', b)
        K.beam((.9 * sx, -4.8, 7.8), (1.6 * sx, -3.8, 7.5), .25, .4, 'D4', b)
    eclair(K, [(0, -6.0, 9.1), (0, -5.5, 9.9), (0, -5.1, 9.5), (0, -4.4, 10.5)], .28, b)
    b = 'jaw'
    K.span(-7.8, -4.8, -.58, .58, 7.1, 7.5, 'D3', b)
    K.span(-7.4, -5.2, -.4, .4, 7.48, 7.58, 'GF', b)
    for y in (-7.7, -7.1):
        K.sym(y, y + .2, .38, .54, 7.45, 7.85, 'TE', b)
    # ailes : bras, doigts, membrane en éventail
    for sx, s in K.sides():
        b = 'wing.' + s
        ep, co, po = (1.2, -1.2, 6.4), (4.2, -.4, 8.6), (7.4, -1.2, 9.3)
        m = lambda q: (q[0] * sx, q[1], q[2])
        K.beam(m(ep), m(co), .85, .85, 'D1', b)
        K.beam(m(co), m(po), .65, .65, 'D2', b)
        K.box(m(co), (1.1, 1.1, 1.1), 'D4', b, rot('Y', 45))
        K.ligne([m(po), m((7.8, -2.2, 9.6)), m((7.6, -2.8, 9.2))], [.4, .25], .35, 'CO', b)
        bouts = [(10.6, .9, 8.9), (9.7, 2.5, 7.8), (7.9, 3.6, 6.9), (5.4, 4.0, 6.2)]
        for k, q in enumerate(bouts):
            base = po if k < 3 else co
            K.beam(m(base), m(q), .28, .28, 'D4', b)
            K.beam(m(q), m((q[0] + .35, q[1] + .5, q[2] - .15)), .16, .16, 'CO', b)
        bords = [po] + bouts + [(1.3, 2.4, 5.8)]
        racine = [po, po, po, po, co, ep]
        for k in range(1, 5):
            a0, a1 = Vector(m(bouts[k - 1])), Vector(m(bords[k + 1] if k == 4 else bouts[k]))
            o0 = Vector(m(po if k <= 3 else co))
            for j in range(6):
                u = (j + .5) / 6
                creux = .8 + .18 * abs(2 * u - 1)
                bout = o0.lerp(a0.lerp(a1, u), creux)
                K.beam(o0.lerp(bout, .04), bout, (a1 - a0).length / 6 * 1.02, .09, 'M1' if j % 2 else 'M2', b)
        for j in range(5):
            u = (j + .5) / 5
            a = Vector(m(ep)).lerp(Vector(m(co)), u)
            fin = Vector(m((1.3, 2.4, 5.8))).lerp(Vector(m(bouts[3])), u)
            K.beam(a, a.lerp(fin, .9), .75, .09, 'M2' if j % 2 else 'M1', b)
        eclair(K, [m((4.6, -.5, 8.85)), m((6.6, .9, 8.4)), m((6.5, 1.5, 8.15)), m((8.3, 2.4, 7.75))], .18, b, coeur=False)
    # pattes griffues
    for sx, s in K.sides():
        b = 'leg.' + s
        K.beam((1.1 * sx, 1.0, 4.9), (1.6 * sx, .3, 3.3), .95, .95, 'D1', b)
        K.beam((1.6 * sx, .3, 3.4), (1.5 * sx, 1.1, 2.1), .6, .6, 'D3', b)
        for dx in (-.4, 0, .4):
            K.ligne([((1.5 + dx * .5) * sx, 1.0, 2.1), ((1.5 + dx) * sx, .2, 1.8), ((1.5 + dx * 1.2) * sx, -.2, 1.2)], [.3, .2], .3, 'CO', b)
    # queue et dard de foudre
    b = 'tail'
    pts = [(0, 3.0, 5.4), (0, 4.6, 5.1), (.3, 6.1, 5.0), (.2, 7.5, 5.3), (-.2, 8.8, 5.9)]
    for k, (p, q) in enumerate(zip(pts, pts[1:])):
        t = 1.35 - .27 * k
        K.beam(p, q, t, t, ('D1', 'D3')[k % 2], b)
        K.beam((p[0], p[1] + .5, p[2] + t * .4), (p[0], p[1] + 1.0, p[2] + t * .4 + .8), .2, .34, 'D4', b)
    eclair(K, [(-.2, 8.8, 5.9), (-.6, 9.7, 6.7), (-.1, 10.0, 6.5), (-.4, 11.3, 7.6)], .5, b)
    for sx, _ in K.sides():
        K.beam((-.2, 8.6, 5.9), (-.2 + 1.1 * sx, 9.5, 6.3), .22, .5, 'CO', b)


WYVERNE = dict(
    NAME='WyverneOrage', TITRE="Wyverne d'orage",
    PALETTE=dict(D1='3b4a78', D2='5468a2', D3='2c375c', D4='1c2340', V1='93a5cc', M1='5c4a9e', M2='4b3c88', CO='d5d9e6', TE='f1f4fb', EY='0b0d18',
                 GF=FOUDRE, GB=BLANC),
    GLOW={'GF', 'GB'}, NOSTUD=('GF', 'GB', 'EY', 'TE', 'CO', 'M1', 'M2', 'D4'), build=wyverne,
    BONES=[('root', (0, 0, 0), None), ('body', (0, 0, 5.4), 'root'), ('neck', (0, -2.4, 5.8), 'body'), ('head', (0, -4.4, 7.9), 'neck'),
           ('jaw', (0, -4.8, 7.5), 'head'), ('tail', (0, 3.0, 5.4), 'body')]
    + [x for sx, s in ((1, 'L'), (-1, 'R')) for x in (('wing.' + s, (1.2 * sx, -1.2, 6.4), 'body'), ('leg.' + s, (1.1 * sx, 1.0, 4.9), 'body'))],
    POSES=dict(repos={'root_loc': (0, 0, 1.0), 'body': (-14, 0, 0), 'neck': (6, 0, 0), 'head': (10, 0, 0), 'jaw': (6, 0, 0), 'tail': (6, 0, 4)},
               attaque={'root_loc': (0, 0, 1.6), 'body': (-34, 0, 0), 'neck': (18, 0, 0), 'head': (20, 0, 0), 'jaw': (30, 0, 0), 'tail': (22, 0, 10),
                        'wing.L': (0, -24, 0), 'wing.R': (0, 24, 0), 'leg.L': (-40, 0, 0), 'leg.R': (-40, 0, 0)}))


# ================================================================ BOSS : le Roi des Tempêtes (~30 studs)

def roi(K):
    # bas du corps : tornade (anneaux de nuages de plus en plus larges), débris et éclairs
    for i in range(9):
        z = .7 + i * 1.15
        r = 1.0 + i * .46
        dx, dy = .5 * math.sin(i * 1.1), .5 * math.cos(i * 1.3)
        b = 'tornade1' if i % 2 else 'tornade2'
        K.box((dx, dy, z), (r * 1.25, r * 1.25, 1.2), 'N3', b, rot('Z', 31 * i))
        n = 5 + i // 2
        for k in range(n):
            R = rot('Z', 360 * k / n + 23 * i) @ rot('Y', 10)
            c = Vector((dx, dy, z + .25 * math.sin(k * 2.1))) + R @ Vector((r, 0, 0))
            K.box(c, (.95 + .08 * i, 2 * math.pi * r / n * .84, .95), ('N1', 'N2', 'N3', 'N1', 'N4')[(k + i) % 5], b, R)
    for a, r0, z0 in ((20, 3.2, 1.2), (150, 3.7, 2.2), (265, 3.4, 1.6)):
        pt = lambda da, r, z: tuple(rot('Z', a + da) @ Vector((r, 0, 0)) + Vector((0, 0, z)))
        eclair(K, [pt(0, r0 - 1.4, z0), pt(14, r0, z0 + 2.1), pt(2, r0 + .4, z0 + 2.9), pt(20, r0 + 1.6, z0 + 5.4)], .5, 'tornade1')
    for k in range(7):
        R = rot('Z', 51 * k + 12)
        c = R @ Vector((4.6 + .5 * (k % 3), 0, 2.0 + 1.05 * k))
        t = .8 + .25 * (k % 3)
        K.box(c, (t, t * .8, t * 1.1), 'A3' if k % 2 else 'A1', 'tornade2', R @ rot('X', 40 * k))
    # ceinture, tassettes, tabard royal
    K.span(-2.9, 2.8, -4.8, 4.8, 10.2, 12.0, 'A3', 'hips')
    K.span(-3.1, 3.0, -5.0, 5.0, 11.0, 11.5, 'OR', 'hips')
    K.span(-3.5, -3.0, -1.6, 1.6, 10.0, 12.3, 'OR', 'hips')
    K.disque((0, -3.6, 11.15), .95, .4, 'Y', 'GV', 'hips')
    for sx, _ in K.sides():
        for k in range(3):
            K.box(((5.0 + .25 * k) * sx, 0, 10.2 - k * 1.0), (.5, 4.6 - k * .5, 1.3), ('A1', 'A2', 'A3')[k], 'hips', rot('Y', -12 * sx))
        for k in range(2):
            K.box((3.0 * sx, -3.2 - .15 * k, 9.9 - k * 1.1), (2.4 - .3 * k, .45, 1.4), ('A1', 'A2')[k], 'hips', rot('X', -10))
    for x, z in ((-1.35, 6.6), (-.45, 5.4), (.45, 6.0), (1.35, 5.0)):
        K.span(-3.75, -3.5, x - .46, x + .46, z, 10.4, 'T1' if x < 0 else 'T2', 'hips')
    # torse : plastron royal fendu, cœur de tempête
    K.span(-2.3, 2.2, -3.8, 3.8, 11.8, 15.0, 'A4', 'torso')
    for z in (12.1, 13.1, 14.1):
        K.span(-2.6, 2.4, -4.0, 4.0, z, z + .75, 'A3', 'torso')
    K.span(-3.0, 2.7, -5.4, 5.4, 14.8, 20.6, 'A1', 'torso')
    K.sym(-3.6, -3.0, 1.6, 5.0, 15.4, 20.0, 'A2', 'torso')
    K.sym(-3.75, -3.4, 1.5, 1.95, 15.2, 20.2, 'OR', 'torso')
    K.sym(-3.7, -3.0, 1.6, 5.1, 15.2, 15.6, 'OR', 'torso')
    K.span(-3.2, -2.9, -1.6, 1.6, 15.2, 20.0, 'A4', 'torso')
    K.disque((0, -3.4, 17.8), 1.35, .5, 'Y', 'GF', 'torso')
    K.orbe((0, -3.7, 17.8), 1.1, 'GB', 'torso')
    eclair(K, [(0, -3.6, 17.0), (.7, -3.75, 16.1), (-.3, -3.75, 15.6), (.5, -3.7, 14.4), (-.2, -3.4, 13.6), (.4, -3.1, 12.5)], .5, 'torso')
    eclair(K, [(.6, -3.8, 18.6), (2.2, -3.9, 19.0), (2.5, -3.9, 18.5), (4.4, -3.8, 19.4)], .32, 'torso', coeur=False)
    eclair(K, [(-.6, -3.8, 18.4), (-2.1, -3.9, 17.6), (-2.6, -3.9, 18.0), (-4.5, -3.8, 16.6)], .32, 'torso', coeur=False)
    K.span(-2.8, 2.6, -3.3, 3.3, 20.4, 21.6, 'OR', 'torso')
    K.span(-2.2, 2.2, -2.7, 2.7, 21.4, 22.2, 'A3', 'torso')
    cape(K, 'cape', 3.1, 2.6, 21.0, 4.4, 8.2, 11, ('T1', 'T2', 'T1'), recul=5.0)
    K.sym(2.4, 3.6, 2.4, 4.8, 20.2, 21.6, 'OR', 'torso')
    # tête : heaume royal, regard de foudre, barbe de nuages, couronne d'éclairs
    b = 'head'
    K.span(-2.3, 1.9, -2.0, 2.0, 22.0, 25.6, 'A1', b)
    K.span(-2.6, -2.2, -1.75, 1.75, 23.2, 25.4, 'A2', b)
    K.span(-2.75, -2.5, -1.55, 1.55, 23.7, 24.5, 'EY', b)
    for sx, _ in K.sides():
        K.box((.85 * sx, -2.82, 24.1), (1.05, .18, .4), 'GF', b, rot('Y', -16 * sx))
        K.box((.95 * sx, -2.95, 24.65), (1.5, .4, .36), 'OR', b, rot('Y', -18 * sx))
        K.span(-2.7, .8, 1.95 * sx, 2.35 * sx, 22.2, 24.8, 'A3', b)
    K.span(-3.05, -2.5, -.28, .28, 23.2, 25.2, 'OR', b)
    for x, z, t, k in ((0, 22.7, 1.5, 'B1'), (-1.1, 22.8, 1.3, 'B2'), (1.1, 22.8, 1.3, 'B2'), (-.6, 21.8, 1.35, 'B1'), (.6, 21.8, 1.35, 'B2'),
                       (0, 21.0, 1.35, 'B1'), (-.45, 20.3, 1.0, 'B2'), (.4, 20.0, .95, 'B1'), (0, 19.3, .75, 'B2')):
        K.box((x, -3.15 - .12 * (23 - z), z), (t, .95, t * .85), k, b, rot('Y', 18 * x))
    K.span(-2.6, 2.2, -2.35, 2.35, 25.4, 26.3, 'OR', b)
    for x, y, h in ((0, -2.5, 4.0), (-1.4, -2.3, 2.9), (1.4, -2.3, 2.9), (-2.25, -.7, 3.3), (2.25, -.7, 3.3), (-2.2, 1.3, 2.5), (2.2, 1.3, 2.5), (0, 2.0, 2.8)):
        K.beam((x, y, 26.0), (x * 1.1, y * 1.08, 26.2 + h * .42), .85, .45, 'OR', b)
        k = .28 if x >= 0 else -.28
        eclair(K, [(x * 1.1, y * 1.08, 26.0 + h * .4), (x * 1.15 + k, y * 1.1, 26.2 + h * .65), (x * 1.18 - k, y * 1.12, 26.2 + h * .72), (x * 1.3, y * 1.2, 26.2 + h)], .42, b)
    K.box((0, -2.75, 25.85), (.85, .3, .85), 'GV', b, rot('Y', 45))
    # épaules : acier, nuages et pointes
    for sx, s in K.sides():
        P = cote(K, sx)
        b = 'arm.' + s
        for k, (x1, z0, z1, c) in enumerate(((10.2, 18.6, 21.2, 'A2'), (10.6, 17.3, 18.6, 'A1'), (10.2, 16.1, 17.3, 'A3'))):
            P(-3.1 + .25 * k, 3.1 - .25 * k, 5.2 + .2 * k, x1, z0, z1, c, b)
            P(-3.2 + .25 * k, 3.2 - .25 * k, 5.2 + .2 * k, x1 + .1, z0, z0 + .28, 'OR', b)
        K.box((7.8 * sx, -3.3, 19.9), (1.5, .4, 1.5), 'OR', b, rot('Y', 45))
        K.box((7.8 * sx, -3.5, 19.9), (.9, .4, .9), 'GV', b, rot('Y', 45))
        for x, y, z, t, k in ((6.6, .6, 21.6, 2.2, 'N1'), (8.6, .9, 21.8, 2.4, 'N2'), (10.0, 0, 21.2, 1.8, 'N3'), (7.6, -1.5, 21.5, 1.6, 'N4'), (9.2, -1.2, 21.7, 1.5, 'N1'), (7.6, 1.6, 22.5, 1.7, 'N3')):
            K.box((x * sx, y, z), (t, t, t * .8), k, b, rot('Z', 28 * x))
        for x, dx, h in ((7.0, .4, 3.2), (8.9, 1.3, 4.2), (10.2, 2.3, 3.0)):
            K.beam((x * sx, .2, 21.4), ((x + dx * .6) * sx, .4, 21.6 + h * .6), .9, .9, 'A3', b)
            K.beam(((x + dx * .55) * sx, .4, 21.5 + h * .55), ((x + dx) * sx, .5, 21.8 + h), .5, .5, 'OR', b)
        P(-1.8, 1.8, 6.3, 9.4, 13.4, 16.4, 'A4', b)
        eclair(K, [(7.6 * sx, -1.9, 16.0), (8.2 * sx, -1.95, 15.2), (7.6 * sx, -1.95, 14.8), (8.0 * sx, -1.9, 13.8)], .28, b, coeur=False)
        b = 'fore.' + s
        P(-2.1, 2.1, 5.9, 9.8, 8.8, 13.6, 'A1', b)
        P(-2.35, 2.35, 5.65, 10.05, 12.4, 13.4, 'A2', b)
        P(-2.35, 2.35, 5.65, 10.05, 8.9, 9.6, 'OR', b)
        P(-2.3, -2.1, 7.4, 8.3, 9.8, 12.2, 'GF', b)
        for k in range(3):
            K.beam((9.8 * sx, 0, 9.9 + k), ((11.0 + .2 * k) * sx, .5, 10.8 + k), .55, .8, 'A3', b)
        P(-2.0, 1.8, 6.2, 9.5, 6.6, 8.9, 'A3', b)
        for x0 in (6.3, 7.1, 7.9, 8.7):
            P(-2.55, -1.9, x0, x0 + .68, 6.6, 8.0, 'A2', b)
    # vouge de foudre (main droite)
    b, x, y = 'arme', -7.85, -2.3
    K.beam((x, y, -1.2 + 2.2), (x, y, 22.6), .8, .8, 'A4', b)
    for z in (1.6, 4.4, 9.8, 13.6, 17.6, 21.4):
        K.box((x, y, z), (1.25, 1.25, .6), 'OR', b)
    K.box((x, y, 22.9), (1.5, 2.6, 1.2), 'A2', b)
    K.disque((x, y, 24.0), 1.25, .9, 'X', 'OR', b)
    K.disque((x, y, 24.0), .85, 1.2, 'X', 'GV', b)
    K.ligne([(x, y - .4, 24.6), (x, y - 1.6, 26.8), (x, y - 1.7, 29.6), (x, y - .2, 32.6)], [.5, .5, .4], 1.9, 'A2', b)
    K.ligne([(x, y - 1.5, 24.5), (x, y - 2.75, 26.8), (x, y - 2.75, 29.8), (x, y - .6, 33.6)], .34, .45, 'GF', b)
    eclair(K, [(x, y + .4, 24.8), (x, y + 1.5, 26.2), (x, y + .9, 26.9), (x, y + 2.2, 29.0)], .7, b)
    K.beam((x, y + .8, 23.2), (x, y + 2.8, 22.2), .4, .9, 'A2', b)
    # sphère d'orage au-dessus de la main gauche
    b = 'orage'
    c = (7.9, -4.6, 9.4)
    K.orbe(c, 1.7, 'GF', b)
    K.orbe(c, 1.35, 'GB', b)
    K.anneau(c, 2.2, .3, .3, 'Z', 'GV', b, 10)
    K.anneau(c, 2.2, .3, .3, 'X', 'A2', b, 10)
    for a in (30, 150, 270):
        p = lambda r, da, h: tuple(Vector(c) + rot('Y', a + da) @ Vector((0, h, r)))
        eclair(K, [p(1.2, 0, 0), p(2.0, 14, -.3), p(2.4, 2, -.3), p(3.6, 14, -.5)], .34, b)
    # épées brisées en orbite derrière le roi
    b = 'epees'
    for k in range(7):
        R = rot('Y', -72 + 24 * k)
        o = Vector((0, 5.4, 20.5))
        q = lambda r: o + R @ Vector((0, 0, r))
        K.beam(q(8.6), q(9.8), .42, .42, 'A4', b)
        K.box(q(9.9), (2.0, .6, .4), 'OR', b, R)
        K.beam(q(10.0), q(13.2 + .7 * (k % 2)), 1.0, .3, 'A2', b)
        K.beam(q(10.2), q(12.8), .3, .56, 'GV' if k % 2 else 'GF', b)
        K.box(q(13.4 + .7 * (k % 2)), (.7, .3, .9), 'A2', b, R @ rot('Y', 35))
        K.box(q(8.4), (.6, .6, .6), 'GV' if k % 2 else 'GF', b, R @ rot('Y', 45))


ROI = dict(
    NAME='RoiTempetes', TITRE='BOSS : le Roi des Tempêtes',
    PALETTE=dict(ACIER, **NUAGE, OR='dba94a', T1='2d2470', T2='45308f', B1='c9d3ea', B2='a4b1cf', EY='090b16', GF=FOUDRE, GB=BLANC, GV=NEANT),
    GLOW={'GF', 'GB', 'GV'}, METAL=('A1', 'A2', 'A3', 'OR'), NOSTUD=('GF', 'GB', 'GV', 'EY', 'T1', 'T2', 'OR', 'A4', 'N1', 'N2', 'N3', 'N4', 'B1', 'B2'), build=roi,
    BONES=[x for x in squelette(10.8, 12.0, 22.0, (6.8, 19.0), (7.9, 13.4), 2.0) if not x[0].startswith('leg')]
    + [('tornade1', (0, 0, 5.0), 'root'), ('tornade2', (0, 0, 5.0), 'root'), ('cape', (0, 3.0, 21.0), 'torso'),
       ('epees', (0, 5.4, 20.5), 'torso'), ('orage', (7.9, -4.6, 9.4), 'fore.L'), ('arme', (-7.85, -2.3, 7.7), 'fore.R')],
    POSES=dict(repos={'arm.R': (0, 7, 0), 'arme': (0, -7, 0), 'arm.L': (-18, -8, 0), 'fore.L': (-48, 0, 0), 'cape': (4, 0, 0)},
               attaque={'torso': (6, 0, 16), 'head': (0, 0, -14), 'arm.R': (-35, 36, 0), 'fore.R': (-25, 0, 0), 'arme': (39, -66, 0), 'arm.L': (-95, -34, 0), 'fore.L': (-35, 0, 0),
                        'cape': (20, 0, 0), 'epees': (0, 12, 0), 'tornade1': (0, 0, 30), 'tornade2': (0, 0, -20), 'root_loc': (0, 0, .4)}))


THEME = dict(mobs=[CHEVALIER, SPECTRE, GOLEM, WYVERNE], boss=ROI, fond='39404e', sol='4b5363', cle='f1f4ff', contre='b9ccff')
