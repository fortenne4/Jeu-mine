# Génère src/partage/Langue/Anglais.lua depuis traductions_en.json (dictionnaire français -> anglais).
# Usage : python outils/traduction/construire.py  (depuis la racine du dépôt)
import json, os, re

ici = os.path.dirname(os.path.abspath(__file__))
d = json.load(open(os.path.join(ici, 'traductions_en.json'), encoding='utf-8'))

ECHAPPE = {'\\': '\\\\', '"': '\\"', '\n': '\\n', '\r': '\\r', '\t': '\\t'}


def lua(s):
    s = ''.join(ECHAPPE.get(c, c) for c in s)
    s = re.sub(r'[\x00-\x08\x0b\x0c\x0e-\x1f]', lambda m: '\\%03d' % ord(m.group(0)), s)
    return '"' + s + '"'


lignes = ['--!nocheck',
          '-- FICHIER GÉNÉRÉ par outils/traduction/construire.py : ne pas modifier à la main.',
          '-- Modifier outils/traduction/traductions_en.json puis relancer le script.',
          'return {']
n = 0
for k in sorted(d):
    v = d[k]
    lignes.append('\t[' + lua(k) + '] = ' + lua(v) + ',')
    n += 1
lignes.append('}')
sortie = os.path.join(ici, '..', '..', 'src', 'partage', 'Langue', 'Anglais.lua')
open(sortie, 'w', encoding='utf-8', newline='\n').write('\n'.join(lignes) + '\n')
print(n, 'traductions écrites dans src/partage/Langue/Anglais.lua')
