# Ferme Factory

Jeu de ferme et d'usine. Spec : `specifications.md`. Plan : `plan-implementation.md`. Fonctionnalités faites : `README.md`.

## Carte

- `src/shared/Config.lua` : TOUS les réglages. Sans API Roblox (tests et simulation le chargent) : couleurs en `{ r, g, b }`.
- `src/shared/Lang.lua` : textes. Une fois traduit, ne plus le lire : utiliser l'agent `traducteur`.
- `src/shared/*` : le reste est de la logique pure, testée dans `tests/` et réutilisée par la simulation.
- `src/server/Services/Session.lua` : données, remotes, boucle. Les autres services s'y branchent.
- `src/server/Services/*` : un service par domaine.
- `src/client/Contexte.lua` : ce que les modules d'interface partagent (`ctx.state`, `ctx.send`, `ctx.tr`).
- `outils/simulation.sh` : temps jusqu'à chaque jalon.

## Direction artistique

Tout visuel suit `direction-artistique.md` (formes taillées à arête cassée, couleurs chaudes, veines sur le bois, le reste lisse, visage commun). La lire avant de créer ou retoucher un modèle, un effet ou un écran.

Briques obligatoires : `src/shared/Palette.lua` (couleurs), `src/shared/Formes.lua` (maillages), `src/shared/Visage.lua` (visages), `src/server/Modeles/Bloc.lua` (pièces), `src/server/Modeles/Animaux.lua`. Images de référence : `references/`.

## Règles

- Le client demande (`ctx.send`), le serveur vérifie distance, argent, niveau et place avant d'agir.
- Textes écrits dans le monde (panneaux, invites) : créés ou traduits côté client.
- Sauvegarde : pas de tableau à trous ni de clé numérique isolée (limite du DataStore).
- Aucun achat Robux ne donne d'argent, de graines, ni ne change les chances.
- Livrer un bâtiment, un employé ou une amélioration : le retirer de `Config.Soon` (sinon il reste « Coming soon »).

## Tester

Sans Rojo connecté, construire un fichier de place puis l'ouvrir avec l'outil MCP `open_place` :
`rojo build jeux/ferme-factory/default.project.json -o <dossier temporaire>/ferme.rbxlx`.
Fichier local : pas de DataStore, rien n'est sauvegardé.

Mode test (argent, ventes, XP, achats offerts) : `Config.Studio`. Remettre à zéro avant de commiter.
