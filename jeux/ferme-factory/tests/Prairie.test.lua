local Config = require("../src/shared/Config")
local Prairie = require("../src/shared/Prairie")

local farm = Config.Farm
local function free(x: number, z: number): boolean
	return Prairie.free(Config, x, z, 0.5)
end

assert(free(100, 140), "le fond de la ferme est en herbe")
assert(not free(0, 0), "pas sur l'allée goudronnée")
assert(not free(farm.laneWidth / 2 + 2, 20), "pas sur le bas-côté")
assert(not free(60, farm.paths[1]), "pas sur les allées de terre")
for _, spot in farm.parcels do
	assert(not free(spot[1], spot[2]), "pas sur une parcelle")
end
assert(not free(farm.bikeSpot[1], farm.bikeSpot[2]), "pas sur la place du vélo")
assert(not free(Config.Map.farmWidth, 0), "pas hors de la ferme")

print("Prairie OK")
