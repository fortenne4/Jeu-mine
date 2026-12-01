# Grottes coop : niveaux 9 et 10

**État au 01/12/2026 : les deux niveaux sont construits et décrits dans le README** (décor, dangers, mécaniques, mobs, boss,
menu, écrans de chargement). Testés en solo dans Studio, plus la génération de plans aléatoires à 1 et 4 joueurs.
Supprimer ce fichier quand les minerais seront faits.

## Reste à faire

1. **Minerais** : les niveaux 9 et 10 n'en ont **aucun** (`minerais = {}`), les niveaux 1 à 8 ne changent pas. Une **nouvelle
   répartition sera donnée** : ne pas appliquer le tableau « Minerais » plus bas, ni créer le Saphir et le Mithril, avant.
2. Butins : pièces seulement pour l'instant (boss 4000 / 6000, trésors 1500 / 2200). À revoir avec les minerais.
3. Noms des mines proposés, faciles à changer (`Grottes.lua`, `ChargementGrotteThemes.lua`).
4. À tester à plusieurs : vrai combat à 4 (équilibrage, vagues de la foreuse), téléphone et fluidité.

Le reste de ce fichier est le cahier des charges d'origine, gardé pour l'historique.

## Les deux mines

**Décision finale sur le plan (remplace l'agencement des maquettes) : il est aléatoire, jamais prédéfini.** Les deux niveaux
utilisent le générateur actuel (`GrotteGenerateur`), comme les autres grottes : salles, galeries et hauteurs changent à chaque
expédition. **Ne pas construire** le puits à gradins, la faille à deux rives, le viaduc imposé, la fosse ni l'éperon du boss, ni
les plans dessinés en bas des planches. On garde les **mécaniques**, les dangers et l'ambiance de mine.

Maquettes (**pour l'ambiance, le décor et les mécaniques seulement, pas pour le plan**) : `previews/grottes/mine_soleil.jpg` et `mine_tempetes.jpg` (script `blender/grottes_mines.py`, qui utilise
`grottes_apercu.py`). `soleil.jpg` et `tempetes.jpg` (temple et château) sont la version **refusée** : « ce n'est plus vraiment
une mine ». Rester dans l'esprit des grottes existantes (roche naturelle, cadres en bois, rails, lanternes, stalactites,
cristaux) avec seulement un peu du thème. Les deux niveaux diffèrent par leur mécanique, leur danger et leur décor.

| | Niveau 9 (−1 500 m) | Niveau 10 (−1 900 m) |
|---|---|---|
| Nom proposé (à confirmer) | La mine du Soleil enfoui (avant : Tombeau du Soleil) | La faille des Tempêtes (avant : Citadelle des Tempêtes) |
| Plan | Aléatoire (générateur actuel) | Aléatoire (générateur actuel) |
| Décor des galeries | Sable, cadres en bois, rails, ruines du tombeau prises dans la roche | Câbles de cuivre, cristaux chargés, rails (certains électrifiés), abris en bois |
| Danger | Coulées de sable qui ralentissent et repoussent | Décharges annoncées sur les rails : changer de voie ou s'abriter |
| Mécanique | Porter des barils de poudre à l'éboulement, allumer la mèche, s'éloigner ; trésor derrière | Défendre une foreuse contre des vagues ; trésor dans la paroi de cristaux |
| Salle du boss | Celle du générateur, décorée : disque solaire fendu, étais | Celle du générateur, décorée : géode, cristaux chargés |
| Taille (par rapport aux autres) | +10 % | +15 % |
| Difficulté affichée | Légendaire | Apocalypse |
| Conseil pioche / épée / défense | 12 / 680 / 310 | 12 / 800 / 380 |
| Minerais en solo | 12 à 14 | 12 à 14 |

- Les mécaniques restent faisables en solo (moins de barils, vagues plus petites) ; mêmes multiplicateurs de groupe qu'aujourd'hui.
- Accès par les deux cercles actuels : deux lignes de plus dans le menu, pas de nouvelle arche.
- Les mécaniques s'adaptent au plan tiré : choisir par le code des salles qui conviennent (assez grandes, accessibles, hors arrivée,
  boss et gisements), comme les thèmes actuels. Niveau 9 : poudrière et éboulement dans deux endroits différents, avec un chemin
  praticable entre les deux. Niveau 10 : foreuse contre une paroi, avec de la place autour pour les vagues ; rails électrifiés
  posés le long de galeries tirées au hasard, avec toujours un moyen de s'abriter.
- Les deux mécaniques doivent exister à chaque partie : tester plusieurs graines, à 1 et à 4 joueurs. Le trésor reste inaccessible
  avant la réussite, et la mécanique ne bloque jamais le chemin vers le boss.
- À vérifier : taille à 4 joueurs (grottes espacées de 700 studs), plafond des galeries (≥ 11), nombre de pièces et de lumières, téléphone.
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
- Pas encore testé : combat à plusieurs joueurs, fluidité sur PC et téléphone.

## Minerais (ancienne répartition, EN ATTENTE : ne pas appliquer)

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
