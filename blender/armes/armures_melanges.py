"""Armures « mélange » : 2 minerais de la même rareté (02/12).

Pas besoin de Blender : python armures_melanges.py
Chaque pièce (Casque / Plastron / Jambieres) reprend la forme du minerai le plus rare du duo
(modules src/partage/ArmuresVoxels/<Type><Minerai>.lua générés par casques_minerais.py / armures_minerais.py)
et repeint une partie de ses couleurs (cadre, rivets, une teinte du corps, gemmes) avec la palette de l'autre
minerai. Sortie : src/partage/ArmuresVoxels/<Type><A><B>.lua (A, B dans l'ordre de rareté, or = « Or »).
Contrat identique aux modules d'origine (Format = "Code", Parts construites en jeu, visible par tous).
Utilisé par Forge.lua (échelle des casques + Plastron / Jambières de 2 minerais).
"""
import os, re

ICI = os.path.dirname(os.path.abspath(__file__))
D_LUA = os.path.abspath(os.path.join(ICI, '..', '..', 'src', 'partage', 'ArmuresVoxels'))

# palette de chaque minerai : matériau, principale, sombre, claire, reflet, gemme (Neon)
PAL = {
    'Charbon':    ('Slate', (58, 58, 66), (34, 34, 40), (84, 84, 94), 0, (255, 108, 28)),
    'Soufre':     ('Slate', (214, 168, 52), (190, 146, 40), (230, 190, 80), 0, (255, 214, 90)),
    'Quartz':     ('SmoothPlastic', (232, 186, 218), (210, 156, 196), (246, 214, 236), 0.1, (255, 170, 230)),
    'Bronze':     ('Metal', (214, 148, 74), (156, 96, 46), (232, 176, 110), 0.12, (255, 140, 60)),
    'Argent':     ('Metal', (176, 172, 182), (146, 142, 152), (204, 200, 208), 0.15, (190, 130, 255)),
    'Fer':        ('Metal', (152, 158, 170), (112, 118, 130), (184, 190, 200), 0.12, (175, 215, 255)),
    'Obsidienne': ('SmoothPlastic', (52, 42, 60), (34, 28, 40), (72, 58, 82), 0.12, (182, 60, 255)),
    'Givrite':    ('SmoothPlastic', (150, 190, 236), (120, 166, 222), (190, 218, 248), 0.15, (150, 210, 255)),
    'Gold':       ('Metal', (240, 186, 52), (214, 150, 30), (255, 214, 110), 0.2, (255, 214, 60)),
    'Emeraude':   ('SmoothPlastic', (40, 190, 70), (30, 150, 56), (80, 216, 108), 0.15, (60, 230, 100)),
    'Rubis':      ('SmoothPlastic', (210, 34, 76), (172, 24, 60), (236, 84, 116), 0.15, (255, 50, 100)),
    'Saphir':     ('SmoothPlastic', (52, 82, 166), (36, 56, 128), (80, 112, 196), 0.15, (60, 130, 255)),
    'Mithril':    ('Metal', (212, 224, 240), (186, 202, 226), (236, 244, 252), 0.3, (150, 232, 255)),
    'Lunarite':   ('SmoothPlastic', (176, 158, 228), (150, 132, 210), (204, 188, 240), 0.12, (190, 150, 255)),
    'Magmaite':   ('Basalt', (66, 58, 60), (50, 44, 48), (84, 74, 76), 0, (255, 100, 24)),
    'Diamant':    ('SmoothPlastic', (196, 204, 240), (168, 178, 230), (222, 228, 250), 0.2, (170, 220, 255)),
    'Orichalque': ('Metal', (232, 172, 52), (204, 142, 38), (250, 206, 100), 0.2, (255, 214, 60)),
}

# clés de couleur du modèle de base repeintes avec l'autre minerai (~ un tiers à la moitié des pièces)
REPEINT = {
    'Soufre': {'fer': 'main', 'fer2': 'dark', 'rivet': 'light'},
    'Quartz': {'cadre': 'main', 'pierre2': 'dark'},
    'Argent': {'argent2': 'main', 'amethyste': 'light', 'amethyste2': 'light', 'gemme': 'gem'},
    'Obsidienne': {'obs3': 'main', 'veine': 'gem', 'gemme': 'gem'},
    'Givrite': {'argent': 'main', 'glace2': 'dark', 'gemme': 'gem'},
    'Rubis': {'grenat': 'main', 'grenat2': 'dark', 'bronze': 'light', 'gemme2': 'gem'},
    'Saphir': {'or': 'main', 'or2': 'dark', 'saphir2': 'dark', 'gemme2': 'gem'},
    'Lunarite': {'argent': 'main', 'lune2': 'dark', 'gemme': 'gem'},
    'Magmaite': {'basalte2': 'main', 'coeur': 'gem'},
    'Orichalque': {'or2': 'main', 'bronze': 'dark', 'gemme': 'gem'},
}

NOMS = {'Charbon': 'charbon', 'Soufre': 'soufre', 'Quartz': 'quartz', 'Bronze': 'bronze', 'Argent': 'argent',
        'Fer': 'fer', 'Obsidienne': 'obsidienne', 'Givrite': 'givrite', 'Gold': 'or', 'Emeraude': 'émeraude',
        'Rubis': 'rubis', 'Saphir': 'saphir', 'Mithril': 'mithril', 'Lunarite': 'lunarite', 'Magmaite': 'magmaïte',
        'Diamant': 'diamant', 'Orichalque': 'orichalque'}

# (A, B, modèle de base, repeint particulier) — A et B dans l'ordre de rareté (Forge.ORDRE_RARETE)
DUOS = [
    ('Charbon', 'Soufre', 'Soufre', None), ('Charbon', 'Quartz', 'Quartz', None), ('Soufre', 'Quartz', 'Quartz', None),
    ('Bronze', 'Argent', 'Argent', None), ('Argent', 'Fer', 'Argent', None),
    # bronze + fer : aucun des deux n'a de plastron dessiné → forme de l'argent, corps en fer, détails en bronze
    ('Bronze', 'Fer', 'Argent', {'argent': ('Fer', 'main'), 'argent3': ('Fer', 'light'), 'argent2': ('Bronze', 'main'),
                                 'amethyste': ('Bronze', 'light'), 'amethyste2': ('Bronze', 'light'), 'gemme': ('Bronze', 'gem')}),
    ('Obsidienne', 'Givrite', 'Givrite', None), ('Obsidienne', 'Gold', 'Obsidienne', None), ('Givrite', 'Gold', 'Givrite', None),
    ('Emeraude', 'Rubis', 'Rubis', None), ('Emeraude', 'Saphir', 'Saphir', None), ('Rubis', 'Saphir', 'Saphir', None),
    ('Mithril', 'Lunarite', 'Lunarite', None), ('Mithril', 'Magmaite', 'Magmaite', None), ('Lunarite', 'Magmaite', 'Magmaite', None),
    ('Diamant', 'Orichalque', 'Orichalque', None),
]
# casques déjà existants (modèle lisse) ou au nom imposé par la forge
CASQUES_EXISTANTS = {('Bronze', 'Fer')}
NOMS_IMPOSES = {('Casque', 'Lunarite', 'Magmaite'): ('CasqueMarees', 'Heaume des marées')}

TYPES = {'Casque': 'Casque', 'Plastron': 'Plastron', 'Jambieres': 'Jambières'}


def suffixe(m):
    return 'Or' if m == 'Gold' else m


def nom_affiche(t, a, b):
    na, nb = NOMS[a], NOMS[b]
    de = "d'" if na[0] in 'aeéiouy' else 'de '
    return f"{TYPES[t]} {de}{na} et {nb}"


def couleur(minerai, teinte):
    mat, main, dark, light, refl, gem = PAL[minerai]
    if teinte == 'gem':
        return ('Neon',) + gem + (0,)
    return (mat,) + {'main': main, 'dark': dark, 'light': light}[teinte] + (refl,)


def generer(t, a, b, base, special):
    if t == 'Casque' and (a, b) in CASQUES_EXISTANTS:
        return None
    src = os.path.join(D_LUA, f'{t}{base}.lua')
    texte = open(src, 'rb').read().decode('utf-8')
    id_base = f'{t}{base}'
    id_new, nom = NOMS_IMPOSES.get((t, a, b), (f'{t}{suffixe(a)}{suffixe(b)}', nom_affiche(t, a, b)))
    autre = b if base == a else a
    repeint = special or {k: (autre, v) for k, v in REPEINT[base].items()}

    def remplace_couleur(m):
        cle = m.group(1)
        if cle not in repeint:
            return m.group(0)
        mat, r, g, bl, refl = couleur(*repeint[cle])
        return f'["{cle}"] = {{"{mat}", {r}, {g}, {bl}, {refl}}}'

    # bloc COULEURS seulement (les PIECES ne portent que des clés)
    debut = texte.index('local COULEURS = {')
    fin = texte.index('\n}', debut)
    bloc = re.sub(r'\["([^"]+)"\] = (\{[^}]*\})', remplace_couleur, texte[debut:fin])
    texte = texte[:debut] + bloc + texte[fin:]

    nom_base = re.search(r'Nom = "([^"]+)"', texte).group(1)
    texte = texte.replace(f'modele.Name = "{id_base}"', f'modele.Name = "{id_new}"')
    texte = texte.replace(f'"NomAffiche", "{nom_base}"', f'"NomAffiche", "{nom}"')
    texte = texte.replace(f'Nom = "{nom_base}"', f'Nom = "{nom}"')
    lignes = texte.split('\n')
    corps = '\n'.join(l for l in lignes if not l.startswith('--') or not lignes.index(l) < 8)
    entete = (f'-- Généré par blender/armes/armures_melanges.py depuis {id_base}.lua. Ne pas modifier à la main.\n'
              f'-- {nom} : forme du {NOMS[base]}, couleurs repeintes au {NOMS[autre] if not special else "fer et au bronze"} '
              f'(mélange de 2 minerais de la même rareté, forge de Brom).\n'
              f'-- Format = "Code" : Parts Roblox construites en jeu, aucun asset importé, donc visible par tous.\n')
    sortie = os.path.join(D_LUA, f'{id_new}.lua')
    open(sortie, 'wb').write((entete + corps.lstrip('\r\n')).encode('utf-8'))
    return id_new


if __name__ == '__main__':
    faits = []
    for t in TYPES:
        for a, b, base, special in DUOS:
            r = generer(t, a, b, base, special)
            if r:
                faits.append(r)
    print(len(faits), 'modules :', ', '.join(faits))
