"""Les dix miniatures 3D. Usage (depuis la racine du dépôt) :
blender -b --factory-startup --python miniatures/propositions_3d/scenes.py -- 1 5 10      (sans numéro : toutes)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *


def mine(y0=-8, y1=46, R=7.5, H=9, lanternes=((-4.2, 5, 6.2), (4.2, 13, 6.2), (-4.2, 21, 6.2)), cadres=(3, 10, 17, 25, 34),
         m=("roche", "roche2"), amb=("3A2470", .55), fond=5000, **k):
    monde(*amb)
    tunnel(y0, y1, R, H, m=m, **k)
    for y in cadres:
        cadre(y)
    for p in lanternes:
        lanterne(p, t=1.3, force=420)
    if fond:
        point((0, 30, 4), fond, "FF8A2A", 1)


def cristaux(liste, force=160):
    for x, y, z, t, c, axe in liste:
        touffe((x, y, z), t, "gem_" + c, 7, axe)
        point(V((x, y, z)) + V(axe) * t * .6 + V((-.6 if x > 0 else .6, -1.2, 0)), force * t / 2, GEMMES[c], .6)


def s1():
    """Pose héroïque, pioche sur l'épaule."""
    mine()
    rails(lambda t: (0, -6 + 50 * t, .1))
    m = Mineur((-.2, -1, 1.9), (0, 0, 12), expr="fier", tete=(0, 4, 4), g=(-1.25, -1.0, 1.75), cg=(-1, .2, -1),
               d=(1.45, -.75, .2), cd=(1, .7, 0), pg=(-.75, .1, -1.75), pd=(.75, -.2, -1.75))
    m.tient("g", (-.75, .35, .85), (1, .2, .9), .32, L=3.5, t=1.1)
    cristaux(((4.6, -1, -.1, 2.2, "vert", (-.2, 0, 1)), (5.4, 3, -.1, 2.8, "vert", (-.3, 0, 1)),
              (-5.6, 1, -.1, 2.2, "violet", (.2, 0, 1)), (-5, 7, -.1, 2.6, "violet", (.2, 0, 1))))
    etincelles(45, ((-5, 5), (-2, 10), (0, 7)), t=(.03, .07))
    eclairer((0, -1, 3.2), 2600)
    camera((1.5, -11.6, 2.6), (.1, 0, 3.55), 34, 3, (0, -1.7, 4), .4)
    rendre("01_heros", fog=("B0581E", 12, 55, .55))


def s2():
    """Le coffre au trésor."""
    mine(cadres=(5, 12, 20, 30), lanternes=((-4.4, 7, 6.2), (4.2, 14, 6.2)), m=("brune", "roche2"), amb=("4A2A50", .5))
    c = coffre(None, (1.75, -.6, 0), (0, 0, -32), 1.15, 112)
    tas(c, (0, -.1, 1.3), 1.65, 1.05, .85, 130, (.2, .36), .6)
    gemme((-.1, -.45, 2.35), .55, "gem_rouge", (20, 25, 0), c)
    point((1.7, -1.0, 3.7), 330, "FFB830", .5)
    point((.6, -2.2, 2.8), 110, "FFC040", .4)
    m = Mineur((-1.85, .1, 1.15), (0, 0, 30), expr="wow", tete=(8, 4, 4), g=(-1.15, -1.35, 1.9), cg=(-1, 0, -1), d=(1.15, -1.4, 1.15),
               cd=(1, 0, -.6), pg=(-.6, -.9, -1.05), pd=(.6, -.3, -1.05), buste=(6, 0, 0))
    for _ in range(26):
        x, y = random.uniform(-4.5, 5), random.uniform(-4, -1.8)
        piece((x, y, .08), rot=(random.uniform(-12, 12), random.uniform(-12, 12), 0), r=.28)
    for x, y, g in ((-.4, -2.7, "vert"), (3.6, -2.9, "bleu"), (-3.4, -2.2, "violet"), (.9, -3.2, "rouge")):
        gemme((x, y, .28), .36, "gem_" + g, (30, 20, 10))
    etincelles(70, ((-.5, 4), (-2, 1), (2, 7)), t=(.03, .075), dir=(0, 0, 1))
    eclairer((0, 0, 2.5), 1500)
    camera((-.2, -10.6, 3.6), (.15, 0, 2.55), 36, -2, (-1, -1.2, 3), .5)
    rendre("02_coffre", fog=("B0581E", 12, 50, .5), bloom=.6)


def s3():
    """Jackpot : assis sur un wagon qui déborde de gemmes."""
    mine(y0=-2, H=11, cadres=(6, 13, 21, 30))
    rails(lambda t: (3.2 - 10 * t ** 1.3 * 1.2, -7 + 46 * t, .1))
    cristaux(((5.8, 2, 0, 2.6, "cyan", (-.3, 0, 1)), (-5.8, 1, 0, 2.6, "violet", (.3, 0, 1))))
    w = wagon(None, (.4, -.6, .3), (0, 0, 24), 1.05)
    tas(w, (0, 0, 1.75), 1.5, 1.85, 1.05, 170, (.24, .46), .25)
    m = Mineur((.35, -.2, 3.45), (0, 0, 14), expr="joie", tete=(-4, -5, 0), g=(-1.9, -.5, 3.2), cg=(-1, .3, -.2),
               d=(1.85, -.5, 3.2), cd=(1, .3, -.2), pg=(-.75, -1.45, -.75), pd=(.8, -1.5, -.6), ech=.95)
    gemme(m.mains["g"] + V((-.15, -.1, 1.05)), .85, "gem_vert", (24, 10, 10), m.b)
    gemme(m.mains["d"] + V((.2, -.1, 1.2)), .85, "gem_rouge", (24, -10, 10), m.b)
    for _ in range(26):
        a = random.uniform(0, math.tau)
        p = (math.cos(a) * random.uniform(3, 5.5), random.uniform(-2, 2.5), random.uniform(1, 8))
        piece(p) if random.random() < .5 else gemme(p, random.uniform(.16, .34), "gem_" + random.choice(list(GEMMES)))
    etincelles(40, ((-5, 5), (-2, 8), (0, 8)), t=(.03, .07))
    eclairer((0, -.5, 4), 3400, r=9)
    camera((-.6, -13.6, 3.5), (.25, 0, 4.45), 33, 3, (0, -1.5, 4), .5)
    rendre("03_jackpot", fog=("8A3CA0", 12, 50, .5))


def nain(nom, pos, rot, ech):
    o = importer_fichier("blender/apercus/nains.glb", lambda n: n.startswith(nom + "_"))
    p = [x.matrix_world @ V(c) for x in o for c in x.bound_box if "_Corps_Bottes" in x.name]
    cx = (min(v.x for v in p) + max(v.x for v in p)) / 2
    e = vide(None, pos, (0, 0, rot), ech)
    for x in o:
        m = x.matrix_world.copy()
        x.parent = e
        x.matrix_parent_inverse = Matrix()
        x.matrix_basis = Matrix.Translation((-cx, 0, 0)) @ m
        x.color = (1, 0, 0, 1)
    return e


def s4():
    """La bande : le mineur et les quatre nains du village."""
    mine(R=10, H=10, cadres=(), lanternes=(), amb=("3A2470", .6), fond=0, t0=2, t1=3.6, y1=24)
    cadre(6, 8.5, 8.6, t=1)
    for x in (-6.2, 6.2):
        lanterne((x, 4.8, 7.2), t=1.5, force=520)
    touffe((0, 5.5, -.3), 10.5, "gem_vert", 11, ouvre=62)
    point((0, 2.2, 5), 1300, GEMMES["vert"], 1.5)
    nain("Gaspard", (-5.5, .6, 0), 14, .98)
    nain("Brom", (-3.0, -.6, 0), 8, .98)
    nain("Liesel", (3.0, -.6, 0), -8, .98)
    nain("Margot", (5.5, .6, 0), -14, .98)
    m = Mineur((0, -2.0, 1.75), (0, 0, 0), expr="joie", tete=(0, 3, 0), g=(-1.5, -.7, .25), cg=(-1, .6, 0), d=(1.75, -.6, 3.1),
               cd=(1, .2, -.4), pg=(-.6, .1, -1.7), pd=(.6, -.1, -1.7), ech=.82)
    m.tient("d", (.35, 0, 1), (1, .15, -.35), .4, L=3.0, t=.9)
    etincelles(40, ((-7, 7), (-2, 6), (0, 8)), t=(.03, .07))
    etincelles(30, ((-4, 4), (0, 5), (2, 9)), "lueur_vert", (.03, .08))
    surface((-6, -12, 6), (0, 0, 2.5), 1900, "FFD0A0", 4)
    surface((6, -12, 5), (0, 0, 2.5), 700, "FFB080", 4)
    surface((8, 4, 8), (0, -1, 3), 2600, "FFA030", 2)
    surface((-8, 4, 8), (0, -1, 3), 2600, "FF9030", 2)
    camera((0, -13.6, 2.5), (0, 0, 3.2), 34, 0, (0, -1.8, 3), .9)
    rendre("04_la_bande", fog=("4A2C90", 16, 45, .4))


def s5():
    """Dynamite : il sort du tunnel en courant devant l'explosion."""
    mine(cadres=(0,), lanternes=(), fond=0)
    rails(lambda t: (0, -8 + 40 * t, .1))
    explosion((2.2, 9, 5.4), 4.4, 120)
    point((0, 4.5, 4), 5000, "FF7A1C", 2)
    point((0, 8, 8), 2500, "FFA030", 2)
    m = Mineur((-1.5, -2.2, 2.35), (0, 0, 14), expr="peur", tete=(6, -5, -6), g=(-1.95, -.9, 2.4), cg=(-1, .4, -.4),
               d=(2.0, -1.3, 2.2), cd=(1, .5, -.4), pg=(-.6, -1.15, -.9), pd=(.6, 1.15, -1.0), buste=(14, 5, 0))
    e = vide(m.b, m.mains["d"] + V((.1, -.3, .9)), (10, 22, 0))
    dynamite(e, ech=.95)
    for _ in range(46):
        a, r, y = random.uniform(0, math.tau), random.uniform(2.6, 5.6), random.uniform(-5, 6)
        p = (r * math.cos(a), y, 3.6 + r * .75 * math.sin(a))
        if random.random() < .55:
            roc(p, random.uniform(.25, .8), random.choice(("roche", "brune")), [random.uniform(0, 360) for _ in range(3)])
        else:
            cristal(p, random.uniform(.5, 1.0), random.uniform(.15, .26), "gem_" + random.choice(("vert", "violet", "cyan")),
                    [random.uniform(0, 360) for _ in range(3)])
    for _ in range(70):
        d = V((random.gauss(0, 1), random.uniform(-2.2, -.6), random.gauss(0, .8))).normalized()
        p = V((0, 8, 5)) + d * random.uniform(5, 15)
        if V((p.x + 1.5, p.z - 3.8)).length > 2.6:
            s = random.uniform(.03, .07)
            bloc((s, s, random.uniform(.5, 1.8)), "trainee", mtx=repere(p, p + d, (1, 0, 0)), b=0)
    eclairer((-1.5, -2, 3.5), 3000, contre=3600)
    camera((.8, -12.4, 2.3), (.1, 0, 4.0), 31, -6, (0, -3, 4), .5)
    rendre("05_dynamite", fog=("FF7A20", 10, 40, .25), lisere=("FFA030", 1.3, (0, 1)), bloom=.45)


def s6():
    """Face au Titan de Cristal."""
    monde("2A2470", .4)
    tunnel(-8, 44, 17, 20, t0=3, t1=6, nb=20, pas=4)
    _, ob, _ = importer_mob("TitanCristal", (4.9, 13, -.4), (0, 0, -12), .66,
                 {"arm.L": (-8, -38, 0), "fore.L": (-22, 22, 0), "arm.R": (-8, 30, 0), "fore.R": (-22, -20, 0), "jaw": (16, 0, 0),
                  "head": (12, 0, 0)})
    aviver(ob, .1)
    point((4, 5, 13), 1500, "9A5CFF", 2)
    point((9, 8, 3), 1600, "5A8CFF", 2)
    surface((16, 24, 20), (5, 15, 9), 11000, "8A50FF", 4)
    surface((-9, 22, 18), (5, 15, 9), 14000, "FF8A30", 4)
    surface((-6, -6, 14), (5, 13, 10), 6000, "FFC8B0", 5)
    cristaux(((8.5, 1, -.2, 3.2, "violet", (-.3, 0, 1)), (-7.6, 5, -.2, 3.6, "violet", (.3, 0, 1)), (-10, 14, -.2, 6, "cyan", (.3, 0, 1)),
              (1.6, 3.5, -.2, 1.6, "cyan", (.1, 0, 1))), 260)
    m = Mineur((-3.1, -2.2, 1.85), (0, 0, 42), expr="rage", tete=(-2, 0, -14), g=(-1.1, -1.5, 1.7), cg=(-1, .2, -.8), d=(.9, -1.7, .9),
               cd=(1, 0, -.8), pg=(-.75, -.6, -1.65), pd=(.75, .5, -1.7), buste=(5, 0, 0))
    m.tient("g", (-.55, .1, 1), (.9, -.5, .5), .4, L=3.5, t=1.1)
    lanterne((-6.2, 1.4, 5.6), t=1.4, force=520)
    bloc((.5, .5, 8), "poutre", (-7, 1.8, 3.5))
    bloc((.4, .4, 2.4), "poutre", (-6.4, 1.6, 6.6), (0, 90, 0))
    etincelles(45, ((-8, 8), (-1, 10), (0, 12)), "lueur_violet", (.04, .12))
    etincelles(40, ((-7, 4), (-3, 6), (0, 7)), t=(.03, .07))
    eclairer((-3, -2, 3.2), 2400)
    camera((-.6, -13.0, 1.5), (1.0, 4, 5.6), 27, 4, (-3, -2.5, 4), .5)
    rendre("06_titan", fog=("4A30B0", 24, 64, .55), lisere_mob=("A070FF", .9, (0, 1)))


def s7():
    """Poursuite : la Reine Araignée derrière le wagon."""
    mine(R=11, H=11.5, cadres=(), lanternes=(), fond=0, amb=("3A2470", .7))
    cadre(2.5, 8.6, 10.2)
    lanterne((-6.4, 1.6, 8.0), t=1.4, force=600)
    lanterne((6.6, 1.6, 8.0), t=1.4, force=600)
    rails(lambda t: (-2.3 + 2.2 * math.sin(t * 2.2), -8 + 46 * t, .1))
    _, ob, _ = importer_mob("ReineAraignee", (4.1, 11.5, -.2), (4, 0, -14), .6,
                            {"leg0.L": (-38, -14, 0), "leg0.R": (-38, 14, 0), "fang.L": (-18, 0, 0), "fang.R": (-18, 0, 0)})
    aviver(ob, .3)
    point((2.4, 2.8, 6.2), 500, "FF5040", 1)
    surface((5.5, -3, 8), (3, 9, 6), 3600, "FFB090", 3)
    surface((0, 20, 16), (0, 12, 7), 9000, "FF5A20", 5)
    surface((-7, 2, 11), (0, 11, 6), 2400, "B080FF", 4)
    surface((7, 2, 11), (0, 11, 6), 2400, "B080FF", 4)
    w = wagon(None, (-2.3, -2.6, .55), (-5, 7, 22), 1.0)
    m = Mineur((0, .25, 2.05), (0, 0, 4), expr="peur", tete=(4, -4, -8), g=(-2.1, -.6, 2.7), cg=(-1, .3, -.3), d=(1.5, -1.0, 2.9),
               cd=(1, .3, -.3), jambes=False, parent=w, buste=(8, -4, 0))
    for _ in range(7):
        gemme((random.uniform(-.9, .9), random.uniform(-1.4, -.8), 2.05), random.uniform(.25, .4), "gem_" + random.choice(("vert", "cyan", "rouge")), parent=w)
    for s in (-1, 1):
        etincelles(34, ((-1.9 + s * 1.4 - .25, -1.9 + s * 1.4 + .25), (-3.5, 2), (.2, 1.6)), "trainee", (.02, .05), (s * .25, 1, .55), 9)
    for _ in range(34):
        a, r = random.uniform(-.2, math.pi + .2), random.uniform(4.6, 7)
        p = V((r * math.cos(a), random.uniform(-6, 6), 3 + r * math.sin(a)))
        s = random.uniform(.02, .05)
        bloc((s, s, random.uniform(1.5, 4)), "trainee", mtx=repere(p, p + V((0, 1, .05)), (1, 0, 0)), b=0)
    eclairer((-1.9, -2.5, 4), 2200)
    camera((.2, -13.2, 2.6), (.5, 0, 4.9), 29, -6, (-1.9, -3.6, 4), .5)
    rendre("07_araignee", fog=("7A2C80", 26, 60, .45), lisere_mob=("FF5030", .9, (0, 1)))


def s8():
    """Rodéo : le mineur monte la chèvre, appâtée par un diamant."""
    mine(y0=-2, H=11, cadres=(6, 13, 21, 30))
    rails(lambda t: (-6 + 4 * t, -2 + 46 * t, .1))
    cristaux(((6.2, 3, 0, 2.8, "rose", (-.3, 0, 1)), (-6, 2, 0, 2.6, "violet", (.3, 0, 1))))
    e = vide(None, (-.3, -.8, 1.15), (0, 0, 0), 1.5)
    o = importer_fichier("assets/Chevre.fbx", lambda n: n.startswith("Chevre1"))
    p = [x.matrix_world @ V(c) for x in o for c in x.bound_box]
    ctr = V(((min(v.x for v in p) + max(v.x for v in p)) / 2, (min(v.y for v in p) + max(v.y for v in p)) / 2, 0))
    r = vide(e, (0, 0, 0), (-20, 0, 0))
    r.rotation_euler = (Euler((0, 0, math.radians(52))).to_matrix() @ Euler((math.radians(-20), 0, 0)).to_matrix()).to_euler()
    for x in o:
        m = x.matrix_world.copy()
        x.parent = r
        x.matrix_parent_inverse = Matrix()
        x.matrix_basis = Matrix.Translation(-ctr) @ m
        x.color = (1, 0, 0, 1)
    m = Mineur((0, .25, 2.55), (0, 0, 0), expr="joie", tete=(0, 5, -26), g=(-1.7, -.3, 3.1), cg=(-1, .2, -.2), d=(1.2, -1.6, 1.3),
               cd=(1, 0, -.7), pg=(-1.05, -.35, -1.2), pd=(1.05, -.35, -1.2), parent=r, ech=.62, buste=(10, 0, 0))
    a = m.mains["d"]
    b = a + V((.3, -3.5, -.35))
    bloc((.13, .13, (b - a).length + 1), "bois", parent=m.b, mtx=repere(a, b, (1, 0, 0)), b=.03)
    bloc((.03, .03, 1.3), "fil", b + V((0, -.35, -.5)), parent=m.b, b=0)
    gemme(b + V((0, -.35, -1.5)), .62, "gem_cyan", (0, 12, 0), m.b)
    for _ in range(26):
        s = random.uniform(.12, .38)
        roc((random.uniform(-3, 4), random.uniform(-2.5, 1.5), random.uniform(.1, 1.2)), s, "brune", [random.uniform(0, 360) for _ in range(3)])
    etincelles(45, ((-5, 5), (-2, 8), (0, 8)), t=(.03, .07))
    for _ in range(22):
        q = V((random.uniform(-8, -2.4), random.uniform(1.5, 5), random.uniform(.6, 7)))
        s = random.uniform(.02, .05)
        bloc((s, s, random.uniform(1.2, 3)), "trainee", mtx=repere(q, q + V((1, -.75, .1)), (0, 0, 1)), b=0)
    eclairer((0, -.5, 4), 3600, r=9)
    camera((1.0, -14.2, 2.9), (.9, 0, 4.15), 33, -4, (0, -1.5, 4), .5)
    rendre("08_rodeo_chevre", fog=("8A3CA0", 12, 50, .5))


def s9():
    """Surf sur une vague de lave, le Seigneur de Braise derrière."""
    monde("3A1A50", .6)
    tunnel(-6, 46, 18, 20, t0=3, t1=6, nb=20, pas=4, sol=False)
    bm = bmesh.new()
    nx, ny = 130, 110
    g = []
    for i in range(nx + 1):
        li = []
        for j in range(ny + 1):
            x, v = -20 + 40 * i / nx, j / ny
            # profil de la vague : plat devant, puis lèvre enroulée à gauche
            k = math.exp(-((x + 5.5) / 5.2) ** 2)
            y, z = -11 + 44 * v, 0
            s = min(max((v - .24) / .16, 0), 1)
            s = s * s * (3 - 2 * s)
            z += 5.2 * k * s * math.exp(-max(v - .4, 0) * 5)
            y -= 2.6 * k * s * s * math.exp(-((v - .40) / .06) ** 2)
            z += .28 * math.sin(x * .9 + y * .6) * math.cos(y * .8 - x * .3) + .12 * math.sin(x * 2.3 + 1) * math.sin(y * 2.1)
            li.append(bm.verts.new((x, y, z)))
        g.append(li)
    for i in range(nx):
        for j in range(ny):
            bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
    maille(bm, ("lave_v",), None, "lave", (0, 0, 0), (0, 0, 0), True)
    _, ob, _ = importer_mob("SeigneurBraise", (7.2, 18, -3), (0, 0, -16), .74,
                 {"arm.L": (-30, -100, 0), "fore.L": (-35, 0, 0), "arm.R": (-30, 100, 0), "fore.R": (-35, 0, 0), "jaw": (16, 0, 0), "head": (8, 0, 0)})
    aviver(ob, .4)
    surface((-6, -2, 16), (6, 18, 9), 16000, "FFB080", 5)
    surface((17, 26, 18), (6, 18, 9), 14000, "FF6020", 4)
    surface((-6, 28, 18), (6, 18, 9), 14000, "A060FF", 4)
    point((5, 8, 1.5), 2600, "FF5A10", 2)
    b = vide(None, (-1.3, -2.2, 1.5), (-6, 13, 62))
    for i in range(5):
        bloc((.62, 5.8 - abs(i - 2) * .6, .24), "planche", ((i - 2) * .62, 0, 0), parent=b, b=.05)
    for y in (-1.6, 1.6):
        bloc((3.2, .3, .32), "fer", (0, y, 0), parent=b, b=.05)
        for x in (-1.3, 1.3):
            boule(.1, "laiton", (x, y, .16), b)
    m = Mineur((.25, 0, 2.0), (0, -4, -42), expr="joie", tete=(0, -6, -6), g=(-2.2, -.3, 2.0), cg=(-.5, .3, -1), d=(2.2, -.5, 2.0),
               cd=(.5, .3, -1), pg=(-.75, .65, -1.5), pd=(.75, -.65, -1.5), buste=(6, -10, 0), parent=b)
    m.tient("d", (.45, -.1, 1), (1, 0, -.4), .3, L=3.2, t=1.0)
    for _ in range(60):
        a = random.uniform(0, math.tau)
        boule(random.uniform(.03, .1), "feu2", (-1.8 + 3.4 * math.cos(a) * random.uniform(.5, 1.3), random.uniform(-4, 0), .9 + abs(math.sin(a)) * random.uniform(.2, 2.6)))
    etincelles(90, ((-9, 9), (-3, 10), (0, 11)), t=(.03, .09))
    point((-2, -4.5, .9), 200, "FF7A20", .8)
    eclairer((-1.4, -2.2, 4), 1500, contre=2000, cote=1, contre_rgb=("FFA030", "FF6020"))
    camera((.2, -13.4, 2.8), (1.0, 3, 4.6), 28, 5, (-1.4, -3, 4), .5)
    rendre("09_surf_lave", fog=("8A2A70", 16, 60, .5), lisere_mob=("FF7020", .9, (0, 1)), bloom=.4, sat=1.1)


def s10():
    """Wagon-fusée au-dessus du gouffre."""
    monde("3A2480", .7)
    tunnel(4, 60, 19, 20, t0=3, t1=6.5, nb=20, pas=4, sol=False)
    # looping en arrière-plan
    rails(lambda t: (-10 + 6.5 * math.sin(math.tau * t) + 3 * t, 20 + 4 * t, 6.5 - 6.5 * math.cos(math.tau * t)), 2.4, 1.2)
    # voie brisée d'où il a sauté
    rails(lambda t: (11.5 - 5.2 * t, 8 - 5.5 * t, -1.6 + 1.9 * t * t), 2.5, 1.0, 30)
    for x, y in ((10.5, 7), (7.8, 4.4)):
        bloc((.7, .7, 12), "poutre", (x, y, -7.6))
    for i in range(30):
        x, y = random.uniform(-17, 17), random.uniform(6, 34)
        c = random.choice(("violet", "cyan", "rose", "vert"))
        touffe((x, y, -8 + random.uniform(-1, 1)), random.uniform(3, 6.5), "gem_" + c, 6)
    for x, y, c in ((-9, 12, "cyan"), (8, 12, "rose"), (0, 18, "violet"), (-4, 8, "violet"), (12, 24, "vert")):
        point((x, y, -2.5), 4200, GEMMES[c], 2)
    w = wagon(None, (-.6, -1.2, 1.2), (0, 0, 0), 1.0)
    w.rotation_euler = (Euler((0, 0, math.radians(-38))).to_matrix() @ Euler((math.radians(-22), math.radians(-8), 0)).to_matrix()).to_euler()
    for s in (-1, 1):
        f = vide(w, (s * 1.98, .6, 1.35), (90, 0, 0))
        cyl(.42, 2.6, "rouge", (0, 0, 0), parent=f)
        cyl(.42, .9, "laiton", (0, 0, 1.75), parent=f, r2=.06)
        for z in (-.9, .9):
            cyl(.46, .18, "laiton", (0, 0, z), parent=f)
        cyl(.5, .45, "fer", (0, 0, -1.5), parent=f, r2=.34)
        for a in range(3):
            bloc((.08, .7, .8), "fer", (math.sin(a * 2.1) * .55, math.cos(a * 2.1) * .55, -1.1), (0, 0, -a * 120), f, .03)
        for L, r, c in ((3.4, .36, "feu3"), (2.5, .30, "feu2"), (1.6, .22, "feu1")):
            cyl(.02, L, c, (0, 0, -1.7 - L / 2), parent=f, r2=r, b=0)
        for i in range(12):
            boule(random.uniform(.2, .5) * (1 + i * .07), "feu3" if i < 3 else "fumee",
                  (random.uniform(-.3, .3) * i * .25, random.uniform(-.3, .3) * i * .25, -4.4 - i * .55), f)
        point((s * 2.4, 3.6, 1.2), 420, "FF8A20", .4, w)
    m = Mineur((0, .1, 2.05), (0, 0, 8), expr="joie", tete=(6, 5, 22), g=(-1.95, -.6, 3.0), cg=(-1, .3, -.2), d=(2.3, -.2, 2.7),
               cd=(1, .2, -.5), jambes=False, parent=w, buste=(-6, 0, 0))
    m.tient("g", (-.35, .2, 1), (1, .1, .3), .32, L=3.1, t=1.0)
    for _ in range(9):
        gemme((random.uniform(-.9, .9), random.uniform(-1.4, -.7), 2.1), random.uniform(.25, .4), "gem_" + random.choice(("vert", "cyan", "rouge", "or")), parent=w)
    for _ in range(16):
        gemme((random.uniform(-2, 6), random.uniform(-2, 3), random.uniform(-2.5, 5)), random.uniform(.14, .32), "gem_" + random.choice(list(GEMMES)))
    for _ in range(14):
        roc((random.uniform(3.5, 7.5), random.uniform(0, 3), random.uniform(-3.5, 1)), random.uniform(.2, .6), "brune", [random.uniform(0, 360) for _ in range(3)])
    surface((4, 20, 22), (0, 24, 6), 12000, "FF9A40", 5)
    etincelles(70, ((-9, 9), (-2, 12), (-4, 10)), t=(.03, .09))
    eclairer((-.6, -1.2, 3.6), 2600, r=9)
    camera((-1.2, -13, 1.7), (.5, 0, 3.0), 31, -5, (-.8, -3, 3.5), .5)
    rendre("10_wagon_fusee", fog=("6A34C0", 16, 65, .5))


if __name__ == "__main__":
    n = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for i in (n or range(1, 11)):
        vider()
        random.seed(int(i) * 7)
        globals()[f"s{i}"]()
