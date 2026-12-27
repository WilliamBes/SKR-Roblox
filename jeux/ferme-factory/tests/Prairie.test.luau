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
assert(not free(Config.Map.farmSides[1] - 1, 0) and not free(Config.Map.farmSides[2] + 1, 0), "pas hors de la ferme")
assert(not free(farm.mailbox[1], farm.mailbox[2]), "pas dans la boîte aux lettres")
assert(not free(4, farm.laneEnd + 1), "pas dans la barrière au bout de l'allée")
for _, spot in farm.garageRoad.lamps do
	assert(not free(spot[1], spot[2]), "pas dans un lampadaire de la cour du garage")
end
-- Tant que l'allée est en terre, l'herbe vient jusqu'à son bord ; goudronnée, elle s'arrête derrière les trottoirs
local shoulder = farm.laneWidth / 2 + farm.sidewalk / 2
assert(not Prairie.free(Config, shoulder, 40, 0.3, false), "pas sur un trottoir")
assert(Prairie.free(Config, shoulder + 0.4, 40, 0.3, true), "au bord d'une allée en terre, si")
assert(not Prairie.free(Config, 2, 40, 0.3, true), "mais pas dessus")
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

-- Rien dans un bâtiment à son plus grand : le coin d'un silo de la grange, le bout de la boulangerie, le départ des tuyaux
assert(not free(-90, -20) and not free(-19, 120) and not free(-14, -109.5), "pas dans une annexe")
assert(not free(111, -93) and not free(57, -36), "ni dans le silo à graines, ni dans un tuyau")

-- Hors des fermes : ni la boucle et ses trottoirs, ni les rues, ni une clôture vue du dehors
local map = Config.Map
local function dehors(x: number, z: number): boolean
	return Prairie.dehors(Config, x, z, Config.Grass.reach)
end
local bord = map.ring + map.roadWidth / 2 + map.sidewalk
for z = -98, 98, 7 do -- sans ses virages, qui sont arrondis
	assert(not dehors(map.ring, z) and not dehors(-bord + 1, z) and not dehors(z, bord - 1), "pas sur la boucle ni sur ses trottoirs")
end
assert(not dehors(0, 60) and not dehors(60, 0), "pas sur une rue du village")
local buildings, fields = -map.farmSides[1], map.farmSides[2]
for along = map.farmDistance - map.farmDepth / 2 + 4, map.farmDistance + map.farmDepth / 2 - 4, 9 do
	-- Les bâtiments sont à droite de l'allée en venant du village, sur les quatre fermes
	assert(not dehors(along, buildings + 0.9) and not dehors(-along, -buildings - 0.9), "pas à travers une clôture, côté bâtiments")
	assert(not dehors(-buildings - 0.9, along) and not dehors(buildings + 0.9, -along), "ni sur les deux autres fermes")
	assert(not dehors(along, -fields - 0.9) and not dehors(-along, fields + 0.9), "pas à travers une clôture, côté champs")
end
local middle = map.farmDistance
assert(dehors(middle, buildings + 6) and dehors(middle, -fields - 6), "derrière les clôtures, si")
assert(dehors(-buildings - 6, middle) and dehors(fields + 6, middle), "derrière celles d'à côté aussi")

local taken = {}
assert(Prairie.plante(taken, 0, 0, 1.6) and #taken == 1, "la première plante a la place")
assert(not Prairie.plante(taken, 2, 1, 1) and #taken == 1, "pas l'une dans l'autre")
assert(Prairie.plante(taken, 2, 2, 1) and #taken == 2, "à côté, si")

print("Prairie OK")
