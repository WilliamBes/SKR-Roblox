local Config = require("../src/shared/Config")
local Recettes = require("../src/shared/Recettes")

local coop = Config.Recipes.coop
local ok, why = Recettes.ready(coop, {}, 5, 10)
assert(not ok and why == "input", "sans blé, rien")
ok, why = Recettes.ready(coop, { wheat = { 2, 0, 0 } }, 0, 10)
assert(not ok and why == "water", "sans eau, rien")
ok, why = Recettes.ready(coop, { wheat = { 2, 0, 0 } }, 1, 0)
assert(not ok and why == "full", "sortie pleine, rien")
assert(Recettes.ready(coop, { wheat = { 1, 1, 0 } }, 1, 1), "deux blés de raretés différentes suffisent")

local input = { wheat = { 0, 3, 0 } }
local consumed = Recettes.consume(coop, input, function()
	return 0.5
end)
assert(consumed[2] == 2 and input.wheat[2] == 1, "deux blés rares consommés")

-- Une recette à deux ingrédients
input = { flour = { 2, 0, 0 }, egg = { 0, 0, 1 } }
consumed = Recettes.consume({ inputs = { flour = 2, egg = 1 } }, input, math.random)
assert(consumed[1] == 2 and consumed[3] == 1, "toutes les entrées comptent dans la moyenne")

local count, carry = Recettes.yield(0.25, 0)
assert(count == 1 and carry == 0.25, "un quart d'œuf en attente")
count, carry = Recettes.yield(0.25, 0.75)
assert(count == 2 and carry == 0, "le quatrième quart donne un œuf")
count = Recettes.yield(0, 0)
assert(count == 1, "sans broyeur, un seul")

print("Recettes OK")
