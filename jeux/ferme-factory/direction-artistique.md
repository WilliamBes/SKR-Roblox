# Ferme Factory : direction artistique

Ligne directrice du jeu. Tout ce qui se voit (personnages, bâtiments, objets, décor, effets, interface) la suit. À relire avant de créer ou retoucher un visuel.

**En une phrase : un dessin animé taillé dans le bois, coloré et chaud, détaillé sans être réaliste, lisible sur un téléphone.**

L'objectif qui passe avant tout : **une seule famille**. Deux objets faits par deux sessions différentes doivent sembler sortir de la même main.

## Images de référence

| Image | Ce qu'elle montre |
| --- | --- |
| `references/scene.jpg` | ambiance, lumière, bâtiments, arbres, champs, sol |
| `references/fermier.jpg` | personnage et visage |
| `references/animaux.jpg` | animaux |

En cas de doute entre ce texte et une image, l'image montre l'intention.

## Les règles

### 1. Formes taillées, jamais rondes

- Des blocs francs avec **une seule petite arête cassée**. Jamais d'angles arrondis, de capsules ni de sphères lisses.
- Ce qui tourne (cuves, tuyaux, seaux, roues) : **prisme à pans plats**, de 6 à 12 côtés.
- Arbres, buissons, rochers, cailloux : **à facettes**. Sapins : cônes à pans empilés.
- Planches et bardeaux **un par un**, de teintes voisines, un peu décalés ou de travers.
- Silhouettes trapues et lisibles de loin : grosse tête, grosses mains, grosses bottes.

### 2. Couleurs vives et chaudes

- Toute couleur vient de `src/shared/Palette.luau`. Une nuance se fait avec `clair`, `sombre` ou `varie`, jamais avec une couleur écrite à la main.
- Crème au lieu de blanc pur, encre au lieu de noir pur.
- Un objet a une couleur dominante et une couleur d'accent qui tranche.
- Chaque forme fonce un peu vers le bas, et chaque facette d'un feuillage ou d'un rocher a sa nuance : `Formes` le fait seul.
- Les couleurs de rareté restent celles de `Config.Rarities`.

### 3. Matières : veines sur le bois, le reste lisse

| Matière Roblox | Pour |
| --- | --- |
| `Wood` | planches, poteaux, caisses, manches, clôtures, toits en bois |
| `Slate` | pierres taillées, soubassements, dalles |
| `Ground` | terre des champs |
| `SmoothPlastic` | **tout le reste** : herbe, feuilles, chemins, machines, peau, tissu, animaux |
| `Metal`, `Glass` | cerclages et vitres, avec un léger reflet (0,08 et 0,15) |
| `Neon` | lumières et ce qui guide le joueur |

`Bloc` éclaircit seul la couleur sous `Wood`, `Slate` et `Ground`, qui sinon l'assombrissent. Ne pas utiliser `Grass`, `LeafyGrass`, `Sand`, `Fabric`, `Cobblestone`, `Concrete`, `RoofShingles` ni les autres matières à grain : essayées, elles brouillent et font réaliste.

### 4. Lumière

Soleil d'après-midi, ombres nettes et chaudes : c'est la lumière du jeu, la plupart du temps. Les réglages sont dans `Config.Light`. Le soir (`Config.DayNight`), le ciel devient doré puis mauve ; la nuit est bleue et claire, jamais noire, et les lampes, fenêtres et phares s'allument en jaune chaud. Le style d'éclairage réaliste vient de `default.project.json` (`LightingStyle`, `PrioritizeLightingQuality` **et** `Technology` : sans le troisième, la place s'ouvre en éclairage doux). Roblox n'a pas de ray tracing : c'est cet éclairage qui donne les ombres et les reflets.

### 5. Contour sombre : seulement sur ce qu'on doit toucher

Aucun trait ni contour sur le décor, les bâtiments, les personnages ou les animaux au repos. Un `Highlight` est réservé à ce que le joueur doit toucher **maintenant** (guidage). On le supprime ensuite, on ne le désactive pas. Roblox en affiche 255 au plus par joueur.

### 6. Visages : le même pour tous

- Tête carrée à arête cassée, visage posé à plat.
- Yeux noirs ovales avec **deux reflets blancs**, sourcils fins un peu inclinés, joues roses translucides, petit nez cube, petit sourire avec des dents. Moustache pour le fermier.
- Pas d'iris de couleur, pas de gros nez, pas de blanc d'œil.
- Les animaux ont **les mêmes yeux**.

C'est `src/shared/Visage.luau` : ne pas redessiner un visage à la main.

### 7. Détail : beaucoup, mais net

- Beaucoup de petites pièces (charnières, clous, lattes, poignées, pieds) tant qu'elles restent lisibles. Un motif invisible à 15 studs est trop fin.
- Motifs dessinés (carreaux, surpiqûres) avec `SurfaceGui`, jamais avec des images mises en ligne. Ils ne tiennent pas sur un `MeshPart` : les poser sur une `Part` invisible à peine plus petite, appliquée sur la face plate, rentrée de la largeur de l'arête.

## Par famille

| Famille | À faire |
| --- | --- |
| Bâtiments | soubassement en pierre, murs en planches, poteaux et poutres apparents, toit en bardeaux à rives crème, fenêtres à croisillons, volets et jardinières |
| Machines | corps turquoise ou rouge sur pieds `fer`, pièces mobiles jaunes, cuves à pans, tuyaux à 6 pans |
| Véhicules | fidèles à un vrai modèle ancien : châssis, essieux, moteur, tableau de bord, feux, plaque ; carrosserie tendue (`peau`) d'une couleur franche par véhicule, chrome en `acier` clair, épi doré en emblème ; peu de motifs répétés sur une roue (moins de huit), sinon elle semble tourner à l'envers |
| Nature | troncs et feuillages à facettes, herbe **lisse** couverte d’une prairie de touffes pointues (`client/Herbe`), fleurs cubiques |
| Sol | herbe lisse ; chemins et cour en terre battue lisse, bords irréguliers, ornières, traces de pneus et cailloux ; terre des champs en `Ground` ; trottoirs en grandes dalles à joints, bordure de pierre |
| Montagnes | aucun trait du sommet à la vallée : les arêtes tournent, marquent des paliers et finissent derrière un contrefort boisé ; pointes, dômes et longues crêtes, tous différents (`Sommets`) ; falaises en étages de blocs, chacun décalé de celui du dessous, coupées de pentes boisées et de terrasses ; sapins par bouquets sur les pentes douces ; roche grise en `Slate`, rouge dans les canyons ; herbe sur les replats, neige sur les sommets et les pentes douces ; côté ombre, la roche se refroidit ; plus c'est loin, plus la couleur est peinte vers le ciel (`Config.Relief.air`) |
| Eau du paysage | opaque, plus claire au bord, écume blanche le long des grèves ; cascades en brins clairs, éclairées comme à plat (`jour` de `Couche:face`) pour rester lumineuses à l'ombre |
| Personnages | jambes courtes, grosses bottes, mains pleines, chapeau à pans posé en arrière pour éclairer le visage |
| Animaux | en blocs à arête cassée, couleurs franches, pattes et bec ou museau bien visibles |
| Objets, outils, caisses | arête cassée, cerclages ou lattes, une couleur d'accent ; un outil amélioré change de matière puis gagne des pièces (bois, zinc, émail, cuivre, doré : `Modeles/Seaux`) ; chaque produit a son emballage (cagette, boîte à œufs, sac sur palette) et son logo dans un rond de couleur : blé vert, œuf orange, farine bleue, pain rouge, maïs violet, lait turquoise, gâteau rose (`Modeles/Logos`) |
| Interface | boutons en dégradé, bord fin de la même couleur, tranche et léger reflet en diagonale ; titres en Fredoka One, explications en Nunito ; argent toujours en jaune ; une teinte par sens (`Composants.Tones`) |

## Les briques

Construire avec elles : c'est ce qui garantit la famille.

| Brique | Donne |
| --- | --- |
| `Bloc.part` | pavé à arêtes vives : grand ou de taille variable |
| `Bloc.box` | pavé à arête cassée : petit ou moyen, **de taille fixe** |
| `Bloc.cylinder` | prisme à pans |
| `Bloc.moule` | objet détaillé fondu en une pièce par matière : le moyen normal de faire un modèle riche |
| `Bloc.mur` | sol ou obstacle invisible et simple, sous un modèle moulé sans collision |
| `Batir` | éléments de bâtiments à ajouter dans un moule : soubassement, planches, briques, enduit, poutres, toits (tuiles, chaume, croupe, flèche), lucarnes, fenêtres, portes, cheminées, lanternes, auvents, lierre, fanions |
| `Voirie` | routes, trottoirs, bordures, virages, chemins, cours, dalles, lampadaires, bornes, touffes d'herbe |
| `Roues` | pièces des véhicules : roues et pneus à crampons, ailes, phares, feux, siège, volant, pédalier, épi, et ce qui tourne en roulant (`Tour`) ou avec le guidon (`Direction`) |
| `Jardins`, `Mobilier` | parterres, pots, bacs, haies, murets, palissades, arches, potager, puits ; bancs, charrettes |
| `Nature` | arbres (huit espèces), buissons, rochers, clôtures, palissades |
| `Decor` | fleurs, paille, tonneaux, souches, bordure de champ |
| `Logos` | logo d'un produit dans son rond : en relief (`pastille`) sur les machines, ou imprimé à plat (`imprime`) sur un emballage |
| `Visage.humain`, `Visage.oeil` | visage commun, dessiné dans un moule |
| `Tenues`, `Textures` (côté client) | garde-robe des personnages qui marchent, employés et villageois : tissu, coiffe, coiffure, objet tenu ; treize pièces par personnage, motifs compris. Leurs gestes sont dans `Poses` |
| `Figurine`, `Accessoires`, `Chien`, `Bestiaire` (côté client) | tout ce que l'appareil du joueur anime lui-même : une pièce par articulation, dessinée dans un moule ; objets tenus par les villageois, toujours d'aplomb ; le chien ; canards, moineaux, papillons, abeilles et poissons |
| `Animaux` | les animaux de la ferme |

Ce que les scripts côté client construisent suit les mêmes règles avec `Formes`, `Palette` et `Visage`.

## Pièges techniques

- **Formes fabriquées au démarrage.** `Formes` crée des maillages, ce qui prend quelques millisecondes et fait attendre l'appelant. Après `Formes.fermer()`, une forme encore inconnue est remplacée par une pièce simple. Une forme de `Bloc.box` se fabrique **par taille** : jamais de taille tirée au hasard, et les modèles construits en cours de partie doivent avoir été chauffés au démarrage.
- **Première apparition.** Une forme fabriquée fige l'image une vingtaine de millisecondes la première fois qu'on la voit, petite ou grande. La même, recopiée, ne coûte presque rien : réutiliser une clé de `Bloc.moule` plutôt que d'inventer une forme voisine. Les formes enregistrées sur Roblox n'ont pas ce défaut (« Enregistrer les objets 3D » dans `CLAUDE.md`).
- **Réglage du jeu en ligne.** Sur le jeu publié, il faut activer « Allow Mesh / Image APIs » (Experience Settings > Security). Sans lui, les formes sont remplacées par des blocs et cylindres simples.
- **Démarrage.** Le serveur fabrique toutes les formes, dans l'ordre de `Services/Chantier` : ce que voit le premier joueur, puis le village, puis ce qui s'achète, pendant qu'il joue. Un modèle nouveau se construit à blanc à l'un de ces endroits. Les formes que dessinent les appareils (`client/FormesAppareil`) leur arrivent toutes faites, en deux livraisons : ce qu'il faut pour entrer, puis le reste. Leur mémoire pour en fabriquer est petite. Chaque forme arrête le moteur une vingtaine de millisecondes, petite ou grande : c'est leur **nombre** qui fait attendre. Deux formes toutes pareilles, même dans deux objets, n'en font qu'une.
- **Toujours passer par `Formes`** pour un maillage : un `EditableMesh` non figé n'a pas d'ombre et n'est pas vu par les joueurs.
- **Modèles moulés.** `Bloc.moule(parent, clé, cf, fabrique, options)` : la fabrique reçoit une couche par matière (`m.lisse`, `m.bois`, `m.pierre`, `m.metal`, `m.terre`, `m.verre`, `m.lumiere`, `m.eau`, `m.mur`, `m.toit`) et y ajoute des volumes (`Moule`). La même clé donne la même forme : tout ce qui change (taille, couleur) doit être dans la clé, ou passer par `echelle`, `etire`, `teinte`. Une forme copiée mille fois coûte presque comme une seule ; mille formes différentes font ramer : peu de formes, beaucoup de copies. Chaque matière d'un moule est une forme de plus : l'option `fondre = { "metal", "terre" }` range avec le lisse celles qui ne se voient pas de loin.
- **Budget.** Un petit objet répété : moins de 300 triangles. Un poteau ou une poutre : `pave` avec `axe` (seules les arêtes longues sont cassées), trois fois moins cher. Pas de facettes là où on ne les voit pas (`ouvert`, `bouts = false`).
- **Vu de loin.** Le serveur tire de chaque objet moulé une version allégée (`Formes.leger` : sans les détails de moins de `Config.Far.grain` studs), et chaque appareil l'échange avec la complète quand la différence ne ferait plus que deux ou trois points à l'écran (`client/Lointain`). Rien à faire pour un modèle nouveau, sauf s'il bouge : `mobile = true` dans les options de `Bloc.moule`, ou `Bloc.mobile(modèle)` avant de le poser, sinon sa version allégée reste en arrière. Une couleur portée par de toutes petites pièces (moins de 0,9 stud) disparaît de loin : la donner aussi au volume qu'elles couvrent.
- **Sols superposés.** Deux sols à la même hauteur scintillent. Les hauteurs sont dans `Config.Ground` ; une route et son trottoir se touchent sans se recouvrir.
- **Téléphone.** Ombres coupées et collisions désactivées sur les petites pièces (`Bloc.ghost`). Surveiller le nombre de pièces, surtout ce qui se répète (arbres, cultures, clôtures).

## Écarté, à ne pas réintroduire

Style « jouet » tout rond, grands yeux colorés à gros nez, sol en herbe ou sable texturés, contour sombre sur le décor, matières réalistes et tons sourds.

## Avant de livrer un visuel

- Capture de près : détails nets, aucune pièce qui traverse ou flotte.
- Capture de loin : silhouette et couleurs se lisent.
- À côté des images de référence : même famille.
- Sur téléphone : pas de chute de fluidité.
