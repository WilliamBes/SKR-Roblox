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
local DONE = { id = true, price = true, icon = true, tone = true, boosts = true, passes = true, server = true }
for key, product in Config.Products do
	for field in product do
		assert(DONE[field], "contenu inconnu : " .. key .. "." .. field)
	end
	for kind in product.boosts or {} do
		assert(kind == "xp" or kind == "production", "seulement des boosts : " .. key)
	end
	for _, pass in product.passes or {} do
		assert(Config.Passes[pass], "bonus permanent inconnu : " .. key)
	end
	assert(product.server == nil or Config.ServerBoosts[product.server], "boost de serveur inconnu : " .. key)
	assert(product.boosts or product.passes or product.server, "produit vide : " .. key)
end

-- Reçus
local saves = true
local function save()
	return saves
end
data = new()
local key = Config.ProductOrder[1]
local boost, seconds = next(Config.Products[key].boosts)
saves = false
assert(not Achats.receipt(Config, data, key, "A", 1, save), "pas sauvegardé : pas confirmé")
saves = true
assert(Achats.receipt(Config, data, key, "A", 2, save), "Roblox redemande : confirmé")
assert(data.boosts[boost] == seconds, "donné une seule fois")
assert(Achats.receipt(Config, data, key, "B", 3, save) and data.boosts[boost] == 2 * seconds, "un autre achat s'ajoute")
assert(not Achats.receipt(Config, data, "inconnu", "C", 4, save) and data.purchases.C == nil, "produit inconnu refusé")
assert(data.money == new().money and data.seeds[1] == 0, "ni argent ni graines")

-- Recommencer à zéro garde ce qui a été payé
local fresh = Donnees.restart(Config, data)
assert(fresh.purchases.A == 1 and fresh.boosts[boost] == 2 * seconds and fresh.settings == data.settings, "achats gardés")

-- Packs : bonus permanents gardés pour toujours, boosts donnés une seule fois
data = new()
local tycoon = Config.Products.tycoon
assert(select(1, Achats.owned(data, tycoon)) == 0 and select(2, Achats.owned(data, tycoon)) == #tycoon.passes, "rien au départ")
assert(Achats.receipt(Config, data, "tycoon", "D", 5, save) and Achats.receipt(Config, data, "tycoon", "D", 6, save), "pack donné")
for _, pass in tycoon.passes do
	assert(Achats.has(data, pass) and Achats.factor(Config, data, pass) == Config.Passes[pass].factor, "bonus permanent : " .. pass)
end
for kind, long in tycoon.boosts do
	assert(data.boosts[kind] == long, "boost du pack : " .. kind)
end
assert(data.serverBoosts[tycoon.server] == Config.ServerBoosts[tycoon.server].seconds and data.given == 1, "boost de serveur du pack")
Achats.setPasses(data, { sales = false })
assert(Achats.has(data, "sales"), "un pack ne dépend pas des passes de Roblox")
fresh = Donnees.restart(Config, data)
assert(Achats.has(fresh, "sales") and Achats.owned(fresh, tycoon) == #tycoon.passes, "gardé en recommençant")
-- Un pack déjà possédé en partie
data = new()
Achats.setPasses(data, { vehicle = true })
assert(Achats.owned(data, Config.Products.starter) == 1, "une partie déjà à lui")

-- Plus le pack est gros, plus il est avantageux, avec les prix conseillés
local function advised(kind: string, name: string): number?
	return if kind == "pass" then Config.Passes[name].price else Config.Products[name].price
end
local nobody = { passes = {} } -- un joueur qui n'a rien
local last, before = 0, 0
for _, pack in Config.PackOrder do
	local item = Config.Products[pack]
	local value = Achats.value(Config, nobody, item, advised) :: number
	local saved = 1 - item.price / value
	assert(saved > last and item.price > before, "pack pas assez avantageux : " .. pack)
	last, before = saved, item.price
end
assert(Achats.value(Config, nobody, tycoon, advised) == 1437, "valeur du plus gros pack")
assert(Achats.value(Config, { passes = { sales = true } }, tycoon, advised) == 1437 - 399, "un bonus déjà possédé ne compte plus")
assert(Achats.value(Config, nobody, tycoon, function(kind: string)
	return if kind == "pass" then 10 else nil
end) == nil, "un article pas en vente : pas de comparaison")

print("Achats OK")
