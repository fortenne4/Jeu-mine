"""Versions lointaines (LOD) des arbres : pins, saules (arbres.py) et sapins (sapins.py).

    "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup --python blender/arbres_lod.py

Variable d'environnement LOD_NIVEAU=2 : niveau « très loin » (sortie assets/ArbresLOD2.fbx, aperçus lod2_*).
Sortie : assets/ArbresLOD.fbx — mêmes pièces et mêmes noms que Arbres.fbx + Sapins.fbx (Pin1_Aiguilles, Sapin2_Branches...),
à importer dans ReplicatedStorage › ArbresLOD (voir README, « Arbres lointains »). Le client (ArbresLointains.client.lua)
remplace chaque arbre éloigné de la caméra par sa version légère, posée exactement au même endroit.

Chaque arbre est reconstruit avec la même graine et les mêmes tirages au hasard : mêmes branches, mêmes touffes,
même silhouette. Seul le détail invisible de loin change :
  - une aiguille / feuille sur deux, les autres plus larges (même couverture vue de loin) ;
  - plus de brindilles fines (cachées sous les aiguilles, moins d'un pixel de loin) ;
  - tubes, fûts et boules avec moins de faces.
Chaque pièce légère reçoit deux minuscules triangles aux coins de la boîte englobante de la pièce détaillée :
les deux versions ont ainsi exactement la même taille et le même centre dans Roblox (CFrame et Size identiques).
"""
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
_source = open(os.path.join(ICI, "arbres.py"), encoding="utf-8").read()
exec(compile(_source.rsplit("\nconstruire()", 1)[0], "arbres.py", "exec"))
_source = open(os.path.join(ICI, "sapins.py"), encoding="utf-8").read()
_source = _source.rsplit("\nconstruire_sapins()", 1)[0]
_source = _source.split("exec(compile(_source, \"arbres.py\", \"exec\"))", 1)[1]  # outils d'arbres.py déjà chargés
exec(compile(_source, "sapins.py", "exec"))

LOD = {"actif": False, "n": 0, "boules_fines": False}
NIVEAU = int(os.environ.get("LOD_NIVEAU", "1"))
if NIVEAU == 2:
    # « très loin » (au-delà de ~250 studs, un arbre fait moins de 80 pixels de haut) : ArbresLOD2.fbx
    GARDER = 4      # une aiguille / feuille sur quatre...
    ELARGIR = 2.6   # ... nettement plus larges (même masse vue de loin)
    FIN = 0.09      # seules les branches épaisses restent
    PAS_TUBE = 3    # un point sur trois le long des branches
    FUT = (3, 5)    # tronc : côtés / 3, anneaux / 5
    SUFFIXE = "2"
else:
    GARDER = 2      # une aiguille sur deux, deux fois moins nombreuses : presque deux fois plus larges
    ELARGIR = 1.8
    FIN = 0.045     # tubes plus fins que ça (brindilles) : supprimés au loin
    PAS_TUBE = 2
    FUT = (2, 3)
    SUFFIXE = ""

_cone, _feuille, _tube, _fut = Maillage.cone, Maillage.feuille, Maillage.tube, fut


def _ico1_large():
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    v = [x.co.copy() * 1.13 for x in bm.verts]  # même volume que l'icosphère à 80 faces
    bm.verts.index_update()
    f = [tuple(x.index for x in face.verts) for face in bm.faces]
    bm.free()
    return v, f


ICO_LOD_V, ICO_LOD_F = _ico1_large()


def cone_lod(self, base, direction, longueur, rayon, cotes=4):
    if not LOD["actif"]:
        return _cone(self, base, direction, longueur, rayon, cotes)
    LOD["n"] += 1
    if LOD["n"] % GARDER:
        return
    return _cone(self, base, direction, longueur, rayon * ELARGIR, 3)


def feuille_lod(self, p, direction, cote, longueur, largeur, epaisseur=0.25):
    if not LOD["actif"]:
        return _feuille(self, p, direction, cote, longueur, largeur, epaisseur)
    LOD["n"] += 1
    if LOD["n"] % GARDER:
        return
    d = direction.normalized()
    s = (cote - d * cote.dot(d)).normalized()
    n = d.cross(s)
    m = p + d * longueur * 0.42
    larg = largeur * ELARGIR
    b0 = len(self.v)
    self.v += [p, p + d * longueur, m + s * larg, m + n * larg * epaisseur, m - s * larg]
    tour = (2, 3, 4)
    for i in range(3):
        a, b = tour[i], tour[(i + 1) % 3]
        self.f.append((b0, b0 + a, b0 + b))
        self.f.append((b0 + 1, b0 + b, b0 + a))


def tube_lod(self, pts, rayons, cotes=6, axe=None, aplati=1.0, fermer=True, ondule=None):
    if not LOD["actif"]:
        return _tube(self, pts, rayons, cotes, axe, aplati, fermer, ondule)
    if max(rayons) < FIN:
        return
    n = len(pts)
    idx = list(range(0, n, PAS_TUBE))
    if idx[-1] != n - 1:
        idx.append(n - 1)
    if len(idx) < 2:
        idx = list(range(n))
    ond = (lambda j: ondule(idx[j])) if ondule else None
    c = cotes - 2 if cotes > 4 else cotes
    if NIVEAU == 2:
        c = 3
    return _tube(self, [pts[i] for i in idx], [rayons[i] for i in idx], max(3, c), axe, aplati, fermer, ond)


def boule_lod(self, centre, rayons, rng, bosses=0.28, freq=1.6, rot=0.0):
    o = Vector((rng.uniform(-90, 90), rng.uniform(-90, 90), rng.uniform(-90, 90)))
    sv, sf = (ICO_LOD_V, ICO_LOD_F) if LOD["actif"] and not LOD["boules_fines"] else (ICO_V, ICO_F)
    base = len(self.v)
    R = Matrix.Rotation(rot, 3, 'Y')
    for p in sv:
        k = 1 + bosses * noise.noise(p * freq + o)
        q = Vector((p.x * rayons[0], p.y * rayons[1], p.z * rayons[2])) * k
        self.v.append(centre + R @ q)
    for f in sf:
        self.f.append(tuple(base + i for i in f))


def fut_lod(m_bas, m_haut, rng, hauteur, rayon, coupe, flare=0.3, sillons=0.0, penche=0.25, seg=16, anneaux=40, plaques=0.0):
    if LOD["actif"]:
        seg, anneaux = max(6, seg // FUT[0]), max(6, anneaux // FUT[1])
    return _fut(m_bas, m_haut, rng, hauteur, rayon, coupe, flare, sillons, penche, seg, anneaux, plaques)


Maillage.cone, Maillage.feuille, Maillage.tube, Maillage.boule = cone_lod, feuille_lod, tube_lod, boule_lod
fut = fut_lod


def boite(ob):
    xs = [v.co.x for v in ob.data.vertices]
    ys = [v.co.y for v in ob.data.vertices]
    zs = [v.co.z for v in ob.data.vertices]
    return Vector((min(xs), min(ys), min(zs))), Vector((max(xs), max(ys), max(zs)))


def ancrer(lo, mn, mx):
    """Deux triangles minuscules aux coins de la boîte de la pièce détaillée (même taille et même centre)."""
    e = 0.004
    me = lo.data
    bm = bmesh.new()
    bm.from_mesh(me)
    for c, s in ((mn, 1), (mx, -1)):
        a = bm.verts.new(c)
        b = bm.verts.new(c + Vector((s * e, 0, 0)))
        d = bm.verts.new(c + Vector((0, s * e, s * e)))
        bm.faces.new((a, b, d))
    bm.to_mesh(me)
    bm.free()


VARIANTES_LOD = [(nom, f, graine, x, {}) for nom, f, graine, x in VARIANTES] + [
    (nom, sapin, graine, x, {"H": 32.0 + (graine % 5)}) for nom, graine, x in (("Sapin1", 41, 0), ("Sapin2", 57, 16), ("Sapin3", 73, 32))]


def construire_lod():
    vider()
    detail, leger = [], []
    for nom, f, graine, x, opts in VARIANTES_LOD:
        LOD["actif"] = False
        hi = f(nom, graine, (-x, 0, 0), **opts)
        LOD["actif"], LOD["n"] = True, 0
        LOD["boules_fines"] = nom.startswith("Saule")  # la masse sombre du saule affleure sous les rideaux
        lo = f(nom, graine, (-x, 0, 0), **opts)
        LOD["actif"] = False
        assert len(hi) == len(lo)
        for h, l in zip(hi, lo):
            mn, mx = boite(h)
            ancrer(l, mn, mx)
            lmn, lmx = boite(l)
            ecart = max((lmn - mn).length, (lmx - mx).length)
            print("  ", h.name, triangles(h), "->", triangles(l), "écart boîte %.3f" % ecart)
        detail += hi
        leger += lo
    # aperçus : chaque version seule, même cadrage (assemblés côte à côte par outils/ ou à la main)
    for prefixe in ("Pin1", "Sapin1", "Saule1"):
        ref = [o for o in detail if o.name.startswith(prefixe + "_")]
        for version, objs in (("detail", detail), ("leger", leger)):
            choisis = [o for o in objs if o.name.split(".")[0].startswith(prefixe + "_")]
            for o in detail + leger:
                o.hide_render = o not in choisis
            for taille in ((1000, 240) if NIVEAU == 1 else (1000, 240, 80)):
                rendu("lod%s_%s_%s_%d.png" % (SUFFIXE, prefixe.lower(), version, taille), direction=(-0.1, -1, 0.15),
                      objets=ref, largeur=taille, hauteur=taille)
    for o in detail + leger:
        o.hide_render = False
    for o in detail:
        bpy.data.objects.remove(o, do_unlink=True)
    for o in leger:
        o.name = o.name.split(".")[0]
        o.data.name = o.name
        centrer_origine(o)
    print("DETAIL", sum(1 for _ in detail), "LEGER", sum(triangles(o) for o in leger), "triangles")
    exporter_fbx("ArbresLOD%s.fbx" % SUFFIXE, leger)


construire_lod()
