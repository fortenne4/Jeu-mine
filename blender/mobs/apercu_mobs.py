"""Aperçus des nouveaux mobs (niveaux 9 et 10 des grottes coop), sans le pack LihFolk.

Mêmes conventions que les autres mobs : 1 unité = 1 stud, Z haut, devant = -Y, gauche = +X, boîtes rattachées à des os
(K.box, K.span, K.sym, K.sides, voir titan_cristal.py). Rien n'est exporté vers le jeu.

blender -b --factory-startup --python blender/mobs/apercu_mobs.py -- [soleil] [tempetes] [--rapide]
Sortie : previews/mobs/nouveaux/<theme>_mobs.jpg (échelle commune, puis face / dos / attaque) et <theme>_boss.jpg
"""
import math
import os
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
SORTIE = os.path.join(ICI, '..', '..', 'previews', 'mobs', 'nouveaux')
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
RAPIDE = '--rapide' in ARGS
THEMES = [a for a in ARGS if a in ('soleil', 'tempetes')] or ['soleil', 'tempetes']


def rot(axe, degres):
    return Matrix.Rotation(math.radians(degres), 3, axe)


class Kit:
    """Même interface que le kit du pack, plus quelques formes faites uniquement de boîtes."""

    def __init__(self):
        self.boites = []

    def box(self, c, taille, cle, os_, R=None, forme=None):
        """forme : None (boîte) ou 'Cyl' (cylindre dont l'axe est X, comme dans Roblox)."""
        self.boites.append((Vector(c), Vector(taille), cle, os_, R or Matrix.Identity(3), forme))

    def span(self, y0, y1, x0, x1, z0, z1, cle, os_):
        self.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)), cle, os_)

    def sym(self, y0, y1, x0, x1, z0, z1, cle, os_):
        self.span(y0, y1, x0, x1, z0, z1, cle, os_)
        self.span(y0, y1, -x1, -x0, z0, z1, cle, os_)

    def sides(self):
        return ((1, 'L'), (-1, 'R'))

    def beam(self, a, b, l, e, cle, os_, plus=0.1):
        """Barre de a à b ; l = largeur (proche de X), e = épaisseur."""
        a, b = Vector(a), Vector(b)
        z = (b - a).normalized()
        ref = Vector((1, 0, 0)) if abs(z.x) < 0.9 else Vector((0, 0, 1))
        x = (ref - z * ref.dot(z)).normalized()
        R = Matrix((x, z.cross(x), z)).transposed()
        self.box((a + b) / 2, (l, e, (b - a).length + plus), cle, os_, R)

    def ligne(self, pts, l, e, cle, os_):
        """Suite de barres ; l peut être une liste (largeur par segment)."""
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            self.beam(a, b, l[i] if isinstance(l, (list, tuple)) else l, e, cle, os_)

    def disque(self, c, r, e, axe, cle, os_):
        """Disque plein : un seul cylindre."""
        R = {'X': Matrix.Identity(3), 'Y': rot('Z', 90), 'Z': rot('Y', -90)}[axe]
        self.box(c, (e, 2 * r, 2 * r), cle, os_, R, 'Cyl')

    def anneau(self, c, r, l, e, axe, cle, os_, n=16, debut=0.0, fin=360.0):
        """Anneau (ou arc) : l = largeur radiale, e = épaisseur le long de l'axe."""
        pas = (fin - debut) / n
        cote = 2 * (r + l / 2) * math.tan(math.radians(abs(pas)) / 2)
        for k in range(n):
            R = rot(axe, debut + (k + 0.5) * pas)
            d, taille = {'Y': ((0, 0, r), (cote, e, l)), 'X': ((0, 0, r), (e, cote, l)), 'Z': ((r, 0, 0), (l, cote, e))}[axe]
            self.box(Vector(c) + R @ Vector(d), taille, cle, os_, R)

    def rayons(self, c, r0, r1, l, e, cle, os_, n, debut=0.0, fin=360.0, alterne=1.0):
        """Rayons pointus autour de l'axe Y (soleil) ; un sur deux est raccourci (alterne)."""
        for k in range(n):
            R = rot('Y', debut + (fin - debut) * k / n)
            L = (r1 - r0) * (alterne if k % 2 else 1)
            for t0, t1, s in ((0, 0.6, 1), (0.6, 1, 0.5)):
                self.box(Vector(c) + R @ Vector((0, 0, r0 + L * (t0 + t1) / 2)), (l * s, e, L * (t1 - t0) + 0.03), cle, os_, R)

    def orbe(self, c, t, cle, os_):
        for axe, deg in (('X', 45), ('Y', 45), ('Z', 45)):
            self.box(c, (t, t, t), cle, os_, rot(axe, deg))


def matrices(mob, pose):
    """Matrice de chaque os : rotation (degrés, axes du modèle) autour de sa tête, dans le repère de son parent."""
    res = {}
    for nom, tete, parent in mob['BONES']:
        rx, ry, rz = pose.get(nom, (0, 0, 0))
        R = (rot('Z', rz) @ rot('Y', ry) @ rot('X', rx)).to_4x4()
        h = Vector(tete)
        m = Matrix.Translation(h) @ R @ Matrix.Translation(-h)
        if parent is None:
            m = Matrix.Translation(Vector(pose.get('root_loc', (0, 0, 0)))) @ m
        res[nom] = res[parent] @ m if parent else m
    return res


COINS = [Vector((a, b, c)) for a in (-.5, .5) for b in (-.5, .5) for c in (-.5, .5)]
FACES = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
MATS = {}


def lineaire(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [((v + 0.055) / 1.055) ** 2.4 if v > 0.04 else v / 12.92 for v in c] + [1]


def materiau(couleur, lueur=0.0, metal=0.0):
    cle = (couleur, lueur, metal)
    if cle not in MATS:
        m = bpy.data.materials.new(couleur)
        m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = lineaire(couleur)
        b.inputs['Roughness'].default_value = 0.4 if metal else 0.65
        b.inputs['Metallic'].default_value = metal
        if lueur:
            b.inputs['Emission Color'].default_value = lineaire(couleur)
            b.inputs['Emission Strength'].default_value = lueur
        MATS[cle] = m
    return MATS[cle]


def picots(taille):
    """Picots (centre, taille) des six faces, en coordonnées de la boîte ; rien sur les petites faces."""
    res = []
    for n in range(3):
        a, b = [i for i in range(3) if i != n]
        if min(taille[a], taille[b]) < 0.75:
            continue
        na, nb = max(1, int(taille[a] / 0.95)), max(1, int(taille[b] / 0.95))
        for i in range(na):
            for j in range(nb):
                for s in (-1, 1):
                    c, t = [0, 0, 0], [0.44, 0.44, 0.44]
                    c[a], c[b] = taille[a] * ((i + .5) / na - .5), taille[b] * ((j + .5) / nb - .5)
                    c[n], t[n] = s * (taille[n] / 2 + 0.03), 0.06
                    res.append((Vector(c), Vector(t)))
    return res


def construire(mob, pose=None, decalage=(0, 0, 0)):
    """Crée les maillages du mob (un par couleur) ; renvoie (objets, sommets)."""
    K = Kit()
    mob['build'](K)
    M = matrices(mob, pose or {})
    dec = Vector(decalage)
    lots, tous = {}, []
    for c, t, cle, os_, R, forme in K.boites:
        assert cle in mob['PALETTE'], (mob['NAME'], cle)
        s, f = lots.setdefault(cle, ([], []))
        if forme == 'Cyl':
            base, n = len(s), 20
            for x in (-.5, .5):
                for k in range(n):
                    a = 2 * math.pi * k / n
                    s.append(M[os_] @ (c + R @ Vector((x * t.x, math.cos(a) * t.y / 2, math.sin(a) * t.z / 2))) + dec)
            tous.extend(s[base:])
            f.extend([tuple(base + k for k in range(n)), tuple(base + n + k for k in range(n))])
            f.extend([(base + k, base + (k + 1) % n, base + n + (k + 1) % n, base + n + k) for k in range(n)])
            continue
        morceaux = [(Vector((0, 0, 0)), t)]
        if cle not in mob['NOSTUD'] and cle not in mob['GLOW']:
            morceaux += picots(t)
        for k, (cc, tt) in enumerate(morceaux):
            base = len(s)
            for q in COINS:
                p = M[os_] @ (c + R @ (cc + Vector((q.x * tt.x, q.y * tt.y, q.z * tt.z)))) + dec
                s.append(p)
                if k == 0:
                    tous.append(p)
            f.extend([tuple(base + i for i in face) for face in FACES])
    objets = []
    for cle, (s, f) in lots.items():
        me = bpy.data.meshes.new(mob['NAME'] + cle)
        me.from_pydata([tuple(p) for p in s], [], f)
        me.materials.append(materiau(mob['PALETTE'][cle], 1.15 if cle in mob['GLOW'] else 0.0,
                                     0.2 if cle in mob.get('METAL', ()) else 0.0))
        me.update()
        bm_normales(me)
        o = bpy.data.objects.new(me.name, me)
        bpy.context.collection.objects.link(o)
        objets.append(o)
    return objets, tous, len(K.boites)


def bm_normales(me):
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()


JOUEUR = dict(NAME='Joueur', PALETTE=dict(G='8f949e', H='a9aeb8'), GLOW=set(), NOSTUD=('G', 'H'), BONES=[('root', (0, 0, 0), None)],
              build=lambda K: [K.sym(-.5, .5, .03, .97, 0, 2, 'G', 'root'), K.span(-.5, .5, -1, 1, 2, 4, 'H', 'root'),
                               K.sym(-.5, .5, 1.03, 1.97, 2, 4, 'G', 'root'), K.span(-.6, .6, -.6, .6, 4, 5.2, 'H', 'root')])


# ---------------------------------------------------------------- scène et rendus

def scene(th):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    sc = bpy.context.scene
    w = bpy.data.worlds.new('Monde')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = lineaire(th['fond'])
    w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    sc.world = w
    sc.render.engine = 'BLENDER_EEVEE'
    sc.eevee.taa_render_samples = 16 if RAPIDE else 64
    sc.render.image_settings.file_format = 'PNG'
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.exposure = 0.15
    me = bpy.data.meshes.new('Sol')
    me.from_pydata([(-400, -400, 0), (400, -400, 0), (400, 400, 0), (-400, 400, 0)], [], [(0, 1, 2, 3)])
    me.materials.append(materiau(th['sol']))
    bpy.context.collection.objects.link(bpy.data.objects.new('Sol', me))
    for couleur, energie, angles in ((th['cle'], 3.2, (48, 0, -32)), (th['contre'], 2.4, (-58, 0, 25)), ('ffffff', 0.9, (70, 0, 60))):
        d = bpy.data.lights.new('S', 'SUN')
        d.color, d.energy, d.angle = lineaire(couleur)[:3], energie, 0.12
        o = bpy.data.objects.new('S', d)
        o.rotation_euler = [math.radians(a) for a in angles]
        o['lacet'] = o.rotation_euler.z
        bpy.context.collection.objects.link(o)


def rendre(points, lacet, tangage, largeur, hauteur, chemin, marge=1.12):
    """Caméra orthographique cadrée automatiquement sur les points. lacet 0 = de face, 180 = de dos."""
    R = rot('Z', lacet) @ rot('X', 90 - tangage)
    for o in bpy.data.objects:  # l'éclairage suit la caméra : même lumière de face et de dos
        if 'lacet' in o:
            o.rotation_euler.z = o['lacet'] + math.radians(lacet)
    inv = R.transposed()
    q = np.array([tuple(inv @ p) for p in points])
    mn, mx = q.min(0), q.max(0)
    c = (mn + mx) / 2
    etendue = mx - mn
    vue = max(etendue[0] * marge, etendue[1] * marge * largeur / hauteur)
    cam = bpy.data.cameras.new('Cam')
    cam.type, cam.clip_end = 'ORTHO', 900
    cam.ortho_scale = vue if largeur >= hauteur else vue * hauteur / largeur
    o = bpy.data.objects.new('Cam', cam)
    o.location = R @ Vector((c[0], c[1], mx[2] + 150))
    o.rotation_euler = R.to_euler()
    sc = bpy.context.scene
    bpy.context.collection.objects.link(o)
    sc.camera = o
    k = 0.5 if RAPIDE else 1
    sc.render.resolution_x, sc.render.resolution_y = int(largeur * k), int(hauteur * k)
    sc.render.filepath = chemin
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(o)
    im = bpy.data.images.load(chemin)
    px = np.empty(len(im.pixels), np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(im.size[1], im.size[0], 4).copy()
    bpy.data.images.remove(im)
    return px


def texte(t, pos, taille, couleur='ffffff'):
    cu = bpy.data.curves.new(t, 'FONT')
    cu.body, cu.size, cu.align_x = t, taille, 'CENTER'
    cu.materials.append(materiau(couleur, 1.0))
    o = bpy.data.objects.new(t, cu)
    o.location, o.rotation_euler = pos, (math.radians(35), 0, 0)
    bpy.context.collection.objects.link(o)
    return o


def enregistrer(lignes, chemin):
    """Assemble des lignes d'images (la première en haut)."""
    total = np.concatenate([np.concatenate(l, 1) for l in lignes[::-1]], 0)
    im = bpy.data.images.new('planche', total.shape[1], total.shape[0])
    im.pixels.foreach_set(total.astype(np.float32).ravel())
    im.filepath_raw, im.file_format = os.path.abspath(chemin), 'JPEG'
    im.save(quality=90)
    print('PLANCHE', os.path.basename(chemin))


def planches(nom):
    th = __import__('mobs_' + nom).THEME
    tmp = os.path.join(tempfile.mkdtemp(), 'r.png')
    mobs, boss = th['mobs'], th['boss']
    scene(th)

    def vues(mob, largeur, hauteur, angles):
        res = []
        for pose, lacet in angles:
            objets, pts, n = construire(mob, mob['POSES'][pose])
            res.append(rendre(pts, lacet, 12, largeur, hauteur, tmp))
            for o in objets:
                bpy.data.objects.remove(o)
        bas, haut = min(p.z for p in pts), max(p.z for p in pts)
        print('MOB', mob['NAME'], n, 'boites,', len(mob['BONES']), 'os, hauteur (attaque) %.1f' % (haut - bas))
        return res

    cellules = [vues(m, 600, 620, (('repos', -28), ('repos', 152), ('attaque', 24))) for m in mobs]
    face = vues(boss, 1800, 1300, (('repos', -20),))
    enregistrer([face, vues(boss, 900, 800, (('repos', 158), ('attaque', 20)))], os.path.join(SORTIE, nom + '_boss.jpg'))

    # tous à la même échelle, à côté d'un joueur
    x, points = 0.0, []
    _, pts, _ = construire(JOUEUR)
    points += pts
    texte('Joueur', (0, -4, 0.1), 1.1)
    x = 3.0
    for mob in mobs + [boss]:
        objets, pts, _ = construire(mob, mob['POSES']['repos'])
        x0, x1 = min(p.x for p in pts), max(p.x for p in pts)
        dx = x + 1.8 - x0
        for o in objets:
            o.location.x = dx
        points += [p + Vector((dx, 0, 0)) for p in pts]
        avant = min(p.y for p in pts)
        texte(mob['TITRE'], (dx + (x0 + x1) / 2, min(avant, -3) - 1.5, 0.1), 1.25, 'ffe08a' if mob is boss else 'ffffff')
        x += x1 - x0 + 3.6
    points.append(Vector((0, -9, 0)))
    ensemble = rendre(points, 0, 12, 2400, 1000, tmp, 1.04)
    enregistrer([[ensemble]] + [[c[i] for c in cellules] for i in range(3)], os.path.join(SORTIE, nom + '_mobs.jpg'))


if __name__ == '__main__':
    os.makedirs(SORTIE, exist_ok=True)
    for t in THEMES:
        planches(t)
