-- Ce que le joueur fait de ses mains : travailler le champ, remplir son seau, porter des caisses.
-- Module pur : config = Config, data = sauvegarde. L'heure et le hasard sont donnés par l'appelant.
local Caisses = require("./Caisses")
local Champ = require("./Champ")
local Garage = require("./Garage")
local Progression = require("./Progression")
local Rarete = require("./Rarete")
local Semences = require("./Semences")

local Travail = {}

-- Les cases de la barre d'inventaire, dans l'ordre
Travail.TOOLS = { "hoe", "seed", "can" }

-- L'outil qui convient : celui en main tant qu'il sert autour du joueur, sinon celui qui a le plus à y faire, sinon celui qui
-- servirait s'il n'était pas vide (le serveur dit alors ce qui manque). nil : rien à faire ici.
-- work : combien de cases attendent chaque outil ; ready : ceux qui ont de quoi servir (des graines, de l'eau)
function Travail.bestTool(held: string, work: { [string]: number }, ready: { [string]: boolean }): string?
	if (work[held] or 0) > 0 and ready[held] then
		return held
	end
	local best, most = nil, 0
	for _, usable in { true, false } do
		for _, tool in Travail.TOOLS do
			local n = work[tool] or 0
			if n > most and (ready[tool] == true) == usable then
				best, most = tool, n
			end
		end
		if best then
			return best
		end
	end
	return nil
end

-- Outils du personnage : côté de la zone labourée (hoe), semée (seed), arrosée (pour) et récoltée (sickle) d'un
-- geste, et contenance du seau (can)
function Travail.tools(config: any, data: any): any
	return {
		hoe = Progression.value(config, data, "player", "tools"),
		seed = Progression.value(config, data, "player", "seeder"),
		sickle = Progression.value(config, data, "player", "sickle"),
		pour = Progression.value(config, data, "player", "pour"),
		can = Progression.value(config, data, "player", "bucket"),
	}
end

-- Le joueur a repris un seau trop petit pour l'eau qu'il portait : le trop-plein retourne au réservoir, tant qu'il y a de la
-- place
function Travail.spill(config: any, data: any)
	local extra = data.can - Travail.tools(config, data).can
	if extra > 0 then
		data.can -= extra
		data.tankWater += math.clamp(Progression.value(config, data, "tank", "capacity") - data.tankWater, 0, extra)
	end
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

-- Graines d'une culture, ou de toutes sans précision
function Travail.seedCount(data: any, crop: string?): number
	local total = 0
	if not crop then
		total = Travail.seedCount(data, Semences.FIRST)
		for other in data.cropSeeds do
			total += Travail.seedCount(data, other)
		end
		return total
	end
	for _, n in Semences.stock(data, crop) do
		total += n
	end
	return total
end

-- Rareté de la prochaine graine plantée : celle choisie par le joueur, sinon la plus rare qui reste
function Travail.seedRarity(data: any, crop: string): number?
	local seeds = Semences.stock(data, crop)
	if (seeds[data.seedChoice] or 0) > 0 then
		return data.seedChoice
	end
	for rarity = #seeds, 1, -1 do
		if seeds[rarity] > 0 then
			return rarity
		end
	end
	return nil
end

-- Le joueur choisit la rareté à planter, parmi les graines de cette culture. La choisir une seconde fois annule : les plus rares repassent d'abord.
function Travail.chooseSeed(data: any, rarity: number, crop: string): boolean
	if (Semences.stock(data, crop)[rarity] or 0) <= 0 then
		return false
	end
	data.seedChoice = if data.seedChoice == rarity then 0 else rarity
	return true
end

-- Parcelles que les tuyaux arrosent en ce moment, de la première à celle-ci : aucune si le réservoir est vide
function Travail.piped(config: any, data: any): number
	return if data.tankWater >= 1 then Progression.value(config, data, "tank", "pipes") else 0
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
	Semences.ensure(data)
end

-- Les parcelles en service. Les autres attendent telles quelles, si le joueur est revenu à un champ plus petit.
function Travail.plots(config: any, data: any): { { any } }
	return table.move(data.plots, 1, math.min(#data.plots, Progression.value(config, data, "field", "plots")), 1, {})
end

-- Arrose une case. Chaque unité d'eau utilisée fait progresser le réservoir.
local function water(config: any, data: any, cell: any, now: number): boolean
	if not Champ.water(cell, now, config.Field.drySlowdown) then
		return false
	end
	Progression.addXp(config, data, "tank", 1)
	return true
end

-- Les tuyaux arrosent une case avec l'eau du réservoir
local function pipe(config: any, data: any, cell: any, now: number): boolean
	if data.tankWater < 1 or not water(config, data, cell, now) then
		return false
	end
	data.tankWater -= 1
	return true
end

-- Range à la sortie du champ ce que donne un plant né d'une graine de rareté seed : un blé ou un maïs, ou deux avec la chance de la
-- branche « yield », s'il y a la place. À n'appeler que s'il en reste pour un. Renvoie leur rareté et leur nombre.
function Travail.reap(config: any, data: any, crop: string, seed: number, random: () -> number): (number, number)
	local consumed = { 0, 0, 0 }
	consumed[seed] = 1
	local rarity = Rarete.output(config.Transmission, consumed, random())
	local luck = Progression.value(config, data, "field", "yield")
	local n = if luck > 0 and random() < luck and Progression.outputFree(config, data, "field", crop) >= 2 then 2 else 1
	Caisses.add(Travail.stock(data, "field"), crop, rarity, n)
	Progression.addXp(config, data, "field", n)
	return rarity, n
end

-- Récolte la case mûre index dans la sortie du champ. Renvoie ce qu'elle a donné, ou nil s'il n'y a plus de place.
local function harvest(config: any, data: any, cell: any, index: number, now: number, random: () -> number): any
	local crop = cell.c or Semences.FIRST
	if Progression.outputFree(config, data, "field", crop) < 1 then
		return nil
	end
	local rarity, n = Travail.reap(config, data, crop, Champ.harvest(cell, now) :: number, random)
	return { index = index, item = crop, rarity = rarity, n = n }
end

-- Plante dans une case labourée de la parcelle p. Renvoie false s'il n'y a plus de graines de sa culture.
local function plant(config: any, data: any, p: number, cell: any, now: number): boolean
	local crop = Semences.crop(config, data, p)
	local seeds = Semences.stock(data, crop)
	local rarity = Travail.seedRarity(data, crop)
	if not rarity then
		return false
	end
	local grow = Progression.growSeconds(config, data) * config.Crops[crop].grow
	Champ.plant(cell, rarity, now, grow, config.Field.drySlowdown, if crop ~= Semences.FIRST then crop else nil)
	seeds[rarity] -= 1
	if data.seedChoice == rarity and seeds[rarity] <= 0 then
		data.seedChoice = 0 -- plus aucune de celles qu'il voulait
	end
	if p <= Travail.piped(config, data) then
		pipe(config, data, cell, now)
	end
	return true
end

-- La récolte dorée : par chance, un geste du joueur rapporte times fois plus, de la rareté de chaque case, tant qu'il
-- y a la place. Le hasard se tire par geste : la surprise reste aussi rare avec une grande faucille. Renvoie le total, ou nil.
local function gild(config: any, data: any, harvests: { any }, random: () -> number): number?
	local golden = config.Field.golden
	if #harvests == 0 or random() < 1 - golden.chance then
		return nil
	end
	local total, extra = 0, 0
	for _, one in harvests do
		local more = math.clamp(one.n * (golden.times - 1), 0, math.floor(Progression.outputFree(config, data, "field", one.item)))
		if more > 0 then
			Caisses.add(Travail.stock(data, "field"), one.item, one.rarity, more)
			one.n += more
			extra += more
		end
		total += one.n
	end
	if extra == 0 then
		return nil -- plus de place : pas de fête pour rien
	end
	Progression.addXp(config, data, "field", extra)
	return total
end

-- Un geste sur la case index de la parcelle p, avec l'outil en main.
-- Renvoie { cells = cases modifiées, harvests = { { index, item, rarity, n } }, golden = le total d'une récolte dorée,
-- piped = les tuyaux ont arrosé aussitôt,
-- reason = nil, "full" (plus de place pour la récolte), "noSeed" ou "noWater" }.
function Travail.work(config: any, data: any, tool: string, p: number, index: number, now: number, random: () -> number): any
	local result: any = { cells = {} :: { number }, harvests = {} :: { any } }
	local plot = data.plots[p]
	local cell = plot and plot[index]
	if not cell then
		return result
	end
	local action = Champ.action(cell, tool, now)
	local size = config.Field.size
	local tools = Travail.tools(config, data)
	if action == "harvest" then
		for _, i in Champ.area(index, size, tools.sickle) do
			if Champ.isRipe(plot[i], now) then
				local got = harvest(config, data, plot[i], i, now, random)
				if not got then
					result.reason = "full"
					break
				end
				table.insert(result.harvests, got)
				table.insert(result.cells, i)
			end
		end
		result.golden = gild(config, data, result.harvests, random)
	elseif action == "hoe" then
		for _, i in Champ.area(index, size, tools.hoe) do
			if Champ.hoe(plot[i]) then
				table.insert(result.cells, i)
			end
		end
	elseif action == "plant" then
		for _, i in Champ.area(index, size, tools.seed) do
			if plot[i].s == Champ.TILLED then
				if not plant(config, data, p, plot[i], now) then
					result.reason = "noSeed"
					break
				end
				table.insert(result.cells, i)
				result.piped = result.piped or plot[i].w
			end
		end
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
-- (il attend que ses plants poussent).
function Travail.farmerTask(config: any, data: any, now: number, current: number?, last: any): (any, string?)
	-- Chaque culture a ses graines, et sa caisse entamée à la sortie
	local room, seeded = {}, {}
	for _, crop in config.CropOrder do
		room[crop] = Progression.outputFree(config, data, "field", crop) >= 1
		seeded[crop] = Travail.seedCount(data, crop) > 0
	end
	local function refuses(cell: any, p: number, action: string): boolean
		if action == "harvest" then
			return not room[cell.c or Semences.FIRST]
		end
		return action ~= "water" and not seeded[Semences.crop(config, data, p)]
	end
	local can = { harvest = true, water = data.can >= 1, plant = true, refuses = refuses, piped = Travail.piped(config, data) }
	-- Un geste large demande des rangs préparés d'avance : il travaille par bandes de la plus grande largeur
	local band = 1
	for action in config.Workers.farmer.zones do
		band = math.max(band, Progression.farmerZone(config, data, action))
	end
	local plots = Travail.plots(config, data)
	local p, index, action = Champ.nextTask(plots, now, can, current, last, band)
	if p then
		return { p = p, index = index, action = action }, nil
	end
	-- Le plus pressé d'abord : la place, puis l'eau, puis les graines
	local lacks = { full = false, noWater = false, noSeed = false }
	for number, plot in plots do
		for _, cell in plot do
			if Champ.isRipe(cell, now) and refuses(cell, number, "harvest") then
				lacks.full = true
			elseif number > can.piped and not can.water and Champ.needsWater(cell, now) then
				lacks.noWater = true
			elseif cell.s ~= Champ.PLANTED and refuses(cell, number, "plant") then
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

-- Part d'un geste entier que lui demande celui-ci, selon les cases qu'il reste à faire dans sa zone
function Travail.farmerShare(config: any, data: any, task: any, now: number): number
	local plot, left = data.plots[task.p], 0
	for _, i in Travail.farmerCells(config, data, task) do
		if Champ.wants(plot[i], task.action, now) then
			left += 1
		end
	end
	return Progression.gestureShare(config, Progression.farmerZone(config, data, task.action), left)
end

-- Le fermier fait le geste choisi, avec sa propre largeur de travail (branches farmer…) et non celle des
-- outils du joueur. L'eau vient du seau du joueur.
-- Renvoie { cells = cases modifiées, harvests = { { index, item, rarity, n } }, piped = les tuyaux ont arrosé aussitôt,
-- reason = ce qui l'a arrêté ou nil }.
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
			local got = harvest(config, data, cell, i, now, random)
			if not got then
				result.reason = "full"
				break
			end
			table.insert(result.harvests, got)
			done = true
		elseif task.action == "plant" and cell.s == Champ.TILLED then
			if not plant(config, data, task.p, cell, now) then
				result.reason = "noSeed"
				break
			end
			done = true
			result.piped = result.piped or cell.w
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

-- Le forage pompe de l'eau dans le réservoir, jusqu'à sa capacité. Il peut en contenir plus, si le joueur est revenu à un
-- réservoir plus petit : cette eau reste.
function Travail.pump(config: any, data: any, seconds: number)
	local rate, capacity = Progression.value(config, data, "tank", "drill"), Progression.value(config, data, "tank", "capacity")
	if rate > 0 and data.tankWater < capacity then
		data.tankWater = math.min(capacity, data.tankWater + rate * seconds)
	end
end

-- Les tuyaux arrosent les plants encore secs de leurs parcelles, tant qu'il y a de l'eau dans le réservoir.
-- Renvoie { { p, cells } } : les cases arrosées de chaque parcelle.
function Travail.irrigate(config: any, data: any, now: number): { any }
	local result = {}
	local plots = Travail.plots(config, data)
	for p = 1, math.min(Travail.piped(config, data), #plots) do
		local cells = {}
		for i, cell in plots[p] do
			if pipe(config, data, cell, now) then
				table.insert(cells, i)
			end
		end
		if #cells > 0 then
			table.insert(result, { p = p, cells = cells })
		end
	end
	return result
end

-- Quelque chose pousse encore sur cette parcelle
function Travail.growing(data: any, p: number, now: number): boolean
	for _, cell in data.plots[p] do
		if cell.s == Champ.PLANTED and now < cell.t then
			return true
		end
	end
	return false
end

-- La pluie arrose tous les plants encore secs, sans eau du réservoir ni XP. Renvoie { { p, cells } }, comme irrigate.
function Travail.rain(config: any, data: any, now: number): { any }
	local result = {}
	for p, plot in data.plots do
		local cells = {}
		for i, cell in plot do
			if Champ.water(cell, now, config.Field.drySlowdown) then
				table.insert(cells, i)
			end
		end
		if #cells > 0 then
			table.insert(result, { p = p, cells = cells })
		end
	end
	return result
end

-- Le grand soleil se lève (Champ.sun vient d'être posé) : ce qui poussait déjà en profite aussi, arrosé ou non. À n'appeler
-- qu'une fois par soleil. Renvoie { { p, cells } }, comme irrigate.
function Travail.sunrise(data: any, now: number): { any }
	local result = {}
	for p, plot in data.plots do
		local cells = {}
		for i, cell in plot do
			if cell.s == Champ.PLANTED and now < cell.t then
				cell.t = Champ.ripeAt(cell.t - now, now)
				table.insert(cells, i)
			end
		end
		if #cells > 0 then
			table.insert(result, { p = p, cells = cells })
		end
	end
	return result
end

-- Remplit le seau au réservoir (l'XP vient quand l'eau sert). L'eau pompée par le forage est gratuite ; quand il n'y en a pas,
-- l'eau est payante et on prend ce qu'on peut payer. whole : le remplir en entier, en achetant ce que le forage ne donne pas.
-- Renvoie les unités ajoutées, le prix payé, et "full" ou "money" quand rien n'a été ajouté.
function Travail.fillCan(config: any, data: any, whole: boolean?): (number, number, string?)
	local space = Travail.tools(config, data).can - data.can
	if space <= 0 then
		return 0, 0, "full"
	end
	local free = math.min(space, math.floor(data.tankWater))
	data.tankWater -= free
	local bought = 0
	if free == 0 or whole then
		bought = math.min(space - free, math.floor(data.money / config.Field.waterPrice + 1e-6))
	end
	if free + bought <= 0 then
		return 0, 0, "money"
	end
	local paid = bought * config.Field.waterPrice
	data.money = math.max(0, data.money - paid)
	data.can += free + bought
	return free + bought, paid, nil
end

-- Avec le forage, ce que coûterait l'eau gratuite qui manque pour remplir le seau en entier ; 0 s'il n'y a rien à acheter
function Travail.waterMissing(config: any, data: any): number
	if Progression.value(config, data, "tank", "drill") <= 0 then
		return 0 -- sans forage, un simple appui achète déjà tout
	end
	local units = Travail.tools(config, data).can - data.can - math.floor(data.tankWater)
	return math.max(0, units) * config.Field.waterPrice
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

-- Complète les caisses entamées que porte le joueur avec ce qui attend à la sortie d'un bâtiment. Renvoie le nombre d'objets
-- ajoutés.
function Travail.topUp(data: any, building: string): number
	local stock = Travail.stock(data, building)
	return Caisses.fill(data.carried, function(item, rarity, n)
		return Caisses.remove(stock, item, rarity, n)
	end)
end

-- Comme takeCrate mais, sur un véhicule, charge d'un coup tout ce qui tient dessus, en complétant d'abord les caisses
-- entamées qui y sont. Renvoie le nombre de caisses prises.
function Travail.takeCrates(config: any, data: any, building: string, wanted: any?): number
	local taken = 0
	Travail.topUp(data, building)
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
	if #data.carried + #data.cargo > config.Vehicles[Garage.driven(config, data, "player")].slots then
		return false
	end
	-- Celles du véhicule d'abord : elles gardent leur place
	for i, crate in data.cargo do
		table.insert(data.carried, i, crate)
	end
	data.cargo = {}
	return true
end

-- Un article, ou plusieurs
export type Articles = string | { string }
local function among(items: Articles, item: string): boolean
	return if type(items) == "table" then table.find(items, item) ~= nil else items == item
end

-- Repose une caisse portée à la sortie du bâtiment qui l'a produite, autant qu'il y a de place : la dernière, ou celle de rang i.
-- item : ce que ce bâtiment produit, un article ou une liste.
function Travail.putBack(config: any, data: any, building: string, item: Articles, i: number?): boolean
	local at = i or #data.carried
	local crate = data.carried[at]
	if not crate or not among(item, crate.item) then
		return false
	end
	local stock = Travail.stock(data, building)
	local room = Caisses.room(stock, crate.item, crate.rarity, Progression.crateSize(config, data, building), Progression.value(config, data, building, "output"))
	local n = math.min(crate.n, room)
	if n <= 0 then
		return false
	end
	Caisses.add(stock, crate.item, crate.rarity, n)
	crate.n -= n
	if crate.n <= 0 then
		table.remove(data.carried, at)
	end
	return true
end

-- Repose toutes les caisses portées que ce bâtiment a produites, tant qu'il y a de la place. Renvoie vrai si quelque chose a bougé.
function Travail.putAll(config: any, data: any, building: string, item: Articles): boolean
	local moved = false
	for i = #data.carried, 1, -1 do
		moved = Travail.putBack(config, data, building, item, i) or moved
	end
	return moved
end

-- Le joueur porte-t-il quelque chose de cet article ? (sans item : quoi que ce soit)
function Travail.holds(data: any, item: Articles?): boolean
	for _, crate in data.carried do
		if not item or among(item, crate.item) then
			return true
		end
	end
	return false
end

-- Ce que propose l'invite devant les caisses d'un bâtiment qui produit item : "take", en prendre ; plus de place, "topup",
-- compléter celles que l'on porte ; sinon "putback", reposer celles qui viennent d'ici
function Travail.offer(config: any, data: any, building: string, item: Articles): string
	if #data.carried < Progression.carrySlots(config, data) then
		return "take"
	end
	local stock = Travail.stock(data, building)
	if Caisses.fillable(data.carried, function(kind, rarity)
		return if stock[kind] then stock[kind][rarity] else 0
	end) then
		return "topup"
	end
	return if Travail.holds(data, item) then "putback" else "take"
end

-- Peut-on aussi y reposer ce que l'on porte, en gardant la touche ? Pas quand un appui bref le fait déjà
function Travail.returnable(config: any, data: any, building: string, item: Articles): boolean
	return Travail.holds(data, item) and Travail.offer(config, data, building, item) ~= "putback"
end

-- Le joueur répond à cette invite. wanted : la caisse la plus proche de lui. Renvoie ce qu'il a fait, ou nil et pourquoi :
-- "hands" (les mains prises), "full" (plus de place pour reposer) ou "empty" (rien à prendre).
function Travail.answer(config: any, data: any, building: string, item: Articles, wanted: any?): (string?, string?)
	local offer = Travail.offer(config, data, building, item)
	if offer == "topup" then
		Travail.topUp(data, building)
	elseif offer == "putback" then
		if not Travail.putAll(config, data, building, item) then
			return nil, "full"
		end
	elseif #data.carried >= Progression.carrySlots(config, data) then
		return nil, "hands"
	elseif Travail.takeCrates(config, data, building, wanted) == 0 then
		return nil, "empty"
	end
	return offer, nil
end

return Travail
