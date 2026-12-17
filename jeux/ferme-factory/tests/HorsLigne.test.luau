local Caisses = require("../src/shared/Caisses")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local HorsLigne = require("../src/shared/HorsLigne")
local Progression = require("../src/shared/Progression")

local function middle()
	return 0.5
end

local data = Donnees.new(Config)
data.seeds, data.upgrades.tank = { 1000, 0, 0 }, { pipes = 1 }
local produced = HorsLigne.run(Config, data, 3600, middle)
assert(next(produced) == nil, "sans employé, rien ne se produit")

data.owned.farmer = true
assert(next(HorsLigne.run(Config, data, 30, middle)) == nil, "absence trop courte")
produced = HorsLigne.run(Config, data, 8 * 3600, middle)
-- Que des communs : six caisses pleines
local capacity = Progression.branch(Config, "field", "output").values[1] * 100
assert(produced.wheat == capacity, "arrêt quand la sortie est pleine : " .. tostring(produced.wheat))
assert(data.seeds[1] == 1000 - capacity, "une graine par blé")
assert(data.xp.field == capacity, "un XP par blé")

data = Donnees.new(Config)
data.owned.farmer = true
data.seeds, data.can = { 3, 0, 0 }, 16
produced = HorsLigne.run(Config, data, 3600, middle)
assert(produced.wheat == 3 and data.can == 13, "arrêt faute de graines")
data.seeds, data.can = { 30, 0, 0 }, 5
produced = HorsLigne.run(Config, data, 3600, middle)
assert(produced.wheat == 5 and data.can == 0, "sans tuyaux, arrêt quand le seau est vide")

data = Donnees.new(Config)
data.owned.coop = true
data.owned.keeper = true
data.input.coop = { wheat = { 1300, 0, 0 } }
data.water.coop = 5
produced = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(produced.egg == 5, "arrêt faute d'eau")
assert(Caisses.count(data.input.coop) == 1290, "deux blés par œuf")

data.upgrades.tank = { drill = 1 }
produced = HorsLigne.run(Config, data, 8 * 3600, middle)
assert(produced.egg == 595, "avec le forage, l'eau ne manque plus : arrêt à la sortie pleine")

print("HorsLigne OK")
