# Checklist : Usine à Météores

Copie remplie de [docs/checklist-jeu.md](../../docs/checklist-jeu.md), le 1er décembre 2026. Les règles Roblox et les [sources](../../docs/checklist-jeu.md#sources) sont dans l'original.

**Une case n'est cochée que si c'est vérifié** : dans le code, avec `./outils/verifier.sh` ou la simulation, sur Roblox en lecture seule (Open Cloud), ou par un playtest dans Studio (appareils simulés, pas de vrai téléphone). Les autres cases portent une mention :

- **À corriger** : un problème a été trouvé.
- **À faire** : rien n'est en place.
- **À confirmer** : impossible à vérifier d'ici, ou affaire de jugement.

## Bloquant avant d'ouvrir

1. Un achat peut être confirmé sans avoir été sauvegardé (section 3).
2. Une Pluie de météores achetée peut être perdue en partie ou en entier (section 3).
3. `Config.Studio.infiniteCash = true` est encore actif (section 6).
4. Le jeu est privé et n'a pas encore de note de contenu (section 6).
5. La VR est cochée sans avoir été testée (section 6).
6. Les descriptions des passes et des produits n'annoncent ni les chances ni les régions exclues (section 4).

## 1. L'idée (avant de coder)

- [x] La boucle de jeu tient en une phrase : action, récompense, amélioration.
  - Ramasser des météores, gagner de l'argent, améliorer l'usine, puis rebirth.
- [x] Le joueur agit et gagne quelque chose dans la première minute.
  - Un météore toutes les 2,5 s, premier objectif : en ramasser 10.
- [ ] Le jeu donne une raison de revenir le lendemain, dans la semaine et dans le mois.
  - **À corriger** (mois) : le jour et la semaine sont couverts (récompense quotidienne sur 7 jours, quêtes du jour, gains hors ligne). Au-delà, le contenu s'épuise (voir « Revenir ») et aucune mise à jour n'est planifiée.
- [x] Le jeu est meilleur à plusieurs.
  - Bonus d'amis, météore géant, tempête.
- [ ] Le nom, les visuels et le contenu sont originaux : un jeu trop proche d'un autre est moins recommandé.
  - **À confirmer** : une recherche web n'a trouvé aucun jeu nommé `Meteor Factory Tycoon`. Les plus proches : « Collect an Asteroid » et « Space Factory Tycoon ». Contenu et visuels non comparés.
- [ ] Le public visé est choisi : il fixe la note de contenu et les démarches de publication.
  - **À confirmer** : 16 ans et plus seulement, ou aussi les moins de 16 ans ?

## 2. Le jeu

### Première session

- [x] Le joueur comprend quoi faire sans lire un long texte (traînée, flèche, bouton qui clignote).
  - Traînée vers les météores et bouton à utiliser qui clignote.
- [ ] Le tutoriel est court, récompensé et mesuré par un entonnoir (`AnalyticsService`).
  - **À confirmer** (« court ») : récompensé et mesuré, mais 9 objectifs, le dernier étant le premier rebirth (environ 15 minutes).
- [x] Aucune fenêtre d'achat ne s'impose à l'arrivée.
  - La boutique ne s'ouvre que par son bouton. Seules la récompense quotidienne et les gains hors ligne s'ouvrent seuls.

### Revenir

- [x] Il y a des objectifs à court, moyen et long terme.
- [ ] La durée du contenu est mesurée (simulation) : un joueur moyen ne voit pas tout en quelques heures.
  - **À corriger** : mesurée, mais courte. Le 6e et dernier monde (20 rebirths) arrive en 75 minutes pour le joueur parfait, soit environ 3 heures pour un joueur moyen (x2,5). Le 24e rebirth : 99 minutes, environ 4 heures.
- [x] Récompense quotidienne, quêtes du jour, gains hors ligne.
  - Les quêtes du jour apparaissent après le tutoriel.
- [ ] Événements d'expérience : le joueur s'inscrit et Roblox le prévient au début.
  - **À faire**.
- [ ] Notifications, avec une demande d'autorisation dans le jeu.
  - **À faire** : aucun code pour cela.
- [ ] Un calendrier de mises à jour existe (une par semaine au début).
  - **À faire**, d'autant que la description promet « Updates every week! ».

### Jouer ensemble

- [ ] Invitation d'amis, avec une récompense décrite exactement.
  - **À corriger** : bouton et récompense codés, mais le joueur ne voit la récompense nulle part avant d'inviter. La bannière *Referral Rewards* est à confirmer.
- [x] Au moins une activité commune à tout le serveur.
  - Météore géant et tempête de météores.

## 3. La technique

- [x] Serveur autoritaire : le client demande, le serveur vérifie.
  - Améliorations, rebirth, œufs, équipe, fusion, codes, cadeaux et météore géant sont vérifiés côté serveur, avec une limite anti-spam.
- [ ] Tous les nombres réglables sont dans `Config`.
  - **À corriger** : minimum de 1 000 $ de la Pluie d'argent (`ShopService.luau:18`), délais de 0,4 s et 0,12 s (`MeteorService.luau:146` et `:166`), limite de 15 actions par seconde (`EconomyService.luau:246`).
- [x] Sauvegarde testée : jouer, quitter, revenir.
  - Dans Studio, avec `infiniteCash = false` le temps du test : l'Aimant acheté et l'argent sont revenus après sortie et retour.
- [ ] Achats : `ProcessReceipt` ne confirme qu'après avoir donné et sauvegardé l'achat, jamais deux fois pour le même reçu.
  - **À corriger** : `PlayerData:saveNow` ne dit pas si la sauvegarde a réussi (`commun/server/PlayerData.luau:157`). `ShopService` confirme donc l'achat même après un échec (`ShopService.luau:57-58`). Lu dans le code, non reproduit.
- [ ] Un achat est livré en entier même dans les cas limites (usine ou inventaire plein, plafond atteint).
  - **À corriger** : l'usine pleine est gérée, mais pas ces deux cas, lus dans le code et non reproduits.
    - Un reçu traité entre le chargement des données et l'attribution de l'usine ne fait rien tomber, et l'achat est confirmé (`MeteorService.luau:159-162`).
    - Un rebirth pendant la Pluie de météores détruit ceux qui sont au sol (`EconomyService.luau:201`).
  - À noter aussi : un météore acheté non ramassé disparaît après 25 s.
- [ ] Interface testée sur téléphone, tablette et ordinateur. Console seulement si la manette est gérée.
  - **À corriger** : testé au simulateur (Galaxy A06 en paysage et en portrait, iPad A16, ordinateur). Tablette et ordinateur : HUD correct. Téléphone :
    - le texte « Combo » passe par-dessus le titre des fenêtres ;
    - « Needs 8 rebirths » est coupé en plein mot sur le bouton de l'œuf Galaxie ;
    - en portrait, l'annonce d'un météore légendaire dépasse de l'écran ;
    - petites cibles tactiles : Codes et Inviter (42×26), x1, x10 et MAX (47×18), achat d'amélioration (52×24).
- [ ] Fluide sur un téléphone modeste.
  - **À confirmer** sur un vrai appareil. La scène est légère (335 parts, 76 meshes, 32 lumières, relevé client), mais les images par seconde d'un téléphone ne se mesurent pas dans Studio.
- [ ] Tous les textes passent par `Lang`, dans toutes les langues du jeu.
  - **À corriger** ou à accepter : les 16 noms de familiers (`pet_*`) manquent dans 13 langues, qui affichent l'anglais. Les autres des 171 clés sont complètes.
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

**À corriger en plus** : les textes prévus dans `PUBLICATION.md` (section 4) ne sont pas dans les descriptions en ligne. Météores chanceux dit seulement « 3x more rare meteors and better. », et aucune description ne mentionne « Not available in some regions. ».

## 5. La page du jeu

- [x] Icône personnalisée (512×512).
  - En ligne et approuvée.
- [x] Miniature personnalisée (1920×1080). **Sans elle, aucune impression sur l'Accueil.**
  - 3 miniatures d'Accueil approuvées et actives. La liste des miniatures de la **page du jeu** est vide : à ajouter.
- [ ] Plusieurs miniatures pour que Roblox les personnalise par joueur, toutes fidèles au jeu.
  - **À corriger** : aucune configuration de personnalisation n'est active.
  - **À corriger** (fidélité) : les images de `assets/` montrent des îles flottantes, des arbres, une grande usine et un bras robot. La vue aérienne du jeu montre un cratère sombre avec 6 parcelles plates autour d'un météore.
- [x] Titre clair, sans mots répétés ni excès d'emojis.
  - `Meteor Factory Tycoon`.
- [x] Description : la première phrase résume le jeu, les mots-clés utiles n'y sont pas répétés.
- [ ] Genre et sous-genre exacts.
  - **À confirmer** : Tycoon est prévu. Illisible par l'API tant que le jeu est privé.
- [x] Aucune promesse d'argent ou de cadeau en tête du titre, de la description ou des visuels.
  - Le code `LAUNCH` n'est cité qu'en fin de description.
- [ ] Titre, description, passes et produits traduits (onglet *Localization*).
  - **À confirmer** : les 15 langues sont ajoutées et la traduction automatique est désactivée partout. Le français est en place (titre, description, passes ; noms de produits dans la fenêtre d'achat). Les autres langues n'ont pas pu être lues. Le titre français « Magnat de l'usine de météorites » est maladroit.

## 6. Compte et publication

### Pour les 16 ans et plus

- [ ] Compte en règle, âgé d'au moins 2 jours, avec l'âge vérifié.
  - **À confirmer** (« en règle » seulement) : le compte date de 2019 et son identité est vérifiée. Les sanctions éventuelles ne sont pas lisibles par l'API.
- [ ] Question sur le contenu réservé aux adultes remplie.
  - **À confirmer**.

### En plus, pour les moins de 16 ans (comptes Kids et Select)

- [x] Identité vérifiée : estimation faciale avant 18 ans, pièce d'identité à partir de 18 ans.
  - `idVerified` vaut `true` sur le compte.
- [ ] Double authentification activée.
  - **À confirmer**.
- [ ] Questionnaire de contenu complet, y compris les tirages aléatoires. Note obtenue : Minimal ou Mild (Kids), jusqu'à Moderate (Select).
  - **À faire** : Roblox renvoie `AGE_RATING_UNSPECIFIED`.
- [ ] Frais uniques remboursables de 1 000 R$ (≈ 11,50 €) par jeu, **ou** Roblox Plus / Premium actif depuis 2 mois. Lire les conditions de remboursement avant de payer : les deux pages officielles ne les décrivent pas pareil.
  - **À confirmer** : le compte ne semble pas avoir Roblox Plus (la fenêtre d'achat le propose).
- [ ] Évaluation réussie : 100 parties uniques en 60 jours par des joueurs de 16 ans et plus « très engagés ». Compteur dans *Publish Settings* → *Manage Audience*.
  - **À faire** : après publication.

Une revue accélérée existe (50 000 R$, ≈ 575 €). Elle ne dispense d'aucune règle.

### Réglages

- [x] Nombre maximal de joueurs cohérent avec la carte.
  - 6 joueurs sur Roblox, pour 6 usines.
- [ ] Seuls les appareils testés sont cochés.
  - **À corriger** : ordinateur, téléphone, tablette et **VR** sont cochés. Décocher la VR.
- [ ] Réglages de test désactivés.
  - **À corriger** : `infiniteCash = true` (`Config.luau:13`). Sans effet dans le jeu publié, mais à couper pour les derniers tests.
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

- 4 badges ont encore l'ID `0` dans `Config.Badges` : `Nebula`, `Solar`, `Phoenix`, `PetIndex`.
- Le compte du créateur possède les 3 passes : ses playtests ne reflètent pas le rythme d'un nouveau joueur.
