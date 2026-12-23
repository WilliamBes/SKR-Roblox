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
	{ key = "secret", color = { 40, 28, 60 } },
}

----------------------------------------------------------------------------------------------------
-- La presse
Config.Press = {
	-- Chances de réussite des 2e, 3e et 4e pressions (la 1re donne toujours un jouet)
	odds = { 1, 0.75, 0.60, 0.45 },
	maxPresses = 4,
	jellyBonus = 0.10, -- bloc gelée : chances en plus à chaque pression
	luckBonus = 0.10, -- pass « chance améliorée »
	maxOdds = 0.95,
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
}

-- Les blocs. weight : fréquence des trois ordinaires (toujours les trois, dans un ordre mélangé) ;
-- special : chance qu'un des trois soit remplacé.
Config.Blocks = {
	bubble = { icon = "💰", color = { 70, 200, 255 }, pop = 4 }, -- éclate avec quatre fois plus d'argent
	jelly = { icon = "🍀", color = { 120, 235, 90 } }, -- pressions plus sûres
	rich = { icon = "💎", color = { 255, 95, 190 }, value = 1.5 }, -- le jouet rapporte plus
	jumbo = { icon = "⬆️", color = { 255, 140, 40 }, rarity = 1, special = 0.09 }, -- commence une rareté plus haut
	golden = { icon = "👑", color = { 255, 205, 40 }, value = 3, special = 0.035 }, -- rapporte trois fois plus
	party = { icon = "🎉", color = { 170, 90, 255 }, value = 2, rarity = 1, special = 0.05 }, -- samedi et dimanche seulement
}
Config.BlockOrder = { "bubble", "jelly", "rich" }
Config.SpecialOrder = { "golden", "party", "jumbo" } -- le plus rare d'abord

----------------------------------------------------------------------------------------------------
-- Améliorations. cost × growth^niveau
Config.Upgrades = {
	power = { cost = 20, growth = 1.85, max = 60, factor = 1.32 }, -- gain des jouets × factor par niveau
	speed = { cost = 60, growth = 2.6, max = 10, base = 1.9, min = 0.65 }, -- durée d'une pression, en secondes
	shelf = { cost = 45, growth = 2.35, max = 14 }, -- une place de plus par niveau
}
Config.UpgradeOrder = { "power", "speed", "shelf" }
Config.ShelfStart = 6
Config.ShelfMax = 30 -- places dessinées sur les étagères

----------------------------------------------------------------------------------------------------
-- Rebirth : remet à zéro l'argent, la presse et l'étagère
Config.Rebirth = {
	cost = 1000000,
	growth = { 8, 8, 8, 9, 9 }, -- multiplie le prix à chaque rebirth ; le dernier se répète
	bonus = 0.75, -- gains en plus par rebirth
	start = 0, -- argent de départ après un rebirth
}
-- Une famille de jouets et une presse de plus par rebirth (voir Jouets et Presses)
Config.Families = 5

----------------------------------------------------------------------------------------------------
-- Autour des gains
Config.Collection = { perToy = 0.01, perFamily = 0.10 } -- gains en plus par découverte, et par famille complète (16)
Config.Friends = { bonus = 0.10, tries = 3, retryDelay = 5 }
Config.Offline = { rate = 0.5, max = 6 * 3600, min = 120 }

-- Série quotidienne : minutes de gains (au moins floor), et parfois un bloc spécial offert
Config.Daily = {
	{ minutes = 3, floor = 200 },
	{ minutes = 5, floor = 500 },
	{ minutes = 5, floor = 500, block = "jumbo" },
	{ minutes = 8, floor = 1000 },
	{ minutes = 10, floor = 1500, block = "jumbo" },
	{ minutes = 12, floor = 2000 },
	{ minutes = 20, floor = 5000, block = "golden" },
}

----------------------------------------------------------------------------------------------------
-- Tout le serveur
Config.Giant = {
	every = 600, -- secondes entre deux blocs géants
	first = 240, -- le premier après l'ouverture du serveur
	warning = 15, -- annonce avant la chute
	health = 30, -- coups par joueur présent
	duration = 60, -- il éclate tout seul après ce délai
	reach = 40,
	hitGap = 0.09, -- délai minimal entre deux coups d'un joueur
	rarity = 1, -- crans de rareté en plus
	value = 2,
}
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
-- Achats en Robux. id = 0 : pas encore créé sur Roblox, donc caché en ligne (visible dans Studio).
-- random : modifie ou contient un tirage au hasard, caché aux joueurs que Roblox restreint.
Config.Passes = {
	auto = { id = 0, price = 199, icon = "🤖", tone = "info" },
	fast = { id = 0, price = 99, icon = "⚡", tone = "orange", factor = 2 },
	money = { id = 0, price = 249, icon = "💵", tone = "go", factor = 2 },
	shelf = { id = 0, price = 79, icon = "🧸", tone = "purple", slots = 10 },
	luck = { id = 0, price = 149, icon = "🍀", tone = "mint", random = true },
	vip = { id = 0, price = 399, icon = "👑", tone = "sel", factor = 1.5 },
}
Config.PassOrder = { "vip", "auto", "money", "luck", "fast", "shelf" }
Config.Products = {
	giant = { id = 0, price = 99, icon = "🎁", tone = "pink", random = true },
	rebirth = { id = 0, price = 79, icon = "🔄", tone = "red" },
	toy = { id = 0, price = 149, icon = "🌟", tone = "sel" },
}
Config.ProductOrder = { "toy", "giant", "rebirth" }
Config.DailyToy = { rarity = 6, value = 2 } -- jouet du jour : rareté fixe, affiché avant l'achat
Config.Trial = { seconds = 120, after = 170 } -- essai gratuit de la presse automatique, proposé après 170 s de jeu

----------------------------------------------------------------------------------------------------
-- Sons. gap : délai minimal entre deux fois le même
Config.Sounds = {
	click = { id = "rbxassetid://106984966606682", volume = 0.3, pitch = 1.35, gap = 0.05 },
	select = { id = "rbxassetid://106984966606682", volume = 0.45, pitch = 1, gap = 0.05 },
	level = { id = "rbxassetid://9045111746", volume = 0.55, pitch = 1, gap = 0.2 },
	keep = { id = "rbxassetid://130378474223829", volume = 0.45, pitch = 1, gap = 0.1 },
	good = { id = "rbxassetid://138309872562566", volume = 0.4, pitch = 1, gap = 0.2 },
	bad = { id = "rbxassetid://91501650514390", volume = 0.3, pitch = 1, gap = 0.2 },
	coin = { id = "rbxassetid://130378474223829", volume = 0.14, pitch = 1.5, gap = 0.08 },
	slam = { id = "rbxassetid://9116488438", volume = 0.8, pitch = 1, gap = 0.05 },
	splat = { id = "rbxassetid://9114615466", volume = 0.9, pitch = 1, gap = 0.05 },
	hit = { id = "rbxassetid://106984966606682", volume = 0.6, pitch = 0.7, gap = 0.06 },
}
Config.Music = { volume = 0.16, tracks = { 1842185278, 1835450912, 1839387341, 1846689630 } }

Config.Settings = { music = true, effects = true, shake = true, language = "" }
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
	standColors = {
		{ 255, 92, 172 },
		{ 255, 200, 40 },
		{ 40, 200, 245 },
		{ 130, 225, 60 },
		{ 170, 105, 255 },
		{ 255, 130, 60 },
	},
}
Config.LodDistance = 75 -- au-delà, les jouets des autres stands sont simplifiés

return Config
