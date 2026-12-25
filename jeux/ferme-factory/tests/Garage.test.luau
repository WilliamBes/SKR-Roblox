local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Garage = require("../src/shared/Garage")
local Progression = require("../src/shared/Progression")

local function places(data: any): string
	local now, want = data.garage.now, data.garage.want
	return `{now.player}/{now.courier} {want.player}/{want.courier}`
end
local function settle(data: any)
	Garage.settle(data, "courier")
	Garage.settle(data, "player")
	Garage.settle(data, "courier")
end

for key in Config.Vehicles do
	assert(Config.Engines.kinds[key], "pas de bruit de moteur : " .. key)
end

-- Au départ : le gyropode, et un vélo de service pour le livreur
local data = Donnees.new(Config)
assert(Garage.driven(Config, data, "player") == "gyro" and Garage.driven(Config, data, "courier") == "bike", "départ")
assert(Garage.owns(Config, data, "gyro") and not Garage.owns(Config, data, "bike"), "le gyropode est offert, pas le vélo")
assert(Garage.count(Config, data) == 1 and select(2, Garage.count(Config, data)) == #Config.VehicleOrder, "compte")

-- Le magasin : niveau du personnage, puis argent
data.money = 0
assert(Garage.block(Config, data, "fusée") == "unknown" and Garage.block(Config, data, "gyro") == "owned", "inconnu, déjà à lui")
local why, need = Garage.block(Config, data, "bike")
assert(why == "level" and need == Config.Vehicles.bike.level, "niveau trop bas")
data.xp.player = Progression.xpFor(Config.Vehicles.trike.level, Config.Levels.player)
why, need = Garage.block(Config, data, "trike")
assert(why == "money" and need == Config.Vehicles.trike.price, "pas assez d'argent")
assert(not Garage.buy(Config, data, "trike") and not Garage.owns(Config, data, "trike"), "refusé : rien ne change")
data.money = Config.Vehicles.trike.price + 1
assert(Garage.buy(Config, data, "trike") and data.money == 1 and Garage.owns(Config, data, "trike"), "payé, sans passer par le vélo")
assert(places(data) == "gyro/ trike/", "choisi pour le joueur ; le gyropode ne convient pas au livreur")
assert(not Garage.buy(Config, data, "trike"), "une seule fois")

-- Le véhicule choisi arrive quand l'ancien est vide
data.vehicle = "gyro"
data.carried = { { item = "wheat", rarity = 1, n = 5 } }
assert(Garage.empty(Config, data), "la caisse est dans les bras, pas sur le gyropode")
assert(Garage.settle(data, "player") and Garage.driven(Config, data, "player") == "trike" and not Garage.settle(data, "player"), "changé, une seule fois")
data.vehicle = "trike"
assert(not Garage.empty(Config, data), "une caisse dessus")
data.vehicle, data.carried, data.cargo = "", {}, { { item = "wheat", rarity = 1, n = 5 } }
assert(not Garage.empty(Config, data), "garé, mais chargé")
data.cargo = {}

-- L'ancien véhicule du joueur reste libre : à lui de le confier au livreur, qui l'attend tant qu'il est conduit
data.xp.player, data.money = 1e7, 1e6
assert(Garage.spare(Config, data) == nil, "un gyropode ne va pas au livreur")
assert(Garage.buy(Config, data, "quad") and places(data) == "trike/ quad/", "rien pour le livreur sans l'avoir choisi")
assert(Garage.spare(Config, data) == "trike", "à lui confier")
assert(Garage.assign(Config, data, "courier", "trike") and places(data) == "trike/ quad/trike", "choisi pour le livreur")
assert(Garage.spare(Config, data) == nil, "plus rien de mieux")
assert(not Garage.settle(data, "courier"), "encore conduit par le joueur : il garde son vélo de service")
settle(data)
assert(places(data) == "quad/trike quad/trike", "chacun le sien")
assert(Garage.buy(Config, data, "bike") and places(data) == "quad/trike quad/trike", "un vélo ne remplace personne")
assert(Garage.spare(Config, data) == nil, "ni ne vaut mieux que le sien")

-- Choisir à la main : un même véhicule ne sert pas aux deux
assert(Garage.assign(Config, data, "player", "trike") and places(data) == "quad/trike trike/quad", "échangés")
assert(not Garage.settle(data, "player"), "le livreur est encore sur la route avec")
assert(Garage.settle(data, "courier") and data.garage.now.courier == "", "il le rend et prend son vélo de service")
assert(Garage.settle(data, "player") and Garage.settle(data, "courier"), "puis chacun a le sien")
assert(places(data) == "trike/quad trike/quad", "échange fini")
assert(Garage.assign(Config, data, "courier", "") and data.garage.want.courier == "", "le livreur reprend son vélo de service")
settle(data)
assert(Garage.assign(Config, data, "courier", "trike") and places(data) == "trike/ quad/trike", "le joueur prend alors le meilleur qui reste")
for _, wrong in { { "player", "" }, { "player", "truck" }, { "courier", "gyro" }, { "chef", "bike" }, { "player", 3 }, { "player", "fusée" } } :: { any } do
	assert(not Garage.assign(Config, data, wrong[1], wrong[2]), "refusé : " .. tostring(wrong[2]))
end

-- Changer d'avis avant que l'échange soit fait : le livreur garde le sien, il ne prend pas celui d'un échange abandonné
data.vehicles.truck = true
assert(Garage.assign(Config, data, "player", "quad") and Garage.assign(Config, data, "courier", "trike"), "chacun le sien")
settle(data)
assert(Garage.assign(Config, data, "player", "trike") and places(data) == "quad/trike trike/quad", "échange demandé")
assert(Garage.assign(Config, data, "player", "truck") and places(data) == "quad/trike truck/trike", "échange abandonné")
settle(data)
assert(Garage.assign(Config, data, "player", "trike") and Garage.assign(Config, data, "player", "truck") and places(data) == "truck/trike truck/trike", "rien n'a changé")
-- Une fois l'échange fait, choisir autre chose ne le défait plus
assert(Garage.assign(Config, data, "player", "trike"), "échange demandé")
settle(data)
settle(data)
assert(places(data) == "trike/truck trike/truck", "échange fait")
assert(Garage.assign(Config, data, "player", "quad") and places(data) == "trike/truck quad/truck", "le livreur garde ce qu'il a reçu")

-- Ce que le magasin propose de nouveau à chaque niveau, sans ce qui est déjà à lui
data = Donnees.new(Config)
for _, kind in Config.VehicleOrder do
	local vehicle = Config.Vehicles[kind]
	assert(type(vehicle.price) == "number" and type(vehicle.level) == "number", "prix et niveau : " .. kind)
	local list = Garage.unlocked(Config, data, vehicle.level)
	assert(kind == "gyro" or #list == 1 and list[1] == kind, "débloqué au niveau " .. vehicle.level)
end
data.vehicles.bike = true
assert(#Garage.unlocked(Config, data, Config.Vehicles.bike.level) == 0, "déjà acheté")

-- Une ancienne sauvegarde garde tous les véhicules débloqués dans l'arbre
for rank = 0, #Config.VehicleOrder - 1 do
	local old = Donnees.new(Config)
	old.upgrades.player = { vehicle = rank, walk = 1 }
	Donnees.migrate(Config, old)
	Donnees.migrate(Config, old)
	assert(Garage.count(Config, old) == rank + 1, "véhicules perdus au rang " .. rank)
	assert(Garage.driven(Config, old, "player") == Config.VehicleOrder[rank + 1], "le joueur garde le meilleur")
	assert(Garage.driven(Config, old, "courier") == Config.VehicleOrder[math.max(2, rank)], "le livreur garde le sien")
	assert(old.upgrades.player.vehicle == nil and old.upgrades.player.walk == 3, "les autres branches suivent leur chemin")
end

-- Ferme complète, pour les essais
data = Donnees.new(Config)
Donnees.complete(Config, data)
assert(Garage.count(Config, data) == #Config.VehicleOrder and places(data) == "airship/truck airship/truck", "tout est à lui")

print("Garage OK")
