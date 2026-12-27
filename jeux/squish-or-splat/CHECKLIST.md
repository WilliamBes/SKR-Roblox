# Checklist d'un jeu Roblox

À relire pour chaque jeu : avant de le concevoir, avant de le publier, puis chaque semaine. Pour suivre un jeu, copiez ce fichier dans `jeux/<jeu>/CHECKLIST.md` et cochez la copie.

Suivi de Squish or Splat. Tout cocher ne garantit pas la mise en avant : Roblox classe les jeux d'après le comportement réel des joueurs.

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
- [x] Le joueur agit et gagne quelque chose dans la première minute.
- [x] Le jeu donne une raison de revenir le lendemain, dans la semaine et dans le mois.
- [x] Le jeu est meilleur à plusieurs.
- [x] Le nom, les visuels et le contenu sont originaux : un jeu trop proche d'un autre est moins recommandé.
- [x] Le public visé est choisi : il fixe la note de contenu et les démarches de publication.

## 2. Le jeu

### Première session

- [x] Le joueur comprend quoi faire sans lire un long texte (traînée, flèche, bouton qui clignote).
- [x] Le tutoriel est court, récompensé et mesuré par un entonnoir (`AnalyticsService`).
- [x] Aucune fenêtre d'achat ne s'impose à l'arrivée.

### Revenir

- [x] Il y a des objectifs à court, moyen et long terme.
- [x] La durée du contenu est mesurée (simulation) : un joueur moyen ne voit pas tout en quelques heures.
- [x] Récompense quotidienne, quêtes du jour, gains hors ligne.
- [ ] Événements d'expérience : le joueur s'inscrit et Roblox le prévient au début.
- [ ] Notifications, avec une demande d'autorisation dans le jeu.
- [ ] Un calendrier de mises à jour existe (une par semaine au début).

### Jouer ensemble

- [x] Invitation d'amis, avec une récompense décrite exactement.
- [x] Au moins une activité commune à tout le serveur.

## 3. La technique

- [x] Serveur autoritaire : le client demande, le serveur vérifie.
- [x] Tous les nombres réglables sont dans `Config`.
- [x] Sauvegarde testée : jouer, quitter, revenir.
- [x] Achats : `ProcessReceipt` ne confirme qu'après avoir donné et sauvegardé l'achat, jamais deux fois pour le même reçu.
- [x] Un achat est livré en entier même dans les cas limites (usine ou inventaire plein, plafond atteint).
- [ ] Interface testée sur téléphone, tablette et ordinateur. Console seulement si la manette est gérée.
- [ ] Fluide sur un téléphone modeste.
- [x] Tous les textes passent par `Lang`, dans toutes les langues du jeu.
- [x] Statistiques branchées : entonnoir, économie, événements.
- [x] `./outils/verifier.sh` affiche `OK`.

## 4. Monétisation et conformité

- [ ] Passes et developer products créés, ID dans `Config`, achats testés. En vente depuis le 23 décembre 2026. Numéros, noms et prix des 14 articles contrôlés le 27 décembre 2026. Achat simulé de 3 tirages dans Studio le même jour : donné une seule fois et sauvegardé.
- [x] Liste des **tirages aléatoires payants** faite. Elle comprend tout tirage payé en Robux ou avec une monnaie achetable en Robux (œufs, roues, coffres), et tout bonus payant qui modifie les chances.
- [x] Tous les résultats et leurs chances en % (total 100 %) sont visibles avant l'achat, derrière un bouton portant un mot (une icône « i » seule ne suffit pas).
- [x] Les chances affichées changent quand un bonus payant est actif.
- [x] `PolicyService:GetPolicyInfoForPlayerAsync()` : si `ArePaidRandomItemsRestricted` est vrai, le joueur n'a accès à aucun tirage payant. Par prudence, traiter le joueur comme restreint tant que l'appel n'a pas réussi.
- [x] En cas d'échange d'objets entre joueurs : respecter `IsPaidItemTradingAllowed`.
- [ ] La rétention est bonne avant de travailler la monétisation.

## 5. La page du jeu

- [x] Icône personnalisée (512×512).
- [x] Miniature personnalisée (1920×1080). **Sans elle, aucune impression sur l'Accueil.**
- [x] Plusieurs miniatures pour que Roblox les personnalise par joueur, toutes fidèles au jeu. Cinq actives sur l'Accueil depuis le 27 décembre 2026.
- [ ] Vidéo de la page envoyée et acceptée par Roblox. Envoyée le 27 décembre 2026, en examen.
- [x] Titre clair, sans mots répétés ni excès d'emojis.
- [x] Description : la première phrase résume le jeu, les mots-clés utiles n'y sont pas répétés.
- [x] Genre et sous-genre exacts. Choix et textes de la page : `PUBLICATION.md`.
- [x] Aucune promesse d'argent ou de cadeau en tête du titre, de la description ou des visuels.
- [ ] Titre, description, passes et produits traduits (onglet *Localization*). Il manque le portugais, refusé par le filtre de texte.

## 6. Compte et publication

### Pour les 16 ans et plus

- [ ] Compte en règle, âgé d'au moins 2 jours, avec l'âge vérifié.
- [x] Question sur le contenu réservé aux adultes remplie.

### En plus, pour les moins de 16 ans (comptes Kids et Select)

- [x] Identité vérifiée : estimation faciale avant 18 ans, pièce d'identité à partir de 18 ans.
- [x] Double authentification activée.
- [x] Questionnaire de contenu complet, y compris les tirages aléatoires. Note obtenue : Minimal ou Mild (Kids), jusqu'à Moderate (Select).
- [ ] Frais uniques remboursables de 1 000 R$ (≈ 11,50 €) par jeu, **ou** Roblox Plus / Premium actif depuis 2 mois. Lire les conditions de remboursement avant de payer : les deux pages officielles ne les décrivent pas pareil.
- [ ] Évaluation réussie : 100 parties uniques en 60 jours par des joueurs de 16 ans et plus « très engagés ». Compteur dans *Publish Settings* → *Manage Audience*.

Une revue accélérée existe (50 000 R$, ≈ 575 €). Elle ne dispense d'aucune règle.

### Réglages

- [x] Nombre maximal de joueurs cohérent avec la carte.
- [ ] Seuls les appareils testés sont cochés.
- [x] Réglages de test désactivés.
- [ ] Jeu public (fait le 27 décembre 2026, ouvert aux 16 ans et plus), et « Exclude from recommendations » désactivé (à contrôler).

## 7. Avant d'ouvrir

- [ ] Cinq personnes jouent sans aide. Observer la première minute, puis les trois premières.
- [ ] Un achat de chaque type testé. Achat consommable essayé dans Studio ; celui d'un passe ne peut pas l'être avec le compte créateur, qui les possède tous.
- [ ] Sauvegarde et téléphone retestés sur la version publiée.

## 8. Lancement

- [ ] Premiers joueurs de 16 ans et plus : amis, communauté (groupe Roblox, Discord), clips courts.
- [x] Petite campagne *Sponsored* pour mesurer le coût d'un joueur, prévue du 28 décembre 2026 au 6 janvier 2027 ([PUBLICATION.md](PUBLICATION.md)). Paiement par carte (18 ans et plus) ou en crédits publicitaires achetés en Robux (13 ans et plus).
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
