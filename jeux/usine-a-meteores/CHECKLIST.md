# Checklist : Usine à Météores

Copie remplie de [docs/checklist-jeu.md](../../docs/checklist-jeu.md), le 1er décembre 2026. Les règles Roblox et les [sources](../../docs/checklist-jeu.md#sources) sont dans l'original.

**Une case n'est cochée que si c'est vérifié** : dans le code, avec `./outils/verifier.sh` ou la simulation, sur Roblox en lecture seule (Open Cloud), ou par un playtest dans Studio (appareils simulés, pas de vrai téléphone). Exception : une case marquée « Validé par le propriétaire » repose sur sa seule déclaration. Les autres cases portent une mention :

- **À corriger** : un problème a été trouvé.
- **À faire** : rien n'est en place.
- **À confirmer** : impossible à vérifier d'ici, ou affaire de jugement.

## Bloquant avant d'ouvrir

1. Republier la place depuis Studio : les corrections des achats, de l'interface, de l'équilibrage, de l'invitation et des traductions ne sont que dans le code, pas dans le jeu en ligne.
2. Le jeu est privé (section 6).

## 1. L'idée (avant de coder)

- [x] La boucle de jeu tient en une phrase : action, récompense, amélioration.
  - Ramasser des météores, gagner de l'argent, améliorer l'usine, puis rebirth.
- [x] Le joueur agit et gagne quelque chose dans la première minute.
  - Un météore toutes les 2,5 s, premier objectif : en ramasser 10.
- [x] Le jeu donne une raison de revenir le lendemain, dans la semaine et dans le mois.
  - **Accepté** (mois) : le jour et la semaine sont couverts (récompense quotidienne sur 30 jours avec jour de grâce, quêtes du jour, gains hors ligne). Pour le mois : seule la série de 30 jours est en place, pas de contenu daté. Accepté pour le lancement le 1er décembre 2026 : on publie d'abord, puis on décide avec les statistiques de rétention.
- [x] Le jeu est meilleur à plusieurs.
  - Bonus d'amis, météore géant, tempête.
- [x] Le nom, les visuels et le contenu sont originaux : un jeu trop proche d'un autre est moins recommandé.
  - Validé par le propriétaire le 5 décembre 2026. Une recherche web n'avait trouvé aucun jeu nommé `Meteor Factory Tycoon` (les plus proches : « Collect an Asteroid » et « Space Factory Tycoon ») ; contenu et visuels non comparés.
- [x] Le public visé est choisi : il fixe la note de contenu et les démarches de publication.
  - Tout public (5 décembre 2026) : 16 ans et plus à la sortie, moins de 16 ans dès que l'évaluation est réussie.

## 2. Le jeu

### Première session

- [x] Le joueur comprend quoi faire sans lire un long texte (traînée, flèche, bouton qui clignote).
  - Traînée vers les météores et bouton à utiliser qui clignote.
- [x] Le tutoriel est court, récompensé et mesuré par un entonnoir (`AnalyticsService`).
  - Récompensé et mesuré (vérifié). « Court » validé par le propriétaire le 5 décembre 2026 : 9 objectifs, le dernier étant le premier rebirth (environ 15 minutes).
- [x] Aucune fenêtre d'achat ne s'impose à l'arrivée.
  - La boutique ne s'ouvre que par son bouton. Seules la récompense quotidienne et les gains hors ligne s'ouvrent seuls.

### Revenir

- [x] Il y a des objectifs à court, moyen et long terme.
- [x] La durée du contenu est mesurée (simulation) : un joueur moyen ne voit pas tout en quelques heures.
  - Corrigé : `Config.Rebirth.growth` passe de 1,15 à 1,30. Le 6e et dernier monde (20 rebirths) arrive en 182 minutes pour le joueur parfait, soit environ 7 h 30 pour un joueur moyen (x2,5). Le premier rebirth ne change pas (5,8 minutes).
  - Le mois reste couvert seulement par de nouvelles mises à jour (voir « Le jeu donne une raison de revenir »).
- [x] Récompense quotidienne, quêtes du jour, gains hors ligne.
  - Les quêtes du jour apparaissent après le tutoriel.
- [ ] Événements d'expérience : le joueur s'inscrit et Roblox le prévient au début.
  - **À faire**.
- [ ] Notifications, avec une demande d'autorisation dans le jeu.
  - **À faire** : le code est prêt, mais les 3 ID de `Config.Notifications.templates` sont à `0`, donc aucun rappel ne part. Étapes dans `PUBLICATION.md`, section 4 bis (jeu public et au moins 100 visites).
- [ ] Un calendrier de mises à jour existe (une par semaine au début).
  - **À faire**, d'autant que la description promet « Updates every week! ».

### Jouer ensemble

- [x] Invitation d'amis, avec une récompense décrite exactement.
  - Corrigé : le message de la fenêtre d'invitation donne la récompense (10 minutes de revenus et un boost, 5 invitations par jour au maximum), dans les 15 langues. Longueur du message acceptée par Roblox non vérifiée en jeu.
  - À confirmer : la bannière *Referral Rewards*.
- [x] Au moins une activité commune à tout le serveur.
  - Météore géant et tempête de météores.

## 3. La technique

- [x] Serveur autoritaire : le client demande, le serveur vérifie.
  - Améliorations, rebirth, œufs, équipe, fusion, codes, cadeaux et météore géant sont vérifiés côté serveur, avec une limite anti-spam.
- [x] Tous les nombres réglables sont dans `Config`.
  - Corrigé : minimum de la Pluie d'argent, délais du ramassage auto et de la pluie, limite d'actions par seconde.
- [x] Sauvegarde testée : jouer, quitter, revenir.
  - Dans Studio, avec `infiniteCash = false` le temps du test : l'Aimant acheté et l'argent sont revenus après sortie et retour.
- [x] Achats : `ProcessReceipt` ne confirme qu'après avoir donné et sauvegardé l'achat, jamais deux fois pour le même reçu.
  - Corrigé : `saveNow` renvoie la réussite, `Regles.processReceipt` (testée) décide de la confirmation.
- [x] Un achat est livré en entier même dans les cas limites (usine ou inventaire plein, plafond atteint).
  - Corrigé : le reçu attend l'usine du joueur (30 s au plus) et les météores achetés survivent à un rebirth (vérifié en jeu). Le cas d'une sauvegarde en échec est couvert par le test, pas rejoué en jeu.
  - Inchangé : un météore acheté non ramassé disparaît après 25 s, et la pluie s'arrête si le joueur part.
- [ ] Interface testée sur téléphone, tablette et ordinateur. Console seulement si la manette est gérée.
  - **À confirmer** sur un vrai appareil. Testé au simulateur (Galaxy A06 en paysage et en portrait, iPad A16, ordinateur), HUD correct partout après corrections :
    - « Combo » et boost passent derrière les fenêtres ;
    - l'annonce légendaire tient en portrait ;
    - cibles tactiles sur le Galaxy A06 : Codes et Inviter 48×56 (avant 42×26), x1, x10 et MAX 47×30 (47×18), carte d'amélioration entière 152×33 (52×24), croix 40×38 (28×27).
  - Faux constat retiré : « Needs 8 rebirths » n'était pas coupé, seulement mal rendu en petite taille.
- [ ] Fluide sur un téléphone modeste.
  - **À confirmer** sur un vrai appareil. La scène est légère (335 parts, 76 meshes, 32 lumières, relevé client), mais les images par seconde d'un téléphone ne se mesurent pas dans Studio.
- [x] Tous les textes passent par `Lang`, dans toutes les langues du jeu.
  - Corrigé : les 12 noms de familiers manquants sont ajoutés dans 13 langues. Les traductions japonaise, coréenne, thaï et vietnamienne sont à relire par une personne qui parle la langue.
- [x] Statistiques branchées : entonnoir, économie, événements.
- [x] `./outils/verifier.sh` affiche `OK`.

## 4. Monétisation et conformité

- [ ] Passes et developer products créés, ID dans `Config`, achats testés.
  - **À faire** (passes) : les 3 passes (199, 149 et 249 R$, soit environ 2,29 €, 1,71 € et 2,86 €) et les 3 produits (29, 49 et 79 R$, soit environ 0,33 €, 0,56 € et 0,91 €) sont en vente, avec les bons ID.
  - Les 3 produits ont été achetés en mode test dans Studio (sans débit). Le Boost et la Pluie de météores ont été vus livrés ; pour la Pluie d'argent, seul le message d'achat réussi a été vu (argent illimité).
  - Les passes sont à tester avec un autre compte : celui du créateur les possède déjà.
- [x] Liste des **tirages aléatoires payants** faite. Elle comprend tout tirage payé en Robux ou avec une monnaie achetable en Robux (œufs, roues, coffres), et tout bonus payant qui modifie les chances.
  - `PUBLICATION.md`, section 4.
- [x] Tous les résultats et leurs chances en % (total 100 %) sont visibles avant l'achat, derrière un bouton portant un mot (une icône « i » seule ne suffit pas).
  - Bouton « Chances » dans la boutique ; chances affichées sur chaque carte d'œuf.
- [x] Les chances affichées changent quand un bonus payant est actif.
  - La fenêtre montre les chances avec et sans Météores chanceux.
- [x] `PolicyService:GetPolicyInfoForPlayerAsync()` : si `ArePaidRandomItemsRestricted` est vrai, le joueur n'a accès à aucun tirage payant. Par prudence, traiter le joueur comme restreint tant que l'appel n'a pas réussi.
- [x] En cas d'échange d'objets entre joueurs : respecter `IsPaidItemTradingAllowed`.
  - Sans objet : aucun échange.
- [ ] La rétention est bonne avant de travailler la monétisation.
  - **À confirmer** : aucune donnée, le jeu est privé.

Descriptions en ligne mises à jour : chances et « Not available in some regions. » sur les 3 produits et les 2 passes concernés, en anglais. La mention régionale est aussi dans les 14 autres langues des 2 passes et, depuis le 5 décembre 2026, des 3 produits (Open Cloud). Le détail des chances de la Pluie de météores n'est décrit qu'en anglais ; en jeu, le bouton « Chances » les affiche.

## 5. La page du jeu

- [x] Icône personnalisée (512×512).
  - En ligne et approuvée.
- [x] Miniature personnalisée (1920×1080). **Sans elle, aucune impression sur l'Accueil.**
  - 3 miniatures d'Accueil approuvées et actives, et les mêmes 3 sur la page du jeu.
- [x] Plusieurs miniatures pour que Roblox les personnalise par joueur, toutes fidèles au jeu.
  - Accepté en l'état le 1er décembre 2026 : pas de configuration de personnalisation, et les images de `assets/` (îles flottantes, arbres, grande usine, bras robot) ne montrent pas la vue aérienne réelle du jeu (cratère sombre, 6 parcelles plates). À reprendre si les statistiques d'Accueil sont faibles.
- [x] Titre clair, sans mots répétés ni excès d'emojis.
  - `Meteor Factory Tycoon`.
- [x] Description : la première phrase résume le jeu, les mots-clés utiles n'y sont pas répétés.
- [x] Genre et sous-genre exacts.
  - Validé par le propriétaire le 5 décembre 2026 : Tycoon était prévu. Illisible par l'API tant que le jeu est privé.
- [x] Aucune promesse d'argent ou de cadeau en tête du titre, de la description ou des visuels.
  - Le code `LAUNCH` n'est cité qu'en fin de description.
- [x] Titre, description, passes et produits traduits (onglet *Localization*).
  - Validé par le propriétaire le 5 décembre 2026. Les 15 langues sont ajoutées. Passes et produits sont traduits dans les 14 langues (lu par l'API). Titre et description du jeu : vérifiés en français seulement (5 décembre 2026, titre `Meteor Factory Tycoon`). Le 6 décembre 2026, les descriptions des 14 langues ont été relues par l'API : seule la version française traduisait le code (`LANCEMENT`), remis à `LAUNCH` comme dans les autres langues. Les titres des 13 autres langues ne sont pas relus.

## 6. Compte et publication

### Pour les 16 ans et plus

- [x] Compte en règle, âgé d'au moins 2 jours, avec l'âge vérifié.
  - Le compte date de 2019 et son identité est vérifiée. Absence de sanction validée par le propriétaire le 5 décembre 2026 (illisible par l'API).
- [x] Question sur le contenu réservé aux adultes remplie.
  - Validé par le propriétaire le 5 décembre 2026.

### En plus, pour les moins de 16 ans (comptes Kids et Select)

- [x] Identité vérifiée : estimation faciale avant 18 ans, pièce d'identité à partir de 18 ans.
  - `idVerified` vaut `true` sur le compte.
- [x] Double authentification activée.
  - Validé par le propriétaire le 5 décembre 2026.
- [x] Questionnaire de contenu complet, y compris les tirages aléatoires. Note obtenue : Minimal ou Mild (Kids), jusqu'à Moderate (Select).
  - Validé par le propriétaire le 6 décembre 2026 : questionnaire rempli. La note obtenue n'a pas été relue (le 5 décembre, Roblox renvoyait encore `AGE_RATING_UNSPECIFIED`) : à confirmer dans le Creator Dashboard, car elle décide si les moins de 16 ans peuvent jouer.
- [ ] Frais uniques remboursables de 1 000 R$ (≈ 11,50 €) par jeu, **ou** Roblox Plus / Premium actif depuis 2 mois. Lire les conditions de remboursement avant de payer : les deux pages officielles ne les décrivent pas pareil.
  - **À confirmer** : le compte ne semble pas avoir Roblox Plus (la fenêtre d'achat le propose).
- [ ] Évaluation réussie : 100 parties uniques en 60 jours par des joueurs de 16 ans et plus « très engagés ». Compteur dans *Publish Settings* → *Manage Audience*.
  - **À faire** : après publication.

Une revue accélérée existe (50 000 R$, ≈ 575 €). Elle ne dispense d'aucune règle.

### Réglages

- [x] Nombre maximal de joueurs cohérent avec la carte.
  - 6 joueurs sur Roblox, pour 6 usines.
- [x] Seuls les appareils testés sont cochés.
  - Corrigé le 1er décembre 2026 par Open Cloud : `vrEnabled` vaut `false`. Restent cochés : ordinateur, téléphone, tablette.
- [x] Réglages de test désactivés.
  - Corrigé : `infiniteCash = false` dans `Config.luau`.
- [ ] Jeu public, et « Exclude from recommendations » désactivé.
  - **À faire** : le jeu est privé. Le second réglage est à confirmer.

## 7. Avant d'ouvrir

- [ ] Cinq personnes jouent sans aide. Observer la première minute, puis les trois premières.
  - **À faire**.
- [ ] Un achat de chaque type testé.
  - **À faire**.
- [ ] Sauvegarde et téléphone retestés sur la version publiée.
  - **À faire**.

## 8. Lancement

- [ ] Premiers joueurs de 16 ans et plus : amis, communauté (groupe Roblox, Discord), clips courts.
- [ ] Petite campagne *Sponsored* pour mesurer le coût d'un joueur. Paiement par carte (18 ans et plus) ou en crédits publicitaires achetés en Robux (13 ans et plus).
- [ ] Événement de lancement avec inscription.

## 9. Chaque semaine

- [ ] Lire *Analytics* → *Acquisition* → *Home Recommendations*.
- [ ] Corriger d'abord le signal majeur le plus faible.
- [ ] Publier la mise à jour avant le week-end : le trafic culmine souvent le samedi.
- [ ] Vérifier qu'aucune bannière de qualité n'apparaît dans le Creator Dashboard.
- [ ] Suivre l'évaluation tant qu'elle n'est pas réussie.

## Hors checklist

- Les 9 badges ont leur ID dans `Config.Badges`. Leur attribution réelle reste à vérifier sur le jeu publié.
- Le compte du créateur possède les 3 passes : ses playtests ne reflètent pas le rythme d'un nouveau joueur.
