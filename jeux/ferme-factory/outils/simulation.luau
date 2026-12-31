-- Simule un joueur moyen, seconde par seconde, et affiche quand il atteint chaque jalon.
-- Cibles : première vente en moins de 2 min, première amélioration vers 3 min, fermier vers 5 min, premier tapis
-- roulant vers 10 min, puis un employé toutes les 30 min environ (éleveur vers 50 min, porteur vers 80, livreur vers 110).
-- Modèle simplifié : les raretés sont remplacées par leur gain moyen, les trajets par des durées fixes.
-- S'arrête au dernier employé. Avec « complet », continue jusqu'à ce que tout soit acheté (arbres et véhicules, de 10 à 12 h
-- de jeu visées), en comptant aussi ce que le jeu offre chaque jour.
-- Pour juger un prix en Robux, un effet peut durer toute la partie : passes=sales,staff (bonus permanents), boosts=xp (ceux
-- du joueur), serveur=party,growth (boosts de serveur).
-- « missions » : aussi l'heure où chaque mission des chapitres est faite, et ce que la ferme a produit en tout.
local Achats = require("../src/shared/Achats")
local Bienfaits = require("../src/shared/Bienfaits")
local Chapitres = require("../src/shared/Chapitres")
local Config = require("../src/shared/Config")
local Convoyeurs = require("../src/shared/Convoyeurs")
local Donnees = require("../src/shared/Donnees")
local Garage = require("../src/shared/Garage")
local Livraison = require("../src/shared/Livraison")
local Progression = require("../src/shared/Progression")
local Recompenses = require("../src/shared/Recompenses")
local Trajets = require("../src/shared/Trajets")
local Travail = require("../src/shared/Travail")

-- Le joueur moyen
local TAP = 0.55 -- secondes par geste sur une case (le doigt reste appuyé et le joueur marche)
local VILLAGE = 280 -- studs entre la ferme et le marchand
local YARD_TRIP = 12 -- secondes pour porter des caisses d'un bâtiment à l'autre
local HESITATION = 1.25 -- menus, détours, pauses
local RARITY_BONUS = 1.3 -- gain moyen dû aux produits rares et légendaires
-- Vrai : le joueur continue de cultiver la part du champ que le fermier n'a pas le temps de faire. Faux : il laisse
-- tout le champ au fermier dès qu'il l'engage (connecté, mais sans travailler).
local ACTIVE = true
local SIZE = Config.CrateSize
local OPTIONS: { [string]: any } = {}
for _, argument in { ... } do
	local name, list = string.match(argument, "^(%a+)=(.*)$")
	OPTIONS[name or argument] = if list then string.split(list, ",") else true
end
local COMPLET = OPTIONS.complet

-- Une séance de jeu par jour : chaque $ gagné en vaut un peu plus, avec les quêtes, les cadeaux, la série et la nuit
-- d'absence, comptés en minutes de revenus. Les missions et les amis ne sont pas comptés.
local SESSION, NIGHT = 90, 30
local function offered(): number
	local function worth(reward: any): number
		return (reward.money or 0) + (if reward.boost and reward.boost[1] == "production" then reward.boost[2] / 60 else 0)
	end
	local minutes = Config.Quests.count * Config.Quests.reward.money + NIGHT
	for _, gift in Config.Gifts do
		minutes += worth(gift.reward)
	end
	for _, reward in Config.Streak.rewards do
		minutes += worth(reward) / #Config.Streak.rewards
	end
	return minutes / SESSION
end
local BONUS = if COMPLET then 1 + offered() else 1

local data = Donnees.new(Config)
data.seeds = { Config.StartSeeds, 0, 0 }

-- Les effets payés en Robux, tout du long
local passes, server = {}, Bienfaits.new()
for _, key in OPTIONS.passes or {} do
	passes[key] = true
end
for _, kind in OPTIONS.boosts or {} do
	data.boosts[kind] = math.huge
end
for _, kind in OPTIONS.serveur or {} do
	server.running[kind] = {}
end
Achats.setPasses(data, passes)
Recompenses.share(data, Bienfaits.effects(Config, server))
local RAIN = server.running.rain ~= nil

local time = 0
local milestones: { { any } } = {}
local income = 0

local function mark(label: string)
	table.insert(milestones, { time, label, data.money })
end

local function value(building: string, key: string): number
	return Progression.value(Config, data, building, key)
end

-- out : ce qui attend à chaque sortie, un nom par produit : le champ en a deux, « field » pour le blé et « corn » pour le maïs
local out = { field = 0, corn = 0, coop = 0, mill = 0, bakery = 0, dairy = 0, pastry = 0 }
local inp = { coop = { wheat = 0 }, mill = { wheat = 0 }, bakery = { flour = 0 }, dairy = { corn = 0 }, pastry = { flour = 0, egg = 0, milk = 0 } }
local shelf = { wheat = 0, corn = 0, egg = 0, flour = 0, bread = 0, milk = 0, cake = 0 }
local water = { coop = 0, mill = 0, bakery = 0, dairy = 0, pastry = 0 }
local PRODUCT = { field = "wheat", corn = "corn", coop = "egg", mill = "flour", bakery = "bread", dairy = "milk", pastry = "cake" }
local WORKSHOPS = { "coop", "mill", "bakery", "dairy", "pastry" }
local EMPLOYEE = Config.Keepers
-- Le bâtiment d'une sortie
local function owner(source: string): string
	return if source == "corn" then "field" else source
end

local function capacity(building: string): number
	return value(owner(building), "output") * Progression.crateSize(Config, data, owner(building))
end

local function seedCount(): number
	return data.seeds[1] + data.seeds[2] + data.seeds[3]
end

local function produce(building: string, n: number)
	out[building] += n
	Progression.addXp(Config, data, owner(building), n)
end

-- Parcelles de maïs, dès que l'étable est là : la part de ce que les bâtiments demandent, au moins une et au plus la moitié
local share, shareAt = 0, -math.huge -- revu toutes les minutes
local function cornShare(): number
	if time < shareAt + 60 then
		return share
	end
	shareAt = time
	local plots = value("field", "plots")
	if not data.owned.dairy or plots < 2 then
		share = 0
		return share
	end
	local wheat, corn = 0, 0
	for _, building in WORKSHOPS do
		if data.owned[building] then
			local recipe = Config.Recipes[building]
			local rate = Progression.pace(Config, data, building) / recipe.seconds
			wheat += (recipe.inputs.wheat or 0) * rate
			corn += (recipe.inputs.corn or 0) * rate * Config.Crops.corn.grow
		end
	end
	share = math.clamp(math.round(plots * corn / (wheat + corn)), 1, math.max(1, plots // 2)) / plots
	return share
end
local cornSeeds = 0 -- graines de maïs déjà payées, en trop ou à rattraper : la réserve commune est comptée en graines de blé

-- Une récolte de n cases, avec les doubles du rendement tant qu'il y a la place. byHand : par le joueur, avec ce que ses
-- récoltes dorées rapportent en moyenne
local doubles = 0
local GOLDEN = Config.Field.golden
local function gather(n: number, byHand: boolean?)
	local each = value("field", "yield")
	doubles += n * (each + if byHand then (1 + each) * GOLDEN.chance * (GOLDEN.times - 1) else 0)
	local corn = n * cornShare()
	local whole = math.floor(cornSeeds + corn)
	cornSeeds += corn - whole
	-- Chaque culture a sa place à la sortie ; une culture qui déborde laisse ses cases à l'autre
	whole = math.clamp(whole, math.max(0, n - (capacity("field") - out.field)), math.max(0, math.min(n, capacity("corn") - out.corn)))
	data.money = math.max(0, data.money - whole * (Config.Crops.corn.seedPrice - Config.SeedPrice))
	local more = math.clamp(math.floor(doubles), 0, math.max(0, capacity("field") - out.field - (n - whole)))
	doubles %= 1
	produce("field", n - whole + more)
	produce("corn", whole)
end

local function addEarnings(amount: number)
	data.money += amount * BONUS
	data.earned += amount
	income += amount
end

-- Cases que le champ peut encore récolter : la place du blé, et celle du maïs quand il en pousse
local function fieldRoom(): number
	return capacity("field") - out.field + (if cornShare() > 0 then math.max(0, capacity("corn") - out.corn) else 0)
end

-- Seaux et réservoir : l'eau coûte tant qu'il n'y a pas de forage, sauf sous la pluie
local function payWater(units: number)
	if value("tank", "drill") == 0 and not RAIN then
		data.money = math.max(0, data.money - units * Config.Field.waterPrice)
	end
	Progression.addXp(Config, data, "tank", units)
end

----------------------------------------------------------------------------------------------------
-- Production automatique. Le joueur moyen tient son seau plein pour le fermier : l'eau est payée à chaque plant.

local farmerCarry = 0
local batchCarry = { coop = 0, mill = 0, bakery = 0, dairy = 0, pastry = 0 }

-- La boulangerie et la pâtisserie se partagent la farine : quand elle manque, la boulangerie, servie la première, laisse sa
-- part à l'autre
local function slice(building: string, item: string, waiting: number): number
	if item ~= "flour" or building ~= "bakery" or not data.owned.pastry or waiting > Config.BeltShare.plenty or inp.pastry.flour >= value("pastry", "input") - 1 then
		return waiting
	end
	return waiting * Convoyeurs.part(Config, data, "beltFlour", "beltBranch")
end

local function automation()
	if data.owned.farmer then
		local tiles, cycle = Progression.farmCycle(Config, data, 1 + cornShare() * (Config.Crops.corn.grow - 1))
		farmerCarry += tiles / cycle
		local n = math.min(math.floor(farmerCarry), fieldRoom(), seedCount())
		if n > 0 then
			farmerCarry -= n
			data.seeds[1] -= n
			gather(n)
			payWater(n)
		end
		farmerCarry = math.min(farmerCarry, tiles)
	end
	for _, building in WORKSHOPS do
		if data.owned[building] then
			local recipe = Config.Recipes[building]
			-- Vitesse, poules ou fours, et soins de l'employé
			local rate = Progression.pace(Config, data, building) / recipe.seconds
			batchCarry[building] = math.min(batchCarry[building] + rate, 1 + rate)
			while batchCarry[building] >= 1 do
				local ready = out[building] < capacity(building) and (water[building] >= recipe.water)
				for item, need in recipe.inputs do
					if inp[building][item] < need then
						ready = false
					end
				end
				if not ready then
					break
				end
				batchCarry[building] -= 1
				for item, need in recipe.inputs do
					inp[building][item] -= need
				end
				water[building] -= recipe.water
				local bonus = if building == "coop" then value("coop", "grinder") else 0
				produce(building, 1 + bonus)
			end
			-- L'employé ou les tuyaux abreuvent le bâtiment
			local piped = Progression.rank(data, "tank", "pipes") >= Config.Pipes.buildings
			if (data.owned[EMPLOYEE[building]] or piped) and water[building] < Config.BuildingWater then
				payWater(Config.BuildingWater - water[building])
				water[building] = Config.BuildingWater
			end
		end
	end
	-- Convoyeurs
	for _, key in Config.BeltOrder do
		local belt = Config.Belts[key]
		if data.owned[key] and data.owned[belt.to] then
			local room = value(belt.to, "input") - inp[belt.to][belt.item]
			local n = math.max(0, math.min(belt.perSecond, slice(belt.to, belt.item, out[belt.from]), room))
			out[belt.from] -= n
			inp[belt.to][belt.item] += n
		end
	end
end

-- Transporteurs et employés : amènent les entrées, rangent les produits
local function carriers()
	local perSecond = 0
	if data.owned.porter then
		perSecond = value("barn", "porters") * value("barn", "cart") * SIZE * Progression.staffSpeed(Config, data, "barn", "speed") / Config.Workers.porter.tripSeconds
	end
	for _, building in WORKSHOPS do
		if data.owned[building] then
			-- L'employé apporte une caisse par course, plus vite avec ses soins
			local worker = Config.Workers[EMPLOYEE[building]]
			local employee = if data.owned[EMPLOYEE[building]] then SIZE * Progression.staffSpeed(Config, data, building, "worker") / worker.tripSeconds else 0
			local kinds = 0 -- il partage ses courses entre tous ses ingrédients
			for _ in Config.Recipes[building].inputs do
				kinds += 1
			end
			for item in Config.Recipes[building].inputs do
				local room = value(building, "input") - inp[building][item]
				local speed = (perSecond + employee) / kinds
				for from, product in PRODUCT do
					if product == item and speed > 0 and room > 0 then
						local n = math.min(speed, room, slice(building, item, out[from]))
						out[from] -= n
						inp[building][item] += n
						room -= n
						speed -= n
					end
				end
				if speed > 0 and room > 0 then
					local n = math.min(speed, room, shelf[item])
					shelf[item] -= n
					inp[building][item] += n
				end
			end
		end
	end
	-- Le reste va au stockage
	if data.owned.porter then
		local used = 0
		for _, n in shelf do
			used += n / SIZE
		end
		for building, product in PRODUCT do
			local room = (value("barn", "capacity") - used) * SIZE
			local n = math.max(0, math.min(perSecond, out[building], room))
			out[building] -= n
			shelf[product] += n
			Progression.addXp(Config, data, "barn", n)
			used += n / SIZE
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Vente

-- Part d'un produit gardée pour nourrir les bâtiments qui en ont besoin
local function reserved(item: string): number
	local total = 0
	for _, building in WORKSHOPS do
		local need = data.owned[building] and Config.Recipes[building].inputs[item]
		if need then
			total += math.max(0, value(building, "input") * 0.5 - inp[building][item])
		end
	end
	return total
end

local function sellable(item: string): number
	local n = shelf[item]
	for building, product in PRODUCT do
		if product == item then
			n += out[building]
		end
	end
	return math.max(0, n - reserved(item))
end

local function takeFromStock(item: string, n: number)
	local taken = math.min(n, shelf[item])
	shelf[item] -= taken
	for building, product in PRODUCT do
		if product == item then
			local more = math.min(n - taken, out[building])
			out[building] -= more
			taken += more
		end
	end
end

local ITEMS = { "cake", "bread", "milk", "flour", "egg", "corn", "wheat" }

-- Vend jusqu'à slots caisses, les plus chères d'abord
local function sell(slots: number): number
	local amount = 0
	for _, item in ITEMS do
		local box = SIZE
		for building, product in PRODUCT do
			if product == item then
				box = Progression.crateSize(Config, data, owner(building))
			end
		end
		while slots > 0 and sellable(item) >= 1 do
			local n = math.min(box, sellable(item))
			takeFromStock(item, n)
			amount += n * Config.Items[item].price * RARITY_BONUS * Progression.saleFactor(Config, data)
			slots -= 1
		end
	end
	return amount
end

local function sellableValue(): number
	local total = 0
	for _, item in ITEMS do
		total += sellable(item) * Config.Items[item].price * RARITY_BONUS
	end
	return total
end

-- Les graines pour la prochaine fournée du champ
local function buySeeds()
	local wanted = math.min(value("player", "seeds"), value("field", "plots") * Config.Field.size ^ 2 * 3) - seedCount()
	local n = math.max(0, math.min(wanted, math.floor(data.money / Config.SeedPrice)))
	data.money -= n * Config.SeedPrice
	data.seeds[1] += n
end

----------------------------------------------------------------------------------------------------
-- Achats : un bouton dès qu'on peut le payer, sinon une amélioration ou un véhicule pas trop cher

local function shop()
	local goal = math.huge
	for _, button in Config.Buttons do
		if Progression.buttonState(Config, data, button) == "ready" then
			if Progression.buy(Config, data, button.key) then
				mark("achat : " .. button.key)
				return true
			end
			goal = math.min(goal, button.price)
		end
	end
	local best, bestBuilding, bestCost = nil, nil, math.huge
	for _, building in Config.TreeOrder do
		for _, branch in Config.Trees[building] do
			local block = Progression.upgradeBlock(Config, data, building, branch.key)
			if not block then
				local cost = branch.costs[Progression.rank(data, building, branch.key) + 1]
				if cost < bestCost then
					best, bestBuilding, bestCost = branch.key, building, cost
				end
			end
		end
	end
	-- Un véhicule meilleur que ceux qui servent déjà
	local vehicle = nil
	for rank, kind in Config.VehicleOrder do
		local useful = rank > (table.find(Config.VehicleOrder, data.garage.now.player) or 0)
		if useful and not Garage.block(Config, data, kind) and Config.Vehicles[kind].price <= bestCost then
			vehicle, bestCost = kind, Config.Vehicles[kind].price
		end
	end
	if (not best and not vehicle) or bestCost > math.max(goal * 0.22, 3) then
		return false
	end
	if vehicle then
		Garage.buy(Config, data, vehicle)
		-- Il confie son ancien véhicule au livreur
		local spare = Garage.spare(Config, data)
		if spare then
			Garage.assign(Config, data, "courier", spare)
		end
		Garage.settle(data, "player")
		Garage.settle(data, "courier")
		mark("véhicule : " .. vehicle)
	else
		Progression.upgrade(Config, data, bestBuilding :: string, best :: string)
	end
	return true
end

----------------------------------------------------------------------------------------------------
-- Le joueur : une activité à la fois

local busy = 0
local onDone: (() -> ())? = nil
local lastSale = 0

local function start(seconds: number, fn: () -> ())
	busy = seconds * HESITATION
	onDone = fn
end

local function speed(): number
	return Config.Vehicles[Garage.driven(Config, data, "player")].speed * Progression.rideBoost(Config, data)
end

local function slots(): number
	return Config.Vehicles[Garage.driven(Config, data, "player")].slots
end

local firstSale = true

-- Au début, le jeu montre un achat et son prix à la fois : le joueur travaille pour celui-là, puis passe au suivant
local FIRST = { "farmer", "coop", "beltCoop" }
local function target(): any
	for _, key in FIRST do
		if not data.owned[key] then
			return Progression.button(Config, key)
		end
	end
	return nil
end

local function choose()
	local seconds = 2 * VILLAGE / speed() + 6
	local worth = sellableValue()
	local dry = not data.owned.courier and seedCount() < 16 and data.money >= 16 * Config.SeedPrice
	-- De quoi payer ce que le jeu lui montre : il va vendre
	local goal = target()
	local fullEnough = goal and data.money + worth >= goal.price or worth >= math.max(3, data.money * 0.1) or fieldRoom() <= capacity("field") * 0.1
	-- Le livreur vend à sa place et rapporte les graines : le joueur ne va plus au village
	if dry or (not data.owned.courier and worth > 0.5 and (fullEnough or time - lastSale > 240)) then
		start(seconds, function()
			local amount = sell(slots())
			if amount > 0 then
				data.sales += 1
				if data.sales == 1 then
					mark("première vente")
				end
			end
			addEarnings(amount)
			buySeeds()
			lastSale = time
		end)
		return
	end
	-- Verser un seau dans un bâtiment à sec, tant que ni employé ni tuyaux ne le font
	for _, building in WORKSHOPS do
		if data.owned[building] and not data.owned[EMPLOYEE[building]] and water[building] < Config.Recipes[building].water then
			start(YARD_TRIP, function()
				payWater(Config.BuildingWater - water[building])
				water[building] = Config.BuildingWater
			end)
			return
		end
	end
	-- Porter soi-même les entrées tant que personne ne le fait
	if not data.owned.porter then
		for _, building in WORKSHOPS do
			if data.owned[building] and not data.owned[EMPLOYEE[building]] then
				local item, source = "wheat", "field"
				if inp[building].corn then
					item, source = "corn", "corn"
				end
				local need = value(building, "input") - (inp[building][item] or value(building, "input"))
				local from = out[source]
				-- Le tutoriel fait porter la toute première caisse, même presque vide
				local least = if building == "coop" and not data.owned.beltCoop then 10 else 40
				if need > least and from > least then
					start(YARD_TRIP, function()
						local n = math.min(slots() * SIZE, out[source], value(building, "input") - inp[building][item])
						out[source] -= n
						inp[building][item] += n
						local recipe = Config.Recipes[building]
						if recipe.water > 0 then
							payWater(Config.BuildingWater - water[building])
							water[building] = Config.BuildingWater
						end
						-- Et il ramasse ce qui est prêt
					end)
					return
				end
			end
		end
	end
	-- La part du champ qui revient au joueur : tout, ou ce que le fermier n'a pas le temps de faire pendant une pousse
	local plots = value("field", "plots")
	local grow = Progression.growSeconds(Config, data)
	local share = plots * Config.Field.size ^ 2
	if data.owned.farmer then
		grow *= 1 + cornShare() * (Config.Crops.corn.grow - 1)
		local _, cycle = Progression.farmCycle(Config, data, 1 + cornShare() * (Config.Crops.corn.grow - 1))
		share = if ACTIVE then math.floor(share * (1 - grow / cycle)) else 0
	end
	if share >= 10 and seedCount() > 0 and fieldRoom() > 0 then
		-- Un tour de champ à la main. La toute première fois : une petite rangée, pour vendre vite.
		local tools = Travail.tools(Config, data)
		local tiles = math.min(share, seedCount(), fieldRoom())
		if firstSale then
			tiles = math.min(tiles, 12)
		elseif target() then
			-- Il cultive de quoi payer ce qu'on lui montre, et de quoi atteindre le niveau demandé
			local button = target()
			local missing = math.max(0, button.price - data.money - sellableValue()) / (Config.Items.wheat.price * RARITY_BONUS)
			local level = button.requires.level and button.requires.level.field or 1
			local xp = Config.Levels.field.base * (level - 1) ^ Config.Levels.field.power - (data.xp.field or 0)
			tiles = math.min(tiles, math.ceil(math.max(missing, xp, 9)))
		end
		-- Les parcelles reliées aux tuyaux s'arrosent seules
		local dry = if RAIN then 0 else tiles * math.max(0, plots - value("tank", "pipes")) / plots
		local hoe = tiles / tools.hoe ^ 2
		local seed = tiles / tools.seed ^ 2
		local pour = dry / tools.pour ^ 2
		local reap = tiles / tools.sickle ^ 2
		local refills = math.max(0, math.ceil(dry / tools.can) - 1)
		local work = (hoe + seed + pour + reap) * TAP + refills * 8
		local wait = math.max(0, grow - pour * TAP)
		start(work + wait, function()
			-- Le fermier a pu remplir la sortie entre-temps
			tiles = math.min(tiles, seedCount(), fieldRoom())
			data.seeds[1] -= tiles
			gather(tiles, true)
			payWater(tiles)
			if firstSale then
				firstSale = false
				lastSale = -1000
			end
		end)
		return
	end
	start(5, function() end)
end

----------------------------------------------------------------------------------------------------

-- Durée d'un aller-retour du livreur, du stockage au marchand
local function delivery(): number
	local kind, stop = Garage.driven(Config, data, "courier"), Trajets.arret(Config, 1)
	local paved = Progression.lanePaved(Config, data)
	local length = Trajets.longueur(Config, Trajets.livreur(Config, paved, "load", "sell", stop, kind)) + Trajets.longueur(Config, Trajets.livreur(Config, paved, "sell", "load", stop, kind))
	return length / Livraison.speed(Config, data) + 2 * Config.Workers.courier.gesture
end

local LIMIT = if COMPLET then 24 * 3600 else 12 * 3600

-- Reste-t-il une amélioration ou un véhicule à acheter ?
local function done(): boolean
	if not data.owned.confectioner then
		return false
	elseif not COMPLET then
		return true
	end
	for _, building in Config.TreeOrder do
		for _, branch in Config.Trees[building] do
			if Progression.rank(data, building, branch.key) < #branch.costs then
				return false
			end
		end
	end
	return Garage.count(Config, data) == #Config.VehicleOrder
end

local nextDelivery = 0
local nextReport = 600
local reports = {}
local reached: { [any]: boolean } = {}
while time < LIMIT and not done() do
	time += 1
	automation()
	carriers()
	-- L'étal vend un peu du stockage, tout seul
	if data.owned.stall and time % Config.Stall.every == 0 then
		for _, item in ITEMS do
			local n = math.min(Config.Stall.batch, shelf[item], sellable(item))
			if n >= 1 then
				shelf[item] -= n
				addEarnings(n * Config.Items[item].price * RARITY_BONUS * Progression.saleFactor(Config, data))
				break
			end
		end
	end
	-- Le livreur vend au prix normal et rapporte les graines
	if data.owned.courier and time >= nextDelivery then
		nextDelivery = time + delivery()
		addEarnings(sell(Livraison.slots(Config, data)))
		data.sales += 1
		buySeeds()
	end
	-- Quand chaque mission des chapitres est faite, même avant son tour : dit lesquelles font attendre
	if OPTIONS.missions and time % 20 == 0 then
		for i, chapter in Config.Chapters do
			for _, goal in chapter.goals do
				if not reached[goal] and Chapitres.goal(Config, data, goal).done then
					reached[goal] = true
					mark(string.format("mission %d : %s", i, goal.text or goal.owned or goal.vehicle or goal.counter))
				end
			end
		end
	end
	-- Les chapitres du menu Progression, sans leur cadeau
	if Chapitres.complete(Config, data) then
		mark("chapitre : " .. Config.Chapters[data.chapters + 1].key)
		data.chapters += 1
	end
	busy -= 1
	if busy <= 0 then
		if onDone then
			onDone()
			onDone = nil
		end
		while shop() do
		end
		choose()
	end
	if time >= nextReport then
		table.insert(reports, { time, income / 10, data.money })
		income = 0
		nextReport += 600
	end
end

local function clock(seconds: number): string
	return string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)
end

print("Jalons")
for _, entry in milestones do
	print(string.format("  %s  %s", clock(entry[1]), entry[2]))
end
print("Revenu moyen ($/min), toutes les 10 min")
local line = {}
for _, report in reports do
	table.insert(line, string.format("%s=%.1f", clock(report[1]), report[2]))
end
print("  " .. table.concat(line, "  "))
print(string.format("Fin à %s, %s", clock(time), if done() then (if COMPLET then "tout est acheté" else "pâtissier engagé") else "PAS terminé"))
local levels = {}
for _, building in Config.TreeOrder do
	table.insert(levels, building .. " " .. Progression.buildingLevel(Config, data, building))
end
print("Niveaux : " .. table.concat(levels, ", "))
if OPTIONS.missions then
	local made = { "sales " .. data.sales }
	for building, n in data.made do
		table.insert(made, building .. " " .. math.floor(n))
	end
	print("Produit : " .. table.concat(made, ", "))
end
