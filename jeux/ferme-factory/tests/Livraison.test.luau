local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Livraison = require("../src/shared/Livraison")
local Progression = require("../src/shared/Progression")
local Transport = require("../src/shared/Transport")

local function crate(item: string, rarity: number, n: number): any
	return { item = item, rarity = rarity, n = n, cap = 100 }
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

-- Rien au stockage, puis tout à vendre : les caisses qui rapportent le plus d'abord
local normal = { wheat = 1, egg = 1, flour = 1, brioche = 1 }
assert(Livraison.waiting(data, normal) == "empty" and #Livraison.load(Config, data, normal) == 0, "rien à vendre")
local slots = Livraison.slots(Config)
for _ = 1, slots do
	table.insert(data.barn, crate("wheat", 1, 100))
end
table.insert(data.barn, crate("egg", 3, 100))
assert(Livraison.waiting(data, normal) == "go", "de quoi vendre")
local crates = Livraison.load(Config, data, normal)
assert(#crates == slots and crates[1].item == "egg" and #data.barn == 1, "les œufs légendaires d'abord")

-- Parti en plein voyage : tout retourne au stockage
Transport.recover(data)
assert(#data.barn == slots + 1 and next(data.hauling) == nil, "rendues")

-- Vendu au prix du moment
data.barn = { crate("wheat", 1, 100) }
data.money, data.earned, data.sales = 0, 0, 0
Livraison.load(Config, data, normal)
local amount = Livraison.sell(Config, data, { wheat = 1.2 })
assert(math.abs(amount - 120 * Config.Items.wheat.price) < 1e-6, "au prix de l'arrivée")
assert(data.money == amount and data.earned == amount and data.sales == 1, "payé")
assert(Livraison.sell(Config, data, normal) == 0 and data.sales == 1, "pas deux fois")

-- Au-dessus d'un prix : il n'emporte que ce qui l'atteint, et attend pour le reste
assert(Livraison.setRule(Config, data, 1.2) and Livraison.above(data) == 1.2, "règle changée")
data.barn = { crate("wheat", 3, 100), crate("egg", 1, 100) }
assert(Livraison.waiting(data, { wheat = 1.19, egg = 1.1 }) == "price", "tout attend")
assert(#Livraison.load(Config, data, { wheat = 1.19, egg = 1.1 }) == 0 and #data.barn == 2, "rien n'est parti")
crates = Livraison.load(Config, data, { wheat = 1, egg = 1.2 })
assert(#crates == 1 and crates[1].item == "egg" and data.barn[1].item == "wheat", "les œufs seulement")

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
