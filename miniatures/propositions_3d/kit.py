"""Boîte à outils des miniatures 3D : mineur articulé, décor de mine, lumières, rendu et finition.
Repère Blender : z en haut, les personnages regardent vers -y (la caméra est du côté -y)."""
import bpy, bmesh, math, random, os, tempfile
import numpy as np
from mathutils import Vector as V, Matrix, Euler, Quaternion

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.dirname(os.path.dirname(ICI))
TMP = os.environ.get("MINI_TMP", os.path.join(tempfile.gettempdir(), "miniatures_jeu_mine"))
_mats = {}
_rocs = {}


def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    _rocs.clear()


def rvb(c):
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) if isinstance(c, str) else c


def lin(c):
    return tuple((v / 255 / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in rvb(c))


# ---------------------------------------------------------------- matières
def mat(nom, rgb, rug=.6, metal=0., emis=0., var=.25, ech=1.6, bois=False):
    if nom in _mats:
        return _mats[nom]
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    c = lin(rgb)
    b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = ech
    n.inputs["Detail"].default_value = 5 if bois else 3
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    oi = nt.nodes.new("ShaderNodeObjectInfo")
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    if bois:
        mp.inputs["Scale"].default_value = bois
    nt.links.new(oi.outputs["Random"], mp.inputs["Location"])
    nt.links.new(mp.outputs["Vector"], n.inputs["Vector"])
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].position = .3
    r.color_ramp.elements[1].position = .7
    r.color_ramp.elements[0].color = (*[v * (1 - var) for v in c], 1)
    r.color_ramp.elements[1].color = (*[min(1, v * (1 + var)) for v in c], 1)
    nt.links.new(n.outputs["Fac"], r.inputs["Fac"])
    nt.links.new(r.outputs["Color"], b.inputs["Base Color"])
    if emis:
        nt.links.new(r.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emis
    _mats[nom] = m
    return m


def clair(c, f=1.35, p=18):
    return tuple(min(255, v * f + p) for v in rvb(c))


PAL = {  # nom: (couleur, rugosité, métal, émission, options)
    "peau": ("F0A06A", .55, 0, 0, dict(var=.06)),
    "chemise": ("C29A66", .75, 0, 0, dict(var=.10)),
    "salopette": ("34455C", .7, 0, 0, dict(var=.14)),
    "cuir": ("6E3420", .55, 0, 0, dict(var=.18)),
    "gant": ("7A3A22", .6, 0, 0, dict(var=.15)),
    "ceinture": ("4A2818", .5, 0, 0, dict(var=.15)),
    "botte": ("3A2018", .5, 0, 0, dict(var=.15)),
    "casque": ("35343E", .36, .45, 0, dict(var=.15)),
    "fer": ("3C3C4A", .34, .6, 0, dict(var=.2)),
    "acier": ("9AA0B2", .28, .8, 0, dict(var=.15)),
    "laiton": ("E8A02C", .28, .75, 0, dict(var=.12)),
    "or": ("FFB420", .22, .8, 0, dict(var=.12)),
    "bois": ("8A4A24", .6, 0, 0, dict(var=.4, ech=2.2, bois=(5, 5, .5))),
    "planche": ("7E3A22", .6, 0, 0, dict(var=.35, ech=2, bois=(.5, 5, 5))),
    "poutre": ("8C4C22", .65, 0, 0, dict(var=.4, ech=1.4, bois=(3, 3, .4))),
    "roche": ("5C3F92", .85, 0, 0, dict(var=.4, ech=.9)),
    "roche2": ("443074", .85, 0, 0, dict(var=.4, ech=.9)),
    "brune": ("6A5048", .85, 0, 0, dict(var=.4, ech=.9)),
    "noir": ("1C1014", .4, 0, 0, dict(var=0)),
    "blanc": ("FFFFFF", .4, 0, .5, dict(var=0)),
    "bouche": ("5E1418", .6, 0, 0, dict(var=0)),
    "langue": ("E8606A", .5, 0, 0, dict(var=0)),
    "joue": ("EC7E52", .6, 0, 0, dict(var=0)),
    "lampe": ("FFD870", .4, 0, 9, dict(var=.1)),
    "etincelle": ("FFB040", .4, 0, 25, dict(var=.2)),
    "trainee": ("FFA030", .4, 0, 7, dict(var=.3)),
    "lave": ("FF6A10", .4, 0, 5, dict(var=.75, ech=.55)),
    "lave_v": ("FF6A10", .4, 0, 2.6, dict(var=.8, ech=.5)),
    "rouge": ("C8201C", .5, 0, 0, dict(var=.12)),
    "feu1": ("FFE070", .5, 0, 14, dict(var=.15)),
    "feu2": ("FF8A1C", .5, 0, 6, dict(var=.4)),
    "feu3": ("F0480C", .5, 0, 2.4, dict(var=.5)),
    "fumee": ("4A3048", .9, 0, .04, dict(var=.4)),
    "fil": ("E8D8C0", .6, 0, .3, dict(var=0)),
    "papier": ("F4DDA8", .7, 0, 0, dict(var=.08)),
}
GEMMES = {"vert": "18E04A", "rouge": "F01840", "bleu": "1E7CFF", "violet": "9A3CFF", "cyan": "30E0FF", "or": "FFB010",
          "rose": "FF4AC0"}


def M(n):
    if n.startswith("gem_"):
        return mat(n, GEMMES[n[4:]], .1, 0, .4, var=.5, ech=1.1)
    if n.startswith("lueur_"):
        return mat(n, GEMMES[n[6:]], .2, 0, 6, var=.2)
    if n.endswith("+"):
        c, r, me, e, o = PAL[n[:-1]]
        return mat(n, clair(c), max(.2, r - .12), me, e, **o)
    c, r, me, e, o = PAL[n]
    neuf = n not in _mats
    m = mat(n, c, r, me, e, **o)
    if neuf and n == "lave_v":  # croûte sombre veinée de jaune
        rampe = next(x for x in m.node_tree.nodes if x.type == "VALTORGB").color_ramp
        rampe.elements[0].position, rampe.elements[0].color = .36, (*lin("5A0E06"), 1)
        rampe.elements[1].position, rampe.elements[1].color = .68, (*lin("FFC030"), 1)
        rampe.elements.new(.52).color = (*lin("F04A08"), 1)
    return m


# ---------------------------------------------------------------- géométrie
def lier(nom, me, parent=None):
    o = bpy.data.objects.new(nom, me)
    bpy.context.scene.collection.objects.link(o)
    if parent:
        o.parent = parent
    o.color = (1, 0, 0, 1) if parent and parent.get("perso") else (0, 0, 0, 1)
    return o


def vide(parent=None, pos=(0, 0, 0), rot=(0, 0, 0), ech=1, perso=False):
    e = bpy.data.objects.new("vide", None)
    bpy.context.scene.collection.objects.link(e)
    if parent:
        e.parent = parent
    e.location = pos
    e.rotation_euler = [math.radians(a) for a in rot]
    e.scale = (ech,) * 3
    if perso or (parent and parent.get("perso")):
        e["perso"] = 1
    return e


def maille(bm, noms, parent, nom, pos, rot, lisse=False):
    me = bpy.data.meshes.new(nom)
    bm.to_mesh(me)
    bm.free()
    for m in noms:
        me.materials.append(M(m))
    if lisse:
        for p in me.polygons:
            p.use_smooth = True
    o = lier(nom, me, parent)
    o.location = pos
    o.rotation_euler = [math.radians(a) for a in rot]
    return o


def duo(m):
    return (m, m + "+") if m in PAL else (m,)


def bloc(t, m, pos=(0, 0, 0), rot=(0, 0, 0), parent=None, b=.06, haut=1, mtx=None, seg=2):
    """Pavé aux arêtes adoucies ; les arêtes prennent une teinte plus claire (effet peint)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = haut if v.co.z > 0 else 1
        v.co = V((v.co.x * t[0] * k, v.co.y * t[1] * k, v.co.z * t[2]))
    o = maille(bm, duo(m), parent, "bloc", pos, rot)
    if mtx:
        o.matrix_local = mtx
    if b:
        md = o.modifiers.new("b", "BEVEL")
        md.width = min(b, min(t) * .35)
        md.segments = seg
        if m in PAL:
            md.material = 1
    return o


def forme(pts, ep, m, pos=(0, 0, 0), rot=(0, 0, 0), parent=None):
    """Polygone plat (plan xz, face vers -y), épaisseur ep."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, 0, z)) for x, z in pts])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in r["geom"]:
        if isinstance(v, bmesh.types.BMVert):
            v.co.y -= ep
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return maille(bm, (m,), parent, "forme", pos, rot)


def ellipse(a, b, n=28):
    return [(a * math.cos(math.tau * i / n), b * math.sin(math.tau * i / n)) for i in range(n)]


def cyl(r, h, m, pos=(0, 0, 0), rot=(0, 0, 0), parent=None, n=24, r2=None, b=.03, lisse=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h)
    o = maille(bm, duo(m), parent, "cyl", pos, rot)
    if lisse:
        for p in o.data.polygons:
            p.use_smooth = len(p.vertices) == 4
    if b:
        md = o.modifiers.new("b", "BEVEL")
        md.width = b
        md.segments = 2
        md.limit_method = "ANGLE"
        md.material = 1 if m in PAL else -1
    return o


def boule(r, m, pos=(0, 0, 0), parent=None, ech=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=r)
    o = maille(bm, (m,), parent, "boule", pos, (0, 0, 0), True)
    o.scale = ech
    return o


def repere(a, b, cote):
    """Matrice centrée entre a et b, z le long de ab, x proche de « cote »."""
    a, b = V(a), V(b)
    z = (b - a).normalized()
    x = V(cote) - V(cote).dot(z) * z
    if x.length < 1e-3:
        x = z.orthogonal()
    x.normalize()
    y = z.cross(x)
    return Matrix.Translation((a + b) / 2) @ Matrix((x, y, z)).transposed().to_4x4()


def coude(a, c, l1, l2, pole):
    a, c = V(a), V(c)
    d = c - a
    L = max(min(d.length, (l1 + l2) * .995), abs(l1 - l2) * 1.05 + .05)
    u = d.normalized()
    k = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    h = math.sqrt(max(0, l1 * l1 - k * k))
    p = V(pole) - V(pole).dot(u) * u
    p = p.normalized() if p.length > 1e-4 else u.orthogonal().normalized()
    return a + u * k + p * h, a + u * L


# ---------------------------------------------------------------- mineur
def visage(T, expr):
    """Visage peint sur la face avant de la tête."""
    g = vide(T, (0, -.708, 0))
    peur = expr in ("peur", "wow")
    for s in (-1, 1):
        x = s * .31
        if peur:
            forme(ellipse(.19, .24), .012, "blanc", (x, 0, .80), parent=g)
            forme(ellipse(.085, .12), .02, "noir", (x + .02, 0, .80), parent=g)
            forme(ellipse(.03, .04), .026, "blanc", (x - .01, 0, .85), parent=g)
        else:
            forme(ellipse(.095, .165), .014, "noir", (x, 0, .80), parent=g)
            forme(ellipse(.036, .05), .022, "blanc", (x - .025, 0, .87), parent=g)
        a = {"joie": -6, "rage": 20, "peur": -20, "wow": -10, "fier": 10}[expr]
        z = {"joie": 1.08, "rage": 1.04, "peur": 1.14, "wow": 1.15, "fier": 1.06}[expr]
        br = [(-.2, -.03), (-.1, .04), (.02, .065), (.17, .03), (.2, -.02), (.02, .0), (-.1, -.015)]
        if s < 0:
            br = [(-p, q) for p, q in br][::-1]
        forme(br, .03, "cuir", (x, 0, z), (0, -s * a, 0), g)
        forme(ellipse(.13, .075), .004, "joue", (s * .52, 0, .50), parent=g)
    if expr == "peur":
        forme([(-.26, -.14), (-.2, .08), (-.07, .15), (.08, .15), (.2, .08), (.27, -.14), (.12, -.19), (-.12, -.19)],
              .012, "bouche", (0, 0, .33), parent=g)
        forme([(-.17, .085), (-.07, .13), (.07, .13), (.17, .085)], .02, "blanc", (0, 0, .33), parent=g)
        forme([(-.15, -.15), (-.08, -.06), (.08, -.06), (.15, -.15)], .018, "langue", (0, 0, .33), parent=g)
    elif expr == "wow":
        forme(ellipse(.17, .22), .012, "bouche", (0, 0, .32), parent=g)
        forme(ellipse(.10, .07), .018, "langue", (0, 0, .2), parent=g)
    else:
        L, H = (.34, .34) if expr != "fier" else (.32, .24)
        d = [(-L, 0)] + [(-L * math.cos(math.pi * i / 20), -H * math.sin(math.pi * i / 20)) for i in range(1, 20)] + [(L, 0)]
        d += [(L * .5, -.03), (0, -.04), (-L * .5, -.03)]
        c = vide(g, (.02, 0, .5), (0, -4, 0))
        forme(d, .012, "bouche", parent=c)
        forme([(-L * .88, -.012), (-L * .5, -.035), (0, -.045), (L * .5, -.035), (L * .88, -.012), (L * .8, -.09),
               (0, -.115), (-L * .8, -.09)], .02, "blanc", parent=c)
        forme([(x * .55, z * .35 - H * .62) for x, z in ellipse(L, H)], .017, "langue", parent=c)


def casque(T):
    c = vide(T, (0, 0, 1.28))
    bloc((1.92, 1.95, .15), "casque", (0, -.02, 0), parent=c, b=.05)
    bloc((1.6, 1.58, .52), "casque", (0, 0, .3), parent=c, b=.07, haut=.95)
    bloc((1.3, 1.3, .2), "casque", (0, 0, .62), parent=c, b=.06, haut=.93)
    bloc((.46, 1.66, .13), "casque", (0, 0, .70), parent=c, b=.04)
    for s in (-1, 1):
        bloc((.08, 1.62, .14), "fer", (s * .78, 0, .15), parent=c, b=.02)
        for x, z in ((s * .66, .16), (s * .60, .42)):
            boule(.055, "acier", (x, -.79, z), c, (1, .5, 1))
        bloc((.12, .16, .3), "laiton", (s * .42, -.84, .30), parent=c, b=.03)
    bloc((.74, .2, .56), "laiton", (0, -.84, .30), parent=c, b=.07)
    bloc((.58, .1, .42), "fer", (0, -.92, .30), parent=c, b=.04)
    forme(ellipse(.235, .165), .05, "lampe", (0, -.965, .30), parent=c)


class Mineur:
    """Origine aux hanches. Côtés à l'écran : g = -x, d = +x. Mains et pieds : positions locales."""
    EP, HA = 1.28, 1.42  # écart et hauteur des épaules

    def __init__(s, pos=(0, 0, 0), rot=(0, 0, 0), ech=1, expr="joie", tete=(0, 0, 0), g=(-1.7, -.6, -.3), d=(1.7, -.6, -.3),
                 cg=(-1, .6, -.6), cd=(1, .6, -.6), pg=(-.55, 0, -1.7), pd=(.55, 0, -1.7), gg=(0, -1, 0), gd=(0, -1, 0),
                 parent=None, buste=(0, 0, 0), jambes=True):
        s.r = vide(parent, pos, rot, ech, perso=True)
        B = s.b = vide(s.r, (0, 0, 0), buste)
        bloc((1.78, 1.0, 1.0), "salopette", (0, 0, .42), parent=B, b=.08)
        bloc((1.82, 1.02, .95), "chemise", (0, 0, 1.33), parent=B, b=.1, haut=.96)
        bloc((1.18, .12, .86), "salopette", (0, -.52, 1.12), parent=B, b=.05)
        bloc((.62, .06, .36), "salopette", (0, -.60, 1.10), parent=B, b=.04)
        for x in (-1, 1):
            bloc((.2, .07, .62), "cuir", (x * .52, -.545, 1.55), (6, x * 4, 0), B, .025)
            bloc((.2, 1.06, .07), "cuir", (x * .54, 0, 1.83), parent=B, b=.025)
            bloc((.2, .07, 1.2), "cuir", (x * .54, .53, 1.3), parent=B, b=.025)
            bloc((.29, .07, .25), "laiton", (x * .49, -.615, 1.36), parent=B, b=.03)
            bloc((.15, .08, .12), "cuir", (x * .49, -.63, 1.36), parent=B, b=.01)
            forme([(0, 0), (x * .40, .0), (x * .30, -.22), (x * .12, -.3)][::x], .05, "chemise+", (0, -.54, 1.86),
                  (-12, 0, 0), B)
        bloc((1.86, 1.08, .22), "ceinture", (0, 0, .02), parent=B, b=.04)
        bloc((.44, .1, .34), "laiton", (0, -.56, .02), parent=B, b=.04)
        bloc((.26, .1, .18), "ceinture", (0, -.58, .02), parent=B, b=.02)
        bloc((.34, .24, .4), "cuir", (-.68, -.6, -.06), parent=B, b=.06)
        T = s.t = vide(B, (0, -.02, 1.86), tete)
        bloc((1.5, 1.42, 1.38), "peau", (0, 0, .69), parent=T, b=.07, seg=3)
        visage(T, expr)
        casque(T)
        s.mains = {}
        for nom, x, main, pole, dos in (("g", -1, g, cg, gg), ("d", 1, d, cd, gd)):
            s._bras(nom, x, V(main), V(pole), V(dos))
        for x, p in ((-1, pg), (1, pd)) if jambes else ():
            a = V((x * .46, 0, -.02))
            k, f = coude(a, p, .9, .9, (x * .15, -1, 0))
            m = repere(k, f, (1, 0, 0))
            bloc((.86, .9, (k - a).length + .28), "salopette", parent=s.r, mtx=repere(a, k, (1, 0, 0)), b=.07)
            bloc((.82, .86, (f - k).length + .1), "salopette", parent=s.r, mtx=m, b=.07)
            y, z = m.to_3x3() @ V((0, 1, 0)), m.to_3x3() @ V((0, 0, 1))
            av = -y if y.y > 0 else y
            for dec, t in ((z * .12, (.94, .98, .5)), (z * .2 + av * .26, (.92, 1.3, .34))):
                q = m.copy()
                q.translation = f + dec
                bloc(t, "botte", parent=s.r, mtx=q, b=.08)

    def _bras(s, nom, x, main, pole, dos):
        a = V((x * s.EP, 0, s.HA))
        k, h = coude(a, main, 1.15, 1.25, pole)
        B = s.b
        u = (h - k).normalized()
        bloc((.94, .96, (k - a).length + .62), "chemise", parent=B, mtx=repere(a, k, (0, -1, 0)), b=.1)
        for p, q, t, m, b in ((-.12, .5, .88, "chemise", .09), (.42, .56, .95, "chemise", .05), (.56, .86, .96, "gant", .06),
                              (.8, 1.5, .9, "gant", .12)):
            bloc((t, t + .02, q - p + .04), m, parent=B, mtx=repere(k + u * p, k + u * q, dos), b=b)
        s.mains[nom] = k + u * 1.15

    def tient(s, cote, dir, tranchant=(1, 0, 0), prise=.35, **k):
        """Pioche dans la main : dir = direction manche → tête."""
        p = s.mains[cote]
        e = vide(s.b)
        m = repere(p, p + V(dir), tranchant)
        m.translation = p - V(dir).normalized() * prise * k.get("L", 3.4)
        e.matrix_local = m
        pioche(e, **k)
        return e


def pioche(p, L=3.4, t=1., tete="fer", tranche="acier", manche="bois"):
    """Manche sur z, pointes sur ±x."""
    bloc((.26 * t, .3 * t, L), manche, (0, 0, L / 2), parent=p, b=.05)
    for z in (.12, .3, .48):
        bloc((.31 * t, .35 * t, .12), "cuir", (0, 0, L * z * .6 + .05), parent=p, b=.03)
    bloc((.62 * t, .56 * t, .66 * t), tete, (0, 0, L), parent=p, b=.07)
    bloc((.72 * t, .66 * t, .14 * t), "laiton", (0, 0, L - .36 * t), parent=p, b=.03)
    for s in (-1, 1):
        boule(.12 * t, "laiton", (0, s * .29 * t, L), p, (1, .5, 1))
    n = 9
    for s in (-1, 1):
        for mt, dz, ep in ((tete, 0, .36), (tranche, -.17, .25)):
            bm = bmesh.new()
            an = []
            for i in range(n + 1):
                u = i / n
                a = u * 1.02
                x, z = 2.15 * math.sin(a) * t, (-1.9 * (1 - math.cos(a)) + dz * (1 - u)) * t
                w = (.5 * (1 - u) ** .75 + .015) * t
                d = ep * (1 - u * .8) * t / 2
                nx, nz = math.sin(a) * .9, math.cos(a)
                an.append([bm.verts.new((s * (x + nx * q * w / 2 + .2 * t), r * d, L + z + nz * q * w / 2))
                           for q, r in ((-1, -1), (-1, 1), (1, 1), (1, -1))])
            for i in range(n):
                for j in range(4):
                    bm.faces.new((an[i][j], an[i][(j + 1) % 4], an[i + 1][(j + 1) % 4], an[i + 1][j]))
            bm.faces.new(an[0])
            bm.faces.new(an[-1])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            o = maille(bm, duo(mt), p, "pointe", (0, 0, 0), (0, 0, 0))
            md = o.modifiers.new("b", "BEVEL")
            md.width = .03
            md.segments = 2
            md.limit_method = "ANGLE"
            md.angle_limit = math.radians(40)
            if mt in PAL:
                md.material = 1


# ---------------------------------------------------------------- accessoires
def cristal(pos, h, r, m, rot=(0, 0, 0), parent=None, n=6):
    bm = bmesh.new()
    tw = random.uniform(0, 1)
    an = [[bm.verts.new((r * k * math.cos(tw + math.tau * i / n), r * k * math.sin(tw + math.tau * i / n), z))
           for i in range(n)] for z, k in ((-.1 * h, .8), (.62 * h, 1))]
    p = bm.verts.new((r * .15, 0, h))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((an[0][i], an[0][j], an[1][j], an[1][i]))
        bm.faces.new((an[1][i], an[1][j], p))
    bm.faces.new(an[0][::-1])
    return maille(bm, (m,), parent, "cristal", pos, rot)


def touffe(pos, t, m, n=6, axe=(0, 0, 1), parent=None, ouvre=45):
    e = vide(parent, pos)
    e.rotation_mode = "QUATERNION"
    e.rotation_quaternion = V((0, 0, 1)).rotation_difference(V(axe))
    for i in range(n):
        k = 1 if i == 0 else random.uniform(.4, .8)
        cristal((0, 0, 0), t * k, t * .17 * (k + .25), m,
                (0, 0 if i == 0 else random.uniform(18, ouvre), random.uniform(0, 360)), e)
    return e


def gemme(pos, r, m, rot=None, parent=None):
    """Gemme taillée (brillant)."""
    bm = bmesh.new()
    n = 8
    A = [bm.verts.new((r * .6 * math.cos(math.tau * i / n), r * .6 * math.sin(math.tau * i / n), r * .48)) for i in range(n)]
    B = [bm.verts.new((r * math.cos(math.tau * (i + .5) / n), r * math.sin(math.tau * (i + .5) / n), r * .12)) for i in range(n)]
    p = bm.verts.new((0, 0, -r * .95))
    bm.faces.new(A)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((A[i], B[i], A[j]))
        bm.faces.new((A[j], B[i], B[j]))
        bm.faces.new((B[i], p, B[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return maille(bm, (m,), parent, "gemme", pos, rot or [random.uniform(0, 360) for _ in range(3)])


def piece(pos, parent=None, rot=None, r=.24):
    return cyl(r, .08, "or", pos, rot or [random.uniform(0, 360) for _ in range(3)], parent, 16, b=.02)


def lanterne(pos, parent=None, t=1., force=120):
    e = vide(parent, pos, ech=t)
    bloc((.5, .5, .12), "fer", (0, 0, -.1), parent=e, b=.03)
    cyl(.32, .25, "fer", (0, 0, .08), (0, 0, 45), e, 4, .08, lisse=False)
    bloc((.36, .36, .6), "lampe", (0, 0, -.45), parent=e, b=.05)
    for x in (-1, 1):
        for y in (-1, 1):
            bloc((.07, .07, .66), "laiton", (x * .2, y * .2, -.45), parent=e, b=.01)
    bloc((.52, .52, .12), "fer", (0, 0, -.82), parent=e, b=.03)
    cyl(.02, .8, "fer", (0, 0, .55), parent=e, n=6, b=0)
    if force:
        point(V(pos) + V((0, -.8, -.4)), force, "FF9A3C", .4, parent)
    return e


def wagon(parent=None, pos=(0, 0, 0), rot=(0, 0, 0), ech=1):
    """Avance vers -y. Bord haut à z = 2.1, fond à z = .7, roues sur z = -.1."""
    w = vide(parent, pos, rot, ech)
    for s in (-1, 1):
        for i in range(3):
            z = .95 + i * .42
            k = 1 + i * .035
            bloc((2.9 * k, .18, .4), "planche", (0, s * 1.75 * k, z), parent=w, b=.04)
            bloc((.18, 3.4 * k, .4), "planche", (s * 1.42 * k, 0, z), parent=w, b=.04)
        bloc((3.25, .24, .2), "fer", (0, s * 1.88, 2.1), parent=w, b=.05)
        bloc((.24, 3.9, .2), "fer", (s * 1.53, 0, 2.1), parent=w, b=.05)
        bloc((3.0, .24, .22), "fer", (0, s * 1.76, .72), parent=w, b=.05)
        bloc((.24, 3.6, .22), "fer", (s * 1.42, 0, .72), parent=w, b=.05)
        for q in (-1, 1):
            bloc((.56, .56, 1.6), "fer", (s * 1.34, q * 1.69, 1.42), parent=w, b=.08, haut=1.1)
            for z in (.95, 1.85):
                boule(.12, "acier", (s * (1.32 + z * .03), q * (1.98 + z * .015), z), w, (1, .6, 1))
                boule(.12, "acier", (s * (1.63 + z * .015), q * 1.69, z), w, (.6, 1, 1))
            cyl(.52, .2, "fer", (s * 1.25, q * 1.1, .42), (0, 90, 0), w)
            cyl(.36, .26, "brune", (s * 1.25, q * 1.1, .42), (0, 90, 0), w)
            cyl(.14, .36, "acier", (s * 1.25, q * 1.1, .42), (0, 90, 0), w)
    bloc((2.7, 3.3, .2), "planche", (0, 0, .7), parent=w)
    return w


def rails(chemin, larg=2.5, pas=1.1, n=90):
    """chemin(t) -> position ; rails posés sur la courbe pour t de 0 à 1."""
    P = [V(chemin(i / n)) for i in range(n + 1)]
    L = 0
    for a, b in zip(P, P[1:]):
        d = b - a
        c = d.cross(V((0, 0, 1))).normalized()
        for s in (-1, 1):
            o = s * larg / 2 * c
            bloc((.2, .24, d.length + .04), "acier", mtx=repere(a + o, b + o, c), b=.03, seg=1)
        L += d.length
        if L >= pas:
            L = 0
            h = d.normalized().cross(c)
            h = h if h.z < 0 else -h
            m = repere(a - c, a + c, d)
            m.translation = a + h * .2
            bloc((.5, .24, larg + 1.3), "poutre", mtx=m, b=.05, seg=1)


def dynamite(parent, pos=(0, 0, 0), rot=(0, 0, 0), ech=1, allumee=True):
    e = vide(parent, pos, rot, ech)
    for x, y in ((-.23, 0), (.23, 0), (0, -.38)):
        cyl(.22, 1.5, "rouge", (x, y, 0), parent=e)
        cyl(.225, .08, "papier", (x, y, .72), parent=e)
    for z in (-.35, .35):
        bloc((.98, .72, .13), "papier", (0, -.14, z), parent=e, b=.04)
    for i in range(5):
        bloc((.06, .06, .16), "papier", (.02 * i * i, -.1, .8 + .13 * i), (0, 8 * i, 0), e, .01)
    if allumee:
        boule(.1, "etincelle", (.38, -.1, 1.45), e)
    return e


# ---------------------------------------------------------------- décor
def roc(pos, t, m="roche", rot=None):
    if m not in _rocs:
        _rocs[m] = []
        for _ in range(8):
            bm = bmesh.new()
            bmesh.ops.create_cube(bm, size=1)
            for v in bm.verts:
                v.co += V([random.uniform(-.09, .09) for _ in range(3)])
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.05, segments=1, affect="EDGES")
            me = bpy.data.meshes.new("roc")
            bm.to_mesh(me)
            bm.free()
            me.materials.append(M(m))
            _rocs[m].append(me)
    o = lier("roc", random.choice(_rocs[m]))
    o.location = pos
    o.scale = t if isinstance(t, (tuple, list)) else (t,) * 3
    o.rotation_euler = [math.radians(a) for a in (rot or [random.uniform(-14, 14) for _ in range(3)])]
    return o


def tunnel(y0=-6, y1=50, R=7.5, H=9, t0=1.7, t1=3.1, nb=16, m=("roche", "roche2"), sol=True, pas=2.1, courbe=lambda y: (0, 0)):
    y = y0
    while y < y1:
        cx, cz = courbe(y)
        for i in range(nb):
            a = math.pi * (i / (nb - 1)) * 1.16 - .08 * math.pi
            for c in range(2):
                k = random.uniform(.0, 1.1) + c * 1.8
                t = random.uniform(t0, t1)
                roc((cx + (R + k) * math.cos(a), y + random.uniform(-.8, .8), cz + (H + k) * math.sin(a)),
                    (t, t * random.uniform(.8, 1.3), t * random.uniform(.8, 1.2)), random.choice(m))
        if sol:
            for x in np.arange(-R, R + .1, 1.9):
                roc((cx + x, y, cz - 1.0 + random.uniform(-.18, .12)), (2.3, 2.5, 1.6), random.choice(m),
                    [random.uniform(-4, 4) for _ in range(3)])
        y += pas


def cadre(y, L=5.2, H=7.4, x=0, z=0, t=.85, rot=0):
    e = vide(None, (x, y, z), (0, 0, rot))
    for s in (-1, 1):
        bloc((t, t, H), "poutre", (s * L, 0, H / 2), (0, -s * 2, 0), e, .08)
        bloc((t * .7, t * .7, 3.2), "poutre", (s * (L - 1.1), 0, H - 1.2), (0, s * -45, 0), e, .06)
        bloc((t * 1.15, t * 1.15, .3), "fer", (s * L, 0, H * .62), parent=e, b=.04)
    bloc((t, t, L * 2 + 2.4), "poutre", (0, 0, H + .1), (0, 90, 0), e, .08)
    return e


def etincelles(n, boite, m="etincelle", t=(.03, .09), dir=None, l=1):
    for _ in range(n):
        p = V([random.uniform(*q) for q in boite])
        s = random.uniform(*t)
        d = V(dir) if dir else V([random.uniform(-1, 1) for _ in range(3)])
        d = d + .12 * d.length * V([random.uniform(-1, 1) for _ in range(3)])
        bloc((s, s, s * l * random.uniform(.6, 1.6)), m, mtx=repere(p, p + d, (1, 0, 0)), b=0)


# ---------------------------------------------------------------- modèles du jeu
def importer_mob(nom, pos=(0, 0, 0), rot=(0, 0, 0), ech=1, pose=None):
    """pose = {os: (rx, ry, rz)} en degrés autour des axes du monde."""
    f = os.path.join(RACINE, f"blender/mobs/out/{nom}/{nom}.blend")
    with bpy.data.libraries.load(f) as (a, b):
        b.objects = [nom, nom + "Rig"]
    ob, rig = b.objects
    for o in (ob, rig):
        bpy.context.scene.collection.objects.link(o)
    rig.animation_data_clear()
    for p in rig.pose.bones:
        p.matrix_basis = Matrix()
    for nos, r in (pose or {}).items():
        p = rig.pose.bones[nos]
        rep = p.bone.matrix_local.to_3x3()
        R = Euler([math.radians(a) for a in r]).to_matrix()
        p.rotation_mode = "QUATERNION"
        p.rotation_quaternion = (rep.inverted() @ R @ rep).to_quaternion()
    e = vide(None, pos, rot, ech)
    rig.parent = e
    ob.color = (0, 1, 0, 1)
    return e, ob, rig


def importer_fichier(chemin, filtre=lambda n: True):
    avant = set(bpy.data.objects)
    f = os.path.join(RACINE, chemin)
    if f.endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=f)
    else:
        bpy.ops.import_scene.gltf(filepath=f)
    bpy.context.view_layer.update()
    r, nuls = [], []
    for o in set(bpy.data.objects) - avant:
        if o.type != "MESH" or not filtre(o.name) or "Pivot" in o.name:
            nuls.append(o)
        else:
            m = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = m
            r.append(o)
    for o in nuls:
        bpy.data.objects.remove(o)
    return r


def aviver(ob, f):
    """Fait un peu rayonner la couleur propre du modèle, pour qu'un mob noir reste lisible."""
    for m in ob.data.materials:
        nt = m.node_tree
        for b in [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"]:
            e = b.inputs["Emission Strength"]
            plus = nt.nodes.new("ShaderNodeMath")
            plus.inputs[1].default_value = f
            if e.is_linked:
                nt.links.new(e.links[0].from_socket, plus.inputs[0])
            nt.links.new(plus.outputs[0], e)


# ---------------------------------------------------------------- lumières et caméra
def point(pos, force, rgb="FF9A3C", r=.5, parent=None):
    l = bpy.data.lights.new("pt", "POINT")
    l.energy, l.color, l.shadow_soft_size = force, lin(rgb), r
    o = bpy.data.objects.new("pt", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = pos
    if parent:
        o.parent = parent
    return o


def surface(pos, cible, force, rgb, t=4):
    l = bpy.data.lights.new("sf", "AREA")
    l.energy, l.color, l.size = force, lin(rgb), t
    o = bpy.data.objects.new("sf", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = (V(cible) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    return o


def eclairer(cible, cle=2600, cote=-1, rgb="FFDCC8", contre=2600, contre_rgb=("FFA030", "FF8030"), r=8):
    """Trois points : clé chaude devant, deux contre-jours derrière."""
    c = V(cible)
    surface(c + V((cote * r * .5, -r, r * .12)), c, cle * .5, rgb, 3)
    surface(c + V((r * .65, r * .5, r * .5)), c, contre, contre_rgb[0], 2)
    surface(c + V((-r * .65, r * .5, r * .5)), c, contre * .8, contre_rgb[1], 2)


def coffre(parent=None, pos=(0, 0, 0), rot=(0, 0, 0), ech=1, ouvert=105):
    """Coffre ouvert vers -y, posé sur z = 0, bord à z = 1.6."""
    e = vide(parent, pos, rot, ech)
    for i in range(3):
        z = .3 + i * .52
        for s in (-1, 1):
            bloc((3.8, .2, .5), "planche", (0, s * 1.2, z), parent=e, b=.04)
            bloc((.2, 2.4, .5), "planche", (s * 1.8, 0, z), parent=e, b=.04)
    bloc((3.7, 2.4, .2), "planche", (0, 0, .1), parent=e)
    for s in (-1, 1):
        bloc((4.1, .26, .18), "laiton", (0, s * 1.24, 1.6), parent=e, b=.04)
        bloc((.26, 2.6, .18), "laiton", (s * 1.86, 0, 1.6), parent=e, b=.04)
        bloc((4.1, .3, .22), "fer", (0, s * 1.22, .12), parent=e, b=.04)
        for q in (-1, 1):
            bloc((.5, .5, 1.5), "fer", (s * 1.72, q * 1.12, .8), parent=e, b=.07)
            for z in (.4, 1.2):
                boule(.1, "laiton", (s * 1.72, q * 1.38, z), e, (1, .6, 1))
    bloc((.8, .2, .8), "laiton", (0, -1.34, 1.25), parent=e, b=.07)
    bloc((.16, .1, .32), "noir", (0, -1.44, 1.2), parent=e, b=.02)
    c = vide(e, (0, 1.24, 1.7), (-ouvert, 0, 0))
    n = 7
    for i in range(n):
        a = math.pi * (i + .5) / n
        y, z = -1.24 + 1.24 * math.cos(a), 1.0 * math.sin(a)
        bloc((3.8, .62, .2), "planche", (0, y, z), (math.degrees(a) - 90, 0, 0), c, .04)
        for x in (-1.72, 0, 1.72):
            bloc((.46, .66, .28), "fer" if x else "laiton", (x, y, z), (math.degrees(a) - 90, 0, 0), c, .05)
    for x in (-1.75, 1.75):
        forme([(1.15 * math.cos(math.pi * i / 12), .92 * math.sin(math.pi * i / 12)) for i in range(13)], .15, "planche",
              (x, -1.24, 0), (0, 0, 90), c)
    return e


def tas(parent, pos, rx, ry, h, n, t=(.22, .42), pieces=.45, gemmes=("rouge", "vert", "bleu", "violet", "cyan", "or")):
    """Monticule de gemmes et de pièces."""
    e = vide(parent, pos)
    boule(1, "or", (0, 0, -.15), e, (rx * .93, ry * .93, h * .95))
    for _ in range(n):
        a, r = random.uniform(0, math.tau), math.sqrt(random.random())
        x, y = rx * r * math.cos(a), ry * r * math.sin(a)
        z = h * math.sqrt(max(0, 1 - r * r * .97))
        if random.random() < pieces:
            piece((x, y, z), e)
        else:
            gemme((x, y, z), random.uniform(*t), "gem_" + random.choice(gemmes), parent=e)
    return e


def explosion(pos, r, n=60):
    """Boule de feu stylisée : cœur jaune, flammes orange, fumée violette."""
    p = V(pos)
    for i in range(n):
        d = V([random.gauss(0, 1) for _ in range(3)]).normalized()
        k = i / n
        if k >= .6:      # flammes sombres et fumée : derrière, pour ne pas cacher le cœur
            d.y = abs(d.y) * .6 + .15
        c = "feu1" if k < .25 else "feu2" if k < .6 else "feu3" if k < .78 else "fumee"
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r * random.uniform(.28, .46))
        for v in bm.verts:
            v.co *= random.uniform(.93, 1.07)
        maille(bm, (c,), None, "feu", p + d * r * (.35 + .75 * k) * random.uniform(.85, 1.1), (0, 0, 0), True)


def monde(rgb, f=1.):
    w = bpy.data.worlds.new("w")
    bpy.context.scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    b = nt.nodes.get("Background")
    if not b:
        b = nt.nodes.new("ShaderNodeBackground")
        s = nt.nodes.new("ShaderNodeOutputWorld")
        nt.links.new(b.outputs[0], s.inputs[0])
    b.inputs[0].default_value = (*lin(rgb), 1)
    b.inputs[1].default_value = f


def camera(pos, cible, mm=35, roulis=0, net=None, f=1.2):
    c = bpy.data.cameras.new("cam")
    o = bpy.data.objects.new("cam", c)
    bpy.context.scene.collection.objects.link(o)
    o.location = pos
    q = (V(cible) - V(pos)).to_track_quat("-Z", "Y") @ Quaternion((0, 0, 1), math.radians(roulis))
    o.rotation_euler = q.to_euler()
    c.lens = mm
    c.clip_end = 400
    if net is not None:
        c.dof.use_dof = True
        c.dof.focus_distance = (V(net) - V(pos)).length
        c.dof.aperture_fstop = f
    bpy.context.scene.camera = o
    return o


# ---------------------------------------------------------------- rendu et finition
def _flou(a, s):
    h, w = a.shape[:2]
    p = int(min(s * 2.5 + 1, h * .45))
    b = np.pad(a, ((p, p), (p, p)) + ((0, 0),) * (a.ndim - 2), mode="edge")
    H, W = b.shape[:2]
    fy, fx = np.fft.fftfreq(H)[:, None], np.fft.rfftfreq(W)[None]
    g = np.exp(-2 * (math.pi * s) ** 2 * (fx ** 2 + fy ** 2))
    if a.ndim == 3:
        g = g[..., None]
    r = np.fft.irfft2(np.fft.rfft2(b, axes=(0, 1)) * g, s=(H, W), axes=(0, 1))
    return r[p:p + h, p:p + w]


def _lire(f):
    i = bpy.data.images.load(f, check_existing=False)
    w, h = i.size
    a = np.empty(w * h * 4, np.float32)
    i.pixels.foreach_get(a)
    bpy.data.images.remove(i)
    return a.reshape(h, w, 4)[..., :3].astype(np.float64)


def rendre(nom, expo=1., fog=("7A3CB0", 12, 60, .6), lisere=("FFB040", 1., (0, 1)), bloom=.5, sat=1.15,
           lisere_mob=None, vignette=.45):
    """fog = (couleur, début, fin, densité) ; lisere = (couleur, force, direction écran de la lumière)."""
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    p = bpy.context.preferences.addons["cycles"].preferences
    p.compute_device_type = "HIP"
    p.get_devices()
    for d in p.devices:
        d.use = d.type == "HIP"
    s.cycles.device = "GPU"
    s.cycles.samples = int(os.environ.get("SPP", 200))
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 6
    s.cycles.sample_clamp_indirect = 4
    s.render.resolution_x, s.render.resolution_y = 1920, 1080
    s.render.resolution_percentage = int(os.environ.get("ECH", 100))
    s.view_settings.view_transform = "Standard"
    s.render.image_settings.file_format = "OPEN_EXR"
    s.render.image_settings.color_depth = "32"
    os.makedirs(TMP, exist_ok=True)
    f1, f2 = os.path.join(TMP, nom + "_c.exr"), os.path.join(TMP, nom + "_m.exr")
    s.render.filepath = f1
    bpy.ops.render.render(write_still=True)
    # passe de masques : R = personnage, V = mob, B = distance
    m = bpy.data.materials.new("masque")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N = nt.nodes.new
    out, em, oi = N("ShaderNodeOutputMaterial"), N("ShaderNodeEmission"), N("ShaderNodeObjectInfo")
    se, co, cd, mr = N("ShaderNodeSeparateColor"), N("ShaderNodeCombineColor"), N("ShaderNodeCameraData"), N("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = fog[1], fog[2]
    for a, b in ((oi.outputs["Color"], se.inputs[0]), (se.outputs[0], co.inputs[0]), (se.outputs[1], co.inputs[1]),
                 (cd.outputs["View Z Depth"], mr.inputs["Value"]), (mr.outputs[0], co.inputs[2]), (co.outputs[0], em.inputs[0]),
                 (em.outputs[0], out.inputs[0])):
        nt.links.new(a, b)
    s.view_layers[0].material_override = m
    monde("0000FF", 1)
    s.cycles.samples = 48
    s.cycles.use_denoising = False
    s.cycles.max_bounces = 0
    s.render.filepath = f2
    bpy.ops.render.render(write_still=True)

    a, k = _lire(f1) * expo, _lire(f2)
    h, w = a.shape[:2]
    u = w / 1920
    d = np.clip(k[..., 2], 0, 1)[..., None] ** .8 * fog[3]
    a = a * (1 - d) + np.array(lin(fog[0])) * d * 1.1
    for c, l in enumerate((lisere, lisere_mob)):
        if not l:
            continue
        coul, fo, dr = l
        q = np.clip(_flou(k[..., c], (.4 if c == 0 else 1.6) * u), 0, 1)
        dx, dy = [int(round(v * 5 * u)) for v in dr]
        # bord éclairé : le masque moins le masque décalé à l'opposé de la lumière
        bord = np.clip(q - np.roll(np.roll(q, -dx, 1), -dy, 0), 0, 1)
        bord = np.clip(_flou(bord, .8 * u), 0, 1) + np.clip(q - _flou(q, 7 * u), 0, 1) * .5
        a += bord[..., None] * np.array(lin(coul)) * 1.5 * fo
    v = np.clip(a - .85, 0, 8)
    a += bloom * (_flou(v, 6 * u) * .35 + _flou(v, 24 * u) * .4 + _flou(v, 90 * u) * .6)
    a = np.maximum(a, 0)
    y = (a @ np.array([.2126, .7152, .0722]))[..., None]
    a = np.maximum(y + (a - y) * sat, 0)
    # tons : on comprime la composante la plus forte (la teinte reste), les très hautes lumières vont vers le blanc
    p = np.maximum(a.max(2, keepdims=True), 1e-6)
    q = np.where(p < .55, p, .55 + .45 * (1 - np.exp(-(p - .55) / .45 * .75)))
    canal = np.where(a < .55, a, .55 + .45 * (1 - np.exp(-(a - .55) / .45 * .75)))
    a = .5 * a * q / p + .5 * canal                    # l'orange très lumineux vire au jaune, pas au rose
    a += (np.array([1, .95, .75]) - a) * np.clip((p - 3) / 30, 0, .6)
    yy, xx = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
    a *= (1 - vignette * np.clip((xx ** 2 * .8 + yy ** 2 * .9) - .25, 0, 1.4) / 1.4)[..., None]
    a = np.where(a <= .0031308, a * 12.92, 1.055 * np.maximum(a, 1e-9) ** (1 / 2.4) - .055)
    a = np.clip(a, 0, 1)
    a = a * .88 + .12 * (a * a * (3 - 2 * a))          # léger contraste
    n = np.clip(a + (a - _flou(a, 1.2 * u)) * .45, 0, 1)  # netteté
    img = bpy.data.images.new("fin", w, h, alpha=False)
    img.pixels.foreach_set(np.dstack([n, np.ones((h, w))]).astype(np.float32).ravel())
    img.filepath_raw = os.path.join(os.environ.get("MINI_OUT", ICI), nom + ".png")
    img.file_format = "PNG"
    img.save()
    print("RENDU", nom)
