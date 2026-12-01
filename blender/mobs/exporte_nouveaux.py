"""Exporte les mobs des niveaux 9 et 10 vers src/partage/MobsVoxels/<Nom>.lua (modèle + animations) et filme un aperçu.

blender -b --factory-startup --python blender/mobs/exporte_nouveaux.py -- [export] [video] [soleil] [tempetes]
Sans argument : tout. Vidéos : previews/mobs/nouveaux/<theme>_anim.mp4
Repère du jeu : X = -x, Y = z, Z = y (rotation pure : les quaternions suivent la même règle).
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import apercu_mobs as A  # noqa: E402
from mobs_clips import CLIPS  # noqa: E402

DEST = os.path.join(ICI, '..', '..', 'src', 'partage', 'MobsVoxels')
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
TOUT = not any(a in ARGS for a in ('export', 'video'))
THEMES = [t for t in ('soleil', 'tempetes') if t in ARGS] or ['soleil', 'tempetes']
PAS_CLE = 2
MARGE_SOL = 0.15
# Taille finale en jeu (plafond des galeries >= 11, salle du boss). Appliquée ici et non par « echelle » dans Grottes.lua :
# Model:ScaleTo ne réduit pas les déplacements des animations (Motor6D.Transform), le mob flotterait.
ECHELLE = {'GardienChacal': .75, 'GolemTonnerre': .75, 'PharaonSoleil': .62, 'RoiTempetes': .62}
LIMITE = 199000  # caractères d'un ModuleScript


def nb(x, d=3):
    s = f'{x:.{d}f}'.rstrip('0').rstrip('.')
    s = '0' if s in ('-0', '') else s
    return s.replace('0.', '.', 1) if s.startswith(('0.', '-0.')) else s


def jeu(v):
    return (-v[0], v[2], v[1])


def rotation(pose, os_):
    rx, ry, rz = pose.get(os_, (0, 0, 0))
    return A.rot('Z', rz) @ A.rot('Y', ry) @ A.rot('X', rx)


def ajuster(mob):
    """Clips du mob, chaque image remontée si une pièce s'enfonce de plus de MARGE_SOL studs."""
    K = A.Kit()
    mob['build'](K)
    res = {}
    for nom, (n, fn) in CLIPS[mob['NAME']].items():
        poses = []
        for f in range(n + 1):
            p = fn(f)
            M = A.matrices(mob, p)
            bas = 99.0
            for c, t, _, os_, R, _f in K.boites:
                m = M[os_]
                R3 = m.to_3x3() @ R
                bas = min(bas, (m @ c).z - sum(abs(R3[2][i]) * t[i] / 2 for i in range(3)))
            if bas < -MARGE_SOL:
                x, y, z = p.get('root_loc', (0, 0, 0))
                p = dict(p, root_loc=(x, y, z - bas - MARGE_SOL))
            elif nom == 'Death' and bas > 0:  # fin de chute : le corps repose sur le sol (volants compris)
                x, y, z = p.get('root_loc', (0, 0, 0))
                u = max(0.0, min(1.0, (f / n - .35) / .45))
                p = dict(p, root_loc=(x, y, z - bas * u * u * (3 - 2 * u)))
            poses.append(p)
        res[nom] = (n, lambda f, q=poses: q[min(int(f), len(q) - 1)])
    return res


def verifier(mob, clips):
    """Contrôles : os connus, boucles fermées, rien de très enfoncé dans le sol."""
    noms = {b[0] for b in mob['BONES']}
    K = A.Kit()
    mob['build'](K)
    bilan = []
    for nom, (n, fn) in clips.items():
        bas = 99.0
        for f in range(0, n + 1, 2):
            p = fn(f)
            inconnus = set(p) - noms - {'root_loc'}
            assert not inconnus, (mob['NAME'], nom, inconnus)
            M = A.matrices(mob, p)
            for c, t, cle, os_, R, forme in K.boites:
                assert os_ in noms, (mob['NAME'], os_)
                m = M[os_]
                R3 = m.to_3x3() @ R
                demi = sum(abs(R3[2][i]) * t[i] / 2 for i in range(3))
                bas = min(bas, (m @ c).z - demi)
        if nom in ('Idle', 'Walk'):
            a, b = fn(0), fn(n)
            for os_ in noms:
                ecart = (rotation(a, os_).transposed() @ rotation(b, os_)).to_quaternion().angle
                ecart = min(ecart, 2 * math.pi - ecart)
                assert ecart < 0.02, (mob['NAME'], nom, os_, 'ne boucle pas')
        bilan.append('%s %.1f' % (nom, bas))
    print('SOL', mob['NAME'], ' | '.join(bilan))


def exporter(mob):
    clips = ajuster(mob)
    verifier(mob, clips)
    K = A.Kit()
    mob['build'](K)
    ordre = [b[0] for b in mob['BONES']]
    ech = ECHELLE.get(mob['NAME'], 1.0)
    haut = ech * max(c.z + sum(abs(R[2][i]) * t[i] / 2 for i in range(3)) for c, t, _, _, R, _ in K.boites)
    L = ['-- Généré par blender/mobs/exporte_nouveaux.py (%s, %d pièces, %d os, clips : %s).' % (mob['NAME'], len(K.boites), len(ordre), ', '.join(clips)),
         '-- Ne pas modifier à la main : éditer les .py de blender/mobs (mobs_soleil / mobs_tempetes / mobs_clips) puis relancer l\'export.',
         'local V = Vector3.new', 'local Boxes = {}',
         '-- os, couleur, taille, position, axes X et Y (absents : boîte droite), forme',
         'local function B(os, c, a, b, d, x, y, z, i, j, k, l, m, n, forme)',
         '\tlocal vx, vy = V(i or -1, j or 0, k or 0), V(l or 0, m or 0, n or 1)',
         '\ttable.insert(Boxes, {os, c, V(a, b, d), V(x, y, z), vx, vy, vx:Cross(vy), forme})', 'end']
    for c, t, cle, os_, R, forme in K.boites:
        v = [f'"{os_}"', f'"{cle}"'] + [nb(max(x * ech, 0.05)) for x in t] + [nb(x) for x in jeu(c * ech)]
        droit = all(abs(R[i][j] - (i == j)) < 1e-6 for i in range(3) for j in range(3))
        if not droit or forme:
            v += [nb(x, 4) for x in jeu(R.col[0])] + [nb(x, 4) for x in jeu(R.col[1])]
        if forme:
            v.append(f'"{forme}"')
        L.append('B(%s)' % ','.join(v))
    vrai = lambda s: '{%s}' % ', '.join(f'{k} = true' for k in sorted(s))
    L += ['local Data = {', '\tScale = 1,', '\tFps = 30,', '\tHauteur = %.2f,' % haut,
          '\tColors = {%s},' % ', '.join(f'{k} = "{v}"' for k, v in mob['PALETTE'].items()),
          '\tGlow = %s,' % vrai(mob['GLOW']), '\tNoStud = %s,' % vrai(mob['NOSTUD']), '\tBones = {']
    for nom, tete, parent in mob['BONES']:
        L.append('\t\t{"%s", %s, V(%s)},' % (nom, f'"{parent}"' if parent else 'nil', ', '.join(nb(x * ech) for x in jeu(tete))))
    L += ['\t},', '\tBoxes = Boxes,', '}', 'Data.Anim = {', '\tBones = {%s},' % ', '.join(f'"{n}"' for n in ordre), '\tClips = {']
    for nom, (n, fn) in clips.items():
        L.append('\t\t%s = {Length = %d, Keys = {' % (nom, n))
        for f in sorted(set(range(0, n, PAS_CLE)) | {n}):
            p = fn(f)
            v = []
            for os_ in ordre:
                q = rotation(p, os_).to_quaternion()
                v += [nb(-q.x), nb(q.z), nb(q.y), nb(q.w)]
            v += [nb(x * ech) for x in jeu(p.get('root_loc', (0, 0, 0)))]
            L.append('{%d,{%s}},' % (f, ','.join(v)))
        L.append('\t\t}},')
    L += ['\t},', '}', 'return Data', '']
    txt = '\n'.join(L)
    assert len(txt) < LIMITE, (mob['NAME'], len(txt), 'trop gros')
    with open(os.path.join(DEST, mob['NAME'] + '.lua'), 'w', encoding='utf8', newline='\n') as fichier:
        fichier.write(txt)
    print('EXPORT', mob['NAME'], len(K.boites), 'pieces', len(ordre), 'os hauteur %.1f' % haut, len(txt), 'car.')


def filmer(nom, th):
    """Vidéo : les cinq mobs côte à côte (le boss réduit) : marche, attaque, spéciales ou rugissement, coup reçu, mort."""
    A.scene(th)
    sc = bpy.context.scene
    acteurs, x, points = [], 0.0, []
    for mob in th['mobs'] + [th['boss']]:
        boss = mob is th['boss']
        colosse = 'Roar' in CLIPS[mob['NAME']] and not boss
        ech = .42 if boss else (.68 if colosse else 1.0)
        K = A.Kit()
        mob['build'](K)
        xs = [c.x + s * t.length / 2 for c, t, *_ in K.boites for s in (-1, 1)]
        larg = (max(xs) - min(xs)) * ech
        centre = x + larg / 2
        x += larg + 2.2
        par_os = {b[0]: [] for b in mob['BONES']}
        for os_ in par_os:
            seul = dict(mob, build=lambda kit, o=os_, m=mob: _filtre(kit, m, o))
            par_os[os_] = A.construire(seul)[0]
        acteurs.append((mob, par_os, Matrix.Translation((centre, 0, 0)) @ Matrix.Scale(ech, 4), ajuster(mob)))
        points += [Vector((centre - larg / 2, 0, 0)), Vector((centre + larg / 2, 0, 19))]
        A.texte(mob['TITRE'], (centre, -7.5, .1), .95, 'ffe08a' if boss else 'ffffff')
    suite = ['Idle', 'Walk', 'Walk', 'Attack', 'Attack', 'S1', 'S2', 'Hurt', 'Death']
    durees = [30, 45, 45, 50, 50, 68, 68, 18, 62]
    total = sum(durees)

    def poser(scene_, _=None):
        g = min(scene_.frame_current, total - 1)
        i = 0
        while g >= durees[i]:
            g -= durees[i]
            i += 1
        for mob, par_os, place, clips in acteurs:
            noms = list(clips)
            speciales = [c for c in noms if c not in ('Idle', 'Walk', 'Attack', 'Hurt', 'Death', 'Roar')]
            nom_clip, f = suite[i], g
            if nom_clip in ('S1', 'S2'):
                k = int(nom_clip[1]) - 1
                nom_clip = speciales[k] if speciales else ('Roar' if 'Roar' in clips and k == 0 else 'Walk')
            elif suite[i] == 'Walk' and i == 2:
                f = g + durees[1]
            n, fn = clips[nom_clip]
            if nom_clip in ('Idle', 'Walk'):
                f %= n
            elif nom_clip != 'Death' and f > n:
                nom_clip, f = 'Idle', (f - n) % clips['Idle'][0]
                fn = clips['Idle'][1]
            M = A.matrices(mob, fn(min(f, clips[nom_clip][0])))
            for os_, objets in par_os.items():
                for o in objets:
                    o.matrix_world = place @ M[os_]

    R = A.rot('X', 90 - 14)
    q = [R.transposed() @ (p + Vector((0, y, 0))) for p in points for y in (-9, 3)]
    cx, cy = (min(p.x for p in q) + max(p.x for p in q)) / 2, (min(p.y for p in q) + max(p.y for p in q)) / 2
    cam = bpy.data.cameras.new('Cam')
    cam.type, cam.clip_end = 'ORTHO', 900
    l, h = 1920, 720
    cam.ortho_scale = max(max(p.x for p in q) - min(p.x for p in q), (max(p.y for p in q) - min(p.y for p in q)) * l / h) * 1.06
    o = bpy.data.objects.new('Cam', cam)
    o.location, o.rotation_euler = R @ Vector((cx, cy, 160)), R.to_euler()
    bpy.context.collection.objects.link(o)
    sc.camera = o
    sc.render.resolution_x, sc.render.resolution_y, sc.render.fps = l, h, 30
    sc.eevee.taa_render_samples = 12
    img = sc.render.image_settings
    img.media_type = 'VIDEO'
    img.file_format = 'FFMPEG'
    sc.render.ffmpeg.format = 'MPEG4'
    sc.render.ffmpeg.codec = 'H264'
    sc.render.ffmpeg.constant_rate_factor = 'HIGH'
    sc.render.use_file_extension = False
    sc.render.filepath = os.path.abspath(os.path.join(A.SORTIE, nom + '_anim.mp4'))
    sc.frame_start, sc.frame_end = 0, total - 1
    bpy.app.handlers.frame_change_pre.clear()
    bpy.app.handlers.frame_change_pre.append(poser)
    bpy.ops.render.render(animation=True)
    bpy.app.handlers.frame_change_pre.clear()
    print('VIDEO', sc.render.filepath)


def _filtre(kit, mob, os_):
    tout = A.Kit()
    mob['build'](tout)
    kit.boites = [b for b in tout.boites if b[3] == os_]


if __name__ == '__main__':
    for t in THEMES:
        theme = __import__('mobs_' + t).THEME
        if TOUT or 'export' in ARGS:
            for m in theme['mobs'] + [theme['boss']]:
                exporter(m)
        if TOUT or 'video' in ARGS:
            filmer(t, theme)
    print('FINI')
