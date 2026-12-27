local Caisses = require("../src/shared/Caisses")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local HorsLigne = require("../src/shared/HorsLigne")
local Progression = require("../src/shared/Progression")

local function middle()
	return 0.5
end

local data = Donnees.new(Config)
data.seeds, data.tankWater = { 1000, 0, 0 }, 1000
local result = HorsLigne.run(Config, data, 3600, middle)
assert(next(result.produced) == nil and result.seconds == 0, "sans employé, rien ne se produit")

-- Le fermier plante et récolte sur les réserves : l'eau du réservoir d'abord
data.owned.farmer = true
assert(next(HorsLigne.run(Config, data, 30, middle).produced) == nil, "absence trop courte")
result = HorsLigne.run(Config, data, 8 * 3600, middle)
-- Que des communs : trois caisses pleines
local capacity = Progression.value(Config, data, "field", "output") * Progression.crateSize(Config, data, "field")
assert(result.produced.wheat == capacity and result.stop == "full", "arrêt quand la sortie est pleine : " .. tostring(result.produced.wheat))
assert(data.seeds[1] == 1000 - capacity and data.tankWater == 1000 - capacity, "une graine et une unité d'eau par blé")
assert(data.xp.field == capacity and data.xp.tank == capacity, "un XP par blé, un par unité d'eau")
assert(result.seconds > 0 and result.seconds < 8 * 3600 and not result.capped, "le temps de travail, pas toute l'absence")

data = Donnees.new(Config)
data.owned.farmer = true
data.seeds, data.can = { 3, 0, 0 }, 16
result = HorsLigne.run(Config, data, 3600, middle)
assert(result.produced.wheat == 3 and data.can == 13 and result.stop == "noSeed", "arrêt faute de graines")
data.seeds, data.can = { 30, 0, 0 }, 5
result = HorsLigne.run(Config, data, 3600, middle)
assert(result.produced.wheat == 5 and data.can == 0 and result.stop == "noWater", "réservoir et seau vides : arrêt")
data.seeds, data.can, data.tankWater = { 15, 0, 0 }, 10, 10
result = HorsLigne.run(Config, data, 3600, middle)
assert(result.produced.wheat == 15 and data.tankWater == 0 and data.can == 5, "le réservoir, puis le seau")

-- Avec le rendement, une case donne parfois deux blés, sans une graine de plus
data = Donnees.new(Config)
data.owned.farmer, data.upgrades.field = true, { yield = 10 }
data.seeds, data.tankWater = { 10, 0, 0 }, 100
result = HorsLigne.run(Config, data, 3600, function()
	return 0.1
end)
assert(result.produced.wheat == 20 and data.tankWater == 90 and result.stop == "noSeed", "deux blés par graine")

-- Les porteurs vident le champ dans le stockage : le fermier continue jusqu'à ce que tout soit plein
data = Donnees.new(Config)
data.owned.farmer, data.owned.barn, data.owned.porter = true, true, true
data.seeds, data.tankWater = { 5000, 0, 0 }, 5000
result = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(#data.barn > 0 and result.produced.wheat > capacity and result.stop == "full", "les porteurs rangent au stockage")
assert(#data.barn == Progression.value(Config, data, "barn", "capacity") and next(data.hauling) == nil, "stockage plein, rien en route")

-- Le poulailler et son éleveur
data = Donnees.new(Config)
data.owned.coop, data.owned.keeper = true, true
data.input.coop = { wheat = { 1300, 0, 0 } }
data.water.coop, data.money = 5, 0
result = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(result.produced.egg == 5 and result.stop == "noWater", "arrêt faute d'eau")
assert(Caisses.count(data.input.coop) == 1290, "deux blés par œuf")

data.tankWater = 1000
result = HorsLigne.run(Config, data, 8 * 3600, middle)
local eggs = Progression.value(Config, data, "coop", "output") * Progression.crateSize(Config, data, "coop")
assert(result.produced.egg == eggs - 5 and result.stop == "full", "l'éleveur porte l'eau du réservoir : arrêt à la sortie pleine")

-- La chaîne entière : moulin, boulangerie, leurs employés et les convoyeurs
data = Donnees.new(Config)
for _, key in { "coop", "mill", "bakery", "keeper", "artisan", "baker", "beltMill", "beltFlour" } do
	data.owned[key] = true
end
data.output.field = { wheat = { 2000, 0, 0 } }
data.tankWater = 1000
result = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(result.produced.flour > 0 and result.produced.bread > 0, "farine et pain pendant l'absence")

-- L'étable et son vacher, avec le maïs du champ
data = Donnees.new(Config)
data.owned.dairy, data.owned.milker = true, true
data.output.field = { corn = { 400, 0, 0 } }
data.tankWater = 1000
result = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(result.produced.milk > 0 and Caisses.count(data.output.field, "corn") < 400, "du lait pendant l'absence")

-- La pâtisserie et son pâtissier, avec ce qui attend aux sorties
data = Donnees.new(Config)
data.owned.pastry, data.owned.confectioner = true, true
data.output.mill, data.output.coop, data.output.dairy = { flour = { 60, 0, 0 } }, { egg = { 60, 0, 0 } }, { milk = { 60, 0, 0 } }
result = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(result.produced.cake > 0 and result.produced.cake <= 30, "des gâteaux pendant l'absence, jamais plus que les ingrédients")

-- Au-delà du plafond, la ferme s'arrête et le résumé le dit
data = Donnees.new(Config)
result = HorsLigne.run(Config, data, Config.Offline.maxSeconds + 3600, middle)
assert(result.capped and result.seconds <= Config.Offline.maxSeconds, "plafond d'absence")

-- Les boosts attendent le retour
data = Donnees.new(Config)
data.boosts.xp = 60
HorsLigne.run(Config, data, 3600, middle)
assert(data.boosts.xp == 60, "le boost n'est pas entamé")

print("HorsLigne OK")
