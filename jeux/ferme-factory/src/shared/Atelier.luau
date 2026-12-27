-- Bâtiments qui transforment (poulailler, moulin, boulangerie, étable et pâtisserie) : remplissage, fournées et
-- courses de l'employé. Module pur : config = Config, data = sauvegarde. Le hasard est donné.
local Caisses = require("./Caisses")
local Progression = require("./Progression")
local Rarete = require("./Rarete")
local Recettes = require("./Recettes")

local Atelier = {}

local function sub(parent: any, key: string): any
	local value = parent[key]
	if not value then
		value = {}
		parent[key] = value
	end
	return value
end

-- Les tuyaux abreuvent-ils les bâtiments en ce moment ? Il faut leur rang, et de l'eau dans le réservoir.
function Atelier.piped(config: any, data: any): boolean
	return data.tankWater >= 1 and Progression.active(data, "tank", "pipes") >= config.Pipes.buildings
end

-- Remplit la réserve d'eau d'un bâtiment avec celle du réservoir. Renvoie les unités versées.
local function refill(config: any, data: any, building: string): number
	local held = data.water[building] or 0
	local units = math.min(math.max(0, config.BuildingWater - held), math.floor(data.tankWater))
	data.tankWater -= units
	data.water[building] = held + units
	Progression.addXp(config, data, "tank", units)
	return units
end

-- Verse dans le bâtiment les caisses portées qu'il accepte et l'eau du seau.
-- Renvoie le nombre d'objets et d'unités d'eau versés.
function Atelier.feed(config: any, data: any, building: string): (number, number)
	local recipe = config.Recipes[building]
	local limit = Progression.value(config, data, building, "input")
	local limits = {}
	for item in recipe.inputs do
		limits[item] = limit
	end
	local items = Caisses.pour(data.carried, sub(data.input, building), limits)
	local water = 0
	if recipe.water > 0 and not Atelier.piped(config, data) then
		local held = data.water[building] or 0
		water = math.max(0, math.min(data.can, config.BuildingWater - held))
		data.can -= water
		data.water[building] = held + water
		Progression.addXp(config, data, "tank", water)
	end
	return items, water
end

-- Avance la production de seconds secondes. Renvoie les produits sortis et ce qui l'arrête :
-- "input", "water", "full" ou nil.
function Atelier.step(config: any, data: any, building: string, seconds: number, random: () -> number): (number, string?)
	local recipe = config.Recipes[building]
	local input = sub(data.input, building)
	local output = sub(data.output, building)
	local duration = recipe.seconds / Progression.pace(config, data, building)
	local bonus = if Progression.branch(config, building, "grinder") then Progression.value(config, data, building, "grinder") else 0
	local elapsed = (data.progress[building] or 0) + seconds
	local made = 0
	while true do
		local free = Progression.outputFree(config, data, building)
		if (data.water[building] or 0) < recipe.water and Atelier.piped(config, data) then
			refill(config, data, building)
		end
		local water = data.water[building] or 0
		local ready, why = Recettes.ready(recipe, input, water, free)
		if not ready then
			-- À l'arrêt, rien ne s'accumule : la fournée suivante prendra sa durée entière
			data.progress[building] = 0
			return made, why
		end
		if elapsed < duration then
			data.progress[building] = elapsed
			return made, nil
		end
		elapsed -= duration
		local consumed = Recettes.consume(recipe, input, random)
		data.water[building] = water - recipe.water
		local count, carry = Recettes.yield(bonus, data.progress[building .. "Bonus"] or 0)
		data.progress[building .. "Bonus"] = carry
		count = math.min(count, math.floor(free))
		Caisses.add(output, recipe.output, Rarete.output(config.Transmission, consumed, random()), count)
		Progression.addXp(config, data, building, count)
		made += count
	end
end

-- Le bâtiment qui produit un article
local function maker(config: any, item: string): string?
	for source, flow in config.Flows do
		if flow.item == item then
			return flow.from or source
		end
	end
	return nil
end
Atelier.maker = maker

-- Ce qui manque quand un article n'arrive plus, dit comme pour le fermier
local LACKS = { wheat = "noWheat", flour = "noFlour", egg = "noEgg", corn = "noCorn", milk = "noMilk" }

-- La course que l'employé a à faire : un article à prendre à la sortie de qui le produit, ou "water" (l'eau du
-- réservoir). Il rapporte d'abord ce qui empêche la prochaine fournée, puis ce qui est le plus bas. Sinon nil et
-- ce qui lui manque : "noWheat", "noFlour", "noEgg", "noCorn", "noMilk", "noWater" ou nil (tout va bien).
function Atelier.errand(config: any, data: any, building: string): (string?, string?)
	local recipe = config.Recipes[building]
	local input = sub(data.input, building)
	local limit = Progression.value(config, data, building, "input")
	local best, bestFill = nil, math.huge
	local lack = nil
	-- need : pour une fournée ; une réserve qui n'en contient plus une passe devant toutes les autres
	local function consider(errand: string, held: number, need: number, full: number, available: boolean, why: string?)
		local short = held < need
		if available and held <= full / 2 then
			local fill = held / full - (if short then 1 else 0)
			if fill < bestFill then
				best, bestFill = errand, fill
			end
		elseif short and not lack then
			lack = why
		end
	end
	for _, item in config.ItemOrder do
		local need = recipe.inputs[item]
		if need then
			local source = maker(config, item) :: string
			consider(item, Caisses.count(input, item), need, limit, Caisses.count(data.output[source] or {}, item) >= 1, LACKS[item])
		end
	end
	if recipe.water > 0 and not Atelier.piped(config, data) then
		local available = data.tankWater >= 1 or data.money >= config.Field.waterPrice
		consider("water", data.water[building] or 0, recipe.water, config.BuildingWater, available, "noWater")
	end
	if best then
		return best, nil
	end
	return nil, lack
end

-- L'employé arrive avec sa course : une caisse d'un article, ou de quoi remplir la réserve d'eau
-- (l'eau pompée d'abord, puis payée). Renvoie la quantité livrée.
function Atelier.deliver(config: any, data: any, building: string, errand: string): number
	if errand ~= "water" then
		local source = maker(config, errand) :: string
		local input = sub(data.input, building)
		local room = Progression.value(config, data, building, "input") - Caisses.count(input, errand)
		local size = math.min(room, Progression.crateSize(config, data, source))
		local crate = if size >= 1 then Caisses.take(sub(data.output, source), { errand }, size) else nil
		if not crate then
			return 0
		end
		Caisses.add(input, crate.item, crate.rarity, crate.n)
		return crate.n
	end
	local pumped = refill(config, data, building)
	local space = math.max(0, config.BuildingWater - data.water[building])
	local paid = math.min(space, math.floor(data.money / config.Field.waterPrice + 1e-6))
	data.money = math.max(0, data.money - paid * config.Field.waterPrice)
	data.water[building] += paid
	Progression.addXp(config, data, "tank", paid)
	return pumped + paid
end

return Atelier
