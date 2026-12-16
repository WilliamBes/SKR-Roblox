# Serveur Discord pour tous les jeux

Plan d'un serveur unique pour la communauté de **tous** tes jeux Roblox, plus un texte à donner à Claude Desktop pour le mettre en place. Rien ici n'est créé : Claude (dans cette session) n'a pas d'accès à Discord, voir la section 4.

## 1. Principe

- **Un seul serveur** pour tous les jeux (nom à choisir, par exemple « SKR Games »). Une catégorie commune, puis **une catégorie par jeu** : pour un nouveau jeu, on duplique la catégorie « modèle » et on change le nom.
- On utilise au maximum les **fonctions natives de Discord** (Onboarding, salons Forum, AutoMod, salons d'annonces) : elles ne demandent aucun bot à héberger.
- Au départ : **français et anglais** seulement. Les jeux sont en 15 langues, mais un salon vide par langue donne un serveur qui paraît mort. On ajoute une langue quand des membres la demandent.
- **Âge** : Discord est réservé aux 13 ans et plus. Dis-le dans les règles. Le lancement vise les 16 ans et plus (voir `jeux/usine-a-meteores/LANCEMENT.md`) ; sur un serveur public, reste prudent avec les plus jeunes.

## 2. Structure

### Rôles (du plus haut au plus bas)

| Rôle | Pour qui | Droits |
| --- | --- | --- |
| `Créateur` | toi | administrateur |
| `Modérateur` | les personnes de confiance | expulser, mettre en sourdine, supprimer des messages, gérer les fils. **Pas** administrateur. |
| `Testeur` | joueurs du test public et des bêtas | voit `#tests` |
| `Meteor Factory` (un rôle par jeu) | ceux qui veulent les nouvelles du jeu | seulement recevoir les mentions de ce jeu |
| `Membre` | tout le monde après les règles | écrire et parler |

Les rôles de jeu se choisissent **tout seuls** dans l'Onboarding de Discord (*Paramètres du serveur, Onboarding*, question « Quels jeux te plaisent ? »), sans bot.

### Salons

```
ACCUEIL
  #bienvenue            (lecture seule) liens : jeu, groupe Roblox, règles
  #règles               (lecture seule)
  #annonces             (salon d'annonces, lecture seule) nouvelles de tous les jeux

COMMUNAUTÉ
  #général
  #clips-et-captures    (images et vidéos)
  #suggestions          (forum, étiquettes : Idée, Équilibrage, Nouveau jeu)

METEOR FACTORY        ← catégorie « modèle », à dupliquer pour chaque jeu
  #mises-à-jour         (salon d'annonces, lecture seule) notes de version
  #codes                (lecture seule) un code par message, avec sa date de fin
  #aide-et-bugs         (forum, étiquettes : Bug, Achat, Mobile, Traduction, Sauvegarde)
  #idées-meteor         (forum)

STAFF                 (visible des seuls modérateurs)
  #staff
  #alertes              (reçoit les alertes AutoMod)
  #tests                (visible aussi des testeurs)
```

### Réglages de sécurité (natifs, à activer)

- *Niveau de vérification* : **moyen** au moins (compte vérifié par e-mail et âgé de plus de 5 minutes).
- *Filtre de contenu explicite* : **tous les membres**.
- *AutoMod* : liens d'invitation vers d'autres serveurs, insultes, spam de mentions ; alertes envoyées dans `#alertes`.
- *Authentification à deux facteurs exigée* pour les modérateurs.
- Permissions de `@everyone` : **pas** de mention `@everyone`/`@here`, pas de liens ni de fichiers dans `#général` pour les nouveaux comptes.
- Pas de rôle avec « Administrateur » sauf le tien.

## 3. Textes prêts à coller

**`#règles`** (version courte, à traduire en anglais) :

1. Respecte tout le monde. Pas d'insultes, de harcèlement ni de contenu choquant.
2. Discord est réservé aux 13 ans et plus.
3. **Personne du staff ne te demandera jamais ton mot de passe, ton cookie Roblox ou des Robux.** Si quelqu'un le fait, signale-le.
4. Pas d'échange ni de vente de comptes, de Robux ou d'objets contre de l'argent réel.
5. Pas de publicité pour d'autres serveurs ou jeux.
6. Les bugs vont dans `#aide-et-bugs`, avec ton appareil, ce que tu faisais et si possible une capture.

**Annonce de mise à jour** (`#mises-à-jour`) :

> **Mise à jour du <date>** (@Meteor Factory)
> • Nouveau : …
> • Corrigé : …
> • Équilibrage : …
> Dis-nous ce que tu en penses dans #idées-meteor.

**Annonce de code** (`#codes`) :

> Code : `LAUNCH` · récompense : 5 minutes de revenus et un boost · fin : <date ou « sans limite »>

N'annonce que des codes qui existent dans `Config.Codes`, avec la récompense exacte.

**Modèle de bug** (à épingler dans `#aide-et-bugs`) :

> Appareil et langue : …
> Ce que tu faisais : …
> Ce qui s'est passé / ce que tu attendais : …
> Capture d'écran : …

## 4. Mettre en place avec Claude Desktop

**Ce que je peux et ne peux pas faire.** Cette session Claude (celle du projet) ne peut pas toucher Discord. **Claude Desktop** le peut seulement si tu lui branches un *serveur MCP Discord*, c'est-à-dire un petit programme qui parle à Discord avec un bot. Le catalogue de connecteurs de Claude ne propose pas de connecteur Discord officiel au moment où j'écris ceci.

**Les serveurs MCP Discord qui existent** sont des projets de la communauté, par exemple [HardHeadHackerHead/discord-mcp](https://github.com/HardHeadHackerHead/discord-mcp) ou [SaseQ/discord-mcp](https://mcpservers.org/en/servers/SaseQ/discord-mcp). **Je n'en ai vérifié aucun** et ni Anthropic ni moi ne les garantissons. Un tel programme reçoit le jeton de ton bot, donc le pouvoir d'agir sur ton serveur : lis son code et ses permissions avant de l'installer, choisis-en un récent et très utilisé, et **donne-lui le minimum de droits**.

### Étapes

1. **Serveur d'essai d'abord.** Crée un serveur Discord vide pour les tests : on ne configure ton vrai serveur qu'une fois le résultat vérifié.
2. **Créer le bot** : [Discord Developer Portal](https://discord.com/developers/applications), *New Application*, onglet *Bot*, *Reset Token* pour obtenir le jeton. Ne mets pas ce jeton dans un chat, un fichier du dépôt ou une capture d'écran.
3. **Inviter le bot** avec ces droits seulement : gérer les salons, gérer les rôles, voir les salons, envoyer des messages, gérer les messages. **Jamais « Administrateur ».**
4. **Brancher le serveur MCP** dans Claude Desktop (*Paramètres, Développeur, Modifier la config*), en suivant le mode d'emploi du projet choisi. Le jeton va dans la configuration de ton ordinateur, jamais dans un message.
5. **Tester** sur le serveur d'essai avec le texte ci-dessous.
6. **Refaire sur ton vrai serveur**, puis **réinitialiser le jeton** dans le Developer Portal si tu n'as plus besoin du bot. Le jeton est un mot de passe : si tu l'as collé quelque part par erreur, réinitialise-le tout de suite.

### Texte à donner à Claude Desktop

> Tu es chargé de configurer mon serveur Discord à partir du plan du fichier `docs/discord-serveur.md` (colle-le ici). Commence par **lister ce qui existe déjà** sur le serveur et me proposer le plan de changements **avant de rien modifier**. Puis, dans cet ordre : 1) crée les rôles, 2) crée les catégories et les salons avec leurs permissions, 3) poste les textes des règles et de bienvenue, 4) crée les étiquettes des salons forum. **Règles** : ne supprime et ne renomme rien d'existant sans me demander ; n'attribue le droit « Administrateur » à aucun rôle ; ne donne pas le droit de mentionner `@everyone` ; ne publie rien dans un salon visible de tous sans que j'aie validé le texte ; si une action échoue, arrête-toi et dis-moi laquelle au lieu de la contourner. À la fin, donne-moi la liste exacte de ce qui a été créé.

### Et pour que Claude publie les annonces ensuite

Un **webhook** (un lien de publication par salon, créé dans *Modifier le salon, Intégrations*) suffit pour que Claude poste les mises à jour et les codes, **à ta demande et avec ton texte validé**. Le lien est un secret : on le range dans les secrets de l'environnement de la session, jamais dans un message ni dans le dépôt.

## 5. Checklist

- [ ] Serveur d'essai créé, plan essayé dessus
- [ ] Réglages de sécurité de la section 2 activés
- [ ] Règles et textes d'accueil relus, traduits en anglais
- [ ] Onboarding configuré (choix du jeu)
- [ ] Lien d'invitation permanent mis dans la description du groupe Roblox et du jeu
- [ ] Jeton du bot réinitialisé ou rangé en sécurité
