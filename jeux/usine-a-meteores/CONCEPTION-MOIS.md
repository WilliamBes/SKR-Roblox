# Conception : raison de revenir dans le mois

Brouillon à valider. Rien n'est codé. Objectif : un joueur qui a vu le jour et la semaine (récompense quotidienne, quêtes du jour, gains hors ligne) a encore une raison de revenir pendant 30 jours.

## Constat

- Le jour est couvert : récompense quotidienne (série de 7 jours, `Config.Daily`), 3 quêtes du jour (`Config.DailyQuests`), gains hors ligne.
- La semaine est couverte par la même série et par les rebirths, mais le 6e monde arrive maintenant après environ 7 h 30 pour un joueur moyen. Au-delà, il ne reste que les familiers dorés et l'index.
- Rien ne change d'un mois à l'autre : pas d'objectif daté, pas de rareté, pas de remise à zéro.

## Principe : une saison de 30 jours

Une saison suit le mois civil UTC. Elle apporte quatre choses, de la plus simple à la plus lourde. Chacune marche seule.

### 1. Calendrier de série sur 30 jours

- `Config.Daily.maxStreak` passe de 7 à 30. Les gains par jour restent plafonnés comme aujourd'hui.
- Jalons aux jours 7, 14, 21 et 30 : boost plus long, puis récompense spéciale au jour 30.
- Un jour de grâce par semaine : manquer un jour ne remet pas la série à zéro. Sans cela, une seule absence détruit trois semaines de progression et le joueur ne revient plus.
- Code : `RewardService` et `Regles` (logique pure, testée). Nouveau champ de sauvegarde pour les jours de grâce.

### 2. Quêtes de la semaine

- 3 quêtes par semaine, mêmes pour tous (graine = numéro de semaine), cibles environ 10 fois celles du jour.
- Un coffre par semaine terminée (minutes de revenu et boost). Les 4 semaines terminées : coffre du mois.
- Code : réutilise le moteur des quêtes du jour avec une autre graine et un autre pool. Interface : un onglet dans la fenêtre des quêtes.

### 3. Piste de saison gratuite

- Des points de saison gagnés par : quête du jour terminée, quête de semaine terminée, rebirth, minutes de jeu (plafonnées par jour).
- 10 paliers. Le dernier donne le **familier de la saison**, un familier exclusif qui reste ensuite pour toujours.
- Pourquoi cela ramène les joueurs : chaque mois a un familier à collecter, et l'index donne +2 % de gains par familier (+10 % si complet). Rater la saison laisse un trou dans l'index.
- Pas de tirage au hasard : le familier se gagne, il ne s'achète pas. La règle de `PUBLICATION.md`, section 4, ne s'applique donc pas. Si une piste payante est ajoutée plus tard, elle doit rester sans hasard.
- Code : `SeasonService` (points, paliers, remise à zéro au changement de mois), nouveau champ de sauvegarde `season = { id, points, claimed }`, une fenêtre d'interface, 15 langues via `traducteur`. Modèle 3D du familier facultatif (sans lui, une boule lumineuse).

### 4. Classement du mois

- Un panneau de plus dans `LeaderboardService` : rebirths gagnés pendant la saison. Clé du `OrderedDataStore` avec le mois (`Rebirths_2026_12`), donc remise à zéro automatique.
- Les 10 premiers reçoivent un titre affiché au-dessus du nom pendant le mois suivant.

## Ce qui ne change pas

- Serveur autoritaire : le client demande, le serveur vérifie les points, les paliers et la date.
- Tous les nombres dans `Config.Season` et `Config.Daily`.
- Mesures `AnalyticsService` : entonnoir de la piste de saison (palier atteint, jour de la série à l'abandon).
- Interface utilisable sur téléphone.

## Ordre proposé

| Étape | Contenu | Taille |
| --- | --- | --- |
| A | Calendrier de 30 jours avec jour de grâce | petite, faite |
| B | Quêtes de la semaine et coffre du mois | moyenne |
| C | Piste de saison et familier exclusif | grande |
| D | Classement du mois et titres | moyenne |

Chaque étape est un lot fusionnable seul. Après A et B, le mois est déjà couvert. C est ce qui donne un vrai rendez-vous mensuel.

## Questions ouvertes

1. Quelles étapes faire maintenant ?
2. Familier de la saison : un par mois, ou un seul pour la première saison ?
3. Faut-il une piste payante plus tard (sans hasard) ou rester entièrement gratuit ?
4. Les mises à jour de contenu (nouveau monde, nouveaux œufs) restent à planifier : la saison ne les remplace pas.
