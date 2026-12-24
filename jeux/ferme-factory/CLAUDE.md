# Ferme Factory

Jeu de ferme et d'usine. Spec : `specifications.md`. Plan : `plan-implementation.md`. Fonctionnalités faites : `README.md`.

## Carte

- `src/shared/Config.luau` : TOUS les réglages. Sans API Roblox (tests et simulation le chargent) : couleurs en `{ r, g, b }`.
- `src/shared/Langues/<code>.luau` : textes, un fichier par langue (un script Roblox ne dépasse pas 200 000 caractères), réunis par `src/shared/Lang.luau`. Ne pas les lire en entier : utiliser l'agent `traducteur`.
- `src/shared/*` : le reste est de la logique pure, testée dans `tests/` et réutilisée par la simulation.
- `src/shared/Plan.luau` : routes, trottoirs et chemins calculés depuis `Config` ; `src/shared/Trajets.luau` : parcours des employés. Un nouvel objet au sol doit passer `tests/Zones.test.luau`. Où rien ne pousse : `Prairie.free` dans une ferme (`Config.Farm.bare` à élargir si un bâtiment grandit), `Prairie.dehors` ailleurs ; une plante semée passe par `Prairie.plante`. Une touffe fixe (`Voirie.touffe`) a le pied dans la pelouse : jamais sur une route, une dalle, un chemin, une cour ou un plancher.
- `src/shared/Relief.luau` : tracé de la rivière, des falaises, des gorges et des cascades, calculé depuis `Config.Relief` ; les chaînes de montagnes sont dans `Sommets`, les tirages et bruits rejouables dans `Hasard`. Dessiné par `Modeles/Paysage` (`Vallee` et `Montagnes`), animé par `client/Eaux`. Les facettes n'ont qu'une face : une maille retournée laisse voir le ciel (testé). La limite où marche le joueur est la rive (`Relief.rive`).
- `src/server/Services/Session.luau` : données, remotes, boucle. Les autres services s'y branchent.
- `src/server/Services/*` : un service par domaine.
- `src/client/Contexte.luau` : ce que les modules d'interface partagent (`ctx.state`, `ctx.send`, `ctx.tr`).
- `outils/simulation.sh` : temps jusqu'à chaque jalon.
- `outils/enregistrer.sh` : enregistre les objets 3D sur Roblox, juste avant de publier (voir plus bas).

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

## Avant de publier : proposer l'enregistrement des objets 3D

**Demandé par Florian le 24 décembre 2026 : en attente pour l'instant. Avant de publier, demander à l'équipe (Florian et WilliamBes) si on enregistre les objets 3D sur un compte Roblox, et préciser que c'est pour l'optimisation : une entrée dans le jeu plus rapide et moins saccadée.** Ne pas publier sans avoir posé la question, ne rien envoyer sans leur réponse.

Une forme que le jeu fabrique fige l'image une vingtaine de millisecondes la première fois qu'on la voit : d'où une entrée lente et saccadée. Une forme gardée par Roblox arrive toute faite et ne coûte presque rien. `src/server/Registre.json` donne le numéro de celles-là, reconnues à leurs mesures (`shared/Connues`). Une forme absente du registre, ou changée depuis, se fabrique comme avant : pendant le travail sur les modèles, il n'y a rien à faire.

On finit d'abord les modèles : chacun de ceux qui changent après coup serait à renvoyer. Ensuite, recommencer avant chaque publication où des modèles ont changé.

1. Demander aussi sur quel compte Roblox garder les formes : chaque forme nouvelle (1 300 la première fois, dix minutes environ) y devient un objet pour de bon. C'est gratuit. Par défaut, Roblox laisse ces objets utilisables dans tous les jeux. Un autre compte que SoakerTV : changer `COMPTE` dans `outils/enregistrer.luau`.
2. Dans Studio, ouvrir le jeu avec ce compte, en édition, Rojo connecté sur la branche de la tâche. L'outil refuse un autre compte.
3. Lancer `./jeux/ferme-factory/outils/enregistrer.sh` en arrière-plan. Il affiche une ligne à exécuter dans Studio, range le registre au fur et à mesure, et se termine avec le bilan. `enregistrer.sh compter` fait un essai à blanc.
4. Exécuter la ligne par le MCP (`execute_luau`). Studio exige pour cela une place publiée et une autorisation que seul l'utilisateur peut donner : bouton « MCP » en bas à droite de Studio, onglet « MCP Permissions », « Publish & manage assets ». Sinon, il colle la ligne dans la barre de commande, tout en bas de Studio, et clique sur « Exécuter ».
5. L'outil envoie deux formes, les relit, et ne continue que si elles sont intactes. Après un arrêt, relancer le script puis la ligne : rien ne part deux fois.
6. Lancer une partie : aucun objet ne manque, et l'entrée est plus courte que dans le tableau « Optimisation finale » du plan. Livrer `Registre.json`.

## Tester

Sans Rojo connecté, construire un fichier de place puis l'ouvrir avec l'outil MCP `open_place` :
`rojo build jeux/ferme-factory/default.project.json -o <dossier temporaire>/ferme.rbxlx`.
Fichier local : pas de DataStore, rien n'est sauvegardé.

Mode test (argent, ventes, XP, achats offerts ; `full = true` : ferme complète) : `Config.Studio`. Remettre à zéro avant de commiter.

Garder l'application Roblox fermée pendant un essai : en démarrant, elle vide le dossier où Studio garde les formes fabriquées, et tout ce qui n'avait pas encore été affiché devient invisible (fermier, caisses, véhicules, sillons…) jusqu'au prochain Play. `shared/Formes` s'en protège en laissant une copie de chaque forme sous la première ferme (dossier `ReserveStudio`, seulement dans Studio). Ce qui est rangé dans un personnage s'affiche à part : des mannequins portent aussi tout ce qu'un joueur peut tenir ou conduire (un nouvel objet de ce genre s'ajoute à `portes`, dans `Services/Chantier`). Les formes enregistrées sur Roblox ne risquent rien. Un contrôle d'image se fait donc aussi après quelques minutes de jeu, sur des objets jamais montrés jusque-là.
