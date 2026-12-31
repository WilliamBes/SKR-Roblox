local Atelier = require("../src/shared/Atelier")
local Boutique = require("../src/shared/Boutique")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Progression = require("../src/shared/Progression")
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
assert(advance(0) == "water" and goal(1) == "refill", "le blé pousse : en attendant, compléter le seau")
data.tankWater, data.money = 0, 0
assert(goal(1) == "wait", "pas d'eau ni d'argent : rien à compléter, le blé pousse")
data.money = 1
data.can = Travail.tools(Config, data).can
assert(goal(1) == "wait", "seau plein : le blé pousse")
data.can = 10
assert(goal(30) == "harvest", "mûr : récolter")
work("hoe", 30)
assert(advance(30) == "harvest" and goal(30) == "take", "prendre la caisse")
Travail.takeCrate(Config, data, "field")
assert(advance(30) == "take" and goal(30) == "ride", "monter sur le gyropode")
data.vehicle = "gyro"
assert(advance(30) == "ride" and goal(30) == "sell", "vendre")
data.vehicle = ""
Travail.putBack(Config, data, "field", "wheat")
assert(advance(30) == "" and goal(30) == "take", "caisse reposée : la reprendre, sans reculer d'étape")
data.sales = 1
assert(advance(30) == "sell" and goal(30) == "seeds", "première vente, puis acheter des graines")
data.money = 1
assert(Boutique.buyBag(Config, data, 1, "wheat", low))
assert(advance(30) == "seeds", "premier sac")

-- La première amélioration : la houe, dès qu'il a de quoi la payer
local first = Tutoriel.FIRST_UPGRADE
local price = Progression.branch(Config, first.building, first.key).costs[1]
local guide = Tutoriel.guide(Config, data, 30)
assert(guide.goal == "topup" and guide.save.price == price, "tout dépensé en graines : vendre encore un peu")
data.money = price
assert(goal(30) == "upgrade", "l'acheter")
assert(Progression.upgrade(Config, data, first.building, first.key), "achetée")
assert(advance(30) == "upgrade" and data.tutorial == Tutoriel.WHEAT_DONE, "fin de la partie blé")

-- Deuxième partie : le fermier, le poulailler jusqu'au premier œuf, puis le premier tapis roulant
data.carried = {}
data.money, data.earned = 1, 0
local farmerPrice = Progression.button(Config, "farmer").price
guide = Tutoriel.guide(Config, data, 30)
assert(guide.goal == "earn" and guide.save.price == farmerPrice and guide.done == nil, "vendre pour le prix du fermier")
data.money, data.earned = farmerPrice, farmerPrice
data.xp.field = 0
assert(goal(30) ~= "buyfarmer" and Tutoriel.guide(Config, data, 30).total == nil, "de quoi payer, mais pas le niveau : encore du blé")
data.xp.field = 20
assert(goal(30) == "buyfarmer", "l'engager")
assert(Progression.buy(Config, data, "farmer") and advance(30) == "farmer", "engagé")
data.money, data.earned = 1, farmerPrice
local coopPrice = Progression.button(Config, "coop").price
guide = Tutoriel.guide(Config, data, 30)
assert(guide.goal == "earn" and guide.save.price == coopPrice and guide.done == nil, "vendre pour le prix du poulailler")
data.output.field = { wheat = { 10, 0, 0 } }
assert(goal(30) == "earn", "du blé attend : le but ne change pas")
data.carried = { { item = "wheat", rarity = 1, n = 10, cap = 100 } }
assert(goal(30) == "earn", "une caisse dans les bras : toujours le même but")
data.carried, data.output.field = {}, nil
assert(Tutoriel.guide(Config, data, 30).save.money == 0, "ce qui a payé le fermier ne compte plus")
data.earned, data.money = farmerPrice + coopPrice, coopPrice - 0.8
guide = Tutoriel.guide(Config, data, 30)
assert(guide.goal == "topup" and guide.save.money == coopPrice - 0.8, "assez vendu, mais des graines ont coûté : compléter")
data.money = coopPrice
assert(goal(30) == "buycoop", "l'acheter")
data.owned.coop = true
data.can = 0
assert(advance(30) == "coop" and goal(30) == "fill", "de l'eau d'abord")
data.can = 16
data.output.field = { wheat = { 10, 0, 0 } }
assert(goal(30) == "take", "puis du blé dans les bras")
Travail.takeCrate(Config, data, "field")
assert(goal(30) == "feed", "le porter au poulailler")
Atelier.feed(Config, data, "coop")
assert(advance(30) == "feed" and goal(30) == "hatch", "l'œuf arrive")
Atelier.step(Config, data, "coop", 20, low)
assert(advance(30) == "" and goal(30) == "egg", "le ramasser")
Travail.takeCrate(Config, data, "coop")
local beltPrice = Progression.button(Config, "beltCoop").price
data.money = 0
assert(advance(30) == "egg" and goal(30) == "earn", "premier œuf : vendre pour le tapis")
data.money, data.xp.coop = beltPrice, 1
data.input.coop = { wheat = { 10, 0, 0 } }
assert(goal(30) == "lay", "il manque le niveau : quelques œufs de plus")
data.input.coop = {}
data.carried = {}
assert(goal(30) == "take" or goal(30) == "hoe" or goal(30) == "seeds" or goal(30) == "plant", "plus rien à manger : du blé")
data.xp.coop = 4
assert(goal(30) == "buybelt", "l'acheter")
assert(Progression.buy(Config, data, "beltCoop") and advance(30) == "belt" and goal(30) == "vehicles", "premier tapis : aller voir le vendeur de véhicules")
data.dealer = true
assert(advance(30) == "vehicles" and goal(30) == "fini", "vu : fini")

-- Passé le voir dès l'arrivée : les autres étapes restent à faire
data = Donnees.new(Config)
Travail.ensurePlots(Config, data)
data.dealer = true
assert(advance(0) == "join" and goal(0) == "hoe", "le tutoriel commence au début")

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

-- L'ancien tutoriel fini (douze étapes) passe tout de suite au vendeur ; qui a déjà un véhicule l'a vu
data = Donnees.new(Config)
data.tutorial, data.xp.coop = 12, 5
Donnees.migrate(Config, data)
assert(advance(0) == "" and goal(0) == "vehicles", "il reste le vendeur")
data.vehicles = { bike = true }
assert(advance(0) == "vehicles" and goal(0) == "fini", "déjà client")

-- Le tutoriel fini avant l'arrivée du fermier et du tapis (14 étapes) reste fini ; à jour, une étape 14 en est une comme les autres
data = Donnees.new(Config)
data.tutorial, data.owned.coop, data.xp.coop = 14, true, 5
Donnees.migrate(Config, data)
assert(advance(0) == "" and goal(0) == "fini", "déjà fini")
data.tutorial = 14
Donnees.migrate(Config, data)
assert(data.tutorial == 14 and goal(0) ~= "fini", "une seule fois")

-- Un ancien joueur n'a pas de tutoriel, ni de statistiques
data = Donnees.new(Config)
data.sales = 5
assert(advance(0) == "" and goal(0) == "fini", "déjà vendu")

print("Tutoriel OK")
