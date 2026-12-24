-- Le plan de la carte : routes, trottoirs et chemins se touchent sans se chevaucher, et rien ne pousse dessus.
local Config = require("../src/shared/Config")
local Plan = require("../src/shared/Plan")

local farm, map, ground = Config.Farm, Config.Map, Config.Ground
local lane, walk = farm.laneWidth / 2, farm.sidewalk
local front = -map.farmDepth / 2

-- Des deux côtés de l'allée, des trottoirs et des ouvertures qui se suivent de l'entrée jusqu'au bout
for _, side in { -1, 1 } do
	local pieces, openings = Plan.trottoirs(Config, side), Plan.ouvertures(Config, side)
	assert(#pieces == #openings + 1, "un trottoir entre deux ouvertures")
	assert(pieces[1][1] == front and pieces[#pieces][2] == farm.laneEnd, "d'un bout à l'autre")
	for i, piece in pieces do
		assert(piece[2] - piece[1] >= 1, `trottoir trop court : {side}, {i}`)
		assert(not openings[i] or piece[2] == openings[i][1], "sans trou")
	end
end

-- Hauteur du sol : on monte d'une petite marche sur les trottoirs, qu'un véhicule franchit
local function height(x: number, z: number, paved: boolean): number
	return Plan.hauteur(Config, x, z, paved)
end
assert(height(0, -50, true) == ground.road and height(0, -50, false) == ground.path, "l'allée, goudronnée ou en terre")
assert(height(lane + walk / 2, -110, true) == ground.walk and height(lane + walk / 2, -110, false) == ground.lawn, "un trottoir une fois goudronnée")
assert(height(lane + walk / 2, farm.paths[1], true) == ground.road, "le trottoir s'ouvre devant un chemin")
assert(height(-lane - walk - 1, farm.paths[1] - farm.pathWidth / 2 - 1, true) == ground.lawn, "l'angle du trottoir ne déborde pas sur l'herbe")
assert(height(60, farm.paths[2], true) == ground.path and height(70, 130, true) == ground.lawn, "chemin, puis herbe")
assert(ground.walk - ground.road < 1.2, "marche franchissable")
-- Au village : la boucle, ses trottoirs, une rue, la place et la route du magasin
local centre = -map.farmDistance
assert(height(0, centre + map.ring, true) == ground.road, "la boucle")
assert(height(40, centre + map.ring + map.roadWidth / 2 + 2, true) == ground.walk, "son trottoir")
assert(height(0, centre + map.ring - 30, true) == ground.road and height(map.streetWidth / 2 + 2, centre + map.ring - 30, true) == ground.walk, "une rue et son trottoir")
assert(height(35, centre + 20, true) == ground.plaza, "la place")
local shop = map[map.places[1].at]
for _, place in map.places do
	if place.road then
		shop = map[place.at]
	end
end
-- De la première ferme, le village est tourné d'un quart de tour
assert(height(-shop[2] * 0.72, centre + shop[1] * 0.72, true) == ground.road, "la route du magasin de véhicules")

-- Les maisons ne sont sur aucun sol, et leurs jardins n'empiètent ni sur la boucle, ni sur un sentier, ni l'un sur l'autre
local function corners(i: number, margin: number): { { number } }
	local house = Plan.maison(Config, i)
	local fx, fz = house.front[1], house.front[2]
	local list = {}
	for _, ahead in { house.lot.front - margin, 0, margin - house.lot.back } do
		for _, s in { -1, 0, 1 } do
			local aside = s * (house.lot.width / 2 - margin)
			table.insert(list, { house.x + fx * ahead - fz * aside, house.z + fz * ahead + fx * aside })
		end
	end
	return list
end
for i in map.houses do
	local house = Plan.maison(Config, i)
	for _, corner in corners(i, 0.6) do
		for _, sol in Plan.village(Config) do
			assert(sol.genre == "pas" or sol.genre == "placette" or not Plan.dans(sol, corner[1], corner[2]), `jardin {i} sur : {sol.genre}`)
		end
		assert(math.abs(Plan.boucle(Config, corner[1], corner[2]) - map.ring) > map.roadWidth / 2 + map.sidewalk, `jardin {i} sur la boucle`)
	end
	-- Le chemin de la porte mène à un autre chemin
	local last = house.path[2]
	local joined = false
	for _, sol in Plan.village(Config) do
		joined = joined or ((sol.genre == "sentier" or sol.genre == "placette") and Plan.dans(sol, last[1], last[2], 0.1))
	end
	assert(joined, `la porte {i} ne mène nulle part`)
	assert((last[1] - house.path[1][1]) ^ 2 + (last[2] - house.path[1][2]) ^ 2 > 9, `le chemin de la porte {i} est trop court`)
end
for i, house in map.houses do
	for _, sol in Plan.village(Config) do
		assert(sol.genre == "pas" or not Plan.dans(sol, house[1], house[2], map.houseRadius * 0.7), `maison {i} sur : {sol.genre}`)
	end
	assert(math.abs(Plan.boucle(Config, house[1], house[2]) - map.ring) > map.roadWidth / 2 + map.sidewalk + map.houseRadius * 0.7, `maison {i} sur la boucle`)
	for j = i + 1, #map.houses do
		local other = map.houses[j]
		assert((house[1] - other[1]) ^ 2 + (house[2] - other[2]) ^ 2 > (map.houseRadius * 1.4) ^ 2, `maisons {i} et {j} l'une sur l'autre`)
	end
end

-- Rien ne pousse sur un sol
assert(not Plan.libreFerme(Config, 0, 0, 0.5) and not Plan.libreFerme(Config, lane + 2, -110, 0.5), "ni sur l'allée, ni sur le trottoir")
assert(not Plan.libreFerme(Config, farm.garageRoad.court[1], farm.garageRoad.court[2], 0.5), "ni devant le garage")
assert(Plan.libreFerme(Config, 100, 140, 1), "au fond, l'herbe est libre")
assert(not Plan.libreVillage(Config, 0, 0, 1) and not Plan.libreVillage(Config, map.ring, 0, 1), "ni sur la place, ni sur la boucle")
assert(not Plan.libreVillage(Config, map.houses[1][1] + 9, map.houses[1][2] - 8, 0.5), "ni dans un jardin")

-- L'herbe sauvage s'arrête avant les plates-bandes, les haies et le mobilier des jardins
local sentier = map.lane.at - map.lane.width / 2
assert(Plan.libreVillage(Config, sentier - 1.5, 45, 0.4) and not Plan.libreVillage(Config, sentier - 1.5, 45, 0.4, true), "ni dans une plate-bande")
assert(Plan.libreVillage(Config, sentier - 3, 45, 0.4, true), "plus loin, l'herbe pousse")
for i, house in map.houses do
	assert(not Plan.libreVillage(Config, house[1], house[2], 0.4, true), `ni dans la maison {i}`)
	assert(Plan.maison(Config, i) == Plan.maison(Config, i), "une maison ne se calcule qu'une fois")
end

print("Plan OK")
