local Chemin = require("../src/shared/Chemin")
local Config = require("../src/shared/Config")

local village = -Config.Map.farmDistance
local front = -Config.Map.farmDepth / 2

local direct = Chemin.route(Config, { 10, 0 }, { 20, -50 })
assert(#direct == 2, "sur la ferme : tout droit")

local out = Chemin.route(Config, { 40, -40 }, { 30, village + 20 })
assert(out[2][1] == 0 and out[2][2] == front and out[3][2] < front, "sortie par le portail")
assert(out[#out][1] == 30, "jusqu'au but")

local back = Chemin.route(Config, { 30, village + 20 }, { 40, -40 })
assert(#back == #out and back[1][1] == 30 and back[#back][1] == 40, "le retour suit l'aller")

-- Où que soit le joueur sur le trajet, la traînée part de lui et ne le renvoie jamais en arrière
local function forward(x: number, target: { number }, step: number)
	for z = village + 60, front + 20 do
		local points = Chemin.route(Config, { x, z }, target)
		assert(points[1][1] == x and points[1][2] == z, "part du joueur")
		assert((points[2][2] - z) * step >= 0, "en arrière à z = " .. z)
	end
end
forward(0, { 20, -85 }, 1) -- de la rue vers sa ferme
forward(4, { -30, village + 20 }, -1) -- de la rue, ou du portail, vers le village

-- Dans la ferme, un bâtiment en travers se contourne par l'allée : du réservoir au poulailler
local tank, coop = Config.Farm.buildings.tank, Config.Farm.buildings.coop
local round = Chemin.route(Config, tank.fill, coop.input)
assert(#round == 4 and math.abs(round[2][1]) <= Config.Farm.laneWidth / 2, "par l'allée")
assert(#Chemin.route(Config, Config.Farm.spawn, tank.fill) == 2, "rien en travers : tout droit")

-- Le garage s'ouvre sur sa cour : on y va par sa route, sans traverser ni les haies ni le réservoir
local garage, road = Config.Farm.garage, Config.Farm.garageRoad
for _, from in { Config.Farm.spawn, { 0, -60 }, { 34, -112 } } do
	local points = Chemin.route(Config, from, garage.places.player)
	assert(points[#points - 1][2] == road.z and points[#points - 1][1] == garage.places.player[1], "par la cour")
end
local exit = Chemin.route(Config, garage.places.courier, { 0, -60 })
assert(exit[2][2] == road.z, "en sortir aussi")
assert(#Chemin.route(Config, garage.places.courier, garage.kiosk) == 2, "d'une place à la borne : tout droit")

-- De l'autre côté de la clôture, on fait le tour par l'avant
local beside = Chemin.route(Config, { Config.Map.farmWidth / 2 + 20, 0 }, { 20, -85 })
assert(beside[2][1] > Config.Map.farmWidth / 2 and beside[2][2] < front and beside[3][2] == front, "par le coin, puis le portail")

-- La fontaine, au centre du village, se contourne
local across = Chemin.route(Config, { 0, village + 60 }, { 0, village - 30 })
assert(#across == 3, "un détour")
assert(math.abs(across[2][1]) >= Config.Tutorial.fountain, "hors de la fontaine")

local marks = Chemin.spread({ { 0, 0 }, { 0, 20 }, { 10, 20 } }, 5, 5, 6, 40)
assert(#marks == 4 and marks[1][2] == 5 and marks[4][2] == 20, "tous les 5, sans toucher l'arrivée")
assert(#Chemin.spread({ { 0, 0 }, { 0, 1000 } }, 5, 5, 0, 12) == 12, "pas plus que le maximum")
assert(#Chemin.spread({ { 0, 0 }, { 0, 0 } }, 5, 5, 0, 12) == 0, "déjà arrivé")

print("Chemin OK")
