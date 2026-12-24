# Ferme Factory

Jeu de ferme et d'usine. Spec : `specifications.md`. Plan : `plan-implementation.md`. Fonctionnalités faites : `README.md`.

## Carte

- `src/shared/Config.luau` : TOUS les réglages. Sans API Roblox (tests et simulation le chargent) : couleurs en `{ r, g, b }`.
- `src/shared/Langues/<code>.luau` : textes, un fichier par langue (un script Roblox ne dépasse pas 200 000 caractères), réunis par `src/shared/Lang.luau`. Ne pas les lire en entier : utiliser l'agent `traducteur`.
- `src/shared/*` : le reste est de la logique pure, testée dans `tests/` et réutilisée par la simulation.
- `src/shared/Plan.luau` : routes, trottoirs et chemins calculés depuis `Config` ; `src/shared/Trajets.luau` : parcours des employés. Un nouvel objet au sol doit passer `tests/Zones.test.luau`. Où rien ne pousse : `Config.Farm.bare` (à élargir si un bâtiment grandit) et `Plan.libreVillage` ; une plante semée passe par `Prairie.plante`.
- `src/shared/Relief.luau` : tracé de la rivière, des falaises, des gorges, des sommets et des cascades, calculé depuis `Config.Relief` ; dessiné par `Modeles/Paysage` (`Vallee` et `Montagnes`), animé par `client/Eaux`. La limite où marche le joueur est la rive (`Relief.rive`).
- `src/server/Services/Session.luau` : données, remotes, boucle. Les autres services s'y branchent.
- `src/server/Services/*` : un service par domaine.
- `src/client/Contexte.luau` : ce que les modules d'interface partagent (`ctx.state`, `ctx.send`, `ctx.tr`).
- `outils/simulation.sh` : temps jusqu'à chaque jalon.

## Direction artistique

Tout visuel suit `direction-artistique.md` (formes taillées à arête cassée, couleurs chaudes, veines sur le bois, le reste lisse, visage commun). La lire avant de créer ou retoucher un modèle, un effet ou un écran.

Briques obligatoires : `src/shared/Palette.luau` (couleurs), `src/shared/Formes.luau` (maillages), `src/shared/Visage.luau` (visages), `src/server/Modeles/Bloc.luau` (pièces ; objet détaillé : `Bloc.moule`), `Batir` (éléments de bâtiments), `Jardins`, `Mobilier`, `Voirie`, `Nature`, `Decor`, `Animaux`. Images de référence : `references/`.

## Règles

- Le client demande (`ctx.send`), le serveur vérifie distance, argent, niveau et place avant d'agir.
- Textes écrits dans le monde (panneaux, invites) : créés ou traduits côté client.
- Sauvegarde : pas de tableau à trous ni de clé numérique isolée (limite du DataStore).
- Aucun achat Robux ne donne d'argent, de graines, ni ne change les chances.
- Livrer un bâtiment, un employé ou une amélioration : le retirer de `Config.Soon` (sinon il reste « Coming soon »).
- Nouveau modèle, même construit en cours de partie : le construire aussi à blanc dans `Services/Chantier.luau` (dans `depart` s'il est visible dès l'arrivée, sinon plus tard). La géométrie (`make`) se calcule après coup : rien d'autre ne doit en dépendre, et une couche peut manquer pendant l'essai (`if parts.bois then`). Sinon Studio affiche « Forme fabriquée seule… » (une demi-seconde d'attente par forme) ou « … en cours de partie » (le joueur voit un bloc simple).
- Objet moulé qui bouge (roue, animal, véhicule, caisse portée) : `mobile = true` dans `Bloc.moule` ou `Bloc.mobile(modèle)`. De loin, `client/Lointain` remplace chaque objet par sa version allégée et cache le vrai (`LocalTransparencyModifier`) : ne pas toucher à cette propriété sans demander à `Lointain.remplace`.
- Animation jouée à chaque image chez le joueur : `Regard.suivre()` au début de l'image, puis `Regard.voit(place, rayon)`. Hors de l'écran, ne rien bouger, ou une image sur `Regard.REPOS` si le mouvement doit garder le fil.
- Jour et nuit : `shared/Journee` calcule le ciel, `client/Ciel` le peint, `client/Lumieres` allume ce qui porte l'étiquette `Lampe` (couche `lumiere`) ou `Fenetre` (couche `verre`) ; attribut `Toujours` : allumée le jour aussi. Pour voir une heure donnée, reculer l'attribut `Ouverture` de `workspace`, côté serveur, du nombre de secondes voulu (nuit : 1 040).
- Classements : `RankingService` écrit les lignes dans l'attribut `Lignes` des écrans et place les trois premiers sur les marches (`Podium`) ; `client/Classements` les dessine.

## Tester

Sans Rojo connecté, construire un fichier de place puis l'ouvrir avec l'outil MCP `open_place` :
`rojo build jeux/ferme-factory/default.project.json -o <dossier temporaire>/ferme.rbxlx`.
Fichier local : pas de DataStore, rien n'est sauvegardé.

Mode test (argent, ventes, XP, achats offerts ; `full = true` : ferme complète) : `Config.Studio`. Remettre à zéro avant de commiter.
