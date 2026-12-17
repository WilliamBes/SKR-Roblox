local Boutique = require("../src/shared/Boutique")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Livraison = require("../src/shared/Livraison")
local Progression = require("../src/shared/Progression")
local Transport = require("../src/shared/Transport")
local Travail = require("../src/shared/Travail")

local SIZE = Config.CrateSize

local function crate(item: string, rarity: number, n: number): any
	return { item = item, rarity = rarity, n = n, cap = SIZE }
end

local function low()
	return 0
end

-- Son bouton : après le transporteur, sans attendre le moulin
local data = Donnees.new(Config)
local button = Progression.button(Config, "courier")
assert(Progression.buttonState(Config, data, button) == "hidden", "pas avant le transporteur")
data.owned.porter = true
assert(Progression.buttonState(Config, data, button) == "ready" and not Config.Soon.buttons.courier, "puis à acheter")

-- Règles
assert(Livraison.above(data) == 0, "tout vendre, au départ")
for _, wrong in { "tout", 0.5, 0 / 0, {} } :: { any } do
	assert(not Livraison.setRule(Config, data, wrong), "règle inconnue")
end
local last = Config.CourierRules[#Config.CourierRules]
assert(last < Config.Market.max, "chaque règle peut être atteinte")

-- Il conduit le véhicule que le joueur avait juste avant le sien, au moins un vélo
assert(Livraison.vehicle(Config, data) == Config.VehicleOrder[Config.Workers.courier.first], "un vélo au départ")
data.upgrades.player = { vehicle = 4 }
assert(Livraison.vehicle(Config, data) == "quad" and Livraison.slots(Config, data) == Config.Vehicles.quad.slots, "celui d'avant le tracteur du joueur")
data.upgrades.player = nil

-- Rien au stockage, puis tout à vendre : les caisses qui rapportent le plus d'abord
local normal = { wheat = 1, egg = 1, flour = 1, brioche = 1 }
data.seeds = { 100, 0, 0 } -- assez de graines : il ne part que pour vendre
assert(Livraison.waiting(Config, data, normal) == "empty" and #Livraison.load(Config, data, normal) == 0, "rien à vendre")
local slots = Livraison.slots(Config, data)
for _ = 1, slots do
	table.insert(data.barn, crate("wheat", 1, SIZE))
end
table.insert(data.barn, crate("egg", 3, SIZE))
assert(Livraison.waiting(Config, data, normal) == "go", "de quoi vendre")
local crates = Livraison.load(Config, data, normal)
assert(#crates == slots and crates[1].item == "egg" and #data.barn == 1, "les œufs légendaires d'abord")

-- Parti en plein voyage : tout retourne au stockage
Transport.recover(data)
assert(#data.barn == slots + 1 and next(data.hauling) == nil, "rendues")

-- Vendu au prix du moment
data.barn = { crate("wheat", 1, SIZE) }
data.money, data.earned, data.sales = 0, 0, 0
Livraison.load(Config, data, normal)
local amount = Livraison.sell(Config, data, { wheat = 1.2 })
assert(math.abs(amount - SIZE * 1.2 * Config.Items.wheat.price) < 1e-6, "au prix de l'arrivée")
assert(data.money == amount and data.earned == amount and data.sales == 1, "payé")
assert(Livraison.sell(Config, data, normal) == 0 and data.sales == 1, "pas deux fois")

-- Au-dessus d'un prix : il n'emporte que ce qui l'atteint, et attend pour le reste
assert(Livraison.setRule(Config, data, 1.2) and Livraison.above(data) == 1.2, "règle changée")
data.barn = { crate("wheat", 3, SIZE), crate("egg", 1, SIZE) }
assert(Livraison.waiting(Config, data, { wheat = 1.19, egg = 1.1 }) == "price", "tout attend")
assert(#Livraison.load(Config, data, { wheat = 1.19, egg = 1.1 }) == 0 and #data.barn == 2, "rien n'est parti")
crates = Livraison.load(Config, data, { wheat = 1, egg = 1.2 })
assert(#crates == 1 and crates[1].item == "egg" and data.barn[1].item == "wheat", "les œufs seulement")
data.hauling = {}

-- Stockage presque plein : il vend à n'importe quel prix, sinon la ferme se bloquerait
local capacity = Progression.value(Config, data, "barn", "capacity")
data.barn = {}
for _ = 1, capacity - slots - 1 do
	table.insert(data.barn, crate("wheat", 1, SIZE))
end
assert(not Livraison.crowded(Config, data) and Livraison.waiting(Config, data, { wheat = 0.7 }) == "price", "encore de la place : il attend")
table.insert(data.barn, crate("wheat", 1, SIZE))
assert(Livraison.crowded(Config, data) and Livraison.waiting(Config, data, { wheat = 0.7 }) == "go", "presque plein : il vend quand même")

-- La réserve de graines baisse : il part en chercher, même sans rien à vendre, et les paie au village
data.barn, data.seeds, data.money, data.sales = {}, { 10, 0, 0 }, 5, 3
assert(Livraison.waiting(Config, data, normal) == "go" and #Livraison.load(Config, data, normal) == 0, "parti sans caisse")
assert(Livraison.sell(Config, data, normal) == 0 and data.sales == 3, "rien vendu : pas de vente comptée")
local count, paid = Livraison.buy(Config, data, low)
assert(count == Boutique.seedLimit(Config, data) - 10 and math.abs(data.money - (5 - paid)) < 1e-9, "de quoi remplir la réserve, payé")
assert(data.money >= count * Config.Field.waterPrice, "il garde l'argent de l'eau de ces graines")
assert(Livraison.order(Config, data) == 0, "rien de plus tant que les graines sont en route")
assert(Livraison.deliver(data) == count and Travail.seedCount(data) == 10 + count and next(data.hauling) == nil, "rangées au retour")
data.seeds, data.money = { 10, 0, 0 }, 0.2
assert(Livraison.order(Config, data) < Config.Workers.courier.seedsMin and Livraison.waiting(Config, data, normal) == "empty", "trop peu d'argent : il ne part pas pour si peu")

-- Trajets, depuis chacune des fermes : hors de la fontaine, et toujours par le portail
local function check(from: { number }, path: { { number } })
	local centre = -Config.Map.farmDistance
	local front = -Config.Map.farmDepth / 2
	local a = from
	for _, b in path do
		for i = 0, 40 do
			local x, z = a[1] + (b[1] - a[1]) * i / 40, a[2] + (b[2] - a[2]) * i / 40
			assert(math.sqrt(x ^ 2 + (z - centre) ^ 2) >= Config.Tutorial.fountain - 0.5, "dans la fontaine")
		end
		if (a[2] > front) ~= (b[2] > front) then
			assert(math.abs(a[1]) < Config.Farm.laneWidth / 2 and a[1] == b[1], "par le portail")
		end
		a = b
	end
end
local spot = Config.Map.courier
for _, at in { { spot[1], spot[2] }, { -spot[2], spot[1] }, { -spot[1], -spot[2] }, { spot[2], -spot[1] } } do
	local sell = { at[1], at[2] - Config.Map.farmDistance }
	local there = Livraison.route(Config, "load", "sell", sell)
	check(Config.Farm.courier.load, there)
	assert(there[#there][1] == sell[1] and there[#there][2] == sell[2], "jusqu'à l'étal")
	for _, to in { "load", "home" } do
		local back = Livraison.route(Config, "sell", to, sell)
		check(sell, back)
		assert(back[#back] == Config.Farm.courier[to], "et retour")
	end
end
local start = Livraison.route(Config, "home", "load", { 0, 0 })
assert(start[1][1] == Config.Farm.courier.home[1] and start[#start] == Config.Farm.courier.load, "du garage au stockage")

print("Livraison OK")
