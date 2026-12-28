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
	local slots = config.ShelfStart + data.upgrades.shelf + data.shelfMissions
	if bonus.passes.shelf then
		slots += config.Passes.shelf.slots
	end
	return math.min(config.ShelfMax, slots)
end

-- Places des jouets de l'étagère identiques à celui-ci, qui pourraient fusionner avec lui
function Economie.twins(config: any, data: any, toy: any): { number }
	local found = {}
	if toy.r > config.MaxRarity or not (toy.flat or config.Fusion.next[toy.s or "none"]) then
		return found
	end
	for i, other in data.shelf do
		if other.f == toy.f and other.r == toy.r and other.s == toy.s and (other.flat == true) == (toy.flat == true) then
			table.insert(found, i)
		end
	end
	return found
end

-- Avec ce jouet, l'étagère en aurait-elle assez pour une fusion ?
function Economie.fuses(config: any, data: any, toy: any): boolean
	return #Economie.twins(config, data, toy) >= config.Fusion.count - 1
end

-- Fusionne ce jouet avec ses jumeaux de l'étagère, tant que c'est possible. Renvoie le jouet obtenu, nil sans fusion.
local function fuse(config: any, data: any, toy: any): any
	local result = nil
	while true do
		local twins = Economie.twins(config, data, toy)
		if #twins < config.Fusion.count - 1 then
			return result
		end
		local total = toy.v
		-- Du dernier au premier : le bout de l'étagère vient boucher chaque trou
		for n = config.Fusion.count - 1, 1, -1 do
			local i = twins[n]
			total += data.shelf[i].v
			data.shelf[i] = data.shelf[#data.shelf]
			table.remove(data.shelf)
		end
		-- Trois crêpes redeviennent un jouet ; trois jouets passent à la version suivante
		toy = { f = toy.f, r = toy.r, v = total * config.Fusion.bonus, k = toy.k, s = if toy.flat then toy.s else config.Fusion.next[toy.s or "none"] }
		result = toy
	end
end

-- Pose un jouet, après l'avoir fusionné s'il le peut. Étagère pleine : il prend la place du plus faible s'il rapporte plus, sinon il est recyclé.
-- Renvoie la place prise (nil si recyclé), le jouet recyclé (nil si aucun) et le jouet né d'une fusion (nil si aucune).
function Economie.place(config: any, data: any, bonus: Bonus, toy: any): (number?, any, any)
	local fused = fuse(config, data, toy)
	if fused then
		table.insert(data.shelf, fused)
		return #data.shelf, nil, fused
	end
	if #data.shelf < Economie.slots(config, data, bonus) then
		table.insert(data.shelf, toy)
		return #data.shelf, nil, nil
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
		return worst, old, nil
	end
	return nil, toy, nil
end

-- Niveau le plus haut permis par les rebirths déjà faits
function Economie.cap(config: any, data: any, key: string): number
	local info = config.Upgrades[key]
	return math.min(info.max, info.gate[1] + info.gate[2] * data.rebirths)
end

-- Rebirth qui débloque le prochain niveau ; nil si rien ne bloque, ou si le niveau maximal est atteint
function Economie.lock(config: any, data: any, key: string): number?
	local info = config.Upgrades[key]
	local level = data.upgrades[key]
	if level >= info.max or level < Economie.cap(config, data, key) then
		return nil
	end
	return math.ceil((level + 1 - info.gate[1]) / info.gate[2])
end

-- Prix du prochain niveau, nil au maximum ou s'il faut un rebirth de plus
function Economie.cost(config: any, data: any, key: string): number?
	local info = config.Upgrades[key]
	local level = data.upgrades[key]
	if level >= Economie.cap(config, data, key) then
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

-- Argent gagné pendant une absence. Plafonné : revenir ne doit pas payer un rebirth à soi seul.
function Economie.offline(config: any, data: any, bonus: Bonus, seconds: number): number
	if seconds < config.Offline.min then
		return 0
	end
	local gain = Economie.income(config, data, bonus) * math.min(seconds, config.Offline.max) * config.Offline.rate
	return math.min(gain, Economie.rebirthCost(config, data.rebirths) * config.Offline.share)
end

return Economie
