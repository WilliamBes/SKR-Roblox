local Caisses = require("../src/shared/Caisses")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local HorsLigne = require("../src/shared/HorsLigne")

local function middle()
	return 0.5
end

local data = Donnees.new(Config)
data.seeds = { 1000, 0, 0 }
local produced = HorsLigne.run(Config, data, 3600, middle)
assert(next(produced) == nil, "sans employé, rien ne se produit")

data.owned.farmer = true
assert(next(HorsLigne.run(Config, data, 30, middle)) == nil, "absence trop courte")
produced = HorsLigne.run(Config, data, 3600, middle)
local capacity = Config.Trees.field[3].values[1]
assert(Config.Trees.field[3].key == "output", "branche de sortie du champ")
assert(produced.wheat == capacity, "arrêt quand la sortie est pleine : " .. tostring(produced.wheat))
assert(data.seeds[1] == 1000 - capacity, "une graine par blé")
assert(data.xp.field == capacity, "un XP par blé")

data = Donnees.new(Config)
data.owned.farmer = true
data.seeds = { 3, 0, 0 }
produced = HorsLigne.run(Config, data, 3600, middle)
assert(produced.wheat == 3, "arrêt faute de graines")

data = Donnees.new(Config)
data.owned.coop = true
data.owned.keeper = true
data.input.coop = { wheat = { 100, 0, 0 } }
data.water.coop = 5
produced = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(produced.egg == 5, "arrêt faute d'eau")
assert(Caisses.count(data.input.coop) == 90, "deux blés par œuf")

data.upgrades.tank = { drill = 1 }
produced = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(produced.egg == 35, "avec le forage, l'eau ne manque plus : arrêt à la sortie pleine")

print("HorsLigne OK")
