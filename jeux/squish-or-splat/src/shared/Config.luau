-- Tous les réglages du jeu. Module pur (sans API Roblox) : les tests et la simulation le chargent.
-- Couleurs en { r, g, b }.
local Config = {}

Config.DataStoreName = "SquishOrSplat_v1"
Config.MaxPlayers = 6
Config.ActionLimit = 25 -- demandes acceptées par joueur et par seconde

-- Mode test dans Studio. Tout remettre à 0 / false avant de commiter (vérifié par les tests).
Config.Studio = {
	noSave = false, -- n'écrit rien dans la vraie sauvegarde
	money = 0,
	rebirths = 0,
	passes = {} :: { string },
	skipTutorial = false,
}

----------------------------------------------------------------------------------------------------
-- Raretés : chaque pression réussie fait monter d'un cran
Config.Rarities = {
	{ key = "common", color = { 158, 176, 196 } },
	{ key = "uncommon", color = { 92, 214, 92 } },
	{ key = "rare", color = { 58, 160, 255 } },
	{ key = "epic", color = { 176, 92, 255 } },
	{ key = "legendary", color = { 255, 178, 36 } },
	{ key = "mythic", color = { 255, 70, 120 } },
	{ key = "cosmic", color = { 40, 230, 220 } },
	{ key = "divine", color = { 40, 28, 60 } },
	{ key = "secret", color = { 235, 60, 255 } }, -- le jouet secret de la famille : voir Config.Secret
	{ key = "weekly", color = { 255, 96, 60 } }, -- le jouet de la semaine : voir Config.Weekly
}
Config.MaxRarity = 8 -- la plus haute que l'on atteint en pressant ; au-dessus, il n'y a que le jouet secret et celui de la semaine

-- Le jouet secret de chaque famille : il sort tout seul d'un bloc de sa famille, à la première pression.
-- Rien de ce qui s'achète ne change cette chance, et il ne sort ni du bloc géant ni de la boutique.
Config.Secret = { rarity = 9, chance = 0.001, value = 5 }

-- Le jouet de la semaine : le même pour tous, il change chaque vendredi à minuit UTC (voir Semaine et Jouets.Weekly).
-- Il sort d'un bloc neuf, comme le secret, et les achats n'y changent rien non plus.
Config.Weekly = {
	rarity = 10,
	count = 8, -- jouets, chacun sa semaine, puis on recommence
	start = 1798156800, -- vendredi 25 décembre 2026, 0 h UTC : semaine du premier
	chance = 1 / 150, -- par bloc neuf
	sure = 250, -- au plus tard à ce bloc de la semaine
	like = 6, -- il rapporte autant qu'un jouet de cette rareté × value, et vaut cette rareté en duel
	value = 2,
}

----------------------------------------------------------------------------------------------------
-- La presse
Config.Press = {
	-- Chances de réussite des 2e, 3e et 4e pressions (la 1re donne toujours un jouet)
	odds = { 1, 0.75, 0.60, 0.45 },
	maxPresses = 4,
	luckBonus = 0.10, -- pass « chance améliorée »
	maxOdds = 0.95,
	gauge = 5, -- crêpes pour remplir la jauge : la pression risquée suivante est alors garantie
	flatFactor = 0.25, -- une crêpe rapporte quatre fois moins que le jouet qu'elle était
	rarityFactor = 2, -- chaque rareté rapporte deux fois plus que la précédente
	-- Rareté du jouet qui sort à la 1re pression, selon le nombre de crans de puissance.
	-- from : niveau de puissance à partir duquel la ligne s'applique
	base = {
		{ from = 0, chances = { 0.80, 0.17, 0.03 } },
		{ from = 5, chances = { 0.68, 0.24, 0.07, 0.01 } },
		{ from = 10, chances = { 0.55, 0.30, 0.12, 0.03 } },
		{ from = 16, chances = { 0.45, 0.32, 0.17, 0.05, 0.01 } },
		{ from = 24, chances = { 0.35, 0.33, 0.21, 0.09, 0.02 } },
		{ from = 34, chances = { 0.26, 0.32, 0.25, 0.13, 0.04 } },
	},
	pop = 4, -- argent lâché par un bloc qui éclate, en secondes de gain du jouet
	recycle = 12, -- argent d'un jouet trop faible pour l'étagère, en secondes de son gain
	newestFamily = 0.5, -- part des blocs qui viennent de la dernière famille débloquée
	slide = 0.35, -- secondes pour que trois nouveaux blocs arrivent
	choiceTimeout = 45, -- le jouet est gardé tout seul après ce délai
	reach = 45, -- distance maximale à sa presse pour jouer (sans presse automatique)
	voteReach = 60, -- distance pour voter devant la presse d'un autre
	adviceGap = 1.5, -- secondes avant de pouvoir changer le conseil donné
}

-- Versions rares : chaque pression réussie peut en donner une à un jouet qui n'en a pas. chance : par pression ; value : gain multiplié
Config.Variants = {
	big = { chance = 0.06, value = 2, color = { 255, 140, 40 }, size = 1.3 },
	gold = { chance = 0.035, value = 3, color = { 255, 205, 40 } },
	rainbow = { chance = 0.01, value = 8, color = { 255, 110, 220 } },
}
Config.VariantOrder = { "rainbow", "gold", "big" }

-- Fusion : trois jouets identiques de l'étagère (même jouet, même version) en font un seul, de la version suivante.
-- Trois crêpes identiques redeviennent un jouet normal. Il rapporte la somme des trois × bonus.
Config.Fusion = { count = 3, bonus = 1.25, next = { none = "big", big = "gold", gold = "rainbow" } }

-- Série : réussites risquées d'affilée. Chacune lâche seconds × longueur (max au plus) de gain du jouet.
Config.Streak = { seconds = 3, max = 10, pitch = 0.07 }

-- Les blocs. Chaque tour en propose trois différents parmi les ordinaires allumés du joueur (voir Blocs).
-- Effets : pop (argent à l'ouverture ×), odds (chance en plus à chaque pression risquée), value (gain du jouet ×),
-- rarity (raretés en plus au départ), variant (version rare garantie), variants (chance de version rare ×),
-- sure (premières pressions risquées garanties), copies (jouets identiques reçus).
-- unlock : rebirths et argent du jeu pour le débloquer, une fois pour toutes ; pass : vendu en Robux (voir Passes) ;
-- special : chance qu'un des trois soit remplacé. best : poids en plus de ces effets dans le choix automatique.
Config.Blocks = {
	bubble = { icon = "coins", color = { 70, 200, 255 }, pop = 4 },
	jelly = { icon = "clover", color = { 120, 235, 90 }, odds = 0.10 },
	rich = { icon = "gem", color = { 255, 95, 190 }, value = 1.5 },
	twin = { icon = "friends", color = { 255, 120, 90 }, copies = 2, best = 1.7, unlock = { rebirths = 1, cost = 25e6 } },
	prism = { icon = "star", color = { 200, 150, 255 }, variants = 3, best = 1.6, unlock = { rebirths = 2, cost = 500e6 } },
	iron = { icon = "lock", color = { 150, 165, 190 }, sure = 1, best = 1.45, unlock = { rebirths = 3, cost = 10e9 } },
	meteor = { icon = "moon", color = { 225, 75, 45 }, rarity = 2, odds = -0.15, best = 0.8, unlock = { rebirths = 4, cost = 170e9 } },
	royal = { icon = "trophy", color = { 120, 60, 220 }, value = 2.5, pass = "royal" },
	galaxy = { icon = "aura", color = { 50, 60, 170 }, rarity = 1, value = 1.5, pass = "galaxy" },
	jumbo = { icon = "up", color = { 255, 140, 40 }, rarity = 1, variant = "big", special = 0.09 },
	golden = { icon = "crown", color = { 255, 205, 40 }, rarity = 1, variant = "gold", special = 0.035 },
	party = { icon = "party", color = { 170, 90, 255 }, value = 2, rarity = 1, special = 0.05 }, -- samedi et dimanche seulement
}
Config.BlockOrder = { "bubble", "jelly", "rich", "twin", "prism", "iron", "meteor", "royal", "galaxy" }
Config.BlockMin = 3 -- blocs ordinaires que le joueur garde toujours allumés
Config.SpecialOrder = { "golden", "party", "jumbo" } -- le plus rare d'abord

----------------------------------------------------------------------------------------------------
-- Améliorations. cost × growth^niveau. gate : niveau le plus haut avant le premier rebirth, puis niveaux ouverts par rebirth
Config.Upgrades = {
	power = { cost = 20, growth = 1.85, max = 60, factor = 1.32, gate = { 21, 5 } }, -- gain des jouets × factor par niveau
	speed = { cost = 60, growth = 2.6, max = 10, base = 1.9, min = 0.65, gate = { 6, 1 } }, -- durée d'une pression, en secondes
	shelf = { cost = 45, growth = 2.35, max = 24, gate = { 11, 3 } }, -- une place de plus par niveau
}
Config.UpgradeOrder = { "power", "speed", "shelf" }
Config.UpgradeButtons = { "power", "speed" } -- à l'écran ; l'étagère s'améliore en marchant sur un bouton (Pads.upgrade)
Config.ShelfStart = 6
Config.ShelfMax = 50 -- places dessinées sur les étagères (Carte.shelf)
-- Missions d'étagère, dans l'ordre : une place de plus pour toujours chacune. key : compteur suivi (voir Etagere)
Config.ShelfMissions = {
	{ key = "presses", goal = 120 },
	{ key = "fusions", goal = 5 },
	{ key = "giants", goal = 3 },
	{ key = "seen", goal = 25 },
	{ key = "rebirths", goal = 2 },
	{ key = "splats", goal = 120 },
	{ key = "fusions", goal = 50 },
	{ key = "seen", goal = 50 },
	{ key = "presses", goal = 3000 },
	{ key = "rebirths", goal = 6 },
}

----------------------------------------------------------------------------------------------------
-- Rebirth : remet à zéro l'argent, la presse et l'étagère
Config.Rebirth = {
	cost = 6000000,
	growth = { 25, 20, 21, 19, 20, 19 }, -- multiplie le prix à chaque rebirth ; le dernier se répète
	bonus = 0.75, -- gains en plus par rebirth
	start = 0, -- argent de départ après un rebirth
}
-- Une famille de jouets et une presse de plus par rebirth (voir Jouets et Presses)
Config.Families = 5
Config.FamiliesStart = 2 -- familles ouvertes au départ

----------------------------------------------------------------------------------------------------
-- Autour des gains
Config.Collection = {
	perToy = 0.01, -- gains en plus par découverte
	perSecret = 0.05, -- par jouet secret
	perWeekly = 0.03, -- par jouet de la semaine
	perFamily = 0.10, -- par famille complète (16)
	-- Récompenses d'une famille : ses 8 jouets, puis ses 8 crêpes en plus. Un jouet acheté ne compte pas.
	sets = { { tickets = 5, block = "golden" }, { tickets = 10, block = "golden" } },
}
Config.Friends = { bonus = 0.10, tries = 3, retryDelay = 5 }
-- share : une absence rapporte au plus cette part du prix du prochain rebirth
Config.Offline = { rate = 0.5, max = 6 * 3600, min = 120, share = 0.25 }

-- Série quotidienne : minutes de gains (au moins floor), et parfois des blocs spéciaux offerts (count, un par tour)
Config.Daily = {
	{ minutes = 3, floor = 200 },
	{ minutes = 5, floor = 500 },
	{ minutes = 5, floor = 500, block = "jumbo", count = 3 },
	{ minutes = 8, floor = 1000 },
	{ minutes = 10, floor = 1500, block = "jumbo", count = 5 },
	{ minutes = 12, floor = 2000 },
	{ minutes = 20, floor = 5000, block = "golden", count = 5 },
}

-- Cadeaux selon le temps joué dans la journée (at : minutes), et jouet du jour à trouver soi-même
Config.Gifts = {
	{ at = 5, tickets = 1 },
	{ at = 15, block = "jumbo", count = 2 },
	{ at = 30, tickets = 2 },
	{ at = 50, block = "golden", count = 2 },
	{ at = 80, tickets = 3 },
}
Config.Hunt = { rarity = 5, tickets = 3 }

----------------------------------------------------------------------------------------------------
-- Missions : trois à la fois, payées en tickets. goal grandit de growth par mission finie, jusqu'à max.
-- rarity : rareté minimale du jouet gardé. Les trois premières de la liste sont celles d'un nouveau joueur.
Config.Missions = {
	count = 3,
	tickets = 1,
	growth = 0.2,
	pool = {
		{ key = "press", goal = 60, max = 400 },
		{ key = "upgrade", goal = 12, max = 24 },
		{ key = "rare", goal = 8, max = 40, rarity = 3 },
		{ key = "epic", goal = 4, max = 20, rarity = 4 },
		{ key = "streak", goal = 8, max = 12 },
		{ key = "splat", goal = 12, max = 48 },
		{ key = "variant", goal = 4, max = 16 },
	},
}

----------------------------------------------------------------------------------------------------
-- Duel de presses : deux joueurs pressent en même temps, le meilleur jouet gardé gagne. Personne ne perd rien.
Config.Duel = {
	countdown = 3,
	seconds = 45,
	askTimeout = 20,
	cooldown = 60, -- entre deux duels d'un joueur
	win = 60, -- secondes de gains pour le gagnant (les deux en cas d'égalité), et pour l'autre
	lose = 20,
	floor = 50, -- au moins cette somme
	special = 0.5, -- une version rare départage deux jouets de même rareté
	flat = 0.1, -- une crêpe ne vaut presque rien
}

----------------------------------------------------------------------------------------------------
-- Tout le serveur
Config.Giant = {
	every = 600, -- secondes entre deux blocs géants
	first = 240, -- le premier après l'ouverture du serveur
	warning = 30, -- annonce avant la chute, avec un bouton pour y aller
	health = 30, -- coups par joueur présent
	duration = 60, -- il éclate tout seul après ce délai
	reach = 40,
	hitGap = 0.09, -- délai minimal entre deux coups d'un joueur
	rarity = 1, -- crans de rareté en plus
	value = 2,
}
-- Bataille de slime (voir shared/Slime)
Config.Slime = {
	cooldown = 1.5, -- secondes entre deux lancers
	reach = 55, -- distance à laquelle on peut viser quelqu'un
	cone = 0.6, -- cosinus de l'angle de visée : environ 53° de chaque côté du regard
	free = 26, -- longueur du lancer quand personne n'est visé
	speed = 55, -- studs par seconde
	flight = { 0.35, 1 }, -- durée du vol, au moins et au plus
	lead = 24, -- vitesse au plus prise en compte pour viser devant quelqu'un qui court
	radius = 4.5, -- éclaboussure
	height = 9, -- écart de hauteur au-delà duquel elle ne touche pas
	flat = 2, -- secondes en crêpe
	shield = 5, -- secondes sans pouvoir être touché à nouveau, à partir du coup
	bounce = 75, -- vitesse du rebond vers le haut
	home = 28, -- à cette distance de son propre stand, on est protégé
}
-- Cœurs sur les stands : distance à laquelle on peut en mettre un
Config.Hearts = { reach = 32 }
Config.Crush = { cooldown = 5, fall = 0.35, seconds = 10, radius = 8, windup = 1.2 }

----------------------------------------------------------------------------------------------------
-- Échange de crêpes
Config.Trade = {
	reach = 60, -- distance entre les deux joueurs
	slots = 6, -- crêpes différentes par offre
	askTimeout = 20,
	countdown = 3, -- secondes entre les deux validations et l'échange
}

----------------------------------------------------------------------------------------------------
-- La machine à capsules (voir Tirages). weight : poids dans le tirage ; again : chance de tomber sur « Luck » et de relancer
Config.Capsules = {
	again = 0.18,
	againLuck = 2, -- chaque relance double la chance
	maxSteps = 5, -- après cinq « Luck », un objet sort à coup sûr
	luckFrom = 3, -- la chance agit à partir de cette rareté
	boostLuck = 3, -- chance de départ avec la potion achetée
	start = 2, -- tickets offerts à l'arrivée
	presses = 50, -- pressions pour gagner un ticket
	rebirth = 3, -- tickets gagnés par rebirth, bloc géant et récompense du jour
	giant = 1,
	daily = 1,
	slots = 3, -- familiers portés en même temps
	bonus = { 0.03, 0.05, 0.08, 0.13, 0.22, 0.38, 0.65, 1.20 }, -- gains en plus, par rareté
	multi = 3, -- capsules ouvertes en même temps avec le deuxième bouton
	auraFactor = 0.6, -- une aura rapporte un peu moins qu'un familier
	perLevel = 0.25, -- par doublon, jusqu'au niveau maximal
	maxLevel = 5,
	reach = 26, -- distance à la machine pour tirer
	spin = 1.9, -- secondes d'animation par tirage
	luckShow = 1.1, -- secondes pendant lesquelles un « Luck » reste au centre avant d'aller sur le côté
	maxedMinutes = 6, -- un doublon déjà au niveau maximal devient des minutes de gains
	-- name : nom propre inventé, jamais traduit, comme ceux des jouets
	items = {
		{ key = "gummy", name = "Gummeo", kind = "pet", rarity = 1, weight = 145 },
		{ key = "bunny", name = "Bunbun", kind = "pet", rarity = 1, weight = 135 },
		{ key = "bubbles", name = "Bubble Bath", kind = "aura", rarity = 1, weight = 120 },
		{ key = "chick", name = "Cheepster", kind = "pet", rarity = 2, weight = 80 },
		{ key = "fish", name = "Blub Blub", kind = "pet", rarity = 2, weight = 70 },
		{ key = "sparkles", name = "Twinkle Pop", kind = "aura", rarity = 2, weight = 70 },
		{ key = "slime", name = "Slimey Sam", kind = "pet", rarity = 3, weight = 45 },
		{ key = "kitty", name = "Kitty Pop", kind = "pet", rarity = 3, weight = 40 },
		{ key = "confetti", name = "Confetti Storm", kind = "aura", rarity = 3, weight = 35 },
		{ key = "yeti", name = "Yeti Freddy", kind = "pet", rarity = 4, weight = 25 },
		{ key = "hearts", name = "Love Bomb", kind = "aura", rarity = 4, weight = 20 },
		{ key = "dragon", name = "Drakito", kind = "pet", rarity = 5, weight = 12 },
		{ key = "flame", name = "Hot Stuff", kind = "aura", rarity = 5, weight = 9 },
		{ key = "unicorn", name = "Sparklecorn", kind = "pet", rarity = 6, weight = 5 },
		{ key = "thunder", name = "Zap Zap", kind = "aura", rarity = 6, weight = 4 },
		{ key = "whale", name = "Whaley Cosmos", kind = "pet", rarity = 7, weight = 2 },
		{ key = "galaxy", name = "Galaxy Brain", kind = "aura", rarity = 7, weight = 1.5 },
		{ key = "king", name = "King Squish", kind = "pet", rarity = 8, weight = 0.5 },
		{ key = "rainbow", name = "Rainbow Royale", kind = "aura", rarity = 8, weight = 0.4 },
	},
}

----------------------------------------------------------------------------------------------------
-- Classements de la place, tous serveurs confondus
Config.Rankings = { store = "Classement1_", size = 10, first = 15, refresh = 150 }

----------------------------------------------------------------------------------------------------
-- Plaques d'achat au sol : secondes à rester dessus avant que la fenêtre s'ouvre, et rayon
Config.Pads = {
	hold = 0.7,
	radius = 3.4,
	-- Sur le bord de la place : article et angle ; dans le stand du joueur et devant la machine : article, x et z
	plaza = { { "vip", 60 }, { "giant", 120 }, { "money", 229 }, { "toy", 300 } },
	stand = { { "auto", 19, -16.1 }, { "fast", 19, -8.3 }, { "luck", -19, -6 }, { "shelf", -19, -14 } },
	upgrade = { 15.2, -0.8 }, -- dans le stand : bouton qui ajoute une place à l'étagère (x et z)
	upgradeHold = 0.55, -- secondes sur le bouton pour chaque place achetée
	upgradeReach = 9, -- distance au bouton que le serveur accepte
	machine = { { "rolls3", 13, -8 }, { "rolls10", 16.5, 3 }, { "boost", -13, -8 }, { "pets", -16.5, 3 } },
}
Config.SaveOffer = { rarity = 2, seconds = 12 } -- rachat d'un jouet raté : à partir de cette rareté, et durée de l'offre

----------------------------------------------------------------------------------------------------
-- Achats en Robux. id = 0 : pas encore créé sur Roblox, donc caché en ligne (visible dans Studio).
-- random : modifie ou contient un tirage au hasard, caché aux joueurs que Roblox restreint.
Config.Passes = {
	auto = { id = 2132059822, price = 199, icon = "robot", tone = "info" },
	fast = { id = 2128993934, price = 99, icon = "bolt", tone = "orange", factor = 2 },
	money = { id = 2129675914, price = 249, icon = "cash", tone = "go", factor = 2 },
	shelf = { id = 2128645703, price = 79, icon = "teddy", tone = "purple", slots = 10 },
	luck = { id = 2132323357, price = 149, icon = "clover", tone = "mint", random = true },
	vip = { id = 2130613833, price = 399, icon = "crown", tone = "sel", factor = 1.5 },
	pets = { id = 2128237787, price = 149, icon = "pet", tone = "purple", slots = 2 },
	-- Blocs vendus en Robux : un bloc contient un tirage, donc random. Dans la boutique de blocs, pas dans PassOrder.
	royal = { id = 2134584699, price = 149, icon = "trophy", tone = "purple", random = true, block = "royal" },
	galaxy = { id = 2134660512, price = 249, icon = "aura", tone = "info", random = true, block = "galaxy" },
}
Config.PassOrder = { "vip", "auto", "money", "luck", "fast", "shelf", "pets" }
Config.Products = {
	giant = { id = 3750849809, price = 99, icon = "gift", tone = "pink", random = true },
	rebirth = { id = 3750849838, price = 79, icon = "rebirth", tone = "red" },
	toy = { id = 3750849865, price = 149, icon = "star", tone = "sel" },
	save = { id = 3750849899, price = 49, icon = "teddy", tone = "go" }, -- rend le jouet qui vient de finir en crêpe
	rolls3 = { id = 3750849919, price = 69, icon = "capsule", tone = "pink", random = true, rolls = 3 },
	rolls10 = { id = 3750849943, price = 199, icon = "capsule", tone = "sel", random = true, rolls = 10 },
	boost = { id = 3750849966, price = 99, icon = "clover", tone = "mint", random = true, rolls = 10 }, -- chance × boostLuck pour 10 tirages
}
Config.ProductOrder = { "toy", "giant", "rebirth" } -- ceux de la boutique ; les autres se proposent au bon moment
Config.DailyToy = { rarity = 6, value = 2 } -- jouet du jour : rareté fixe, affiché avant l'achat
-- Tutoriel : secondes de jeu avant de montrer les tirages gratuits, et durée avant d'abandonner une étape ignorée
Config.Tutorial = { roll = 50, giveUp = 90, upgrade = 12 } -- secondes : 1er tirage, abandon d'une étape ignorée, abandon de la 1re amélioration
Config.Trial = { seconds = 120, after = 300, calm = 40 } -- essai gratuit de la presse automatique, proposé après 300 s de jeu, et jamais à moins de 40 s d'un bloc géant

----------------------------------------------------------------------------------------------------
-- Sons. gap : délai minimal entre deux fois le même ; channel : le volume réglable dont il dépend (voir Settings)
Config.SoundChannels = { "music", "press", "rewards", "clicks" }
Config.Sounds = {
	click = { id = "rbxassetid://106984966606682", volume = 0.3, pitch = 1.35, gap = 0.05, channel = "clicks" },
	select = { id = "rbxassetid://106984966606682", volume = 0.45, pitch = 1, gap = 0.05, channel = "clicks" },
	upgrade = { id = "rbxassetid://130378474223829", volume = 0.1, pitch = 1.2, gap = 0.08, channel = "clicks" }, -- à chaque amélioration : discret
	level = { id = "rbxassetid://9045111746", volume = 0.55, pitch = 1, gap = 0.2, channel = "rewards" },
	keep = { id = "rbxassetid://130378474223829", volume = 0.45, pitch = 1, gap = 0.1, channel = "rewards" },
	good = { id = "rbxassetid://138309872562566", volume = 0.4, pitch = 1, gap = 0.2, channel = "rewards" },
	bad = { id = "rbxassetid://91501650514390", volume = 0.3, pitch = 1, gap = 0.2, channel = "rewards" },
	coin = { id = "rbxassetid://130378474223829", volume = 0.14, pitch = 1.5, gap = 0.08, channel = "rewards" },
	slam = { id = "rbxassetid://9116488438", volume = 0.8, pitch = 1, gap = 0.05, channel = "press" },
	splat = { id = "rbxassetid://9114615466", volume = 0.9, pitch = 1, gap = 0.05, channel = "press" },
	hit = { id = "rbxassetid://106984966606682", volume = 0.6, pitch = 0.7, gap = 0.06, channel = "press" },
}
Config.Music = { volume = 0.16, tracks = { 1842185278, 1835450912, 1839387341, 1846689630 } }

-- Planche des icônes de l'interface (assets/icones.png, dessinée par outils/icones.js)
Config.IconSheet = "rbxassetid://92402126749039" -- planche assets/icones.png envoyée sur Roblox

-- Volumes de 0 à 1
Config.Settings = { music = 1, press = 1, rewards = 1, clicks = 1, shake = false, slime = true, language = "" }
Config.ResetCooldown = 10 -- secondes entre deux remises à zéro d'un joueur
Config.Languages = {
	{ "en", "English" }, { "fr", "Français" }, { "es", "Español" }, { "pt", "Português" }, { "de", "Deutsch" },
	{ "it", "Italiano" }, { "ru", "Русский" }, { "tr", "Türkçe" }, { "id", "Indonesia" }, { "pl", "Polski" },
	{ "ja", "日本語" }, { "ko", "한국어" }, { "zh", "中文" }, { "vi", "Tiếng Việt" }, { "th", "ไทย" },
}

----------------------------------------------------------------------------------------------------
-- Vue devant la presse : hauteur, recul, hauteur visée ; sous ce rapport largeur/hauteur, la caméra recule. near : rapprochement quand un jouet est sur la presse
Config.Camera = { height = 11, back = 27, look = 4, aspect = 1.6, near = 0.8 }

----------------------------------------------------------------------------------------------------
-- La carte : six stands en cercle, tournés vers la place
Config.Map = {
	standDistance = 92,
	standSize = { 46, 40 }, -- largeur, profondeur
	plaza = 44, -- rayon de la place
	ground = 175,
	crush = { 0, 0, -20 }, -- presse à joueurs
	giant = { 0, 0, 18 }, -- bloc géant
	capsules = 62, -- distances au centre : machine à capsules, classements, plaques d'achat
	rankings = 66,
	pads = 47,
	week = { 300, 31 }, -- socle du jouet de la semaine : angle et distance au centre
	standColors = {
		{ 255, 92, 172 },
		{ 255, 200, 40 },
		{ 40, 200, 245 },
		{ 130, 225, 60 },
		{ 170, 105, 255 },
		{ 255, 130, 60 },
	},
}
-- La boutique de blocs sur la carte : angle et distance au centre ; socles en arc (nombre, rayon, premier angle, écart, hauteur du
-- premier, et ce que gagne chaque socle suivant pour que les étiquettes ne se cachent pas)
Config.BlockShop = {
	angle = 240,
	distance = 65,
	count = 6,
	arc = 11,
	first = 36,
	step = 24,
	height = 2.2,
	rise = 2.7,
	pad = -7.4, -- plaque qui ouvre la fenêtre, devant le comptoir
	reach = 22, -- distance du centre où le bouton de la boutique apparaît
	near = 6, -- distance d'un socle où son bloc est proposé
	turn = 8, -- préférence pour le bloc que le joueur regarde (studs ajoutés à un bloc dans son dos)
	touch = 45, -- distance d'où l'on peut toucher un bloc
	leave = 6, -- pas à faire pour oublier le bloc touché
	sign = { 0, 11.2, -5.6 }, -- milieu de l'enseigne
	roof = 17.4, -- hauteur du bloc géant
}
Config.LodDistance = 75 -- au-delà, les jouets des autres stands sont simplifiés

return Config
