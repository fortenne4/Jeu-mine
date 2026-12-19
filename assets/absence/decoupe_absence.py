# Découpe de la maquette « Bon retour ! » (19/12) pour src/client/Absence.client.lua :
#   absence_fr.png   : la maquette, seule la ligne de durée est effacée (réécrite en jeu)
#   absence_vide.png : sans aucun texte (joueurs en anglais : tout est réécrit en jeu)
# Lancer : blender -b --factory-startup --python assets/absence/decoupe_absence.py
import os
import bpy
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
img = bpy.data.images.load(os.path.join(ICI, "maquette_absence.webp"))
L, H = img.size
src = np.array(img.pixels[:], dtype=np.float32).reshape(H, L, 4)[::-1].copy()  # y vers le bas


def efface_lignes(im, x0, y0, x1, y1):
    """Repeint chaque ligne entre ses deux bords (veines du bois horizontales)."""
    a = im[y0:y1, x0 - 8:x0].mean(axis=1)[:, None]
    b = im[y0:y1, x1:x1 + 8].mean(axis=1)[:, None]
    t = np.linspace(0, 1, x1 - x0)[None, :, None]
    im[y0:y1, x0:x1] = a * (1 - t) + b * t


def efface_courbe(im, x0, x1, haut, bas):
    """Planche bombée du titre : le bois des deux bords, étiré en suivant la courbe de la planche."""
    def colonne(xa, xb, n):  # bois propre à côté du texte, ramené à n pixels de haut
        p = np.mean([im[haut(x):bas(x), x][np.linspace(0, bas(x) - haut(x) - 1, 100).round().astype(int)]
                     for x in range(xa, xb)], axis=0)
        return p[np.linspace(0, 99, n).round().astype(int)]
    modele = {}
    for x in range(x0, x1):
        n = bas(x) - haut(x)
        if n not in modele:
            modele[n] = (colonne(x0 - 8, x0, n), colonne(x1, x1 + 8, n))
        g, d = modele[n]
        t = (x - x0) / (x1 - x0)
        im[haut(x):bas(x), x] = g * (1 - t) + d * t


ys, xs = np.where(src[..., 3] > 0.5)
X0, X1, Y0, Y1 = int(xs.min()) - 2, int(xs.max()) + 3, int(ys.min()) - 2, int(ys.max()) + 3
print("CADRE", X0, Y0, X1, Y1, "taille", X1 - X0, Y1 - Y0, "alpha coin", src[2, 2, 3])


def ecrit(im, nom):
    c = im[Y0:Y1, X0:X1]
    c = c.copy()
    c[c[..., 3] < 0.04] = 0
    s = bpy.data.images.new(nom, X1 - X0, Y1 - Y0, alpha=True)
    s.pixels = c[::-1].ravel()
    s.filepath_raw = os.path.join(ICI, nom)
    s.file_format = "PNG"
    s.save()


fr = src.copy()
efface_lignes(fr, 282, 436, 1274, 506)
ecrit(fr, "absence_fr.png")

vide = fr.copy()
efface_lignes(vide, 262, 296, 1284, 412)
efface_lignes(vide, 578, 790, 984, 880)
courbe = lambda x: ((x - 777) / 290) ** 2
efface_courbe(vide, 488, 1066, lambda x: int(118 + 12 * courbe(x)), lambda x: int(208 + 5 * courbe(x)))
ecrit(vide, "absence_vide.png")
