# Squish or Splat

Choisis un bloc surprise, écrase-le sous ta presse, découvre le jouet. Garde-le, ou presse encore pour un jouet plus rare, au risque qu'il finisse en crêpe.

## Lancer le jeu

1. À la racine du dépôt : `rojo serve jeux/squish-or-splat/default.project.json`.
2. Dans Roblox Studio, ouvrir la place du jeu (ou une place vide), puis « Connect » dans l'extension Rojo.
3. Appuyer sur Play.

Réglages de la place, une fois : 6 joueurs par serveur, « Studio Access to API Services » activé pour tester la sauvegarde.

## Ce qui est fait

- La boucle : trois blocs au choix (Gelée, Riche, Bulle, et un bloc spécial le week-end), jusqu'à quatre pressions (100, 75, 60 puis 45 %). Une réussite monte d'une rareté et double le gain. Un échec donne une crêpe, qui rapporte quatre fois moins.
- 40 jouets modelés (5 familles, 8 raretés), chacun en version normale et en crêpe. La collection donne un bonus d'argent.
- Étagères : chaque jouet porte une étiquette avec ce qu'il rapporte par seconde, bonus compris. Les grands jouets sont réduits pour tenir entre deux planches.
- Trois améliorations (puissance, vitesse, étagère) et cinq rebirths, chacun avec une nouvelle presse et une nouvelle famille. Simulation d'un joueur parfait : premier rebirth vers 9 minutes, sept rebirths en 3 h environ sans aucun achat.
- Machine à capsules sur la place centrale : 11 familiers et 8 auras, qui augmentent l'argent gagné. Un ticket gratuit toutes les 25 pressions. Un tirage sur « Luck » relance avec deux fois plus de chance, jusqu'à cinq fois de suite. Un doublon fait monter de niveau, puis donne de l'argent.
- Trois classements de tous les serveurs sur la place : rebirths, collection, crêpes.
- À plusieurs : bloc géant toutes les 10 minutes pour tout le serveur, presse à joueurs qui aplatit 10 secondes, vote KEEP ou PRESS devant la presse des autres (sans effet sur les chances), échange de crêpes, bonus de 10 % par ami.
- Retour : récompense quotidienne sur 7 jours, gains hors ligne, invitation d'amis.
- Boutique : 7 passes et 7 achats, offres dans l'interface, plaques au sol sur la place, devant la machine et sur chaque stand, offre pour récupérer un jouet perdu, essai gratuit de 2 minutes de la presse automatique. Chances affichées avant tout achat qui touche au hasard.
- Tutoriel guidé d'une minute environ, puis visite de la boutique vers 3 minutes.
- Interface pour ordinateur et téléphone, 15 langues, réglages (musique, sons, secousses, langue), nouveautés.
- Statistiques : entonnoir du tutoriel, économie, événements.

## Images

- `node outils/icones.js` : les icônes de l'interface, sur une seule planche (`assets/icones.png`). Après un changement, renvoyer la planche sur Roblox et reporter son numéro dans `Config.IconSheet`.
- `node outils/images.js` : icône du jeu, miniatures, images des passes et des achats (`assets/roblox/`).

## Reste à faire avant la mise en ligne

- Faire valider les prix, puis mettre en vente les 7 passes et les 7 achats (créés hors vente, identifiants dans `Config`).
- Remplir le questionnaire de contenu en déclarant les tirages aléatoires payants, puis rendre le jeu public.

Déjà fait le 23 décembre 2026 : place privée publiée (placeId 98339530932371, universeId 10793577528), description, 6 joueurs par serveur, icône et 4 miniatures, sauvegarde testée.

Suivi complet : [CHECKLIST.md](CHECKLIST.md).
