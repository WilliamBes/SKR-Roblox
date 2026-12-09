Jeu Roblox – Ferme Factory

# Principe, Loop de gamplay et direction artistique

## Inspirations

La target est un mélange d'un jeu de ferme type Farming Simulator avec le coté factory game de Factorio.

## Défintions

Un batiment est un objet qui prend en entrée des items et qui output un ou plusieurs items. Chaque batiment a un tier de production.

## Loop de gameplay

Pour chaque tier de production, on aimerait que le gameplay soit manuel au début (ex: je dois apporter de l'eau avec mon sceau aux champs), puis apres un certains temps (idéalement mesurable via simulation) cette action s'automatiserait par un achat.

Le but est que les objets d'output (ex: un champ de blé output du blé) soient vendables, et utilisable pour un ou plusieurs prochains tier de production.

Les nouveaux batiments et upgrades annexes s'achetent en marchant sur des boutons (jeux\ferme-factory\assets\inspiration\boutons.png).

## Levier d'améliorations d'un batiment

- Buffer de sortie 
- Buffer d'entrée
- Vitesse de production

Chaque tier de production n'a pas nécéssairement les mêmes upgrades, on peut faire des choses asymétriques.
Ces améliorations seraient accessibles via un arbre de compétence propre par batiment.
Elles seraient gated par un level d'xp propre au batiement (le but derrère est de ne pas pouvoir skip le gameplay manuel de ce batiment)

Certains batiments pourraient, quand cela est réaliste, tout ou en partie être automatisé par un ou plusieurs travailleurs simulés (PNJ). Pour d'autres batiments, cela pourrait etre une machine.

## Direction Artistique

Chaleureux, cosy, colloré, réaliste, vivant. Ambiance ferme, village, forêts.

Le visuel, la structure des batiments évoluraient en fonction du nombre d'améliorations dans la branche précise (ex: si on passse niveau 5 en output dans un champs, des silos en plus ou plus gros s'ajouterait). On peut jouer sur les matériaux, la taille, la couleur. L'évolution du batiment doit etre cohérente avec les amélioraitons achetés. Plus le batiment est amélioré, plus il est sophistiqué.

# Concept et départ
Un jeu Roblox de gestion de ferme. Le joueur commence avec une ferme abandonnée qu'il remet en état petit à petit.
Graines et plantations
Le joueur achète des sacs de graines. Chaque sac donne une graine au hasard selon sa rareté. Les types de graines restent à définir.
Les graines se plantent sur un quadrillage que le joueur prépare d'abord. Chaque graine donne une ressource selon son type et sa rareté. Exemple avec le blé :
Rareté
Blé récolté
Commune
10
Rare
25
Légendaire
100

## Eau et irrigation
Au début, le joueur a un seau d'eau qui contient une quantité limitée. Il sert à arroser la parcelle et à irriguer les zones de plantation. L'eau sert aussi au poulailler.

## Poulailler
Le poulailler s'achète plus tard. Avec de l'eau et le blé récolté, il produit des œufs. Les œufs se vendent au marchand.

### Marchand et économie
Le joueur vend ses récoltes et ses œufs à un marchand. Le prix de revente de base d'un blé est de 1 dollar. Les prix fluctuent entre 0,5 et 1,5 fois le prix du marché, soit entre 0,50 et 1,50 dollar pour un blé. Le joueur peut donc attendre que les prix montent pour vendre plus cher.

## Bâtiments et améliorations

Un bâtiment de stockage garde les sacs de graines, les graines de tous types et les produits de la ferme. Le joueur choisit quand vendre, ou garde ses produits pour des recettes.

## Idées pour plus tard
• Nouveaux types de graines à débloquer
• Recettes à cuisiner avec les produits de la ferme
• Un étalage de marché pour vendre les recettes et gagner plus d'argent