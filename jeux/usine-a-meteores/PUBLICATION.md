# Publier l'Usine à Météores

Tout ce qu'il faut préparer à la main avant de rendre le jeu public. Compte environ 2 heures, hors tests et hors délais de Roblox pour les moins de 16 ans.

La liste valable pour tous les jeux est dans [docs/checklist-jeu.md](../../docs/checklist-jeu.md). Règles Roblox vérifiées le 1er décembre 2026.

## 1. Réglages du jeu (Creator Dashboard, onglet du jeu)

| Réglage | Valeur |
| --- | --- |
| Nombre maximum de joueurs | **6** (il y a 6 usines : un 7e joueur serait renvoyé du serveur). Pour plus de joueurs, augmente `Config.Plot.count`. |
| Accès aux API (*Game Settings, Security*) | **Enable Studio Access to API Services** activé, sinon rien ne se sauvegarde en test |
| Appareils | Ordinateur, téléphone, tablette (l'interface s'adapte). Console : non, il n'y a pas de support manette. |
| Questionnaire de contenu | À remplir **en entier** et honnêtement : pas de violence, achats en Robux, **tirages aléatoires payants : oui** (voir la section 4) |
| Recommandations (*Audience, Advanced Settings*) | *Exclude from recommendations* désactivé |
| Langues | Ajoute dans *Localization* les 15 langues du jeu pour le titre, la description et les noms des achats |

## 2. Page du jeu (en anglais, pour toucher le monde entier)

**Titre** (max 50 caractères) : `Meteor Factory Tycoon`

Studio affiche « Magnat de l'usine de météorites » : vérifie que le titre d'origine est en anglais, et mets le français dans *Localization*.

**Description** (max 1000 caractères) :

> Meteors are falling on your factory!
> Collect them, upgrade your machines and rebirth to unlock new worlds.
>
> • Walk over meteors to collect them. Epic, legendary and mythic ones are worth a fortune
> • 4 upgrades, a passive-income refinery and a magnet to grab meteors from afar
> • Hatch eggs, then fuse your pets into golden ones to boost your earnings
> • Rebirth to unlock 6 worlds, from the Meteor Plains to the Solar Crown
> • Daily rewards, playtime gifts and promo codes
> • Playable in 15 languages
>
> Try the code LAUNCH for a free boost! (Open the Codes button on the left.)
>
> Updates every week!

Le code `LAUNCH` existe déjà dans `Config.Codes`. **Dans chaque langue de *Localization*, le code reste `LAUNCH`, jamais traduit** (la version française disait `LANCEMENT` ; corrigé le 6 décembre 2026, les 14 langues relues par l'API). Ne mets dans la description que des codes qui existent vraiment, et jamais de cadeau dans le titre. Garde « Updates every week! » seulement si tu tiens ce rythme.

**Genre** : Tycoon. **Tags utiles** : tycoon, simulator, idle, pets.

## 3. Icône et miniatures

Roblox demande une icône 512×512 et jusqu'à 10 miniatures 1920×1080. **Sans miniature personnalisée, le jeu ne reçoit aucune impression sur l'Accueil.** Voici des prompts à donner à un générateur d'images (ils décrivent un style original, sans copier un jeu existant) :

- **Icône** : `Cute cartoon glowing orange meteor with a happy face, falling toward a small factory with a tall chimney, dark purple night sky with stars, bold outlines, bright saturated colors, square composition, game icon, no text`
- **Miniature 1** : `Wide shot of a colorful low-poly factory on a dark floating island at night, many glowing orange and blue meteors falling from the sky, golden coins flying, playful cartoon style, 16:9, no text`
- **Miniature 2** : `Three cute glowing pets (a comet, a moon creature, a phoenix) floating next to a Roblox-style character, magical sparkles, purple background, 16:9, no text`
- **Miniature 3** : `Six world islands side by side: green plains, frozen ice land, volcano with lava, cosmic purple void, pink nebula garden, golden solar crown, cartoon game art, 16:9, no text`

Ajoute le titre `METEOR FACTORY` toi-même avec un éditeur d'image : les générateurs écrivent souvent mal le texte.

## 4. Achats Robux (Monetization)

**Déjà fait** : les 3 game passes et les 3 developer products sont créés et leurs ID sont dans `Config.luau`. Le tableau sert de référence pour les prix.

Ils se gèrent dans l'onglet *Monetization* du jeu.

| Objet | Type | Prix de départ | ID à copier dans |
| --- | --- | --- | --- |
| Argent x2 (`DoubleCash`) | Game pass | 199 R$ (≈ 2,29 €) | `Config.GamePasses.DoubleCash.id` |
| Ramassage auto (`AutoCollect`) | Game pass | 149 R$ (≈ 1,71 €) | `Config.GamePasses.AutoCollect.id` |
| Météores chanceux (`LuckyMeteors`) | Game pass | 249 R$ (≈ 2,86 €) | `Config.GamePasses.LuckyMeteors.id` |
| Boost x3 (`Boost`) | Developer product | 29 R$ (≈ 0,33 €) | `Config.Products.Boost.id` |
| Pluie d'argent (`CashPack`) | Developer product | 49 R$ (≈ 0,56 €) | `Config.Products.CashPack.id` |
| Pluie de météores (`MeteorShower`) | Developer product | 79 R$ (≈ 0,91 €) | `Config.Products.MeteorShower.id` |

Les prix en euros sont approximatifs (ce que paie le joueur, pas ce que tu touches).

### Tirages aléatoires payants

Le jeu en contient, au sens de la [règle Roblox](https://create.roblox.com/docs/production/monetization/paid-random-items) :

- les **œufs**, payés avec de l'argent du jeu qui peut venir d'achats en Robux ;
- la **Pluie de météores**, dont les raretés sont tirées au hasard ;
- **Météores chanceux**, qui modifie les chances.

Ce que fait le code :

- chaque carte d'œuf affiche les chances de ses familiers ;
- le bouton « Chances » de la boutique affiche les chances des météores, avec et sans le pass, tempête comprise ;
- pour les joueurs que `PolicyService` restreint, les achats listés dans `Config.RandomItems.blocked` sont indisponibles et leurs effets coupés. Leurs œufs ne coûtent alors que de l'argent gagné en jouant.

Argent x2 et Boost x3 sont bloqués par prudence : ils ne vendent pas d'argent, mais augmentent ce qui paie les œufs. Tout nouvel achat qui donne de l'argent ou change les chances doit rejoindre cette liste.

Un joueur restreint peut encore acheter un pass depuis la page du site, sans en recevoir l'effet. **Annonce-le dans les descriptions** du Creator Dashboard :

| Objet | Texte à ajouter à la description |
| --- | --- |
| Météores chanceux | `Rare 10% → 30%, Epic 2.5% → 7.5%, Legendary 2% → 6%, Mythic (8+ rebirths) 0.2% → 0.6%. Common takes the rest. Not available in some regions.` |
| Pluie de météores | `30 meteors, 3 guaranteed Legendary. The other 27: Rare 10%, Epic 2.5%, Legendary 2%, Mythic (8+ rebirths) 0.2%, Common takes the rest. Lucky Meteors and storms raise these odds. Not available in some regions.` |
| Argent x2, Boost x3, Pluie d'argent | `Not available in some regions.` |

Si tu changes les chances dans `Config.Rarities` ou `Config.LuckyMultiplier`, mets ces textes à jour.

Récompenses d'invitation : sur le Creator Dashboard, onglet *Engagement*, *Referral Rewards*, publie une bannière qui décrit exactement la récompense (le nouveau joueur et son parrain reçoivent de l'argent et un boost).

### Badges

**Déjà fait** : les 9 badges sont créés et leurs ID sont dans `Config.Badges` (les 4 derniers le 5 décembre 2026). Dans Studio, un badge activé n'est jamais réellement donné : vérifie l'attribution sur le jeu publié.

Pour en ajouter un : Creator Dashboard (onglet du jeu, *Engagement*, *Badges*), puis copie son ID dans `Config.Badges`. Roblox offre 5 badges par jour et par jeu, puis chacun coûte 100 R$ (≈ 1,15 €). Un badge ne peut pas être supprimé.

| Clé dans `Config.Badges` | Nom conseillé | Description |
| --- | --- | --- |
| `TutorialDone` | Apprentice | Complete all the tutorial quests |
| `FirstRebirth` | Reborn | Do your first rebirth |
| `Frost` | Frozen Explorer | Reach the Frozen Wastes |
| `Magma` | Magma Diver | Reach the Magma Core |
| `Void` | Void Walker | Reach the Cosmic Void |
| `Nebula` | Nebula Gardener | Reach the Nebula Garden |
| `Solar` | Solar Sovereign | Reach the Solar Crown |
| `Phoenix` | Phoenix Tamer | Hatch the Phoenix |
| `PetIndex` | Collector | Discover every pet |

**Icônes des 4 derniers badges** (512 × 512, déjà dessinées) : [`outils/badges/`](outils/badges/). Elles sont générées par `BADGES=1 node outils/icones.js`, donc modifiables dans `outils/icones.js` (`badgeNebula`, `badgeSolar`, `badgePhoenix`, `badgePetIndex`).

| Badge | Fichier d'icône |
| --- | --- |
| `Nebula` | `outils/badges/badgeNebula.png` |
| `Solar` | `outils/badges/badgeSolar.png` |
| `Phoenix` | `outils/badges/badgePhoenix.png` |
| `PetIndex` | `outils/badges/badgePetIndex.png` |

Pour chaque badge : *Creator Dashboard, ton jeu, Engagement, Badges, Create a Badge*, importe l'icône, copie le nom et la description du tableau, laisse « activé », puis copie le numéro du badge (dans l'adresse de sa page) dans `Config.Badges`, à la place du `0` de la même clé. Ces numéros sont des identifiants publics, sans danger dans le dépôt.

## 4 bis. Rappels (notifications)

Sans ces étapes le code ne fait rien (tous les ID sont à `0`). Prérequis Roblox : jeu public, au moins 100 visites.

- [ ] *Game Settings, Security* : active **Allow HTTP Requests**.
- [ ] Creator Dashboard, *Notifications, Create* : crée trois modèles de 99 caractères au plus, avec des traductions. Propositions : `Your factory is full! 8 hours of income are waiting for you.`, `Day {streak} of your streak: today's reward is ready!` et `Your pet is back from its expedition! Collect your reward.` Le texte doit être honnête (pas de fausse urgence, pas de cadeau conditionné).
- [ ] Copie l'ID de chaque modèle dans `Config.Notifications.templates` (`offline`, `streak` et `expedition`).
- [ ] Creator Dashboard, *Open Cloud, API Keys* : clé avec le droit `user.user-notification:write` sur cette expérience.
- [ ] Creator Dashboard, *Secrets* : enregistre la clé sous le nom `NOTIF_KEY` (ou change `Config.Notifications.secretName`). Ne la mets jamais dans un fichier du dépôt.
- [ ] Test : `Config.Studio.notifications = true`, `Config.Notifications.offlineHours` très petit (par exemple `0.005`), quitte puis regarde sur ton téléphone. Remets les valeurs ensuite.
- [ ] Suivi : l'événement `notif_return` (précision : type du rappel) compte les retours par notification. *Analytics, Engagement* donne les taux de livraison et de clic.

## 5. Avant de publier

- [ ] Dans `Config.Studio`, mets `infiniteCash = false`, `minCash = 0` et `minRebirths = 0` (nécessaire pour tester la sauvegarde dans Studio)
- [ ] Vérifie la boutique d'un joueur restreint avec `Config.Studio.randomRestricted = true`, puis remets `false`
- [ ] Joue environ 15 minutes jusqu’au premier rebirth, sur ordinateur puis sur téléphone (*Test*, *Device* dans Studio)
- [ ] Teste un achat avec un faux compte ou en mode test de Roblox
- [ ] Vérifie que la sauvegarde marche : joue, quitte, reviens
- [ ] Republie la place (*File*, *Publish to Roblox*) pour que la boutique en ligne propose les achats
- [ ] Rends le jeu public (*Game Settings, Permissions*)

### Qui peut jouer

Choix du 5 décembre 2026 : **tout public**. Les 16 ans et plus à la sortie, puis les moins de 16 ans dès que l'évaluation est réussie.

**16 ans et plus** (le minimum pour publier) :

- [ ] Compte en règle, âgé d'au moins 2 jours, âge vérifié
- [ ] Question sur le contenu réservé aux adultes remplie

**Moins de 16 ans** (comptes Roblox Kids et Select), en plus :

- [ ] Identité vérifiée (estimation faciale avant 18 ans, pièce d'identité à partir de 18 ans) et double authentification
- [x] Questionnaire de contenu complet, note Minimal, Mild ou Moderate (questionnaire rempli le 6 décembre 2026, note à relire)
- [ ] Frais uniques remboursables de 1 000 R$ (≈ 11,50 €), ou Roblox Plus / Premium actif depuis 2 mois. Lis les conditions de remboursement : les deux pages officielles ne disent pas la même chose
- [ ] Évaluation : 100 parties uniques en 60 jours par des joueurs de 16 ans et plus « très engagés » (compteur dans *Publish Settings, Manage Audience*)

Détails : [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).

## 6. Après la publication

- Regarde *Analytics, Acquisition, Home Recommendations*. Les signaux les plus importants : taux de clic, départs avant 60 s et 180 s, jours de jeu (jour 1, jours 2 à 7, jours 8 à 28) et temps de jeu. Seuls comptent les joueurs venus de « Recommended for You ».
- Après une mise à jour, Roblox peut tester le jeu auprès de nouveaux joueurs. Vise une mise à jour par semaine, avant le week-end.
- Les clips courts (TikTok, Shorts) d'un météore légendaire ou d'un Phénix peuvent faire connaître un jeu de ce genre.
- La pub dans Roblox (*Sponsored*) peut aider au lancement, avec un petit budget d'abord, pour mesurer ce que coûte un joueur. Le comportement de ces joueurs ne compte pas dans le classement.
- Les gains ne sont pas garantis : beaucoup de jeux n'ont presque aucun joueur. Compte plusieurs jeux et plusieurs mises à jour avant de juger.
