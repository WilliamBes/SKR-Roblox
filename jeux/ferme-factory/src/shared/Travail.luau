-- Ce que le joueur fait de ses mains : travailler le champ, remplir son seau, porter des caisses.
-- Module pur : config = Config, data = sauvegarde. L'heure et le hasard sont donnés par l'appelant.
local Caisses = require("./Caisses")
local Champ = require("./Champ")
local Progression = require("./Progression")
local Rarete = require("./Rarete")

local Travail = {}

-- Les cases de la barre d'inventaire, dans l'ordre
Travail.TOOLS = { "hoe", "seed", "can" }

-- Houe (rang « tools » du champ) et seau (rang « bucket » du réservoir) : hoe, pour, can
function Travail.tools(config: any, data: any): any
	local hoe = config.Tools[Progression.value(config, data, "field", "tools")]
	local bucket = config.Buckets[Progression.value(config, data, "tank", "bucket")]
	return { hoe = hoe.hoe, pour = bucket.pour, can = bucket.can }
end

-- Stock de sortie d'un bâtiment, créé au besoin
function Travail.stock(data: any, building: string): any
	local stock = data.output[building]
	if not stock then
		stock = {}
		data.output[building] = stock
	end
	return stock
end

function Travail.seedCount(data: any): number
	local total = 0
	for _, n in data.seeds do
		total += n
	end
	return total
end

-- Rareté de la prochaine graine plantée : celle choisie, sinon la première qui reste
function Travail.seedRarity(data: any): number?
	if (data.seeds[data.seedChoice] or 0) > 0 then
		return data.seedChoice
	end
	for rarity, n in data.seeds do
		if n > 0 then
			return rarity
		end
	end
	return nil
end

function Travail.chooseSeed(data: any, rarity: number): boolean
	if (data.seeds[rarity] or 0) <= 0 then
		return false
	end
	data.seedChoice = rarity
	return true
end

-- Le sac offert à la première arrivée, avec un seau plein. Renvoie false s'il a déjà été donné.
function Travail.starterBag(config: any, data: any, random: () -> number): boolean
	if data.started then
		return false
	end
	data.started = true
	for _, rarity in Rarete.openBag(config.SeedOdds, config.StartSeeds, random) do
		data.seeds[rarity] += 1
	end
	data.can = Travail.tools(config, data).can
	return true
end

-- Crée les parcelles que le joueur possède et qui n'existent pas encore
function Travail.ensurePlots(config: any, data: any)
	for p = 1, Progression.value(config, data, "field", "plots") do
		if not data.plots[p] then
			data.plots[p] = Champ.newPlot(config.Field.size)
		end
	end
end

-- Un geste sur la case index de la parcelle p, avec l'outil en main.
-- Renvoie { cells = cases modifiées, harvested = rareté récoltée ou nil,
-- reason = nil, "full" (plus de place pour le blé), "noSeed" ou "noWater" }.
function Travail.work(config: any, data: any, tool: string, p: number, index: number, now: number, random: () -> number): any
	local result: any = { cells = {} :: { number } }
	local plot = data.plots[p]
	local cell = plot and plot[index]
	if not cell then
		return result
	end
	local action = Champ.action(cell, tool, now)
	local size = config.Field.size
	local tools = Travail.tools(config, data)
	if action == "harvest" then
		local stock = Travail.stock(data, "field")
		if Caisses.count(stock) >= Progression.value(config, data, "field", "output") then
			result.reason = "full"
			return result
		end
		local consumed = { 0, 0, 0 }
		consumed[Champ.harvest(cell, now) :: number] = 1
		local rarity = Rarete.output(config.Transmission, consumed, random())
		Caisses.add(stock, "wheat", rarity, 1)
		Progression.addXp(config, data, "field", 1)
		result.harvested = rarity
		table.insert(result.cells, index)
	elseif action == "hoe" then
		for _, i in Champ.area(index, size, tools.hoe) do
			if Champ.hoe(plot[i]) then
				table.insert(result.cells, i)
			end
		end
	elseif action == "plant" then
		local rarity = Travail.seedRarity(data)
		if not rarity then
			result.reason = "noSeed"
			return result
		end
		local grow = config.Field.growSeconds / Progression.value(config, data, "field", "speed")
		Champ.plant(cell, rarity, now, grow, config.Field.drySlowdown)
		if Progression.value(config, data, "tank", "pipes") > 0 then
			Champ.water(cell, now, config.Field.drySlowdown)
		end
		data.seeds[rarity] -= 1
		data.seedChoice = Travail.seedRarity(data) or data.seedChoice
		table.insert(result.cells, index)
	elseif action == "water" then
		if data.can < 1 then
			result.reason = "noWater"
			return result
		end
		for _, i in Champ.area(index, size, tools.pour) do
			if data.can >= 1 and Champ.water(plot[i], now, config.Field.drySlowdown) then
				data.can -= 1
				table.insert(result.cells, i)
			end
		end
	end
	return result
end

-- Le fermier choisit son prochain geste, comme un joueur : il récolte s'il reste de la place,
-- arrose s'il peut avoir de l'eau, plante et laboure s'il reste des graines.
-- current : parcelle où il se trouve ; last : son dernier geste.
-- Renvoie { p, index, action }, ou nil et ce qui le bloque : "full", "noSeed", "noWater" ou nil
-- (il attend que le blé pousse).
function Travail.farmerTask(config: any, data: any, now: number, current: number?, last: any): (any, string?)
	local can = {
		harvest = Caisses.count(Travail.stock(data, "field")) < Progression.value(config, data, "field", "output"),
		water = Progression.value(config, data, "tank", "pipes") <= 0 and (data.tankWater >= 1 or data.money >= config.Field.waterPrice),
		plant = Travail.seedCount(data) > 0,
	}
	local p, index, action = Champ.nextTask(data.plots, now, can, current, last)
	if p then
		return { p = p, index = index, action = action }, nil
	end
	for _, plot in data.plots do
		for _, cell in plot do
			if not can.harvest and Champ.isRipe(cell, now) then
				return nil, "full"
			elseif not can.plant and cell.s ~= Champ.PLANTED then
				return nil, "noSeed"
			elseif not can.water and Champ.needsWater(cell, now) and Progression.value(config, data, "tank", "pipes") <= 0 then
				return nil, "noWater"
			end
		end
	end
	return nil, nil
end

-- Le fermier fait le geste choisi. Il a son propre arrosoir, rempli au réservoir aux mêmes
-- conditions que le seau du joueur. Renvoie le même résultat que Travail.work.
function Travail.farmerWork(config: any, data: any, task: any, now: number, random: () -> number): any
	if task.action ~= "water" then
		local tool = if task.action == "plant" then "seed" else "hoe"
		return Travail.work(config, data, tool, task.p, task.index, now, random)
	end
	local result: any = { cells = {} :: { number } }
	local plot = data.plots[task.p]
	for _, i in Champ.area(task.index, config.Field.size, Travail.tools(config, data).pour) do
		if not plot or not Champ.needsWater(plot[i], now) then
			continue
		end
		if data.tankWater >= 1 then
			data.tankWater -= 1
		elseif data.money >= config.Field.waterPrice then
			data.money -= config.Field.waterPrice
		else
			result.reason = "noWater"
			break
		end
		Champ.water(plot[i], now, config.Field.drySlowdown)
		Progression.addXp(config, data, "tank", 1)
		table.insert(result.cells, i)
	end
	return result
end

-- Le forage pompe de l'eau dans le réservoir, jusqu'à sa capacité
function Travail.pump(config: any, data: any, seconds: number)
	local rate = Progression.value(config, data, "tank", "drill")
	if rate > 0 then
		data.tankWater = math.min(Progression.value(config, data, "tank", "capacity"), data.tankWater + rate * seconds)
	end
end

-- Les tuyaux arrosent tout ce qui est planté et encore sec
function Travail.irrigate(config: any, data: any, now: number)
	if Progression.value(config, data, "tank", "pipes") <= 0 then
		return
	end
	for _, plot in data.plots do
		for _, cell in plot do
			Champ.water(cell, now, config.Field.drySlowdown)
		end
	end
end

-- Remplit le seau au réservoir. L'eau pompée par le forage est gratuite ; quand il n'y en a pas,
-- l'eau est payante et on prend ce qu'on peut payer.
-- Renvoie les unités ajoutées, le prix payé, et "full" ou "money" quand rien n'a été ajouté.
function Travail.fillCan(config: any, data: any): (number, number, string?)
	local space = Travail.tools(config, data).can - data.can
	if space <= 0 then
		return 0, 0, "full"
	end
	local units = math.min(space, math.floor(data.tankWater))
	local paid = 0
	if units > 0 then
		data.tankWater -= units
	else
		units = math.min(space, math.floor(data.money / config.Field.waterPrice + 1e-6))
		if units <= 0 then
			return 0, 0, "money"
		end
		paid = units * config.Field.waterPrice
		data.money = math.max(0, data.money - paid)
	end
	data.can += units
	Progression.addXp(config, data, "tank", units)
	return units, paid, nil
end

-- Prend dans les bras une caisse à la sortie d'un bâtiment : wanted, une de celles de Caisses.list, ou
-- sans elle la plus remplie.
-- Renvoie la caisse, ou nil avec "hands" (bras pleins) ou "empty" (rien à prendre).
function Travail.takeCrate(config: any, data: any, building: string, wanted: any?): (any, string?)
	if #data.carried >= Progression.carrySlots(config, data) then
		return nil, "hands"
	end
	local stock = Travail.stock(data, building)
	local size = Progression.crateSize(config, data, building)
	local crate = nil
	if wanted then
		local n = Caisses.remove(stock, wanted.item, wanted.rarity, math.min(wanted.n, size))
		crate = if n > 0 then { item = wanted.item, rarity = wanted.rarity, n = n, cap = size } else nil
	end
	crate = crate or Caisses.take(stock, config.ItemOrder, size)
	if not crate then
		return nil, "empty"
	end
	table.insert(data.carried, crate)
	return crate, nil
end

-- Repose la dernière caisse portée à la sortie du bâtiment qui l'a produite, autant qu'il y a de place.
-- item : ce que ce bâtiment produit.
function Travail.putBack(config: any, data: any, building: string, item: string): boolean
	local crate = data.carried[#data.carried]
	if not crate or crate.item ~= item then
		return false
	end
	local stock = Travail.stock(data, building)
	local room = Progression.value(config, data, building, "output") - Caisses.count(stock)
	local n = math.min(crate.n, room)
	if n <= 0 then
		return false
	end
	Caisses.add(stock, crate.item, crate.rarity, n)
	crate.n -= n
	if crate.n <= 0 then
		table.remove(data.carried)
	end
	return true
end

return Travail
