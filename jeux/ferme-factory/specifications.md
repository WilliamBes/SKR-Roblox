# Ferme Factory : spécifications (v2)

Nom de travail. Le nom anglais affiché sur Roblox sera choisi avant la publication.

Les décisions prises en atelier (questionnaire du 10/12/2026) sont intégrées. Les nombres marqués « départ » sont des valeurs de départ : ils vont dans `Config` et seront réglés par simulation.

# 1. Principe

Un jeu Roblox de gestion de ferme. Le joueur reçoit une ferme abandonnée qu'il remet en état petit à petit.

Cible : un mélange de jeu de ferme (type Farming Simulator) et de jeu d'usine (type Factorio). Chaque production commence à la main, puis s'automatise par un achat. Les produits se vendent ou servent d'entrée aux productions suivantes.

Boucle en une phrase : **produire à la main, vendre, acheter l'automatisation, enchaîner sur la production suivante.**

## Inspirations

- Boutons d'achat au sol : [boutons.png](assets/inspiration/boutons.png).
- Arbre d'améliorations en hexagones : [techtree.png](assets/inspiration/techtree.png).

# 2. Carte et multijoueur

- **4 joueurs par serveur.** Chaque joueur a sa propre ferme.
- Les 4 fermes entourent un **village central** partagé : marchand, tableau des prix, **magasin de véhicules**, **coin des classements**, décor (place, fontaine, étals, maisons).
- Une **route goudronnée** fait le tour du village. Chaque ferme donne sur cette route et s’étend vers l’extérieur. Autour : forêts.
- Disposition d’une ferme (validée le 10/12/2026), de la route vers le fond : réservoir et garage ; grand stockage (deux places) ; poulailler et moulin ; boulangerie. Les champs occupent l’autre côté de l’allée centrale. Le fond reste libre pour les bâtiments futurs.
- Bouton « Retour à ma ferme » : respawn au centre de sa ferme.
- Chaque ferme a des emplacements prévus pour tous ses bâtiments de la version 1. Les emplacements non achetés montrent une ruine ou une friche (ferme abandonnée).

# 3. Définitions

## Item

Objet récupérable dans l'inventaire, entrée ou sortie d'un bâtiment. Un item a toujours une rareté : **Commun, Rare, Légendaire.**

Exception : **l'eau n'a pas de rareté.** Elle est une ressource (contenu du seau, du réservoir, des tuyaux).

Couleurs de rareté (départ) : Commun gris-vert, Rare bleu, Légendaire or.

## Bâtiment

Prend des items en entrée et produit un ou plusieurs items en sortie.

- Chaque bâtiment a une **zone de chargement** (entrée) et une **zone de déchargement** (sortie), visibles au sol.
- Chaque bâtiment a un **buffer d'entrée** et un **buffer de sortie** : leur capacité limite ce qu'il stocke.
- Chaque bâtiment a un **niveau d'XP** propre et un **arbre d'améliorations** propre.

## Caisse

Contient plusieurs items du même type et de la même rareté.

- Capacité de base : 50 items. Le compacteur du bâtiment producteur l'augmente.
- Visuel : caisse en carton par défaut, logo de l'item, liseré de la couleur de la rareté autour du logo.
- Le matériau change avec le niveau du compacteur : carton, bois, métal, doré (départ).
- Une caisse peut être prise **partiellement remplie** : le joueur n'attend pas 50 items pour sa première vente.

# 4. Raretés

## Graines

À l'ouverture d'un sac, chaque graine tire sa rareté : **90 % Commun, 9 % Rare, 1 % Légendaire.**

Une graine rare donne plus de chances de récolte rare (règle de transmission ci-dessous).

## Transmission par un bâtiment

La rareté de la sortie dépend de la **moyenne des raretés des entrées, eau exclue**, puis d'un tirage au hasard.

1. Chaque entrée vaut un score : Commun 0, Rare 1, Légendaire 2.
2. On fait la moyenne des scores des entrées consommées (eau exclue).
3. Cette moyenne choisit une table de chances, interpolée entre trois tables (départ) :

| Moyenne des entrées | Commun | Rare | Légendaire |
| --- | --- | --- | --- |
| 0 (tout commun) | 90 % | 9 % | 1 % |
| 1 (tout rare) | 45 % | 45 % | 10 % |
| 2 (tout légendaire) | 15 % | 45 % | 40 % |

4. Le tirage reste aléatoire : des entrées communes peuvent donner un légendaire (1 %), des entrées légendaires peuvent donner un commun.

Exemple : un champ planté de graines rares récolte du blé à 45/45/10 %.

## Prix selon la rareté

Rare : prix × 3. Légendaire : prix × 10 (départ).

# 5. Boucle de jeu par tier

Pour chaque tier de production :

1. **Manuel.** Le joueur fait tout lui-même (labourer, arroser, porter les caisses).
2. **XP.** Chaque item produit, à la main ou automatiquement, donne de l'XP au bâtiment.
3. **Automatisation.** À un niveau donné, un bouton d'achat débloque l'employé PNJ ou la machine du bâtiment.
4. **Optimisation.** L'arbre du bâtiment améliore buffers, vitesse, compacteur, etc.

Comme le bâtiment ne produit rien sans le joueur avant l'automatisation, les premiers niveaux s'obtiennent forcément à la main.

Temps cibles (mesurés par simulation, avec un joueur moyen) :

- Première vente de blé : moins de 2 minutes.
- Automatisation du premier champ : **environ 20 minutes.**
- Toute la version 1, jusqu'à la boulangerie automatisée : **environ 4 heures.**

# 6. Bâtiments de la version 1

La version 1 contient la chaîne complète : eau, blé, œufs, farine, pain.

| Bâtiment | Entrée | Sortie | Automatisation |
| --- | --- | --- | --- |
| Réservoir d'eau | Argent au début, gratuit avec le forage | Eau | Forage, puis tuyaux |
| Champ (1 parcelle, jusqu'à 6) | Graines de blé ou de maïs, eau | Blé ou maïs, au choix par parcelle | Fermier |
| Poulailler | Blé, eau | Œufs | Éleveur |
| Moulin | Blé | Farine | Artisan |
| Boulangerie | Farine, eau | Pain | Boulanger |
| Étable | Maïs, eau | Lait | Vacher |
| Pâtisserie | Farine, œufs, lait | Gâteau | Pâtissier |
| Stockage | Caisses de tout type | Caisses | Transporteurs PNJ |

Recettes de départ :

| Bâtiment | Recette | Durée |
| --- | --- | --- |
| Champ | 1 graine + arrosage → 1 blé | 75 s arrosé (25 s pour la toute première récolte), 10 fois plus sans eau |
| Champ, dès son niveau 12 | 1 graine de maïs + arrosage → 1 maïs | 120 s arrosé |
| Poulailler | 2 blé + 1 eau → 1 œuf | 10 s, une fournée par poule |
| Moulin | 3 blé → 1 farine | 4 s |
| Boulangerie | 2 farine + 1 eau → 1 pain | 20 s, une fournée par four |
| Étable | 2 maïs + 2 eau → 1 lait | 12 s, une fournée par vache |
| Pâtisserie | 2 farine + 2 œufs + 2 lait → 1 gâteau | 25 s, une fournée par batteur |

Prix de marché de départ (Commun) : blé 0,10 $, maïs 0,22 $, œuf 0,40 $, farine 0,42 $, lait 0,90 $, pain 2,30 $, gâteau 9 $. Graine de blé : 0,03 $, de maïs : 0,06 $. Rendement visé pour un blé : × 2 en œufs, × 1,5 en farine, × 4 en pain.

## Réservoir d'eau

- Au début : une tonne à eau. Remplir son seau coûte un peu d'argent.
- Améliorations : capacité (tonne, citerne, château d'eau), **forage** (eau gratuite, débit améliorable), **tuyaux** qui arrosent seuls 2 parcelles par rang avec l'eau du réservoir, puis abreuvent aussi les bâtiments au 2e rang.
- L'eau gratuite ne bloque jamais le joueur : garder la touche d'action au réservoir achète ce qui manque et remplit le seau en entier (demandé par Florian le 25 décembre 2026).
- Le visuel évolue avec la branche : la tonne devient un château d'eau une fois tout amélioré.

## Champ

- Parcelle de départ : **8 × 8 cases.** Améliorations : jusqu'à 6 parcelles.
- Cycle d'une case : labourer à la houe, planter une graine, arroser, attendre, récolter. Après la récolte, la case redevient de la terre à relabourer.
- **Sans eau, un plant pousse deux fois moins vite.** Il ne meurt pas.
- **Une récolte ne rend jamais de graine.** Il faut racheter des graines au marchand.
- Houe, semoir, faucille et arrosage : 1 case au départ, puis de 2 × 2 à 9 × 9, une étape d'amélioration à chaque fois. Chaque geste a sa propre amélioration (demandé par Florian le 25 décembre 2026).
- Seau : arrose un nombre limité de cases, puis se remplit au réservoir. Il contient de plus en plus d'eau et devient un arrosoir.
- Le joueur choisit la culture de chaque parcelle. Chaque culture a sa réserve de graines.
- Un panneau devant chaque parcelle dit la graine qu'on y plante, avec son logo, et permet de la changer sur place (demandé par Florian le 30 décembre 2026).
- La récolte va dans le buffer de sortie du champ, en caisses.
- Amélioration « rendement » : une chance de récolter deux blés sur une case, de 5 à 50 % en dix étapes (demandé par Florian le 25 décembre 2026).

## Poulailler

- S'achète plus tard (après la première vente de blé, guidé par le tutoriel).
- Manuel : le joueur dépose des caisses de blé dans la zone d'entrée et verse de l'eau. Il ramasse les caisses d'œufs.
- Amélioration « broyeur » : le blé est broyé en grain, meilleur rendement. Le maïs (encore meilleur) viendra plus tard.
- Éleveur : nourrit, abreuve et ramasse.

## Moulin et boulangerie

- Moulin : blé → farine. Artisan pour l'automatiser.
- Boulangerie : farine + eau → pain. Boulanger pour l'automatiser.
- Étable : maïs + eau → lait. Les vaches ne mangent pas de blé. Vacher pour l'automatiser. 
- Pâtisserie : farine + œufs + lait → gâteau. Trois tapis (lait, œufs, dérivation de farine), pâtissier pour l'automatiser. Quand la farine manque, le partage des porteurs décide, sans jamais affamer la boulangerie.
- Le moulin et la boulangerie se relient par **convoyeurs** (voir section 8).

## Stockage

- Garde des caisses de tout type. Capacité en nombre de caisses, améliorable.
- Destination par défaut des flux (section 8). Au départ, le blé du champ est partagé moitié poulailler, moitié stockage (pour que les poules ne manquent pas dès le premier transporteur) ; les œufs vont au stockage.
- Quand les sorties sont vides, les transporteurs ravitaillent les ateliers depuis le stockage, s'ils ont une part pour le produit.

# 7. Améliorations des bâtiments

## Leviers

- Buffer de sortie (obligatoire pour tous)
- Buffer d'entrée (obligatoire pour tous)
- Vitesse de production
- Compacteur : caisses plus grandes (de 50 à 150 objets, de 10 en 10)
- Leviers propres à un bâtiment : parcelles et outils (champ), forage et tuyaux (réservoir), broyeur (poulailler), fours (boulangerie), etc.

Chaque bâtiment a ses propres branches : les arbres sont asymétriques.

Demandé par Florian le 25 décembre 2026 : dix étapes d'achat par amélioration (huit pour les zones, de 2 × 2 à 9 × 9), et le choix de remettre en service une étape déjà achetée, avec une confirmation quand elle est plus basse que la dernière achetée. Restent à part, faute de sens au-delà : parcelles (5), sortie des caisses (3), tuyaux (3), fours (3), nombre de porteurs (2), charrette (1).

## Arbre d'améliorations

- Style hexagonal de l'image d'inspiration : une rangée par amélioration, qui part du bâtiment vers la droite, une couleur par branche, cases numérotées, prix sur les prochaines cases, compteur « 15 / 30 améliorés ». En éventail autour du centre, dix étapes par branche ne tenaient plus sur un téléphone.
- Chaque case exige un niveau d'XP du bâtiment.
- Demandé par Florian le 25 décembre 2026 : le moins d'étapes en haut ; la prochaine case de chaque rangée plus grande et bien cerclée de blanc, les suivantes un peu plus petites, les achetées inchangées ; le prix en vert quand on peut l'acheter, en rouge quand l'argent manque.
- **Ouverture : un panneau au sol devant chaque bâtiment.** Le joueur marche dessus, l'arbre s'ouvre.
- Doit marcher au doigt : glisser pour se déplacer, pincer ou boutons +/− pour zoomer.

## Évolution visuelle

- Le bâtiment change selon les améliorations de chaque branche : taille, matériaux, couleurs, pièces ajoutées.
- Exemple : sortie du champ niveau 5, un silo de plus ou plus gros.
- Chaque étape change quelque chose : 3 à 5 grandes allures par branche, et un détail de plus entre deux (taille, tonneau, étoile, machine plus rapide). Plus le bâtiment est amélioré, plus il est sophistiqué. L'évolution suit toujours les améliorations achetées.

## Employés

- Achat unique sur un bouton, quand le bâtiment atteint le niveau requis.
- Améliorés ensuite dans l'arbre du bâtiment (vitesse, capacité).
- Visibles : ils marchent et font les gestes du joueur (labourer, nourrir, porter).
- Fermier (champ), éleveur (poulailler), artisan (moulin), boulanger (boulangerie), transporteurs, livreur (vente).

# 8. Transport et flux d'items

## Porter

- Graines, outils et seau vont dans la **barre d'inventaire.**
- Les productions (blé, œufs, farine, pains) sont des **caisses visibles.** Le joueur les porte dans les bras (1 caisse au début) ou sur un véhicule.
- Garder la touche d'action devant un rangement y repose les caisses que l'on porte : chacune à la sortie du bâtiment qui l'a produite, ou n'importe laquelle au stockage (demandé par Florian le 25 décembre 2026).

## Transport automatique

- **Bâtiments de ferme** (champ, réservoir, poulailler, stockage) : **transporteurs PNJ** à pied, puis avec charrette. Ils suivent des chemins fixes.
- **Bâtiments avancés** (moulin, boulangerie) : **convoyeurs pré-tracés.** Le joueur achète le convoyeur sur un bouton, il apparaît entre les deux bâtiments. Pas de placement libre en version 1. Quand un tapis se sépare en deux, un vrai aiguillage le montre : plateforme à plat et bras qui trie les sacs (demandé par Florian le 30 décembre 2026).
- **Panneau de l'usine et voyants** (validé par William le 1er janvier 2027) : dès les premières automatisations, un panneau d'affichage près du portail montre ce que chaque bâtiment produit par minute, ce qui freine et quoi faire ; un voyant de couleur à côté de chaque bâtiment. Rien de permanent en haut de l'écran.
- Eau : tuyaux achetés au réservoir.

## Menu de répartition des flux

Débloqué avec le premier transporteur.

- Pour chaque produit sortant d'un bâtiment, le joueur règle un **pourcentage par destination** avec des curseurs. Exemple : blé du champ, 50 % poulailler, 30 % moulin, 20 % stockage.
- **Destination pleine : sa part est reportée sur les autres destinations non pleines.**
- Toutes les destinations pleines : le bâtiment garde ses caisses dans son buffer de sortie, puis s'arrête quand il est plein.
- UX : un écran par bâtiment source. Une ligne par destination (icône, nom, curseur, pourcentage, voyant « plein »). Le total est toujours ramené à 100 %. Un schéma simple de la ferme montre les flèches actives.

# 9. Marchand et économie

- Le marchand est au village. Il vend les sacs de graines et achète les caisses.
- Prix **communs à tout le serveur.**
- Prix **mis à jour toutes les minutes** : au plus ±25 % par minute (départ), puis ramenés peu à peu vers le prix de marché. Ils restent entre 0,6 et 1,6 fois le prix de marché. Exemple : le blé commun varie entre 0,06 $ et 0,16 $. Vendre au bon moment rapporte.
- Chaque produit varie indépendamment. Un tableau au village montre la courbe des 30 dernières minutes.
- Le joueur peut stocker et attendre un meilleur prix.

## Vente

1. Au début, le joueur apporte ses caisses au marchand (à pied, en gyropode, puis avec de plus gros véhicules).
2. Plus tard, il embauche un **livreur PNJ.** Le livreur conduit un véhicule jusqu'au village et vend selon une règle choisie : « tout vendre » ou « vendre si le prix dépasse X fois le marché ». Quand le stockage est presque plein, il vend quand même. Au retour, il rapporte des graines quand la réserve baisse.

## Sacs de graines

- Achat par 1, 5 ou 25 graines, payé en argent du jeu uniquement.
- Le joueur spawn avec un sac de graines de blé (64 graines, une parcelle, départ).
- À l'ouverture, animation « pack opening » : les graines se retournent une à une ou toutes ensemble (x1, x5, x25) et montrent leur rareté.
- Les chances (90/9/1 %) sont affichées avant l'achat, derrière un bouton « Chances ».
- Autres graines (carotte, pomme de terre, maïs) : hors version 1.

# 10. Véhicules

- Débloqués dans l’**arbre du personnage** (branche véhicule). Le magasin de véhicules du village les expose.
- Conduits par le joueur (joystick sur téléphone). Les caisses transportées se voient à l'arrière.
- Gyropode offert à tous dès le départ : une caisse, dans les bras. Puis, à débloquer dans l’arbre du personnage : vélo (2 caisses), triporteur (4), quad (6), tracteur et remorque (10), pick-up (16), camion (24), dirigeable (40, passe au-dessus des obstacles).
- Le livreur PNJ conduit le véhicule d'avant celui du joueur (au moins le vélo) pour la vente automatique.

# 11. Interface

Tout doit marcher sur téléphone (tactile, petit écran).

- **Barre d'inventaire custom** : une case par type d'objet, petit compteur par rareté. Toucher la case choisit la rareté à utiliser.
- **Réglages** : volume par type de son (musique, effets, ambiance), saisie d'un code, nouveautés (changelog).
- **Inviter des amis** : indicateur des amis connectés sur le serveur. **+10 % de ventes et +10 % d'XP par ami présent**, au plus 3 amis (+30 %).
- **Retour à ma ferme.**
- **Classements** affichés au village : temps de jeu et argent.
- **Cadeaux** selon le temps de connexion.
- **Récompense quotidienne** : série de 7 jours, plus grosse le 7e jour.
- **Index** de tous les items par rareté. « ?? » tant qu'un item n'a pas été obtenu.
- **Missions** : 3 missions permanentes en parallèle (une nouvelle remplace celle terminée) et 3 quêtes du jour mieux récompensées. Récompenses en $ indexées sur l'avancée de la ferme.
- **Boutons d'achat au sol** (image d'inspiration) : catégorie, nom, description, prix. Les boutons apparaissent au fur et à mesure de la progression.
- **Menu de répartition des flux** (section 8).
- **Tutoriel** avec flèche et traînée au sol : jusqu'à la première vente de blé, le premier sac de graines et la première amélioration (la houe), puis jusqu'au premier œuf.

# 12. Ambiance et direction artistique

- **Cartoon chaleureux** : formes douces, couleurs vives, proportions crédibles. Cosy, coloré, vivant. Ferme, village, forêts.
- Tous les modèles sont construits par Claude en blocs Studio, depuis le code (versionnés dans le dépôt).
- **Pluie** de temps en temps : elle arrose tous les champs du serveur pendant un moment. Petit événement partagé.
- Cycle jour/nuit décoratif : dernière priorité.
- Sons d'ambiance (oiseaux, vent, animaux), musique douce.

# 13. Hors ligne

Les employés continuent de travailler quand le joueur est déconnecté, sur les réserves : graines, eau, blé du poulailler, place libre. Ils s'arrêtent quand l'une d'elles manque. Le livreur et le forage s'arrêtent. Plafond de 8 heures (départ) : une nuit vaut environ 30 minutes de jeu actif. Au retour, une fenêtre résume ce qui a été produit et ce qui a arrêté la ferme.

# 14. Monétisation (Robux)

- **Passes permanents** : par exemple ventes × 2, sac de graines plus grand, vélo plus rapide, employés plus rapides.
- **Boosts répétables** de durée limitée : production × 2, XP × 2.
- **Pas de paquet d'argent ni de sac de graines en Robux.** Ainsi les sacs de graines ne sont pas un tirage payant.
- Aucun achat Robux ne modifie les chances de rareté.
- Aucune fenêtre d'achat ne s'impose à l'arrivée.

# 15. Langues

Anglais par défaut, traduit dans les 15 langues du dépôt (comme Usine à Météores).

# 16. Hors version 1

- Nouvelles graines : carotte, pomme de terre, maïs.
- Nouveaux bâtiments : enclos de cochons (eau + carottes → viande), etc.
- Placement libre des convoyeurs.
- Rebirths.
- Événements.
- Cycle jour/nuit (si pas fait en version 1).

## Bâtiments et items prévus ensuite

| Bâtiment | Entrée | Sortie | Employé |
| --- | --- | --- | --- |
| Champs (nouvelles graines) | Graines de carotte, pomme de terre, maïs ; eau | Carottes, pommes de terre, maïs | Fermier |
| Poulailler (maïs) | Eau, maïs | Œufs, meilleur rendement | Éleveur |
| Enclos de cochons | Eau, carottes | Viande de cochon | Éleveur |
