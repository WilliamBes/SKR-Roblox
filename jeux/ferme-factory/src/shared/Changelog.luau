-- Historique des versions mises en ligne, de la plus récente à la plus ancienne. Une mise en ligne = une version.
-- Entre deux mises en ligne, les notes s'accumulent dans `upcoming`, que le joueur ne voit pas
-- (règle dans le CLAUDE.md racine).
-- Les notes parlent au joueur, jamais d'un changement interne ou technique. Elles sont écrites en anglais
-- seulement : elles s'affichent telles quelles dans les Réglages, sans passer par Lang.
local Changelog = {}

-- Rubriques d'une version, dans l'ordre d'affichage
Changelog.sections = {
	{ key = "features", title = "New" },
	{ key = "visuals", title = "Visuals" },
	{ key = "balance", title = "Balance" },
	{ key = "fixes", title = "Fixes" },
}

-- Pas encore en ligne
Changelog.upcoming = {
	features = {
		"Explore a big village and four spacious farms linked by paved roads. Yours is waiting to be restored.",
		"The village has a market square, a vehicle shop with its own street, and a rankings corner where the three richest farmers of all servers stand on the podium.",
		"The main road of your farm starts as a dirt track. It gets paved once your porters work with a cart.",
		"Work your field: hoe the soil, plant wheat seeds, water them and watch them grow.",
		"Pack your harvest into crates and carry them in your arms.",
		"Sell your crates to the village merchant. Prices change every minute, sometimes a lot: check the price board and sell at the right time.",
		"Buy as many seeds as you like at the seed shop, next to the merchant, and open them to find rare and legendary ones.",
		"Pick up the crate closest to you. Storage areas add wooden shelves as they grow, to hold more of them.",
		"New Settings menu: music, effects and ambience volume, language, and how you steer your vehicle.",
		"Want a fresh start? The Settings menu can reset your progress, after two confirmations.",
		"Play in English, French, Spanish, Portuguese or German.",
		"Music, and sounds for your clicks, harvests and level ups.",
		"Prices you can't afford yet are shown in red.",
		"Level up your field and water tank, then step on the golden pad to open their upgrade tree.",
		"Upgrade your tools, storage, crate size and growth speed, and expand your field up to 6 plots.",
		"Add a drill for free water, and pipes that use your tank water to water your plots for you, then your buildings.",
		"Your character holds the hoe, the seed bag or the watering bucket you pick.",
		"Hire a farmer: they hoe, plant, water and harvest your field for you. Keep seeds in stock!",
		"New players get a friendly guide: a bouncing arrow and a glowing trail lead you to your first ride, your first sale, your first seed bag, your first upgrade, then your first egg.",
		"Everyone gets a free gyropod, parked by your farm gate: stand on it, spin on the spot and take a crate along in your arms. It waits right where you hop off, and the vehicle button brings it back under your feet.",
		"New character upgrades, on the golden pad facing your water tank: a wider hoe, a seeder and a sickle that work several tiles at once, a bigger bucket, more seeds, faster walking and new vehicles.",
		"Unlock the bike after the gyropod: it is faster and carries two crates on its racks. Crates stay on it when you hop off.",
		"Six more vehicles to unlock, each faster and roomier than the last: cargo trike, quad, tractor with its trailer, pickup, delivery truck and an airship that flies over fences and houses with 40 crates.",
		"Load while driving: pull up to the crates and one press fills your vehicle.",
		"Build the chicken coop: bring wheat and water, collect eggs and upgrade it. Each new hen lays alongside the others.",
		"Hire a chicken keeper who brings wheat and water to your hens and looks after them: they lay up to twice as fast.",
		"Build the storage barn: stock your crates and sell them when the price is high.",
		"Hire porters who carry your crates around the farm, on foot, then with a hand cart.",
		"Choose how much wheat goes to your hens or to the barn in the new Deliveries menu, or share it all equally in one tap.",
		"Hire a delivery driver: they load crates from your barn, drive your previous vehicle to the village, sell for you and bring back seeds when you run low. Sell everything, or only when the price is high: with the barn nearly full, they sell anyway.",
		"Missed something? The bell button lists your last 10 events, with one color for each kind.",
		"Upgrade trees now explain every upgrade: what it does, what you have now and what you will get.",
		"Walk up to a storage to see how many common, rare and legendary goods it holds.",
		"Seed shop: pick 10, 50, 100 or Max (as many as you can hold and afford), or use the slider, then buy again right from the results.",
		"Invite your friends right from the main screen: each friend on your server gives you +10% sales and XP, up to +30%.",
		"Speed up your farmer once to unlock bigger work areas for their hoe, seeds and harvest. Their bucket area can grow right away.",
		"Your farmer waters with your bucket where pipes don't reach: keep it full! A bubble above them shows what they are missing when they stop.",
		"Storage upgrades now tell you how many crates fit, on the floor and on the shelves. Signs show how many are stored.",
		"Golden pads show which building they upgrade.",
		"Unlocked upgrades now grow out of the one that unlocks them, right in the upgrade tree.",
		"Every upgrade tree shows its full shape: grey hexagons mark all that is still to discover.",
		"Closed an upgrade tree? Open it again from its golden pad without stepping off.",
		"The farmer's button is there from the start, so you know what you are growing towards.",
		"Your rarest seeds are planted first, unless you pick a rarity yourself.",
		"Build the windmill and grind your wheat into flour, then open the bakery: flour, an egg and water make brioches, your most valuable goods.",
		"Hire a miller and a baker: they fetch what their building needs and make it work faster.",
		"Buy conveyor belts that carry wheat, flour and eggs from one building to the next, all by themselves.",
		"While you are away, your helpers keep working for up to 8 hours with the seeds, water, wheat and room you leave them. A summary greets you on your return.",
		"New Rewards menu: three long-term missions, three daily quests, gifts for playing and a 7-day streak that forgives one missed day.",
		"Got a code? Redeem it in the Rewards menu.",
		"Fill your index: find every good in every rarity.",
		"The village rankings show the most dedicated and the richest farmers of all servers.",
		"XP and production boosts: they only run while you play.",
		"Rain! Every now and then it falls on the whole server and waters every field for free.",
		"Hear the farm: birds, wind, hens near the coop, and a sound for each tool. A new Ambience slider sets their volume.",
	},
	visuals = {
		"A brand new look for every button, menu, message and price tag, with a clearer screen and a fold-out menu.",
		"Clearer, redrawn icons, starting with a proper egg.",
		"A loading screen shows your farm while the game starts, and you appear right on your farm instead of being whisked there.",
		"The meadow is now thick with grass tufts and little flowers.",
		"Meet your cartoon farmer: straw hat, checkered shirt, big boots and lively moves.",
		"Realistic lighting with long shadows, soft clouds and a warm sun.",
		"Richer buildings: tiled roofs, timber beams, shutters and flower boxes.",
		"Your field and water tank grow bigger and fancier as you upgrade them.",
		"Fields sit on real dirt, and loading zones are wooden decks with yellow corners.",
		"Lush wheat with leaves and grainy ears, framed fields, a real hoe and brighter, detailed crates.",
		"Water barrels with steel hoops and a red valve wheel, plus a new wooden bucket and seed bag.",
		"A real main road on your farm: sidewalks, markings, stone curbs, crossings, street lamps, little lights and a barrier.",
		"Sidewalks line every street, around a paved village square.",
		"A three-tier fountain with real waterfalls stands in the middle of the village. You can hear it from the square.",
		"Every village house has its own look: thatched cottage, chalet, timber-framed, brick, stone and even one with a tower, each with a garden.",
		"Flower beds, pots, hedges and little flowery paths all over the village.",
		"Dirt paths with wheel ruts, tire tracks, pebbles and wild grass on the edges.",
		"Seven kinds of trees, from birches to blossoming cherry trees.",
		"Your helpers use sidewalks, paths and roads, with natural turns, and your driver parks in reverse.",
		"New hand-drawn icons for tools, goods, buildings and upgrades.",
		"Your farm comes alive: grass, flowers, hay bales, pumpkins and a big roofed gate with lanterns.",
		"Your character lifts their arms to carry a crate.",
		"Crates are now open wooden boxes: see your wheat and eggs inside, with a clear label for the count.",
		"Crates fill up little by little: the more they hold, the more wheat ears, eggs, flour bags or brioches you see.",
		"Eggs finally look like eggs, and crates hold the same wheat ears as your field.",
		"Building signs show every item they need, even when there is none.",
		"Storage amounts stay see-through from afar and become clear when you walk up to them.",
		"A warm carved-wood look everywhere: new buildings, trees, village, characters, animals and tools.",
	},
	balance = {
		"Plots are now 9 by 9, with more seeds in your first bag and a bigger second bucket to match.",
		"Your water tank gains XP for every bit of water used, on your field or in your buildings, pipes included.",
		"Dry wheat grows very slowly: water it to harvest 10 times faster.",
		"Farmers work at a calmer pace, with their own hoe: your hoe upgrades are for you only. Upgrade their speed to catch up.",
		"Vehicles now steer with your movement keys by default. You can switch back in the Settings.",
		"A smoother climb: your first upgrade within minutes, a farmer in about 20 minutes, then a new helper about every half hour.",
		"Your very first wheat is ready in 25 seconds. After that, wheat takes 75 seconds to grow.",
		"Crates hold 50 goods at first, so they fill up and sell sooner.",
		"Eggs sell for 0.40 $ and hens lay every 10 seconds: two wheat make more as eggs than sold as they are.",
		"Market prices move more, up to 25% a minute, then drift back to normal.",
	},
	fixes = {
		"Side shelves in storage areas now face the right way.",
		"The guide's glowing trail always starts from you and takes the right way, wherever you are.",
		"Buying the chicken coop no longer traps you inside its fence.",
	},
}

-- Vide tant que le jeu n'a pas été publié. La première publication crée la version 1.0.0.
Changelog.entries = {} :: { { version: string, date: string, [string]: any } }

Changelog.version = if Changelog.entries[1] then Changelog.entries[1].version else nil

return Changelog
