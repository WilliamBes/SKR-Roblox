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
		"The village has market stalls, a vehicle shop and a rankings corner.",
		"The main road of your farm starts as a dirt track. It gets paved once your porters work with a cart.",
		"Work your field: hoe the soil, plant wheat seeds, water them and watch them grow.",
		"Pack your harvest into crates and carry them in your arms.",
		"Sell your crates to the village merchant. Prices change every minute: check the price board.",
		"Buy seed bags and open them to find rare and legendary seeds.",
		"Level up your field and water tank, then step on the golden pad to open their upgrade tree.",
		"Upgrade your tools, storage, crate size and growth speed, and expand your field up to 6 plots.",
		"Add a drill for free water, and pipes that water your field for you.",
		"Your character holds the hoe, the seed bag or the watering bucket you pick.",
		"Hire a farmer: they hoe, plant, water and harvest your field for you. Keep seeds in stock!",
		"New players get a friendly guide: a bouncing arrow and a glowing trail lead you to your first ride, your first sale, your first seed bag, then your first egg.",
		"Everyone gets a free bike, parked by your farm gate: it speeds up, coasts, brakes and leans into turns, and carries two crates on its racks. Steer with your keys, stick or thumb, and jump to hop off. No footstep noise while you ride.",
		"Build the chicken coop: bring wheat and water, collect eggs and upgrade it.",
		"Hire a chicken keeper who brings wheat and water to your hens.",
		"Build the storage barn: stock your crates and sell them when the price is high.",
		"Hire porters who carry your crates around the farm, on foot, then with a hand cart.",
		"Choose how much wheat goes to your hens or to the barn in the new Flows menu.",
		"Invite your friends to farm with you, right from the main screen.",
	},
	visuals = {
		"Clearer, redrawn icons, starting with a proper egg.",
		"A loading screen now covers the start of the game, and you appear right on your farm instead of being whisked there.",
		"The meadow is now thick with grass tufts and little flowers.",
		"Meet your cartoon farmer: straw hat, checkered shirt, big boots and lively moves.",
		"Realistic lighting with long shadows, soft clouds and a warm sun.",
		"Richer buildings: tiled roofs, timber beams, shutters and flower boxes.",
		"Your field and water tank grow bigger and fancier as you upgrade them.",
		"Fields sit on real dirt, and loading zones are wooden decks with yellow corners.",
		"Lush wheat with leaves and grainy ears, framed fields, a real hoe and brighter, detailed crates.",
		"Water barrels with steel hoops and a red valve wheel, plus a new wooden bucket and seed bag.",
		"A real main road on your farm: markings, stone curbs, crossings, little lights and a barrier.",
		"New hand-drawn icons for tools, goods, buildings and upgrades.",
		"Your farm comes alive: grass, flowers, hay bales, pumpkins and a roofed gate with lanterns.",
		"A warm carved-wood look everywhere: new buildings, trees, village, characters, animals and tools.",
	},
	balance = {
		"Dry wheat grows very slowly: water it to harvest 10 times faster.",
	},
	fixes = {},
}

-- Vide tant que le jeu n'a pas été publié. La première publication crée la version 1.0.0.
Changelog.entries = {} :: { { version: string, date: string, [string]: any } }

Changelog.version = if Changelog.entries[1] then Changelog.entries[1].version else nil

return Changelog
