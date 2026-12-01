# Grottes coop : niveaux 9 et 10 (cahier des charges validé le 01/12/2026)

À lire avant de continuer ce chantier. **Rien n'est encore construit en jeu**, à part les modèles et animations des mobs
(`src/partage/MobsVoxels/`, pas encore utilisés). Supprimer ce fichier quand tout est livré et décrit dans le README.

## Ordre de travail

1. Niveau 9 complet : agencement, décor, danger, mécanique, boss, tests. L'ajouter au menu, puis commit + push.
2. Niveau 10 complet, de la même façon (s'il reste au moins 50 % de la limite de 5 h, sinon attendre la suivante).
3. Saphir, Mithril et leur équipement. Changer la répartition des minerais de **tous** les niveaux en même temps
   (aucun minerai ne doit disparaître des grottes entre-temps). D'ici là, les niveaux 9 et 10 utilisent leurs minerais
   définitifs, déjà présents dans le jeu, et les niveaux 1 à 8 ne changent pas.

Un niveau reste **hors du menu et refusé par le serveur** tant qu'il n'est pas fini et testé (Rojo envoie les fichiers en
direct dans la place commune). Attention : `Grottes.NIVEAUX` sert à la fois au menu, au serveur (`Grottes.niveau`) et aux
gemmes de l'arche ; ajouter une entrée suffit à ouvrir le niveau. Faire un commit + push après chaque grosse étape.

## Les deux mines

Maquettes validées : `previews/grottes/mine_soleil.jpg` et `mine_tempetes.jpg` (script `blender/grottes_mines.py`, qui utilise
`grottes_apercu.py`). `soleil.jpg` et `tempetes.jpg` (temple et château) sont la version **refusée** : « ce n'est plus vraiment
une mine ». Rester dans l'esprit des grottes existantes (roche naturelle, cadres en bois, rails, lanternes, stalactites,
cristaux) avec seulement un peu du thème. Les deux niveaux doivent différer par l'agencement **et** la mécanique.

| | Niveau 9 (−1 500 m) | Niveau 10 (−1 900 m) |
|---|---|---|
| Nom proposé (à confirmer) | La mine du Soleil enfoui (avant : Tombeau du Soleil) | La faille des Tempêtes (avant : Citadelle des Tempêtes) |
| Agencement | Puits à 3 gradins qui descend par des rampes jusqu'au tombeau ; poudrière et éboulement sur les côtés | Deux rives à des hauteurs différentes, viaduc de rails et passerelle ; choix du chemin |
| Galerie | Étroite, ensablée, mur du tombeau percé | Large, deux voies dont une électrifiée, abri en bois |
| Danger | Coulées de sable qui ralentissent et repoussent | Décharges annoncées sur les rails : changer de voie ou s'abriter |
| Mécanique | Porter des barils de poudre à l'éboulement, allumer la mèche, s'éloigner ; trésor derrière | Défendre une foreuse contre des vagues ; trésor dans la paroi de cristaux |
| Salle du boss | Fosse ronde, rebord et rampes | Long éperon au-dessus du vide, 4 plateformes pour s'abriter |
| Taille (par rapport aux autres) | +10 % | +15 % |
| Difficulté affichée | Légendaire | Apocalypse |
| Conseil pioche / épée / défense | 12 / 680 / 310 | 12 / 800 / 380 |
| Minerais en solo | 12 à 14 | 12 à 14 |

- Les mécaniques restent faisables en solo (moins de barils, vagues plus petites) ; mêmes multiplicateurs de groupe qu'aujourd'hui.
- Accès par les deux cercles actuels : deux lignes de plus dans le menu, pas de nouvelle arche.
- `GrotteGenerateur` n'a qu'un type de plan : ajouter un agencement « descente » et un agencement « deux rives ». Les grandes
  zones gardent leur forme, les galeries et petits détails varient.
- À vérifier : profondeur du puits et de la faille dans le bloc de roche, retour au bord après une chute (`DangersGrotte`),
  taille à 4 joueurs (grottes espacées de 700 studs), plafond des galeries (≥ 11), nombre de pièces et de lumières, téléphone.
- Prévoir aussi : ambiance (`AmbianceGrotte`), sons, écran de chargement (`ChargementGrotteThemes`), libellés de difficulté
  (`LIBELLES_NIVEAU` dans `InterfaceGrottes`), README.

## Mobs et boss (modèles et animations validés)

| Niveau | Mobs | Boss (attaques spéciales = noms des clips) |
|---|---|---|
| 9 | `MomieRoyale`, `ScarabeeSolaire`, `GardienChacal`, `EspritSolaire` | `PharaonSoleil` (`OndeSable`, `RayonsSolaires`) |
| 10 | `ChevalierFoudroye`, `SpectreOrage`, `GolemTonnerre`, `WyverneOrage` | `RoiTempetes` (`Tonnerre`, `PluieEclairs`) |

- Laisser `echelle` à 1 : la taille finale est dans les modèles (`ScaleTo` ne réduit pas les déplacements des animations).
- `preparation` : 0,6 s pour `GardienChacal` et `GolemTonnerre`, 0,8 s pour les boss. Spéciales (`BossProfondeurs`), `prepa` :
  1,2 s pour `OndeSable` et `Tonnerre`, 1,6 s pour `RayonsSolaires` et `PluieEclairs`.
- `vole = true` : `EspritSolaire`, `SpectreOrage`, `WyverneOrage` (22 studs d'envergure : vérifier les galeries).
- Mobs plus forts que ceux du niveau 8. PV finaux des boss en solo : environ 83 000 (niveau 9) et 120 000 (niveau 10), **après**
  `MULT_PV_MOBS` (×1,6). Les dégâts montent peu : vérifier les PV des joueurs (`Vie.server.lua`) avant de les fixer.
- Butin de boss, par joueur présent (proposé avant la nouvelle répartition, **à confirmer**) : niveau 9, 1 diamant, 1 orichalque
  et 4 000 pièces ; niveau 10, 6 000 pièces, 1 néantite et 1 fulgurite. La fulgurite est abandonnée : son remplaçant est à choisir.
- Pas encore testé : vrai combat, plusieurs mobs à la fois, fluidité sur PC et téléphone.

## Minerais

| Niveau | Minerais (validés pour 6 à 10) |
|---|---|
| 1 | Charbon, Cuivre (rare) |
| 2 | Cuivre, Fer |
| 3 | Fer, Or (rare) |
| 4 | Fer, Or |
| 5 | Argent, Or |
| 6 | Givrite, Argent, Obsidienne |
| 7 | Émeraude, Rubis |
| 8 | **Saphir, Mithril** |
| 9 | Lunarite, Magmaïte |
| 10 | Diamant, Orichalque, Néantite (rare, environ 8 %) |

Les niveaux 1 à 5 viennent de la proposition de départ, gardée sauf avis contraire. Les identifiants du code sont `Bronze` pour le
cuivre et `Gold` pour l'or. Les trésors, événements et butins de boss peuvent donner d'autres minerais (bonus, hors de cette règle).

| | Saphir | Mithril |
|---|---|---|
| Aspect | Roche bleu nuit, grands cristaux bleu vif, scintillements | Métal argenté bleuté, veines lumineuses, éclats flottants |
| Rareté / prix | Épique / 80 (fourchette Épique élargie à 50-80) | Légendaire / 100 |
| Poids au niveau 8 | 55 | 45 |
| PV à miner | 190 | 210 |
| Épée / casque (base) | 124 / 75, comme le rubis | 169 / 102, comme la lunarite |
| Force à la forge | 14,5 | 15,5 |

- Seulement au niveau 8, pas dans la mine privée. Épée, casque, plastron et jambières avec leurs propres modèles.
- L'échelle des épées et des casques n'a plus de place entre deux bases (assert dans `Forge.lua`) : reprendre des bases existantes.
- PV à miner aux niveaux 9 et 10 : lunarite 230, magmaïte 250, diamant 290, orichalque 310, néantite 350.
- Ne pas casser les sauvegardes. Vérifier les quêtes, les prix, le sac, la forge, les icônes et les noms.
