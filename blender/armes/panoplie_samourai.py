"""Armure du Samouraï (id Samourai) : pack premium « seigneur samouraï » noir laqué et or vieilli.

Casque (kabuto à bois de cerf + menpō de démon), plastron (dō en lamelles, grandes sode, kusazuri, ceinture
nouée), jambières (haidate en écailles + suneate à attelles) et katana, en primitives Roblox (Part bloc /
WedgePart), même contrat que les pièces des minerais. Création originale (aucun blason ni personnage existant).

Script autonome sur le modèle de panoplie_neant_celeste.py : il recharge les helpers de armures_minerais.py,
casques_minerais.py et epees_minerais.py SANS les modifier (lecture du source, appel final retiré, exec).

Génère :
  src/partage/ArmuresVoxels/CasqueSamourai.lua, PlastronSamourai.lua, JambieresSamourai.lua
  src/partage/ArmesVoxels/EpeeSamourai.lua
  previews/armes/panoplies/Samourai/ : SetSamourai.png (600x700, cadrage de SetNeantite.png),
      Casque.png, Plastron.png, Jambieres.png, Epee.png (gros plans 3/4, fond sombre).

blender -b --factory-startup --python blender/armes/panoplie_samourai.py [-- --controle <dossier>]

Repères : Casque = centre de la tête R15 ; Plastron = centre de l'UpperTorso ; Jambières = entre les jambes au
genou (JambeG / JambeD) ; Épée = Poignee (centre de la prise, lame vers +Y). Devant = -Z, haut = +Y, droite = +X.
"""
import math, os, sys, random, re

ICI = os.path.dirname(os.path.abspath(__file__))
_JEU = os.path.abspath(os.path.join(ICI, '..', '..'))


def _source(nom):
    src = open(os.path.join(ICI, nom), encoding='utf8').read()
    return src.rsplit('\nmain()', 1)[0]


# ---- helpers plastron / jambières / rendu (armures_minerais.py) chargés dans CE module
exec(compile(_source('armures_minerais.py'), os.path.join(ICI, 'armures_minerais.py'), 'exec'), globals())

# ---- helpers de coque de casque (casques_minerais.py) : panneau, dome, murs, bandeau, lames...
_SRC_C = _source('casques_minerais.py')
_deb, _fin = _SRC_C.index('def panneau('), _SRC_C.index('def gemme(')
exec(compile(_SRC_C[_deb:_fin], 'casques_minerais.py', 'exec'), globals())
C_NS = {'__name__': 'casques_minerais_ns', '__file__': os.path.join(ICI, 'casques_minerais.py')}
exec(compile(_SRC_C, os.path.join(ICI, 'casques_minerais.py'), 'exec'), C_NS)

# ---- classe Epee (epees_minerais.py), échelle 1 (cotes en studs)
E_NS = {'__name__': 'epees_minerais_ns', '__file__': os.path.join(ICI, 'epees_minerais.py')}
exec(compile(open(os.path.join(ICI, 'epees_minerais.py'), encoding='utf8').read(),
             os.path.join(ICI, 'epees_minerais.py'), 'exec'), E_NS)
E_NS['ECHELLE'] = 1.0
Epee = E_NS['Epee']

_mat_auto0 = mat_auto


def mat_auto(rm, c, refl):
    """Rendu seulement : laque sombre moins miroir que le réglage par défaut (relecture des modules)."""
    m = _mat_auto0(rm, c, refl)
    if rm == 'SmoothPlastic' and max(c) < 80:
        m = (m[0], m[1], m[2], m[3], 0.6, m[5])
    return m


ID = 'Samourai'
SCRIPT = 'blender/armes/panoplie_samourai.py'
D_OUT = os.path.join(_JEU, 'previews', 'armes', 'panoplies', ID)
PACK = 'Armure du Samouraï (pack premium)'

# ================================================================== palette
#  clé : (matériau Roblox, rgb, reflectance, metal, rugosité, émission)
MATS = {
    'laque': ('SmoothPlastic', (24, 22, 27), 0.18, 0, 0.6, 0),      # laque noire brillante
    'laque2': ('SmoothPlastic', (33, 30, 36), 0.16, 0, 0.62, 0),
    'laque3': ('SmoothPlastic', (54, 50, 58), 0.14, 0, 0.62, 0),      # arêtes / reliefs
    'ombre': ('SmoothPlastic', (9, 8, 10), 0, 0, 1.0, 0),            # intérieur du casque
    'or': ('Metal', (206, 160, 72), 0.2, 0.9, 0.3, 0),               # or vieilli
    'or2': ('Metal', (160, 118, 50), 0.15, 0.9, 0.38, 0),
    'or3': ('Metal', (236, 198, 112), 0.25, 0.9, 0.25, 0),           # or clair (pointes, dents)
    'orSombre': ('Metal', (96, 70, 38), 0.1, 0.8, 0.45, 0),          # bronze sombre (base des bois)
    'creme': ('Fabric', (224, 210, 178), 0, 0, 0.9, 0),
    'creme2': ('Fabric', (196, 180, 148), 0, 0, 0.9, 0),
    'rouge': ('Fabric', (136, 24, 30), 0, 0, 0.85, 0),               # cordons
    'rouge2': ('Fabric', (96, 16, 22), 0, 0, 0.9, 0),
    'bouche': ('SmoothPlastic', (64, 14, 16), 0, 0, 0.8, 0),
    'cuir': ('Fabric', (84, 56, 36), 0, 0, 0.9, 0),
    'tissu': ('Fabric', (30, 28, 36), 0, 0, 0.95, 0),                # hakama / dessous
    'ambre': ('Neon', (255, 164, 52), 0, 0, 0.3, 3),
}
LUM = (255, 168, 70)


def oct_(nom, cle, c, n, cote, ep, up=UP, tag=None):
    """Octogone plat (2 carrés croisés)."""
    R = repere(n, up)
    piece(nom, cle, (cote, cote, ep), Vector(c), R, tag=tag)
    piece(nom, cle, (cote, cote, ep), Vector(c), R @ rot('Z', 45))


def plaque_n(nom, cle, c, n, up, taille, j=0, frag=None, jeu=0.9):
    plaque(nom, cle, Vector(c), repere(n, up), taille, j, frag, jeu)


def rang_lames(cle_fn, yh, h, dr, tilt, centres, larg, ep=0.07, bord='or', hb=0.05, nom='Shikoro', j=0):
    """Rang de lamelles autour du casque (même géométrie que lames()) + liseré d'or au bas de chaque lame."""
    for c in centres:
        n0 = normale(c)
        t = math.radians(tilt)
        bas = (-UP * math.cos(t) + n0 * math.sin(t))
        nn = (n0 * math.cos(t) + UP * math.sin(t))
        haut = pm(c, yh, dr)
        w = 2 * (RX + dr + 0.05) * math.sin(math.radians(larg / 2))
        R = repere(nn, -bas)
        piece(nom, K(cle_fn), (w, h, ep), haut + bas * (h / 2) - nn * (ep / 2), jit(R, j))
        if bord:
            piece(nom, bord, (w * 1.01, hb, ep + 0.03), haut + bas * (h - hb / 2) - nn * (ep / 2 - 0.015), R)


# ================================================================== CASQUE (kabuto + menpō)
def casque():
    global P, RND, RY
    P = []
    RND = random.Random(11)
    laques = alterne('laque', 'laque2')
    # --- intérieur sombre : plaque devant le visage + doublure autour de la tête (vue sous le bord)
    piece('Ombre', 'ombre', (1.18, 0.78, 0.02), V(0, -0.21, -0.615))
    murs(lambda c, r: 'ombre' if abs(c) >= 60 else None, (0.16, -0.15, -0.45), ep=0.04, dr=0.14, nom='Ombre')
    # --- hachi : dôme laqué bas et large (RY réduit le temps du dôme) + nervures d'or (suji)
    ry0 = RY
    RY = 0.62
    dome(lambda c, b: 'laque3' if b == 'cap' else laques(), ep=0.08, dr=0.26, nom='Hachi')
    for th0 in (0, 60, 120, 180, -120, -60):
        lat = (2, 30, 56, 77)
        for b in range(3):
            a, q = pd(th0, lat[b], 0.275), pd(th0, lat[b + 1], 0.275)
            barre('Suji', 'or2', a, q, 0.045, 0.04, (a + q) / 2 - V(CX, CY, CZ), ext=0.03)
    ytop = CY + (RY + 0.26) * math.sin(math.radians(78))
    RY = ry0
    # tehen : rosace d'or au sommet
    oct_('Tehen', 'or', V(0, ytop + 0.02, CZ), UP, 0.26, 0.05, up=V(0, 0, -1))
    oct_('Tehen', 'laque', V(0, ytop + 0.045, CZ), UP, 0.12, 0.03, up=V(0, 0, -1))
    # --- koshimaki : bandeau d'or au bas du dôme
    bandeau('or', 0.1, 0.22, th_max=180, dr=0.29, ep=0.05, pas=30, nom='Bandeau')
    # --- mabizashi : visière courte, bord d'or
    for th in range(-60, 60, 24):
        a, b = th, th + 24
        panneau('Visiere', laques(), pm(a, 0.11, 0.37), pm(b, 0.11, 0.37), pm(a, 0.16, 0.27), pm(b, 0.16, 0.27), 0.06)
        barre('Visiere', 'or', pm(a, 0.105, 0.38), pm(b, 0.105, 0.38), 0.05, 0.07, normale((a + b) / 2, 30), ext=0.02)
    # --- bandeau des yeux (ombre) + yeux ambrés en amande, coin extérieur relevé
    piece('Yeux', 'ombre', (0.56, 0.28, 0.05), V(0, -0.0, -0.85))
    for s in (1, -1):
        piece('Yeux', 'ombre', (0.4, 0.28, 0.05), V(s * 0.43, -0.0, -0.76), E(ry=-s * 40))
        piece('Yeux', 'ambre', (0.22, 0.065, 0.03), V(s * 0.19, -0.05, -0.875), E(rz=s * 14),
              tag='lumiere' if s == 1 else None)
        # sourcils de laque en biseau sous la visière
        piece('Yeux', 'laque3', (0.26, 0.05, 0.05), V(s * 0.19, 0.04, -0.88), E(rz=s * 18))
    # --- menpō : masque de démon (plaque centrale + joues, nez crochu, bouche ouverte aux dents d'or)
    piece('Menpo', 'laque', (0.52, 0.52, 0.08), V(0, -0.39, -0.86))
    for s in (1, -1):
        Rj = E(ry=-s * 40)
        piece('Menpo', 'laque2', (0.4, 0.52, 0.08), V(s * 0.45, -0.39, -0.75), Rj)
        # pommettes en arête (relief de laque)
        piece('Menpo', 'laque3', (0.32, 0.08, 0.06), V(s * 0.42, -0.2, -0.81), Rj @ rot('Z', s * 22))
        piece('Menpo', 'laque3', (0.24, 0.06, 0.05), V(s * 0.44, -0.5, -0.8), Rj @ rot('Z', -s * 18))
        # moustache de crin clair, en crocs
        barre('Moustache', 'laque3', V(s * 0.05, -0.285, -0.925), V(s * 0.33, -0.37, -0.88), 0.08, 0.06,
              V(s * 0.3, 0, -1), ext=0.02)
        piece('Nez', 'laque3', (0.08, 0.07, 0.08), V(s * 0.085, -0.27, -0.93))
        # crocs
        tente('Crocs', 'or3', V(s * 0.2, -0.475, -0.925), UP, 0.16, 0.06, 0.05, V(0, 0, -1))
        tente('Crocs', 'or3', V(s * 0.215, -0.33, -0.925), -UP, 0.12, 0.055, 0.05, V(0, 0, -1))
    piece('Nez', 'laque2', (0.16, 0.2, 0.12), V(0, -0.19, -0.94), E(rx=-12))
    piece('Bouche', 'bouche', (0.48, 0.17, 0.04), V(0, -0.4, -0.905))
    for i in range(6):
        piece('Dents', 'or3', (0.062, 0.065, 0.04), V(-0.19 + 0.076 * i, -0.35, -0.93))
    for i in range(5):
        piece('Dents', 'or3', (0.062, 0.06, 0.04), V(-0.152 + 0.076 * i, -0.45, -0.93))
    piece('Menpo', 'laque3', (0.5, 0.05, 0.06), V(0, -0.5, -0.92))
    tente('Barbiche', 'laque3', V(0, -0.63, -0.88), V(0, -1, -0.3), 0.22, 0.16, 0.07, V(0, 0, -1))
    # yodare-kake : 2 rangs de lamelles sous le menton
    rang_lames(laques, -0.6, 0.2, 0.08, -12, (-36, -12, 12, 36), 24, ep=0.06, nom='Gorge')
    rang_lames(laques, -0.77, 0.17, 0.05, -8, (-36, -12, 12, 36), 24, ep=0.06, nom='Gorge')
    # --- shikoro : couvre-nuque en 3 rangs de lamelles évasées, liserés d'or
    cs = (75, 105, 135, 165, -165, -135, -105, -75)
    rang_lames(laques, 0.17, 0.26, 0.28, 12, cs, 30)
    rang_lames(laques, 0.0, 0.26, 0.31, 22, cs, 30)
    rang_lames(laques, -0.16, 0.26, 0.38, 30, cs, 30)
    # --- fukigaeshi : oreilles rabattues de part et d'autre du visage
    for s in (1, -1):
        n = normale(s * 30, 8)
        c = pm(s * 64, 0.07, 0.36)
        piece('Fukigaeshi', 'or', (0.44, 0.46, 0.05), c - n * 0.03, repere(n, UP))
        piece('Fukigaeshi', 'laque', (0.36, 0.38, 0.07), c, repere(n, UP))
        losange('Fukigaeshi', 'or3', c + n * 0.04, n, 0.15, 0.04)
        losange('Fukigaeshi', 'rouge', c + n * 0.06, n, 0.07, 0.03)
    # --- maedate : grands bois de cerf, bronze sombre à la base, or clair aux pointes
    cb = V(0, 0.33, -1.06)
    nb = V(0, 0.3, -1)
    piece('Maedate', 'or2', (0.42, 0.22, 0.06), cb, repere(nb, UP))
    losange('Maedate', 'or3', cb + nb.normalized() * 0.04, nb, 0.2, 0.05)
    losange('Maedate', 'ambre', cb + nb.normalized() * 0.07, nb, 0.11, 0.04)
    beam = [(0.13, 0.34, -1.07), (0.3, 0.6, -1.1), (0.5, 0.95, -1.08), (0.66, 1.34, -1.02), (0.74, 1.72, -0.95),
            (0.7, 2.02, -0.9)]
    larg = [0.13, 0.12, 0.105, 0.09, 0.075]
    cles = ['orSombre', 'orSombre', 'or2', 'or', 'or']
    tines = [(1, [(0.52, 0.74, -1.24), (0.66, 0.95, -1.3)], (0.085, 0.07), ('or2', 'or')),
             (2, [(0.4, 1.28, -1.13), (0.36, 1.56, -1.12)], (0.08, 0.065), ('or', 'or')),
             (3, [(0.94, 1.56, -1.0), (1.06, 1.84, -0.98)], (0.075, 0.06), ('or', 'or')),
             (4, [(0.92, 1.95, -0.93)], (0.06,), ('or',))]
    for s in (1, -1):
        pts = [V(s * x, y, z) for x, y, z in beam]
        for i in range(len(pts) - 1):
            barre('Maedate', cles[i], pts[i], pts[i + 1], larg[i], larg[i] * 0.85, V(0, 0, -1), ext=larg[i] * 0.6)
        d = (pts[-1] - pts[-2]).normalized()
        tente('Maedate', 'or3', pts[-1] - d * 0.02, d, 0.2, 0.07, 0.06, V(0, 0, -1))
        for i0, tp, lw, kk in tines:
            q = [pts[i0]] + [V(s * x, y, z) for x, y, z in tp]
            for i in range(len(q) - 1):
                barre('Maedate', kk[i], q[i], q[i + 1], lw[i], lw[i] * 0.85, V(0, 0, -1), ext=lw[i] * 0.6)
            d = (q[-1] - q[-2]).normalized()
            tente('Maedate', 'or3', q[-1] - d * 0.02, d, 0.16, lw[-1] * 0.9, lw[-1] * 0.8, V(0, 0, -1))
        # bague d'or au départ de chaque bois
        c = (pts[0] + pts[1]) / 2
        barre('Maedate', 'or3', c - (pts[1] - pts[0]).normalized() * 0.03,
              c + (pts[1] - pts[0]).normalized() * 0.03, 0.16, 0.14, V(0, 0, -1), ext=0)
    # --- nœud de cordon rouge à l'arrière du casque (anneau d'or + boucles + pans)
    cn = pm(180, 0.36, 0.25) + V(0, 0, 0.06)
    nz = V(0, 0.1, 1)
    losange('Noeud', 'or', cn, nz, 0.12, 0.05)
    for s in (1, -1):
        piece('Noeud', 'rouge', (0.24, 0.09, 0.05), cn + V(s * 0.12, 0.03, 0.03), repere(nz, UP) @ rot('Z', s * 25))
        piece('Noeud', 'rouge2', (0.07, 0.3, 0.04), cn + V(s * 0.07, -0.17, 0.02), repere(nz, UP) @ rot('Z', s * 12))
    return dict(MATS)


# ================================================================== PLASTRON / JAMBIÈRES
def _dans(n, s=1):
    return Vector(n).normalized()


def rang_do(nom, i, y, h, z, cle, lacets):
    """Une rangée de lamelles du dō : devant, dos, 2 flancs, liserés d'or, laçage rouge sur le devant."""
    t = math.radians(8)
    for face in ('devant', 'dos', 'D', 'G'):
        if face == 'devant':
            n = V(0, math.sin(t), -math.cos(t)); c = V(0, y, -z); w = 2.2
        elif face == 'dos':
            n = V(0, math.sin(t), math.cos(t)); c = V(0, y, z); w = 2.2
        else:
            s = 1 if face == 'D' else -1
            n = V(s * math.cos(t), math.sin(t), 0); c = V(s * (z + 0.46), y, 0); w = 1.3
        R = repere(n, UP)
        piece(nom, K(cle), (w, h, 0.1), c, R)
        piece('Liseré', 'or', (w + 0.02, 0.045, 0.12), c - R.col[1] * (h / 2 - 0.025) + R.col[2] * 0.012, R)
        if face == 'devant':
            for x in lacets:
                piece('Lacets', 'rouge', (0.05, h * 0.62, 0.03), c + R.col[0] * (-x) + R.col[2] * 0.06, R)


PARTICULES['etincelles_samourai'] = dict(couleurs=((255, 236, 180), (255, 170, 60)), taux=2, vie=(0.8, 1.5),
                                         vitesse=(0.05, 0.2), taille=0.07, acc=0.2)


@armure("Plastron du Samouraï", "Jambières du Samouraï", lumP=(LUM, 6, 0.9), particules='etincelles_samourai')
def Samourai(t):
    M = dict(MATS)
    la = alterne('laque', 'laque2')
    if t == 'Plastron':
        piece('Dessous', 'tissu', (2.02, 1.66, 1.02), V(0, -0.06, 0))
        # --- munaita (plaque haute de poitrine) + oshitsuke-ita (dos), bords d'or
        piece('Munaita', 'laque', (2.0, 0.32, 0.1), V(0, 0.64, -0.59))
        piece('Munaita', 'or', (2.04, 0.07, 0.13), V(0, 0.8, -0.6))
        piece('Munaita', 'or2', (2.02, 0.04, 0.12), V(0, 0.49, -0.6))
        piece('Dossiere', 'laque', (2.0, 0.32, 0.1), V(0, 0.64, 0.59))
        piece('Dossiere', 'or', (2.04, 0.07, 0.13), V(0, 0.8, 0.6))
        # --- dō : 4 rangées de lamelles laquées
        for i in range(4):
            rang_do('Do', i, 0.36 - 0.25 * i, 0.28, 0.6 + 0.012 * i, la, (0.46, 0.72, 0.96, -0.46, -0.72, -0.96))
        # --- emblème : disque noir, anneau d'or, étoile d'or à 8 branches, pierre d'ambre
        cc = V(0, 0.0, -0.69)
        oct_('Embleme', 'laque3', cc, V(0, 0, -1), 0.5, 0.05)
        arc('Embleme', 'or', cc + V(0, 0, -0.02), V(0, 0, -1), UP, 0.3, 0, 360, 10, lambda u: 0.065, prof=0.06)
        oct_('Embleme', 'or2', cc + V(0, 0, -0.03), V(0, 0, -1), 0.3, 0.04)
        losange('Embleme', 'or3', cc + V(0, 0, -0.06), V(0, 0, -1), 0.17, 0.04)
        losange('Embleme', 'ambre', cc + V(0, 0, -0.085), V(0, 0, -1), 0.1, 0.04, tag='lumiere')
        for s in (1, -1):
            # anneaux d'or et cordons rouges qui montent vers les épaules
            losange('Cordons', 'or', V(s * 0.62, 0.68, -0.66), V(0, 0, -1), 0.11, 0.04)
            barre('Cordons', 'rouge', V(s * 0.62, 0.7, -0.67), V(s * 0.76, 0.92, -0.5), 0.06, 0.05, V(0, 0.5, -1),
                  ext=0.03)
            # watagami (bretelles) + bord d'or
            piece('Watagami', 'laque', (0.5, 0.08, 1.12), V(s * 0.86, 0.85, 0))
            piece('Watagami', 'or', (0.52, 0.06, 0.06), V(s * 0.86, 0.87, -0.56))
        # nodowa (col)
        piece('Col', 'laque2', (1.52, 0.14, 0.1), V(0, 0.88, -0.68), E(rx=15))
        piece('Col', 'laque2', (1.52, 0.14, 0.1), V(0, 0.88, 0.68), E(rx=-15))
        for s in (1, -1):
            piece('Col', 'laque2', (0.1, 0.14, 1.36), V(s * 0.74, 0.88, 0), E(rz=-s * 15))
        piece('Col', 'or', (1.54, 0.04, 0.12), V(0, 0.945, -0.7), E(rx=15))
        # --- sode : grandes épaulières en écailles, kanmuri-ita, liserés d'or, laçage rouge
        for s in (1, -1):
            Rk = E(rz=-s * 6)
            piece('Sode', 'orSombre', (0.86, 0.1, 1.42), V(s * 1.81, 0.95, 0), Rk)
            for z in (-0.72, 0.72):
                piece('Sode', 'or3', (0.88, 0.07, 0.07), V(s * 1.81, 0.96, z), Rk)
            for z in (-0.4, 0.4):
                oct_('Sode', 'laque', V(s * 1.9, 1.005, z) + Rk.col[1] * 0.0, Rk.col[1], 0.16, 0.04, up=V(0, 0, 1))
            for kk in range(4):
                Rs = E(rz=s * (5 + 3 * kk)) @ rot('Y', 90)
                c = V(s * (2.17 + 0.05 * kk), 0.75 - 0.27 * kk, 0)
                plaque('Sode', la, c, Rs, (1.38, 0.33, 0.1), 0, (3, 1), jeu=0.93)
                piece('Liseré', 'or', (1.42, 0.05, 0.13), c - Rs.col[1] * 0.14 + Rs.col[2] * (s * 0.012), Rs)
                for z in (-0.23, 0.23):
                    piece('Lacets', 'rouge', (0.045, 0.24, 0.12), c + V(0, 0, z) + Rs.col[2] * (s * 0.01), Rs)
        # --- obi (ceinture crème) nouée devant + pans
        piece('Ceinture', 'creme', (2.18, 0.22, 1.24), V(0, -0.68, 0))
        piece('Ceinture', 'creme2', (2.2, 0.04, 1.26), V(0, -0.6, 0))
        piece('Noeud', 'creme2', (0.18, 0.2, 0.14), V(-0.5, -0.68, -0.68), E(rz=45))
        piece('Noeud', 'creme', (0.32, 0.14, 0.08), V(-0.68, -0.64, -0.68), E(rz=22))
        piece('Noeud', 'creme', (0.32, 0.14, 0.08), V(-0.32, -0.64, -0.68), E(rz=-22))
        piece('Noeud', 'creme2', (0.12, 0.42, 0.06), V(-0.58, -0.93, -0.8), E(rz=12))
        piece('Noeud', 'creme', (0.12, 0.36, 0.06), V(-0.42, -0.9, -0.8), E(rz=-14))
        # pompon rouge à la hanche droite
        losange('Pompon', 'or', V(0.78, -0.72, -0.64), V(0, 0, -1), 0.12, 0.05)
        barre('Pompon', 'rouge', V(0.78, -0.74, -0.68), V(0.9, -1.08, -0.86), 0.06, 0.05, V(0, 0, -1), ext=0.03)
        piece('Pompon', 'rouge', (0.15, 0.13, 0.15), V(0.91, -1.13, -0.87), E(ry=45))
        tente('Pompon', 'rouge2', V(0.91, -1.18, -0.87), -UP, 0.28, 0.16, 0.14, V(0, 0, -1))
        # --- kusazuri : 6 tablettes de 3 lamelles évasées sous la ceinture
        panneaux = [(V(0.52, 0, 0), V(0, 0, -1), 0.98, True), (V(-0.52, 0, 0), V(0, 0, -1), 0.98, True),
                    (V(0.52, 0, 0), V(0, 0, 1), 0.98, True), (V(-0.52, 0, 0), V(0, 0, 1), 0.98, True)]
        for base, n0, w, lace in panneaux:
            off = 0.62 if abs(n0.z) > 0.5 else 1.12
            for kk in range(3):
                a = math.radians(9 + 6 * kk)
                nn = n0 * math.cos(a) + UP * math.sin(a)
                bas = -UP * math.cos(a) + n0 * math.sin(a)
                T = base + n0 * (off + 0.03 * kk) + V(0, -0.78 - 0.25 * kk, 0)
                R = repere(nn, -bas)
                h = 0.29
                piece('Kusazuri', K(la), (w, h, 0.1), T + bas * (h / 2) - nn * 0.05, R)
                piece('Liseré', 'or', (w + 0.02, 0.045, 0.12), T + bas * (h - 0.025) - nn * 0.04, R)
                if lace:
                    piece('Lacets', 'rouge', (0.05, 0.17, 0.03), T + bas * (h / 2) + nn * 0.01, R)
        # --- agemaki : grand nœud rouge dans le dos
        ca = V(0, 0.2, 0.7)
        losange('Agemaki', 'or', ca + V(0, 0.1, -0.01), V(0, 0, 1), 0.12, 0.05)
        piece('Agemaki', 'rouge', (0.14, 0.14, 0.08), ca, E(rz=45))
        for s in (1, -1):
            piece('Agemaki', 'rouge', (0.34, 0.12, 0.05), ca + V(s * 0.2, 0.08, 0.01), E(rz=s * 28))
            piece('Agemaki', 'rouge2', (0.08, 0.5, 0.05), ca + V(s * 0.13, -0.26, 0.01), E(rz=s * 14))
    else:
        # jambe droite (CJ = 0.5, extérieur = +x) ; miroir automatique pour JambeG
        piece('Dessous', 'tissu', (1.0, 1.9, 1.04), V(CJ, 0, 0))
        # haidate : écailles laquées en quinconce (4 / 3 / 4), liserés d'or, rivets
        for r, (y, xs, w) in enumerate(((0.74, (-0.36, -0.12, 0.12, 0.36), 0.25),
                                        (0.52, (-0.32, 0.0, 0.32), 0.33),
                                        (0.3, (-0.36, -0.12, 0.12, 0.36), 0.25))):
            R = E(rx=10)
            for dx in xs:
                piece('Haidate', K(la), (w * 0.96, 0.26, 0.08), V(CJ + dx, y, -0.57 - 0.01 * r), R)
                if r > 0:
                    losange('Rivets', 'or3', V(CJ + dx, y + 0.03, -0.63 - 0.01 * r), V(0, 0.17, -1), 0.06, 0.03)
            piece('Liseré', 'or', (1.0, 0.04, 0.1), V(CJ, y - 0.11, -0.6 - 0.01 * r), R)
            piece('Haidate', K(la), (0.08, 0.26, 0.92), V(CJ + 0.56, y, 0), E(rz=8))
        # genouillère : plaque laquée sur fond d'or, rosace d'or
        piece('Genou', 'or', (0.7, 0.48, 0.06), V(CJ, 0.02, -0.57))
        piece('Genou', 'laque', (0.6, 0.4, 0.1), V(CJ, 0.02, -0.6))
        oct_('Genou', 'or3', V(CJ, 0.02, -0.66), V(0, 0, -1), 0.16, 0.04)
        oct_('Genou', 'rouge', V(CJ, 0.02, -0.68), V(0, 0, -1), 0.07, 0.03)
        piece('Genou', 'laque2', (0.1, 0.42, 0.64), V(CJ + 0.56, 0.02, -0.2))
        # suneate : 3 attelles laquées, charnières d'or, arête centrale d'or
        for dx, z in ((-0.31, -0.57), (0.0, -0.6), (0.31, -0.57)):
            piece('Suneate', K(la), (0.28, 0.7, 0.1), V(CJ + dx, -0.52, z))
        piece('Suneate', 'or', (0.04, 0.66, 0.12), V(CJ, -0.52, -0.62))
        for y in (-0.24, -0.8):
            piece('Suneate', 'or2', (1.0, 0.06, 0.15), V(CJ, y, -0.585))
        piece('Suneate', K(la), (0.1, 0.72, 0.92), V(CJ + 0.56, -0.52, 0))
        piece('Mollet', 'cuir', (0.9, 0.62, 0.08), V(CJ, -0.5, 0.55))
        # cordons rouges noués sur le côté
        piece('Cordons', 'rouge', (0.04, 0.26, 0.05), V(CJ + 0.625, -0.3, -0.12), E(rx=40))
        piece('Cordons', 'rouge', (0.04, 0.26, 0.05), V(CJ + 0.625, -0.3, -0.12), E(rx=-40))
        # bas de jambe : bande de tissu crème
        piece('Cheville', 'creme', (1.04, 0.14, 1.06), V(CJ, -0.92, 0))
    return M


# ================================================================== KATANA
def katana():
    e = Epee('Epee' + ID, 'Katana du Samouraï')
    e.coul('acier', 'Metal', (128, 136, 150), 0.35)
    e.coul('acierF', 'Metal', (96, 102, 114), 0.3)
    e.coul('hamon', 'SmoothPlastic', (238, 242, 246), 0.3)
    e.coul('or', 'Metal', (206, 160, 72), 0.2)
    e.coul('or2', 'Metal', (160, 118, 50), 0.15)
    e.coul('or3', 'Metal', (236, 198, 112), 0.25)
    e.coul('ciselure', 'Metal', (70, 50, 28), 0.05)
    e.coul('laque', 'SmoothPlastic', (24, 22, 27), 0.18)
    e.coul('ito', 'Fabric', (20, 18, 22), 0)
    e.coul('rouge', 'Fabric', (136, 24, 30), 0)
    e.coul('rouge2', 'Fabric', (96, 16, 22), 0)
    ep = 0.07
    y0, L = 0.7, 3.62           # lame de y0 à ~y0 + L (dont la pointe)
    sori = 0.17                 # courbure : la pointe part vers -X (dos), le tranchant (+X) est convexe
    N = 8
    Lk = 0.42                   # longueur de la pointe (kissaki)
    Lc = L - Lk

    def axe(t):                 # point de la ligne médiane, t dans [0, 1]
        return (-sori * t * t, y0 + Lc * t)

    def angle(t):               # inclinaison (degrés, + = vers -X)
        return math.degrees(math.atan2(2 * sori * t, Lc))

    def add(nom, cle, sx, sy, sz, x, y, z, rz, forme=None):
        e.pieces.append((nom, cle, (sx, sy, sz), (x, y, z), rz, forme))
    for i in range(N):
        ta, tb = i / N, (i + 1) / N
        (xa, ya), (xb, yb) = axe(ta), axe(tb)
        xm, ym = (xa + xb) / 2, (ya + yb) / 2
        phi = math.degrees(math.atan2(-(xb - xa), yb - ya))
        lg = math.hypot(xb - xa, yb - ya) + 0.03
        w = 0.27 - 0.05 * (ta + tb) / 2
        f = math.radians(phi)
        nx, ny = math.cos(f), math.sin(f)          # normale locale +X (côté tranchant)
        add('Lame', 'acier', w, lg, ep, xm, ym, 0, phi)
        wd = w * 0.32                               # shinogi-ji (dos plus sombre)
        o = -w / 2 + wd / 2
        add('Dos', 'acierF', wd, lg, ep + 0.006, xm + nx * o, ym + ny * o, 0, phi)
        wh = 0.075 if i % 2 == 0 else 0.105         # hamon ondulé
        o = w / 2 - wh / 2
        add('Hamon', 'hamon', wh, lg, ep + 0.006, xm + nx * o, ym + ny * o, 0, phi)
    # kissaki : triangle (angle droit côté dos), arête de lumière le long du tranchant, yokote
    xa, ya = axe(1.0)
    phi = angle(1.0)
    f = math.radians(phi)
    ux, uy = -math.sin(f), math.cos(f)              # direction de la lame
    nx, ny = math.cos(f), math.sin(f)
    w = 0.22
    add('Pointe', 'acier', w, Lk, ep, xa + ux * Lk / 2, ya + uy * Lk / 2, 0, phi, 'bg')
    # bord lumineux : du tranchant en bas à la pointe en haut (dos)
    bx, by = xa + nx * (w / 2 - 0.03), ya + ny * (w / 2 - 0.03)
    tx, ty = xa - nx * (w / 2 - 0.04) + ux * (Lk - 0.1), ya - ny * (w / 2 - 0.04) + uy * (Lk - 0.1)
    lg = math.hypot(tx - bx, ty - by)
    a = math.degrees(math.atan2(ty - by, tx - bx))
    add('Hamon', 'hamon', lg, 0.055, ep + 0.006, (bx + tx) / 2, (by + ty) / 2, 0, a)
    add('Yokote', 'hamon', w, 0.025, ep + 0.008, xa, ya, 0, phi)
    # habaki (collier d'or) + seppa + tsuba ronde ciselée
    e.box('Habaki', 'or', 0.33, 0.2, 0.12, 0, 0.8)
    e.box('Habaki', 'or3', 0.34, 0.03, 0.13, 0, 0.88)
    e.box('Seppa', 'or2', 0.36, 0.02, 0.26, 0, 0.69)
    e.box('Seppa', 'or2', 0.36, 0.02, 0.26, 0, 0.59)
    yt = 0.64
    for k in range(4):
        e.pieces.append(('Tsuba', 'or', (0.74, 0.085, 0.3), (0, yt, 0), 0, ('ry', 45 * k)))
        e.pieces.append(('Tsuba', 'or2', (0.68, 0.095, 0.2), (0, yt, 0), 0, ('ry', 22.5 + 45 * k)))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        e.pieces.append(('Ciselure', 'ciselure', (0.13, 0.105, 0.06), (0.22 * math.cos(a), yt, 0.22 * math.sin(a)), 0,
                         ('ry', -(45 + 90 * k))))
    # tsuka : âme d'or, tressage noir en croix (losanges d'or visibles), fuchi, menuki, kashira
    e.box('Fuchi', 'or', 0.27, 0.08, 0.23, 0, 0.53)
    e.box('Poignee', 'or2', 0.23, 1.06, 0.19, 0, -0.04)
    n = 6
    for i in range(n):
        y = 0.43 - (i + 0.5) * (1.0 / n) - 0.02
        for sg in (1, -1):
            e.box('Tressage', 'ito', 0.3, 0.065, 0.215, 0, y, 0, sg * 38)
    e.box('Menuki', 'or3', 0.09, 0.2, 0.225, 0.02, -0.05)
    e.box('Kashira', 'laque', 0.27, 0.12, 0.23, 0, -0.62)
    e.box('Kashira', 'or', 0.2, 0.04, 0.17, 0, -0.7)
    # cordon et pompon rouges accrochés au kashira
    e.seg('Pompon', 'rouge', 0.0, -0.7, 0.12, -0.94, 0.05, 0.05)
    e.box('Pompon', 'rouge', 0.13, 0.12, 0.13, 0.13, -1.0)
    e.tri('Pompon', 'rouge2', 0.07, 0.13, -1.26, -1.05, 0.12, 'hd')
    e.tri('Pompon', 'rouge2', 0.13, 0.19, -1.26, -1.05, 0.12, 'hg')
    e.lueur = ((255, 190, 110), 6, 0.7)
    e.particules = ((255, 214, 140), 2, 0.08)
    e.trail = (0.9, y0 + L)
    return e


def epee_luau(e):
    """Epee.luau + rotations Y libres (tsuba ronde) : la forme ('ry', a) devient une rotation Y."""
    pieces = e.pieces
    e.pieces = [(nom, cle, t, p, rz, None if isinstance(f, tuple) else f) for nom, cle, t, p, rz, f in pieces]
    txt = e.luau(os.path.basename(__file__))
    e.pieces = pieces
    lignes = txt.split('\n')
    i0 = lignes.index('\tPieces = {') + 1
    g = lambda v: ('%.3f' % v).rstrip('0').rstrip('.') if abs(v) > 1e-9 else '0'
    for k, (nom, cle, t, p, rz, f) in enumerate(pieces):
        if isinstance(f, tuple):
            l = lignes[i0 + k]
            assert l.startswith('\t\t{"%s"' % nom), l
            lignes[i0 + k] = re.sub(r', 0\},$', ', %s},' % g(f[1]), l)
    return '\n'.join(lignes)


# ================================================================== écriture des modules
def corriger_entete(chemin, rempl):
    txt = open(chemin, encoding='utf8').read()
    for a, b in rempl:
        txt = txt.replace(a, b)
    open(chemin, 'w', encoding='utf8', newline='\n').write(txt)


def ntri(ps):
    return sum(12 if p['forme'] == 'Bloc' else 8 for p in ps)


def generer_tout():
    global P
    stats = {}
    mats_c = casque()
    cles = {p['cle'] for p in P}
    mats_c = {k: v for k, v in mats_c.items() if k in cles}
    C_NS['P'] = P
    info = dict(nom='Kabuto du Samouraï', lumiere=(LUM, 6, 0.9), particules=None)
    C_NS['ecrire_lua'](ID, info, mats_c)
    f = os.path.join(D_LUA, 'Casque%s.lua' % ID)
    corriger_entete(f, [('blender/armes/casques_minerais.py', SCRIPT),
                        ('casque de forge (maquette previews/minerais/maquette-casques-epees.png)', PACK),
                        ('previews/armes/casques_minerais/Casque%s.png' % ID,
                         'previews/armes/panoplies/%s/Casque.png' % ID)])
    stats['Casque'] = (len(P) + 1, ntri(P))
    casque_ps = list(P)
    data = {}
    for t in ('Plastron', 'Jambieres'):
        mats = generer(ID, t)
        n, tri = ecrire_lua(ID, t, mats)
        stats[t] = (n, tri)
        data[(ID, t)] = (list(P), mats)
        dossier = 'jambieres_minerais' if t == 'Jambieres' else 'plastrons_minerais'
        corriger_entete(os.path.join(D_LUA, t + ID + '.lua'), [
            ('blender/armes/armures_minerais.py', SCRIPT),
            ("assorti(es) au casque et à l'épée du même minerai", PACK),
            ('previews/armes/%s/%s%s.png' % (dossier, t, ID), 'previews/armes/panoplies/%s/%s.png' % (ID, t))])
    e = katana()
    f = os.path.join(D_EPEES, e.id + '.lua')
    open(f, 'w', encoding='utf8', newline='\n').write(epee_luau(e))
    corriger_entete(f, [("-- Reproduit l'épée « %s » de previews/minerais/maquette-casques-epees.png." % e.nom,
                         '-- %s : %s. Aperçu : previews/armes/panoplies/%s/Epee.png' % (e.nom, PACK, ID))])
    ps_e, _ = lire_epee(ID)
    stats['Epee'] = (len(e.pieces), ntri(ps_e))
    return data, casque_ps, mats_c, stats


# ================================================================== contrôle : rien ne traverse le mannequin
def boites_mannequin(origine):
    out = []
    for n, (t, c) in MANNEQUIN.items():
        lo = V(*c) - V(*t) / 2 - origine
        hi = V(*c) + V(*t) / 2 - origine
        out.append((n, lo, hi))
    return out


def controle(nom, ps, origine, decal=V(0, 0, 0), marge=0.015):
    """Compte les sommets de pièces (hors Dessous / Ombre) à l'intérieur du mannequin."""
    bx = boites_mannequin(origine)
    mauvais = {}
    for p in ps:
        if p['nom'] in ('Dessous',):
            continue
        q = dict(p, pos=p['pos'] + decal)
        for v in sommets(q)[0]:
            for bn, lo, hi in bx:
                if all(lo[i] + marge < v[i] < hi[i] - marge for i in range(3)):
                    mauvais.setdefault((p['nom'], bn), 0)
                    mauvais[(p['nom'], bn)] += 1
    for k, v in sorted(mauvais.items()):
        print('TRAVERSE', nom, k, v)
    print('CONTROLE', nom, 'ok' if not mauvais else '%d cas' % len(mauvais))


# ================================================================== rendus
def lumieres_dorees(sc):
    out = []
    for nom, e, depuis, col in (('rim_or', 3.2, (-1.0, 0.5, 0.9), (1.0, 0.72, 0.38)),
                                ('rim_froid', 1.8, (1.0, 0.3, 0.9), (0.6, 0.75, 1.0))):
        l = bpy.data.lights.new(nom, 'SUN'); l.energy = e; l.color = col; l.angle = math.radians(6)
        o = bpy.data.objects.new(nom, l); sc.collection.objects.link(o)
        o.rotation_euler = (-Vector(r2b(depuis))).to_track_quat('-Z', 'Y').to_euler()
        out.append(o)
    return out


def fond(sc, rgb, force):
    bg = sc.world.node_tree.nodes['Background']
    bg.inputs[0].default_value = rgb + (1,)
    bg.inputs[1].default_value = force


def main_sam():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(D_OUT, exist_ok=True)
    data, casque_ps, mats_c, stats = generer_tout()
    # contrôles de pénétration (repères : torse, jambes au genou, tête)
    controle('Casque', casque_ps, V(0, Y_TETE, 0))
    controle('Plastron', data[(ID, 'Plastron')][0], V(0, Y_PLASTRON, 0))
    controle('Jambieres', data[(ID, 'Jambieres')][0], V(0, Y_JAMBES, 0))
    sc, co, soleils = scene_rendu()
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    seul = [a for a in args if not a.startswith('--') and not os.path.isabs(a)]
    # 1. set complet (même cadrage / éclairage que SetNeantite.png)
    if not seul or 'Set' in seul:
        vider()
        construire_set(ID, data, V(0, 0, 0))
        vue(sc, co, os.path.join(D_OUT, 'Set%s.png' % ID), V(0.5, 2.7, 0), 12.5, res=(600, 700))
    # 2. gros plans : fond sombre chaud, contre-jours or / froid
    extra = lumieres_dorees(sc)
    fond(sc, (0.012, 0.010, 0.009), 2.0)
    if not seul or 'Casque' in seul:
        vider()
        mannequin(['Tete'], V(0, -Y_TETE, 0))
        ps, mats = lire_casque(ID)
        construire_blender(ps, mats)
        vue(sc, co, os.path.join(D_OUT, 'Casque.png'), V(0, 0.62, 0.0), 7.6, oeil=(0.38, 0.16, -1.0), res=(800, 800))
    if not seul or 'Plastron' in seul:
        vider()
        mannequin(['Tete', 'Torse', 'Bassin', 'BrasD', 'BrasG', 'JambeD', 'JambeG'])
        ps, mats = data[(ID, 'Plastron')]
        construire_blender(decaler(ps, V(0, Y_PLASTRON, 0)), mats)
        vue(sc, co, os.path.join(D_OUT, 'Plastron.png'), V(0, 3.0, 0), 9.0, res=(800, 800))
    if not seul or 'Jambieres' in seul:
        vider()
        mannequin(['Bassin', 'JambeD', 'JambeG'])
        ps, mats = data[(ID, 'Jambieres')]
        construire_blender(decaler(ps, V(0, Y_JAMBES, 0)), mats)
        vue(sc, co, os.path.join(D_OUT, 'Jambieres.png'), V(0, 1.1, 0), 6.0, res=(800, 800))
    if not seul or 'Epee' in seul:
        vider()
        ps, mats = lire_epee(ID)
        Rr = rot('Y', -30) @ rot('Z', -12)
        ps = [dict(p, pos=Rr @ p['pos'], R=Rr @ p['R']) for p in ps]
        construire_blender(ps, mats)
        vue(sc, co, os.path.join(D_OUT, 'Epee.png'), V(0.2, 1.6, 0), 8.6, oeil=(0.15, 0.12, -1.0), res=(640, 900))
    # vues de contrôle (face / profil / dos / dessus du set) dans un dossier donné
    if '--controle' in args:
        dc = args[args.index('--controle') + 1]
        for o in extra:
            bpy.data.objects.remove(o, do_unlink=True)
        fond(sc, (0.012, 0.012, 0.014), 2.5)
        vider()
        construire_set(ID, data, V(0, 0, 0))
        os.makedirs(dc, exist_ok=True)
        for nom, oeil in (('face', (0, 0.1, -1)), ('profil', (1, 0.15, 0)), ('dos', (-0.4, 0.3, 1)),
                          ('dessus', (0.3, 1.0, -0.5)), ('dessous', (0.6, -0.5, -1))):
            vue(sc, co, os.path.join(dc, nom + '.png'), V(0, 3.0, 0), 13, oeil=oeil, res=(600, 700))
    for k, (n, t) in stats.items():
        print('STAT_SAM', k, 'parts', n, 'tris', t)


main_sam()
