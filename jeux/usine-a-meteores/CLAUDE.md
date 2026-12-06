# Usine à Météores

Tycoon de météores. Fonctionnalités listées dans `README.md`.

## Carte

- `src/shared/Config.luau` : TOUS les réglages (prix, chances, mondes, mode test `Config.Studio`).
- `src/shared/Lang.luau` : textes, 1 300 lignes. Ne pas le lire : utiliser l'agent `traducteur`.
- `src/client/Interface.client.luau` : comportement de l’UI, 1 200 lignes. Lire par plages après un Grep.
- `src/client/Composants.luau` : briques et couleurs de l’UI. `Hud.luau` : argent et boutons de gauche.
- `src/server/Services/*` : un service par domaine (Economy, Meteor, Plot, Reward…).
- `outils/simulation.sh` : simule l'économie (temps entre rebirths).

## Règle à ne pas casser

- Tout nouvel achat Robux qui donne de l'argent, change des chances ou tire au hasard : l'ajouter à `Config.RandomItems.blocked` et montrer ses chances avant l'achat (voir `PUBLICATION.md`, section 4).

## Vérifier

- Changement d'équilibrage : `./jeux/usine-a-meteores/outils/simulation.sh` depuis la racine. Toujours avec familiers : le premier rebirth du joueur parfait doit durer 17 min.
