# Publier l'Usine à Météores

Tout ce qu'il faut préparer à la main avant de rendre le jeu public. Compte environ 2 heures, hors tests.

## 1. Réglages du jeu (Creator Dashboard, onglet du jeu)

| Réglage | Valeur |
| --- | --- |
| Nombre maximum de joueurs | **6** (il y a 6 usines : un 7e joueur serait renvoyé du serveur). Pour plus de joueurs, augmente `Config.Plot.count`. |
| Accès aux API (*Game Settings, Security*) | **Enable Studio Access to API Services** activé, sinon rien ne se sauvegarde en test |
| Appareils | Ordinateur, téléphone, tablette (l'interface s'adapte). Console : non, il n'y a pas de support manette. |
| Questionnaire d'âge | À remplir honnêtement (jeu sans violence, achats avec Robux, contenu aléatoire par œufs) |
| Langues | Ajoute dans *Localization* les 15 langues du jeu pour le titre, la description et les noms des achats |

## 2. Page du jeu (en anglais, pour toucher le monde entier)

**Titre** (max 50 caractères) : `Meteor Factory Tycoon`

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

Le code `LAUNCH` existe déjà dans `Config.Codes`. Ne mets dans la description que des codes qui existent vraiment.

**Genre** : Tycoon. **Tags utiles** : tycoon, simulator, idle, pets.

## 3. Icône et miniatures

Roblox demande une icône 512×512 et jusqu'à 10 miniatures 1920×1080. Voici des prompts à donner à un générateur d'images (ils décrivent un style original, sans copier un jeu existant) :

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
| Argent x2 (`DoubleCash`) | Game pass | 199 R$ | `Config.GamePasses.DoubleCash.id` |
| Ramassage auto (`AutoCollect`) | Game pass | 149 R$ | `Config.GamePasses.AutoCollect.id` |
| Météores chanceux (`LuckyMeteors`) | Game pass | 249 R$ | `Config.GamePasses.LuckyMeteors.id` |
| Boost x3 (`Boost`) | Developer product | 29 R$ | `Config.Products.Boost.id` |
| Pluie d'argent (`CashPack`) | Developer product | 49 R$ | `Config.Products.CashPack.id` |
| Pluie de météores (`MeteorShower`) | Developer product | 79 R$ | `Config.Products.MeteorShower.id` |

Les œufs s'achètent avec l'argent du jeu, pas avec des Robux : pas besoin d'afficher de règles de tirage payant, mais les chances sont déjà montrées dans la fenêtre.

Récompenses d'invitation : sur le Creator Dashboard, onglet *Engagement*, *Referral Rewards*, publie une bannière qui décrit exactement la récompense (le nouveau joueur et son parrain reçoivent de l'argent et un boost).

### Badges

Crée-les dans le Creator Dashboard (onglet du jeu, *Engagement*, *Badges*) et copie chaque ID dans `Config.Badges`. Roblox offre 5 badges par jour et par jeu, puis chacun coûte 100 R$ : crée les quatre derniers le lendemain. Un badge ne peut pas être supprimé.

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

## 5. Avant de publier

- [ ] Dans `Config.Studio`, mets `infiniteCash = false`, `minCash = 0` et `minRebirths = 0` (nécessaire pour tester la sauvegarde dans Studio)
- [ ] Joue environ 15 minutes jusqu’au premier rebirth, sur ordinateur puis sur téléphone (*Test*, *Device* dans Studio)
- [ ] Teste un achat avec un faux compte ou en mode test de Roblox
- [ ] Vérifie que la sauvegarde marche : joue, quitte, reviens
- [ ] Republie la place (*File*, *Publish to Roblox*) pour que la boutique en ligne propose les achats
- [ ] Rends le jeu public (*Game Settings, Permissions*)

## 6. Après la publication

- Regarde dans le Creator Dashboard : temps de jeu moyen, retour le lendemain, achats. Le temps de jeu et le retour à J+1 décident si Roblox pousse ton jeu.
- Une mise à jour par semaine (nouveau code, nouvel œuf, événement) fait remonter le jeu dans la découverte.
- Les clips courts (TikTok, Shorts) d'un météore légendaire ou d'un Phénix sont ce qui fait connaître un jeu de ce genre.
- La pub dans Roblox (*Sponsored Ads*) peut aider au lancement, avec un petit budget d'abord, pour mesurer ce que coûte un joueur.
- Les gains ne sont pas garantis : beaucoup de jeux n'ont presque aucun joueur. Compte plusieurs jeux et plusieurs mises à jour avant de juger.
