-- Production pendant l'absence du joueur : chaque bâtiment automatisé tourne jusqu'à ce que son
-- tampon de sortie soit plein, qu'il lui manque quelque chose, ou que le plafond de durée soit atteint.
-- Module pur.
local Caisses = require("./Caisses")
local Progression = require("./Progression")
local Rarete = require("./Rarete")
local Recettes = require("./Recettes")

local HorsLigne = {}

local function stock(parent: any, key: string): any
	parent[key] = parent[key] or {}
	return parent[key]
end

local function produce(config: any, data: any, produced: any, building: string, item: string, rarity: number, n: number)
	Caisses.add(stock(data.output, building), item, rarity, n)
	Progression.addXp(config, data, building, n)
	produced[item] = (produced[item] or 0) + n
end

local function field(config: any, data: any, seconds: number, produced: any, random: () -> number)
	if not data.owned.farmer then
		return
	end
	local tiles, cycle = Progression.farmCycle(config, data)
	-- Sans tuyaux, il arrose avec ce qui reste dans le seau du joueur
	local dry = Progression.value(config, data, "tank", "pipes") <= 0
	local seeds = data.seeds
	for _ = 1, math.floor(seconds / cycle * tiles) do
		local left = seeds[1] + seeds[2] + seeds[3]
		if left <= 0 or (dry and data.can < 1) or Progression.outputFree(config, data, "field") < 1 then
			break
		end
		if dry then
			data.can -= 1
		end
		Progression.addXp(config, data, "tank", 1)
		local seed = Rarete.pick(seeds, random())
		seeds[seed] -= 1
		local consumed = { 0, 0, 0 }
		consumed[seed] = 1
		produce(config, data, produced, "field", "wheat", Rarete.output(config.Transmission, consumed, random()), 1)
	end
end

local function workshop(config: any, data: any, building: string, employee: string, seconds: number, produced: any, random: () -> number)
	if not data.owned[building] or not data.owned[employee] then
		return
	end
	local recipe = config.Recipes[building]
	local speed = Progression.value(config, data, building, "speed")
	local ovens = if Progression.branch(config, building, "ovens") then Progression.value(config, data, building, "ovens") else 1
	local bonus = if Progression.branch(config, building, "grinder") then Progression.value(config, data, building, "grinder") else 0
	local batches = math.floor(seconds / (recipe.seconds / speed)) * ovens
	local input = stock(data.input, building)
	-- Avec le forage ou les tuyaux, le bâtiment ne manque pas d'eau
	local endless = Progression.value(config, data, "tank", "drill") > 0 or Progression.value(config, data, "tank", "pipes") >= 2
	local carry = data.progress[building .. "Bonus"] or 0
	for _ = 1, batches do
		local water = if endless then math.huge else (data.water[building] or 0)
		local free = Progression.outputFree(config, data, building)
		if not Recettes.ready(recipe, input, water, free) then
			break
		end
		local consumed = Recettes.consume(recipe, input, random)
		if endless then
			Progression.addXp(config, data, "tank", recipe.water)
		else
			data.water[building] = water - recipe.water
		end
		local count
		count, carry = Recettes.yield(bonus, carry)
		count = math.min(count, free)
		produce(config, data, produced, building, recipe.output, Rarete.output(config.Transmission, consumed, random()), count)
	end
	data.progress[building .. "Bonus"] = carry
end

-- Fait tourner la ferme pendant seconds secondes. Renvoie { [item] = quantité produite }.
function HorsLigne.run(config: any, data: any, seconds: number, random: () -> number): { [string]: number }
	local produced = {}
	if seconds < config.Offline.minSeconds then
		return produced
	end
	seconds = math.min(seconds, config.Offline.maxSeconds)
	field(config, data, seconds, produced, random)
	workshop(config, data, "coop", "keeper", seconds, produced, random)
	workshop(config, data, "mill", "artisan", seconds, produced, random)
	workshop(config, data, "bakery", "baker", seconds, produced, random)
	return produced
end

return HorsLigne
