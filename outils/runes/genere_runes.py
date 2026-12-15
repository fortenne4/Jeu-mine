"""Runes d'Ambroise : prépare les 20 images pour le jeu.

    python outils/runes/genere_runes.py            (depuis la racine du dépôt ; demande Pillow et numpy)

Lit assets/runes/sources/*.png et écrit :
 - assets/runes/planche_runes.png : les 20 runes sur une image (5 raretés × 4 pouvoirs), à importer une fois sur Roblox ;
   son identifiant va dans Runes.IMAGE (src/partage/Runes.lua) ;
 - src/partage/RunesImages/<Pouvoir>.lua (ne pas modifier à la main) : le dessin de secours, en rectangles de couleur unie,
   tant que la planche n'est pas importée. Un rectangle = 5 caractères (code − 32) : lignes sautées depuis le précédent,
   x, largeur, hauteur, couleur (au-delà de 32 : la même à moitié transparente).
"""
import pathlib
import numpy as np
from PIL import Image

RACINE = pathlib.Path(__file__).resolve().parents[2]
SOURCES, SORTIE = RACINE / "assets" / "runes" / "sources", RACINE / "src" / "partage" / "RunesImages"
COULEURS, VIDE = 32, 255
TAILLES = {"grand": (95, 106), "petit": (58, 64)}
CASE = (204, 227)  # une rune sur la planche
POUVOIRS = ["Force", "Vente", "Chance", "Bourse"]
RARETES = ["Commune", "Rare", "Epique", "Legendaire", "Divine"]


def reduire(a, l, h):
    """Réduction sans frange sombre : les couleurs sont pondérées par l'opacité."""
    p = a.copy()
    p[..., :3] *= a[..., 3:] / 255
    r = np.stack([np.array(Image.fromarray(p[..., k].astype("f")).resize((l, h), Image.LANCZOS)) for k in range(4)], -1)
    alpha = np.clip(r[..., 3], 0, 255)
    return np.clip(r[..., :3] / np.maximum(alpha[..., None], 1) * 255, 0, 255), alpha


def rectangles(code):
    """Découpe en rectangles d'une seule couleur, de haut en bas."""
    h, l = code.shape
    libre = code != VIDE
    texte, n, precedente = "", 0, 0
    for y in range(h):
        for x in range(l):
            if not libre[y, x]:
                continue
            c, w, k = code[y, x], 1, 1
            while x + w < l and w < 94 and libre[y, x + w] and code[y, x + w] == c:
                w += 1
            while y + k < h and k < 94 and (code[y + k, x:x + w] == c).all() and libre[y + k, x:x + w].all():
                k += 1
            libre[y:y + k, x:x + w] = False
            texte += "".join(chr(32 + v) for v in (y - precedente, x, w, k, c))
            precedente = y
            n += 1
    return texte.replace("\\", "\\\\").replace('"', '\\"'), n


def main():
    SORTIE.mkdir(exist_ok=True)
    planche = Image.new("RGBA", (1024, 1024))
    for i, pouvoir in enumerate(POUVOIRS):
        lignes, total = [], []
        for j, rarete in enumerate(RARETES):
            a = np.array(Image.open(SOURCES / f"Rune_{pouvoir}_{j + 1}_{rarete}.png").convert("RGBA")).astype(float)
            rgb, alpha = reduire(a, *CASE)
            planche.paste(Image.fromarray(np.dstack([rgb, alpha]).round().astype("uint8"), "RGBA"), (j * CASE[0], i * CASE[1]))
            rgb, alpha = reduire(a, *TAILLES["grand"])
            visibles = rgb[alpha > 60].astype("uint8").reshape(1, -1, 3)
            pal_im = Image.fromarray(visibles).quantize(COULEURS, method=Image.Quantize.MEDIANCUT, kmeans=3)
            pal = np.array((pal_im.getpalette() + [0] * COULEURS * 3)[:COULEURS * 3]).reshape(-1, 3)
            champs = [f'pal = "{"".join("%02x" % v for v in pal.flatten())}"']
            for nom, (l, h) in TAILLES.items():
                rgb, alpha = reduire(a, l, h)
                q = ((rgb[:, :, None, :] - pal[None, None]) ** 2).sum(-1).argmin(-1)
                texte, n = rectangles(np.where(alpha < 64, VIDE, np.where(alpha < 192, COULEURS + q, q)))
                total.append(n)
                champs.append(f'{nom} = "{texte}"')
            champs.append('ombre = "%s"' % rectangles(np.where(alpha < 128, VIDE, 0))[0])
            lignes.append("\t{" + ", ".join(champs) + "},")
        texte = ("-- Généré par outils/runes/genere_runes.py : ne pas modifier à la main.\n-- Images des runes de " + pouvoir
                 + ", de Commune à Divine (lues par RunesModeles.lua).\nreturn {\n" + "\n".join(lignes) + "\n}\n")
        (SORTIE / f"{pouvoir}.lua").write_text(texte, encoding="utf8", newline="\n")
        print(pouvoir, len(texte) // 1024, "Ko, rectangles :", total)
    planche.save(RACINE / "assets" / "runes" / "planche_runes.png", optimize=True)


main()
