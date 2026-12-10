-- TOUS les réglages du jeu. Aucun nombre réglable ne vit ailleurs.
-- Ce module n'utilise aucune API Roblox : les tests et la simulation le chargent hors Studio.
-- Les couleurs sont donc des listes { rouge, vert, bleu }.
local Config = {}

Config.DataStoreName = "FermeFactory_v1"
Config.MaxPlayers = 4 -- à régler aussi dans les paramètres du jeu : un joueur par ferme

-- Mode test, dans Studio seulement. Dès qu'une valeur est active, rien n'est sauvegardé.
Config.Studio = {
	money = 0, -- argent minimum à l'arrivée
	xp = 0, -- XP minimum de chaque bâtiment
	owned = {}, -- achats déjà faits, par exemple { "coop", "farmer" }
}

-- Nombre d'actions du client acceptées par seconde et par joueur
Config.ActionLimit = 30

----------------------------------------------------------------------------------------------------
-- Raretés

-- L'ordre donne l'indice : 1 commun, 2 rare, 3 légendaire. price : multiplicateur du prix de vente.
Config.Rarities = {
	{ key = "common", color = { 140, 170, 115 }, price = 1 },
	{ key = "rare", color = { 60, 145, 245 }, price = 3 },
	{ key = "legendary", color = { 255, 185, 30 }, price = 10 },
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
Config.SeedBags = { 1, 5, 25 }
Config.StartSeeds = 64 -- sac offert à l'arrivée

----------------------------------------------------------------------------------------------------
-- Bâtiments

Config.BuildingOrder = { "tank", "field", "coop", "mill", "bakery", "barn" }
Config.StartOwned = { "tank", "field" }

-- Recettes des bâtiments qui transforment. water : unités d'eau ; seconds : durée d'une fournée.
Config.Recipes = {
	coop = { inputs = { wheat = 2 }, water = 1, output = "egg", seconds = 20 },
	mill = { inputs = { wheat = 3 }, water = 0, output = "flour", seconds = 10 },
	bakery = { inputs = { flour = 2, egg = 1 }, water = 1, output = "brioche", seconds = 30 },
}
Config.BuildingWater = 100 -- réserve d'eau d'un bâtiment qui en consomme

Config.Field = {
	size = 8, -- cases par côté d'une parcelle
	growSeconds = 30, -- pousse d'un plant arrosé
	drySlowdown = 2, -- sans eau, la pousse dure 2 fois plus
	reach = 26, -- distance maximale pour agir sur une case, en studs
	waterPrice = 0.004, -- $ par unité d'eau tirée au réservoir sans forage
}
-- Outils selon le rang « tools » : côté de la zone de la houe, côté de la zone du seau, contenance du seau
Config.Tools = {
	{ hoe = 1, pour = 1, can = 16 },
	{ hoe = 2, pour = 2, can = 40 },
	{ hoe = 3, pour = 3, can = 90 },
}

-- XP nécessaire pour atteindre le niveau n : base × (n − 1) ^ power. 1 objet produit = 1 XP.
Config.Levels = {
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

local OUTPUT = { 70, 140, 245 }
local INPUT = { 90, 200, 110 }
local SPEED = { 240, 90, 80 }
local PACK = { 170, 95, 235 }
local SPECIAL = { 250, 160, 40 }
local WORKER = { 235, 90, 170 }

Config.Trees = {
	tank = {
		{ key = "capacity", color = OUTPUT, values = { 100, 250, 600, 1500, 4000 }, costs = { 3, 15, 60, 220 }, levels = { 1, 3, 5, 7 } },
		-- Forage : eau gratuite, en unités par seconde
		{ key = "drill", color = SPECIAL, values = { 0, 1, 2, 4, 8 }, costs = { 15, 40, 120, 350 }, levels = { 2, 4, 6, 8 } },
		-- Tuyaux : 1 arrose le champ, 2 abreuve aussi les bâtiments
		{ key = "pipes", color = INPUT, values = { 0, 1, 2 }, costs = { 18, 90 }, levels = { 3, 6 } },
	},
	field = {
		{ key = "plots", color = SPECIAL, values = { 1, 2, 3, 4, 5, 6 }, costs = { 10, 30, 75, 180, 400 }, levels = { 3, 6, 8, 10, 12 } },
		{ key = "tools", color = SPEED, values = { 1, 2, 3 }, costs = { 3, 30 }, levels = { 2, 6 } },
		{ key = "output", color = OUTPUT, values = { 150, 300, 600, 1200, 2500, 5000 }, costs = { 2, 9, 30, 90, 260 }, levels = { 2, 4, 6, 8, 10 } },
		-- Réserve de graines : nombre de graines que la ferme peut garder
		{ key = "input", color = INPUT, values = { 128, 256, 512, 1000, 2500 }, costs = { 3, 12, 45, 150 }, levels = { 3, 5, 7, 9 } },
		-- Vitesse de pousse
		{ key = "speed", color = { 250, 215, 60 }, values = { 1, 1.15, 1.3, 1.5, 1.75, 2 }, costs = { 5, 15, 45, 140, 420 }, levels = { 3, 5, 7, 9, 11 } },
		{ key = "compactor", color = PACK, values = { 100, 250, 500, 1000 }, costs = { 6, 40, 200 }, levels = { 4, 7, 10 } },
		{ key = "worker", color = WORKER, employee = "farmer", values = { 1, 1.35, 1.75, 2.3, 3 }, costs = { 25, 80, 220, 600 }, levels = { 6, 8, 10, 12 } },
	},
	coop = {
		{ key = "input", color = INPUT, values = { 100, 200, 400, 800, 1600 }, costs = { 6, 20, 60, 180 }, levels = { 2, 4, 6, 8 } },
		{ key = "output", color = OUTPUT, values = { 40, 100, 200, 400, 800 }, costs = { 6, 20, 60, 180 }, levels = { 2, 4, 6, 8 } },
		-- Vitesse : divise la durée d'une fournée
		{ key = "speed", color = SPEED, values = { 1, 1.4, 2, 2.8, 4, 5.5 }, costs = { 10, 28, 80, 220, 600 }, levels = { 2, 3, 5, 7, 9 } },
		{ key = "compactor", color = PACK, values = { 100, 250, 500, 1000 }, costs = { 12, 60, 240 }, levels = { 3, 6, 9 } },
		-- Broyeur : œufs en plus par fournée (0,25 = un œuf de plus toutes les 4 fournées)
		{ key = "grinder", color = SPECIAL, values = { 0, 0.25, 0.6, 1 }, costs = { 25, 100, 350 }, levels = { 3, 5, 8 } },
		{ key = "worker", color = WORKER, employee = "keeper", values = { 1, 1.4, 2, 2.8 }, costs = { 40, 130, 380 }, levels = { 5, 7, 9 } },
	},
	mill = {
		{ key = "input", color = INPUT, values = { 150, 300, 600, 1200, 2500 }, costs = { 20, 50, 130, 330 }, levels = { 2, 4, 6, 8 } },
		{ key = "output", color = OUTPUT, values = { 60, 150, 300, 600, 1200 }, costs = { 20, 50, 130, 330 }, levels = { 2, 4, 6, 8 } },
		{ key = "speed", color = SPEED, values = { 1, 1.4, 2, 2.8, 4, 5.5 }, costs = { 30, 75, 180, 400, 800 }, levels = { 2, 3, 5, 7, 9 } },
		{ key = "compactor", color = PACK, values = { 100, 250, 500, 1000 }, costs = { 40, 150, 450 }, levels = { 3, 6, 9 } },
		{ key = "worker", color = WORKER, employee = "artisan", values = { 1, 1.4, 2, 2.8 }, costs = { 75, 200, 500 }, levels = { 5, 7, 9 } },
	},
	bakery = {
		{ key = "input", color = INPUT, values = { 100, 200, 400, 800, 1600 }, costs = { 42, 110, 240, 560 }, levels = { 2, 4, 6, 8 } },
		{ key = "output", color = OUTPUT, values = { 30, 80, 160, 320, 640 }, costs = { 42, 110, 240, 560 }, levels = { 2, 4, 6, 8 } },
		{ key = "speed", color = SPEED, values = { 1, 1.35, 1.8, 2.4, 3.2, 4.2 }, costs = { 63, 140, 320, 670, 1400 }, levels = { 2, 3, 5, 7, 9 } },
		{ key = "compactor", color = PACK, values = { 100, 250, 500, 1000 }, costs = { 77, 280, 770 }, levels = { 3, 6, 9 } },
		-- Fours : fournées menées en même temps
		{ key = "ovens", color = SPECIAL, values = { 1, 2, 3, 4 }, costs = { 120, 420, 1230 }, levels = { 3, 6, 9 } },
		{ key = "worker", color = WORKER, employee = "baker", values = { 1, 1.4, 2, 2.8 }, costs = { 210, 530, 1230 }, levels = { 5, 7, 9 } },
	},
	barn = {
		-- Capacité en nombre de caisses
		{ key = "capacity", color = OUTPUT, values = { 12, 24, 40, 70, 120 }, costs = { 20, 70, 220, 700 }, levels = { 1, 3, 5, 7 } },
		{ key = "porters", color = WORKER, employee = "porter", values = { 1, 2, 3 }, costs = { 90, 450 }, levels = { 3, 6 } },
		{ key = "speed", color = SPEED, employee = "porter", values = { 1, 1.3, 1.7, 2.2 }, costs = { 50, 160, 500 }, levels = { 2, 4, 6 } },
		-- Charrette : caisses portées à chaque voyage
		{ key = "cart", color = SPECIAL, employee = "porter", values = { 1, 2, 4 }, costs = { 70, 400 }, levels = { 2, 5 } },
	},
}

----------------------------------------------------------------------------------------------------
-- Boutons d'achat au sol
-- requires : owned (achats déjà faits), level (niveaux de bâtiments), sales (ventes réalisées).
-- owned et sales font apparaître le bouton ; level le laisse visible mais verrouillé.

Config.Buttons = {
	{ key = "coop", category = "building", price = 5, requires = { sales = 1 } },
	{ key = "bike", category = "vehicle", price = 4, requires = { sales = 2 } },
	{ key = "farmer", category = "employee", price = 14, requires = { sales = 2, level = { field = 5 } } },
	{ key = "barn", category = "building", price = 20, requires = { owned = { "coop" } } },
	{ key = "keeper", category = "employee", price = 30, requires = { owned = { "coop" }, level = { coop = 4 } } },
	{ key = "porter", category = "employee", price = 40, requires = { owned = { "barn", "farmer" } } },
	{ key = "car", category = "vehicle", price = 60, requires = { owned = { "bike", "barn" } } },
	{ key = "mill", category = "building", price = 90, requires = { owned = { "barn", "farmer" }, level = { field = 8 } } },
	{ key = "beltMill", category = "conveyor", price = 60, requires = { owned = { "mill" } } },
	{ key = "artisan", category = "employee", price = 90, requires = { owned = { "mill" }, level = { mill = 4 } } },
	{ key = "courier", category = "employee", price = 100, requires = { owned = { "car", "porter" } } },
	{ key = "bakery", category = "building", price = 180, requires = { owned = { "mill", "keeper" }, level = { coop = 5, mill = 5 } } },
	{ key = "beltFlour", category = "conveyor", price = 70, requires = { owned = { "bakery" } } },
	{ key = "beltEgg", category = "conveyor", price = 70, requires = { owned = { "bakery" } } },
	{ key = "truck", category = "vehicle", price = 350, requires = { owned = { "car", "bakery" } } },
	{ key = "baker", category = "employee", price = 300, requires = { owned = { "bakery" }, level = { bakery = 5 } } },
}

----------------------------------------------------------------------------------------------------
-- Employés, transport et véhicules

Config.Workers = {
	farmer = { actionSeconds = 0.35 }, -- durée d’un geste (il profite des outils améliorés)
	carry = { tripSeconds = 14 }, -- aller-retour d'un employé qui va chercher une caisse
	porter = { tripSeconds = 14 },
	courier = { tripSeconds = 40 },
}

-- Convoyeurs : de quel bâtiment à quel bâtiment, et débit en objets par seconde
Config.Belts = {
	beltMill = { from = "field", to = "mill", item = "wheat", perSecond = 2 },
	beltFlour = { from = "mill", to = "bakery", item = "flour", perSecond = 1 },
	beltEgg = { from = "coop", to = "bakery", item = "egg", perSecond = 1 },
}

Config.HandSlots = 1 -- caisses portées dans les bras
Config.WalkSpeed = 16
Config.VehicleOrder = { "bike", "car", "truck" }
Config.Vehicles = {
	bike = { slots = 2, speed = 26 },
	car = { slots = 6, speed = 36 },
	truck = { slots = 20, speed = 32 },
}

----------------------------------------------------------------------------------------------------
-- Carte (en studs). Les positions d'une ferme sont données depuis son centre, { x, z } :
-- z négatif vers le village, z positif vers le fond.

Config.Map = {
	farmDistance = 150, -- du centre du village au centre d'une ferme
	farmSize = 144,
	limit = 330, -- bord du monde
	trees = 260,
	merchant = { 16, 12 }, -- position du marchand, depuis le centre du village
	board = { -18, -12 }, -- tableau des prix
}

-- Éclairage réaliste de fin d'après-midi : ombres longues, reflets, halo du soleil
Config.Light = {
	clockTime = 15.9, -- heure du jour affichée
	latitude = 28, -- inclinaison de la course du soleil
	brightness = 3,
	exposure = 0.05,
	ambient = { 60, 60, 72 },
	outdoorAmbient = { 105, 115, 135 }, -- ombres légèrement bleutées
	shadowSoftness = 0.12,
	diffuse = 1, -- part de la couleur du ciel dans les ombres (0 à 1)
	specular = 0.4, -- force des reflets (0 à 1) : au-delà, l'herbe paraît grise à contre-jour
	atmosphere = { density = 0.28, offset = 0.15, haze = 1.2, glare = 0.25, color = { 200, 218, 242 }, decay = { 255, 200, 145 } },
	bloom = { intensity = 0.4, size = 24, threshold = 1.6 },
	sunRays = { intensity = 0.06, spread = 0.7 },
	colors = { saturation = 0.18, contrast = 0.1, tint = { 255, 246, 232 } },
	clouds = { cover = 0.55, density = 0.3 },
}

Config.Farm = {
	spawn = { 0, -50 },
	tile = 4, -- côté d'une case du champ
	-- Centre de chaque parcelle, dans l'ordre d'achat
	parcels = { { 0, 18 }, { -36, 18 }, { 36, 18 }, { 0, 54 }, { -36, 54 }, { 36, 54 } },
	-- at : centre ; turn : orientation en degrés (la façade regarde l'allée centrale) ;
	-- input, output : zones de chargement et de déchargement ; panel : panneau d'améliorations
	buildings = {
		tank = { at = { -22, -16 }, turn = 0, fill = { -22, -26 }, panel = { -33, -6 } },
		field = { at = { 0, 36 }, turn = 0, output = { 22, -6 }, panel = { 9, -6 } },
		coop = { at = { -56, -20 }, turn = -90, input = { -40, -29 }, output = { -40, -12 }, panel = { -40, -20.5 } },
		barn = { at = { 56, -20 }, turn = 90, input = { 40, -29 }, output = { 40, -12 }, panel = { 40, -20.5 } },
		mill = { at = { 56, -52 }, turn = 90, input = { 40, -61 }, output = { 40, -44 }, panel = { 40, -52.5 } },
		bakery = { at = { -56, -52 }, turn = -90, input = { -40, -61 }, output = { -40, -44 }, panel = { -40, -52.5 } },
	},
	-- Emplacement de chaque bouton d'achat
	buttons = {
		coop = { -50, -20 },
		barn = { 50, -20 },
		mill = { 50, -52 },
		bakery = { -50, -52 },
		farmer = { -9, -6 },
		keeper = { -30, -20 },
		porter = { 30, -20 },
		artisan = { 30, -52 },
		courier = { 30, -36 },
		baker = { -30, -52 },
		beltMill = { 22, -44 },
		beltFlour = { -22, -60 },
		beltEgg = { -30, -36 },
		bike = { 12, -62 },
		car = { 20, -62 },
		truck = { 28, -62 },
	},
	parking = { -12, -62 },
}

----------------------------------------------------------------------------------------------------
-- Bonus et production hors ligne

Config.Friends = { bonus = 0.10, max = 3 } -- ventes et XP en plus par ami présent
Config.Offline = { minSeconds = 120, maxSeconds = 8 * 3600 }

return Config
