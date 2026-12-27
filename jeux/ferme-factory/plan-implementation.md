# Ferme Factory : plan d'implémentation

Plan tiré de `specifications.md` (v2). Une étape = une branche, livrée dans `main` avec `./outils/livrer.sh` avant de passer à la suivante. Chaque étape laisse un jeu jouable.

Chaque branche visible par le joueur ajoute ses notes au bloc « à venir » du `Changelog.luau` du jeu (règles du `CLAUDE.md` racine). La version `1.0.0` est créée à la publication.

## Principes techniques

- **Serveur autoritaire.** Le client demande (labourer telle case, prendre telle caisse, acheter tel bouton). Le serveur vérifie distance, argent, niveau, cooldown, place dans le buffer, puis agit.
- **Tout réglage dans `Config`** : recettes, prix, durées, chances, seuils d'XP, coûts des améliorations, capacités.
- **Logique pure séparée** dans `src/shared`, sans API Roblox, testée par `*.test.luau` et réutilisée par la simulation.
- **Simulation d'abord** pour l'équilibrage : `outils/simulation.sh`, comme Usine à Météores. Cibles : première vente < 2 min, premier champ automatisé ≈ 20 min, version 1 complète ≈ 4 h.
- **Modèles 3D en code** : chaque bâtiment est construit par un module à partir d'un plan (blocs Studio). Chaque stade visuel d'une branche est une fonction. Rien ne vit seulement dans le fichier de place.
- **Performance téléphone** : 4 fermes × 6 parcelles × 64 cases, des PNJ, des caisses. Cases et caisses ancrées, sans physique. Plants à quelques blocs. PNJ sur chemins fixes, pas de pathfinding. Effets visuels côté client.
- **Réutilisation** : `commun/` (PlayerData, I18n, Format, Liens) tel quel. Depuis Usine à Météores, copier puis adapter les briques d'interface (`Composants`, `Fenetres`, `Hud`, `FenetreReglages`, `FenetreIndex`) et les services génériques (Playtime, Reward, Friend, Pass, Notification, Restriction, Stats, Badge, codes). Déplacer dans `commun/` seulement ce qui est identique dans les deux jeux, et dans une branche `chore:` à part.

## Modules de logique pure (`src/shared`)

| Module | Rôle | Testé |
| --- | --- | --- |
| `Config` | Tous les réglages | — |
| `Rarete` | Tirage de graine (90/9/1), moyenne des entrées hors eau, interpolation des tables, tirage de sortie | Oui |
| `Recettes` | Entrées, sorties, durées par bâtiment ; « peut produire ? » selon buffer d'entrée et place en sortie | Oui |
| `Caisses` | Remplissage, caisses partielles, capacité selon le compacteur | Oui |
| `Marche` | Marche aléatoire des prix (±5 %/min, bornée 0,5–1,5), historique 30 min, prix selon rareté | Oui |
| `Flux` | Répartition par pourcentages, report d'une destination pleine sur les autres, arrêt si tout est plein | Oui |
| `Progression` | XP par item, niveaux, prérequis des cases de l'arbre, bonus amis | Oui |
| `HorsLigne` | Production pendant l'absence, plafonnée par buffers et 8 h | Oui |
| `Changelog` | Versions et notes | Oui (copié de Météores) |

## Données sauvegardées (`PlayerData`)

```
argent, xpJoueur
inventaire = { graines = { [type] = { C, R, L } }, outils = {...}, eau }
batiments = { [id] = { achete, niveau, xp, ameliorations = { [branche] = rang },
              bufferEntree = {...}, bufferSortie = { caisses }, employe } }
champ = { parcelles = { [i] = { cases = { etat, graine, rarete, debut, arrose } } } }
stockage = { caisses }
flux = { [source] = { [produit] = { [destination] = pourcentage } } }
vehicules, index (items découverts par rareté), missions, quetesJour,
cadeaux, quotidien (série), passes, reglages (volumes), tutoriel (étape), derniereConnexion
```

## Étapes

### 0. Socle (`chore/ferme-socle`) — fait

- `default.project.json`, arborescence `src/shared`, `src/server/Services`, `src/client`, `tests`.
- `Config`, `Lang` (squelette), `Changelog` (vide jusqu'à la publication), `Main.server.luau`, chargement des données.
- `CLAUDE.md` du jeu, `README.md`, copie de `docs/checklist-jeu.md` en `CHECKLIST.md`.
- Créer la place dans Studio et l'expérience sur Roblox : seule action qui demande un compte de l'équipe.

### 1. Logique pure et simulation (`chore/ferme-logique`) — fait

- Tous les modules du tableau ci-dessus, avec leurs tests.
- `outils/simulation.sh` : joueur moyen (vitesse de clic, trajets), sortie = temps jusqu'à chaque jalon.
- Premier passage d'équilibrage sur les valeurs de départ de la spec.

### 2. Carte (`feat/ferme-carte`) — fait

- Village central (marchand, tableau des prix), 4 emplacements de ferme, forêts, chemins.
- `PlotService` : attribution d'une ferme à l'arrivée, libération au départ, respawn « Retour à ma ferme ».
- Ferme abandonnée : friches et ruines sur les emplacements non achetés.

### 2 bis. Carte agrandie (`feat/ferme-carte-v2`) — fait

- Village et fermes agrandis, route goudronnée en boucle, disposition de ferme validée sur plan.
- Magasin de véhicules et coin des classements (décor, fonctions aux étapes 10 et 12).
- Éclairage réaliste, matériaux et détails des bâtiments.

### 3. Champ à la main (`feat/ferme-champ`) — fait

- Parcelle 8 × 8, cases (terre, labourée, plantée, arrosée, mûre).
- Houe, seau, réservoir payant, plantation avec choix de la rareté, pousse (30 s, 60 s sans eau), récolte vers le buffer de sortie.
- Caisses visibles, prises partiellement remplies, portées dans les bras (1).
- Barre d'inventaire custom.

### 4. Marchand (`feat/ferme-marchand`) — fait

- Prix serveur mis à jour chaque minute, tableau avec courbe.
- Vente des caisses portées. Rareté × 3 / × 10.
- Sacs de graines x1/x5/x25, animation d'ouverture, bouton « Chances ».
- Fin de l'étape : la boucle complète est jouable à la main.

### 5. Boutons d'achat, XP et arbre (`feat/ferme-progression`) — fait

- Boutons au sol (catégorie, nom, description, prix) qui apparaissent selon la progression.
- XP des bâtiments, niveaux, affichage au-dessus du bâtiment.
- Arbre hexagonal ouvert par le panneau au sol, utilisable au doigt.
- Améliorations du champ et du réservoir : buffers, vitesse, compacteur, parcelles (jusqu'à 6), houe et arrosoir.
- Évolution visuelle du champ et du réservoir (stades par branche).

### 6. Automatisation du champ (`feat/ferme-fermier`) — fait

- Fermier PNJ : labourer, planter, arroser, récolter.
- Forage (eau gratuite) et tuyaux (arrosage automatique) : faits à l'étape 5.
- Retirer le fermier de `Config.Soon` (bouton `farmer` et branche `worker` du champ).
- Simulation : vérifier ≈ 20 min jusqu'au fermier.

### 7. Tutoriel, partie 1 (`feat/ferme-tutoriel`) — fait

- Flèche et traînée au sol jusqu'à la première vente de blé.
- Entonnoir `AnalyticsService` à chaque étape.

### 8. Poulailler (`feat/ferme-poulailler`) — fait

- Bâtiment, zones d'entrée et de sortie, recette, broyeur, éleveur, arbre et stades visuels.
- Tutoriel, partie 2 : jusqu'au premier œuf.

### 9. Stockage, transporteurs et flux (`feat/ferme-flux`) — fait

- Stockage avec capacité améliorable.
- Transporteurs PNJ sur chemins fixes, à pied puis en charrette.
- Menu de répartition par pourcentages, voyant « plein », report automatique.

### 10. Véhicules et livreur (`feat/ferme-vehicules`, `feat/ferme-livreur`) — fait

- Gyropode offert, puis vélo, triporteur, quad, tracteur, pick-up, camion et dirigeable, débloqués dans l’arbre du personnage, caisses visibles.
- Livreur PNJ : prend les caisses du stockage, les conduit au village en triporteur et les vend, selon la règle « tout » ou « au-dessus de X ».

### 11. Moulin, boulangerie et convoyeurs (`feat/ferme-boulangerie`) — fait

- Moulin et artisan, boulangerie et boulanger, recettes, arbres, stades visuels.
- Convoyeurs pré-tracés achetés sur bouton.
- Simulation : vérifier ≈ 4 h pour toute la version 1.

### 12. Rétention (`feat/ferme-retention`) — fait

- Missions (3 permanentes) et quêtes du jour (3).
- Cadeaux selon le temps de jeu, série quotidienne de 7 jours, codes.
- Index des items par rareté (« ?? »).
- Invitation d'amis et bonus +10 % ventes et XP par ami (max 3).
- Production hors ligne et fenêtre de retour. Notifications : code prêt, en attente des modèles de message et de la clé (`Config.Reminders`).
- Classements du village : temps de jeu et argent (`OrderedDataStore`, panneaux marqués `Classement`).

### 13. Ambiance (`feat/ferme-ambiance`) — fait

- Réglages : volumes musique, effets, ambiance.
- Musique, sons d'ambiance, sons d'actions.
- Pluie qui arrose les champs du serveur.

### 14. Monétisation (`feat/ferme-robux`) — fait

- Passes permanents et boosts répétables. ID dans `Config`.
- `ProcessReceipt` : donner et sauvegarder avant de confirmer, jamais deux fois.
- Vérifier qu'aucun achat ne donne d'argent ni ne change les chances.
- Articles en vente depuis le 23 décembre 2026, aux prix de `Config.Passes` et `Config.Products`. Les 8 badges sont créés.

### 15. Publication (`chore/ferme-publication`)

- Traductions complètes (agent `traducteur`).
- Test téléphone, tablette, ordinateur (agent `testeur-studio`).
- Icône, miniatures, nom anglais, public visé.
- `CHECKLIST.md` cochée. Version `1.0.0` créée dans le `Changelog`.

### 16. Jour/nuit (`feat/ferme-jour-nuit`)

- Cycle décoratif, lumières le soir : fait avec le lot 10 de la grande amélioration (`Config.DayNight`, `shared/Journee`, `client/Ciel`, `client/Lumieres`).

## Grande amélioration (à partir du 23 décembre 2026)

Demande de Florian : enrichir tout le jeu sans changer ses idées de base (design, gameplay, interface, direction artistique) ni la place des fermes, du village, des bâtiments, des champs et des zones. Un lot se livre en une ou plusieurs branches. Une reprise continue à la première case vide.

Fluidité, mesurée à chaque lot avec 4 fermes complètes (serveur seul) :

| Moment | Pièces | Ombres | Triangles | Formes différentes |
| --- | --- | --- | --- | --- |
| Départ | 25 144 | 4 839 | 685 000 | 387 |
| Lot 1 | 15 844 | 5 367 | 902 000 | 468 |
| Lot 2 | 15 279 | 4 844 | 1 195 000 | 568 |
| Montagnes | 15 920 | 4 530 | 1 231 000 | 588 |

Repères à tenir : moins de 20 000 pièces, environ 1 000 000 de triangles, 450 formes différentes une fois les anciens modèles refaits (au-delà, la sortie d'un joueur fait ramer le serveur). La moitié des formes d'aujourd'hui sont des boîtes d'anciens modèles : elles disparaissent quand les lots 3, 4 et 6 les fondent en moules.

Démarrage : fabriquer une forme prend une vingtaine de millisecondes, quel que soit son nombre de triangles. C'est donc le **nombre de formes** qui fait attendre le premier joueur d'un serveur. Elles sont fabriquées zone par zone (`Services/Chantier`, voir « Chargement par zone » plus bas) : le joueur entre dès que ce qui l'entoure est prêt, le reste suit pendant qu'il joue, par petites tranches de calcul. Une forme oubliée est fabriquée seule, une demi-seconde chacune : Studio l'écrit dans la console (« Forme fabriquée seule… »). Mesuré dans Studio le 24/12/2026, du bouton Play au personnage, avant le chargement par zone : 8,0 s pour une ferme neuve (18,4 s au départ), 11,8 s pour une ferme complète (18,3 s au départ).

### Lot 1. Carte et circulation

- [x] Plan d'ensemble calculé (`Plan`) : routes, trottoirs, chemins, bâtiments, zones, boutons ; `tests/Zones.test.luau` refuse tout objet sur un passage.
- [x] Trottoirs des deux côtés des rues du village et des entrées de ferme.
- [x] Vraie route du centre au magasin de véhicules.
- [x] Routes de la ferme redessinées avec bordures ; route du garage repartie de l'entrée, cour assez grande pour les gros véhicules.
- [x] Chemins de terre avec ornières, traces de pneus, cailloux et herbes de bordure.
- [x] Aucune végétation sur un objet, une route, un tapis ou un tuyau, au village comme à la ferme.
- [x] Employés et livreur sur les trottoirs, chemins et routes, avec virages arrondis (`Trajets`) et mêmes durées de voyage.

### Lot 2. Village

- [x] Fontaine à plusieurs étages : cascades, bassin travaillé, sculptures, jets, remous, bruit d'eau.
- [x] Place des marchands et boutique de graines enrichies.
- [x] Bancs et lampadaires refaits, arbres variés (lampadaires et arbres faits au lot 1).
- [x] Maisons vraiment différentes : sept modèles (forme, toit, étage, façade), un jardin pour chacune, un hameau.
- [x] Bordures, pots, parterres, petits chemins fleuris.
- [x] Coin des classements avec un vrai podium et les trois premiers ; tableau des prix soigné.

### Lot 2 bis. Montagnes (demande de Florian du 24 décembre 2026)

- [x] Haute montagne tout autour de la carte, derrière les fermes : grands sommets enneigés, crêtes et pics proches, falaises.
- [x] Canyons, rivières qui les creusent, cascades : une rivière fait le tour des terres ; canyon rouge et son arche, gorge et son pont de corde, glacier et son lac, grande cascade et son lac, dix autres chutes.
- [x] Forêts de sapins sur les pentes, rochers et éboulis.
- [x] Fluide sur téléphone, beau de partout (village, fermes, dirigeable) : quatre quarts de tour toujours affichés, même en qualité minimale ; sapins par bouquets, que les petits réglages ne montrent que de près.
- [x] En plus : quatre points de vue avec bancs et lanterne, trois chalets au bord des falaises, eau animée, bruit des cascades et de la rivière.

- [x] Retour de jeu du 24 décembre : plus d'effet de traits verticaux. Sommets tous différents (pointes, dômes, longues crêtes, épaules), contreforts boisés devant, falaises en blocs décalés coupées de pentes boisées et de terrasses, torrents qui nourrissent les cascades. Mesuré hors Studio : 126 000 triangles au lieu de 116 000 pour tout le pays ; les vides de l'ancien décor (1 000 studs carrés vus du ciel) sont fermés.

Rien n'a bougé dans la carte : la rivière passe à 45 studs derrière la clôture du fond, à la place des anciennes collines.

Distances d'affichage mesurées dans Studio, jusqu'au bord le plus proche de la pièce, quelle que soit sa taille : environ 500 studs en qualité 1, 850 en 2, 1 200 en 3, 1 500 de 4 à 10. La brume de Roblox ne change presque rien à ces distances : le lointain est peint dans les couleurs.

### Lot 3. Véhicules, magasin et garage

- [x] Les huit véhicules refaits, fidèles à leur vrai modèle.
- [x] Pose de conduite réglée pour chaque véhicule, calculée d'après les mesures de l'avatar ; livreur compris, avec une casquette qui tient dans les cabines.
- [x] Roues avant qui braquent avec le volant ou le guidon, roues selon la vitesse, marche arrière comprise, chez le livreur et les autres joueurs aussi.
- [x] Magasin refait en vrai concessionnaire, avec un vendeur et un menu complet.
- [x] Achat des véhicules au magasin, gyropode offert, prix et niveaux réglés par la simulation, véhicules déjà débloqués gardés.
- [x] Arbre du personnage : la partie véhicule renvoie au magasin et montre le chemin.
- [x] Garage refait, aménagé selon le véhicule, dirigeable compris.
- [x] Borne pour choisir le véhicule du joueur (place 1) et du livreur (place 2) ; vélo de service sans choix.

### Lot 4. Bâtiments de la ferme

- [x] Réservoir, abords du champ, poulailler, moulin, boulangerie, stockage : modèles et évolutions refaits, ruines et friches comprises.
- [x] Sacs du moulin qui flottent ; la recherche de tout ce qui lévite, sur la ferme à chaque niveau et dans le village, a corrigé une quinzaine d'autres objets.
- [x] Stockage des graines : une grainerie en trois tailles, dont l'étal gagne des caisses avec la réserve.
- [x] Quantités invisibles à moyenne distance, noms et niveaux allégés de loin.

Mesures hors de Studio, quatre fermes complètes : 10 761 pièces au lieu de 15 532, 3 021 ombres au lieu de 4 585, 2,1 millions de triangles au lieu de 1,5, 646 formes fabriquées au démarrage au lieu de 521.

### Lot 5. Eau et irrigation

- [x] Sortie d'eau à chaque étape du réservoir, réseau qui en part, arrivée du forage : les 36 réservoirs possibles et les trois rangs de tuyaux contrôlés sur image.
- [x] Arrosage visible de toutes les cases, selon les parcelles et le niveau des tuyaux : huit asperseurs par parcelle, dont l'eau atteint chaque case et retombe toujours dans le cadre.
- [x] Poulailler et boulangerie raccordés au même réseau dès qu'il les abreuve.

La pluie ne met pas les asperseurs en marche. Une parcelle où le blé pousse se rafraîchit de temps en temps, pour que l'eau se voie aussi entre deux arrosages.

### Lot 6. Convoyeurs et marchandises

- [x] Tapis au-dessus des chemins de terre, sous l'allée centrale : la hauteur des ponts et la profondeur de la tranchée sont calculées d'après les véhicules et les caisses, et testées.
- [x] Modèles des tapis refaits : longerons, rouleaux, moteurs à courroie, carters à témoin vert ou rouge, chevalets, garde-corps, tranchée maçonnée.
- [x] Objets toujours visibles, à l'arrêt aussi : la distance se mesure objet par objet, et tous les joueurs voient la même chose.
- [x] Boîtes à œufs et sacs de farine avec leur logo, partout où ils apparaissent (tapis, étagères, bras, charrettes, véhicules).

Quatre boutons d'achat ont été décalés de quelques pas pour laisser passer les tapis. Rien d'autre n'a bougé.

### Lot 7. Seau

- [x] Cinq améliorations de plus : contenance jusqu'à 3 200, zone jusqu'à 6 × 6, réglées par la simulation. Un arrosage à la main demande encore au moins quatre gestes par parcelle, que les tuyaux épargnent.
- [x] Un seau différent à chaque rang, et les autres outils tenus en main redessinés, eux aussi selon leur rang.
- [x] L'eau tombe sur les cases arrosées, et son niveau baisse dans le seau.
- [x] L'arbre du personnage reste lisible sur téléphone : la longue branche du seau tourne pour tenir sur l'écran.

Simulation relancée : fermier vers 25 min comme avant, tout acheté vers 11 h 15 avec les quêtes, les cadeaux, la série et les nuits.

### Champs plus légers, pour les téléphones

Les cultures étaient le premier poste du jeu chez le joueur : une trentaine de pièces par case.

- [x] Une case ne coûte plus que deux pièces : sa terre, teintée selon qu'elle est arrosée, et ses plants moulés ensemble. Même aspect, avec des feuilles qui se courbent, la terre visible sous le blé mûr et chaque plant à la même place du semis à la récolte.
- [x] Trois niveaux de détail selon la distance ; en marchant, seules les pièces qui changent sont remplacées.
- [x] Prairie semée un carré par image, sans à-coup ; une fleur ne compte plus que pour une pièce.

Mesures hors de Studio, six parcelles pleines : 981 pièces au lieu de 10 226, 130 000 triangles au lieu de 434 000, et onze fois moins de pièces remplacées en traversant les champs.

### Lot 8. Musique

- [x] Radio de cinq morceaux d'environ deux minutes, l'un après l'autre avec un fondu ; le premier est tiré au sort, puis l'ordre ne change plus.
- [x] Curseur de musique conservé, avec un bouton à côté pour passer au morceau suivant.

### Lot 9. Boutique en Robux

- [x] Moteur turbo à +50 %, dans toutes les langues et sur l'image.
- [x] Boosts de serveur, message à tous, indicateur, temps restant rendu.
- [x] Titres au-dessus du personnage, menu, paliers, titres gratuits.
- [x] Trois packs, boutique en onglets.
- [x] Achats donnés une seule fois, articles sans numéro cachés, liste à créer pour Florian.

### Lot 10. Fin du plan

- [x] Jour et nuit (étape 16) : un tour en 21 minutes, lampes, fenêtres et phares allumés le soir, nuit bleue où l'on voit clair.
- [x] Badges et rappels : ce qui dépend du compte Roblox est listé pour Florian.
- [x] Dix langues de plus : italien, polonais, turc, russe, indonésien, vietnamien, thaï, japonais, coréen et chinois. Un fichier par langue, et une liste dans les Réglages.
- [x] Essais complets hors de Studio (parcours, sauvegarde, un achat de chaque type), `CHECKLIST.md` remplie. Restent un vrai téléphone et de vrais achats, avec Florian.

### Lot 11. Autres améliorations

Idées de finition, relevées en parcourant le jeu :

- [x] Village habité : huit habitants et un chien, chacun avec sa tenue, ses gestes et son emploi du temps.
- [x] Fond de chaque ferme : verger, ruches, mare aux canards, coin pique-nique.
- [x] Oiseaux qui picorent et s'envolent, papillons le jour, abeilles, poisson qui saute.
- [x] S'asseoir sur les bancs.
- [x] Argent qui défile et pièces qui volent à la vente ; étoiles quand un bâtiment s'améliore.
- [x] Arc-en-ciel après la pluie.
- [x] Fresques peintes au dos des trois grands panneaux du village, qu'on voit en arrivant des fermes : matin, soir et nuit.
- [x] Arrière des bâtiments de la ferme, qu'on voit depuis le verger et la mare : rosiers en bac, outils pendus, bois des fours, fenêtres fleuries.
- [x] Herbe, fleurs, buissons, arbres et rochers de toute la carte, comparés à tous les objets : plus rien ne pousse dans un bâtiment (même à son plus grand), une plate-bande, une clôture ou une autre plante ; les jardins du village sont tondus.
- [x] Fenêtres et toits de tout le jeu, vérifiés un par un : 276 fenêtres dégagées des planches, des poteaux et des cheminées, plus de haut de mur entre les tuiles.
- [x] Sons : caisse, carillon des améliorations, éclaboussures, moteurs des véhicules, coq à l'aube, abeilles, chien.
- [x] Confort des menus, relus un par un sur un écran de téléphone : index avec la silhouette des objets à découvrir, tableau des prix lisible de loin, liste des langues.

### Optimisation finale

Demandée par Florian le 24 décembre 2026 : fluide sur ordinateur et téléphone, à qualité égale.

- [x] Mesurer dans Studio, ferme complète : démarrage, scripts, mémoire. Triangles, ombres et ordres de dessin comptés hors de Studio, depuis sept endroits.
- [x] Alléger dans l'ordre de ce qui coûte le plus : objets remplacés de loin par une version allégée, rien ne bouge hors de l'écran, formes envoyées triées et fabriquées deux par deux.
- [x] Mesurer de nouveau, aux mêmes endroits (tableau ci-dessous).
- [x] Images par seconde sur ordinateur et téléphone, avec une image à l'écran. Le téléphone est simulé par Studio, avec la puissance du PC : reste à essayer sur un vrai.
- [ ] Raccourcir encore l'entrée dans le jeu, une vingtaine de secondes depuis le chargement par zone (voir plus bas) : enregistrer les objets 3D sur un compte Roblox. Tout est prêt, mais en attente à la demande de Florian : question à reposer à l'équipe avant de publier (voir `CLAUDE.md`).

| Ferme complète | Avant | Après |
| --- | --- | --- |
| Scripts du joueur à la ferme (Studio) | 82 à 97 ms par seconde | 54 à 56 |
| Calcul par image, quatre fermes : à la ferme | 9,6 ms | 4,1 ms |
| Calcul par image, quatre fermes : au village | 13,7 ms | 7,6 ms |
| Village complet après Play (Studio, ferme neuve) | 13,4 s | 12,4 s |
| Tout est arrivé chez le joueur (Studio, ferme neuve) | 63 s | 47 s |
| Pire endroit : ordres de dessin, triangles | | 838 et 652 000 (Roblox conseille 1 000 et 1 000 000 au plus) |
| Images par seconde, ordinateur : ferme et village, jour et nuit | | 57 à 60 |
| Images par seconde, ordinateur : trajet en véhicule, réglage moyen puis maximal | | 59 puis 53 |
| Images par seconde, vue téléphone : ferme, vue de dessus, village, trajet | 56, 44, 47, 51 | 58, 60, 55, 56 |

### Chargement par zone

Demandé par Florian le 24 décembre 2026 : pendant l'écran de chargement, seul ce qui entoure le joueur se charge, puis il joue pendant que le reste arrive, de plus en plus loin.

- [x] Ordre d'arrivée calculé à part et testé (`shared/Arrivage`) : l'entrée, le décor du plus proche des joueurs au plus loin, ce qui vit, ce qui s'achète.
- [x] Carte en zones : routes, quatre quarts de montagnes, forêt, bois, rues, place, marché, classements, magasin de véhicules, une zone par maison. Ferme en une vingtaine de morceaux, triés par leur distance à l'arrivée.
- [x] Derrière l'écran : la ferme entière et ses cultures, les routes, les montagnes, ce qu'on a dans les mains. L'écran s'en va d'un coup, personnage libre ; les menus et les textes du monde se montrent une demi-seconde après, quand ceux de l'écran sont effacés.
- [x] Une fois tout debout, le serveur n'envoie plus rien et l'appareil découvre, derrière l'écran, ce que le joueur aura sous les yeux : les premières images de jeu ne s'arrêtent plus.
- [x] Arrivée juste devant la première case à labourer, tourné vers elle, la vue derrière soi, dans les quatre fermes (demandé par Florian le 25 décembre 2026). Au volant, « Ma ferme » pose le joueur sur l'allée. De là, ni étiquette sous la carte d'objectif, ni flèche cachée derrière la tête du joueur.
- [x] Juste après : la forêt, puis le village. Caisses et employés passent devant le décor pour qui s'en sert déjà ; un joueur neuf voit le village plus tôt.
- [x] Ce qui dépend d'un achat (caisses, véhicules, outils, tapis) n'est posé qu'une fois ses formes prêtes : jamais de bloc simple à la place.
- [x] Les versions allégées, vues de loin, se fabriquent dès que la carte est là, avant ce qui peut s'acheter : les téléphones soufflent plus tôt.
- [x] Un joueur qui se tient là où arrive une maison ou un bâtiment est posé juste à côté, à pied comme en véhicule (`Services/Corps`), essayé au pied de 457 murs de la carte.
- [x] Une étape par image et des livraisons par petits paquets : quinze maisons déjà prêtes ne se posent plus d'un coup.
- [x] En ligne aussi, une forme se montre à l'appareil dès qu'elle est faite, par une copie posée sous le village, au lieu d'attendre que sa zone se pose avec vingt autres.
- [x] Quand la partie se ferme, le moteur finit d'abord les formes qu'il a en main (0,2 s en moyenne). Studio se bloquait parfois à l'arrêt d'une partie : 4 fois sur 39 avant, 0 sur 26 depuis, sur l'ordinateur de Florian.
- [x] Essais hors de Studio : joueur neuf, joueur qui revient avec une ferme complète, quatre joueurs à la fois, départ pendant l'écran de chargement, achats, véhicules et employés pendant que la carte arrive. Une fois tout arrivé, la carte est la même qu'avant, pièce par pièce.

| Hors de Studio, au rythme du PC | Avant | Après |
| --- | --- | --- |
| Formes attendues avant de jouer, ferme neuve | 277 | 227 |
| Formes attendues avant de jouer, ferme complète | | 292 |
| Place du village debout après le lever de l'écran, ferme neuve | | 9 s |

Mesuré dans Studio sur l'ordinateur de Florian, ferme neuve, image à l'écran : une partie avant, deux après.

| | Avant | Après |
| --- | --- | --- |
| De Play au lever de l'écran | 29,3 s | 19,1 et 19,5 s |
| Images par seconde, 5 premières secondes de jeu | 11 | 58 et 53 |
| Image la plus longue, 5 premières secondes de jeu | 337 ms | 108 et 232 ms |
| Images par seconde, de 5 à 15 s | 38 | 55 et 56 |
| Images par seconde, de 15 à 30 s | 45 | 54 et 53 |
| Images par seconde, de 30 à 60 s | 44 | 59 et 57 |
| Place du village debout après le lever de l'écran | 21 s | 16 s |

Dans Studio, cette copie sous la carte existait déjà pour une autre raison : ces mesures ne disaient donc pas ce qu'aurait vu un joueur en ligne. Mesuré ensuite « comme en ligne », une partie chacun :

| Comme en ligne, ferme neuve | Sans la copie | Avec |
| --- | --- | --- |
| Images par seconde, 5 premières secondes de jeu | 42 | 56 |
| Images par seconde, de 5 à 15 s | 37 | 55 |
| Images par seconde, de 15 à 30 s | 34 | 54 |
| Images par seconde, de 30 à 60 s | 53 | 59 |
| Secondes sous 30 images, pendant la première minute | 14 | 0 |
| Image la plus longue, pendant la première minute | 316 ms | 209 ms |

La copie ne coûte rien à dessiner depuis une ferme, même caméra baissée ; au milieu du village, caméra droit vers le sol, environ 0,8 ms par image.

Essayés sans gain, à ne pas refaire (écran levé après 21 à 22,6 s, une partie chacun) : laisser reposer une forme une demi-seconde avant de s'en servir, n'en remettre que quatre à la fois au moteur pendant l'entrée, les espacer moitié moins pendant le jeu. N'attendre que la moitié de la ferme et des montagnes levait l'écran à 14 s, mais le jeu tournait alors à 14 images par seconde pendant cinq secondes.

### Retours du 25 décembre 2026

Demandés par Florian après avoir joué.

- [x] Cadeaux des jours 2 et 7 beaucoup plus intéressants (argent, graines rares et légendaires, production doublée), montrés en or.
- [x] Récompenses sorties du menu, sur leur propre bouton entre le véhicule et le menu ; il scintille un peu quand un cadeau attend.
- [x] Niveau et barre d'expérience d'un bâtiment visibles seulement de près. Logos retirés des zones de caisses, posés au-dessus des champs, du poulailler, du moulin et de la boulangerie, visibles à moyenne distance.
- [x] Véhicules 25 % plus rapides sur l'asphalte, celui du livreur aussi.
- [x] Une caisse entamée se complète avec ce qui attend dans un bâtiment, à pied comme au volant.
- [x] Dernière étape du tutoriel : une visite au vendeur de véhicules.
- [x] Fond de l'argent en jaune pièce d'or, même dessin.
- [x] Sons de vente et de pièces qui tombent dans la tirelire, choisis d'après leur fiche et une mesure : à juger à l'oreille par Florian.
- [x] Défaut corrigé : la houe et le seau élargissaient aussi l'arrosage. Il a maintenant sa propre amélioration.
- [x] Zones de 2 × 2 à 9 × 9 pour la houe, la faucille, le semoir et l'arrosage, et pour les quatre gestes du fermier, qui partent de « fermier plus rapide ». Marche jusqu'à × 2. Dix étapes pour toutes les autres améliorations citées par Florian.
- [x] Un aspect pour chaque étape : 9 houes, 9 allures pour semer, 11 seaux, et un détail de plus sur les bâtiments.
- [x] N'importe quelle étape achetée peut être remise en service, avec une confirmation quand elle est plus basse que la dernière achetée. Les anciennes sauvegardes sont converties à l'arrivée du joueur (`data.trees`), sans rien perdre.
- [x] Écran des améliorations refait en rangées : en éventail, dix étapes par branche étaient illisibles sur un téléphone.
- [x] Équilibrage refait avec la simulation : mêmes premiers pas qu'avant, tout acheté vers 10 h 50 de jeu.

## Étable (27 décembre 2026) — fait

- [x] Étable, vacher et lait : recette, arbre, partage du maïs, absence, chapitre, quête du jour, quatre allures et ruine.
- [x] Pâtisserie : 2 farine + 2 œufs + 2 lait → 1 gâteau ; pâtissier, trois tapis, partage de la farine, chapitre, quatre allures et ruine. À droite de l'étable, sur la bande ajoutée côté bâtiments (la clôture est à 174 studs de l'allée) ; il y reste deux places libres, une par rangée.

## Contrôles à chaque étape

1. `./outils/verifier.sh` affiche `OK`.
2. Étape visible en jeu : scénario Play par l'agent `testeur-studio`, rendu téléphone compris.
3. Étape qui touche l'économie : relancer la simulation et noter les temps obtenus dans la description du commit.

## Risques

- **Charge sur téléphone** avec 4 fermes pleines : mesurer dès l'étape 3 avec 6 parcelles remplies, avant d'ajouter les PNJ.
- **Arbre hexagonal au doigt** : prototype rapide à l'étape 5, tester tôt sur petit écran.
- **Temps de 20 min et 4 h** : dépendent du rythme réel des joueurs. Comparer la simulation aux statistiques après la sortie.
- **Volume de modèles 3D en code** : commencer par un stade simple par bâtiment, ajouter les stades visuels ensuite.
