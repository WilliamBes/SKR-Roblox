local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Etal = require("../src/shared/Etal")
local Progression = require("../src/shared/Progression")

local BATCH, KEEP = Config.Stall.batch, Config.Stall.keep

local function crate(item: string, rarity: number, n: number): any
	return { item = item, rarity = rarity, n = n, cap = Config.CrateSize }
end
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- Son bouton : après le porteur, moins cher que le livreur
local data = Donnees.new(Config)
local button = Progression.button(Config, "stall")
assert(Progression.buttonState(Config, data, button) == "hidden", "pas avant le porteur")
data.owned.porter = true
assert(Progression.buttonState(Config, data, button) == "ready", "puis à acheter")
assert(button.price < Progression.button(Config, "courier").price, "avant le livreur")

data.barn = { crate("wheat", 1, 40) }
data.money = 0
assert(Etal.sell(Config, data) == 0 and data.barn[1].n == 40, "rien sans l'étal")
data.owned.stall = true

-- Au prix normal, sans compter comme une vente au village
local amount, item, count = Etal.sell(Config, data)
assert(item == "wheat" and count == BATCH and near(amount, BATCH * Config.Items.wheat.price), "du blé au prix normal")
assert(near(data.money, amount) and near(data.earned, amount) and data.barn[1].n == 40 - BATCH and data.sales == 0, "argent reçu, caisse entamée")

-- Le blé des poules reste au stockage
data.owned.coop = true
assert(Etal.sell(Config, data) == 0, "pas assez de blé pour en vendre")
data.barn = { crate("wheat", 1, KEEP + 1) }
local _, _, one = Etal.sell(Config, data)
assert(one == 1 and data.barn[1].n == KEEP, "seulement ce qui dépasse")

-- L'article le plus cher d'abord, jamais les rares ni les légendaires ; une caisse vidée libère sa place
data.barn = { crate("egg", 2, 50), crate("wheat", 1, KEEP * 2), crate("egg", 1, 50), crate("egg", 1, 1) }
local _, sold = Etal.sell(Config, data)
assert(sold == "egg" and #data.barn == 3, "la caisse presque vide part en premier")
assert(data.barn[1].n == 50 and data.barn[3].n == 50 - (BATCH - 1), "les rares restent")
data.barn = { crate("egg", 2, 50), crate("brioche", 3, 50) }
assert(Etal.sell(Config, data) == 0 and #data.barn == 2, "rien que du rare : il attend")

print("Etal OK")
