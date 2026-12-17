-- Ce que le joueur fait de ses mains : travailler le champ, remplir son seau, porter des caisses.
-- Module pur : config = Config, data = sauvegarde. L'heure et le hasard sont donnés par l'appelant.
local Caisses = require("./Caisses")
local Champ = require("./Champ")
local Progression = require("./Progression")
local Rarete = require("./Rarete")

local Travail = {}

-- Les cases de la barre d'inventaire, dans l'ordre
Travail.TOOLS = { "hoe", "seed", "can" }

-- Houe et seau du personnage (rangs « tools » et « bucket ») : hoe, pour, can
function Travail.tools(config: any, data: any): any
	local hoe = config.Tools[Progression.value(config, data, "player", "tools")]
	local bucket = config.Buckets[Progression.value(config, data, "player", "bucket")]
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
		local plot = data.plots[p]
		if not plot then
			data.plots[p] = Champ.newPlot(config.Field.size)
		elseif #plot ~= config.Field.size ^ 2 then
			data.plots[p] = Champ.resize(plot, config.Field.size)
		end
	end
end

-- Arrose une case. Chaque unité d'eau utilisée fait progresser le réservoir.
local function water(config: any, data: any, cell: any, now: number): boolean
	if not Champ.water(cell, now, config.Field.drySlowdown) then
		return false
	end
	Progression.addXp(config, data, "tank", 1)
	return true
end

-- Récolte une case mûre dans la sortie du champ. Renvoie la rareté du blé, ou nil s'il n'y a plus de place.
local function harvest(config: any, data: any, cell: any, now: number, random: () -> number): number?
	if Progression.outputFree(config, data, "field") < 1 then
		return nil
	end
	local consumed = { 0, 0, 0 }
	consumed[Champ.harvest(cell, now) :: number] = 1
	local rarity = Rarete.output(config.Transmission, consumed, random())
	Caisses.add(Travail.stock(data, "field"), "wheat", rarity, 1)
	Progression.addXp(config, data, "field", 1)
	return rarity
end

-- Plante la graine choisie dans une case labourée. Renvoie false s'il n'y a plus de graines.
local function plant(config: any, data: any, cell: any, now: number): boolean
	local rarity = Travail.seedRarity(data)
	if not rarity then
		return false
	end
	local grow = config.Field.growSeconds / Progression.value(config, data, "field", "speed")
	Champ.plant(cell, rarity, now, grow, config.Field.drySlowdown)
	if Progression.value(config, data, "tank", "pipes") > 0 then
		water(config, data, cell, now)
	end
	data.seeds[rarity] -= 1
	data.seedChoice = Travail.seedRarity(data) or data.seedChoice
	return true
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
		result.harvested = harvest(config, data, cell, now, random)
		if not result.harvested then
			result.reason = "full"
			return result
		end
		table.insert(result.cells, index)
	elseif action == "hoe" then
		for _, i in Champ.area(index, size, tools.hoe) do
			if Champ.hoe(plot[i]) then
				table.insert(result.cells, i)
			end
		end
	elseif action == "plant" then
		if not plant(config, data, cell, now) then
			result.reason = "noSeed"
			return result
		end
		table.insert(result.cells, index)
	elseif action == "water" then
		if data.can < 1 then
			result.reason = "noWater"
			return result
		end
		for _, i in Champ.area(index, size, tools.pour) do
			if data.can >= 1 and water(config, data, plot[i], now) then
				data.can -= 1
				table.insert(result.cells, i)
			end
		end
	end
	return result
end

-- Le fermier choisit son prochain geste, comme un joueur : il récolte s'il reste de la place,
-- arrose s'il y a de l'eau dans le seau du joueur, plante et laboure s'il reste des graines.
-- current : parcelle où il se trouve ; last : son dernier geste.
-- Renvoie { p, index, action }, ou nil et ce qui le bloque : "full", "noSeed", "noWater" ou nil
-- (il attend que le blé pousse).
function Travail.farmerTask(config: any, data: any, now: number, current: number?, last: any): (any, string?)
	local dry = Progression.value(config, data, "tank", "pipes") <= 0
	local can = {
		harvest = Progression.outputFree(config, data, "field") >= 1,
		water = dry and data.can >= 1,
		plant = Travail.seedCount(data) > 0,
	}
	-- Un geste large demande des rangs préparés d'avance : il travaille par bandes de la plus grande largeur
	local band = 1
	for action in config.Workers.farmer.zones do
		band = math.max(band, Progression.farmerZone(config, data, action))
	end
	local p, index, action = Champ.nextTask(data.plots, now, can, current, last, band)
	if p then
		return { p = p, index = index, action = action }, nil
	end
	-- Le plus pressé d'abord : la place, puis l'eau, puis les graines
	local lacks = { full = false, noWater = false, noSeed = false }
	for _, plot in data.plots do
		for _, cell in plot do
			if not can.harvest and Champ.isRipe(cell, now) then
				lacks.full = true
			elseif dry and not can.water and Champ.needsWater(cell, now) then
				lacks.noWater = true
			elseif not can.plant and cell.s ~= Champ.PLANTED then
				lacks.noSeed = true
			end
		end
	end
	return nil, if lacks.full then "full" elseif lacks.noWater then "noWater" elseif lacks.noSeed then "noSeed" else nil
end

-- Cases que couvre un geste du fermier
function Travail.farmerCells(config: any, data: any, task: any): { number }
	return Champ.block(task.index, config.Field.size, Progression.farmerZone(config, data, task.action))
end

-- Le fermier fait le geste choisi, avec sa propre largeur de travail (branches farmer…) et non celle des
-- outils du joueur. L'eau vient du seau du joueur.
-- Renvoie { cells = cases modifiées, harvests = { { index, rareté } }, reason = ce qui l'a arrêté ou nil }.
function Travail.farmerWork(config: any, data: any, task: any, now: number, random: () -> number): any
	local result: any = { cells = {} :: { number }, harvests = {} :: { any } }
	local plot = data.plots[task.p]
	if not plot then
		return result
	end
	for _, i in Travail.farmerCells(config, data, task) do
		local cell = plot[i]
		local done = false
		if task.action == "harvest" and Champ.isRipe(cell, now) then
			local rarity = harvest(config, data, cell, now, random)
			if not rarity then
				result.reason = "full"
				break
			end
			table.insert(result.harvests, { index = i, rarity = rarity })
			done = true
		elseif task.action == "plant" and cell.s == Champ.TILLED then
			if not plant(config, data, cell, now) then
				result.reason = "noSeed"
				break
			end
			done = true
		elseif task.action == "water" and Champ.needsWater(cell, now) then
			if data.can < 1 then
				result.reason = "noWater"
				break
			end
			data.can -= 1
			done = water(config, data, cell, now)
		elseif task.action == "hoe" then
			done = Champ.hoe(cell)
		end
		if done then
			table.insert(result.cells, i)
		end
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
			water(config, data, cell, now)
		end
	end
end

-- Remplit le seau au réservoir (l'XP vient quand l'eau sert). L'eau pompée par le forage est gratuite ; quand il n'y en a pas,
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

-- Comme takeCrate mais, sur un véhicule, charge d'un coup tout ce qui tient dessus. Renvoie le nombre de caisses.
function Travail.takeCrates(config: any, data: any, building: string, wanted: any?): number
	local taken = 0
	while Travail.takeCrate(config, data, building, if taken == 0 then wanted else nil) do
		taken += 1
		if data.vehicle == "" then
			break
		end
	end
	return taken
end

-- En descendant du véhicule (à appeler avant de vider data.vehicle), les caisses restent sur ses porte-caisses.
-- Le joueur garde la sienne dans les bras à pied, ou si le véhicule n'a pas de porte-caisses (arms).
function Travail.unload(config: any, data: any)
	local vehicle = config.Vehicles[data.vehicle]
	local kept = if vehicle and not vehicle.arms then 0 else config.HandSlots
	while #data.carried > kept do
		table.insert(data.cargo, 1, table.remove(data.carried))
	end
end

-- En montant, il reprend ce qui était resté sur le véhicule. Renvoie false, sans rien changer, s'il n'y a pas
-- la place pour tout.
function Travail.load(config: any, data: any): boolean
	if #data.carried + #data.cargo > config.Vehicles[Progression.bestVehicle(config, data)].slots then
		return false
	end
	-- Celles du véhicule d'abord : elles gardent leur place
	for i, crate in data.cargo do
		table.insert(data.carried, i, crate)
	end
	data.cargo = {}
	return true
end

-- Repose la dernière caisse portée à la sortie du bâtiment qui l'a produite, autant qu'il y a de place.
-- item : ce que ce bâtiment produit.
function Travail.putBack(config: any, data: any, building: string, item: string): boolean
	local crate = data.carried[#data.carried]
	if not crate or crate.item ~= item then
		return false
	end
	local stock = Travail.stock(data, building)
	local room = Caisses.room(stock, item, crate.rarity, Progression.crateSize(config, data, building), Progression.value(config, data, building, "output"))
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
