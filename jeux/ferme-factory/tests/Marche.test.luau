local Config = require("../src/shared/Config")
local Marche = require("../src/shared/Marche")

local market = Config.Market
assert(Marche.step(1, 0.5, market) == 1, "tirage au milieu : prix inchangé")
assert(math.abs(Marche.step(1, 1, market) - (1 + market.maxStep)) < 1e-9, "au plus +25 %")
assert(math.abs(Marche.step(1, 0, market) - (1 - market.maxStep)) < 1e-9, "au plus -25 %")
assert(math.abs(Marche.step(1.5, 0.5, market) - (1.5 - 0.5 * market.pull)) < 1e-9, "tiré vers le prix normal")
assert(math.abs(Marche.step(0.6, 0.5, market) - (0.6 + 0.4 * market.pull)) < 1e-9, "par en dessous aussi")
assert(Marche.step(1.5, 1, market) == market.max, "plafond")
assert(Marche.step(0.61, 0, market) == market.min, "plancher")

local history = {}
for i = 1, 35 do
	Marche.push(history, i, market.history)
end
assert(#history == 30 and history[1] == 6 and history[30] == 35, "30 derniers points")

assert(math.abs(Marche.price(Config, {}, "wheat", 1) - 0.10) < 1e-9, "blé commun")
assert(math.abs(Marche.price(Config, { wheat = 1.5 }, "wheat", 2) - 0.45) < 1e-9, "rare x3, marché x1,5")
assert(math.abs(Marche.price(Config, {}, "brioche", 3) - 28) < 1e-9, "légendaire x10")
local value = Marche.value(Config, {}, { { item = "wheat", rarity = 1, n = 100 }, { item = "egg", rarity = 1, n = 2 } })
assert(math.abs(value - 10.8) < 1e-9, "valeur de plusieurs caisses")

assert(Marche.money(0) == "0 $", "zéro")
assert(Marche.money(0.5) == "0.5 $", "centimes")
assert(Marche.money(0.05) == "0.05 $", "petit montant")
assert(Marche.money(6.4) == "6.4 $", "sans zéro inutile")
assert(Marche.money(45) == "45 $", "dizaines")
assert(Marche.money(850) == "850 $", "centaines")
assert(Marche.money(1250) == "1.25K $", "milliers")
assert(Marche.money(2500000) == "2.5M $", "millions")

print("Marche OK")
