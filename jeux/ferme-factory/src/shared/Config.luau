-- TOUS les réglages du jeu. Aucun nombre réglable ne vit ailleurs.
-- Ce module n'utilise aucune API Roblox : les tests et la simulation le chargent hors Studio.
-- Les couleurs sont donc des listes { rouge, vert, bleu }.
local Config = {}

Config.DataStoreName = "FermeFactory_v1"
Config.MaxPlayers = 4 -- à régler aussi dans les paramètres du jeu : un joueur par ferme

-- Mode test, dans Studio seulement. Dès qu'une valeur est active, rien n'est sauvegardé.
Config.Studio = {
	money = 0, -- argent minimum à l'arrivée
	sales = 0, -- ventes déjà faites (elles font apparaître les boutons d'achat)
	xp = 0, -- XP minimum de chaque bâtiment
	owned = {}, -- achats déjà faits, par exemple { "coop", "farmer" }
	friends = 0, -- amis présents simulés, pour voir leur bonus
	upgrades = {}, -- rangs déjà achetés, par exemple { field = { plots = 5 } }
}
-- Argent du joueur tant que le mode admin est allumé (bouton affiché dans Studio seulement)
Config.AdminMoney = 1e9

-- Nombre d'actions du client acceptées par seconde et par joueur
Config.ActionLimit = 30
-- Remise à zéro de la progression (Réglages) : le serveur n'agit que si la confirmation suit la première demande
-- de moins de `window` secondes
Config.Reset = { window = 60 }
-- Événements gardés dans la fenêtre des notifications
Config.Notifications = 10
-- Écran de chargement (client/ReplicatedFirst) : temps minimal affiché, durée du fondu, abandon de l'attente,
-- settle, view : délai avant de montrer la ferme, puis temps où on la voit, en secondes.
-- camera, target : vue de la ferme en fond, dans le repère de la ferme (z négatif vers la route), en studs ; tips : nombre d'astuces (tip_1…)
Config.Loading = { minimum = 1.2, fade = 0.6, timeout = 40, settle = 0.4, view = 1.2, tips = 3, camera = { 75, 48, -215 }, target = { 0, 4, -70 } }
-- Secondes avant de répéter le même conseil à un joueur (« Seau vide »…)
Config.HintDelay = 3
-- Distance maximale pour se servir d'une invite (réservoir, caisses, marchand), en studs
Config.PromptReach = 18

----------------------------------------------------------------------------------------------------
-- Raretés

-- L'ordre donne l'indice : 1 commun, 2 rare, 3 légendaire. price : multiplicateur du prix de vente. color : dans
-- le monde ; tone : teinte à l'écran (voir client/Composants).
Config.Rarities = {
	{ key = "common", color = { 140, 170, 115 }, tone = "go", price = 1 },
	{ key = "rare", color = { 60, 145, 245 }, tone = "info", price = 3 },
	{ key = "legendary", color = { 255, 185, 30 }, tone = "sel", price = 10 },
}
-- Chances d'une graine à l'ouverture d'un sac, en %
Config.SeedOdds = { 90, 9, 1 }
-- Chances du produit d'un bâtiment selon la moyenne des entrées : toutes communes, rares, puis légendaires
Config.Transmission = {
	{ 90, 9, 1 },
	{ 45, 45, 10 },
	{ 15, 45, 40 },
}

----------------------------------------------------------------------------------------------------
-- Items et marché

Config.ItemOrder = { "wheat", "egg", "flour", "brioche" }
-- price : prix de marché d'un objet commun, en $
Config.Items = {
	wheat = { price = 0.10, icon = "🌾", color = { 235, 195, 70 } },
	egg = { price = 0.50, icon = "🥚", color = { 250, 240, 220 } },
	flour = { price = 0.45, icon = "🥣", color = { 245, 235, 205 } },
	brioche = { price = 2.50, icon = "🍞", color = { 215, 135, 55 } },
}

Config.Market = {
	interval = 60, -- secondes entre deux changements de prix
	maxStep = 0.05, -- variation maximale à chaque changement
	min = 0.5, -- bornes, en multiple du prix de marché
	max = 1.5,
	history = 30, -- points gardés pour la courbe
}

Config.StartMoney = 1
Config.SeedPrice = 0.03
-- Achat de graines : jusqu'à reveal graines d'un coup, chacune se retourne ; au-delà, on ne montre que le total par rareté
-- amounts : nombres proposés d'un appui, avant « Max »
Config.SeedPurchase = { reveal = 50, amounts = { 10, 50, 100 } }
Config.StartSeeds = 81 -- sac offert à l'arrivée : de quoi planter la première parcelle
Config.RescueSeeds = 8 -- graines offertes à qui n'a plus rien pour repartir

----------------------------------------------------------------------------------------------------
-- Bâtiments

Config.BuildingOrder = { "tank", "field", "coop", "mill", "bakery", "barn" }
-- Ce qui a un niveau et un arbre d'améliorations : le personnage (« player »), puis les bâtiments
Config.TreeOrder = { "player", "tank", "field", "coop", "mill", "bakery", "barn" }
Config.BuildingIcons = { player = "personnage", tank = "💧", field = "🌾", coop = "🐔", mill = "🥣", bakery = "🍞", barn = "📦" }
Config.StartOwned = { "player", "tank", "field" }

-- Recettes des bâtiments qui transforment. water : unités d'eau ; seconds : durée d'une fournée.
Config.Recipes = {
	coop = { inputs = { wheat = 2 }, water = 1, output = "egg", seconds = 20 },
	mill = { inputs = { wheat = 3 }, water = 0, output = "flour", seconds = 10 },
	bakery = { inputs = { flour = 2, egg = 1 }, water = 1, output = "brioche", seconds = 30 },
}
Config.BuildingWater = 100 -- réserve d'eau d'un bâtiment qui en consomme

Config.Field = {
	size = 9, -- cases par côté d'une parcelle : trois zones de 3 × 3 de large
	growSeconds = 30, -- pousse d'un plant arrosé
	drySlowdown = 10, -- sans eau, la pousse dure 10 fois plus
	reach = 26, -- distance maximale pour agir sur une case, en studs
	waterPrice = 0.004, -- $ par unité d'eau tirée au réservoir sans forage
	workInterval = 0.2, -- secondes entre deux gestes quand le joueur garde le bouton appuyé
	workRadius = 10, -- jusqu'où le bouton « travailler » cherche une case autour du joueur
	buttonRadius = 14, -- le bouton « travailler » apparaît à cette distance d'une de ses cases
	stages = { 20, 8 }, -- secondes restantes sous lesquelles le plant grandit d'un cran
	drawDistance = 220, -- au-delà, les plants ne sont pas dessinés (téléphones)
	detailDistance = 50, -- en deçà, grains, feuilles et cailloux sont dessinés (téléphones)
}
-- Zone où un bâtiment pose ses caisses, en studs. zone : largeur et profondeur. floor : caisses au sol, leur
-- écart et la place de la première rangée. shelf : étagère en bois ajoutée à chaque rang de la branche qui
-- donne de la place (first : hauteur du premier plateau, gap : écart entre plateaux, perLevel : caisses par
-- plateau). reach : distance à laquelle l'invite apparaît. detail : distance à laquelle un panneau détaille les
-- raretés de chaque objet compté.
Config.Storage = {
	zone = { 18, 10 },
	floor = { columns = 3, rows = 2, gapX = 3.7, gapZ = 3.2, front = -2.8 },
	shelf = { width = 5.8, depth = 2.3, first = 0.6, gap = 2.6, levels = 3, perLevel = 2, gapX = 2.85 },
	shelves = { field = "output", coop = "output", mill = "output", bakery = "output", barn = "capacity" },
	reach = 12,
	detail = 20,
	faded = 0.7, -- transparence des quantités écrites, vues de plus loin que detail
}

-- Transporteurs : ce que chaque bâtiment source produit, où cela peut aller (seules les destinations
-- achetées comptent) et les parts de départ. FlowOrder : ordre des sources dans le menu.
Config.FlowOrder = { "field", "coop" }
Config.FlowStep = 10 -- points de pourcentage ajoutés ou retirés à chaque appui dans le menu des livraisons
Config.Flows = {
	field = { item = "wheat", to = { "coop", "barn" }, default = { coop = 50, barn = 50 } },
	coop = { item = "egg", to = { "barn" }, default = { barn = 100 } },
}

-- Houe selon le rang « tools » du personnage : côté de la zone labourée
Config.Tools = {
	{ hoe = 1 },
	{ hoe = 2 },
	{ hoe = 3 },
}
-- Seau selon le rang « bucket » du personnage : côté de la zone arrosée, contenance (81 = une parcelle
-- entière, 9 × 9 cases, arrosée avec un seul seau)
Config.Buckets = {
	{ pour = 1, can = 32 },
	{ pour = 2, can = 81 },
	{ pour = 3, can = 150 },
}

-- XP nécessaire pour atteindre le niveau n : base × (n − 1) ^ power. 1 objet produit = 1 XP, et
-- pour le réservoir 1 unité d'eau utilisée = 1 XP (case arrosée ou eau donnée à un bâtiment).
-- Le personnage gagne toute l'XP de sa ferme : un blé arrosé lui en donne 2, d'où sa base double du champ.
Config.Levels = {
	player = { base = 40, power = 1.8 },
	tank = { base = 30, power = 1.8 },
	field = { base = 20, power = 1.8 },
	coop = { base = 4, power = 1.8 },
	mill = { base = 6, power = 1.8 },
	bakery = { base = 3, power = 1.8 },
	barn = { base = 60, power = 1.8 },
}

----------------------------------------------------------------------------------------------------
-- Arbres d'améliorations
-- Chaque branche : values[rang + 1] = effet à ce rang ; costs[rang] et levels[rang] = prix et niveau
-- du bâtiment exigés pour atteindre ce rang. employee : branche ouverte une fois cet employé engagé.
-- needs : branche débloquée par une autre, à son rang needsRank (le premier par défaut). Elle n'apparaît qu'à ce
-- moment-là, et pousse dans l'arbre depuis la case qui la débloque.
-- output : nombre de caisses que la zone de stockage peut contenir, autant que de places au sol et sur les
-- étagères (voir Config.Storage).
-- icon : dessin des cases ; tone : teinte des cases (voir client/Composants) ; name : textes de la branche dans
-- Lang (branch_, up_, upinfo_, unit_) quand sa clé ne suffit pas.

local OUTPUT = "info"
local INPUT = "go"
local SPEED = "red"
local PACK = "purple"
local SPECIAL = "orange"
local WORKER = "pink"


Config.Trees = {
	-- Ce qui concerne le joueur lui-même. Le fermier a ses propres outils (branches farmer… du champ)
	player = {
		-- Véhicule : rang dans Config.VehicleOrder. Chacun porte plus de caisses que le précédent.
		-- bend : case où cette longue branche tourne, pour tenir à l'écran
		{ key = "vehicle", icon = "gyropode", tone = "info", bend = 2, values = { 1, 2, 3, 4, 5, 6, 7, 8 }, costs = { 8, 20, 45, 90, 160, 280, 500 }, levels = { 4, 6, 8, 10, 13, 16, 20 } },
		-- Seau : contenance et zone arrosée (voir Config.Buckets). Premier rang à 3 $, dès la première récolte
		{ key = "bucket", icon = "seau", tone = SPEED, values = { 1, 2, 3 }, costs = { 3, 30 }, levels = { 2, 4 } },
		-- Vitesse de marche, en multiple de Config.WalkSpeed
		{ key = "walk", icon = "botte", tone = PACK, values = { 1, 1.08, 1.16, 1.24, 1.32 }, costs = { 4, 18, 70, 240 }, levels = { 2, 5, 8, 11 } },
		-- Réserve de graines : nombre de graines que la ferme peut garder
		{ key = "seeds", icon = "🌱", tone = INPUT, values = { 128, 256, 512, 1000, 2500 }, costs = { 3, 12, 45, 150 }, levels = { 3, 5, 7, 9 } },
		{ key = "tools", icon = "houe", tone = SPECIAL, values = { 1, 2, 3 }, costs = { 3, 30 }, levels = { 2, 6 } },
	},
	tank = {
		-- La capacité garde l'eau pompée : elle ne sert qu'avec le forage
		{ key = "capacity", icon = "💧", name = "tank", needs = "drill", tone = OUTPUT, values = { 100, 250, 600, 1500, 4000 }, costs = { 3, 15, 60, 220 }, levels = { 1, 3, 5, 7 } },
		-- Forage : eau gratuite, en unités par seconde
		{ key = "drill", icon = "🛢️", tone = SPECIAL, values = { 0, 1, 2, 4, 8 }, costs = { 15, 40, 120, 350 }, levels = { 2, 4, 6, 8 } },
		-- Tuyaux : 1 arrose le champ, 2 abreuve aussi les bâtiments
		{ key = "pipes", icon = "🚿", tone = INPUT, values = { 0, 1, 2 }, costs = { 18, 90 }, levels = { 3, 6 } },
	},
	field = {
		{ key = "plots", icon = "🗺️", tone = SPECIAL, values = { 1, 2, 3, 4, 5, 6 }, costs = { 10, 30, 75, 180, 400 }, levels = { 3, 6, 8, 10, 12 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 6, 12, 18, 24, 30, 36 }, costs = { 2, 9, 30, 90, 260 }, levels = { 2, 4, 6, 8, 10 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = { 100, 250, 500, 1000 }, costs = { 6, 40, 200 }, levels = { 4, 7, 10 } },
		-- Vitesse de pousse
		{ key = "speed", icon = "⚡", name = "growth", tone = "sel", values = { 1, 1.15, 1.3, 1.5, 1.75, 2 }, costs = { 5, 15, 45, 140, 420 }, levels = { 3, 5, 7, 9, 11 } },
		{ key = "worker", icon = "👷", tone = WORKER, employee = "farmer", values = { 1, 1.35, 1.75, 2.3, 3 }, costs = { 25, 80, 220, 600 }, levels = { 6, 8, 10, 12 } },
		-- Largeur de chaque geste du fermier, une fois sa vitesse améliorée trois fois
		{ key = "farmerHoe", icon = "houe", tone = WORKER, employee = "farmer", needs = "worker", needsRank = 3, values = { 1, 2, 3 }, costs = { 90, 320 }, levels = { 10, 12 } },
		{ key = "farmerSeed", icon = "🌱", tone = WORKER, employee = "farmer", needs = "worker", needsRank = 3, values = { 1, 2, 3 }, costs = { 110, 380 }, levels = { 10, 12 } },
		{ key = "farmerCan", icon = "seau", tone = WORKER, employee = "farmer", needs = "worker", needsRank = 3, values = { 1, 2, 3 }, costs = { 90, 320 }, levels = { 10, 12 } },
		{ key = "farmerSickle", icon = "🌾", tone = WORKER, employee = "farmer", needs = "worker", needsRank = 3, values = { 1, 2, 3 }, costs = { 130, 450 }, levels = { 10, 12 } },
	},
	coop = {
		{ key = "input", icon = "🌾", tone = INPUT, values = { 100, 200, 400, 800, 1600 }, costs = { 6, 20, 60, 180 }, levels = { 2, 4, 6, 8 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 6, 12, 18, 24, 30 }, costs = { 6, 20, 60, 180 }, levels = { 2, 4, 6, 8 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = { 100, 250, 500, 1000 }, costs = { 12, 60, 240 }, levels = { 3, 6, 9 } },
		-- Vitesse : divise la durée d'une fournée
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.4, 2, 2.8, 4, 5.5 }, costs = { 10, 28, 80, 220, 600 }, levels = { 2, 3, 5, 7, 9 } },
		-- Broyeur : œufs en plus par fournée (0,25 = un œuf de plus toutes les 4 fournées)
		{ key = "grinder", icon = "⚙️", tone = SPECIAL, values = { 0, 0.25, 0.6, 1 }, costs = { 25, 100, 350 }, levels = { 3, 5, 8 } },
		{ key = "worker", icon = "👷", tone = WORKER, employee = "keeper", values = { 1, 1.4, 2, 2.8 }, costs = { 40, 130, 380 }, levels = { 5, 7, 9 } },
	},
	mill = {
		{ key = "input", icon = "🌾", tone = INPUT, values = { 150, 300, 600, 1200, 2500 }, costs = { 20, 50, 130, 330 }, levels = { 2, 4, 6, 8 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 6, 12, 18, 24, 30 }, costs = { 20, 50, 130, 330 }, levels = { 2, 4, 6, 8 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = { 100, 250, 500, 1000 }, costs = { 40, 150, 450 }, levels = { 3, 6, 9 } },
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.4, 2, 2.8, 4, 5.5 }, costs = { 30, 75, 180, 400, 800 }, levels = { 2, 3, 5, 7, 9 } },
		{ key = "worker", icon = "👷", tone = WORKER, employee = "artisan", values = { 1, 1.4, 2, 2.8 }, costs = { 75, 200, 500 }, levels = { 5, 7, 9 } },
	},
	bakery = {
		{ key = "input", icon = "🌾", tone = INPUT, values = { 100, 200, 400, 800, 1600 }, costs = { 42, 110, 240, 560 }, levels = { 2, 4, 6, 8 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 6, 12, 18, 24, 30 }, costs = { 42, 110, 240, 560 }, levels = { 2, 4, 6, 8 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = { 100, 250, 500, 1000 }, costs = { 77, 280, 770 }, levels = { 3, 6, 9 } },
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.35, 1.8, 2.4, 3.2, 4.2 }, costs = { 63, 140, 320, 670, 1400 }, levels = { 2, 3, 5, 7, 9 } },
		-- Fours : fournées menées en même temps
		{ key = "ovens", icon = "🔥", tone = SPECIAL, values = { 1, 2, 3, 4 }, costs = { 120, 420, 1230 }, levels = { 3, 6, 9 } },
		{ key = "worker", icon = "👷", tone = WORKER, employee = "baker", values = { 1, 1.4, 2, 2.8 }, costs = { 210, 530, 1230 }, levels = { 5, 7, 9 } },
	},
	barn = {
		-- Capacité en nombre de caisses
		{ key = "capacity", icon = "📦", tone = OUTPUT, values = { 12, 24, 40, 70, 120 }, costs = { 20, 70, 220, 700 }, levels = { 1, 3, 5, 7 } },
		{ key = "porters", icon = "👷", tone = WORKER, employee = "porter", values = { 1, 2, 3 }, costs = { 90, 450 }, levels = { 3, 6 } },
		{ key = "speed", icon = "⚡", name = "pace", tone = SPEED, employee = "porter", values = { 1, 1.3, 1.7, 2.2 }, costs = { 50, 160, 500 }, levels = { 2, 4, 6 } },
		-- Charrette : caisses portées à chaque voyage
		{ key = "cart", icon = "🛒", tone = SPECIAL, employee = "porter", values = { 1, 2, 4 }, costs = { 70, 400 }, levels = { 2, 5 } },
	},
}

----------------------------------------------------------------------------------------------------
-- Boutons d'achat au sol
-- requires : owned (achats déjà faits), level (niveaux de bâtiments), sales (ventes réalisées).
-- owned et sales font apparaître le bouton ; level le laisse visible mais verrouillé.

Config.Buttons = {
	{ key = "coop", category = "building", price = 5, requires = { sales = 1 } },
	-- Montré dès l'arrivée, verrouillé par le niveau : le joueur voit vers quoi il va
	{ key = "farmer", category = "employee", price = 14, requires = { level = { field = 5 } } },
	{ key = "barn", category = "building", price = 20, requires = { owned = { "coop" } } },
	{ key = "keeper", category = "employee", price = 30, requires = { owned = { "coop" }, level = { coop = 4 } } },
	{ key = "porter", category = "employee", price = 40, requires = { owned = { "barn", "farmer" } } },
	{ key = "mill", category = "building", price = 90, requires = { owned = { "barn", "farmer" }, level = { field = 8 } } },
	{ key = "beltMill", category = "conveyor", price = 60, requires = { owned = { "mill" } } },
	{ key = "artisan", category = "employee", price = 90, requires = { owned = { "mill" }, level = { mill = 4 } } },
	{ key = "courier", category = "employee", price = 100, requires = { owned = { "porter" } } },
	{ key = "bakery", category = "building", price = 180, requires = { owned = { "mill", "keeper" }, level = { coop = 5, mill = 5 } } },
	{ key = "beltFlour", category = "conveyor", price = 70, requires = { owned = { "bakery" } } },
	{ key = "beltEgg", category = "conveyor", price = 70, requires = { owned = { "bakery" } } },
	{ key = "baker", category = "employee", price = 300, requires = { owned = { "bakery" }, level = { bakery = 5 } } },
}

-- Contenu pas encore dans le jeu : affiché « Bientôt » et non achetable. Chaque étape du plan retire
-- d'ici ce qu'elle livre. La simulation ignore cette liste.
Config.Soon = {
	buttons = {
		mill = true, beltMill = true, artisan = true,
		bakery = true, beltFlour = true, beltEgg = true, baker = true,
	},
	-- Nombre de rangs déjà disponibles dans ces branches
	ranks = {},
}

-- Pastilles au sol : boutons d'achat et panneaux d'amélioration, distances en studs
Config.Pads = {
	radius = 3.6, -- marcher à cette distance du centre achète, ou ouvre l'arbre
	height = 9, -- écart de hauteur toléré (le pilote du dirigeable est en l'air)
	leave = 14, -- l'arbre se ferme quand on s'éloigne d'autant (moins que PromptReach)
	buttonSize = 0.75, -- taille des boutons d'achat, en part de celle des panneaux d'amélioration
	-- Nom et prix au-dessus d'un bouton, ou nom d'un panneau : hauteur, et distance à laquelle ils apparaissent
	labelAbove = 4.5,
	labelReach = 30,
	levelReach = 70, -- niveau écrit au-dessus d'un bâtiment
	again = 5, -- l'invite qui rouvre l'arbre d'un panneau apparaît à cette distance
}

----------------------------------------------------------------------------------------------------
-- Employés, transport et véhicules

Config.Workers = {
	-- actionSeconds : durée d’un geste (il ne profite pas de la houe du joueur) ; runSpeed : studs par seconde
	-- quand il change de parcelle ; retry : secondes avant de regarder de nouveau s'il n'a rien à faire ;
	-- drawDistance : au-delà, le personnage n'est pas animé (téléphones)
	farmer = {
		actionSeconds = 3.5,
		runSpeed = 30,
		retry = 0.5,
		walkSpeed = 16,
		drawDistance = 260,
		-- Branche du champ qui donne la largeur de chaque geste
		zones = { hoe = "farmerHoe", water = "farmerCan", plant = "farmerSeed", harvest = "farmerSickle" },
	},
	-- tripSeconds : aller-retour d'un employé qui va chercher sa charge ; gesture : durée d'un geste à
	-- l'arrivée ; rest : secondes avant de regarder de nouveau s'il n'a rien à porter
	keeper = { tripSeconds = 14, gesture = 1.6, rest = 1.5 },
	-- minRoom : part de la réserve d'un atelier qui doit être libre pour qu'un voyage parte ; minLoad :
	-- objets à attendre avant d'aller les chercher
	porter = { tripSeconds = 14, gesture = 1.2, rest = 1.5, minSpeed = 12, minRoom = 0.25, minLoad = 5 },
	-- Le livreur. vehicle : ce qu'il conduit, et donc ses caisses par voyage (Config.Vehicles) ; tripSeconds :
	-- du stockage au marchand et retour ; gesture : arrêt pour charger ou vendre ; drawDistance : on le voit de
	-- loin, jusqu'au village
	courier = { vehicle = "trike", tripSeconds = 36, gesture = 3, rest = 3, drawDistance = 700 },
}
-- Règles de vente du livreur, au choix : 0 tout vendre, sinon le multiple du prix de marché à atteindre
Config.CourierRules = { 0, 1.1, 1.2, 1.3 }

-- Convoyeurs : de quel bâtiment à quel bâtiment, et débit en objets par seconde
Config.Belts = {
	beltMill = { from = "field", to = "mill", item = "wheat", perSecond = 2 },
	beltFlour = { from = "mill", to = "bakery", item = "flour", perSecond = 1 },
	beltEgg = { from = "coop", to = "bakery", item = "egg", perSecond = 1 },
}

Config.HandSlots = 1 -- caisses portées dans les bras
Config.WalkSpeed = 16 -- studs/s, avant l'amélioration « walk » du personnage
-- Véhicules dans l'ordre de la branche « vehicle » du personnage : le premier est offert. Chacun a son modèle
-- (server/Modeles/Vehicules), sa façon de s'y tenir (client/Vehicule) et son nom (Lang, name_…)
Config.VehicleOrder = { "gyro", "bike", "trike", "quad", "tractor", "pickup", "truck", "airship" }
-- Vélo : cadence des jambes, en tours par stud
Config.Bike = { pedal = 0.055 }
-- Conduite au choix du joueur (menu Réglages) : "vehicle", les touches de
-- déplacement tournent le guidon, avancent et freinent ; "camera", on va là où l'on pousse. La première est celle de départ
Config.Steerings = { "vehicle", "camera" }
-- Vivacité de la caméra qui suit le véhicule au guidon : plus bas, elle tourne plus doucement et plus tard
Config.VehicleCamera = 4

-- Réglages communs aux engins à quatre roues, sauf ceux que own change
local function fourWheels(own: { [string]: any }): { [string]: any }
	local car: { [string]: any } = {
		reverse = 10,
		accel = 18,
		brake = 42,
		drag = 10,
		turn = 2.2,
		turnSpeed = 8,
		pivot = 0.35,
		cornering = 55,
		cornerSlow = 0.4,
		behind = 2.4,
		grip = 9,
		lean = 0.04,
		suspension = 12,
		step = 1.5,
		travel = 1.2,
		upright = 30,
		handlebar = 0.75,
	}
	for key, value in own do
		car[key] = value
	end
	return car
end

Config.Vehicles = {
	-- Conduite (voir shared/Conduite et client/Pilotage). speed, reverse : studs/s. accel, brake, drag
	-- (élan perdu joystick lâché) : studs/s². turn : rotation maximale en rad/s, turnSpeed : vitesse à
	-- partir de laquelle le guidon répond à fond, pivot : sa part à l'arrêt, cornering : limite en virage
	-- rapide, cornerSlow : part de vitesse perdue pour tourner sec, behind : angle qui fait freiner.
	-- grip : adhérence de côté, lean : inclinaison maximale (radians). wheels : roues avant et arrière,
	-- en studs depuis le milieu. suspension : raideur, step : marche franchie, travel : débattement.
	-- spin : tourne sur place, comme un gyropode dont les deux roues vont en sens inverse.
	-- upright : vivacité du redressement. handlebar : part de turn quand le joueur conduit au guidon.
	-- slots : caisses emportées ; arms : pas de porte-caisses, la caisse reste dans les bras ; icon : son dessin ;
	-- lift : hauteur du plancher, où le joueur est debout ou assis ; tilt : penché vers l'avant en pleine
	-- vitesse (radians).
	-- Pour les plus grands. body : largeur et hauteur de ce qui touche les murs ; park : écart de la place de
	-- départ ; zoom : recul de la caméra ; reach : studs ajoutés à la distance des invites ; hover : flottement
	-- de haut en bas (studs), pour un engin qui vole : il passe au-dessus de ce qui le gêne, jusqu'à climb
	-- studs plus haut que lui, et le voit venir ahead secondes à l'avance.
	-- Le gyropode n'a pas de porte-caisses : le joueur y monte avec une caisse dans les bras
	gyro = {
		slots = 1,
		arms = true,
		icon = "gyropode",
		speed = 23,
		reverse = 7,
		accel = 20,
		brake = 40,
		drag = 12,
		turn = 3.6,
		turnSpeed = 4,
		pivot = 1,
		spin = true,
		cornering = 60,
		cornerSlow = 0.35,
		behind = 2.4,
		grip = 10,
		lean = 0.18,
		lift = 0.75,
		tilt = 0.13,
		wheels = { 0.7, 0.7 },
		suspension = 14,
		step = 1.2,
		travel = 1,
		upright = 40,
		handlebar = 0.7,
	},
	bike = {
		slots = 2,
		icon = "🚲",
		speed = 26,
		reverse = 6,
		accel = 18,
		brake = 45,
		drag = 7,
		turn = 2.8,
		turnSpeed = 8,
		pivot = 0.35,
		cornering = 55,
		cornerSlow = 0.45,
		behind = 2.4,
		grip = 9,
		lean = 0.45,
		wheels = { 2.3, 2.2 },
		suspension = 14,
		step = 1.4,
		travel = 1,
		upright = 40,
		handlebar = 0.65,
	},
	trike = fourWheels({ slots = 4, icon = "triporteur", speed = 28, reverse = 7, turn = 2.6, lean = 0.08, wheels = { 3.95, 2.2 }, body = { 4.4, 1.8 }, park = 1, zoom = 14 }),
	quad = fourWheels({ slots = 6, icon = "quad", speed = 31, accel = 26, turn = 2.6, lift = 0.35, wheels = { 2.7, 2.6 }, body = { 3.6, 2 }, park = 0.6, zoom = 14 }),
	tractor = fourWheels({ slots = 10, icon = "tracteur", speed = 34, lift = 1.5, wheels = { 4.7, 0.75 }, body = { 3.6, 3 }, park = 1, zoom = 22, reach = 2 }),
	pickup = fourWheels({ slots = 16, icon = "pickup", speed = 38, accel = 22, lift = 0.9, wheels = { 3.9, 7 }, body = { 4.6, 3 }, park = 1.2, zoom = 22, reach = 4 }),
	truck = fourWheels({ slots = 24, icon = "camion", speed = 41, lift = 1.9, wheels = { 2.2, 9.7 }, body = { 5.6, 4 }, park = 2.4, zoom = 27, reach = 5 }),
	airship = fourWheels({
		slots = 40,
		icon = "dirigeable",
		speed = 46,
		accel = 16,
		brake = 24,
		drag = 8,
		turn = 1.9,
		grip = 3,
		lean = 0.1,
		lift = 4.6,
		hover = 0.3,
		climb = 35,
		ahead = 1,
		wheels = { 2, 8 },
		body = { 5, 3 },
		suspension = 3,
		step = 4.4,
		travel = 80,
		upright = 8,
		park = 3,
		zoom = 36,
		reach = 8,
	}),
}

----------------------------------------------------------------------------------------------------
-- Tutoriel, jusqu'au premier œuf

Config.Tutorial = {
	cells = 6, -- cases à labourer, planter, arroser puis récolter
	interval = 0.25, -- secondes entre deux vérifications
	spacing = 4.5, -- studs entre deux chevrons de la traînée
	chevrons = 40, -- chevrons dessinés au plus
	speed = 6, -- studs par seconde : les chevrons glissent vers le but
	fountain = 20, -- la traînée passe à cette distance du centre du village
	corridor = 6, -- et à cette distance de l'axe de la ferme quand un bâtiment barre le passage
	around = 9, -- demi-largeur d'un bâtiment à contourner, pour un modèle de taille 1
}

----------------------------------------------------------------------------------------------------
-- Carte (en studs). Le village est un carré au centre, entouré d'une route en boucle. Les quatre
-- fermes donnent sur cette route et s'étendent vers l'extérieur.

Config.Map = {
	ring = 150, -- du centre du village au milieu de la route en boucle
	roadWidth = 24,
	streetWidth = 18, -- rues qui vont de la boucle à la place
	sidewalk = 6,
	farmDistance = 328, -- du centre du village au centre d'une ferme
	farmWidth = 240,
	farmDepth = 320,
	limit = 540, -- bord du monde
	trees = 480,
	plaza = 110, -- diamètre de la place centrale
	-- Lieux du village, { x, z } depuis son centre
	merchant = { 32, 19 }, -- étal où l'on vend ses caisses
	seedMerchant = { 19, 32 }, -- étal des sacs de graines
	courier = { 33, 5 }, -- où les livreurs s'arrêtent pour vendre, à côté de l'étal du marchand
	board = { -32, -24 }, -- tableau des prix
	market = { 80, 80 }, -- étals autour du marchand
	vehicleShop = { -86, 86 },
	rankings = { 82, -82 }, -- classements des joueurs
}

-- Éclairage réaliste, soleil chaud d'après-midi (voir direction-artistique.md)
Config.Light = {
	clockTime = 15.2, -- heure du jour affichée
	latitude = -14, -- inclinaison de la course du soleil
	brightness = 3,
	exposure = 0.1,
	ambient = { 46, 38, 40 },
	outdoorAmbient = { 122, 112, 120 }, -- ombres chaudes et claires
	shadowSoftness = 0.2,
	diffuse = 0.9, -- part de la couleur du ciel dans les ombres (0 à 1)
	specular = 0.6, -- force des reflets (0 à 1)
	atmosphere = { density = 0.24, offset = 0.2, haze = 0.3, glare = 0.2, color = { 255, 240, 220 }, decay = { 190, 205, 225 } },
	bloom = { intensity = 0.3, size = 24, threshold = 1.7 },
	sunRays = { intensity = 0.04, spread = 0.7 },
	colors = { saturation = 0.1, contrast = 0.08, tint = { 255, 247, 234 } },
	clouds = { cover = 0.55, density = 0.25 },
}

-- Positions d'une ferme, { x, z } depuis son centre : z négatif vers la route, z positif vers le fond.
-- x négatif : les bâtiments ; x positif : les champs. On commence près de la route.
Config.Farm = {
	spawn = { 0, -142 },
	tile = 4.5, -- côté d'une case du champ
	laneWidth = 16, -- allée goudronnée centrale
	laneEnd = 108, -- fin de l'allée, vers le fond
	-- L'allée est en terre au départ, goudronnée une fois l'employé engagé et l'amélioration de véhicule achetée
	paveLane = { employee = "porter", building = "barn", upgrade = "cart", rank = 1 },
	paths = { -75, -1, 73 }, -- allées de terre entre deux rangées
	pathWidth = 7,
	zone = { 9, 6 }, -- zone où l'on dépose : largeur, profondeur (celles où l'on prend : Config.Storage)
	-- Centre de chaque parcelle, dans l'ordre d'achat
	parcels = { { 34, -112 }, { 80, -112 }, { 34, -38 }, { 80, -38 }, { 34, 36 }, { 80, 36 } },
	-- at : centre ; turn : orientation en degrés (0 = façade vers la route) ; scale : taille du modèle ;
	-- input, output : zones de chargement et de déchargement ; outputTurn : orientation de la sortie, dont
	-- les étagères sont au fond ; panel : panneau d'améliorations ;
	-- label : { x, z, hauteur } du niveau écrit au-dessus du bâtiment
	buildings = {
		tank = { at = { -36, -112 }, turn = 0, scale = 1.3, fill = { -36, -128 }, panel = { -18, -128 }, label = { -36, -112, 19 } },
		field = { at = { 57, -38 }, turn = 0, scale = 1, output = { 20, -85 }, outputTurn = 180, panel = { 18, -143 }, label = { 34, -112, 13 } },
		barn = { at = { -62, -34 }, turn = 0, scale = 2.3, input = { -80, -62 }, output = { -44, -62 }, panel = { -62, -62 }, label = { -62, -34, 28 } },
		coop = { at = { -36, 40 }, turn = 0, scale = 1.5, input = { -50, 14 }, output = { -21, 10 }, panel = { -36, 14 }, label = { -36, 40, 22 } },
		mill = { at = { -88, 40 }, turn = 0, scale = 1.5, input = { -102, 14 }, output = { -74, 14 }, panel = { -88, 14 }, label = { -88, 40, 32 } },
		bakery = { at = { -42, 112 }, turn = 0, scale = 1.7, input = { -58, 86 }, output = { -26, 86 }, panel = { -42, 86 }, label = { -42, 112, 28 } },
	},
	-- Panneau d'améliorations du personnage : face au réservoir, entre la route du garage et la clôture
	character = { -36, -151 },
	-- L'éleveur : sa place devant l'enclos, où il nourrit et ramasse, et le chemin vers le blé et l'eau
	keeper = {
		home = { -36, 21 },
		feed = { -50, 17 },
		nests = { -21, 17 },
		wheat = { { -10, 17 }, { -8, -40 }, { 14, -78 } },
		water = { { -31, 17 }, { -31, 2 }, { -28, -56 }, { -36, -125 } },
	},
	-- Emplacement de chaque bouton d'achat : assez loin du bâtiment pour que sa clôture ou ses murs ne se
	-- referment pas sur le joueur, même à vélo (voir tests/Zones)
	buttons = {
		coop = { -36, 5.5 },
		barn = { -62, -71 },
		mill = { -88, 23 },
		bakery = { -42, 94 },
		farmer = { 34, -143 }, -- devant la première parcelle, hors de l'allée goudronnée
		keeper = { -16, 26 },
		porter = { -26, -62 },
		artisan = { -70, 12 },
		courier = { -98, -62 },
		baker = { -20, 84 },
		beltMill = { 16, -1 },
		beltFlour = { -70, 73 },
		beltEgg = { -24, 73 },
	},
	garage = { -88, -116 }, -- abri à véhicules
	vehicleSpot = { -16, -148 }, -- où le véhicule attend au départ, près de l'entrée (à droite en arrivant de la route)
	-- Les transporteurs : l'allée qu'ils empruntent (x), leurs places d'attente devant le stockage, et où
	-- ils se tiennent pour prendre ou déposer à chaque lieu
	porter = {
		lane = -5,
		homes = { { -56, -74 }, { -50, -74 }, { -44, -74 } },
		take = { field = { 20, -78 }, coop = { -21, 17 }, barn = { -44, -69 } },
		drop = { coop = { -50, 17 }, barn = { -80, -65 } },
	},
	-- Le livreur : sa place sous l'abri à véhicules (home), la route qui en part (road, en z), où il charge devant le
	-- stockage, et de combien il roule à droite de l'axe de l'allée (lane)
	courier = { home = { -78, -119 }, road = -137, load = { -28, -75 }, lane = 4 },
	-- Petits détails semés au sol sur chaque ferme (à réduire si un téléphone peine)
	decor = { flowerPatches = 34, pebbles = 70, lawnPatches = 55 },
}

-- Prairie touffue, dessinée par chaque appareil autour de la caméra (voir client/Herbe). Par carré de
-- cell studs de côté : tufts touffes (de height studs de haut) et, avec la chance flowers, un bouquet.
-- radius : distance dessinée. touch… : valeurs sur téléphone. Toutes les interval secondes, au plus
-- batch carrés nouveaux.
Config.Grass = {
	cell = 16,
	tufts = 36,
	touchTufts = 18,
	radius = 88,
	touchRadius = 56,
	height = { 0.55, 1.3 },
	flowers = 0.5,
	interval = 0.1,
	batch = 6,
}

----------------------------------------------------------------------------------------------------
-- Sons et réglages du joueur

-- Sons fournis avec Roblox. volume : niveau à 100 % ; pitch : hauteur ; gap : secondes avant de le rejouer
Config.Sounds = {
	click = { id = "rbxasset://sounds/button.wav", volume = 0.35, pitch = 1, gap = 0.05 },
	harvest = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.12, pitch = 1.3, gap = 0.12 },
	good = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.4, pitch = 0.8, gap = 0.2 },
	level = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.6, pitch = 0.6, gap = 0.2 },
}
-- Musique de fond : morceaux gratuits du Creator Store, déjà choisis pour Usine à météores
Config.Music = {
	volume = 0.18,
	tracks = { 139804134367647, 129834687421968, 90120503702372, 114324848766177 },
}
-- Curseurs du menu Réglages, dans l'ordre. « master » règle tout, « effects » comprend les bruits de pas.
Config.AudioChannels = { "master", "music", "effects" }
-- Langues proposées. Sans choix du joueur, le jeu suit la langue de son compte Roblox.
Config.Languages = {
	{ code = "en", name = "English" },
	{ code = "fr", name = "Français" },
	{ code = "es", name = "Español" },
	{ code = "pt", name = "Português" },
	{ code = "de", name = "Deutsch" },
}

----------------------------------------------------------------------------------------------------
-- Bonus et production hors ligne

-- bonus : ventes et XP en plus par ami présent. tries, retryDelay : essais quand Roblox ne répond pas, en secondes
Config.Friends = { bonus = 0.10, max = 3, tries = 3, retryDelay = 5 }
Config.Offline = { minSeconds = 120, maxSeconds = 8 * 3600 }

return Config
