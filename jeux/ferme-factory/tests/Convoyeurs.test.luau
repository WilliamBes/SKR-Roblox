local Caisses = require("../src/shared/Caisses")
local Config = require("../src/shared/Config")
local Convoyeurs = require("../src/shared/Convoyeurs")
local Donnees = require("../src/shared/Donnees")

local data = Donnees.new(Config)
data.owned.mill = true
data.output.field = { wheat = { 20, 5, 0 } }
assert(Convoyeurs.move(Config, data, "beltMill", 1) == 0, "pas acheté : rien ne bouge")
data.owned.beltMill = true
assert(Convoyeurs.move(Config, data, "beltMill", 1) == 2, "deux blés par seconde")
assert(Caisses.count(data.output.field) == 23 and Caisses.count(data.input.mill, "wheat") == 2, "de la sortie à l'entrée")
assert(Convoyeurs.move(Config, data, "beltMill", 0.25) == 0 and Convoyeurs.move(Config, data, "beltMill", 0.25) == 1, "les fractions s'additionnent")
assert(Convoyeurs.move(Config, data, "beltMill", 1000) == 22, "jusqu'au dernier")
assert(data.input.mill.wheat[2] == 5, "les raretés suivent")
assert(Convoyeurs.move(Config, data, "beltMill", 1000) == 0, "plus rien")
data.output.field = { wheat = { 1000, 0, 0 } }
assert(Convoyeurs.move(Config, data, "beltMill", 1) <= 3, "l'attente ne s'accumule pas")
Convoyeurs.move(Config, data, "beltMill", 10000)
assert(Caisses.count(data.input.mill) == 150, "arrêt quand l'entrée est pleine")

print("Convoyeurs OK")
