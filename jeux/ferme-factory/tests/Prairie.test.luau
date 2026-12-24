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
for name, place in farm.garage.places do
	assert(not free(place[1], place[2]), "pas dans le garage : " .. name)
end
assert(not free(farm.signpost[1], farm.signpost[2]), "pas sur le poteau fléché")
assert(not free(farm.character[1], farm.character[2]), "pas sur le panneau du personnage")
assert(not free(Config.Map.farmWidth, 0), "pas hors de la ferme")
for key, belt in Config.Belts do
	local a, b = belt.path[2], belt.path[3]
	assert(not free((a[1] + b[1]) / 2, (a[2] + b[2]) / 2), "pas sur le tapis " .. key)
end

print("Prairie OK")
