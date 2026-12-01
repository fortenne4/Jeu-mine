# Animations des mobs des niveaux 9 et 10 (mobs_soleil.py, mobs_tempetes.py). 30 images/s.
# CLIPS[nom du mob] = {nom du clip: (longueur, fonction image -> pose)} ; pose = {os: (rx, ry, rz) en degrés, 'root_loc': (x, y, z)}.
# Sens : rx < 0 lève un membre vers l'avant, rx > 0 penche un buste vers l'avant ; pour ouvrir un bras pendant : ry < 0 à gauche (L),
# ry > 0 à droite (R) ; ry < 0 lève une aile ou une patte gauche.
# Calage sur le serveur (MobsGrotte.lua) : l'impact d'Attack tombe à l'image 10 (0,35 s) ; 18 pour les colosses
# (preparation = 0.6 dans Grottes.lua) ; 24 pour les boss (preparation = 0.8). Roar 1,2 s. Death < 1,8 s.
# Spéciales des boss : impact à l'image 36 (prepa = 1.2) pour OndeSable / Tonnerre, 48 (prepa = 1.6) pour RayonsSolaires / PluieEclairs.
import math

from mathutils import Matrix

from mobkit import kf

TAU = math.tau


def S(f, n, tours=1, phase=0.0):
    """Sinus qui boucle exactement sur n images."""
    return math.sin(TAU * tours * f / n + phase)


def plus(*poses):
    res = {}
    for p in poses:
        for k, v in p.items():
            a = res.get(k, (0, 0, 0))
            res[k] = tuple(x + y for x, y in zip(a, v))
    return res


def cles(f, table):
    """Interpole {os: [(image, (rx, ry, rz)), ...]}."""
    return {b: kf(f, k) for b, k in table.items()}


def vise(p, angle, os_='arme', cote='R', incl=0.0):
    """Oriente exactement l'arme tenue par le bras `cote`, quelle que soit sa pose : 0 = droite, 90 = pointe vers l'avant,
    < 0 = vers l'arrière ; incl < 0 = penchée vers la droite du mob."""
    def rot(r):
        x, y, z = (math.radians(v) for v in r)
        return Matrix.Rotation(z, 3, 'Z') @ Matrix.Rotation(y, 3, 'Y') @ Matrix.Rotation(x, 3, 'X')
    bras = rot(p.get('arm.' + cote, (0, 0, 0))) @ rot(p.get('fore.' + cote, (0, 0, 0)))
    e = (bras.transposed() @ rot((angle, incl, 0))).to_euler('XYZ')
    p[os_] = tuple(math.degrees(v) for v in e)
    return p


def trois(f, depart, sommet, impact, fin, arme, frappe, tenue=6):
    """Clé d'attaque : 0 -> armé (sommet) -> frappe (impact) -> tenue -> retour."""
    return kf(f, [(0, depart), (sommet, arme), (impact, frappe), (impact + tenue, frappe), (fin, depart)])


Z = (0, 0, 0)


# ================================================================ humanoïdes

def humanoide(base, pas=32, jambe=28, bras=22, rebond=.12, avant=1.0, attaque=None, fin=26, arme=None, suite=None, roar=False, droite=.35):
    """Clips communs. arme = (os, côté) d'une arme à maintenir droite ; suite(f, n, nom) = os en plus (cape, orbite…)."""
    extra = suite or (lambda f, n, nom: {})

    def final(p, f, n, nom, angle=0.0, incl=0.0):
        p = plus(base, p)
        if arme:
            vise(p, angle, arme[0], arme[1], incl)
        return plus(p, extra(f, n, nom))

    def idle(f, n=90):
        s = S(f, n)
        return final({'torso': (2 + 1.6 * s, 0, 0), 'head': (-1.5 * s, 0, 5 * S(f, n, 1, 1)), 'arm.L': (-2 * s, -1.5 * s, 0), 'arm.R': (2 * s, 1.5 * s, 0),
                      'fore.L': (-3 - 2 * s, 0, 0), 'root_loc': (0, 0, 0)}, f, n, 'Idle')

    def marche(f, n=pas):
        s = S(f, n)
        genou = {'leg.L': (-jambe * s, 0, 0), 'leg.R': (jambe * s, 0, 0)}
        return final(plus(genou, {'hips': (0, 0, -4 * s), 'torso': (6, 0, 6 * s), 'head': (-5, 0, -4 * s), 'arm.L': (bras * s, 0, 0),
                                  'arm.R': (-bras * s * droite, 0, 0), 'fore.L': (-10, 0, 0),
                                  'root_loc': (0, 0, rebond * (abs(math.cos(TAU * f / n)) - .35))}), f, n, 'Walk')

    def touche(f, n=14):
        a = kf(f, [(0, 0), (4, 1), (n, 0)])
        return final({'torso': (-13 * a, 0, 10 * a), 'head': (-14 * a, 0, -10 * a), 'arm.L': (14 * a, -16 * a, 0), 'arm.R': (10 * a, 12 * a, 0),
                      'root_loc': (0, .25 * a, 0)}, f, n, 'Hurt')

    def mort(f, n=44):
        choc = kf(f, [(0, 0), (9, 1), (20, .3), (n, 0)])
        tombe = kf(f, [(0, 0), (12, 0), (34, 1), (38, .97), (n, 1)])
        return final({'root': (86 * tombe, 0, 0), 'torso': (-18 * choc + 4 * tombe, 0, 12 * choc), 'head': (-20 * choc - 14 * tombe, 0, 18 * tombe),
                      'arm.L': (20 * choc - 158 * tombe, -20 * choc + 34 * tombe, 0), 'arm.R': (14 * choc - 162 * tombe, 18 * choc - 30 * tombe, 0),
                      'fore.L': (18 * tombe, 0, 0), 'fore.R': (10 * tombe, 0, 0),  # bras au-dessus de la tête : à plat sur le sol
                      'leg.L': (6 * tombe, 0, 0), 'leg.R': (-5 * tombe, 0, 0), 'root_loc': (0, 0, avant * tombe)}, f, n, 'Death', 12 * choc, -10 * tombe)

    def rugit(f, n=36):
        a = kf(f, [(0, 0), (9, 1), (28, 1), (n, 0)])
        t = math.sin(f * 1.9) * a
        return final({'torso': (-14 * a, 0, 1.5 * t), 'head': (-22 * a + 2 * t, 0, 2 * t), 'arm.L': (-18 * a, -48 * a + 2 * t, 0),
                      'arm.R': (-18 * a, 48 * a - 2 * t, 0), 'fore.L': (-38 * a, 0, 0), 'fore.R': (-38 * a, 0, 0)}, f, n, 'Roar', -8 * a, -14 * a)

    def frappe(f, n=fin):
        p, angle, incl = attaque(f, n)
        return final(p, f, n, 'Attack', angle, incl)

    clips = {'Idle': (90, idle), 'Walk': (pas, marche), 'Attack': (fin, frappe), 'Hurt': (14, touche), 'Death': (44, mort)}
    if roar:
        clips['Roar'] = (36, rugit)
    return clips, final


# ---- Momie royale : grand coup de sabre en diagonale
def att_momie(f, n):
    t = lambda a, b: trois(f, Z, 6, 10, n, a, b, 4)
    return ({'torso': t((-6, 0, 24), (16, 0, -24)), 'head': t((0, 0, -18), (-8, 0, 18)), 'arm.R': t((-135, -34, 0), (-32, -16, 0)), 'fore.R': t((-22, 0, 0), (6, 0, 0)),
             'arm.L': t((-30, -10, 0), (18, -14, 0)), 'leg.L': t((6, 0, 0), (-26, 0, 0)), 'leg.R': t((-6, 0, 0), (20, 0, 0)),
             'root_loc': t((0, .2, 0), (0, -.5, -.12))}, 0, 0)


MOMIE, _ = humanoide({'arm.R': (-12, 6, 0), 'fore.R': (-18, 0, 0), 'arm.L': (-8, -8, 0), 'fore.L': (-25, 0, 0)},
                     pas=34, jambe=24, bras=14, avant=1.15, attaque=att_momie)


# ---- Gardien chacal : la hache passe par-dessus l'épaule et s'abat
def att_chacal(f, n):
    t = lambda a, b: trois(f, Z, 12, 18, n, a, b, 6)
    return ({'torso': t((-10, 0, 20), (22, 0, -16)), 'head': t((4, 0, -14), (-14, 0, 12)), 'arm.R': t((-95, 26, 0), (-58, -4, 0)), 'fore.R': t((-48, 0, 0), (-12, 0, 0)),
             'arm.L': t((-40, -30, 0), (14, -24, 0)), 'fore.L': t((-20, 0, 0), Z), 'leg.L': t((4, 0, 0), (-24, 0, 0)), 'leg.R': t((-4, 0, 0), (18, 0, 0)),
             'root_loc': t((0, .4, 0), (0, -.8, -.3))}, t((-38, 0, 0), (74, 0, 0))[0], t((-16, 0, 0), Z)[0])


CHACAL, _ = humanoide({'arm.L': (-6, -8, 0), 'fore.L': (-22, 0, 0), 'arm.R': (-4, 6, 0), 'fore.R': (-8, 0, 0)},
                      pas=46, jambe=20, bras=14, rebond=.22, avant=2.6, attaque=att_chacal, fin=40, arme=('arme', 'R'), roar=True)


# ---- Chevalier foudroyé : estoc de lance, bouclier en avant
def cape_chevalier(f, n, nom):
    if nom == 'Walk':
        return {'cape': (18 + 5 * S(f, n, 2), 0, 2 * S(f, n))}
    if nom == 'Attack':
        return {'cape': (kf(f, [(0, 0), (6, 4), (10, 26), (16, 20), (n, 0)]), 0, 0)}
    if nom == 'Death':
        return {'cape': (kf(f, [(0, 0), (12, 16), (30, 22), (n, 4)]), 0, 0)}
    return {'cape': (2 * S(f, n), 0, 0)}


def att_chevalier(f, n):
    t = lambda a, b: trois(f, Z, 6, 10, n, a, b, 4)
    return ({'torso': t((0, 0, 24), (14, 0, -26)), 'head': t((0, 0, -20), (-8, 0, 22)),
             'arm.R': t((38, 8, 0), (-74, -4, 0)), 'fore.R': t((-92, 0, 0), (-8, 0, 0)), 'arm.L': t((-40, -14, 0), (6, -18, 0)),
             'leg.L': t((4, 0, 0), (-28, 0, 0)), 'leg.R': t((-4, 0, 0), (24, 0, 0)), 'root_loc': t((0, .3, 0), (0, -.8, -.18))}, t((80, 0, 0), (86, 0, 0))[0], 0)


CHEVALIER, _ = humanoide({'arm.R': (-4, 5, 0), 'fore.R': (-10, 0, 0), 'arm.L': (-10, -6, 0), 'fore.L': (-10, 0, 0), 'cape': (6, 0, 0)},
                         pas=30, jambe=28, bras=10, avant=1.5, attaque=att_chevalier, arme=('arme', 'R'), suite=cape_chevalier)


# ---- Golem du tonnerre : les deux poings-marteaux s'écrasent au sol
def att_golem(f, n):
    t = lambda a, b: trois(f, Z, 12, 18, n, a, b, 7)
    return ({'torso': t((-14, 0, 0), (28, 0, 0)), 'head': t((-8, 0, 0), (-12, 0, 0)), 'arm.L': t((-158, 16, 0), (-62, 4, 0)), 'arm.R': t((-158, -16, 0), (-62, -4, 0)),
             'fore.L': t((-28, 0, 0), (2, 0, 0)), 'fore.R': t((-28, 0, 0), (2, 0, 0)), 'leg.L': t((4, 0, 0), (-14, 0, 0)), 'leg.R': t((4, 0, 0), (12, 0, 0)),
             'root_loc': t((0, .4, 0), (0, -.6, -.3))}, 0, 0)


GOLEM, _ = humanoide({'arm.L': (-4, -5, 0), 'arm.R': (-4, 5, 0), 'fore.L': (-12, 0, 0), 'fore.R': (-12, 0, 0)},
                     pas=50, jambe=18, bras=12, rebond=.3, avant=3.2, attaque=att_golem, fin=42, roar=True, droite=1.0,
                     suite=lambda f, n, nom: {'orbite': (0, 0, 360 * f / n * (2 if nom == 'Roar' else 1) if nom in ('Idle', 'Roar', 'Walk') else 0)})


# ================================================================ Scarabée solaire

def scarabee():
    tri = {'leg0.L': 0, 'leg1.R': 0, 'leg2.L': 0, 'leg0.R': math.pi, 'leg1.L': math.pi, 'leg2.R': math.pi}

    def pattes(f, n, ampl, leve, tours=1):
        p = {}
        for nom, ph in tri.items():
            sx = 1 if nom.endswith('L') else -1
            s, c = S(f, n, tours, ph), math.cos(TAU * tours * f / n + ph)
            p[nom] = (0, -sx * leve * max(0, c), -sx * ampl * s)
        return p

    def idle(f, n=80):
        s = S(f, n)
        return {'body': (1.2 * s, 0, 0), 'head': (3 * S(f, n, 1, 1), 0, 5 * S(f, n)), 'root_loc': (0, 0, .06 * s)}

    def marche(f, n=20):
        return plus(pattes(f, n, 15, 13), {'body': (0, 2 * S(f, n), 0), 'head': (2 * S(f, n, 2), 0, 3 * S(f, n)), 'root_loc': (0, 0, .05 * S(f, n, 2))})

    def attaque(f, n=26):
        t = lambda a, b: trois(f, Z, 6, 10, n, a, b, 4)
        return {'body': t((7, 0, 0), (-15, 0, 0)), 'head': t((12, 0, 0), (-26, 0, 0)), 'root_loc': t((0, .9, -.1), (0, -1.6, .7)),
                'leg0.L': t(Z, (0, -22, 0)), 'leg0.R': t(Z, (0, 22, 0)), 'leg1.L': t((0, 0, -10), (0, 0, 14)), 'leg1.R': t((0, 0, 10), (0, 0, -14))}

    def touche(f, n=14):
        a = kf(f, [(0, 0), (4, 1), (n, 0)])
        return {'body': (-9 * a, 5 * a, 0), 'head': (-12 * a, 0, 12 * a), 'root_loc': (0, .4 * a, .1 * a)}

    def mort(f, n=44):  # se retourne sur le dos, pattes repliées
        a = kf(f, [(0, 0), (6, 0), (26, 1), (n, 1)])
        saut = kf(f, [(0, 0), (14, 1), (26, 0), (n, 0)])
        p = {'root': (0, 180 * a, 0), 'root_loc': (0, 0, 5.2 * a + 1.8 * saut), 'head': (20 * a, 0, 0)}
        for nom in tri:
            sx = 1 if nom.endswith('L') else -1
            p[nom] = (0, sx * (34 * a + 6 * math.sin(f * 1.3) * a * kf(f, [(0, 1), (30, 1), (n, 0)])), 0)
        return p

    return {'Idle': (80, idle), 'Walk': (20, marche), 'Attack': (26, attaque), 'Hurt': (14, touche), 'Death': (44, mort)}


# ================================================================ volants : esprit, spectre

def flottant(base, attaque, bras, suite=None, coucher=1.0):
    extra = suite or (lambda f, n, nom: {})

    def idle(f, n=80):
        s = S(f, n)
        return plus(base, {'body': (2 * s, 2 * S(f, n, 1, 1), 0), 'head': (-2 * s, 0, 5 * S(f, n, 1, 2)), 'arm.L': (5 * s, -4 * s, 0), 'arm.R': (5 * S(f, n, 1, .8), 4 * s, 0),
                           'root_loc': (0, 0, .35 * s)}, extra(f, n, 'Idle'))

    def marche(f, n=40):
        s = S(f, n)
        return plus(base, {'body': (15, 3 * s, 0), 'head': (-12, 0, 0), 'arm.L': (bras + 6 * s, -10, 0), 'arm.R': (bras - 6 * s, 10, 0),
                           'root_loc': (0, 0, .3 * S(f, n, 1, 1))}, extra(f, n, 'Walk'))

    def frappe(f, n=26):
        return plus(base, attaque(f, n), extra(f, n, 'Attack'))

    def touche(f, n=14):
        a = kf(f, [(0, 0), (4, 1), (n, 0)])
        return plus(base, {'body': (-20 * a, 0, 14 * a), 'head': (-12 * a, 0, -12 * a), 'arm.L': (20 * a, -20 * a, 0), 'arm.R': (20 * a, 20 * a, 0),
                           'root_loc': (0, .5 * a, .2 * a)}, extra(f, n, 'Hurt'))

    def mort(f, n=44):  # tournoie puis retombe sur le dos
        choc = kf(f, [(0, 0), (10, 1), (n, 1)])
        a = kf(f, [(0, 0), (10, 0), (36, 1), (n, 1)])
        return plus(base, {'root': (-84 * a, 0, 0), 'body': (-14 * choc * (1 - a), 0, 360 * kf(f, [(0, 0), (30, 1), (n, 1)])), 'head': (-16 * choc, 0, 16 * a),
                           'arm.L': (-20 * a, -40 * choc, 0), 'arm.R': (-20 * a, 40 * choc, 0),
                           'root_loc': (0, 0, .8 * choc * (1 - a) + coucher * a)}, extra(f, n, 'Death'))

    return {'Idle': (80, idle), 'Walk': (40, marche), 'Attack': (26, frappe), 'Hurt': (14, touche), 'Death': (44, mort)}


def att_esprit(f, n):  # recule les mains puis projette les flammes
    t = lambda a, b: trois(f, Z, 6, 10, n, a, b, 5)
    return {'body': t((-12, 0, 0), (20, 0, 0)), 'head': t((8, 0, 0), (-14, 0, 0)), 'arm.L': t((34, -16, 0), (-58, 10, 0)), 'arm.R': t((34, 16, 0), (-58, -10, 0)),
            'root_loc': t((0, .5, .2), (0, -1.0, 0))}


def halo_esprit(f, n, nom):
    tours = {'Idle': 0, 'Walk': 0}.get(nom, None)
    if tours == 0:
        return {'halo': (0, 360 * f / n if nom == 'Idle' else 360 * f / n, 0)}
    return {'halo': (0, 180 * kf(f, [(0, 0), (n, 1)]), 0)}


def att_spectre(f, n):  # lève les griffes et lacère en croix
    t = lambda a, b: trois(f, Z, 6, 10, n, a, b, 4)
    return {'body': t((-14, 0, 0), (26, 0, 0)), 'head': t((6, 0, 0), (-18, 0, 0)), 'arm.L': t((-118, 18, 0), (-34, 26, 0)), 'arm.R': t((-118, -18, 0), (-34, -26, 0)),
            'fore.L': t((-34, 0, 0), (-4, 0, 0)), 'fore.R': t((-34, 0, 0), (-4, 0, 0)), 'root_loc': t((0, .5, .4), (0, -1.1, -.1))}


ESPRIT = flottant({}, att_esprit, 18, halo_esprit, coucher=4.6)
SPECTRE = flottant({'body': (4, 0, 0), 'arm.L': (-6, -4, 0), 'arm.R': (-6, 4, 0)}, att_spectre, -48, coucher=3.2)


# ================================================================ Wyverne d'orage

def wyverne():
    base = {'body': (-14, 0, 0), 'neck': (6, 0, 0), 'head': (10, 0, 0), 'jaw': (4, 0, 0), 'tail': (6, 0, 0)}

    def ailes(a):
        return {'wing.L': (0, -a, 0), 'wing.R': (0, a, 0)}

    def idle(f, n=32):
        s = S(f, n)
        return plus(base, ailes(4 + 22 * s), {'body': (2 * s, 0, 0), 'head': (-2 * s, 0, 0), 'tail': (5 * S(f, n, 1, 1), 0, 8 * s),
                                              'leg.L': (6 * s, 0, 0), 'leg.R': (6 * S(f, n, 1, .6), 0, 0), 'root_loc': (0, 0, -.4 * S(f, n, 1, .5))})

    def vol(f, n=22):
        s = S(f, n)
        return plus(base, ailes(6 + 30 * s), {'body': (18, 0, 0), 'neck': (-4, 0, 0), 'head': (-12, 0, 0), 'tail': (-8 + 7 * S(f, n, 1, 1), 0, 6 * s),
                                              'leg.L': (48, 0, 0), 'leg.R': (48, 0, 0), 'root_loc': (0, 0, -.5 * S(f, n, 1, .5))})

    def attaque(f, n=28):  # se cabre, gueule ouverte, puis mord
        t = lambda a, b: trois(f, Z, 7, 10, n, a, b, 4)
        jaw = kf(f, [(0, 0), (7, 34), (9, 32), (11, -2), (n, 0)])
        return plus(base, ailes(kf(f, [(0, 4), (7, 38), (11, -22), (16, -14), (n, 4)])),
                    {'body': t((-16, 0, 0), (12, 0, 0)), 'neck': t((-22, 0, 0), (20, 0, 0)), 'head': t((14, 0, 0), (-16, 0, 0)), 'jaw': (jaw, 0, 0),
                     'leg.L': t((-36, 0, 0), (-12, 0, 0)), 'leg.R': t((-36, 0, 0), (-12, 0, 0)), 'tail': t((14, 0, 0), (-10, 0, 0)),
                     'root_loc': t((0, .9, .6), (0, -1.5, -.2))})

    def touche(f, n=14):
        a = kf(f, [(0, 0), (4, 1), (n, 0)])
        return plus(base, ailes(4 + 26 * a), {'body': (-10 * a, 12 * a, 0), 'neck': (-10 * a, 0, 14 * a), 'jaw': (22 * a, 0, 0), 'root_loc': (0, .5 * a, 0)})

    def mort(f, n=44):  # les ailes se replient, elle tombe sur le flanc
        a = kf(f, [(0, 0), (6, 0), (28, 1), (n, 1)])
        choc = kf(f, [(0, 0), (6, 1), (20, 0), (n, 0)])
        return plus(base, {'wing.L': (0, -4 - 40 * choc - 78 * a, 0), 'wing.R': (0, 4 + 40 * choc + 74 * a, 0)},
                    {'root': (0, 78 * a, 0), 'body': (14 * a, 0, 0), 'neck': (14 * a, 0, 20 * a), 'head': (10 * a, 0, 14 * a), 'jaw': (24 * choc + 10 * a, 0, 0),
                     'tail': (0, 0, 22 * a), 'leg.L': (-20 * a, 0, 0), 'leg.R': (10 * a, 0, 0), 'root_loc': (-4.6 * a, 0, 2.2 * a + .8 * choc)})

    return {'Idle': (32, idle), 'Walk': (22, vol), 'Attack': (28, attaque), 'Hurt': (14, touche), 'Death': (44, mort)}


# ================================================================ BOSS : Pharaon du Soleil

def suite_pharaon(f, n, nom):
    if nom == 'Idle':
        s = S(f, n)
        return {'wing.L': (0, -4 - 4 * s, 0), 'wing.R': (0, 4 + 4 * s, 0), 'halo': (0, 5 * S(f, n, 1, 1), 0)}
    if nom == 'Walk':
        s = S(f, n, 2)
        return {'wing.L': (0, -6 - 5 * s, 6), 'wing.R': (0, 6 + 5 * s, -6), 'halo': (0, 4 * S(f, n), 0)}
    if nom == 'Roar':
        a = kf(f, [(0, 0), (9, 1), (28, 1), (n, 0)])
        return {'wing.L': (0, -34 * a, 0), 'wing.R': (0, 34 * a, 0), 'halo': (0, 360 * kf(f, [(0, 0), (n, 1)]), 0)}
    if nom == 'Death':
        a = kf(f, [(0, 0), (9, -.6), (34, 1), (n, 1)])
        return {'wing.L': (0, 26 * a, 0), 'wing.R': (0, -26 * a, 0)}
    if nom == 'Attack':
        a = kf(f, [(0, 0), (16, 1), (24, -.5), (32, -.3), (n, 0)])
        return {'wing.L': (0, -24 * a, 0), 'wing.R': (0, 24 * a, 0)}
    return {}


def att_pharaon(f, n):
    t = lambda a, b: trois(f, Z, 16, 24, n, a, b, 8)
    return ({'torso': t((-8, 0, 20), (18, 0, -22)), 'head': t((0, 0, -16), (-8, 0, 16)), 'arm.R': t((-128, -34, 0), (-30, -14, 0)), 'fore.R': t((-18, 0, 0), (4, 0, 0)),
             'arm.L': t((-16, -14, 0), (8, -12, 0)), 'leg.L': t((4, 0, 0), (-22, 0, 0)), 'leg.R': t((-4, 0, 0), (16, 0, 0)), 'root_loc': t((0, .6, 0), (0, -1.2, -.4))},
            t(Z, (10, 0, 0))[0], t((8, 0, 0), Z)[0])


PHARAON, _final_p = humanoide({'arm.L': (-6, -12, 0), 'fore.L': (-8, 0, 0), 'arm.R': (-6, 8, 0), 'fore.R': (-8, 0, 0)},
                              pas=56, jambe=17, bras=6, rebond=.35, avant=5.2, attaque=att_pharaon, fin=48, arme=('sceptre', 'L'), suite=suite_pharaon, roar=True)


def onde_sable(f, n=58):  # lève les deux armes, ailes déployées, puis s'abat (image 36)
    t = lambda a, b: trois(f, Z, 28, 36, n, a, b, 8)
    a = kf(f, [(0, 0), (28, 1), (36, -.6), (44, -.4), (n, 0)])
    p = {'torso': t((-14, 0, 0), (26, 0, 0)), 'head': t((-16, 0, 0), (-12, 0, 0)), 'arm.L': t((-96, -20, 0), (-34, -6, 0)), 'arm.R': t((-130, -24, 0), (-40, 2, 0)),
         'fore.L': t((-24, 0, 0), (-18, 0, 0)), 'fore.R': t((-20, 0, 0), Z), 'leg.L': t(Z, (-16, 0, 0)), 'leg.R': t(Z, (12, 0, 0)),
         'wing.L': (0, -36 * a, 0), 'wing.R': (0, 36 * a, 0), 'halo': (0, 180 * kf(f, [(0, 0), (36, 1), (n, 1)]), 0), 'root_loc': t((0, 0, 1.2), (0, -.8, -.4))}
    return _final_p(p, f, n, '', t(Z, (18, 0, 0))[0])


def rayons_solaires(f, n=66):  # s'élève, sceptre brandi, le soleil tourne dans son dos (image 48)
    a = kf(f, [(0, 0), (16, 1), (52, 1), (n, 0)])
    v = math.sin(f * 1.7) * a
    p = {'torso': (-8 * a, 0, v * .6), 'head': (-20 * a, 0, v), 'arm.L': (-118 * a + v, -14 * a, 0), 'fore.L': (-12 * a, 0, 0), 'arm.R': (6 * a, 20 * a, 0),
         'fore.R': (-8 * a, 0, 0), 'leg.L': (10 * a, 0, 0), 'leg.R': (16 * a, 0, 0), 'wing.L': (0, -30 * a + 5 * v, 0), 'wing.R': (0, 30 * a - 5 * v, 0),
         'halo': (0, 720 * kf(f, [(0, 0), (n, 1)]), 0), 'root_loc': (0, 0, 2.2 * a)}
    return _final_p(p, f, n, '', 0, 8 * a)


PHARAON.update(OndeSable=(58, onde_sable), RayonsSolaires=(66, rayons_solaires))


# ================================================================ BOSS : Roi des Tempêtes

def tourne(f, n, t1=2, t2=1):
    return {'tornade1': (0, 0, 360 * t1 * f / n), 'tornade2': (0, 0, 360 * t2 * f / n)}


def suite_roi(f, n, nom):
    vite = {'Idle': (2, 1), 'Walk': (2, 1), 'Roar': (2, 1), 'Attack': (2, 1), 'Hurt': (0, 0), 'Death': (2, 1)}.get(nom)
    p = tourne(f, n, *vite) if vite else {}
    if nom == 'Idle':
        p = plus(p, {'epees': (0, 5 * S(f, n), 0), 'cape': (3 * S(f, n, 1, 1), 0, 0), 'orage': (0, 0, 360 * f / n), 'root_loc': (0, 0, .35 * S(f, n))})
    elif nom == 'Walk':
        p = plus(p, {'epees': (0, 4 * S(f, n), 0), 'cape': (16 + 4 * S(f, n, 2), 0, 0), 'orage': (0, 0, 360 * f / n), 'torso': (6, 0, 0)})
    elif nom == 'Roar':
        p = plus(p, {'epees': (0, 360 * kf(f, [(0, 0), (n, 1)]), 0), 'cape': (kf(f, [(0, 0), (9, 18), (28, 18), (n, 0)]), 0, 0)})
    elif nom == 'Attack':
        p = plus(p, {'cape': (kf(f, [(0, 0), (16, 2), (24, 26), (34, 18), (n, 0)]), 0, 0), 'epees': (0, kf(f, [(0, 0), (16, -14), (24, 16), (n, 0)]), 0)})
    elif nom == 'Death':
        p = plus(p, {'epees': (kf(f, [(0, 0), (16, 0), (34, -40), (n, -40)]), 0, 0)})
    return p


def att_roi(f, n):
    t = lambda a, b: trois(f, Z, 16, 24, n, a, b, 8)
    return ({'torso': t((-10, 0, 20), (22, 0, -20)), 'head': t((2, 0, -16), (-12, 0, 16)), 'arm.R': t((-112, 22, 0), (-62, -4, 0)), 'fore.R': t((-34, 0, 0), (-8, 0, 0)),
             'arm.L': t((-10, -18, 0), (14, -20, 0)), 'root_loc': t((0, 1.0, .6), (0, -1.6, 0))}, t((-40, 0, 0), (76, 0, 0))[0], t((-14, 0, 0), Z)[0])


ROI, _final_r = humanoide({'arm.R': (-6, 8, 0), 'fore.R': (-10, 0, 0), 'arm.L': (-18, -8, 0), 'fore.L': (-48, 0, 0), 'cape': (4, 0, 0)},
                          pas=48, jambe=0, bras=4, rebond=.3, avant=6.0, attaque=att_roi, fin=48, arme=('arme', 'R'), suite=suite_roi, roar=True)
for _nom, (_n, _fn) in list(ROI.items()):  # pas de jambes : le bas du corps est la tornade
    ROI[_nom] = (_n, (lambda fn: lambda f: {k: v for k, v in fn(f).items() if not k.startswith('leg')})(_fn))


def tonnerre(f, n=58):  # s'élève, lame au ciel, puis la plante devant lui (image 36)
    t = lambda a, b: trois(f, Z, 28, 36, n, a, b, 8)
    p = {'torso': t((-12, 0, 0), (20, 0, 0)), 'head': t((-18, 0, 0), (-6, 0, 0)), 'arm.R': t((-104, 4, 0), (-52, -6, 0)), 'fore.R': t((-16, 0, 0), (-22, 0, 0)),
         'arm.L': t((-84, -26, 0), (-6, -30, 0)), 'cape': t((6, 0, 0), (30, 0, 0)), 'epees': (0, 180 * kf(f, [(0, 0), (36, 1), (n, 2)]), 0),
         'root_loc': t((0, 0, 3.0), (0, -.6, 0))}
    return plus(_final_r(p, f, n, '', t(Z, (14, 0, 0))[0]), tourne(f, n, 4, 3))


def pluie_eclairs(f, n=66):  # brandit la sphère d'orage, les épées tournoient (image 48)
    a = kf(f, [(0, 0), (16, 1), (52, 1), (n, 0)])
    v = math.sin(f * 1.8) * a
    p = {'torso': (-10 * a, 0, -10 * a + v * .6), 'head': (-22 * a, 0, 8 * a + v), 'arm.L': (-112 * a + v, -8 * a, 0), 'fore.L': (34 * a, 0, 0),
         'arm.R': (-6 * a, 28 * a, 0), 'cape': (14 * a + 3 * v, 0, 0), 'epees': (0, 720 * kf(f, [(0, 0), (n, 1)]), 0), 'orage': (0, 0, 1080 * f / n),
         'root_loc': (0, 0, 2.0 * a)}
    return plus(_final_r(p, f, n, '', 0, -10 * a), tourne(f, n, 4, 3))


ROI.update(Tonnerre=(58, tonnerre), PluieEclairs=(66, pluie_eclairs))


CLIPS = dict(MomieRoyale=MOMIE, ScarabeeSolaire=scarabee(), GardienChacal=CHACAL, EspritSolaire=ESPRIT, PharaonSoleil=PHARAON,
             ChevalierFoudroye=CHEVALIER, SpectreOrage=SPECTRE, GolemTonnerre=GOLEM, WyverneOrage=wyverne(), RoiTempetes=ROI)
