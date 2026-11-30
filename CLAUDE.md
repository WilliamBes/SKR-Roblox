# SKR Roblox

Jeux Roblox en Luau, synchronisés avec Studio par Rojo. Code, commentaires, commits et docs en français. Textes du jeu : anglais par défaut, traduits en 15 langues.

## Carte

- `commun/shared`, `commun/server` : modules partagés (Format, I18n, PlayerData). `commun/tests` : tests hors Studio.
- `jeux/<jeu>/default.project.json` : arbre Rojo du jeu. Il inclut `commun/`.
- `jeux/usine-a-meteores/` : tycoon de météores. Fonctionnalités listées dans son `README.md`.
  - `src/shared/Config.luau` : TOUS les réglages (prix, chances, mondes, mode test `Config.Studio`).
  - `src/shared/Lang.luau` : textes, 1 300 lignes. Ne pas le lire : utiliser l'agent `traducteur`.
  - `src/client/Interface.client.luau` : toute l'UI, 1 100 lignes. Lire par plages après un Grep.
  - `src/server/Services/*` : un service par domaine (Economy, Meteor, Plot, Reward…).
  - `outils/simulation.sh` : simule l'économie (temps entre rebirths). À lancer après tout changement d'équilibrage.

## Règles de code

- Les fichiers sont la source de vérité. Ne jamais éditer un script dans Studio (`multi_edit`) : Rojo écraserait.
- Tout nombre réglable va dans `Config`, jamais en dur dans un service.
- Tout texte affiché au joueur passe par `Lang`. Nouvelle clé : déléguer à `traducteur`.
- Serveur autoritaire : le client demande, le serveur vérifie (argent, prix, cooldowns) avant d'agir.
- Interface : doit marcher sur téléphone (tactile, petit écran).
- Logique pure (calculs, formatage) : module sans API Roblox, testé dans un `*.test.luau`.

## Vérifier

1. `./outils/verifier.sh` : selene, types luau-lsp (seulement les erreurs nouvelles), tests `*.test.luau`. Sortie courte. Doit afficher `OK` avant tout merge.
2. Un hook lance selene après chaque édition `.luau` : corriger tout ce qu'il signale.
3. Changement d'équilibrage : `./jeux/usine-a-meteores/outils/simulation.sh`.
4. Feature visible en jeu : déléguer à l'agent `testeur-studio` avec un scénario précis. Pas pour les petits changements.
5. Erreur de types existante corrigée ou acceptée : `./outils/verifier.sh <jeu> --baseline`.

## Économie de tokens

- Grep puis lecture par plages. Ne pas relire un fichier qu'on vient d'éditer.
- MCP Studio : préférer `execute_luau` et `get_console_output` aux captures d'écran et vidéos.
- Doute sur une API Roblox : agent `docs-roblox` plutôt que deviner.
- Recherche large dans le code : agent `Explore`.

## Git (autonomie complète)

Conventional Commits, avec quatre types seulement :

| Type | Pour |
| --- | --- |
| `feat:` | nouvelle fonctionnalité ou changement de gameplay, équilibrage compris |
| `fix:` | correction de bug |
| `docs:` | README, CLAUDE.md, documentation seule |
| `chore:` | outillage, configuration, tests, refactorisation sans effet visible |

Format : `type: description` ou `type(portée): description`. Description en français, impératif présent, minuscule, sans point final. Exemple : `feat(meteores): ajoute un cinquième monde`.

1. Une branche par tâche : `feat/…`, `fix/…`, `docs/…`, `chore/…`.
2. Commits petits, un seul type par commit.
3. Fin de tâche : `./outils/verifier.sh` → `OK`, mettre à jour le `README.md` du jeu si une fonctionnalité change, puis `git checkout main && git merge --no-ff <branche> -m "<type>: fusionne <branche>" && git push`.
4. Ne jamais forcer un push ni réécrire `main`.
