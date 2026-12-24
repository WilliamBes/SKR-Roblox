# Checklist de Ferme Factory

À relire avant de publier, puis chaque semaine. Modèle commun aux jeux : `docs/checklist-jeu.md`.

Tout cocher ne garantit pas la mise en avant : Roblox classe les jeux d'après le comportement réel des joueurs.

**État au 24 décembre 2026, avant la version 1.0.0.** Une case cochée porte sa preuve, une case ouverte ce qui lui manque. « Hors de Studio » : le vrai code du jeu, joué par un moteur simulé, sans Roblox.

**Règles Roblox vérifiées le 1er décembre 2026.** Elles changent souvent : relisez les [sources](#sources) avant chaque publication.

## Comment Roblox classe un jeu

La section « Recommended for You » de l'Accueil utilise surtout ces signaux.

| Priorité | Signal |
| --- | --- |
| Majeur | Taux de clic quand le jeu est affiché |
| Majeur | Départs rapides, avant 60 s puis entre 61 et 180 s (signal négatif) |
| Majeur | Jours de jeu par joueur : jour 1, jours 2 à 7, jours 8 à 28 |
| Majeur | Temps de jeu par joueur (compté jusqu'à 60 min par jour) |
| Important | Jours joués avec des amis |
| Important | Sessions qualifiées par joueur |
| Important | Jours avec une dépense, puis Robux dépensés |

- Le classement ne mesure que les joueurs venus naturellement de cette section. Ceux venus d'une pub, d'un ami, de la recherche ou d'un réseau social aident le jeu à être repéré, sans compter dans ces signaux.
- Les signaux sont des moyennes par joueur : un petit jeu n'est pas désavantagé.
- Un mauvais départ se rattrape : les signaux portent sur une période glissante.

## 1. L'idée (avant de coder)

- [x] La boucle de jeu tient en une phrase : action, récompense, amélioration.
  *Cultiver et transformer, vendre au village, agrandir et automatiser sa ferme.*
- [x] Le joueur agit et gagne quelque chose dans la première minute.
  *Il sème et récolte tout de suite, l'XP monte à chaque geste. Première vente vers 1 min 30 (simulation).*
- [x] Le jeu donne une raison de revenir le lendemain, dans la semaine et dans le mois.
  *Série quotidienne, quêtes du jour, production pendant l'absence ; badges et classements ensuite.*
- [x] Le jeu est meilleur à plusieurs.
  *+10 % de ventes et d'XP par ami présent, bonus offerts à tout le serveur, jour de pluie commun, classements.*
- [ ] Le nom, les visuels et le contenu sont originaux : un jeu trop proche d'un autre est moins recommandé.
  *Reste : le nom anglais. Les modèles et les dessins sont faits pour le jeu.*
- [ ] Le public visé est choisi : il fixe la note de contenu et les démarches de publication.
  *Reste : le choix de Florian.*

## 2. Le jeu

### Première session

- [x] Le joueur comprend quoi faire sans lire un long texte (traînée, flèche, bouton qui clignote).
  *Traînée au sol, flèche, objectif en une ligne.*
- [x] Le tutoriel est court, récompensé et mesuré par un entonnoir (`AnalyticsService`).
  *Une étape de l'entonnoir par objectif (`StatsService.onboarding`).*
- [x] Aucune fenêtre d'achat ne s'impose à l'arrivée.
  *Seul le résumé d'absence s'ouvre, au retour.*

### Revenir

- [x] Il y a des objectifs à court, moyen et long terme.
  *Tutoriel et quêtes, bâtiments et employés, niveaux, index, titres et classements.*
- [x] La durée du contenu est mesurée (simulation) : un joueur moyen ne voit pas tout en quelques heures.
  *`outils/simulation.sh` : dernier employé à 5 h 20 de jeu ; ferme au maximum en 11 h 17 sans achat, 5 h 08 avec les quatre bonus permanents.*
- [x] Récompense quotidienne, quêtes du jour, gains hors ligne.
  *Série, quêtes, cadeaux de temps de jeu, travail des employés pendant l'absence.*
- [ ] Événements d'expérience : le joueur s'inscrit et Roblox le prévient au début.
  *Reste : à créer au lancement.*
- [ ] Notifications, avec une demande d'autorisation dans le jeu.
  *Reste : les deux messages et la clé, côté compte Roblox (à partir de 100 visites). Le code et la demande d'autorisation sont prêts.*
- [ ] Un calendrier de mises à jour existe (une par semaine au début).
  *Reste : à fixer avec Florian.*

### Jouer ensemble

- [x] Invitation d'amis, avec une récompense décrite exactement.
  *+10 % de ventes et d'XP par ami présent, 30 % au plus.*
- [x] Au moins une activité commune à tout le serveur.
  *Bonus de serveur, jour de pluie, classements.*

## 3. La technique

- [x] Serveur autoritaire : le client demande, le serveur vérifie.
  *Argent, distance, prix et niveaux vérifiés par le serveur ; 30 demandes par seconde au plus.*
- [x] Tous les nombres réglables sont dans `Config`.
  *Réglages de jeu, prix, sons, distances et durées.*
- [ ] Sauvegarde testée : jouer, quitter, revenir.
  *Reste : la refaire dans Roblox. Hors de Studio : partie rendue telle quelle au retour, sauvegarde refusée puis reprise, serveur qui ferme.*
- [x] Achats : `ProcessReceipt` ne confirme qu'après avoir donné et sauvegardé l'achat, jamais deux fois pour le même reçu.
  *Hors de Studio : chaque article acheté deux fois de suite avec le même reçu, sauvegarde en panne, joueur parti.*
- [x] Un achat est livré en entier même dans les cas limites (usine ou inventaire plein, plafond atteint).
  *Reçu arrivé avant la sauvegarde, joueur reparti, bonus déjà actif prolongé, temps de serveur non utilisé gardé pour la visite suivante.*
- [ ] Interface testée sur téléphone, tablette et ordinateur. Console seulement si la manette est gérée.
  *Reste : un vrai téléphone. Menus relus hors de Studio en 844×390, 1024×768 et 1180×820, dans plusieurs langues. Manette non gérée : ne pas cocher la console.*
- [ ] Fluide sur un téléphone modeste.
  *Reste : un vrai téléphone. Dans Studio, en vue téléphone : 55 à 60 images par seconde une fois le jeu chargé (« Optimisation finale » du plan).*
- [x] Tous les textes passent par `Lang`, dans toutes les langues du jeu.
  *15 langues, mêmes clés partout (`tests/Reglages`).*
- [x] Statistiques branchées : entonnoir, économie, événements.
  *Tutoriel, argent gagné et dépensé par article, récompenses prises. Hors de Studio : la somme des envois égale l'argent du joueur.*
- [x] `./outils/verifier.sh` affiche `OK`.
  *À chaque livraison.*

## 4. Monétisation et conformité

- [ ] Passes et developer products créés, ID dans `Config`, achats testés.
  *Reste : 11 articles à créer (3 packs, 8 bonus de serveur) et un vrai achat de chaque type. Les passes et produits d'origine ont leur numéro.*
- [x] Liste des **tirages aléatoires payants** faite. Elle comprend tout tirage payé en Robux ou avec une monnaie achetable en Robux (œufs, roues, coffres), et tout bonus payant qui modifie les chances.
  *Aucun : ni argent, ni graines, ni chances ne s'achètent en Robux.*
- [x] Tous les résultats et leurs chances en % (total 100 %) sont visibles avant l'achat, derrière un bouton portant un mot (une icône « i » seule ne suffit pas).
  *Sans objet : aucun tirage payant, aucun échange.*
- [x] Les chances affichées changent quand un bonus payant est actif.
  *Sans objet : aucun tirage payant, aucun échange.*
- [x] `PolicyService:GetPolicyInfoForPlayerAsync()` : si `ArePaidRandomItemsRestricted` est vrai, le joueur n'a accès à aucun tirage payant. Par prudence, traiter le joueur comme restreint tant que l'appel n'a pas réussi.
  *Sans objet : aucun tirage payant, aucun échange.*
- [x] En cas d'échange d'objets entre joueurs : respecter `IsPaidItemTradingAllowed`.
  *Sans objet : aucun tirage payant, aucun échange.*
- [ ] La rétention est bonne avant de travailler la monétisation.

## 5. La page du jeu

- [ ] Icône personnalisée (512×512).
- [ ] Miniature personnalisée (1920×1080). **Sans elle, aucune impression sur l'Accueil.**
- [ ] Plusieurs miniatures pour que Roblox les personnalise par joueur, toutes fidèles au jeu.
- [ ] Titre clair, sans mots répétés ni excès d'emojis.
- [ ] Description : la première phrase résume le jeu, les mots-clés utiles n'y sont pas répétés.
- [ ] Genre et sous-genre exacts.
- [ ] Aucune promesse d'argent ou de cadeau en tête du titre, de la description ou des visuels.
- [ ] Titre, description, passes et produits traduits (onglet *Localization*).

## 6. Compte et publication

### Pour les 16 ans et plus

- [ ] Compte en règle, âgé d'au moins 2 jours, avec l'âge vérifié.
- [ ] Question sur le contenu réservé aux adultes remplie.

### En plus, pour les moins de 16 ans (comptes Kids et Select)

- [ ] Identité vérifiée : estimation faciale avant 18 ans, pièce d'identité à partir de 18 ans.
- [ ] Double authentification activée.
- [ ] Questionnaire de contenu complet, y compris les tirages aléatoires. Note obtenue : Minimal ou Mild (Kids), jusqu'à Moderate (Select).
- [ ] Frais uniques remboursables de 1 000 R$ (≈ 11,50 €) par jeu, **ou** Roblox Plus / Premium actif depuis 2 mois. Lire les conditions de remboursement avant de payer : les deux pages officielles ne les décrivent pas pareil.
- [ ] Évaluation réussie : 100 parties uniques en 60 jours par des joueurs de 16 ans et plus « très engagés ». Compteur dans *Publish Settings* → *Manage Audience*.

Une revue accélérée existe (50 000 R$, ≈ 575 €). Elle ne dispense d'aucune règle.

### Réglages

- [ ] Nombre maximal de joueurs cohérent avec la carte.
- [ ] Seuls les appareils testés sont cochés.
- [ ] Réglages de test désactivés.
- [ ] Jeu public, et « Exclude from recommendations » désactivé.

## 7. Avant d'ouvrir

- [ ] Cinq personnes jouent sans aide. Observer la première minute, puis les trois premières.
- [ ] Un achat de chaque type testé.
- [ ] Optimisation : objets 3D enregistrés sur un compte Roblox, pour une entrée dans le jeu plus rapide et moins saccadée (marche à suivre dans `CLAUDE.md`). À refaire avant chaque publication où des modèles ont changé.
  *Reste : en attente, à la demande de Florian. Poser la question à l'équipe avant de publier.*
- [ ] Sauvegarde et téléphone retestés sur la version publiée.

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

## Sources

- [Discovery](https://create.roblox.com/docs/discovery) et [Discovery FAQ](https://create.roblox.com/docs/discovery-faq)
- [Publier un jeu](https://create.roblox.com/docs/production/publishing/publish-games-and-places)
- [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)
- [Note de contenu](https://create.roblox.com/docs/production/promotion/content-ratings)
- [Tirages aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items)
- [Ads Manager](https://create.roblox.com/docs/production/promotion/ads-manager)
