# Ferme Factory

Nom de travail. Un jeu de gestion de ferme : produire à la main, vendre, acheter l'automatisation, enchaîner sur la production suivante.

- Spécifications : [specifications.md](specifications.md)
- Plan et avancement : [plan-implementation.md](plan-implementation.md)

## Lancer le jeu

1. Dans un terminal, à la racine du dépôt : `rojo serve jeux/ferme-factory/default.project.json`.
2. Dans Roblox Studio, ouvrir la place du jeu (ou une place vide), puis cliquer sur « Connect » dans l'extension Rojo.
3. Appuyer sur Play.

Réglages de la place à faire une fois : 4 joueurs maximum par serveur, et « Studio Access to API Services » activé pour tester la sauvegarde.

## Ce qui est fait

- Socle : sauvegarde des joueurs et communication entre le serveur et l'écran du joueur.
- Règles du jeu (raretés, recettes, caisses, prix, niveaux, production hors ligne), testées, et simulation d'équilibrage (`outils/simulation.sh`) : première vente vers 1 min 35, fermier vers 20 min, boulangerie automatisée vers 4 h.
- Carte : village avec fontaine, marchand et tableau des prix, forêts, chemins et quatre fermes. Chaque joueur reçoit une ferme abandonnée (ruines et friches), avec son nom au portail, et un bouton « My farm » pour y revenir.

Pas encore jouable : on peut se promener, mais pas cultiver ni vendre.
