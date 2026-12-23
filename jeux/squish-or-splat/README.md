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
- Trois améliorations (puissance, vitesse, étagère) et cinq rebirths, chacun avec une nouvelle presse et une nouvelle famille. Simulation d'un joueur parfait : premier rebirth vers 9 minutes, les cinq en 3 h 30 environ.
- À plusieurs : bloc géant toutes les 10 minutes pour tout le serveur, presse à joueurs qui aplatit 10 secondes, vote KEEP ou PRESS devant la presse des autres (sans effet sur les chances), échange de crêpes, bonus de 10 % par ami.
- Retour : récompense quotidienne sur 7 jours, gains hors ligne, invitation d'amis.
- Boutique : 6 passes et 3 achats, offres dans l'interface, essai gratuit de 2 minutes de la presse automatique. Chances affichées avant tout achat qui touche au hasard.
- Tutoriel guidé d'une minute environ, puis visite de la boutique vers 3 minutes.
- Interface pour ordinateur et téléphone, 15 langues, réglages (musique, sons, secousses, langue), nouveautés.
- Statistiques : entonnoir du tutoriel, économie, événements.

## Reste à faire avant la mise en ligne

- Créer la place et les articles Robux, puis reporter leurs identifiants dans `Config` (à 0 pour l'instant, donc pas en vente).
- Icône, miniatures, questionnaire de contenu (déclarer les tirages aléatoires payants).

Suivi complet : [CHECKLIST.md](CHECKLIST.md).
