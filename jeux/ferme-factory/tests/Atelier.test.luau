local Atelier = require("../src/shared/Atelier")
local Caisses = require("../src/shared/Caisses")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")

local function low()
	return 0
end

local data = Donnees.new(Config)
data.owned.coop = true
data.carried = { { item = "wheat", rarity = 1, n = 150, cap = 250 }, { item = "egg", rarity = 1, n = 3, cap = 100 } }
data.can = 16

local items, water = Atelier.feed(Config, data, "coop")
assert(items == 100 and water == 16, "le blé entre jusqu'à la place libre, avec toute l'eau du seau")
assert(data.xp.tank == 16, "un XP de réservoir par unité d'eau donnée")
assert(#data.carried == 2 and data.carried[1].n == 50 and data.can == 0, "le reste reste porté, les œufs aussi")
items, water = Atelier.feed(Config, data, "coop")
assert(items == 0 and water == 0, "poulailler plein, seau vide")

local made = Atelier.step(Config, data, "coop", 19, low)
assert(made == 0, "la fournée n'est pas finie")
made = Atelier.step(Config, data, "coop", 1, low)
assert(made == 1 and Caisses.count(data.output.coop) == 1, "un œuf en 20 s")
assert(Caisses.count(data.input.coop) == 98 and data.water.coop == 15 and data.xp.coop == 1, "2 blés, 1 eau, 1 XP")

local _, why = Atelier.step(Config, data, "coop", 1000, low)
assert(why == "water" and Caisses.count(data.output.coop) == 16, "arrêt faute d'eau")
assert(data.progress.coop == 0, "à l'arrêt, rien ne s'accumule")

-- Les tuyaux abreuvent : plus d'eau à porter, arrêt à la sortie pleine
data.upgrades.tank = { pipes = 2 }
data.input.coop = { wheat = { 1300, 0, 0 } }
data.xp.tank = 0
_, why = Atelier.step(Config, data, "coop", 20000, low)
assert(data.xp.tank == 584, "l'eau des tuyaux compte aussi, une par fournée")
assert(why == "full" and Caisses.count(data.output.coop) == 600, "sortie pleine")
data.upgrades.tank = nil

-- Broyeur : un œuf de plus toutes les 4 fournées
data = Donnees.new(Config)
data.owned.coop = true
data.upgrades.coop = { grinder = 1 }
data.input.coop = { wheat = { 8, 0, 0 } }
data.water.coop = 4
assert(Atelier.step(Config, data, "coop", 80, low) == 5, "4 fournées, 5 œufs")

-- L'éleveur : blé du champ, eau du réservoir
data = Donnees.new(Config)
data.owned.coop = true
data.money = 0
local errand, lack = Atelier.errand(Config, data, "coop")
assert(errand == nil and lack == "noWheat", "rien à porter")
data.output.field = { wheat = { 300, 0, 0 } }
assert(Atelier.errand(Config, data, "coop") == "wheat", "porter du blé")
assert(Atelier.deliver(Config, data, "coop", "wheat") == 100, "une caisse, à la place libre")
assert(Caisses.count(data.output.field) == 200, "prise au champ")
errand, lack = Atelier.errand(Config, data, "coop")
assert(errand == nil and lack == "noWater", "ni forage ni argent")
data.money = 1
assert(Atelier.errand(Config, data, "coop") == "water", "acheter de l'eau")
assert(Atelier.deliver(Config, data, "coop", "water") == Config.BuildingWater, "réserve remplie")
assert(math.abs(data.money - (1 - Config.BuildingWater * Config.Field.waterPrice)) < 1e-6, "eau payée")
assert(Atelier.errand(Config, data, "coop") == nil, "tout va bien")

print("Atelier OK")
