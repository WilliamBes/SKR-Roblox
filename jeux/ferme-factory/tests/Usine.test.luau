local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Progression = require("../src/shared/Progression")
local Usine = require("../src/shared/Usine")

local function etats(data: any, fermier: string?): any
	local list = {}
	for _, key in Usine.batiments(Config, data) do
		list[key] = Usine.arret(Config, data, key, fermier)
	end
	return list
end
local function conseil(data: any, fermier: string?): string
	local tip = Usine.conseil(Config, data, etats(data, fermier))
	return tip.key .. " " .. table.concat(tip.args, " ")
end

-- Il arrive avec le fermier et le premier tapis, pas avant
local data = Donnees.new(Config)
assert(not Usine.ouverte(Config, data), "rien au départ")
data.owned.farmer = true
assert(not Usine.ouverte(Config, data), "le fermier ne suffit pas")
data.owned.coop = true
data.owned.beltCoop = true
assert(Usine.ouverte(Config, data), "le premier tapis l'ouvre")
assert(table.concat(Usine.batiments(Config, data), " ") == "field coop", "seulement ce qu'il possède")

-- Le fermier donne l'état du champ
assert(Usine.arret(Config, data, "field", nil).state == "run", "ses plants poussent : il tourne")
assert(Usine.arret(Config, data, "field", "full").state == "full", "plus de place")
assert(Usine.arret(Config, data, "field", "noSeed").lack == "seed", "plus de graines")

-- Le poulailler vide attend du blé ; la cause est remontée jusqu'au champ
assert(Usine.arret(Config, data, "coop").lack == "wheat", "il attend du blé")
assert(conseil(data, "noSeed") == "factory_seeds ", "sans graines, pas de blé : on remonte au fermier")
assert(conseil(data, "noWater") == "factory_bucket ", "pareil sans eau")
assert(conseil(data, nil) == "factory_more name_coop item_wheat name_field", "le champ tourne mais ne suffit pas")
local field = {}
for _, branch in Config.Trees.field do
	field[branch.key] = #branch.costs
end
data.upgrades.field = field
assert(conseil(data, nil) == "factory_bring name_coop item_wheat", "un champ au plus haut ne s'améliore plus")
data.upgrades.field = nil
data.output.field = { wheat = { 50, 0, 0 } }
assert(string.find(conseil(data, nil), "^factory_%a+ name_coop item_wheat"), "du blé attend à la sortie")
data.owned.beltCoop = nil
assert(conseil(data, nil) == "factory_buy name_coop item_wheat name_beltCoop", "le tapis l'apporterait")
data.owned.beltCoop = true

-- Du blé mais pas d'eau, puis plein
data.input.coop = { wheat = { 40, 0, 0 } }
data.water.coop = 0
assert(Usine.arret(Config, data, "coop").lack == "water", "il attend de l'eau")
data.water.coop = 50
assert(Usine.arret(Config, data, "coop").state == "run", "il tourne")
local crate = Progression.crateSize(Config, data, "coop")
data.output.coop = { egg = { crate * Progression.value(Config, data, "coop", "output"), 0, 0 } }
data.input.coop = {}
assert(Usine.arret(Config, data, "coop").state == "full", "plein passe avant le blé qui manque")
assert(conseil(data) == "factory_fullBuy name_coop name_barn", "la grange le viderait")

-- Tout tourne : le prochain achat
data.output.coop, data.input.coop = {}, { wheat = { 40, 0, 0 } }
assert(conseil(data) == "factory_next name_barn", "et ensuite ?")

-- Le lait attend du maïs que personne n'a planté
data.owned.dairy = true
assert(string.find(conseil(data), "^factory_plant name_dairy item_corn"), "il faut en planter")

-- Chaque bâtiment vide donne un conseil, même avec toute la ferme
for _, button in Config.Buttons do
	data.owned[button.key] = true
end
for _, key in Config.Factory.chain do
	local only = { [key] = Usine.arret(Config, data, key) }
	assert(Usine.conseil(Config, data, only).key, "conseil pour : " .. key)
end
data.input, data.output = {}, {}
assert(conseil(data) ~= "", "toute la ferme à l'arrêt")
for _, key in Config.Factory.order do
	assert(Config.Farm.lights[key], "un voyant pour : " .. key)
end

-- La cadence, sur la dernière minute
local releves, made = {}, { field = 100 }
assert(Usine.cadence(Config, releves, made, 0) == nil, "trop tôt")
for t = 1, 200 do
	made.field += if t > 100 then 2 else 1
	made.coop = (made.coop or 0) + (if t % 10 == 0 then 1 else 0)
	local rates = Usine.cadence(Config, releves, made, t)
	if t == 60 then
		assert(rates and rates.field == 60 and rates.coop == 6, "un par seconde")
	end
end
local rates = Usine.cadence(Config, releves, made, 201) :: any
assert(math.abs(rates.field - 120) <= 3, "elle suit le nouveau rythme")
assert(#releves <= Config.Factory.window + 2, "les vieux relevés s'en vont")

print("Usine OK")
