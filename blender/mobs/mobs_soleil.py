# Mobs du niveau 9 « Tombeau du Soleil » (grottes coop) : momie royale, scarabée solaire, gardien chacal,
# esprit solaire et le boss, le Pharaon du Soleil. Thème : or et lapis, feu du soleil (magmaïte), lueur de lune (lunarite).
# Unités = studs, Z haut, devant = -Y, gauche = +X. Aperçus : apercu_mobs.py. Pas encore exportés vers le jeu.
import math

from mathutils import Matrix, Vector

OR, ORF, LAPIS, LAPISF = 'f5c24a', 'bd852b', '2a58b8', '1b3878'
SOLEIL, BRAISE, LUNE = 'ffb02e', 'ff6a1e', '8fd0ff'


def rot(axe, deg):
    return Matrix.Rotation(math.radians(deg), 3, axe)


def squelette(hanche, torse, tete, epaule, coude, jambe):
    """Os d'un humanoïde ; epaule = (x, z), coude = (x, z), jambe = x."""
    b = [('root', (0, 0, 0), None), ('hips', (0, 0, hanche), 'root'), ('torso', (0, 0, torse), 'hips'), ('head', (0, 0, tete), 'torso')]
    for sx, s in ((1, 'L'), (-1, 'R')):
        b += [('arm.' + s, (epaule[0] * sx, 0, epaule[1]), 'torso'), ('fore.' + s, (coude[0] * sx, 0, coude[1]), 'arm.' + s),
              ('leg.' + s, (jambe * sx, 0, hanche), 'root')]
    return b


def cote(K, sx):
    return lambda y0, y1, x0, x1, z0, z1, k, bb: K.span(y0, y1, x0 * sx, x1 * sx, z0, z1, k, bb)


# ================================================================ Momie royale (~8 studs)

def momie(K):
    for sx, s in K.sides():
        P = cote(K, sx)
        b = 'leg.' + s
        P(-.85, .5, .15, 1.1, 0, .45, 'B3', b)
        P(-.42, .42, .22, 1.02, .45, 1.9, 'B1', b)
        P(-.5, .5, .12, 1.12, 1.85, 3.5, 'B1', b)
        for z in (.95, 1.45):
            P(-.47, .47, .17, 1.07, z, z + .17, 'B2', b)
        for z in (2.2, 2.7, 3.1):
            P(-.55, .55, .07, 1.17, z, z + .17, 'B2', b)
        P(-.52, .52, .12, 1.12, .45, .72, 'OR', b)
        P(-.62, -.5, .3, .95, 1.75, 2.15, 'OR', b)                       # genouillère
        b = 'arm.' + s
        P(-.75, .75, 1.35, 2.55, 5.65, 6.5, 'OR', b)                     # épaulière à trois plumes d'or
        P(-.8, .8, 1.5, 2.7, 5.35, 5.65, 'LA', b)
        P(-.7, .7, 1.6, 2.65, 5.1, 5.35, 'OF', b)
        K.beam((1.9 * sx, 0, 6.4), (2.5 * sx, .1, 7.3), .3, .6, 'OR', b)
        P(-.42, .42, 1.5, 2.3, 4.5, 5.6, 'B1', b)
        P(-.47, .47, 1.45, 2.35, 4.75, 4.92, 'B2', b)
        b = 'fore.' + s
        P(-.42, .42, 1.48, 2.32, 3.1, 4.6, 'B1', b)
        for z in (3.95, 4.3):
            P(-.47, .47, 1.43, 2.37, z, z + .16, 'B2', b)
        P(-.52, .52, 1.4, 2.42, 3.15, 3.7, 'OR', b)
        P(-.55, .55, 1.37, 2.45, 3.35, 3.5, 'LA', b)
        P(-.42, .42, 1.55, 2.25, 2.55, 3.15, 'B3', b)
    # bandes défaites qui pendent
    K.ligne([(2.2, .4, 4.2), (2.5, .9, 3.2), (2.3, 1.1, 2.0)], .3, .06, 'B2', 'fore.L')
    K.ligne([(.8, .5, 2.9), (1.2, 1.0, 2.0), (1.1, 1.3, 1.0)], .28, .06, 'B2', 'leg.L')
    # bassin, pagne
    K.span(-.75, .7, -1.3, 1.3, 3.25, 3.85, 'OR', 'hips')
    K.span(-.95, -.75, -.5, .5, 3.2, 3.95, 'OF', 'hips')
    K.box((0, -.98, 3.58), (.42, .1, .42), 'GL', 'hips', rot('Y', 45))
    K.span(-.9, -.76, -.48, .48, 1.5, 3.25, 'LA', 'hips')
    K.sym(-.93, -.74, .38, .52, 1.45, 3.25, 'OR', 'hips')
    K.span(-.95, -.72, -.52, .52, 1.35, 1.58, 'OR', 'hips')
    K.span(.68, .82, -1.0, 1.0, 1.7, 3.3, 'LF', 'hips')
    K.sym(-.6, .6, 1.2, 1.34, 2.2, 3.3, 'LF', 'hips')
    # torse bandé, failles brûlantes
    K.span(-.6, .6, -1.1, 1.1, 3.8, 4.9, 'B1', 'torso')
    K.span(-.75, .72, -1.45, 1.45, 4.8, 6.35, 'B1', 'torso')
    for z, a in ((4.15, 8), (4.55, -10), (5.1, 16)):
        K.box((0, -.02, z), (2.4 if z < 4.8 else 3.0, 1.32 if z < 4.8 else 1.62, .17), 'B2', 'torso', rot('Y', a))
    K.span(-.66, -.6, .25, .8, 4.28, 4.48, 'GL', 'torso')
    K.span(-.66, -.6, -.7, -.2, 3.95, 4.08, 'GL', 'torso')
    for y, dx, z0, z1, k in ((-1.0, 1.6, 6.05, 6.42, 'OR'), (-.97, 1.4, 5.8, 6.05, 'LA'), (-.94, 1.15, 5.58, 5.8, 'OR'), (-.91, .85, 5.38, 5.58, 'TU')):
        K.span(y, .85 if z1 > 6.3 else -.7, -dx, dx, z0, z1, k, 'torso')
    K.disque((0, -1.05, 5.75), .34, .14, 'Y', 'GL', 'torso')
    # tête : bandes, yeux de braise, coiffe royale rayée, cobra
    K.span(-.65, .6, -.65, .65, 6.35, 7.6, 'B1', 'head')
    K.box((0, -.02, 6.68), (1.4, 1.36, .15), 'B2', 'head', rot('Y', 7))
    K.box((0, -.02, 7.28), (1.4, 1.36, .15), 'B2', 'head', rot('Y', -9))
    K.sym(-.7, -.6, .1, .55, 6.85, 7.18, 'EY', 'head')
    K.sym(-.75, -.68, .18, .47, 6.94, 7.1, 'GL', 'head')
    K.span(-.7, -.6, -.28, .28, 6.48, 6.58, 'EY', 'head')
    K.span(-.8, .85, -.9, .9, 7.45, 7.95, 'OR', 'head')
    K.span(-.6, .75, -.75, .75, 7.95, 8.2, 'OR', 'head')
    K.span(-.85, -.75, -.92, .92, 7.4, 7.6, 'LA', 'head')
    for i in range(6):
        z = 7.2 - i * .28
        K.sym(-.5, .8, .65, 1.0 + i * .05, z, z + .28, 'LA' if i % 2 else 'OR', 'head')
        K.span(.6, .95, -.8, .8, z, z + .28, 'OR' if i % 2 else 'LA', 'head')
    for i in range(4):
        z = 5.95 - i * .25
        K.sym(-1.12, -.85, .62, 1.02, z, z + .25, 'LA' if i % 2 else 'OR', 'head')
    K.sym(-1.0, -.5, .68, 1.02, 6.1, 6.6, 'OR', 'head')
    K.ligne([(0, -.85, 7.6), (0, -1.15, 8.0), (0, -.95, 8.5)], [.22, .34], .18, 'OR', 'head')
    K.sym(-1.12, -1.0, .04, .12, 8.25, 8.36, 'GL', 'head')
    # khopesh et bouclier solaire
    b, x = 'fore.R', -1.9
    K.beam((x, .7, 2.85), (x, -1.4, 2.85), .24, .24, 'OF', b)
    K.span(.6, .95, x - .22, x + .22, 2.65, 3.05, 'OR', b)
    K.span(-1.5, -1.25, x - .25, x + .25, 2.5, 3.2, 'OR', b)
    K.ligne([(x, -1.4, 2.85), (x, -2.4, 2.8), (x, -3.2, 3.3), (x, -3.6, 4.2), (x, -3.45, 5.1), (x, -3.0, 5.7)], .16, .55, 'AC', b)
    K.ligne([(x, -2.5, 2.52), (x, -3.45, 3.12), (x, -3.92, 4.2), (x, -3.75, 5.2)], .1, .14, 'GL', b)
    b = 'fore.L'
    K.disque((2.6, -.1, 3.5), 1.6, .22, 'X', 'OF', b)
    K.disque((2.7, -.1, 3.5), 1.25, .2, 'X', 'LA', b)
    K.disque((2.8, -.1, 3.5), .5, .25, 'X', 'GL', b)
    for k in range(8):
        R = rot('X', 45 * k)
        c = R @ Vector((0, 0, .9))
        K.box((2.82, -.1 + c.y, 3.5 + c.z), (.16, .16, .5), 'OR', b, R)


MOMIE = dict(
    NAME='MomieRoyale', TITRE='Momie royale',
    PALETTE=dict(B1='cdb88e', B2='a98f64', B3='7d6745', OR=OR, OF=ORF, LA=LAPIS, LF=LAPISF, TU='2fa6a0', AC='c9ced6', EY='1a120c', GL=BRAISE),
    GLOW={'GL'}, METAL=('OR', 'OF', 'AC'), NOSTUD=('EY', 'GL', 'AC', 'OF', 'TU'), build=momie,
    BONES=squelette(3.5, 3.8, 6.4, (1.75, 6.0), (1.9, 4.6), .6),
    POSES=dict(repos={'arm.R': (-12, 6, 0), 'fore.R': (-18, 0, 0), 'arm.L': (-8, -8, 0), 'fore.L': (-25, 0, 0), 'leg.L': (-8, 0, 0), 'leg.R': (8, 0, 0)},
               attaque={'torso': (10, 0, 20), 'head': (-6, 0, -16), 'arm.R': (-145, -32, 0), 'fore.R': (-15, 0, 0), 'arm.L': (-45, -18, 0),
                        'fore.L': (-40, 0, 0), 'leg.L': (-30, 0, 0), 'leg.R': (24, 0, 0)}))


# ================================================================ Scarabée solaire (~6 studs de haut, 9 de long)

def scarabee(K):
    b = 'body'
    K.span(-2.0, 3.2, -2.3, 2.3, 1.3, 2.2, 'N1', b)
    # élytres en gradins, bordés d'or, suture brûlante
    for y0, y1, x, z0, z1, k in ((-2.0, 3.4, 2.6, 2.2, 2.9, 'LA'), (-1.8, 3.1, 2.3, 2.9, 3.5, 'LA'), (-1.5, 2.6, 1.8, 3.5, 4.0, 'L2'), (-1.0, 1.9, 1.15, 4.0, 4.35, 'L2')):
        K.sym(y0, y1, .1, x, z0, z1, k, b)
        K.span(y0 + .1, y1 - .1, -.1, .1, z0, z1 + .03, 'GL', b)
    K.sym(-2.1, 3.5, 2.5, 2.75, 2.1, 2.4, 'OR', b)
    K.span(3.3, 3.55, -2.7, 2.7, 2.1, 2.4, 'OR', b)
    for sx, _ in K.sides():
        K.ligne([(.5 * sx, -1.2, 4.2), (1.5 * sx, .2, 4.05), (1.6 * sx, 1.6, 4.05)], .16, .22, 'OR', b)
        K.ligne([(2.2 * sx, -1.4, 3.5), (2.36 * sx, .8, 3.55), (1.9 * sx, 2.6, 3.5)], .16, .2, 'OR', b)
        K.box((2.0 * sx, .4, 3.56), (.45, .45, .12), 'LU', b, rot('Z', 45))
    # corselet d'or, disque de lune
    K.span(-3.2, -1.9, -2.2, 2.2, 1.5, 3.0, 'OR', b)
    K.span(-3.0, -2.0, -1.7, 1.7, 3.0, 3.5, 'OR', b)
    K.sym(-3.3, -1.9, 1.5, 2.3, 2.1, 2.5, 'LA', b)
    K.disque((0, -2.5, 3.56), .65, .14, 'Z', 'LA', b)
    K.disque((0, -2.5, 3.62), .42, .14, 'Z', 'LU', b)
    for x in (-1.4, -.5, .5, 1.4):
        K.beam((x, -2.4, 3.4), (x * 1.15, -2.0, 4.1), .26, .26, 'OF', b)
    # tête, yeux, mandibules, cornes qui portent un soleil
    b = 'head'
    K.span(-4.5, -3.1, -1.3, 1.3, 1.4, 2.6, 'N1', b)
    K.span(-4.9, -4.4, -1.6, 1.6, 1.5, 2.0, 'OR', b)
    for x in (-1.2, -.4, .4, 1.2):
        K.span(-5.2, -4.8, x - .25, x + .25, 1.55, 1.9, 'OF', b)
    K.sym(-4.6, -3.7, .9, 1.45, 2.1, 2.65, 'GL', b)
    for sx, _ in K.sides():
        K.ligne([(.9 * sx, -4.6, 1.5), (1.4 * sx, -5.6, 1.3), (.6 * sx, -6.5, 1.3)], [.4, .28], .3, 'OF', b)
        K.ligne([(.8 * sx, -3.8, 2.5), (1.7 * sx, -4.5, 3.6), (1.75 * sx, -4.8, 4.8), (1.0 * sx, -4.9, 5.9)], [.5, .42, .3], .42, 'OR', b)
    K.orbe((0, -4.75, 4.5), 1.25, 'GS', b)
    K.anneau((0, -4.75, 4.5), 1.25, .16, .16, 'Y', 'OR', b, 12)
    # pattes
    for sx, s in K.sides():
        for i, (y, y1, y2) in enumerate(((-1.8, -3.0, -3.8), (.4, .3, .4), (2.4, 3.4, 4.3))):
            b = f'leg{i}.{s}'
            K.beam((2.1 * sx, y, 1.8), (3.7 * sx, y1, 3.1), .5, .5, 'N2', b)
            K.beam((3.7 * sx, y1, 3.1), (4.6 * sx, y2, .9), .4, .4, 'N1', b)
            K.beam((4.6 * sx, y2, 1.0), (5.1 * sx, y2 * 1.08, 0.05), .22, .22, 'OF', b)
            K.box((3.7 * sx, y1, 3.1), (.7, .7, .7), 'OR', b, rot('Y', 45))
            for t in (.3, .65):
                q = (3.7 + .9 * t, y1 + (y2 - y1) * t, 3.1 - 2.2 * t)
                K.beam((q[0] * sx, q[1], q[2]), ((q[0] + .55) * sx, q[1], q[2] + .2), .16, .16, 'OF', b)


SCARABEE = dict(
    NAME='ScarabeeSolaire', TITRE='Scarabée solaire',
    PALETTE=dict(N1='23263a', N2='343953', LA=LAPIS, L2='3f74da', OR=OR, OF=ORF, GL=BRAISE, GS=SOLEIL, LU=LUNE),
    GLOW={'GL', 'GS', 'LU'}, METAL=('OR', 'OF'), NOSTUD=('GL', 'GS', 'LU', 'OF'), build=scarabee,
    BONES=[('root', (0, 0, 0), None), ('body', (0, 0, 2.2), 'root'), ('head', (0, -3.1, 2.1), 'body')]
    + [(f'leg{i}.{s}', (2.1 * sx, y, 1.8), 'root') for sx, s in ((1, 'L'), (-1, 'R')) for i, y in enumerate((-1.8, .4, 2.4))],
    POSES=dict(repos={'head': (4, 0, 6), 'leg0.L': (0, 0, 6), 'leg1.R': (0, 0, 8)},
               attaque={'body': (-20, 0, 0), 'root_loc': (0, 0, .5), 'head': (-14, 0, 0), 'leg0.L': (-25, -35, 0), 'leg0.R': (-25, 35, 0)}))


# ================================================================ Gardien chacal, colosse à la hache de lune (~14 studs)

def chacal(K):
    for sx, s in K.sides():
        P = cote(K, sx)
        b = 'leg.' + s
        P(-1.9, 1.0, .4, 2.5, 0, .9, 'N2', b)
        for x0 in (.5, 1.2, 1.9):
            P(-2.35, -1.9, x0, x0 + .5, 0, .55, 'OR', b)
        P(-.9, .9, .6, 2.3, .9, 2.9, 'N1', b)
        P(-1.0, 1.0, .5, 2.4, 1.0, 1.4, 'OR', b)
        P(-1.2, -.85, .75, 2.15, 1.5, 3.4, 'OR', b)                      # jambière
        P(-1.28, -1.18, 1.3, 1.6, 1.8, 3.0, 'LU', b)
        P(-1.1, 1.1, .4, 2.5, 2.9, 5.6, 'N1', b)
        P(-1.2, 1.2, .3, 2.6, 4.2, 4.5, 'OF', b)
        b = 'arm.' + s
        for k, (x1, z0, z1, c) in enumerate(((4.9, 9.8, 11.1, 'OR'), (5.15, 9.1, 9.8, 'LA'), (5.0, 8.5, 9.1, 'OF'))):
            P(-1.6 + k * .12, 1.6 - k * .12, 2.6 + k * .15, x1, z0, z1, c, b)
        P(-1.2, 1.2, 2.9, 4.5, 11.1, 11.5, 'OR', b)
        P(-1.72, -1.58, 3.4, 4.2, 10.0, 10.8, 'LU', b)
        K.beam((4.4 * sx, 0, 11.2), (5.6 * sx, .2, 12.9), .6, .8, 'OR', b)
        K.beam((3.5 * sx, 0, 11.4), (4.1 * sx, .2, 12.8), .45, .6, 'OF', b)
        P(-.95, .95, 3.0, 4.7, 6.9, 9.0, 'N1', b)
        b = 'fore.' + s
        P(-1.1, 1.1, 2.85, 4.85, 4.2, 7.0, 'N1', b)
        P(-1.25, 1.25, 2.7, 5.0, 4.5, 5.0, 'OR', b)
        P(-1.25, 1.25, 2.7, 5.0, 5.9, 6.5, 'OR', b)
        P(-1.2, 1.2, 2.75, 4.95, 5.0, 5.9, 'LA', b)
        P(-1.28, -1.18, 3.5, 4.2, 5.2, 5.7, 'LU', b)
        P(-1.1, 1.0, 2.95, 4.75, 3.0, 4.2, 'N2', b)
        for x0 in (3.0, 3.45, 3.9, 4.35):
            P(-1.35, -1.05, x0, x0 + .36, 3.0, 3.6, 'N1', b)
    # bassin : large ceinture, pagne d'or plissé
    K.span(-1.4, 1.3, -2.6, 2.6, 5.2, 6.3, 'OR', 'hips')
    K.span(-1.6, -1.4, -.9, .9, 5.1, 6.4, 'OF', 'hips')
    K.disque((0, -1.68, 5.75), .5, .2, 'Y', 'LU', 'hips')
    for i in range(5):
        x = -1.25 + i * .5
        K.span(-1.6 - .05 * (i % 2), -1.35, x, x + .5, 2.2 + abs(i - 2) * .25, 5.2, 'LA' if i % 2 else 'OR', 'hips')
    K.sym(-1.2, 1.2, 2.5, 2.8, 3.4, 5.4, 'LF', 'hips')
    K.sym(-1.25, 1.25, 2.48, 2.85, 3.2, 3.5, 'OR', 'hips')
    K.span(1.25, 1.5, -2.2, 2.2, 2.6, 5.4, 'LF', 'hips')
    K.span(1.2, 1.55, -2.25, 2.25, 2.4, 2.75, 'OR', 'hips')
    # torse musclé, pectoral ailé
    K.span(-1.2, 1.2, -2.1, 2.1, 6.2, 8.2, 'N1', 'torso')
    for z in (6.5, 7.3):
        K.sym(-1.38, -1.2, .1, 1.0, z, z + .65, 'N2', 'torso')
    K.span(-1.5, 1.4, -2.9, 2.9, 8.1, 11.0, 'N1', 'torso')
    K.sym(-1.75, -1.5, .15, 2.4, 8.6, 10.0, 'N2', 'torso')
    for y, dx, z0, z1, k in ((-2.0, 3.0, 10.5, 11.2, 'OR'), (-1.95, 2.6, 10.05, 10.5, 'LA'), (-1.9, 2.1, 9.65, 10.05, 'OR'), (-1.85, 1.5, 9.3, 9.65, 'TU')):
        K.span(y, 1.6 if z1 > 11 else -1.4, -dx, dx, z0, z1, k, 'torso')
    K.disque((0, -2.1, 9.85), .7, .25, 'Y', 'OF', 'torso')
    K.disque((0, -2.2, 9.85), .5, .25, 'Y', 'GL', 'torso')
    for sx, _ in K.sides():
        for i in range(3):
            K.beam((.6 * sx, -2.0, 9.6 - i * .2), ((2.5 - i * .4) * sx, -1.9, 9.5 - i * .5), .3, .16, 'OR' if i != 1 else 'TU', 'torso')
    K.span(1.4, 1.7, -1.6, 1.6, 8.4, 10.6, 'OF', 'torso')
    K.disque((0, 1.78, 9.5), 1.0, .2, 'Y', 'LU', 'torso')
    # tête de chacal
    b = 'head'
    K.span(-.9, 1.0, -1.1, 1.1, 10.9, 11.5, 'N1', b)
    K.span(-1.4, 1.0, -1.15, 1.15, 11.3, 13.1, 'N1', b)
    K.span(-3.0, -1.3, -.62, .62, 11.65, 12.45, 'N1', b)
    K.span(-3.6, -2.9, -.5, .5, 11.75, 12.3, 'N2', b)
    K.span(-3.75, -3.5, -.3, .3, 12.05, 12.35, 'EY', b)
    K.span(-3.2, -1.3, -.5, .5, 11.35, 11.62, 'N2', b)
    for y in (-3.2, -2.75, -2.3):
        K.sym(y, y + .16, .42, .56, 11.45, 11.75, 'TE', b)
    K.sym(-1.5, -1.35, .35, 1.0, 12.3, 12.75, 'OR', b)
    K.sym(-1.58, -1.45, .45, .95, 12.4, 12.65, 'LU', b)
    K.sym(-1.5, -.4, 1.1, 1.22, 12.35, 12.6, 'OR', b)
    for sx, _ in K.sides():
        K.beam((.75 * sx, .1, 12.9), (1.15 * sx, .1, 14.9), 1.05, .6, 'N1', b)
        K.beam((1.15 * sx, .1, 14.8), (1.3 * sx, .1, 16.1), .6, .42, 'N1', b)
        K.beam((.8 * sx, -.24, 13.1), (1.15 * sx, -.24, 14.9), .5, .14, 'OR', b)
        K.box((1.18 * sx, .1, 14.95), (1.15, .7, .22), 'OR', b)
    for i in range(7):
        z = 12.8 - i * .42
        K.sym(-.5, 1.2, 1.15, 1.6 + i * .06, z, z + .42, 'LA' if i % 2 else 'OR', b)
        K.span(1.0, 1.5, -1.3, 1.3, z, z + .42, 'OR' if i % 2 else 'LA', b)
    K.span(-1.1, 1.4, -1.35, 1.35, 13.0, 13.4, 'OR', b)
    # hache de lune tenue à droite
    b, x = 'arme', -3.85
    K.beam((x, -1.0, -.1 + .3), (x, -1.0, 13.0), .42, .42, 'OF', b)
    for z in (.7, 2.6, 4.6, 8.2):
        K.box((x, -1.0, z), (.62, .62, .35), 'OR', b)
    K.box((x, -1.0, 13.4), (.6, .6, 1.1), 'OR', b, rot('Z', 45))
    K.box((x, -1.0, 11.2), (.75, 1.3, 2.0), 'OR', b)
    K.disque((x, -1.0, 11.2), .6, .95, 'X', 'LU', b)
    K.anneau((x, -1.6, 11.2), 2.4, 1.0, .3, 'X', 'AC', b, 9, 10, 170)
    K.anneau((x, -1.6, 11.2), 3.0, .26, .2, 'X', 'LU', b, 11, 4, 176)
    K.beam((x, -1.5, 11.2), (x, -3.4, 11.2), .34, .6, 'OF', b)
    K.ligne([(x, -.6, 11.2), (x, .9, 11.5), (x, 1.9, 12.3)], .3, .6, 'AC', b)


CHACAL = dict(
    NAME='GardienChacal', TITRE='Gardien chacal',
    PALETTE=dict(N1='2b2d3c', N2='3d4054', OR=OR, OF=ORF, LA=LAPIS, LF=LAPISF, TU='2fa6a0', AC='cfdcec', TE='efe6cc', EY='0c0c12', GL=SOLEIL, LU=LUNE),
    GLOW={'GL', 'LU'}, METAL=('OR', 'OF', 'AC'), NOSTUD=('GL', 'LU', 'AC', 'TE', 'EY', 'OF', 'TU'), build=chacal,
    BONES=squelette(5.6, 6.2, 11.0, (3.2, 10.0), (3.85, 7.0), 1.4) + [('arme', (-3.85, -1.0, 3.6), 'fore.R')],
    POSES=dict(repos={'arm.L': (-6, -8, 0), 'fore.L': (-22, 0, 0), 'arm.R': (0, 4, 0), 'arme': (0, -4, 0), 'leg.L': (-6, 0, 0), 'leg.R': (6, 0, 0), 'head': (0, 0, 8)},
               attaque={'torso': (6, 0, 28), 'head': (0, 0, -24), 'arm.R': (-35, 40, 0), 'fore.R': (-30, 0, 0), 'arme': (40, -72, 0), 'arm.L': (-50, -32, 0), 'fore.L': (-35, 0, 0),
                        'leg.L': (-28, 0, 0), 'leg.R': (22, 0, 0), 'root_loc': (0, 0, -.35)}))


# ================================================================ Esprit solaire, volant (~9 studs)

def esprit(K):
    # corps : volutes de sable qui s'affinent, bandes d'or, braises
    for i, (x, y, z, l, h) in enumerate(((.2, .5, .9, .4, .7), (-.15, .4, 1.5, .7, .7), (.15, .2, 2.15, 1.05, .75), (0, 0, 2.85, 1.45, .8), (0, 0, 3.6, 1.8, .85))):
        K.box((x, y, z), (l, l, h), 'S1' if i % 2 else 'S2', 'body', rot('Z', 20 * i))
        if i in (1, 3):
            K.box((x, y, z + h / 2), (l + .25, l + .25, .16), 'OR', 'body', rot('Z', 20 * i))
    K.span(-.75, .7, -1.2, 1.2, 4.0, 5.6, 'S1', 'body')
    K.span(-.9, -.75, -.5, .5, 4.2, 5.2, 'OF', 'body')
    K.orbe((0, -.85, 4.7), .5, 'GL', 'body')
    for dx, z0, z1, k in ((1.9, 5.9, 6.25, 'OR'), (1.65, 5.6, 5.9, 'LA'), (1.35, 5.35, 5.6, 'OR')):
        K.span(-1.0, .9, -dx, dx, z0, z1, k, 'body')
    for sx, _ in K.sides():
        K.beam((1.5 * sx, 0, 6.1), (2.8 * sx, .3, 6.9), .4, .9, 'OR', 'body')
        K.beam((1.4 * sx, .3, 5.8), (2.7 * sx, .7, 6.0), .3, .8, 'LA', 'body')
        K.ligne([(.9 * sx, .6, 5.6), (1.6 * sx, 1.5, 4.0), (1.3 * sx, 2.0, 2.2), (1.9 * sx, 2.5, .8)], [.7, .55, .35], .1, 'VO', 'body')
    # masque d'or au visage paisible
    b = 'head'
    K.span(-.8, .6, -.85, .85, 6.5, 8.4, 'OR', b)
    K.span(-.95, -.8, -.68, .68, 6.7, 8.2, 'O2', b)
    K.sym(-1.02, -.93, .14, .56, 7.45, 7.72, 'EY', b)
    K.sym(-1.07, -1.0, .2, .5, 7.52, 7.65, 'GS', b)
    K.sym(-1.05, -.93, .12, .62, 7.8, 7.9, 'LA', b)
    K.span(-1.12, -.93, -.1, .1, 7.1, 7.6, 'OR', b)
    K.span(-1.02, -.93, -.28, .28, 6.88, 7.0, 'EY', b)
    K.span(-1.05, -.8, -.2, .2, 6.1, 6.7, 'LA', b)
    K.box((0, -1.02, 8.2), (.36, .12, .36), 'LU', b, rot('Y', 45))
    # soleil derrière la tête
    b = 'halo'
    c = (0, .95, 7.5)
    K.anneau(c, 1.75, .32, .26, 'Y', 'OR', b, 20)
    K.anneau(c, 1.45, .2, .2, 'Y', 'GS', b, 20)
    K.rayons(c, 1.95, 3.3, .42, .2, 'OR', b, 16, alterne=.6)
    K.rayons((0, 1.08, 7.5), 1.9, 2.8, .3, .12, 'GL', b, 8, debut=11)
    # mains d'or détachées, flammes dans les paumes
    for sx, s in K.sides():
        b = 'arm.' + s
        x = 3.1 * sx
        K.box((x, -.6, 4.9), (.95, .95, 1.0), 'OR', b)
        K.box((x, -.6, 4.35), (1.15, 1.15, .28), 'LA', b)
        K.box((x, -.6, 4.1), (.7, .7, .3), 'OF', b)
        for k, dx in enumerate((-.36, -.12, .12, .36)):
            K.beam((x + dx, -.6, 5.3), (x + dx * 1.5, -1.0, 6.15 - .1 * abs(k - 1.5)), .2, .24, 'OR', b)
        K.beam((x - .45 * sx, -.7, 4.8), (x - .95 * sx, -1.1, 5.4), .22, .26, 'OR', b)
        for k, (l, z, cle) in enumerate(((.75, 6.45, 'GL'), (.52, 7.0, 'GS'), (.28, 7.5, 'GS'))):
            K.box((x, -1.25, z), (l, l, .6), cle, b, rot('Z', 45 * (k % 2)))
        K.box((x * .78, .2, 5.2), (.3, .3, .3), 'GS', b, rot('X', 45))
        K.box((x * .62, .25, 5.45), (.22, .22, .22), 'GL', b, rot('Y', 45))


ESPRIT = dict(
    NAME='EspritSolaire', TITRE='Esprit solaire',
    PALETTE=dict(S1='c99a55', S2='a87840', OR=OR, O2='f2cd70', OF=ORF, LA=LAPIS, VO='7a2f3a', EY='22140a', GL=BRAISE, GS=SOLEIL, LU=LUNE),
    GLOW={'GL', 'GS', 'LU'}, METAL=('OR', 'O2', 'OF'), NOSTUD=('GL', 'GS', 'LU', 'EY', 'O2', 'OF', 'VO'), build=esprit,
    BONES=[('root', (0, 0, 0), None), ('body', (0, 0, 4.5), 'root'), ('head', (0, 0, 6.4), 'body'), ('halo', (0, .95, 7.5), 'head'),
           ('arm.L', (1.6, 0, 5.8), 'body'), ('arm.R', (-1.6, 0, 5.8), 'body')],
    POSES=dict(repos={'root_loc': (0, 0, 1.2)},
               attaque={'root_loc': (0, 0, 1.6), 'body': (14, 0, 0), 'head': (-10, 0, 0), 'halo': (0, 12, 0), 'arm.L': (-62, -18, 0), 'arm.R': (-62, 18, 0)}))


# ================================================================ BOSS : le Pharaon du Soleil (~27 studs)

def pharaon(K):
    for sx, s in K.sides():
        P = cote(K, sx)
        b = 'leg.' + s
        P(-3.6, 1.8, .8, 4.2, 0, 1.3, 'OF', b)
        for x0 in (1.0, 2.1, 3.2):
            P(-4.2, -3.6, x0, x0 + .85, 0, .9, 'OR', b)
        P(-1.7, 1.6, 1.0, 4.0, 1.3, 5.2, 'E1', b)
        P(-2.1, -1.6, 1.3, 3.7, 1.8, 6.2, 'OR', b)
        P(-2.25, -2.05, 2.2, 2.8, 2.4, 5.4, 'GS', b)
        for z in (1.4, 4.4):
            P(-1.9, 1.8, .8, 4.2, z, z + .55, 'OR', b)
        P(-2.0, 1.9, .7, 4.3, 5.2, 10.0, 'E1', b)
        b = 'arm.' + s
        for k, (x1, z0, z1, c) in enumerate(((8.6, 17.8, 20.4, 'OR'), (9.1, 16.6, 17.8, 'LA'), (8.8, 15.5, 16.6, 'OR'), (8.4, 14.7, 15.5, 'TU'))):
            P(-2.8 + k * .2, 2.8 - k * .2, 4.6 + k * .2, x1, z0, z1, c, b)
        P(-2.1, 2.1, 5.2, 8.0, 20.4, 21.0, 'OF', b)
        K.disque((6.6 * sx, -2.95, 19.1), 1.0, .3, 'Y', 'OF', b)
        K.disque((6.6 * sx, -3.1, 19.1), .7, .3, 'Y', 'GS' if sx > 0 else 'LU', b)
        for k in range(3):
            K.beam(((5.6 + k) * sx, 0, 20.7), ((6.4 + k * 1.5) * sx, .5, 23.4 - k * .5), .7, 1.0, 'OR' if k != 1 else 'LA', b)
        P(-1.7, 1.7, 5.4, 8.2, 12.4, 15.0, 'E1', b)
        b = 'fore.' + s
        P(-1.9, 1.9, 5.2, 8.4, 7.6, 12.6, 'E1', b)
        for z0, z1, c in ((7.8, 8.6, 'OR'), (8.6, 9.6, 'LA'), (9.6, 10.2, 'OR'), (10.2, 11.0, 'TU'), (11.0, 11.8, 'OR')):
            P(-2.15, 2.15, 4.95, 8.65, z0, z1, c, b)
        K.box((6.8 * sx, -2.25, 9.1), (.8, .25, .8), 'GS' if sx > 0 else 'LU', b, rot('Y', 45))
        P(-1.9, 1.7, 5.4, 8.2, 5.6, 7.7, 'E2', b)
        for x0 in (5.5, 6.2, 6.9, 7.6):
            P(-2.4, -1.8, x0, x0 + .58, 5.6, 6.8, 'OR', b)
    # bassin : ceinture, tablier plissé, jupe
    K.span(-2.5, 2.3, -4.6, 4.6, 9.3, 11.3, 'OR', 'hips')
    K.span(-2.6, 2.4, -4.65, 4.65, 10.1, 10.5, 'LA', 'hips')
    K.span(-3.0, -2.5, -1.6, 1.6, 9.0, 11.6, 'OF', 'hips')
    K.disque((0, -3.1, 10.3), 1.05, .3, 'Y', 'GS', 'hips')
    for i in range(7):
        x = -2.1 + i * .6
        K.span(-3.0 - .12 * (i % 2), -2.5, x, x + .6, 2.6 + abs(i - 3) * .5, 9.2, ('OR', 'LA')[i % 2], 'hips')
    for i in range(4):
        z1 = 9.4 - i * 1.4
        K.sym(-2.3, 2.3, 4.2 + i * .12, 4.75 + i * .16, z1 - 1.4, z1, ('W1', 'W2')[i % 2], 'hips')
        K.span(2.2 + i * .12, 2.7 + i * .16, -4.3, 4.3, z1 - 1.4, z1, ('W1', 'W2')[i % 2], 'hips')
    K.sym(-2.4, 2.9, 4.6, 5.3, 3.5, 4.0, 'OR', 'hips')
    K.span(2.6, 3.3, -5.2, 5.2, 3.5, 4.0, 'OR', 'hips')
    # torse, collier, cœur de magmaïte
    K.span(-2.1, 2.0, -3.6, 3.6, 11.2, 14.6, 'E1', 'torso')
    for z in (11.5, 12.6, 13.7):
        K.sym(-2.4, -2.1, .2, 1.8, z, z + .9, 'E2', 'torso')
    K.span(-2.7, 2.5, -5.0, 5.0, 14.4, 20.2, 'E1', 'torso')
    K.sym(-3.1, -2.7, .3, 4.3, 15.2, 17.4, 'E2', 'torso')
    for y, dx, z0, z1, k in ((-3.7, 5.4, 19.3, 20.6, 'OR'), (-3.6, 4.9, 18.5, 19.3, 'LA'), (-3.5, 4.2, 17.8, 18.5, 'OR'), (-3.4, 3.4, 17.1, 17.8, 'TU'), (-3.3, 2.5, 16.5, 17.1, 'OR')):
        K.span(y, 2.9 if z1 > 20 else -2.6, -dx, dx, z0, z1, k, 'torso')
    K.disque((0, -3.7, 17.6), 1.7, .5, 'Y', 'OF', 'torso')
    K.disque((0, -3.95, 17.6), 1.3, .5, 'Y', 'GL', 'torso')
    K.disque((0, -4.15, 17.6), .7, .5, 'Y', 'GS', 'torso')
    for x, z, a, L in ((2.6, 15.9, 35, 1.7), (-2.8, 16.1, -30, 1.5), (1.3, 13.4, -50, 1.1), (-1.2, 12.2, 40, 1.1)):
        K.box((x, -3.14 if z > 15 else -2.45, z), (.22, .14, L), 'GL', 'torso', rot('Y', a))
    # tête : visage d'or, barbe tressée, némès, cobra et vautour
    b = 'head'
    K.span(-1.8, 1.6, -1.6, 1.6, 20.2, 21.2, 'E1', b)
    K.span(-2.5, 1.8, -2.0, 2.0, 21.0, 25.0, 'OR', b)
    K.span(-2.75, -2.5, -1.6, 1.6, 21.3, 24.6, 'O2', b)
    K.sym(-2.85, -2.7, .3, 1.4, 23.0, 23.6, 'EY', b)
    K.sym(-2.95, -2.82, .5, 1.25, 23.12, 23.48, 'GS', b)
    K.sym(-2.9, -2.7, .25, 1.6, 23.8, 24.05, 'LF', b)
    K.sym(-2.88, -2.3, 1.4, 2.06, 23.1, 23.35, 'LF', b)
    K.span(-3.15, -2.7, -.24, .24, 22.3, 23.5, 'O2', b)
    K.span(-2.9, -2.7, -.8, .8, 21.8, 22.05, 'EY', b)
    for i in range(5):
        K.span(-3.2 - .06 * i, -2.5, -.5 + .04 * i, .5 - .04 * i, 20.7 - i * .6, 21.3 - i * .6, ('LA', 'OR')[i % 2], b)
    K.span(-2.8, 2.4, -2.6, 2.6, 24.5, 26.0, 'OR', b)
    K.span(-2.1, 2.1, -2.1, 2.1, 26.0, 26.7, 'OR', b)
    K.span(-2.95, -2.7, -2.65, 2.65, 24.4, 24.9, 'LA', b)
    for x in (-1.5, 0, 1.5):
        K.span(-2.0, 2.2, x - .25, x + .25, 26.02, 26.8, 'LA', b)
    for i in range(10):
        z = 24.2 - i * .62
        larg = 2.8 + min(i, 6) * .2
        K.sym(-1.4, 2.2, 1.95, larg, z, z + .62, ('OR', 'LA')[i % 2], b)
        K.span(1.8, 2.8, -2.2, 2.2, z, z + .62, ('LA', 'OR')[i % 2], b)
    for i in range(7):
        z = 20.0 - i * .6
        K.sym(-4.2, -3.6, 1.9, 3.2, z, z + .6, ('LA', 'OR')[i % 2], b)
    K.sym(-4.0, -1.2, 2.1, 3.3, 20.4, 21.4, 'OR', b)
    for x, h in ((-.45, 0), (.45, .5)):
        K.ligne([(x, -2.8, 24.9), (x, -3.8, 26.0), (x, -3.2, 27.5 + h)], [.5, .75], .5, 'OR', b)
        K.box((x, -3.5, 27.2 + h), (.5, .2, .3), 'GL' if x < 0 else 'LU', b)
    # grand soleil et croissant de lune derrière la tête
    b = 'halo'
    c = (0, 3.6, 24.0)
    K.anneau(c, 5.6, .9, .6, 'Y', 'OR', b, 20)
    K.anneau(c, 4.9, .5, .45, 'Y', 'GS', b, 20)
    K.anneau((0, 3.75, 24.0), 4.1, .9, .4, 'Y', 'LU', b, 9, 100, 260)
    K.rayons(c, 6.0, 10.0, 1.3, .5, 'OR', b, 16, alterne=.55)
    K.rayons((0, 3.95, 24.0), 6.0, 8.6, .7, .3, 'GL', b, 8, debut=11)
    # ailes d'or, de lapis et de turquoise
    for sx, s in K.sides():
        b = 'wing.' + s
        K.ligne([(2.4 * sx, 3.4, 18.4), (7.5 * sx, 4.6, 21.4), (14.0 * sx, 5.0, 22.6)], [1.3, 1.0], 1.3, 'OR', b)
        K.box((7.5 * sx, 4.6, 21.4), (1.7, 1.7, 1.7), 'OF', b, rot('Y', 45))
        K.box((7.5 * sx, 3.75, 21.4), (.9, .3, .9), 'GS' if sx > 0 else 'LU', b, rot('Y', 45))
        for i in range(10):
            t = i / 9
            x0, z0 = 3.6 + 10.2 * t, 19.0 + 3.5 * min(1, t * 1.6)
            L = 7.0 + 5.2 * t
            a = math.radians(8 + 46 * t)
            dx, dz = math.sin(a), -math.cos(a)
            y = 4.9 + .18 * (i % 2)
            pt = lambda u: ((x0 + dx * L * u) * sx, y + .5 * u, z0 + dz * L * u)
            K.beam(pt(0), pt(.42), 1.15, .3, 'OR', b)
            K.beam(pt(.42), pt(.74), 1.05, .26, 'LA', b)
            K.beam(pt(.74), pt(.92), .9, .24, 'TU', b)
            K.beam(pt(.92), pt(1), .5, .22, 'GS' if i % 3 == 0 else 'OR', b)
    # sceptre du soleil (main gauche) et grand khopesh de lune (main droite)
    b, x = 'sceptre', 6.8
    K.beam((x, -1.9, .4), (x, -1.9, 23.0), .75, .75, 'OF', b)
    for z in (1.0, 4.2, 9.6, 14.0, 18.6, 22.4):
        K.box((x, -1.9, z), (1.15, 1.15, .6), 'OR' if z != 14.0 else 'LA', b)
    c = (x, -1.9, 25.8)
    K.disque(c, 1.7, .8, 'Y', 'GL', b)
    K.disque(c, 1.1, 1.1, 'Y', 'GS', b)
    K.anneau(c, 2.1, .5, .7, 'Y', 'OR', b, 12)
    K.rayons(c, 2.3, 4.0, .8, .4, 'OR', b, 8, alterne=.6)
    b, x = 'fore.R', -6.8
    K.beam((x, 2.6, 6.6), (x, -4.2, 6.6), .7, .7, 'OF', b)
    K.box((x, 2.8, 6.6), (1.2, 1.0, 1.2), 'OR', b)
    K.box((x, -4.2, 6.6), (1.2, .7, 2.4), 'OR', b)
    arc = [(x, -4.2, 6.6), (x, -7.0, 6.4), (x, -9.6, 7.8), (x, -11.2, 10.4), (x, -11.2, 13.4), (x, -9.8, 15.8)]
    K.ligne(arc, .5, 1.6, 'AC', b)
    K.ligne([(x, -7.2, 5.5), (x, -10.3, 7.1), (x, -12.15, 10.2), (x, -12.15, 13.7), (x, -10.6, 16.3)], .3, .4, 'LU', b)
    for q in ((x, -8.3, 7.0), (x, -10.5, 9.2), (x, -11.2, 12.0)):
        K.box(q, (.7, .6, .6), 'OR', b, rot('X', 45))


_os = squelette(10.0, 11.2, 20.4, (5.8, 18.4), (6.8, 12.6), 2.5)
PHARAON = dict(
    NAME='PharaonSoleil', TITRE='BOSS : le Pharaon du Soleil',
    PALETTE=dict(E1='332a36', E2='4a3d4c', OR=OR, O2='f4d074', OF=ORF, LA=LAPIS, LF=LAPISF, TU='2fa6a0', W1='ece0c2', W2='cfbf98', AC='d3e2f4',
                 EY='1a100c', GL=BRAISE, GS=SOLEIL, LU=LUNE),
    GLOW={'GL', 'GS', 'LU'}, METAL=('OR', 'O2', 'OF', 'AC'), NOSTUD=('GL', 'GS', 'LU', 'EY', 'O2', 'OF', 'AC', 'TU'), build=pharaon,
    BONES=_os + [('sceptre', (6.8, -1.9, 6.6), 'fore.L'), ('halo', (0, 3.6, 24.0), 'torso'), ('wing.L', (2.4, 3.4, 18.4), 'torso'), ('wing.R', (-2.4, 3.4, 18.4), 'torso')],
    POSES=dict(repos={'arm.L': (0, -10, 0), 'sceptre': (0, 10, 0), 'arm.R': (-6, 8, 0), 'fore.R': (-8, 0, 0), 'leg.L': (-4, 0, 0), 'leg.R': (4, 0, 0)},
               attaque={'torso': (6, 0, 14), 'head': (-4, 0, -12), 'halo': (0, 9, 0), 'arm.L': (-30, -42, 0), 'fore.L': (-12, 0, 0), 'sceptre': (40, 18, 0),
                        'arm.R': (-120, -38, 0), 'fore.R': (-10, 0, 0), 'wing.L': (0, -24, -8), 'wing.R': (0, 24, 8), 'leg.L': (-22, 0, 0), 'leg.R': (16, 0, 0)}))


THEME = dict(mobs=[MOMIE, SCARABEE, CHACAL, ESPRIT], boss=PHARAON, fond='5a4436', sol='8a6a48', cle='ffe2b0', contre='9cc4ff')
