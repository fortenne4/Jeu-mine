# 18/12 : bouton d'or « Récupérer » détouré de la maquette (octogone, sans texte) pour qu'il bouge seul ; à sa place, dans
# le fond, un creux brun sombre (visible quand il s'enfonce). Lancer APRÈS decoupe_jour.py (repeint jour_fond_gauche_v2/droite_v2).
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
src = np.array(Image.open('jour.png').convert('RGBA')).astype(float)
OCTO = [(532, 711), (1145, 711), (1190, 755), (1190, 828), (1146, 872), (531, 872), (487, 828), (487, 755)]
K = 4  # masque anti-crénelé
mk = Image.new('L', (src.shape[1] * K, src.shape[0] * K), 0)
ImageDraw.Draw(mk).polygon([(x * K, y * K) for x, y in OCTO], fill=255)
masque = np.array(mk.resize((src.shape[1], src.shape[0]), Image.LANCZOS)).astype(float)
q = src.copy()
y0, y1, x0, x1 = 736, 840, 586, 1078  # texte « RÉCUPÉRER » effacé (interpolation horizontale)
for y in range(y0, y1):
    a, b = src[y, x0 - 1], src[y, x1]
    for i, x in enumerate(range(x0, x1)):
        t = (i + 1) / (x1 - x0 + 1)
        q[y, x] = a * (1 - t) + b * t
q[..., 3] = np.minimum(q[..., 3], masque)
X0, Y0, X1, Y1 = 486, 710, 1192, 874
Image.fromarray(np.clip(q, 0, 255).astype('uint8'), 'RGBA').crop((X0, Y0, X1, Y1)).save('jour_bouton.png')
print('bouton', X0, Y0, X1, Y1)
# creux dans le fond (origine du fond dans la maquette : 34, 13 ; moitiés de 802 px)
g, d = Image.open('jour_fond_gauche_v2.png').convert('RGBA'), Image.open('jour_fond_droite_v2.png').convert('RGBA')
fond = np.concatenate([np.array(g), np.array(d)], axis=1).astype(float)
OX, OY = 34, 13
m = masque[OY:OY + fond.shape[0], OX:OX + fond.shape[1], None] / 255
creux = np.array([42, 24, 12, 255], float)
fond = fond * (1 - m) + creux * m
fond = Image.fromarray(np.clip(fond, 0, 255).astype('uint8'), 'RGBA')
fond.crop((0, 0, g.width, fond.height)).save('jour_fond_gauche_v2.png')
fond.crop((g.width, 0, fond.width, fond.height)).save('jour_fond_droite_v2.png')
