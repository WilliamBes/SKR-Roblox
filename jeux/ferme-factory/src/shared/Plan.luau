-- Plan de la carte : tous les sols (routes, trottoirs, chemins, cours…), leur place et leur hauteur. Une seule source pour
-- les modèles, les trajets des employés, le décor (où rien ne doit pousser) et les tests. Module pur.
-- Ferme : repère de la ferme, { x, z } depuis son centre, z négatif vers la route. Village : depuis le centre du village.
local Plan = {}

-- Un sol : rectangle de centre (x, z), large de w selon X et profond de d selon Z, tourné de angle degrés ; ou disque de
-- rayon rond, dont on ne garde qu'un quart si quart donne ses côtés (signes en x et en z)
export type Sol = { genre: string, x: number, z: number, w: number, d: number, top: number, angle: number?, rond: number?, quart: { number }? }

local function rect(genre: string, x0: number, x1: number, z0: number, z1: number, top: number): Sol
	return { genre = genre, x = (x0 + x1) / 2, z = (z0 + z1) / 2, w = math.abs(x1 - x0), d = math.abs(z1 - z0), top = top }
end

local function disque(genre: string, x: number, z: number, radius: number, top: number): Sol
	return { genre = genre, x = x, z = z, w = radius * 2, d = radius * 2, top = top, rond = radius }
end

-- (x, z) est-il sur ce sol, élargi de marge ?
function Plan.dans(sol: Sol, x: number, z: number, marge: number?): boolean
	local room = marge or 0
	local dx, dz = x - sol.x, z - sol.z
	if sol.rond then
		if sol.quart and (dx * sol.quart[1] < -room or dz * sol.quart[2] < -room) then
			return false
		end
		local reach = sol.rond + room
		return dx * dx + dz * dz <= reach * reach
	end
	if sol.angle then
		local angle = math.rad(sol.angle)
		local c, s = math.cos(angle), math.sin(angle)
		dx, dz = dx * c - dz * s, dx * s + dz * c
	end
	return math.abs(dx) <= sol.w / 2 + room and math.abs(dz) <= sol.d / 2 + room
end

----------------------------------------------------------------------------------------------------
-- Ferme

-- Où la bordure de l'allée s'ouvre, d'un côté (side : -1 vers les bâtiments, 1 vers les champs) : { de, à }, en z. Les
-- trottoirs s'y arrondissent.
function Plan.ouvertures(config: any, side: number): { { number } }
	local farm = config.Farm
	local list = {}
	local function open(z: number, width: number)
		table.insert(list, { z - width / 2 - farm.sidewalk, z + width / 2 + farm.sidewalk })
	end
	for _, z in farm.paths do
		open(z, farm.pathWidth)
	end
	if side < 0 then
		open(farm.garageRoad.z, farm.garageRoad.width)
		for _, trail in farm.trails do
			if trail.from[1] == -farm.laneWidth / 2 then
				open(trail.from[2], trail.width)
			end
		end
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	return list
end

-- Morceaux droits du trottoir de ce côté : { de, à }, en z
function Plan.trottoirs(config: any, side: number): { { number } }
	local farm = config.Farm
	local list = {}
	local from = -config.Map.farmDepth / 2
	for _, opening in Plan.ouvertures(config, side) do
		table.insert(list, { from, opening[1] })
		from = opening[2]
	end
	table.insert(list, { from, farm.laneEnd })
	return list
end

-- Où se gare un véhicule du garage, à la place "player" ou "courier" : { x, z } du point au sol autour duquel il est
-- dessiné. inward : entré le nez vers le fond ; il tient alors au même endroit, à l'envers.
function Plan.garee(config: any, place: string, kind: string, inward: boolean?): { number }
	local spot, vehicle = config.Farm.garage.places[place], config.Vehicles[kind]
	local _, ahead, behind = table.unpack(vehicle.size)
	return { spot[1], spot[2] + vehicle.park + (if inward then behind - ahead else 0) }
end

-- (x, z) est-il dans le garage ou dans sa cour ?
function Plan.auGarage(config: any, x: number, z: number): boolean
	local garage, court = config.Farm.garage, config.Farm.garageRoad.court
	return math.abs(x - garage.at[1]) <= garage.size[1] / 2 and math.abs(z - garage.at[2]) <= garage.size[2] / 2
		or math.abs(x - court[1]) <= court[3] / 2 and math.abs(z - court[2]) <= court[4] / 2
end

local fermes: { [any]: { [boolean]: { Sol } } } = {}

-- Tous les sols d'une ferme. paved : allée goudronnée. Les derniers passent par-dessus les premiers à hauteur égale.
function Plan.ferme(config: any, paved: boolean): { Sol }
	local cache = fermes[config]
	if not cache then
		cache = {}
		fermes[config] = cache
	end
	if cache[paved] then
		return cache[paved]
	end
	local farm, ground = config.Farm, config.Ground
	local lane, walk = farm.laneWidth / 2, farm.sidewalk
	local front = -config.Map.farmDepth / 2
	local list: { Sol } = {}
	for name, yard in farm.yards do
		table.insert(list, { genre = "cour." .. name, x = yard[1], z = yard[2], w = yard[3], d = yard[4], top = ground.yard })
	end
	for _, z in farm.paths do
		for _, side in { -1, 1 } do
			table.insert(list, rect("chemin", side * lane, side * farm.pathEnd, z - farm.pathWidth / 2, z + farm.pathWidth / 2, ground.path))
		end
	end
	for _, trail in farm.trails do
		local half = trail.width / 2
		local a, b = trail.from, trail.to
		if a[1] == b[1] then
			table.insert(list, rect("chemin", a[1] - half, a[1] + half, math.min(a[2], b[2]), math.max(a[2], b[2]), ground.path))
		else
			table.insert(list, rect("chemin", math.min(a[1], b[1]), math.max(a[1], b[1]), a[2] - half, a[2] + half, ground.path))
		end
	end
	for _, slab in farm.slabs do
		local half = slab.width / 2
		table.insert(list, rect("dalles", math.min(slab.from[1], slab.to[1]), math.max(slab.from[1], slab.to[1]), slab.from[2] - half, slab.from[2] + half, ground.path))
	end
	-- Les chemins du fond, vers la mare et le verger
	for _, path in farm.rest.paths do
		local half, a, b = farm.rest.pathWidth / 2, path.from, path.to
		local wide, deep = if a[1] == b[1] then half else 0, if a[2] == b[2] then half else 0
		table.insert(list, rect("chemin", math.min(a[1], b[1]) - wide, math.max(a[1], b[1]) + wide, math.min(a[2], b[2]) - deep, math.max(a[2], b[2]) + deep, ground.path))
	end
	local road, court, garage = farm.garageRoad, farm.garageRoad.court, farm.garage
	table.insert(list, { genre = "garage", x = garage.at[1], z = garage.at[2], w = garage.size[1], d = garage.size[2], top = ground.road })
	for _, pad in farm.pads do
		table.insert(list, { genre = "cour", x = pad[1], z = pad[2], w = pad[3], d = pad[4], top = ground.yard })
	end
	table.insert(list, rect(if paved then "route" else "chemin", court[1] + court[3] / 2, -lane, road.z - road.width / 2, road.z + road.width / 2, if paved then ground.road else ground.path))
	table.insert(list, rect(if paved then "route" else "cour", court[1] - court[3] / 2, court[1] + court[3] / 2, court[2] - court[4] / 2, court[2] + court[4] / 2, if paved then ground.road else ground.yard))
	table.insert(list, rect(if paved then "allee" else "chemin", -lane, lane, front, farm.laneEnd, if paved then ground.road else ground.path))
	-- Trottoirs ; tant que l'allée est en terre, il n'y en a pas
	local sides: { number } = if paved then { -1, 1 } else {}
	for _, side in sides do
		for _, piece in Plan.trottoirs(config, side) do
			table.insert(list, rect("trottoir", side * lane, side * (lane + walk), piece[1], piece[2], ground.walk))
		end
		for _, opening in Plan.ouvertures(config, side) do
			table.insert(list, rect("seuil", side * lane, side * (lane + walk), opening[1], opening[2], ground.road))
			for i, z in opening do
				local corner = disque("trottoir", side * (lane + walk), z, walk, ground.walk)
				corner.quart = { -side, if i == 1 then 1 else -1 }
				table.insert(list, corner)
			end
		end
	end
	cache[paved] = list
	return list
end

----------------------------------------------------------------------------------------------------
-- Village

-- Distance au centre, mesurée le long de la boucle : un carré aux coins arrondis. De ring - roadWidth / 2 à ring +
-- roadWidth / 2, c'est la route ; juste avant et juste après, ses trottoirs.
function Plan.boucle(config: any, x: number, z: number): number
	local map = config.Map
	local core = map.ring - map.roadWidth / 2 - map.corner
	local px, pz = math.max(math.abs(x) - core, 0), math.max(math.abs(z) - core, 0)
	if px == 0 and pz == 0 then
		return math.max(math.abs(x), math.abs(z))
	end
	return core + math.sqrt(px * px + pz * pz)
end

-- Rectangle posé sur le rayon qui va du centre vers spot : de from à to depuis le centre, large de width, décalé de aside
local function rayon(genre: string, spot: { number }, from: number, to: number, width: number, top: number, aside: number?): Sol
	local length = math.sqrt(spot[1] ^ 2 + spot[2] ^ 2)
	local ux, uz = spot[1] / length, spot[2] / length
	local middle, shift = (from + to) / 2, aside or 0
	return {
		genre = genre,
		x = ux * middle - uz * shift,
		z = uz * middle + ux * shift,
		w = width,
		d = math.abs(to - from),
		top = top,
		angle = math.deg(math.atan2(ux, uz)),
	}
end

-- Bande droite entre deux points { x, z }
local function bande(genre: string, from: { number }, to: { number }, width: number, top: number): Sol
	local dx, dz = to[1] - from[1], to[2] - from[2]
	return { genre = genre, x = (from[1] + to[1]) / 2, z = (from[2] + to[2]) / 2, w = width, d = math.sqrt(dx * dx + dz * dz), top = top, angle = math.deg(math.atan2(dx, dz)) }
end

export type Maison = {
	x: number,
	z: number,
	front: { number }, -- direction de la façade
	model: number,
	lot: any, -- voir Config.Map.lot
	hamlet: boolean,
	path: { { number } }, -- de la porte au sentier ou à la placette
}

local maisons: { [any]: { Maison } } = {}

-- La maison numéro i du village : son terrain, et le chemin de sa porte
function Plan.maison(config: any, i: number): Maison
	local known = maisons[config] or {}
	maisons[config] = known
	if known[i] then
		return known[i]
	end
	local map = config.Map
	local house = map.houses[i]
	local hamlet = i >= map.hamlet.first
	local length = math.sqrt(house[3] ^ 2 + house[4] ^ 2)
	local fx, fz = house[3] / length, house[4] / length
	local door = map.doors[house[5]]
	local x, z = house[1] - fz * door, house[2] + fx * door
	local from = { x + fx * 6.4, z + fz * 6.4 }
	local to
	if hamlet then
		local at, radius = map.hamlet.at, map.hamlet.radius
		local dx, dz = from[1] - at[1], from[2] - at[2]
		local far = math.sqrt(dx * dx + dz * dz)
		to = { at[1] + dx / far * (radius - 0.4), at[2] + dz / far * (radius - 0.4) }
	else
		local reach = math.abs(house[1] * fx + house[2] * fz) - map.lane.at - map.lane.width / 2 + 0.2
		to = { x + fx * reach, z + fz * reach }
	end
	known[i] = { x = house[1], z = house[2], front = { fx, fz }, model = house[5], lot = if hamlet then map.hamlet.lot else map.lot, hamlet = hamlet, path = { from, to } }
	return known[i]
end

local villages: { [any]: { Sol } } = {}

-- Sols du village, sans la boucle (voir Plan.boucle)
function Plan.village(config: any): { Sol }
	if villages[config] then
		return villages[config]
	end
	local map, ground = config.Map, config.Ground
	local list: { Sol } = {}
	local plaza = map.plaza / 2
	local inner = map.ring - map.roadWidth / 2
	local outer = map.ring + map.roadWidth / 2 + map.sidewalk
	local street, walk = map.streetWidth / 2, map.sidewalk
	for _, axis in { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } } do
		table.insert(list, rayon("trottoir", axis, plaza - 2, inner, (street + walk) * 2, ground.walk))
		table.insert(list, rayon("route", axis, plaza - 2, inner, street * 2, ground.road))
		table.insert(list, rayon("route", axis, outer - walk, outer, config.Farm.laneWidth, ground.road))
	end
	table.insert(list, disque("place", 0, 0, plaza, ground.plaza))
	-- Les trois lieux : leur dalle, et la route ou l'allée qui y mène
	for _, place in map.places do
		local spot = map[place.at]
		local distance = math.sqrt(spot[1] ^ 2 + spot[2] ^ 2)
		local width = if place.road then map.shopRoad.width + map.shopRoad.sidewalk * 2 else map.alley
		if place.road then
			table.insert(list, rayon("trottoir", spot, plaza - 2, distance + place.from, width, ground.walk))
			table.insert(list, rayon("route", spot, plaza - 2, distance + place.from, map.shopRoad.width, ground.road))
		else
			table.insert(list, rayon("allee", spot, plaza - 2, distance + place.from, width, ground.path))
		end
		table.insert(list, rayon("dalle", spot, distance + place.from, distance + place.to, place.width, ground.walk))
	end
	-- Devant chaque rangée de maisons, un sentier ; à chaque porte, un pas-japonais ; au hameau, une placette et son allée
	local lane = map.lane
	for _, axis in { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } } do
		for _, s in { -1, 1 } do
			local function at(aside: number): { number }
				return { axis[1] * lane.at - axis[2] * s * aside, axis[2] * lane.at + axis[1] * s * aside }
			end
			table.insert(list, bande("sentier", at(street + walk), at(lane.to), lane.width, ground.path))
		end
	end
	local hamlet = map.hamlet
	local far = math.sqrt(hamlet.at[1] ^ 2 + hamlet.at[2] ^ 2)
	table.insert(list, rayon("allee", hamlet.at, plaza - 2, far - hamlet.radius + 0.5, map.alley, ground.path))
	table.insert(list, disque("placette", hamlet.at[1], hamlet.at[2], hamlet.radius, ground.path))
	for i = 1, #map.houses do
		local path = Plan.maison(config, i).path
		table.insert(list, bande("pas", path[1], path[2], lane.door, ground.path))
	end
	villages[config] = list
	return list
end

----------------------------------------------------------------------------------------------------

-- Le sol qui se voit en (x, z) parmi ceux de list, posé sur un fond : sa hauteur et son genre
local function dessus(list: { Sol }, x: number, z: number, top: number, genre: string): (number, string)
	for _, sol in list do
		if Plan.dans(sol, x, z) then
			-- Une route coupe le trottoir : elle passe devant, même plus basse
			if sol.genre == "route" or sol.genre == "seuil" or sol.top >= top then
				top, genre = sol.top, sol.genre
			end
		end
	end
	return top, genre
end

-- Hauteur et genre du sol sous (x, z), depuis le centre du village
function Plan.solVillage(config: any, x: number, z: number): (number, string)
	local map, ground = config.Map, config.Ground
	local ring = Plan.boucle(config, x, z)
	local half, walk = map.roadWidth / 2, map.sidewalk
	local top, genre = 0, "herbe"
	if math.abs(ring - map.ring) <= half then
		return ground.road, "route"
	elseif math.abs(ring - map.ring) <= half + walk then
		top, genre = ground.walk, "trottoir"
	end
	return dessus(Plan.village(config), x, z, top, genre)
end

-- Hauteur du sol sous (x, z), dans le repère d'une ferme, village compris
function Plan.hauteur(config: any, x: number, z: number, paved: boolean): number
	local map = config.Map
	if z <= -map.farmDepth / 2 then
		-- Hors de la ferme : les quatre rues se valent, on se place dans celle de la première ferme
		return (Plan.solVillage(config, map.farmDistance + z, -x))
	end
	local inside = math.abs(x) <= map.farmWidth / 2 and z <= map.farmDepth / 2
	return (dessus(Plan.ferme(config, paved), x, z, if inside then config.Ground.lawn else 0, "herbe"))
end

-- Un disque de rayon radius autour de (x, z) est-il hors de tous les sols de la ferme ?
function Plan.libreFerme(config: any, x: number, z: number, radius: number): boolean
	for _, sol in Plan.ferme(config, true) do
		if Plan.dans(sol, x, z, radius) then
			return false
		end
	end
	return true
end

-- Ce qui est planté au bord d'un sol du village, au-delà de sa largeur : plates-bandes des chemins, haies des trois lieux
local BORDURES: { [string]: number } = { sentier = 1.9, allee = 1.8, placette = 1.8, dalle = 2.5 }
-- Ce qui dépasse d'un terrain : la clôture des jardins ; au hameau, où ils sont petits et ouverts, leur mobilier
local CLOTURE, MOBILIER = 0.5, 2.8

-- Touche-t-il un sol du village, boucle comprise ? plante : ses bordures plantées comptent aussi
function Plan.pave(config: any, x: number, z: number, radius: number, plante: boolean?): boolean
	local map = config.Map
	local half = map.roadWidth / 2 + map.sidewalk
	if math.abs(Plan.boucle(config, x, z) - map.ring) <= half + radius then
		return true
	end
	for _, sol in Plan.village(config) do
		if Plan.dans(sol, x, z, radius + (plante and BORDURES[sol.genre] or 0)) then
			return true
		end
	end
	return false
end

-- Est-il hors des sols du village, des maisons et de leurs jardins ? plante : hors de leurs bordures et de leurs clôtures
-- aussi. C'est là que poussent l'herbe et les fleurs sauvages : les jardins sont tondus
function Plan.libreVillage(config: any, x: number, z: number, radius: number, plante: boolean?): boolean
	if Plan.pave(config, x, z, radius, plante) then
		return false
	end
	for i = 1, #config.Map.houses do
		local house = Plan.maison(config, i)
		local room = radius + (if not plante then 0 elseif house.hamlet then MOBILIER else CLOTURE)
		local dx, dz = x - house.x, z - house.z
		local ahead = dx * house.front[1] + dz * house.front[2]
		local aside = math.abs(dz * house.front[1] - dx * house.front[2])
		if aside < house.lot.width / 2 + room and ahead < house.lot.front + room and ahead > -house.lot.back - room then
			return false
		end
	end
	return true
end

return Plan
