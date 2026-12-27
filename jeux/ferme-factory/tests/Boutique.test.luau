local Boutique = require("../src/shared/Boutique")
local Champ = require("../src/shared/Champ")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Progression = require("../src/shared/Progression")
local Travail = require("../src/shared/Travail")

local function low()
	return 0
end

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- Vente
local data = Donnees.new(Config)
assert(Boutique.sell(Config, data, {}) == 0 and data.sales == 0, "rien dans les bras : rien ne se passe")
data.carried = { { item = "wheat", rarity = 1, n = 40, cap = 100 } }
assert(close(Boutique.sell(Config, data, {}), 4), "40 blés communs à 0,10 $")
assert(close(data.money, 5) and close(data.earned, 4) and data.sales == 1 and #data.carried == 0, "argent reçu, bras vides")
data.carried = { { item = "wheat", rarity = 2, n = 10, cap = 100 }, { item = "wheat", rarity = 3, n = 10, cap = 100 } }
assert(close(Boutique.sell(Config, data, { wheat = 1.5 }), 4.5 + 15), "rare x3, légendaire x10, au prix du moment")
Progression.setFriends(data, 1)
data.carried = { { item = "wheat", rarity = 1, n = 40, cap = 100 } }
assert(close(Boutique.sell(Config, data, {}), 4.4), "un ami présent : +10 %")

-- Sacs de graines
data = Donnees.new(Config)
local seeds = Boutique.buyBag(Config, data, 25, "wheat", low)
assert(seeds and #seeds == 25 and data.seeds[1] == 25 and close(data.money, 0.25), "25 graines pour 0,75 $")
assert(select(2, Boutique.buyBag(Config, data, 25, "wheat", low)) == "money", "pas assez d'argent")
for _, count in { 0, -3, 1.5, 0 / 0 } do
	assert(select(2, Boutique.buyBag(Config, data, count, "wheat", low)) == "bag", "nombre de graines impossible")
end
assert(select(2, Boutique.buyBag(Config, data, math.huge, "wheat", low)), "infini refusé")
assert(Boutique.buyBag(Config, data, 7, "wheat", low), "n'importe quel nombre entier")
assert(Boutique.seedRoom(Config, data, "wheat") == Boutique.seedLimit(Config, data) - 32, "place qui reste")
data.money, data.seeds = 0.31, { 0, 0, 0 }
assert(Boutique.seedMax(Config, data, "wheat") == 10 and Boutique.buyBag(Config, data, 10, "wheat", low), "au plus : ce que l'argent permet")
data.money = 100
data.seeds = { Boutique.seedLimit(Config, data) - 4, 0, 0 }
assert(Boutique.seedMax(Config, data, "wheat") == 4, "au plus : la place qui reste")
data.seeds = { Boutique.seedLimit(Config, data) - 4, 0, 0 }
assert(select(2, Boutique.buyBag(Config, data, 5, "wheat", low)) == "room", "réserve pleine")
assert(Boutique.buyBag(Config, data, 1, "wheat", low), "il reste de la place pour une")
data.seeds, data.money = { 0, 0, 0 }, 0.15
assert(Boutique.buyBag(Config, data, 5, "wheat", low) and data.money >= 0, "le compte exact suffit")

-- Les chances du sac sont celles de la spec
data.seeds, data.money = { 0, 0, 0 }, 1
local draws = { 0.5, 0.95, 0.999, 0, 0 }
local index = 0
Boutique.buyBag(Config, data, 5, "wheat", function()
	index += 1
	return draws[index]
end)
assert(data.seeds[1] == 3 and data.seeds[2] == 1 and data.seeds[3] == 1, "90 / 9 / 1")

-- Coup de pouce à qui n'a plus rien
data = Donnees.new(Config)
data.money = 0
Travail.ensurePlots(Config, data)
assert(Boutique.rescue(Config, data) == Config.RescueSeeds and data.seeds[1] == Config.RescueSeeds, "plus rien : graines offertes")
assert(Boutique.rescue(Config, data) == 0, "il a des graines")
data.seeds = { 0, 0, 0 }
Champ.hoe(data.plots[1][1])
Champ.plant(data.plots[1][1], 1, 0, 30, 2)
assert(Boutique.rescue(Config, data) == 0, "un plant pousse encore")
data.plots = {}
data.output.field = { wheat = { 1, 0, 0 } }
assert(Boutique.rescue(Config, data) == 0, "il reste du blé à vendre")
data.output.field = { wheat = { 0, 0, 0 } }
data.money = 0.05
assert(Boutique.rescue(Config, data) == 0, "il peut s'acheter une graine")

print("Boutique OK")
