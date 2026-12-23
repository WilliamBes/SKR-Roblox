-- L'argent : gains, prix, étagère, rebirth, absence. Module pur : config = Config, data = sauvegarde.
-- bonus = { passes = { [clé] = true }, friends = nombre d'amis présents }
local Collection = require("./Collection")
local Tirages = require("./Tirages")

local Economie = {}

export type Bonus = { passes: { [string]: boolean }, friends: number }

-- Multiplicateur de tous les gains
function Economie.multiplier(config: any, data: any, bonus: Bonus): number
	local total = 1 + config.Rebirth.bonus * data.rebirths
	total *= 1 + Collection.bonus(config, data)
	total *= 1 + config.Friends.bonus * bonus.friends
	total *= 1 + Tirages.bonus(config, data)
	if bonus.passes.money then
		total *= config.Passes.money.factor
	end
	if bonus.passes.vip then
		total *= config.Passes.vip.factor
	end
	return total
end

-- Somme des jouets de l'étagère, par seconde et sans bonus
function Economie.shelfValue(data: any): number
	local total = 0
	for _, toy in data.shelf do
		total += toy.v
	end
	return total
end

function Economie.income(config: any, data: any, bonus: Bonus): number
	return Economie.shelfValue(data) * Economie.multiplier(config, data, bonus)
end

function Economie.slots(config: any, data: any, bonus: Bonus): number
	local slots = config.ShelfStart + data.upgrades.shelf
	if bonus.passes.shelf then
		slots += config.Passes.shelf.slots
	end
	return math.min(config.ShelfMax, slots)
end

-- Pose un jouet. Étagère pleine : il prend la place du plus faible s'il rapporte plus, sinon il est recyclé.
-- Renvoie la place prise (nil si recyclé) et le jouet recyclé (nil si aucun).
function Economie.place(config: any, data: any, bonus: Bonus, toy: any): (number?, any)
	if #data.shelf < Economie.slots(config, data, bonus) then
		table.insert(data.shelf, toy)
		return #data.shelf, nil
	end
	local worst = 1
	for i, other in data.shelf do
		if other.v < data.shelf[worst].v then
			worst = i
		end
	end
	if data.shelf[worst] and toy.v > data.shelf[worst].v then
		local old = data.shelf[worst]
		data.shelf[worst] = toy
		return worst, old
	end
	return nil, toy
end

-- Prix du prochain niveau, nil au maximum
function Economie.cost(config: any, data: any, key: string): number?
	local info = config.Upgrades[key]
	local level = data.upgrades[key]
	if level >= info.max then
		return nil
	end
	return math.floor(info.cost * info.growth ^ level + 0.5)
end

function Economie.buy(config: any, data: any, key: string): boolean
	local price = Economie.cost(config, data, key)
	if not price or data.money < price then
		return false
	end
	data.money -= price
	data.upgrades[key] += 1
	return true
end

function Economie.rebirthCost(config: any, rebirths: number): number
	local cost = config.Rebirth.cost
	local growth = config.Rebirth.growth
	for i = 1, rebirths do
		cost *= growth[math.min(i, #growth)]
	end
	return cost
end

-- Part de la jauge du rebirth. L'argent grandit de plus en plus vite : une jauge proportionnelle resterait vide presque tout du long.
function Economie.rebirthProgress(cost: number, money: number): number
	return math.clamp(money / cost, 0, 1) ^ 0.35
end

-- Remet à zéro l'argent, la presse et l'étagère. La collection, les cadeaux et les réglages restent.
function Economie.rebirth(config: any, data: any)
	data.rebirths += 1
	data.money = config.Rebirth.start
	data.shelf = {}
	for key in data.upgrades do
		data.upgrades[key] = 0
	end
end

-- Argent gagné pendant une absence
function Economie.offline(config: any, data: any, bonus: Bonus, seconds: number): number
	if seconds < config.Offline.min then
		return 0
	end
	return Economie.income(config, data, bonus) * math.min(seconds, config.Offline.max) * config.Offline.rate
end

return Economie
