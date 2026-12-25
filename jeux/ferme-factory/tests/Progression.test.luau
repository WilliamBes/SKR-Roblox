local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Progression = require("../src/shared/Progression")

local curve = { base = 20, power = 1.8 }
assert(Progression.level(0, curve) == 1, "niveau 1 au départ")
assert(Progression.level(19, curve) == 1 and Progression.level(20, curve) == 2, "niveau 2 à 20 XP")
for level = 1, 30 do
	assert(Progression.level(Progression.xpFor(level, curve), curve) == level, "seuil exact du niveau " .. level)
end

-- Chaque branche de chaque arbre est complète
for building, tree in Config.Trees do
	assert(Config.Levels[building], "courbe de niveaux : " .. building)
	for _, branch in tree do
		local label = building .. "." .. branch.key
		assert(#branch.values == #branch.costs + 1, "une valeur de plus que de prix : " .. label)
		assert(#branch.levels == #branch.costs, "un niveau par prix : " .. label)
		assert(branch.icon, "icône : " .. label)
		if branch.needs then
			assert(Progression.branch(Config, building, branch.needs), "branche requise : " .. label)
		end
		if branch.employee then
			assert(Progression.button(Config, branch.employee), "employé achetable : " .. label)
		end
	end
end
-- Chaque condition de bouton désigne quelque chose qui s'achète ou qu'on a au départ
for _, button in Config.Buttons do
	for _, needed in button.requires.owned or {} do
		assert(Progression.button(Config, needed) or table.find(Config.StartOwned, needed), "condition inconnue : " .. needed)
	end
	for building in button.requires.level or {} do
		assert(Config.Levels[building], "niveau d'un bâtiment inconnu : " .. building)
	end
end

local data = Donnees.new(Config)
assert(data.owned.field and data.owned.tank and not data.owned.coop, "on commence avec le champ et le réservoir")
assert(Progression.value(Config, data, "field", "plots") == 1, "une parcelle")
assert(Progression.crateSize(Config, data, "field") == Config.CrateSize and Config.CrateSize == 50, "caisses de 50")

-- La houe : la toute première amélioration, à 1 $ dès le niveau 1
data.money = 0
assert(Progression.upgradeBlock(Config, data, "player", "tools") == "money", "l'argent seulement")
data.money = 1000
assert(Progression.upgrade(Config, data, "player", "tools"), "achat")
assert(Progression.value(Config, data, "player", "tools") == 2 and data.money == 999, "rang 1, argent débité")
assert(Progression.upgradeBlock(Config, data, "player", "tools") == "level", "le rang suivant attend un niveau")
data.xp.player, data.money = 1e6, 1e6
for _ = 2, 8 do
	assert(Progression.upgrade(Config, data, "player", "tools"), "rang suivant")
end
assert(Progression.upgradeBlock(Config, data, "player", "tools") == "max" and Progression.value(Config, data, "player", "tools") == 9, "au maximum : 9 × 9")
data.money = 1000
-- Le seau, séparé de la houe : niveau 2 du personnage, 3 $, 32 → 81
assert(Progression.value(Config, data, "player", "bucket") == 32, "seau de départ")
data.xp.player = 0
assert(Progression.upgradeBlock(Config, data, "player", "bucket") == "level", "niveau du personnage d'abord")
data.xp.player = 40
assert(Progression.upgrade(Config, data, "player", "bucket"), "seau rang 1")
assert(Progression.value(Config, data, "player", "bucket") == 81 and Progression.value(Config, data, "player", "pour") == 1, "seau de 81, sans arroser plus large")
assert(Progression.upgradeBlock(Config, data, "field", "worker") == "employee", "il faut le fermier")
assert(Progression.upgradeBlock(Config, data, "coop", "speed") == "building", "il faut le poulailler")
local bought, total = Progression.count(Config, data, "player")
assert(bought == 9 and total > 50, "compteur d'améliorations")
-- Revenir à un rang plus bas ne change ni ce qui est acheté, ni ce qui reste à acheter ; un nouvel achat repart du dernier
data.xp.player, data.money = 1e6, 1000
for _ = 1, 3 do
	assert(Progression.upgrade(Config, data, "player", "seeds"), "graines")
end
assert(Progression.pick(data, "player", "seeds", 1) and Progression.value(Config, data, "player", "seeds") == 250, "la première étape")
assert(Progression.count(Config, data, "player") == 12 and select(2, Progression.upgradeBlock(Config, data, "player", "seeds")) == nil, "trois rangs achetés")
assert(Progression.upgrade(Config, data, "player", "seeds") and Progression.value(Config, data, "player", "seeds") == 1000, "le quatrième, en service")
-- Dix étapes pour chacune des améliorations de la liste de Florian (25 décembre 2026), et de 2 × 2 à 9 × 9 pour les zones
for building, keys in {
	player = { "seeds", "walk", "bucket" },
	tank = { "drill", "capacity" },
	field = { "compactor", "speed", "yield", "worker" },
	coop = { "hens", "input", "compactor", "speed", "grinder", "worker" },
	mill = { "input", "compactor", "speed", "worker" },
	bakery = { "input", "compactor", "speed", "worker" },
	barn = { "capacity", "speed" },
} do
	for _, key in keys do
		assert(#Progression.branch(Config, building, key).costs == 10, "dix étapes : " .. building .. "." .. key)
	end
end
for building, keys in { player = { "tools", "seeder", "sickle", "pour" }, field = { "farmerHoe", "farmerSeed", "farmerSickle", "farmerCan" } } do
	for _, key in keys do
		local values = Progression.branch(Config, building, key).values
		assert(#values == 9 and values[2] == 2 and values[9] == Config.Field.size, "de 2 × 2 à 9 × 9 : " .. building .. "." .. key)
	end
end
-- Une étape vaut toujours mieux que la précédente, et coûte plus cher
for building, tree in Config.Trees do
	for _, branch in tree do
		for i = 2, #branch.values do
			assert(branch.values[i] > branch.values[i - 1], "étape sans progrès : " .. building .. "." .. branch.key .. " " .. i - 1)
			assert(i == 2 or (branch.costs[i - 1] > branch.costs[i - 2] and branch.levels[i - 1] >= branch.levels[i - 2]), "prix : " .. building .. "." .. branch.key .. " " .. i - 1)
		end
	end
end
-- Le fermier gagne du temps à chaque case de largeur en plus, quel que soit le geste
do
	local farm = Donnees.new(Config)
	farm.owned.farmer, farm.sales, farm.upgrades.field = true, 1, { worker = 1 }
	local longest = math.huge
	for rank = 0, 8 do
		for _, key in Config.Workers.farmer.zones do
			farm.upgrades.field[key] = rank
		end
		local work = select(2, Progression.farmCycle({ Field = { size = 9, growSeconds = 0 }, Trees = Config.Trees, Workers = Config.Workers, ServerBoosts = Config.ServerBoosts, Products = Config.Products, Boosts = Config.Boosts, Passes = Config.Passes } :: any, farm))
		assert(work < longest, "étape sans gain de temps : " .. rank)
		longest = work
	end
end
data.xp.player = 100000
assert(Progression.walkSpeed(Config, data) == Config.WalkSpeed, "marche de départ")
assert(Progression.upgrade(Config, data, "player", "walk") and Progression.walkSpeed(Config, data) > Config.WalkSpeed, "marche plus vite")

-- L'allure d'un bâtiment grandit avec ses améliorations : quatre, dans l'ordre, la première à l'achat et la dernière avant la fin
for _, building in { "coop", "mill", "bakery" } do
	local farm: any = { upgrades = { [building] = {} } }
	assert(Progression.look(Config, farm, building) == 1, building .. " : modeste à l'achat")
	local seen, last, steps = 1, 1, 0
	for level = 1, 10 do
		for _, branch in Config.Trees[building] do
			if level <= #branch.costs then
				farm.upgrades[building][branch.key] = level
				steps += 1
				local look = Progression.look(Config, farm, building)
				assert(look == last or look == last + 1, building .. " : une allure à la fois")
				if look > last then
					assert(steps >= 3, building .. " : pas dès le premier achat")
					last, seen = look, seen + 1
				end
			end
		end
	end
	assert(seen == 4 and seen == #Config.Looks + 1, building .. " : quatre allures")
end

-- Arroser puis récolter un champ entier donne au personnage le même niveau qu'au champ
data = Donnees.new(Config)
Progression.addXp(Config, data, "tank", 81)
Progression.addXp(Config, data, "field", 81)
assert(data.xp.player == 162, "le personnage gagne l'XP de toute la ferme")
assert(Progression.buildingLevel(Config, data, "player") == Progression.buildingLevel(Config, data, "field"), "au rythme du champ")

data = Donnees.new(Config)
data.money, data.xp.tank = 1000, 100000
assert(select(2, Progression.upgradeBlock(Config, data, "tank", "capacity")) == "drill", "le forage d'abord")
assert(not Progression.shown(data, "tank", Progression.branch(Config, "tank", "capacity")), "pas montrée avant")
assert(Progression.upgrade(Config, data, "tank", "drill") and Progression.upgrade(Config, data, "tank", "capacity"), "puis la capacité")

assert(not Progression.rankSoon(Config, "field", "worker", 1), "le fermier est là, sa vitesse aussi")
assert(not Progression.rankSoon(Config, "tank", "pipes", 2), "le second rang de tuyaux abreuve le poulailler")
local partial = { Soon = { ranks = { tank = { pipes = 1 } } } }
assert(not Progression.rankSoon(partial, "tank", "pipes", 1) and Progression.rankSoon(partial, "tank", "pipes", 2), "rang à venir")
assert(not Progression.rankSoon(Config, "player", "tools", 2), "le reste est disponible")
for key in Config.Soon.buttons do
	assert(Progression.button(Config, key), "bouton inconnu : " .. key)
end

data = Donnees.new(Config)
local coop = Progression.button(Config, "coop")
assert(Progression.buttonState(Config, data, coop) == "hidden", "caché avant la première vente")
data.sales = 1
assert(Progression.buttonState(Config, data, coop) == "ready", "montré après la première vente")
data.money = 0
assert(not Progression.buy(Config, data, "coop"), "pas assez d'argent")
data.money = 100
assert(Progression.buy(Config, data, "coop") and data.owned.coop, "acheté")
assert(not Progression.buy(Config, data, "coop"), "pas deux fois")

data.sales = 0
local farmer = Progression.button(Config, "farmer")
local state, building, level = Progression.buttonState(Config, data, farmer)
assert(state == "locked" and building == "field" and level == 6, "visible dès l'arrivée, mais verrouillé par le niveau")
assert(not Progression.buy(Config, data, "farmer"), "verrouillé : pas d'achat")

assert(Progression.addXp(Config, data, "field", 20) == 2, "monte au niveau 2")
assert(Progression.addXp(Config, data, "field", 1) == nil, "sans changer de niveau")

assert(Progression.friendMultiplier(0, Config.Friends) == 1, "seul")
assert(math.abs(Progression.friendMultiplier(7, Config.Friends) - 1.3) < 1e-9, "au plus 3 amis")
data = Donnees.new(Config)
Progression.setFriends(data, 2)
Progression.addXp(Config, data, "field", 10)
assert(math.abs(data.xp.field - 12) < 1e-9, "deux amis : +20 % d'XP")
assert(data.friends == nil, "rien n'est écrit dans la sauvegarde")
Progression.setFriends(data, 0)
Progression.addXp(Config, data, "field", 10)
assert(math.abs(data.xp.field - 22) < 1e-9, "ils partent : le bonus s'arrête")

assert(Progression.carrySlots(Config, data) == 1, "une caisse dans les bras")
data.vehicle = "gyro"
assert(Progression.carrySlots(Config, data) == 1, "sur le gyropode, une caisse dans les bras")
data.xp.player, data.money = 100000, 1000
assert(Progression.upgradeBlock(Config, data, "player", "vehicle") == "max", "les autres véhicules ne sont pas dans l'arbre")
data.vehicle = "bike"
assert(Progression.carrySlots(Config, data) == 2, "deux caisses sur le vélo")
-- Chaque véhicule va plus vite et porte plus que le précédent, et plus vite qu'à pied au niveau où il arrive
local walk = Progression.branch(Config, "player", "walk")
local before = { speed = 0, slots = 0 }
for _, key in Config.VehicleOrder do
	local vehicle = Config.Vehicles[key]
	assert(vehicle.speed > before.speed and vehicle.slots > before.slots, "véhicule sans progrès : " .. key)
	local fastest = walk.values[1]
	for i, needed in walk.levels do
		if needed <= vehicle.level then
			fastest = walk.values[i + 1]
		end
	end
	assert(vehicle.speed > Config.WalkSpeed * fastest, "plus lent qu'à pied à son arrivée : " .. key)
	before = vehicle
end

-- Une ancienne sauvegarde garde ses améliorations, passées au personnage ; dans une branche allongée, son rang garde sa part
local old = Donnees.new(Config)
old.xp.field, old.xp.tank, old.owned.bike = 300, 100, true
old.upgrades = { field = { tools = 1, input = 2, plots = 1 }, tank = { bucket = 2 } }
for _ = 1, 2 do
	Donnees.migrate(Config, old)
	local ranks = old.upgrades.player
	assert(ranks.tools == 1 and ranks.seeds == 4 and ranks.bucket == 3 and old.upgrades.field.plots == 1, "rangs déplacés")
	assert(old.upgrades.field.tools == nil and old.upgrades.tank.bucket == nil and old.xp.player == 400 and not old.owned.bike, "rien en double")
end

old = Donnees.restart(Config, old)
old.upgrades = { player = { seeds = 2 } }
Donnees.migrate(Config, old)
assert(old.upgrades.player.seeds == 2, "qui recommence achète déjà les nouvelles étapes")

-- Mode admin : plus aucun niveau d'XP exigé, les autres conditions tiennent toujours
local admin: any = { admin = true, money = 1e9, sales = 0, xp = {}, upgrades = {}, owned = { field = true } }
for _, button in Config.Buttons do
	assert(Progression.buttonState(Config, admin, button) ~= "locked", "admin : " .. button.key)
end
for _, branch in Config.Trees.field do
	assert(Progression.upgradeBlock(Config, admin, "field", branch.key) ~= "level", "admin : " .. branch.key)
end

print("Progression OK")

-- L'allée principale reste en terre tant que le transporteur et sa charrette ne sont pas là
assert(not Progression.lanePaved(Config, data), "allée en terre au départ")
data.owned.porter = true
assert(not Progression.lanePaved(Config, data), "transporteur sans charrette : toujours en terre")
data.upgrades.barn = data.upgrades.barn or {}
data.upgrades.barn.cart = 1
assert(Progression.lanePaved(Config, data), "transporteur et charrette : goudron")
assert(not Progression.lanePaved(Config, nil), "ferme libre : en terre")
