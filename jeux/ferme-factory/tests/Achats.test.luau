local Achats = require("../src/shared/Achats")
local Boutique = require("../src/shared/Boutique")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Progression = require("../src/shared/Progression")

local function new()
	local data = Donnees.new(Config)
	Donnees.migrate(Config, data)
	return data
end

-- Passes
local data, plain = new(), new()
Achats.setPasses(data, { sales = true, seeds = true, staff = true })
local factors = { wheat = 1, egg = 1, flour = 1, brioche = 1 }
for _, farm in { data, plain } do
	farm.carried = { { item = "wheat", rarity = 1, n = 10, cap = 10 } }
end
local double, single = Boutique.sell(Config, data, factors), Boutique.sell(Config, plain, factors)
assert(math.abs(double - 2 * single) < 1e-9 and single > 0, "ventes doublées")
assert(Boutique.seedLimit(Config, data) == 2 * Boutique.seedLimit(Config, plain), "réserve de graines doublée")
assert(Progression.staffSpeed(Config, data, "field", "worker") == Config.Passes.staff.factor * Progression.staffSpeed(Config, plain, "field", "worker"), "employés")
assert(Achats.has({ passes = { sales = true } }, "sales") and not Achats.has(plain, "sales"), "l'écran lit son état")
assert(data.passes == nil, "un pass n'est jamais sauvegardé")

-- Aucun achat ne donne d'argent, de graines ni de chance
local factorsAllowed = { sales = true, seeds = true, vehicle = true, staff = true }
for key in Config.Passes do
	assert(factorsAllowed[key], "effet inconnu : " .. key)
end
for key, product in Config.Products do
	assert(product.boost == "xp" or product.boost == "production", "seulement des boosts : " .. key)
end

-- Reçus
local saves = true
local function save()
	return saves
end
data = new()
local key = Config.ProductOrder[1]
local product = Config.Products[key]
saves = false
assert(not Achats.receipt(Config, data, key, "A", 1, save), "pas sauvegardé : pas confirmé")
saves = true
assert(Achats.receipt(Config, data, key, "A", 2, save), "Roblox redemande : confirmé")
assert(data.boosts[product.boost] == product.seconds, "donné une seule fois")
assert(Achats.receipt(Config, data, key, "B", 3, save) and data.boosts[product.boost] == 2 * product.seconds, "un autre achat s'ajoute")
assert(not Achats.receipt(Config, data, "inconnu", "C", 4, save) and data.purchases.C == nil, "produit inconnu refusé")
assert(data.money == new().money and data.seeds[1] == 0, "ni argent ni graines")

-- Recommencer à zéro garde ce qui a été payé
local fresh = Donnees.restart(Config, data)
assert(fresh.purchases.A == 1 and fresh.boosts[product.boost] == 2 * product.seconds and fresh.settings == data.settings, "achats gardés")

print("Achats OK")
