local Caisses = require("../src/shared/Caisses")
local Champ = require("../src/shared/Champ")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Progression = require("../src/shared/Progression")
local Travail = require("../src/shared/Travail")

local function low()
	return 0
end

local data = Donnees.new(Config)
assert(Travail.starterBag(Config, data, low), "sac offert à la première arrivée")
assert(Travail.seedCount(data) == Config.StartSeeds and data.can == 16, "81 graines et un seau plein")
assert(not Travail.starterBag(Config, data, low), "une seule fois")

Travail.ensurePlots(Config, data)
assert(#data.plots == 1 and #data.plots[1] == 81, "une parcelle au départ")

local function work(tool: string, index: number, now: number)
	return Travail.work(Config, data, tool, 1, index, now, low)
end

assert(#work("seed", 1, 0).cells == 0, "pas de graine sur de la terre non labourée")
assert(#work("hoe", 1, 0).cells == 1, "la houe de base laboure une case")
assert(#work("seed", 1, 0).cells == 1 and Travail.seedCount(data) == 80, "planter consomme une graine")
assert(#work("can", 1, 0).cells == 1 and data.can == 15, "arroser consomme une unité d'eau")
assert(#work("can", 1, 1).cells == 0 and data.can == 15, "déjà arrosée")
assert(#work("hoe", 1, 29).cells == 0, "pas encore mûre")
local harvest = work("hoe", 1, 30)
assert(harvest.harvested == 1 and Caisses.count(data.output.field) == 1, "mûre : récoltée avec n'importe quel outil")
assert(data.xp.field == 1 and data.plots[1][1].s == Champ.DIRT, "XP et terre à relabourer")

-- Plus d'eau, plus de graines
data.can = 0
work("hoe", 2, 0)
work("seed", 2, 0)
assert(work("can", 2, 0).reason == "noWater", "seau vide")
work("hoe", 3, 0)
local saved = data.seeds
data.seeds = { 0, 0, 0 }
assert(work("seed", 3, 0).reason == "noSeed", "plus de graines")
data.seeds = saved

-- La rareté choisie s'épuise : on passe à la suivante
data.seeds = { 5, 1, 0 }
assert(Travail.chooseSeed(data, 2) and not Travail.chooseSeed(data, 3), "choisir une rareté qu'on a")
work("seed", 3, 0)
assert(data.plots[1][3].r == 2 and data.seedChoice == 1, "graine rare plantée, retour aux communes")

-- Sortie pleine : la case mûre reste plantée
data.output.field = { wheat = { 600, 0, 0 } }
assert(work("hoe", 3, 1000).reason == "full" and data.plots[1][3].s == Champ.PLANTED, "pas de place")

-- Seau au réservoir
data.can, data.money, data.xp.tank = 0, 1, 0
local units, paid = Travail.fillCan(Config, data)
assert(data.xp.tank == 0, "remplir le seau ne rapporte rien : l'XP vient quand l'eau sert")
assert(units == 16 and math.abs(paid - 0.064) < 1e-9 and data.can == 16, "seau rempli et payé")
assert(select(3, Travail.fillCan(Config, data)) == "full", "déjà plein")
data.can, data.money = 0, 0.01
assert(Travail.fillCan(Config, data) == 2 and data.can == 2, "on prend ce qu'on peut payer")
data.can, data.money = 0, 0
assert(select(3, Travail.fillCan(Config, data)) == "money", "sans argent")

-- Forage : l'eau pompée s'accumule jusqu'à la capacité, puis se prend gratuitement
Travail.pump(Config, data, 60)
assert(data.tankWater == 0, "sans forage, rien n'est pompé")
data.upgrades.tank = { drill = 1 }
Travail.pump(Config, data, 60)
assert(data.tankWater == 60, "1 unité par seconde au premier rang")
Travail.pump(Config, data, 600)
assert(data.tankWater == 100, "pas plus que la capacité")
data.can, data.money = 0, 0
units, paid = Travail.fillCan(Config, data)
assert(units == 16 and paid == 0 and data.tankWater == 84, "seau rempli gratuitement")
data.can, data.money, data.tankWater = 0, 1, 0
units, paid = Travail.fillCan(Config, data)
assert(units == 16 and paid > 0, "réservoir vide : l'eau s'achète")

-- Tuyaux : ce qui est planté s'arrose tout seul
data.upgrades.tank = nil
data.plots = {}
Travail.ensurePlots(Config, data)
data.seeds, data.seedChoice, data.can = { 5, 0, 0 }, 1, 0
work("hoe", 1, 0)
work("seed", 1, 0)
assert(not data.plots[1][1].w, "sans tuyaux, la graine reste sèche")
data.upgrades.tank, data.xp.tank = { pipes = 1 }, 0
Travail.irrigate(Config, data, 0)
assert(data.xp.tank == 1, "les tuyaux font aussi progresser le réservoir")
assert(data.plots[1][1].w and data.plots[1][1].t == 30, "les tuyaux arrosent le champ existant")
work("hoe", 2, 0)
work("seed", 2, 0)
assert(data.plots[1][2].w, "puis chaque nouvelle graine")
data.upgrades.tank = nil

-- Caisses
data.output.field = { wheat = { 120, 0, 0 } }
local crate = Travail.takeCrate(Config, data, "field")
assert(crate.n == 100 and #data.carried == 1, "une caisse pleine dans les bras")
assert(select(2, Travail.takeCrate(Config, data, "field")) == "hands", "une seule à la fois")
assert(Travail.putBack(Config, data, "field", "wheat") and #data.carried == 0, "reposée")
assert(Caisses.count(data.output.field) == 120, "rien de perdu")
assert(not Travail.putBack(Config, data, "field", "wheat"), "rien à reposer")
data.output.field = { wheat = { 3, 0, 0 } }
assert(Travail.takeCrate(Config, data, "field").n == 3, "caisse partielle")
do
	local farm = { carried = {}, output = { field = { wheat = { 100, 20, 0 } } }, vehicle = "", upgrades = {} }
	local chosen = Travail.takeCrate(Config, farm, "field", { item = "wheat", rarity = 2, n = 20, cap = 100 })
	assert(chosen.rarity == 2 and chosen.n == 20 and farm.output.field.wheat[1] == 100, "la caisse choisie, pas la plus remplie")
end
data.output.field = { wheat = { 599, 0, 0 } }
assert(Travail.putBack(Config, data, "field", "wheat") and data.carried[1].n == 2, "ce qui ne rentre pas reste dans les bras")
data.carried = {}
assert(select(2, Travail.takeCrate(Config, { carried = {}, output = {}, vehicle = "", upgrades = {} }, "field")) == "empty", "rien à prendre")

-- En descendant du vélo, les caisses restent dessus ; en remontant, tout revient. À pied, la sienne reste en main
do
	local rider: any = Donnees.new(Config)
	local first, second = { item = "wheat", rarity = 1, n = 5 }, { item = "egg", rarity = 1, n = 6 }
	rider.upgrades.player = { vehicle = 1 }
	rider.carried = { first, second }
	rider.vehicle = "bike"
	Travail.unload(Config, rider)
	rider.vehicle = ""
	assert(#rider.carried == 0 and rider.cargo[1] == first and rider.cargo[2] == second, "les caisses restent sur le vélo")
	assert(Travail.load(Config, rider) and rider.carried[2] == second and #rider.cargo == 0, "tout est repris, dans l'ordre")
	rider.cargo = { first }
	assert(not Travail.load(Config, rider) and #rider.cargo == 1 and #rider.carried == 2, "pas la place : rien ne bouge")
	rider.cargo, rider.carried = {}, { first }
	Travail.unload(Config, rider)
	assert(#rider.carried == 1, "à pied, il garde sa caisse dans les bras")
	rider.vehicle = "gyro"
	Travail.unload(Config, rider)
	assert(#rider.carried == 1, "sur le gyropode aussi")

	-- Au volant, une seule pression charge tout ce qui tient ; à pied, une caisse
	rider.upgrades.player.vehicle = 3
	rider.carried = {}
	rider.output.field = {}
	local size = Progression.crateSize(Config, rider, "field")
	Caisses.add(rider.output.field, "wheat", 1, size * 8)
	rider.vehicle = ""
	assert(Travail.takeCrates(Config, rider, "field") == 1, "à pied, une seule")
	rider.vehicle = "quad"
	assert(Travail.takeCrates(Config, rider, "field") == 5 and #rider.carried == 6, "le quad se remplit d'un coup")
	assert(Caisses.count(rider.output.field) == size * 2, "le reste attend au champ")
end

-- Le fermier : labourer, planter, arroser, attendre, récolter
data = Donnees.new(Config)
data.seeds, data.money, data.can = { 5, 0, 0 }, 1, 3
Travail.ensurePlots(Config, data)
local lastTask: any = nil
local function farm(now: number): string?
	local task, reason = Travail.farmerTask(Config, data, now, 1, lastTask)
	lastTask = task
	if not task then
		return reason
	end
	Travail.farmerWork(Config, data, task, now, low)
	return task.action
end
for _ = 1, 9 do
	assert(farm(0) == "hoe", "un rang labouré")
end
for _ = 1, 5 do
	assert(farm(0) == "plant", "puis planté")
end
assert(farm(0) == "water", "puis arrosé")
assert(data.xp.tank == 1, "une unité d'eau, un XP")
assert(data.can == 2 and data.money == 1 and data.plots[1][1].w and not data.plots[1][2].w, "il arrose avec le seau du joueur, une case à la fois")
lastTask = nil
assert(farm(30) == "harvest" and Caisses.count(data.output.field) == 1, "il récolte dans les caisses du champ")

data.plots, data.seeds, lastTask = {}, { 5, 0, 0 }, nil
Travail.ensurePlots(Config, data)
data.upgrades.player = { tools = 2 }
farm(40)
assert(data.plots[1][1].s == Champ.TILLED and data.plots[1][2].s == Champ.DIRT, "la houe du joueur ne l'aide pas")

-- Ses propres améliorations : une zone plus grande par geste
data.plots = {}
Travail.ensurePlots(Config, data)
data.seeds, data.can, lastTask = { 50, 0, 0 }, 50, nil
data.upgrades.field = { farmerHoe = 1, farmerSeed = 1, farmerCan = 1, farmerSickle = 1 }
local function count(test: (any) -> boolean): number
	local n = 0
	for _, cell in data.plots[1] do
		n += if test(cell) then 1 else 0
	end
	return n
end
assert(farm(0) == "hoe" and count(function(cell)
	return cell.s == Champ.TILLED
end) == 4, "quatre cases labourées d'un geste")
for _ = 1, 4 do
	farm(0)
end
assert(farm(0) == "plant" and Travail.seedCount(data) == 46, "la bande finie, il plante par quatre")
for _ = 1, 4 do
	farm(0)
end
assert(farm(0) == "water" and data.can == 46, "quatre cases arrosées, quatre unités d'eau")
for _ = 1, 4 do
	farm(0)
end
data.output.field = {}
local task = Travail.farmerTask(Config, data, 30, 1)
local reaped = Travail.farmerWork(Config, data, task, 30, low)
assert(task.action == "harvest" and #reaped.harvests == 4 and Caisses.count(data.output.field) == 4, "quatre récoltes d'un geste")
data.upgrades.field = nil

data.plots = {}
Travail.ensurePlots(Config, data)
data.seeds = { 0, 0, 0 }
assert(farm(0) == "noSeed", "sans graines, il le dit")
data.seeds = { 1, 0, 0 }
data.output.field = { wheat = { 600, 0, 0 } }
for _, cell in data.plots[1] do
	cell.s, cell.r, cell.t, cell.w = Champ.PLANTED, 1, 0, true
end
assert(farm(1) == "full", "caisses pleines, il le dit")
data.output.field = {}
data.can, data.tankWater, data.money = 0, 50, 10
for _, cell in data.plots[1] do
	cell.t, cell.w = 100, false
end
assert(farm(1) == "noWater", "seau vide, il le dit même si le réservoir est plein")
for _, cell in data.plots[1] do
	cell.w = true
end
assert(farm(1) == nil, "tout pousse : il attend")

print("Travail OK")
