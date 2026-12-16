local Config = require("../src/shared/Config")
local Rarete = require("../src/shared/Rarete")

assert(Rarete.pick(Config.SeedOdds, 0) == 1, "début de la plage : commun")
assert(Rarete.pick(Config.SeedOdds, 0.899) == 1, "89,9 % : encore commun")
assert(Rarete.pick(Config.SeedOdds, 0.905) == 2, "ensuite rare")
assert(Rarete.pick(Config.SeedOdds, 0.995) == 3, "le dernier pour cent : légendaire")

local rolls = { 0, 0.95, 0.999 }
local i = 0
local bag = Rarete.openBag(Config.SeedOdds, 3, function()
	i += 1
	return rolls[i]
end)
assert(bag[1] == 1 and bag[2] == 2 and bag[3] == 3, "un tirage par graine")

assert(Rarete.average({ 4, 0, 0 }) == 0, "tout commun : 0")
assert(Rarete.average({ 1, 0, 1 }) == 1, "un commun et un légendaire : 1")
assert(Rarete.average({ 0, 0, 0 }) == 0, "rien consommé : 0")

local odds = Rarete.odds(Config.Transmission, 0)
assert(odds[1] == 90 and odds[3] == 1, "table des entrées communes")
odds = Rarete.odds(Config.Transmission, 0.5)
assert(math.abs(odds[1] - 67.5) < 1e-9, "à mi-chemin entre deux tables")
odds = Rarete.odds(Config.Transmission, 2)
assert(odds[3] == 40, "table des entrées légendaires")
for _, average in { 0, 0.3, 1, 1.7, 2, 5 } do
	local total = 0
	for _, chance in Rarete.odds(Config.Transmission, average) do
		total += chance
	end
	assert(math.abs(total - 100) < 1e-9, "les chances font toujours 100 %")
end

assert(Rarete.output(Config.Transmission, { 1, 0, 0 }, 0.995) == 3, "des entrées communes peuvent donner un légendaire")
assert(Rarete.output(Config.Transmission, { 0, 0, 1 }, 0.01) == 1, "des entrées légendaires peuvent donner un commun")

print("Rarete OK")
