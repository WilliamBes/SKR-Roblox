# SKR Roblox

Jeux Roblox en Luau, synchronisés avec Studio par Rojo. Code, commentaires, commits et docs en français. Textes du jeu : anglais par défaut, traduits en 15 langues.

## Carte

- `commun/shared`, `commun/server` : modules partagés (Format, I18n, PlayerData). `commun/tests` : tests hors Studio.
- `jeux/<jeu>/default.project.json` : arbre Rojo du jeu. Il inclut `commun/`.
- `jeux/usine-a-meteores/` : tycoon de météores.
- Détails propres à un jeu : `jeux/<jeu>/CLAUDE.md`. Y mettre tout ce qui ne concerne qu'un jeu.
- `docs/checklist-jeu.md` : à relire avant de concevoir, publier ou mettre à jour un jeu.

## Règles de code

- Les fichiers sont la source de vérité. Ne jamais éditer un script dans Studio (`multi_edit`) : Rojo écraserait.
- Tout nombre réglable va dans `Config`, jamais en dur dans un service.
- Tout texte affiché au joueur passe par `Lang`. Nouvelle clé : déléguer à `traducteur`.
- Serveur autoritaire : le client demande, le serveur vérifie (argent, prix, cooldowns) avant d'agir.
- Interface : doit marcher sur téléphone (tactile, petit écran).
- Logique pure (calculs, formatage) : module sans API Roblox, testé dans un `*.test.luau`.

## Version et changelog (chaque branche)

Chaque jeu a un `src/shared/Changelog.luau` : sa première entrée donne la version du jeu, affichée dans Réglages > Nouveautés.

- Toute branche ajoute une entrée en tête de `Changelog.luau`, avant le merge : version incrémentée, date du jour, notes courtes en anglais pour le joueur.
- `feat:` → version mineure (`1.2.0` → `1.3.0`). `fix:`, `chore:`, `docs:` → correctif (`1.2.0` → `1.2.1`). Gros jalon ou refonte → majeure.
- Branche sans effet visible (`chore:`, `docs:`) : une note du type « Internal improvements. » suffit.
- Les notes ne passent pas par `Lang` (exception voulue : pas de traduction en 15 langues à chaque version).
- `./outils/verifier.sh` échoue si la version n'a pas changé par rapport à `main`.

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
- Une tâche par session. Après la fusion, terminer la réponse en rappelant de faire `/clear` avant la tâche suivante. Même chose avant de reprendre le lendemain une longue session : son cache a expiré, tout serait réécrit.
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

1. Une branche par tâche : `feat/…`, `fix/…`, `docs/…`, `chore/…`.
2. Commits petits, un seul type par commit.
3. Fin de tâche : mettre à jour le `README.md` du jeu si une fonctionnalité change, tout commiter, puis `./outils/livrer.sh` depuis la branche. Il lance `verifier.sh`, fusionne dans `main` (`--no-ff`) et pousse. Ne pas enchaîner ces commandes à la main.
4. Ne jamais forcer un push ni réécrire `main`.
