# Ferme Factory

Nom de travail. Un jeu de gestion de ferme : produire à la main, vendre, acheter l'automatisation, enchaîner sur la production suivante.

- Spécifications : [specifications.md](specifications.md)
- Plan et avancement : [plan-implementation.md](plan-implementation.md)
- Direction artistique (formes taillées, couleurs chaudes, bois veiné) : [direction-artistique.md](direction-artistique.md)

## Lancer le jeu

1. Dans un terminal, à la racine du dépôt : `rojo serve jeux/ferme-factory/default.project.json`.
2. Dans Roblox Studio, ouvrir la place du jeu (ou une place vide), puis cliquer sur « Connect » dans l'extension Rojo.
3. Appuyer sur Play.

Réglages de la place à faire une fois : 4 joueurs maximum par serveur, et « Studio Access to API Services » activé pour tester la sauvegarde.

**Mode admin** (dans Studio seulement) : le bouton « ADMIN ∞ », sous l'argent, allume ou éteint l'argent illimité. Allumé, il lève aussi les niveaux d'XP exigés pour acheter. Une fois utilisé, plus rien n'est sauvegardé jusqu'à la fin de la partie, pour ne pas abîmer la vraie sauvegarde. Les joueurs du jeu en ligne n'ont ni le bouton ni la possibilité de le déclencher.

## Ce qui est fait

- Socle : sauvegarde des joueurs et communication entre le serveur et l'écran du joueur.
- Règles du jeu (raretés, recettes, caisses, prix, niveaux, production hors ligne), testées, et simulation d'équilibrage (`outils/simulation.sh`) : première vente vers 1 min 40, poulailler vers 7 min, fermier vers 27 min, éleveur vers 1 h 24, transporteur vers 1 h 54, moulin vers 4 h 42 (boulangerie à rapprocher : pas atteinte en 12 h).
- Carte : grand village (fontaine, marchand, tableau des prix, étals, magasin de véhicules, coin des classements) entouré d’une route goudronnée en boucle, forêts et quatre grandes fermes. Chaque joueur reçoit une ferme abandonnée (ruines et friches) avec garage, son nom au portail, et un bouton « My farm » pour y revenir. Les premiers bâtiments sont près de la route, les suivants vers le fond.
- Arrivée : écran de chargement (nom du jeu, barre qui avance) qui s'efface en fondu une fois le monde construit ; le joueur naît directement sur sa ferme, sans téléportation visible depuis le village.
- Éclairage réaliste (ombres longues, nuages) et bâtiments détaillés.
- Champ à la main : labourer, planter (rareté au choix), arroser, récolter. Toucher les cases une par une, ou garder le bouton « Work » appuyé en marchant. Seau à remplir au réservoir (payant), récolte rangée en caisses à la sortie du champ, une caisse portée dans les bras. Barre d'inventaire en bas de l'écran : l'outil choisi (houe, sac de graines, seau) est tenu en main par le personnage, sauf quand il porte des caisses. Sans eau, le blé pousse 10 fois plus lentement. Les zones de chargement et de déchargement (réservoir, sortie du champ, marchand) sont marquées au sol comme un quai, hors des allées et des routes. La houe (zone labourée) et le seau (contenance 32 → 81 → 150 et zone arrosée) s’améliorent dans l’arbre du personnage.
- Décor détaillé : blé avec feuilles et épis (dessin simplifié de loin), vraie houe, parcelles encadrées de planches, friches avec souches et piquets, pelouse fleurie et portail couvert sur chaque ferme. Caisses en cagettes ouvertes : la récolte dépasse et monte avec le remplissage (mêmes épis qu'au champ, vrais œufs), le bord a la couleur de la rareté, une étiquette porte le dessin et le nombre. Réservoir de départ en cuve à eau (cage en acier, palette, vanne bleue), doublée puis triplée avant le château d'eau. Seau en bois porté par la poignée, bras le long du corps, et sac de graines ouvert en main.
- Allée principale de la ferme : en terre au départ, goudronnée une fois le transporteur engagé et sa charrette achetée (`Config.Farm.paveLane`). Goudronnée, elle a ses marquages, bordures de pierre, bas-côtés, bouches d'égout, passages aux allées de terre, bornes lumineuses et barrière au bout.
- Icônes dessinées (`src/shared/Dessins.luau`) pour les outils, les articles, les bâtiments et les améliorations, à l'écran comme sur les caisses et les panneaux.

- Marchand du village : vente des caisses portées (rare × 3, légendaire × 10), prix communs au serveur qui changent chaque minute, tableau des prix avec la courbe des 30 dernières minutes. À côté, l'étal de graines : une fenêtre sur le côté choisit combien en acheter (10, 50, 100, « Max » (selon la place et l’argent) ou un curseur), de 1 à la place qui reste dans la réserve, et affiche les chances de chaque rareté. Un bouton du résultat permet de racheter la même quantité. Jusqu'à 50, chaque graine se retourne ; au-delà, seul le total par rareté s'affiche. Qui n'a plus rien pour repartir reçoit quelques graines.

- Niveaux et améliorations : chaque bâtiment gagne de l'expérience (niveau affiché au-dessus). Marcher sur la pastille dorée devant lui ouvre son arbre d'améliorations en alvéoles (glisser, zoom). Une fois l’arbre fermé, l’invite de la pastille le rouvre sans bouger. Tout l’arbre est visible dès le départ : les cases encore lointaines sont des hexagones gris, sans dessin. Une amélioration débloquée par une autre pousse dans l'arbre depuis la case qui la débloque. Champ : jusqu'à 6 parcelles de 9 × 9 cases, stockage, vitesse de pousse, caisses plus grandes. Réservoir (1 XP par unité d'eau utilisée, au champ ou dans un bâtiment) : forage (eau gratuite), capacité, tuyaux qui arrosent le champ. Les bâtiments changent d'allure avec les améliorations.
- Personnage : son arbre s’ouvre à la pastille face au réservoir, entre la petite route et la barrière. Houe plus large, seau plus grand, réserve de graines, vitesse de marche, et une branche véhicule.
- Fermier : son bouton est là dès le début. Une fois engagé, il laboure, plante, arrose et récolte le champ, rang par rang. Il utilise les graines de la ferme et l'eau du seau du joueur (plus besoin d'eau avec les tuyaux) ; quand il ne peut plus travailler, une bulle au-dessus de sa tête montre ce qui lui manque. Sa vitesse s'améliore dans l'arbre du champ ; au 3e rang apparaissent quatre branches qui agrandissent la zone de chacun de ses gestes (houe, graines, seau, récolte). La houe du joueur ne l'aide pas.
- Tutoriel des débuts (pendant que le blé pousse, il envoie remplir le seau au réservoir) : une carte dit quoi faire, une flèche et une traînée au sol partent toujours du joueur et mènent au bon endroit, et un doigt montre l’outil à prendre : le champ, le gyropode, la première vente et le premier sac de graines, puis vendre pour 5 $ de marchandises (à sa façon, sans flèche) pour acheter le poulailler, et le premier œuf. Chaque étape est comptée dans les statistiques Roblox (entonnoir d'arrivée).
- Prairie touffue : herbe en touffes et bouquets de fleurs tout autour du joueur, dessinés par chaque appareil (moins sur téléphone) pour rester fluide.
- Véhicules : un gyropode offert à tous, puis, dans l’arbre du personnage, le vélo, le triporteur, le quad, le tracteur et sa remorque, le pick-up, le camion et le dirigeable, chacun plus rapide et plus chargé (`Config.Vehicles` : 1, 2, 4, 6, 10, 16, 24 et 40 caisses). Le bouton (touche B, croix haut à la manette) fait venir le véhicule et monte dessus ; le même bouton ou le saut fait descendre. Il reste où on le laisse, avec ses caisses (sur le gyropode, la caisse est dans les bras), et son invite permet d’y remonter. Au volant, une pression charge tout ce qui tient. Vraie conduite (élan, freinage, marche arrière au pas, virages penchés, suspension et chocs), remorque qui suit le tracteur, et dirigeable qui passe au-dessus des clôtures et des maisons. On en descend pour travailler au champ.
- Poulailler : on apporte le blé et l’eau à sa zone d’entrée, les poules pondent, les œufs se prennent à la sortie et se vendent au marchand. Arbre d’améliorations (dont le broyeur, qui donne plus d’œufs) et stades visuels. Les tuyaux de rang 2 l’abreuvent tout seuls.
- Éleveur : une fois engagé, il porte le blé du champ et l’eau du réservoir aux poules.
- Stockage : on y range les caisses portées (zone « Store ») et on les reprend (zone « Pick up »). Capacité améliorable.
- Zones de caisses (champ, poulailler, stockage) : caisses espacées au sol, puis une étagère en bois de plus à chaque amélioration du stockage. La réserve se compte en caisses : 6 au sol, 6 par étagère ; le panneau montre combien sont rangées. On prend la caisse la plus proche de soi, et le personnage lève les bras pour la porter. Les panneaux montrent chaque objet demandé, même à 0, et la quantité de chaque rareté quand on s'approche ; de loin, ils sont presque transparents.
- Réglages : volumes (général, musique, effets), langue (anglais, français, espagnol, portugais, allemand) et conduite des véhicules (au guidon avec la caméra qui suit, au départ, ou selon la caméra). Ils sont sauvegardés.
- Transporteurs : une fois engagés, ils portent les caisses du champ et du poulailler vers le poulailler ou le stockage, à pied puis avec une charrette (jusqu’à 3 porteurs, plus rapides et plus chargés avec les améliorations). Quand les sorties sont vides, ils ravitaillent le poulailler depuis le stockage.
- Livraisons (dans le menu, avec le premier transporteur) : une carte par bâtiment, des boutons − et + par destination (total 100 %), un bouton pour partager à égalité, un voyant « Full » ; la part d’une destination pleine va aux autres. Au départ, le blé est partagé moitié poulailler, moitié stockage.
- Livreur : une fois le transporteur engagé, son bouton apparaît près du stockage. Il charge jusqu’à 4 caisses au stockage (les plus chères d’abord), les conduit au marchand en triporteur, les vend au prix du moment et revient (environ 40 s). Sa fenêtre, dans le menu, choisit sa règle : toujours vendre, ou attendre que le prix soit à +10, +20 ou +30 % ; elle montre ce qu’il vend ou garde en ce moment. Il ne vend que ce qui est au stockage.
- Bouton « Invite », dans le menu : ouvre la fenêtre d'invitation de Roblox pour faire venir des amis.
- Bonus d'amis : +10 % de ventes et d'XP par ami présent sur le serveur, au plus 3 amis (+30 %). Une pastille verte sur « Invite » montre le bonus en cours.
- Écran de jeu : argent et cloche des notifications en haut à gauche (les 10 derniers événements, une couleur par type), objectif en haut, véhicule et bouton « Menu » à gauche, qui déplie les autres boutons.
- Arbre d'amélioration : une branche d'hexagones par amélioration à gauche, et une fiche à droite (explication, avant et après, niveau demandé, suite, prix).
- Boutons d'achat au sol (moulin, boulangerie…) : ils apparaissent selon la progression, marqués « Coming soon » tant que le contenu n'est pas fait.

La boucle complète est jouable à la main : cultiver, vendre, racheter des graines, améliorer, puis nourrir les poules et ramasser les œufs.

Le magasin de véhicules et les classements sont pour l’instant des décors : les véhicules se débloquent dans l’arbre du personnage, et les noms des joueurs viendront plus tard.
