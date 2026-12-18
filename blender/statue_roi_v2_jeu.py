"""Statue du roi des mineurs v2 : version allégée pour le jeu.

    "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup --python blender/statue_roi_v2_jeu.py

Construit la statue de statue_roi_v2.py, puis :
  1. retire les faces cachées (corps sous la cuirasse, la tunique, les bottes, la barbe…) : elles ne se voient
     jamais mais coûtent autant que les autres ;
  2. découpe en morceaux d'une même teinte (RoiNain_Tete_Corps, RoiNain_Barbe_Patine… : le jeu lit la teinte
     dans le dernier mot du nom, StatueMineur.server.lua n'a pas besoin de changer) ;
  3. simplifie chaque morceau sous 20 000 triangles (budget plus serré pour les morceaux les moins visibles).
Sorties :
  - assets/StatueRoiV2.fbx (pieds du nain à l'origine, même repère et même boîte que StatueRoi.fbx) ;
  - previews/statue_roi_v2_jeu_*.png : détaillée (à gauche) / allégée (à droite).
"""
import bpy
import math
import os
import sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
os.environ["STATUE_V2_SANS_RENDU"] = "1"
with open(os.path.join(ICI, "statue_roi_v2.py"), encoding="utf-8") as f:
    exec(compile(f.read(), os.path.join(ICI, "statue_roi_v2.py"), "exec"), globals())

# triangles maximum par morceau (règle du projet : < 20 000)
BUDGET = {"Corps": 10000, "Tete_Corps": 14000, "Mains_Corps": 5000, "Patine": 11000, "Barbe_Patine": 14000, "Or": 13000}

# faces d'une pâte entièrement cachées dans ces volumes : supprimées
CACHES = {
    "PateCorps": ["PateCuirasse", "Tunique", "PateFourrure", "PateEpauleD", "PateEpauleG", "PateTete"],
    "PateMembres": ["PateCuirasse", "Tunique", "PateBotteD", "PateBotteG", "PateEpauleD", "PateEpauleG",
                    "PateMainD", "PateMainG"],
    "PateTete": ["PateCorps", "PateFourrure", "PateBarbe", "PateCheveux"],
    "PateCuirasse": ["Tunique", "PateBarbe"],
    "PateBarbe": ["PateTete", "PateCuirasse"],
    "PateCheveux": ["PateTete", "PateFourrure"],
    "PateFourrure": ["PateCorps", "PateTete", "PateCheveux", "PateBarbe"],
}


def arbre_monde(ob):
    mw = ob.matrix_world
    me = ob.data
    return BVHTree.FromPolygons([mw @ v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons])


def retirer_faces_cachees():
    import bmesh
    arbres = {nom: arbre_monde(ob) for nom, ob in CUITS.items()}  # noqa: F821
    a_supprimer = {}
    for nom, caches in CACHES.items():
        ob = CUITS.get(nom)  # noqa: F821
        if ob is None:
            continue
        mw = ob.matrix_world
        dedans = []
        for v in ob.data.vertices:
            p = mw @ v.co
            cache = False
            for c in caches:
                t = arbres.get(c)
                if t is None:
                    continue
                loc, nor, _, dist = t.find_nearest(p)
                if loc is not None and dist > 0.08 and (p - loc).dot(nor) < 0:
                    cache = True
                    break
            dedans.append(cache)
        a_supprimer[nom] = dedans
    for nom, dedans in a_supprimer.items():
        ob = CUITS[nom]  # noqa: F821
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bm.verts.ensure_lookup_table()
        faces = [f for f in bm.faces if all(dedans[v.index] for v in f.verts)]
        avant = len(bm.faces)
        bmesh.ops.delete(bm, geom=faces, context='FACES')
        bm.to_mesh(ob.data)
        bm.free()
        print(f"  faces cachées retirées de {nom} : {len(faces)} / {avant}")


def alleger(obs):
    for ob in obs:
        piece = ob.name.split("_", 1)[1] if "_" in ob.name else ob.name
        cible = BUDGET.get(piece, 19500)
        avant = K.triangles(ob)  # noqa: F821
        if avant > cible:
            K.modif(ob, 'TRIANGULATE')  # noqa: F821
            K.appliquer(ob)  # noqa: F821
            K.modif(ob, 'DECIMATE', ratio=cible / K.triangles(ob), use_collapse_triangulate=True)  # noqa: F821
            K.appliquer(ob)  # noqa: F821
        for p in ob.data.polygons:
            p.use_smooth = True
        print(f"  {ob.name}: {avant} -> {K.triangles(ob)} triangles")  # noqa: F821


def main_jeu():
    K.vider()  # noqa: F821
    mats = {
        "Bronze": mat_metal("Bronze", BRONZE, 0.36),  # noqa: F821
        "Or0": mat_metal("Or", OR, 0.22),  # noqa: F821
        "Lampe": mat_emission("Lampe", LAMPE, 8.0),  # noqa: F821
        "Gemmes": mat_emission("Gemme", GEMME, 1.5),  # noqa: F821
        "Pierre": mat_metal("Pierre", (128, 120, 110), 0.9, 0.0),  # noqa: F821
        "Claire": mat_metal("PierreClaire", (170, 160, 146), 0.9, 0.0),  # noqa: F821
        "Plaque": mat_metal("Plaque", BRONZE_FONCE, 0.5),  # noqa: F821
        "Cristal": mat_emission("Cristal", (110, 205, 255), 2.0),  # noqa: F821
        "Texte": mat_metal("Texte", OR, 0.3),  # noqa: F821
        "Fonce": mat_metal("BronzeFonce", BRONZE_FONCE, 0.5),  # noqa: F821
    }
    mats["Corps"] = mat_statue("BronzeStatue", BRONZE, 0.32, (96, 68, 38))  # noqa: F821
    mats["Patine"] = mat_statue("BronzeFonceStatue", BRONZE_FONCE, 0.36, (66, 46, 26))  # noqa: F821
    mats["Or"] = mat_statue("OrStatue", OR, 0.22, (160, 120, 50))  # noqa: F821
    mats["Pieces"] = mats["Or"]
    mats["Cristaux"] = mat_verre("Cristaux", (120, 215, 255), 0.6)  # noqa: F821
    mats["CoeurCristal"] = mat_emission("CoeurCristal", (120, 90, 255), 2.5)  # noqa: F821

    ECART = 8.0
    PIEDS = HAUT_SOCLE + PLATEFORME  # noqa: F821

    # statue v1 actuelle : seulement pour comparer le poids
    A0 = Atelier((40, PIEDS, 0), "V1")  # noqa: F821
    statue_apres(A0)  # noqa: F821
    pieces_autour_du_mineur(A0)  # noqa: F821
    v1 = A0.finir({**mats, "Corps": mats["Bronze"], "Or": mats["Or0"], "Gemmes": mats["Gemmes"]}, angle=40)
    poids_v1 = sum(K.triangles(o) for o in v1)  # noqa: F821
    for o in v1:
        bpy.data.objects.remove(o)

    print("=== détaillée ===")
    CUITS.clear()  # noqa: F821
    A_hd = AtelierV2((ECART, PIEDS, 0), "HD")  # noqa: F821
    statue_v2(A_hd)  # noqa: F821
    hd = A_hd.finir(mats)
    print("=== allégée ===")
    CUITS.clear()  # noqa: F821
    globals()["FACTEUR_RESOLUTION"] = 2.0  # surfaces déjà plus légères : la simplification abîme moins
    A_j = AtelierV2((-ECART, PIEDS, 0), "RoiNain")  # noqa: F821
    statue_v2(A_j)  # noqa: F821
    retirer_faces_cachees()
    jeu = A_j.finir(mats)
    alleger(jeu)

    s_j = sans_anciens_cristaux(socle((-ECART, PIEDS, 0), mats, nouveau=True))  # noqa: F821  (en premier : garde le nom Socle_Pieces)
    s_hd = sans_anciens_cristaux(socle((ECART, PIEDS, 0), mats, nouveau=True))  # noqa: F821
    pieces_socle = [o for o in s_j if o.name == "Socle_Pieces"]
    for o in pieces_socle:
        o.name = o.data.name = "RoiNain_PiecesSocle"

    print("=== poids ===")
    total = sum(K.triangles(o) for o in jeu + pieces_socle)  # noqa: F821
    print(f"  statue actuelle (v1, nain + pièces sur la corniche) : {poids_v1} triangles")
    print(f"  v2 allégée (nain + pièces, sans les pièces du socle) : {sum(K.triangles(o) for o in jeu)} triangles")  # noqa: F821
    print(f"  v2 allégée, tout compris : {total} triangles, {len(jeu) + len(pieces_socle)} morceaux")
    print(f"  v2 détaillée : {sum(K.triangles(o) for o in hd)} triangles")  # noqa: F821

    bm_sol = __import__("bmesh").new()
    __import__("bmesh").ops.create_grid(bm_sol, x_segments=1, y_segments=1, size=60)
    sol = K.objet("Sol", bm_sol, mat_metal("Herbe", (62, 96, 44), 0.95, 0.0), convertir=False)  # noqa: F821
    tous = hd + jeu + s_hd + s_j + [sol]

    scene_rendu(nuit=False)  # noqa: F821
    camera((0, 8.5, -36), (0, 8.6, 0), focale=45)  # noqa: F821
    rendre("statue_roi_v2_jeu_comparaison.png", 1800, 1100)  # noqa: F821
    for nom, x in (("statue_roi_v2_jeu_visage_detaille.png", ECART), ("statue_roi_v2_jeu_visage_allege.png", -ECART)):
        camera((x + 2.2, PIEDS + 8.0, -7.5), (x, PIEDS + 7.0, -0.6), focale=55)  # noqa: F821
        rendre(nom, 1000, 1000)  # noqa: F821
    montrer(tous, jeu + s_j + [sol])  # noqa: F821
    camera((-ECART - 9, 3.0, -15), (-ECART, 10.5, 0), focale=35)  # noqa: F821
    rendre("statue_roi_v2_jeu_3quarts.png", 1200, 1500)  # noqa: F821
    camera((-ECART - 5.5, PIEDS + 1.6, -6.0), (-ECART - 2.8, PIEDS + 0.6, -2.8), focale=40)  # noqa: F821
    rendre("statue_roi_v2_jeu_cristaux.png", 1400, 1000)  # noqa: F821

    # export : pieds du nain à l'origine (comme StatueRoi.fbx)
    for o in jeu + pieces_socle:
        o.location = o.location - (K.CONV @ Vector((-ECART, PIEDS, 0)))  # noqa: F821
    bpy.context.view_layer.update()
    # le bord des pièces penchées s'enfonce de quelques centièmes dans la plateforme : on le remonte au niveau
    # de la plateforme, pour garder la boîte de StatueRoi.fbx (HAUTEUR_MODELE de StatueMineur.server.lua)
    for o in pieces_socle:
        for v in o.data.vertices:
            if v.co.z + o.location.z < -4.712:
                v.co.z = -4.712 - o.location.z
    K.exporter_fbx("StatueRoiV2.fbx", jeu + pieces_socle)  # noqa: F821
    inv = K.CONV.inverted()  # noqa: F821
    pts = [inv @ (o.matrix_world @ Vector(c)) for o in jeu + pieces_socle for c in o.bound_box]
    mn = [min(p[i] for p in pts) for i in range(3)]
    mx = [max(p[i] for p in pts) for i in range(3)]
    print("BOITE_L min", [round(v, 3) for v in mn], "max", [round(v, 3) for v in mx], "hauteur", round(mx[1] - mn[1], 3))
    for o in jeu + pieces_socle:
        print("  morceau", o.name)


main_jeu()
