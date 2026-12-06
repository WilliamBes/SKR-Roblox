# Usine à Météores

Tycoon incrémental : des météores tombent sur ton usine, tu les ramasses en passant à côté, tu améliores ta production, puis tu fais un rebirth pour un multiplicateur permanent.

## Ce qui est déjà codé

- Carte générée par le code : base au fond d’un cratère d’impact, météore planté au centre, classements sous des arches, allées éclairées vers les 6 usines, planètes, nuit violette (`Config.Relief`, `Config.Decor`, `Config.Ambiance`).
- Météores Commun, Rare (x6), Épique (x15), Légendaire (x40) et Mythique (x150, à partir de 8 rebirths), avec annonce à tout le serveur pour les légendaires et les mythiques (`Config.Rarities`).
- **Index des météores** (onglet « Météores » de l’index) : +2 % de gains par rareté déjà ramassée, +10 % de plus quand il est complet (`Config.MeteorIndex`). Chaque carte affiche la chance réelle de cette rareté en ce moment (rebirths, tempête et pass Météores chanceux compris).
- **Gains hors ligne** : après au moins 10 minutes d'absence, 1,25 minute de revenu par heure d'absence, 8 heures au maximum, versées à l'arrivée (`Config.Offline`).
- 4 améliorations : Valeur, Fréquence, Raffinerie (revenu passif), Aimant (rayon de ramassage, 26 studs au maximum en 20 niveaux, réglé dans `Config.Magnet`). Un disque bleu au sol montre la portée quelques secondes après chaque amélioration, et la carte affiche la portée en studs. Raffinerie ×3 depuis le playtest (`Config.Refinery`). Fréquence et Aimant renchérissent avec le prix du rebirth (`rebirthScale` dans `Config.Upgrades`), pour ne pas être maxés en quelques minutes après chaque rebirth (la simulation affiche en combien de temps).
- Combo : ramasser des météores à moins de 4 secondes d’intervalle fait monter leur valeur, jusqu’à x2 (`Config.Combo`).
- Achat des améliorations par x1, x10 ou Max.
- Rebirth : remet l'argent et les améliorations à zéro, +0,75 de multiplicateur à chaque fois (multiplié ensuite par le bonus du monde).
- Statistiques dans le Creator Dashboard : entonnoir du tutoriel (arrivée puis 9 objectifs), argent gagné et dépensé, rebirths et œufs ouverts. Rien n’est enregistré depuis Studio, et les graphiques apparaissent environ 24 h après la publication.
- Amis : +10 % de gains par ami sur le même serveur (+30 % au maximum). Bouton « Inviter » : un nouveau joueur qui arrive par une invitation reçoit de l'argent et un boost, et son parrain aussi s'il est sur le serveur (5 fois par jour au maximum). Réglages dans `Config.Friends` et `Config.Invite`.
- Badges Roblox : tutoriel terminé, premier rebirth, mondes 2 à 6, Phénix et index complet. Les anciens joueurs les reçoivent à leur retour. ID dans `Config.Badges`.
- Tempête de météores : toutes les 15 minutes, pendant 45 secondes, pour tout le serveur. Les météores tombent 3 fois plus vite et les météores rares ou meilleurs sont 2 fois plus fréquents. Compte à rebours à l'écran, annonce 30 secondes avant et ciel teinté. Réglages dans `Config.Storm` (`Config.Studio.stormInterval` pour tester vite).
- Météore géant : au centre de la carte, 3 minutes après le démarrage du serveur puis toutes les 10 minutes. Tous les joueurs tapent dessus (clic ou doigt) ; s’il casse en moins d’une minute, chacun gagne quelques minutes de revenu selon sa participation (`Config.Giant`, `Config.Studio.giantFirst` pour tester vite).
- Météores spéciaux : toutes les 10 à 30 secondes, un météore spécial tombe sur l'usine de chaque joueur (un à la fois) et il faut réagir. **Filant** : traverse l'usine en 6 s, à attraper avec l'aimant pour ×10. **Cristal** : à frapper 5 fois (clic ou doigt, comme le météore géant) pour ×20, il reste 25 s. **Instable** : surgit près du joueur et disparaît en 3 s, ×10. Une étiquette « ×10 » (ou les coups restants) flotte au-dessus, un message annonce le type. Ils ne comptent pas dans l'index des météores. Réglages dans `Config.Special`, logique dans `SpecialService`.
- Fenêtre « Bonus » : toucher le multiplicateur (en haut) liste d'où il vient (rebirths et monde, pass Double Cash, boost, équipe de familiers, index des familiers, index des météores, amis) et le total. Seules les sources actives s'affichent.
- Musique de fond : morceaux gratuits du Creator Store en boucle, ordre mélangé, curseur « Musique » dans les Réglages (`Config.Music`, `Musique.luau`).
- Sauvegarde automatique (toutes les 60 s, à la sortie et à l'arrêt du serveur).
- Boutique : 4 game passes (Argent x2, Ramassage auto, Météores chanceux, Vitesse x2) et 3 developer products (Boost x3 5 min, Pluie d'argent, Pluie de météores).
- **Pluie de météores** : ses 30 météores valent ensemble `Config.MeteorShower.incomeMinutes` (25) minutes de revenu, quel que soit le niveau du joueur (`Regles.shower`), et la boutique affiche cette valeur et l’argent estimé. Avant, elle rapportait de moins en moins face au revenu qui grandit (une vingtaine de secondes de revenu en fin de partie) pour 79 R$ (≈ 0,91 €). Le prix reste à régler dans le Creator Dashboard : 25 minutes pour 79 R$ est le même rapport prix / valeur que la Pluie d’argent (15 minutes pour 49 R$, ≈ 0,56 €).
- Tirages aléatoires payants (règle Roblox) : bouton « Chances » sur Météores chanceux et Pluie de météores, avec les pourcentages réels (rebirths et tempête compris). Pour les joueurs que Roblox restreint (`PolicyService`), tous les achats qui donnent de l'argent ou changent les chances sont indisponibles. Réglages dans `Config.RandomItems`, simulation avec `Config.Studio.randomRestricted`.
- Modèles 3D pour les familiers, les météores et l'usine (`model` dans `Config.Pets`, `Config.Rarities` et `Config.PlotModels`). Si un mesh ne se charge pas, une forme simple le remplace.
- Interface en style « bonbon vinyle » (`src/client/Composants.luau`, `Hud.luau`, `PanneauAmeliorations.luau`) : pastille d’argent avec multiplicateur, boutons à gauche, panneau d’améliorations repliable à droite avec « ! » quand un achat est possible. Fenêtres sur fond assombri (`Fenetres.luau`) : boutique à deux onglets, familiers affichés en 3D, cadeaux, codes, récompense quotidienne, confirmation du rebirth (`FenetreRebirth.luau`). 3 notifications au plus à la fois (`Config.Toasts`). Ouverture d’œuf animée (`AnimationOeuf.luau`, durées dans `Config.HatchAnimation`). Icônes dessinées par `node outils/icones.js`, envoyées sur Roblox et listées dans `Config.Icons` (0 = émoji).
- Interface adaptée aux téléphones (au doigt, toute la carte d'une amélioration l'achète), « +X $ » flottants, ondes de choc, secousse de caméra.
- Tutoriel : 9 objectifs récompensés, avec une traînée lumineuse vers les météores au début et le bouton à utiliser qui clignote (améliorations, puis Familiers pour le premier œuf). Le dernier objectif (premier rebirth) donne 5 minutes de vitesse de marche x1,5 au lieu d’argent (`speedSeconds` dans `Config.Quests`, réglages dans `Config.Speed`).
- **Vitesse** (`SpeedService`) : boost de marche x1,5 de la quête, et pass Vitesse x2 permanent que le joueur active ou coupe avec le bouton 👟 de l’écran principal (visible seulement s’il possède le pass). Les deux ne se cumulent pas. **À faire à la main** : créer le pass `FastWalk` dans le Creator Dashboard et copier son ID dans `Config.GamePasses.FastWalk.id` (0 = « Bientôt » dans la boutique), puis ajouter ses traductions dans *Localization*.
- Boutons de l’écran principal (colonne de gauche) : Codes, Invite, Index (familiers et météores), retour à l’usine (🏠, `HomeService`, attente de `Config.Home.cooldown` s) et vitesse (👟).
- **Réglages** (bouton ⚙️, `FenetreReglages`, `ReglagesService`) : onglet Audio avec un curseur de volume par son (général, ramassage, impacts, achats, récompenses ; `Config.AudioChannels`), gardés avec la sauvegarde ; onglet Jeu avec l’interrupteur du pass Vitesse et « Reset progress », qui demande deux confirmations dans l’interface, puis deux demandes côté serveur (`requestReset` arme la remise à zéro, `confirmReset` l’exécute dans les `Config.Reset.confirmSeconds` secondes). Le reset garde les achats, les codes déjà utilisés, les invitations et les volumes, enregistre tout de suite, puis expulse le joueur avec un message : il revient sur une usine neuve.
- Récompense quotidienne : commence au jour 2 (le jour d’arrivée ne compte pas). Cadeaux de temps de jeu (3, 8, 15, 25 et 40 minutes) et récompense quotidienne sur une série de 30 jours : elle grossit jusqu'au 7e jour, des bonus tombent aux jours 7, 14, 21 et 30, et un jour de grâce (regagné tous les 7 jours de série) sauve la série si un seul jour est manqué. Réglages dans `Config.Daily`.
- Quêtes du jour : 3 quêtes par jour, les mêmes pour tout le monde, affichées après le tutoriel. Chacune paie quelques minutes de revenu, et les trois donnent un boost de 5 minutes (`Config.DailyQuests`).
- Classements globaux au spawn : les plus riches et le plus de rebirths.
- **Rappels** (notifications d'expérience Roblox) : après le tutoriel et 3 minutes de jeu, le jeu demande l'autorisation (fenêtre native, Roblox décide s'il faut l'afficher). Quand un joueur part, un rappel est programmé dans une file MemoryStore : « revenus hors ligne au maximum » 8 h après le départ, ou « récompense du jour prête » si la série est d'au moins 3 jours et que le départ est tard dans la journée, ou « ton familier est rentré » à la fin de la première expédition en cours (le plus proche des trois rappels est envoyé). Tout serveur vivant envoie les rappels échus ; le retour du joueur annule le rappel. Un rappel par joueur et par jour au maximum (limite Roblox). Réglages dans `Config.Notifications`, test dans Studio avec `Config.Studio.notifications`. **À faire à la main avant que ça marche** : voir `PUBLICATION.md`, section Rappels.
- Codes promo (`LANCEMENT`, `LAUNCH`, `METEORE`) à modifier dans `Config.Codes`. La fenêtre Codes affiche aussi le lien Discord (champ à copier, idées et bugs) ; le lien est commun à tous les jeux dans `commun/shared/Liens.luau` (vide = champ caché).
- Sons de ramassage, d'impact, d'achat et de récompense (modifiables dans `Config.Sounds`).
- L'usine se construit : cristaux (Valeur), radars (Fréquence), pylônes (Aimant), tapis roulant et cheminées (Raffinerie), et la bordure change de couleur à chaque rebirth.

- **Familiers** : 5 œufs (Météore et Cosmique, environ 63K $ et 6,3M $ au départ ; Galaxie à partir de 8 rebirths, Nébuleux à partir de 16, Solaire à partir de 20 ; le prix suit le coût du rebirth) avec les chances de tirage affichées. 12 familiers (Comète, Petite Lune, Nova, Phénix, Quasar, Trou noir, Méduse stellaire, Pulsar, Baleine cosmique, Étincelle solaire, Éclipse, Dragon solaire) qui flottent derrière le joueur. L’équipe active donne un bonus de gains, et les familiers sont gardés après un rebirth. Réglages dans `Config.Pets` et `Config.Eggs`. Les noms des familiers sont traduits en anglais et en français, les autres langues affichent l'anglais. Chaque œuf s’ouvre à l’unité ou par 3 d’un coup (`Config.HatchCounts`, une seule animation pour les trois).
- **Fusion** : 3 familiers identiques donnent une version dorée au bonus triplé (`Config.Fusion`), si bien qu'une fusion ne fait jamais baisser le bonus d'équipe. Le bouton demande une confirmation et montre ce bonus avant et après. La carte du familier prêt à fusionner prend une teinte dorée ; pendant la confirmation, elle devient orange et l’aide nomme le familier fusionné.
- **Équipe de familiers** : `Config.PetSlots` familiers actifs. Par défaut les meilleurs ; dans l’onglet « Mes familiers », le joueur compose son équipe à la main (touche pour ajouter ou retirer), et « Les meilleurs » revient au choix automatique. Le serveur vérifie chaque choix.
- **Expéditions de familiers** (onglet « Expéditions » de la fenêtre Familiers) : on envoie un familier en mission (Éclaireur 15 min, Voyage 2 h, Odyssée 8 h), même hors ligne, et on récupère de l'argent à son retour (1, 8 ou 40 minutes de revenu, multipliées jusqu’à x2 selon le bonus du familier). Chaque ligne montre le temps restant et le gain attendu ; la liste d’envoi indique combien d’exemplaires libres on a de chaque familier. Le familier quitte l'équipe pendant le voyage, donc son bonus de gains aussi, et il ne peut pas être fusionné. L'Odyssée a 8 % de chances de rapporter aussi un œuf gratuit (le meilleur que le joueur peut ouvrir, chance affichée dans le choix de mission, `egg` dans `Config.Expedition`). Un rappel avant la fin annule la mission sans récompense (confirmation en deux appuis). 1 place au départ, puis 2 à 2 rebirths, 3 à 5, 4 à 9 et 5 à 14. Réglages dans `Config.Expedition`, logique des places et des familiers libres dans `Regles.luau`. À équilibrer avec la simulation avant la publication.
- **Index des familiers** (bouton dans la fenêtre Familiers) : montre les familiers découverts et ceux qui manquent. +2 % de gains par familier découvert, +10 % de plus quand l'index est complet (`Config.PetIndex`).
- **6 mondes** débloqués par les rebirths (0, 4, 8, 12, 16 et 20) : Plaines des Météores (x1), Terres Glacées (x2), Cœur de Magma (x3,5), Vide Cosmique (x6), Jardin de la Nébuleuse (x10) et Couronne Solaire (x16). Le monde le plus avancé est actif automatiquement, il multiplie tous les gains, change le sol de l'usine, pose un décor autour d'elle (`Config.WorldDecor`) et teinte l'écran du joueur. Le prix du rebirth tient compte du multiplicateur du monde, pour garder un rythme régulier.
- **Mode test** : dans `Config.Studio`, `infiniteCash = true` donne de l'argent illimité (activé par défaut). `minCash` et `minRebirths` (par exemple `12`) donnent un point de départ pour tester vite. `offlineSeconds` (par exemple `3600`) simule une absence à l'arrivée. Ça ne marche que dans Studio, et ni la sauvegarde ni les classements ne sont écrits tant que c'est actif. Pour tester la sauvegarde, mets `infiniteCash = false` et les deux autres à `0`.
- **15 langues** : anglais (langue par défaut), français, espagnol, portugais, allemand, italien, russe, turc, indonésien, polonais, japonais, coréen, chinois, vietnamien et thaï. La langue est détectée automatiquement chez chaque joueur (`player.LocaleId`). Tous les textes sont dans [`src/shared/Lang.luau`](src/shared/Lang.luau). Pour ajouter une langue, copie le bloc `Lang.en` et traduis les valeurs en gardant les `{1}`, `{2}`… tels quels.

Tous les réglages (prix, vitesses, chances) sont dans [`src/shared/Config.luau`](src/shared/Config.luau).

## Équilibrage

`./outils/simulation.sh` simule un joueur qui joue bien et affiche le temps entre deux rebirths, sans puis avec familiers (il faut le programme [luau](https://github.com/luau-lang/luau/releases)). Le troisième argument est la part du prix de chaque rebirth dépensée en œufs (0.5 par défaut). Objectif : premier rebirth vers 15 minutes pour un joueur moyen, estimé 2,5 fois plus lent que le joueur parfait. Réglage actuel, joueur parfait avec familiers et combo au maximum : premier rebirth au bout de 6 minutes (environ 15 pour un joueur moyen), puis 3 à 6 minutes jusqu'au 10e et 22 minutes pour le 20e. Le 6e et dernier monde (20 rebirths) arrive après 182 minutes, soit environ 7 h 30 pour un joueur moyen. Sans familiers : 13 minutes pour le premier, 161 au 20e, car le prix du rebirth ne tient pas compte des familiers. Le prix suit le multiplicateur de gains (`Config.Rebirth`). Après avoir changé des prix dans `Config.luau`, relance la simulation.

## Tester dans Studio (10 minutes)

1. Ouvre Roblox Studio, crée une place vide (*Baseplate*).
2. Dans un terminal, va dans ce dossier et lance :
   ```
   cd jeux/usine-a-meteores
   rojo serve
   ```
3. Dans Studio, onglet *Plugins* → *Rojo* → *Connect*. Le code apparaît dans l'Explorer.
4. Appuie sur *Play*. Tu dois apparaître sur ton usine et voir tomber des météores.

Pour tester la sauvegarde dans Studio : *File* → *Publish to Roblox*, puis *Game Settings* → *Security* → active **Enable Studio Access to API Services**.

## Publier et monétiser

1. *File* → *Publish to Roblox*, puis rends le jeu public dans *Game Settings* → *Permissions*.
2. Sur [create.roblox.com](https://create.roblox.com/dashboard/creations), ouvre le jeu → *Monetization* :
   - *Passes* : crée Argent x2, Ramassage auto, Météores chanceux.
   - *Developer Products* : crée Boost x3, Pluie d'argent, Pluie de météores.
3. Copie chaque ID dans `src/shared/Config.luau` (à la place des `0`), puis republie.

Prix de départ conseillés : Argent x2 = 199 R$, Ramassage auto = 149 R$, Météores chanceux = 249 R$, Boost = 29 R$, Pluie d'argent = 49 R$, Pluie de météores = 79 R$.

## Ce qu'il reste à faire à la main

- Traduire aussi la page du jeu : dans le Creator Dashboard, onglet *Localization*, ajoute les langues pour le titre, la description, les noms des game passes et des developer products (c'est ce que voient les joueurs dans la fenêtre d'achat Roblox).
- Icône du jeu (512×512) et 3 miniatures (1920×1080).
- Tester sur téléphone (dans Studio : *Test* → *Device*).
- Description et titre du jeu, en anglais pour toucher le plus de monde.
