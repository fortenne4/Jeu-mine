"""Statue « Au roi des mineurs » (village, avenue de la gare) : version sculptée.

    "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup --python blender/statue_roi.py

Sorties :
  - assets/StatueRoi.fbx : le nain seul (sans socle), pieds à l'origine, en 5 pièces par couleur :
      RoiNain_Corps (bronze), RoiNain_Patine (bronze foncé), RoiNain_Or (or), RoiNain_Gemmes (gemmes),
      RoiNain_Lampe (verre de la lampe, néon). Chaque pièce < 20 000 triangles.
  - previews/statue_roi_*.png : aperçus avant / après (ancienne statue refaite d'après StatueMineur.server.lua).

Repère L (comme Roblox) : x = droite de la statue, y = haut, -z = devant. Pieds du nain à y = 0
(= dessus de la corniche du socle, 4,7 studs au-dessus du sol dans le jeu).
"""
import bpy
import bmesh
import math
import os
import random
import sys
from mathutils import Vector, Matrix, Euler

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import commun as K  # noqa: E402

PREVIEWS = os.path.join(K.RACINE, "previews")
HAUT_SOCLE = 4.7
random.seed(7)

# ---------------- couleurs (mêmes teintes que le jeu) ----------------
BRONZE = (150, 108, 62)
BRONZE_FONCE = (104, 74, 44)
OR = (242, 198, 96)
BOIS_FONCE = (58, 40, 29)
FER = (64, 64, 70)
GEMME = (196, 38, 52)
LAMPE = (255, 226, 150)


def mat_metal(nom, rgb, rug, metal=1.0):
    m = K.materiau(nom, rgb, rugosite=rug, metal=metal)
    return m


def mat_emission(nom, rgb, force):
    m = bpy.data.materials.get(nom)
    if m:
        return m
    m = bpy.data.materials.new(nom)
    c = K.lin(rgb)
    m.diffuse_color = c
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = c
    b.inputs["Emission Color"].default_value = c
    b.inputs["Emission Strength"].default_value = force
    return m


# ---------------- outils géométriques (repère L) ----------------

def cfr(x, y, z, rx=0.0, ry=0.0, rz=0.0):
    """CFrame.new(x, y, z) * CFrame.Angles(rx, ry, rz) de Roblox."""
    return Matrix.Translation((x, y, z)) @ Euler((rx, ry, rz), 'ZYX').to_matrix().to_4x4()


def diag(sx, sy, sz):
    return Matrix.Diagonal((sx, sy, sz, 1))


def aligne_y(axe):
    """Rotation 4x4 qui envoie l'axe Y local sur `axe`."""
    return Vector((0, 1, 0)).rotation_difference(Vector(axe).normalized()).to_matrix().to_4x4()


def ellipsoide(c, r, rot=(0, 0, 0), u=16, v=10):
    return K.bm_sphere(K.T(c, rot, r), u, v)


def loft(anneaux, seg=24, k=0, haut=True, bas=True, M=None):
    """Comme commun.bm_loft, avec plis : anneaux = (y, rx, rz, cx, cz, amp) ;
    rayon * (1 + amp * sin(k * t)) -> plis du tissu, mèches de barbe."""
    bm = bmesh.new()
    cercles = []
    for a in anneaux:
        y, rx, rz = a[0], a[1], a[2]
        cx = a[3] if len(a) > 3 else 0.0
        cz = a[4] if len(a) > 4 else 0.0
        amp = a[5] if len(a) > 5 else 0.0
        cercle = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            f = 1 + amp * math.sin(k * t)
            cercle.append(bm.verts.new((cx + rx * f * math.cos(t), y, cz + rz * f * math.sin(t))))
        cercles.append((cercle, (cx, y, cz)))
    for n in range(len(cercles) - 1):
        a, b = cercles[n][0], cercles[n + 1][0]
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if bas:
        c = bm.verts.new(cercles[0][1])
        r = cercles[0][0]
        for i in range(seg):
            bm.faces.new((r[(i + 1) % seg], r[i], c))
    if haut:
        c = bm.verts.new(cercles[-1][1])
        r = cercles[-1][0]
        for i in range(seg):
            bm.faces.new((r[i], r[(i + 1) % seg], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if M is not None:
        bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return bm


def balayage(points, rayons, seg=12, ref=(0, 0, -1), expo=1.0, k=0, amp=0.0, bouts=True, torsion=0.0):
    """Tube le long d'une ligne : rayons[i] = (a, b) (a suit la normale tirée de `ref`, b la binormale).
    expo < 1 : section plus carrée. k/amp : rainures (mèches). torsion : rainures qui tournent (natte)."""
    pts = [Vector(p) for p in points]
    bm = bmesh.new()
    anneaux = []
    n_pts = len(pts)
    refv = Vector(ref).normalized()
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n_pts - 1)] - pts[max(i - 1, 0)]).normalized()
        n = refv - t * refv.dot(t)
        if n.length < 1e-4:
            n = Vector((1, 0, 0)) - t * t.x
        n.normalize()
        b = t.cross(n)
        ra, rb = rayons[i]
        anneau = []
        for j in range(seg):
            ang = 2 * math.pi * j / seg
            c, s = math.cos(ang), math.sin(ang)
            if expo != 1.0:
                c = math.copysign(abs(c) ** expo, c)
                s = math.copysign(abs(s) ** expo, s)
            f = 1 + amp * math.sin(k * ang + torsion * i)
            anneau.append(bm.verts.new(p + n * (ra * c * f) + b * (rb * s * f)))
        anneaux.append(anneau)
    for i in range(n_pts - 1):
        a, b2 = anneaux[i], anneaux[i + 1]
        for j in range(seg):
            jj = (j + 1) % seg
            bm.faces.new((a[j], a[jj], b2[jj], b2[j]))
    if bouts:
        for anneau, p in ((anneaux[0], pts[0]), (anneaux[-1], pts[-1])):
            c = bm.verts.new(p)
            for j in range(seg):
                bm.faces.new((anneau[j], anneau[(j + 1) % seg], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def anneau_axe(centre, axe, R, r, seg=24, segp=8, arc=2 * math.pi, tour=0.0):
    """Tore dont l'axe suit `axe` (bagues, liserés autour d'un manche ou d'un bras)."""
    M = Matrix.Translation(Vector(centre)) @ aligne_y(axe) @ Euler((0, tour, 0)).to_matrix().to_4x4()
    return K.bm_tore(M, R=R, r=r, seg=seg, segp=segp, arc=arc)


class Atelier:
    """Range les morceaux par pièce (une pièce = une couleur dans Roblox)."""

    def __init__(self, decal_L, prefixe):
        self.decal_B = K.CONV @ Vector(decal_L)
        self.prefixe = prefixe
        self.pieces = {}

    def __call__(self, piece, bm):
        ob = K.objet(f"{self.prefixe}_{piece}_tmp", bm, decal=self.decal_B)
        self.pieces.setdefault(piece, []).append(ob)
        return ob

    def chaine(self, piece, points):
        ob = K.chaine(f"{self.prefixe}_{piece}_tmp", points, subdiv=1, decal=self.decal_B)
        self.pieces.setdefault(piece, []).append(ob)
        return ob

    def finir(self, materiaux, angle=40):
        sortie = []
        for piece, obs in self.pieces.items():
            ob = K.fusionner(obs, f"{self.prefixe}_{piece}")
            ob.data.materials.clear()
            ob.data.materials.append(materiaux[piece])
            K.lisse(ob, angle)
            K.decimer(ob, 19500)
            sortie.append(ob)
        return sortie


# =====================================================================
# AVANT : la statue actuelle, refaite d'après StatueMineur.server.lua
# =====================================================================

def statue_avant(A):
    def boule(taille, M, piece="Bronze"):
        A(piece, K.bm_sphere(M @ diag(taille[0] / 2, taille[1] / 2, taille[2] / 2), 24, 14))

    def cyl(h, d, M, piece="Bronze"):
        A(piece, K.bm_loft([(-h / 2, d / 2, d / 2), (h / 2, d / 2, d / 2)], seg=24, M=M))

    def bloc(taille, M, piece="Bronze"):
        A(piece, K.bm_cube(M @ diag(*taille)))

    rad = math.radians
    for sx in (-1, 1):
        boule((1.9, 1.3, 2.4), cfr(sx * 0.9, 0.6, -0.25), "Fonce")
        cyl(0.45, 1.65, cfr(sx * 0.9, 1.3, 0), "Fonce")
        cyl(1, 1.4, cfr(sx * 0.85, 1.9, 0))
    cyl(1.3, 3.7, cfr(0, 2.6, 0), "Fonce")
    boule((4, 3.6, 3.4), cfr(0, 4, -0.2))
    boule((4.4, 2.6, 3), cfr(0, 5.3, 0))
    cyl(0.5, 3.95, cfr(0, 3.1, 0), "Fonce")
    bloc((0.95, 0.75, 0.25), cfr(0, 3.1, -1.98), "Or")
    for sx in (-1, 1):
        bloc((0.3, 2.4, 0.15), cfr(sx * 0.85, 4.45, -1.82, rad(-12), 0, rad(4 * sx)), "Fonce")
        boule((1.9, 1.35, 2.1), cfr(sx * 2.05, 6.05, 0, 0, 0, rad(-14 * sx)), "Fonce")
        boule((2, 0.3, 2.2), cfr(sx * 2.15, 5.6, 0, 0, 0, rad(-14 * sx)), "Or")
        boule((0.28, 0.28, 0.28), cfr(sx * 2.25, 6.55, -0.75), "Or")
    boule((2, 2.1, 2), cfr(0, 7.1, 0))
    boule((0.6, 0.6, 0.7), cfr(0, 7.05, -1.02))
    for sx in (-1, 1):
        boule((0.22, 0.22, 0.22), cfr(sx * 0.42, 7.32, -0.92), "Fer")
        boule((0.75, 0.3, 0.4), cfr(sx * 0.45, 7.58, -0.88, 0, 0, rad(-12 * sx)), "Fonce")
        boule((1.05, 0.42, 0.55), cfr(sx * 0.45, 6.78, -1.02, 0, 0, rad(18 * sx)), "Fonce")
    boule((2.4, 2.5, 1.4), cfr(0, 5.95, -1.3), "Fonce")
    boule((1.5, 1.7, 1), cfr(0, 4.75, -1.78), "Fonce")
    bloc((0.5, 0.3, 0.3), cfr(0, 4.35, -2.05), "Or")
    boule((2.3, 1.5, 2.3), cfr(0, 7.95, 0), "Fonce")
    cyl(0.2, 2.55, cfr(0, 7.75, 0), "Fonce")
    bloc((0.6, 0.55, 0.3), cfr(0, 8.05, -1.1), "Or")
    bloc((0.4, 0.4, 0.15), cfr(0, 8.05, -1.28), "Lampe")
    cyl(0.35, 2.05, cfr(0, 8.45, 0), "Or")
    for k in range(6):
        fl = cfr(0, 0, 0, 0, k * math.pi / 3, 0) @ cfr(0, 8.82, -0.98)
        bloc((0.34, 0.34, 0.12), fl @ cfr(0, 0, 0, 0, 0, rad(45)), "Or")
        boule((0.2, 0.2, 0.2), fl @ cfr(0, 0.3, 0), "Or")
    boule((1.25, 2, 1.25), cfr(-2.35, 5, 0, 0, 0, rad(-8)))
    boule((1.35, 1.8, 1.35), cfr(-2.55, 3.55, -0.25))
    cyl(0.5, 1.5, cfr(-2.55, 3.3, -0.25), "Fonce")
    boule((1.2, 1.15, 1.2), cfr(-2.6, 2.55, -0.35))
    ep = cfr(2.2, 5.9, 0, 0, 0, rad(-20))
    boule((1.25, 2, 1.25), ep @ cfr(0, 0.95, 0))
    boule((1.35, 1.8, 1.35), ep @ cfr(0, 2.6, 0))
    cyl(0.5, 1.5, ep @ cfr(0, 2.85, 0), "Fonce")
    main = ep @ cfr(0, 3.75, 0)
    boule((1.2, 1.15, 1.2), main)
    manche = main @ cfr(0, 0, 0, 0, 0, rad(48))
    cyl(5.2, 0.4, manche @ cfr(0, 1.4, 0), "Bois")
    fer = manche @ cfr(0, 3.9, 0)
    bloc((1, 1, 0.85), fer, "Fer")
    for sens in (-1, 1):
        bloc((1.6, 0.65, 0.6), fer @ cfr(sens * 1.25, -0.08, 0, 0, 0, rad(-10 * sens)), "Or")
        bloc((1, 0.42, 0.42), fer @ cfr(sens * 2.4, -0.4, 0, 0, 0, rad(-22 * sens)), "Or")


# =====================================================================
# APRÈS : le roi des mineurs sculpté
# =====================================================================

def statue_apres(A):
    rad = math.radians

    # ---------- bottes (cuir épais : semelle, bout renforcé, revers, sangle à boucle) ----------
    for sx in (-1, 1):
        x0 = sx * 0.95
        A("Patine", loft([(0.0, 0.86, 1.2, x0, -0.38), (0.2, 0.86, 1.2, x0, -0.38)], seg=28))  # semelle
        A("Patine", loft([(0.2, 0.8, 1.12, x0, -0.36), (0.5, 0.76, 1.0, x0, -0.26), (0.85, 0.64, 0.7, x0, -0.04),
                          (1.25, 0.66, 0.68, x0, 0.0)], seg=28))
        A("Patine", ellipsoide((x0, 0.42, -1.02), (0.68, 0.36, 0.52)))  # bout renforcé
        A("Patine", K.bm_cube(K.T((x0, 0.1, 0.62), (0, 0, 0), (1.1, 0.2, 0.5))))  # talon
        A("Patine", loft([(1.15, 0.8, 0.8, x0, 0.0), (1.55, 0.84, 0.84, x0, 0.02)], seg=28))  # revers
        A("Or", K.bm_tore(K.T((x0, 1.55, 0.02)), R=0.84, r=0.06, seg=24, segp=4))
        A("Patine", K.bm_tore(K.T((x0, 0.78, -0.05)), R=0.66, rz=0.72, r=0.08, seg=28, segp=6))  # sangle
        A("Or", K.bm_cube(K.T((x0 + sx * 0.05, 0.78, -0.8), (0, 0, 0), (0.3, 0.26, 0.1))))
        # jambes (pantalon)
        A("Corps", loft([(1.4, 0.66, 0.66, x0 * 0.9, 0.0), (2.4, 0.72, 0.72, x0 * 0.85, 0.0)], seg=12))

    # ---------- tunique à plis, ourlet doré ----------
    A("Corps", loft([(1.55, 2.02, 1.78, 0, 0, 0.07), (2.0, 1.95, 1.72, 0, 0, 0.05), (2.6, 1.88, 1.64, 0, 0, 0.03),
                     (3.25, 1.96, 1.68, 0, -0.02, 0.0)], seg=66, k=11))
    A("Or", loft([(1.5, 2.1, 1.86, 0, 0, 0.07), (1.68, 2.08, 1.84, 0, 0, 0.07)], seg=66, k=11))

    # ---------- torse cuirassé ----------
    torse = [(3.1, 1.95, 1.65, 0, 0), (3.6, 2.15, 1.85, 0, -0.1), (4.3, 2.2, 1.9, 0, -0.15), (5.0, 2.15, 1.7, 0, -0.05),
             (5.6, 2.05, 1.45, 0, 0), (6.1, 1.6, 1.2, 0, 0), (6.45, 0.85, 0.8, 0, 0)]
    A("Corps", loft(torse, seg=40))

    def rayon_torse(y):
        for (y0, rx0, rz0, _, cz0), (y1, rx1, rz1, _, cz1) in zip(torse, torse[1:]):
            if y0 <= y <= y1:
                f = (y - y0) / (y1 - y0)
                return rx0 + (rx1 - rx0) * f, rz0 + (rz1 - rz0) * f, cz0 + (cz1 - cz0) * f
        return torse[-1][1], torse[-1][2], torse[-1][4]

    # lames de la cuirasse (arêtes) + rivets dorés
    for y in (4.0, 4.75):
        rx, rz, cz = rayon_torse(y)
        A("Patine", K.bm_tore(K.T((0, y, cz)), R=rx + 0.01, rz=rz + 0.01, r=0.06, seg=36, segp=4))
        for ang in (160, 190, 215, 240, 300, 325, 350, 20):
            t = rad(ang)
            A("Or", ellipsoide((math.cos(t) * (rx + 0.08), y + 0.13, cz + math.sin(t) * (rz + 0.08)), (0.07, 0.07, 0.07), u=6, v=4))

    # tassettes (plaques sur la tunique, devant et sur les côtés)
    for ang in (-62, -30, 0, 30, 62):
        t = rad(ang)
        x, z = math.sin(t) * 1.93, -math.cos(t) * 1.68
        rot = (rad(-12), -t, 0)
        A("Patine", K.bm_cube(K.T((x, 2.55, z), rot, (0.85 if ang else 0.95, 1.05, 0.12))))
        A("Or", K.bm_cube(K.T((x * 1.02, 2.06, z * 1.02 - 0.03), rot, (0.9 if ang else 1.0, 0.1, 0.14))))
        A("Or", ellipsoide((x * 1.05, 2.85, z * 1.05 - 0.05), (0.08, 0.08, 0.08), u=6, v=4))

    # ---------- ceinture large, boucle royale, bourse ----------
    A("Patine", loft([(3.02, 2.03, 1.73, 0, -0.02), (3.58, 2.21, 1.92, 0, -0.1)], seg=48))
    A("Or", K.bm_tore(K.T((0, 3.04, -0.02)), R=2.04, rz=1.74, r=0.05, seg=36, segp=4))
    A("Or", K.bm_tore(K.T((0, 3.56, -0.1)), R=2.22, rz=1.93, r=0.05, seg=36, segp=4))
    bz = -2.07
    for (dx, dy, w, h) in ((0, 0.36, 1.25, 0.16), (0, -0.36, 1.25, 0.16), (0.55, 0, 0.16, 0.88), (-0.55, 0, 0.16, 0.88)):
        A("Or", K.bm_cube(K.T((dx, 3.3 + dy, bz), (0, 0, 0), (w, h, 0.2))))
    A("Or", ellipsoide((0, 3.3, bz - 0.04), (0.28, 0.24, 0.12)))  # cabochon
    for sx in (-1, 1):
        for sy in (-1, 1):
            A("Or", ellipsoide((sx * 0.55, 3.3 + sy * 0.36, bz - 0.1), (0.07, 0.07, 0.06), u=6, v=4))
    # bourse sur la hanche droite
    A("Patine", ellipsoide((1.82, 2.82, -0.95), (0.36, 0.45, 0.28), rot=(0, rad(-35), 0)))
    A("Patine", K.bm_cube(K.T((1.86, 3.1, -1.0), (rad(-15), rad(-35), 0), (0.66, 0.3, 0.12))))
    A("Or", ellipsoide((1.98, 3.0, -1.18), (0.07, 0.07, 0.05), u=6, v=4))

    # ---------- cape royale à plis (dans le dos) + col de fourrure ----------
    anneaux_cape = [(6.15, 1.85, 1.35), (5.5, 2.25, 1.72), (4.6, 2.42, 1.98), (3.4, 2.5, 2.08), (2.0, 2.6, 2.18), (0.45, 2.75, 2.38)]
    nu, nv = 26, 12
    bm = bmesh.new()
    grille = []
    for j in range(nv + 1):
        v = j / nv
        y = anneaux_cape[0][0] + (anneaux_cape[-1][0] - anneaux_cape[0][0]) * v
        for (y0, rx0, rz0), (y1, rx1, rz1) in zip(anneaux_cape, anneaux_cape[1:]):
            if y1 <= y <= y0:
                f = (y0 - y) / (y0 - y1)
                rx, rz = rx0 + (rx1 - rx0) * f, rz0 + (rz1 - rz0) * f
                break
        amax = rad(72 + 22 * v)
        ligne = []
        for i in range(nu + 1):
            a = -amax + 2 * amax * i / nu
            pli = 1 + (0.025 + 0.07 * v) * math.sin(9 * a + 0.4)
            ligne.append(bm.verts.new((math.sin(a) * rx * pli, y, math.cos(a) * rz * pli)))
        grille.append(ligne)
    for j in range(nv):
        for i in range(nu):
            bm.faces.new((grille[j][i], grille[j][i + 1], grille[j + 1][i + 1], grille[j + 1][i]))
    cape = A("Patine", bm)
    K.modif(cape, 'SOLIDIFY', thickness=0.12, offset=-1)
    K.appliquer(cape)
    # col de fourrure (touffes)
    for i in range(26):
        t = 2 * math.pi * i / 26
        A("Corps", ellipsoide((math.sin(t) * 1.3, 6.3 + random.uniform(-0.05, 0.08), math.cos(t) * 1.08),
                              (random.uniform(0.3, 0.38), random.uniform(0.26, 0.33), random.uniform(0.3, 0.38)),
                              rot=(random.uniform(-0.4, 0.4), t, random.uniform(-0.4, 0.4)), u=10, v=6))

    # ---------- épaulières à lames, liserés dorés ----------
    for sx in (-1, 1):
        lames = [((sx * 2.0, 6.2, 0.05), (1.0, 0.52, 1.1), -sx * 16),
                 ((sx * 2.2, 5.78, 0.05), (0.92, 0.32, 1.02), -sx * 24),
                 ((sx * 2.36, 5.45, 0.05), (0.82, 0.28, 0.94), -sx * 32)]
        for c, r, angz in reversed(lames):
            rot = (0, 0, rad(angz))
            A("Patine", ellipsoide(c, r, rot, u=20, v=10))
            A("Or", K.bm_tore(K.T(c, rot), R=r[0], rz=r[2], r=0.055, seg=28, segp=4))
        c, r, angz = lames[0]
        A("Or", ellipsoide((K.T(c, (0, 0, rad(angz))) @ Vector((0, r[1] * 0.97, 0)))[:], (0.12, 0.1, 0.12), u=10, v=8))

    # ---------- bras ----------
    S_d, E_d, W_d = Vector((1.95, 5.85, 0.05)), Vector((2.75, 7.15, 0.15)), Vector((2.35, 8.55, -0.15))
    S_g, E_g, W_g = Vector((-1.95, 5.85, 0.05)), Vector((-2.95, 4.55, 0.35)), Vector((-2.5, 3.6, -0.15))
    for S, E, W in ((S_d, E_d, W_d), (S_g, E_g, W_g)):
        A.chaine("Corps", [(S[:], 0.7), (((S + E) / 2)[:], 0.66), (E[:], 0.58), (W[:], 0.48)])
        # brassard (bronze foncé) avec liserés dorés
        axe = (W - E).normalized()
        p0, p1 = E + (W - E) * 0.22, E + (W - E) * 0.95
        A("Patine", balayage([p0, (p0 + p1) / 2, p1], [(0.68, 0.68), (0.63, 0.63), (0.58, 0.58)], seg=24, ref=(0, 0, -1)))
        A("Or", anneau_axe(p0, axe, 0.67, 0.05))
        A("Or", anneau_axe(p1, axe, 0.57, 0.05))

    # ---------- pioche (vraie forme : manche, douille, pic courbe, panne plate) ----------
    dirb = (W_d - E_d).normalized()
    H = W_d + dirb * 0.45  # centre de la main droite
    d = Vector((-0.62, 0.78, 0.0)).normalized()  # axe du manche
    p = Vector((d.y, -d.x, 0.0))  # perpendiculaire (vers le haut-droite)
    A_ = H - d * 1.6
    B = H + d * 3.75
    pts = [A_ + (B - A_) * (i / 8) for i in range(9)]
    A("Patine", balayage(pts, [(0.2 - 0.03 * i / 8, 0.2 - 0.03 * i / 8) for i in range(9)], seg=14, ref=(0, 0, -1)))
    A("Patine", ellipsoide(A_ - d * 0.05, (0.26, 0.2, 0.26), rot=(0, 0, math.atan2(-d.x, d.y))))  # pommeau
    for i in range(5):  # cuir enroulé au bas du manche
        A("Patine", anneau_axe(A_ + d * (0.25 + 0.17 * i), d, 0.2, 0.055, seg=16, segp=6))
    # douille (œil du fer)
    A("Or", balayage([B - d * 0.45, B, B + d * 0.45], [(0.36, 0.3)] * 3, seg=16, ref=p, expo=0.45))
    A("Or", balayage([B - d * 0.5, B - d * 0.4], [(0.4, 0.34)] * 2, seg=16, ref=p, expo=0.45))
    A("Or", balayage([B + d * 0.4, B + d * 0.5], [(0.4, 0.34)] * 2, seg=16, ref=p, expo=0.45))
    A("Or", K.bm_cube(K.T((B + d * 0.56)[:], (0, 0, math.atan2(-d.x, d.y)), (0.22, 0.14, 0.34))))  # coin
    for sd in (-0.2, 0.2):
        for sz in (-1, 1):
            A("Or", ellipsoide((B + d * sd + Vector((0, 0, sz * 0.33)))[:], (0.07, 0.07, 0.05), u=6, v=4))
    # pic courbe (s'affine en pointe, se recourbe vers le bas du manche)
    pts, rs = [], []
    for i in range(11):
        s = i / 10
        pts.append(B + p * (0.3 + 2.15 * s) - d * (0.6 * s * s))
        rs.append((0.27 * (1 - s) ** 0.8 + 0.025, 0.23 * (1 - s) ** 0.8 + 0.02))
    A("Or", balayage(pts, rs, seg=12, ref=d, expo=0.7))
    # panne plate (s'élargit en tranchant)
    pts, rs = [], []
    for i in range(9):
        s = i / 8
        pts.append(B - p * (0.3 + 1.55 * s) - d * (0.35 * s * s))
        rs.append((0.26 * (1 - s) + 0.05, 0.22 + 0.16 * s))
    A("Or", balayage(pts, rs, seg=12, ref=d, expo=0.5))
    # nervure dorée le long du pic
    A("Or", balayage([B + p * 0.3 + d * 0.0, B + p * 1.4 - d * 0.16], [(0.3, 0.06), (0.15, 0.04)], seg=8, ref=d))

    # ---------- main droite qui serre le manche ----------
    A("Corps", ellipsoide((H + Vector((0.05, 0, 0.22)))[:], (0.44, 0.5, 0.4), rot=(0, 0, math.atan2(-d.x, d.y))))
    for i in range(4):
        c = H + d * (-0.33 + 0.22 * i)
        A("Corps", anneau_axe(c, d, 0.27, 0.115, seg=16, segp=8, arc=rad(220), tour=math.pi))
    A("Corps", balayage([H + d * 0.3 + Vector((0.3, 0, 0.0)), H + d * 0.42 + Vector((0.1, 0, -0.25)), H + d * 0.38 + Vector((-0.12, 0, -0.3))],
                        [(0.14, 0.14), (0.13, 0.13), (0.1, 0.1)], seg=10))  # pouce

    # ---------- poing gauche sur la hanche ----------
    dg = (W_g - E_g).normalized()
    F = W_g + dg * 0.35
    A("Corps", ellipsoide(F[:], (0.44, 0.46, 0.42)))
    for i in range(4):
        A("Corps", ellipsoide((F + Vector((0.18, -0.26 + 0.17 * i, -0.3)))[:], (0.16, 0.1, 0.18), u=12, v=8))
        A("Corps", ellipsoide((F + Vector((-0.02, -0.26 + 0.17 * i, -0.38)))[:], (0.11, 0.09, 0.12), u=10, v=6))
    A("Corps", ellipsoide((F + Vector((0.22, 0.3, -0.18)))[:], (0.12, 0.22, 0.12), rot=(0, 0, rad(-30)), u=12, v=8))

    # ---------- tête : visage sculpté ----------
    A("Corps", ellipsoide((0, 7.3, -0.05), (0.95, 1.05, 1.0), u=24, v=14))
    A("Corps", ellipsoide((0, 7.66, -0.74), (0.8, 0.2, 0.3), rot=(rad(8), 0, 0)))  # arcade
    A("Corps", ellipsoide((0, 7.95, -0.6), (0.75, 0.3, 0.4), rot=(rad(-10), 0, 0)))  # front
    for sx in (-1, 1):
        A("Corps", ellipsoide((sx * 0.35, 7.42, -0.82), (0.15, 0.11, 0.1), u=12, v=8))  # œil
        A("Corps", ellipsoide((sx * 0.35, 7.5, -0.84), (0.19, 0.06, 0.12), rot=(0, 0, rad(-8 * sx)), u=12, v=6))  # paupière
        A("Corps", ellipsoide((sx * 0.46, 7.08, -0.7), (0.28, 0.22, 0.24)))  # pommette
        A("Corps", ellipsoide((sx * 0.94, 7.3, 0.08), (0.14, 0.3, 0.22), rot=(0, rad(sx * 20), 0)))  # oreille
        # sourcils broussailleux (3 mèches qui remontent vers l'extérieur)
        for k, (dx, dy, dz, rx, ang) in enumerate(((0.16, 7.68, -0.92, 0.2, 10), (0.42, 7.78, -0.88, 0.25, 22), (0.7, 7.86, -0.72, 0.23, 36))):
            A("Patine", ellipsoide((sx * dx, dy, dz), (rx, 0.1 + 0.015 * k, 0.13), rot=(rad(-10), rad(sx * 25 * k / 2), rad(sx * ang)), u=12, v=8))
    # nez : arête, gros bout rond, ailes
    A("Corps", ellipsoide((0, 7.36, -0.97), (0.15, 0.3, 0.18), rot=(rad(-15), 0, 0)))
    A("Corps", ellipsoide((0, 7.08, -1.08), (0.29, 0.26, 0.29)))
    for sx in (-1, 1):
        A("Corps", ellipsoide((sx * 0.2, 7.01, -0.97), (0.13, 0.12, 0.13), u=12, v=8))
    # moustache : deux grosses mèches rainurées qui tombent sur la barbe
    for sx in (-1, 1):
        pts = [(sx * 0.04, 6.92, -1.12), (sx * 0.38, 6.86, -1.12), (sx * 0.72, 6.66, -1.02), (sx * 0.98, 6.34, -0.88),
               (sx * 1.1, 5.98, -0.78), (sx * 1.12, 5.7, -0.74)]
        A("Patine", balayage(pts, [(0.2, 0.15), (0.24, 0.17), (0.22, 0.16), (0.17, 0.13), (0.1, 0.08), (0.03, 0.03)],
                             seg=18, k=7, amp=0.14, ref=(0, 1, 0)))
    # chevelure : de la calotte à la nuque, rainurée
    A("Patine", loft([(6.2, 0.92, 0.55, 0, 0.58, 0.06), (7.0, 1.02, 0.82, 0, 0.3, 0.05), (7.85, 1.0, 0.9, 0, 0.12, 0.03),
                      (8.25, 0.9, 0.85, 0, 0.05, 0.0)], seg=40, k=18))
    # barbe : masse rainurée qui couvre le torse
    A("Patine", loft([(6.98, 0.94, 0.6, 0, -0.45, 0.0), (6.62, 1.12, 0.78, 0, -0.62, 0.04), (6.05, 1.18, 0.78, 0, -0.95, 0.06),
                      (5.45, 1.04, 0.66, 0, -1.3, 0.07), (4.95, 0.84, 0.5, 0, -1.62, 0.07), (4.55, 0.58, 0.34, 0, -1.88, 0.06)],
                     seg=56, k=22))
    # tresses : trois nattes (mèches plates qui se croisent) sur le ventre, bagues dorées
    for (x0, y0, y1, z0, z1) in ((0.0, 4.8, 2.85, -2.02, -2.22), (-0.55, 5.0, 3.55, -1.88, -2.28), (0.55, 5.0, 3.55, -1.88, -2.28)):
        n = int((y0 - y1) / 0.08)
        cour = []
        for i in range(n + 1):
            f = i / n
            y = y0 - (y0 - y1) * f
            z = z0 + (z1 - z0) * f - 0.16 * math.sin(math.pi * min(1, f * 1.4))
            cour.append((Vector((x0, y, z)), 0.22 - 0.06 * f))
        # natte à trois brins : rainures qui tournent le long de la tresse
        A("Patine", balayage([c for c, _ in cour], [(r, r * 0.72) for _, r in cour], seg=12, ref=(1, 0, 0),
                             k=3, amp=0.22, torsion=0.73))
        c_fin, _ = cour[-1]
        yb, zb = c_fin.y - 0.12, c_fin.z
        A("Or", loft([(yb - 0.14, 0.16, 0.13, x0, zb), (yb + 0.14, 0.16, 0.13, x0, zb)], seg=16))
        for dy in (-0.14, 0.14):
            A("Or", K.bm_tore(K.T((x0, yb + dy, zb)), R=0.17, rz=0.14, r=0.035, seg=16, segp=5))
        A("Patine", loft([(yb - 0.6, 0.04, 0.04, x0, zb - 0.02), (yb - 0.38, 0.17, 0.13, x0, zb), (yb - 0.14, 0.12, 0.1, x0, zb)], seg=14, k=7))

    # ---------- couronne royale sur une calotte ----------
    Y0 = 8.12  # bas du bandeau
    A("Patine", ellipsoide((0, 8.2, 0.02), (0.98, 0.66, 1.0), u=24, v=12))  # calotte de velours
    A("Or", loft([(Y0, 1.06, 1.08), (Y0 + 0.5, 1.11, 1.13)], seg=48, bas=False, haut=False))
    A("Or", loft([(Y0, 0.94, 0.96), (Y0 + 0.5, 0.94, 0.96)], seg=48, bas=False, haut=False))
    for y, R in ((Y0, 1.07), (Y0 + 0.5, 1.12)):
        A("Or", K.bm_tore(K.T((0, y, 0)), R=R, rz=R + 0.02, r=0.055, seg=36, segp=4))
    # gemmes serties sur le bandeau
    for ang in (60, 120, 180, 240, 300):
        t = rad(ang)
        c = (math.sin(t) * 1.11, Y0 + 0.25, -math.cos(t) * 1.13)
        A("Gemmes", ellipsoide(c, (0.13, 0.15, 0.08), (0, math.pi - t, 0), u=10, v=8))
        A("Or", K.bm_tore(K.T(c, (rad(90), math.pi - t, 0)), R=0.15, r=0.035, seg=14, segp=5))
    # lampe de mineur = joyau central de la couronne
    A("Or", K.bm_tore(K.T((0, Y0 + 0.25, -1.15), (rad(90), 0, 0)), R=0.25, r=0.07, seg=20, segp=6))
    A("Or", loft([(-0.08, 0.27, 0.27), (0.06, 0.27, 0.27)], seg=20, M=K.T((0, Y0 + 0.25, -1.12), (rad(90), 0, 0))))
    A("Lampe", ellipsoide((0, Y0 + 0.25, -1.21), (0.21, 0.21, 0.08), u=16, v=8))
    # fleurons (fers de lance à feuilles) et pointes à perle
    for k in range(8):
        t = 2 * math.pi * k / 8
        R = 1.1
        base = K.T((math.sin(t) * R, Y0 + 0.48, -math.cos(t) * R), (0, math.pi - t, 0))
        if k % 2 == 0:
            A("Or", loft([(0, 0.17, 0.06), (0.22, 0.21, 0.07), (0.46, 0.09, 0.05), (0.68, 0.015, 0.015)], seg=4, M=base))
            for sxf in (-1, 1):
                A("Or", ellipsoide((base @ Vector((sxf * 0.2, 0.18, 0)))[:], (0.12, 0.07, 0.05),
                                   rot=(0, math.pi - t, rad(-40 * sxf)), u=10, v=6))
            A("Or", ellipsoide((base @ Vector((0, 0.76, 0)))[:], (0.08, 0.08, 0.08), u=10, v=8))
        else:
            A("Or", loft([(0, 0.12, 0.05), (0.32, 0.015, 0.015)], seg=4, M=base))
            A("Or", ellipsoide((base @ Vector((0, 0.38, 0)))[:], (0.07, 0.07, 0.07), u=10, v=8))
    # arceaux de la couronne et globe au sommet, avec un cristal
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        pts, rs = [], []
        for i in range(9):
            e = rad(90) * i / 8
            Rh = 1.07 * math.cos(e)
            pts.append((math.sin(t) * Rh, Y0 + 0.48 + 0.62 * math.sin(e), -math.cos(t) * Rh))
            rs.append((0.07, 0.1))
        A("Or", balayage(pts, rs, seg=8, ref=(0, 1, 0)))
        for i in (2, 4, 6):
            A("Or", ellipsoide(pts[i], (0.07, 0.07, 0.07), u=6, v=4))
    yo = Y0 + 1.18
    A("Or", ellipsoide((0, yo, 0), (0.22, 0.22, 0.22), u=16, v=10))
    A("Or", K.bm_tore(K.T((0, yo, 0)), R=0.22, r=0.035, seg=16, segp=5))
    A("Gemmes", loft([(yo + 0.16, 0.11, 0.11), (yo + 0.35, 0.12, 0.12), (yo + 0.6, 0.01, 0.01)], seg=6))


# =====================================================================
# Pièces d'or : autour du mineur (sur la corniche) et autour du socle
# =====================================================================

PLATEFORME = 0.5  # épaisseur de la plateforme sous le socle (le socle et la statue montent d'autant)
LARGEUR_PLATEFORME = 9.0  # le socle (marche) fait 8 de large


def piece_or(A, c, rot=(0.0, 0.0, 0.0)):
    """Une pièce de monnaie (bord biseauté), posée à plat en c (bas de la pièce)."""
    A("Pieces", loft([(0, 0.27, 0.27), (0.056, 0.27, 0.27), (0.07, 0.245, 0.245)], seg=12,
                     M=K.T(c, rot)))


def tas(A, c, n, eparpillees=4, limite=99.0):
    """Une pile de n pièces un peu de travers, et quelques pièces tombées autour (à plat ou appuyées).
    limite : demi-largeur du support ; une pièce qui dépasserait du bord (elle flotterait) n'est pas posée."""
    x, y, z = c
    for i in range(n):
        piece_or(A, (x + random.uniform(-0.04, 0.04), y + 0.068 * i, z + random.uniform(-0.04, 0.04)),
                 (random.uniform(-0.05, 0.05), random.uniform(0, 6.28), random.uniform(-0.05, 0.05)))
    for _ in range(eparpillees):
        a = random.uniform(0, 2 * math.pi)
        d = random.uniform(0.42, 0.75)
        px, pz = x + math.cos(a) * d, z + math.sin(a) * d
        if max(abs(px), abs(pz)) + 0.28 > limite:
            continue
        if random.random() < 0.4:  # pièce appuyée contre la pile
            piece_or(A, (px, y + 0.12, pz), (0, -a + math.pi / 2, math.radians(random.uniform(25, 45))))
        else:
            piece_or(A, (px, y, pz), (0, random.uniform(0, 6.28), 0))


def pieces_autour_du_mineur(A):
    """Sur la corniche (y = 0 aux pieds du nain, 6,4 de large, cristaux aux coins)."""
    for c, n in (((0.0, 0, -2.55), 6), ((-1.75, 0, -2.45), 4), ((1.8, 0, -2.5), 5),
                 ((-2.7, 0, -1.35), 3), ((2.72, 0, -1.3), 4), ((-2.75, 0, 1.6), 2), ((2.75, 0, 1.7), 3)):
        tas(A, c, n, eparpillees=3, limite=3.2)
    for x, z in ((-0.9, -2.9), (0.95, -2.95), (-2.35, -2.9), (2.4, -2.05), (-2.95, -0.2), (2.95, 0.1), (0.4, -2.0)):
        piece_or(A, (x, 0, z), (0, random.uniform(0, 6.28), 0))


def pieces_autour_du_socle(A):
    """Sur la marche du socle (y = -4,1, bande de 3,2 à 4) et sur la plateforme (y = -4,7, bande de 4 à 4,5)."""
    marche, sol = -4.7 + 0.6, -4.7
    LIMITE = 4.0  # bord de la marche
    for c, n in (((-3.6, marche, -3.6), 5), ((3.6, marche, -3.6), 6), ((-2.2, marche, -3.6), 3), ((2.3, marche, -3.6), 2),
                 ((-3.6, marche, 0.6), 4), ((3.6, marche, -0.8), 3), ((0.5, marche, 3.6), 3), ((-3.5, marche, 3.5), 2)):
        tas(A, c, n, eparpillees=2, limite=LIMITE)
    m = LARGEUR_PLATEFORME / 2 - 0.25  # milieu de la bande libre de la plateforme
    LIMITE = LARGEUR_PLATEFORME / 2  # bord de la plateforme
    for c, n in (((-m, sol, -m), 3), ((m, sol, -m), 4), ((m, sol, m), 2), ((-m, sol, m), 3)):
        tas(A, c, n, eparpillees=2, limite=LIMITE)
    for i in range(26):
        t = random.uniform(-1, 1) * m
        cote = random.choice(((t, -m), (t, m), (-m, t), (m, t)))
        cx = max(-m + 0.05, min(m - 0.05, cote[0] + random.uniform(-0.12, 0.12)))  # reste sur la plateforme
        cz = max(-m + 0.05, min(m - 0.05, cote[1] + random.uniform(-0.12, 0.12)))
        piece_or(A, (cx, sol, cz),
                 (0, random.uniform(0, 6.28), 0))


# =====================================================================
# Socle (aperçus seulement : il reste construit par le jeu)
# =====================================================================

def socle(decal_L, mats, nouveau=False):
    A = Atelier(decal_L, "Socle")
    if nouveau:
        # plateforme sous le socle, un peu plus large que la marche
        A("Pierre", K.bm_cube(K.T((0, -4.7 - PLATEFORME / 2, 0), (0, 0, 0), (LARGEUR_PLATEFORME, PLATEFORME, LARGEUR_PLATEFORME))))
        pieces_autour_du_socle(A)
    A("Fonce", K.bm_cube(K.T((0, -4.7 + 0.2, 0), (0, 0, 0), (8, 0.8, 8))))
    A("Pierre", K.bm_cube(K.T((0, -4.7 + 0.85, 0), (0, 0, 0), (6.4, 0.5, 6.4))))
    A("Claire", K.bm_cube(K.T((0, -4.7 + 2.6, 0), (0, 0, 0), (5.6, 3, 5.6))))
    A("Pierre", K.bm_cube(K.T((0, -4.7 + 4.4, 0), (0, 0, 0), (6.4, 0.6, 6.4))))
    A("Plaque", K.bm_cube(K.T((0, -4.7 + 2.7, -2.85), (0, 0, 0), (5, 1.5, 0.2))))
    for sx in (-1, 1):
        for sz in (-1, 1):
            A("Cristal", K.bm_ico(K.T((sx * 2.9, -4.7 + 5.15, sz * 2.9), (0.1, 0.4, 0.1), (0.28, 0.55, 0.28)), 1))
    obs = A.finir(mats, angle=30)
    # texte de la plaque
    cu = bpy.data.curves.new("TextePlaque", 'FONT')
    cu.body = "AU ROI DES MINEURS"
    cu.align_x, cu.align_y = 'CENTER', 'CENTER'
    cu.size = 0.48
    cu.extrude = 0.02
    t = K.lier(bpy.data.objects.new("TextePlaque", cu))
    t.data.materials.append(mats["Texte"])
    pos = K.CONV @ Vector((decal_L[0], decal_L[1] - 4.7 + 2.7, -2.97))
    t.location = pos
    t.rotation_euler = (math.radians(90), 0, 0)
    return obs + [t]


# =====================================================================
# rendu des aperçus
# =====================================================================

def scene_rendu(nuit):
    sc = bpy.context.scene
    for o in list(sc.objects):
        if o.type in {'LIGHT', 'CAMERA'}:
            bpy.data.objects.remove(o)
    try:
        sc.render.engine = 'BLENDER_EEVEE'
    except TypeError:
        sc.render.engine = 'BLENDER_EEVEE_NEXT'
    try:
        sc.eevee.taa_render_samples = 48
    except Exception:
        pass
    sc.view_settings.view_transform = 'AgX'
    w = sc.world or bpy.data.worlds.new("Monde")
    sc.world = w
    w.use_nodes = True
    fond = w.node_tree.nodes["Background"]
    if nuit:
        fond.inputs[0].default_value = K.lin((22, 30, 58))
        fond.inputs[1].default_value = 0.6
    else:
        fond.inputs[0].default_value = K.lin((150, 178, 214))
        fond.inputs[1].default_value = 0.9

    def lumiere(nom, genre, pos_L, energie, rgb, cible_L=None, taille=None):
        ld = bpy.data.lights.new(nom, genre)
        ld.energy = energie
        ld.color = K.lin(rgb)[:3]
        if taille is not None:
            if genre == 'AREA':
                ld.size = taille
            else:
                ld.shadow_soft_size = taille
        ob = K.lier(bpy.data.objects.new(nom, ld))
        ob.location = K.CONV @ Vector(pos_L)
        if cible_L is not None:
            d = (K.CONV @ Vector(cible_L)) - ob.location
            ob.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
        return ob

    if nuit:
        lumiere("Lune", 'SUN', (10, 30, -20), 0.6, (150, 170, 230), cible_L=(0, 0, 0))
        for x0 in (-8, 8):
            for sx in (-1, 1):
                for sz in (-1, 1):
                    lumiere("Lanterne", 'POINT', (x0 + sx * 5.2, 3.6, sz * 5.2), 260, (255, 176, 90), taille=0.3)
                    if sz < 0:
                        lumiere("Projecteur", 'SPOT', (x0 + sx * 5.2, 3.2, sz * 5.2), 900, (255, 176, 90),
                                cible_L=(x0, 9 + HAUT_SOCLE - 4.7, 0), taille=0.2)
    else:
        lumiere("Soleil", 'SUN', (-14, 26, -22), 4.0, (255, 244, 225), cible_L=(0, 0, 0), taille=None)
        lumiere("Remplissage", 'AREA', (16, 10, -18), 2500, (200, 215, 255), cible_L=(0, 9, 0), taille=12)
        lumiere("Contre", 'AREA', (0, 18, 20), 1800, (255, 235, 210), cible_L=(0, 9, 0), taille=10)


def camera(pos_L, cible_L, focale=50):
    sc = bpy.context.scene
    cd = bpy.data.cameras.new("Cam")
    cd.lens = focale
    cam = K.lier(bpy.data.objects.new("Cam", cd))
    cam.location = K.CONV @ Vector(pos_L)
    d = (K.CONV @ Vector(cible_L)) - cam.location
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam


def rendre(nom, largeur=1600, hauteur=1000):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = largeur, hauteur
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'
    sc.render.filepath = os.path.join(PREVIEWS, nom)
    bpy.ops.render.render(write_still=True)
    print("RENDU", sc.render.filepath)


def montrer(objets, visibles):
    for o in objets:
        o.hide_render = o not in visibles


def main():
    K.vider()
    os.makedirs(PREVIEWS, exist_ok=True)
    mats = {
        "Bronze": mat_metal("Bronze", BRONZE, 0.36),
        "Fonce": mat_metal("BronzeFonce", BRONZE_FONCE, 0.5),
        "Or": mat_metal("Or", OR, 0.22),
        "Bois": mat_metal("Bois", BOIS_FONCE, 0.8, 0.0),
        "Fer": mat_metal("Fer", FER, 0.45),
        "Lampe": mat_emission("Lampe", LAMPE, 8.0),
        "Gemmes": mat_emission("Gemme", GEMME, 1.5),
        "Pierre": mat_metal("Pierre", (128, 120, 110), 0.9, 0.0),
        "Claire": mat_metal("PierreClaire", (170, 160, 146), 0.9, 0.0),
        "Plaque": mat_metal("Plaque", BRONZE_FONCE, 0.5),
        "Cristal": mat_emission("Cristal", (110, 205, 255), 2.0),
        "Texte": mat_metal("Texte", OR, 0.3),
    }
    mats["Corps"] = mats["Bronze"]
    mats["Patine"] = mats["Fonce"]
    mats["Pieces"] = mats["Or"]

    ECART = 8.0
    PIEDS = HAUT_SOCLE + PLATEFORME  # la plateforme remonte le socle et la statue
    # avant à gauche de l'image (droite de la statue = +x), après à droite
    A_av = Atelier((ECART, HAUT_SOCLE, 0), "Ancien")
    statue_avant(A_av)
    avant = A_av.finir(mats, angle=30)
    A_ap = Atelier((-ECART, PIEDS, 0), "RoiNain")
    statue_apres(A_ap)
    pieces_autour_du_mineur(A_ap)
    apres = A_ap.finir(mats, angle=40)
    socle_av = socle((ECART, HAUT_SOCLE, 0), mats)
    socle_ap = socle((-ECART, PIEDS, 0), mats, nouveau=True)
    pieces_socle = [o for o in socle_ap if o.name == "Socle_Pieces"]
    for o in pieces_socle:  # même préfixe que le nain : le jeu les retrouve ensemble (Modeles3D.pieces("RoiNain"))
        o.name = o.data.name = "RoiNain_PiecesSocle"

    print("=== triangles par pièce (après) ===")
    for o in apres + pieces_socle:
        print(f"  {o.name}: {K.triangles(o)}")
    print("  total avant :", sum(K.triangles(o) for o in avant))

    # sol
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=60)
    sol = K.objet("Sol", bm, mat_metal("Herbe", (62, 96, 44), 0.95, 0.0), convertir=False)

    tous = avant + apres + socle_av + socle_ap + [sol]

    # 1) avant / après côte à côte, jour
    scene_rendu(nuit=False)
    camera((0, 7.5, -38), (0, 7.0, 0), focale=45)
    rendre("statue_roi_avant_apres.png", 1800, 1100)
    # 3) la nouvelle statue de 3/4, vue d'un joueur au pied du socle
    scene_rendu(nuit=False)
    montrer(tous, apres + socle_ap + [sol])
    camera((-ECART - 9, 3.0, -15), (-ECART, 10.5, 0), focale=35)
    rendre("statue_roi_apres_3quarts.png", 1200, 1500)
    # 4) gros plan sur le visage et la couronne
    camera((-ECART + 2.5, PIEDS + 8.2, -7.5), (-ECART, PIEDS + 7.2, -0.6), focale=60)
    rendre("statue_roi_apres_visage.png", 1200, 1200)
    # 5) dos (cape à plis)
    camera((-ECART - 7, 7.0, 16), (-ECART, 9.5, 0), focale=40)
    rendre("statue_roi_apres_dos.png", 1200, 1400)
    # 6) les pièces : plateforme, marche et pieds du mineur
    camera((-ECART - 6.5, PIEDS + 3.5, -10.5), (-ECART, PIEDS - 2.2, -1.5), focale=40)
    rendre("statue_roi_apres_pieces.png", 1600, 1100)

    # export du nain et des pièces d'or, pieds du nain à l'origine
    for o in apres + pieces_socle:
        o.location = o.location - (K.CONV @ Vector((-ECART, PIEDS, 0)))
    K.exporter_fbx("StatueRoi.fbx", apres + pieces_socle)
    # boîte englobante dans le repère L (pieds du nain à l'origine) : à recopier dans StatueMineur.server.lua
    inv = K.CONV.inverted()
    pts = [inv @ (o.matrix_world @ Vector(c)) for o in apres + pieces_socle for c in o.bound_box]
    mn = [min(p[i] for p in pts) for i in range(3)]
    mx = [max(p[i] for p in pts) for i in range(3)]
    print("BOITE_L min", [round(v, 3) for v in mn], "max", [round(v, 3) for v in mx],
          "centre", [round((a + b) / 2, 3) for a, b in zip(mn, mx)], "lampe",
          [round(v, 3) for v in inv @ next(o for o in apres if o.name == "RoiNain_Lampe").matrix_world @
           (sum((Vector(c) for c in next(o for o in apres if o.name == "RoiNain_Lampe").bound_box), Vector()) / 8)])


main()
