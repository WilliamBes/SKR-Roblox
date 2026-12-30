# Squish or Splat

Presser des blocs surprise, garder le jouet ou presser encore. Fonctionnalités et état : `README.md`.

## Carte

- `src/shared/Config.luau` : TOUS les réglages (chances, prix, rebirths, carte, sons). Sans API Roblox : couleurs en `{ r, g, b }`.
- `src/shared/Lang.luau` : textes, 15 langues. Ne pas le lire en entier : agent `traducteur`.
- `src/shared/{Presse,Economie,Collection,Echange,Quotidien,Semaine,Achats,Missions,Duel,Blocs,Etagere}.luau` : logique pure, testée dans `tests/` et utilisée par la simulation.
- Blocs : effets et prix dans `Config.Blocks`, règles dans `src/shared/Blocs.luau`, boutique dans `src/client/BoutiqueBlocs.luau`, dessin dans `src/client/ModeleBloc.luau`, magasin sur la carte dans `Config.BlockShop`, `Decor/Attractions` (bâtiment), `src/client/MagasinBlocs.luau` (blocs exposés) et `src/client/Comptoir.luau` (acheter le bloc devant soi). Ce que propose un bloc (prix, rebirth, allumé ou coupé) : `src/client/AchatBloc.luau`, pour la fenêtre et le comptoir, textes `block_<genre>`, `_note` (carte) et `_info` (boutique).
- Missions d'étagère : `Config.ShelfMissions`, règles dans `src/shared/Etagere.luau`. Places dessinées : `Config.ShelfMax` et `Carte.shelf` vont ensemble.
- Bataille de slime : `Config.Slime`, visée dans `src/shared/Slime.luau`, `SlimeService` (décide) et `src/client/BatailleSlime.luau` (dessine). L'attribut « Slime » d'un joueur dit s'il peut être touché.
- Cœurs et couronne : `src/shared/Coeurs.luau`, `HeartService`, `src/client/Coeurs.luau`. Seul le total reçu est sauvegardé, jamais qui a aimé qui.
- `src/shared/Carte.luau` : où se trouve chaque chose (stands, presses, place centrale).
- `src/server/Services/Session.luau` : sauvegarde, messages, boucle. Les autres services s'y branchent (`onAction`, `onJoin`, `onState`).
- `src/server/Decor/` : le décor de la carte. `src/server/Place.luau` : machine à capsules, classements et plaques.
- `src/shared/Tirages.luau` et `src/server/Services/CapsuleService.luau` : familiers et auras (chances, tickets, bonus). `src/client/Capsules.luau` : leur interface. `src/client/Ouverture.luau` : l'animation des capsules (une ou trois).
- `src/client/Contexte.luau` : ce que les modules d'interface partagent (`ctx.state`, `ctx.send`, `ctx.tr`, `ctx.sound`).
- `src/client/MenuTelephone.luau` : l'écran du téléphone (boutons Menu, Quêtes, Améliorer et leurs panneaux). Le menu (`ctx.addButton`), les missions et les améliorations sont les mêmes que sur ordinateur, déplacés dans les panneaux. Un élément affiché en haut au milieu passe par `ctx.phone.top`, une mise en page qui dépend de l'écran par `ctx.onScreen`.
- `src/client/Vue.luau` : caméra devant la presse, rendue au joueur dès qu'il marche.
- `src/client/ModeleJouet.luau` et `Dessins/` : les 45 jouets (le neuvième de chaque famille est le secret). `Pate.luau` : ce qui les fait se déformer et s'aplatir.
- Jouet de la semaine : règles dans `src/shared/Semaine.luau`, noms dans `Jouets.Weekly`, dessins dans `Dessins/Semaine.luau`, socle dans `Place.luau` et `src/client/Hebdo.luau`. En ajouter un : un nom, un dessin, `Config.Weekly.count`.
- `outils/icones.js` et `outils/images.js` : dessinent les icônes de l'interface et les images de la page Roblox.
- `outils/simulation.sh` : temps jusqu'à chaque rebirth.

## Règles

- Le tirage se fait sur le serveur avant l'animation. Le client ne montre que le résultat.
- Presser un bloc est gratuit. Deux blocs se débloquent par un pass (choix de William) : un bloc contient un tirage, donc `random = true`, chances du bloc affichées avant l'achat, absent pour un joueur restreint (`BonusService.blocks`). L'argent du jeu n'est jamais vendu en Robux, sinon tous les tirages deviennent payants aux yeux de Roblox.
- Tirage aléatoire payant (tout ce qui change les chances ou donne un tirage) : `random = true` dans `Config`, chances exactes affichées avant l'achat, caché aux joueurs restreints (`PolicyService`).
- Échange : crêpes seulement, double validation, caché quand `IsPaidItemTradingAllowed` est faux.
- Un ticket de capsule ne vient jamais d'un achat en Robux détourné (rebirth acheté, bloc géant offert) : il deviendrait un tirage payant sans chances affichées.
- Jauge de crêpes, séries, missions courtes et jouet du jour : seulement en jouant. Un jouet acheté ou récupéré ne compte pas (`MissionService.kept` n'est appelé que par la presse).
- Jouet secret (`Config.Secret`) : seulement à la presse, chance affichée, jamais modifiée par un achat. `Config.MaxRarity` borne tout le reste.
- Jouet de la semaine (`Config.Weekly`) : même règle que le secret, chance et garantie affichées, rien d'acheté n'y touche.
- Récompenses de famille et duels : les jouets achetés ne comptent pas (`data.bought`, `DuelService.kept` n'est appelé que par la presse).
- Aucune fenêtre d'achat ne s'ouvre toute seule.
- Un article dont l'identifiant vaut 0 dans `Config` n'est pas vendu en ligne.
- Une crêpe : les cylindres et boules Roblox restent ronds quand on les écrase, passer par `Pate`.

## Tester

`rojo build jeux/squish-or-splat/default.project.json -o <dossier temporaire>/squish.rbxlx`, puis ouvrir le fichier dans Studio (rien n'y est sauvegardé).

Mode test : `Config.Studio` (argent, rebirths, passes, tutoriel sauté). Remettre à zéro avant de commiter.
À deux joueurs : `StudioTestService:ExecuteMultiplayerTestAsync(2, "…")`, avec un script de test qui finit par `EndTest`.
