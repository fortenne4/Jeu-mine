"""Statue « Au roi des mineurs », version 2 (aperçu seulement, rien n'est exporté vers le jeu).

    "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup --python blender/statue_roi_v2.py

Même design que statue_roi.py (nain couronné, pioche levée, poing sur la hanche, cape, barbe tressée),
mais le corps n'est plus un assemblage de boules et de cylindres posés : il est « modelé » en pâte
(metaballs) dont les formes se fondent les unes dans les autres, comme une statue sculptée puis coulée :
  - torse, épaules, bras et cou d'un seul tenant ; visage avec orbites creusées, yeux, paupières,
    arcade, pommettes, nez attaché ;
  - mains : doigts refermés autour du manche, poing serré sur la hanche ;
  - barbe et chevelure en mèches qui ondulent, moustache tombante, sourcils broussailleux ;
  - bottes et épaulières d'une seule pièce ; blocs aux arêtes arrondies ;
  - bronze patiné (creux plus sombres).
Sorties : previews/statue_roi_v2_*.png.
"""
import bpy
import bmesh
import math
import os
import random
import sys
from mathutils import Vector, Matrix, Euler

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)

# outils et couleurs de statue_roi.py (sans lancer son main(), qui exporterait le FBX)
with open(os.path.join(ICI, "statue_roi.py"), encoding="utf-8") as f:
    _source = f.read()
exec(compile(_source.replace("\nmain()\n", "\n"), os.path.join(ICI, "statue_roi.py"), "exec"), globals())
# noqa pour tout le fichier : Atelier, balayage, loft, ellipsoide, anneau_axe, socle, scene_rendu, camera,
# rendre, montrer, statue_apres, pieces_autour_du_mineur, mat_metal, mat_emission, couleurs, HAUT_SOCLE…

rad = math.radians
K_bm_cube_origine = K.bm_cube  # noqa: F821


def bm_cube_arrondi(M):
    """Bloc aux arêtes arrondies."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.2, offset_type='PERCENT', segments=3,
                    profile=0.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return bm


# =====================================================================
# Pâte à modeler (metaballs) : les formes d'une même pâte se fondent
# =====================================================================

def part_visible(raideur, seuil):
    """Fraction du rayon d'influence réellement visible (champ s(1-r²)³ coupé au seuil)."""
    return math.sqrt(1 - (seuil / raideur) ** (1 / 3))


FACTEUR_RESOLUTION = 1.0  # > 1 : pâte plus grossière (version allégée pour le jeu)
CUITS = {}  # maillages cuits, par nom de pâte (pour retirer les faces cachées)


class Pate:
    def __init__(self, A, nom, piece, resolution=0.03, seuil=0.6):
        mb = bpy.data.metaballs.new(nom)
        mb.resolution = mb.render_resolution = resolution * FACTEUR_RESOLUTION
        mb.threshold = seuil
        self.mb, self.seuil, self.A, self.piece, self.nom = mb, seuil, A, piece, nom
        self.ob = K.lier(bpy.data.objects.new(nom, mb))  # noqa: F821
        self.ob.matrix_world = Matrix.Translation(A.decal_B) @ K.CONV  # noqa: F821

    def ell(self, c, demi, rot=(0, 0, 0), raideur=4.0, negatif=False):
        e = self.mb.elements.new(type='ELLIPSOID')
        e.co = Vector(c)
        e.radius = 1 / part_visible(raideur, self.seuil)
        e.size_x, e.size_y, e.size_z = demi
        e.stiffness = raideur
        e.rotation = Euler(rot, 'XYZ').to_quaternion()
        e.use_negative = negatif
        return e

    def boule(self, c, r, raideur=4.0, negatif=False):
        return self.ell(c, (r, r, r), raideur=raideur, negatif=negatif)

    def os_(self, a, b, r, raideur=4.0):
        """Capsule de a à b, rayon visible r."""
        a, b = Vector(a), Vector(b)
        d = b - a
        e = self.mb.elements.new(type='CAPSULE')
        e.co = (a + b) / 2
        e.radius = r / part_visible(raideur, self.seuil)
        e.size_x = max(d.length / 2, 1e-3)
        e.stiffness = raideur
        e.rotation = Vector((1, 0, 0)).rotation_difference(d.normalized())
        return e

    def chaine(self, points, rayons, raideur=4.0):
        for i in range(len(points) - 1):
            self.os_(points[i], points[i + 1], (rayons[i] + rayons[i + 1]) / 2, raideur)

    def meche(self, points, largeurs, epaisseurs, avant=(0, 0, -1), pas=0.07, raideur=6.0):
        """Mèche plate (ruban) le long d'une ligne : largeur et épaisseur interpolées, face tournée vers `avant`."""
        pts = [Vector(p) for p in points]
        longueurs = [0.0]
        for a, b in zip(pts, pts[1:]):
            longueurs.append(longueurs[-1] + (b - a).length)
        total = longueurs[-1]
        n = max(2, int(total / pas))
        av = Vector(avant).normalized()
        for k in range(n + 1):
            s = total * k / n
            i = min(len(pts) - 2, max(0, next((j for j in range(len(longueurs) - 1) if longueurs[j + 1] >= s), len(pts) - 2)))
            f = (s - longueurs[i]) / max(longueurs[i + 1] - longueurs[i], 1e-6)
            c = pts[i] + (pts[i + 1] - pts[i]) * f
            t = (pts[i + 1] - pts[i]).normalized()
            u = k / n
            j = u * (len(largeurs) - 1)
            j0 = min(int(j), len(largeurs) - 2)
            w = largeurs[j0] + (largeurs[j0 + 1] - largeurs[j0]) * (j - j0)
            e_ = epaisseurs[j0] + (epaisseurs[j0 + 1] - epaisseurs[j0]) * (j - j0)
            z = av - t * av.dot(t)
            if z.length < 1e-4:
                z = Vector((1, 0, 0))
            z.normalize()
            x = t.cross(z)
            rot = Matrix((x, t, z)).transposed().to_quaternion()
            el = self.ell(c[:], (w, pas * 2.4, e_), raideur=raideur)
            el.rotation = rot

    def cuire(self):
        """Transforme la pâte en maillage et le range dans la pièce de l'atelier."""
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(self.ob.evaluated_get(dg))
        ob = K.lier(bpy.data.objects.new(self.ob.name + "_cuit", me))  # noqa: F821
        ob.matrix_world = self.ob.matrix_world.copy()
        bpy.data.objects.remove(self.ob)
        for p in me.polygons:
            p.use_smooth = True
        self.A.pieces.setdefault(self.piece, []).append(ob)
        CUITS[self.nom] = ob
        return ob


# =====================================================================
# La statue v2
# =====================================================================

# bras (mêmes poses que la v1)
S_D, E_D, W_D = Vector((1.95, 5.85, 0.05)), Vector((2.75, 7.15, 0.15)), Vector((2.35, 8.55, -0.15))
S_G, E_G, W_G = Vector((-1.95, 5.85, 0.05)), Vector((-2.95, 4.55, 0.35)), Vector((-2.5, 3.6, -0.15))


def corps(A):
    """Torse, cou, tête, bras, jambes : une seule pâte de bronze."""
    P = Pate(A, "PateCorps", "Corps")
    # bassin, ventre, poitrine, pectoraux, trapèzes, deltoïdes
    P.ell((0, 2.75, 0.0), (1.6, 0.8, 1.38), raideur=6)
    P.ell((0, 3.75, -0.18), (1.78, 1.05, 1.58), raideur=6)
    P.ell((0, 4.9, -0.05), (1.85, 1.0, 1.42), raideur=6)
    for sx in (-1, 1):
        P.ell((sx * 1.85, 5.72, 0.05), (0.72, 0.72, 0.75), raideur=6)
    P.ell((0, 5.75, 0.15), (1.6, 0.5, 1.05), raideur=6)
    P.os_((0, 5.9, 0.12), (0, 6.75, 0.0), 0.62, raideur=6)
    P.cuire()

    # tête (pâte à part : morceau « Tete » du jeu, mieux détaillé)
    P = Pate(A, "PateTete", "Tete_Corps", resolution=0.022)
    P.os_((0, 6.15, 0.1), (0, 6.75, 0.0), 0.6, raideur=6)
    P.ell((0, 7.35, 0.02), (0.9, 0.98, 0.95), raideur=6)
    P.ell((0, 6.95, -0.32), (0.82, 0.55, 0.68), raideur=6)  # mâchoire et joues
    P.ell((0, 7.86, -0.5), (0.72, 0.3, 0.4), raideur=3)  # front
    P.os_((-0.6, 7.62, -0.76), (0.6, 7.62, -0.76), 0.14, raideur=4)  # arcade sourcilière
    for sx in (-1, 1):
        P.ell((sx * 0.34, 7.42, -0.95), (0.18, 0.12, 0.15), raideur=6, negatif=True)  # orbite
        P.ell((sx * 0.42, 7.14, -0.66), (0.2, 0.13, 0.15), raideur=3)  # pommette
        P.ell((sx * 0.92, 7.3, 0.06), (0.11, 0.27, 0.19), rot=(0, sx * 0.3, 0), raideur=8)  # oreille
    # nez : arête, bout rond, ailes (attachés au visage)
    P.os_((0, 7.58, -0.88), (0, 7.18, -1.06), 0.12, raideur=5)
    P.ell((0, 7.06, -1.1), (0.21, 0.19, 0.19), raideur=5)
    for sx in (-1, 1):
        P.ell((sx * 0.17, 7.0, -1.0), (0.12, 0.1, 0.11), raideur=8)
    P.cuire()

    P = Pate(A, "PateMembres", "Corps")
    # bras : épaule -> coude -> poignet, avant-bras plus épais (muscle)
    for S, E, W in ((S_D, E_D, W_D), (S_G, E_G, W_G)):
        P.os_(S, E, 0.6, raideur=6)
        P.os_(E, W, 0.5, raideur=6)
        P.ell((E + (W - E) * 0.3)[:], (0.6, 0.6, 0.6), raideur=6)
    # jambes (le haut est sous la tunique)
    for sx in (-1, 1):
        P.os_((sx * 0.85, 2.5, 0.0), (sx * 0.92, 1.25, 0.0), 0.6, raideur=6)
    P.cuire()

    # yeux : globe enfoncé sous une paupière lourde (regard sévère, plissé)
    for sx in (-1, 1):
        Y = Pate(A, "PateOeil" + ("D" if sx > 0 else "G"), "Tete_Corps", resolution=0.012)
        Y.ell((sx * 0.34, 7.41, -0.86), (0.13, 0.1, 0.09), raideur=6)
        Y.ell((sx * 0.34, 7.47, -0.88), (0.15, 0.065, 0.085), rot=(0.35, 0, -sx * 0.15), raideur=3)  # paupière haute
        Y.ell((sx * 0.34, 7.33, -0.88), (0.12, 0.035, 0.07), rot=(-0.2, 0, sx * 0.1), raideur=3)  # paupière basse
        Y.cuire()


def mains(A, H, d, p):
    """Main droite serrée sur le manche (axe d, centre H), poing gauche sur la hanche."""
    M = Pate(A, "PateMainD", "Mains_Corps", resolution=0.02)
    w = d.cross(p).normalized()  # vers l'avant de la main
    # dos de la main et poignet
    M.ell((H + p * 0.3 + w * 0.05)[:], (0.3, 0.42, 0.36), raideur=6)
    M.os_((H + p * 0.3 - d * 0.55)[:], (H + p * 0.3)[:], 0.36, raideur=6)
    # quatre doigts enroulés autour du manche (rayon 0.2)
    for i in range(4):
        c = H + d * (0.28 - 0.19 * i)
        r = 0.105 - 0.008 * i
        pts = []
        for k in range(5):
            a = rad(-10 + 62 * k)
            pts.append(c + (p * math.cos(a) + w * math.sin(a)) * 0.31)
        M.chaine(pts, [r * 1.15, r, r, r * 0.95, r * 0.85], raideur=8)
    # pouce par-dessus les doigts
    M.chaine([H + p * 0.3 - w * 0.25 + d * 0.15, H - w * 0.33 + d * 0.32, H - p * 0.2 - w * 0.25 + d * 0.38],
             [0.13, 0.12, 0.1], raideur=8)
    M.cuire()

    G = Pate(A, "PateMainG", "Mains_Corps", resolution=0.02)
    dg = (W_G - E_G).normalized()
    F = W_G + dg * 0.35
    G.ell(F[:], (0.38, 0.4, 0.36), raideur=6)
    G.os_((F - dg * 0.5)[:], F[:], 0.34, raideur=6)
    for i in range(4):  # phalanges repliées (face au corps)
        y = -0.25 + 0.165 * i
        G.chaine([F + Vector((0.2, y, -0.26)), F + Vector((0.05, y, -0.4)), F + Vector((-0.12, y - 0.02, -0.33))],
                 [0.12, 0.11, 0.1], raideur=8)
    G.chaine([F + Vector((0.18, 0.3, -0.1)), F + Vector((0.12, 0.42, -0.3)), F + Vector((-0.02, 0.3, -0.42))],
             [0.13, 0.12, 0.1], raideur=8)
    G.cuire()


def barbe(A):
    """Barbe en mèches plates qui ondulent, moustache, favoris, chevelure, sourcils broussailleux."""
    random.seed(5)
    B = Pate(A, "PateBarbe", "Barbe_Patine", resolution=0.022)
    # masse (comble le dessous des mèches)
    B.ell((0, 6.45, -0.72), (0.88, 0.5, 0.45), raideur=6)
    B.ell((0, 5.85, -1.05), (0.85, 0.62, 0.4), raideur=6)
    B.ell((0, 5.3, -1.32), (0.66, 0.5, 0.3), raideur=6)

    def meche_barbe(x0, y0, z0, long_, largeur, phase, couche):
        pts = []
        for k in range(9):
            s = k / 8
            y = y0 - long_ * s
            x = x0 * (1 - 0.3 * s) + 0.09 * math.sin(s * 5.5 + phase) * (0.3 + s)
            z = z0 - 0.75 * math.sin(min(1.0, s * 1.25) * math.pi / 2) - couche * 0.1
            if s > 0.82:  # la pointe se recourbe
                x += (0.12 if x0 >= 0 else -0.12) * (s - 0.82) / 0.18
                z -= 0.08 * (s - 0.82) / 0.18
            pts.append((x, y, z))
        B.meche(pts, [largeur * 0.9, largeur, largeur * 0.85, largeur * 0.45, 0.03],
                [0.1, 0.12, 0.11, 0.08, 0.03], pas=0.06, raideur=6.5)

    # couche du fond : 11 mèches de la mâchoire au ventre
    for i in range(11):
        f = i / 10 * 2 - 1
        a = f * 1.15
        meche_barbe(math.sin(a) * 0.9, 6.78 - 0.35 * abs(f), -0.62 - 0.38 * math.cos(a),
                    2.25 - 0.75 * abs(f) + random.uniform(-0.1, 0.1), 0.24, i * 1.7, 0)
    # couche de devant, plus courte, qui chevauche les sillons
    for i in range(7):
        f = (i + 0.5) / 7 * 2 - 1
        a = f * 0.95
        meche_barbe(math.sin(a) * 0.72, 6.6 - 0.25 * abs(f), -0.95 - 0.12 * math.cos(a),
                    1.6 - 0.5 * abs(f) + random.uniform(-0.1, 0.1), 0.22, i * 2.3 + 1, 1)
    # favoris : larges, plaqués sur les joues
    for sx in (-1, 1):
        for k in range(3):
            B.meche([(sx * (0.8 + 0.04 * k), 7.5 - 0.05 * k, -0.15 - 0.12 * k), (sx * (0.9 + 0.02 * k), 7.0, -0.35 - 0.12 * k),
                     (sx * (0.86 - 0.05 * k), 6.55, -0.6 - 0.1 * k)], [0.09, 0.13, 0.15], [0.07, 0.09, 0.1],
                    avant=(sx, 0, -0.4), raideur=6)
    B.cuire()

    # moustache : 3 mèches plates par côté, qui tombent en pointe sur la barbe
    M = Pate(A, "PateMoustache", "Barbe_Patine", resolution=0.018)
    for sx in (-1, 1):
        for k in range(3):
            dy, dz = -0.05 * k, -0.04 * k
            M.meche([(sx * 0.04, 6.94 + dy, -1.14 + dz), (sx * 0.4, 6.88 + dy, -1.14 + dz), (sx * 0.72, 6.68 + dy, -1.05 + dz),
                     (sx * (0.93 - 0.04 * k), 6.36 + dy, -0.98 + dz), (sx * (1.02 - 0.08 * k), 5.95 + dy * 2, -0.95 + dz)],
                    [0.1, 0.12, 0.11, 0.07, 0.02], [0.07, 0.08, 0.07, 0.05, 0.02], avant=(0, 0.3, -1), pas=0.045, raideur=4)
    M.cuire()

    C = Pate(A, "PateCheveux", "Barbe_Patine", resolution=0.025)
    C.ell((0, 7.35, 0.38), (0.92, 0.85, 0.68), raideur=6)
    for i in range(11):  # mèches sur la nuque
        a = rad(-75 + 150 * i / 10)
        x0, z0 = math.sin(a) * 0.9, 0.22 + math.cos(a) * 0.72
        C.meche([(x0, 7.7, z0 - 0.12), (x0 * 1.05, 7.0, z0 + 0.04), (x0 * 1.08, 6.4, z0 + 0.1 + 0.05 * math.sin(i)),
                 (x0 * 1.04, 6.15, z0 + 0.06)], [0.17, 0.2, 0.15, 0.04], [0.08, 0.1, 0.09, 0.03],
                avant=(math.sin(a), 0, math.cos(a)), raideur=6)
    C.cuire()

    # sourcils : mèches plates qui partent du nez et rebiquent vers l'extérieur
    S = Pate(A, "PateSourcils", "Barbe_Patine", resolution=0.012)
    for sx in (-1, 1):
        for k in range(4):
            dy = 0.035 * k
            S.meche([(sx * 0.08, 7.66 + dy, -1.0 + 0.01 * k), (sx * 0.35, 7.72 + dy, -0.99 + 0.01 * k),
                     (sx * 0.62, 7.8 + dy * 1.4, -0.88 + 0.01 * k), (sx * (0.84 + 0.04 * k), 7.95 + dy * 2.2, -0.66 + 0.02 * k)],
                    [0.05, 0.07, 0.06, 0.02], [0.04, 0.05, 0.045, 0.02], avant=(0, 0.25, -1), pas=0.035, raideur=4)
    S.cuire()


def surface(ob):
    """Arbre de recherche sur le maillage cuit (coordonnées locales = repère L)."""
    from mathutils.bvhtree import BVHTree
    me = ob.data
    return BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])


def sur(arbre, origine, direction, retrait=0.0):
    """Point de la surface touché par un rayon parti de l'intérieur (None si rien)."""
    d = Vector(direction).normalized()
    hit = arbre.ray_cast(Vector(origine) + d * 4.0, -d, 8.0)
    if hit[0] is None:
        return None
    return hit[0] - d * retrait


def cuirasse(A):
    """Cuirasse bombée posée sur le torse ; lames et rivets suivent sa surface."""
    C = Pate(A, "PateCuirasse", "Corps", resolution=0.03)
    C.ell((0, 3.75, -0.2), (1.84, 1.08, 1.66), raideur=6)
    C.ell((0, 4.9, -0.07), (1.9, 1.02, 1.5), raideur=6)
    ob = C.cuire()
    arbre = surface(ob)
    for y, cz in ((4.05, -0.15), (4.8, -0.08)):
        anneau = []
        for i in range(73):
            t = 2 * math.pi * i / 72
            q = sur(arbre, (0, y, cz), (math.sin(t), 0, -math.cos(t)), retrait=-0.015)
            if q is not None:
                anneau.append(q)
        A("Patine", balayage(anneau, [(0.055, 0.055)] * len(anneau), seg=10, ref=(0, 1, 0)))  # noqa: F821
        for ang in (-150, -125, -100, -62, -38, 38, 62, 100, 125, 150):
            t = rad(ang)
            q = sur(arbre, (0, y + 0.15, cz), (math.sin(t), 0, -math.cos(t)))
            if q is not None:
                A("Or", ellipsoide(q[:], (0.07, 0.07, 0.07), u=10, v=8))  # noqa: F821


def bottes_et_epaulieres(A):
    for sx in (-1, 1):
        x0 = sx * 0.95
        Bt = Pate(A, "PateBotte" + ("D" if sx > 0 else "G"), "Patine", resolution=0.03)
        Bt.os_((x0, 0.6, 0.0), (x0, 1.4, 0.0), 0.64, raideur=6)  # tige
        Bt.ell((x0, 0.42, -0.35), (0.72, 0.4, 1.0), raideur=6)  # pied
        Bt.ell((x0, 0.48, -1.0), (0.6, 0.4, 0.48), raideur=8)  # bout renforcé
        Bt.ell((x0, 0.36, 0.42), (0.58, 0.34, 0.4), raideur=8)  # talon
        Bt.ell((x0, 1.5, 0.0), (0.82, 0.2, 0.82), raideur=8)  # revers
        Bt.cuire()
        A("Patine", loft([(0.0, 0.84, 1.22, x0, -0.36), (0.18, 0.84, 1.22, x0, -0.36)], seg=32))  # semelle  # noqa: F821
        A("Or", K.bm_tore(K.T((x0, 1.6, 0.0)), R=0.85, r=0.06, seg=28, segp=6))  # noqa: F821
        A("Or", K.bm_tore(K.T((x0, 0.82, -0.08)), R=0.68, rz=0.8, r=0.05, seg=28, segp=6))  # sangle  # noqa: F821

        # épaulière : dôme et lame inférieure fondus, crête et liseré d'or
        Ep = Pate(A, "PateEpaule" + ("D" if sx > 0 else "G"), "Patine", resolution=0.03)
        c = Vector((sx * 2.02, 6.05, 0.05))
        Ep.ell(c[:], (1.02, 0.5, 1.12), rot=(0, 0, -sx * 0.38), raideur=8)
        Ep.ell((sx * 2.32, 5.55, 0.05), (0.86, 0.3, 1.0), rot=(0, 0, -sx * 0.6), raideur=8)
        arbre = surface(Ep.cuire())
        # liserés d'or qui suivent le bord de chaque lame, rivets sur le dôme
        for centre, angz, dy in ((c, -sx * 0.38, -0.02),):
            R = Euler((0, 0, angz)).to_matrix()
            o = centre + R @ Vector((0, dy, 0))
            bord = []
            for i in range(65):
                t = 2 * math.pi * i / 64
                q = sur(arbre, o, R @ Vector((math.cos(t), 0, math.sin(t))), retrait=-0.02)
                if q is not None:
                    bord.append(q)
            A("Or", balayage(bord, [(0.055, 0.055)] * len(bord), seg=10, ref=R @ Vector((0, 1, 0))))  # noqa: F821
        R = Euler((0, 0, -sx * 0.38)).to_matrix()
        for t in (-0.9, -0.3, 0.3, 0.9, 2.4, 3.0, 3.6):
            q = sur(arbre, c, R @ Vector((math.cos(t) * 0.75, 0.66, math.sin(t) * 0.75)))
            if q is not None:
                A("Or", ellipsoide(q[:], (0.07, 0.07, 0.07), u=10, v=8))  # noqa: F821
        sommet = sur(arbre, c, R @ Vector((0, 1, 0)))
        if sommet is not None:
            A("Or", ellipsoide(sommet[:], (0.14, 0.1, 0.14), u=12, v=8))  # noqa: F821


def habits(A):
    """Tunique, tassettes, ceinture, bourse, cape, col de fourrure, brassards (repris de la v1)."""
    CUITS["Tunique"] = A("Corps", loft([(1.55, 2.02, 1.78, 0, 0, 0.07), (2.0, 1.95, 1.72, 0, 0, 0.05), (2.6, 1.88, 1.64, 0, 0, 0.03),  # noqa: F821
                     (3.25, 1.9, 1.66, 0, -0.02, 0.0)], seg=66, k=11))
    A("Or", loft([(1.5, 2.1, 1.86, 0, 0, 0.07), (1.68, 2.08, 1.84, 0, 0, 0.07)], seg=66, k=11))  # noqa: F821
    for ang in (-62, -30, 0, 30, 62):
        t = rad(ang)
        x, z = math.sin(t) * 1.93, -math.cos(t) * 1.68
        rot = (rad(-12), -t, 0)
        A("Patine", K.bm_cube(K.T((x, 2.55, z), rot, (0.85 if ang else 0.95, 1.05, 0.12))))  # noqa: F821
        A("Or", K.bm_cube(K.T((x * 1.02, 2.06, z * 1.02 - 0.03), rot, (0.9 if ang else 1.0, 0.1, 0.14))))  # noqa: F821
        A("Or", ellipsoide((x * 1.05, 2.85, z * 1.05 - 0.05), (0.08, 0.08, 0.08), u=8, v=6))  # noqa: F821
    # ceinture
    A("Patine", loft([(3.02, 2.0, 1.72, 0, -0.06), (3.58, 2.12, 1.86, 0, -0.14)], seg=56))  # noqa: F821
    A("Or", K.bm_tore(K.T((0, 3.03, -0.06)), R=2.01, rz=1.73, r=0.05, seg=40, segp=6))  # noqa: F821
    A("Or", K.bm_tore(K.T((0, 3.57, -0.14)), R=2.13, rz=1.87, r=0.05, seg=40, segp=6))  # noqa: F821
    bz = -2.04
    for (dx, dy, w, h) in ((0, 0.36, 1.25, 0.16), (0, -0.36, 1.25, 0.16), (0.55, 0, 0.16, 0.88), (-0.55, 0, 0.16, 0.88)):
        A("Or", K.bm_cube(K.T((dx, 3.3 + dy, bz), (0, 0, 0), (w, h, 0.2))))  # noqa: F821
    A("Or", ellipsoide((0, 3.3, bz - 0.04), (0.28, 0.24, 0.12)))  # noqa: F821
    for sx in (-1, 1):
        for sy in (-1, 1):
            A("Or", ellipsoide((sx * 0.55, 3.3 + sy * 0.36, bz - 0.1), (0.07, 0.07, 0.06), u=8, v=6))  # noqa: F821
    A("Patine", ellipsoide((1.8, 2.82, -0.95), (0.36, 0.45, 0.28), rot=(0, rad(-35), 0)))  # noqa: F821
    A("Patine", K.bm_cube(K.T((1.84, 3.1, -1.0), (rad(-15), rad(-35), 0), (0.66, 0.3, 0.12))))  # noqa: F821
    A("Or", ellipsoide((1.96, 3.0, -1.18), (0.07, 0.07, 0.05), u=8, v=6))  # noqa: F821

    # cape (comme la v1) + bordure brodée d'or
    anneaux_cape = [(6.15, 1.85, 1.35), (5.5, 2.25, 1.72), (4.6, 2.42, 1.98), (3.4, 2.5, 2.08), (2.0, 2.6, 2.18), (0.45, 2.75, 2.38)]
    nu, nv = 40, 16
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
    K.modif(cape, 'SOLIDIFY', thickness=0.12, offset=-1)  # noqa: F821
    K.modif(cape, 'SUBSURF', levels=2, render_levels=2)  # noqa: F821
    K.appliquer(cape)  # noqa: F821
    amax = rad(94)
    pts = []
    for i in range(61):
        a = -amax + 2 * amax * i / 60
        pli = 1 + 0.095 * math.sin(9 * a + 0.4)
        pts.append((math.sin(a) * 2.75 * pli, 0.62, math.cos(a) * 2.38 * pli))
    A("Or", balayage(pts, [(0.09, 0.05)] * len(pts), seg=8, ref=(0, 1, 0), bouts=True))  # noqa: F821
    for sx in (-1, 1):  # fermoirs de la cape
        c = (sx * 1.5, 6.05, -0.55)
        A("Or", ellipsoide(c, (0.2, 0.2, 0.09), (rad(-30), 0, 0), u=16, v=10))  # noqa: F821
        A("Or", K.bm_tore(K.T(c, (rad(60), 0, 0)), R=0.2, r=0.04, seg=20, segp=6))  # noqa: F821
    # col de fourrure (touffes fondues ensemble)
    F = Pate(A, "PateFourrure", "Patine", resolution=0.03)
    random.seed(3)
    for i in range(30):
        t = 2 * math.pi * i / 30
        if math.cos(t) < 0 and abs(math.sin(t) * 1.3) < 1.2:
            continue  # pas de touffe devant : elle traverserait la barbe
        F.ell((math.sin(t) * 1.3, 6.3 + random.uniform(-0.05, 0.08), math.cos(t) * 1.06),
              (random.uniform(0.28, 0.36), random.uniform(0.24, 0.3), random.uniform(0.28, 0.36)),
              rot=(random.uniform(-0.4, 0.4), t, random.uniform(-0.4, 0.4)), raideur=10)
    F.cuire()
    # brassards
    for S, E, W in ((S_D, E_D, W_D), (S_G, E_G, W_G)):
        axe = (W - E).normalized()
        p0, p1 = E + (W - E) * 0.3, E + (W - E) * 0.95
        A("Patine", balayage([p0, (p0 + p1) / 2, p1], [(0.66, 0.66), (0.61, 0.61), (0.55, 0.55)], seg=32, ref=(0, 0, -1)))  # noqa: F821
        A("Or", anneau_axe(p0, axe, 0.65, 0.05, seg=32))  # noqa: F821
        A("Or", anneau_axe(p1, axe, 0.55, 0.05, seg=32))  # noqa: F821
        for k in range(4):
            q = p0 + (p1 - p0) * (0.25 + 0.17 * k)
            A("Or", ellipsoide((q + Vector((0, 0, -0.62)))[:], (0.06, 0.06, 0.05), u=8, v=6))  # noqa: F821


def tresses(A):
    """Trois nattes sur le ventre, bagues dorées (comme la v1)."""
    for (x0, y0, y1, z0, z1) in ((0.0, 4.8, 2.85, -1.98, -2.18), (-0.55, 5.0, 3.55, -1.86, -2.24), (0.55, 5.0, 3.55, -1.86, -2.24)):
        n = int((y0 - y1) / 0.06)
        cour = []
        for i in range(n + 1):
            f = i / n
            y = y0 - (y0 - y1) * f
            z = z0 + (z1 - z0) * f - 0.16 * math.sin(math.pi * min(1, f * 1.4))
            cour.append((Vector((x0, y, z)), 0.22 - 0.06 * f))
        A("Patine", balayage([c for c, _ in cour], [(r, r * 0.72) for _, r in cour], seg=16, ref=(1, 0, 0),  # noqa: F821
                             k=3, amp=0.22, torsion=0.55))
        c_fin, _ = cour[-1]
        yb, zb = c_fin.y - 0.12, c_fin.z
        A("Or", loft([(yb - 0.14, 0.16, 0.13, x0, zb), (yb + 0.14, 0.16, 0.13, x0, zb)], seg=20))  # noqa: F821
        for dy in (-0.14, 0.14):
            A("Or", K.bm_tore(K.T((x0, yb + dy, zb)), R=0.17, rz=0.14, r=0.035, seg=20, segp=6))  # noqa: F821
        A("Patine", loft([(yb - 0.6, 0.04, 0.04, x0, zb - 0.02), (yb - 0.38, 0.17, 0.13, x0, zb), (yb - 0.14, 0.12, 0.1, x0, zb)], seg=16, k=7))  # noqa: F821


def pioche(A):
    """Pioche (forme de la v1), manche tenu par la main droite."""
    dirb = (W_D - E_D).normalized()
    H = W_D + dirb * 0.45
    d = Vector((-0.62, 0.78, 0.0)).normalized()
    p = Vector((d.y, -d.x, 0.0))
    A_ = H - d * 1.6
    B = H + d * 3.75
    pts = [A_ + (B - A_) * (i / 12) for i in range(13)]
    A("Patine", balayage(pts, [(0.2 - 0.03 * i / 12, 0.2 - 0.03 * i / 12) for i in range(13)], seg=20, ref=(0, 0, -1)))  # noqa: F821
    A("Patine", ellipsoide(A_ - d * 0.05, (0.26, 0.2, 0.26), rot=(0, 0, math.atan2(-d.x, d.y))))  # noqa: F821
    for i in range(4):
        A("Patine", anneau_axe(A_ + d * (0.12 + 0.15 * i), d, 0.2, 0.05, seg=18, segp=6))  # noqa: F821
    A("Or", balayage([B - d * 0.45, B, B + d * 0.45], [(0.36, 0.3)] * 3, seg=20, ref=p, expo=0.45))  # noqa: F821
    A("Or", balayage([B - d * 0.5, B - d * 0.4], [(0.4, 0.34)] * 2, seg=20, ref=p, expo=0.45))  # noqa: F821
    A("Or", balayage([B + d * 0.4, B + d * 0.5], [(0.4, 0.34)] * 2, seg=20, ref=p, expo=0.45))  # noqa: F821
    A("Or", K.bm_cube(K.T((B + d * 0.56)[:], (0, 0, math.atan2(-d.x, d.y)), (0.22, 0.14, 0.34))))  # noqa: F821
    for sd in (-0.2, 0.2):
        for sz in (-1, 1):
            A("Or", ellipsoide((B + d * sd + Vector((0, 0, sz * 0.33)))[:], (0.07, 0.07, 0.05), u=8, v=6))  # noqa: F821
    pts, rs = [], []
    for i in range(17):
        s = i / 16
        pts.append(B + p * (0.3 + 2.15 * s) - d * (0.6 * s * s))
        rs.append((0.27 * (1 - s) ** 0.8 + 0.025, 0.23 * (1 - s) ** 0.8 + 0.02))
    A("Or", balayage(pts, rs, seg=16, ref=d, expo=0.7))  # noqa: F821
    pts, rs = [], []
    for i in range(13):
        s = i / 12
        pts.append(B - p * (0.3 + 1.55 * s) - d * (0.35 * s * s))
        rs.append((0.26 * (1 - s) + 0.05, 0.22 + 0.16 * s))
    A("Or", balayage(pts, rs, seg=16, ref=d, expo=0.5))  # noqa: F821
    A("Or", balayage([B + p * 0.3, B + p * 1.4 - d * 0.16], [(0.3, 0.06), (0.15, 0.04)], seg=10, ref=d))  # noqa: F821
    return H, d, p


def couronne(A):
    """Couronne de la v1 (calotte, bandeau, gemmes, lampe, fleurons, arceaux, globe)."""
    Y0 = 8.12
    A("Patine", ellipsoide((0, 8.2, 0.02), (0.98, 0.66, 1.0), u=32, v=16))  # noqa: F821
    A("Or", loft([(Y0, 1.06, 1.08), (Y0 + 0.5, 1.11, 1.13)], seg=64, bas=False, haut=False))  # noqa: F821
    A("Or", loft([(Y0, 0.94, 0.96), (Y0 + 0.5, 0.94, 0.96)], seg=64, bas=False, haut=False))  # noqa: F821
    for y, R in ((Y0, 1.07), (Y0 + 0.5, 1.12)):
        A("Or", K.bm_tore(K.T((0, y, 0)), R=R, rz=R + 0.02, r=0.055, seg=48, segp=6))  # noqa: F821
    for ang in (60, 120, 180, 240, 300):
        t = rad(ang)
        c = (math.sin(t) * 1.11, Y0 + 0.25, -math.cos(t) * 1.13)
        A("Gemmes", ellipsoide(c, (0.13, 0.15, 0.08), (0, math.pi - t, 0), u=12, v=8))  # noqa: F821
        A("Or", K.bm_tore(K.T(c, (rad(90), math.pi - t, 0)), R=0.15, r=0.035, seg=16, segp=6))  # noqa: F821
    A("Or", K.bm_tore(K.T((0, Y0 + 0.25, -1.15), (rad(90), 0, 0)), R=0.25, r=0.07, seg=24, segp=8))  # noqa: F821
    A("Or", loft([(-0.08, 0.27, 0.27), (0.06, 0.27, 0.27)], seg=24, M=K.T((0, Y0 + 0.25, -1.12), (rad(90), 0, 0))))  # noqa: F821
    A("Lampe", ellipsoide((0, Y0 + 0.25, -1.21), (0.21, 0.21, 0.08), u=16, v=8))  # noqa: F821
    for k in range(8):
        t = 2 * math.pi * k / 8
        R = 1.1
        base = K.T((math.sin(t) * R, Y0 + 0.48, -math.cos(t) * R), (0, math.pi - t, 0))  # noqa: F821
        if k % 2 == 0:
            A("Or", loft([(0, 0.17, 0.06), (0.22, 0.21, 0.07), (0.46, 0.09, 0.05), (0.68, 0.015, 0.015)], seg=8, M=base))  # noqa: F821
            for sxf in (-1, 1):
                A("Or", ellipsoide((base @ Vector((sxf * 0.2, 0.18, 0)))[:], (0.12, 0.07, 0.05),  # noqa: F821
                                   rot=(0, math.pi - t, rad(-40 * sxf)), u=12, v=8))
            A("Or", ellipsoide((base @ Vector((0, 0.76, 0)))[:], (0.08, 0.08, 0.08), u=12, v=8))  # noqa: F821
        else:
            A("Or", loft([(0, 0.12, 0.05), (0.32, 0.015, 0.015)], seg=8, M=base))  # noqa: F821
            A("Or", ellipsoide((base @ Vector((0, 0.38, 0)))[:], (0.07, 0.07, 0.07), u=12, v=8))  # noqa: F821
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        pts, rs = [], []
        for i in range(13):
            e = rad(90) * i / 12
            Rh = 1.07 * math.cos(e)
            pts.append((math.sin(t) * Rh, Y0 + 0.48 + 0.62 * math.sin(e), -math.cos(t) * Rh))
            rs.append((0.07, 0.1))
        A("Or", balayage(pts, rs, seg=10, ref=(0, 1, 0)))  # noqa: F821
        for i in (3, 6, 9):
            A("Or", ellipsoide(pts[i], (0.07, 0.07, 0.07), u=8, v=6))  # noqa: F821
    yo = Y0 + 1.18
    A("Or", ellipsoide((0, yo, 0), (0.22, 0.22, 0.22), u=16, v=10))  # noqa: F821
    A("Or", K.bm_tore(K.T((0, yo, 0)), R=0.22, r=0.035, seg=20, segp=6))  # noqa: F821
    A("Gemmes", loft([(yo + 0.16, 0.11, 0.11), (yo + 0.35, 0.12, 0.12), (yo + 0.6, 0.01, 0.01)], seg=6))  # noqa: F821


# coins de la corniche (repère des pieds du nain) : le jeu y pose aussi une lueur et des étincelles
COINS_CRISTAUX = [(sx * 2.82, sz * 2.82) for sx in (-1, 1) for sz in (-1, 1)]


def cristal(A, base, direction, hauteur, rayon, tour):
    """Prisme à six pans terminé en pointe, et son cœur lumineux (vu à travers le verre dans le jeu)."""
    M = Matrix.Translation(Vector(base)) @ aligne_y(direction) @ Euler((0, tour, 0)).to_matrix().to_4x4()  # noqa: F821
    A("Cristaux", loft([(-0.15, rayon * 0.9, rayon * 0.9), (hauteur * 0.72, rayon, rayon),  # noqa: F821
                        (hauteur, 0.012, 0.012)], seg=6, M=M))
    r = rayon * 0.42
    A("CoeurCristal", loft([(0.0, r, r), (hauteur * 0.62, r, r), (hauteur * 0.84, 0.01, 0.01)], seg=6, M=M))  # noqa: F821


def cristaux(A):
    """Une grappe par coin de la corniche : un grand cristal et ses éclats, penchés vers l'extérieur."""
    rng = random.Random(21)
    for i, (cx, cz) in enumerate(COINS_CRISTAUX):
        dehors = Vector((cx, 0, cz)).normalized()
        cristal(A, (cx, 0, cz), Vector((0, 1, 0)) + dehors * 0.12, 1.55 + 0.15 * (i % 2), 0.2, rng.uniform(0, 1))
        for k in range(5):
            a = 2 * math.pi * k / 5 + rng.uniform(-0.3, 0.3)
            off = Vector((math.cos(a), 0, math.sin(a)))
            if off.dot(dehors) < -0.6:  # pas de grand éclat vers le nain
                off = (off + dehors).normalized()
            base = Vector((cx, 0, cz)) + off * 0.2
            d = Vector((0, 1, 0)) + off * rng.uniform(0.45, 0.8)
            cristal(A, base[:], d, rng.uniform(0.55, 1.0), rng.uniform(0.09, 0.13), rng.uniform(0, 1))


def statue_v2(A):
    K.bm_cube = bm_cube_arrondi  # noqa: F821
    try:
        corps(A)
        cuirasse(A)
        barbe(A)
        bottes_et_epaulieres(A)
        habits(A)
        tresses(A)
        H, d, p = pioche(A)
        mains(A, H, d, p)
        couronne(A)
        cristaux(A)
        pieces_autour_du_mineur(A)  # noqa: F821
    finally:
        K.bm_cube = K_bm_cube_origine  # noqa: F821


class AtelierV2(Atelier):  # noqa: F821
    def finir(self, materiaux, angle=40):
        sortie = []
        for piece, obs in self.pieces.items():
            ob = K.fusionner(obs, f"{self.prefixe}_{piece}")  # noqa: F821
            ob.data.materials.clear()
            ob.data.materials.append(materiaux[piece.split("_")[-1]])
            K.lisse(ob, 60)  # noqa: F821
            print(f"  {ob.name}: {K.triangles(ob)} triangles")  # noqa: F821
            sortie.append(ob)
        return sortie


# =====================================================================
# matériaux et rendus
# =====================================================================

def mat_statue(nom, rgb, rug, sombre):
    """Métal patiné : creux (occlusion) plus sombres et plus mats, légère coulée irrégulière."""
    m = bpy.data.materials.new(nom)
    m.diffuse_color = K.lin(rgb)  # noqa: F821
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Metallic"].default_value = 1.0
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.3
    rampe = nt.nodes.new("ShaderNodeValToRGB")
    rampe.color_ramp.elements[0].position = 0.35
    rampe.color_ramp.elements[0].color = K.lin(sombre)  # noqa: F821
    rampe.color_ramp.elements[1].position = 1.0
    rampe.color_ramp.elements[1].color = K.lin(rgb)  # noqa: F821
    nt.links.new(ao.outputs["AO"], rampe.inputs["Fac"])
    bruit = nt.nodes.new("ShaderNodeTexNoise")
    bruit.inputs["Scale"].default_value = 5.0
    bruit.inputs["Detail"].default_value = 8.0
    mel = nt.nodes.new("ShaderNodeMix")
    mel.data_type = 'RGBA'
    mel.blend_type = 'MULTIPLY'
    mel.inputs["Factor"].default_value = 0.12
    nt.links.new(rampe.outputs["Color"], mel.inputs[6])
    nt.links.new(bruit.outputs["Color"], mel.inputs[7])
    nt.links.new(mel.outputs[2], b.inputs["Base Color"])
    rr = nt.nodes.new("ShaderNodeMapRange")
    rr.inputs["To Min"].default_value = rug + 0.3
    rr.inputs["To Max"].default_value = rug
    nt.links.new(ao.outputs["AO"], rr.inputs["Value"])
    nt.links.new(rr.outputs["Result"], b.inputs["Roughness"])
    return m


def mat_verre(nom, rgb, emission):
    """Verre teinté qui brille un peu (aperçu des cristaux Glass du jeu)."""
    m = bpy.data.materials.new(nom)
    c = K.lin(rgb)  # noqa: F821
    m.diffuse_color = c
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = 0.05
    b.inputs["Emission Color"].default_value = c
    b.inputs["Emission Strength"].default_value = emission
    b.inputs["Alpha"].default_value = 0.55
    try:
        m.surface_render_method = 'BLENDED'
    except Exception:
        pass
    return m


def sans_anciens_cristaux(objets):
    """Les cristaux en blocs du socle d'aperçu sont remplacés par les grappes sculptées."""
    garde = []
    for o in objets:
        if o.name.startswith("Socle_Cristal"):
            bpy.data.objects.remove(o)
        else:
            garde.append(o)
    return garde


def main_v2(seulement=None):
    K.vider()  # noqa: F821
    mats = {
        "Bronze": mat_metal("Bronze", BRONZE, 0.36),  # noqa: F821
        "Fonce": mat_metal("BronzeFonce", BRONZE_FONCE, 0.5),  # noqa: F821
        "Or": mat_metal("Or", OR, 0.22),  # noqa: F821
        "Lampe": mat_emission("Lampe", LAMPE, 8.0),  # noqa: F821
        "Gemmes": mat_emission("Gemme", GEMME, 1.5),  # noqa: F821
        "Pierre": mat_metal("Pierre", (128, 120, 110), 0.9, 0.0),  # noqa: F821
        "Claire": mat_metal("PierreClaire", (170, 160, 146), 0.9, 0.0),  # noqa: F821
        "Plaque": mat_metal("Plaque", BRONZE_FONCE, 0.5),  # noqa: F821
        "Cristal": mat_emission("Cristal", (110, 205, 255), 2.0),  # noqa: F821
        "Texte": mat_metal("Texte", OR, 0.3),  # noqa: F821
    }
    mats["Corps"], mats["Patine"], mats["Pieces"] = mats["Bronze"], mats["Fonce"], mats["Or"]
    m2 = dict(mats)
    m2["Corps"] = mat_statue("BronzeStatue", BRONZE, 0.32, (96, 68, 38))  # noqa: F821
    m2["Patine"] = mat_statue("BronzeFonceStatue", BRONZE_FONCE, 0.36, (66, 46, 26))  # noqa: F821
    m2["Or"] = mat_statue("OrStatue", OR, 0.22, (160, 120, 50))  # noqa: F821
    m2["Pieces"] = m2["Or"]
    m2["Cristaux"] = mat_verre("Cristaux", (120, 215, 255), 0.6)
    m2["CoeurCristal"] = mat_emission("CoeurCristal", (120, 90, 255), 2.5)  # noqa: F821

    ECART = 8.0
    PIEDS = HAUT_SOCLE + PLATEFORME  # noqa: F821
    A1 = Atelier((ECART, PIEDS, 0), "V1")  # noqa: F821
    statue_apres(A1)  # noqa: F821
    pieces_autour_du_mineur(A1)  # noqa: F821
    v1 = A1.finir(mats, angle=40)
    print("=== v2 ===")
    A2 = AtelierV2((-ECART, PIEDS, 0), "V2")
    statue_v2(A2)
    v2 = A2.finir(m2)
    s1 = socle((ECART, PIEDS, 0), mats, nouveau=True)  # noqa: F821
    s2 = sans_anciens_cristaux(socle((-ECART, PIEDS, 0), m2, nouveau=True))  # noqa: F821
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=60)
    sol = K.objet("Sol", bm, mat_metal("Herbe", (62, 96, 44), 0.95, 0.0), convertir=False)  # noqa: F821
    tous = v1 + v2 + s1 + s2 + [sol]

    def vue(nom, *args, **kw):
        if seulement is None or nom in seulement:
            rendre(nom, *args, **kw)  # noqa: F821

    scene_rendu(nuit=False)  # noqa: F821
    camera((0, 8.5, -36), (0, 8.6, 0), focale=45)  # noqa: F821
    vue("statue_roi_v2_avant_apres.png", 1800, 1100)
    montrer(tous, v2 + s2 + [sol])  # noqa: F821
    camera((-ECART - 9, 3.0, -15), (-ECART, 10.5, 0), focale=35)  # noqa: F821
    vue("statue_roi_v2_3quarts.png", 1200, 1500)
    camera((-ECART + 2.2, PIEDS + 8.0, -7.5), (-ECART, PIEDS + 7.0, -0.6), focale=55)  # noqa: F821
    vue("statue_roi_v2_visage.png", 1200, 1200)
    camera((-ECART - 7, 7.0, 16), (-ECART, 9.5, 0), focale=40)  # noqa: F821
    vue("statue_roi_v2_dos.png", 1200, 1400)
    scene_rendu(nuit=True)  # noqa: F821
    camera((-ECART + 5, 4.0, -16), (-ECART, 9.8, 0), focale=35)  # noqa: F821
    vue("statue_roi_v2_nuit.png", 1200, 1500)


_vues = os.environ.get("VUES_STATUE")
if os.environ.get("STATUE_V2_SANS_RENDU") != "1":
    main_v2(_vues.split(",") if _vues else None)
