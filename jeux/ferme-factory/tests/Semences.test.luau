local Atelier = require("../src/shared/Atelier")
local Boutique = require("../src/shared/Boutique")
local Caisses = require("../src/shared/Caisses")
local Champ = require("../src/shared/Champ")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local HorsLigne = require("../src/shared/HorsLigne")
local Livraison = require("../src/shared/Livraison")
local Progression = require("../src/shared/Progression")
local Semences = require("../src/shared/Semences")
local Transport = require("../src/shared/Transport")
local Travail = require("../src/shared/Travail")

local function low(): number
	return 0
end
local CORN = Config.Crops.corn

-- Une ferme de deux parcelles, dont le champ est au niveau du maïs
local function farm(): any
	local data = Donnees.new(Config)
	data.sales = 1
	data.xp.field = Progression.xpFor(CORN.level, Config.Levels.field)
	data.upgrades.field = { plots = 1 }
	Travail.ensurePlots(Config, data)
	return data
end

-- Le choix d'une parcelle
local data = farm()
assert(#data.crops == 2 and data.crops[1] == "wheat", "du blé partout au départ, une parcelle après l'autre")
assert(not Semences.choose(Config, data, 3, "corn") and not Semences.choose(Config, data, 1.5, "corn"), "parcelle impossible")
assert(not Semences.choose(Config, data, 1, "egg") and not Semences.choose(Config, data, 1, nil), "culture impossible")
assert(Semences.after(Config, data, 2) == "corn" and Semences.choose(Config, data, 2, "corn"), "du maïs sur la deuxième")
assert(Semences.after(Config, data, 2) == "wheat" and Semences.crop(Config, data, 1) == "wheat", "la première garde son blé")
data.xp.field = 0
assert(not Semences.open(Config, data, "corn") and Semences.crop(Config, data, 2) == "wheat", "sans le niveau, du blé")
assert(not Semences.choose(Config, data, 1, "corn") and #Semences.list(Config, data) == 1, "pas encore ouvert")
assert(Semences.opened(Config, CORN.level - 1, CORN.level) == "corn" and Semences.opened(Config, CORN.level, CORN.level + 1) == nil, "annoncé une fois")

-- Le sac de graines
data = farm()
data.money = 1
assert(select(2, Boutique.buyBag(Config, data, 1, "egg", low)) == "crop", "graines inconnues")
assert(Boutique.buyBag(Config, data, 10, "corn", low) and data.cropSeeds.corn[1] == 10 and data.seeds[1] == 0, "du maïs dans sa réserve")
assert(math.abs(data.money - (1 - 10 * CORN.seedPrice)) < 1e-9, "à son prix")
assert(Boutique.seedRoom(Config, data, "wheat") == Boutique.seedLimit(Config, data), "chaque culture a sa place")
data.xp.field = 0
assert(select(2, Boutique.buyBag(Config, data, 1, "corn", low)) == "crop", "pas avant son niveau")

-- Planter et récolter : ce qui pousse ne change pas avec le choix
data = farm()
data.seeds, data.cropSeeds.corn = { 5, 0, 0 }, { 0, 1, 0 }
Semences.choose(Config, data, 2, "corn")
data.plots[1][1].s, data.plots[2][1].s, data.plots[2][2].s = Champ.TILLED, Champ.TILLED, Champ.TILLED
Travail.work(Config, data, "seed", 1, 1, 0, low)
Travail.work(Config, data, "seed", 2, 1, 0, low)
local wheat, corn = data.plots[1][1], data.plots[2][1]
assert(wheat.c == nil and corn.c == "corn" and corn.r == 2 and data.cropSeeds.corn[2] == 0 and data.seeds[1] == 4, "chacun sa graine")
assert(math.abs(corn.g - wheat.g * CORN.grow) < 1e-9, "le maïs pousse plus lentement")
assert(Travail.work(Config, data, "seed", 2, 2, 0, low).reason == "noSeed", "plus de graines de maïs, même s'il reste du blé")
Semences.choose(Config, data, 2, "wheat")
corn.t = 0
local got = Travail.work(Config, data, "seed", 2, 1, 1, low).harvests[1]
assert(got.item == "corn" and corn.c == nil and Caisses.count(data.output.field, "corn") == got.n, "c'est bien du maïs")

-- Le fermier saute la parcelle sans graines et fait l'autre
data = farm()
data.seeds, data.can = { 5, 0, 0 }, 0
Semences.choose(Config, data, 1, "corn")
assert(Travail.farmerTask(Config, data, 0, nil, nil).p == 2, "il va où il a des graines")
data.seeds = { 0, 0, 0 }
assert(select(2, Travail.farmerTask(Config, data, 0, nil, nil)) == "noSeed", "plus rien à planter")

-- Les caisses : reposer, porter, ranger
data = farm()
data.owned.porter, data.owned.barn = true, true
data.output.field = { corn = { 60, 0, 0 } }
assert(Travail.takeCrate(Config, data, "field") and data.carried[1].item == "corn", "une caisse de maïs dans les bras")
assert(Travail.putAll(Config, data, "field", Config.CropOrder) and #data.carried == 0, "reposée au champ")
local job = Transport.choose(Config, data, {})
assert(job.from == "field" and job.to == "barn" and job.item == "corn", "les porteurs le rangent au stockage")
local sent = { corn = {} }
Transport.load(Config, data, "p", job, 1, sent)
assert(sent.corn.barn == Config.CrateSize and Transport.unload(Config, data, "p") == Config.CrateSize and data.barn[1].item == "corn", "rangé et compté")
assert(Transport.produced(Config, data, "corn") and Atelier.maker(Config, "corn") == "field", "il vient du champ")
data.xp.field = 0
assert(not Transport.active(Config, data, "corn") and Transport.active(Config, data, "field"), "caché tant qu'il n'est pas ouvert")

-- Le livreur rapporte les graines des deux cultures, et rien pour une culture sans parcelle
data = farm()
data.money = 1000
Semences.choose(Config, data, 2, "corn")
Livraison.buy(Config, data, low)
assert(Boutique.seedRoom(Config, data, "corn") == 0, "les graines en route comptent")
Livraison.deliver(data)
assert(data.seeds[1] == Boutique.seedLimit(Config, data) and data.cropSeeds.corn[1] == data.seeds[1], "les deux réserves pleines")
data = farm()
data.money = 1
Semences.choose(Config, data, 2, "corn")
local _, paid = Livraison.buy(Config, data, low)
assert(data.money >= 0 and paid <= 1, "jamais plus que l'argent")
Transport.recover(data)
assert(data.seeds[1] > 0 and data.cropSeeds.corn[1] > 0, "un peu de chaque")
data = farm()
data.money = 1000
Livraison.buy(Config, data, low)
Livraison.deliver(data)
assert(data.seeds[1] > 0 and data.cropSeeds.corn[1] == 0, "pas de maïs s'il n'y en a pas au champ")
data.hauling.courier = { from = "market", to = "field", item = "seed", crates = {}, seeds = { 3, 0, 1 } } :: any
local before = Travail.seedCount(data, "wheat")
Transport.recover(data)
assert(Travail.seedCount(data, "wheat") == before + 4, "un voyage d'avant le maïs rend ses graines")

-- Pendant l'absence, une parcelle de chaque
data = farm()
data.owned.farmer = true
data.seeds, data.cropSeeds.corn, data.tankWater = { 20, 0, 0 }, { 20, 0, 0 }, 1000
Semences.choose(Config, data, 2, "corn")
local away = HorsLigne.run(Config, data, 3600, low)
assert(away.produced.wheat == 20 and away.produced.corn == 20 and away.stop == "noSeed", "les deux récoltes")

print("Semences OK")
