# Jeu de mine (Roblox)

Le code vit dans `src/` et Rojo le synchronise avec Roblox Studio.

| Dossier | Dans Studio | Contenu |
|---|---|---|
| `src/server` | ServerScriptService › Jeu | Construction du monde au lancement, pioche de braise, minerais |
| `src/client` | StarterPlayerScripts › Jeu | Effets de la pioche et des minerais, animations du décor |
| `src/monde` | ServerStorage › Monde | Générateur de carte : terrain, village, mine, ambiance |

## ⚠️ Points à améliorer (problèmes connus)

À lire après chaque « pull » : l'agent IA doit signaler ces points au collaborateur. Retirer un point une fois corrigé et vérifié en jeu.

- **Visée du minage dans la mine privée (08/12) : à améliorer, il reste des problèmes.** Quand on creuse vers le bas
  (surtout pendant la chute dans son propre trou), le bloc cassé ne correspondait pas toujours au curseur : la pioche
  cassait d'abord devant le joueur avant de recasser en bas, et creuser uniquement vers le bas était presque impossible.
  Correctif partiel du 08/12 : le repli « devant soi puis sous les pieds » est supprimé (`GeometrieMine.boites`) ; sans
  roche visée à portée, le coup part dans le vide. Correctif du 10/12 : le rayon du viseur (`FrappeLocale.pointVise`)
  traverse les éclats, effets et joueurs (avant, un éclat du coup précédent posé au sol arrêtait le coup : 5-6 coups
  sans creuser) ; le rayon serveur va 2 studs plus loin que le point (décalage client/serveur) ; une case touchée
  sous les pieds compte toujours comme le sol, même par sa face de côté, et creuse le carré 2 × 2 sous le joueur
  (`GeometrieMine.boites`, avant : trou « devant » de 2 × 3). Pas encore validé en jeu. À revoir : visée pendant la chute (portée
  `VISEE_PORTEE` dans `PiocheBraise.server.lua`, rayon tête → curseur), décalage entre la position du joueur côté client
  et côté serveur, cadre de `ViseurPioche`, et forme du trou 2 × 2 (`dessous`) quand la case visée est à côté du joueur.
- **Réglages de test du tuto en Studio** (`src/server/ParcoursTuto.lua`, aucun effet dans le vrai jeu) : en ce moment
  `TEST_STUDIO = false` et `SANS_TUTO_STUDIO = false`. `TEST_STUDIO = true` : le tuto recommence du début à chaque Play ;
  `SANS_TUTO_STUDIO = true` (avec `TEST_STUDIO = false`) : le reste du jeu sans tuto.
- **Cabinet de Balthazar (runes, 15/12) : la lumière arrive encore avec un petit retard.** Quand on entre dans le
  cabinet, la scène s'affiche d'abord peu éclairée, puis les lampes s'allument. Cause : en `Technology = ShadowMap`,
  Roblox calcule les lampes (PointLight) autour de la caméra, petit à petit. Déjà essayé : écran noir plus long (refusé :
  pas d'écran de chargement plus long), lampes coupées et ambiance unie seule (trop plat), cabinet construit juste
  au-dessus du joueur (`placeCabinet` dans `CinematiqueRunes.lua`) : délai plus court mais toujours visible.
  Pistes : construire le cabinet en avance (quand le joueur approche de Balthazar), ou une lumière « peinte » sans lampe.
- **Cabinet de Balthazar : on voit les oiseaux passer à travers l'écran.** Depuis le 15/12, le cabinet est construit
  dans le ciel au-dessus du joueur (voir le point du dessus), et les oiseaux du décor le traversent. À corriger : cacher
  les oiseaux pendant la scène, ou les tenir loin de cette zone.

## 📋 À faire (liste pour les collaborateurs)

À lire après chaque « pull » : l'agent IA présente cette liste au collaborateur pour qu'il choisisse sur quoi travailler.
Retirer une ligne une fois faite et vérifiée en jeu.

- **Refonte de la boutique** : chaque objet (vente boostée, etc.) avec sa propre image 2D. De préférence générée en
  images avec ChatGPT (avec ou sans abonnement), puis importée dans Roblox. Garder le style des fenêtres de Balthazar
  (cadre doré, ruban, polices LuckiestGuy / FredokaOne).
- **Acheter des pièces d'or dans la boutique** : trois packs, « un peu », « moyennement » et « beaucoup » (achats Robux,
  validés côté serveur et sauvegardés par `Donnees.lua`).
- **Relecture générale** : chercher les corrections à faire (bugs, textes non traduits, fenêtres qui débordent sur
  téléphone) et les proposer au collaborateur avant de les faire.

## Installer les outils (une seule fois)

1. Installer [Rokit 1.2.0 pour Windows](https://github.com/rojo-rbx/rokit/releases/tag/v1.2.0) puis ouvrir un nouveau terminal.
2. Dans le dossier qui contient ce README, lancer `rokit install`. Les versions de Rojo, Wally, StyLua, Selene et luau-lsp sont fixées dans `rokit.toml`.
3. Installer le plugin Rojo dans Studio avec `rojo plugin install`, ou via le [Creator Store](https://create.roblox.com/store/asset/13916111004/Rojo) depuis Studio. Redémarrer Studio si le plugin n'apparaît pas.

## Travailler

1. Récupérer les dernières sources avec Git avant toute connexion à la place partagée. Dans le dossier du dépôt, lancer `rojo serve` et laisser ce terminal ouvert.
2. Ouvrir l'expérience Team Create dans Studio. Sous **Plugins › Rojo**, connecter le plugin à `localhost:34872`. Vérifier la liste des changements avant de confirmer la synchronisation.
3. Lancer **Play** pour vérifier en jeu. Les modifications dans `src/` viennent du dépôt. Le décor et les MeshParts importées restent dans la place Team Create.

Activer **Allow HTTP Requests** dans **Fichier › Paramètres de l'expérience › Sécurité** uniquement si une fonctionnalité du jeu doit appeler un service externe via `HttpService`. La connexion locale du plugin Rojo utilise son propre accès à `localhost`.

### Vérifier le code depuis le dépôt

| Besoin | Commande |
|---|---|
| Construire une place de test à partir des sources | `rojo build -o test.rbxl` |
| Vérifier le format d'un script modifié | `stylua --check chemin/du/script.lua` |
| Vérifier le code avec les API Roblox | `selene src` |
| Générer le plan des instances pour luau-lsp | `rojo sourcemap default.project.json -o sourcemap.json` |

Le build de test contient le contenu géré par Rojo. Pour vérifier les modèles importés et le décor de référence, utiliser la place Team Create. Le dépôt n'a actuellement aucun paquet Wally à installer. Lors de l'ajout de la première dépendance, déclarer le paquet dans `wally.toml`, lancer `wally install` et déclarer dans Rojo seulement les dossiers de paquets utilisés par le jeu.

Pour l'analyse Luau, l'[extension officielle de luau-lsp](https://github.com/JohnnyMorganz/luau-lsp#installation) charge les types Roblox et peut utiliser ce `sourcemap.json`. Avec le CLI, utiliser `luau-lsp analyze --platform=roblox --definitions:@roblox=.luau-lsp/globalTypes.d.luau --sourcemap=sourcemap.json src` après avoir téléchargé les [définitions Roblox de la version 1.70.1](https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.70.1/scripts/globalTypes.d.luau) dans `.luau-lsp/`.

### Tenue de départ du Mineur du Pic Doré

`src/server/ApparitionMineur.server.lua` crée le personnage R15 standard à la
connexion et à chaque réapparition, après la préparation de la carte.
`src/monde/TenueMineur.lua` assemble la salopette ardoise, le casque à lampe
ambrée, les gants, les bottes et la petite pioche décorative à la hanche gauche.
Le modèle Blender de `SkinModel3D/FBX/Mineur_Complet.fbx` s’installe dans
`ServerStorage` sous le nom `MineurDuPicDore3D`. Au spawn, `TenueMineur3D`
calibre ses 27 MeshParts importées, puis les soude aux segments R15.
Si ce modèle est absent ou incomplet, la tenue assemblée en jeu sert de repli.
Le casque de mineur est soudé à la tête. La tenue le masque quand un casque
d’armure est équipé et le restaure au retrait. Avec la tenue 3D, chaque armure
portée remplace la zone du skin qu’elle couvre : tête, visage et casque pour le
casque ; torse, haut des manches et épaules pour le plastron ; bassin, jambes,
ceinture et pioche de hanche pour les jambières. Les segments R15 standard
réapparaissent dessous, aux couleurs de la tenue, pour que l’armure ne soit
jamais traversée par le skin. Quand l’armure a sa propre pièce `Dessous`
(plastrons et jambières des minerais), le segment qu’elle couvre reste caché. Les avant-bras, gants et bottes restent visibles. La pioche jouable conserve ses visuels au
dos et en main. La planche de référence est dans `SkinPlans/`.

### Écran de chargement à la connexion

`src/premier/ChargementJeu.client.lua` (ReplicatedFirst › ChargementJeu) s'affiche dès la connexion, avant le reste du jeu,
et remplace l'écran Roblox par défaut. Sa durée suit le vrai chargement : il reste tant que ces étapes ne sont pas finies
(chacune a un délai maximal) : jeu téléchargé (`game.Loaded`), carte construite (attribut workspace `MondeConstruit`),
personnage apparu avec le sol chargé sous ses pieds, sauvegarde chargée (attribut joueur `DonneesChargees`), puis
textures et sons en attente (`ContentProvider.RequestQueueSize`). Minimum 3 s, maximum 60 s (`DUREE_MIN`, `DUREE_MAX`).
Pendant le chargement, le chat et la liste des joueurs sont masqués et les contrôles coupés ; l'écran s'efface en fondu.

Décor épuré (refait le 18/12, maquette validée par Owen) : **écran noir**. Le wagon d'Owen
(`Wagon.blend`) traverse l'écran de gauche à droite **une seule fois, au rythme du chargement** (roues qui tournent,
léger cahot qui suit l'allure). Chaque étape a son repère sur le trajet (`REPERES` : jeu, carte, personnage, tenue,
sauvegarde, textures) : pendant une étape le wagon ralentit en approchant de son repère sans jamais s'arrêter ; une
étape finie, il roule jusqu'au repère. Chargement fini : le wagon sort de l'écran, le titre complet reste un instant,
puis le fondu. Joueur rapide : traversée d'environ 4 s ; joueur lent : le wagon prend tout le temps du chargement.
Un mât est fixé à l'arrière du wagon ; une petite lanterne y pend et se balance comme le balancier d'une horloge
(±10°, 1,9 s). Sa lumière est forte près d'elle et s'éteint doucement : grand halo orange derrière le wagon, lueur
douce par-dessus, éclat sur la vitre, flaque au sol, flamme qui vacille. Le wagon est éclairé par la vraie lumière de
la lanterne dans le rendu Blender ; les roues tournent sous un reflet fixe. Tout suit la hauteur de l'écran (maquette
en 1280×720). Seul autre texte possible : « Récupération de ta sauvegarde… » si la sauvegarde est encore occupée sur un
autre serveur.

**Titre « KING OF THE MINE »** (18/12) : grandes capitales style « Or royal » (police LuckiestGuy, dégradé or clair → or → bronze, contour brun foncé), à hauteur de
la caisse, derrière le wagon. Chaque lettre se dévoile quand la lanterne passe dessus (bord doux) puis reste affichée :
à la fin de la traversée, le titre est complet ; le wagon ne revient pas, le titre reste seul. Les lettres proches de la lanterne s'éclairent d'une lumière chaude
qui vacille avec la flamme, les autres restent dans la pénombre. Réglages en haut du script (`TITRE`, `TITRE_TAILLE`,
`OR_HAUT`, `CONTOUR`, `PORTEE_LUMIERE`…) ; sur un écran étroit, le titre rapetisse pour tenir dans 90 % de la largeur.
Même titre en français et en anglais. Le titre est toujours complet avant le fondu, même pour un joueur rapide.

Tout vient d'**une seule image** importée sous LaFamé, `assets/chargement/chargement_wagon.png` (id dans `IMAGE_WAGON`
en haut du script ; vide = écran noir sans wagon, le chargement marche pareil). Pour la refaire :
`blender/chargement/wagon_lanterne.py` (part de `blender/chargement/Wagon.blend`, ajoute mât et lanterne, rend la caisse,
les roues et la lanterne dans `blender/chargement/out/`), puis `python assets/chargement/atlas.py` (assemble l'image et
écrit les zones dans `atlas.json`, à recopier dans la table `ATLAS` du script), puis réimporter et remplacer l'id.

En Studio l'écran dure ~10 s, car le serveur retente 4 fois la sauvegarde (DataStore non accessible en Studio).

### Départ du wagonnet

Le village comprend des chemins pavés, un décor fleuri autour de la fontaine et des accessoires miniers. Le style et la palette sont décrits dans `DIRECTION_ARTISTIQUE.md`.

Le quai des profondeurs reprend les proportions et le décor de la gare du village (quai de 16,5 × 38 studs, six poteaux, toit à 11,7 studs du sol ; constantes `QUAI_*` et `decorerQuai` dans `src/monde/Mine.lua`). Le rail s'arrête au bout du quai (`D.QUAI_BAS`) : si on le déplace, ajuster aussi `s0` / `s1` du plan `ArriveeGare` dans `CinematiqueWagon.client.lua`, ainsi que le creusement du passage dans `Terrain.lua`. Décor : deux bancs à jardinières (**E** pour s'asseoir), wagonnets fleuris, caisses à lanterne, balustrades avec jardinières, bordure de pierre côté voie, paniers suspendus, fleurs grimpantes sur les poteaux, tonneau et caisse. Les deux bacs décoratifs de charbon et d'or (`MobilierQuaiProfondeurs.server.lua`) sont côté tunnel. Garder libres le milieu du quai (point d'arrivée) et le bord de la voie ; la caméra du départ filme depuis l'autre côté de la voie. La surface en bois du quai est séparée du terrain pour éviter le scintillement.
Les **anciens rails** (`src/monde/CheminRails.lua`, dossier `Mine › CheminRails`) relient le quai aux six tunnels privés et aux grottes coop : plaque tournante décorative au centre (elle ne tourne pas), voie en arc devant les cercles avec quais numérotés I à VI, voie de garage (petit train, grue, charbon, cristaux), portiques « TUNNELS PRIVÉS » (bleu) et « GROTTES COOP » (violet), guirlandes, banc et lanternes fleuries. La voie de sortie rejoint le bord du quai (`DEPART`, `H_QUAI`), la voie en arc continue 8 studs après le tunnel I (`PROLONGE_OUEST`) et la voie de garage finit par un butoir en (-46,8 ; -423,7). Les planches sont solides et suivent le terrain ; les rails ne gênent pas la marche. Les cercles et la dalle des grottes restent libres. Environ 1 700 pièces, peu de vraies lumières. Après une modification, augmenter `VERSION` pour refaire le chemin sur une carte figée. Au retour d'une mine privée, le joueur arrive 3 studs plus haut qu'avant, au-dessus des planches (`arriveeCaverne` dans `CerclesTunnels.server.lua`). Maquettes Blender des idées de chemin : `blender/chemins_caverne.py` (images dans `previews/chemins/`, rien n'est exporté vers le jeu).

Les wagons chargés de charbon, bronze, fer ou or exposent les mêmes modèles de minerais que la mine ; les wagons de transport restent libres.

À la gare, appuie sur **E** près du wagonnet vide : le joueur l'enjambe en saut d'obstacle (main posée sur le rebord, jambes groupées par-dessus) et s'assied. Le départ est automatique. Une cinématique en plans de film (bandes noires, interface masquée, contrôles bloqués) montre le wagon quitter la gare vers le tunnel, puis plonger dans la descente, avant un fondu au noir. Le joueur réapparaît debout sur le quai souterrain, face à la caverne. Pour remonter, monte de la même façon dans le wagon du quai souterrain : une cinématique montre la montée et l'arrivée à la gare, où le joueur réapparaît à côté du wagon. Les deux wagons restent à leur place pour les autres joueurs. **Depuis le 08/12, la cinématique ne se joue que pendant le tuto** (attribut `TutoEtape` sur une étape en cours) : une fois le tuto fini (ou pour un joueur qui ne le suit pas), appuyer sur **E** près du wagon (sans enjambement ni siège) lance un fondu au noir, téléporte sur le quai souterrain (ou à la gare dans l'autre sens) puis l'écran se rallume (`Wagonnets.server.lua` → BindableFunction `ServerStorage.VoyageWagonDirect` de `DepartWagon.server.lua`, action `direct` côté client).

Le serveur valide le départ (joueur assis dans le wagon, délai anti-spam), attend l'accusé du client puis téléporte le joueur ; le client ne joue que la cinématique, avec des clones locaux du wagon et du passager (`src/client/CinematiqueWagon.client.lua`). Les plans sont décrits dans la table `PLANS` (sens `aller` et `retour`) : on en ajoute un en ajoutant une entrée (durée, FOV, portion de voie, caméra). Si une cinématique s'allonge, augmenter `FIN_BLOCAGE` dans `src/server/DepartWagon.server.lua`.

L'accès à la grande mine à pied est bloqué par des murs invisibles et une vérification serveur (`ProtectionMine.server.lua`). Le trajet validé en wagon autorise l'accès à la caverne, y compris après un retour des tunnels privés. Pour afficher les barrières pendant les essais, passer `DEBUG_SHOW_WALLS` à `true` en tête du script.

> Si tu avais collé à la main les scripts de la pioche et des minerais dans ServerScriptService ou
> StarterPlayerScripts, supprime ces anciennes copies. Rojo installe les siennes dans les dossiers « Jeu »
> (sinon tu aurais deux pioches et des minerais en double).

## Figer la carte pour la retoucher à la main

En mode édition (pas en Play), dans la barre de commande de Studio :

```lua
require(game.ServerStorage.Monde).construire()
```

Ensuite, sauvegarde la place. Tant que le dossier `Workspace › Carte` existe, le jeu ne reconstruit rien.
Pour régénérer la carte après une modification du code, supprime `Carte` et relance la commande.

## Modèles 3D (Blender)

Les PNJ, le lierre des maisons et les rochers/falaises des montagnes sont modélisés dans Blender
par des scripts Python (`blender/`). Ils sont exportés en FBX dans `assets/` :

| Fichier | Contenu |
|---|---|
| `assets/Nains.fbx` | Les 4 nains Gaspard, Liesel, Brom, Margot, articulés et animés (`blender/nains.py`, remplace `PNJ.fbx`) — voir « Nains du village » plus bas |
| `assets/PNJ.fbx` | Ancienne version humaine des PNJ (ignorée si `Nains` est importé) |
| `assets/Lierre.fbx` | 3 plaques de lierre grimpant + 1 retombant |
| `assets/Rochers.fbx` | 5 rochers, 3 falaises stratifiées, 1 aiguille (dessus enneigé ou moussu) |
| `assets/Arbres.fbx` | 3 pins sylvestres (`Pin1..3`) et 2 saules pleureurs (`Saule1..2`), d'après `previews/arbres/reference_*.png` (`blender/arbres.py`). Les pins remplacent les sapins en blocs de la vallée ; les saules poussent au bord de la rivière. Sans import : arbres en blocs |
| `assets/Sapins.fbx` | 3 sapins / épicéas (`Sapin1..3`, `blender/sapins.py`, mêmes outils que `arbres.py`) : uniquement branches, rameaux qui retombent en peigne et aiguilles fines en arête de poisson (aucun volume en boule), vert sombre bleuté, ~47 000 triangles. Environ un arbre sur quatre dans les forêts et les bosquets, plus nombreux en altitude. Sans import : des pins à la place |
| `assets/ArbresLOD.fbx` | Versions légères des pins, saules et sapins (`blender/arbres_lod.py`, mêmes tirages au hasard que `arbres.py` / `sapins.py` donc même silhouette) : une aiguille sur deux, plus large, branches fines retirées, tubes et troncs moins découpés. Pin ≈ 25 000 triangles (−61 %), sapin ≈ 16 000 (−66 %), saule ≈ 37 000. À importer dans `ReplicatedStorage › ArbresLOD` (56 MeshParts, mêmes noms que les pièces détaillées). Utilisé par `ArbresLointains.client.lua`. Sans import : arbres détaillés partout (comme avant) |
| `assets/ArbresLOD2.fbx` | Niveau « très loin » des mêmes arbres (`LOD_NIVEAU=2` avec `blender/arbres_lod.py`) : une aiguille sur quatre, 2,6 fois plus large, seules les grosses branches, tronc très simplifié. Pin ≈ 12 700 triangles, sapin ≈ 7 000, saule ≈ 24 000 (boules fines gardées : sinon des facettes sombres sur le dessus). À importer dans `ReplicatedStorage › ArbresLOD2`. Sans import : le niveau 1 reste utilisé au loin |
| `assets/Inscription.fbx` | Ancienne inscription en pierre (`blender/inscription.py`), plus utilisée : l'enseigne « LA GRANDE MINE » est maintenant construite en code (voir Mine plus bas) |
| `assets/Auberge.fbx` | Auberge à colombages (`blender/auberge.py`) : **style de toutes les maisons du village** |
| `assets/StatueRoi.fbx` | Statue « Au roi des mineurs » sculptée (`blender/statue_roi.py`) : nain couronné en bronze patiné et or, pioche, tas de pièces d'or autour de lui et du socle. 7 pièces `RoiNain_Corps / Patine / Or / Gemmes / Lampe / Pieces / PiecesSocle`, ~47 000 triangles. Importée (créateur LaFamé) dans `ServerStorage › Modeles3D › StatueRoi`. `StatueMineur.server.lua` la pose sur le socle en pierre (avec une plateforme plus large dessous), ajoute une collision invisible et ses couleurs ; sans import : l'ancien nain en blocs. Monter `VERSION_STATUE` reconstruit la statue. Aperçus `previews/statue_roi_*.png` |
| `assets/StatueRoiV2.fbx` | Statue v2 (18/12) : même nain, mais **modelé** (`blender/statue_roi_v2.py` : formes fondues comme une vraie sculpture, visage, mains, barbe en mèches) puis **allégé pour le jeu** (`blender/statue_roi_v2_jeu.py` : faces cachées retirées, morceaux < 14 000 triangles). 12 pièces `RoiNain_Corps / Tete_Corps / Mains_Corps / Patine / Barbe_Patine / Or / Gemmes / Lampe / Pieces / PiecesSocle / Cristaux / CoeurCristal`, ~79 000 triangles. Même boîte que la v1 : elle remplace les pièces `RoiNain_…` de `Modeles3D` sans autre changement. Les **grappes de cristaux** (verre + cœur néon) remplacent les cristaux en blocs du socle ; le jeu ajoute à chaque coin une lueur et quelques étincelles. Aperçus `previews/statue_roi_v2_*.png` |

### Style des maisons : l'auberge

`blender/auberge.py` reproduit l'image `previews/auberge/reference.png` : rez-de-chaussée en pierre (porte en arc,
fenêtres à volets, jardinières), petit pignon à colombages à gauche, grand pignon à droite, toit central avec lucarne
et cheminée, lierre, tonneaux, auvent. Aperçus : `previews/auberge/Auberge_face|cote|dos|planche.png`, et
`Auberge_comparaison.png` (référence à gauche, planche à droite).

Une fois `Auberge.fbx` importé dans `ServerStorage › Modeles3D` (même méthode que ci-dessous), **toutes les maisons**
(`B.maison` dans `src/monde/Batiments.lua` : maisons, boutiques, taverne, entrepôts, moulin) utilisent ce modèle,
mis à l'échelle de leur largeur. Le plâtre, les tuiles et les volets gardent une nuance de la couleur de chaque maison.
Sans import, les maisons sont construites en blocs Roblox dans le même style (`maisonBlocs` dans `Batiments.lua`),
sans rien à faire dans Studio. Quatre modèles (`modele = 1..4` dans l'appel à `B.maison`) :

| Modèle | Silhouette | Utilisé pour |
|---|---|---|
| 1 | L'auberge : petit pignon à gauche, toit central avec lucarne, grand pignon en avancée à droite, auvent | Taverne, maisons |
| 2 | Grand pignon central en avancée, toits latéraux avec lucarnes, pignons d'extrémité | Comptoir des minerais, maisons |
| 3 | Étage entier à colombages en encorbellement, rangée de fenêtres, lucarnes | Pioches & outils, maisons |
| 4 | Pignon sur rue et appentis à bois | Entrepôts, moulin, maisons |

Chemins : un réseau de chemins du même style que l'anneau de la fontaine (terre, pavés, dalles, bordures) relie les
maisons entre elles, les boutiques, la forge, la taverne, les entrepôts et le moulin. Chaque bâtiment se raccorde au plus
court à un voisin ou au réseau existant (avenue, allée du pont, anneau de la fontaine), plus quelques liaisons entre voisins
proches ; aucun chemin ne traverse une maison, une échoppe, la fontaine ou la rivière. L'allée du sud continue après le pont
pour l'autre rive. Le point d'arrivée est l'attribut `Accueil` du bâtiment (posé dans `Village.lua`) ; le tracé et les
lampadaires qui bordent les chemins sont faits par `Village.preparerSentiers`.

`prestige = true` (maisons des PNJ) : porche couvert avec lanternes, bannières à la couleur de la boutique (`couleur`),
potence avec panneau, jardinières à toutes les fenêtres, rez-de-chaussée plus haut. La forge (`B.forge`) garde son atelier
ouvert mais prend le même style : pierre et colombages, toit de tuiles à deux pans, pignon de façade avec l'enseigne.

Régénérer (après avoir modifié un script) :

```
"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python blender/pnj.py
```

(idem avec `lierre.py`, `rochers.py`, `auberge.py` et `arbres.py`). Des aperçus sont rendus dans `blender/apercus/`.

### Pioches fantasy (voxels à studs, style LihFolk)

`blender/pioches/pioches_brick.py` construit 6 pioches : Demon, Volcan, Givre, Celeste, Neant, Legende.
Chaque pioche = manche et tête séparés, une pièce par matériau (`PiocheDemon_Tete_FerNoir`, `PiocheDemon_Manche_Cuir`...),
~9 studs de haut, < 20 000 triangles par pièce. Sorties dans `blender/pioches/out_<ID>/` (`.glb`, `.fbx`, `.blend`, rendus).

```
"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --factory-startup --python blender/pioches/pioches_brick.py -- Demon render
py blender/pioches/presente.py
```

Planches de présentation (face, 3/4, gros plan) : `blender/apercus/pioches/`.

### Importer dans Studio (une fois, puis à chaque régénération)

1. Dans ServerStorage, créer un **Folder** nommé `Modeles3D`.
2. **Accueil › Importer 3D** (ou Fichier › Importer 3D), choisir les 3 fichiers de `assets/`.
3. Dans la fenêtre d'import : décocher **Import as single mesh** (« Importer comme maillage unique »).
   Laisser les autres réglages par défaut, puis **Importer**.
4. Glisser les 3 modèles importés (dans Workspace) **dans `ServerStorage › Modeles3D`**.
5. Supprimer `Workspace › Carte`, relancer `require(game.ServerStorage.Monde).construire()`, sauvegarder.

Sans le dossier `Modeles3D`, le jeu garde les anciennes versions en blocs : rien ne casse.
Les noms des pièces (`Gaspard_Tete_Peau`, `Lierre2_Feuilles`...) servent au jeu : ne pas les renommer.

### Nains du village (modèles et animations)

Les 4 PNJ sont inspirés d'une planche de nains ventrus : Gaspard ← Gromm (barbe grise tressée, manteau de fourrure,
hache runique), Liesel ← Brunhilde (tresses rousses, petite barbe, bandeau), Brom ← Zog (torse nu, bretelles,
casque à lampe), Margot ← Brolg (chope, casque à cornes, cape de fourrure). Ils font ~87 % de la taille d'un joueur
et sont posés sur le vrai sol (terrain, plancher) au lancement. Les pièces `…_Lueur` et `…_Lampe` sont en Neon.

Ils sont **articulés** : chaque bras est découpé en `BrasD`/`AvBrasD`/`MainD` (et `G`), plus `Buste` et `Tete`.
Les repères invisibles `Nom_Groupe_Pivot` marquent les articulations (hanches, cou, épaule, coude, poignet).
Le modèle actuel est importé dans `ServerStorage › Nains`.

| Fichier | Rôle |
|---|---|
| `blender/nains.py` | Modèles + poses clés (`POSES`). Les poses qui touchent un point précis (chope aux lèvres, livre sous les yeux, marteau sur l'épée) sont calculées en évitant que les bras traversent le corps. L'enclume de Brom est placée sous son marteau au moment de la frappe. |
| `src/partage/PosesNains.lua` | Poses exportées par `nains.py` (**généré, ne pas modifier à la main**). |
| `src/client/AnimationsNains.client.lua` | Joue les animations chez chaque joueur : respiration, regard vers le joueur proche, et l'action de chaque nain à intervalle irrégulier (Brom forge avec étincelles, Margot boit, Gaspard lit son registre, Liesel examine sa pioche). Durées et rythmes en tête du fichier. 22/12 : un nain n'est suivi qu'une fois tous ses repères d'articulation arrivés (60 s au plus, sinon il reste immobile) et les copies des portraits ne sont plus animées ; avant, un repère absent faisait planter la boucle à chaque image. |

Brom frappe l'épée chauffée sur la grande enclume avec des coups sonores. La petite enclume, intégrée au maillage du personnage, est masquée et les protections de ses bottes sont recréées séparément.

Après une modification de `nains.py` : relancer le script (il régénère `Nains.fbx` et `PosesNains.lua`),
puis réimporter `assets/Nains.fbx` à la place de `ServerStorage › Nains`.

> Les maillages importés appartiennent au compte Roblox de celui qui les importe : pour les autres membres,
> Roblox peut refuser de les charger tant qu'ils ne sont pas partagés (groupe Roblox commun). Les pioches
> passent alors automatiquement en version blocs.

## Bâtiments des vendeurs

Les stands des PNJ sont tous à la même distance de la place, juste devant la rue circulaire. Le bâtiment de chaque vendeur
(`batimentVendeur`, `src/monde/Village.lua`) est plus grand qu'une maison et sa façade est collée derrière le stand.
L'enseigne est montée sur les poteaux du stand, au-dessus de l'auvent (`enseigneStand`) : elle ne touche aucun mur.
Chaque vendeur a son annexe : **tour de comptoir** en pierre (Gaspard), **atelier ouvert** avec meule, râtelier et grande
pioche-enseigne (Liesel), **terrasse couverte** avec guirlandes lumineuses et enseigne (Margot). La forge de Brom est inchangée.
À la taverne, les tables et les tonneaux sont installés devant la terrasse, et Margot accueille les joueurs près de l'allée. L'ensemble est en retrait de la rue circulaire ; son ancien raccord pavé est supprimé pour dégager le mobilier. Les réglages de placement et de hauteur de l'auvent sont en tête de `src/monde/Village.lua`.

## Boutique de pioches (Liesel)

Approche-toi de Liesel (« Pioches & outils », à l'ouest de la place) et appuie sur **E** : le HUD de la boutique s'ouvre.

| Fichier | Rôle |
|---|---|
| `src/partage/Pioches.lua` | Catalogue : 11 pioches (Bois offerte, Pierre, Cuivre, Fer, Quartz, Givre → Légende), prix, puissance, vitesse, couleurs. Modifier ici pour équilibrer. |
| `src/server/PiocheBraise.server.lua` | L'outil en main : modèle 3D, aura, frappe, minerais (plus de chaleur ni de Pioche de Braise). |
| `src/server/PiocheDos.server.lua` + `src/client/PiocheDosAnimation.client.lua` | Pioche rangée dans le dos (manche en haut) et geste du bras droit pour la dégainer / ranger. Réglages de pose en tête du script serveur. |
| `src/client/Emplacements.client.lua` | Barre d'objets en bois et laiton (remplace celle de Roblox) : aperçu 3D, touches 1 à 9 ou clic, L1 / R1 à la manette (repères LB / RB). |
| `src/server/PiochesModeles.lua` | Prépare les modèles 3D Blender (outil en main et aperçu de la boutique). Sans import, pioches en blocs. |

### Pioches 3D dans la boutique

Sans rien importer, les 11 pioches Blender apparaissent en jeu en blocs Roblox (aperçu de la boutique et pioche en main).
Données : `src/partage/PiochesVoxels/` (générées, ne pas modifier). Régénérer après une retouche dans `pioches_brick.py` :
`"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --factory-startup --python blender/pioches/exporte_blocs.py`

Version identique à l'Atelier (déjà importée dans `jeu mine .rbxl`, modèle `ServerStorage › Pioches`) :
`assets/Pioches.fbx`, texturé. Chaque pioche a sa texture cuite dans `assets/textures/` (l'import Roblox ignore
les couleurs peintes, d'où la cuisson). Il remplace la version en blocs dès qu'il est présent.

Boutique : les pioches sont rangées dans l'ordre d'achat. On voit celles qu'on possède et la suivante ; les autres
apparaissent en silhouette noire « ??? » sur fond d'éclat rouge et bleu. Acheter une pioche révèle la suivante (animation).
L'aperçu se tourne à la souris et les stats sont comparées à la pioche équipée.

Ancienne note — régénérer `assets/Pioches.fbx` contient les 11 pioches Blender (75 pièces). Régénérer : 
`"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b --factory-startup --python blender/pioches/exporte_roblox.py`

1. Studio › **Importer 3D** › `assets/Pioches.fbx`, décocher **Importer comme maillage unique**, Importer.
2. Glisser le modèle importé dans `ServerStorage › Modeles3D`, sauvegarder.
3. Play : l'aperçu de la boutique et la pioche en main utilisent les modèles 3D.
| `src/server/Boutique.server.lua` | Bouton « Voir les pioches » sur Liesel (ouvre le dialogue de Liesel, puis « Acheter une pioche »), achats validés par le serveur (distance, argent, ordre). |
| `src/client/Boutique.client.lua` | Le HUD : liste, aperçu 3D qui tourne, stats, bouton Acheter / Équiper. |

### Pioche exclusive du Passe : Dragon de Jade (18/12)

La **Pioche du Dragon de Jade** ne s'achète pas et ne se forge pas : c'est la récompense du **niveau 10 de la voie dorée**
du Passe du Mineur (payante). Aile de jade aux veines lumineuses d'un côté, croc d'ivoire runique de l'autre (c'est lui qui
frappe), visage de dragon aux yeux fendus, cornes d'or, souffle de flammes vertes ; aura très légère « Éclat » verte.

- **Stats** : Force ×160 (2 × la Légende), dégâts et cadence de la Légende (12, 0,32 s). Rareté « Exclusive » (vert jade).
- `src/partage/Pioches.lua` : `Pioches.EXCLUSIVES` (hors `Pioches.LISTE` : pas de rang, pas de prix, n'entre pas dans la
  progression ni dans le palier des gains) ; `Pioches.TOUTES` = vitrine de Liesel ; `Pioches.achetable(id)`.
  `Force.lua` : multiplicateur ; `AurasPioches.lua` : aura.
- **Jamais achetable** : `Boutique.server.lua` refuse l'achat (« Exclusive : Passe du Mineur ») avant tout autre contrôle.
  Liesel la montre toujours en fin de liste (pastille « PASSE », bouton « VOIE DORÉE DU PASSE » verrouillé) et permet
  seulement de la rééquiper quand on la possède.
- **Passe** : `CarnetSaison.DORE[10] = {genre = "pioche", id = "Dragon"}`. `Carnet.lua` la donne (profil + équipée tout de
  suite) ; déjà possédée (saisons suivantes) : le palier donne ses pièces à la place. Carte du passe : la pioche en 3D,
  « EXCLUSIVE » ; à la récupération, la célébration des nouvelles pioches se lance.
- **Gardée à la renaissance** (`Renaissance.server.lua`) : elle a été payée.
- Modèle : `dragon()` dans `blender/pioches/pioches_brick.py` (49 000 triangles, < 20 000 par pièce), blocs générés dans
  `src/partage/PiochesVoxels/Dragon.lua` par `exporte_blocs.py -- Dragon`. Planche : `blender/apercus/pioches/PiocheDragon.png`.
- Test Studio : `PASSE_COMPLET_STUDIO = true` (haut de `CarnetJeu.server.lua`) donne en Play le passe complet et la voie
  dorée (partie de test jamais sauvegardée) : ouvrir le passe, défiler jusqu'au niveau 10, « Tout récupérer ». Le mettre à
  `false` pour retrouver un passe normal en test.

### Auras des pioches

Chaque pioche reçoit l'aura réglée dans l'Atelier 3D : style, deux couleurs et intensité.

| Fichier | Rôle |
|---|---|
| `src/partage/AurasPioches.lua` | Le réglage de chaque pioche. Modifier ici pour changer une aura en jeu. |
| `src/server/AuraPioche.lua` | Fabrique l'aura : halo, particules, éclairs, volutes, ailes (Divin), vortex (Ombre), runes (Arcane). Immobile : le serveur ne l'anime pas. |
| `src/client/AuraPioche.client.lua` | Anime l'aura des pioches tenues en main chez chaque joueur (coques, éclairs, lumière, pièces qui tournent) ; figée au-delà de 80 studs. |
| `src/partage/CoquesPioches.lua` | Formules des coques lumineuses, communes aux deux fichiers ci-dessus. |

Les réglages faits dans l'Atelier sont enregistrés dans sa base. Pour les reporter dans le jeu, demande à Claude
de relire l'Atelier : il met à jour `AurasPioches.lua`. Comme dans l'Atelier, chaque pièce est doublée de coques lumineuses
(matériau ForceField : liseré, halo, langues). Bois et Pierre n'ont pas d'aura.

### Traînées des pioches (02/12)

À chaque coup, une petite traînée au bout du fer (0,12 à 0,2 s, 2 ou 3 couches : bande, cœur lumineux, fil fin) et
une gerbe de particules tirées des détails du modèle : herbe, feuilles et fleurs (Bûcheron), éclats de silex et étincelles
(Silex), écailles de vert-de-gris (Cuivre), limaille (Fer), éclats roses (Quartz), glace et flocons (Givre), gouttes de lave
et braises (Volcan), plumes et paillettes d'or (Céleste), flammes et cendres (Démon), éclats violets et anneau rose (Néant),
gemmes et étoiles (Légende). Les particules sont de petits blocs construits en jeu (aucun asset importé).
Réglages : `STYLES` dans `src/client/TraineesPioches.lua`, mêmes chiffres que la maquette (pixels, 1 stud ≈ 36 px) ;
appelé par `PiocheAnimation.client.lua` (début de la frappe, impact à 0,2 s). Remplace la traînée simple du serveur.

Il faut acheter les pioches dans l'ordre. La pioche achetée remplace la précédente dans le sac (stats et couleurs).
Test en Studio : chaque Play donne d'office **5 000 000 Pièces** (`ARGENT_TEST_STUDIO` dans `src/server/Donnees.lua`, 0 pour couper).
Cette partie de test n'est pas sauvegardée : ni l'argent ni les achats ne touchent à la vraie sauvegarde.
Pour en rajouter pendant le Play : `game.ServerStorage.BoutiqueAPI:Invoke("pieces", game.Players.TonNom, 5000)`.

### Minage continu et combos

- **Clic maintenu** : la pioche frappe toute seule, au rythme de la pioche, et suit le viseur. Relâcher arrête
  après le coup en cours. C'est le serveur qui enchaîne les coups (mêmes contrôles qu'un clic).
- **Accélération** : chaque coup enchaîné sans pause ajoute +3,5 % de vitesse, jusqu'à +30 %. Une pause remet à zéro.
  La cadence ne descend jamais sous 0,35 s par coup (durée du geste).
- **Identité des couches (13/12, `DecorCouches.client`)** : dans sa mine, une teinte de lumière propre à chaque couche
  (effet local « AmbianceCouche », d'après l'attribut « CoucheMine ») ; ≈ 3 % des blocs portent un petit détail qui
  brille (champignons, mica, lichen, braises, glace, cristaux, lave, étoiles du Néant), tiré sur la case du bloc, posé
  sur une face à l'air libre, seulement à 40 studs de la caméra. Seules les 6 lueurs les plus proches éclairent
  (PointLight sans ombre). Tout est local.
- **Découverte de couche (14/12)** : la 1re fois qu'un joueur atteint une couche, `RemonterMine.server` lui verse une
  récompense (Grès 200, Roche grise 600, Basalte 2 500, Glacier 7 000, Cristaux 20 000, Magma 50 000, Néant 120 000
  pièces) et envoie `DecouverteCouche` : `DecouverteCouche.client` joue un court « plan de cinéma » (14/12 : raccourci de 10 à 3,8 s, la main est rendue à 2,5 s, `T_RETOUR`) à la place de
  l'annonce « Nouvelle couche ! » : minage figé (attribut local `Fige`), vue resserrée, bandes noires à liseré, la vue
  tremble, poussière et cailloux tombent du plafond, grondement plus grave à chaque couche ; impact (flash, flou,
  sphère d'énergie, anneau au sol, lumière) puis **vague de lumière** qui allume un à un les blocs `BlocMine` autour du
  joueur (couleurs locales, remises après) ; la caméra **sort du joueur** (Scriptable, travelling en 3e personne qui
  tourne de 60°, sans traverser la roche, retour dans ses yeux) ; spirales d'énergie (Trails) et aura 8 s ; titre :
  halo doux et trait de lumière (14/12 : remplacent les rayons), « COUCHE VIII » dans un anneau qui pulse, nom qui tombe lettre par lettre avec un reflet qui le
  traverse, phrase tapée à la machine, compteur de pièces qui défile. Attribut joueur `Cinematique` pendant le plan
  (LampeFrontale cache sa vignette). Respecte le réglage Secousses ; tout est nettoyé à la fin ou à la mort. Attribut `CoucheMax` (sauvegardé `faits.coucheMax`, initialisé
  depuis le record : pas de récompense pour les couches déjà atteintes) → **aura de profondeur** permanente vue par tous
  (`AuraProfondeur.client`, cachée chez soi dans sa mine, réglage AURA de l'écran Paramètres → `ParamAura`).
  Couleurs, phrases et particules : `Partage › AurasCouches`. 15/12 : les couches atteintes avant la cinématique la
  rejouent une fois, sans récompense (`faits.cineCouche` ; attribut `DecouverteEnCours` posé avant `CoucheMine` pour
  que l'annonce ordinaire ne se superpose pas).
- **Minerai gardé pour « Trouve un nouveau minerai ! » (14/12, à vérifier en jeu)** : pendant le tuto et jusqu'à cet objectif, le
  Quartz n'apparaît pas dans la mine du joueur (un autre minerai de la couche prend sa place). Pendant l'objectif, il
  surgit dans la roche que le joueur vient d'ouvrir au bout de 5 trous, où qu'il creuse (`MinePrivee` : `mine.reserve`,
  `mine.surprise`). Quartz déjà trouvé : Soufre, sinon Obsidienne, sinon Givrite (`TutoParcours.RESERVES`).
- **Roche par couche (14/12, `monde/RocheCouches`, appelé par `MinePrivee.creerBloc`)** : chaque couche a sa propre roche,
  sans aucune pièce en plus (seulement couleur, matière et reflet du bloc) : strates ondulées (Terre, Grès, Roche grise,
  Glacier, Magma), orgues en colonnes (Basalte), zones d'une autre matière (boue, gravier, calcaire, neige tassée, glace
  profonde, lave craquelée qui augmente en descendant, soufre…), quelques veines dans certaines régions (quartz, oxyde de
  fer, améthyste, verre du Néant), roche plus sombre au fond de chaque couche et mélange de couleurs aux frontières.
  Ne dépend que de la position (même roche à chaque visite) ; la dureté reste celle de `G.coucheCase`.
- **Poches cachées (13/12, `monde/DecorsPoches` + `MinePrivee`)** : 4 cavités naturelles par couche, tirées à chaque visite
  (32 par mine, jamais dans la mine du tutoriel), à 9–42 cases devant la descente. Leurs cases sont de l'air dès la
  construction mais aucun bloc n'existe autour : percer dedans (`exposer` sur une case de poche) crée leurs parois d'un
  coup puis le décor de la couche (40–80 pièces simples, une lumière sans ombre) : étai effondré et champignons (Terre),
  squelette fossile (Grès), galerie abandonnée et wagonnet renversé (Roche grise), orgues basaltiques et eau noire
  (Basalte), lac gelé et stalactites (Glacier), géode (Cristaux), bassin de lave et pont (Magma), ruines et obélisque
  à runes (Néant). Purement décoratif pour l'instant. Rien n'est construit tant que la poche n'est pas ouverte.
- **Rafale / forage (13/12)** : quand la roche part à chaque coup sans se fendre (grosse pioche sur une couche facile),
  la vitesse monte de +10 % par coup jusqu'à ×2 et le coup peut descendre à 0,2 s (geste joué plus vite). Pas de gel
  à la casse en rafale, et le son de roche monte d'un cran à chaque bloc. Une roche fendue, trop dure ou une pause fait
  retomber la rafale (`PiocheBraise.server` compte, `FrappeLocale.rafale` suit la même règle chez le joueur).
  Effet « forage » (`PiocheBraise.client`) : gerbe d'étincelles (4 à 14) et secousse de caméra qui montent avec la
  rafale, plafonnées (20 blocs) ; la secousse suit le réglage de secousse du joueur.
- **Clic maintenu jamais coupé par un minerai (13/12)** : le court figé d'un minerai cassé (« Fige ») met la série en
  pause, elle repart toute seule ; seule une fenêtre ouverte l'arrête.
- **Visée automatique (13/12)** : dans sa mine, si rien de cassable n'est à portée sous le viseur, `FrappeLocale` vise
  le bloc visible le plus en face à portée (cône d'environ 55°) : on avance en tenant le clic et on creuse sans arrêt.
- Les combos, leur jauge et les éclats parfaits sont réservés à la mine publique, aux mines privées et aux expéditions.
  Au village ou dans une arène, la pioche frappe à sa cadence normale.
- **Éclat parfait** : un minerai cassé d'une seule série (commencée sur le minerai intact, sans viser ailleurs)
  donne **+1 minerai** dans le sac. Seulement pour les minerais qui demandent au moins 3 coups.
- Une jauge « Cadence » et la « Solidité » du minerai s'affichent au-dessus de la barre d'objets pendant la série.
- **Visée (04/12)** : on mine là où vise le curseur. Caméra verrouillée : le centre de l'écran (on lève la caméra
  pour viser haut). Caméra libre : toujours le centre, le rond du viseur ne suit pas la souris (`ViseurPioche.client`).
  **Visée approximative** : un minerai à 2,5 studs du rayon visé est frappé, même si on tape un peu à côté
  (`mineraiVise`, `TOLERANCE_VISEE` dans `PiocheBraise.server.lua`), dans la mine publique, la mine privée et les grottes.
  **Plafond** dans la mine privée : viser vers le haut ne creuse qu'une rangée au-dessus du trou normal
  (`PLAFOND_VISEE` dans `src/monde/MinePrivee.lua`) : on ne remonte pas en creusant.

Réglages dans `CONFIG` de `src/server/PiocheBraise.server.lua` (`ACCEL_PAR_COUP`, `ACCEL_MAX`, `PAUSE_SERIE`,
`BONUS_ECLAT`, `COUPS_MIN_ECLAT`). Affichage : `src/client/ComboMinage.client.lua`.

### Force du mineur 💪 (08/12)

- **Gain** : chaque coup de pioche validé par le serveur (même dans le vide, partout) donne **+1 × le multiplicateur
  de la pioche** : Bûcheron ×1, Silex ×2, Cuivre ×3, Fer ×4, Quartz ×7, Givre ×10, Volcan ×15, Céleste ×22,
  Démon ×30, Néant ×60, Légende ×80 (Quartz à Légende montées le 14/12 ; décalé d'un cran le 10/12 ; avant : Silex ×1,5, Cuivre ×2…). La cadence de la pioche limite le gain (un autoclicker ne va pas plus vite).
- **Effet** : la Force fait frapper plus fort, en continu : 100 → ×1,5 · 1 000 → ×2 · 10 000 → ×2,5 ·
  100 000 → ×3 · 1 M → ×3,5 · 10 M → ×4 (maximum). Minerai : dégâts × ce multiplicateur. Roche : un coup compte pour
  ×N coups (la roche « à ton niveau » qui demandait 2 coups part en 1 vers 1 000 de Force).
- **Indépendante de la forge** : les améliorations de Brom (`MultPioche`) s'appliquent en plus, sans changement.
  Pas d'effet sur les mobs.
- **Sauvegarde** : champ `force` du profil (`Donnees.lua`), publié en attribut joueur `Force`. Gardée à la renaissance.
- **HUD** (`Hud.client.lua`) : grande plaque rouge 💪 sous la stamina (chiffres blancs), les pièces juste en dessous.
  Pastille « ⛏ ×N » = multiplicateur de la pioche équipée (ne change qu'avec la pioche). « +N » qui s'envole à chaque
  coup, biceps qui bat, éclair et étincelles à chaque palier (100, 1 000, 10 000…).
- **Boutique de Liesel** (`Boutique.client.lua`) : une seule stat, **💪 PUISSANCE ×N** (Force par coup, barre en racine
  carrée, écart ▲/▼ avec la pioche équipée) ; plus de vitesse ni de texte d'ambiance (reste « Demande aussi : … » si la
  pioche demande des minerais). Cartes teintées de leur rareté, ligne « Rare · 💪 ×4 ».
- Réglages : `src/partage/Force.lua` (`MULTIPLICATEURS`, `PALIERS`, formule de `multiplicateur`).

## Marchand de minerais (Gaspard) et économie

**Changement d'économie** : casser un minerai ne donne plus de Pièces tout de suite. Le minerai va dans le
**sac** ; on le **vend à Gaspard** (Comptoir des minerais, sur la place du village) pour gagner des Pièces,
puis on achète de meilleures pioches chez Liesel. On peut aussi garder ses minerais pour forger chez Brom.
Pour revenir à l'ancien système (Pièces au minage) : `CONFIG.GAIN_DIRECT = true` dans `src/server/Minerais.server.lua`.

**Bonus d'amis** (05/12) : chaque ami Roblox présent sur le même serveur donne **+5 %** sur les ventes chez Gaspard,
jusqu'à **5 amis (+25 %)**, cumulable avec les autres bonus. Calcul serveur : `src/server/BonusAmis.server.lua`
(attributs `BonusAmis` et `AmisPresents`, appliqués dans `Marchand.server.lua`). Bouton **INVITER UN AMI** dans le menu
du HUD (`src/client/InviterAmi.client.lua`) : ouvre la fenêtre d'invitation Roblox.

Prix de vente (un seul endroit : `src/partage/PrixMinerais.lua`) : Charbon **1**, Bronze **3**, Fer **6**, Or **15** Pièces.

### Refonte de l'économie (phase 1)

Plan complet et chiffres : note « Refonte economie » du coffre ; simulateur de progression : `outils/SimulationEconomie.ps1`
(PowerShell, modèle de la mine privée). Phase 1 appliquée :
- **Minerais** (`PrixMinerais.lua`) : écart Charbon → Néantite ramené de ×250 à ×65 (ex. Diamant 150 → 45, Néantite 250 → 65).
- **Pioches** (`Pioches.lua`) : prix de 150 (Silex) à 320 000 (Légende) et, dès le Cuivre, des **minerais demandés** en plus des pièces
  (champ `materiaux`, vérifiés puis retirés du sac par `Boutique.server.lua` ; la fiche de Liesel affiche « Demande aussi : … »).
  Légende ≈ 110 h de minage pour un joueur gratuit (avant : ≈ 2 h).
- **Forge** (`Forge.lua`) : 20 pièces par minerai fourni (avant 5), frais de base ×6 à ×8, minerais requis Épée 5 / Casque 6 /
  Plastron 9 / Jambières 7, coût des paliers d'épées et casques × `COEF_COUT_PALIER` (8).
- **Combat** : défense plafonnée à 75 %, tous les mobs et boss des grottes ×1,6 PV et ×1,4 dégâts (`Grottes.MULT_PV_MOBS`,
  `MULT_DEGATS_MOBS`, appliqués au chargement de `Grottes.lua`), régénération divisée par deux, Épée des astres 900 → 600.
- **Récompenses** : quêtes de Margot recalées (dernière : 8 000 → 3 500), boss du village 150 + 450/joueur → 80 + 300,
  Exécuteur 500 → 1 500, Roi déchu 250 → 900, Léviathan 1 000 → 2 500 (consolation 5 000 → 400), lingot royal 120 → 250,
  coffre de l'Abîme 80 → 200.
- Non touché : fréquence d'apparition des minerais (Noah).

### Refonte de l'économie (phase 2a)

- **Sac limité** (`src/partage/SacMineur.lua`) : 40 minerais au départ, puis 60 / 90 / 130 / 180 / 250 / 350 places
  (500 à 120 000 pièces). Limite appliquée dans `Donnees.ajouterMinerai` : le minage s'arrête quand le sac est plein
  (attribut `SacPlein`, avis « Sac plein ! ») ; les récompenses (coffres, boss, tests Studio) passent avec `horsLimite`.
  On agrandit chez Gaspard : 2e invite « Agrandir le sac » (touche F, `SacAmelioration.server.lua` ; texte et avis :
  `SacCapacite.client.lua`). Le bouton du sac affiche « SAC 37/40 » (rouge quand il est plein). Niveau sauvegardé (`sacNiveau`).
- **Entrée des grottes gratuite** : le ticket d'expédition payant a été retiré (jugé pénible par l'équipe : péage avant de
  jouer, frein au jeu en groupe).
- **Mort en grotte** : perte de 50 % des minerais gagnés pendant l'expédition (`PART_PERDUE_MORT` dans
  `Grottes.server.lua`, comparaison avec le sac au départ), rachetable par la « Seconde chance » (phase 4).

### Retours de jeu du 28/11 (économie, grotte 1, creusage, mobs)

- **Pioches en pièces seulement** : plus de minerais demandés (champ `materiaux` retiré de `Pioches.lua`), ni pour
  l'achat ni pour les améliorations. Prix recalculés avec le simulateur : Silex 50, Cuivre 310 (575 depuis le 10/12, Silex 150), Fer 1 500, Quartz 5 400,
  Givre 15 200, Volcan 48 000, Céleste 125 000, Démon 261 000, Néant 661 000, Légende 1 322 000 (même rythme qu'avant :
  Silex ≈ 1 min, Légende ≈ 100 h). Sac : 150 / 1 200 / 8 000 / 30 000 / 120 000 / 400 000.
- **Minerais par paliers de rareté** (`PrixMinerais.RARETE`, mêmes paliers que la forge depuis le 02/12) : Commun gris
  (Charbon, Soufre, Quartz), Peu commun vert (Bronze, Argent, Fer), Rare bleu (Obsidienne, Givrite, Or), Épique violet
  (Émeraude, Rubis, Saphir), Légendaire orange (Mithril, Lunarite, Magmaïte), Mythique rouge (Diamant, Orichalque), Divin
  jaune (Néantite). Prix inchangés. Le sac, le comptoir de Gaspard et la forge rangent les minerais dans cet ordre
  (`Forge.ORDRE_RARETE`). XP de carnet par minerai : 1 + prix / 125 (07/12, était / 40).
- **Prix relevés (07/12)**, strictement croissants par rareté, Rare au moins 60 : Charbon 6, Soufre 8, Quartz 12 · Bronze 20,
  Fer 30, Argent 40 · Obsidienne 60, Givrite 80, Or 100 · Émeraude 130, Rubis 150, Saphir 170 · Mithril 230, Lunarite 260,
  Magmaïte 290 · Diamant 500, Orichalque 700 · Néantite 1000. Revenus du minage ≈ ×2 à ×2,5 au-delà des Peu communs : prix
  des pioches inchangés, les dernières deviennent bien plus accessibles. Raretés des pioches remises en ordre croissant :
  Givre Rare (était Peu commun), Volcan Épique (était Rare).
- **Grotte 1** : le coffre du sanctuaire ne s'ouvre qu'une fois par joueur, pour toujours (`Donnees.faits.coffreSanctuaire`) ;
  l'arène du temple est rejouable et payée toutes les 10 minutes par joueur (`RECHARGE_JOUEUR`, `Donnees.faits.arene`) ;
  un joueur encore en recharge peut combattre mais n'est pas payé. Nouveau champ de sauvegarde `faits` (clé → os.time).
- **Creusage de la mine privée** (`MinePrivee.creuser`) : trous alignés sur la grille de blocs, 2 de large × 3 de haut devant
  (à hauteur des pieds quand on vise devant soi), 2 × 2 vers le bas (on vise ses pieds) sur 1 bloc de profondeur, 2 avec une
  pioche de palier ≥ 4 (Fer).
- **Mobs des grottes** (`MobsGrotte.lua`) : quand le joueur est plus haut ou plus bas, hors de vue, ou que le mob bute, il suit
  un chemin calculé par `PathfindingService` (contourne et prend la montée) ; recalcul toutes les 1,2 s, 6 calculs en même temps au plus.

### Surpuissance, record de profondeur et prochaine pioche (30/11)

Le cœur du jeu : on redescend à chaque visite (la mine privée est neuve à chaque fois) et une meilleure pioche
traverse les vieilles couches de plus en plus vite.
- **Surpuissance** (`CouchesMine.SURPUISSANCE`, utilisée par `MinePrivee.creuser`) : avance = palier de la pioche − palier
  de la couche. Vers le bas, un coup retire 2 / 3 / 4 / 6 / 6 / 8 blocs de profondeur (avance 1 à 6 et plus) au lieu de 1
  (2 dès le Fer) ; devant, 2 ou 3 tranches. La largeur reste 2 × 2 (au plus 32 blocs par coup, limite 40) : c'est la
  profondeur qui fait descendre vite, pas la largeur, et le nombre de blocs créés par mètre ne change pas. Un coup qui
  emporte 8 blocs ou plus gronde et secoue l'écran (effet fabriqué chez les clients, `PiocheBraise.server.lua`).
- **Mesures dans Studio** (descente en ligne droite, nœuds retirés) : Silex jusqu'à 80 m 62 coups ; Fer jusqu'à 130 m
  49 coups (avant 65) ; Légende jusqu'au Magma (255 m) 51 coups (avant ≈ 128), jusqu'au fond 88 coups (avant ≈ 165).
  Coût serveur : 1 à 3 ms par coup (avant ≈ 1,2 ms). Économie : la descente ne pèse que quelques % d'une visite (le sac
  met 7 à 30 min à se remplir), la Légende reste à ≈ 100 h (`outils/SimulationEconomie.ps1`, bloc « Surpuissance »).
- **Record de profondeur** (`RemonterMine.server.lua`) : attribut `RecordMine`, sauvegardé (`Donnees.faits.recordMine`,
  `Donnees.noterFait`). Trait blanc sur la barre de profondeur et « record −187 m » dans le bandeau (`CoucheMine.client.lua`) ;
  annonce « NOUVEAU RECORD ! » une fois par descente quand on dépasse l'ancien. 1 XP de carnet par mètre gagné sur le
  record (versée par 10), une seule fois par mètre.
- **Chrono de descente** : temps entre le départ du sol de la galerie et l'arrivée dans chaque couche, affiché sous
  « NOUVELLE COUCHE ! » (« atteinte en 48,2 s · RECORD ! (avant : 1 min 12 s) »). Meilleur temps sauvegardé
  (`Donnees.faits.chrono<couche>`), RemoteEvent `ChronoMine`. Pas de récompense : on ne pousse pas à ignorer les minerais.
- **Barre « Prochaine pioche »** (retirée le 06/12 : `ObjectifPioche.client.lua` supprimé, la carte du tutoriel guide déjà vers la pioche suivante) — ancien fonctionnement : barre dorée = pièces, barre pâle =
  pièces + valeur du sac chez Gaspard (bonus de vente compris). « FER · 62 % », « FER · VENDS TON SAC », « FER · PRÊTE ! »
  (pastille) ; un clic donne le détail. Attributs serveur `PiocheSuivante` et `SacValeur` (`Donnees.publierSac`, aussi
  appelé après un achat chez Liesel).
- **Mines privées écartées** (`Disposition.lua`) : 900 studs entre deux colonnes (avant 400), 3 colonnes. Avec le streaming
  (rayon 600), chaque joueur recevait les blocs creusés dans la mine de son voisin.

### Trouvailles, filons dorés, contrats de descente et mesures (30/11, lot 2)

- **Ramassage par rareté** (`Ramassage.client.lua`) : quand un minerai miné arrive au sac (`Donnees.ajouterMinerai`,
  RemoteEvent `MineraiRecu`, pas pour les récompenses), « +1 Rubis · ÉPIQUE » monte près du viseur à la couleur de la
  rareté (`PrixMinerais.rarete`, `COULEURS_RARETE`). Épique et plus : carillon ; Légendaire et plus : éclair coloré sur
  les bords de l'écran.
- **Annonce au serveur** : un minerai Mythique ou Divin miné s'annonce à tous (RemoteEvent `TrouvailleRare`, au plus une
  annonce toutes les 30 s par joueur) : bandeau « Léo a trouvé un minerai Divin : NÉANTITE à −320 m ! » et message dans le chat.
- **Filons dorés** (`FilonsDores.server.lua` / `.client.lua`) : 2 % des nœuds des mines privées sont dorés (attribut `Dore`),
  scintillent et éclairent la roche ; cassés, ils donnent un minerai de plus (`BonusSerie` + 1 dans `PiocheBraise`) avec
  « FILON DORÉ ! ×2 ». Ne change pas les chances d'apparition (Noah). Économie : ≈ +2 % de minerais.
- **Contrats de descente** (`Quetes.lua`, genre `profondeur`) : un contrat du jour peut demander « Descends à −X m dans ta
  mine privée » (45 m au rang 1 … 420 m au rang 7 depuis le 08/12 ; 30 … 280 m avant) ; validé par `RemonterMine.server` (`QueteEvenement` « profondeur »).
  La liste des contrats change le jour de la mise en ligne (nouveau genre dans le tirage).
- **Récompenses des contrats recalées** (`Quetes.lua`) : les valeurs des minerais viennent maintenant de `PrixMinerais`
  (avant : anciens prix Charbon 1 … Or 25). Valeur moyenne d'un minerai 3,06 → 10,9 ; forge et wagonnet suivent la même
  hausse (×3,6). Exemples : rang 1 « Mine 18 charbons » 165 pièces, rang 4 « Mine 25 bronzes » 545.
- **Mesures** (`Mesures.server.lua`, jeu publié seulement) : entonnoir de découverte dans Creator Hub › Analytics
  (refait le 10/12, 20 étapes : 1 arrivée, 2 chargement fini (avant le 11/12 : personnage apparu), 3 fin de cinématique, 4 premier minerai, 5 accueil de
  Margot, 6 wagon pris, 7 entrée dans sa mine, 8 1er minerai du tuto, 9 les 4 minerais, 10 retour au village, 11 première
  vente, 12 Silex, 13 redescente dans sa mine, 14 3 minerais avec la Silex, 15 épée forgée, 16 tuto terminé, 17 deuxième vente
  (⚠ ordre changé le 11/12 : les étapes 11 à 17 ne se comparent pas avec les données d'avant),
  18 Cuivre, 19 Fer, 20 première grotte ; les numéros ont changé : prendre une plage de dates après la publication) et
  flux de pièces (ventes chez Gaspard, achats de pioches). `ServerStorage.Mesure:Fire(genre, joueur, valeur)` pour en ajouter.
  Depuis le 05/12 : pièces données par un achat Robux (flux « IAP ») et ramassées pendant une Pluie d'or (« Gameplay »), et un
  entonnoir par offre Robux « Offre <cle> » (Proposée → Fenêtre d'achat → Achetée ; « Proposée » seulement pour la
  Réapparition et la Seconde chance, proposées à la mort).

### Boutons du rail en « Blocs de minerai » (13/12)

- **Style A choisi sur la maquette** (`RailHUD.lua`) : chaque bouton est un **gros bloc de minerai taillé** avec une **petite
  pancarte de bois clouée juste en dessous** (nom court : COOP, PASSE, INVITER, BOUTIQUE, CADEAU, VENDRE), mêmes proportions
  que la maquette (tuile de 112 × 138). Au survol : le bouton gonfle, le bloc se soulève, et une bulle donne le texte complet
  (niveau du passe, temps avant le prochain cadeau, bonus d'ami…). Il n'y a plus de barre d'XP sur le bouton du passe.
- **Disposition en grille** (14/12, `PLACES` et `disposer`) : deux colonnes qui partent du sac, resté à sa place :
  sac | boutique, passe | coop, inviter | cadeau, puis vendre en dessous quand il apparaît (passe de vente à distance).
  La boutique a la taille du sac ; les lignes du dessous rétrécissent si la hauteur manque. Un bouton caché laisse sa case vide.
- **Bouton du sac** (`Sac.client.lua`) dans le même style : sac dessiné sur un bloc bleu, pancarte avec le remplissage
  (« SAC 37/40 », rouge quand il est plein). Image `assets/hud/sac_hud.png` (bloc à gauche, sac à droite), importée au nom
  du groupe (`IMAGE_SAC` = rbxassetid://78845322275624). Le sac se balance au survol.
- **Bouton MENU** : sur téléphone, tablette et écran d'ordinateur trop bas pour la grille (moins de 720 px de haut
  environ, 920 avec le bouton vendre, `ECHELLE_MENU`), seul le bouton MENU reste affiché. Un clic montre les autres en rangée, un second clic les cache ; ils
  se cachent aussi après un choix ou 8 s. La pastille rouge du MENU signale qu'un bouton caché attend.
- **Image** : une seule planche `assets/hud/rail_hud.png` (1024 × 768, cases de 256 px : passe, coffre, cadeau, sac / amis,
  coop, menu, planche clouée), importée au nom du groupe (`IMAGE_RAIL` = rbxassetid://72828070427340). Chaque bouton
  découpe sa case (`BLOCS[nom].case`, ImageRectOffset). Pour la modifier : réimporter l'image au nom du groupe et changer
  `IMAGE_RAIL`. La pancarte s'affiche entière : ne pas la passer en `ScaleType.Slice` (traits parasites).

### Nouveau style du rail et jauge de cadence (30/11)

- **Rail du HUD restylé** (`RailHUD.lua`, tailles et places inchangées) : plaque de bois sombre teintée par la couleur du
  bouton, cadre doré biseauté (UIStroke + dégradé), médaillon rond cerclé d'or pour l'icône, titre doré (Fantasy) et
  sous-titre clair (« CARNET » / « NIV 3 » : le texte est coupé au « · », sinon `sousTitre` du bouton), cristal bleu en
  coin, pastille en gemme rouge, barre de progression dorée dans une gouttière. La puce de boost : plaque violette sombre,
  cadre doré et cristal.
- **Même style sur tout le HUD** (briques communes : `StyleGloire.lua` → `cadreOr`, `biseau`, `fondOr`, `cristal`, couleurs) :
  PV / stamina (`Hud.client.lua`, remplacé depuis par le HUD de la maquette, voir plus bas), bouton du sac (`Sac.client.lua` : cercle doré, cristal au sommet, « SAC x/y » doré), suivi de la Guilde
  (`Quetes.client.lua` : cadre doré, cristaux aux coins, losange sur le filet), barre d'objets (`Emplacements.client.lua` :
  planche à cadre doré, cases serties d'or), plaque « Pioche 100 % » (`OutilsEtat.client.lua`), bandeau des couches
  (`CoucheMine.client.lua` : contour doré en relief, cristaux) et bouton REMONTER (`RemonterMine.client.lua`).
  Aucune taille ni place changée. Les icônes illustrées de la maquette demanderaient des images importées sur Roblox.
- **Invites d'interaction** (`InvitesNaines.client.lua`) : le wagonnet, les portes, les leviers et les autres invites standard utilisent une carte bois et laiton. Les notifications, la pêche, le retour au village et les éléments gris du passe, du combo et des réglages reprennent aussi les couleurs du jeu.
- **Jauge de cadence remontée** (`ComboMinage.client.lua`, `BAS` = 138 au lieu de 104) : elle ne cache plus la plaque
  « Pioche 100 % · Épée » (`OutilsEtat.client.lua`).
- **Combo de minage sur téléphone** (`ComboMinage.client.lua`) : le compteur compact se place en haut à gauche, juste sous les barres de vie, de stamina et d'or.

### HUD des PV et de la stamina (maquette `previews/interface/maquette-barres-vie.png`)

- `Hud.client.lua` reproduit la maquette, tout en Frames / UIGradient / UIStroke / UICorner (aucune image importée) :
  grand anneau doré fin avec deux éclats dorés à 4 branches au cœur orange (qui scintille), petites pointes sur le
  cercle ; longue barre de PV rouge « verre » (reflet clair en haut, sombre en bas, bouts arrondis) dans un cadre doré
  à pointe effilée ; dessous, la stamina bleue (≈ 2/3 de la longueur). Valeurs chiffrées discrètes à droite des barres.
  Emoji au début de chaque barre pour la comprendre d'un coup d'œil : ❤️ sur la vie, ⚡ sur l'endurance (`iconeBarre`).
  Sous la stamina : la Force 💪 (voir « Force du mineur »), puis le solde d'or.
- **Solde d’or** sous la stamina : la bourse dorée des boutiques affiche les `Pièces` (`leaderstats`) et se met à jour à chaque gain ou dépense.
  Les trois barres partagent le même bord gauche. Le centre de la stamina est à la hauteur du centre du portrait.
- **Portrait** dans l'anneau : vignette de la tête de l'avatar du compte Roblox (`AvatarHeadShot`), cadrée sur un fond rond
  sombre. Elle ne dépend pas de l'équipement du mineur et se grise à sa mort.
- Habillage : anneau d'or poli dont le reflet tourne, double filet doré, rubis haut / bas, aura chaude qui respire, ombre
  portée ; éclats avec rayons diagonaux et reflet en croix ; barres avec arête lumineuse, reflet de verre, bande de
  lumière qui balaie le remplissage, front lumineux au bout ; braises qui montent des éclats et gerbe rouge à chaque coup.
- Animations : remplissage lissé, barre or pâle « dégâts récents » qui rattrape après 0,45 s, flash blanc sur la barre,
  portrait qui rougit et anneau qui sursaute à chaque coup ; sous 25 % de PV, lueur rouge pulsée autour de la barre et
  des éclats. Stamina : lueur bleue pendant la course, « ÉPUISÉ » en gris clignotant. La touche Maj / L3 suit la
  pointe de la stamina (cachée sur mobile, où l'on court en poussant le joystick à fond).
- Taille : 27 % de la largeur de l'écran (48 % sous 900 px), soit ~520 × 75 px en 1080p (AspectType ScaleWithParentSize).

### Rail repliable et sons de minage (30/11)

- **Rail du HUD repliable** (`RailHUD.lua`) : sur téléphone et tablette (`StyleNain.estMobile`), le rail est replié derrière
  un médaillon « MENU » (trois barres dessinées). Restent visibles : le sac et le médaillon
  (`toujours = true`). Un toucher déplie carnet, boutique, cadeau, vente… ; le rail se replie seul après un choix ou 8 s.
  Une pastille rouge sur MENU signale qu'un élément caché attend (cadeau, récompenses du carnet). Sur ordinateur, rien ne
  change (rail déplié, pas de médaillon). Pour tester dans Studio : réduire la fenêtre de jeu sous 520 px de haut.
- **Sons de minage** (`Partage/SonsMinage.lua`, joués par `PiocheBraise.server.lua`) : chaque couche a sa casse de roche
  (base « goutte » Pop Airy, hauteur et petite texture propres : terre, cailloux, verre pour le Glacier, clochettes pour
  les Cristaux…). Les coups enchaînés montent de 2,5 % par coup (jusqu'à +20 %), avec ±4 % de hasard pour ne pas sonner
  robotique. Sons trop réalistes remplacés : le « Metal Hits » sur les minerais métalliques devient un « tink » doux, le
  « clang » du trop dur un coup sourd, la roche qui casse sur béton de l'éclat de minerai une goutte grave.
- **Plaine des mobs : Studio seulement** (06/12) : `PlaineMobs.server.lua` (pad du village et plaine), `VitrineMobs.client.lua` et
  `VitrineMinerais.client.lua` ne font rien dans le jeu publié (`RunService:IsStudio()`) ; en test dans Studio, tout reste.
- **Banc d'écoute** (Studio seulement, plaine des mobs, `BancSons.client.lua`) : nouvelle rangée « EN JEU » derrière les
  autres, une dalle par couche (série de 6 coups qui montent) et les sons des minerais. Les réglages se changent dans
  `SonsMinage.lua` (id, volume, hauteur, délai) et s'écoutent aussitôt.

### Sons du boss, de la forge et de la roche ; trempe au seau (02/12)

- **Roche minée** : « Dirt Impacts 9 » (gravillons, volume 0,4) pour toutes les couches, en bruit de fond ; la hauteur
  varie de ±8 % au hasard (`SonsMinage.hauteurRoche`) au lieu de monter pendant la série. Les sons des minerais ne changent pas.
- **Annonce du boss** (`BossAnnonce.lua`) : cloche d'alarme « Church Bell Tolling 1 » à l'arrivée de la carte, coupée à 5 s.
- **Forge** (`ForgeCinematique.client.lua`, `SONS_MARTEAU`) : un coup d'enclume par pièce (épée claire + « shing » final,
  casque sourd, plastron grave doublé, jambières « Blacksmith Anvil Hammer Hits 1 »).
- **Trempe de l'épée et du casque** : la pièce apparaît rouge sur l'enclume, plan au seau `Forge_SeauEau` où Brom la
  plonge aux tenailles (bras gauche en IK, comme les armures) ; son et vapeur quand elle entre dans l'eau, puis retour
  à la présentation. Sans seau trouvé, déroulé d'origine.
- **Banc d'écoute** : cinq rangées de propositions (annonce boss, apparition boss, enclume, forge par pièce, roche).

### Sons de l'interface et musique d'ambiance (04/12)

- **Ouverture d'une page** (boutiques, sac, carnet de saison, cadeau du jour, fenêtres des PNJ) : « Achievement_unlocked »
  (`UI.jouer("page")`, à la place de « button.wav »). Fermeture silencieuse.
- **Objet forgé / pioche achetée** : « mixkit-achievement-bell-600 » (`UI.jouer("recompense")`).
- **Nouveau Diamant, Orichalque ou Néantite** : « Legendary » à la fin de la cinématique (`DecouverteMinerai.client.lua`).
- **Cartes de message** (`SONS_NOTIF`) : information « mixkit-long-pop-2358 », réussite « Synth Sparkle Tone High Pitch Bell
  Tone Ding » ; erreur inchangée. Même pop d'information à l'ouverture de la bulle de Brom / Liesel et de ses choix
  (`UI.jouer("message")`, `DialoguePNJ.lua`).
- **Récompense récupérée** (cadeau du jour, carnet de saison) : même ding scintillant (`UI.jouer("recuperer")`).
- **Dialogues** (Brom, Liesel, guide) : « Keyboard Typing 47 » toutes les 4 lettres tant que le texte s'écrit (`UI.jouer("frappe")`),
  « Click - Soft UI » pour passer au message suivant (`UI.jouer("passer")`).
- **Pièces gagnées** (`SonPieces.client.lua`) : « Coin Throws 1 » dès que les pièces du joueur augmentent (vente, cadeau du
  jour, carnet, quêtes…), sauf au chargement du profil ; une seule fois par 0,25 s.
- **Caméra verrouillée / libre** : « Switch Click On Or Off Toggle Button 1 » (`UI.jouer("camera")`, `VerrouCamera.client.lua`).
- **Musique d'ambiance** (`MusiqueAmbiance.client.lua`) : Forest of Soft Echoes, Cozy Tavern Ambience VII, Hearthside Whispers,
  Autumn Vale Records, enchaînées dans un ordre mélangé (volume 0,22, fondus). Coupée dans les grottes (leurs nappes) et l'arène
  du boss (sa musique).

### Écran Paramètres : VFX et musique (04/12)

Bouton roue dentée sur le bord droit de l'écran (coin haut droit, sous la barre Roblox). Il ouvre un panneau en
bois et or :
- **VFX** (interrupteur OUI / NON) : coupés, les particules, traînées et rayons du monde deviennent invisibles chez ce joueur
  (Transparency 1, valeur d'origine rendue quand on les rallume). Les lumières et l'interface ne changent pas.
- **Musique** (curseur 0-100 %, bouton muet) : toutes les musiques (sons de SoundService dont le nom commence par
  « Musique » : ambiance, boss, grottes) passent par le SoundGroup « Musique ». Une nouvelle musique doit donc garder ce préfixe.
- **Secousses** (08/12, NORMALES / RÉDUITES / AUCUNE) : multiplie les secousses de caméra en jeu par 1 / 0,4 / 0
  (`Reglages.facteurSecousse()`, utilisé par `PiocheBraise.client`, `BossOutils.secouer`, `EvenementsGrotte`,
  `MecaniquesGrotte`). Les cinématiques filmées gardent les leurs. Jamais réglé et option Roblox « réduire les
  mouvements » activée : AUCUNE. Toute nouvelle secousse de caméra en jeu doit passer par ce facteur.
  Le même jour, sur retour des joueurs : un coup de pioche ordinaire secoue moitié moins (`SECOUSSE_COUP`), le recul
  baisse d'un tiers (`RECUL`), et les coups des autres joueurs ne secouent plus ta caméra (seuls tes impacts, prédits
  par `FrappeLocale`, le font). Géode, fracas, onde et minerai rare gardent leur force.
- **Touche P** (08/12) : ouvre / ferme le panneau. Panneau ouvert, la souris est libérée (`Curseur.liberer("Parametres")`).
- **Souris libre en 1re personne** (08/12) : en vue à la première personne, Roblox recentre la souris à chaque image et
  la souris faisait tourner la tête même caméra déverrouillée. `CameraVisee.client` montre alors un bouton invisible
  `Modal = true` (ScreenGui « CurseurModal ») dès que la souris doit être libre (caméra libre via `Curseur`, ou Alt
  tenu) : c'est le seul moyen Roblox de libérer le curseur en 1re personne. Caméra libre (touche C) en 1re personne
  (mine privée, zoom à fond) : la souris est aussi un curseur en permanence ; clic droit tenu pour regarder autour.

| Fichier | Rôle |
|---|---|
| `src/client/ParametresEcran.client.lua` | Bouton et panneau. |
| `src/client/Reglages.lua` | Applique les réglages (SoundGroup « Musique », effets coupés, facteur des secousses) ; `Reglages.vfx()`, `Reglages.musique()`, `Reglages.secousses()`, `Reglages.facteurSecousse()`, `Reglages.changer()`. |
| `src/server/Parametres.server.lua` | Sauvegarde dans le profil (`faits.ParamVFX`, `faits.ParamMusique`, `faits.ParamSecousses` : pas de changement de format), attributs du joueur au chargement. |

### Refonte de l'économie (phase 2b)

- **Usure et réparation retirées (08/12)** : les pioches et les épées ne s'abîment plus jamais, plus de réparation chez
  Liesel ni chez Brom (choix « Réparer » retirés du dialogue, `OutilsAtelier.server.lua` et la plaque « Pioche 87 % »
  `OutilsEtat.client.lua` supprimés). La récompense « Outils remis à neuf » du Passe du Mineur devient un boost de vente
  de 15 min. Le passe Robux **Outils renforcés** (usure ÷2) est retiré de la boutique : à mettre hors vente sur le Creator Hub.
- **Améliorations retirées (02/12)** : ni les épées ni les pioches ne s'améliorent plus. Un outil déjà amélioré garde son
  bonus (+8 % de force par niveau) et son « +n » dans le nom (`src/server/UsureOutils.lua`, attribut joueur `MultPioche`).
- **Dialogue de Brom et Liesel** (`src/client/DialoguePNJ.lua`, 02/12) : parler à Brom ou à Liesel (E / X / toucher) ouvre une
  bulle façon guide (portrait 3D, nom, texte qui s'écrit, réplique tirée au hasard) puis des choix : Brom « Forger » (ouvre la
  forge) · « Non, rien, c'est bon » ; Liesel « Acheter une pioche » (ouvre la boutique) · « Non, rien, c'est bon ».
  Souris / tactile, manette (premier choix sélectionné, B = rien), clavier 1-4, Échap = rien ; on s'éloigne = fermé.
- Données : `profil.outils` (`Donnees.lua`), seul le niveau `n` est encore lu.

### Refonte de l'économie (phase 3a : plaisir et retour quotidien)

- **Début de partie plus rapide** : Pioche de Silex 150 → **80** (les 2 premières quêtes de la Guilde la paient, ≈ 5 min),
  Cuivre 600 → **450**, sac de départ **50** places. La grotte −50 m garde ses mobs d'origine (grotte d'apprentissage) :
  le renfort ×1,6 PV / ×1,4 dégâts commence à −100 m.
- **Pièce unique du jeu (18/12)** : `UI.IMAGE_PIECE` / `UI.imagePiece` (InterfaceMine), une seule pièce d'or à la couronne découpée de la maquette du cadeau du jour (`assets/jour/piece_seule.png`). Bourse sous la Force et des boutiques, `IconesCarnet.piece`, pluie de pièces, pièces du marchand et des coffres l'utilisent. Les montants (`IconesCarnet.tas`) utilisent la poignée, la bourse et le coffre de la boutique.
- **Récompense quotidienne** (`Quotidien.server.lua` + `Retention.client.lua`) : série de 7 jours (un jour manqué = retour au
  jour 1), fenêtre à la connexion avec calendrier, bouton « Cadeau du jour » tant qu'elle n'est pas prise. Montant (18/12) = 12 / 25 / 40 /
  55 / 80 / 110 / 200 min de gains du palier de la meilleure pioche possédée (utile du début à la fin) ; jours 3 et 7 : vente ×2
  pendant 10 / 30 min. Données : `profil.quotidien`.
  Fenêtre (18/12) : c'est l'image de la maquette (`assets/jour`, découpée par `decoupe_jour.py`, importée sous LaFamé), textes, icônes et montants réécrits par-dessus ; bouton « Récupérer » qui grossit au survol, s'enfonce au clic et pulse quand le cadeau attend. Icônes des jours : poignée, poignée, bourse, bourse, coffre, coffre, montagne de pièces (images de la boutique).
  Depuis le 04/12 : le bouton « Cadeau du jour » reste toujours dans le rail (« PRÊT ! » + pastille rouge, sinon le compte
  à rebours jusqu'à 0 h UTC) ; la fenêtre s'ouvre à tout moment pour voir les jours à venir (carte « DEMAIN » en or,
  bouton « PROCHAIN DANS 5:12:03 »).
- **Récompenses** (`Recompenses.client.lua`) : le pop-up s'ouvre trois minutes après la connexion,
  une fois par partie et seulement tant que les pièces n'ont pas été prises (12/12) ; une fenêtre ouverte libère toujours
  la souris, même en 1re personne dans sa mine (filet `CameraViseeCurseur` en fin d'image). « RÉCUPÉRER MES
  PIÈCES » crédite 400 pièces une fois par profil (200 avant le 17/12). Fenêtre refaite le 08/12 : rayons dorés qui tournent, pile de
  pièces qui flotte (la grosse pièce tourne), étiquette « GRATUIT », étincelles, gros « +400 » doré, bouton vert qui bat,
  pluie de pièces à la réclamation. Depuis le 18/12, le bouton reste fermé (« 🔒 FAIS LES 2 ÉTAPES ») tant que les deux
  étapes ne sont pas cochées : « Aimer le jeu » (indique où voter ; un jeu Roblox ne peut pas vérifier un J'aime, l'étape se
  coche après le clic) et « Rejoindre le groupe » (fenêtre Roblox `GroupService:PromptJoinAsync`, groupe LaFamé
  `Recompenses.GROUPE`). Le serveur refuse (« groupe ») tant que le joueur n'est pas dans le groupe.
  Si « Cadeau du jour » est ouvert ou attend la fin du guide
  de découverte, le bonus de connexion attend la fermeture de cette fenêtre.
  Habillage du 17/12 d'après la maquette ChatGPT : cadre en bois doré, ruban « RÉCOMPENSE », croix rouge, pile de
  pièces et boutons découpés dans une seule image (`assets/recompense/planche_recompense.png`, faite par
  `outils/recompense/planche_recompense.py`, importée au nom du groupe ; numéro dans `IMAGE`, positions dans `PLANCHE`).
- **Boosts** (`Boosts.lua`) : boosts temporaires sauvegardés (`profil.boosts`, le temps continue hors ligne) ; « vente » ×2 chez
  Gaspard (`Marchand.server.lua`). Servira aussi aux produits Robux.
  Affichage (04/12, `BonusActifs.client.lua`) : en bas à droite, un médaillon par bonus actif (logo dessiné « vente ×2 »,
  halo qui respire, compte à rebours blanc cerné de noir) ; plusieurs bonus s'empilent de bas en haut. Nouveau bonus : une
  ligne dans `BONUS`.

### Refonte de l'économie (phase 3b : carnet saisonnier, « Passe de combat du Mineur »)

Depuis le 04/12, le carnet s'appelle **Passe de combat du Mineur** pour les joueurs (bouton « PASSE DU MINEUR · NIV n »,
fenêtre, avis, guide, offre Robux « Voie dorée du Passe du Mineur »). Les noms internes (`Carnet`, `CarnetNiveau`…) ne changent pas.

- **Saisons de 28 jours** (`Partage/CarnetSaison.lua`) : la saison 1 « Les Veines d'Ambre » a commencé le lundi 23 novembre 2026
  à 0 h UTC, les suivantes s'enchaînent seules (5 noms qui tournent). Nouvelle saison = carnet remis à zéro, et les récompenses
  non récupérées sont perdues : le compte à rebours pousse à revenir.
- **XP de carnet** à chaque action : minerai cassé 1 (Charbon) à 7 (Néantite) selon son prix, mob 4, boss 60, contrat de la
  Guilde 40, quête d'histoire ou du Pic Doré 80, objet forgé 25, pioche achetée 30, expédition 20 (+1 par 10 m), poisson 8,
  cadeau du jour 50. **30 niveaux** : de 100 à 325 XP par niveau jusqu'au niveau 10, puis de 350 à 470 XP par niveau du niveau 11 au niveau 30.
  Il faut 10 500 XP au total, soit environ 17 h 30 à 600 XP/h.
- **Deux voies de récompenses** par niveau : **libre** (gratuite) et **dorée** (achat Robux en phase 4, verrouillée 🔒 en
  attendant, déjà visible pour donner envie). Genres : pièces (minutes de gains au palier de la meilleure pioche, comme le
  cadeau du jour), minerais pour la **prochaine pioche à acheter** (20 à 60 % de ce qu'elle demande), vente ×2 de 10 à 45 min,
  remise à neuf de tous les outils. Grands paliers 10, 20, 30. La voie libre rapporte ≈ 5 h de gains de pièces sur la saison.
- Serveur : `Carnet.lua` (logique, `Carnet.gagner(joueur, xp)`) et `CarnetJeu.server.lua` (sources d'XP, remote
  `CarnetAction`). Nouveaux signaux : `ServerStorage.MobVaincu` (posé par `MobsGrotte.lua`), genre « quete » sur
  `QueteEvenement` (posé par `Quetes.server.lua` au rendu). `UsureOutils.reparerTout`, `Pioches.gainsMinutes` (partagé avec le
  cadeau du jour). Données : `profil.carnet = {saison, xp, libre, dore, premium}`.
- Client (`Carnet.client.lua`) : bouton « CARNET · NIV n » sous le bouton du sac (barre d'XP, pastille rouge des récompenses en
  attente) ; le cadeau du jour et la pastille de boost passent dessous (le chat Roblox couvrait le haut à gauche), fenêtre avec les 30 paliers défilants, « Tout récupérer »,
  avis et célébration au passage de niveau. Échap ferme.
- Habillage (30/11, client seul) : médaillon du niveau à rayons tournants, barre d'XP rivetée à reflet, voie dorée qui brille (bande d'or, reflet qui balaie, étincelles, liseré tournant), rail des niveaux et colonne du niveau en cours éclairée. Logos dessinés en Frames dans `IconesCarnet.lua` (pièce gravée, tas de pièces selon le montant, vente ×2, enclume, cadenas, sceau), minerais en 3D (`IconesObjets`). États prêt (halo qui pulse), verrouillé (voile + cadenas), récupéré (sceau) ; pièces qui volent vers le médaillon à la récupération. Cliquer une carte prête récupère tout, une carte dorée verrouillée propose l'achat.
- Refonte du 17/12 (client seul) : la fenêtre **est l'image de la maquette**, découpée par `assets/passe/decoupe.py` (fond en deux moitiés de 821 px + feuille de cases/onglets en 9 tranches, importés sous LaFamé ; ids en haut du bloc Fenêtre de `Carnet.client.lua`). Textes et chiffres réécrits par-dessus (traduits), zones cliquables invisibles sur les boutons de l'image. 10 niveaux visibles à la fois, voie dorée en haut, gratuite en bas, légende « Récupéré ». Récompenses et règles inchangées. Pour changer l'habillage : modifier l'image, relancer le script, réimporter et remplacer les ids. Depuis le 19/12 : bois des titres redessiné et encart « Prêt / Récupérer » retiré par `outils/interface/repare_bois.py` (fonds `_v2`, aussi pour `assets/jour`, dont le cadre du titre est fermé en haut). Titres courbés par `UI.courber` (InterfaceMine) : une lettre à la fois, suit la planche et la traduction.
- Montants du 18/12 : les paliers de pièces suivent `CarnetSaison.minutesPieces(n)` = 10 min de gains au niveau 1, +2 min par niveau, ×2 aux grands paliers 10/20/30, ×1,5 sur la voie dorée (les minerais valent pareil en repli). Plus de montants qui montent et descendent d'un niveau à l'autre.
- Tests Studio : `game.ServerStorage.CarnetAPI:Invoke("xp", game.Players.TonNom, 500)`, aussi `"premium"` et `"reset"`.

### Refonte de l'économie (phase 3c : renaissance)

- **Renaître** (`Partage/Renaissance.lua`, `Renaissance.server.lua`, `Renaissance.client.lua`) : invite « Renaître » (E) au
  pied de la statue du roi des mineurs (avenue de la gare). Il faut posséder la **pioche Légende**. Fenêtre « Tu perds / Tu
  gardes / Tu gagnes », bouton à confirmer par un second clic.
- **Perdu** : pièces, pioches (retour au Bois), minerais du sac, agrandissements du sac, améliorations des pioches.
  **Gardé** : équipement forgé et épées, quêtes et rang de la Guilde, carnet de saison, carnet de pêche, fragments, arène.
- **Gagné** : **+10 % sur les ventes chez Gaspard par renaissance, à vie** (10 renaissances au plus, +100 %), cumulé au bonus
  de la Guilde puis multiplié par le boost de vente ; rang affiché dans la colonne « Renaissance » du classement et titre
  « Renaissance I … X ». Attributs joueur `BonusRenaissance` (%) et `Renaissances`. Données : `profil.renaissances`.
- Le comptoir de Gaspard (`Marchand.client.lua`) affiche maintenant les prix avec tous les bonus (Guilde, renaissance, vente ×2).
- **Écran** (redessiné le 12/12, pas encore vu en jeu) : autel central violet (pioche de Légende en 3D, rayons, titre à gagner,
  bonus avant > après, dix losanges de rang), panneau rouge « Tu perds » à gauche, vert « Tu gardes » à droite, une icône 3D
  par ligne (`IconesObjets`, construites à la première ouverture). Animations coupées si effets ou mouvements réduits.
- Tests Studio : `game.ServerStorage.RenaissanceAPI:Invoke("legende", joueur)` (donne la pioche Légende), `"statue"`
  (téléporte à la statue), `"reset"`.

### Refonte de l'économie (phase 4 : Robux)

- **Catalogue** (`Partage/OffresRobux.lua`) : chaque offre a l'`id` de son passe ou produit sur le Creator Hub (les 17 créés le
  05/12 dans l'expérience « Jeu mine » de la communauté Jeu Mine Studio ; `id = 0` = affichée mais « Bientôt disponible ») et
  son `prix` en Robux. Changer un prix : le modifier sur le Creator Hub **et** dans ce fichier (tarification gérée désactivée,
  pour que le prix affiché en jeu soit celui payé).
- **Passes, à vie** (attribut joueur `Pass<cle>`) : **Mineur VIP** 399 (+20 % de ventes, +25 % d'XP de carnet), **Grand sac** 249
  (sac ×1,5, `Donnees.capaciteSac`), **Vente à distance** 299 (bouton « VENDRE LE SAC » à côté du sac), ~~Outils renforcés~~ (retiré le 08/12 : plus d'usure).
- **Produits** : Vente ×2 30 min (49) et 2 h (149) ; Bourse / Coffre / Trésor de pièces (79 / 249 / 699 = 30 min / 2 h / 7 h de
  gains au palier de la meilleure pioche) ; **Voie dorée du carnet** (499, pour la saison ; bouton « DÉBLOQUER LA VOIE DORÉE »
  dans le carnet) ; **Seconde chance** (39) : après une mort en grotte, un panneau propose pendant 30 s de racheter les minerais
  perdus (`ServerStorage.ButinPerdu`, posé par `Grottes.server.lua`), **seulement si la réapparition n'a pas été proposée**
  pour cette mort : une seule offre payante par mort (05/12).
  **Réapparition** (49, 05/12) : mort pendant une expédition, la réapparition au village attend 15 s (attribut
  `OffreReapparition`, retenu par `ApparitionMineur.server.lua`). Panneau `ReapparitionGrotte.client.lua` : « RÉAPPARAÎTRE
  ICI » (le joueur revient au point d'apparition de la grotte le plus proche de sa mort, expédition et butin gardés ;
  `ServerStorage.ReanimerGrotte` dans `Grottes.server.lua`) ou « RETOUR AU VILLAGE ». Lancer l'achat prolonge l'offre de
  30 s une fois ; un achat qui arrive trop tard est compensé en pièces. Test Studio :
  `game.ServerStorage.RobuxAPI:Invoke("produit", joueur, "Reapparition")` pendant le panneau.
- **Sécurité des achats** (`Robux.server.lua`) : `ProcessReceipt` note le `PurchaseId` dans `profil.recus` avant de confirmer et
  force la sauvegarde (`Donnees.sauvegarderMaintenant`) : un achat n'est jamais donné deux fois ni perdu. Passes vérifiés à la
  connexion (`UserOwnsGamePassAsync`), après un achat et à l'ouverture de la boutique (au plus toutes les 30 s : un passe acheté
  sur la page du jeu pendant qu'on joue est reconnu sans revenir).
- **Effets des passes** : constantes `BONUS_VENTE_VIP`, `BONUS_XP_VIP`, `MULT_SAC` d'`OffresRobux`, lues par tous
  les scripts concernés (ne plus écrire les valeurs en dur).
- **Boost de vente + bénédiction du serveur** : leurs bonus **s'additionnent** (`OffresRobux.multVente` : ×2 perso et ×2 serveur
  → ×3, plafond `MULT_VENTE_MAX` ×4), même calcul au serveur (`Boosts.mult`) et au client (Marchand, ObjectifPioche).
- Client (`BoutiqueRobux.client.lua`) : bouton « BOUTIQUE » à côté du carnet, fenêtre « Avantages à vie » / « Offres ». Les
  cartes « Vente ×2 », « Bénédiction » et « Fête royale » montrent le bonus en cours et son temps restant (acheter prolonge).
- **Icônes des offres** (`IconesOffres.lua`, 05/12) : une seule source pour le dessin de chaque offre (vitrine : fond teinté, halo,
  rayons dorés, socle, dessin IconesCarnet ou vrai modèle 3D). Utilisée par les cartes de la boutique, les boutons « Cor de guerre » /
  « Butin +50 % » (`OffresCollectives`) et le panneau de réapparition, **et** pour les images des 17 passes et produits du Creator Hub
  (fenêtre d'achat Roblox = même dessin que le HUD). Images dans `assets/offres/<cle>.png` (512 × 512). Les refaire après un changement
  de dessin : en Play (Studio), barre de commande côté client
  `require(game.Players.LocalPlayer.PlayerScripts.Jeu.IconesOffres).rendu("FeteRoyale", 1)` (image de 900 px sur fond vert,
  `rendu(nil)` pour la retirer), capture avec `outils/icones-offres/rafale.ps1`, recadrage avec `trier.py`, puis import sur la page
  « Paramètres de base » de l'offre sur le Creator Hub. Les offres au même dessin portent une pastille (`pastille` dans
  `IconesOffres.lua`) : « 30 MIN » / « 2 H » sur les boosts, « ×1,5 » sur la Bénédiction (images refaites le 05/12).
- Tests Studio : `game.ServerStorage.RobuxAPI:Invoke("pass", joueur, "VIP")`, `:Invoke("produit", joueur, "PiecesM")`,
  `:Invoke("butin", joueur)` (simule une mort en grotte).
- Suite : calibrage en jouant à 4 (phase 5).

### Refonte de la boutique Robux (07/12)

- **Onglets à gauche** (`BoutiqueRobux.client.lua`) : À la une, Skins (pastille « NEW » qui pulse), Code, Avantages, Offres,
  Serveur, Mécènes. Un clic fait défiler la liste jusqu'à la section ; l'onglet actif (fond or, flèche) suit le défilement.
  Sur téléphone (rail < 120 px) : icônes seules.
- **« À LA UNE »** (`BoutiqueALaUne.lua`) : grand carrousel en tête (skins exclusifs avec le katana 3D qui tourne, Mineur VIP,
  Trésor de pièces, Fête royale, Voie dorée). Fond teinté, rayons qui tournent, vitrine qui se balance, pastille d'accroche,
  gros bouton prix (ou « DÉCOUVRIR » vers les skins). Défile seul toutes les 6 s (pause au survol), flèches et points.
- **Badges** sur les cartes (`BADGES`) : POPULAIRE (VIP), MEILLEURE VALEUR (Trésor), INDISPENSABLE (Grand sac), PETIT PRIX
  (Vente ×2 30 min), ÉPIQUE (Fête royale), SAISON (Voie dorée).
- Nouvel ordre : à la une, skins + code secret, avantages à vie, offres, pour tout le serveur, mécènes. Paillettes dorées qui
  montent en fond. Visuel seulement : prix et achats inchangés (le serveur décide).
- **Offres en vrai 3D** (`ModelesOffres.lua`, genre « offre » d'`IconesObjets`, utilisé par `IconesOffres.dessiner`) : couronne royale
  (VIP), grand sac de cuir qui déborde d'or, caisse + portail bleu (vente à distance), enclume et lingot chauffé (outils), éclair
  de cristal et sablier (boosts), bourse / coffre ouvert / montagne de trésor (pièces S, M, L), livre relié d'or (voie dorée),
  couronne sur halo (bénédiction), pluie de pièces, couronne et feux d'artifice (fête royale). Métal, cuir, bois, verre et néon,
  qui tournent dans la vitrine. Vitrines plus sombres avec un faisceau de lumière ; cartes en pierre sombre.

### Boutique : nouvel habillage (16/12)

D'après la maquette d'Owen (`assets/boutique/maquette_boutique.webp`), sans le fond étoilé et sans le mot « Robux » :
- **Fenêtre** (`CadreBoutique.lua`, 20/12) : cadre et planche du titre « Boutique » dans le style du cadeau du jour, en violet et
  or, cristaux d'améthyste tenus au cadre, fond en planches de bois (`assets/boutique/fond_bois.png`, fait par
  `outils/boutique/cadre/bois.py`), croix rouge ronde cerclée d'or. Planche d'images
  `assets/boutique/cadre_boutique.png` (faite par `outils/boutique/cadre/planche.html`), importée sous LaFamé ; si `IMAGE` est vide,
  l'ancien cadre doré à gemmes revient. Onglets violets à liseré doré (l'actif est doré) avec les icônes de la maquette :
  À la une, Pièces d'or, Runes (pastilles « NOUVEAU »), Skins, Code, Avantages, Offres, Serveur, Mécènes.
  Logo et titres de rubrique dans la police des diapos (LuckiestGuy, première lettre en majuscule), or vif
  (`CadreBoutique.dorer`), sur une petite planche violette qui s'allonge avec le texte.
  De chaque côté, un motif or et améthyste (`assets/boutique/motif_titre.png`, fait par `outils/boutique/cadre/motif.html`),
  raccourci ou masqué quand la place manque. Sur téléphone, la colonne de gauche garde icône et nom, et défile au doigt.
- **Cartes** brunes à liseré doré : icône de la planche qui flotte sur une lueur, nom, lignes, bouton prix vert cerclé d'or,
  ruban d'accroche (MEILLEURE VALEUR, POPULAIRE…). Le Grand sac a l'icône de la bourse.
- **À la une** (`BoutiqueALaUne.lua`) : 3 diapos (Trésor de pièces, Rune Divine, Skins exclusifs). Les flèches et les points font
  glisser la diapo sur le côté, l'icône de la nouvelle rebondit ; défile seul toutes les 6 s (pause au survol).
- **Pièces d'or** : 5 paquets, de la Poignée de pièces (49) à la Montagne d'or (1 499). Le gain réel à ton niveau
  s'affiche en gros (« +4 200 »), avec en dessous « pièces · 15 min de gains ». Même chose sur la diapo À la une.
- **Cartes** : proportion fixe (`UIAspectRatioConstraint` sur chaque grille), les lignes de texte restent au-dessus du bouton
  prix quelle que soit la taille de l'écran.
- **Runes** : rune Divine au choix (799) : on choisit le pouvoir (Force, Vente, Chance, Bourse), elle arrive dans le sac.
  **Tours gratuits chez Balthazar** : 1 ou 5 tours par tirage (Argile 25 / 99, Cuivre 59 / 239, Argent 149 / 599, Or 349 / 1 399).
  Un tour gratuit est utilisé avant les pièces (« GRATUIT ×n » dans « Choisis ton tirage »), gardé dans le profil (`runes.tours`).
  Cachés là où Roblox interdit les achats au hasard (attribut joueur `TiragesRestreints`).
- **Images** : planche `assets/boutique/planche_boutique.png` (faite par `outils/boutique/planche_boutique.py`, importée au nom
  du groupe, `ImagesBoutique.IMAGE`) : icônes des offres et des onglets, lueur.
- **Produits Robux** : PiecesXS, PiecesXL, RuneDivine et les 8 « Tours… » créés sur le Creator Hub le 16/12 (prix fixes,
  tarification gérée désactivée comme les autres), numéros dans `OffresRobux.lua`.

### Panoplies Robux et code secret (07/12)

Trois tenues complètes (casque, plastron, jambières, arme) vendues **uniquement en Robux**, en pack ou pièce par pièce.
Catalogue : `src/partage/Panoplies.lua` ; modèles : `ArmuresVoxels/<Type><Cle>` et `ArmesVoxels/Epee<Cle>` (générés par
`blender/armes/panoplie_assassin.py`, `panoplie_lion.py`, `panoplie_samourai.py`, aperçus dans `previews/armes/panoplies/`).

| Panoplie | Pack | Casque | Plastron | Jambières | Arme |
|---|---|---|---|---|---|
| **Tenue de l'Assassin** (Légendaire) | 499 | 105 déf · 149 | 170 · 199 | 135 · 149 | Dague 600 dégâts · 179 |
| **Armure du Général-lion** (Mythique) | 799 | 110 · 229 | 180 · 299 | 140 · 229 | Lames jumelles 700 · 279 (une dans chaque main) |
| **Armure du Samouraï** (Divin) | 1 199 | 115 · 349 | 190 · 449 | 145 · 349 | Katana 800 · 399 |

- Achats : **Developer Products** (genre panoplie dans `Robux.server.lua`, même reçu sûr que les autres produits). Les 15
  produits (3 packs + 12 pièces) ont été créés sur le Creator Hub le 07/12 (tarification gérée désactivée, sans image pour
  l'instant) ; leurs `id` sont dans `Panoplies.lua`. Garder le même prix que sur le Creator Hub.
- Une pièce obtenue est **permanente** : fait `pn<cle><type>` dans le profil, gardée après une renaissance, refusée par Gaspard
  (pas de minerais), redonnée à la connexion si elle manque au coffre (coffre plein au moment de l'achat).
- Général-lion : `Epee.server.lua` soude une seconde lame (avec traînée) à la main gauche quand l'épée est en main ;
  `EpeeAnimation.client.lua` avance les deux lames devant le torse à la même hauteur à l'arrêt et en marchant. En sprint, les lames reprennent leur tenue de course symétrique. Le bras gauche rejoue chaque coup en miroir.
- Boutique : section « SKINS EXCLUSIFS » sous les offres (`src/client/BoutiquePanoplies.lua`) : mannequin 3D qui tourne,
  rareté, défense et dégâts, 4 pièces à l'unité et pack complet avec l'économie affichée.
- **Code secret** : champ sous les panoplies. Un code valide offre une panoplie complète, une fois par compte (fait
  `code<CODE>`), 6 essais par minute. Les codes sont dans la table `CODES` de `Robux.server.lua` (jamais envoyés au client).
  Codes de pièces (08/12, table `CODES_PIECES`) : même règle d'une fois par compte, les pièces sont ajoutées directement.
- Tests Studio : `game.ServerStorage.RobuxAPI:Invoke("panoplie", joueur, "Samourai")`.

### Mode tournage pour la vidéo (21/12)

Code secret **`TOURNAGE`** (champ « Code secret » de la boutique) : active ou coupe le mode tournage, **seulement pour
l'équipe du jeu** (rang ≥ 254 dans le groupe, comme `equipeDuJeu` de `Robux.server.lua`) ou en Studio. Pour les autres,
le code « n'existe pas ». Attribut joueur `ModeTournage`, jamais sauvegardé, aucun avantage de jeu.
- `src/client/Tournage.client.lua` : panneau (**M**), cacher toute l'interface (**V**), **Plans du village** (**N** : survol,
  orbites autour de Margot, Gaspard, Liesel, Brom, Balthazar, porte des boss, grue finale, fondus au noir ; table `PLANS`),
  caméra libre / drone (**L** : Z/W S Q/A D, Espace/E, Ctrl/C, clic droit pour tourner, molette = vitesse, Maj = lent),
  points de passage (**T**) et travelling fluide entre eux (**Y**, Retour arrière efface). Chaque point est écrit dans la
  console (F9) pour pouvoir le recopier dans `PLANS`.
- `src/server/Tournage.server.lua` : téléports vers la place, les PNJ, la gare et la porte des boss (vérifiés côté serveur).
- Panneau › **BOSS** (22/12) : un bouton par boss du village lance tout de suite son départ (chargement, entrée en scène
  caméra figée, combat) pour soi et les joueurs déjà dans le cercle, sans attendre le compte à rebours ; « Arrêter le
  combat » le termine (échec, sans récompense) pour refaire une prise. Côté serveur : `BindableFunction`
  `ServerStorage.BossTournage` de `BossVillage.server.lua`, appelée seulement par `Tournage.server.lua`.

### Offres collectives (05/12, phase 1 du plan de monétisation)

Un joueur paie, tout le serveur (ou son groupe) en profite, et l'acheteur est annoncé à tous. Plan complet : note
« Plan de monétisation v2 » du coffre. Serveur : `src/server/Collectif.lua` (appelé par `Robux.server.lua`) ; client :
`src/client/OffresCollectives.client.lua`. Les 5 produits sont dans `OffresRobux.lua` (identifiants créés sur le Creator Hub le 05/12).

| Offre | Prix | Effet |
|---|---|---|
| **Bénédiction du roi** | 199 | Ventes ×1,5 pour **tout le serveur** pendant 15 min (`Boosts.benir` : attributs de workspace `BenedictionMult`, `BenedictionFin`, `BenedictionPar`, bonus additionné au boost personnel (×2 + ×2 = ×3) ; médaillon couronne en bas à droite chez tous) |
| **Pluie d'or** | 299 | 60 s de pièces qui tombent autour de **chaque** joueur (15 vagues de 5) ; on les ramasse en passant dessus. Chacun gagne ≈ 6 min de gains à son palier (`PLUIE_MINUTES`). Pièces dessinées par le client, chaque ramassage revérifié par le serveur (distance 12 studs, 30 s, une fois) |
| **Fête royale** | 999 | Ventes ×2 pour tous pendant 30 min + feux d'artifice au-dessus du village pendant 45 s (surface seulement) + **statue dorée de l'acheteur** sur la place pendant 30 min (`STATUE_POSITION` dans `Collectif.lua`) |
| **Butin du groupe** | 79 | +50 % de minerais en moyenne pour toute l'expédition (`Grottes.server` « ButinGroupe » → attribut `BonusButin` du modèle de grotte, lu par `Minerais.server`). Bouton à droite pendant une expédition, puis rappel « offert par … » |
| **Cor de guerre** | 99 | +25 % sur le pot du boss du village pour toute l'arène, cumulable jusqu'à +100 % (`BossVillage.server` « CorDeGuerre » → attribut `BonusPot`, remis à zéro à la fin du combat). Bouton à droite près du cercle dans les 2 dernières minutes, ou dans l'arène |

- **Annonce** en haut de l'écran (portrait, « X offre … », bouton **MERCI !**) ; l'acheteur voit les remerciements arriver.
- Une Bénédiction achetée pendant une autre prolonge la durée et garde le plus fort multiplicateur. Butin et Cor sont
  revérifiés avant d'ouvrir l'achat ; s'ils deviennent impossibles avant le reçu (expédition finie, combat terminé),
  l'acheteur reçoit 15 min de gains en pièces.
- **Mécènes** (`src/server/Mecenes.lua`) : chaque achat Robux ajoute son prix au cumul du joueur (`profil.faits.robux`, futur
  rang de mécène) et à deux classements (OrderedDataStore : semaine du lundi 0 h UTC, et de tous les temps). Section
  « MÉCÈNES DU ROYAUME » au bas de la boutique. Dans Studio, classements en mémoire (rien n'est écrit). Classements relus en
  tâche de fond (toutes les 60 s et 3 s après un achat) : la boutique ne les attend jamais. Un passe compte une fois (fait
  `mecene<cle>`), même acheté hors du jeu ; le propriétaire et les admins de la communauté ne sont pas comptés.
- Tests Studio : `game.ServerStorage.RobuxAPI:Invoke("produit", joueur, "Benediction")` (aussi `PluieOr`, `FeteRoyale`,
  `CorDeGuerre` près d'un combat, `ButinGroupe` pendant une expédition).

### Refonte de l'économie (phase 5 : calibrage, première passe théorique)

`outils/SimulationEconomie.ps1` compte maintenant le cadeau du jour, le carnet (voies libre et dorée), la renaissance et le VIP.
Heures de jeu jusqu'à la pioche Légende (modèle à recaler avec des mesures en jeu) :

| Profil | Heures | Jours |
|---|---|---|
| Gratuit, 1 h/jour | 72 | 72 |
| Gratuit, 3 h/jour | 94 | 31 |
| Gratuit, 1 h/jour, Renaissance I | 68 | 68 |
| VIP + voie dorée, 1 h/jour | 52 | 52 |
| VIP + voie dorée + vente ×2 1 h/semaine, 1 h/jour | 49 | 49 |

Le joueur qui revient chaque jour est très récompensé (le cadeau du jour vaut +37 % à 1 h/jour) ; payer fait gagner environ
30 % de temps sans rien rendre impossible pour les autres. Reste à mesurer les vrais gains par heure en jouant à 4.

### Rééquilibrage du début et optimisation (après la session à 4)

- **Constat** : 10 minutes de jeu sans rien pouvoir acheter. Avec la pioche en bois, un minerai de la 1re couche valait
  ≈ 1,5 pièce : la Pioche de Silex (80) demandait plus d'un sac plein.
- **Début plus rapide, fin inchangée** : minerais des premières couches ×2,5 à ×3 (Charbon 3, Soufre 5, Quartz 8, Argent 14,
  Obsidienne 18, Givrite 20 … Néantite 65 inchangée) ; pioches Silex **40**, Cuivre **220** (+6 Quartz), Fer **800** (+8 Argent),
  Quartz **2 500** (+25 Quartz, +6 Obsidienne), Givre **7 000**, la suite inchangée ; sac 70 places pour **120**, 100 pour 700,
  140 pour 3 500… ; améliorations de la pioche en bois 15 / 40 / 90 / 200 / 400 ; réparations Silex 15, Cuivre 40, Fer 90.
  Simulateur : Silex ≈ 1 min, Cuivre +4 min, Fer +11 min, Quartz +25 min, puis de plus en plus long (Légende ≈ 100 h).
  `Pioches.GAINS_HEURE` recalé (cadeau du jour et carnet suivent).
- **Minage sans lag** (`PiocheBraise.server.lua` / `.client.lua`) : chaque coup créait côté serveur 10 pièces physiques, une
  onde, des particules, une lumière, des sons et une surbrillance (Highlight) par minerai, répliqués à tous. Le serveur
  n'envoie plus qu'un petit message aux joueurs à moins de 160 studs ; chaque client fabrique l'effet chez lui (40 éclats au plus
  en même temps, une seule surbrillance réutilisée).
- **Spawn plus fluide** (mesuré avec « Activité du script ») : `Fontaine` 6 % → 1,8 % (rien au-delà de 110 studs, 30 im/s,
  BulkMoveTo), `AnimationsNains` 5,8 % → 2,7 % (nains à plus de 35 studs mis à jour 1 image sur 3), `Animations` 4,7 % → 1,6 %
  (PNJ et objets à 30 im/s, figés au-delà de 120 studs, lanternes à 12 im/s), `Oiseaux` 1,6 % → 0,7 % (30 im/s).

### Guide de découverte, rail du HUD et style nain

- **Guide de découverte** (`Partage/Guide.lua`, `Guide.server.lua`, `Guide.client.lua`) : petites scènes façon cinématique
  (bandes noires, portrait 3D d'un nain du village, texte qui s'écrit, « Continuer » d'un clic, d'un toucher ou Espace / E)
  jouées **une seule fois**, à la découverte : arrivée (Margot), 1er minerai et sac plein (Gaspard), outil
  usé (Liesel), 1er niveau de carnet (Margot), 1re grotte (Brom) ; plus aucun message à l'obtention d'une pioche. Panneau
  compact (680 px de large au plus), texte en taille fixe (26, 20 sur téléphone). Les scènes vues sont sauvegardées
  (`profil.guide`, attribut `GuideVu`) : relancer le jeu ne rejoue rien. Pendant une scène (attribut local `GuideActif`), la
  fenêtre du cadeau du jour attend ; une scène attend aussi qu'aucune autre fenêtre ne soit ouverte.
- **Tutoriel guidé** (refonte du 08/12 · étapes et minerais : `Partage/TutoParcours.lua` ; progression validée et
  sauvegardée par le serveur : `ParcoursTuto.lua`, démarré par `Tutoriel.server.lua` ; guidage : `Tutoriel.client.lua` ;
  focus des fenêtres : `Focus.lua`) : avant tout, **cinématique d'arrivée** de 12 s, ou ≈ 4 s sur téléphone et tablette (seulement le
  ramassage de la pioche) (`CinematiqueArrivee.lua`, nouveaux joueurs seulement, passée d'un seul appui, bandes noires + musique douce) : un double local du joueur arrive lentement par le pont du sud en regardant autour de lui,
  trouve sa pioche de départ couchée au milieu du pont (lueur dorée), s'accroupit, la saisit par le manche et la lève (éclat de lumière + son) ; 5 plans
  (large au-dessus de la rivière, trajet testé pour qu'aucune maison ne cache la vue ; caméra basse dans le dos, gros plan sur la pioche, face, plan tournant) ; le joueur reprend sur le pont.
  **Rocher d'accueil (10/12, contre la perte de 48 % entre « Arrivée » et « Premier minerai » dans Analytics › Funnels)** :
  juste après la cinématique, un rocher de charbon (3 PV) apparaît à 7 studs devant le joueur (`ParcoursTuto` : RemoteEvent
  `TutoRocher` demandé par le client, filet serveur au bout de 30 s, rapproché si le joueur s'éloigne de plus de 60 studs ;
  dossier `workspace.RochersAccueil`, rocher privé `Proprietaire` caché aux autres joueurs par `Tutoriel.client`). Étape
  1/11 « Casse le rocher ! » (contour orange + flèches). Le casser (n'importe quel minerai compte) note
  `profil.faits.tutoRocher` (attribut `TutoRocher`), puis Margot accueille le joueur en **une seule réplique** et l'étape
  « intro » passe au minage. Le wagon fait aussi le **trajet direct** (fondu + téléportation) pendant le tuto. But :
  premier coup de pioche en moins de 30 s après l'arrivée.
  Puis 0 accueil de Margot (scène `tutoIntro`, une phrase : « Super coup de pioche ! Suis les flèches dorées ! »), 1 flèches
  jusqu'au wagonnet de la gare (contour + « ! », effacés dès que le joueur a utilisé l'objet ; le « ! » suivant apparaît sur la cible d'après), 2 flèches jusqu'au **premier tunnel privé** (contour orange + « ! »), 3 dans sa mine,
  **exactement 4 minerais en surface** (charbon, 2 bronze, puis l'**Argent** en dernier, 4 PV, tous au palier 1 même l'Argent) posés naturellement autour de la descente (mur de droite,
  sol, paroi du fond, mur de gauche ; disposition fixe), minés **de droite à gauche** : un seul visé à la fois (contour orange, « ! », flèches au sol), le suivant une fois le précédent
  dans le sac ; 4 flèches vers le cercle « Sortie », 5 wagonnet du quai entouré (contour + « ! ») pour remonter au village,
  6 **grande vente** chez Gaspard (11/12) : 12/12, le retour de la mine dépose sur la place à ≈ 14 pas de Gaspard (et non
  plus au quai de la gare, à ≈ 115 pas ; `VoyageTuto.versVillage`), qui appelle le joueur dans une bulle « Hé, mineur ! Montre-moi
  ce que tu as trouvé ! » + son, rappel « Par ici ! » 12 s plus tard s'il ne s'est pas approché (`AppelGaspard.client`) ; le
  joueur va lui-même au comptoir (E). Entonnoir Roblox **« Vente tuto »** (arrivé au village · comptoir ouvert · vendu) ; comptoir ouvert directement, focus sur « Tout vendre », les minerais sortent un par
  un avec leur prix, le total grimpe, les pièces volent (`grandeVente` dans `Marchand.client`, ≈ 4 s) : 92 pièces + la **prime de
  première vente** de Gaspard, qui complète une seule fois jusqu'au prix de la Silex (`ParcoursTuto.surVente`), 7 **Pioche de Silex** chez Liesel (boutique ouverte
  directement, focus sur l'achat, célébration, la boutique se referme seule), puis (12/12 : Brom passe AVANT le retour à la mine,
  un aller-retour en moins, `TutoParcours.SUITE`) 8 flèches vers Brom qui ouvre directement la forge : **focus** sur le charbon (seul choix), puis sur FORGER → cinématique
  de forge et **Épée de charbon** gratuite (3 charbons, 0 pièce : `TutoParcours.recetteEpee`), 9 focus sur le bouton du sac,
  puis sur l'épée, puis ÉQUIPER (obligatoire), 10 retour à la mine (mine normale) : casser 3 minerais avec la nouvelle pioche ;
  le tuto finit dans la mine, où commence l'objectif suivant (-20 m). Aucune annonce de boss pendant le tuto (`BossOutils.enTuto`). Fin : bannière « TUTORIEL TERMINÉ ! » (ruban doré, rayons, police LuckiestGuy), puis plus aucun
  guidage (flèches, contours, « ! », focus). Pas de bouton « passer » pour le tuto ; seule la **cinématique d'arrivée**
  (`CinematiqueArrivee.lua`) se passe d'un **seul appui** (Espace, clic, manette A ou doigt sur l'écran), rappel en bas à
  droite ; le tuto continue ensuite normalement. 12/12 : à la fin de la scène, filet contre le perso invisible signalé chez
  des nouveaux joueurs (caméra repoussée à 10 studs derrière lui, pièces du perso forcées visibles 3 s). Le **cadeau du jour** s'ouvre seul 10 s après la fin
  du tuto (10 s après l'apparition pour un joueur qui l'a déjà fini ; `Retention.client`), le bonus de connexion ensuite.
  Après le tuto, chaque épée forgée fait **équiper automatiquement l'épée la plus forte** du sac (`Forge.server`).
  **Serveur autoritaire** : étape dans `profil.faits.tuto` (1 intro · 2 minage · 3 retour · 4 forge · 5 equiper · 6 vente ·
  7 fini · 8 pioche · 9 reminer ; numéros fixes, ordre de jeu dans `TutoParcours.SUITE` ; un tuto commencé avant le 11/12 continue
  sans rien perdre), minerais du tuto déjà cassés dans `profil.faits.tutoMin` (masque de bits : jamais régénérés, même après une
  reconnexion), épée dans `profil.faits.tutoEpee` (champs existants : format des données inchangé). Attributs publiés :
  `TutoEtape` (« aucun » hors tuto), `TutoMinerais`, `TutoEpee`. Le serveur avance seul : minerai cassé (`MineraiCasse`,
  attribut `TutoIndex` posé par `MinePrivee`), retour au village, forge (`ParcoursTuto.forgerEpee` appelé par
  `Forge.server`), épée équipée (profil), vente (`Marchand.server`). Pendant le tuto : forge limitée à l'épée du tuto, vente
  des minerais seulement à l'étape vente, revente d'objets forgés refusée ; les clés `tutoFini` / `tutoPasse` ne peuvent plus
  venir d'un client (`Guide.server`). Filets de sécurité : charbon manquant complété à l'étape forge, épée disparue reforgée,
  minerais du tuto rendus s'il n'y a plus rien à vendre, minerais du tuto cassables même sac plein (`PiocheBraise`).
  **Mine du tuto** (`MinePrivee.mineraisTuto`) : tant que l'étape minage n'est pas finie, la mine ne contient que les
  minerais du tuto encore à casser (aucun nœud tiré au hasard, pas de mouchetures de filon, jamais dorés).
  **Qui le suit** : profil sans progression (pioche du Bûcheron seule, aucun objet forgé, aucune renaissance, ni `tutoFini`,
  `tutoPasse` ou `tutoSilexAchetee` de l'ancien tuto) ; les joueurs qui ont fini l'ancien tuto ne le refont pas.
  **Focus** (`Focus.lua`, réutilisable) : `Focus.montrer(proprio, élément, consigne, {touches, quitter})` assombrit l'écran sauf
  l'élément (contour orange, bulle, flèche), bloque clics, touches d'action et sélection manette ailleurs ; rappelé avec un
  autre élément, le trou glisse jusqu'à lui ; `Focus.retirer(proprio)` l'enlève ; élément caché (fenêtre fermée,
  cinématique) : le voile s'efface tout seul, jamais d'écran figé. Correctif du 08/12 (joueur bloqué après la forge) :
  une **autre fenêtre ouverte par-dessus** l'élément (cadeau du jour, récompense…) efface aussi le voile le temps de la
  fermer (avant, ses boutons étaient sous le voile et l'élément caché dessous) ; option `quitter` = bouton « Quitter »
  cliquable au-dessus du voile (forge, comptoir de Gaspard, sac ouvert) pour sortir de la fenêtre sans finir. Utilisé par `Forge.client`, `Sac.client`,
  `Marchand.client` (attribut `TutoEtape`). `Curseur.autreQue(...)` dit si une autre fenêtre est ouverte.
  **Carte d'objectif (refaite le 10/12 pour les 8-14 ans : moins de texte, plus d'images)** : grande illustration
  dessinée par étape à gauche (Frames de `LogosGuilde` : rocher de charbon, pioche, wagon, tunnel « 1 », minerai de bronze,
  sortie, enclume, épée dessinée dans `Tutoriel.client`, pièce ; se balance, coche verte qui rebondit puis « pop » du
  dessin suivant quand une étape est réussie), consigne de 3 à 5 mots en gros (« Casse le rocher ! », « Monte dans le
  wagon ! », « Mine les 4 minerais ! », « Va voir Brom ! »…), **puces animées** qui montrent le geste au lieu de
  l'expliquer (touche « E » / « 1 » / « B » qui s'enfonce, souris qui clique, doigt avec onde au toucher, croix de manette,
  chevrons « Suis les flèches »), frise des 9 étapes (le point en cours bat, celui qu'on vient de finir rebondit), barre
  à 4 cases + compteur « 3/4 » qui saute à chaque minerai ; bulle avec le portrait de Brom / Gaspard aux étapes forge et
  vente. Rien n'est reconstruit tant que la consigne ne change pas. Taille : jusqu'à 0,9 sur PC, calée sur la hauteur
  sur téléphone (0,6 sur un écran de 390 px de haut). Chevrons dorés au sol (PathfindingService puis chemin « tendu »), balise, flèche au bord de
  l'écran ; la sous-étape suit le lieu (sous terre, une étape du village guide d'abord vers la sortie puis le wagonnet).
  Cible du tunnel n° 1 : `TutoCibles.TunnelNumero1` (`Guide.server`). Test Studio :
  `game.ServerStorage.TutoAPI:Invoke("recommencer", game.Players.TonNom)` remet le tuto au début (puis relancer la partie). `game.ServerStorage.TutoAPI:Invoke("etape", game.Players.TonNom, "forge")` saute à une étape (forge, equiper, vente…) avec les minerais du tuto ; à lancer dans la barre de commande en vue **Serveur** (un `require` depuis la barre de commande charge des copies séparées des modules et ne change rien au vrai serveur).
  La carte se place toute seule au premier endroit libre sous les textes des autres interfaces (bandeau de profondeur,
  annonce du boss…), juste sous le bandeau des couches dans sa mine, reste fixe (plus de flottement), un reflet doré la balaie toutes les 3,5 s et l'anneau du médaillon pulse. Les
  portraits des 4 nains sont pris au village (streaming) et restent affichés dans la mine.
  Les essais doivent se faire dans la place Team Create : une place construite par `rojo build` n'a pas les modèles
  importés (`ServerStorage.Modeles3D`, `Nains`) et affiche arbres, maisons et nains en blocs.
- **Rail du HUD** (`RailHUD.lua`) : carnet, boutique, cadeau du jour, vente à distance et pastille de boost sont rangés au même
  endroit. Ordinateur : colonne de plaques de bois cerclées de fer sous le sac. Téléphone : rangée de médaillons (icône + texte
  court) à droite du sac, loin du joystick. Ordinateur, écran trop bas : les plaques se rangent deux par deux (et rétrécissent
  jusqu'à 70 %) au lieu de descendre sur « Viser » / « Caméra » ; « Inviter un ami » se range sous le Passe du mineur.
- **Commerçants sur téléphone (10/12)** : la bulle « Vendre mes minerais / Voir les pioches / Forger » (dessinée par
  `Boutique.client.lua`) est une BillboardGui `Active = true` : sans ça, la toucher ne faisait rien et on ne pouvait
  ouvrir ni Gaspard, ni Liesel, ni Brom sur téléphone (la touche E masquait le problème sur PC). Les fenêtres de PNJ
  (`InterfaceMine.fenetre`) prennent presque tout l'écran sur téléphone (98 × 97 %, toujours en proportions) et le
  joystick et le bouton Sauter sont masqués tant qu'une fenêtre est ouverte (`GuiService.TouchControlsEnabled`).
- **Adaptation téléphone** (`AdaptationTelephone.client.lua`, tactile sans clavier seulement, rien ne change sur PC) : chaque
  élément de HUD dessiné en pixels reçoit un UIScale « EchelleTelephone » (hauteur d'écran / 680, entre 60 et 85 %), réduit
  autour de son point d'ancrage. Ne touche pas les fenêtres et voiles plein écran, les éléments qui ont déjà leur UIScale,
  les interfaces déjà adaptées (rail, dialogues, cinématiques) ni ce qui porte l'attribut `TailleLibre`. En plus : annonce
  du boss plus petite (42 %), suivi des quêtes replié au départ (toucher l'en-tête pour l'ouvrir), puces « Viser » et
  « Caméra » à 65 %. Sur téléphone, la rangée MENU / pioche du rail est au-dessus du sac, et la plaque « Pioche x % »
  (`OutilsEtat.client.lua`) est collée au-dessus de la barre d'objets, à sa largeur. Le téléphone est détecté une seule
  fois au lancement (tactile sans clavier) : la disposition ne change plus si une touche clavier arrive (émulateur).
- **Téléphone** : les fenêtres du style nain prennent presque tout l'écran ; « Viser le boss » et « Caméra verrouillée »
  (`VerrouBoss.client.lua`, `VerrouCamera.client.lua`) passent à droite au-dessus des boutons Saut / Courir au lieu du bas
  à gauche (zone du joystick). Vérifié avec le Device Simulator de Studio (iPhone XR).
- **Style nain** (`StyleNain.lua`) : cadre de bois cerclé de fer, équerres et rivets, plaque de titre gravée à l'or (police
  Fantasy), intérieur de pierre chaude, boutons « lingots », cartes rivetées. Utilisé par le carnet, la boutique Robux, la
  renaissance, le cadeau du jour et le panneau « Seconde chance ». `StyleNain.majuscules` gère les accents.

Nouveaux minerais de la mine privée : Soufre **2**, Quartz **3**, Argent **7**, Obsidienne **10**, Givrite **12**, Émeraude **18**,
Rubis **20**, Lunarite **28**, Magmaïte **32**, Diamant **45**, Orichalque **55**, Néantite **65**. Ils vont au sac, se vendent
chez Gaspard et **se forgent chez Brom** (`Forge.ORDRE_FORGE`, force dans `Forge.FORGEABLES_PROFONDS`) : voir « Casques et épées
des minerais de la mine privée » plus bas. La **lunarite** et la **magmaïte** ensemble (butin du Léviathan des abysses) forgent
la **Lame des marées** (épée, 315 dégâts à 1 + 1, jusqu'à 425) et le **Heaume des marées** (casque, défense 190, jusqu'à 256),
rareté Légendaire (modèle `CasqueMarees` depuis le 02/12, épée de fer teintée en attendant `EpeeMarees`).

**Dialogue de Gaspard (06/12)** : parler à Gaspard (E / X / toucher) ouvre d'abord la même bulle que Brom et Liesel
(`DialoguePNJ.lua`), avec trois choix : « Vendre mes minerais » (le comptoir ci-dessous), « Vendre mon équipement »
et « Non, rien, c'est bon ».

**Reprise de l'équipement** (`src/client/VenteEquipement.lua`) : à gauche, les épées et armures forgées du sac (vrai modèle 3D,
rareté, prix, pastille « ÉQUIPÉ ») ; à droite, la fiche de l'objet (stat, minerais utilisés, prix) et **VENDRE**, à confirmer
d'un second appui. Prix = ce qu'auraient rapporté ses minerais vendus chez Gaspard (composition × prix, mêmes bonus de vente) ;
les pièces payées à la forge ne sont pas rendues. Les objets sans minerais (butins uniques : Casque de magma, épées de boss)
sont invendables. Un objet porté est retiré avant la vente. Serveur : `Marchand.server.lua`, actions `objets` et
`vendreObjet` (distance, cadence, possession revérifiées ; retrait de l'objet, de l'équipement et de l'usure PUIS crédit).

Le comptoir : touche **E** (manette X, mobile : toucher l'invite) près de Gaspard, puis « Vendre mes minerais ». À gauche, les minerais du sac
(modèle 3D, rareté, stock, prix à l'unité, valeur totale) ; à droite, le minerai choisi avec le choix de la quantité
(1 par défaut, −/+ maintenus pour accélérer, champ à taper, raccourcis ×1, ×10, MAX), le total en direct, **Vendre** et **Tout vendre**.
Après une vente, les pièces s'envolent jusqu'à la bourse. Sac vide : « Rien à vendre, va miner ! ».
Le comptoir se ferme si on s'éloigne (bouton rouge ou touche E / X manette pour le fermer).

| Fichier | Rôle |
|---|---|
| `src/partage/PrixMinerais.lua` | Prix de vente de chaque minerai (lu par le serveur et l'interface). |
| `src/server/Marchand.server.lua` | Invite « Vendre mes minerais » sur Gaspard, ventes validées par le serveur (distance, stock, cadence), retrait du sac puis crédit des Pièces. |
| `src/client/Marchand.client.lua` | L'interface du comptoir (liste, quantité, total, animation des pièces). |

Test en Studio : la partie de test donne 50 de chaque minerai (`TEST_STUDIO` dans `Forge.server.lua`) : de quoi vendre tout de suite.

### Garder les joueurs après le tuto (10/12, contre « 5 joueurs sur 69 achètent la pioche de Cuivre »)

**Améliorations du 11/12 (entonnoir : 34 premiers minerais → 24 entrées dans la mine ; téléphone : 1 tuto fini sur 22)**

- **Téléphone, toucher pour miner** (`PiocheAnimation.client`, `FrappeLocale.sousPoint` / `toucher`) : pas de bouton. Le
  doigt posé sur un minerai ou un bloc à portée le frappe à cet endroit, et continue tant qu'il reste posé (il peut glisser
  d'un bloc à l'autre). Un doigt qui glisse tout de suite tourne la caméra. La pioche sort seule du sac ; trop loin :
  « Approche-toi ! ». Le serveur garde ses vérifications habituelles.
- **Téléphone, écran dégagé** : plus de bouton « Courir » (on court joystick à fond, `Hud.client`), plus de « Caméra
  verrouillée », « Viser le boss » seulement près d'un boss, pas de viseur au centre ni de numéros sur la barre d'outils,
  REMONTER en petit rond, bandeau des couches sur une ligne (caché pendant le tuto), suivi de la guilde caché pendant le
  tuto et sans quête en cours.
- **Grottes coop mises en avant** : 6e et dernier objectif débutant « Explore une grotte ! » (+60 pièces), après la
  Cuivre. Brom le présente (scène de guide `invitationGrottes`, `Guide.client`) ; la carte guide gare → caverne → grand
  cercle violet le plus proche (cible `TutoCibles.GrotteN`), rempli en arrivant dans une grotte, seul ou en groupe. Le n° 6
  voulait dire « chaîne finie » : un 6 sauvegardé avant (sans `faits.objDebV`) reste « fini » (`ParcoursTuto.numeroObjectif`).
- **Rappels du cadeau du jour (notifications Roblox)** : juste après avoir pris le cadeau, et (13/12) au premier objectif débutant réussi,
  `RappelsNotifications.client` propose une fois par session la fenêtre Roblox d'accord (`ExperienceNotificationService`, texte imposé ; Roblox ne la
  montre pas aux moins de 13 ans ni plus d'une fois par 30 jours). `Quotidien.server` range à chaque passage, dans la
  mémoire partagée `RappelsCadeau` (clé UserId), l'heure du rappel (16 h UTC le jour où le cadeau attend, jamais moins
  de 4 h après le passage) et le jour de série. Le robot GitHub `.github/workflows/rappels-cadeau.yml` (13/12 : relancé
  toutes les 2 h, chaque lancement tourne 5 h 40 en boucle avec un passage toutes les 10 min, une seule boucle à la fois :
  la tâche horaire n'était lancée que 2 fois en 2 jours ; dépôt public, minutes gratuites) lance `outils/notifications/envoyer_rappels.py` : notifications dues envoyées par Open Cloud puis effacées (essai
  sans envoi : `--essai`). Joueur qui n'a pas accepté les notifications : Roblox refuse (FAILED_PRECONDITION), le rappel
  est effacé et compté à part (« sans notifications acceptées »). Secrets GitHub : `ROBLOX_CLE_API` (droits `memory-store.sorted-map:read/write` et
  `user.user-notification:write`) et `ROBLOX_MESSAGE_ID` (texte de notification du Creator Hub, paramètre `{jour}`).
  Mesure : entonnoir « Rappels » (1 Demande proposée · 2 Retour par notification, donnée de lancement `rappelCadeau`).
- **Focus de l'objectif « Explore une grotte ! »** (14/12) : bouton GROTTES du rail (MENU d'abord s'il est replié), puis dans la
  fenêtre la bonne taille de groupe si besoin, puis la grotte de niveau 1 (sur tactile : deux touches). « Quitter » le cache.
- **Bouton « GROTTES » du rail** (`BoutonGrottes.client`, en tête, pastille pendant l'objectif grotte, caché pendant le
  tuto et en grotte) : remote `Grottes.Aller` → fondu au noir et arrivée devant le cercle le plus libre, tourné vers lui
  (`VoyageTuto.versGrottes` : accès caverne autorisé, mine privée libérée). Brom le cite dans sa scène.
- **Grottes fermées avant leur objectif** (12/12, `TutoParcours.grottesFermees`) : pendant le tuto et tant que l'objectif
  débutant en cours est AVANT « Explore une grotte ! », le serveur (`Grottes.server`) refuse le cercle, le bouton, la
  vitrine, REJOINDRE et les invitations (« Termine d'abord tes objectifs pour ouvrir les grottes ! ») et ne lui envoie pas
  d'annonce ; le bouton GROTTES et l'invite de la vitrine sont cachés. Hors chaîne (refusée, finie) : rien ne change.
- **Annonce de groupe** : un chef qui choisit une expédition à 2-4 et à qui il manque du monde prévient les joueurs libres
  du serveur (remote `Grottes.Annonce`, une fois par 20 s et par groupe, aussi quand une place se libère ; pas pendant le
  tuto). Carte « X cherche N mineurs » avec **REJOINDRE** / PLUS TARD (`InterfaceGrottes`, même pile que les
  invitations) → remote `Grottes.Rejoindre` : on entre dans le groupe comme une invitation acceptée et on part avec lui
  d'où l'on est. En solo, le panneau du chef rappelle « 2+ = renforts ! ».
- **Vitrine des grottes au village** (`VitrineGrottes.server`) : entrée de caverne sur la pelouse à droite de l'avenue
  de la gare (20 ; -64), en face de la statue dorée, tournée vers la place. Tertre de rochers, bouche sombre qui luit en
  violet, cadre de mine en bois avec l'enseigne « GROTTES COOP », cristaux violets, wagonnet de butin, lanterne, et
  panneau d'affichage en parchemin : nombre de grottes et de boss (lus dans `Partage/Grottes`), mineurs en expédition
  en direct (attribut du workspace `MineursEnGrotte`, tenu par `Grottes.server` toutes les 5 s). Invite « Aller aux
  grottes » devant la bouche : même voyage que le bouton (BindableEvent `ServerStorage › AllerAuxGrottes`), cachée par
  `BoutonGrottes.client` pendant le tuto et en grotte. Passage dégagé entre les poteaux (aucun rocher devant la bouche) ;
  cristaux à six pans en grappes (arêtes lumineuses, gangue de roche) ; wagonnet détaillé (roues à rayons, ferrures,
  lingots). Environ 640 pièces fixes, les petites sans ombre ; deux lumières. Testé dans une copie locale (21/12).
- **Détection du téléphone** : partout `UserInputService.PreferredInput == Enum.PreferredInput.Touch` (avant : « tactile sans
  clavier », faux dans le Device Simulator de Studio, qui montrait l'interface PC).
- **Trajets directs pendant le tuto** (`server/VoyageTuto.lua`) : le wagon de la gare dépose dans la mine privée ;
  « Remonter » ou le cercle de sortie ramène au village. Après le tuto, les trajets normaux reviennent. La réplique de
  Margot du tuto se ferme seule (champ `auto` de `Partage/Guide`).
- **Gains pendant l'absence** (`server/Absence.server.lua`, `client/Absence.client.lua`) : dès 1 h d'absence, 1 min de
  gains par tranche de 40 min, plafond 8 h (= 12 min de minage). Sauvegarde : `faits.vuLe`, `faits.absGain`. Pas pendant
  le tuto.
  Fenêtre (19/12) : image de la maquette (`assets/absence`, faite par `decoupe_absence.py`, importée sous LaFamé ; ids
  `IMAGE_FR` / `IMAGE_VIDE`), durée et montant réécrits par-dessus ; la croix et « RÉCUPÉRER » prennent les pièces et ferment.

Diagnostic : ce n'est pas l'argent (≈ 400 à 580 pièces à la fin du tuto), mais l'absence de but après « TUTORIEL TERMINÉ ! »
et une Cuivre trop proche du Silex. Quatre réponses, à tester ensemble :

1. **Tuto avancé / objectifs débutant** (`Partage/TutoParcours.OBJECTIFS`, `ParcoursTuto`, `Tutoriel.client`,
   `ChoixTutoAvance.client`) : 13/12 : à la fin du tuto, les objectifs démarrent d'office (`ParcoursTuto.avancer`
   « fini ») et la bannière dit « La vraie aventure commence : creuse vers les profondeurs ! » (plus de « Reviens
   demain ») ; la fenêtre qui suit ne reste que pour les joueurs qui avaient fini le tuto sans encore répondre. Elle propose le **TUTO AVANCÉ** (« C'EST PARTI ! ») ou « NON
   MERCI » (RemoteEvent `ChoixTutoAvance`, attribut joueur `ChoixTutoAvance` tant qu'il n'a pas répondu ; reproposée à
   la connexion ; refus définitif : `faits.objDeb = 7`, ou un ancien `6` sans `objDebV`). Le cadeau du jour attend la réponse. S'il accepte, la même
   carte d'objectif enchaîne 6 buts courts : acheter le Silex, descendre à −20 m, trouver un minerai jamais miné, la
   **Cuivre** (barre pièces / prix et « Encore N pièces », sac compris ; sinon « Vends ton sac à Gaspard » si le sac comble
   le manque), aller voir Margot, puis explorer une grotte. 12/12 : la Cuivre passe avant Margot (Margot obligeait à
   remonter au village en plein minage) ; anciennes sauvegardes : un `5` sans `objDebV ≥ 3` redevient `4` (Cuivre).
   Entonnoir Roblox **« Objectifs »** (`Mesures.server`) : une étape par objectif commencé, puis « Objectifs finis ».
   Flèches dorées, contour orange + « ! », coche + « BIEN JOUÉ ! » + « +N » pièces (20, 25, 25, 30, 40, créditées par le
   serveur). Fin : « BIEN JOUÉ ! » une fois la grotte chargée (la bannière « TU ES UN VRAI MINEUR ! » a été retirée le 14/12 : elle passait sur le chargement). Un but déjà rempli est sauté sans récompense
   (depuis le 11/12, la Silex s'achète pendant le tuto : la fenêtre n'affiche alors que 4 étapes, +120). Seuls ceux qui ont fini le
   nouveau tuto la voient. Sauvegarde : `faits.objDeb` (1 à 6, 6 = fini), `faits.objDebMin`. Studio :
   `game.ServerStorage.TutoAPI:Invoke("objectif", game.Players.TonNom, n)`.
2. **La Cuivre se ressent** (`Pioches.lua`) : puissance Cuivre 1,6 → **2,0**, Fer 1,8 → 2,3, Quartz 2,1 → 2,6, Givre
   2,4 → 2,9, Volcan 3,2 → 3,4. Force par coup décalée d'un cran (Silex ×2, Cuivre ×3, Fer ×4…). **Prix** : Silex
   **150**, Cuivre **300** (15/12 : 400 → 300, 1 joueur sur 5 l'achetait ; objectifs « 20 m » 80 et « nouveau minerai » 100 pièces au lieu de 25, prime de 20 pièces à mi-chemin, `faits.primeCuivre` / attribut `PrimeCuivre` ; 575 avant le 12/12), Fer 1 500, Quartz 6 500, Givre 18 000, Volcan 57 000, Céleste 150 000, Démon 315 000, Néant
   795 000, Légende 1 590 000 (≈ 120 h au simulateur, qui ne compte pas la Force). Calcul du début : à la fin du tuto
   le joueur a ≈ 600 pièces (vente ≈ 56 + cadeau du jour 330 + bonus des 3 min 200 + objectif Silex 20) : il peut
   acheter la Silex, puis doit miner ≈ 1 min 30 (≈ 75 pièces/min) pour la Cuivre. La Cuivre
   casse le Charbon en 1 coup dès le départ et l'Argent en 1 coup dès 1 000 de Force. Acheter une pioche lance une
   célébration plein écran (`CelebrationPioche.lua` : depuis le 14/12 « Évolution » : l'ancienne pioche tourne et se change bloc par bloc en la nouvelle, puis « NOUVELLE PIOCHE ! » et Force par coup avant → après), puis
   la boutique met en avant la pioche suivante. Pioche conseillée des grottes 2 et 3 recalée (2 et 2,6).
3. **Quêtes de Margot automatiques** (`Quetes.lua`, `Quetes.server`, `Quetes.client`) : à la fin du tuto (ou pour un
   joueur sans tuto), la première quête d'histoire disponible et la quête du Pic Doré sont acceptées toutes seules, une
   fois par profil (`quetes.guide`) ; rendre une quête d'histoire accepte la suivante. Nouvelle quête **h3b « La pioche de
   Cuivre »** (Liesel, 120 pièces) ; `pic2` rapporte 100 pièces ; h5 « Lueurs jaunes » demande 10 Soufre (trouvable dans la
   mine privée) au lieu de 12 Bronze. Profils existants décalés une seule fois (`quetes.hv = 2`). Suivi à droite plus
   lisible (« 3 / 10 », barre épaisse, « Va voir Margot ! » qui clignote). Encore à corriger plus tard : h6, h9, h10, h12,
   h15, h16 et pic6 demandent du Fer, de l'Or ou du Bronze, absents de la mine privée.
4. **Chance du débutant** (`ChanceDebutant.server/.client`, `FilonsDores`, `RemonterMine`) : pendant les 30 premières
   minutes de jeu (`faits.tempsJeu`), 10 % de filons dorés au lieu de 2 %. Jalons **−10, −25, −50 m** : la première fois,
   bannière + 30, 75 puis 150 pièces (`faits.jalon<m>`). (Les coffres cachés essayés le 10/12 ont été retirés.) Pas de chance du débutant pour les anciens joueurs (2 000 de
   Force ou record ≥ 60 m).

L'entonnoir Analytics (`Mesures.server`, 20 étapes de « Arrivée » à « Première grotte ») mesure l'effet : choisir une plage
de dates qui commence après la publication.

## Optimisation (10/12)

- **Éclairage** : réglé dans la place par Rojo (`default.project.json` › Lighting : crépuscule, brume « Crepuscule », Bloom,
  SunRays, Correction), donc présent dès la 1re image ; moteur **ShadowMap** (plus léger que Future).
  `monde/Ambiance.lua` met à jour ces effets sans les recréer.
- **Distance d'affichage** : StreamingTargetRadius 400 (au lieu de 600), MinRadius 96.
- **`client/Optimisation.client.lua`** : particules, faisceaux et traînées coupés au-delà de 150 studs (les lumières restent
  toujours allumées, choix de l'équipe) ; plus d'ombre projetée par les petits décors de `Carte` (≤ 3,2 studs) ;
  **mode léger** automatique (moins de 28 images/s trois fois de suite sur 6 s, ou graphismes réglés 1 à 3) : rayons de
  soleil, bloom, ombres du soleil et herbe animée coupés. Attribut `SansOptimisation` pour exclure un objet.
  11/12 : une mesure ne compte pas juste après une téléportation (retour de la mine, wagon : 21 s de calme), pendant une
  cinématique ou un chargement de grotte, ni quand la fenêtre du jeu n'a pas le focus. Avant, les quelques secondes
  lentes du retour de mine passaient le joueur en mode léger pour toute la partie (village terne, sans ombres).
  `LumiereSouterraine.client` ne relève plus la lumière d'origine sur un effet posé par un autre script (flash de pioche).
- Scripts des grottes, boss et vitrines démarrés 6 s après le chargement ; minerais animés à 30 images/s.

### Fluidité entre joueurs (14/12)

Les mouvements d'un joueur passent par le serveur avant d'arriver chez les autres : une pause du serveur, ou un personnage
que Roblox doit recalculer sans arrêt, se voit comme une saccade chez tout le monde.
- **Règle** : le serveur n'anime rien en boucle. Il pose l'objet et un tag, chaque joueur l'anime chez lui. Ne jamais
  désactiver / réactiver une soudure en boucle sur un personnage ou son outil.
- **Auras de pioches** : animées par `AuraPioche.client` (avant : jusqu'à 150 soudures refaites par seconde et par pioche).
- **Seau de la forge** : ondulation côté joueur (tag `Ondulation`, `Animations.client`).
- **Mobs** : positions envoyées ≈ 20 fois par seconde (boss exclus) et lissées par `MobsGrotte.client` (`Anim.Decaler`).
- **Constructions étalées** : mine privée (`MinePrivee.obtenir` peut donc attendre quelques images) et grottes (entre les
  étapes, jamais pendant le décor d'un thème, qui creuse le terrain).
- **Mine** : le retour automatique d'un joueur pris dans la roche attend 3 contrôles de suite (0,3 s), sinon il ramenait en
  arrière un joueur dont le serveur n'avait pas encore retiré le bloc. `RetourDuVide` contrôle 10 fois par seconde.
- **Nains** : pièces déplacées en un seul appel (`BulkMoveTo`).
- **Mobs des grottes** : créés un groupe par image (`MobsGrotte.peupler` attend donc quelques images).
- Corrigé au passage : le décor du Lac des Lueurs (grotte 1) s'arrêtait en plein milieu sur une erreur (`GrotteLueurs`, cachettes).

## Forge de Brom : épées et casques

Tout joueur reçoit l'**épée de base** (`EpeeFer`, 6 dégâts). Chez Brom (touche **E**, puis choix « Forger » du dialogue), il forge de meilleures épées
avec ses minerais (+ des Pièces). Une épée forgée **équipée dans le sac** (case Épée)
remplace l'épée de base dans la main ; on la retire → retour à l'épée de base.

**Règles de la forge** (`Forge.TYPES[...].requis` et `Forge.calculer`, vérifiées par le serveur) :
- chaque objet demande une quantité fixe **par minerai** : Épée **3**, Casque **4**, Plastron **6**, Jambières **5** ;
- le premier minerai est obligatoire ; on peut en ajouter d'autres sortes (jusqu'à `Forge.MAX_MINERAIS` = 4),
  chacune dans la **même quantité** que le principal (6 rubis + 6 émeraudes pour un plastron) ;
- tous les minerais d'un objet ont la **même rareté** (`Forge.rarete`). Les recettes qui mélangent des raretés
  (Charbon + Bronze, Fer + Or…) restent dans les tables pour les objets déjà forgés, mais ne se forgent plus.
  Lunarite + Magmaïte (toutes deux Légendaires) reste possible.

**Interface** (`src/client/Forge.client.lua`) : en haut, l'objet à forger avec son nombre de minerais (« Plastron · 6 ») ;
à gauche, le **sac** : une case carrée par minerai forgeable possédé, sans défilement. Dès qu'un minerai est posé, ceux d'une autre rareté sont
cadenassés. Au centre : la condition (« Plastron : 6 minerais requis »), le compteur, la **rareté verrouillée**,
l'**enclume** en 3D (billot cerclé, bigorne, talon), avec une alvéole creusée par unité à poser (une gemme taillée la remplit), les minerais posés dessous (on reclique sur un minerai du sac pour le retirer) et le bouton **+ Ajouter un minerai (optionnel)**.
À droite, l'aperçu 3D, la stat, le coût. **FORGER** (marteau de forgeron en 3D) est centré en bas : gris tant que la forge est impossible
(minerais manquants, pièces insuffisantes, recette refusée), couleur braise dès qu'elle est possible.
Aucun minerai n'est proposé d'office.

Recettes d'épées (`Forge.ECHELLES.Epee` dans `src/partage/Forge.lua`) — dégâts de base (+ bonus si on ajoute un 2e minerai) :

| Rang | Minerais | Modèle | Dégâts |
|---|---|---|---|
| 1 | Charbon | EpeeCharbon | 10 |
| 2 | Bronze | EpeeBronze | 14 |
| 3 | Charbon + Bronze, charbon dominant | EpeeCharbonBronze | 19 |
| 4 | Charbon + Bronze, bronze dominant | EpeeBronzeCharbon | 26 |
| 5 | Fer | EpeeFerPur | 36 |
| 6 | Charbon + Fer | EpeeCharbonFer | 49 |
| 7 | Bronze + Fer | EpeeBronzeFer | 67 |
| 8 | Or | EpeeOr | 91 |
| 9 | Charbon + Or | EpeeCharbonOr | 124 |
| 10 | Bronze + Or | EpeeBronzeOr | 169 |
| 11 | Fer + Or | EpeeFerOr | 230 |

Minerai **dominant** = celui en plus grande quantité ; à égalité, le minerai le plus rare (Bronze avant Charbon).
L'ordre des minerais ne compte pas pour les autres paires (Fer + Charbon = EpeeCharbonFer).
Les casques suivent la même logique (`Forge.ECHELLES.Casque`, Défense).

### Casques et épées des minerais de la mine privée

**Un seul minerai** (3 pour une épée, 4 pour un casque) + des Pièces : 4 quartz → Casque de quartz, 3 quartz → Épée de quartz, etc.
Modèles `Casque<Id>` (`ArmuresVoxels`) et `Epee<Id>` (`ArmesVoxels`) ; tant qu'un modèle manque, casque générique / épée
de fer teintés. Chaque pièce prend la base d'un palier existant de même valeur (Soufre = Bronze, Argent = Fer, Émeraude = Or…) ;
diamant, orichalque et néantite passent au-dessus des marées. Le **rang** affiché est recalculé au chargement en triant par base
(jamais lu dans la sauvegarde). Mélanger deux minerais de la mine privée (sauf lunarite + magmaïte) ne donne pas d'épée / casque.

| Minerai | Base casque (× 0,30 depuis le 07/12) | Dégâts épée | Rareté (casque / épée) |
|---|---|---|---|
| Soufre | 11 | 14 | Commun |
| Quartz | 15 | 19 | Peu commun |
| Argent | 21 | 36 | Peu commun |
| Obsidienne | 29 | 49 | Rare |
| Givrite | 40 | 67 | Rare |
| Émeraude | 55 | 91 | Légendaire |
| Rubis | 75 | 124 | Légendaire |
| Saphir (grottes −1 200 m) | 75 | 124 | Légendaire |
| Mithril (grottes −1 200 m) | 102 | 169 | Mythique |
| Lunarite | 102 | 169 | Mythique |
| Magmaïte | 138 | 230 | Divin |
| Diamant | 190 | 315 | Divin |
| Orichalque | 257 | 426 | Divin |
| Néantite | 347 | 576 | Divin |

Valeurs de base ; plafond = base × 1,35 sans atteindre le palier suivant (néantite : 468 / 777, sous l'Épée des astres 900).
**Mélanges de 2 minerais de la même rareté (02/12)** : 6 + 6 minerais pour un casque, qui vaut un cran au-dessus du plus fort
des deux (charbon + soufre 15, charbon + quartz 21, soufre + quartz 21, bronze + argent 29, argent + fer 29, bronze + fer 40,
obsidienne + givrite 55, obsidienne + or 75, givrite + or 75, émeraude + rubis / saphir, rubis + saphir 102, mithril + lunarite 138,
mithril + magmaïte 190, lunarite + magmaïte 190, diamant + orichalque 257, sous la néantite). Plastrons et jambières de 2 minerais
prennent eux aussi leur modèle mélange (valeur de l'alliage libre). Modèles `ArmuresVoxels/<Type><A><B>` générés par
`blender/armes/armures_melanges.py` (sans Blender) : forme du minerai le plus rare, une partie des couleurs repeinte avec l'autre.
La rareté d'un casque ou d'une épée de l'échelle = celle de son minerai le plus rare.
Plastrons et jambières acceptent aussi ces minerais (alliages libres).

**Équilibrage des armures (07/12)** : casque, plastron et jambières partent de la même base par minerai
(`Forge.BASE_ARMURE` = la base du casque ci-dessus) × part du set (`mult` de `Forge.TYPES`) : **plastron 0,47 > jambières 0,38 >
casque 0,30**. Un set d'un seul minerai vaut ≈ 1,15 × la base : charbon 9, fer 24, or 64, rubis 87, mithril 118, magmaïte 158,
diamant 218, orichalque 296, **néantite 399** (casque 104, plastron 163, jambières 132), proche des défenses conseillées des
grottes (25 … 380) et sous le plafond de réduction (75 % atteint à 450). Avant, le casque portait presque toute la défense
(néantite 347 contre 46 pour le plastron). Les armures déjà forgées sont recalculées au chargement de la sauvegarde
(`Donnees.lua`, depuis leur composition) ; les pièces des skins Robux reprennent leur valeur de `Panoplies.lua`.
**Anti « mort en un coup »** : l'armure portée donne aussi des **PV max** (0,63 PV par point de défense,
`Grottes.VIE_PAR_DEFENSE`, appliqué par `Vie.server.lua` : fer +15, diamant +137, néantite +251 soit 401 PV), et un coup
de mob ou de boss n'enlève jamais plus de **60 % des PV max** (`Grottes.PLAFOND_COUP` via `Grottes.plafonnerCoup` :
`MobsGrotte`, `BossProfondeurs`, `BossVillage`, `TroneLave`). Les dangers du décor (chute, lave, geyser) ne sont pas plafonnés.
Forgés avec **un seul** de ces minerais, ils prennent leur modèle 3D assorti au casque et à l'épée (`ArmuresVoxels/Plastron<Minerai>`,
`Jambieres<Minerai>`, générés par `blender/armes/armures_minerais.py`, aperçus `previews/armes/sets_minerais/`) ; même valeur que l'alliage libre.

Les épées murales utilisent les modèles du catalogue en fer, orichalque et givrite (`EpeesMuralesForge.server.lua`). Les pioches Givre et Volcan sont accrochées au-dessus des épées extérieures du râtelier de la forge. Elles reprennent les modèles et les couleurs du catalogue. Leur position et leur échelle sont réglables en tête de `src/server/PiochesMurales.server.lua`.
Les pioches sont fixées à l'intérieur des bords du mur. Le dallage rejoint le seuil au niveau de la rue et la toiture à deux pans ménage un passage pour la cheminée.
La rue à l'est de la forge comporte quatre tonneaux éclairés, et le baquet de trempe a été remplacé par un seau en bois avec une surface d'eau animée.

Deux supports présentent les ensembles complets de diamant et de magmaïte à la forge, avec leurs casques, plastrons et jambières assortis. Les autres porte-armures et les anciens modèles de la forge sont conservés en réserve derrière le portail de retour de la plaine des mobs. Les réglages de placement et d'affichage sont en tête de `src/server/ExpositionArmures.server.lua`. Si les meshes importés sont inaccessibles, l'exposition utilise les modèles de repli du projet.

Après une forge réussie, le serveur lance la **cinématique de forge** (`ForgeCinematique`, voir `src/client/ForgeCinematique.client.lua`) ;
la fenêtre de Brom se cache pendant et affiche le résultat après.

| Fichier | Rôle |
|---|---|
| `src/partage/Forge.lua` | Recettes (logique pure partagée) : échelles épée/casque, minerai dominant, dégâts/défense, prix. |
| `src/server/Forge.server.lua` | Valide la recette, débite minerais et Pièces, crée l'objet, lance la cinématique. |
| `src/server/Epee.server.lua` | Construit l'épée en main (épée forgée équipée ou épée de base), attribut `Degats` sur l'outil. |
| `src/server/EpeesLegeres.lua` | Allège l'épée tenue en main : au démarrage du serveur, les pièces de même matière sont fusionnées (26 à 85 pièces → 6 à 18, même apparence). Les icônes, la forge et la boutique gardent le modèle d'origine. Si une fusion échoue, les pièces d'origine restent. |
| `src/client/Forge.client.lua` | Interface de la forge (objet et minerais requis, sac avec cadenas de rareté, enclume, aperçu 3D, FORGER centré, célébration après la cinématique). |
| `src/client/ForgeCinematique.client.lua` | Cinématique locale (~5,7 s) : Brom (clone, sur une estrade) martèle 6 fois un lingot de lave sur la grosse enclume, qui s'étire vers l'épée ou le casque, refroidit et révèle l'objet. Attribut joueur `ForgeCinematique` pendant ; repli en fondu si la forge n'est pas chargée. |

## Runes de Balthazar, le Maître des runes (14/12)

La maison « Entrepôt », à l'ouest du village, est devenue celle d'un sorcier : mêmes murs, toiles violettes, bannières, cristaux,
stand avec gobelets et enseigne. On parle à Balthazar (E), puis l'écran passe dans son cabinet (décor local, construit dans le ciel au-dessus du joueur).

- **Prix au choix** : « Tirer une rune » ouvre « Choisis ton tirage » : Argile 500, Cuivre 2 500, Argent 7 500 ou Or 20 000 pièces, avec les
  chances de chaque rareté sous les yeux (plus c'est cher, meilleures elles sont). Aucune Force demandée.
  La fenêtre « Choisis ton tirage » suit une maquette : cadre doré, ruban violet, gemmes aux coins, une rune sur socle par tirage (Force, Vente, Chance, Bourse).
« Mes runes » est un grimoire bleu nuit (maquette du 16/12) : à gauche les 20 runes (4 pouvoirs × 5 raretés, cadenas tant qu'on ne l'a pas, ruban rouge « Équipée » en travers de la rune portée), à droite la rune choisie avec son niveau, Équiper / Retirer. « Tout fusionner » pend sous le livre, en bas à gauche, avec le nombre de fusions possibles. Toutes les fenêtres de Balthazar ferment avec la même croix que le bouton pour sortir. Images importées au nom du groupe : boutons trèfle et « Mes runes » (`assets/runes/boutons_runes.png`, `Runes.IMAGE_BOUTONS`) ; runes entières sans l'étiquette « +x % », signes des pouvoirs et cadenas (`assets/runes/grimoire_runes.png`, faite par `outils/runes/planche_grimoire.py`, `Runes.IMAGE_GRIMOIRE`, aussi utilisée par le sac).
- **Tirage** : trois runes sont montrées, couvertes par trois gobelets et mélangées ; le joueur en choisit un (clic, touches 1 à 3,
  manette, toucher). Le serveur tire les runes, encaisse, puis mélange au moment du choix : chaque gobelet a 1 chance sur 3.
  Le premier tirage (Argile) est offert. « Passer l'animation » apparaît dès le deuxième. Un tirage payé et non terminé est soldé au hasard.
- **Pouvoirs** : Force (gain par coup), Vente (pièces), Chance (2 minerais), Bourse (place dans le sac). Cinq raretés, de Commune à Divine.
- **Une seule rune équipée** : les runes gagnées vont dans le sac (99 exemplaires au plus par rune). La première débloque
  l'emplacement « Rune » du sac (l'ancien « Bientôt »), où l'on en équipe une seule ; l'onglet « Runes » montre les autres.
  On peut en changer à tout moment, dans le sac ou chez Balthazar. Fusion : 2 runes identiques (même rareté, même niveau) donnent la même rune au niveau suivant, +1 % par niveau, jusqu'au niveau 3 (Épique 9 % → 10 % → 11 %). La rareté ne change jamais. Le bouton « Tout fusionner » fait toutes les fusions possibles, rune équipée comprise (elle monte de niveau et reste équipée). Une rune de niveau 2 ou 3 porte un écusson doré « II » / « III ». Profil : clé « Force_3_2 » pour une rune de niveau 2 ; rune équipée gardée en nombre (rareté + 10 × (niveau − 1)), les anciens profils restent valables.
- **Chances affichées** : bouton trèfle 🍀. Dans les pays où Roblox interdit les tirages payants (`PolicyService`), et tant que la
  réponse n'est pas connue, le joueur choisit directement sa rune à prix fixe.
- Les runes sont gardées à la renaissance. Les runes Légendaires et Divines sont annoncées à tout le serveur.

| Fichier | Rôle |
|---|---|
| `src/partage/Runes.lua` | Les quatre tirages (prix, chances), bonus, places, prix fixes. Modifier ici pour équilibrer. |
| `src/server/Runes.server.lua` | Tirages, choix, port, fusion, achats : tout est validé ici. |
| `src/client/Runes.client.lua` | Dialogue, écran du cabinet, « Choisis ton tirage », « Mes runes », « Mes chances ». « Mes chances » suit la maquette ChatGPT : cadre, ruban, plaques et losanges viennent de `assets/runes/planche_chances.png` (`outils/runes/planche_chances.py`, numéro `Runes.IMAGE_CHANCES`) ; les gobelets et les icônes Force / Vente / Chance / Bourse sont ceux du jeu. |
| `src/client/CinematiqueRunes.lua` | Caméra, éclairage et animations des gobelets. |
| `src/client/CabinetAmbroise.lua` | Décor du cabinet, sorcier et gobelets. `CLARTE` règle la force de toutes les lampes. |
| `ReplicatedStorage › GobeletsRunes` | Les 4 gobelets 3D (Argile, Cuivre, Argent, Or ; `assets/gobelets/`, importés au nom du groupe). Chargés au lancement du serveur par `GobeletsRunes.server.lua` (`InsertService`, numéros dans `MODELES`). Balthazar pose les 3 gobelets du tirage payé (Argile → Or) et les mélange ; couleurs posées par `CabinetAmbroise` (`MATIERES`). Sons : « Pop doux » quand une cloche est posée, « Ding cristal » quand les 2 autres runes sont montrées (`SONS_BALTHAZAR` dans `CinematiqueRunes`). |
| `src/client/SacRunes.lua` | Runes dans le sac : emplacement « Rune », onglet, détail, équiper / retirer. |
| `src/client/RunesModeles.lua` | Runes en 3D et icônes. |
| `src/monde/MaisonSorcier.lua` | Maison, stand et PNJ. |
| `src/partage/RunesImages/` | **Généré** par `outils/runes/genere_runes.py` depuis `assets/runes/sources/` : dessin de secours des 20 runes. Ne pas modifier à la main. |

Les runes affichées viennent de `assets/runes/planche_runes.png`, importée au nom du groupe du jeu (identifiant dans `Runes.IMAGE`).
Si les images changent : relancer le générateur, réimporter la planche et changer l'identifiant. Si `Runes.IMAGE` est vide, le jeu dessine les runes en petits rectangles (jamais de `UIGradient` en masse : Roblox
cesse de les afficher au-delà d'un certain nombre).

Tests Studio : `game.ServerStorage.RunesAPI:Invoke("rune", game.Players.TonNom, "Force_5")` (pouvoir et rareté de 1 à 5),
`"reset", joueur` (remet tout à zéro).

## Guilde des Mineurs (quêtes de Margot)

Approche-toi de Margot (taverne) et appuie sur **E** : le tableau de la Guilde s'ouvre. Un « ! » au-dessus d'elle signale
une nouvelle quête, un « ? » une quête à rendre. Les quêtes en cours sont suivies à droite de l'écran (clic sur l'en-tête pour replier).

- **Histoire « La Veine d'Étoile »** : 16 quêtes en 4 chapitres, données par Margot, Gaspard, Liesel et Brom (miner, livrer des minerais,
  forger, acheter une pioche, prendre le wagonnet). Les minerais à livrer sont retirés du sac quand on rend la quête.
- **Contrats du jour** : 3 contrats par jour (identiques sur tous les serveurs, renouvelés à minuit UTC), plus difficiles et mieux payés
  avec le rang. Les 3 rendus le même jour ouvrent le **coffre de la Guilde** (+50 % des pièces des contrats).
- **Rangs** : la renommée gagnée monte le rang (Apprenti → Légende de la Guilde) et donne un bonus permanent de +3 % à +25 %
  sur les pièces gagnées en vendant ses minerais à Gaspard.

L'onglet **Pic Doré** du tableau de Margot propose six quêtes indépendantes de l'histoire et des contrats du jour.
La première est disponible dès la première visite. Chaque quête rendue débloque la suivante. Les pioches achetées, le
casque équipé et les prises du carnet comptent déjà. Les retours des grottes doivent avoir lieu pendant la quête active.
La progression est enregistrée dans la sauvegarde existante.

| Quête | Objectif | Récompense |
|---|---|---|
| Le foyer du Pic Doré | Livrer 8 charbons | 22 Pièces, 15 renommée |
| Un outil pour la relève | Posséder la pioche de cuivre | 32 Pièces, 20 renommée |
| Le casque du veilleur | Porter un casque du sac | 26 Pièces, 20 renommée |
| Retour des Galeries humides | Miner 4 minerais et sortir vivant de −50 m | 45 Pièces, 30 renommée |
| Les histoires du Lac des Lueurs | Avoir 3 prises au carnet de pêche | 42 Pièces, 25 renommée |
| Une ligne de plus au registre | Sortir vivant de −100 m et livrer 4 fers | 78 Pièces, 40 renommée |

| Fichier | Rôle |
|---|---|
| `src/partage/Quetes.lua` | Catalogue : histoire, rangs, générateur des contrats. Modifier ici pour équilibrer (récompenses, quantités). |
| `src/server/Quetes.server.lua` | Progression, livraisons, récompenses et rangs, validés par le serveur (distance de Margot, anti-spam). |
| `src/client/Quetes.client.lua` | Tableau de la Guilde (cartes par type de quête, parchemin, tampon d'état, sceau de cire), suivi à l'écran (progression animée), bandeaux d'annonce (nouvelle quête, objectif, quête terminée, rang), marqueur au-dessus de Margot. |
| `src/client/LogosGuilde.lua` | Logos dessinés en Frames (pioche, enclume, wagon, poisson, sceau de cire…) : aucun emoji ni glyphe spécial. |

Forge, boutique et wagonnet préviennent la Guilde par `ServerStorage.QueteEvenement` ; le minage par `MineraiCasse`.
Test en Studio (partie non sauvegardée) : `game.ServerStorage.QuetesAPI:Invoke("finir", game.Players.TonNom)`
(autres commandes : `"renommee", 500` · `"histoire", 5` · `"reset"`).

## Audit de sécurité des remotes (05/12)

Les 25 gestionnaires de remotes du serveur ont été relus. Failles corrigées :

- **Renaissance** (`Renaissance.server.lua`) : les tables `pioches` et `minerais` sont vidées (`table.clear`) au lieu
  d'être remplacées. Avant, la boutique de Liesel gardait l'ancienne table : Légende rééquipable après renaissance,
  et « Tu l'as déjà » pour les joueurs honnêtes.
- **Contrats de la Guilde** (`Quetes.server.lua`, `TYPES_OBJECTIF`) : tous les types d'objectif sont reconnus
  (`profondeur`, `equiper`, `pecher`, `sortie`). Avant, un contrat « profondeur » faisait régénérer contrats et coffre
  à chaque connexion : récompenses rejouables, progression perdue.
- **Wagonnet** (`MecaniquesGrotte.server.lua`) : le bouclier de la course saute si le joueur s'éloigne de plus de
  16 studs du tracé (`ECART_RAIL`).
- **Parade** (`Parade.lua`) : endurance de garde tenue aussi par le serveur (mêmes coûts que le client).
- **Pêche** (`PecheGrotte.server.lua`) : le serveur tire les zones vertes, rejuge chaque « Ferre » (position du
  curseur, ping déduit) et ne paie que si ses propres touches sont réussies.
- **Visée de la pioche** (`mineraiVise`) : minerai devant le joueur et en vue (rien entre la tête et le rocher).
- **PNJ du village** (`Batiments.lua`) : immortels, attribut `PNJ` ignoré par la pioche.
- **Épée** : dégainage relayé au plus toutes les 0,8 s. **Manivelles et coffre de l'Abîme** : portée vérifiée,
  une manivelle une seule fois, coffre seulement quand toutes les roues tournent.

Reste connu (faible) : le record de profondeur de la mine privée (`RemonterMine.server.lua`) se lit sur la position
du personnage, qu'un client modifié peut téléporter au fond de sa mine.

## Classements du village (panneaux de la place)

Deux tableaux sur la place du village, remplis par `server/Classements.server.lua`, **communs à tous les serveurs**
(OrderedDataStore `ClassementMinerais` et `ClassementProfondeur`), titres traduits en anglais chez les joueurs anglais :
- **Meilleurs Mineurs** (« Top Miners ») : nombre total de minerais cassés depuis toujours (`Minerais.server`, clé de
  profil `faits.minesTotal`), affiché avec ⛏.
- **Plus Profonds** : profondeur **cumulée** de toutes ses descentes dans sa mine privée. À la fin de chaque descente
  (retour dans la galerie, bouton Remonter, mort), le point le plus bas atteint s'ajoute au total
  (`RemonterMine.server`, clé de profil `faits.profTotale`).
- **Toutes les 30 s**, chaque serveur écrit les valeurs de ses joueurs (si elles ont changé ; aussi à leur départ),
  relit les 10 premiers de tous les serveurs, y mêle ses joueurs en direct et met les panneaux à jour.
- Dans Studio, rien n'est écrit dans les DataStores : seuls les joueurs de la partie de test sont classés.
- **Habillage (07/12)** : au démarrage, `Classements.server` remplace le SurfaceGui de chaque tableau (tag `Classement`) par
  `PanneauClassement` : polices de la boutique (LuckiestGuy / FredokaOne), double cadre doré et gemmes aux coins, ruban
  rouge (mineurs) ou bleu (profondeur) au titre dégradé or, « TOUS LES SERVEURS », podium des 3 premiers (médaille or /
  argent / bronze, cadre assorti, plus grand), lignes 4 à 10 rayées, **avatar** de chaque joueur (`rbxthumb` AvatarHeadShot),
  valeur alignée à droite.
- **Fenêtre « Classements » avec podium (15/12)** (`client/Classements.client.lua`) : ouverte avec **E devant un des deux
  panneaux** de la place (invite « Voir le podium », `PromptClassement` posée par `Classements.server`), directement sur
  l'onglet de ce panneau ; E de nouveau la referme. Pas de bouton dans le HUD. Mêmes données que les
  panneaux (RemoteFunction `ClassementsDonnees` dans `Classements.server` : 10 premiers + valeur du joueur, 1 demande / 2 s,
  aucune lecture DataStore en plus), relues toutes les 10 s fenêtre ouverte. Deux onglets (ruban rouge MEILLEURS MINEURS,
  bleu PLUS PROFONDS). À gauche, le **podium de la mine en bois** : une image (`assets/classement/podium_bois_hd.png`,
  pseudos, scores et couronne effacés) qui remplit le cadre ; dessus, l'**avatar en buste** de chaque joueur (`rbxthumb`
  AvatarBust) posé sur son socle, son pseudo sur la plaque et son score dans la case (or, argent, bronze). La **couronne**
  détourée (`couronne_bois2.png`) est posée sur la tête du 1er. Place libre = « ? » et « À PRENDRE ! » ; pastille TOI.
  Les images sont importées par le compte du propriétaire du jeu. Le thème se choisit en haut du fichier (`THEME`) :
  `"Bois"` (actuel), `"Or"` et `"Amethyste"` (anciens essais en image, `PODIUMS_IMAGE`). À droite, liste sobre des places
  4 à 10, puis **TA PLACE** : rang du joueur et ce qu'il lui manque pour gagner une place (ou entrer dans le top 10).

## Appareils : ordinateur, téléphone, console (08/12)

Le jeu doit se jouer au clavier et à la souris, au tactile et à la manette (Xbox, PlayStation, manette sur PC).
Les appareils autorisés se règlent dans Studio : Paramètres du jeu › Infos de base › Appareils jouables (Console doit être coché).

Manette :

| Bouton | Action |
| --- | --- |
| R2 | Miner / attaquer (outil en main) |
| L2 (maintenu) | Parade à l'épée |
| L1 / R1 | Outil précédent / suivant (barre d'objets) |
| A | Sauter ; dans un menu : valider ; passer un dialogue |
| B | Fermer la fenêtre ouverte |
| X | Interagir (PNJ, wagonnet, bancs…) |
| Y | Boussole des feux follets (grottes), « Remonter » (mine privée), agrandir le sac (Gaspard) |
| Croix droite | Ouvrir le sac |
| Croix gauche | Caméra libre / verrouillée |
| Croix haut / bas | Rejoindre / ignorer l'appel du boss |
| L3 | Courir |
| R3 | Verrouiller la cible (boss) |
| Select | Navigation dans les boutons du HUD (Roblox) |

`src/client/Manette.lua` sert à toutes les fenêtres : `Manette.ouverte(cle, racine, fermer, sansSelection?)` à
l'ouverture, `Manette.fermee(cle)` à la fermeture. Manette active, le premier bouton (haut gauche, la croix de
fermeture en dernier) est sélectionné ; B ferme la dernière fenêtre ouverte. `StyleNain.fenetre` et
`InterfaceMine.fenetre` le font déjà ; le sac, les paramètres, les grottes, les résultats du boss et le fragment de carte
(sans sélection, pour garder le stick au personnage) aussi. `UI.reactif` donne au bouton sélectionné le même effet que
le survol de la souris. Toute nouvelle fenêtre doit passer par l'un de ces chemins, et toute nouvelle touche clavier doit
avoir son bouton de manette et son bouton tactile.

## Langues (français / anglais)

Le jeu s'affiche en **français** pour les joueurs dont le compte Roblox est en français, et en **anglais** pour
tous les autres. Chaque joueur peut changer dans **Paramètres (roue dentée) › LANGUE : FR / EN** (sauvegardé dans
son profil, clé `ParamLangue`).

- On continue d'**écrire tous les textes en français** dans le code : `client/TraductionInterface.client.lua`
  traduit tout seul l'interface (PlayerGui), les panneaux 3D, les invites « E » et les messages système du chat.
- La **traduction automatique de Roblox** est coupée sur toute l'interface (`AutoLocalize = false`, posé par ce même
  script, 16/12) : elle traduisait une partie des textes selon la langue du compte, même chez un joueur réglé en
  français. Joueur en français → tout en français ; sinon tout en anglais par notre dictionnaire.
- Module `Partage › Langue` : `Langue.actuelle()`, `Langue.t(texte)`, `Langue.changer("en")`. Le dictionnaire
  `Partage › Langue › Anglais` est **généré** : ne pas le modifier à la main.
- Il traduit les phrases exactes et les phrases à trous (« Vendu {1} minerais » traduit « Vendu 12 minerais »,
  les noms dans les trous sont traduits aussi). Un texte inconnu reste en français.
- Les boutons du rail traduisent leur libellé complet avant de le découper en titre et sous-titre.
- Pour qu'un texte ne soit jamais traduit (pseudo d'un joueur…) : attribut `PasTraduire = true` sur l'objet.
- Code qui relit un texte affiché : ne pas comparer `.Text` à une phrase française (elle a pu être traduite).
- L'**inscription en cristaux** au-dessus du portail de la mine est en 3D, donc pas traduite par le dictionnaire :
  `monde/Mine.lua` pose une version par langue (`INSCRIPTION_LANGUES` : « LA GRANDE MINE » / « THE GREAT MINE »,
  modèles `Texte_fr` / `Texte_en`) et `client/InscriptionLangue.client.lua` cache chez chaque joueur celles qui ne
  sont pas dans sa langue. Une nouvelle version doit garder 14 caractères et finir par E (le nain pioche ce E) ;
  ses lettres doivent exister dans `POLICE_CRISTAL`.

**Après avoir ajouté des textes au jeu** (depuis la racine du dépôt) :
1. `python outils/traduction/extraire.py` → liste les textes sans traduction dans `outils/traduction/a_traduire.json` ;
2. ajouter leur traduction dans `outils/traduction/traductions_en.json` (demander à l'agent IA) ;
3. `python outils/traduction/construire.py` → régénère `src/partage/Langue/Anglais.lua`.

## Sauvegarde

`src/server/Donnees.lua` sauvegarde les **Pièces**, les **pioches achetées**, la **pioche équipée** et la **progression de la Guilde**
(DataStore `JeuMine`, une clé par joueur). Sauvegarde automatique toutes les 60 s, au départ du joueur
et à la fermeture du serveur. Le profil est verrouillé par le serveur qui l'utilise : impossible de
dupliquer des pièces en changeant vite de serveur. Si la sauvegarde ne se charge pas, le joueur est
renvoyé avec un message plutôt que de jouer sur un profil vide (qui écraserait le vrai).
**Depuis le 11/12** : avant de renvoyer quelqu'un, le serveur réessaie pendant ≈ 2 min (8 séries, attente 5 → 15 s) et
l'écran de chargement reste affiché (« Récupération de ta sauvegarde… ») : avant, le joueur arrivait dans le jeu sans
sauvegarde ni tuto, puis était déconnecté au bout de ~35 s. Un verrou laissé par un serveur planté est repris après
100 s (au lieu de 150). Une sauvegarde illisible n'est jamais réécrite : la raison exacte s'affiche dans la console du
serveur (F9 › Server : « [Donnees] … renvoyé : chargement impossible (lecture : …) »).

Pour la tester dans Studio : **Fichier › Paramètres du jeu › Sécurité › Enable Studio Access to API Services**
(la place doit être publiée). Sans ça, le jeu marche mais rien n'est enregistré (avertissement dans la sortie).
Avec l'accès aux API, un **Test** local lit la vraie sauvegarde **sans jamais l'écrire** (ni verrou), donne
5 000 000 de pièces (`ARGENT_TEST_STUDIO`) et 50 de chaque minerai. **Team Test** (pour jouer à plusieurs pendant la
conception) tourne sur les serveurs Roblox : il charge ET sauvegarde la vraie sauvegarde, la progression reste d'une
session à l'autre.

**Version 5 (refonte de l'économie) : remise à zéro.** Au premier chargement par un serveur en v5, la progression
repart de zéro (pièces, pioches, sac, objets forgés, équipement, quêtes, fragments). Gardés : carnet de pêche, record
de l'arène, minerais découverts. L'ancienne progression est copiée dans le champ `archive` de la sauvegarde (jamais lu
par le jeu) pour pouvoir la rendre. Testé en Team Test : profil remis à zéro, carnet de pêche gardé. Une sauvegarde
en v5 n'est plus lisible par un serveur v4 (ancienne version publiée, s'il y en a une) : tout le monde joue avec le code actuel.

## Caméra des tunnels privés

Dans les tunnels privés (mines privées), la caméra est forcée en **1re personne**. En ressortant, elle repasse en
3e personne. La mine publique et les grottes profondes gardent la caméra libre. `src/client/CameraMine.client.lua`
lit l'attribut joueur `CoucheMine` calculé par le serveur à partir des limites de sa mine.
**Lampe frontale** (12/12, `src/client/LampeFrontale.client.lua`) : dans sa mine privée seulement, à partir de 10 m de descente (s'éteint au-dessus de 9 m), une petite lampe
chaude suit le regard (SpotLight local sans ombres posé juste devant le front, faisceau serré 30°, + une lueur posée sur la paroi visée
(rayon depuis la caméra) qui dessine le rond même quand le projecteur est mal rendu, luminosité 6, portée 40, qui rattrape le regard avec
un léger retard, + minuscule halo pour la pioche) ; pendant qu'elle est allumée, `LumiereSouterraine` assombrit l'ombre
de la mine (attribut Lighting `LampeFrontale`) pour qu'on voie un vrai rond de lumière ;
elle scintille (souffle irrégulier, petites baisses brèves toutes les 3 à 8 s) et s'allume en clignotant en entrant.
12/12 (4e essai) : **rond de lumière dans la vision** : une vignette à l'écran (ScreenGui `LampeFrontaleVignette`, sous le
HUD) assombrit tout ce qui est hors du faisceau en 8 anneaux doux autour d'un disque clair (24 % de la hauteur d'écran),
qui suit le léger retard du faisceau et s'assombrit quand la lampe faiblit. Créée seulement quand la lampe est allumée. 13/12 : deux essais d'ombre plus forte (anneaux puis
dégradé + halo, version 465) jugés moins beaux par le joueur → retour au script de la version 464. 14/12 (style B « vieille lampe à pile », Rond agrandi le 14/12 (COTE_ROND 1,45 → 2,1).
choisi sur maquettes `maquettes-lampe/` du dossier de réalisation) : les anneaux sont remplacés par deux **images dessinées
pour le jeu** (dégradés lisses sans bandes) : `lampe_ombre` (rbxassetid 107714699647963 : transparente dans le rond, noire au
bord, léger anneau sombre de réflecteur) et `lampe_lueur` (114466156074246 : cœur clair, disque doux, halo chaud, qui suit
le scintillement), rond un peu sous le centre ; plus une fine poussière lumineuse qui flotte dans le faisceau.

## Tunnels privés (mines privées)

**Remonter** : dès qu'on est descendu sous le sol de la galerie dans sa mine privée, un bouton **[H] REMONTER**
apparaît à droite de l'écran avec la profondeur ; clic ou touche H = retour tout en haut de la mine (point d'apparition),
validé par le serveur (`src/server/RemonterMine.server.lua`, bouton : `src/client/RemonterMine.client.lua` ; le bouton se place juste sous le suivi des quêtes, sinon à 42 % de la hauteur).

Dans la caverne, les **4 portes « Tunnel privé »** (au centre, sans numéro depuis le 10/12 ; les 2 des bouts sont rebouchées : `D.PORTES_RETIREES`) sont encastrées dans la paroi : cadre en bois, lanternes et fond noir,
parvis en planches. Devant chaque porte, un **cercle lumineux** au sol (anneau de lumière blanche creux de 5,5 studs
de rayon) affiche « 0/1 ». Quand un joueur entre dedans,
le cercle passe à « 1/1 », lance une gerbe d'étincelles et une colonne de lumière, puis le joueur est téléporté
en moins d'une seconde dans **sa mine privée**. Un cercle ne prend qu'un joueur à la fois.

Une brume blanche et une lumière douce sont ajoutées côté client autour de chaque entrée marquée `CercleTunnel`.
Le centre de l'anneau reste dégagé. Les planches du parvis se rejoignent au niveau du seuil.

La mine privée est construite côté serveur pour ce joueur seul (au premier passage), sur une grille d'emplacements
loin de la carte et en hauteur (`D.MINES_PRIVEES_*` dans `Disposition.lua`, x ≥ 1400, y = 1040, écart 900 en X
sur 3 colonnes et 2000 en Z). Elle est détruite quand le joueur prend la Sortie ou quitte le jeu (moins de pièces répliquées). La galerie
étayée d'environ 21,33 × 56 studs (torches, rail et petit wagonnet, caisses, pioche plantée, toiles) est creusée dans un
**massif de roche** de 80 × 517 × 836 blocs de 2 studs. Le massif mesure 160 studs de large, 1034 de haut et 1672 de long.
Le fond se trouve à 1014 studs, soit **507 m**, sous la galerie (338 m avant l'épaississement des couches × 1,5 du 08/12). La descente ouverte au bout de la galerie mesure
32 studs de large et 32 horizontalement, avec un dénivelé d'environ 11 studs. Le massif entoure la galerie et la descente avec au moins 3 blocs de roche
minable sur les côtés, au-dessus et derrière la galerie (`MARGE`), dans la couleur de la couche (terre battue en haut).
Grille virtuelle côté serveur : le massif est plein par défaut, seules les cases creusées sont mémorisées, et seuls les
blocs exposés à l'air existent en Parts (tag `BlocMine`, attributs `Colonne`, `Ligne` = 1 en bas, `Couche` = 1 à l'avant,
derrière la galerie, dans `MurDeBlocs`) ; les cases de la galerie ne font pas partie du massif. Sur les 6 faces du massif,
une couche de **roche-mère inminable** de 4 studs : pavés presque noirs (`RocheMere*`, attribut `Inminable`),
reconnaissables au premier coup d'œil puisqu'aucune couche de minage n'a cet aspect ; la pioche n'y retire rien.

**Couches de minage** (`src/partage/CouchesMine.lua`, source unique) : 8 couches selon la profondeur, chacune avec sa
couleur et sa matière de roche (limites légèrement ondulées), ses minerais et son palier de pioche requis. Le 08/12, les
couches ont été épaissies × 1,5 (environ 67 m chacune au lieu de 45) pour rester plus longtemps dans chacune ; les
contrats de descente demandent aussi × 1,5 de profondeur, pour la même récompense.

| # | Couche | Profondeur | Minerais (du plus fréquent au plus rare) |
|---|---|---|---|
| 1 | Terre battue | 0–60 m | Charbon, Soufre, Quartz |
| 2 | Grès | 60–128 m | Charbon, Soufre, Quartz, Argent |
| 3 | Roche grise | 128–195 m | Quartz, Argent, Obsidienne |
| 4 | Basalte | 195–255 m | Obsidienne, Givrite, Argent |
| 5 | Glacier | 255–323 m | Givrite, Émeraude, Rubis |
| 6 | Cristaux | 323–383 m | Émeraude, Rubis, Lunarite |
| 7 | Magma | 383–450 m | Magmaïte, Lunarite, Diamant |
| 8 | Néant | 450–507 m | Diamant, Orichalque, Néantite |

**Force requise par couche (08/12, remplace les paliers de pioche pour la roche et les minerais)** : chaque couche
demande une Force 💪 minimale (`CouchesMine.FORCE_COUCHES`) : Terre battue 0, Grès 500, Roche grise 4 000, Basalte 25 000 (14/12 ; avant 300, 2 000, 20 000),
Glacier 80 000, Cristaux 300 000, Magma 1 000 000, Néant 3 000 000. `CouchesMine.ecartForce(palier, force)`, vérifié côté
serveur (`MinePrivee`, `PiocheBraise`) :
- Force < ⅓ du requis : **impossible** (« Il te faut 💪 N de Force pour … ») ;
- entre ⅓ et le requis : **très lent** (comme l'ancien écart 1) ;
- au-dessus : normal, puis **accélération proportionnelle** : chaque fois que la Force fait ×3 le requis de la couche, la
  roche cède d'un cran plus vite (trou plus grand, comme la surpuissance). Une couche profonde demande donc beaucoup plus
  de Force pour la même accélération qu'une couche du haut.
- Gain : `Force.BASE` (2) × multiplicateur de la pioche par coup. Rythme visé : Grès vers 3 min, Roche grise vers 10 min.
- Anciens profils (sans `force`) : `Donnees` leur donne au chargement la Force requise de la couche de leur meilleure
  pioche, pour ne bloquer personne. Les paliers de pioche ci-dessous restent utilisés pour cette migration et le coup spécial.

**Paliers de pioche (crescendo)** : chaque couche a un `palier` (1 à 8) et chaque pioche aussi
(`CouchesMine.PALIERS_PIOCHES`, réglages centralisés). Un minerai a le palier de la 1re couche où il apparaît
(`PALIERS_MINERAIS`, calculé ; minerais de la mine publique et des grottes : palier 1, donc inchangés).
Écart = palier requis − palier de la pioche, vérifié **côté serveur** (`MinePrivee.creuser` pour la roche,
`PiocheBraise` pour les nœuds via leur attribut `Palier`) :
- **≤ 0** : normal ;
- **1** : presque impossible — roche : la zone ne cède qu'au bout de `COUPS_DUR` (10) coups ; minerai : dégâts × `FACTEUR_DUR` (0,1) ;
- **≥ 2** : impossible — le coup ne fait rien (« clang » + étincelle rouge) et le joueur lit
  « Il te faut une meilleure pioche (X) pour cette couche / ce minerai » (RemoteEvent `AvisMine`, 1 avis / 1,5 s au plus).

| Pioche | Palier | Couches normales | Couche suivante (très lente) |
|---|---|---|---|
| Bûcheron (Bois, départ) | 1 | 1 Terre battue | 2 Grès |
| Silex (Pierre) | 2 | 1–2 | 3 Roche grise |
| Cuivre | 3 | 1–3 | 4 Basalte |
| Fer, Quartz | 4 | 1–4 | 5 Glacier |
| Givre | 5 | 1–5 | 6 Cristaux |
| Volcan | 6 | 1–6 | 7 Magma |
| Céleste | 7 | 1–7 | 8 Néant |
| Démon, Néant, Légende | 8 | toutes | — |

Au viseur (`ViseurPioche.client`) : rond blanc = normal, **orange « TRÈS DUR »** + jauge de progression (envoyée par
le serveur), **rouge « TROP DUR » + cadenas** = hors de portée (affichage seulement, d'après l'attribut `Palier` des blocs).

**Repère des minerais** (`src/client/RepereMinerais.client.lua`, 07/12) : à moins de 14 studs, un minerai minable (tag
`Minerai`) est entouré d'un contour jaune-orangé (Highlight local, mode « Occluded » : rien à travers la roche), en fondu,
qui disparaît en s'éloignant. Seuls les 4 plus proches sont entourés (Roblox limite le nombre de Highlight affichés).

**À l'écran** (`src/client/CoucheMine.client.lua`) : dès qu'on est dans sa mine, un bandeau en haut (dans la barre du haut de Roblox, au centre) affiche
« COUCHE 4 · BASALTE · −142 m », la barre de profondeur découpée en couches avec un repère, et les minerais de la couche
(silhouette « ? » tant qu'on n'en a jamais miné). En descendant dans une couche plus profonde : grande annonce
« Nouvelle couche ! ». Le serveur tient les attributs joueur `CoucheMine` (index) et `ProfondeurMine` (m) dans
`RemonterMine.server.lua`.

**Minerais** : la roche ne rapporte rien. Le massif est découpé en paquets de 3 × 3 × 3 cases, chacun abrite au plus un
**nœud de minerai enfoui**, tiré dans les minerais de sa couche (tirage nouveau à chaque visite : pas de farm des mêmes
nœuds ; les 12 nouveaux minerais de `Partage › MineraisPropositions` n'existent que dans la mine privée). C'est le même
rocher 3D que dans la mine publique (`Partage › MineraisModeles.construire`, réduit à 80 %), créé seulement quand une case
voisine est creusée. Les minerais Épique et plus (Émeraude, Rubis, Lunarite, Magmaïte, Diamant, Orichalque, Néantite)
ont leurs **effets spéciaux** comme dans la vitrine (cristaux géants, halo, éclats, anneau de runes, lune, étincelles),
ajoutés en local par `src/client/EffetsMinesPrivees.client.lua` (module `src/client/EffetsMinerais.lua`). On le
frappe en le visant (rayon serveur tête → point visé ; tag `Minerai`, `PV` ; seul le propriétaire de la mine peut le casser) ; cassé, il va
au sac (`MineraiCasse` → `Minerais.server` → `Donnees.ajouterMinerai`) et sa case reste creusée.

**Creuser** : un viseur (rond + point blanc) est toujours affiché au centre de l'écran
(`src/client/ViseurPioche.client.lua`). Le clic maintenu est rythmé par le client (`PiocheAnimation.client`) : au début
du geste il prévient le serveur (`GestePioche`, relayé aux joueurs proches pour l'animation) ; au moment où la pioche
touche, `src/client/FrappeLocale.lua` prédit le résultat et le montre tout de suite (blocs cachés, éclats, son, recul de
caméra), puis envoie la frappe (`FrappePioche` : point visé, résultat prédit, numéro). Le serveur (`PiocheBraise.server`)
décide de tout et répond « fin » : les blocs que le serveur n'a pas retirés réapparaissent. 12/12 : **couche d'avance**
(`MinePrivee.avancer` / `exposer`) : les cases pleines derrière chaque bloc visible ont déjà leur Part (attribut
« Avance », pas de minerai d'avance), sinon un bloc cassé d'un coup laissait voir une image de vide noir avant la réponse
du serveur ; les blocs d'avance ne comptent ni comme visibles ni pour le nombre de coups (serveur et `FrappeLocale`). 13/12 : `FrappeLocale`
ne cache plus les blocs d'avance (une pioche avancée creuse plusieurs tranches : cacher la tranche d'avance montrait le
vide derrière) ; ils partent avec la réponse du serveur, qui crée les blocs de derrière en même temps. 13/12 (optimisation) :
`BlocsAvance.client` rend les blocs d'avance invisibles chez le joueur (`LocalTransparencyModifier`, cachés derrière la
paroi : la moitié des blocs de la mine n'est plus dessinée) ; `FrappeLocale.reveler` rallume ceux qui touchent un trou
prédit, et ils reviennent d'eux-mêmes quand le serveur retire l'attribut « Avance ». `MouchetureRoche.client` ne
parcourt plus tous les blocs toutes les 0,4 s : il demande seulement ceux à moins de 30 studs (`GetPartBoundsInRadius`). 13/12 (2e passe) : les blocs de la mine ne projettent plus d'ombre (`CastShadow = false` dans
`MinePrivee.creerBloc` : la coque de roche-mère coupe déjà le soleil, les lumières de la mine n'ont pas d'ombres) et les
paillettes ne vont que sur les faces tournées vers la caméra (3 au plus au lieu de 6). La forme du trou est calculée
au même endroit des deux côtés (`Partage › GeometrieMine.boites`). Le serveur valide la frappe (≤ 8 studs de la tête,
cadence de la pioche avec 0,12 s de tolérance, rayon serveur jusqu'au premier bloc touché) et `MinePrivee.creuser` retire, dans SA mine seulement,
un trou aligné sur la grille : 2 × 3 blocs devant, 2 × 2 vers le bas, plus profond avec la surpuissance (voir
« Surpuissance, record de profondeur et prochaine pioche »). Sans roche visée à portée : coup dans le vide (08/12 : plus de repli devant soi / sous les pieds, seul le bloc visé par le curseur casse).

**11/12, trois correctifs.** Les blocs cachés chez le joueur restent solides jusqu'à la réponse du serveur, et
`RemonterMine.server` ramène au dernier endroit sûr un joueur entré dans la roche pleine (`MinePrivee.dansRoche`), sans
compter de record : on ne tombe plus au fond du massif. `PiocheAnimation.client` arrête la série de coups dès qu'une
fenêtre ou un message s'ouvre (`Curseur`, attribut `Fige`) ; il faut recliquer ensuite. L'écran de chargement attend la
tenue 3D du personnage (12 s au plus) : sans elle, il est invisible.

**Roche qui se fend** : un bloc d'une couche du même palier que la pioche encaisse `CouchesMine.COUPS_NIVEAU` coups
(2), un de plus dans la roche dense (zones d'environ 30 %, `CouchesMine.dense`) ; une pioche plus forte le casse d'un
coup. Le serveur compte les coups par case (`mine.degats`, attribut `Degats` du bloc) ; le client montre des fissures
qui s'étendent à chaque coup (`src/client/FissuresBlocs.lua`, SurfaceGui locales) et un choc de plus en plus aigu
(`SonsMinage.FISSURE`, `hauteurFissure`). Prédit comme le reste (issue « fissure » de `FrappeLocale`) Tout le trou d'un coup cède
ensemble, au nombre de coups de son bloc visible le plus solide : il ne part jamais par morceaux.

**Aperçu du coup** : `src/client/ApercuCoup.client.lua` pose un cadre fin sur la face de ce que le prochain coup
touchera (`FrappeLocale.apercu`, même visée et mêmes règles que la frappe) : blanc pour la roche, doré pour un nœud
(boîte entière), orange très dur, rouge hors de portée. Le cadre glisse d'une cible à l'autre et reste un peu en
dedans des bords, pour rester visible au fond d'un trou.

**Coup parfait** (détendu le 08/12) : tous les 4 à 6 coups d'une série, un anneau doré se resserre sur le viseur en
0,75 s, quelle que soit la vitesse de la pioche (`src/client/RythmePioche.lua`). Un nouveau clic quand il touche le viseur
(0,2 s avant à 0,15 s après) rend le coup suivant parfait : la roche compte deux coups, un nœud prend × 1,75
(`CRITIQUE_MINERAI`), avec « PARFAIT ! », onde dorée et choc grave (`SonsMinage.PARFAIT`). Aucune punition : un clic trop
tôt ou pas de clic, l'anneau s'efface. Le clic maintenu mine toujours normalement. Le serveur ne l'accepte qu'en série
(`MARGE_PARFAIT`) et jamais deux fois en moins de `ESPACE_PARFAITS` (1,2 s).

**Hitstop** : quand un bloc cède, l'impact du geste reste figé un peu plus longtemps (`GEL_CASSE` 50 ms, `GEL_PARFAIT`
80 ms en plus du figé de 50 ms, `PiocheAnimation.client`) ; la cadence ne change pas.

**Coups spéciaux de la pioche** (08/12) : un coup qui touche la roche de sa mine part parfois en **Fracas** (cube 3 × 3 × 3,
2,5 % + 0,4 % par palier de pioche) ou en **Onde de choc** (boule de rayon 2,5 blocs, 0,6 % + 0,2 % par palier) ; filet :
au bout de 50 coups dans la roche sans coup spécial, le suivant est un fracas (`COUPS_SPECIAUX` dans
`PiocheBraise.server`). La roche cède en cascade, du centre vers l'extérieur, un anneau toutes les 0,07 s
(`MinePrivee.fracas`) ; seule la roche que la pioche casse à son niveau part (jamais la roche dure, jamais un nœud, qui
apparaît). Chaque bloc retiré tire sa trouvaille. Chez le mineur (`PiocheFX` « special ») : grondement, nom en grand,
chaque anneau sonne un demi-ton plus haut, éclats et secousse qui montent, carillon final.

**Gravats** : quand un bloc cède, 2 ou 3 vrais morceaux de sa roche roulent vers le mineur, restent 5 s au sol puis
s'enfoncent (`gravats` dans `PiocheBraise.client`, 30 au plus, seulement chez ce client).

**Filons, roche mouchetée et trouvailles** : les nœuds suivent des nappes minces (bruit lent, 12 % du massif) où ils
sont bien plus fréquents ; ailleurs plus rares, avec la même moyenne qu'avant (`MinePrivee.VEINE`, calculé par couche).
Une région de 10 cases garde le même minerai. Autour des nappes (16 %), la roche est un peu teintée et porte l'attribut
`Veine` : `src/client/MouchetureRoche.client.lua` y pose des paillettes de la couleur du minerai (près du joueur
seulement). Casser de la roche donne parfois une trouvaille (`TROUVAILLES` dans `PiocheBraise.server`) : roche
mouchetée 8 % d'un minerai du filon (déjà découvert, si le sac a de la place), sinon 6 % d'une pépite
(2 + 2 × palier pièces) et 1 % d'une géode ; effet, son et texte flottant chez le mineur (`PiocheFX` « trouvaille »).
La géode est un second tirage (`TIRAGE_GEODE`) : commune 70 % (× 10), rare 25 % (× 25), épique 5 % (× 60). Un amas de
cristaux sort de la roche, tremble en tintant de plus en plus haut, puis s'ouvre au bout de 1,1 s sur la couleur et le son de
sa rareté ; les pièces n'arrivent qu'à l'ouverture.

**La rareté qui s'entend et qui se voit** (lot 3, 08/12) : chaque minerai cassé joue, en plus du son commun, une
signature propre à son rang de rareté (`SonsMinage.RARETE`, de rien pour Commun à une gamme de clochettes pour Divin).
À partir de Rare, un pilier de lumière de sa couleur monte du nœud (plus haut et plus long selon la rareté), avec
« RARE · Obsidienne » en texte flottant (`pilier` et `butin` dans `PiocheBraise.client`).
**Compteur de butin** : sous le viseur, « +5 minerais · 230 pièces » se cumule tant que le butin arrive (minerais à
leur prix de vente de base, pièces des pépites et géodes) ; chaque ajout fait sauter le compteur et sonne un tic un
demi-ton plus haut (`SonsMinage.TIC_BUTIN`, jusqu'à une octave) ; il s'efface 3 s après le dernier ajout.

**Casser un nœud** : le minerai cassé vole jusqu'au mineur (éclats qui jaillissent puis rejoignent le joueur, traînée et
lumière dès la rareté 4), avec un éclair de la couleur de la rareté et une secousse (`PiocheFX` « butin »). Si le sac
est plein, le coup qui casserait le nœud le laisse à un fil de PV et prévient le joueur (`SacPlein`) : rien n'est
perdu. Si le sac n'a de la place que pour une partie du butin (bonus de série), le reste est ajouté hors limite.

Le cercle « Sortie » derrière le point d'apparition ramène le joueur devant le tunnel qu'il avait pris.

| Fichier | Rôle |
|---|---|
| `src/monde/CercleLumineux.lua` | Construit un cercle (anneaux néon, lueurs, compteur) et ses effets (`etat`, `activer`). |
| `src/monde/MinePrivee.lua` | Construit / retrouve / libère la mine privée d'un joueur (galerie + mur de blocs). |
| `src/server/CerclesTunnels.server.lua` | Détection serveur des cercles (boucle 0,1 s, morts ignorés, délai 2,5 s), streaming puis téléportation aller et retour. |
| `src/client/HalosTunnels.client.lua` | Halos des entrées détectées par le tag `CercleTunnel`. |
| `src/monde/Mine.lua` | Portes encastrées et parvis ; `preparerPortes` met à jour les cartes figées. |
| `src/monde/CaverneDecor.lua` | Mise en scène de la caverne (pont suspendu, cascade, rayons, frise, sanctuaire du cristal…), sans collision sur les passages. |

## Grottes profondes (expéditions de 1 à 4)

Dans la grande salle de la caverne, à droite du Tunnel VI, se trouvent le panneau « Grottes profondes » et **deux grands cercles lumineux « 0/4 »**
côte à côte devant l'arche (anneau épais, liseré, lueur au sol ; halo animé côté client par `src/client/HalosGrottes.client.lua` : couronne qui respire, ondes, orbes qui tournent, étincelles, doré dès qu'un joueur attend). Le premier joueur qui entre dans un cercle devient le **chef** de ce groupe :
l'interface de choix de profondeur s'ouvre. Très peu de texte : seulement les niveaux (−50 m … −1900 m) et une
**barre de difficulté** calculée selon SON équipement (pioche, épée, défense casque + plastron + jambières), et à droite
les **minerais du palier** : petites pastilles 3D (les vrais modèles de minerai) qui se chevauchent, générées depuis
`Grottes.NIVEAUX`, **du plus fréquent au plus rare** (estimation `Grottes.partsMinerais`). Un minerai que le joueur n'a
**jamais miné** reste une **silhouette noire** avec un « ? » (infobulle « ??? ») ; dès qu'il en casse un (mine publique,
tunnel privé ou grotte), il apparaît en couleurs avec son nom (Charbon, Cuivre, Fer, Or) et sa fréquence. Au survol,
le niveau s'agrandit, la pile s'écarte et les rochers tournent. Le chef peut **inviter** des joueurs (amis en premier dans la liste) ; les autres peuvent aussi
simplement entrer dans le même cercle (« 2/4 »…).

**Taille de l'expédition (1 à 4 joueurs)** : en haut du panneau Groupe, le chef choisit **Solo, 2, 3 ou 4** (tailles plus petites que le
groupe actuel grisées ; souris, tactile et manette). Tant qu'il n'a rien choisi, la taille suit le nombre de membres ; une fois choisie,
le cercle affiche « n/taille » et personne ne peut plus entrer ni accepter une invitation au-delà. Le départ n'est possible
qu'avec **exactement** ce nombre de membres (vérifié par le serveur, message « Il faut 4 joueurs dans le groupe » ; paliers voilés
tant que ce n'est pas le cas). Le panneau affiche « Expédition à 3 · Monstres ×1,9 PV ». La difficulté suit la taille
(`Grottes.DIFFICULTE_TAILLE`, attribut `TailleExpedition` sur la grotte, `Membres` = liste des joueurs autorisés) :

| Taille | PV des monstres | Dégâts | Nombre de monstres | Minerais | Taille de la grotte (x/z) |
|---|---|---|---|---|---|
| Solo | ×1 | ×1 | ×1 | ×1 | ×1 |
| 2 | ×1,5 | ×1,15 | ×1,4 | ×1,6 | ×1,1 |
| 3 | ×1,9 | ×1,25 | ×1,7 | ×2,1 | ×1,2 (+1 salle sur la chaîne) |
| 4 | ×2,3 | ×1,35 | ×2 | ×2,6 | ×1,3 (+1 salle, +2 salles annexes et galeries) |

PV et dégâts s'appliquent à tous les monstres de la grotte (gardes, renforts, événements, arène, boss : Exécuteur, Titan, Roi déchu,
Léviathan, Gardien des astres, y compris leurs attaques spéciales). Récompenses inchangées (chacun garde ses minerais ; butins de boss
par joueur). Un joueur peut appartenir à un seul groupe à la fois. Quand un chef choisit un niveau, le serveur génère une **grotte aléatoire** réservée à son équipe. Les deux équipes peuvent se former en parallèle et partir vers des grottes distinctes. Le cercle « Sortie » de la grotte ramène devant le cercle de départ. La grotte est détruite
quand plus personne n'est dedans (sortie, mort ou départ du jeu).

La plateforme d'entrée est générée au démarrage dans `Workspace.EntreeGrottes`. Une dalle commune porte les deux cercles et trois marches jointives mènent au seuil. Les rails, traverses et runes sont décoratifs.

10 paliers (réglages dans `src/partage/Grottes.lua` ; `DERNIER_OUVERT` = dernier niveau ouvert aux joueurs, les suivants
n'existent que dans Studio ; `taille` agrandit la grotte d'un niveau) : plus on descend, plus les minerais sont **rares et résistants**
(du charbon à −50 m jusqu'à surtout de l'or à −500 m) et plus les **mobs** sont dangereux (chauves-souris, zombies,
rampants, brutes, et l'Exécuteur maudit en boss à −500 m ; au-delà, mobs recolorés et bien plus forts). Tous les paliers
sont sélectionnables (pas de déverrouillage progressif). Chaque palier a un équipement **conseillé** :

| Palier | Pioche (puissance) | Épée (dégâts) | Défense |
|---|---|---|---|
| −50 m Galeries humides | 1 | 6 | 0 |
| −100 m Cavernes oubliées | 1,6 | 19 | 10 |
| −200 m Abîme de fer | 2 | 49 | 25 |
| −350 m Profondeurs ardentes | 4 | 124 | 55 |
| −500 m Cœur maudit | 8 | 230 | 100 |
| −700 m Glacier éternel | 10 | 310 | 140 |
| −900 m Abysses engloutis | 12 | 420 | 190 |
| −1200 m Néant étoilé | 12 | 560 | 250 |
| −1500 m Mine du Soleil enfoui | 12 | 680 | 310 |
| −1900 m Faille des Tempêtes | 12 | 800 | 380 |

Les paliers 6 à 10 dépassent l'équipement forgeable actuel : prévus pour de futures recettes de forge avec les nouveaux minerais
(premières recettes : Lame / Heaume des marées, lunarite + magmaïte, butin du Léviathan des abysses).

Combat : les mobs (sans Humanoid, déplacés par le serveur) se battent à l'épée ; la défense réduit les dégâts reçus
(`défense / (défense + 150)`, réduction plafonnée à 75 % : `Grottes.DEFENSE_MOITIE`, `Grottes.REDUCTION_MAX`). Coup reçu : le mob flashe orange et lâche quelques éclats
(`src/client/EffetCoupMob.client.lua`, déclenché par l'attribut `DernierCoup` posé par le serveur). Les nœuds de minerai se cassent à la pioche, par n'importe quel membre de l'expédition.

**Relief** : les salles sont à des hauteurs très différentes (jusqu'à ~36 studs d'écart), reliées par des pentes
(≤ ~32°) ou des galeries en marches de 2 studs ; certaines salles sont hautes, certains passages bas (plafond ≥ 11) ;
fosses peu profondes (≤ 4 studs, on en ressort) et corniches (≤ 4,5 studs, à sauter). Tout reste praticable à pied,
la salle du fond et le cercle de sortie sont toujours reliés.

**Zone sûre** : ni minerai ni mob ne naît dans un rayon de `Grottes.ZONE_SURE` (55 studs) autour de l'arrivée, et
les mobs n'entrent jamais dans le refuge (`Grottes.ZONE_REFUGE`, 25 studs). La chaîne départ → boss est creusée en
dernier et vérifiée (sinon la grotte est regénérée avec une autre graine).
**Taille** : bloc de roche 360 × 190 × 360 studs (1,5 × l'ancien) ; salles de 21 à 30 studs de rayon, galeries
de ~24 à 33 studs de large, chaîne départ → boss de ~240 studs ; marches, pentes et corniches gardent leurs hauteurs.
**Minerais en gisements (« zones de chaleur »)** : chaque nœud cassé a 50 % de chance de donner son minerai (réglage `CHANCE_DROP_MINERAI_GROTTE` dans `Minerais.server.lua`) ; `nombreMinerais` nœuds par grotte
(−50 m 12–14, −100 m 12–13, −200 m 11–13, −350 m 11–13, −500 m 11–13, −700 à −1200 m 11–13), regroupés en **3–4 gisements de 2 à 5 nœuds**
dans une même salle / alcôve (affleurant dans les murs ou le sol), jamais dans la zone sûre. Chaque gisement a un
type dominant différent (70 % des nœuds) ; les 30 % restants sont tirés au poids. Un minerai `dominant = false`
ne domine jamais un gisement : il reste rare.

| Palier | Minerais (part estimée des nœuds) |
|---|---|
| −50 m | Charbon ~91 %, Cuivre ~9 % (≈ 1 par grotte) |
| −100 m | Charbon ~35 %, Cuivre ~34 %, Fer ~31 % |
| −200 m | Fer ~37 %, Or ~34 %, Cuivre ~29 % |
| −350 m | Fer ~51 %, Or ~49 % |
| −500 m | Or ~56 %, Fer ~44 % |
| −700 m | Givrite ~35 %, Argent ~32 %, Obsidienne ~32 % |
| −900 m | Émeraude ~50 %, Rubis ~50 % |
| −1200 m | Saphir ~52 %, Mithril ~48 % (seulement ici) |
| −1500 m | Lunarite ~52 %, Magmaïte ~48 % |
| −1900 m | Diamant ~47 %, Orichalque ~45 %, Néantite ~8 % |

Répartition du 02/12 (couches 6 à 10). Les trésors, salles scellées et butins de boss peuvent donner d'autres minerais
en bonus. **Saphir** (Épique, 80 pièces, 190 PV) et **Mithril** (Légendaire, 100 pièces, 210 PV) : au sac, vendables chez
Gaspard, exposés dans la vitrine, et **forgeables chez Brom** (force 14,5 / 15,5) : épée et casque aux bases du rubis
(124 / 75) et de la lunarite (169 / 102), plastron et jambières avec leurs modèles assortis (`CasqueSaphir`, `PlastronSaphir`,
`JambieresSaphir`, `EpeeSaphir`, idem Mithril ; aperçus `previews/armes/sets_minerais/`). Saphir : plaques bleu nuit cerclées
d'or, grand saphir taillé, prismes sur les épaules et couronne de prismes sur le casque. Mithril : métal argent bleuté, filets
cyan lumineux, épaulières en plumes, casque ailé à crête lumineuse, épée en feuille.

**Minerais découverts** : profil `mineraisDecouverts = {[id] = true}` (`src/server/Donnees.lua`, champ ajouté sans
changer de version ; ancien profil → déduit du sac et des objets forgés). Mis à vrai par le serveur à chaque minerai
cassé (`Minerais.server.lua`, événement `MineraiCasse`), répliqué par l'attribut joueur `MineraisDecouverts`
(« Charbon,Bronze »). Le menu se met à jour en direct.
**Animation de découverte** (`src/client/DecouverteMinerai.client.lua`) : au premier minage d'un minerai, popup plein
écran refait le 13/12 (`src/client/RevelationMinerai.lua`), en deux versions selon la rareté. Commun, Peu commun, Rare
(≈ 3 s) : un rai de lumière tombe du plafond, la poussière flotte dedans, le minerai 3D sort de l'ombre. Épique,
Légendaire (≈ 4 s) : le rai éclaire d'abord une roche, trois coups la fissurent (la couleur du minerai passe par les
fentes), elle cède et le minerai s'élève dans la lumière. La lumière a la couleur du **minerai** (table `LUMIERES`, à
compléter pour un nouveau minerai ; sinon déduite de sa couleur), la rareté n'est plus qu'une pastille sous le nom. Lueurs
douces : texture intégrée à Roblox, aucun import. Le client compare l'attribut `MineraisDecouverts` avant / après.
Le serveur fige le joueur (attribut `Fige`, `Minerais.server.lua`) : 0,5 s, sans déplacement ni coup de pioche / d'épée.
Pour les 3 plus rares (Diamant, Orichalque, Néantite) : **cinématique** de 12 s (`src/client/CinematiqueMinerai.lua`).
Fondu blanc, le mineur est transporté dans un **monde à thème** (`src/client/ThemesMinerais.lua`, construit en local
loin de la carte, en (-6000, 800, -6000)) : Grotte de cristal (Diamant), Sanctuaire d'orichalque au couchant
(Orichalque), île flottante dans le Néant (Néantite). Une copie du mineur (clone sans scripts) marche avec la vraie
animation de marche, s'arrête, regarde à gauche et à droite, va au minerai qui s'illumine, se baisse, le prend à deux
mains et le brandit bras tendus au-dessus de sa tête ; le minerai brille de plus en plus, la caméra est secouée par
des ondes de choc, puis flash blanc et retour. Pendant ce temps le vrai personnage reste figé sur place (12,6 s) avec
un bouclier invisible (`ForceField` « BouclierDecouverte ») ; l'interface est masquée. **Test en Studio** : une rangée de chaque minerai est posée dans la plaine des mobs (z = 182, devant
l'arrivée) ; ils repoussent en 5 s et rejouent l'animation à chaque casse (RemoteEvent `DecouverteTest`).
**Mobs par groupes de 2–3** : chaque gisement est **gardé** par un groupe. Après détection, les mobs poursuivent
leur cible sans limite liée au point d'apparition. Ils perdent l'aggro à 100 studs du joueur et errent autour de leur
position actuelle. Les autres mobs errent aussi en groupes. Coup d'épée :
le serveur pose `CoupDirection` puis `DernierCoup` sur le mob (avant `PV`) et le repousse de ~3 studs en 0,18 s
(moins pour les gros mobs, à peine pour le boss, arrêté par les murs).

**Mobs par palier** (PV joueur 150 ; dégâts avant réduction par la défense ; réglages `mobs` / `nombreMobs` dans
`src/partage/Grottes.lua`) :

| Palier | Mobs (PV / dégâts) | Nombre |
|---|---|---|
| −50 m | Zombie mineur 36 / 8, chauve-souris 18 / 5 | 9–11 |
| −100 m | Zombie mineur 90 / 14, chauve-souris 35 / 9, rampant 70 / 12 | 10–12 |
| −200 m | Zombie à lame 240 / 26, zombie mineur 180 / 22, rampant 180 / 22, chauve-souris 70 / 14 | 11–13 |
| −350 m | Zombie mutant 650 / 50, zombie à lame 520 / 44, brute 1200 / 70, chauve-souris 140 / 26 | 11–14 |
| −500 m | Zombie mutant 1400 / 80, brute 2300 / 105, zombie à lame 1100 / 72 + boss Exécuteur 9000 / 170 | 12–14 |
| −700 m | Zombie mutant 2400 / 120, zombie à lame 1900 / 105, brute 3800 / 150, chauve-souris 700 / 60 (teintes de glace) + boss Titan de givre 15000 / 240 | 12–14 |
| −900 m | Crabe des abysses 3200 / 150, spectre 2600 / 140, rampant 3000 / 145, zombie mutant 4200 / 170 + boss **Léviathan des abysses** 24000 / 320 | 12–14 |
| −1200 m | Spectre 4200 / 210, zombie à lame 5200 / 230, brute 8500 / 300, chauve-souris 1600 / 130 + boss **Gardien des astres** 36000 / 420 | 13–15 |
| −1500 m | Momie royale, scarabée solaire, gardien chacal, esprit solaire + boss **Pharaon du Soleil** 83200 | voir `Grottes.lua` |
| −1900 m | Chevalier foudroyé, spectre d'orage, golem de tonnerre, wyverne d'orage + boss **Roi des Tempêtes** 120000 | voir `Grottes.lua` |

(Niveaux 9 et 10 : PV en jeu, ×1,6 inclus. Leurs mobs ont leurs propres modèles.)

Les mobs des paliers 6 à 8 réutilisent les modèles existants, recolorés par `teinte` / `teinteForce` / `lueur` (pièces néon)
et renommés par `nom` (attribut `Nom`, affiché sur la barre du boss) dans `Grottes.NIVEAUX` (`MobsGrotte.creerMob`).
Les boss des paliers 7 et 8 sont de **nouveaux mobs** (modèles provisoires MobsKit, à remplacer par les vrais) :
`MobsVoxels/LeviathanAbysses.lua` et `MobsVoxels/GardienAstres.lua` ; leurs attaques et récompenses : voir
« Boss des grottes profondes » plus bas.

**Décor et ambiance** (appelé à la fin de `GrotteGenerateur.construire`, purement décoratif, jamais dans les
gisements ni à l'arrivée) :
- **Palier 1 (−50 m) « Le Lac des Lueurs »** (`src/monde/GrotteLueurs.lua`, direction artistique dans le coffre
  Obsidian : *01 - Game Design / Grotte 50 m - Le Lac des Lueurs*) : grotte noyée bioluminescente. Camp des mineurs
  à l'arrivée (tente, brasero, table et carte) ; lacs turquoise lumineux creusés dans les salles (là où les gisements
  laissent le plus de place) avec nénuphars, algues, poissons, brume et galets lumineux ; cascade qui tombe du
  plafond dans le grand lac (son « Waterfall », Pro Sound Effects) ; forêt de champignons géants à spores ; voûte de
  vers luisants et fils perlés ; rais de lumière ; géodes cyan / améthyste ; lanternes à vers luisants ; rideaux de
  mousse ; méduses de spores qui flottent ; ruines naines (dallages, colonnes brisées) ; **arche runique** devant la
  salle du boss, gardée par **deux statues géantes de nains** (modèle de Gaspard en pierre) ; temple du boss
  (géode géante, braseros, ossements, cercle de runes, brume violette). **Lisibilité** : chaque salle a une lumière de
  voûte douce teintée par sa zone (plus des relais dans les grandes salles), les galeries un relais tous les 22 studs
  (`MAX_REMPLISSAGE`), les parois sont parcourues de **veines de cristal** néon ramifiées et le pied des parois est
  semé de galets lumineux. Le dossier `Guide` du modèle garde les points du chemin principal (départ → boss) pour les
  feux follets. Modèles : `blender/grotte_lueurs.py` →
  `assets/GrotteLueurs.fbx`, à importer dans `ServerStorage.Modeles3D`.
- **Autres paliers** (`src/monde/GrotteDecor.lua`) : stalactites (gouttes), stalagmites, colonnes, cristaux,
  champignons (`blender/grotte_decor.py` → `assets/GrotteDecor.fbx`), bassins, mousse, racines, restes de mine,
  torches, salle du boss. Le palier 1 réutilise ce module (options) pour les concrétions et les restes de mine.
- Côté joueur : `src/client/AmbianceGrotte.client.lua` (éclairage souterrain en fondu, bloom, réverbération de grotte,
  lueur de lanterne autour du joueur ; au palier 1, couleurs de la roche et de l'eau changées localement et teinte
  qui suit les zones « GrotteZone » : camp ambré, lacs cyan, forêt magenta, temple violet ; tout est restauré à la
  sortie) et `src/client/VieGrotte.client.lua` (méduses, poissons, pulsation des néons, papillons de nuit autour des
  lanternes, gouttes sonores) et `src/client/FeuxFollets.client.lua` (palier 1 : trois feux follets guides qui
  flottent devant le joueur jusqu'au boss, lucioles errantes, onde lumineuse sous chaque pas, lueur des méduses).
  Dans une grotte, AmbianceGrotte pose l'attribut `GrotteActive` sur Lighting et `LumiereSouterraine` se met en
  retrait (les deux scripts ne se battent plus pour l'éclairage).

**Sanctuaire et carte naine (palier 1, qui n'a pas de boss)**
- **Sanctuaire** (`src/server/Sanctuaire.lua`, appelé par `Grottes.server.lua` après les mobs) : quand un joueur
  franchit l'arche runique (22 studs), le modèle reçoit `SanctuaireEveil` → cinématique locale de 4 s
  (`src/client/Sanctuaire.client.lua` : bandes noires, caméra vers l'arche, 11 glyphes qui s'allument un à un, yeux
  des statues qui s'embrasent, titre « Le Sanctuaire de Haldur »). Puis une vague de **gardiens** (mobs du palier,
  pv ×3, aura violette ; 3 + 1 par joueur en plus, max 5) surgit dans le temple ; compteur à l'écran
  (`GardiensRestants`). Quand ils sont vaincus, le **coffre du sanctuaire** s'ouvre (`CoffreOuvert`) : chaque joueur
  peut l'ouvrir une fois (40 pièces, 3 Bronze et un fragment de carte).
- **Carte naine** (`src/partage/CarteNaine.lua`, `src/server/CarteNaine.lua`, `src/client/CarteNaine.client.lua`) :
  8 fragments d'histoire du royaume englouti. Chaque grotte du palier 1 cache 5 rouleaux (fond du grand lac,
  derrière la géode du temple, sous un champignon géant, sous un rideau de mousse, au fond d'une alcôve) ; chaque
  joueur peut ramasser chaque rouleau une fois et reçoit un fragment qu'il n'a pas encore (+15 pièces). Carte
  complète : +300 pièces. Sauvegardé dans le profil (`fragments`, attribut joueur `FragmentsCarte`).
- **Énigme runique** (`GrotteLueurs` section 17, `src/server/SecretsGrotte.server.lua`) : une porte naine scellée,
  creusée dans la roche pleine derrière la paroi d'une salle, montre 3 runes de couleur (cyan, magenta, ambre) dans
  un ordre tiré au hasard (`OrdreRunes`, lu de gauche à droite). Il faut activer les 3 **pierres runiques** de la
  grotte dans cet ordre ; une erreur éteint tout. Réussi : la porte s'enfonce dans le sol et ouvre une **salle
  secrète** (2 Fer, 1 Or, une géode, un fragment de carte en plus des 5 cachettes).
  Le couloir vers la salle fait 9 studs de large et 9 de haut, avec un sol plat, et la porte 8 × 9,5 (04/12) :
  l'ancien passage de 5 studs laissait une fente où le joueur ne passait pas. Seules les grottes générées après ce
  changement en profitent.
- **Barre des coéquipiers** (`src/client/BarreEquipe.client.lua`, toutes les grottes, 04/12) : à 2, 3 ou 4, une
  barre juste au-dessus de la plaque « Pioche 87 % » montre chaque coéquipier : son nom et une **boussole** (07/12,
  façon emoji ⬆️ ↗️ ➡️ : carré arrondi de 32 px, flèche tige + pointe qui tourne librement à 360° en douceur ;
  tout droit devant la caméra = vers le haut, à droite = 90°, derrière = vers le bas). Couleur de la flèche et du
  bord selon la distance rapportée à la taille de la grotte
  (12 / 25 / 42 % de sa largeur, avec un minimum de 30 / 60 / 110 studs) : blanc tout près, puis jaune, orange,
  rouge. Coéquipier hors de la grotte (mort, au village) : point gris à la place de la flèche. Le médaillon de combo remonte d'autant
  (attribut client `BarreEquipe`) pour ne rien chevaucher.
- **Cristaux de lueur** : un amas de cristal minable au pied d'une veine par salle (8 max ; nœud « Minerai » de type
  `Lueur`, cassé par `PiocheBraise` comme les minerais de la grotte) : +4 pièces et 12 % de chance d'un fragment.
- **Musique et sons** (`src/client/SonsGrotte.client.lua`) : nappe de grotte en continu et musique en fondu selon
  la zone (galeries « Stone Cocoon », forêt « Indoor Forest », lacs « Mercury Lake », temple « Rhythm Drone »,
  camp avec feu qui crépite) ; sons de la bibliothèque audio de Studio.
- **Grotte réactive** (`src/client/GrotteReactive.client.lua`, local) : les veines de cristal et les galets
  lumineux s'illuminent quand on passe près d'eux ; les champignons lâchent une bouffée de spores quand on les
  frôle ; chaque coup de pioche envoie une onde de lumière dans les veines autour (de la plus proche à la plus
  lointaine) et fait parfois tomber de la poussière du plafond.
- **Boussole des feux follets** (`src/client/BoussoleFeux.client.lua`, touche **F**, bouton « Boussole » sur
  mobile, Y à la manette) : un feu follet doré guide vers la cachette de fragment la plus proche **à pied** que le
  joueur n'a pas encore ramassée (plus court chemin dans le réseau des galeries, attributs `R<k>_<i>` du dossier
  `Guide` ; tout droit quand la cachette est en vue). Il pulse plus vite en approchant, dure 25 s, puis 40 s de
  recharge ; une plaque en bas à gauche donne l'état. La cachette de la salle secrète ne compte qu'une fois la
  porte runique ouverte. (PathfindingService répond « NoPath » dans ces grottes, d'où le réseau des galeries.)
- **Mobs à thème** (`Grottes.lua` → `mobsZones` du palier 1) : un groupe de mobs qui apparaît dans une zone du
  décor tire ses mobs dans la liste de la zone (`MobsGrotte.groupe`, parts « GrotteZone ») ; ces zones sont servies
  en premier au peuplement. Forêt : **Golem champignon** (lent, coriace, frappe des deux poings) ; lacs : **Crabe
  des lueurs** (rapide, fragile, pinces) ; temple : **Spectre nain** (fantôme translucide qui vole et frappe de sa
  lanterne). Les gardiens du sanctuaire gardent leur propre liste. Les 3 mobs sont écrits **en Luau** avec
  `src/partage/MobsKit.lua` (os, boîtes et clips d'animation décrits par du code, même format Data que les mobs
  exportés de Blender ; `Data.Transparence` pour les pièces translucides) ; ils apparaissent aussi dans la vitrine
  des mobs de la plaine.
- **Événements aléatoires** (`src/server/EvenementsGrotte.lua` + `src/client/EvenementsGrotte.client.lua`) : pendant
  l'expédition (premier après 1 min 30 à 2 min 30, puis toutes les 2 min 30 à 4 min), près d'un joueur hors du camp
  et jamais pendant le combat du sanctuaire, avec un grand bandeau d'annonce :
  - **pluie de cristaux** : 12 éclats tombent du plafond, on les ramasse en marchant dessus (+1 pièce, 25 s) ;
  - **nuée de chauves-souris** : 3-4 chauves-souris jaillissent derrière le joueur ;
  - **éboulement** : tremblement, poussière, gravats ; une veine apparaît (2 Bronze, ou Bronze + Or 30 %) ;
  - **luciole dorée** : elle fuit (12 studs/s) ; l'attraper en 30 s rapporte 25 pièces et 25 % de chance d'un
    fragment de carte.
  Test depuis la barre de commande (serveur) : `require(game.ServerScriptService.Jeu.EvenementsGrotte).forcer(exp,
  "pluie" | "nuee" | "eboulement" | "luciole", joueur)`.
- **Grand lac à passerelles** (`GrotteLueurs.lua`, section 2) : au centre de la plus grande salle (rayon ≥ 13), un
  lac recouvre le passage ; chaque galerie qui arrive dans la salle se prolonge par une **passerelle en bois**
  (planches, longerons, poteaux, rambardes, lanternes) jusqu'à un **îlot** central (colonne de roche et herbe,
  refaite après la mise en eau). La cascade tombe près de la rive. Les petits lacs restent hors du passage.
- **Pêche** (`src/partage/Peche.lua`, `src/server/PecheGrotte.server.lua`, `src/client/PecheGrotte.client.lua`) :
  pontons de pêche (invite « Pêcher ») sur l'îlot et sur la berge des petits lacs. Le bouchon flotte, puis « ÇA
  MORD ! » : il faut ferrer (clic, Espace, A, bouton à l'écran) quand le curseur passe dans la zone verte, 2 à 5
  fois selon le poisson (2 ratés = il s'échappe). 7 poissons du Commun au Légendaire (3 à 80 pièces), bien plus
  de rares sur l'îlot ; carnet de pêche sauvegardé (profil `poissons`, attribut « CarnetPeche ») ; parfois un
  vieux coffret avec un fragment de carte. Le serveur tire le poisson et refuse une prise trop rapide.
  Animation (client, tout local, bras posés par `RigIK`) : le perso se tourne vers l'eau, range son outil, arme la
  canne au-dessus de l'épaule et lance ; la ligne (Beam courbé) part en arc avec un sifflement, « plouf » (gouttes,
  ronds dans l'eau). Le bouchon flotte, la ligne se tend et se détend ; quand ça mord il plonge par saccades avec
  un « ! », la canne plie en rythme, la ligne vibre, le poisson se débat. Prise : le poisson voxel (couleurs de
  l'espèce) jaillit, frétille jusqu'au joueur avec une traînée de gouttes. Raté : la ligne casse (ou se détend) et
  le bouchon remonte. Pose relâchée à la fin ou si le joueur s'éloigne.
  Hors des grottes, le **coin pêche de la caverne** (petit ponton de bois du point d'eau du lobe est, `CaverneDecor.lua`, une seule invite) utilise la même invite,
  ouverte à tous (attribut `PecheLibre`, genre « caverne » : mêmes poissons et carnet, **1 pièce par prise**, jamais de fragment de carte).
- **Arène du temple** (`src/server/ArenaTemple.lua` + `src/client/ArenaTemple.client.lua`) : un gong (posé par
  GrotteLueurs sur le côté du temple) s'éveille quand le coffre du sanctuaire est ouvert. Le frapper lance 8
  vagues de plus en plus dures (crabes, golems, spectres, chauves-souris ; PV +14 % par vague) qui gardent le
  temple. Vague k vaincue : 10 × k pièces (une seule fois par vague et par expédition) ; les 8 vagues : +100 pièces
  et un fragment de carte. Plus de joueur vivant dans le temple pendant 4 s = fin. Record personnel sauvegardé
  (profil `arene`, attribut « RecordArene », affiché sur l'invite du gong). Gong de nouveau actif 20 s après.

### Grottes profondes : un univers par palier

`GrotteGenerateur` choisit le thème du palier dans sa table `THEMES` (palier sans thème : `GrotteDecor`). Les
thèmes 2 à 5 partagent `src/monde/GrotteTheme.lua` (sol / plafond / parois, décor hors du passage et des
gisements, budget de lumières et éclairage de lisibilité, zones « GrotteZone », veines et galets, fil du guide,
**fosse traversée de ponts** jusqu'à un pilier central dans la salle qui laisse le plus de place). Chaque thème
pose ses zones d'ambiance (musique de `SonsGrotte` par alias) et le dossier `Guide` (feux follets, boussole).
Dans les grottes 4 et 5, les cristaux et pointes visibles des gisements peuvent être frappés à la pioche. Ils s'effacent après la casse, y compris les minerais d'or de la corniche secrète des Rivières de lave.

| Palier | Thème | Ce qu'on y trouve |
|---|---|---|
| −100 m | `GrotteMine.lua` « La Mine oubliée de Brumefer » | Portail du puits n°3, galeries boisées (cadres de mine, lanternes), rails et wagonnets d'améthyste, **Grand Puits** (cheminée vers le haut, cage d'ascenseur, roue qui tourne, lumière du jour), **Cathédrale d'améthyste** (cristal-roi), éboulement, échafaudages, lanternes fantômes qui flottent, **Treuil géant** (engrenages qui tournent) et filon d'améthyste |
| −200 m | `GrotteFonderie.lua` « La Fonderie de l'Abîme » | Porte de la fonderie royale, **l'Abîme** (gouffre de fer en fusion, ponts à chaînes, pilier-enclume, chaînes géantes), **la Fonderie** (creuset suspendu qui déverse sa coulée, rigoles, lingotières, haut-fourneau), **salle des Rouages** (engrenages géants qui tournent), conduites de cuivre et braseros dans les galeries, **Grande Forge des Rois** (statue du nain forgeron) |
| −350 m | `GrotteLave.lua` « Les Rivières de lave » | Avant-poste de basalte, **lac de lave** qui brûle (ponts de basalte, îlot à l'obélisque d'obsidienne), chutes de lave, **forêt de basalte** (orgues hexagonales), **geysers de feu** à intervalles, pics d'obsidienne, cendres, **Trône de magma** du **Roi déchu** (voir plus bas). Toute la roche passe en basalte sombre (la lave craquelée seulement en berges) |
| −500 m | `GrotteCoeur.lua` « Le Cœur maudit » | Dernier camp d'une expédition, **le Vide suspendu** (gouffre sans fond, dalles runiques, rochers qui flottent), failles du vide qui aspirent la lumière, cristaux corrompus, runes maudites, esprits errants, ossements, **Arène du Cœur** (cœur de cristal géant enchaîné à la voûte au-dessus du combat du boss, piliers d'obsidienne aux flammes violettes, cercle de runes) |
| −700 m | `GrotteGlace.lua` « Les Cavernes de glace éternelle » | Bivouac gelé (tente, feu, traîneau), **lac gelé** (sol de glace glissant, poissons pris dans la glace, fissures), **aurores** sous les voûtes hautes, cristaux de givre, congères, nains gelés, neige, **Cathédrale de givre** (salle du boss : piliers de glace, lustre, nains agenouillés), **salle scellée** au trésor derrière une porte de glace (3 leviers gelés). Idées d'événements : blizzard, glace qui craque, nain qui dégèle |
| −900 m | `GrotteAbysses.lua` « La Cité engloutie » | Cloche de plongée, **Gouffre abyssal** (eau au fond, statue du dieu-poisson, méduses géantes), **cité engloutie** (colonnes, arches, escaliers, amphores), **récif** (coraux, anémones, algues, bénitiers), sources chaudes, plancton, **Sanctuaire du Léviathan** (squelette géant, perle sur l'autel). Idées : marée montante, courant, perle à rapporter |
| −1200 m | `GrotteAstres.lua` « L'Observatoire des astres » | Seuil aux pierres levées (lunette, table des cartes), voûtes étoilées, **Puits des étoiles** (nébuleuse, **planétaire** qui tourne, étoiles tombées), **météore** tombé, constellations aux parois, cristaux du néant, **Autel des constellations** (salle du boss : anneau-portail, 12 obélisques). Idées : pluie d'étoiles, gravité faible, constellation à reformer |
| −1500 m | `GrotteSoleil.lua` « La Mine du Soleil enfoui » | Mine de grès : cadres en bois (au moins 30 studs entre deux, sans les étais génériques), rails, wagonnets, sable, ruines d'un tombeau prises dans la roche, cristaux d'ambre et de lune, salle du boss au disque solaire fendu |
| −1900 m | `GrotteTempetes.lua` « La Faille des Tempêtes » | Mine d'ardoise : cadres en bois, câbles de cuivre, cristaux chargés reliés par la foudre, rails électrifiés et abris, salle du boss à la géode et aux pylônes |

**Niveaux 9 et 10** : plan toujours **aléatoire** ; outils communs dans `GrotteMineKit.lua` (cadres, rails, camp, trésor).
Mécaniques et dangers côté serveur dans `src/server/MecaniquesMines.lua` (réglages en tête), jouables en solo :
- **Niveau 9** : porter des **barils de poudre** (2 en solo, jusqu'à 5 à quatre) de la poudrière à l'éboulement, allumer la
  mèche (6 s), s'éloigner (70 dégâts à moins de 15 studs). Danger : **coulées de sable** annoncées par un cercle orange, qui
  ralentissent et repoussent.
- **Niveau 10** : démarrer la **foreuse** et la défendre 60 s contre des vagues. Les monstres à moins de 13 studs l'abîment ;
  en panne, ou sans défenseur pendant 12 s, elle perd la moitié de sa progression. Danger : **rails électrifiés** qui clignotent
  2 s avant la décharge (35 dégâts) ; on s'écarte ou on va sous un abri.
- Le **trésor** (1500 / 2200 pièces, une fois par joueur et par expédition) n'a d'invite qu'après la réussite. La mécanique est
  placée d'abord dans les salles du chemin principal, contre une paroi. Sans assez de roche pour une niche, le coffre est devant
  la paroi, caché par l'éboulement.

- **Écran de chargement** (`src/client/ChargementGrotte.client.lua` + `src/client/ChargementGrotteThemes.lua`) : au départ, le serveur pose l'attribut joueur `GrotteDepart` (id du palier, effacé à la sortie de la grotte) ; l'écran reste tant que la grotte n'est pas prête chez le joueur (arrivée dans la boîte de la grotte, streaming et sol autour de l'arrivée, modèle stable, textures et particules préchargées, ambiance de `AmbianceGrotte` appliquée ; au moins 1,5 s, sans durée fixe, avec une sécurité de 60 s), contrôles coupés et personnage ancré. Un fond d'écran dessiné par palier (lac et champignons lumineux, galeries boisées et améthyste, engrenages et creuset, trône et rivière de lave, cœur de cristal enchaîné, aurores et lac gelé, cité engloutie et méduses, planétaire et nébuleuses ; paliers 9 et 10, chacun avec sa propre scène aux couleurs de sa grotte : tombeau de grès avec deux pylônes à hiéroglyphes qui respirent, échafaudage des mineurs, soleil fendu à demi enfoui dans les dunes, rayons de lumière et poussière qui y danse, cascades de sable, braseros, jarres funéraires, trésor d'or, colonnes brisées, lampions sur cordes, barils de poudre, outils, scarabées qui trottent ; Faille des Tempêtes avec la crevasse pleine d'éclairs, rochers chargés qui flottent, stalactites de cristal, pont sur tréteaux à rail électrifié où une onde court et où passe une draisine chargée de cristaux, pylônes de cuivre avec panneaux « foudre » et câbles, gouttes qui tombent, abri de bois, dynamo dont la roue tourne, paratonnerre et son arc, flaques qui reflètent les éclairs), avec parallaxe et particules ; nom, profondeur et astuce du palier ; la barre est une veine de roche qu'une pioche mine en rythme (éclats, étincelles, son).
- **Voile de sortie** (`src/client/ChargementGrotte.client.lua`) : en sortant par le cercle « Sortie », le serveur pose l'attribut joueur `SortieGrotte` le temps de la sortie (`Grottes.server.lua` › `sortir`). Un voile noir couvre le retour du hall et du village par le streaming (≈ 26 000 objets en 2 à 3 s, images de 100 à 280 ms) et se lève dès que le flux d'objets reçus se calme (moins de 150 par quart de seconde, au plus 6 s).
- **Dangers** (`src/server/DangersGrotte.server.lua`) : on tombe dans un gouffre → ramené au bord (−15 PV) ;
  la lave (tag « Lave ») brûle (−10 PV / 0,4 s) ; les geysers (tag « Geyser ») jaillissent toutes les 6 à 9 s
  (fumée d'avertissement, puis −18 PV et projection).
- **Machines** (`src/client/MachinesGrotte.client.lua`) : modèles tagués « Rouage » (attributs Vitesse, Axe)
  qui tournent ; gerbes des geysers ; braises autour du joueur qui brûle.
- La grotte réactive (veines, spores, onde des coups de pioche) et la musique par zone valent pour tous les paliers.
- **Mécaniques signature** (`src/server/MecaniquesGrotte.server.lua` + `src/client/MecaniquesGrotte.client.lua`,
  RemoteEvent « MecaniquesGrotte ») — une par palier :
  - −100 m : **course en wagonnet** (borne « Monter » à la gare : le wagonnet suit les rails, plus vite dans les
    descentes, caméra qui s'incline dans les virages) ; **ascenseur du Grand Puits** (plateforme physique, leviers
    haut/bas) jusqu'à la **Réserve du contremaître**, galerie secrète avec 3 minerais.
  - −200 m : **creuset de la Fonderie royale** (verser 3 Fer → le creuset bascule, le métal remplit les moules,
    +120 pièces, une seule fois par joueur, pour toujours) ; **3 manivelles** remettent les rouages en marche, et quand tout tourne
    le **coffre de l'Abîme** remonte du fond du gouffre (+80 pièces, +2 Or).
    **Quête du Casque du Cœur Magmatique** : 3 reliques volcaniques sont cachées sur de petits autels de basalte
    (salle de la Fonderie, salle des Rouages, salle la plus éloignée du départ). Chaque joueur les ramasse une fois
    pour toujours (sauvegardées). Sur le pilier du gouffre, l'**Enclume des Maîtres** (« Forger ») ouvre une
    interface à 3 ronds, un par relique ; avec les 3, on forge le **Casque du Cœur Magmatique**, unique (un seul par
    joueur, obtenable seulement ainsi) : Défense +15, Vie maximale +25, Résistance au feu +8 % (lave, geysers,
    Seigneur de braise), aucun bonus de vitesse. Modèle en Parts (visible par tous) + FBX/OBJ dans `assets/casques/`.
  - −350 m : **la lave monte** toutes les 2 à 3 min (alerte 6 s, crue sur les berges pendant 16 s : on se réfugie
    sur les prismes de basalte « Refuge ») ; **geyser bleu** propulseur (sans dégâts) vers la **corniche secrète** (2 Or).
    **Le trône du Roi déchu** (`GrotteLave` section 7, `src/server/TroneLave.lua`, `src/client/TroneRoi.client.lua`) :
    au fond de la salle du boss, un trône de l'enfer en blocs (estrade de basalte à marches veinées de lave, trône
    d'obsidienne, grand crâne aux cornes torsadées, cercle de runes et gemme de feu, pointes, accoudoirs à crânes,
    ailes d'obsidienne, chaînes, braseros, colonnes de feu, bassin de lave devant). On s'y assoit (Seat « SiegeRoi »
    ou invite « S'asseoir ») : **cinématique** de 9 s (le trône tremble, le bassin bouillonne, un anneau de flammes
    monte, le **Roi déchu** surgit de la lave, rugit, titre « LE ROI DÉCHU »), puis combat contre le joueur assis
    + au plus un allié présent dans la salle. Roi déchu (`src/partage/MobsVoxels/RoiDechu.lua`, écrit avec MobsKit :
    couronne noircie à pointe brisée en flammes, cape en lambeaux, armure noire et rouge, yeux brûlants, épée de feu,
    aura de braises ; clips Idle, Walk, Run, Attack, Hurt, Roar, Death) : PV 5000 (× la difficulté de l'expédition) ; coups de 60
    (avant défense, puis résistance au feu) + **brûlure** 3 s (`Brulure.lua`). Il ne lâche jamais sa cible et la
    suit à **90 % de sa vitesse** (marche 16 → 14,4 ; course 29,6 → 26,6, mesurée côté serveur) : on peut le fuir,
    jamais le semer. Victoire : 250 pièces + 3 Or par joueur (pop-up « Trésor du Roi déchu »), une fois par
    expédition. Défaite (plus personne de vivant dans la grotte, ou 20 s sans cible) : il replonge dans la lave et
    le trône se repose 45 s. Un seul combat à la fois. Réglages en tête de `TroneLave.lua`.
    **Attaques spéciales** (une toutes les 7 s, en rotation avec le coup d'épée, annoncées par une animation et une
    zone rouge au sol, validées côté serveur, brûlantes) : **onde de feu** (il plante l'épée, un anneau de feu de
    16 studs part de lui : sauter au passage ou rester hors du disque rouge, 45) ; **charge** (couloir rouge, puis il
    fonce 18 studs épée en avant, 70) ; **pluie de météores** (6 cercles rouges, dont un sous chaque combattant,
    impacts l'un après l'autre, 40). La cinématique reste sobre (lumières et flammes atténuées, aucun flash plein écran).
  - −500 m : le boss est relié au **Cœur maudit** : à 75, 50 et 25 % de ses PV une des 6 chaînes cède, et dès la
    2e phase les **runes brûlantes** de l'arène (geysers violets) s'éveillent ; à sa mort, cinématique (~10 s, pour
    les membres de l'expédition présents dans l'arène, à 90 studs du centre) : l'Exécuteur s'effondre au ralenti,
    la caméra monte vers le Cœur qui se fissure puis éclate (ses dernières chaînes tombent), une **pluie de pépites
    et de pièces d'or** tombe sur l'arène, puis la caméra revient derrière le joueur et rend la main. Les membres
    ailleurs dans la grotte ont un bandeau. **Butin** (serveur, une fois par expédition et par joueur, marque
    `OrExecuteur` sur la grotte) : chaque membre vivant dans la grotte reçoit **25 à 40 Or** dans son sac + **500
    pièces** ; pépites qui volent vers le sac puis pop-up de coffre « Butin de l'Exécuteur » (thème Maudit).
    Réglages en tête de `MecaniquesGrotte.server.lua` : `OR_EXECUTEUR_MIN/MAX`, `PIECES_EXECUTEUR`, `RAYON_ARENE_COEUR`.
  - −700 m : **la salle scellée** (toujours générée, `GrotteGlace` section 0). Un couloir est creusé dans la paroi
    de la salle la plus éloignée du départ qui a la place (boss en dernier recours) et bouché par une **porte de glace**
    (modèle `PorteGlace` : 16 blocs de glace translucide, gemmes prises dans la glace, 3 runes gelées, cercle de
    runes). Derrière : **salle au trésor** (cristal géant, cristaux aux parois et à la voûte, lumières, paillettes) avec
    **7 à 9 minerais très rares** (mêmes nœuds que les gisements, gros) tirés au poids : Émeraude 26, Lunarite 22,
    Magmaïte 18, Diamant 16, Orichalque 11, Néantite 7 ; le 1er est toujours Diamant, Orichalque ou Néantite.
    **3 leviers gelés** (invite `LevierGlace`) dans 3 autres salles très espacées (jamais au départ) : maintenir
    « Briser la glace » (2,5 s) fait éclater la gangue, puis « Abaisser » : le levier bascule, son, une rune de la
    porte s'allume. Au 3e levier, le serveur ouvre la porte une seule fois (`SalleGlaceOuverte` sur la grotte) :
    bandeau, fissures lumineuses, courte cinématique pour qui est à moins de 90 studs, puis la glace éclate et la
    salle est ouverte à toute l'expédition. Marqueurs : leviers (30 studs) et porte (45 studs).
  - Test depuis Studio : attribut `ForcerCrue = true` sur le lac (tag « LaveMontante ») pour déclencher une crue.

**Boss des grottes profondes (paliers 7 à 10)** — `src/server/BossProfondeurs.lua` (appelé par `Grottes.server.lua`
après `TroneLave.preparer`) + `src/client/BossProfondeurs.client.lua` (pop-ups). Le boss naît dans la salle du boss
(Sanctuaire du Léviathan / Autel des constellations) ; IA et coups d'épée de `MobsGrotte`. Toutes les 9 s (6 s après
avoir pris une cible), une **attaque spéciale** annoncée par une animation et une zone rouge au sol, validée par le
serveur, visant seulement les joueurs à moins de 60 studs du boss (pendant l'attaque, le boss est figé mais blessable) :
  - **Léviathan des abysses** (−900 m, 24000 PV, coup 320, modèle `LeviathanAbysses` : serpent de mer dressé sur ses
    anneaux, perle au front, tentacules violets) : **raz-de-marée** (disque rouge 1,2 s puis vague de 20 studs qui
    part de lui : sauter au passage, 260) ; **tentacules** (6 cercles rouges dont un sous chaque combattant, des
    tentacules jaillissent du sol l'un après l'autre, 230). **Butin** (une fois par expédition, chaque joueur de
    l'expédition présent dans la grotte) : **1 lunarite + 1 magmaïte** (de quoi forger la Lame ou le Heaume des
    marées) + **1000 pièces**, pop-up « Butin du Léviathan » (thème Abysses).
  - **Gardien des astres** (−1200 m, 36000 PV, coup 420, modèle `GardienAstres` : chevalier céleste bleu nuit et or,
    auréole, sceptre à étoile, astres en orbite) : **onde stellaire** (22 studs, 340) ; **pluie d'étoiles** (8 cercles,
    étoiles qui tombent de la voûte, 300). **Butin** : l'**Épée des astres** (objet unique dans le sac : type Épée,
    modèle `EpeeDesAstres`, **900 dégâts**, rareté **Céleste** — au-dessus de Divin, couleur bleu cosmique dans le sac),
    pop-up « ÉPÉE DES ASTRES OBTENUE ». Une seule par joueur : marque `EpeeAstres` dans `profil.fragments` (comme
    `MagmaForge`), posée avant l'objet. Déjà obtenue, ou coffre d'équipement plein (200 objets) : **consolation**
    2 lunarites + 2 magmaïtes + 5000 pièces (pop-up « Trésor des astres »).
  - **Pharaon du Soleil** (−1500 m) : onde de sable (390) et rayons solaires (8 cercles, 345). **Roi des Tempêtes** (−1900 m) :
    tonnerre (440) et pluie d'éclairs (10 cercles, 390). Butin : des **pièces seulement** pour l'instant (4000 / 6000,
    `PIECES_BOSS`), en attendant la nouvelle répartition des minerais.
  - Modèle de l'épée : `src/partage/ArmesVoxels/EpeeDesAstres.lua` est **provisoire** (lame bleu nuit, étoiles et fil
    en néon, garde en croissant d'or). Pour le vrai modèle : remplacer ce fichier (même format que `EpeeFer.lua`) ou
    importer `ReplicatedStorage.EpeesMesh.EpeeDesAstres` (+ entrée dans `EpeesMeshMateriaux`), pris en priorité.
    Modèles des boss : remplacer `MobsVoxels/LeviathanAbysses.lua` / `GardienAstres.lua` en gardant les noms d'os et
    les clips (Idle, Walk, Attack, Hurt, Roar, Death, Vague / Tentacules, Nova / Invocation).
  - Réglages en tête de `BossProfondeurs.lua` (butin, dégâts de l'épée, consolation, dégâts et tailles des attaques).
- `GrotteDecor.decorer` accepte `champignons = false`, `racines = false`, `mine = false`.
- Le contrôle « chemin bouché » du générateur ne régénère plus la grotte pour une simple bosse du sol (rayons à 3,
  6 et 9 studs : bouché seulement si les trois touchent) : la grotte n'est plus générée trois fois de suite.

| Fichier | Rôle |
|---|---|
| `src/partage/Grottes.lua` | Paliers, équipement conseillé, calcul du danger, noms des RemoteEvents. |
| `src/server/Grottes.server.lua` | Entrée (panneau + 2 grands cercles 0/4), groupe, taille d'expédition (remote `Taille`, départ à taille exacte), invitations, lancement, sortie, nettoyage ; stats d'équipement (`StatPioche`, `StatEpee`, `StatDefense`). |
| `src/monde/GrotteGenerateur.lua` | Grotte aléatoire en terrain (galeries, salles, décor, minerais, cercle de sortie). |
| `src/monde/GrotteLueurs.lua` + `blender/grotte_lueurs.py` | Thème du palier 1 « Le Lac des Lueurs » (lacs, cascade, forêt de champignons, ruines naines, statues, temple). |
| `src/monde/GrotteDecor.lua` + `blender/grotte_decor.py` | Décor des grottes (modèles 3D, eau, mousse, restes de mine, salle du boss). |
| `src/client/VieGrotte.client.lua` | Faune et animations des grottes (méduses, poissons, néons, papillons, gouttes). |
| `src/client/AmbianceGrotte.client.lua` | Éclairage souterrain, couleurs et teintes de zone quand le joueur est dans une grotte. |
| `src/client/ChargementGrotte.client.lua` + `ChargementGrotteThemes.lua` | Écran de chargement des grottes (un décor par palier, pioche qui mine la barre). |
| `src/client/FeuxFollets.client.lua` | Feux follets guides, lucioles, pas lumineux et lueur des méduses (palier 1). |
| `src/server/Sanctuaire.lua` + `src/client/Sanctuaire.client.lua` | Éveil du sanctuaire (cinématique), vague de gardiens, coffre du temple (palier 1). |
| `src/partage/CarteNaine.lua` + `src/server/CarteNaine.lua` + `src/client/CarteNaine.client.lua` | Fragments de la carte naine : cachettes, récompenses, sauvegarde, parchemin. |
| `src/partage/CasqueMagma.lua` + `src/server/CasqueMagma.server.lua` + `src/client/EnclumeMagma.client.lua` + `src/client/ReliquesMagma.client.lua` | Quête du Casque du Cœur Magmatique (−200 m) : reliques, enclume, forge unique, bonus de vie et résistance au feu. |
| `src/server/SecretsGrotte.server.lua` | Énigme des pierres runiques, porte de la salle secrète, récompense des cristaux de lueur (palier 1). |
| `src/client/SonsGrotte.client.lua` | Ambiance sonore et musique par zone de la grotte −50 m. |
| `src/server/EvenementsGrotte.lua` + `src/client/EvenementsGrotte.client.lua` | Événements aléatoires du palier 1 (pluie de cristaux, nuée, éboulement, luciole dorée). |
| `blender/mobs/mobs_soleil.py`, `mobs_tempetes.py`, `mobs_clips.py` → `src/partage/MobsVoxels/` | Mobs et boss des niveaux 9 et 10 : `MomieRoyale`, `ScarabeeSolaire`, `GardienChacal`, `EspritSolaire`, boss `PharaonSoleil` (spéciales `OndeSable`, `RayonsSolaires`) ; `ChevalierFoudroye`, `SpectreOrage`, `GolemTonnerre`, `WyverneOrage`, boss `RoiTempetes` (spéciales `Tonnerre`, `PluieEclairs`). Export et vidéos : `exporte_nouveaux.py` ; planches : `apercu_mobs.py` (sans pack externe), résultats dans `previews/mobs/nouveaux/`. Ne pas modifier les `.lua` générés. Taille finale déjà incluse (`ECHELLE` dans l'export) : laisser `echelle` à 1 dans `Grottes.lua`. `preparation` à régler : 0,6 s pour les colosses (chacal, golem), 0,8 s pour les boss ; `prepa` des spéciales : 1,2 s (`OndeSable`, `Tonnerre`) et 1,6 s (les deux autres). `vole = true` pour l'esprit, le spectre et la wyverne. |
| `src/partage/MobsKit.lua` + `src/partage/MobsVoxels/GolemChampignon.lua`, `CrabeLueur.lua`, `SpectreNain.lua` | Atelier pour écrire un mob en Luau ; les 3 mobs à thème du palier 1. |
| `src/partage/Peche.lua` + `src/server/PecheGrotte.server.lua` + `src/client/PecheGrotte.client.lua` | Pêche dans les lacs du palier 1 : poissons, mini-jeu, carnet de pêche. |
| `src/server/ArenaTemple.lua` + `src/client/ArenaTemple.client.lua` | Arène du temple (gong, 8 vagues, record). |
| `src/monde/GrotteTheme.lua` | Outils communs des thèmes de grottes (fosse à ponts, éclairage, zones, veines, guide). |
| `src/monde/GrotteMine.lua`, `GrotteFonderie.lua`, `GrotteLave.lua`, `GrotteCoeur.lua` | Thèmes des paliers −100, −200, −350 et −500 m. |
| `src/monde/GrotteGlace.lua`, `GrotteAbysses.lua`, `GrotteAstres.lua` | Thèmes des paliers −700, −900 et −1200 m (glace, cité engloutie, observatoire des astres). |
| `src/monde/GrotteMineKit.lua`, `GrotteSoleil.lua`, `GrotteTempetes.lua` | Outils communs et thèmes des mines −1500 et −1900 m. |
| `src/server/MecaniquesMines.lua` | Barils de poudre, coulées de sable, foreuse, rails électrifiés et trésors (niveaux 9 et 10). |
| `src/server/DangersGrotte.server.lua` + `src/client/MachinesGrotte.client.lua` | Gouffres, lave, geysers ; rouages qui tournent. |
| `src/server/MecaniquesGrotte.server.lua` + `src/client/MecaniquesGrotte.client.lua` | Mécaniques signature : wagonnet, ascenseur, creuset, rouages et coffre de l'Abîme, lave montante, phases du Cœur maudit. |
| `src/client/PopupCoffre.lua` | Pop-up d'ouverture de coffre : coffres du sanctuaire et de l'Abîme, lingot royal, butins de boss. Refait le 20/12 : même lumière que la découverte d'un minerai (`RevelationMinerai.puits`), panneau habillé comme la boutique (cadre doré, gemmes, ruban du titre, cartes à ruban de rareté), coffre 3D détaillé (bois veiné, ferrures usées, poignées, trésor) avec des traces propres à chaque thème (`HABILLAGE`). |
| `src/client/GrotteReactive.client.lua` | Veines qui s'allument au passage, spores des champignons, onde des coups de pioche (palier 1). |
| `src/client/BoussoleFeux.client.lua` | Boussole des feux follets (touche F) vers la cachette de fragment la plus proche (palier 1). |
| `src/server/MobsGrotte.lua` + `src/client/MobsGrotte.client.lua` | IA des mobs, coups d'épée, renforts, boss ; animations et barres de vie. |
| `src/server/TroneLave.lua` + `src/client/TroneRoi.client.lua` + `src/partage/MobsVoxels/RoiDechu.lua` | Trône de magma (−350 m) : réveil du Roi déchu, cinématique, combat, récompense. |
| `src/client/InterfaceGrottes.client.lua` | Choix de profondeur (barre, minerais du palier en silhouettes / couleurs), sélecteur de taille d'expédition + difficulté, groupe (4 ronds), invitations. |

## Boss du village (événement de groupe)

Au bout de la rue du sud (après le pont), l'ancienne Maison13 a laissé la place à **l'Arène des boss** :
une esplanade en pierre taillée (dalle ronde centre (0, 151), rayon 18 : rosace, étoile de laiton, anneaux de dalles ;
parvis rectangulaire x ∈ [−20, 20], z ∈ [140, 168]) avec un **grand cercle lumineux** (rayon 14, 10 à 20 joueurs,
anneau fin et translucide) au milieu. Au sud, la **Porte des boss**, porte naine taillée dans la montagne : façade
en gradins de moellons sombres (corps central de 28 à 33 studs, ailes plus basses), portail à deux battants de fer et
de bois foncé gravés de runes, scellé par des chaînes et un cadenas, fronton en pointe, linteau gravé « ARÈNE DES
BOSS », **crâne du Seigneur de braise** accroché au-dessus du portail, frise aux emblèmes des 3 boss (cristal,
flamme, araignée), corniche à denticules, couronnements crénelés, bannières géantes sur les ailes. Au-dessus et sur
les côtés, la roche de la montagne (talus de terrain, gros rochers, pins, buissons) cache toute la coupe. Devant :
deux **nains gardiens** en pierre sombre et or (≈ 23 studs avec le socle, marteau et hache), les trophées du Titan
(cristal géant) et de la Reine araignée (sa dépouille) sur hauts socles avec un brasero à côté, gradins de pierre le
long des murs de soutènement est / ouest.
Côté rue, deux piliers bas à lanternes (« ARÈNE » / « DES BOSS », x = ±10, de part et d'autre de l'avenue) laissent la vue dégagée depuis le pont. Éclairage
chaud et doux : 6 lumières (luminosité ≤ 1,4), néon seulement sur de petits détails. Sur carte figée, le relief
d'origine est d'abord rétabli autour de la place (anciens creusements), puis seul le parvis est creusé (voxels
alignés). L'esplanade reste à l'écart des Maison11/12 (rien ne creuse sous une maison) ; `PLACE_BOSS_VERSION` dans
`Village.lua` la reconstruit. Le panneau, 26 studs au-dessus du cercle (lisible depuis le pont), affiche le prochain
boss, « Prochain boss dans 6:42 » et « 7/20 joueurs » ; pendant les 30 dernières secondes, une colonne de lumière
fine et des étincelles aux couleurs du boss s'élèvent du cercle.

- **Cycle** : toutes les 7 minutes (45 s dans Studio tant que `DEBUT_RAPIDE_STUDIO = true` ; `CYCLE` / `CYCLE_STUDIO`
  dans `src/partage/BossVillage.lua`), les joueurs vivants dans le cercle (20 max, par ordre d'arrivée) partent ensemble
  dans l'arène. Personne : le compte à rebours repart. Un seul combat à la fois (le panneau affiche « Combat en cours »).
- **Annonce (1 min avant)** : une seule **carte** (`src/client/BossAnnonce.lua`), **en haut d'écran** au village / en surface,
  **compacte sur le bord droit** dans une grotte ou une mine privée (elle bascule toute seule si on change de lieu), dans un créneau libre entre la roue des réglages, le suivi des quêtes, le bouton « Remonter » et les médaillons de bonus (rétrécit jusqu'à 45 % si aucun créneau ne l'accueille ; sur PC le bas de l'écran est utilisable) : emblème du boss,
  tête 3D du boss, nom doré, titre, grand compte à rebours (depuis l'heure serveur `DebutBoss`), barre de temps, braises ; rouge qui bat
  les 10 dernières secondes (sans son de décompte). Bouton **REJOINDRE LE PORTAIL** (touche R, manette croix haut) : le serveur téléporte le joueur dans le grand cercle
  (seulement depuis le village ou la mine publique, vivant, hors arène) ; **IGNORER** (touche X, croix bas) : la carte disparaît jusqu'au
  boss suivant. Dernière minute aussi : **chevrons lumineux au sol** devant le joueur, vers le cercle (en surface).
  Pendant un combat, la puce en haut d'écran dit « combat en cours · entre dans le cercle » ; après le retour,
  « Prochain boss dans 6:12 ».
- **File d'attente** : dans le cercle, panneau latéral **PRÊT AU COMBAT** (nom et rang du boss, départ, « 7/20 »,
  avatars ronds des participants, son + éclat à chaque arrivée, conseil du boss). Au-delà de 20 : « en réserve ».
- **Départ** : fondu au noir, **écran de chargement** (nom et titre du boss, anneaux de runes qui tournent, barre de
  progression, astuce au hasard), contrôles bloqués et joueurs gelés côté serveur ; téléportation 0,8 s après, puis
  **intro** quand tous sont posés : chargement de **5 s** au total (6 s max d'attente si quelqu'un traîne). Le boss
  est répliqué tout de suite chez tous (`ModelStreamingMode` Persistent) ; si son modèle manque encore, le chargement
  attend 3 s au plus (messages `[BossEntrees]` dans l'Output).
- **Intro du boss (8,6 à 8,8 s, `BossVillage.INTRO`)** : entrée en scène propre à chaque boss (`src/client/BossEntrees.lua`,
  tout en local), filmée en **plans fixes** comme une scène de film — le **Titan de cristal** est une statue de pierre
  (titan pétrifié dans une coque de roche) : gros plan sur un cristal qui tremble à son pied, puis plan large, la statue
  se fissure de veines bleues sous des secousses croissantes, éclate en débris et le titan grogne les bras levés, poings
  tremblants ; la **Reine araignée** descend du haut de l'écran au bout d'un fil en tournoyant, atterrit, se cabre et
  crache une toile qui couvre l'écran puis se dissout ; le **Seigneur de braise** allume un cercle runique, ouvre un
  portail de feu, en jaillit d'un bond vers la caméra et brûle l'herbe en atterrissant (forte secousse, marque
  calcinée). Puis plan bas fixe sur le boss qui rugit, carte de nom dorée façon Souls, retour au joueur et barre de PV.
  Boss invulnérable et immobile, joueurs gelés pendant ce temps. Bouton « Passer » (affichage local seulement).
  Pendant le combat, entrer dans le cercle fait rejoindre l'arène tout de suite, tant qu'il y a moins de 20 joueurs dedans
  (un joueur mort peut revenir ainsi).
- **Rotation** : Titan de cristal → Reine araignée → Seigneur de braise (modèles `src/partage/MobsVoxels/`,
  modèle de secours agrandi si l'un manque).
- **Une arène par boss** (centres dans `D.ARENES_BOSS` de `Disposition.lua`, tous à z = −2600 et sol à Y = 150,
  1600 studs d'écart). Même règles pour les trois : sol de combat plat et dégagé sur le rayon 70 (seule pièce
  solide), murs invisibles, décor bas sans collision dans le cercle, arrivée des joueurs à 40 studs du centre,
  pas de rouge au sol (les zones rouges des attaques restent lisibles), peu de lumières (8 à 17).
  Le boss est tiré au hasard à chaque fois (le même peut revenir). L'arène du premier boss est construite au démarrage ; celle du boss suivant pendant l'attente (fin du combat
  précédent), puis gardée. Modèles `workspace › AreneBoss_<id>` (attributs `Centre`, `Rayon`, `Arene`).
  - **Seigneur de braise → « La Fosse des Rois Nains »** (x = −2600) : volcan. Disque de dalles sombres (rosace
    dorée, cercle de runes naines qui pulsent, fissures, éclats d'obsidienne) suspendu par huit chaînes géantes
    au-dessus d'un ravin de lave (braises, fumée), au cœur d'une immense caverne volcanique (voûte, stalactites à
    gouttes de magma, colonnes, cascades et mer de lave, rocs flottants, aiguilles d'obsidienne). Autour : colisée
    nain en ruine (gradins, colonnade, quatre portes fortifiées et leurs ponts, quatre statues de rois nains,
    bannières rouges et noires qui flottent, braseros, lustre de fer). Braises qui montent, cendres qui tombent.
  - **Titan de cristal → « La Géode du Titan »** (x = −4200) : sol en tranche d'agate polie (anneaux gris-lavande,
    veines et sceau hexagonal de cristal parcourus d'une onde de lumière froide depuis le centre), posé sur un piton
    au-dessus d'une faille aux cristaux luminescents. Autour : géode géante hérissée de cristaux violets et bleus,
    colonnes de cristal du sol à la voûte, grand lustre de cristal, ruines naines englouties (colonnade, grande
    porte traversée de cristaux, tête colossale d'un roi nain à demi enfouie, marteau de guerre géant, deux
    gardiens pris dans des blocs de cristal), ponts et pylônes de cristal.
  - **Reine araignée → « Le Nid de la Reine »** (x = −5800) : vieille salle de mine envahie. Sol de terre battue
    (rails rouillés croisés sur une plaque tournante, toiles plaquées au sol, ossements et casques de mineurs,
    couvées d'œufs qui luisent), anneau d'étais de bois reliés par des toiles géantes, lanternes de mineur, quatre
    galeries (deux murées de toile, deux wagonnets pris dans les fils), prisonniers emmaillotés, voûte basse tendue
    d'une immense toile en entonnoir vers l'antre, cocons suspendus qui se balancent, sac d'œufs luminescent
    au-dessus du centre, brume verdâtre et violacée, spores.
  Dans l'arène, l'éclairage prend l'ambiance de son boss (`src/client/AmbianceArene.client.lua` : lave chaude,
  géode froide bleutée, nid verdâtre ; attribut joueur `DansArene` + index du boss en cours), restauré en sortant.
- **Boss** : IA et coups d'épée de `MobsGrotte` ; PV = Σ épée de chaque joueur (bornée 15…310) × 190 × bonus du boss
  (~3 min de combat), avec au moins 4 joueurs comptés (épée moyenne du groupe) : infaisable à 1 à 3 joueurs (`JOUEURS_MIN`). Coups au corps à corps très forts (200 à 240) et attaques de zone
  **télégraphiées** (zone rouge qui se remplit ~1 s) :
  Titan = onde de choc en anneau (sauter ou se coller à lui), frappe des poings, éclats de cristal sous les joueurs ;
  Reine = crachat de toile en cône, invocation d'araignées (6 max), bond sur un joueur ;
  Seigneur = pluie de météores, cercle de lave (brûle 4 s), souffle de feu en cône.
- **Phases** : à 66 % puis 33 % de PV, le boss s'enrage (2 s invulnérable, rugissement, onde au sol, bandeau
  « PHASE 2 — <Boss> s'enrage ! », secousse, teinte d'ambiance plus intense) ; ses attaques s'accélèrent
  (`CADENCE` : télégraphes plus courts, pauses et recharge du corps à corps réduites) et se renforcent
  (`PUISSANCE` : zones ×1,25 puis ×1,5, dégâts ×1,15 puis ×1,3 — toujours 2 coups pour un débutant) :
  Titan = 2 puis 3 anneaux d'onde, poings de cristal sur d'autres joueurs, éclats sur 6 puis 8 joueurs (2e vague en
  phase 3), **pluie de cristaux** ; Reine = 2 puis 3 crachats, 4 puis 5 araignées, 2 puis 3 bonds, **pluie d'acide**
  (flaques corrosives) ; Seigneur = 6 puis 9 météores (2e salve en phase 3), lave plus large et plus longue, souffle
  qui balaie (éventail de 3 en phase 3), **rayons de feu** en étoile.
- **Transformation à chaque phase** (`TRANSFORMATIONS` dans `src/partage/BossVillage.lua`) : le boss grandit (+15 % par phase), change de couleur en fondu et s'illumine (yeux et veines en néon, lueur autour de lui, éclat de lumière) ; phase 3 : aura de ki. Titan : cristaux violets → magenta → rouge sang ; Reine : marques rouges → vert venimeux → violet sur carapace d'ébène ; Seigneur : lave orange → jaune vif → feu infernal bleu. La hitbox suit la nouvelle taille (`MobsGrotte.grandir`).
- **Écran de chargement** (`src/client/BossChargement.lua`) : un décor par boss (géode de cristaux, nid avec toiles, yeux et araignées, lave avec braises et fissures), portrait 3D du boss en contre-jour qui rugit, nom en impact, menace, mineurs, attaques à éviter, conseil, jauge à thème et astuces qui défilent.
- **Verrouillage (focus)** (`src/client/VerrouBoss.client.lua`) : Ctrl (PC), R3 (manette) ou appui sur le logo en bas à gauche (téléphone) : la caméra suit le boss (sinon le mob le plus proche), réticule rouge « point vital » au milieu du corps (torse / nombril), le personnage lui fait face ; rappuyer libère. Saute si la cible meurt ou s'éloigne. Caméra de visée (`CameraVisee.client.lua`) : souris bloquée au viseur en 3e personne, libre dès qu'une interface ou un pop-up est ouvert (`Curseur.lua`) ou pendant les cinématiques, Alt maintenu pour la libérer ; champ de vision 100 en 1re personne (108 en courant), 70 en 3e personne.
- **Commandes de visée** : le texte du bouton Ctrl s'ajuste à son cadre, au-dessus du bouton C de verrouillage de caméra (`VerrouBoss.client.lua`, `VerrouCamera.client.lua`). Le bouton C bascule entre caméra verrouillée et caméra libre. `CameraVisee` lit l'attribut joueur `CameraVerrouillee`.
- **HUD droit** (`HudDroite.lua`) : les offres de groupe et l'annonce de boss se placent dans les espaces libres autour du suivi de quêtes, des reliques et des autres boutons à droite.
- **Parade à l'épée** (`src/server/Parade.lua`, `EpeeAnimation.client.lua`) : maintenir la touche **F** (L2, bouton « Parade » sur téléphone) : garde lame en travers, marche ralentie, coûte de l'endurance. Pare 85 % des coups au corps à corps et projectiles devant soi (cône 120°), 100 % + mob étourdi si la garde est levée moins de 0,25 s avant l'impact. Ne pare ni feu, ni lave, ni brûlure, ni chutes, ni attaques de zone.
- **Combo d'épée** (`EpeeAnimation.client.lua`, `Epee.server.lua`) : 4 coups, droite→gauche, gauche→droite, **fendoir à deux mains** (remplace l'ancien coup vertical, dégâts ×1,5) puis **coup montant**.
  Le combo repart au coup 1 après 1,2 s sans frapper ou quand on ressort l'épée : `FENETRE_COMBO`, **même valeur** dans les deux fichiers, sinon le coup affiché n'est plus celui que le serveur compte. Le serveur accepte un coup arrivé jusqu'à 0,2 s en avance (réseau irrégulier), sans dépasser un coup par 0,45 s en moyenne.
  Les gestes des autres joueurs ne sont calculés que s'ils sont à moins de 180 studs et à l'écran (ou à moins de 40 studs).
- La parade est indisponible en position assise. S'asseoir pendant une garde la coupe.
- **Coups à valider** (`src/client/CoupsEpeeAValider.lua`) : aperçu **en Studio seulement**, l'épée en main : Y estoc fendu, U moulinet (pas encore dans le combo) ; J coup montant et K fendoir sont validés et déjà dans le combo.
- **Ciblage** : le boss attaque au hasard un des mineurs à moins de 24 studs de lui et change de cible toutes les
  2,5 à 4,5 s ; si sa cible s'éloigne, il passe à un mineur proche (ou au plus proche).
- **Barre de PV** : grand trait rouge centré en haut de l'écran, nom du boss en plus petit dessous (PV chiffrés, temps
  restant, traînée animée, petits crans à 66 % et 33 %), seulement dans l'arène. Dessous : « 6 mineurs debout ».
- **Ressenti** : chiffres de dégâts sur le boss (les tiens en blanc vif, dorés et gros sur les gros coups ; ceux des
  autres plus petits et translucides ; regroupés par 0,12 s), secousse si une attaque de zone tombe près de toi,
  éclat rouge sur les bords de l'écran quand tu es touché.
- **Dégâts** : chaque coup du boss (corps à corps ou zone) fait `COUP_BOSS` = 80 avant armure : un débutant (150 PV) survit au 1er coup et meurt au 2e.
- **Régénération des joueurs** (`src/server/Vie.server.lua`, remplace celle de Roblox) : 0,5 % des PV max/s en combat, 2,5 %/s après 5 s sans dégât (~40 s pour tout remonter).
- **Vol de vie** (`MobsGrotte.lua`, `VolDeVieMob.client.lua`) : le mineur qui porte le coup fatal récupère 10 % de ses PV max sur un monstre ordinaire, ou tous ses PV manquants sur un boss. Des orbes vertes relient le monstre au mineur et le gain de PV s'affiche à leur arrivée.
- **Mort** : un seul écran « **VOUS ÊTES MORT** » (l'ancien écran K.O. est retiré ; `src/client/BossSpectateur.lua`)
  avec deux grands choix : **REGARDER LE COMBAT** (R, croix haut / Y à la manette) ou **RETOURNER AU LOBBY** (X, croix
  bas / B), clic ou appui tactile. Sans choix au bout de 25 s (`CHOIX_MORT`, 12 s avant le 04/12), retour au lobby : réapparition au
  village. Depuis le 05/12, **un mineur mort ne revient plus dans ce combat** (`c.tombes`) : le cercle lui affiche
  « Tu ne peux plus y retourner ». Les autres joueurs du village peuvent toujours rejoindre l'arène par le cercle
  (chargement court, sans intro) tant qu'il y a moins de 20 joueurs dedans.
  Si le dernier combattant meurt, pas de choix : seulement la bannière ÉCHEC.
- **Galerie des spectateurs** (`src/monde/GalerieSpectateurs.lua`, construite en code autour de chaque arène) : un
  couloir circulaire en hauteur qui fait tout le tour du cercle de combat (r 75 → 82, plancher 22 studs au-dessus du
  sol) : dalles de pierre et plancher de bois, garde-corps côté arène (main courante, barreaux de fer), parapet de
  pierre côté extérieur, 16 piliers qui plongent dans le vide avec jambes de force, bannières aux couleurs de
  l'arène tournées vers le combat, 16 lanternes suspendues (8 lumières faibles), bancs ; murs invisibles des deux
  côtés (on ne tombe pas dans l'arène). « Regarder le combat » : à la réapparition, fondu au noir et pose sur la
  galerie (`src/server/BossSpectateurs.lua`), où l'on marche librement avec la barre de PV du boss, la musique et
  l'ambiance de l'arène. Panneau « SPECTATEUR » à gauche avec **RETOURNER AU LOBBY** (X / croix bas), toujours
  disponible. Serveur autoritaire : un spectateur n'est ni dans les combattants ni dans les cibles du boss (aucune
  attaque, aucun dégât infligé, ne compte pas dans « mineurs debout »), il porte un bouclier invisible
  (ForceField) et il est reposé sur la galerie s'il en sort. Fin du combat : bannière, résultats et récompenses
  habituels (selon les dégâts faits avant sa mort), retour au village avec les autres.
- **Fin** : victoire → 500 pièces à chaque joueur qui a touché le boss + sa part d'un pot de 10 000 × participants
  × mult du boss (au prorata des dégâts ; 07/12 : Reine araignée ×0,95, Titan de cristal ×1,45, Seigneur de braise
  ×4,95, soit **10 000 / 15 000 / 50 000** pièces pour un vainqueur seul, `BossVillage.lua`) ; le boss meurt au ralenti, grosse secousse, bannière **VICTOIRE** (confettis) 2 s, puis
  **écran de résultats** 10 s : temps du combat, **MVP** (couronne), classement des dégâts de tous les participants
  (avatar, nom, barre, pièces), ta ligne surlignée, bouton « Retour au village » (retour anticipé) + retour auto.
  Tous morts ou 5 minutes écoulées → bannière **ÉCHEC**, même écran, le boss disparaît.
  Retour : fondu au noir, téléportation au village, fondu retour.
- **Musique et cris** (`src/client/MusiqueBoss.client.lua`) : une musique d'action par boss dans l'arène (Titan : « Battleground », Reine : « Impending Doom », Seigneur : « Belly Of The Beast », bibliothèque APM sous licence Roblox), plus rapide et plus forte à chaque phase ; cris de douleur propres à chaque boss quand on le frappe (grognements de géant + roche, crissements d'araignée, rugissements rauques ; Pro Sound Effects). Depuis le 04/12 : musique plus basse et cris plus discrets, au plus un toutes les 3,5 à 6 s (avant, un à chaque coup).
- **Sons de l'interface** : uniquement des sons intégrés de Roblox déjà utilisés dans le jeu (`rbxasset://sounds/…`).

| Fichier | Rôle |
|---|---|
| `src/partage/BossVillage.lua` | Réglages : cycle, boss (stats, attaques), PV, récompenses. |
| `src/server/BossVillage.server.lua` | Cercle + panneau, cycle, téléportations, attaques de zone, récompenses. |
| `src/monde/AreneBoss.lua` | Arènes : `obtenir(id)` (construit au besoin), murs invisibles ; construit la Fosse (Seigneur de braise). |
| `src/monde/AreneCristal.lua` / `src/monde/AreneNid.lua` | La Géode du Titan / le Nid de la Reine. |
| `src/monde/AreneKit.lua` | Outils communs des arènes (repères polaires, incrustations, toiles, cristaux, veines). |
| `src/client/AmbianceArene.client.lua` | Éclairage propre à chaque arène, bannières et cocons qui se balancent, runes qui pulsent, onde des cristaux. |
| `src/monde/Village.lua` (`preparerCercleBoss`) | Arène des boss du village : esplanade, Porte des boss (façade naine), gardiens, trophées, murs latéraux (aussi sur carte figée : retire la Maison13, rétablit le relief). |
| `src/client/BossVillage.client.lua` | Barre de PV du boss, annonces, aiguillage des événements vers les modules ci-dessous. |
| `src/client/BossAttente.lua` | Puce en haut d'écran, chevrons de guidage au sol, panneau « PRÊT AU COMBAT ». |
| `src/client/BossCinematique.lua` | Fondus, écran de chargement, intro du boss (caméra, carte de nom), retour au village. |
| `src/client/BossEntrees.lua` | Entrée en scène propre à chaque boss pendant l'intro (statue, descente au fil, portail de feu), en local. |
| `src/client/BossCombat.lua` | Bandeau de phase, secousses, éclat rouge (touché), « mineurs debout ». |
| `src/client/BossSpectateur.lua` | Écran « Vous êtes mort » (regarder le combat / retourner au lobby, compte à rebours), fondu vers la galerie, panneau du spectateur. |
| `src/server/BossSpectateurs.lua` | Choix à la mort validé, pose sur la galerie, protection et maintien des spectateurs, retour au village. |
| `src/monde/GalerieSpectateurs.lua` | Galerie circulaire des spectateurs autour de chaque arène (appelée par `AreneBoss.construire`). |
| `src/client/BossResultats.lua` | Bannière VICTOIRE / ÉCHEC, écran de résultats (MVP, classement, retour). |
| `src/client/BossOutils.lua` | Sons, secousse de caméra, blocage des contrôles, avatars, icônes dessinées. |

## Bordures de la carte (château fort, sommets, cascades)

`src/monde/Bordures.lua` habille le tour de la vallée (pur décor, aucune collision) :
- **Château fort** perché sur la crête au-dessus de la mine, façade tournée vers la place : remparts crénelés, 6 tours à toits
  coniques, châtelet avec herse et pont-levis, donjon, grande salle aux vitraux, tour du mage, bannières, fenêtres allumées,
  torches et fumée de cheminée. Le site est choisi automatiquement (terrain plat en hauteur, au bord de la falaise) et aplani.
- **Sommets lointains** : 18 massifs enneigés en anneau au-delà des montagnes jouables, qui s'estompent dans la brume.
- **3 cascades** en particules (flanc du château, et deux qui alimentent la rivière à l'est et à l'ouest) : filets d'eau
  alignés sur leur chute, gouttelettes, vapeur, ruisseaux d'eau du terrain sur les pentes douces, nuage d'embruns,
  éclaboussures et bassin au pied ; la roche autour est mouillée et moussue.
- **Parois stratifiées** (48, bords biseautés, inclinées comme la pente et encastrées, jamais sur les crêtes) sur les falaises : bancs de roche ocre, rose, brun et violet, joints et failles sombres,
  corniches moussues, herbes, buissons fleuris, lierre qui pend, éboulis.
- **Terrain des falaises** : strates géologiques ondulées (roche, grès, calcaire, ardoise, basalte), coulures d'humidité et mousse.
- **Forêt d'altitude** (pins qui se raréfient en montant), **brumes**, **lucioles** (rivière et sous-bois)
  et **oiseaux** (`src/client/Oiseaux.client.lua` : volées autour du château et de la vallée, deux rapaces qui planent).
- **Faune** : troupeaux de **chèvres** sur les corniches herbeuses (`blender/chevre.py` → `assets/Chevre.fbx`), qui broutent
  et relèvent la tête ; **papillons** autour du village ; **poissons** qui sautent dans la rivière ; **feuilles et pétales**
  portés par le vent (`src/client/VieSauvage.client.lua` pour les animations, toutes locales au joueur).

| Fichier | Rôle |
|---|---|
| `blender/chateau.py` → `assets/Chateau.fbx` | Modèle du château (pièces `Chateau_<Groupe>_<Teinte>`) ; aperçus `blender/apercus/chateau_*.png` |
| `blender/cimes.py` → `assets/Cimes.fbx` | 3 massifs lointains `Cime1..3` (Roche / Neige / Ombre) ; aperçu `blender/apercus/cimes.png` |
| `blender/parois.py` → `assets/Parois.fbx` | 4 pans de falaise `Paroi1..4` (pièces par teinte de roche + mousse, lierre, fleurs) ; aperçus `blender/apercus/parois*.png` |
| `src/monde/Bordures.lua` | Placement, couleurs, cascades, parois, forêt, brumes, lucioles. Réglages dans `CONFIG` en tête de fichier. |

Les FBX (et `Rochers.fbx`, `Lierre.fbx`) sont importés dans `ServerStorage › Modeles3D` de la place.
Sans import, le petit château en blocs de `HorizonMine.lua` reste affiché : rien ne casse.

## Fluidité de l'affichage

Réglages qui allègent le rendu chez tous les joueurs, sans perte visible :
- **Cascades** (`Bordures.lua`) : filets à 6 particules/s par stud de largeur (au lieu de 22), plus larges pour garder un
  rideau plein ; gouttelettes ×3 (au lieu de ×8) ; éclaboussures 24/s (au lieu de 50).
- **Lanternes** (`Lampadaires.lua`) : plus d'ombre de lumière. Ne gardent leurs ombres que la forge, le clocher, le cristal de la mine,
  les projecteurs des grottes et les cinématiques.
- **Lumières du village selon la densité** (`src/client/LumieresVillage.client.lua`) : chaque lumière du village (lanternes,
  décor posé dans Studio compris) compte ses voisines à moins de 16 studs (pondérées par la distance et la puissance) et
  éclaire moins là où elles sont nombreuses : facteur 1 / (1 + 0,45 × voisines), au moins 0,4 ; une lanterne isolée garde sa
  valeur. Le néon de la lanterne baisse un peu avec. Valeur d'origine dans l'attribut `LuminositeOrigine`, facteur dans
  `FacteurDensite` (repris par le scintillement d'`Animations.client.lua`) ; attribut `SansDensite` pour exclure une lumière.
  Ambiance plus douce : exposition 0,05 (au lieu de 0,22), halo (Bloom) 0,5 seuil 2. Les armures exposées n'ont plus de
  reflet (le diamant ne vire plus au blanc devant le feu de la forge). Grottes, mine, PNJ, boss et armes non concernés.
- **Petits décors sans ombre** (`src/server/Fluidite.server.lua`) : toute pièce dont la plus grande dimension fait 2 studs
  ou moins ne projette plus d'ombre (`CastShadow`), dans la carte, les grottes et les mines privées (aussi pour ce qui est posé
  après coup). Les lanternes d'une carte figée perdent aussi leur ombre de lumière.

- **Interfaces 3D à distance limitée** (`src/client/Fluidite.client.lua`) : toute SurfaceGui / BillboardGui du workspace
  sans distance maximale (MaxDistance 0) reçoit max(150, 40 × sa plus grande taille en studs) : un panneau de 10 studs
  reste visible à 400 studs, une petite étiquette disparaît quand son texte n'est plus lisible. Ignorées : celles qui ont
  déjà une distance, celles « toujours devant » (AlwaysOnTop) et l'attribut `DistanceLibre` (sur elle ou un ancêtre).
  Au spawn : 163 interfaces 3D, dont 130 sans distance (89 viennent du banc d'écoute, Studio seulement).
- **Arbres légers au loin** (`src/client/ArbresLointains.client.lua`, modèles `ReplicatedStorage › ArbresLOD` et `ArbresLOD2`) :
  au-delà de 120 studs de la caméra, chaque pin, saule ou sapin de la carte est dessiné avec sa version légère (même place,
  même couleur, même matériau, même ombre) et la version détaillée est cachée chez ce joueur seulement
  (`LocalTransparencyModifier`) ; retour au détail en dessous de 105 studs (pas de clignotement à la limite). Au-delà de
  180 studs (pins, sapins) ou 300 studs (saules), version « très loin » (niveau 2), retour au niveau 1 20 studs plus près. Les copies légères sont créées peu à peu
  (60 par image) dans `workspace.ArbresLointains`, jamais répliquées, et suivent le streaming (détruites quand l'arbre est
  déchargé). Le niveau de détail automatique de Roblox ne réduisait presque rien (un pin restait à 56 000 triangles jusqu'à
  160 studs). Mesuré sur la vue du village (08/12, 3 519 pièces légères) : **18,1 → 7,9 millions de triangles par image**,
  CPU 17,3 → 14,5 ms, GPU 19,4 → 16,2 ms ; avec le niveau 2 : **5,8 millions** (GPU ≈ 15 ms). Aucune différence visible
  entre les captures (même vue, tous les arbres détaillés / niveaux de détail). Quand l'arbre détaillé est
  déchargé par le streaming, sa copie légère reste affichée et l'arbre rechargé la reprend (repère nom + position) au lieu
  d'en recréer 3 300 d'un coup au retour.
- **Moins d'arbres au fond de la carte** (`src/server/AllegementArbres.server.lua`, 14/12, à vérifier en jeu) : tous les arbres à moins de
  `RAYON_VILLAGE` (170 studs) de la fontaine sont gardés ; au-delà, `PART_RETIREE` (30 %) sont retirés au démarrage du
  serveur, en commençant par ceux qui sont collés à un autre (pas de trou dans la forêt). Le compte exact est écrit dans
  l'Output (« [AllegementArbres] … »).
- **Armures portées allégées** (`src/server/EquipementVisuel.lua`, 14/12, à vérifier en jeu) : la première fois qu'un modèle est porté sur
  le serveur, ses pièces de même matière sont fusionnées en arrière-plan (`EpeesLegeres.fusionner`, couleurs gardées),
  cuisses et tibias séparés ; la version en pièces reste portée en attendant ou si la fusion échoue. Forge, boutique,
  icônes et porte-armures gardent le modèle d'origine.
- **Halos des cercles des grottes** (`src/client/HalosGrottes.client.lua`) : les 12 orbes qui tournent sont déplacées en un
  seul appel par image (`workspace:BulkMoveTo`) ; au-delà de 140 studs de la caméra, la couronne, les ondes et la lumière
  qui pulse sont mises en pause (elles reprennent où elles en étaient en revenant).

**Mesurer les FPS dans Studio** : fermer le panneau « Activité du script » (Script Performance). Il se redessine
≈ 5 fois par seconde et ajoute ≈ 15 ms à chaque fois : saccades régulières partout (spawn, hall, grottes). Panneau
fermé, le jeu tient 60 FPS stables au spawn, dans le hall des mines et dans la grotte 1 (mesuré le 04/12). Postes
mesurés ensuite : interface à l'écran ≈ 1,6 ms CPU + 1,1 ms GPU (bien plus avec une grande fenêtre ouverte),
interfaces 3D ≈ 0,8 ms ; lumières, ombres et particules sans coût mesurable sur PC.
Hall des mines (mesuré le 04/12, 60 FPS) : ≈ 5,8 ms CPU et 5,8 ms GPU par image, un tiers du budget. Sans effet
mesurable : couper les ombres des 5 lumières à ombre du hall (cristal, 2 braseros, 2 braises de l'entrée des grottes),
retirer l'ombre des 367 pièces enfouies hors de leur portée, couper les écrans d'interface un à un. La pioche voxel
(≈ 400 blocs, déjà fusionnés par `exporte_blocs.py`) existe deux fois par joueur (en main + dans le dos, cachée) : piste
si beaucoup de joueurs sont réunis.
Grottes (mesuré le 04/12, paliers 1 à 10, 5 s à l'arrêt puis 20 s de marche) : 60 FPS partout, 5 à 8 ms CPU et
4,5 à 6,5 ms GPU, pire image ≤ 30 ms en marchant. Les seuls gros à-coups venaient de la sortie (rechargement du hall et du
village) : couverts par le voile de sortie.

Mesuré dans Studio au point d'apparition : lumières à ombres 93 → 9, particules 11 030 → 3 984 par seconde (cascades
10 391 → 3 467), pièces à ombre 18 900 → 11 041.

**Chargement par zone (streaming)** : seul ce qui est à moins de **600 studs** du joueur est chargé
(`StreamingTargetRadius = 600`, `StreamingMinRadius = 128`). La vallée entière tient dans ce rayon depuis le spawn ; les
grottes (≈ 3 700 studs) et les mines privées (≈ 1 800 studs) sont loin.
**Depuis le 08/12 : `StreamOutBehavior = LowMemory`** (avant : `Opportunistic`). Ce qui a déjà été chargé n'est déchargé que
si la mémoire de l'appareil manque. Avec `Opportunistic`, entrer en mine privée déchargeait ≈ 28 000 objets (hall et
village) et la sortie les rechargeait tous d'un coup : images de 200 à 325 ms, 23 FPS pendant 2 à 4 s (« le PC chauffe en
sortant de la mine »). Mesuré avec `LowMemory` : sortie de mine à 59-60 FPS, pire image 40 ms ; dans la mine et dans une
grotte, coût identique (le village, caché par les parois, n'est pas dessiné : 0,05 million de triangles) ; mémoire
inchangée. Seul cas qui coûte : regarder le village depuis l'extérieur à 3 700 studs, sans parois (+3 ms), ce qui n'arrive
pas en jeu. Les petits appareils déchargent encore le loin quand leur mémoire est pleine. Le château fort, les sommets lointains et l'horizon de la mine restent
toujours chargés (`ModelStreamingMode = Persistent`, posé par `Fluidite.server.lua`) pour garder l'horizon de la vallée.
Mesuré avec l'ancien réglage : 25 855 pièces chargées au spawn, 6 174 dans une grotte (village : 0), village rechargé en entier au retour.
⚠ Rojo ne synchronise pas ces réglages en direct : ils sont réglés dans la place (Studio, barre de commande ou
Propriétés de Workspace). L'entrée `Workspace` de `default.project.json` ne s'applique qu'avec `rojo build`.

Pistes suivantes, non faites : pioches et armures en un seul modèle 3D (environ 2 500 pièces par personnage aujourd'hui,
il faut un groupe Roblox pour que les modèles se chargent chez tous), éclairage « ShadowMap » au lieu de « Future »,
mouvement des mobs interpolé côté client, animations de la fontaine et des lanternes coupées au loin.

## Plan de la carte

- Nord (-Z) : montagne de la mine. Les joueurs apparaissent sur la place (0, 0, 0), face à la mine.
- Place : fontaine circulaire en pierre, eau animée et bruit d'éclaboussure, cristal flottant, sentiers vers la gare et le pont, 8 points d'apparition, 2 tableaux de classement.
- Ouest : comptoir des minerais et boutique de pioches, avec leurs enseignes au-dessus des auvents. Est : forge (épées et armures) et taverne.
- Rues (plan dans `Village.RUES`, `src/monde/Village.lua`) : une rue circulaire pavée autour de la place passe devant les quatre comptoirs ;
  les rues ouest et est partent entre les boutiques, bordées de deux rangées de maisons alignées façade sur la rue ;
  la rue du sud, après le pont, est une large avenue pavée (16 studs, `SUD_LARGEUR`, de z = 98 à 136) qui mène à
  l'Arène des boss, avec deux maisons de chaque côté écartées à x = ±26 (z = 108 et 127 ; `Village.preparerRueSud`
  les déplace sur les cartes figées) ; 4 lampadaires au bord de l'avenue (x = ±9,6, z ≈ 110 et 126) et les lanternes
  du pont côté sud à x = ±9,6. Chaque porte est reliée à sa rue par une courte allée perpendiculaire
  (`preparerSentiers`, version 15). Éclairage réduit à 16 lampadaires (place, avenue,
  entrée / milieu / bout des rues) + les lanternes du pont (`lanternes`).
- Rendu propre : `Village.terrasser` aplanit le terrain sous et autour de chaque bâtiment (talus en pente douce),
  des **bosquets** (pins, saules près de l'eau) poussent dans les espaces sans maisons, et `Village.degager`
  (appelé en fin de construction) retire tout arbre, rocher, falaise ou paroi posé sur une rue ou dans un bâtiment.
- Les toits en bois restent fixes et ne font plus rebondir le joueur. Les autres toits et les toiles des échoppes conservent leur rebond, y compris sur les bords ; depuis le sol, sauter vers une toile proche donne l’élan pour monter dessus.
- Avenue nord : gare des wagonnets et voie ferrée vieillie jusqu'à la caverne, avec butoirs rouges et blancs. Le joueur peut monter dans le wagonnet vide avec E et en sortir en sautant.
- Mine : tunnel étayé, descente de 60 studs, grande caverne de cristal (grand cristal violet dans le lobe ouest) avec les 4 portes de tunnels privés encastrées dans la paroi.
- Caverne de cristal (`src/monde/CaverneDecor.lua`, modèle `Mine › DecorCaverne`, attribut `Version`) : deux piliers de roche qui encadrent l'arrivée, reliés par un pont suspendu (plateformes, échafaudage avec échelle, treuil, lanternes) ; faille dans la voûte d'où tombent des rayons de lumière et de la poussière sur une le centre ; frise de runes au-dessus des portes des tunnels ; **point d'eau et cascade** dans le lobe est, sous une voûte creusée dans la roche (jamais sur les passages, les rails, le pilier ni l'entrée des grottes) : eau ronde de rayon 12 en Parts (surface turquoise translucide + fond sombre, hauteur mesurée au raycast sur la cuvette réelle, aucune eau Terrain), bord de pierres, cascade de 14 à 20 studs (plafonnée au raycast) qui tombe d'une corniche de roche solide, 2 studs dans l'eau côté est : nappes turquoise de largeurs différentes, Beams texturés qui défilent, écume, éclaboussures, brume et bruit d'eau, vue dégagée depuis le ponton (raycasts, la roche qui masque est creusée) ; **petit ponton de bois** (plancher 1,5 stud au-dessus de l'eau, rampe, pilotis jusqu'au fond) avec une canne, sa ligne et son bouchon : **1 invite « Pêcher »** ; paroi sud-est reculée derrière le pilier est (rails abandonnés et wagonnet dégagés du mur) ; « TUNNELS PRIVÉS » en lettres dorées qui flottent (tag `TexteFlottant`) à la place de l'ancien panneau sur poteaux ; `src/client/AmbianceCaverne.client.lua` anime le texte (et règle l'eau Terrain sous terre) ; cercle de runes, menhirs, halo de pierres et éclats en orbite autour du grand cristal ; champignons lumineux, racines, stalagmites, vieux rails et wagonnet chargé d'éclats (solide, on peut sauter dessus ; aucun minerai), piliers et leurs bosses solides. Parcours en hauteur praticable : échelle (TrussPart invisible) contre le pilier ouest → plateforme → pont suspendu fixe (sol et garde-corps invisibles) → plateforme du pilier est. Lumières douces (PointLight ≤ 1,5, néons assombris). Sur une carte figée, le décor est ajouté par `Mine.preparerVoie` ; changer `VERSION` le reconstruit.
- Sud : rivière, pont de pierre, moulin à eau en blocs sur la rive sud (`B.moulin` : pierre, colombages, potence à sacs) relié à sa roue par un mécanisme qui tourne (arbre sur pile-palier, rouet denté dans une fosse, lanterne, arbre vertical jusqu'au coffre des meules), son puits, rue du sud et ses maisons. L'allée du moulin (style des sentiers) part de la rue du sud ; la maison qui la bouchait (Maison9) est déplacée en face du moulin, l'auvent de la Maison11 est retiré, et deux bancs à jardinières bordent l'allée côté rivière avec un tonneau entre eux (`Village.preparerCheminMoulin`).
- Rive nord, à l'est du pont : coin des pêcheurs. Ponton sur pilotis accroché à la berge avec la cabane du pêcheur (colombages, toit rouge, cheminée qui fume), filets qui sèchent, tabouret, canne et caisse de poissons (`B.pontonPeche`) ; sur la berge, un petit fumoir à poissons (`B.fumoir`) et un séchoir (`B.sechoirPoissons`). Les deux mineurs figurants (`MineursDecor`) et le lampadaire de l'allée du pont ont été retirés. Un second pin (copie de celui du puits du pont) se dresse à côté du fumoir.
- Enseigne « LA GRANDE MINE » au-dessus du portail (`preparerEnseigne`, `src/monde/Mine.lua`) : lettres en barres de cristal brut facettées, dégradé bleu → violet, légèrement enfoncées dans la roche de la montagne (basalte et grès), grappes de cristaux autour. Sur un échafaudage à droite du dernier E, un nain mineur (`B.nainPiocheur`) lève et abat sa pioche en boucle avec des étincelles (`PiocheurEnseigne.client.lua`).
- Place de la fontaine : 4 bancs en pierre à jardinières fleuries ; on s'y assied avec E (2 places par banc, `BancsAssis.server.lua`).

Toutes les coordonnées sont dans `src/monde/Disposition.lua`.
