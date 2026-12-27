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

local made = Atelier.step(Config, data, "coop", 9, low)
assert(made == 0, "la fournée n'est pas finie")
made = Atelier.step(Config, data, "coop", 1, low)
assert(made == 1 and Caisses.count(data.output.coop) == 1, "un œuf en 10 s")
assert(Caisses.count(data.input.coop) == 98 and data.water.coop == 15 and data.xp.coop == 1, "2 blés, 1 eau, 1 XP")

local _, why = Atelier.step(Config, data, "coop", 1000, low)
assert(why == "water" and Caisses.count(data.output.coop) == 16, "arrêt faute d'eau")
assert(data.progress.coop == 0, "à l'arrêt, rien ne s'accumule")

-- Les tuyaux abreuvent avec l'eau du réservoir : plus d'eau à porter, arrêt à la sortie pleine
data.upgrades.tank = { pipes = 2 }
assert(not Atelier.piped(Config, data), "réservoir vide : pas d'eau dans les tuyaux")
data.tankWater = 10000
assert(Atelier.piped(Config, data), "réservoir plein : les tuyaux abreuvent")
data.input.coop = { wheat = { 1300, 0, 0 } }
data.xp.tank, data.can = 0, 20
_, water = Atelier.feed(Config, data, "coop")
assert(water == 0 and data.can == 20, "le seau n'est plus versé")
_, why = Atelier.step(Config, data, "coop", 20000, low)
local eggs = 3 * Config.CrateSize
assert(why == "full" and Caisses.count(data.output.coop) == eggs, "sortie pleine")
assert(data.xp.tank == 200 and data.tankWater == 10000 - 200, "la réserve se remplit au réservoir, cent unités à la fois")
data.upgrades.tank = { pipes = 1 }
assert(not Atelier.piped(Config, data), "le premier rang n'arrose que le champ")
data.upgrades.tank = nil

-- Broyeur : la moitié d'un œuf en plus par fournée au dernier rang
data = Donnees.new(Config)
data.owned.coop = true
data.upgrades.coop = { grinder = 10 }
data.input.coop = { wheat = { 8, 0, 0 } }
data.water.coop = 4
assert(Atelier.step(Config, data, "coop", 40, low) == 6, "4 fournées, 6 œufs")

-- Poules et soins de l'éleveur : des fournées plus rapprochées
data = Donnees.new(Config)
data.owned.coop, data.owned.keeper = true, true
data.upgrades.coop = { hens = 1 }
data.input.coop = { wheat = { 100, 0, 0 } }
data.water.coop = 100
assert(Atelier.step(Config, data, "coop", 10.1, low) == 3, "deux poules soignées : trois œufs en 10 s")

-- L'éleveur : blé du champ, eau du réservoir
data = Donnees.new(Config)
data.owned.coop = true
data.money = 0
local errand, lack = Atelier.errand(Config, data, "coop")
assert(errand == nil and lack == "noWheat", "rien à porter")
data.output.field = { wheat = { 300, 0, 0 } }
assert(Atelier.errand(Config, data, "coop") == "wheat", "porter du blé")
assert(Atelier.deliver(Config, data, "coop", "wheat") == Config.CrateSize, "une caisse")
assert(Caisses.count(data.output.field) == 300 - Config.CrateSize, "prise au champ")
assert(Atelier.errand(Config, data, "coop") == "wheat", "encore à moitié vide : une autre")
assert(Atelier.deliver(Config, data, "coop", "wheat") == Config.CrateSize, "jusqu'à la place libre")
errand, lack = Atelier.errand(Config, data, "coop")
assert(errand == nil and lack == "noWater", "ni forage ni argent")
data.money = 1
assert(Atelier.errand(Config, data, "coop") == "water", "acheter de l'eau")
assert(Atelier.deliver(Config, data, "coop", "water") == Config.BuildingWater, "réserve remplie")
assert(math.abs(data.money - (1 - Config.BuildingWater * Config.Field.waterPrice)) < 1e-6, "eau payée")
assert(Atelier.errand(Config, data, "coop") == nil, "tout va bien")

-- L'artisan : du blé, jamais d'eau
data = Donnees.new(Config)
data.owned.mill, data.money = true, 0
errand, lack = Atelier.errand(Config, data, "mill")
assert(errand == nil and lack == "noWheat", "le moulin attend du blé")
data.output.field = { wheat = { 300, 0, 0 } }
assert(Atelier.errand(Config, data, "mill") == "wheat" and Atelier.deliver(Config, data, "mill", "wheat") == Config.CrateSize, "du blé au moulin")
assert(Atelier.step(Config, data, "mill", 4, low) == 1 and data.output.mill.flour[1] == 1, "trois blés, une farine, sans eau")

-- Le boulanger : ce qui empêche la fournée d'abord
data = Donnees.new(Config)
data.owned.bakery, data.money = true, 0
data.output.mill = { flour = { 200, 0, 0 } }
data.tankWater = 1000
local seen = {}
for _ = 1, 2 do
	local next_ = Atelier.errand(Config, data, "bakery") :: string
	seen[next_] = true
	assert(Atelier.deliver(Config, data, "bakery", next_) > 0, "livré : " .. next_)
end
assert(seen.flour and seen.water, "les deux choses qui manquent, une course chacune")
assert(Atelier.step(Config, data, "bakery", 20, low) == 1 and Caisses.count(data.output.bakery, "bread") == 1, "un pain en 20 s")
data.output.mill, data.input.bakery.flour = {}, { 0, 0, 0 }
errand, lack = Atelier.errand(Config, data, "bakery")
assert(errand == nil and lack == "noFlour", "il attend la farine")

-- L'étable : 2 maïs et 2 eaux donnent un lait ; le vacher apporte ce qui manque, et le blé n'y sert à rien
data = Donnees.new(Config)
data.owned.dairy = true
data.carried = { { item = "wheat", rarity = 1, n = 10, cap = 20 }, { item = "corn", rarity = 1, n = 10, cap = 20 } }
data.can = 16
items = Atelier.feed(Config, data, "dairy")
assert(items == 10 and #data.carried == 1 and data.carried[1].item == "wheat", "l'étable ne prend que le maïs")
assert(Atelier.step(Config, data, "dairy", 24, low) == 2, "deux laits en 24 s")
assert(Caisses.count(data.output.dairy, "milk") == 2 and Caisses.count(data.input.dairy, "corn") == 6 and data.water.dairy == 12, "4 maïs, 4 eaux")
_, why = Atelier.step(Config, data, "dairy", 1000, low)
assert(why == "input", "arrêt faute de maïs")
data.owned.milker = true
data.output.field = { wheat = { 50, 0, 0 } }
data.water.dairy = Config.BuildingWater
local need, missing = Atelier.errand(Config, data, "dairy")
assert(need == nil and missing == "noCorn", "pas de maïs au champ : il le dit")
data.output.field.corn = { 30, 0, 0 }
need = Atelier.errand(Config, data, "dairy")
assert(need == "corn", "le vacher va chercher du maïs")
assert(Atelier.deliver(Config, data, "dairy", "corn") > 0 and Caisses.count(data.output.field, "wheat") == 50, "il laisse le blé")

-- La pâtisserie : 2 farines, 2 œufs et 2 laits donnent un gâteau, sans eau ; le pâtissier dit ce qui manque
data = Donnees.new(Config)
data.owned.pastry, data.owned.confectioner = true, true
data.carried = { { item = "flour", rarity = 1, n = 4, cap = 20 }, { item = "egg", rarity = 1, n = 4, cap = 20 }, { item = "milk", rarity = 1, n = 2, cap = 20 }, { item = "corn", rarity = 1, n = 3, cap = 20 } }
data.can = 16
items, water = Atelier.feed(Config, data, "pastry")
assert(items == 10 and water == 0 and #data.carried == 1, "elle prend ses trois ingrédients, ni maïs ni eau")
assert(Atelier.step(Config, data, "pastry", 25, low) == 1 and Caisses.count(data.output.pastry, "cake") == 1, "un gâteau en 25 s")
_, why = Atelier.step(Config, data, "pastry", 1000, low)
assert(why == "input" and Caisses.count(data.input.pastry, "flour") == 2, "arrêt faute de lait, sans gâcher le reste")
data.input.pastry.flour, data.input.pastry.egg = { 30, 0, 0 }, { 30, 0, 0 }
need, missing = Atelier.errand(Config, data, "pastry")
assert(need == nil and missing == "noMilk", "pas de lait à l'étable : il le dit")
data.output.dairy = { milk = { 30, 0, 0 } }
need = Atelier.errand(Config, data, "pastry")
assert(need == "milk", "le pâtissier va chercher le lait")

print("Atelier OK")
