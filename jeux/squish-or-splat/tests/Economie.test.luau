-- Tests de l'argent, de l'étagère, du rebirth et de l'absence.
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Economie = require("../src/shared/Economie")

local none = { passes = {}, friends = 0 }
local data = Donnees.new(Config)
local slots = Economie.slots(Config, data, none)
for i = 1, slots do
	assert(Economie.place(Config, data, none, { f = 1, r = i, v = i }) == i, "place libre")
end
local at, old = Economie.place(Config, data, none, { f = 2, r = 2, v = 50 })
assert(at == 1 and old.v == 1, "le plus faible est remplacé")
local none2, same = Economie.place(Config, data, none, { f = 1, r = 1, v = 0.5 })
assert(none2 == nil and same.v == 0.5, "trop faible : recyclé")
assert(Economie.slots(Config, data, { passes = { shelf = true }, friends = 0 }) == slots + 10, "dix places de plus")

local base = Economie.income(Config, data, none)
assert(math.abs(Economie.income(Config, data, { passes = { money = true }, friends = 2 }) / base - 2.4) < 1e-6, "argent x2 et deux amis")

data.money = 0
assert(not Economie.buy(Config, data, "power"), "pas assez d'argent")
data.money = Economie.cost(Config, data, "power")
assert(Economie.buy(Config, data, "power") and data.money == 0 and data.upgrades.power == 1, "achat")
data.upgrades.shelf = Config.Upgrades.shelf.max
assert(Economie.cost(Config, data, "shelf") == nil, "niveau maximal")
data.upgrades.shelf = 0

assert(Economie.offline(Config, data, none, Config.Offline.min - 1) == 0, "absence trop courte")
assert(Economie.offline(Config, data, none, 1e9) == Economie.offline(Config, data, none, Config.Offline.max), "absence plafonnée")

data.seen.f1r1 = true
data.pancakes.f1r1 = 2
Economie.rebirth(Config, data)
assert(data.rebirths == 1 and #data.shelf == 0 and data.upgrades.power == 0, "le rebirth remet à zéro")
assert(data.seen.f1r1 and data.pancakes.f1r1 == 2, "la collection reste")
for i = 1, 10 do
	assert(Economie.rebirthCost(Config, i) > Economie.rebirthCost(Config, i - 1), "rebirth de plus en plus cher")
end

print("Economie OK")
