-- Tous les réglages du jeu. Pour équilibrer l'économie, c'est ici qu'il faut toucher.
local Config = {}

Config.DataStoreName = "UsineAMeteores_v1"

-- Mode test : UNIQUEMENT dans Roblox Studio (jamais dans le vrai jeu), donne de l'argent de départ
-- et des rebirths pour tester vite les œufs, les mondes et la boutique. Mets 0 pour désactiver.
-- infiniteCash : argent illimité (remis au maximum après chaque achat). Mets false pour désactiver.
-- stormInterval : secondes entre deux tempêtes en test (0 = réglage normal).
-- offlineSeconds : simule une absence de cette durée à l'arrivée, pour tester les gains hors ligne (0 = désactivé).
-- randomRestricted : simule un joueur privé de tirages aléatoires payants (voir Config.RandomItems).
-- notifications : true = programme et envoie vraiment les rappels depuis Studio (sinon rien n'est programmé).
-- grantedPasses : clés de Config.GamePasses considérées comme possédées en Studio, par exemple { "FastWalk" }.
Config.Studio = {
	grantedPasses = {},
	infiniteCash = false,
	minCash = 0,
	minRebirths = 0,
	stormInterval = 0,
	giantFirst = 0,
	offlineSeconds = 0,
	randomRestricted = false,
	notifications = false,
}

-- Statistiques du Creator Dashboard. flushSeconds : les revenus fréquents sont cumulés puis envoyés groupés.
Config.Analytics = { currency = "Cash", flushSeconds = 60 }

-- Bonus de gains par ami présent sur le même serveur
Config.Friends = { bonusPerFriend = 0.10, maxFriends = 3 }

-- Invitation : récompense unique pour le nouveau joueur invité, et pour son parrain (s'il est sur le serveur),
-- au maximum maxPerDay fois par jour. joinDataTries : secondes d'attente du nom du parrain.
Config.Invite = {
	newPlayer = { incomeMinutes = 5, minimum = 500, boostSeconds = 300 },
	inviter = { incomeMinutes = 10, minimum = 2000, boostSeconds = 300 },
	maxPerDay = 5,
	joinDataTries = 5,
}

-- Remplace les 0 par les ID créés dans le Creator Dashboard (Monétisation).
-- Un ID à 0 affiche « Bientôt » dans la boutique.
Config.GamePasses = {
	DoubleCash = { id = 2105008353, name = "Argent x2", description = "Double tout l'argent gagné, pour toujours." },
	AutoCollect = { id = 2104552358, name = "Ramassage auto", description = "Les météores sont ramassés dès qu'ils touchent le sol." },
	LuckyMeteors = { id = 2105134335, name = "Météores chanceux", description = "Trois fois plus de météores rares ou meilleurs." },
	FastWalk = { id = 0, name = "Vitesse x2", description = "Cours deux fois plus vite, pour toujours. Tu peux l'activer ou la couper quand tu veux." },
}
Config.GamePassOrder = { "DoubleCash", "AutoCollect", "LuckyMeteors", "FastWalk" }

Config.Products = {
	Boost = { id = 3737983761, name = "Boost x3 (5 min)", description = "Triple tes gains pendant 5 minutes. Se cumule." },
	CashPack = { id = 3737983766, name = "Pluie d'argent", description = "Reçois l'équivalent de 15 minutes de revenus." },
	MeteorShower = { id = 3737983787, name = "Pluie de météores", description = "Fait tomber 30 météores dont au moins 3 légendaires sur ton usine." },
}
Config.ProductOrder = { "Boost", "CashPack", "MeteorShower" }

Config.Boost = { multiplier = 3, duration = 300 }
-- Vitesse de marche : base = valeur de Roblox. Le boost temporaire (récompense du tutoriel) et le pass Vitesse
-- ne se cumulent pas : le plus fort des deux s'applique.
Config.Speed = { base = 16, boostMultiplier = 1.5, passMultiplier = 2 }
-- Bouton de retour à l'usine : secondes d'attente entre deux utilisations
Config.Home = { cooldown = 3 }
Config.CashPackMinutes = 15
Config.CashPackMinimum = 1000
-- Reçu arrivé à la connexion : attente maximale (secondes) que l'usine du joueur soit prête
Config.Receipt = { readySeconds = 30, pollSeconds = 0.2 }
-- Pluie de météores : nombre de météores, dont les premiers sont des légendaires garantis
-- interval : secondes entre deux météores de la pluie. incomeMinutes : la pluie vaut ensemble ce nombre de minutes
-- de revenu (Regles.shower), jamais moins que la valeur normale de ses météores. 25 minutes pour 79 R$ face aux 15 minutes
-- de la Pluie d'argent à 49 R$ : même rapport prix / valeur.
Config.MeteorShower = { count = 30, legendaries = 3, interval = 0.12, incomeMinutes = 25 }
-- Actions envoyées par le client (achats, rebirth…) : au plus maxPerSecond par seconde et par joueur
Config.ActionLimit = { maxPerSecond = 15 }

-- Tirages aléatoires payants (règle Roblox). La pluie et les météores chanceux en sont, et les œufs aussi
-- dès que l'argent qui les paie peut venir d'achats en Robux. Pour les joueurs que PolicyService restreint,
-- les achats de blocked sont refusés et leurs effets coupés : leurs œufs ne coûtent alors que de l'argent gagné.
-- odds : achats avec un bouton « Chances » dans la boutique. retrySeconds : délai avant de redemander à Roblox.
Config.RandomItems = {
	blocked = { Boost = true, CashPack = true, MeteorShower = true, DoubleCash = true, LuckyMeteors = true },
	odds = { MeteorShower = true, LuckyMeteors = true },
	retrySeconds = 5,
}

Config.Upgrades = {
	SpawnRate = { name = "Fréquence", description = "Les météores tombent plus souvent.", baseCost = 40, growth = 1.7, max = 20, rebirthScale = 1 },
	MeteorValue = { name = "Valeur", description = "Chaque météore rapporte plus.", baseCost = 25, growth = 1.57, max = 100 },
	Refinery = { name = "Raffinerie", description = "Revenu passif chaque seconde.", baseCost = 150, growth = 1.6, max = 100 },
	Magnet = { name = "Aimant", description = "Ramasse les météores de plus loin.", baseCost = 1500, growth = 1.6, max = 20, rebirthScale = 1 },
}
Config.UpgradeOrder = { "MeteorValue", "SpawnRate", "Refinery", "Magnet" }

-- Portée de ramassage en studs : base au niveau 0, puis perLevel par niveau d’aimant (26 au maximum, 20 niveaux)
-- showSeconds : durée d'affichage du disque de portée autour du joueur après une amélioration
Config.Magnet = { base = 8, perLevel = 0.9, showSeconds = 4 }

-- Prix du rebirth = baseCost × (multiplicateur de rebirth et de monde) ^ multiplierPower × growth ^ rebirths.
-- Le prix suit ainsi les gains : le temps entre deux rebirths monte doucement au lieu d'exploser.
-- Objectif : premier rebirth vers 17 minutes pour le joueur parfait, familiers compris (outils/simulation.sh).
Config.Rebirth = { baseCost = 15000000, growth = 1.33, multiplierPower = 1.45, bonusPerRebirth = 0.75 }

Config.Meteor = {
	baseInterval = 2.5, -- secondes entre deux météores au niveau 0
	minInterval = 0.3,
	baseValue = 5,
	valueGrowth = 1.11, -- la valeur d'un météore est multipliée par ce facteur à chaque niveau de Valeur
	lifetime = 25, -- secondes avant qu'un météore au sol ne disparaisse
	maxOnPlot = 30,
	fallHeight = 140,
	fallTime = 1.1,
	announceCooldown = 60, -- secondes entre deux annonces d'un même joueur pour une même rareté
	autoCollectDelay = 0.4, -- secondes entre l'impact et le ramassage du pass Ramassage auto
}

-- Tempête de météores pour tout le serveur : toutes les interval secondes, pendant duration secondes,
-- les météores tombent rateFactor fois plus vite (jamais plus d'un toutes les minInterval secondes)
-- et les rares et légendaires sont luck fois plus fréquents. Annonce warning secondes avant.
Config.Storm = { interval = 900, duration = 45, warning = 30, rateFactor = 3, minInterval = 0.2, luck = 2, maxOnPlot = 40 }
-- Météore géant au centre de la carte : le premier après first secondes, puis interval secondes après la fin
-- du précédent. Annonce warning secondes avant. Il reste duration secondes. Points de vie = hitsPerPlayer coups
-- pour un joueur, multipliés par healthPerDoubling à chaque doublement du nombre de joueurs du serveur (1,75 : 2 joueurs
-- = 1,75 fois la vie ; 2 = proportionnel). Un coup par cooldown secondes à moins de range studs. S'il est détruit, chacun gagne
-- incomeMinutes minutes de son revenu (au moins minimum), en proportion de ses coups jusqu'à fullHits.
Config.Giant = {
	first = 180, interval = 600, warning = 15, duration = 60, fallTime = 2,
	hitsPerPlayer = 40, healthPerDoubling = 1.75, cooldown = 0.25, range = 55, size = 14, height = 28,
	fullHits = 20, incomeMinutes = 8, minimum = 1000, color = Color3.fromRGB(255, 90, 200),
}


-- Météores spéciaux, sur l'usine de chaque joueur : toutes les minSeconds à maxSeconds, l'un des trois tombe.
-- Le joueur doit réagir au lieu de marcher au hasard. Valeur = météore moyen × valueFactor.
-- Filant : traverse l'usine en seconds (temps passé au-dessus de l'usine), à attraper avec l'aimant. Il part et finit
-- à margin studs hors de l'usine, pour qu'on le voie arriver. Instable : disparaît après seconds.
-- Cristal : se casse en hits coups (un par cooldown secondes, à moins de range studs), sinon disparaît après seconds.
-- size : taille de son modèle 3D en studs (plus grande dimension). model : mesh, texture, yaw comme Config.Rarities.
-- Sans mesh, le client dessine une forme simple. color : lueur et traînée.
-- rarity : rareté dont il prend la couleur et l'onde de choc (il ne compte pas dans l'index des météores).
Config.Special = {
	minSeconds = 10, maxSeconds = 30,
	order = { "Filant", "Cristal", "Instable" },
	types = {
		Filant = { weight = 4, valueFactor = 10, seconds = 6, margin = 30, size = 6, height = 4, color = Color3.fromRGB(80, 220, 255), rarity = "Rare",
			model = { mesh = "rbxassetid://89946300199317", texture = "rbxassetid://73007498077668", yaw = 90 } },
		Cristal = { weight = 3, valueFactor = 20, seconds = 25, hits = 5, cooldown = 0.25, range = 45, size = 6, color = Color3.fromRGB(255, 110, 230), rarity = "Épique",
			model = { mesh = "rbxassetid://130679346496282", texture = "rbxassetid://73051675370726", yaw = 0 } },
		Instable = { weight = 4, valueFactor = 10, seconds = 3, size = 4.5, nearPlayer = 20, color = Color3.fromRGB(255, 70, 40), rarity = "Légendaire",
			model = { mesh = "rbxassetid://129546685908979", texture = "rbxassetid://100547551363354", yaw = 0 } },
	},
}

-- Combo : chaque météore ramassé moins de window secondes après le précédent ajoute step au multiplicateur
-- des météores, sans dépasser max.
Config.Combo = { window = 4, step = 0.05, max = 2 }

-- Raretés, de la plus commune à la plus rare : chance de base (sur 1), multiplicateur de valeur, apparence.
-- text : clé de traduction (rarity_<text>). ring : taille de l'onde de choc à l'impact.
-- rebirths : minimum pour qu'elle tombe sur l'usine. announce : message envoyé à tout le serveur.
-- La chance de la première rareté n'est pas lue : elle prend tout ce que les autres laissent.
Config.Rarities = {
	{ key = "Commun", text = "Common", chance = 0.853, multiplier = 1, color = Color3.fromRGB(255, 120, 40), size = 3, ring = 10, rebirths = 0,
		model = { mesh = "rbxassetid://103114980419801", texture = "rbxassetid://89480451619844", yaw = 0 } },
	{ key = "Rare", text = "Rare", chance = 0.10, multiplier = 6, color = Color3.fromRGB(60, 200, 255), size = 4, ring = 18, rebirths = 0,
		model = { mesh = "rbxassetid://134844456472736", texture = "rbxassetid://130215149802841", yaw = 0 } },
	{ key = "Épique", text = "Epic", chance = 0.025, multiplier = 15, color = Color3.fromRGB(175, 90, 255), size = 4.8, ring = 22, rebirths = 0,
		model = { mesh = "rbxassetid://85250477228793", texture = "rbxassetid://76768659019117", yaw = 0 } },
	{ key = "Légendaire", text = "Legendary", chance = 0.02, multiplier = 40, color = Color3.fromRGB(255, 220, 50), size = 5.5, ring = 30, rebirths = 0,
		announce = "msg_legendary",
		model = { mesh = "rbxassetid://91531679437384", texture = "rbxassetid://110357980460665", yaw = 0 } },
	{ key = "Mythique", text = "Mythic", chance = 0.002, multiplier = 150, color = Color3.fromRGB(255, 50, 85), size = 6.5, ring = 40, rebirths = 8,
		announce = "msg_mythic",
		model = { mesh = "rbxassetid://74569686962150", texture = "rbxassetid://140504891973705", yaw = 0 } },
}
Config.RarityOrder = {}
for i, rarity in Config.Rarities do
	Config.RarityOrder[i] = rarity.key
end

function Config.rarity(key: string)
	return Config.Rarities[table.find(Config.RarityOrder, key) :: number]
end

-- Gains hors ligne : au retour après au moins minMinutes d'absence, incomeMinutesPerHour minutes de revenu
-- par heure d'absence, pour maxHours heures au maximum
-- refreshSeconds : fréquence à laquelle l'heure de dernière visite est mise à jour pendant la partie.
Config.Offline = { minMinutes = 10, maxHours = 8, incomeMinutesPerHour = 1.25, refreshSeconds = 10 }

Config.LuckyMultiplier = 3
-- Plus grande dimension d'un météore en 3D = size × MeteorModelScale
Config.MeteorModelScale = 1.2

Config.Plot = { count = 6, size = 72, ringRadius = 110 }

-- Relief : cratère d'impact autour des usines (voir Relief.luau). cell : précision en studs.
Config.Relief = {
	inner = 182,
	rim = 262,
	outer = 345,
	height = 85,
	roughness = 14,
	step = 9,
	spurInner = 126,
	spurWidth = 14,
	spurHeight = 24,
	seed = 7,
	cell = 10,
	-- Couches de roche, de bas en haut (top : hauteur où la couche s'arrête)
	layers = {
		{ top = 28, color = Color3.fromRGB(52, 40, 68) },
		{ top = 56, color = Color3.fromRGB(88, 62, 104) },
		{ top = 200, color = Color3.fromRGB(140, 104, 140) },
	},
}

-- Allées vers les usines, impact central et cristaux. Distances en studs depuis le centre.
Config.Decor = {
	-- Météore planté au centre. altitude : hauteur de son milieu (plus bas = plus enfoncé)
	impact = {
		meteorSize = 20,
		altitude = 5,
		tilt = 22,
		lavaRadius = 13,
		scorchRadius = 21,
		rimRadius = 16,
		rimRocks = 16,
		fissureStep = 3,
		lightRange = 55,
		scorch = Color3.fromRGB(45, 30, 38),
		lava = Color3.fromRGB(200, 80, 30),
		smoke = Color3.fromRGB(120, 90, 110),
	},
	-- Point d'apparition : distance au centre, sur la première allée
	spawnDistance = 32,
	stone = Color3.fromRGB(70, 60, 96),
	glow = Color3.fromRGB(255, 160, 60),
	-- Allée vers chaque usine : en terre au départ, goudronnée dès pavedAtRebirths rebirths (nombre de rebirths du propriétaire).
	-- À remplacer par les employés et véhicules de stockage quand ils existeront.
	path = {
		from = 22,
		to = 74,
		width = 10,
		pavedAtRebirths = 1,
		dirt = Color3.fromRGB(112, 86, 62),
		asphalt = Color3.fromRGB(52, 52, 60),
	},
	lamps = { radius = 54, side = 8, height = 10, lightRange = 22, lightBrightness = 1.5 },
	-- Amas de cristaux : derrière chaque usine, et au pied des éperons. side : décalage latéral
	clusters = {
		behindPlot = { radius = 168, crystals = { { side = 0, height = 22 }, { side = -9, height = 11 }, { side = 8, height = 8 } } },
		atSpur = { radius = 123, crystals = { { side = 0, height = 10 }, { side = 5, height = 6 } } },
	},
	-- Planètes dans le ciel
	planets = {
		{ x = 650, y = 330, z = -620, size = 230, color = Color3.fromRGB(255, 150, 110), ring = true },
		{ x = -720, y = 420, z = 380, size = 120, color = Color3.fromRGB(120, 200, 255), ring = false },
	},
	models = {
		CrystalRock = { mesh = "rbxassetid://84442926497020", texture = "rbxassetid://109650864394289", yaw = 0 },
		Lamp = { mesh = "rbxassetid://137488174126526", texture = "rbxassetid://99809752039434", yaw = 0 },
	},
}

-- Décor de monde autour de chaque usine (voir WorldDecor.luau). Distances en studs, couleurs dans Config.Worlds.
-- offset : écart entre la bordure et les éléments. jitter : écart aléatoire. margin : distance gardée avec la voisine.
-- maxEmitters et maxLights : limites par usine, pour les téléphones. Rester vers 40 parts au plus par monde.
-- rate : particules par seconde et par émetteur (0 pour désactiver).
Config.WorldDecor = {
	offset = 4.5,
	jitter = 1.2,
	margin = 3,
	pathHalfWidth = 9,
	maxEmitters = 6,
	maxLights = 3,
	light = { range = 18, brightness = 1.5 },
	Plains = { rocks = 14, rockSize = 3.5, shards = 10, shardHeight = 2.8 },
	Frost = { spikes = 16, height = 9, snowRate = 6, snowHeight = 15 },
	Magma = { rocks = 18, rockHeight = 5, pools = 6, poolSize = 6, emberRate = 4 },
	Void = { crystals = 16, crystalHeight = 4.5, floatHeight = 5, orbs = 6, orbSize = 2, particleRate = 4 },
	Nebula = { mushrooms = 6, flowers = 5, height = 8, petalSize = 3.2, mistRate = 1.5 },
	Solar = { pillars = 6, height = 11, flameRate = 12, sunHeight = 26, sunSize = 7 },
}

-- Ambiance : nuit violette, brume légère, halo sur les objets lumineux et poussière d'étoiles
Config.Ambiance = {
	clockTime = 20.5,
	brightness = 1.8,
	ambient = Color3.fromRGB(90, 80, 120),
	outdoorAmbient = Color3.fromRGB(115, 100, 150),
	stars = 5000,
	atmosphere = {
		density = 0.25,
		haze = 1.5,
		color = Color3.fromRGB(120, 95, 170),
		decay = Color3.fromRGB(60, 40, 100),
	},
	bloom = { intensity = 0.6, size = 24, threshold = 1.2 },
	colors = { saturation = 0.15, contrast = 0.08 },
	-- rate : particules par seconde (0 pour désactiver)
	dust = { rate = 30, width = 260, height = 30, color = Color3.fromRGB(190, 170, 255) },
	-- Éclats qui défilent sur le tapis roulant. spacing : longueur d'un motif en studs
	conveyor = { speed = 1.5, spacing = 3, width = 2.5, color = Color3.fromRGB(255, 190, 90) },
}

-- Modèles 3D de l'usine. height : hauteur en studs (raffinerie au niveau 0, elle grandit ensuite).
-- width : largeur d'une cheminée (sa hauteur varie). Les cristaux gardent des hauteurs variées.
Config.PlotModels = {
	Refinery = {
		height = 7,
		model = { mesh = "rbxassetid://116368205878700", texture = "rbxassetid://73677342433344", yaw = 0 },
	},
	Crystal = { model = { mesh = "rbxassetid://125436657567899", texture = "rbxassetid://74442490288530", yaw = 0 } },
	Radar = {
		height = 11,
		model = { mesh = "rbxassetid://96844142511129", texture = "rbxassetid://135077124728285", yaw = 0 },
	},
	Magnet = {
		height = 10,
		model = { mesh = "rbxassetid://86510851284525", texture = "rbxassetid://140207794658894", yaw = 0 },
	},
	Chimney = {
		width = 4,
		model = { mesh = "rbxassetid://119364687763501", texture = "rbxassetid://79514229828833", yaw = 0 },
	},
}


-- Objectifs du tutoriel, dans l’ordre. type : collect, upgrade, earned, hatch, rebirth
-- reward : argent donné ; speedSeconds (facultatif) : secondes de boost de vitesse de marche (Config.Speed)
Config.Quests = {
	{ text = "Marche sur les météores pour en ramasser 10", type = "collect", target = 10, reward = 60 },
	{ text = "Achète l'amélioration Valeur", type = "upgrade", key = "MeteorValue", target = 1, reward = 80 },
	{ text = "Achète l'amélioration Fréquence", type = "upgrade", key = "SpawnRate", target = 1, reward = 120 },
	{ text = "Construis ta Raffinerie", type = "upgrade", key = "Refinery", target = 1, reward = 250 },
	{ text = "Ramasse 150 météores", type = "collect", target = 150, reward = 800 },
	{ text = "Monte la Valeur au niveau 10", type = "upgrade", key = "MeteorValue", target = 10, reward = 2500 },
	{ text = "Gagne 25K $ au total", type = "earned", target = 25000, reward = 5000 },
	{ text = "Ouvre ton premier œuf", type = "hatch", target = 1, reward = 20000 },
	{ text = "Fais ton premier rebirth", type = "rebirth", target = 1, reward = 0, speedSeconds = 300 },
}

-- Cadeaux de temps de jeu (minutes depuis l'arrivée sur le serveur). Chaque cadeau donne soit de l'argent
-- (incomeMinutes, en minutes de revenu), soit des œufs gratuits (eggs, du meilleur œuf débloqué par les rebirths).
Config.Gifts = {
	{ minutes = 3, incomeMinutes = 2 },
	{ minutes = 8, incomeMinutes = 4 },
	{ minutes = 15, incomeMinutes = 6, boostSeconds = 120 },
	{ minutes = 25, eggs = 1 },
	{ minutes = 40, incomeMinutes = 15, boostSeconds = 300 },
	{ minutes = 60, eggs = 3, boostSeconds = 600 },
}
Config.GiftMinimum = 150

-- Récompense quotidienne : série de maxStreak jours, puis le calendrier recommence au jour 1.
-- Minutes de revenu par jour de série, plafonnées à rewardStreakCap jours (le jour 7 et plus donne le maximum).
-- Jour de grâce : manquer un seul jour ne coupe pas la série. Le joueur en a graceMax au départ, et en regagne un
-- (jusqu'à graceMax) tous les graceEvery jours de série.
-- milestones : bonus des jours clés, en plus de la récompense du jour (minutes de revenu, au moins minimum, et boost).
Config.Daily = {
	incomeMinutesPerDay = 3,
	rewardStreakCap = 7,
	maxStreak = 30,
	minimum = 300,
	graceMax = 1,
	graceEvery = 7,
	milestones = {
		[7] = { incomeMinutes = 10, minimum = 3000, boostSeconds = 600 },
		[14] = { incomeMinutes = 20, minimum = 6000, boostSeconds = 900 },
		[21] = { incomeMinutes = 30, minimum = 9000, boostSeconds = 1200 },
		[30] = { incomeMinutes = 60, minimum = 20000, boostSeconds = 1800 },
	},
}

-- Rappels envoyés à un joueur absent (notifications d'expérience Roblox), un seul par départ.
-- templates : ID des modèles créés dans le Creator Dashboard (Notifications), 0 = ce rappel est désactivé.
--   offline : « tes revenus hors ligne sont au maximum » (envoyé offlineHours après le départ)
--   streak : « la récompense du jour est prête » (envoyé streakOffsetHours après minuit UTC, série d'au moins streakMin jours)
--   expedition : « ton familier est rentré » (envoyé à la fin de la première expédition en cours)
-- secretName : nom du secret (clé Open Cloud, droit user.user-notification:write) dans le Creator Dashboard.
-- minEarned : argent gagné minimum avant le premier rappel. promptAfterSeconds : délai avant la demande d'autorisation
-- dans le jeu, une fois le tutoriel fini. pollSeconds : fréquence à laquelle chaque serveur envoie les rappels échus.
Config.Notifications = {
	templates = { offline = 0, streak = 0, expedition = 0 },
	secretName = "NOTIF_KEY",
	queueName = "NotifQueue_v1",
	minEarned = 5000,
	offlineHours = Config.Offline.maxHours,
	streakMin = 3,
	streakOffsetHours = 1,
	promptAfterSeconds = 180,
	pollSeconds = 60,
	batch = 50,
	maxDelayDays = 40,
}

-- Quêtes du jour : count quêtes tirées au sort dans pool, les mêmes pour tout le monde, nouvelles à minuit UTC.
-- Récompense : incomeMinutes minutes de revenu (au moins minimum). Les terminer toutes donne un boost.
-- type : collect, rare (météores rares ou légendaires), combo (enchaînement), upgrade (niveaux achetés),
-- hatch (œufs ouverts), play (minutes de jeu)
Config.DailyQuests = {
	count = 3,
	allDoneBoostSeconds = 300,
	pool = {
		{ type = "collect", target = 300, incomeMinutes = 4, minimum = 600 },
		{ type = "rare", target = 20, incomeMinutes = 4, minimum = 600 },
		{ type = "combo", target = 15, incomeMinutes = 3, minimum = 500 },
		{ type = "upgrade", target = 30, incomeMinutes = 3, minimum = 500 },
		{ type = "hatch", target = 1, incomeMinutes = 3, minimum = 500 },
		{ type = "play", target = 15, incomeMinutes = 5, minimum = 800 },
	},
}

-- Codes promo (en MAJUSCULES). cash = argent fixe, incomeMinutes = minutes de revenu, boostSeconds = boost x3
Config.Codes = {
	LANCEMENT = { incomeMinutes = 5, boostSeconds = 300 },
	LAUNCH = { incomeMinutes = 5, boostSeconds = 300 }, -- version anglaise, pour la page du jeu
	METEORE = { cash = 1000 },
}

-- Sons. Les rbxasset:// sont fournis avec Roblox ; tu peux les remplacer par des ID du Creator Store
-- (onglet Toolbox > Audio) au format "rbxassetid://123456".
-- Notifications en bas de l’écran : nombre maximum affiché à la fois et durée en secondes
-- Ouverture d’un œuf : secondes de tremblement, puis secondes d’affichage du familier (un clic passe)
Config.HatchAnimation = { shake = 1.2, show = 2.5 }

Config.Toasts = { max = 3, seconds = 3.5 }

-- Icônes de l'interface : id de l'image envoyée sur Roblox (0 = émoji). Dessin : outils/icones.js
Config.Icons = {
	shop = 82792160228664, pets = 93394550228449, gifts = 136574245336080, coin = 123524343189952,
	gem = 104690012053611, bolt = 137593798894559, factory = 111095205361462, magnet = 81747885530889,
	cashbag = 98150155333833, meteor = 119981095087603, coins = 134946382339227, clover = 102275227709175,
	eggBasic = 70563314093201, eggCosmic = 116486745244295, eggGalaxy = 105902950127923,
	eggNebula = 104825277163747, eggSolar = 116678676924434, eggSupernova = 100004436162764,
}

Config.Sounds = {
	collect = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.1 },
	impact = { id = "rbxasset://sounds/collide.wav", volume = 0.03 },
	buy = { id = "rbxasset://sounds/button.wav", volume = 0.6 },
	reward = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.8, pitch = 0.7 },
}

-- Réglages de volume du joueur (menu Réglages, onglet Audio) : « master » règle tout, les autres une famille de sons
-- de Config.Sounds (même nom). Chaque curseur va de 0 à 100 % du volume de Config.Sounds.
Config.AudioChannels = { "master", "collect", "impact", "buy", "reward", "music" }

-- Musique de fond : morceaux gratuits du Creator Store (DistrokidOfficial, libres pour tout créateur), joués en boucle
-- dans un ordre mélangé. volume : niveau à 100 % du curseur « Musique ». Remplace les identifiants à volonté.
Config.Music = {
	volume = 0.25,
	tracks = {
		139804134367647, -- Twilight's Soothing Cascade
		129834687421968, -- Aurora Whisper Song
		125272129788388, -- Lunar Tranquil Passage
		136065745141552, -- Luminous Star Echoes
		73141075616655, -- Celestial Quiet Journey
		90120503702372, -- Cradle of Stillness
		114324848766177, -- Peaceful Sky Cascade
		139733470310758, -- Harmony in Twilight
	},
}

-- Remise à zéro de la progression (menu Réglages) : le joueur confirme deux fois, puis le serveur redemande
-- une confirmation dans les confirmSeconds secondes. keep : données conservées (achats, réglages, temps de jeu, codes déjà utilisés
-- et invitations, pour qu'une remise à zéro ne permette pas de les toucher à nouveau).
Config.Reset = {
	confirmSeconds = 120,
	keep = { "purchases", "robuxSpent", "volumes", "passOff", "playSeconds", "codesUsed", "referredBy", "inviteDay", "inviteCount" },
}

-- Couleur de la bordure de l'usine selon le nombre de rebirths
Config.RebirthColors = {
	Color3.fromRGB(255, 120, 40),
	Color3.fromRGB(60, 200, 255),
	Color3.fromRGB(150, 70, 230),
	Color3.fromRGB(70, 220, 110),
	Color3.fromRGB(255, 60, 90),
	Color3.fromRGB(255, 220, 50),
}

Config.Leaderboard = { refreshSeconds = 120, size = 10 }
-- Temps de jeu cumulé (classement « Temps de jeu ») : secondes entre deux relevés
Config.Playtime = { tickSeconds = 10 }

-- Familiers : ils restent après un rebirth et donnent un bonus de gains (les meilleurs sont actifs)
Config.PetSlots = 3
-- model (facultatif) : mesh 3D du familier ; sans lui, une boule lumineuse. yaw : rotation en degrés
-- si le modèle ne regarde pas devant lui.
-- Longueur d'un modèle = size × PetModelScale
Config.PetModelScale = 1.5
-- Écart en studs entre deux familiers qui suivent le joueur
Config.PetSpacing = 4.5
Config.Pets = {
	Comet = {
		bonus = 0.10,
		color = Color3.fromRGB(255, 150, 60),
		size = 1.6,
		model = { mesh = "rbxassetid://119062193143847", texture = "rbxassetid://81663690323015", yaw = 0 },
	},
	Moonling = {
		bonus = 0.25,
		color = Color3.fromRGB(120, 200, 255),
		size = 1.8,
		model = { mesh = "rbxassetid://138517878802574", texture = "rbxassetid://95271380552183", yaw = 0 },
	},
	Nova = {
		bonus = 0.60,
		color = Color3.fromRGB(190, 110, 255),
		size = 2.0,
		model = { mesh = "rbxassetid://94039106497458", texture = "rbxassetid://117815823973142", yaw = 0 },
	},
	Phoenix = {
		bonus = 1.50,
		color = Color3.fromRGB(255, 80, 60),
		size = 2.4,
		model = { mesh = "rbxassetid://98357014593540", texture = "rbxassetid://138547622251974", yaw = 0 },
	},
	Quasar = {
		bonus = 2.00,
		color = Color3.fromRGB(80, 255, 210),
		size = 2.5,
		model = { mesh = "rbxassetid://109351158700626", texture = "rbxassetid://129908534349106", yaw = 0 },
	},
	BlackHole = {
		bonus = 3.50,
		color = Color3.fromRGB(110, 40, 200),
		size = 2.8,
		model = { mesh = "rbxassetid://94708604287165", texture = "rbxassetid://99514337539712", yaw = 0 },
	},
	StarJelly = {
		bonus = 3.00,
		color = Color3.fromRGB(255, 130, 220),
		size = 2.1,
		model = { mesh = "rbxassetid://121931214584036", texture = "rbxassetid://106498427521444", yaw = 0 },
	},
	Pulsar = {
		bonus = 5.00,
		color = Color3.fromRGB(90, 230, 255),
		size = 2.2,
		model = { mesh = "rbxassetid://115022669945918", texture = "rbxassetid://137943743556433", yaw = 0 },
	},
	CosmicWhale = {
		bonus = 8.00,
		color = Color3.fromRGB(110, 140, 255),
		size = 2.7,
		model = { mesh = "rbxassetid://123295062762239", texture = "rbxassetid://105071267681048", yaw = 0 },
	},
	SunSpark = {
		bonus = 7.00,
		color = Color3.fromRGB(255, 210, 70),
		size = 2.1,
		model = { mesh = "rbxassetid://89307990178642", texture = "rbxassetid://87388609605937", yaw = 0 },
	},
	Eclipse = {
		bonus = 11.00,
		color = Color3.fromRGB(255, 120, 40),
		size = 2.3,
		model = { mesh = "rbxassetid://134109228360388", texture = "rbxassetid://81375515401288", yaw = 0 },
	},
	SunDragon = {
		bonus = 18.00,
		color = Color3.fromRGB(255, 90, 30),
		size = 2.8,
		model = { mesh = "rbxassetid://121167519741594", texture = "rbxassetid://103920434319174", yaw = 0 },
	},
}
Config.PetOrder = {
	"Comet", "Moonling", "Nova", "Phoenix", "Quasar", "StarJelly",
	"BlackHole", "Pulsar", "SunSpark", "CosmicWhale", "Eclipse", "SunDragon",
}

-- Fusion : count familiers identiques donnent une version dorée, au bonus multiplié par bonusMultiplier.
-- Les versions dorées sont des familiers à part (clé « Golden » + clé d'origine), créés ci-dessous.
-- Garder bonusMultiplier au moins égal à count : une fusion ne fait alors jamais baisser le bonus d'équipe.
Config.Fusion = { count = 3, bonusMultiplier = 3, sizeMultiplier = 1.15, color = Color3.fromRGB(255, 205, 40) }
-- Tous les familiers possibles : chaque familier suivi de sa version dorée
Config.AllPetOrder = {}
for _, key in Config.PetOrder do
	local pet = Config.Pets[key]
	local golden = "Golden" .. key
	Config.Pets[golden] = {
		bonus = pet.bonus * Config.Fusion.bonusMultiplier,
		color = Config.Fusion.color,
		size = pet.size * Config.Fusion.sizeMultiplier,
		model = pet.model,
		golden = true,
		base = key,
	}
	table.insert(Config.AllPetOrder, key)
	table.insert(Config.AllPetOrder, golden)
end
-- Index des familiers : bonus de gains permanent par familier découvert, plus un bonus quand il est complet
Config.PetIndex = { bonusPerPet = 0.02, completeBonus = 0.10 }

-- Expéditions : un familier part pour une durée choisie (même hors ligne) et rapporte de l'argent à son retour.
-- Pendant l'expédition il quitte l'équipe, donc son bonus de gains est perdu.
-- slotRebirths : rebirths nécessaires pour chaque place (5 au maximum).
-- missions : minutes de voyage et récompense en minutes de revenu (avec minimum), dans l'ordre d'affichage.
-- La récompense est multipliée par 1 + bonus du familier × perBonus, au plus maxMultiplier.
-- egg (facultatif) : chance (0 à 1) de rapporter aussi un œuf gratuit, le meilleur que le joueur peut ouvrir.
Config.Expedition = {
	slotRebirths = { 0, 2, 5, 9, 14 },
	perBonus = 0.05,
	maxMultiplier = 2,
	missions = {
		{ key = "Scout", minutes = 15, incomeMinutes = 3, minimum = 600 },
		{ key = "Voyage", minutes = 120, incomeMinutes = 80, minimum = 15000 },
		{ key = "Odyssey", minutes = 480, incomeMinutes = 400, minimum = 80000, egg = 0.08 },
	},
}

function Config.expeditionMission(key: string)
	for _, mission in Config.Expedition.missions do
		if mission.key == key then
			return mission
		end
	end
	return nil
end
-- Poids de tirage : plus le nombre est grand, plus le familier est fréquent
Config.Eggs = {
	-- Le prix suit le coût du rebirth : Météore = 0,42 % et Cosmique = 42 % d'un rebirth (63K et 6,3M au départ)
	-- rebirths : minimum pour ouvrir l'œuf. announce : familier annoncé à tout le serveur.
	-- Chaîne : le familier le plus rare d'un œuf est le plus courant de l'œuf suivant.
	Basic = { costFactor = 0.0042, rebirths = 0, weights = { Comet = 70, Moonling = 26, Nova = 4 } },
	Cosmic = { costFactor = 0.42, rebirths = 0, announce = "Quasar", weights = { Nova = 55, Phoenix = 38, Quasar = 7 } },
	Galaxy = { costFactor = 2.1, rebirths = 8, announce = "BlackHole", weights = { Quasar = 55, StarJelly = 38, BlackHole = 7 } },
	Nebula = { costFactor = 4.2, rebirths = 16, announce = "SunSpark", weights = { BlackHole = 55, Pulsar = 38, SunSpark = 7 } },
	Solar = { costFactor = 6.7, rebirths = 20, announce = "Eclipse", weights = { SunSpark = 55, CosmicWhale = 38, Eclipse = 7 } },
	Supernova = { costFactor = 10, rebirths = 25, announce = "SunDragon", weights = { Eclipse = 80, SunDragon = 20 } },
}
Config.EggOrder = { "Basic", "Cosmic", "Galaxy", "Nebula", "Solar", "Supernova" }
-- Nombres d’œufs qu’on peut ouvrir d’un coup (le joueur doit pouvoir tous les payer)
Config.HatchCounts = { 1, 3 }

function Config.eggCost(key: string, rebirths: number): number
	return math.floor(Config.rebirthCost(rebirths) * Config.Eggs[key].costFactor)
end

-- Le meilleur œuf que le joueur peut ouvrir avec ses rebirths
function Config.bestEgg(rebirths: number): string
	local best = Config.EggOrder[1]
	for _, key in Config.EggOrder do
		if rebirths >= Config.Eggs[key].rebirths then
			best = key
		end
	end
	return best
end

-- Bonus de gains d'une équipe de familiers
function Config.teamBonus(team: { string }): number
	local total = 0
	for _, key in team do
		total += Config.Pets[key].bonus
	end
	return total
end

-- Les meilleurs familiers possédés, du plus fort au plus faible
function Config.equippedPets(pets: { [string]: number }): { string }
	local list = {}
	for key, count in pets do
		if Config.Pets[key] then
			for _ = 1, count do
				table.insert(list, key)
			end
		end
	end
	table.sort(list, function(a, b)
		return Config.Pets[a].bonus > Config.Pets[b].bonus
	end)
	while #list > Config.PetSlots do
		table.remove(list)
	end
	return list
end

-- Prix du niveau suivant : baseCost × growth ^ niveau. Avec rebirthScale (exposant, 0 par défaut), le prix suit
-- aussi celui du rebirth : × (prix du rebirth ÷ prix du premier rebirth) ^ rebirthScale. Sans cela, les gains
-- (rebirths, familiers) montent et une amélioration à prix fixe est maxée en quelques secondes après un rebirth.
function Config.upgradeCost(key: string, level: number, rebirths: number?): number
	local u = Config.Upgrades[key]
	local scale = 1
	if u.rebirthScale and rebirths and rebirths > 0 then
		scale = (Config.rebirthCost(rebirths) / Config.rebirthCost(0)) ^ u.rebirthScale
	end
	return math.floor(u.baseCost * u.growth ^ level * scale)
end

-- Quantités proposées à l'achat des améliorations
Config.BuyAmounts = { 1, 10, "max" }

-- Nombre de niveaux achetés d'un coup et prix total.
-- "max" : autant de niveaux que l'argent le permet (0 si même un seul est trop cher).
-- Un nombre : ce nombre de niveaux (moins si le niveau max est proche), à payer en entier.
function Config.upgradeBulk(key: string, level: number, cash: number, amount: number | string, rebirths: number?): (number, number)
	local remaining = Config.Upgrades[key].max - level
	local wanted = if amount == "max" then remaining else math.min(amount :: number, remaining)
	local count, total = 0, 0
	while count < wanted do
		local cost = Config.upgradeCost(key, level + count, rebirths)
		if amount == "max" and total + cost > cash then
			break
		end
		total += cost
		count += 1
	end
	return count, total
end

function Config.meteorInterval(level: number): number
	return math.max(Config.Meteor.minInterval, Config.Meteor.baseInterval * 0.9 ^ level)
end

-- Valeur d'un météore commun = baseValue × (1 + niveau) × Config.Meteor.valueGrowth ^ niveau
function Config.meteorValue(level: number): number
	return math.floor(Config.Meteor.baseValue * (1 + level) * Config.Meteor.valueGrowth ^ level)
end

-- Raffinerie : revenu passif par seconde = incomeFactor × 2 × niveau × growth ^ niveau
Config.Refinery = { incomeFactor = 5, growth = 1.17 }

function Config.refineryIncome(level: number): number
	if level <= 0 then
		return 0
	end
	return math.floor(Config.Refinery.incomeFactor * 2 * level * Config.Refinery.growth ^ level)
end

function Config.magnetRadius(level: number): number
	return Config.Magnet.base + level * Config.Magnet.perLevel
end

function Config.rebirthCost(rebirths: number): number
	local mult = Config.rebirthMultiplier(rebirths)
	return math.floor(Config.Rebirth.baseCost * mult ^ Config.Rebirth.multiplierPower * Config.Rebirth.growth ^ rebirths)
end

-- Mondes : le monde le plus avancé débloqué grâce aux rebirths est actif automatiquement.
-- Chaque monde multiplie tous les gains et change l'apparence de l'usine.
-- main et accent : couleurs du décor posé autour de l'usine (voir WorldDecor.luau).
-- tint : teinte de l'écran du joueur qui est dans ce monde.
Config.Worlds = {
	{ key = "Plains", rebirths = 0, mult = 1, base = Color3.fromRGB(45, 42, 58), material = Enum.Material.Slate,
		main = Color3.fromRGB(110, 90, 130), accent = Color3.fromRGB(255, 150, 60), tint = Color3.fromRGB(255, 255, 255) },
	{ key = "Frost", rebirths = 4, mult = 2, base = Color3.fromRGB(150, 205, 235), material = Enum.Material.Ice,
		main = Color3.fromRGB(180, 230, 255), accent = Color3.fromRGB(255, 255, 255), tint = Color3.fromRGB(225, 240, 255) },
	{ key = "Magma", rebirths = 8, mult = 3.5, base = Color3.fromRGB(95, 32, 22), material = Enum.Material.Basalt,
		main = Color3.fromRGB(60, 40, 40), accent = Color3.fromRGB(255, 100, 30), tint = Color3.fromRGB(255, 232, 222) },
	{ key = "Void", rebirths = 12, mult = 6, base = Color3.fromRGB(28, 16, 55), material = Enum.Material.SmoothPlastic,
		main = Color3.fromRGB(50, 25, 90), accent = Color3.fromRGB(180, 90, 255), tint = Color3.fromRGB(232, 222, 255) },
	{ key = "Nebula", rebirths = 16, mult = 10, base = Color3.fromRGB(140, 70, 150), material = Enum.Material.Grass,
		main = Color3.fromRGB(255, 120, 210), accent = Color3.fromRGB(80, 240, 230), tint = Color3.fromRGB(255, 228, 248) },
	{ key = "Solar", rebirths = 20, mult = 16, base = Color3.fromRGB(205, 140, 45), material = Enum.Material.Sandstone,
		main = Color3.fromRGB(255, 190, 40), accent = Color3.fromRGB(255, 110, 30), tint = Color3.fromRGB(255, 242, 215) },
}

function Config.worldIndex(rebirths: number): number
	local index = 1
	for i, world in Config.Worlds do
		if rebirths >= world.rebirths then
			index = i
		end
	end
	return index
end

function Config.rebirthMultiplier(rebirths: number): number
	return (1 + rebirths * Config.Rebirth.bonusPerRebirth) * Config.Worlds[Config.worldIndex(rebirths)].mult
end

-- Badges Roblox. Remplace les 0 par les ID créés dans le Creator Dashboard (un ID à 0 est ignoré).
-- type : rebirths (nombre atteint), pet (familier obtenu), quests (tutoriel terminé)
Config.Badges = {
	{ key = "TutorialDone", id = 1686066987264283, type = "quests" },
	{ key = "FirstRebirth", id = 1856697493637806, type = "rebirths", target = 1 },
	{ key = "Frost", id = 348837070151006, type = "rebirths", target = Config.Worlds[2].rebirths },
	{ key = "Magma", id = 3526424653667343, type = "rebirths", target = Config.Worlds[3].rebirths },
	{ key = "Void", id = 569872307719578, type = "rebirths", target = Config.Worlds[4].rebirths },
	{ key = "Nebula", id = 1582821886131673, type = "rebirths", target = Config.Worlds[5].rebirths },
	{ key = "Solar", id = 2630046468731169, type = "rebirths", target = Config.Worlds[6].rebirths },
	{ key = "Phoenix", id = 1958912107328512, type = "pet", pet = "Phoenix" },
	{ key = "PetIndex", id = 4374210237657108, type = "index", pets = Config.PetOrder },
}

-- Valeur moyenne d'un météore (en multiples d'un commun), avec les raretés débloquées
function Config.averageRarity(rebirths: number): number
	local average, rest = 0, 1
	for i, r in Config.Rarities do
		if i > 1 and rebirths >= r.rebirths then
			average += r.chance * r.multiplier
			rest -= r.chance
		end
	end
	return average + rest * Config.Rarities[1].multiplier
end

-- Revenu moyen estimé par seconde (sans multiplicateurs), utilisé pour la Pluie d'argent
function Config.estimatedIncome(upgrades, rebirths: number): number
	local meteorsPerSecond = 1 / Config.meteorInterval(upgrades.SpawnRate or 0)
	return Config.meteorValue(upgrades.MeteorValue or 0) * Config.averageRarity(rebirths) * meteorsPerSecond
		+ Config.refineryIncome(upgrades.Refinery or 0)
end

-- Récompense = X minutes de revenu estimé (avec le bonus de rebirth), avec un minimum
function Config.incomeReward(data, minutes: number, minimum: number): number
	local perSecond = Config.estimatedIncome(data.upgrades, data.rebirths) * Config.rebirthMultiplier(data.rebirths)
	return math.floor(math.max(minimum, perSecond * 60 * minutes))
end

-- Argent rapporté par une expédition (avec le bonus du familier envoyé)
function Config.expeditionReward(data, petKey: string, missionKey: string): number
	local mission = Config.expeditionMission(missionKey)
	local settings = Config.Expedition
	if not mission or not Config.Pets[petKey] then
		return 0
	end
	local factor = math.min(settings.maxMultiplier, 1 + Config.Pets[petKey].bonus * settings.perBonus)
	return Config.incomeReward(data, mission.incomeMinutes * factor, mission.minimum)
end

return Config
