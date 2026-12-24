local Config = require("../src/shared/Config")
local Convoyeurs = require("../src/shared/Convoyeurs")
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
for name, building in farm.buildings do
	for _, key in { "input", "output", "fill" } do
		local spot = building[key]
		local size = if key == "output" then Config.Storage.zone else farm.zone
		for x = -size[1] / 2, if spot then size[1] / 2 else -size[1], 0.5 do
			for z = -size[2] / 2, size[2] / 2, 0.5 do
				assert(not free(spot[1] + x, spot[2] + z), `pas à travers les planches : {name}.{key}`)
			end
		end
	end
end
assert(not free(farm.signpost[1], farm.signpost[2]), "pas sur le poteau fléché")
assert(not free(farm.character[1], farm.character[2]), "pas sur le panneau du personnage")
assert(not free(Config.Map.farmWidth, 0), "pas hors de la ferme")
local look = Config.BeltLook
for _, key in Config.BeltOrder do
	local trace = Convoyeurs.trace(Config, key)
	for distance = 0, trace.length do
		local at = Convoyeurs.lieu(trace, distance)
		assert(at[2] < 0 or at[2] > look.legs or not free(at[1], at[3]), "pas à travers le tapis " .. key)
	end
	for _, spot in Convoyeurs.appuis(Config, key) do
		assert(not free(spot.x, spot.z), "pas dans un pied de pont : " .. key)
	end
end
for _, hole in Convoyeurs.trous(Config) do
	assert(not free((hole[1] + hole[2]) / 2, (hole[3] + hole[4]) / 2), "pas dans une tranchée")
end

print("Prairie OK")
