local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")

-- Une ancienne sauvegarde, du temps de la brioche : rien ne se perd
local old = Donnees.new(Config)
old.barn = { { item = "brioche", rarity = 2, n = 12, cap = 20 }, { item = "egg", rarity = 1, n = 5, cap = 20 } }
old.carried = { { item = "brioche", rarity = 1, n = 3, cap = 20 } }
old.hauling = { baker = { from = "bakery", to = "barn", item = "brioche", crates = { { item = "brioche", rarity = 1, n = 4, cap = 20 } } } }
old.index = { brioche = { true, false, true } } :: any
old.output.bakery = { brioche = { 7, 1, 0 } }
old.output.coop = { egg = { 2, 0, 0 } }
old.input.bakery = { flour = { 6, 0, 0 }, egg = { 3, 2, 0 } }
for _ = 1, 2 do
	Donnees.migrate(Config, old)
	assert(old.barn[1].item == "bread" and old.barn[1].n == 12 and old.barn[2].item == "egg", "le stockage")
	assert(old.carried[1].item == "bread", "les bras")
	assert(old.hauling.baker.item == "bread" and old.hauling.baker.crates[1].item == "bread", "le dos des porteurs")
	assert(old.index.brioche == nil and old.index.bread[3], "l'index")
	assert(old.output.bakery.brioche == nil and old.output.bakery.bread[1] == 7, "la sortie de la boulangerie")
	assert(old.input.bakery.egg == nil and old.input.bakery.flour[1] == 6, "la farine reste")
	assert(old.output.coop.egg[1] == 5 and old.output.coop.egg[2] == 2, "les œufs rentrent au poulailler, une seule fois")
end

-- Le chapitre de l'étable s'est glissé en huitième : qui l'avait dépassé garde ses chapitres faits, une seule fois
for before, after in { [6] = 6, [7] = 7, [8] = 10, [11] = 13 } do
	local player: any = Donnees.new(Config)
	player.chapters, player.trees = before, 1
	for _ = 1, 2 do
		Donnees.migrate(Config, player)
		assert(player.chapters == after, "chapitre " .. before)
	end
end
-- Puis celui de la pâtisserie, en neuvième
for before, after in { [8] = 8, [9] = 10, [12] = 13 } do
	local player: any = Donnees.new(Config)
	player.chapters, player.trees = before, 2
	for _ = 1, 2 do
		Donnees.migrate(Config, player)
		assert(player.chapters == after, "chapitre " .. before)
	end
end

print("Sauvegarde OK")
