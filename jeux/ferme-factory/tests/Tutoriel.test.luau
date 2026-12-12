local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Travail = require("../src/shared/Travail")
local Tutoriel = require("../src/shared/Tutoriel")

local function low()
	return 0
end

local data = Donnees.new(Config)
Travail.starterBag(Config, data, low)
Travail.ensurePlots(Config, data)

local function advance(now: number): string
	local names = {}
	for _, i in Tutoriel.advance(Config, data, now) do
		table.insert(names, Tutoriel.STEPS[i])
	end
	return table.concat(names, ",")
end

local function goal(now: number): string
	local guide = Tutoriel.guide(Config, data, now)
	return if guide then guide.goal else "fini"
end

local function work(tool: string, now: number)
	for i = 1, Config.Tutorial.cells do
		Travail.work(Config, data, tool, 1, i, now, low)
	end
end

assert(goal(0) == "fini", "rien avant l'arrivée")
assert(advance(0) == "join" and goal(0) == "hoe", "arrivée, puis labourer")
assert(advance(0) == "", "pas deux fois")

Travail.work(Config, data, "hoe", 1, 1, 0, low)
assert(advance(0) == "" and Tutoriel.guide(Config, data, 0).done == 1, "une case sur six")
work("hoe", 0)
assert(advance(0) == "hoe" and goal(0) == "plant", "planter")
work("seed", 0)
assert(advance(0) == "plant" and goal(0) == "water", "arroser")
data.can = 0
assert(goal(0) == "fill", "seau vide : le remplir")
data.can = 16
work("can", 0)
assert(advance(0) == "water" and goal(1) == "wait", "le blé pousse")
assert(goal(30) == "harvest", "mûr : récolter")
work("hoe", 30)
assert(advance(30) == "harvest" and goal(30) == "take", "prendre la caisse")
Travail.takeCrate(Config, data, "field")
assert(advance(30) == "take" and goal(30) == "sell", "vendre")
Travail.putBack(Config, data, "field", "wheat")
assert(advance(30) == "" and goal(30) == "take", "caisse reposée : la reprendre, sans reculer d'étape")
data.sales = 1
assert(advance(30) == "sell" and goal(30) == "fini", "première vente : fini")

-- Une étape sautée est quand même signalée, dans l'ordre
data = Donnees.new(Config)
Travail.ensurePlots(Config, data)
advance(0)
data.carried = { { item = "wheat", rarity = 1, n = 1 } }
assert(advance(0) == "hoe,plant,water,harvest,take", "tout ce qui précède est acquis")

-- Plus de graines : en racheter
data = Donnees.new(Config)
Travail.ensurePlots(Config, data)
advance(0)
work("hoe", 0)
advance(0)
assert(goal(0) == "seeds", "sans graines")

-- Un ancien joueur n'a pas de tutoriel, ni de statistiques
data = Donnees.new(Config)
data.sales = 5
assert(advance(0) == "" and goal(0) == "fini", "déjà vendu")

print("Tutoriel OK")
