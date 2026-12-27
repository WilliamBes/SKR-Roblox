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
assert(Travail.seedCount(data) == Config.StartSeeds and data.can == 32, "81 graines et un seau plein")
assert(not Travail.starterBag(Config, data, low), "une seule fois")

Travail.ensurePlots(Config, data)
assert(#data.plots == 1 and #data.plots[1] == 81, "une parcelle au départ")

local function work(tool: string, index: number, now: number)
	return Travail.work(Config, data, tool, 1, index, now, low)
end

assert(#work("seed", 1, 0).cells == 0, "pas de graine sur de la terre non labourée")
assert(#work("hoe", 1, 0).cells == 1, "la houe de base laboure une case")
assert(#work("seed", 1, 0).cells == 1 and Travail.seedCount(data) == 80, "planter consomme une graine")
assert(#work("can", 1, 0).cells == 1 and data.can == 31, "arroser consomme une unité d'eau")
assert(#work("can", 1, 1).cells == 0 and data.can == 31, "déjà arrosée")
-- Avant la première vente, le blé pousse en firstGrowSeconds
assert(#work("hoe", 1, 24).cells == 0, "pas encore mûre")
local harvest = work("hoe", 1, 25)
assert(#harvest.harvests == 1 and harvest.harvests[1].index == 1, "mûre : récoltée avec n'importe quel outil")
assert(Caisses.count(data.output.field) == 1, "dans la sortie du champ")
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

-- Les plus rares d'abord, sauf si le joueur en choisit d'autres
data.seeds = { 5, 1, 0 }
assert(Travail.seedRarity(data, "wheat") == 2, "les plus rares d'abord")
assert(Travail.chooseSeed(data, 1, "wheat") and Travail.seedRarity(data, "wheat") == 1, "le joueur choisit les communes")
assert(Travail.chooseSeed(data, 1, "wheat") and data.seedChoice == 0 and Travail.seedRarity(data, "wheat") == 2, "les choisir encore : choix automatique")
assert(Travail.chooseSeed(data, 2, "wheat") and not Travail.chooseSeed(data, 3, "wheat"), "choisir une rareté qu'on a")
work("seed", 3, 0)
assert(data.plots[1][3].r == 2 and data.seedChoice == 0 and Travail.seedRarity(data, "wheat") == 1, "la rareté choisie épuisée : choix automatique")

-- Sortie pleine : la case mûre reste plantée
data.output.field = { wheat = { 600, 0, 0 } }
assert(work("hoe", 3, 1000).reason == "full" and data.plots[1][3].s == Champ.PLANTED, "pas de place")

-- Semoir et faucille : un carré de cases d'un geste
do
	local wide: any = Donnees.new(Config)
	wide.seeds = { 20, 0, 0 }
	wide.upgrades.player = { tools = 1, seeder = 1, sickle = 1 }
	Travail.ensurePlots(Config, wide)
	local function act(tool: string, index: number, now: number)
		return Travail.work(Config, wide, tool, 1, index, now, low)
	end
	assert(#act("hoe", 1, 0).cells == 4, "houe 2×2")
	assert(#act("seed", 1, 0).cells == 4 and Travail.seedCount(wide) == 16, "le semoir sème quatre cases d'un geste")
	local reaped = act("seed", 1, 1000)
	assert(#reaped.harvests == 4 and Caisses.count(wide.output.field) == 4, "la faucille récolte quatre cases d'un geste")
end

-- Seau au réservoir
data.can, data.money, data.xp.tank = 0, 1, 0
local units, paid = Travail.fillCan(Config, data)
assert(data.xp.tank == 0, "remplir le seau ne rapporte rien : l'XP vient quand l'eau sert")
assert(units == 32 and math.abs(paid - 0.128) < 1e-9 and data.can == 32, "seau rempli et payé")
assert(select(3, Travail.fillCan(Config, data)) == "full", "déjà plein")
data.can, data.money = 0, 0.01
assert(Travail.fillCan(Config, data) == 2 and data.can == 2, "on prend ce qu'on peut payer")
data.can, data.money = 0, 0
assert(select(3, Travail.fillCan(Config, data)) == "money", "sans argent")

-- Forage : l'eau pompée s'accumule jusqu'à la capacité, puis se prend gratuitement
Travail.pump(Config, data, 60)
assert(data.tankWater == 0, "sans forage, rien n'est pompé")
data.upgrades.tank = { drill = 1 }
Travail.pump(Config, data, 30)
assert(data.tankWater == 60, "2 unités par seconde au premier rang")
Travail.pump(Config, data, 600)
assert(data.tankWater == 100, "pas plus que la capacité")
data.can, data.money = 0, 0
units, paid = Travail.fillCan(Config, data)
assert(units == 32 and paid == 0 and data.tankWater == 68, "seau rempli gratuitement")
data.can, data.money, data.tankWater = 0, 1, 0
units, paid = Travail.fillCan(Config, data)
assert(units == 32 and paid > 0, "réservoir vide : l'eau s'achète")

-- Tuyaux : ce qui est planté s'arrose tout seul
data.upgrades.tank = nil
data.plots = {}
Travail.ensurePlots(Config, data)
data.seeds, data.seedChoice, data.can = { 5, 0, 0 }, 1, 0
work("hoe", 1, 0)
work("seed", 1, 0)
assert(not data.plots[1][1].w, "sans tuyaux, la graine reste sèche")
data.upgrades.tank, data.xp.tank, data.tankWater = { pipes = 1 }, 0, 0
assert(#Travail.irrigate(Config, data, 0) == 0 and not data.plots[1][1].w, "réservoir vide : les tuyaux n'arrosent pas")
data.tankWater = 10
Travail.irrigate(Config, data, 0)
assert(data.xp.tank == 1 and data.tankWater == 9, "les tuyaux prennent l'eau du réservoir, qui progresse")
assert(data.plots[1][1].w and data.plots[1][1].t == 25, "les tuyaux arrosent le champ existant")
work("hoe", 2, 0)
work("seed", 2, 0)
assert(data.plots[1][2].w and data.tankWater == 8, "puis chaque nouvelle graine")
work("hoe", 3, 0)
assert(work("seed", 3, 0).piped, "les asperseurs se mettent en marche")
assert(Travail.growing(data, 1, 0) and not Travail.growing(data, 1, 1000), "ils rafraîchissent ce qui pousse encore, pas ce qui est mûr")
-- Deux parcelles par rang : la troisième reste à arroser à la main
data.upgrades.field = { plots = 2 }
Travail.ensurePlots(Config, data)
Travail.work(Config, data, "hoe", 3, 1, 0, low)
Travail.work(Config, data, "seed", 3, 1, 0, low)
Travail.irrigate(Config, data, 0)
assert(#data.plots == 3 and Travail.piped(Config, data) == 2 and not data.plots[3][1].w, "deux parcelles par rang de tuyaux")
data.upgrades.tank, data.upgrades.field = nil, nil

-- Caisses
data.output.field = { wheat = { 120, 0, 0 } }
local crate = Travail.takeCrate(Config, data, "field")
assert(crate.n == Config.CrateSize and #data.carried == 1, "une caisse pleine dans les bras")
assert(select(2, Travail.takeCrate(Config, data, "field")) == "hands", "une seule à la fois")
assert(Travail.putBack(Config, data, "field", "wheat") and #data.carried == 0, "reposée")
assert(Caisses.count(data.output.field) == 120, "rien de perdu")
assert(not Travail.putBack(Config, data, "field", "wheat"), "rien à reposer")
data.output.field = { wheat = { 3, 0, 0 } }
assert(Travail.takeCrate(Config, data, "field").n == 3, "caisse partielle")
do
	local farm = { carried = {}, output = { field = { wheat = { 100, 20, 0 } } }, vehicle = "", upgrades = {} }
	local chosen = Travail.takeCrate(Config, farm, "field", { item = "wheat", rarity = 2, n = 20, cap = Config.CrateSize })
	assert(chosen.rarity == 2 and chosen.n == 20 and farm.output.field.wheat[1] == 100, "la caisse choisie, pas la plus remplie")
end
data.output.field = { wheat = { 3 * Config.CrateSize - 1, 0, 0 } }
assert(Travail.putBack(Config, data, "field", "wheat") and data.carried[1].n == 2, "ce qui ne rentre pas reste dans les bras")
data.carried = {}
assert(select(2, Travail.takeCrate(Config, { carried = {}, output = {}, vehicle = "", upgrades = {} }, "field")) == "empty", "rien à prendre")

-- En descendant du vélo, les caisses restent dessus ; en remontant, tout revient. À pied, la sienne reste en main
do
	local rider: any = Donnees.new(Config)
	local first, second = { item = "wheat", rarity = 1, n = 5 }, { item = "egg", rarity = 1, n = 6 }
	rider.garage.now.player = "bike"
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
	rider.garage.now.player = "quad"
	rider.carried = {}
	rider.output.field = {}
	local size = Progression.crateSize(Config, rider, "field")
	Caisses.add(rider.output.field, "wheat", 1, size * 8)
	rider.vehicle = ""
	assert(Travail.takeCrates(Config, rider, "field") == 1, "à pied, une seule")
	rider.vehicle = "quad"
	assert(Travail.takeCrates(Config, rider, "field") == 5 and #rider.carried == 6, "le quad se remplit d'un coup")
	assert(Caisses.count(rider.output.field) == size * 2, "le reste attend au champ")

	-- Une caisse entamée se complète, même les mains pleines, avec du blé de la même rareté
	local farm = { carried = { { item = "wheat", rarity = 1, n = 30, cap = 50 } }, output = { field = { wheat = { 0, 40, 0 } } }, vehicle = "", upgrades = {} }
	assert(Travail.offer(Config, farm, "field", "wheat") == "putback", "rien de pareil : on repose")
	farm.output.field.wheat[1] = 45
	assert(Travail.offer(Config, farm, "field", "wheat") == "topup", "de quoi la compléter")
	assert(Travail.answer(Config, farm, "field", "wheat") == "topup" and farm.carried[1].n == 50 and farm.output.field.wheat[1] == 25, "pleine, le reste attend")
	assert(Travail.offer(Config, farm, "field", "wheat") == "putback", "pleine : on repose")
	assert(Travail.answer(Config, farm, "field", "wheat") == "putback" and #farm.carried == 0 and farm.output.field.wheat[1] == 75, "reposée")
	assert(Travail.answer(Config, farm, "field", "wheat") == "take" and #farm.carried == 1, "les mains vides : on prend")
	farm.carried = { { item = "egg", rarity = 1, n = 50, cap = 50 } }
	assert(select(2, Travail.answer(Config, farm, "field", "wheat")) == "hands", "mains pleines d'autre chose")
	-- Au volant, charger complète d'abord ce qui est entamé
	farm.vehicle, farm.carried, farm.output.field = "quad", { { item = "wheat", rarity = 1, n = 10, cap = 50 } }, { wheat = { 60, 0, 0 } }
	assert(Travail.answer(Config, farm, "field", "wheat") == "take" and #farm.carried == 2, "chargé")
	assert(farm.carried[1].n == 50 and farm.carried[2].n == 20 and Caisses.count(farm.output.field) == 0, "l'entamée est pleine, le reste dans une autre")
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

-- La pluie arrose tout, gratuitement
for _, cell in data.plots[1] do
	cell.s, cell.r, cell.t, cell.w = Champ.PLANTED, 1, 100, false
end
local tank, xp = data.tankWater, data.xp.tank
local rained = Travail.rain(Config, data, 0)
assert(#rained == 1 and #rained[1].cells == #data.plots[1], "toutes les cases")
assert(data.plots[1][1].t == 100 / Config.Field.drySlowdown and data.tankWater == tank and data.xp.tank == xp, "sans eau ni XP")
assert(#Travail.rain(Config, data, 0) == 0, "déjà arrosées")

-- Le grand soleil se lève : ce qui pousse encore mûrit deux fois plus vite, arrosé ou non ; ce qui est mûr ne bouge pas
local ripening = data.plots[1]
ripening[1].t, ripening[2].t, ripening[2].w, ripening[3].t = 60, 60, false, 5
Champ.sun = { from = 10, till = 100, pace = 2 }
local sunned = Travail.sunrise(data, 10)
assert(#sunned == 1 and ripening[1].t == 35 and ripening[2].t == 35 and ripening[3].t == 5, "la moitié du temps qui restait")
assert(not table.find(sunned[1].cells, 3), "rien à redessiner pour une case mûre")
Champ.sun = nil

-- Chaque outil a sa propre largeur : une houe plus large ou un seau plus grand n'élargissent pas l'arrosage
local strong = Donnees.new(Config)
Travail.ensurePlots(Config, strong)
local function dry()
	for _, cell in strong.plots[1] do
		cell.s, cell.r, cell.t, cell.w = Champ.PLANTED, 1, 100, false
	end
end
local function widest(key: string): number
	return #Progression.branch(Config, "player", key).costs
end
strong.upgrades.player = { tools = widest("tools"), bucket = widest("bucket"), seeder = widest("seeder"), sickle = widest("sickle") }
strong.can = Travail.tools(Config, strong).can
dry()
assert(#Travail.work(Config, strong, "can", 1, 41, 0, low).cells == 1, "sans arrosage plus large, une case à la fois")
-- De 2 × 2 à 9 × 9, une case de plus à chaque étape
for rank = 1, widest("pour") do
	strong.upgrades.player.pour = rank
	dry()
	assert(#Travail.work(Config, strong, "can", 1, 41, 0, low).cells == (rank + 1) ^ 2, "arrosage, étape " .. rank)
end
assert(widest("pour") == 8 and Travail.tools(Config, strong).pour == Config.Field.size, "la dernière étape : une parcelle entière")

-- Le joueur revient à un arrosage déjà acheté, puis au dernier ; il ne peut pas choisir ce qu'il n'a pas
assert(Progression.pick(strong, "player", "pour", 3) and Travail.tools(Config, strong).pour == 4, "la troisième étape")
assert(Progression.rank(strong, "player", "pour") == 8 and Progression.active(strong, "player", "pour") == 3, "la dernière reste achetée")
for _, wrong in { 3, 0, -1, 9, 2.5, 0 / 0, "4" } :: { any } do
	assert(not Progression.pick(strong, "player", "pour", wrong), "refusé : " .. tostring(wrong))
end
assert(Progression.pick(strong, "player", "pour", 8) and Travail.tools(Config, strong).pour == 9 and next(strong.picked.player) == nil, "retour au dernier")
-- Un seau plus petit : le trop-plein retourne au réservoir, qui garde ce qui dépasse s'il devient plus petit à son tour
strong.upgrades.tank = { drill = 1, capacity = 5 }
strong.can, strong.tankWater = 3200, 1500
Progression.pick(strong, "player", "bucket", 1)
Travail.spill(Config, strong)
assert(strong.can == 81 and strong.tankWater == 2000, "le réservoir se remplit, le reste est perdu")
Progression.pick(strong, "tank", "capacity", 1)
Travail.pump(Config, strong, 10)
assert(strong.tankWater == 2000, "l'eau d'avant reste")
-- Un champ plus petit : ses autres parcelles attendent, le fermier et les tuyaux n'y vont plus
strong.upgrades.field = { plots = 2 }
Travail.ensurePlots(Config, strong)
Progression.pick(strong, "field", "plots", 1)
strong.seeds = { 500, 0, 0 }
for _, plot in { strong.plots[1], strong.plots[2] } do
	for _, cell in plot do
		cell.s, cell.r, cell.t, cell.w = Champ.PLANTED, 1, 100, true
	end
end
assert(#strong.plots == 3 and #Travail.plots(Config, strong) == 2, "deux parcelles en service sur trois")
assert(Travail.farmerTask(Config, strong, 0) == nil, "rien à faire sur la troisième, encore en terre")

-- Remplir le seau à fond : l'eau du forage d'abord, puis celle qui manque, payée
do
	local ferme = Donnees.new(Config)
	local price = Config.Field.waterPrice
	ferme.can, ferme.money, ferme.tankWater = 0, 1, 0
	assert(Travail.waterMissing(Config, ferme) == 0, "sans forage, un appui achète déjà tout")
	ferme.upgrades.tank = { drill = 1 }
	ferme.tankWater = 12.7
	assert(math.abs(Travail.waterMissing(Config, ferme) - 20 * price) < 1e-9, "le prix de ce qui manque")
	local pris, paye = Travail.fillCan(Config, ferme, true)
	assert(pris == 32 and math.abs(paye - 20 * price) < 1e-9 and ferme.can == 32, "plein")
	assert(math.abs(ferme.tankWater - 0.7) < 1e-9 and math.abs(ferme.money - 1 + paye) < 1e-9, "12 gratuites, 20 payées")
	assert(Travail.waterMissing(Config, ferme) == 0 and select(3, Travail.fillCan(Config, ferme, true)) == "full", "rien à acheter")
	ferme.can, ferme.tankWater, ferme.money = 0, 12, price * 5
	assert(Travail.fillCan(Config, ferme) == 12 and ferme.money == price * 5, "un appui bref ne prend que la gratuite")
	ferme.can, ferme.tankWater = 0, 12
	assert(Travail.fillCan(Config, ferme, true) == 17 and ferme.money < 1e-9, "on achète ce qu'on peut payer")
	ferme.can, ferme.tankWater = 0, 12
	assert(Travail.fillCan(Config, ferme, true) == 12, "sans argent, reste la gratuite")
	assert(select(3, Travail.fillCan(Config, ferme, true)) == "money", "ni eau, ni argent")
end

-- Reposer tout ce qui vient d'ici, même mêlé à autre chose, et même quand un appui bref ferait autre chose
do
	local ferme = Donnees.new(Config)
	ferme.vehicle = "trike"
	local function wheat(n: number): any
		return { item = "wheat", rarity = 1, n = n, cap = 50 }
	end
	assert(not Travail.returnable(Config, ferme, "field", "wheat"), "les mains vides")
	ferme.carried = { wheat(50), { item = "egg", rarity = 1, n = 5, cap = 50 }, wheat(20) }
	assert(Travail.offer(Config, ferme, "field", "wheat") == "take" and Travail.returnable(Config, ferme, "field", "wheat"), "de la place : prendre, ou garder la touche pour reposer")
	assert(not Travail.returnable(Config, ferme, "mill", "flour"), "rien qui vienne du moulin")
	assert(Travail.putAll(Config, ferme, "field", "wheat") and #ferme.carried == 1 and ferme.carried[1].item == "egg", "tout le blé est reposé, l'œuf reste")
	assert(ferme.output.field.wheat[1] == 70 and not Travail.putAll(Config, ferme, "field", "wheat"), "plus rien à reposer")
	ferme.carried = { { item = "egg", rarity = 1, n = 5, cap = 50 }, wheat(50), wheat(50) }
	assert(Travail.putAll(Config, ferme, "field", "wheat") and #ferme.carried == 2 and ferme.carried[2].n == 20, "autant qu'il y a de place")
	assert(not Travail.putAll(Config, ferme, "field", "wheat"), "plus de place")
	ferme.vehicle = ""
	ferme.carried = { wheat(50) }
	assert(Travail.offer(Config, ferme, "field", "wheat") == "putback" and not Travail.returnable(Config, ferme, "field", "wheat"), "mains pleines : un appui suffit")
	assert(select(2, Travail.answer(Config, ferme, "field", "wheat")) == "full", "la réserve est pleine")
end

-- Le rendement : deux blés pour une case, si la chance le veut et s'il y a la place
do
	local ferme = Donnees.new(Config)
	local capacity = Progression.outputFree(Config, ferme, "field")
	assert(select(2, Travail.reap(Config, ferme, "wheat", 1, low)) == 1, "sans l'amélioration, un seul")
	ferme.upgrades.field = { yield = 10 }
	assert(select(2, Travail.reap(Config, ferme, "wheat", 1, low)) == 2 and ferme.output.field.wheat[1] == 3 and ferme.xp.field == 3, "deux, et un XP chacun")
	assert(select(2, Travail.reap(Config, ferme, "wheat", 1, function()
		return 0.51
	end)) == 1, "pas de chance")
	ferme.output.field = { wheat = { capacity - 1, 0, 0 } }
	assert(select(2, Travail.reap(Config, ferme, "wheat", 1, low)) == 1 and Progression.outputFree(Config, ferme, "field") == 0, "une seule place : un seul")
end

-- L'outil vient tout seul en main
do
	local ready = { hoe = true, seed = true, can = true }
	assert(Travail.bestTool("hoe", { hoe = 1, seed = 9 }, ready) == "hoe", "il garde le sien tant qu'il sert")
	assert(Travail.bestTool("hoe", { seed = 9, can = 2 }, ready) == "seed", "puis celui qui a le plus à faire")
	assert(Travail.bestTool("seed", { seed = 9, can = 2 }, { hoe = true, can = true }) == "can", "plus de graines : il arrose")
	assert(Travail.bestTool("hoe", { can = 2 }, { hoe = true }) == "can", "le seau vide vient quand même, pour dire de le remplir")
	assert(Travail.bestTool("hoe", {}, ready) == nil, "rien à faire")
end

-- Récolte dorée : dix fois plus, une fois sur 120, dans la limite de la place
do
	local function ferme(): any
		local one: any = Donnees.new(Config)
		one.seeds = { 20, 0, 0 }
		Travail.ensurePlots(Config, one)
		Travail.work(Config, one, "hoe", 1, 1, 0, low)
		Travail.work(Config, one, "seed", 1, 1, 0, low)
		return one
	end
	local golden = Config.Field.golden
	local function reap(one: any, last: number): any
		local draws = 0
		return Travail.work(Config, one, "hoe", 1, 1, 1000, function()
			draws += 1
			return if draws == 1 then 0 else last -- la rareté, puis la chance
		end)
	end
	local lucky = ferme()
	local result = reap(lucky, 1 - golden.chance / 2)
	assert(result.golden == golden.times and Caisses.count(lucky.output.field) == golden.times, "dix blés d'une case")
	assert(result.harvests[1].n == golden.times and lucky.xp.field == golden.times, "l'étiquette et l'XP suivent")
	local plain = ferme()
	assert(reap(plain, 1 - golden.chance * 1.01).golden == nil and Caisses.count(plain.output.field) == 1, "une récolte ordinaire")
	local full = ferme()
	local room = Progression.outputFree(Config, full, "field")
	full.output.field = { wheat = { room - 3, 0, 0 } }
	assert(reap(full, 0.9999).golden == 3 and Progression.outputFree(Config, full, "field") == 0, "jamais plus que la place")
end

print("Travail OK")
