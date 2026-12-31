# Squish or Splat

Choisis un bloc surprise, écrase-le sous ta presse, découvre le jouet. Garde-le, ou presse encore pour un jouet plus rare, au risque qu'il finisse en crêpe.

## Lancer le jeu

1. À la racine du dépôt : `rojo serve jeux/squish-or-splat/default.project.json`.
2. Dans Roblox Studio, ouvrir la place du jeu (ou une place vide), puis « Connect » dans l'extension Rojo.
3. Appuyer sur Play.

Réglages de la place, une fois : 6 joueurs par serveur, « Studio Access to API Services » activé pour tester la sauvegarde.

## Ce qui est fait

- La boucle : trois blocs au choix, jusqu'à quatre pressions (100, 75, 60 puis 45 %). Une réussite monte d'une rareté et double le gain. Un échec donne une crêpe, qui rapporte quatre fois moins, et remplit une jauge : après cinq crêpes, le joueur peut activer l'écrasement sûr sur la pression de son choix, qui ne peut alors pas rater.
- Boutique de blocs : une fenêtre explique chaque bloc, avec ses chances. Gelée, Riche et Bulle au départ ; Jumeau, Prisme, Fer et Météore se débloquent avec 1, 2, 3 et 4 rebirths et de l'argent du jeu, pour toujours ; Royal et Galaxie en Robux. Le joueur allume ceux qu'il veut voir passer, trois au moins. Blocs surprise : Jumbo (jouet géant à coup sûr, une rareté de plus), Golden (jouet doré, une rareté de plus) et Party (le week-end).
- La boutique de blocs existe aussi sur la carte, au bord de la place : les blocs à débloquer y sont exposés avec leur prix, et un bouton ouvre la liste complète dès qu’on y entre (ou la plaque devant le comptoir). Devant un bloc, ou en le touchant, une barre montre ce qu’il fait, ses chances et son prix, et permet de l’acheter tout de suite.
- Versions rares, tirées à la première pression : géante (x2), dorée (x3), arc-en-ciel (x8). Leurs chances sont dans la fenêtre « Odds ».
- Séries : garder des jouets d'affilée sans rater donne un bonus d'argent et un son qui monte.
- Toujours un petit but à l'écran : trois missions courtes, payées en tirages gratuits.
- Jauge, séries et missions se gagnent seulement en jouant, jamais avec des Robux.
- Fusion : trois jouets identiques sur l'étagère deviennent la version supérieure (géante, dorée, puis arc-en-ciel). Trois crêpes identiques redeviennent un jouet.
- 40 jouets modelés (5 familles, 8 raretés), chacun en version normale et en crêpe. La collection donne un bonus d'argent, et chaque famille complétée une récompense (les jouets achetés n'y comptent pas). Un point rouge marque chaque jouet pas encore regardé et l'onglet où le trouver.
- Un jouet secret par famille, 0,1 % à la première pression, annoncé à tout le serveur. Il ne s'achète pas et sa chance ne change jamais.
- Jouet de la semaine : le même pour tout le monde, il change tout seul chaque vendredi à minuit UTC. 1 chance sur 150 par bloc neuf, garanti au plus tard au 250e bloc de la semaine, sans qu'aucun achat n'y change rien. Il trône sur un socle de la place, et la collection a sa page pour les huit premiers, qui reviennent à tour de rôle (dates : `Config.Weekly`).
- Étagères : chaque jouet porte une étiquette avec ce qu'il rapporte par seconde, bonus compris. Les grands jouets sont réduits pour tenir entre deux planches.
- Missions d'étagère : dix, une à la fois à l'écran sous les missions courtes. Chacune donne une place de plus pour toujours, gardée après un rebirth.
- Trois améliorations (puissance, vitesse, étagère de 50 places au plus, missions et pass compris). L'étagère s'agrandit en marchant sur le bouton vert du stand ; chaque place pas encore achetée est fermée par une petite porte à cadenas, qui s'ouvre à l'achat. À partir d'un certain niveau, la suite s'ouvre avec les rebirths.
- Cinq rebirths, chacun avec une nouvelle presse et une nouvelle famille. Deux familles sont ouvertes dès le départ, et la fenêtre du rebirth montre les jouets de la prochaine. Simulation sans aucun achat : un joueur parfait fait son premier rebirth vers 8 minutes et sept rebirths en 6 h environ ; un joueur moyen, vers 15 minutes, cinq rebirths en 3 h environ.
- Machine à capsules sur la place centrale : 11 familiers et 8 auras, qui augmentent l'argent gagné. Un ticket gratuit toutes les 50 pressions. Un tirage sur « Luck » relance avec deux fois plus de chance, jusqu'à cinq fois de suite, et chaque « Luck » reste affiché sur le côté. Bouton x3 pour ouvrir trois capsules d'un coup. Un doublon fait monter de niveau, puis donne de l'argent.
- Trois classements de tous les serveurs sur la place : rebirths, collection, crêpes.
- Duel de presses : deux joueurs pressent en même temps pendant 45 secondes, le meilleur jouet gardé gagne un bonus et une couronne. Personne ne perd rien.
- À plusieurs : bloc géant toutes les 10 minutes pour tout le serveur (compte à rebours, puis bouton pour y aller), presse à joueurs qui aplatit 10 secondes, vote KEEP ou PRESS devant la presse des autres (sans effet sur les chances ; une bulle avec la photo du conseiller s’affiche et le bouton conseillé clignote), échange de crêpes, bonus de 10 % par ami.
- Bataille de slime : loin de son stand, un bouton (touche Q sur ordinateur) lance une boule de slime sur le joueur que l'on regarde. Touché, il s'aplatit deux secondes puis rebondit, et ne peut plus être touché pendant quelques secondes. Personne ne perd rien, on est à l'abri sur son stand, et chacun peut couper ces batailles dans les réglages.
- J'aime ton stand : un cœur par jour et par stand visité. Le total s'affiche à côté du nom, et le stand qui en a le plus sur le serveur porte une couronne, comme son propriétaire.
- Retour : récompense quotidienne sur 7 jours (3 Jumbo le 3e, 5 Jumbo le 5e, 5 Golden le 7e), cinq cadeaux de temps de jeu par jour, un jouet du jour à trouver, gains hors ligne (au plus un quart du prix du prochain rebirth), invitation d'amis.
- Boutique : 9 passes (dont les 2 blocs, pas encore créés sur Roblox) et 7 achats, offres dans l'interface, plaques au sol sur la place, devant la machine et sur chaque stand, offre pour récupérer un jouet perdu, essai gratuit de 2 minutes de la presse automatique. Un passe acheté peut être coupé puis rallumé. Chances affichées avant tout achat qui touche au hasard.
- Tutoriel guidé d'une minute environ : le premier jouet se presse deux fois (la deuxième réussit toujours), puis le joueur choisit de le garder ou de risquer encore. La première amélioration a un gros bouton au centre, et le guide continue tout seul si le joueur l'ignore. Vient ensuite un premier tirage gratuit, puis visite de la boutique vers 5 minutes, jamais pendant le bloc géant.
- Interface pour ordinateur et téléphone, 15 langues, réglages (volume de la musique, de la presse, des récompenses et des boutons, secousses coupées au départ, batailles de slime, langue, remise à zéro de la progression en deux confirmations), nouveautés, envoi d'un avis au créateur (fenêtre de Roblox) et renvoi vers les liens de la page du jeu.
- Sur ordinateur et tablette, un bouton en haut à droite masque les boutons de l’écran (sauf pendant le guide des débutants).
- Sur téléphone, l’argent est dans la barre du haut et trois gros boutons ouvrent chacun un panneau, un seul à la fois : Menu (toutes les fenêtres, dont la liste des joueurs avec leurs rebirths et leurs jouets), Quêtes et Améliorer. Une pastille rouge compte ce qui attend derrière chaque bouton. Rien ne reste au milieu de l’écran.
- Statistiques : entonnoir du tutoriel, économie, événements.

## Images

- `node outils/icones.js` : les icônes de l'interface, sur une seule planche (`assets/icones.png`). Après un changement, renvoyer la planche sur Roblox et reporter son numéro dans `Config.IconSheet`.
- `node outils/images.js` : icône du jeu, miniatures, images des passes et des achats (`assets/roblox/`).

## En ligne

Public depuis le 27 décembre 2026 (16 ans et plus). Version 1.1.2 en ligne depuis le 30 décembre 2026 (version 25 de la place).

Reste à faire :

- Contrôler dans Studio le jouet de la semaine, écrit sans Studio : la fête quand il sort (action de test `testWeekly`), le socle et son panneau sur la place, sa page de collection et la fenêtre « Odds », sur ordinateur et téléphone.

Déjà fait le 23 décembre 2026 : 7 passes et 7 achats en vente (9 passes depuis le 28, avec les blocs Royal et Galaxy), place privée publiée (placeId 98339530932371, universeId 10793577528), description, 6 joueurs par serveur, icône et 4 miniatures, sauvegarde testée. Depuis : questionnaire de contenu rempli (note Mild), page traduite sauf en portugais.

Suivi complet : [CHECKLIST.md](CHECKLIST.md).
