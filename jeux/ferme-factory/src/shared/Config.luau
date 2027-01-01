-- TOUS les réglages du jeu. Aucun nombre réglable ne vit ailleurs.
-- Ce module n'utilise aucune API Roblox : les tests et la simulation le chargent hors Studio.
-- Les couleurs sont donc des listes { rouge, vert, bleu }.
local Config = {}

Config.DataStoreName = "FermeFactory_v1"
Config.MaxPlayers = 4 -- à régler aussi dans les paramètres du jeu : un joueur par ferme

-- Mode test, dans Studio seulement. Dès qu'une valeur est active, rien n'est sauvegardé.
Config.Studio = {
	full = false, -- ferme complète : tout est acheté et amélioré au maximum, tutoriel terminé
	money = 0, -- argent minimum à l'arrivée
	sales = 0, -- ventes déjà faites (elles font apparaître les boutons d'achat)
	xp = 0, -- XP minimum de chaque bâtiment
	owned = {}, -- achats déjà faits, par exemple { "coop", "farmer" }
	friends = 0, -- amis présents simulés, pour voir leur bonus
	upgrades = {}, -- rangs déjà achetés, par exemple { field = { plots = 5 } }
	vehicles = {}, -- véhicules déjà achetés, par exemple { "bike", "truck" }
	passes = {}, -- passes offerts, par exemple { "sales", "staff" }
	away = 0, -- absence simulée à l'arrivée, en secondes : les employés travaillent pendant ce temps, puis le résumé s'ouvre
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
-- Écran de chargement (voir src/chargement) : temps minimal affiché, durée du fondu, abandon de l'attente ; calm : temps laissé,
-- au plus, à l'appareil pour digérer ce qu'il vient de recevoir ; view : temps où l'on voit la ferme d'en haut. En secondes.
-- camera, target : vue de la ferme en fond, dans le repère de la ferme (z négatif vers la route), en studs ; back, tilt : recul et
-- inclinaison de la vue derrière le joueur, quand il prend la main, en studs et en degrés ; tips : nombre d'astuces (tip_1…)
-- Le reste du monde arrive pendant qu'on joue, du plus proche au plus loin (voir server/Services/Chantier). near : studs autour
-- du point d'arrivée où tout est prêt avant d'entrer ; farm : secondes où l'on attend, en plus, le reste de sa ferme ; entry :
-- secondes laissées à l'appareil pour lever son écran ; late : secondes où un appareil attend les formes qui arrivent ensuite ;
-- batch : objets envoyés aux appareils par image, une fois des joueurs là ; zones : celles que l'on voit derrière sa ferme en
-- arrivant (voir server/Modeles/Paysage)
Config.Loading = {
	minimum = 1.2,
	fade = 0.5,
	timeout = 40,
	calm = 4,
	view = 0.4,
	tips = 4,
	camera = { 75, 48, -215 },
	target = { 0, 4, -70 },
	back = 12.5,
	tilt = 8,
	near = 55,
	farm = 3,
	entry = 12,
	late = 300,
	batch = 60,
	zones = { "routes", "relief0", "relief1", "relief2", "relief3" },
}
-- Secondes avant de répéter le même conseil à un joueur (« Seau vide »…)
Config.HintDelay = 3
-- Distance maximale pour se servir d'une invite (réservoir, caisses, marchand), en studs
Config.PromptReach = 18
-- Invite à deux actions (voir Services/Appui), en secondes. hold : garder la touche autant pour la seconde, lâchée avant,
-- c'est la première ; settle : attente avant de conclure à un appui bref
Config.Press = { hold = 0.6, settle = 0.05 }
Config.PickPause = 0.25 -- secondes entre deux choix d'un rang déjà acheté : chacun refait un bâtiment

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

Config.ItemOrder = { "wheat", "corn", "egg", "flour", "milk", "bread", "cake" }
-- price : prix de marché d'un objet commun, en $
Config.Items = {
	wheat = { price = 0.10, icon = "🌾", color = { 235, 195, 70 } },
	corn = { price = 0.22, icon = "🌽", color = { 250, 190, 40 } },
	egg = { price = 0.40, icon = "🥚", color = { 250, 240, 220 } },
	flour = { price = 0.42, icon = "🥣", color = { 245, 235, 205 } },
	milk = { price = 0.90, icon = "🥛", color = { 236, 244, 252 } },
	bread = { price = 2.30, icon = "🍞", color = { 205, 140, 75 } },
	cake = { price = 9, icon = "🎂", color = { 250, 170, 190 } },
}

-- Des écarts assez grands pour que vendre au bon moment rapporte, et un rappel vers le prix normal pour qu'un
-- prix bas ne dure pas
Config.Market = {
	interval = 60, -- secondes entre deux changements de prix
	maxStep = 0.25, -- variation maximale à chaque changement
	pull = 0.2, -- part de l'écart avec le prix normal effacée avant chaque changement
	min = 0.6, -- bornes, en multiple du prix de marché
	max = 1.6,
	history = 30, -- points gardés pour la courbe
}

Config.StartMoney = 1
Config.SeedPrice = 0.03
-- Les cultures du champ, une par parcelle au choix du joueur. seedPrice : prix d'une graine ; level : niveau du champ qui
-- l'ouvre ; grow : sa pousse, en multiple de celle du blé
Config.CropOrder = { "wheat", "corn" }
Config.Crops = {
	wheat = { seedPrice = Config.SeedPrice, level = 1, grow = 1 },
	corn = { seedPrice = 0.06, level = 12, grow = 1.6 },
}
-- Achat de graines : jusqu'à reveal graines d'un coup, chacune se retourne ; au-delà, on ne montre que le total par rareté
-- amounts : nombres proposés d'un appui, avant « Max »
Config.SeedPurchase = { reveal = 50, amounts = { 10, 50, 100 } }
Config.StartSeeds = 81 -- sac offert à l'arrivée : de quoi planter la première parcelle
Config.RescueSeeds = 8 -- graines offertes à qui n'a plus rien pour repartir

----------------------------------------------------------------------------------------------------
-- Bâtiments

Config.BuildingOrder = { "tank", "field", "coop", "mill", "bakery", "dairy", "pastry", "barn" }
-- Ce qui a un niveau et un arbre d'améliorations : le personnage (« player »), puis les bâtiments
Config.TreeOrder = { "player", "tank", "field", "coop", "mill", "bakery", "dairy", "pastry", "barn" }
Config.BuildingIcons = { player = "personnage", tank = "💧", field = "🌾", coop = "🐔", mill = "🥣", bakery = "🍞", dairy = "🐄", pastry = "🎂", barn = "📦" }
-- Logo au-dessus de chaque bâtiment : ce qui en sort
Config.BuildingLogos = { tank = "💧", field = "🌾", coop = "🥚", mill = "🥣", bakery = "🍞", dairy = "🥛", pastry = "🎂", barn = "📦" }
Config.StartOwned = { "player", "tank", "field" }

-- Recettes des bâtiments qui transforment. water : unités d'eau ; seconds : durée d'une fournée.
Config.Recipes = {
	coop = { inputs = { wheat = 2 }, water = 1, output = "egg", seconds = 10 },
	mill = { inputs = { wheat = 3 }, water = 0, output = "flour", seconds = 4 },
	bakery = { inputs = { flour = 2 }, water = 1, output = "bread", seconds = 20 },
	dairy = { inputs = { corn = 2 }, water = 2, output = "milk", seconds = 12 },
	pastry = { inputs = { flour = 2, egg = 2, milk = 2 }, water = 0, output = "cake", seconds = 25 },
}
-- L'employé qui ravitaille chacun
Config.Keepers = { coop = "keeper", mill = "artisan", bakery = "baker", dairy = "milker", pastry = "confectioner" }
Config.BuildingWater = 100 -- réserve d'eau d'un bâtiment qui en consomme
Config.CrateSize = 50 -- objets par caisse, avant la branche « compactor » d'un bâtiment

Config.Field = {
	size = 9, -- cases par côté d'une parcelle : trois zones de 3 × 3 de large
	growSeconds = 75, -- pousse d'un plant arrosé
	firstGrowSeconds = 25, -- pousse tant que le joueur n'a encore rien vendu : sa première récolte n'attend pas
	drySlowdown = 10, -- sans eau, la pousse dure 10 fois plus
	reach = 26, -- distance maximale pour agir sur une case, en studs
	waterPrice = 0.004, -- $ par unité d'eau tirée au réservoir sans forage
	workInterval = 0.2, -- secondes entre deux gestes quand le joueur garde le bouton appuyé
	workRadius = 10, -- jusqu'où le bouton « travailler » cherche une case autour du joueur
	buttonRadius = 14, -- le bouton « travailler » apparaît à cette distance d'une de ses cases
	golden = { chance = 1 / 120, times = 10 }, -- récolte dorée : à la main, un geste sur 120 rapporte dix fois plus de blé
	labels = 9, -- cases récoltées d'un geste qui montrent chacune leur « +1 » ; au-delà, un total par rareté
	-- La pousse se voit : part de la pousse où le plant passe en feuilles, puis en épis verts, puis jaunit. Mûr, il est doré
	stages = { 0.2, 0.45, 0.75 },
	-- Entre deux stades il monte par petits crans, à partir de cette part de sa hauteur (un nombre par stade)
	growSteps = 4,
	growFrom = { 0.4, 0.6, 0.72, 1 },
	growPop = 0.35, -- secondes du petit rebond quand il change de stade, de près
	drawDistance = 220, -- au-delà, les plants ne sont pas dessinés (téléphones)
	detailDistance = 50, -- en deçà, grains, feuilles et cailloux sont dessinés (téléphones)
	fineDistance = 22, -- en deçà, les grains ont leurs arêtes cassées
}
-- Tuyaux : buildings, rang à partir duquel ils abreuvent aussi les bâtiments ; interval, secondes entre deux
-- arrosages des plants restés secs faute d'eau dans le réservoir
Config.Pipes = { buildings = 2, interval = 1 }
-- Zone où un bâtiment pose ses caisses, en studs. zone : largeur et profondeur. floor : caisses au sol, leur
-- écart et la place de la première rangée. shelves : branche qui donne le nombre de caisses du bâtiment. shelf :
-- étagères en bois, autant qu'il en faut pour ces caisses (count : pas plus ; first : hauteur du premier plateau ;
-- gap : écart entre plateaux ; perLevel : caisses par plateau). reach : distance à laquelle l'invite apparaît.
-- detail : distance à laquelle un panneau détaille les raretés de chaque objet compté.
Config.Storage = {
	zone = { 18, 10 },
	floor = { columns = 3, rows = 2, gapX = 3.7, gapZ = 3.2, front = -2.8 },
	shelf = { count = 5, width = 5.8, depth = 2.3, first = 0.6, gap = 2.6, levels = 3, perLevel = 2, gapX = 2.85 },
	shelves = { field = "output", coop = "output", mill = "output", bakery = "output", dairy = "output", pastry = "output", barn = "capacity" },
	reach = 12,
	detail = 20, -- d'aussi près, le panneau d'une zone de la ferme écrit son nom et ce qu'elle contient
}

-- Transporteurs : ce que chaque bâtiment source produit, où cela peut aller (seules les destinations
-- achetées comptent) et les parts de départ. from : le bâtiment qui le sort, quand le flux ne porte pas son nom (une autre
-- culture du champ). FlowOrder : ordre des sources dans le menu.
Config.FlowOrder = { "field", "corn", "coop", "mill", "bakery", "dairy", "pastry" }
Config.FlowStep = 10 -- points de pourcentage ajoutés ou retirés à chaque appui dans le menu des livraisons
Config.Flows = {
	field = { item = "wheat", to = { "coop", "mill", "barn" }, default = { coop = 40, mill = 20, barn = 40 } },
	corn = { from = "field", item = "corn", to = { "dairy", "barn" }, default = { dairy = 70, barn = 30 } },
	coop = { item = "egg", to = { "pastry", "barn" }, default = { pastry = 60, barn = 40 } },
	mill = { item = "flour", to = { "bakery", "pastry", "barn" }, default = { bakery = 45, pastry = 25, barn = 30 } },
	bakery = { item = "bread", to = { "barn" }, default = { barn = 100 } },
	dairy = { item = "milk", to = { "pastry", "barn" }, default = { pastry = 60, barn = 40 } },
	pastry = { item = "cake", to = { "barn" }, default = { barn = 100 } },
}

Config.CanSteps = 12 -- crans de l'eau qu'on voit baisser dans le seau tenu
-- L'eau que le joueur verse sur les cases : elle tombe de height, à speed puis de plus en plus vite. drops : gouttes par
-- case ; most : pas plus par geste ; size : au départ et à l'arrivée, plus grosses de grow par case de large, une grande zone se
-- regardant de plus loin
Config.Pour = {
	height = 3.2,
	speed = 5,
	size = { 0.42, 0.26 },
	grow = 0.14,
	transparency = { 0, 0.3 },
	color = { 150, 210, 248 },
	drops = 6,
	most = 420,
	phone = { drops = 3, most = 200 },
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
	dairy = { base = 4, power = 1.8 },
	pastry = { base = 2, power = 1.8 },
	barn = { base = 60, power = 1.8 },
}

----------------------------------------------------------------------------------------------------
-- Arbres d'améliorations
-- Chaque branche : values[rang + 1] = effet à ce rang ; costs[rang] et levels[rang] = prix et niveau
-- du bâtiment exigés pour atteindre ce rang. employee : branche ouverte une fois cet employé engagé.
-- Le joueur peut revenir à un rang déjà acheté (voir Progression.pick) : son effet seul change, le rang acheté reste.
-- needs : branche débloquée par une autre, à son rang needsRank (le premier par défaut). Elle n'apparaît qu'à ce
-- moment-là, et pousse dans l'arbre depuis la case qui la débloque.
-- Largeurs (outils du joueur et du fermier) : côté de la zone travaillée d'un geste, une case de plus à chaque étape, jusqu'à
-- 9 × 9 : une parcelle entière.
-- output : nombre de caisses que la zone de stockage peut contenir. Les étagères suivent (voir Config.Storage).
-- icon : dessin des cases ; tone : teinte des cases (voir client/Composants) ; name : textes de la branche dans
-- Lang (branch_, up_, upinfo_, unit_) quand sa clé ne suffit pas.

-- Allure des bâtiments qui transforment (voir Progression.look) : part des améliorations achetées à partir de laquelle le
-- bâtiment est refait, plus grand et plus riche. Une allure de plus que de seuils
Config.Looks = { 0.15, 0.4, 0.75 }

local OUTPUT = "info"
local INPUT = "go"
local SPEED = "red"
local PACK = "purple"
local SPECIAL = "orange"
local WORKER = "pink"

local WIDTHS = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
local CRATES = { 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150 } -- objets par caisse
local PACE = { 1, 1.15, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 1.95, 2 } -- allure d'un employé
local CARE = { 1.5, 1.65, 1.8, 1.9, 2, 2.1, 2.2, 2.3, 2.4, 2.45, 2.5 }

Config.Trees = {
	-- Ce qui concerne le joueur lui-même. Le fermier a ses propres outils (branches farmer… du champ)
	player = {
		-- Véhicule : une seule case, celui qui est offert. shop : les autres s'achètent au magasin du village (voir
		-- Config.Vehicles et Garage) ; la fiche l'explique et montre le chemin.
		{ key = "vehicle", icon = "gyropode", tone = "info", shop = true, values = { 1 }, costs = {}, levels = {} },
		-- Réserve de graines : nombre de graines que la ferme peut garder
		{ key = "seeds", icon = "🌱", tone = INPUT, values = { 128, 250, 400, 650, 1000, 1600, 2500, 4000, 6500, 10000, 15000 }, costs = { 4, 8, 14, 25, 45, 90, 170, 350, 700, 1300 }, levels = { 3, 5, 7, 10, 12, 15, 17, 20, 23, 26 } },
		-- Vitesse de marche, en multiple de Config.WalkSpeed
		{ key = "walk", icon = "botte", tone = PACK, values = { 1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2 }, costs = { 5, 9, 15, 25, 45, 90, 170, 350, 700, 1300 }, levels = { 2, 4, 6, 9, 11, 14, 17, 20, 23, 26 } },
		-- Contenance du seau (81 : de quoi arroser une parcelle entière)
		{ key = "bucket", icon = "seau", tone = SPEED, values = { 32, 81, 120, 180, 270, 400, 600, 900, 1400, 2100, 3200 }, costs = { 3, 6, 12, 22, 45, 100, 220, 480, 1000, 2200 }, levels = { 2, 4, 7, 9, 12, 15, 18, 21, 25, 28 } },
		-- Largeur arrosée d'un geste. Elle ne dépend que d'elle : ni du seau, ni de la houe
		{ key = "pour", icon = "💧", tone = SPEED, needs = "bucket", values = WIDTHS, costs = { 6, 20, 60, 180, 550, 1400, 3200, 7000 }, levels = { 3, 6, 10, 14, 19, 24, 29, 35 } },
		-- Houe : le tout premier achat, dès la première vente
		{ key = "tools", icon = "houe", tone = SPECIAL, values = WIDTHS, costs = { 1, 15, 60, 180, 500, 1300, 3000, 6500 }, levels = { 1, 5, 9, 13, 18, 23, 28, 34 } },
		-- Faucille et semoir poussent de la houe
		{ key = "sickle", icon = "faucille", tone = "sel", needs = "tools", values = WIDTHS, costs = { 20, 60, 160, 420, 1000, 2200, 4500, 8500 }, levels = { 6, 9, 12, 16, 20, 25, 30, 36 } },
		{ key = "seeder", icon = "semoir", tone = "mint", needs = "tools", values = WIDTHS, costs = { 25, 70, 180, 480, 1100, 2400, 4800, 9000 }, levels = { 7, 10, 13, 17, 21, 26, 31, 37 } },
	},
	tank = {
		-- Forage : eau gratuite, en unités par seconde
		{ key = "drill", icon = "🛢️", tone = SPECIAL, values = { 0, 2, 3, 4, 6, 8, 11, 14, 18, 23, 30 }, costs = { 12, 20, 34, 60, 110, 180, 300, 500, 850, 1500 }, levels = { 2, 3, 5, 7, 9, 11, 13, 15, 18, 20 } },
		-- La capacité garde l'eau pompée : elle ne sert qu'avec le forage
		{ key = "capacity", icon = "💧", name = "tank", needs = "drill", tone = OUTPUT, values = { 100, 200, 400, 700, 1200, 2000, 3500, 6000, 10000, 16000, 25000 }, costs = { 4, 7, 12, 20, 32, 55, 100, 180, 280, 450 }, levels = { 1, 2, 4, 6, 8, 10, 12, 14, 16, 18 } },
		-- Tuyaux : nombre de parcelles arrosées avec l'eau du réservoir, et bâtiments abreuvés (voir Config.Pipes)
		{ key = "pipes", icon = "🚿", needs = "drill", tone = INPUT, values = { 0, 2, 4, 6 }, costs = { 40, 180, 900 }, levels = { 4, 7, 10 } },
	},
	field = {
		{ key = "plots", icon = "🗺️", tone = SPECIAL, values = { 1, 2, 3, 4, 5, 6 }, costs = { 10, 35, 120, 450, 1800 }, levels = { 3, 5, 8, 11, 15 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 3, 6, 12, 24 }, costs = { 3, 10, 30 }, levels = { 2, 4, 7 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = CRATES, costs = { 6, 10, 18, 30, 50, 90, 150, 250, 450, 750 }, levels = { 4, 6, 8, 10, 12, 14, 17, 19, 21, 24 } },
		-- Vitesse de pousse
		{ key = "speed", icon = "⚡", name = "growth", tone = "sel", values = { 1, 1.15, 1.3, 1.45, 1.6, 1.75, 1.9, 2, 2.1, 2.2, 2.3 }, costs = { 5, 10, 20, 40, 80, 150, 300, 600, 1200, 2500 }, levels = { 3, 5, 7, 10, 13, 16, 19, 22, 25, 28 } },
		-- Rendement : chance qu'une case récoltée donne deux blés au lieu d'un. Cher sur la fin : c'est le blé qui limite les
		-- grandes fermes, et tout acheter doit rester long (voir outils/simulation.sh complet)
		{ key = "yield", icon = "gerbes", tone = "mint", values = { 0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5 }, costs = { 25, 80, 220, 550, 1300, 3000, 6500, 7000, 8000, 9500 }, levels = { 5, 8, 11, 14, 17, 20, 24, 28, 32, 36 } },
		{ key = "worker", icon = "👷", tone = WORKER, employee = "farmer", values = PACE, costs = { 15, 25, 45, 80, 150, 250, 450, 800, 1500, 2500 }, levels = { 7, 9, 11, 14, 17, 20, 23, 26, 29, 32 } },
		-- Largeur de chaque geste du fermier, une fois sa vitesse améliorée. L'arrosage est le moins cher : sans tuyaux,
		-- c'est ce qui lui prend le plus de temps
		{ key = "farmerCan", icon = "seau", tone = WORKER, employee = "farmer", needs = "worker", values = WIDTHS, costs = { 7, 25, 70, 180, 420, 1000, 2200, 4500 }, levels = { 7, 9, 12, 15, 19, 23, 28, 33 } },
		{ key = "farmerHoe", icon = "houe", tone = WORKER, employee = "farmer", needs = "worker", values = WIDTHS, costs = { 30, 90, 230, 560, 1300, 2800, 5500, 9500 }, levels = { 8, 11, 14, 18, 22, 27, 32, 38 } },
		{ key = "farmerSeed", icon = "🌱", tone = WORKER, employee = "farmer", needs = "worker", values = WIDTHS, costs = { 30, 90, 230, 560, 1300, 2800, 5500, 9500 }, levels = { 8, 11, 14, 18, 22, 27, 32, 38 } },
		{ key = "farmerSickle", icon = "🌾", tone = WORKER, employee = "farmer", needs = "worker", values = WIDTHS, costs = { 30, 90, 230, 560, 1300, 2800, 5500, 9500 }, levels = { 8, 11, 14, 18, 22, 27, 32, 38 } },
	},
	coop = {
		-- Poules : fournées menées en même temps
		{ key = "hens", icon = "🐔", tone = "sel", values = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }, costs = { 12, 25, 45, 90, 180, 350, 700, 1500, 3000, 6000 }, levels = { 2, 4, 7, 10, 13, 16, 20, 23, 26, 30 } },
		{ key = "input", icon = "🌾", tone = INPUT, values = { 100, 160, 250, 400, 650, 1000, 1600, 2500, 3800, 5500, 8000 }, costs = { 5, 8, 14, 25, 42, 75, 140, 240, 400, 700 }, levels = { 2, 4, 6, 8, 10, 12, 15, 17, 19, 22 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 3, 6, 12, 24 }, costs = { 8, 24, 72 }, levels = { 2, 4, 6 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = CRATES, costs = { 15, 22, 36, 60, 100, 160, 280, 450, 700, 1200 }, levels = { 4, 6, 8, 10, 13, 15, 18, 20, 23, 26 } },
		-- Vitesse : divise la durée d'une fournée
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.2, 1.4, 1.6, 1.8, 2, 2.2, 2.4, 2.6, 2.8, 3 }, costs = { 10, 20, 40, 80, 150, 300, 600, 1200, 2400, 5000 }, levels = { 3, 5, 8, 11, 14, 18, 21, 25, 28, 32 } },
		-- Broyeur : œufs en plus par fournée (0,25 = un œuf de plus toutes les 4 fournées)
		{ key = "grinder", icon = "⚙️", tone = SPECIAL, values = { 0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5 }, costs = { 20, 32, 55, 95, 160, 280, 450, 700, 1100, 1800 }, levels = { 4, 6, 8, 11, 13, 16, 19, 22, 25, 28 } },
		-- L'éleveur soigne les poules : elles pondent plus vite (care), et ses courses aussi vont plus vite
		{ key = "worker", icon = "👷", name = "care", tone = WORKER, employee = "keeper", values = CARE, costs = { 40, 60, 100, 150, 250, 400, 600, 1000, 1500, 2500 }, levels = { 6, 8, 11, 13, 16, 19, 22, 25, 29, 32 } },
	},
	mill = {
		{ key = "input", icon = "🌾", tone = INPUT, values = { 150, 230, 350, 500, 750, 1100, 1600, 2400, 3500, 4700, 6000 }, costs = { 20, 30, 45, 70, 100, 150, 220, 320, 480, 700 }, levels = { 2, 3, 5, 7, 9, 11, 13, 15, 18, 20 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 3, 6, 12, 24 }, costs = { 30, 90, 270 }, levels = { 2, 4, 6 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = CRATES, costs = { 50, 70, 100, 150, 220, 320, 480, 700, 1000, 1500 }, levels = { 4, 5, 7, 9, 11, 13, 15, 17, 20, 22 } },
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.3, 1.6, 1.9, 2.2, 2.5, 2.8, 3.1, 3.4, 3.7, 4 }, costs = { 35, 60, 100, 180, 300, 500, 800, 1300, 2300, 4000 }, levels = { 2, 4, 6, 8, 10, 12, 15, 17, 19, 22 } },
		{ key = "worker", icon = "👷", name = "care", tone = WORKER, employee = "artisan", values = CARE, costs = { 120, 160, 220, 300, 400, 550, 800, 1100, 1500, 2000 }, levels = { 5, 7, 8, 10, 12, 15, 17, 19, 22, 24 } },
	},
	bakery = {
		{ key = "input", icon = "🌾", tone = INPUT, values = { 100, 150, 230, 350, 500, 750, 1100, 1600, 2400, 3200, 4000 }, costs = { 40, 60, 90, 130, 180, 280, 400, 600, 900, 1300 }, levels = { 2, 3, 5, 7, 8, 10, 12, 14, 16, 18 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 3, 6, 12, 24 }, costs = { 60, 180, 550 }, levels = { 2, 4, 6 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = CRATES, costs = { 100, 150, 200, 280, 400, 550, 750, 1000, 1500, 2000 }, levels = { 4, 5, 7, 9, 10, 12, 14, 16, 18, 20 } },
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.3, 1.6, 1.9, 2.2, 2.5, 2.8, 3.1, 3.4, 3.7, 4 }, costs = { 60, 100, 180, 300, 500, 850, 1500, 2500, 4200, 7000 }, levels = { 2, 3, 5, 7, 9, 11, 13, 15, 18, 20 } },
		-- Fours : fournées menées en même temps
		{ key = "ovens", icon = "🔥", tone = SPECIAL, values = { 1, 2, 3, 4 }, costs = { 200, 1000, 5000 }, levels = { 3, 6, 9 } },
		{ key = "worker", icon = "👷", name = "care", tone = WORKER, employee = "baker", values = CARE, costs = { 200, 260, 350, 480, 650, 900, 1200, 1600, 2200, 3000 }, levels = { 5, 6, 8, 10, 12, 14, 16, 18, 20, 22 } },
	},
	dairy = {
		-- Vaches : fournées menées en même temps
		{ key = "cows", icon = "🐄", tone = SPECIAL, values = { 1, 2, 3, 4, 5, 6 }, costs = { 250, 600, 1300, 2700, 5000 }, levels = { 3, 6, 9, 13, 17 } },
		{ key = "input", icon = "🌽", tone = INPUT, values = { 100, 150, 230, 350, 500, 750, 1100, 1600, 2400, 3200, 4000 }, costs = { 45, 70, 105, 150, 210, 320, 460, 700, 1000, 1500 }, levels = { 2, 3, 5, 7, 8, 10, 12, 14, 16, 18 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 3, 6, 12, 24 }, costs = { 70, 210, 640 }, levels = { 2, 4, 6 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = CRATES, costs = { 120, 175, 235, 325, 460, 640, 870, 1150, 1700, 2300 }, levels = { 4, 5, 7, 9, 10, 12, 14, 16, 18, 20 } },
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.2, 1.4, 1.6, 1.8, 2, 2.2, 2.4, 2.6, 2.8, 3 }, costs = { 70, 120, 210, 350, 580, 1000, 1750, 2900, 4300, 6500 }, levels = { 2, 3, 5, 7, 9, 11, 13, 15, 18, 20 } },
		-- Le vacher trait les vaches : elles donnent plus vite (care), et ses courses aussi vont plus vite
		{ key = "worker", icon = "👷", name = "care", tone = WORKER, employee = "milker", values = CARE, costs = { 230, 300, 400, 550, 750, 1040, 1400, 1850, 2400, 3100 }, levels = { 5, 6, 8, 10, 12, 14, 16, 18, 20, 22 } },
	},
	pastry = {
		-- Batteurs : fournées menées en même temps
		{ key = "mixers", icon = "🎂", tone = SPECIAL, values = { 1, 2, 3, 4, 5 }, costs = { 400, 1000, 2100, 3700 }, levels = { 3, 6, 10, 14 } },
		-- La réserve de chacun des trois ingrédients
		{ key = "input", icon = "🥚", tone = INPUT, values = { 100, 150, 230, 350, 500, 750, 1100, 1600, 2400, 3200, 4000 }, costs = { 40, 60, 90, 130, 190, 280, 400, 600, 880, 1300 }, levels = { 2, 3, 5, 7, 8, 10, 12, 14, 16, 18 } },
		{ key = "output", icon = "📦", tone = OUTPUT, values = { 3, 6, 12, 24 }, costs = { 70, 200, 600 }, levels = { 2, 4, 6 } },
		{ key = "compactor", icon = "🗜️", tone = PACK, values = CRATES, costs = { 100, 150, 200, 280, 400, 550, 750, 1000, 1450, 2000 }, levels = { 4, 5, 7, 9, 10, 12, 14, 16, 18, 20 } },
		{ key = "speed", icon = "⚡", tone = SPEED, values = { 1, 1.2, 1.4, 1.6, 1.8, 2, 2.2, 2.4, 2.6, 2.8, 3 }, costs = { 60, 110, 180, 300, 500, 850, 1450, 2400, 3400, 4500 }, levels = { 2, 3, 5, 7, 9, 11, 13, 15, 18, 20 } },
		-- Le pâtissier décore : les gâteaux sortent plus vite (care), et ses courses aussi vont plus vite
		{ key = "worker", icon = "👷", name = "care", tone = WORKER, employee = "confectioner", values = CARE, costs = { 200, 270, 350, 480, 650, 900, 1200, 1500, 1900, 2300 }, levels = { 5, 6, 8, 10, 12, 14, 16, 18, 20, 22 } },
	},
	barn = {
		-- Capacité en nombre de caisses
		{ key = "capacity", icon = "📦", tone = OUTPUT, values = { 12, 18, 26, 36, 50, 70, 95, 120, 145, 170, 200 }, costs = { 15, 25, 50, 90, 150, 300, 500, 900, 1600, 3000 }, levels = { 1, 2, 3, 5, 6, 8, 9, 11, 12, 14 } },
		{ key = "porters", icon = "👷", tone = WORKER, employee = "porter", values = { 1, 2, 3 }, costs = { 120, 900 }, levels = { 3, 6 } },
		-- Allure des porteurs, et du livreur
		{ key = "speed", icon = "⚡", name = "pace", tone = SPEED, employee = "porter", values = PACE, costs = { 40, 60, 90, 130, 200, 300, 450, 700, 1000, 1500 }, levels = { 2, 3, 4, 5, 7, 8, 10, 11, 12, 14 } },
		-- Charrette : caisses portées à chaque voyage
		{ key = "cart", icon = "🛒", tone = SPECIAL, employee = "porter", values = { 1, 2 }, costs = { 100 }, levels = { 4 } },
	},
}

----------------------------------------------------------------------------------------------------
-- Boutons d'achat au sol
-- requires : owned (achats déjà faits), level (niveaux de bâtiments), sales (ventes réalisées).
-- owned et sales font apparaître le bouton ; level le laisse visible mais verrouillé.

Config.Buttons = {
	-- Montré dès l'arrivée, verrouillé par le niveau : le joueur voit vers quoi il va. Engagé vers 5 minutes, après une vraie
	-- récolte à la main : c'est la première chose qui se fait toute seule
	{ key = "farmer", category = "employee", price = 3, requires = { level = { field = 2 } } },
	{ key = "coop", category = "building", price = 4, requires = { sales = 1 } },
	-- Le premier tapis roulant : dès le poulailler, pour qu'on voie l'usine qui vient
	{ key = "beltCoop", category = "conveyor", price = 3, requires = { owned = { "coop" }, level = { coop = 2 } } },
	{ key = "barn", category = "building", price = 25, requires = { owned = { "coop" } } },
	{ key = "keeper", category = "employee", price = 45, requires = { owned = { "coop" }, level = { coop = 4 } } },
	{ key = "porter", category = "employee", price = 80, requires = { owned = { "barn", "farmer" } } },
	{ key = "mill", category = "building", price = 180, requires = { owned = { "barn", "farmer" }, level = { field = 8 } } },
	{ key = "beltMill", category = "conveyor", price = 100, requires = { owned = { "mill" } } },
	{ key = "artisan", category = "employee", price = 220, requires = { owned = { "mill" }, level = { mill = 4 } } },
	-- Entre le porteur et le livreur : une première vente qui se fait toute seule (voir Config.Stall)
	{ key = "stall", category = "building", price = 100, requires = { owned = { "porter" } } },
	{ key = "courier", category = "employee", price = 140, requires = { owned = { "porter" } } },
	{ key = "bakery", category = "building", price = 350, requires = { owned = { "mill", "keeper" }, level = { coop = 5, mill = 5 } } },
	{ key = "beltFlour", category = "conveyor", price = 150, requires = { owned = { "bakery" } } },
	{ key = "baker", category = "employee", price = 500, requires = { owned = { "bakery" }, level = { bakery = 5 } } },
	-- Ses vaches mangent le maïs, que le champ ouvre à son niveau 12 (voir Config.Crops)
	{ key = "dairy", category = "building", price = 900, requires = { owned = { "bakery" }, level = { field = 12, bakery = 6 } } },
	{ key = "milker", category = "employee", price = 1300, requires = { owned = { "dairy" }, level = { dairy = 5 } } },
	-- Le bout de la chaîne : elle réunit la farine, les œufs et le lait
	{ key = "pastry", category = "building", price = 2200, requires = { owned = { "dairy", "beltFlour" }, level = { bakery = 9, dairy = 6 } } },
	{ key = "beltMilk", category = "conveyor", price = 300, requires = { owned = { "pastry" } } },
	{ key = "beltEgg", category = "conveyor", price = 350, requires = { owned = { "pastry" } } },
	{ key = "beltBranch", category = "conveyor", price = 400, requires = { owned = { "pastry" } } },
	{ key = "confectioner", category = "employee", price = 2800, requires = { owned = { "pastry" }, level = { pastry = 5 } } },
}

-- Contenu pas encore dans le jeu : affiché « Bientôt » et non achetable. Chaque étape du plan retire
-- d'ici ce qu'elle livre. La simulation ignore cette liste.
Config.Soon = {
	buttons = {} :: { [string]: boolean },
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
	labelReach = 26,
	-- Au-dessus d'un bâtiment : son logo, visible à distance moyenne (logoReach) et plus petit au-delà de logoFull ; de près
	-- seulement, son nom, son niveau et sa barre d'expérience : levelReach se mesure depuis son panneau d'amélioration, au
	-- milieu de ses zones (au champ, depuis la première parcelle). Le tout un peu au-dessus du toit, sans dépasser levelTop
	-- (plus haut, il sortirait de l'écran de qui est au pied du bâtiment)
	logoReach = 95,
	logoFull = 55,
	levelReach = 34,
	levelAbove = 1.5,
	levelTop = 26,
	again = 5, -- l'invite qui rouvre l'arbre d'un panneau apparaît à cette distance
}

----------------------------------------------------------------------------------------------------
-- Employés, transport et véhicules

-- Trajets à pied et en véhicule (voir shared/Trajets). aside : écart à droite de l'axe, selon le sol, pour laisser passer
-- ceux d'en face ; turn : rayon des virages ; ease : secondes pour prendre de l'élan ou s'arrêter ; reverse : une marche
-- arrière prend autant de fois plus de temps
Config.Paths = {
	aside = { trottoir = 0.5, chemin = 1.9, passage = 1, dalles = 0.4, sentier = 0.4, acces = 0 },
	turn = 1.6,
	ease = { walk = 0.25, drive = 1.2 },
	reverse = 2.2,
}

Config.Workers = {
	-- actionSeconds : durée d’un geste (il ne profite pas de la houe du joueur) ; shortest : sa part la plus courte, quand il ne
	-- reste que quelques cases à faire (voir Progression.gestureShare) ; runSpeed : studs par seconde
	-- quand il change de parcelle ; retry : secondes avant de regarder de nouveau s'il n'a rien à faire ;
	-- drawDistance : au-delà, le personnage n'est pas animé (téléphones)
	farmer = {
		actionSeconds = 1.5,
		shortest = 0.2,
		runSpeed = 30,
		retry = 0.5,
		walkSpeed = 16,
		drawDistance = 260,
		-- Branche du champ qui donne la largeur de chaque geste
		zones = { hoe = "farmerHoe", water = "farmerCan", plant = "farmerSeed", harvest = "farmerSickle" },
	},
	-- tripSeconds : aller-retour d'un employé qui va chercher sa charge ; gesture : durée d'un geste à
	-- l'arrivée ; rest : secondes avant de regarder de nouveau s'il n'a rien à porter ; idle : son geste quand
	-- rien ne manque
	keeper = { tripSeconds = 14, gesture = 1.6, rest = 1.5, idle = "plant" },
	artisan = { tripSeconds = 18, gesture = 1.6, rest = 1.5, idle = "take" },
	baker = { tripSeconds = 18, gesture = 1.6, rest = 1.5, idle = "take" },
	-- Le maïs l'attend à l'autre bout de la ferme
	milker = { tripSeconds = 24, gesture = 1.6, rest = 1.5, idle = "take" },
	confectioner = { tripSeconds = 22, gesture = 1.6, rest = 1.5, idle = "take" },
	-- tripSeconds est ici la durée d'un aller-retour, une caisse à la fois et à pied, quelle que soit la distance ;
	-- minSpeed : allure la plus lente, en studs par seconde ; minRoom : part de la réserve d'un atelier qui doit
	-- être libre pour qu'un voyage parte ; minLoad : objets à attendre avant d'aller les chercher
	porter = { tripSeconds = 45, gesture = 1.2, rest = 1.5, minSpeed = 4, minRoom = 0.25, minLoad = 5 },
	-- Le livreur. Il conduit, et remplit, le véhicule que le joueur lui laisse (voir Garage) ; service : le sien tant
	-- qu'il n'en a pas. crowded : part du stockage remplie à partir de laquelle il vend à n'importe quel prix, s'il n'y
	-- reste pas non plus la place d'un de ses voyages. Il revient avec des graines, et part sans caisse quand il en reste
	-- moins de seedsLow (part de la réserve) et que l'argent en paie au moins seedsMin. pace : son allure, en part de la
	-- vitesse de pointe de son véhicule ; gesture : arrêt pour charger ou vendre ; drawDistance : on le voit de loin,
	-- jusqu'au village. flight : en dirigeable, il suit la même route à height studs du sol, met climb studs à monter ou à
	-- descendre, et s'arrête à load (stockage) ou sell (marchand) studs du sol
	courier = {
		service = "bike",
		crowded = 0.75,
		seedsLow = 0.5,
		seedsMin = 10,
		pace = 0.87,
		gesture = 3,
		rest = 3,
		drawDistance = 700,
		flight = { height = 22, climb = 50, home = 0, load = 3, sell = 9 },
	},
}
-- L'étal à l'entrée de la ferme : toutes les every secondes, il vend jusqu'à batch objets du stockage, au prix normal. Que du
-- commun : les rares et les légendaires restent pour le village, où le prix monte. keep : ce qu'il laisse toujours au stockage
-- de ce qui nourrit un bâtiment acheté. drawDistance : au-delà, ce qui s'écrit au-dessus ne se voit pas ; show : secondes où un
-- gain reste affiché
Config.Stall = { every = 6, batch = 2, keep = 50, drawDistance = 60, show = 1.6 }

-- Le panneau d'affichage de l'usine et le voyant de chaque bâtiment, dès le fermier et un premier tapis (voir shared/Usine).
-- order : les lignes du panneau ; chain : où l'on cherche ce qui freine, du produit le plus cher au moins cher ; every : secondes
-- entre deux mises à jour ; patience : un bâtiment s'arrête depuis tant de secondes avant que son voyant change ; window : secondes
-- sur lesquelles on mesure la production par minute, least : avant, on ne l'écrit pas ; stock : à partir de tant d'objets à la
-- sortie, c'est le transport qui manque
Config.Factory = {
	order = { "field", "coop", "mill", "bakery", "dairy", "pastry", "barn" },
	chain = { "pastry", "bakery", "dairy", "mill", "coop", "field" },
	every = 1,
	patience = 4,
	window = 60,
	least = 15,
	stock = 20,
	lights = { run = { 56, 190, 66 }, wait = { 255, 112, 14 }, full = { 224, 36, 34 } },
}

-- Règles de vente du livreur, au choix : 0 tout vendre, sinon le multiple du prix de marché à atteindre
Config.CourierRules = { 0, 1.1, 1.2, 1.3 }

-- Convoyeurs : de quel bâtiment à quel bâtiment, et débit en objets par seconde. path : les angles de son tracé sur la
-- ferme, de la sortie de l'un à l'entrée de l'autre, { x, z, niveau }. Sans niveau, il passe au ras du sol ; « haut » :
-- au-dessus d'un chemin de terre ; « sous » : sous une route ou un chemin ; un nombre : cette hauteur (voir shared/Convoyeurs, et tests/Convoyeurs qui vérifie
-- chaque traversée). motors : le côté du moteur au bas de chaque montée, 1 à droite de la marche, -1 à gauche. fork : c'est une
-- dérivation, qui quitte ce tapis-là vers la droite. Son tracé part du milieu de l'autre, au même niveau et dans le même sens
Config.Belts = {
	-- Le premier du jeu, petit et bon marché. Il passe sous le chemin et sous l'allée centrale, longe la grange au ras du sol,
	-- puis monte sur un pont au-dessus du convoyeur du moulin et du chemin, et redescend devant le poulailler
	beltCoop = {
		from = "field",
		to = "coop",
		item = "wheat",
		perSecond = 1,
		path = {
			{ 29.3, -88.4 },
			{ 36.4, -88.4 },
			{ 36.4, -86.4 },
			{ 36.4, -79.6, "sous" },
			{ 36.4, -67, "sous" },
			{ -20, -58, "sous" },
			{ -20, -50.3, "sous" },
			{ -20, -43.5 },
			{ -20, -12.4 },
			{ -23.6, -12.4 },
			{ -41, -12.4, "haut" },
			{ -42.3, -12.4, "haut" },
			{ -42.3, 4.1, "haut" },
			{ -42.3, 21.5 },
			{ -42.3, 24.2 },
			{ -50, 24.2 },
			{ -50, 17.6 },
		},
		motors = { 1 },
	},
	beltMill = {
		from = "field",
		to = "mill",
		item = "wheat",
		perSecond = 2,
		nue = true, -- le convoyeur du poulailler passe juste au-dessus de sa première bouche de tunnel : ni parapet ni lanternes
		path = {
			{ 31.5, -79.7 },
			{ 31.5, -80.9 },
			{ 31.5, -87.7, "sous" },
			{ 31.5, -94.5, "sous" },
			{ -14.6, -109.4, "sous" },
			{ -14.6, -104.4, "sous" },
			{ -14.6, -80.3, "haut" },
			{ -14.6, -49.7, "haut" },
			{ -14.6, -32.3 },
			{ -14.6, -8 },
			{ -90, -8 },
			{ -107.4, -8, "haut" },
			{ -111, -8, "haut" },
			{ -111, 4.1, "haut" },
			{ -111, 21.5 },
			{ -111, 24.4 },
			{ -102, 24.4 },
			{ -102, 17.6 },
		},
		motors = { 1, 1 },
	},
	beltFlour = {
		from = "mill",
		to = "bakery",
		item = "flour",
		perSecond = 1,
		-- La montée s'écarte un peu du petit chemin, pour la place de ses appuis ; puis à plat, de z = 62,4 à 68, sur la
		-- plateforme de l'aiguillage
		path = {
			{ -62.2, 8.4 },
			{ -62.2, 43.9 },
			{ -62.2, 51.5, 5.34 },
			{ -62.9, 61.3, "haut" },
			{ -62.9, 68.6, "haut" },
			{ -66, 78.5, "haut" },
			{ -66, 95.9 },
			{ -60, 95.9 },
			{ -60, 89.6 },
		},
		motors = { 1 },
	},
	-- Les trois de la pâtisserie. Le lait passe derrière l'étable ; les œufs plongent sous le chemin et sous la farine, et ne
	-- ressortent qu'une fois l'allée du fond passée ; la farine quitte celle de la boulangerie à l'aiguillage, en haut du pont
	beltMilk = {
		from = "dairy",
		to = "pastry",
		item = "milk",
		perSecond = 1,
		path = { { -69.5, 91.4 }, { -69.5, 131 }, { -118, 131 }, { -118, 95.7 }, { -136.2, 95.7 }, { -136.2, 89.6 } },
		motors = {},
	},
	beltEgg = {
		from = "coop",
		to = "pastry",
		item = "egg",
		perSecond = 1,
		path = {
			{ -14.6, 15.4 },
			{ -14.6, 66.5 },
			{ -46.4, 66.5 },
			{ -53.2, 66.5, "sous" },
			{ -58, 66.5, "sous" },
			{ -63.5, 72, "sous" },
			{ -118, 72, "sous" },
			{ -118, 78.2, "sous" },
			{ -118, 85 },
			{ -118, 91.9 },
			{ -131.4, 91.9 },
			{ -131.4, 89.6 },
		},
		motors = {},
	},
	beltBranch = {
		from = "mill",
		to = "pastry",
		item = "flour",
		perSecond = 1,
		fork = "beltFlour",
		path = {
			{ -62.9, 62.45, "haut" },
			{ -62.9, 64.7, "haut" },
			{ -67.3, 64.7, "haut" },
			{ -84.7, 64.7 },
			{ -103.2, 64.7 },
			{ -110, 64.7, "sous" },
			{ -123, 64.7, "sous" },
			{ -123, 78.2, "sous" },
			{ -123, 85 },
			{ -123, 87.4 },
			{ -129.1, 87.4 },
		},
		motors = {},
	},
}
Config.BeltOrder = { "beltCoop", "beltMill", "beltFlour", "beltMilk", "beltEgg", "beltBranch" }
-- Deux tapis qui emportent la même chose du même bâtiment. Tant qu'il y en a plus de plenty, chacun en prend à son débit. En
-- dessous, ils se la partagent selon les parts réglées dans la fenêtre des porteurs, et aucun ne descend sous least, pour qu'un
-- atelier ne prive jamais l'autre. ahead : objets d'avance que l'un peut prendre sur l'autre
Config.BeltShare = { plenty = 100, least = 0.25, ahead = 2 }
-- Dessin d'un convoyeur. width : largeur du tapis ; low : sa hauteur au ras du sol, assez bas pour l'enjamber ; under : sous
-- une route ; margin : l'air laissé au-dessus du plus haut véhicule, beam : l'épaisseur du pont sous le tapis ; legs :
-- jusqu'à cette hauteur il tient sur ses pieds de fer, au-dessus sur des chevalets de bois ; motor : sa hauteur là où un
-- moteur l'entraîne, au bas d'une montée. turn, ease :
-- rayon des virages et des changements de pente ; span : écart le plus grand entre deux appuis d'un pont. gap : écart entre
-- deux objets, speed : allure du tapis en studs par seconde, linger : secondes où il tourne encore sans rien porter.
-- fork : l'aiguillage d'une dérivation. lead : le bras choisit un côté quand l'objet est à cette distance du virage ; swing : ses
-- secondes pour basculer ; joint : du milieu de l'aiguillage à la fin de la plateforme, où commence le tapis suivant ; clear : après
-- le virage, le chemin au bout duquel un sac est tout entier sur la dérivation.
-- trench : { largeur, distance de la bouche du tunnel au bout de la tranchée } par où il descend sous une route.
-- view : jusqu'où ses objets avancent à chaque image, puis jusqu'où on les voit (phone : sur téléphone)
Config.BeltLook = {
	width = 2.4,
	low = 1.1,
	under = -2.7,
	trench = { 4.4, 7.2 },
	margin = 0.4,
	beam = 0.85,
	legs = 4,
	motor = 2.3,
	turn = 2.2,
	ease = 5,
	span = 8.6,
	gap = 7,
	speed = 7,
	linger = 2,
	fork = { lead = 1.6, swing = 0.25, joint = 2.7, clear = 1.2 },
	view = { 150, 420 },
	phone = { 90, 260 },
}

Config.HandSlots = 1 -- caisses portées dans les bras
Config.WalkSpeed = 16 -- studs/s, avant l'amélioration « walk » du personnage
-- Véhicules, du plus petit au plus gros : le premier est offert, les autres s'achètent au magasin du village. Chacun a son
-- modèle (server/Modeles/Vehicules), sa façon de s'y tenir (client/Conducteur) et ses textes (Lang, name_… et ride_…)
Config.VehicleOrder = { "gyro", "bike", "trike", "quad", "tractor", "pickup", "truck", "airship" }
-- Vélo : cadence des jambes, en tours par stud
Config.Bike = { pedal = 0.055 }
-- Conduite au choix du joueur (menu Réglages) : "vehicle", les touches de
-- déplacement tournent le guidon, avancent et freinent ; "camera", on va là où l'on pousse. La première est celle de départ
Config.Steerings = { "vehicle", "camera" }
-- Vitesse que rien ne dépasse hors de l'asphalte, bonus et boosts compris : au volant, et pour le livreur
Config.TopSpeed = 75
-- Sur l'asphalte (la boucle, les rues, l'allée d'une ferme une fois goudronnée), tout véhicule roule plus vite : ce qui
-- multiplie sa vitesse, et la limite ci-dessus. Demandé par Florian
Config.Asphalt = 1.25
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
		lock = 0.6,
	}
	for key, value in own do
		car[key] = value
	end
	return car
end

Config.Vehicles = {
	-- price, level : prix au magasin, et niveau du personnage qu'il faut pour l'acheter.
	-- Conduite (voir shared/Conduite et client/Pilotage). speed, reverse : studs/s. accel, brake, drag
	-- (élan perdu joystick lâché) : studs/s². turn : rotation maximale en rad/s, turnSpeed : vitesse à
	-- partir de laquelle le guidon répond à fond, pivot : sa part à l'arrêt, cornering : limite en virage
	-- rapide, cornerSlow : part de vitesse perdue pour tourner sec, behind : angle qui fait freiner.
	-- grip : adhérence de côté, lean : inclinaison maximale (radians). wheels : roues avant et arrière,
	-- en studs depuis le milieu. suspension : raideur, step : marche franchie, travel : débattement.
	-- spin : tourne sur place, comme un gyropode dont les deux roues vont en sens inverse.
	-- upright : vivacité du redressement. handlebar : part de turn quand le joueur conduit au guidon. lock : braquage
	-- maximal des roues avant (radians).
	-- slots : caisses emportées ; arms : pas de porte-caisses, la caisse reste dans les bras ; icon : son dessin ;
	-- lift : hauteur du plancher, où le joueur est debout ou assis ; tilt : penché vers l'avant en pleine
	-- vitesse (radians). size : ce qu'il occupe chargé, largeur, longueur devant et derrière son milieu, hauteur ; park :
	-- recul de son milieu depuis celui de sa place au garage (voir Plan.garee).
	-- Pour les plus grands. body : largeur et hauteur de ce qui touche les murs ;
	-- zoom : recul de la caméra ; reach : studs ajoutés à la distance des invites ; hover : flottement
	-- de haut en bas (studs), pour un engin qui vole : il passe au-dessus de ce qui le gêne, jusqu'à climb
	-- studs plus haut que lui, et le voit venir ahead secondes à l'avance.
	-- rider : la place du conducteur (voir client/Conducteur), en studs depuis le sol sous lui, avant vers -Z. Le modèle est
	-- dessiné autour des mêmes nombres. seat : dessus de l'assise { hauteur, recul, part de cuisse posée dessus }, absent :
	-- debout ; lean : buste penché, en degrés ; steer : un point de l'axe du guidon ou du volant { hauteur, recul }, puis cet
	-- axe, couché vers l'arrière, en degrés ; ratio : ce dont il tourne quand les roues tournent de 1 ; grip : la poignée
	-- droite { x, hauteur, recul } ; foot : la semelle droite { x, hauteur, recul, pointe levée en degrés } ; pedals : axe du
	-- pédalier { hauteur, recul }, longueur d'une manivelle, écart d'une pédale ; knees : genoux écartés.
	-- Le gyropode n'a pas de porte-caisses : le joueur y monte avec une caisse dans les bras
	gyro = {
		price = 0,
		level = 1,
		slots = 1,
		arms = true,
		icon = "gyropode",
		size = { 3.8, 1.4, 1.3, 3.1 },
		park = 0,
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
		lock = 0.4,
		rider = { lean = 7, foot = { 0.52, 0.8, -0.02 }, steer = { 0.9, -0.95, 90 }, ratio = 0.45, grip = { 0.9, 2.95, -0.76 } },
	},
	bike = {
		price = 5,
		level = 2,
		slots = 2,
		icon = "🚲",
		size = { 2.4, 3.7, 3.7, 4.9 },
		park = 2,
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
		lock = 0.6,
		rider = { seat = { 2.22, 0.5, 0.55 }, lean = 13, steer = { 2.3, -1.66, 24 }, grip = { 1, 3.32, -0.92 }, pedals = { 1.12, -0.3, 0.38, 0.56 } },
	},
	trike = fourWheels({
		price = 15,
		level = 5,
		slots = 4,
		icon = "triporteur",
		size = { 7.2, 6.5, 3.7, 3.6 },
		park = 3,
		speed = 28,
		reverse = 7,
		turn = 2.6,
		lean = 0.08,
		lock = 0.36, -- plus, les roues avant toucheraient le bac
		wheels = { 3.95, 2.2 },
		body = { 4.4, 1.8 },
		zoom = 14,
		rider = { seat = { 2.22, 0.5, 0.55 }, lean = 13, steer = { 2.2, -1.46, 14 }, grip = { 1, 3.32, -0.92 }, pedals = { 1.12, -0.3, 0.38, 0.56 } },
	}),
	quad = fourWheels({
		price = 45,
		level = 8,
		slots = 6,
		icon = "quad",
		size = { 5.2, 4.7, 5, 7.1 },
		park = 1,
		speed = 31,
		accel = 26,
		turn = 2.6,
		lift = 0.35,
		wheels = { 2.7, 2.6 },
		body = { 3.6, 2 },
		zoom = 14,
		rider = { seat = { 2.5, 0.45, 0.5 }, lean = 10, steer = { 2.7, -1.45, 26 }, grip = { 1.06, 3.5, -0.92 }, foot = { 1.12, 1.22, -0.42, 4 }, knees = 0.55 },
	}),
	tractor = fourWheels({
		price = 150,
		level = 11,
		slots = 10,
		icon = "tracteur",
		size = { 7.2, 6.2, 11.1, 9.4 },
		park = 2.5,
		speed = 34,
		lift = 1.5,
		wheels = { 4.7, 0.75 },
		body = { 3.6, 3 },
		zoom = 22,
		reach = 2,
		rider = { seat = { 3.4, 0.6 }, lean = 4, steer = { 4.95, -0.62, 50 }, ratio = 1.7, grip = { 0.68, 5.05, -0.72 }, foot = { 0.66, 2.42, -0.62, 12 } },
	}),
	pickup = fourWheels({
		price = 525,
		level = 15,
		slots = 16,
		icon = "pickup",
		size = { 7.2, 7, 11.2, 7.5 },
		park = 2.5,
		speed = 38,
		accel = 22,
		lift = 0.9,
		wheels = { 3.9, 7 },
		body = { 4.6, 3 },
		zoom = 22,
		reach = 4,
		rider = { seat = { 2.75, 0.55 }, lean = 2, steer = { 4.3, -0.62, 62 }, ratio = 1.7, grip = { 0.68, 4.42, -0.68 }, foot = { 0.6, 1.8, -0.7, 14 } },
	}),
	truck = fourWheels({
		price = 1900,
		level = 19,
		slots = 24,
		icon = "camion",
		size = { 8.4, 5.2, 11.7, 9.4 },
		park = 2,
		speed = 41,
		lift = 1.9,
		wheels = { 2.2, 9.7 },
		body = { 5.6, 4 },
		zoom = 27,
		reach = 5,
		rider = { seat = { 3.72, 0.5 }, lean = 3, steer = { 5.3, -0.62, 46 }, ratio = 1.7, grip = { 0.8, 5.4, -0.74 }, foot = { 0.66, 2.82, -0.62, 12 } },
	}),
	airship = fourWheels({
		price = 7000,
		level = 24,
		slots = 40,
		icon = "dirigeable",
		size = { 16.2, 10.8, 20.3, 25.5 },
		park = -4,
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
		zoom = 36,
		reach = 8,
		rider = { lean = 2, foot = { 0.52, 4.6, 0 }, steer = { 7.3, -1.5, 84 }, ratio = 1.6, grip = { 0.84, 7.75, -1.42 } },
	}),
}

----------------------------------------------------------------------------------------------------
-- Tutoriel, jusqu'au vendeur de véhicules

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
	sidewalk = 6, -- trottoirs de la boucle et des rues, bordure comprise
	corner = 10, -- rayon des virages de la boucle, côté village
	circle = { 18.5, 27 }, -- chaussée pavée à sens unique autour de la fontaine : rayons intérieur et extérieur
	shopRoad = { width = 18, sidewalk = 6 }, -- de la place au magasin de véhicules : la même route que les rues
	alley = 6, -- largeur des allées piétonnes
	farmDistance = 328, -- du centre du village au centre d'une ferme
	farmSides = { -174, 120 }, -- les deux clôtures de côté d'une ferme, depuis l'axe de son allée : bâtiments, puis champs
	farmDepth = 320,
	limit = 600, -- demi-côté du sol qui porte ; le joueur s'arrête avant, à la rivière (voir Config.Relief)
	trees = { forest = 330, village = 60 },
	bushes = 70, -- du village
	flowers = 90,
	plaza = 110, -- diamètre de la place centrale
	-- Lieux du village, { x, z } depuis son centre
	merchant = { 32, 19 }, -- étal où l'on vend ses caisses
	seedMerchant = { 19, 32 }, -- étal des sacs de graines
	-- Le livreur au village : il tourne dans le sens du rond-point à radius du centre, entre et sort aux angles join de
	-- sa rue, et s'écarte de aside pour s'arrêter devant les étals. stops : l'arrêt de chaque ferme, en degrés depuis l'axe X
	courier = { radius = 22.5, join = 32, aside = 2.7, stops = { 69, 54, 39, 24 } },
	board = { -32, -24 }, -- tableau des prix
	market = { 80, 80 }, -- étals autour du marchand
	vehicleShop = { -86, 86 }, -- magasin de véhicules
	shopReach = 40, -- on y achète à cette distance du comptoir au plus : jusqu'aux véhicules exposés dehors
	rankings = { 82, -82 }, -- classements des joueurs
	-- Dalle de chacun de ces trois lieux, depuis son centre : de from (vers la place) à to, width de large. road : une
	-- route y mène, sinon une allée piétonne
	places = {
		{ at = "market", from = -17, to = 17, width = 48 },
		{ at = "vehicleShop", from = -25, to = 21, width = 52, road = true },
		{ at = "rankings", from = -15, to = 15, width = 44 },
	},
	-- Maisons : { x, z, façade vers x, façade vers z, modèle (voir Maisons) }. doors : place de la porte de chaque modèle, à
	-- droite du milieu de la façade. houseRadius : place qu'elles prennent
	houses = {
		{ -52, -120, 0, 1, 7 },
		{ -120, -52, 1, 0, 3 },
		{ -28, -120, 0, 1, 2 },
		{ -120, -28, 1, 0, 1 },
		{ 28, -120, 0, 1, 3 },
		{ -120, 28, 1, 0, 4 },
		{ 52, -120, 0, 1, 5 },
		{ -120, 52, 1, 0, 2 },
		{ -52, 120, 0, -1, 5 },
		{ 120, -52, -1, 0, 4 },
		{ -28, 120, 0, -1, 7 },
		{ 120, -28, -1, 0, 6 },
		{ 28, 120, 0, -1, 6 },
		{ 120, 28, -1, 0, 2 },
		{ 52, 120, 0, -1, 1 },
		{ 120, 52, -1, 0, 3 },
		{ -90, -64, 1, 0, 6 },
		{ -64, -90, 0, 1, 1 },
		{ -96, -96, 1, 1, 4 },
	},
	doors = { 0, 1.7, 0, 1.1, 0, 0, 0 },
	houseRadius = 9,
	-- Jardin de chaque maison : largeur, puis distance de la maison au bout du jardin devant et derrière
	lot = { width = 24, front = 14, back = 12 },
	-- Le long de chaque rangée de maisons, un sentier fleuri : distance au centre, largeur, jusqu'où il va de chaque côté de la
	-- rue ; door : largeur du pas-japonais qui mène à chaque porte
	lane = { at = 103, width = 4, to = 57, door = 2.6 },
	-- Hameau : les maisons à partir de first entourent une placette et son puits, reliée à la place par une allée
	hamlet = { at = { -74, -74 }, radius = 8.5, first = 17, lot = { width = 19, front = 7, back = 9 } },
	-- Sur la place : bancs { direction, distance au centre }, tournés vers la fontaine, et direction des lampadaires. En
	-- degrés : 0 vers le nord (-Z), 90 vers l'est (+X)
	benches = { { 29, 43 }, { 61, 43 }, { 122, 50 }, { 148, 50 }, { 202, 43 }, { 248, 43 }, { 285, 43 }, { 330, 43 } },
	crumbs = { 330, 37 }, -- où les moineaux picorent, devant le dernier banc : même repère
	lamps = { 36, 54, 126, 144, 207, 243, 300, 325 },
	planters = { 20, 70, 110, 160, 200, 250, 290, 340 },
}

-- Montagnes tout autour de la carte, derrière les fermes (voir shared/Relief). Angles en degrés vus du centre du village : 0
-- derrière la première ferme (+X), 90 derrière la deuxième (+Z), 45 dans le coin entre les deux. Une courbe est une liste
-- { angle, valeur } : elle glisse d'un point au suivant.
Config.Relief = {
	eau = -2.2, -- niveau de la rivière ; le sol des fermes est à 0
	rive = { -- du centre à la rive de la rivière, côté fermes : la limite où marche le joueur
		{ 0, 534 }, { 14, 549 }, { 30, 562 }, { 45, 580 }, { 60, 562 }, { 76, 549 }, { 90, 534 }, { 104, 549 }, { 118, 532 }, { 135, 500 },
		{ 152, 532 }, { 166, 549 }, { 180, 534 }, { 194, 549 }, { 208, 560 }, { 225, 574 }, { 242, 560 }, { 256, 549 }, { 270, 534 }, { 284, 549 },
		{ 298, 538 }, { 315, 512 }, { 332, 538 }, { 346, 549 },
	},
	large = { -- de cette rive au pied des falaises : la rivière et sa grève ; deux lacs
		{ 0, 40 }, { 22, 34 }, { 45, 42 }, { 68, 34 }, { 90, 42 }, { 110, 40 }, { 135, 140 }, { 160, 40 }, { 180, 40 }, { 205, 34 },
		{ 225, 40 }, { 246, 34 }, { 270, 44 }, { 292, 40 }, { 315, 124 }, { 338, 40 },
	},
	falaise = { -- hauteur des falaises
		{ 0, 58 }, { 18, 84 }, { 36, 98 }, { 45, 92 }, { 54, 94 }, { 72, 72 }, { 90, 48 }, { 108, 86 }, { 124, 128 }, { 135, 148 },
		{ 146, 130 }, { 162, 84 }, { 180, 66 }, { 198, 92 }, { 216, 110 }, { 225, 108 }, { 234, 112 }, { 252, 76 }, { 270, 46 }, { 288, 72 },
		{ 302, 66 }, { 328, 72 }, { 345, 84 },
	},
	-- Recul de la paroi par stud de hauteur : 0.1 pour une falaise, 1 pour une pente boisée qui descend jusqu'à l'eau
	talus = {
		{ 0, 0.12 }, { 12, 0.16 }, { 23, 0.85 }, { 34, 0.14 }, { 56, 0.12 }, { 66, 0.8 }, { 78, 0.14 }, { 100, 0.2 }, { 109, 0.75 }, { 119, 0.12 },
		{ 151, 0.12 }, { 163, 0.85 }, { 174, 0.14 }, { 192, 0.14 }, { 203, 0.8 }, { 213, 0.12 }, { 237, 0.12 }, { 248, 0.85 }, { 259, 0.16 }, { 279, 0.14 },
		{ 291, 0.8 }, { 302, 0.3 }, { 328, 0.3 }, { 338, 0.7 }, { 349, 0.14 },
	},
	-- Gorges : axe = points { distance vers le fond, écart de côté, demi-largeur } depuis le pied des falaises
	-- arche : pont de roche à u studs de l'entrée, parti d'un gradin (son rang, voir Relief.COUCHES), fleche plus haut au
	-- milieu ; passerelle : pont de corde à tant de studs de l'entrée
	gorges = {
		{ angle = 45, haut = 150, ocre = true, arche = { u = 50, rang = 8, fleche = 34 }, axe = { { -4, 0, 78 }, { 34, 4, 50 }, { 86, 14, 37 }, { 150, 36, 32 }, { 215, 30, 30 }, { 280, -14, 32 }, { 340, -80, 34 } } },
		{ angle = 225, haut = 122, passerelle = 58, axe = { { -4, 0, 56 }, { 30, 0, 34 }, { 80, 3, 25 }, { 140, -2, 24 }, { 185, 0, 27 } } },
	},
	-- demi : sa demi-largeur, en degrés ; front : la hauteur de sa langue ; fond : où il commence, sous les crêtes ; profil : de combien
	-- il monte de sa langue (0) au fond (1)
	glaciers = { { angle = 315, demi = 7.5, front = 27, fond = 1010, profil = { { 0, 0 }, { 0.26, 12 }, { 0.5, 66 }, { 0.72, 82 }, { 1, 168 } } } },
	-- Cascades : large de large, en tant de bonds ; gorge : au fond de celle de cet angle ; arc : son arc-en-ciel
	chutes = {
		{ angle = 355, large = 14, bonds = 2 },
		{ angle = 4, large = 9, bonds = 1 },
		{ angle = 88, large = 18, bonds = 1 },
		{ angle = 116, large = 9, bonds = 3 },
		{ angle = 135, large = 38, bonds = 2, arc = true },
		{ angle = 150, large = 10, bonds = 1 },
		{ angle = 186, large = 14, bonds = 3 },
		{ angle = 225, large = 19, bonds = 2, gorge = true },
		{ angle = 264, large = 17, bonds = 1 },
		{ angle = 272, large = 9, bonds = 2 },
		{ angle = 339, large = 11, bonds = 2 },
	},
	-- Points de vue sur la rive, où l'on s'assoit : le canyon, la grande cascade, la gorge et le glacier. Chalets au bord des
	-- falaises. Tous se donnent par leur angle
	belvederes = { 45, 135, 225, 315 },
	chalets = { 21, 112, 292 },
	-- Première chaîne (voir shared/Sommets). sommets = { angle, distance, hauteur, et s'il le faut sa forme : 0 une corne, 0.5 une
	-- crête, 1 un dôme }. colonnes, rangs : ses mailles, tout autour et
	-- de la vallée à la crête. pied : d'où s'élève un sommet au-dessus des falaises ; pente : studs de large par stud de haut,
	-- plus assise ; montee : pente du sol entre les sommets ; bosses : ses irrégularités ; lisiere : où il sort de dessous les
	-- falaises ; revers : ce qu'on voit derrière la crête ; contreforts : hauteur et rayon des collines devant
	massif = {
		sommets = {
			{ 9, 930, 306 }, { 24, 985, 384, 0.5 }, { 37, 940, 262 }, { 56, 955, 338 }, { 72, 930, 276 }, { 87, 1000, 402, 0.1 }, { 102, 930, 288 },
			{ 118, 960, 336 }, { 135, 990, 468 }, { 152, 950, 332 }, { 168, 930, 284 }, { 184, 1000, 410 }, { 200, 935, 300 }, { 214, 965, 340 },
			{ 237, 950, 328 }, { 252, 930, 274 }, { 267, 995, 420 }, { 284, 930, 302 }, { 300, 955, 376 }, { 330, 965, 392 }, { 346, 930, 296 },
		},
		colonnes = 190, rangs = 14, pied = 10, pente = 0.78, assise = 60, montee = 0.16, bosses = 15, lisiere = 34, revers = 45,
		contreforts = { haut = { 40, 105 }, rayon = { 75, 130 } },
	},
	-- Seconde chaîne, au loin
	lointain = {
		sommets = {
			{ 16, 1450, 560, 0.6 }, { 45, 1560, 770, 0 }, { 74, 1480, 610, 0.5 }, { 104, 1500, 660, 0 }, { 150, 1480, 600, 0.6 }, { 178, 1460, 570, 0 },
			{ 206, 1540, 710, 0.5 }, { 240, 1480, 620, 0 }, { 276, 1460, 560, 0.6 }, { 314, 1540, 800, 0 }, { 346, 1480, 600, 0.5 },
		},
		colonnes = 126, rangs = 10, pied = 0, pente = 0.8, assise = 70, montee = 0.2, bosses = 30, lisiere = 280, revers = 90, de = 1130, bas = 150,
	},
	-- La neige commence à la hauteur de, à écart près ; les bois s'arrêtent à bois. Sur la seconde chaîne, elle commence à loin, et la
	-- roche la perce là où la pente dépasse raide (1 : à plat, 0 : à pic)
	neige = { de = 215, ecart = 34, bois = 178, loin = 330, raide = 0.5 },
	-- Sapins : un bouquet de tant d'arbres pour tant de studs carrés de bois, sur la montagne, sur les pentes des falaises et sur
	-- leurs terrasses. clairiere : plus haut, moins de bois ; torrent, chalet : studs dégagés autour
	bois = {
		montagne = { arbres = 7, surface = 760 },
		falaise = { arbres = 7, surface = 560 },
		terrasse = { arbres = 3, surface = 420 },
		clairiere = -0.35,
		torrent = 15,
		chalet = 30,
	},
	-- Le lointain est peint à travers cette couleur (la brume de Roblox n'y suffit pas) ; voile : sa part sur la première chaîne
	air = { 158, 196, 220 },
	voile = 0.24,
}

-- Fontaine de la place : bassin, puis vasques de bas en haut. radius : bord ; height : dessus du bord ; water : niveau de
-- l'eau ; falls : rubans d'eau qui tombent à l'étage du dessous, reach studs plus loin que le bord. Hauteurs depuis la place.
-- Chaque appareil anime streaks filets par ruban (phone sur téléphone), à speed chutes par seconde, jusqu'à view studs
Config.Fountain = {
	basin = { radius = 9.45, height = 2.48, water = 1.75 },
	bowls = {
		{ radius = 5.2, height = 5, water = 4.88, falls = 8, reach = 1.3 },
		{ radius = 3.2, height = 8.25, water = 8.14, falls = 6, reach = 0.9 },
		{ radius = 1.68, height = 10.8, water = 10.71, falls = 5, reach = 0.7 },
	},
	streaks = 4,
	phone = 2,
	speed = 1.15,
	view = 150,
}

-- Eau vive du paysage, animée par chaque appareil autour du joueur (phone : sur téléphone). falls : filets qui descendent
-- les most cascades les plus proches, à speed studs par seconde ; river : rides qui suivent le courant. view : jusqu'où
Config.Waters = {
	falls = { streaks = 16, phone = 7, speed = 44, view = 430, most = 3 },
	river = { ripples = 26, phone = 12, speed = 6, view = 120 },
}

-- Les asperseurs que les tuyaux alimentent autour de chaque parcelle (voir shared/Irrigation). ring : du milieu de la parcelle
-- à sa conduite, entre les cases et le cadre ; pipe, head : hauteur de la conduite et des buses ; entry : où l'eau arrive, en z
-- depuis le milieu de la rangée. Le jet : reach, sa portée ; flight, ses secondes de vol ; gravity, ce qui le fait retomber ;
-- spray, de combien il s'ouvre, en degrés. period : secondes d'un aller et retour ; seconds : durée d'un arrosage ; rest :
-- secondes de repos avant de rafraîchir des plants qui poussent. Eau dessinée par chaque appareil : drops, gouttes par seconde
-- et par buse, sur les plots parcelles les plus proches, jusqu'à view studs (phone : sur téléphone). water : allure des
-- gouttes ; slowest, vitesse des plus lentes, qui tombent plus près ; phase, décalage entre deux têtes, en tours
Config.Irrigation = {
	ring = 20.72,
	pipe = 0.95,
	head = 3.2,
	entry = 2.5,
	reach = 21.6,
	flight = 0.85,
	gravity = 40,
	spray = 5,
	period = 5,
	seconds = 7,
	rest = 25,
	drops = 34,
	plots = 3,
	view = 170,
	phone = { drops = 15, plots = 2, view = 110 },
	water = { size = { 0.45, 0.75 }, squash = -1.4, transparency = { 0.1, 0.45 }, color = { 205, 232, 250 }, slowest = 0.35, phase = 0.13 },
}

-- Hauteur du dessus de chaque sol, en studs (voir shared/Plan). paint : épaisseur d'une marque au sol
Config.Ground = { lawn = 0.07, yard = 0.11, path = 0.15, road = 0.2, paint = 0.03, walk = 0.5, curb = 0.56, plaza = 0.5 }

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

-- Le jour et la nuit, un décor : rien ne change dans le jeu. Un tour dure une vingtaine de minutes, le même pour tout le
-- serveur, qui s'ouvre au début du jour. steps : à la fin de chaque étape, l'heure du ciel (elle continue après 24) et ses
-- couleurs ; ease : le soleil part et s'arrête en douceur. Le jour, l'heure bouge à peine : c'est l'éclairage choisi pour
-- le jeu. looks : ce qui change par rapport à Config.Light (« day »). lamps : part des lampes et des fenêtres allumées.
-- Le soir et le matin, le soleil reste près de l'horizon : au-dessous, le ciel est noir quelles que soient les couleurs.
-- Avant l'aube, la lune s'éteint : on ne voit pas ses ombres faire demi-tour
Config.DayNight = {
	start = 13.4,
	steps = {
		{ seconds = 780, hour = 16.4, look = "day" },
		{ seconds = 70, hour = 17.1, look = "golden" },
		{ seconds = 50, hour = 17.75, look = "dusk" },
		-- Passé 17 h 50, Roblox peint un ciel noir : le soleil attend que la nuit ait tendu son voile de nuages
		{ seconds = 24, hour = 17.84, look = "night" },
		{ seconds = 22, hour = 20.5, look = "night", ease = true },
		{ seconds = 164, hour = 23.5, look = "night" },
		{ seconds = 30, hour = 29.95, look = "darkest" },
		{ seconds = 45, hour = 30.5, look = "dawn" },
		{ seconds = 75, hour = 37.4, look = "day", ease = true },
	},
	looks = {
		day = { lamps = 0 },
		golden = {
			lamps = 0.35,
			brightness = 2.7,
			ambient = { 58, 42, 40 },
			outdoorAmbient = { 142, 110, 112 },
			atmosphere = { density = 0.33, haze = 2.6, glare = 0.6, color = { 255, 196, 140 }, decay = { 236, 130, 96 } },
			sunRays = { intensity = 0.09 },
			colors = { saturation = 0.14, tint = { 255, 224, 194 } },
		},
		dusk = {
			lamps = 0.8,
			brightness = 1.3,
			exposure = 0.2,
			ambient = { 58, 50, 74 },
			outdoorAmbient = { 122, 106, 150 },
			diffuse = 0.7,
			atmosphere = { density = 0.31, haze = 1.9, glare = 0.2, color = { 224, 166, 182 }, decay = { 132, 94, 142 } },
			bloom = { intensity = 0.4, threshold = 1.8 },
			colors = { saturation = 0.12, tint = { 246, 228, 244 } },
		},
		night = {
			lamps = 1,
			brightness = 1.6,
			exposure = 0.35,
			ambient = { 60, 66, 102 },
			outdoorAmbient = { 98, 110, 160 },
			diffuse = 0.5,
			atmosphere = { density = 0.29, haze = 0.6, glare = 0, color = { 122, 142, 200 }, decay = { 54, 64, 112 } },
			bloom = { intensity = 0.4, threshold = 1.8 },
			sunRays = { intensity = 0 },
			colors = { saturation = 0.08, contrast = 0.06, tint = { 218, 226, 255 } },
			clouds = { cover = 1, density = 0.12 }, -- un voile sans trou : derrière lui, le ciel est tout noir
		},
		darkest = {
			lamps = 1,
			brightness = 0.1,
			exposure = 0.4,
			ambient = { 66, 70, 106 },
			outdoorAmbient = { 110, 118, 168 },
			diffuse = 0.5,
			atmosphere = { density = 0.3, haze = 0.8, glare = 0, color = { 130, 140, 196 }, decay = { 62, 66, 116 } },
			bloom = { intensity = 0.4, threshold = 1.8 },
			sunRays = { intensity = 0 },
			colors = { saturation = 0.08, contrast = 0.06, tint = { 222, 228, 255 } },
			clouds = { cover = 1, density = 0.12 },
		},
		dawn = {
			lamps = 0.15,
			brightness = 1.5,
			exposure = 0.18,
			ambient = { 58, 50, 60 },
			outdoorAmbient = { 136, 116, 136 },
			diffuse = 0.75,
			atmosphere = { density = 0.3, haze = 2, glare = 0.4, color = { 255, 206, 190 }, decay = { 214, 150, 160 } },
			bloom = { intensity = 0.4, threshold = 1.8 },
			sunRays = { intensity = 0.08 },
			colors = { saturation = 0.12, tint = { 255, 236, 226 } },
		},
	},
	-- Sous la pluie : la lumière est multipliée, l'exposition baisse, le ciel se couvre
	rain = { brightness = 0.43, exposure = -0.15, clouds = { cover = 0.95, density = 0.7 }, atmosphere = { density = 0.36, haze = 1.6 }, fade = 5 },
	-- Sous le grand soleil (voir Config.Sun) : la lumière est multipliée et dorée, les nuages s'écartent, les rayons se voient
	sun = {
		brightness = 1.12,
		exposure = 0.05,
		clouds = { cover = 0.36, density = 0.16 },
		atmosphere = { haze = 0.9, glare = 0.8, color = { 255, 230, 178 } },
		sunRays = { intensity = 0.17 },
		colors = { saturation = 0.17, tint = { 255, 240, 206 } },
		fade = 4,
	},
	-- Heures entre deux mouvements du soleil : tant qu'il va lentement, puis quand il va vite, sur téléphone et sur ordinateur
	move = { still = 0.01, phone = 0.004, computer = 0.0015 },
}
-- Ce qui s'allume le soir (voir client/Lumieres). window : couleur donnée au verre des fenêtres ; off : à celui d'une lampe
-- éteinte. halo : vraie lumière des lampes les plus proches, au plus count (phone : sur téléphone), jusqu'à view studs ;
-- range : sa portée, un peu plus pour une grande pièce, au plus far ; low : hauteur de la lumière au-dessus du bas d'une
-- grande pièce ; soft : studs sur lesquels elle s'éteint avant de passer à une autre lampe. dim : part effacée, la nuit, des
-- pièces au sol qui brillent le jour. headlight : phare d'un véhicule monté, à la hauteur et à l'avancée de places, en studs
Config.NightLights = {
	window = { 255, 152, 48 },
	off = { 214, 219, 224 },
	halo = { count = 14, phone = 6, view = 110, range = 22, far = 28, low = 6, soft = 14, brightness = 0.75, color = { 255, 196, 120 }, fade = 0.6 },
	dim = 0.7,
	headlight = {
		range = 46,
		angle = 78,
		brightness = 2.2,
		color = { 255, 236, 200 },
		tilt = 9, -- degrés vers le sol
		places = {
			gyro = { 0.9, 1.4 },
			bike = { 3, 3.7 },
			trike = { 2.6, 5 },
			quad = { 2.3, 4 },
			tractor = { 3.4, 5.6 },
			pickup = { 3, 6 },
			truck = { 3.2, 4.8 },
			airship = { 4, 12 },
		} :: { [string]: { number } },
	},
}
-- L'arc-en-ciel, quand la pluie cesse en plein jour (voir client/ArcEnCiel). away, radius, low : distance au joueur, rayon et
-- hauteur de ses pieds ; seconds : combien de temps il reste ; fade : secondes pour paraître, puis pour s'effacer
Config.Rainbow = { away = 400, radius = 290, low = -22, seconds = 80, fade = { 7, 14 }, transparency = 0.62 }
-- Les petites bêtes que chaque appareil anime autour du joueur (voir client/Faune) ; la nuit, elles dorment
Config.Wildlife = {
	view = { computer = 130, phone = 85 }, -- studs : au-delà, on ne les dessine pas
	-- La mare de chaque ferme (voir Modeles/Verger), depuis son milieu. pond : demi-largeur et demi-profondeur ; deck :
	-- demi-largeur du ponton, d'où à où il s'avance ; bob : le bouchon de la canne à pêche ; raft : la maison des canards ;
	-- loop : leur ronde ; nest : où ils dorment
	ducks = {
		pond = { 14.5, 10.2 },
		deck = { 1.62, -13.4, -6.2 },
		bob = { 1.2, -3.3 },
		raft = { 5.6, 3.4 },
		loop = { { -6, -3 }, { -2.6, -2.7 }, { 1.2, -1.7 }, { 4.8, -2.5 }, { 7.8, -3.6 }, { 9.9, -2.3 }, { 8, -1.1 }, { 4.6, -0.7 }, { 1.7, 1.2 }, { 0.8, 4.4 }, { -0.6, 6.6 }, { -3, 5.2 }, { -6.4, 4.2 }, { -8.6, 2 }, { -8, -0.8 } },
		nest = { 0.4, 2.6 },
		-- Ils nagent move secondes, le temps de faire stride studs, puis s'arrêtent pause secondes ; young canetons suivent leur
		-- mère à gap studs les uns des autres
		move = 8,
		pause = 5,
		stride = 11,
		young = 3,
		gap = 1.35,
	},
	-- Un poisson saute dans chaque mare toutes les every secondes. spots : d'où, vers quel côté (degrés)
	fish = { every = 19, seconds = 1.05, height = 2.7, reach = 2.6, spots = { { -5, 1.4, 60 }, { 9.4, -4.6, 200 }, { -3, -5.4, 130 }, { 3.4, 7.4, 280 } } },
	-- reach : dans quel rayon ils cherchent des fleurs ; rest : secondes sur chacune
	butterflies = { count = 6, phone = 3, reach = 46, speed = 5.5, rest = { 1.5, 4.5 }, tints = { { 255, 200, 80 }, { 255, 160, 190 }, { 140, 200, 255 }, { 255, 250, 235 }, { 200, 160, 240 } } },
	bees = { count = 5, near = 60 }, -- par groupe de ruches
	-- Par endroit où ils picorent, à apart studs les uns des autres. Ils s'envolent à moins de flee studs du joueur et
	-- reviennent après away secondes
	sparrows = { count = 5, phone = 3, reach = 2.8, apart = 1.15, flee = 9, away = 14 },
}
-- Lucioles, la nuit, autour du joueur : width, height : la boîte où elles volent ; life : secondes de vie
Config.Fireflies = { rate = 8, phone = 4, width = 80, height = 9, life = { 4, 8 }, size = 0.32, speed = 1.3, color = { 222, 255, 130 } }

-- Positions d'une ferme, { x, z } depuis son centre : z négatif vers la route, z positif vers le fond.
-- x négatif : les bâtiments ; x positif : les champs. On commence près de la route.
Config.Farm = {
	-- Où l'on arrive, et vers où l'on regarde, en degrés (0 : la route ; -90 : les champs). Demandé par Florian : juste devant la
	-- première case à labourer. Loin des deux pastilles, qu'un pas en arrière ouvrirait
	spawn = { 10.2, -130, -90 },
	park = { 0, -142, 180 }, -- pareil au volant, avec « Ma ferme » : au milieu de l'allée, un camion mordrait sur le champ
	tile = 4.5, -- côté d'une case du champ
	laneWidth = 16, -- allée goudronnée centrale
	laneEnd = 108, -- fin de l'allée, vers le fond
	sidewalk = 3.9, -- trottoirs des deux côtés de l'allée, bordure comprise
	gate = 13.4, -- du milieu de l'allée à chaque poteau du portail : les trottoirs passent dessous
	-- L'allée est en terre au départ, goudronnée une fois l'employé engagé et l'amélioration de véhicule achetée
	paveLane = { employee = "porter", building = "barn", upgrade = "cart", rank = 1 },
	paths = { -75, -1, 73 }, -- allées de terre entre deux rangées
	pathWidth = 7,
	pathEnds = { -168, 114 }, -- où finit chaque allée de terre, côté bâtiments puis côté champs
	-- Un chemin de terre qui en rejoint un autre s'évase de chaque côté de flare fois sa largeur ; bend : rayon intérieur de ses
	-- virages ; fork : au bout de l'allée en terre, longueur sur laquelle le chemin du verger s'en détache
	flare = 0.55,
	bend = 3,
	fork = 12,
	-- Petits chemins, { x, z } des deux bouts. trails : en terre, width de large, pour les véhicules (truck) ou à pied.
	-- slabs : en dalles
	trails = {
		{ from = { -28, -55 }, to = { -28, -75 }, width = 7, truck = true }, -- boucle où le livreur charge
		{ from = { -8, -55 }, to = { -28, -55 }, width = 7, truck = true },
		{ from = { -58.3, -1 }, to = { -58.3, 73 }, width = 3.2 }, -- entre le poulailler et le moulin
	},
	slabs = {
		{ from = { -8.4, -122.3 }, to = { -30, -122.3 }, width = 3 }, -- de l'allée au réservoir
	},
	-- Cours en terre battue devant les bâtiments : { x, z, largeur, profondeur }
	yards = {
		coop = { -34.5, 14.5, 46, 25 },
		mill = { -85.5, 15.5, 46, 27 },
		bakery = { -41, 88.5, 50, 25 },
		dairy = { -91, 88.5, 46, 25 },
		pastry = { -148.7, 88.5, 45, 25 },
		barn = { -61, -58, 54, 28 },
		tank = { -30, -126.5, 30, 12 },
	},
	-- Terre battue sous les bottes et les tonneaux
	pads = { { 25.2, -153, 26, 10.5 } },
	zone = { 9, 6 }, -- zone où l'on dépose : largeur, profondeur (celles où l'on prend : Config.Storage)
	-- Centre de chaque parcelle, dans l'ordre d'achat
	parcels = { { 34, -112 }, { 80, -112 }, { 34, -38 }, { 80, -38 }, { 34, 36 }, { 80, 36 } },
	-- Le panneau devant chaque parcelle, qui dit ce qu'on y plante : { x, z } depuis son centre, et de combien de degrés il se
	-- tourne vers l'allée. size : { largeur, profondeur } au sol, une fois tourné ; reach : à cette distance on peut l'utiliser
	-- selene: allow(mixed_table)
	seedSign = { -8, -25.2, 22, size = { 6.4, 3.4 }, reach = 6.5 },
	-- Le panneau d'affichage de l'usine, à côté du portail, face à l'arrivée et au champ : aucun tapis ne passe devant. size : sa
	-- place au sol une fois tourné
	factory = { at = { 25.5, -154 }, turn = 168, size = { 17.2, 6.6 } },
	-- Le voyant de chaque bâtiment, à côté de son panneau d'améliorations, jamais sous le pont d'un tapis
	lights = {
		field = { 42, -85 },
		coop = { -31, 14 },
		mill = { -93, 14 },
		bakery = { -47, 86 },
		dairy = { -98, 86 },
		pastry = { -142.5, 86 },
		barn = { -57, -62 },
	},
	-- at : centre ; turn : orientation en degrés (0 = façade vers la route) ; scale : place qu'il prend, en multiple d'un
	-- bâtiment de 12 studs de côté (sa façade ne dépasse pas 8 × scale devant le centre : voir tests/Zones) ;
	-- input, output : zones de chargement et de déchargement ; outputTurn : orientation de la sortie, dont
	-- les étagères sont au fond ; panel : panneau d'améliorations ;
	-- label : { x, z } du niveau écrit au-dessus du toit ; une hauteur en plus quand il n'y a pas de toit
	buildings = {
		tank = { at = { -36, -112 }, turn = 0, scale = 1.3, fill = { -36, -128 }, panel = { -18, -128 }, label = { -36, -112 } },
		field = { at = { 57, -38 }, turn = 0, scale = 1, output = { 20, -85 }, outputTurn = 180, panel = { 18, -143 }, label = { 34, -112, 8.5 } },
		barn = { at = { -62, -34 }, turn = 0, scale = 2.3, input = { -80, -62 }, output = { -44, -62 }, panel = { -62, -62 }, label = { -62, -34 } },
		coop = { at = { -36, 40 }, turn = 0, scale = 1.5, input = { -50, 14 }, output = { -21, 10 }, panel = { -36, 14 }, label = { -36, 40 } },
		mill = { at = { -88, 40 }, turn = 0, scale = 1.5, input = { -102, 14 }, output = { -74, 14 }, panel = { -88, 14 }, label = { -88, 40 } },
		bakery = { at = { -42, 112 }, turn = 0, scale = 1.7, input = { -58, 86 }, output = { -26, 86 }, panel = { -42, 86 }, label = { -42, 112 } },
		dairy = { at = { -93, 112 }, turn = 0, scale = 1.6, input = { -107, 86 }, output = { -79, 86 }, panel = { -93, 86 }, label = { -93, 112 } },
		pastry = { at = { -147.5, 112 }, turn = 0, scale = 1.7, input = { -134, 86 }, output = { -161, 86 }, panel = { -147.5, 86 }, label = { -147.5, 112 } },
	},
	-- Où rien ne pousse, en plus des chemins et des zones au sol : { x0, x1, z0, z1 }. La place de chaque bâtiment à son plus
	-- grand, annexes et silos compris, pour qu'aucune touffe ne se retrouve dedans après une amélioration
	bare = {
		{ -58.5, -12, -127, -97 }, -- réservoir, forage et chambre des vannes
		{ -92.5, -36.5, -49, -16 }, -- grange
		{ -56.5, -15.5, 25, 58 }, -- poulailler
		{ -109, -63.5, 25, 55 }, -- moulin
		{ -65, -18, 97, 127.5 }, -- boulangerie
		{ -115, -71, 97, 128 }, -- étable
		{ -170, -125.5, 98, 128 }, -- pâtisserie
		{ 106, 114.5, -96.5, -82.5 }, -- silo à graines et presse
		{ 105.5, 114.5, -66, -54 }, -- réserve de récolte
		{ 41, 51, -153, -141 }, -- étal
		{ 54, 60, -110.5, -108.5 }, -- tuyaux entre deux parcelles
		{ 54, 60, -36.5, -34.5 },
		{ 54, 60, 37.5, 39.5 },
	},
	-- Abords du champ, entre les parcelles et la clôture, tournés vers les parcelles : { x, z, étendue le long de la clôture,
	-- profondeur }. fertilizer : les doseurs d'engrais au bord des parcelles, un par rang de la pousse sauf le dernier (le
	-- chapeau doré de l'épouvantail)
	edge = {
		seeds = { 110.6, -112, 34, 9.4 }, -- la grainerie, son étal, ses silos et sa serre
		press = { 110.8, -86, 6, 5 },
		output = { 111, -61, 10.6, 8 },
		scarecrow = { 109.5, -37, 5, 2 },
		tools = { 111.4, -11.5, 9, 5 },
		farmer = { 110.6, 28, 31, 9.4 }, -- la maison, le potager et le tableau d'honneur
		fertilizer = { x = 103.4, z = { -121, -103, -47, -29, 27, 45, -112, -38, 36 } },
	},
	-- Panneau d'améliorations du personnage : face au réservoir, entre la route du garage et la clôture
	character = { -36, -151.2 },
	-- L'employé de chaque bâtiment qui transforme : sa place devant (home), où il dépose (feed) et ramasse (collect), et
	-- d'où vient chaque chose à rapporter. Il y va par les chemins et les trottoirs (voir shared/Trajets)
	staff = {
		coop = { home = { -31.5, 20.5 }, feed = { -51.5, 9.4 }, collect = { -22.5, 3.4 }, from = { wheat = { 18, -78 }, water = { -29.4, -122.3 } } },
		mill = { home = { -94.6, 22.5 }, feed = { -103.5, 9.4 }, collect = { -75.5, 7.4 }, from = { wheat = { 18, -78 } } },
		bakery = {
			home = { -49.7, 93.5 },
			feed = { -56.5, 81.4 },
			collect = { -27.5, 79.4 },
			from = { flour = { -75.5, 7.4 }, water = { -29.4, -122.3 } },
		},
		dairy = {
			home = { -99.6, 94 },
			feed = { -108.5, 81.4 },
			collect = { -80.5, 79.4 },
			from = { corn = { 18, -78 }, water = { -29.4, -122.3 } },
		},
		pastry = {
			home = { -155, 94 },
			feed = { -135.5, 81.4 },
			collect = { -162.5, 79.4 },
			from = { flour = { -75.5, 7.4 }, egg = { -22.5, 3.4 }, milk = { -80.5, 79.4 } },
		},
	},
	-- Emplacement de chaque bouton d'achat : assez loin du bâtiment pour que sa clôture ou ses murs ne se
	-- referment pas sur le joueur, même à vélo (voir tests/Zones)
	buttons = {
		coop = { -36, 5.9 },
		barn = { -62, -69.4 },
		mill = { -88, 23 },
		bakery = { -42, 94 },
		dairy = { -93, 94 },
		pastry = { -147.5, 94 },
		farmer = { 34, -143 }, -- devant la première parcelle, hors de l'allée goudronnée
		keeper = { -20.5, 21.5 },
		porter = { -20.2, -65 },
		artisan = { -88, 5.9 },
		courier = { -98, -62 },
		stall = { 40, -150 },
		baker = { -20.5, 94.3 },
		milker = { -77.5, 95 },
		confectioner = { -164, 94.5 },
		beltCoop = { -36, 21.6 },
		beltMill = { 17, -9 },
		beltFlour = { -70, 58 },
		beltMilk = { -141.7, 93 },
		beltEgg = { -21, 61 },
		beltBranch = { -76, 58 },
	},
	-- Le garage. at, size : sa dalle, son milieu puis { largeur, profondeur } ; places : le milieu de ses deux places, la 1,
	-- celle du joueur, près de l'allée, et la 2, celle du livreur ; kiosk : entre les deux, la borne qui les attribue
	garage = { at = { -85, -115.5 }, size = { 48, 33 }, places = { player = { -71.5, -115.5 }, courier = { -98.5, -115.5 } }, kiosk = { -85, -127.5 } },
	-- Route qui y mène depuis l'allée : z de son axe, largeur (bordures en plus), et la cour devant le garage, { x, z,
	-- largeur, profondeur }, où même le camion peut manœuvrer
	-- lamps : les lampadaires qui l'éclairent, côté rue
	garageRoad = { z = -140.2, width = 11, court = { -86.5, -142, 52, 20 }, lamps = { { -100.5, -154 }, { -73.5, -154 } } },
	-- L'étal, au bord de l'entrée et tourné vers l'allée. size : ce qu'il occupe une fois tourné, { x, z }
	stall = { at = { 47, -147 }, turn = 90, size = { 7, 10 } },
	signpost = { -19, -149.6 }, -- poteau fléché vers le garage, au coin de sa route
	mailbox = { -16.4, -156.3 },
	-- Les transporteurs : leurs places d'attente devant le stockage, et où ils se tiennent pour prendre ou déposer à
	-- chaque lieu, devant les zones, du côté du chemin
	porter = {
		homes = { { -57, -69.4 }, { -60.5, -69.4 }, { -64, -69.4 } },
		take = { field = { 21.5, -78 }, coop = { -19.5, 3.4 }, mill = { -72.5, 7.4 }, bakery = { -24.5, 79.4 }, dairy = { -77.5, 79.4 }, pastry = { -159.5, 79.4 }, barn = { -44, -69 } },
		drop = { coop = { -48.5, 9.4 }, mill = { -100.5, 9.4 }, bakery = { -59.5, 81.4 }, dairy = { -105.5, 81.4 }, pastry = { -132.5, 81.4 }, barn = { -80, -66.6 } },
	},
	-- Le livreur : où il charge près du stockage, tourné vers la route (load), et de combien il roule à droite de l'axe : de
	-- l'allée et des rues (lane), de la route du garage (side)
	courier = { load = { -28, -66 }, lane = 4, side = 2.6 },
	-- Au fond, un coin pour souffler (voir Modeles/Verger) : rien ne s'y achète. paths : ses chemins de terre, d'un bout à
	-- l'autre, depuis l'allée ; dock : celui qui bute contre le ponton ; trees : les fruitiers, { x, z, « pommes » ou
	-- « fleurs » } ; spots : la place de chaque objet, { x, z, largeur, profondeur, degrés } ; blooms : bouquets autour des
	-- ruches
	rest = {
		paths = {
			{ from = { 10.2, 108 }, to = { 10.2, 121 } },
			{ from = { 10.2, 121 }, to = { 101, 121 } },
			{ from = { 47, 121 }, to = { 47, 126.4 }, dock = true },
		},
		pathWidth = 3.2,
		trees = {
			{ 62, 88, "fleurs" },
			{ 80, 88, "pommes" },
			{ 98, 88, "pommes" },
			{ 53, 105, "pommes" },
			{ 71, 105, "pommes" },
			{ 89, 105, "fleurs" },
			{ 107, 105, "pommes" },
		},
		spots = {
			pond = { 47, 141, 36, 25, 0 },
			willow = { 29, 152.5, 5, 5, 0 },
			benchLeft = { 38.6, 125.4, 5.6, 2.6, 180 },
			benchRight = { 55.4, 125.4, 5.6, 2.6, 180 },
			picnic = { 18, 137, 13, 7, 0 },
			swing = { 75, 132, 8, 6, 0 },
			oak = { 77, 146, 6, 6, 0 },
			hives = { 95, 138, 9, 4, 6 },
			hivesAside = { 107, 131, 9, 7, -32 },
			picking = { 80, 88, 14, 9, 0 },
			barrow = { 91.5, 94, 4, 7, 24 },
		},
		crumbs = { 18, 130 }, -- où les moineaux picorent, devant la table
		blooms = { { 91, 133 }, { 94, 130.5 }, { 98, 133.6 }, { 101, 138 }, { 103, 126.5 }, { 111, 126 }, { 90, 142 }, { 100, 143 }, { 106, 138 }, { 112, 137 } },
	},
	-- Petits détails semés au sol sur chaque ferme (à réduire si un téléphone peine)
	decor = { flowerPatches = 48, pebbles = 31, hedges = 44, wild = 56 },
}

-- Prairie touffue, dessinée par chaque appareil autour de la caméra (voir client/Herbe). Par carré de
-- cell studs de côté : tufts touffes (de height studs de haut, dont les brins se penchent de reach au plus) et, avec la chance
-- flowers, un bouquet. radius : distance dessinée. touch… : valeurs sur téléphone. interval : secondes entre deux choix des
-- carrés à semer ; ils poussent ensuite un par image.
Config.Grass = {
	cell = 16,
	tufts = 24,
	touchTufts = 12,
	radius = 88,
	touchRadius = 56,
	height = { 0.55, 1.3 },
	reach = 0.75,
	flowers = 0.5,
	interval = 0.1,
}

----------------------------------------------------------------------------------------------------
-- Sons et réglages du joueur

-- Sons fournis avec Roblox, et du catalogue Pro Sound Effects offert à tous les jeux. volume : niveau à 100 % ; pitch : hauteur ;
-- gap : secondes avant de le rejouer ; span : le morceau qu'on en joue, en secondes ; takes : plusieurs prises, une par une
Config.Sounds = {
	click = { id = "rbxasset://sounds/button.wav", volume = 0.35, pitch = 1, gap = 0.05 },
	-- La récolte : à la main, sans pause de plus de rest secondes, le son monte à chaque geste (rise), et tient la note au bout de
	-- chain gestes. Celle du fermier garde la première note, et ne s'entend qu'à moins de near studs
	harvest = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.12, gap = 0.12, rise = { 1.3, 2.1 }, chain = 14, rest = 1.2, near = 60 },
	golden = { id = "rbxassetid://9119447936", volume = 0.6, pitch = 1.35, gap = 0.6 }, -- la récolte dorée : le carillon, plus clair
	good = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.4, pitch = 0.8, gap = 0.2 },
	level = { id = "rbxassetid://9119447936", volume = 0.5, pitch = 1, gap = 0.6 }, -- un carillon
	sale = { id = "rbxassetid://127645268874265", volume = 0.7, pitch = 1, gap = 0.5 }, -- une poignée de pièces, à la vente
	till = { id = "rbxassetid://9113728049", volume = 0.3, pitch = 1, gap = 0.5 }, -- et le tiroir-caisse, dessous
	hoe = { id = "rbxassetid://9114083746", volume = 0.35, pitch = 1, gap = 0.12 },
	seed = { id = "rbxassetid://9114083746", volume = 0.18, pitch = 1.7, gap = 0.12 },
	can = { id = "rbxassetid://9117942005", volume = 0.25, pitch = 1.3, gap = 0.2 },
	crate = { id = "rbxassetid://9117534186", volume = 0.35, pitch = 0.9, gap = 0.15 },
	-- Une pièce d'or qui tombe dans la tirelire. Plusieurs prises qui alternent, à la même force : une pièce ne coupe pas la
	-- précédente. rise : hauteur de la première et de la dernière d'une série, qui monte
	coin = { gap = 0.04, rise = { 0.94, 1.18 }, takes = {
		{ id = "rbxassetid://9113850116", volume = 0.32, span = { 0, 0.27 } },
		{ id = "rbxassetid://9125444738", volume = 0.22, span = { 0, 0.14 } },
		{ id = "rbxassetid://9113850116", volume = 0.32, span = { 0, 0.27 } },
		{ id = "rbxassetid://9113849910", volume = 1.2, span = { 0, 0.16 } },
	} },
	rooster = { id = "rbxassetid://9114370190", volume = 0.3, pitch = 1, gap = 60, span = { 7.55, 9 } }, -- au lever du jour
}
-- Musique de fond : une radio. Les morceaux (gratuits dans le Creator Store, d'APM Music) passent dans cet ordre, puis
-- recommencent, et chacun s'éteint pendant que le suivant monte. fade : secondes de ce passage ; skip : le même quand le
-- joueur demande le suivant. seconds : quand le suivant arrive, juste avant la dernière note ; level : met un morceau au
-- niveau des autres. Les deux viennent d'une mesure du son dans Studio
Config.Music = {
	volume = 0.1,
	fade = 5,
	skip = 0.8,
	tracks = {
		{ id = 9038622067, seconds = 130, level = 1 }, -- Lakefront Days, ukulélé doux
		{ id = 9040038353, seconds = 124, level = 0.9 }, -- Old Time Country Roads, guitare, banjo et mandoline
		{ id = 9038762538, seconds = 130, level = 1.15 }, -- Easy Uke, ukulélé, guitare et basse
		{ id = 1839993539, seconds = 130, level = 0.95 }, -- Happy Daze, folk à la guitare
		{ id = 9043457202, seconds = 125, level = 1.3 }, -- Laid Back Country Cowboy, country calme
	},
}
-- Les habitants du village (voir shared/Promenade, client/Tenues et client/Villageois). Chacun fait sa boucle, times fois par
-- jour depuis la seconde from du cycle (voir DayNight) : elle part de chez lui (home : numéro dans Map.houses) et y revient ;
-- le reste du temps, il est à l'intérieur. Une étape : by, les points { x, z } où passer, depuis le centre du village ; act, ce
-- qu'il fait ensuite, jusqu'à la seconde till de la boucle ou pendant seconds, tourné vers look ou assis au banc bench, du
-- côté side ; run : en courant. Un trajet nouveau se contrôle avec tests/Promenade.test.luau.
Config.Villagers = {
	walk = 5.4, -- studs par seconde
	run = 11,
	loop = 252, -- durée d'une boucle, la même pour tous : ils se retrouvent. Cinq fois la même font un jour et une nuit
	from = 1165, -- au lever du jour
	times = 4, -- rentrés avant la nuit
	inside = 3.4, -- studs derrière la porte : on ne les voit plus
	-- Place de chacun depuis le milieu du banc (la sienne : aside), d'où il s'assoit, hauteur
	bench = { aside = 1.55, front = 2.4, height = 1.57 },
	view = { computer = 190, phone = 120 }, -- studs : au-delà, on ne les dessine pas
	calm = 60, -- plus loin, ils ne bougent qu'une image sur deux
	-- Le joueur à moins de near studs : on le regarde ; on le salue pendant wave secondes, pas plus d'une fois toutes les again
	greet = { near = 15, wave = 2.4, again = 40 },
	-- L'eau de l'arrosoir : vitesses, secondes de vol, taille d'une goutte, gouttes par seconde (phone : sur téléphone)
	pour = { speed = { 4.8, 6 }, flight = 0.24, size = { 0.2, 0.32 }, rate = 60, phone = 28 },
	people = {
		-- Mamie et papi se retrouvent sur leur banc
		{
			name = "grandma",
			home = 18,
			pace = 0.8,
			steps = {
				{ by = { { -67.4, -76 } }, act = "look", seconds = 7, look = { -74, -74 } },
				{ by = { { -66, -66 }, { -39, -39 }, { -35, -36 }, { -26, -40.6 }, { -17.4, -41 }, { -16.4, -36 } }, act = "chat", bench = 8, side = 1, till = 170 },
				{ by = { { -16.4, -36 }, { -17.4, -41 }, { -26, -40.6 }, { -35, -36 }, { -39, -39 }, { -66, -66 }, { -67.4, -76 } } },
			},
		},
		{
			name = "grandpa",
			home = 17,
			pace = 0.7,
			steps = {
				{ by = { { -78, -67.8 }, { -70.5, -67.2 }, { -66, -66 }, { -39, -39 }, { -35, -36 }, { -26, -40.6 }, { -17.4, -41 }, { -16.4, -36 } }, act = "chat", bench = 8, side = -1, till = 158 },
				{ by = { { -16.4, -36 }, { -17.4, -41 }, { -26, -40.6 }, { -35, -36 }, { -39, -39 }, { -66, -66 }, { -70.5, -67.2 } }, act = "look", seconds = 6, look = { -74, -74 } },
				{ by = { { -78, -67.8 } } },
			},
		},
		-- Les enfants se courent après, sautent, vont lever les bras devant le podium et se reposent sur un banc
		{
			name = "girl",
			home = 12,
			aside = 1.15,
			steps = {
				{ by = { { 103, -28 }, { 103, -10.8 }, { 56, -10.8 }, { 44, -11.2 }, { 33, -15 } }, run = true },
				{ by = { { 30, -20 }, { 32, -26 }, { 28, -31 }, { 22, -31 }, { 20, -26 }, { 24, -20 }, { 30, -20 }, { 32, -26 }, { 28, -31 }, { 22, -31 }, { 20, -26 }, { 24, -20 }, { 30, -20 }, { 32, -26 }, { 28, -31 }, { 22, -31 } }, run = true, act = "jump", till = 48, look = { 27, -26 } },
				{ by = { { 30, -31.5 }, { 39, -39 }, { 65, -65 } }, run = true, act = "cheer", till = 72, look = { 60, -56 } },
				{ by = { { 39, -39 }, { 38.8, -33 }, { 40.6, -26.5 }, { 41.9, -18 }, { 40, -14.4 }, { 35, -15.4 } }, act = "sit", bench = 2, side = 1, till = 160 },
				{ by = { { 35, -15.4 }, { 44, -11.2 }, { 56, -10.8 }, { 103, -10.8 }, { 103, -28 } }, run = true },
			},
		},
		{
			name = "boy",
			home = 10,
			aside = 1.15,
			steps = {
				{ by = { { 103, -53 }, { 103, -10.8 }, { 56, -10.8 }, { 44, -11.2 }, { 33, -15 } }, run = true },
				{ by = { { 30, -20 }, { 32, -26 }, { 28, -31 }, { 22, -31 }, { 20, -26 }, { 24, -20 }, { 30, -20 }, { 32, -26 }, { 28, -31 }, { 22, -31 }, { 20, -26 }, { 24, -20 }, { 30, -20 }, { 32, -26 } }, run = true, act = "jump", till = 49, look = { 22, -31 } },
				{ by = { { 34, -34 }, { 39, -39 }, { 66, -63 } }, run = true, act = "cheer", till = 73, look = { 58, -58 } },
				{ by = { { 39, -39 }, { 38.8, -33 }, { 40.6, -26.5 }, { 41.9, -18 }, { 40, -14.4 }, { 35, -15.4 } }, act = "sit", bench = 2, side = -1, till = 156 },
				{ by = { { 35, -15.4 }, { 44, -11.2 }, { 56, -10.8 }, { 103, -10.8 }, { 103, -53 } }, run = true },
			},
		},
		-- Le facteur glisse une lettre dans chaque boîte et traverse aux passages piétons
		{
			name = "postman",
			home = 15,
			pace = 1.12,
			times = 3,
			steps = {
				{ by = { { 52, 103.4 }, { 55, 103.6 } }, act = "post", seconds = 3, look = { 55, 107 } },
				{ by = { { 30, 103.6 } }, act = "post", seconds = 3, look = { 30, 107 } },
				{ by = { { 10.8, 103 }, { 10.8, 125 }, { -10.8, 125 }, { -10.8, 103 }, { -25, 103.6 } }, act = "post", seconds = 3, look = { -25, 107 } },
				{ by = { { -49, 103.6 } }, act = "post", seconds = 3, look = { -49, 107 } },
				{ by = { { -10.8, 103 }, { -10.8, 57 }, { -11, 44 }, { -11, 31.5 }, { -23, 23 }, { -31, 11 }, { -30, -11 }, { -25, -19 }, { -18, -26 }, { -11, -30 }, { -11, -44 }, { -10.8, -57 }, { -10.8, -103 }, { -32, -103.6 } }, act = "post", seconds = 3, look = { -32, -107 } },
				{ by = { { -55, -103.6 } }, act = "post", seconds = 3, look = { -55, -107 } },
				{ by = { { -10.8, -103 }, { -10.8, -125 }, { 10.8, -125 }, { 10.8, -103 }, { 25, -103.6 } }, act = "post", seconds = 3, look = { 25, -107 } },
				{ by = { { 49, -103.6 } }, act = "post", seconds = 3, look = { 49, -107 } },
				{ by = { { 10.8, -103 }, { 10.8, -57 }, { 11, -44 }, { 11, -31 }, { 22.3, -22.3 }, { 30.5, -12 }, { 36, 0 }, { 42.6, 11 }, { 41.2, 18.5 }, { 37.4, 27 }, { 34.5, 33 }, { 28.3, 36.2 }, { 20.2, 41 }, { 12, 44 }, { 10.8, 57 }, { 10.8, 103 }, { 52, 103.4 } } },
			},
		},
		-- La jardinière arrose les bacs de la place, puis se repose
		{
			name = "gardener",
			home = 14,
			pace = 0.95,
			steps = {
				{ by = { { 103, 26.3 }, { 103, 10.8 }, { 56, 10.8 }, { 45.85, 13 } }, act = "pour", seconds = 9, look = { 47.5, 17.3 } },
				{ by = { { 45.4, 10 }, { 45.4, -10 }, { 45.85, -13 } }, act = "pour", seconds = 9, look = { 47.5, -17.3 } },
				{ by = { { 43.4, -13.6 }, { 41.9, -18 }, { 40.6, -26.5 }, { 38.8, -33 }, { 36, -36 }, { 27.8, -39.4 }, { 18, -42 }, { 13, -44 }, { 13.25, -45.5 } }, act = "pour", seconds = 9, look = { 17.3, -47.5 } },
				{ by = { { 10, -45.5 }, { -10, -45.5 }, { -13.25, -45.5 } }, act = "pour", seconds = 9, look = { -17.3, -47.5 } },
				{ by = { { -10, -45.5 }, { 10, -44 }, { 13.6, -40.5 }, { 14.6, -36 } }, act = "sit", bench = 1, side = -1, till = 176 },
				{ by = { { 14.6, -36 }, { 13.8, -31 }, { 22.3, -22.3 }, { 30.5, -12 }, { 36, 0 }, { 43, 10.2 }, { 56, 10.8 }, { 103, 10.8 }, { 103, 26.3 } } },
			},
		},
		-- Le musicien joue le jour et le soir, dos à la fontaine
		{
			name = "musician",
			home = 11,
			times = 5,
			steps = {
				{ by = { { -28, 103 }, { -10.8, 103 }, { -10.8, 57 }, { -11, 44 }, { -11, 33 }, { -13.2, 29.4 } }, act = "guitar", till = 212, look = { -17.4, 41 } },
				{ by = { { -11, 33 }, { -11, 44 }, { -10.8, 57 }, { -10.8, 103 }, { -28, 103 } } },
			},
		},
		-- La promeneuse fait le tour du quartier avec son chien, de jour comme de nuit
		{
			name = "walker",
			home = 3,
			times = 5,
			dog = true,
			steps = {
				{ by = { { -29.7, -103 }, { -10.8, -103 }, { -11, -130 }, { -14.6, -135 }, { -127, -135 }, { -132.6, -132.6 }, { -135, -127 }, { -135, -14.6 }, { -130, -11 }, { -57, -10.8 }, { -49, -9 }, { -45, -5.4 }, { -38, -5.4 }, { -36.6, -7 } }, act = "sit", bench = 7, side = 1, till = 168 },
				{ by = { { -36.6, -7 }, { -30, -11 }, { -25, -19 } }, act = "look", seconds = 9, look = { 0, 0 } },
				{ by = { { -18, -26 }, { -11, -30 }, { -11, -44 }, { -10.8, -57 }, { -10.8, -103 }, { -29.7, -103 } } },
			},
		},
	},
}
-- Curseurs du menu Réglages, dans l'ordre. « master » règle tout, « effects » comprend les bruits de pas.
Config.AudioChannels = { "master", "music", "effects", "ambience" }
-- Fond sonore, en boucle. Oiseaux le jour, grillons la nuit : ils baissent sous la pluie (hush), et night est ce qui reste
-- des oiseaux la nuit. hens : autour du poulailler, entendu jusqu'à range studs
Config.Ambience = {
	birds = { id = 9112832297, volume = 0.9 },
	crickets = { id = 9112764040, volume = 0.3 },
	wind = { id = 9112777914, volume = 0.12 },
	rain = { id = 9112857054, volume = 0.35 },
	hens = { id = 138824127068640, volume = 0.3, near = 8, range = 60 },
	fountain = { id = 9126198525, volume = 0.4, near = 12, range = 75 },
	-- La même eau, jouée plus grave : les cascades grondent. La rivière s'entend à moins de range studs de la rive
	falls = { id = 9126198525, volume = 0.55, near = 30, range = 230, pitch = 0.55 },
	sprinklers = { id = 9126200774, volume = 0.22, near = 14, range = 75 }, -- les asperseurs d'une parcelle
	river = { id = 9126198525, volume = 0.16, range = 55, pitch = 0.8 },
	bees = { id = 9113414134, volume = 0.12, near = 6, range = 34 },
	-- Le travail de la ferme, tout bas : un tapis roulant qui tourne, le feu du four, la meule du moulin
	belt = { id = 9113910422, volume = 0.06, near = 8, range = 45 },
	oven = { id = 9112780193, volume = 0.9, near = 8, range = 38 },
	mill = { id = 9113969663, volume = 0.2, near = 9, range = 45 },
	-- Joués une fois : le chien qui salue, le poisson qui retombe, les moineaux qui s'envolent
	bark = { id = 9114370190, volume = 0.22, near = 12, range = 90, span = { 9.75, 10.15 }, once = true },
	splash = { id = 9117947034, volume = 0.3, near = 10, range = 70, once = true },
	wings = { id = 9113444620, volume = 1.2, near = 10, range = 60, once = true },
	hush = 0.35,
	night = 0.1,
	fade = 4, -- secondes pour passer d'un volume à l'autre
}
-- Bruit d'un véhicule monté, en boucle (voir client/Moteurs). volume, pitch : à l'arrêt, puis lancé ; span : le morceau du son
-- qui se répète, en secondes. near, range : studs jusqu'où on l'entend en entier, puis plus du tout
Config.Engines = {
	near = 28,
	range = 110,
	kinds = {
		gyro = { id = 9112908919, volume = { 0, 0.2 }, pitch = { 1.5, 2.2 } }, -- électrique : muet à l'arrêt
		-- Sans moteur : le cliquet de la roue
		bike = { id = 9118047029, volume = { 0, 0.16 }, pitch = { 0.7, 1.15 }, span = { 1, 8 } },
		trike = { id = 9118047029, volume = { 0, 0.16 }, pitch = { 0.62, 1 }, span = { 1, 8 } },
		quad = { id = 9112786418, volume = { 0.16, 0.3 }, pitch = { 0.9, 1.5 }, span = { 0, 14 } },
		tractor = { id = 9112754989, volume = { 0.4, 0.7 }, pitch = { 0.85, 1.3 } },
		pickup = { id = 9112919458, volume = { 0.11, 0.21 }, pitch = { 0.9, 1.45 } },
		truck = { id = 9112971190, volume = { 0.16, 0.3 }, pitch = { 0.85, 1.25 }, span = { 40, 100 } },
		airship = { id = 9112812234, volume = { 0.05, 0.085 }, pitch = { 0.8, 1.2 } },
	},
}
-- La météo, la même pour tout le serveur : une averse, un grand soleil, au moins WeatherGap secondes entre les deux.
Config.WeatherGap = 60
-- Le grand soleil, en plein jour seulement : secondes avant le premier, durée, pause entre deux (tirée entre les deux
-- nombres). pace : tout ce qui pousse va pace fois plus vite pendant qu'il brille. look : grains de lumière qui flottent
-- autour du joueur, comme Config.Fireflies (le ciel : voir Config.DayNight.sun)
Config.Sun = {
	first = 150,
	seconds = 90,
	pause = { 420, 780 },
	pace = 2,
	look = { width = 64, height = 16, rate = 46, phone = 22, life = { 3, 5 }, speed = 1.6, size = 0.42, color = { 255, 212, 96 } },
}
-- L'averse : secondes avant la première, durée, pause entre deux (tirée entre les deux nombres), secondes entre deux
-- arrosages. look : gouttes autour de l'objectif (le ciel : voir Config.DayNight.rain)
Config.Rain = {
	first = 300,
	seconds = 60,
	pause = { 600, 1200 },
	interval = 3,
	look = {
		width = 70,
		height = 26,
		rate = 700,
		speed = 70,
		size = 0.68,
		squash = -2.6, -- négatif : étirées dans le sens de la chute
		transparency = 0,
		color = { 205, 225, 245 },
	},
}
-- Langues proposées. Sans choix du joueur, le jeu suit la langue de son compte Roblox.
Config.Languages = {
	{ code = "en", name = "English" },
	{ code = "fr", name = "Français" },
	{ code = "es", name = "Español" },
	{ code = "pt", name = "Português" },
	{ code = "de", name = "Deutsch" },
	{ code = "it", name = "Italiano" },
	{ code = "pl", name = "Polski" },
	{ code = "tr", name = "Türkçe" },
	{ code = "ru", name = "Русский" },
	{ code = "id", name = "Bahasa Indonesia" },
	{ code = "vi", name = "Tiếng Việt" },
	{ code = "th", name = "ไทย" },
	{ code = "ja", name = "日本語" },
	{ code = "ko", name = "한국어" },
	{ code = "zh", name = "简体中文" },
}

----------------------------------------------------------------------------------------------------
-- Bonus et production hors ligne

-- bonus : ventes et XP en plus par ami présent. tries, retryDelay : essais quand Roblox ne répond pas, en secondes
Config.Friends = { bonus = 0.10, max = 3, tries = 3, retryDelay = 5 }
-- Absence (voir HorsLigne) : rien en dessous de minSeconds, au plus maxSeconds de travail, par tranches de step secondes
Config.Offline = { minSeconds = 120, maxSeconds = 8 * 3600, step = 60 }


----------------------------------------------------------------------------------------------------
-- Récompenses (voir Recompenses, Missions et Cadeaux)
-- Une récompense : { money = minutes de revenus, seeds = { communes, rares, légendaires }, boost = { sorte, secondes } }

-- Revenu estimé d'une ferme, en $ par minute : base × argent gagné ^ power (tiré de la simulation) ; minimum : le
-- plus petit cadeau d'argent
Config.Income = { base = 0.25, power = 0.57, minimum = 0.2 }
-- Boosts de durée limitée, qui ne s'écoulent qu'en jeu
Config.Boosts = { xp = { factor = 2 }, production = { factor = 2 } }
Config.BoostOrder = { "xp", "production" }
-- Boosts de serveur (voir Bienfaits) : un joueur paie, tous ceux du serveur en profitent pendant seconds secondes. effects :
-- ce que chacun multiplie. Deux boosts sur le même effet s'ajoutent (×2 et ×2 font ×3) ; le total se combine avec les bonus
-- du joueur. rain : il pleut sur tous les champs. id, price : comme pour les achats en Robux, plus bas
Config.ServerBoosts = {
	party = { id = 0, price = 249, icon = "🎉", seconds = 900, effects = { xp = 2, sales = 2, production = 2 } },
	sales = { id = 0, price = 149, icon = "💰", seconds = 900, effects = { sales = 2 } },
	production = { id = 0, price = 99, icon = "⚡", seconds = 900, effects = { production = 2 } },
	xp = { id = 0, price = 79, icon = "⭐", seconds = 900, effects = { xp = 2 } },
	staff = { id = 0, price = 79, icon = "👷", seconds = 900, effects = { staff = 1.5 } },
	growth = { id = 0, price = 59, icon = "🌾", seconds = 900, effects = { growth = 2 } },
	speed = { id = 0, price = 49, icon = "💨", seconds = 900, effects = { speed = 1.25 } },
	rain = { id = 0, price = 49, icon = "🌧️", seconds = 300, effects = { rain = 2 } },
}
Config.ServerBoostOrder = { "party", "sales", "production", "xp", "staff", "growth", "speed", "rain" }

-- Feux d'artifice pendant le jour de fête (boost), dans le ciel devant le joueur : pause, secondes entre deux ; away, height :
-- où ils éclatent, en studs ; rise : secondes de montée ; sparks : étincelles de chacun (phone : sur téléphone) ; size,
-- reach : leur taille et leur portée, en studs ; double : chances qu'un second parte aussitôt ; glow : 0, des couleurs franches
-- sur un ciel clair, à 1, de la lumière ; whistle : chances qu'une fusée siffle en montant ; sounds : voir Config.Ambience (les
-- morceaux choisis viennent d'une mesure du son dans Studio)
Config.Fireworks = {
	boost = "party",
	pause = { 1.1, 2.8 },
	away = { 75, 125 },
	height = { 52, 84 },
	rise = 0.95,
	sparks = 128,
	phone = 60,
	size = 5.4,
	reach = 42,
	double = 0.45,
	glow = 0.25,
	whistle = 0.5,
	sounds = {
		rise = { id = 9114447104, volume = 0.1, near = 60, range = 320, span = { 0, 1 }, once = true },
		burst = { id = 9114361763, volume = 0.16, near = 60, range = 320, span = { 0, 1.2 }, once = true },
		crackle = { id = 9114447505, volume = 0.22, near = 60, range = 320, span = { 0.5, 2.6 }, once = true },
	},
	colors = { { 255, 92, 120 }, { 255, 190, 60 }, { 120, 230, 110 }, { 90, 200, 255 }, { 190, 130, 255 }, { 255, 130, 210 } },
}

-- Les pièces d'une vente filent du marchand (chest : hauteur de ses mains, en studs) au compteur d'argent (voir
-- client/Pieces). count : leur nombre ; burst : secondes où elles jaillissent, jusqu'à spread pixels ; travel : secondes de
-- vol ; gap : écart entre deux arrivées, assez long pour entendre tinter chacune ; roll : secondes que met le compteur à défiler
Config.Coins = { count = 9, burst = 0.22, spread = 74, travel = 0.5, gap = 0.07, size = 30, roll = 0.7, chest = 3.6 }
-- Le nuage de poussière et les étoiles d'un bâtiment construit ou agrandi (voir client/Etoiles). dust, stars : grains, moitié
-- moins sur téléphone ; small : part qui reste pour une amélioration qui ne change pas de niveau
Config.Sparkle = { dust = 34, stars = 46, small = 0.45, colors = { { 255, 236, 150 }, { 255, 255, 240 }, { 255, 206, 90 } } }

-- Dessin de chaque sorte de mission
Config.MissionIcons = { field = "🌾", tank = "💧", coop = "🥚", mill = "🥣", bakery = "🍞", dairy = "🥛", pastry = "🎂", earned = "💰", sales = "🛒", upgrades = "🔨", play = "🌙" }
-- Missions permanentes en parallèle, les défis du menu Progression (six au plus : la place à l'écran) : les paliers de chacune, et
-- la récompense de chaque palier
Config.Missions = {
	order = { "field", "earned", "upgrades", "sales", "coop", "bakery" },
	tracks = {
		field = { 50, 300, 1500, 6000, 25000, 100000 },
		earned = { 5, 50, 300, 1500, 6000, 25000 },
		upgrades = { 3, 12, 35, 85, 160, 250 },
		sales = { 5, 25, 100, 300, 800, 2000 }, -- celles du livreur comptent
		coop = { 25, 300, 2000, 10000, 50000, 200000 },
		bakery = { 10, 100, 500, 2000, 7000, 15000 },
	},
	rewards = {
		{ money = 2 },
		{ money = 3, seeds = { 20, 0, 0 } },
		{ money = 4, boost = { "xp", 300 } },
		{ money = 6, seeds = { 0, 15, 0 } },
		{ money = 8, boost = { "production", 600 } },
		{ money = 12, seeds = { 0, 0, 10 } },
	},
}
-- Le menu Progression : des chapitres à finir dans l'ordre, du premier blé au dirigeable (voir Chapitres). Textes dans Lang :
-- chapter_<key>, chapter_<key>_text et goal_<text>. Les missions d'un chapitre (goals, quatre au plus : la place à l'écran)
-- se lisent dans l'état de la ferme, donc ce qui est déjà fait compte tout de suite. Une seule sorte chacune :
--   owned : un bouton d'achat ; vehicle : un véhicule du magasin ; counter et target : un compteur (voir Missions.counter) ;
--   building, branch et rank : une amélioration, à ce rang ou plus.
-- text : clé de son texte quand elle n'est pas celle de l'achat ; icon : son dessin quand ce n'est pas celui de l'achat.
-- Une mission suivie doit pouvoir se faire : ce qui en débloque une autre vient avant elle.
-- L'argent des cadeaux se compte en minutes de revenus (voir Recompenses).
Config.Chapters = {
	{
		key = "start",
		icon = "🌾",
		reward = { money = 2, seeds = { 20, 0, 0 } },
		goals = {
			{ building = "player", branch = "tools", rank = 1, text = "hoe2" },
			{ counter = "sales", target = 3 },
			{ owned = "farmer", icon = "👷" },
			{ counter = "field", target = 50 },
		},
	},
	{
		key = "coop",
		icon = "🐔",
		reward = { money = 3, seeds = { 0, 10, 0 } },
		goals = {
			{ owned = "coop", icon = "🐔" },
			{ counter = "coop", target = 20 },
			{ owned = "beltCoop", icon = "🌾" },
			{ vehicle = "bike" },
		},
	},
	{
		key = "team",
		icon = "👷",
		reward = { seeds = { 0, 15, 0 }, boost = { "xp", 600 } },
		goals = {
			{ owned = "barn", icon = "📦" },
			{ building = "tank", branch = "drill", rank = 1, text = "drill" },
			{ owned = "keeper", icon = "🐔" },
			{ building = "field", branch = "plots", rank = 2, text = "plots3" },
		},
	},
	{
		key = "haul",
		icon = "🛒",
		reward = { money = 5, boost = { "production", 300 } },
		goals = {
			{ vehicle = "trike" },
			{ owned = "porter", icon = "👷" },
			{ owned = "stall", icon = "etal" },
			{ owned = "courier", icon = "triporteur" },
		},
	},
	{
		key = "mill",
		icon = "🥣",
		reward = { money = 6, seeds = { 0, 20, 0 } },
		goals = {
			{ owned = "mill", icon = "🥣" },
			{ owned = "beltMill", icon = "🌾" },
			{ vehicle = "quad" },
			{ owned = "artisan", icon = "👷" },
		},
	},
	{
		key = "bakery",
		icon = "🍞",
		reward = { seeds = { 0, 0, 5 }, boost = { "production", 600 } },
		goals = {
			{ owned = "bakery", icon = "🍞" },
			{ owned = "beltFlour", icon = "🥣" },
			{ counter = "bakery", target = 50 },
			{ owned = "baker", icon = "👷" },
		},
	},
	{
		key = "road",
		icon = "tracteur",
		reward = { money = 8, seeds = { 0, 30, 0 } },
		goals = {
			{ vehicle = "tractor" },
			{ building = "coop", branch = "hens", rank = 5, text = "hens6" },
			{ building = "bakery", branch = "ovens", rank = 1, text = "ovens2" },
			{ counter = "bakery", target = 500 },
		},
	},
	{
		key = "dairy",
		icon = "🐄",
		reward = { money = 9, seeds = { 0, 0, 8 } },
		goals = {
			{ owned = "dairy", icon = "🐄" },
			{ counter = "dairy", target = 50 },
			{ owned = "milker", icon = "👷" },
			{ building = "dairy", branch = "cows", rank = 1, text = "cows2" },
		},
	},
	{
		key = "pastry",
		icon = "🎂",
		reward = { money = 10, seeds = { 0, 0, 10 } },
		goals = {
			{ owned = "pastry", icon = "🎂" },
			{ owned = "beltEgg", icon = "🥚" },
			{ counter = "pastry", target = 50 },
			{ owned = "confectioner", icon = "👷" },
		},
	},
	{
		key = "field",
		icon = "pickup",
		reward = { money = 10, boost = { "xp", 900 } },
		goals = {
			{ building = "field", branch = "plots", rank = 4, text = "plots5" },
			{ vehicle = "pickup" },
			{ building = "tank", branch = "pipes", rank = 3, text = "pipes6" },
			{ building = "barn", branch = "porters", rank = 2, text = "porters3" },
		},
	},
	{
		key = "workshop",
		icon = "camion",
		reward = { money = 12, boost = { "production", 900 } },
		goals = {
			{ building = "coop", branch = "hens", rank = 7, text = "hens8" },
			{ building = "bakery", branch = "ovens", rank = 2, text = "ovens3" },
			{ building = "field", branch = "plots", rank = 5, text = "plots6" },
			{ vehicle = "truck" },
		},
	},
	{
		key = "harvest",
		icon = "houe",
		reward = { money = 15, seeds = { 0, 0, 15 } },
		goals = {
			{ building = "barn", branch = "capacity", rank = 10, text = "barn200" },
			{ building = "bakery", branch = "ovens", rank = 3, text = "ovens4" },
			{ building = "coop", branch = "hens", rank = 10, text = "hens11" },
			{ building = "player", branch = "tools", rank = 8, text = "hoe9" },
		},
	},
	{
		key = "estate",
		icon = "dirigeable",
		reward = { money = 20, seeds = { 0, 0, 25 }, boost = { "production", 1800 } },
		goals = {
			{ vehicle = "airship" },
			{ building = "field", branch = "farmerSickle", rank = 8, text = "sickle9" },
			{ counter = "upgrades", target = 300 },
		},
	},
} :: { any }
-- Secondes entre la dernière mission d'un chapitre et sa petite fête : le temps de voir ce qu'on vient d'acheter
Config.ChapterParty = 1.5
-- Quêtes du jour : count tirées chaque jour (minuit UTC) parmi celles que la ferme peut faire ; allDone : en plus,
-- une fois les trois encaissées
Config.Quests = {
	count = 3,
	reward = { money = 5 },
	allDone = { seeds = { 0, 5, 1 }, boost = { "xp", 600 } },
	pool = {
		{ kind = "field", target = 200 },
		{ kind = "tank", target = 200 },
		{ kind = "sales", target = 5 },
		{ kind = "upgrades", target = 3 },
		{ kind = "play", target = 20 },
		{ kind = "coop", target = 80, needs = "coop" },
		{ kind = "mill", target = 80, needs = "mill" },
		{ kind = "bakery", target = 25, needs = "bakery" },
		{ kind = "dairy", target = 40, needs = "dairy" },
		{ kind = "pastry", target = 20, needs = "pastry" },
	},
}
-- Cadeaux du temps de jeu, l'un après l'autre : minutes jouées dans la journée
Config.Gifts = {
	{ minutes = 5, reward = { seeds = { 15, 0, 0 } } },
	{ minutes = 10, reward = { money = 2 } },
	{ minutes = 20, reward = { boost = { "xp", 300 } } },
	{ minutes = 30, reward = { money = 3, seeds = { 0, 5, 0 } } },
	{ minutes = 45, reward = { boost = { "production", 300 } } },
	{ minutes = 60, reward = { money = 4, seeds = { 0, 0, 2 } } },
}
-- Série quotidienne : une récompense par jour, puis elle recommence. grace : jours manqués pardonnés ; big : les deux jours
-- qui valent beaucoup plus que les autres, demandés par Florian (le deuxième, pour donner envie de revenir dès le lendemain,
-- et le dernier). L'écran les montre en or
Config.Streak = {
	grace = 1,
	big = { [2] = true, [7] = true },
	rewards = {
		{ seeds = { 20, 0, 0 } },
		{ money = 30, seeds = { 0, 15, 3 }, boost = { "production", 1200 } },
		{ boost = { "xp", 600 } },
		{ seeds = { 0, 12, 0 } },
		{ money = 5 },
		{ boost = { "production", 600 } },
		{ money = 120, seeds = { 0, 50, 25 }, boost = { "production", 3600 } },
	},
}
Config.CodeLength = 20 -- longueur maximale d'un code saisi (les codes sont dans server/Codes)

-- Badges Roblox. id : numéro sur Roblox, 0 tant qu'il n'est pas créé. Un seul critère chacun : owned (achat fait),
-- counter et target (voir Missions.counter), streak (jours de série) ou rarity (un objet de cette rareté obtenu)
Config.Badges = {
	{ key = "firstSale", id = 4026402893355377, counter = "sales", target = 1 },
	{ key = "coop", id = 38088753945531, owned = "coop" },
	{ key = "farmer", id = 3863405492128874, owned = "farmer" },
	{ key = "mill", id = 3572194383961503, owned = "mill" },
	{ key = "bakery", id = 3083563397962395, owned = "bakery" },
	{ key = "legendary", id = 3593621189758130, rarity = 3 },
	{ key = "harvest", id = 3470467967383231, counter = "field", target = 10000 },
	{ key = "streak", id = 1771806144016389, streak = 7 },
}

-- Achats en Robux. Ni argent, ni graines, ni chances. id : numéro sur Roblox, 0 tant qu'il n'est pas créé (l'article reste
-- caché) ; price : prix conseillé en Robux (le vrai se règle sur Roblox) ; factor : multiplicateur
Config.PassOrder = { "sales", "staff", "vehicle", "seeds" }
Config.Passes = {
	sales = { id = 2132179457, price = 399, icon = "💰", factor = 2 }, -- ventes du joueur, de l'étal et du livreur
	staff = { id = 2128811884, price = 299, icon = "👷", factor = 1.5 }, -- vitesse de tous les employés
	vehicle = { id = 2128225784, price = 149, icon = "🚲", factor = 1.5 }, -- vitesse des véhicules
	seeds = { id = 2130367577, price = 99, icon = "🌱", factor = 2 }, -- réserve de graines
}
-- Ce que donne un produit : boosts = { [sorte] = secondes } pour le joueur, server = un boost de serveur, passes = des bonus
-- permanents. Un pack réunit les trois, d'autant plus avantageux qu'il est gros
Config.ProductOrder = { "production", "xp" }
Config.PackOrder = { "starter", "farmer", "tycoon" }
Config.Products = {
	production = { id = 3750645258, price = 49, icon = "⚡", boosts = { production = 1800 } },
	xp = { id = 3750645361, price = 49, icon = "⭐", boosts = { xp = 1800 } },
	starter = { id = 0, price = 249, icon = "🎁", tone = "go", passes = { "vehicle", "seeds" }, boosts = { xp = 3600 } },
	farmer = { id = 0, price = 499, icon = "🏠", tone = "info", passes = { "vehicle", "seeds", "staff" }, boosts = { xp = 3600, production = 3600 } },
	tycoon = {
		id = 0,
		price = 899,
		icon = "👑",
		tone = "sel",
		passes = { "vehicle", "seeds", "staff", "sales" },
		boosts = { xp = 7200, production = 7200 },
		server = "production",
	},
} :: { [string]: any }
-- Chaque boost de serveur est aussi un produit, « server_ » devant son nom
for kind, boost in Config.ServerBoosts do
	Config.Products["server_" .. kind] = { id = boost.id, price = boost.price, icon = boost.icon, server = kind }
end

-- Titres au-dessus du personnage (voir Titres). Celui de bienfaiteur se gagne en offrant un boost de serveur : il porte leur
-- nombre et prend le style suivant à chaque palier de tiers. Les autres sont gratuits, un exploit chacun, avec les mêmes
-- critères que les badges ; vehicle : ce véhicule acheté.
-- Un style (voir client/DessinTitre) : colors, ses couleurs ; across, de gauche à droite et non de haut en bas ; edge, le
-- contour des lettres ; glow, la force de sa lueur ; loop, secondes que mettent les couleurs à faire le tour, dont on voit
-- la part span ; stars, le nombre d'étincelles ; crown, une couronne sur l'icône ; plate, une plaque derrière. Les couleurs
-- glissent, rien ne clignote : jamais plus de deux tours par seconde
Config.GiverTitle = "benefactor"
Config.Titles = {
	{
		key = "benefactor",
		icon = "❤️",
		tiers = { 1, 3, 5, 10, 25, 50, 100 },
		styles = {
			{ colors = { { 255, 226, 235 } } },
			{ colors = { { 255, 150, 195 }, { 255, 92, 152 } }, edge = { 104, 12, 58 } },
			{ colors = { { 255, 196, 70 }, { 255, 120, 92 }, { 255, 74, 146 } }, across = true, edge = { 112, 16, 48 } },
			{ colors = { { 255, 196, 40 }, { 255, 214, 80 }, { 255, 252, 214 }, { 255, 214, 80 } }, loop = 4, span = 0.7, edge = { 116, 62, 0 }, glow = 0.55 },
			{ colors = { { 96, 240, 190 }, { 86, 186, 255 }, { 186, 128, 255 }, { 86, 186, 255 } }, loop = 6, span = 0.6, edge = { 26, 30, 96 }, glow = 0.75, stars = 3 },
			{ colors = { { 255, 226, 84 }, { 255, 140, 44 }, { 255, 70, 92 }, { 255, 98, 190 } }, loop = 4, span = 0.7, edge = { 92, 8, 30 }, glow = 0.85, stars = 5, crown = true, plate = true },
			{ colors = { { 255, 92, 104 }, { 255, 188, 60 }, { 140, 240, 100 }, { 80, 214, 255 }, { 176, 126, 255 }, { 255, 110, 210 } }, loop = 3, span = 0.8, edge = { 36, 14, 74 }, glow = 1, stars = 8, crown = true, plate = true },
		},
	},
	{ key = "sprout", icon = "🌱", counter = "sales", target = 10, style = { colors = { { 222, 250, 150 }, { 108, 204, 74 } }, edge = { 22, 72, 24 } } },
	{ key = "greenThumb", icon = "🌾", counter = "field", target = 5000, style = { colors = { { 255, 242, 158 }, { 240, 188, 56 } }, edge = { 98, 62, 6 } } },
	{ key = "baker", icon = "🍞", counter = "bakery", target = 1000, style = { colors = { { 255, 226, 176 }, { 236, 152, 72 } }, edge = { 98, 46, 10 } } },
	{ key = "pilot", icon = "dirigeable", vehicle = "airship", style = { colors = { { 206, 238, 255 }, { 88, 172, 246 } }, edge = { 14, 52, 104 } } },
	{ key = "legend", icon = "⭐", rarity = 3, style = { colors = { { 255, 255, 255 }, { 214, 198, 255 } }, edge = { 70, 44, 120 } } },
	{ key = "loyal", icon = "🔥", streak = 7, style = { colors = { { 255, 214, 96 }, { 255, 108, 56 } }, edge = { 110, 28, 8 } } },
	{ key = "tycoon", icon = "💰", counter = "earned", target = 25000, style = { colors = { { 178, 255, 220 }, { 48, 200, 156 } }, edge = { 6, 74, 62 } } },
	{ key = "master", icon = "👑", counter = "upgrades", target = 365, style = { colors = { { 236, 208, 255 }, { 166, 104, 248 } }, edge = { 58, 20, 110 } } },
} :: { any }

-- Classements du village : début du nom de leurs DataStores, joueurs affichés, secondes avant le premier affichage,
-- puis entre deux mises à jour. reach : distance où leurs titres apparaissent, en studs (de plus loin, ils se chevauchent) ; podium :
-- classement dont les trois premiers montent sur le podium, et leur pose
Config.Rankings = { store = "FermeTop_", size = 8, first = 12, refresh = 120, reach = 55, podium = { stat = "money", pose = 507766388 } }
-- Un écran du village n'écrit plus ses textes quand ils font moins de computer pixels de haut (phone : au doigt) : de loin, on
-- n'en voit que les lignes
Config.Readable = { computer = 5, phone = 3.5 }
-- De loin, chaque objet détaillé laisse la place à une version allégée (voir Formes.leger et client/Lointain), à qui il manque
-- les détails de moins de grain studs. L'échange se fait quand ces détails ne font plus que pixels points à l'écran ; margin :
-- le retour attend un peu plus loin, pour ne pas hésiter. side : côté des carrés du monde qui changent d'un coup, en studs.
-- cells : ceux qu'on regarde à chaque image, puis les objets mobiles ; swaps : pièces changées à chaque image. Un objet n'a de
-- version allégée que s'il y gagne au moins least triangles, worth en comptant tous ses exemplaires, et n'en garde que la part
-- share : chacune se fabrique, s'envoie et se charge. rest : secondes entre deux versions que fabrique le serveur.
-- rhythm : sous slow images par seconde pendant window secondes, les distances raccourcissent de step, jusqu'à la part nearest ;
-- elles se rallongent après patience mesures au-dessus de smooth, plus longtemps à chaque nouvelle rechute.
Config.Far = {
	grain = 0.9,
	pixels = { computer = 3.5, phone = 1.9 },
	margin = 1.08,
	side = 24,
	cells = { still = 300, moving = 30 },
	swaps = { computer = 80, phone = 30 },
	least = 75,
	worth = 750,
	share = 0.65,
	rest = 0.1,
	rhythm = { window = 3, slow = 42, smooth = 54, step = 0.15, nearest = 0.4, patience = 5 },
}

-- Formes enregistrées sur Roblox (voir server/Registre) : secondes laissées à Roblox pour en rendre une, et refus au bout
-- desquels le serveur les refabrique toutes. entry : secondes, au plus, que l'écran de chargement attend celles qu'on voit en
-- arrivant ; far : celles qu'un appareil laisse à une version de loin
Config.Registered = { patience = 10, refusals = 10, entry = 15, far = 60 }

-- Formes fabriquées (voir shared/Formes) : secondes laissées au moteur pour en rendre une ; rest : secondes entre deux, quand des
-- joueurs jouent ; parcel : celles qu'on donne alors aux appareils dans une même image. Une copie reste à depth studs sous le
-- village, par rangs de row, tous les step studs ; load : celles que porte un mannequin, dans Studio. close : secondes, au plus,
-- laissées au moteur pour finir quand la partie se ferme
Config.Shapes = { patience = 60, rest = 0.06, parcel = 4, depth = 440, row = 36, step = 6, load = 40, close = 5 }

-- Statistiques du jeu publié (voir server/Services/StatsService et Comptes). every : secondes entre deux envois des
-- mouvements d'argent ; skus : ce qui rapporte ou coûte sans être un bouton, une amélioration ou un véhicule. Ces noms
-- servent de repères aux graphiques : les changer coupe leur histoire.
Config.Analytics = {
	currency = "Cash",
	every = 60,
	skus = { "Sale", "CourierSale", "StallSale", "Seeds", "CourierSeeds", "Water", "Mission", "Quest", "Gift", "Streak", "Code", "Chapter" },
}

-- Rappels Roblox aux joueurs absents (voir server/Services/ReminderService). templates : numéro de chaque message, créé
-- dans Creator Hub (vide : rien n'est envoyé ni proposé) ; secret : nom de la clé Open Cloud rangée dans les secrets du
-- jeu ; delay : secondes après le départ ; streakMin : jours de série à partir desquels on parle d'elle
Config.Reminders = {
	templates = { streak = "", away = "" } :: { [string]: string },
	secret = "FermeRappels",
	queue = "FermeRappels_v1",
	delay = 22 * 3600,
	streakMin = 2,
	batch = 20,
	poll = 60,
}

return Config
