Jeu Roblox – Ferme Factory

# Principe, Loop de gamplay et direction artistique

Un jeu Roblox de gestion de ferme. Le joueur commence avec une ferme abandonnée qu'il remet en état petit à petit.

## Inspirations

La target est un mélange d'un jeu de ferme type Farming Simulator avec le coté factory game de Factorio.

## Définitions

Un batiment est un objet qui prend en entrée des items et qui output un ou plusieurs items. Chaque batiment a un tier de production. Il compare forcement une zone de chargement et déchargment d'item. Un batiment qui transforme des items d'input rare à plus de chance de sortir des items rare (il est quand meme possible de sortir un item output légendaire avec des items input commun, très peu probable mais possible)

Un item est un objet récupérable dans l'inventaire qui peut servir d'input ou d'ouput d'une machine. Un item a toujours une rarété (Commun, Rare, Legendaire)

Une caisse contient plusieurs items du même type et de la même rareté. Sur la caisse (en carton par défaut), on doit voir un logo relatif à l'item, ainsi qu'un surlignage autour du logo de la couleur de la rareté. La matière de la caisse peut changer avec les améliorations du compacteur.

## Loop de gameplay

Pour chaque tier de production, on aimerait que le gameplay soit manuel au début (ex: je dois apporter de l'eau avec mon sceau aux champs), puis apres un certains temps (idéalement mesurable via simulation) cette action s'automatiserait par un achat.

Le but est que les objets d'output (ex: un champ de blé output du blé) soient vendables, et utilisable pour un ou plusieurs prochains tier de production.

Les nouveaux batiments et upgrades annexes s'achetent en marchant sur des boutons (jeux\ferme-factory\assets\inspiration\boutons.png).

## Levier d'améliorations d'un batiment

- Buffer de sortie (obligatoire)
- Buffer d'entrée (obligatoire) 
- Vitesse de production
- Compacter l'output (une caisse de X items au lieu d'une caisse pour 100 items)

Chaque tier de production n'a pas nécéssairement les mêmes upgrades, on peut faire des choses asymétriques.
Ces améliorations seraient accessibles via un arbre de compétence propre par batiment.
Elles seraient gated par un level d'xp propre au batiement (le but derrère est de ne pas pouvoir skip le gameplay manuel de ce batiment)

Certains batiments pourraient, quand cela est réaliste, tout ou en partie être automatisé par un ou plusieurs travailleurs simulés (PNJ). Pour d'autres batiments, cela pourrait etre une machine.

## Direction Artistique

Chaleureux, cosy, colloré, réaliste, vivant. Ambiance ferme, village, forêts.

Le visuel, la structure des batiments évoluraient en fonction du nombre d'améliorations dans la branche précise (ex: si on passse niveau 5 en output dans un champs, des silos en plus ou plus gros s'ajouterait). On peut jouer sur les matériaux, la taille, la couleur. L'évolution du batiment doit etre cohérente avec les amélioraitons achetés. Plus le batiment est amélioré, plus il est sophistiqué.

## Menus et UX/UI

- Boutons settings pour régler l'intensité de chaque type de son, pour entrer un code
- Bouton pour inviter des amis (avec indicateur pour savoir un ami est co, 10% par ami connecté sur le meme serveur)
- Bouton pour respawn au centre de sa ferme
- Menu Cadeaux en fonction du temps de connexion
- Index de tous les items, ?? lorsque non découvert
- Mission en permance actives, donne de petites récompenses d'$ (récompense indexé sur l'avancé de la ferme)
- Barre d'inventaire custom
- Menu de gestion des flux des items (par ex pour répartir le blé qui sort du champ entre le poulalier, le moulin et le stockage). Menu déblocage plus tard. UX/UI à proposer par Claude.

# Concept et départ

## Graines et plantations
Le joueur achète des graines pour remplir son sac de graines du type correspondant (l'utilisateur spawn avec un sac de graine de blé).
Il peut les acheter par x1 x5 x25.
Les autres types de graines restent à définir.
Lors de l'ouverture graines du sac, on décourvre la rareté de chacune des graines via un animation type pack opening multiple. On peut avoir par x1 x5 x25.
Les graines se plantent sur un quadrillage que le joueur prépare d'abord avec une houe. 

## Champs, eau et houe
Au début, le joueur a un seau d'eau qui contient une quantité limitée. Il sert à arroser la parcelle et à irriguer les zones de plantation. L'eau sert aussi au poulailler.

La houe sert à labourer la terre avant chaque récolte. Une meilleure houe laboure plus de portions de la parcelle à la fois. Idem pour l'irrigation avec le sceau (devient un arrosoir)

## Poulailler
Le poulailler s'achète plus tard. Avec de l'eau et le blé récolté, il produit des œufs. Les œufs se vendent au marchand.

### Marchand et économie
Le joueur vend ses items à un marchand situé dans un village au coeur de la carte. Les prix fluctuent entre 0,5 et 1,5 fois le prix du marché, soit entre 0,05 et 0.15
 dollar pour un blé. Le joueur peut donc stocker sa marchadise et attendre que les prix montent pour vendre plus cher. Les items plus rare se revendent plus cher.

### Véhicules

Plus tard, on pourra acheter des voitures, camions et autres véhicule afin de transporter plus de caisses. Rapidement, le joueur pourra acheter un vélo avec deux emplacement de caisse. Les caisses doivent être visibles 

## Bâtiments et améliorations

Un bâtiment de stockage garde des caisses d'items. Une caisse d'item de base peut contenir jusqu'a 100 items de la même rareté. La taille de la caisse d'un type d'item peut s'améliorer via les améliorations du batiment qui produit cet item.

Batiment présent de base:
- Le champ avec une parcelle et réservoir d'eau

## Idées pour plus tard
- Nouveaux types de graines à débloquer
- Nouveaux batiments
- Tutoriel avec fléches pour guider (tuto jusqu'a la première vente de blé et premiere prod d'un oeuf)
- Integrer des rebirths
- Evenements


### Batiments et item possibles

| Bâtiment | Entrée | Sortie | Employé? |
| --- | --- | --- | --- |
| Réservoir d'eau (Tonne à eau jusqu'au Chateau une fois full upgrade, une upgrade intermédiaire serait l'achat d'un forage d'eau pour apporter de l'eau (lui meme améliorable)) | Argent au début (eau gratuite apres amélioration) | Eau | Fermier |
| Champs (Début une parcelle, plus tard jusqu'à 6) | Graines (plusiuers types, sac acheté au marchand), eau (seau) | Fruit de la graine récolté (blé, carottes, pattates) | Fermier |
| Poulailler | Eau, blé récolté (machine qui transforme en grain), ou mais donne un meilleur rendement | Œufs (vendus au marchand) | Eleveur |
| Enclos de cochons | Eau, carottes | Viande de cochon | Eleveur |
| Moulins | Blé | Farine | Artisan |
| Boulangerie | Farine, Eau, Oeufs | Brioche | Boulanger |
