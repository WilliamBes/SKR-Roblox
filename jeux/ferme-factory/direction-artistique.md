# Ferme Factory : direction artistique

Ligne directrice du jeu. Tout ce qui se voit (personnages, bâtiments, objets, effets, interface) la suit. À relire avant de créer ou retoucher un visuel.

**En une phrase : un dessin animé joyeux, rond et très coloré, lisible sur un téléphone.**

## Les sept règles

1. **Formes rondes et généreuses.** Angles adoucis, volumes trapus. Chez un personnage : grosse tête, gros yeux, grosses mains, grosses bottes, jambes courtes. La silhouette se reconnaît de loin.
2. **Couleurs vibrantes.** Franches, saturées, claires. Chaque objet a une couleur dominante et une couleur d'accent qui tranche. Jamais de gris terne, de brun sale ni d'ensemble tout sombre.
3. **Surfaces lisses.** Matière `SmoothPlastic` par défaut. Pas de matière Roblox à grain (`Fabric`, `Leather`, `Grass`…) sur les personnages et les objets : elles assombrissent, brouillent et font « réaliste ». `Neon` seulement pour ce qui doit attirer l'œil.
4. **Textures dessinées, franches.** Peu de motifs, gros et contrastés : larges carreaux, grosses surpiqûres, rayures, pièces cousues, pois. Ils sont faits en code sur les faces (`SurfaceGui`), jamais avec des images mises en ligne. Un motif invisible à 15 studs est trop fin.
5. **Contour sombre** (`Highlight`, sans remplissage) sur les personnages et ce qui guide le joueur. Couleur prune très foncée, pas noir pur. Roblox en affiche 31 au maximum à la fois : ne pas en mettre sur le décor. Il peut ne pas apparaître sur un appareil réglé au plus bas : la forme et la couleur doivent suffire sans lui.
6. **Expressions et mouvements exagérés.** Grands yeux avec reflets, joues roses, sourcils visibles. Les gestes ont de l'élan et du rebond.
7. **Détail lisible.** Beaucoup de petites pièces bienvenues si elles restent nettes. Détails fins affichés seulement de près, pour les téléphones.

## Palette de départ

| Usage | Couleur (R, V, B) |
| --- | --- |
| Rouge tomate (chemises, toits, alertes) | 240, 62, 58 |
| Bleu vif (toile, eau, accents) | 40, 128, 240 |
| Jaune soleil (paille, or, guidage) | 255, 204, 40 |
| Vert prairie (végétation, validation) | 86, 200, 64 |
| Orange carotte (boutons, fruits) | 255, 138, 30 |
| Violet raisin (accent rare) | 164, 90, 232 |
| Cuir caramel (bottes, ceintures) | 196, 104, 40 |
| Crème (liserés, blancs chauds) | 255, 244, 214 |
| Contour prune | 48, 26, 52 |

Les couleurs de rareté restent celles de `Config.Rarities`.

## Modèle de référence

Le fermier (`src/client/ModeleFermier.luau`, `src/client/Textures.luau`) : proportions, contour, motifs et couleurs. Un nouvel employé part de lui.

## L'existant

Les bâtiments, le décor et les outils faits avant cette charte gardent des matières réalistes et des tons plus sourds. Les reprendre petit à petit, sur demande.

## Avant de livrer un visuel

- Capture de près : motifs nets, pas de pièce qui traverse une autre.
- Capture de loin : silhouette et couleurs se lisent.
- Sur téléphone : pas de chute de fluidité.
