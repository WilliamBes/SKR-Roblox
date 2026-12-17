-- Le livreur : il prend des caisses au stockage, les conduit au village et les vend, selon la règle du joueur.
-- Module pur : config = Config, data = sauvegarde, factors = multiples du prix de marché (voir Marche).
--
-- data.courier.above : 0 pour tout vendre, sinon le multiple du prix de marché à atteindre (1.1 : +10 %).
-- Sa charge est gardée dans data.hauling.courier, comme celle des transporteurs : rien ne se perd si le joueur
-- quitte en plein voyage (voir Transport.recover).
local Chemin = require("./Chemin")
local Marche = require("./Marche")
local Progression = require("./Progression")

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

-- Vend-il cet article au prix du moment ?
function Livraison.sells(data: any, factors: any, item: string): boolean
	return (factors[item] or 1) + 1e-9 >= Livraison.above(data)
end

-- Caisses qu'il emporte à chaque voyage
function Livraison.slots(config: any): number
	return config.Vehicles[config.Workers.courier.vehicle].slots
end

-- Ce qui l'attend : "go" (des caisses à vendre), "price" (tout attend un meilleur prix) ou "empty"
function Livraison.waiting(data: any, factors: any): string
	for _, crate in data.barn do
		if Livraison.sells(data, factors, crate.item) then
			return "go"
		end
	end
	return if #data.barn > 0 then "price" else "empty"
end

-- Charge les caisses qui rapportent le plus. Renvoie les caisses emportées ; liste vide : rien à vendre.
function Livraison.load(config: any, data: any, factors: any): { any }
	local crates = {}
	while #crates < Livraison.slots(config) do
		local best: number?, bestValue = nil, 0
		for i, crate in data.barn do
			local value = Marche.value(config, factors, { crate })
			if value > bestValue and Livraison.sells(data, factors, crate.item) then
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
	local amount = Marche.value(config, factors, load.crates) * Progression.friendBonus(config, data)
	data.money += amount
	data.earned += amount
	data.sales += 1
	return amount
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
