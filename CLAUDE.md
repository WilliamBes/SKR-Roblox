# SKR Roblox

Jeux Roblox en Luau, synchronisés avec Studio par Rojo. Code, commentaires, commits et docs en français. Textes du jeu : anglais par défaut, traduits en 15 langues.

## Carte

- `commun/shared`, `commun/server` : modules partagés (Format, I18n, PlayerData). `commun/tests` : tests hors Studio.
- `jeux/<jeu>/default.project.json` : arbre Rojo du jeu. Il inclut `commun/`.
- `jeux/usine-a-meteores/` : tycoon de météores.
- `jeux/squish-or-splat/` : presser des blocs surprise, garder le jouet ou presser encore.
- Détails propres à un jeu : `jeux/<jeu>/CLAUDE.md`. Y mettre tout ce qui ne concerne qu'un jeu.
- `docs/checklist-jeu.md` : à relire avant de concevoir, publier ou mettre à jour un jeu.

## Dialogue avec l'utilisateur

Plusieurs personnes travaillent ici, chacune avec son Claude. Certaines ne sont pas techniques : parler simplement.

- Pas de jargon, ni nom de fichier ou de fonction. Dire ce que ça change dans le jeu, ou employer des mots du quotidien (« sauvegarder mon travail », « récupérer le travail de l'autre développeur », « mettre en ligne »). Terme technique inévitable : l'expliquer en une phrase.
- Faire soi-même tout le technique (git, scripts, vérifications). Ne jamais demander à l'utilisateur de taper une commande ni de trancher un choix technique : décider, et le dire en une phrase.
- Une question à la fois, en phrases complètes (même en voix caveman), avec deux ou trois choix décrits par leur effet dans le jeu, et une recommandation.
- Erreur ou blocage : essayer de le régler seul d'abord. Sinon expliquer en une phrase ce qui bloque, sans citer l'erreur brute, et dire ce qu'on propose.
- Fin de tâche : deux ou trois lignes sur ce que le joueur verra de nouveau, et l'état (« c'est en ligne pour toute l'équipe »).
- Utilisateur à l'aise avec la technique : il le dit, alors s'adapter.

## Règles de code

- Les fichiers sont la source de vérité. Ne jamais éditer un script dans Studio (`multi_edit`) : Rojo écraserait.
- Tout nombre réglable va dans `Config`, jamais en dur dans un service.
- Tout texte affiché au joueur passe par `Lang`. Nouvelle clé : déléguer à `traducteur`.
- Serveur autoritaire : le client demande, le serveur vérifie (argent, prix, cooldowns) avant d'agir.
- Interface : doit marcher sur téléphone (tactile, petit écran).
- Modèles 3D : très détaillés (formes, arêtes, petites pièces), jugés sur capture, sans peser sur le téléphone (détail surtout de près). Les anciens sont repris petit à petit, sur demande.
- Logique pure (calculs, formatage) : module sans API Roblox, testé dans un `*.test.luau`.

## Version et changelog

Chaque jeu a un `src/shared/Changelog.luau`, affiché dans Réglages > Nouveautés. **Une mise en ligne pour les joueurs = une version.** Le numéro ne change que quand l'utilisateur décide de publier le jeu, jamais à chaque branche.

Pendant le travail :

- Une branche qui change quelque chose pour le joueur ajoute ses notes dans `Changelog.upcoming`, sans numéro ni date. Toute note est rangée dans une rubrique, jamais en vrac : `features` (nouveautés), `fixes` (corrections), `visuals` (visuels), `balance` (équilibrage), `other` (autres : ce qui change pour le joueur sans entrer ailleurs). La même règle vaut pour un résumé de mise à jour écrit hors du jeu (page Roblox, annonce).
- Notes courtes, en anglais, qui parlent au joueur. Jamais de changement interne ou technique : une telle branche n'ajoute rien.
- Corriger une nouveauté pas encore en ligne : ajuster sa note, ne rien ajouter dans `fixes`.
- Les notes ne passent pas par `Lang` (exception voulue : pas de traduction en 15 langues à chaque version).

À la publication (« publie le jeu », « déploie ») :

- D'abord, faire ce que demande la section « Avant de publier » de `jeux/<jeu>/CLAUDE.md`, s'il y en a une, et relire la checklist du jeu.
- Sur une branche `chore/<jeu>-version-X.Y.Z`, déplacer le contenu de `upcoming` dans une nouvelle entrée en tête de `entries`, avec le numéro et la date du jour, puis vider `upcoming`. Fusionner les notes qui parlent de la même chose.
- Numéro : au moins une nouveauté → mineure (`1.2.0` → `1.3.0`). Seulement des corrections, visuels, réglages ou autres → correctif (`1.2.0` → `1.2.1`). Gros jalon ou refonte → majeure. Première publication : `1.0.0`.

## Vérifier

1. `./outils/verifier.sh` : selene, types luau-lsp (seulement les erreurs nouvelles), tests `*.test.luau`. Sortie courte. Doit afficher `OK` avant tout merge.
2. Un hook lance selene après chaque édition `.luau` : corriger tout ce qu'il signale.
3. Dès qu'il faut lancer Play, même pour un petit contrôle : déléguer à l'agent `testeur-studio` avec un scénario précis (y compris le rendu sur téléphone). Ne pas appeler `start_stop_play` en session principale. Seule exception : juger un visuel (direction artistique, modèles 3D).
4. Erreur de types existante corrigée ou acceptée : `./outils/verifier.sh <jeu> --baseline`.

## Économie de tokens

- Grep puis lecture par plages. Ne pas relire un fichier qu'on vient d'éditer. Jamais de `cat` d'un fichier entier.
- MCP Studio : préférer `execute_luau` et `get_console_output` aux captures d'écran et vidéos.
- Doute sur une API Roblox : agent `docs-roblox` plutôt que deviner. Pas de `http_get` ni de skill Roblox de documentation en session principale.
- Recherche large dans le code : agent `Explore`.
- Modèle par défaut Sonnet ; Opus seulement pour l'architecture.
- Une tâche par session. Après la fusion, terminer la réponse en rappelant de faire `/clear` (repartir d'une conversation vide) avant la tâche suivante. Même chose avant de reprendre le lendemain une longue session : son cache a expiré, tout serait réécrit.
- Voix caveman active par défaut dans chaque session : suivre `.claude/skills/caveman/SKILL.md` dès la première réponse (ne pas lire ce fichier si les instructions globales l'ont déjà chargé).
  Ne la désactiver que si l'utilisateur le demande (« stop caveman », « normal mode »). Fichiers, commits et PR restent en français clair, sans style caveman.

## Git (autonomie complète)

Conventional Commits, avec quatre types seulement :

| Type | Pour |
| --- | --- |
| `feat:` | nouvelle fonctionnalité ou changement de gameplay, équilibrage compris |
| `fix:` | correction de bug |
| `docs:` | README, CLAUDE.md, documentation seule |
| `chore:` | outillage, configuration, tests, refactorisation sans effet visible |

Format : `type: description` ou `type(portée): description`. Description en français, impératif présent, minuscule, sans point final. Exemple : `feat(meteores): ajoute un cinquième monde`.

Plusieurs personnes livrent dans `main` : toujours repartir de la version la plus récente de GitHub.

1. Début de tâche (feature ou fix, sans exception) : `./outils/demarrer.sh type/nom-court`. Il récupère les derniers changements de `main` sur GitHub, puis crée la branche de la tâche. Ne pas créer la branche à la main, ne rien modifier avant. S'il refuse parce qu'un ancien travail n'est pas commité, demander à l'utilisateur s'il veut le garder (le commiter sur son ancienne branche) ou le laisser de côté (`git stash`). Ne jamais le jeter.
2. Une branche par tâche : `feat/…`, `fix/…`, `docs/…`, `chore/…`.
3. Commits petits, un seul type par commit (ils sont regroupés en un seul commit à la livraison ; le premier donne le titre).
4. Fin de tâche : mettre à jour le `README.md` du jeu si une fonctionnalité change, tout commiter, puis `./outils/livrer.sh` depuis la branche. Il récupère `main`, l'intègre à la branche, lance `verifier.sh`, pousse la branche, ouvre une pull request et la fusionne tout de suite dans `main` en un seul commit (squash : un commit par tâche dans l'historique). Ne pas enchaîner ces commandes à la main.
   - Règle pour tous les développeurs et leurs Claude : chaque changement passe par une PR, **fusionnée directement** une fois les contrôles passés. Ne jamais demander de confirmation, ne jamais laisser une PR ouverte en attente de validation.
   - Le script a besoin de GitHub CLI (`gh`), installé et connecté à GitHub. S'il manque : l'installer (`winget install --id GitHub.cli`), puis lancer `gh auth login --web` ; l'utilisateur n'a qu'à valider le code dans son navigateur. Juste après l'installation, un terminal déjà ouvert ne le trouve pas encore : ajouter `C:\Program Files\GitHub CLI` au `PATH`.
   - Code de sortie 2 : conflits, voir « Conflits ».
   - Fusion refusée parce que quelqu'un a livré entre-temps : relancer `livrer.sh`, il reprend la même PR.
5. Ne jamais forcer un push ni réécrire `main`. Si un script dit que `main` local diverge de GitHub : ne rien forcer, expliquer simplement la situation à l'utilisateur et demander.

## Conflits

`livrer.sh` intègre `main` dans la branche avant de fusionner. Si les deux côtés ont changé les mêmes lignes, il s'arrête et liste les fichiers en conflit (marqueurs `<<<<<<<`, `=======`, `>>>>>>>`). Résoudre soi-même dans la mesure du possible :

1. Lire les deux côtés et comprendre ce que chacun voulait faire. Le côté de l'autre développeur : `git log main -3 -- <fichier>`.
2. Changements indépendants (deux ajouts au même endroit, deux réglages différents, imports, clés de texte) : garder les deux, sans rien perdre du travail de l'autre.
3. Même ligne changée de deux façons incompatibles (valeur, règle, logique), ou intention de l'autre côté pas claire : ne pas deviner, poser la question à l'utilisateur. Décrire le choix par ses effets dans le jeu, jamais par le code. Exemple : « Tu as mis le prix de l'œuf Supernova à 500, l'autre développeur l'a mis à 800. Lequel gardons-nous ? », avec une recommandation.
4. Fini : plus aucun marqueur (`git grep -nE '^(<<<<<<<|>>>>>>>)'`), `git add` des fichiers résolus, `git commit --no-edit`, puis relancer `./outils/livrer.sh`, qui revérifie le résultat. Si la résolution touche le comportement du jeu, faire contrôler en Play par `testeur-studio` avant de livrer.
5. Jamais : `git checkout --ours` ou `--theirs` sur un fichier entier, `git reset --hard`, push forcé, suppression du travail de l'autre. Perdu dans une résolution : `git merge --abort`, puis relancer `livrer.sh` pour recommencer.
