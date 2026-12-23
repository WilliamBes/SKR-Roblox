-- Le livreur : il prend des caisses au stockage, les conduit au village, les vend selon la règle du joueur, et
-- revient avec des graines. Module pur : config = Config, data = sauvegarde, factors = multiples du prix de marché
-- (voir Marche).
--
-- data.courier.above : 0 pour tout vendre, sinon le multiple du prix de marché à atteindre (1.1 : +10 %).
-- Sa charge est gardée dans data.hauling.courier, comme celle des transporteurs : rien ne se perd si le joueur
-- quitte en plein voyage (voir Transport.recover). Au retour, seeds y compte les graines de chaque rareté.
local Achats = require("./Achats")
local Boutique = require("./Boutique")
local Chemin = require("./Chemin")
local Marche = require("./Marche")
local Progression = require("./Progression")
local Rarete = require("./Rarete")
local Travail = require("./Travail")

local Livraison = {}

local BARN = "barn"
local KEY = "courier"

function Livraison.above(data: any): number
	return (data.courier and data.courier.above) or 0
end

-- Change la règle. Faux si elle n'existe pas.
function Livraison.setRule(config: any, data: any, above: any): boolean
	if type(above) ~= "number" or not table.find(config.CourierRules, above) then
		return false
	end
	data.courier = { above = above }
	return true
end

-- Ce qu'il conduit : le véhicule que le joueur avait juste avant le sien
function Livraison.vehicle(config: any, data: any): string
	local worker = config.Workers.courier
	local rank = Progression.value(config, data, "player", "vehicle") - worker.behind
	return config.VehicleOrder[math.max(worker.first, rank)]
end

-- Caisses qu'il emporte à chaque voyage
function Livraison.slots(config: any, data: any): number
	return config.Vehicles[Livraison.vehicle(config, data)].slots
end

-- Le stockage est-il presque plein ? Il vend alors à n'importe quel prix, sinon la ferme se bloquerait.
function Livraison.crowded(config: any, data: any): boolean
	local capacity = Progression.value(config, data, BARN, "capacity")
	return #data.barn >= math.max(capacity - Livraison.slots(config, data), capacity * config.Workers.courier.crowded)
end

-- Vend-il cet article au prix du moment ?
function Livraison.sells(config: any, data: any, factors: any, item: string): boolean
	return (factors[item] or 1) + 1e-9 >= Livraison.above(data) or Livraison.crowded(config, data)
end

-- Graines qu'il peut acheter : de quoi remplir la réserve, sans prendre l'argent de l'eau quand elle se paie
function Livraison.order(config: any, data: any): number
	local price, money = config.SeedPrice, data.money
	if Progression.value(config, data, "tank", "drill") <= 0 then
		-- Une unité d'eau pour chaque graine qui attend une case, et pour chaque graine achetée
		local cells = Progression.value(config, data, "field", "plots") * config.Field.size ^ 2
		money -= math.max(0, math.min(Travail.seedCount(data), cells) - data.can) * config.Field.waterPrice
		price += config.Field.waterPrice
	end
	return math.clamp(math.floor((money + 1e-9) / price), 0, Boutique.seedRoom(config, data))
end

-- Manque-t-il assez de graines pour qu'il parte sans rien à vendre ?
local function short(config: any, data: any): boolean
	local worker = config.Workers.courier
	return Travail.seedCount(data) < Boutique.seedLimit(config, data) * worker.seedsLow and Livraison.order(config, data) >= worker.seedsMin
end

-- Ce qui l'attend : "go" (des caisses à vendre, ou des graines à rapporter), "price" (tout attend un meilleur prix)
-- ou "empty"
function Livraison.waiting(config: any, data: any, factors: any): string
	for _, crate in data.barn do
		if Livraison.sells(config, data, factors, crate.item) then
			return "go"
		end
	end
	if short(config, data) then
		return "go"
	end
	return if #data.barn > 0 then "price" else "empty"
end

-- Charge les caisses qui rapportent le plus. Renvoie les caisses emportées ; liste vide : rien à vendre.
function Livraison.load(config: any, data: any, factors: any): { any }
	local crates = {}
	local slots = Livraison.slots(config, data)
	-- Choisi une fois pour toutes : la réserve se vide pendant qu'il charge
	local sells = {}
	for _, item in config.ItemOrder do
		sells[item] = Livraison.sells(config, data, factors, item)
	end
	while #crates < slots do
		local best: number?, bestValue = nil, 0
		for i, crate in data.barn do
			local value = Marche.value(config, factors, { crate })
			if value > bestValue and sells[crate.item] then
				best, bestValue = i, value
			end
		end
		if not best then
			break
		end
		table.insert(crates, table.remove(data.barn, best :: number) :: any)
	end
	if #crates > 0 then
		data.hauling = data.hauling or {}
		data.hauling[KEY] = { from = BARN, to = "market", item = crates[1].item, crates = crates }
	end
	return crates
end

-- Vend ce qu'il transporte au prix du moment, bonus d'amis compris. Renvoie l'argent gagné.
function Livraison.sell(config: any, data: any, factors: any): number
	local load = data.hauling and data.hauling[KEY]
	if not load then
		return 0
	end
	data.hauling[KEY] = nil
	-- Parti sans caisse, seulement pour les graines : pas de vente
	if #load.crates == 0 then
		return 0
	end
	local amount = Marche.value(config, factors, load.crates) * Progression.friendBonus(config, data) * Achats.factor(config, data, "sales")
	data.money += amount
	data.earned += amount
	data.sales += 1
	return amount
end

-- Au village, après la vente : achète les graines qu'il rapporte. Renvoie leur nombre et leur prix.
function Livraison.buy(config: any, data: any, random: () -> number): (number, number)
	local count = Livraison.order(config, data)
	if count <= 0 then
		return 0, 0
	end
	local paid = Boutique.bagPrice(config, count)
	data.money = math.max(0, data.money - paid)
	local seeds = { 0, 0, 0 }
	for _, rarity in Rarete.openBag(config.SeedOdds, count, random) do
		seeds[rarity] += 1
	end
	data.hauling = data.hauling or {}
	data.hauling[KEY] = { from = "market", to = "field", item = "seed", crates = {}, seeds = seeds }
	return count, paid
end

-- De retour à la ferme : range les graines qu'il rapporte. Renvoie leur nombre.
function Livraison.deliver(data: any): number
	local load = data.hauling and data.hauling[KEY]
	if not load or not load.seeds then
		return 0
	end
	data.hauling[KEY] = nil
	local count = 0
	for rarity, n in load.seeds do
		data.seeds[rarity] += n
		count += n
	end
	return count
end

----------------------------------------------------------------------------------------------------
-- Trajets

-- Points { x, z } à suivre, dans le repère de la ferme, d'un lieu à l'autre : "home" (le garage), "load" (devant
-- le stockage) ou "sell" (l'étal, en sell). Le départ n'est pas renvoyé. Il roule à droite de l'allée et de la rue.
function Livraison.route(config: any, from: string, to: string, sell: { number }): { { number } }
	local places = config.Farm.courier
	local side = places.lane
	if to == "sell" then
		-- Jusqu'à l'entrée de la place, puis en contournant la fontaine
		local square = { side, -config.Map.farmDistance + config.Map.plaza / 2 + 5 }
		local points = { { side, places.load[2] } }
		for _, point in Chemin.route(config, square, sell) do
			table.insert(points, point)
		end
		return points
	end
	local points = {}
	if from == "sell" then
		-- Le même chemin à l'envers, de l'autre côté de la rue
		local out = Livraison.route(config, "load", "sell", sell)
		for i = #out - 1, 2, -1 do
			table.insert(points, if out[i][1] == side then { -side, out[i][2] } else out[i])
		end
	else
		table.insert(points, { places.home[1], places.road })
		table.insert(points, { -side, places.road })
	end
	if to == "load" then
		table.insert(points, { -side, places.load[2] })
		table.insert(points, places.load)
	else
		table.insert(points, { -side, places.road })
		table.insert(points, { places.home[1], places.road })
		table.insert(points, places.home)
	end
	return points
end

return Livraison
