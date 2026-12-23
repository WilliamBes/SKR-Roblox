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
	local road, court = farm.garageRoad, farm.garageRoad.court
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
	villages[config] = list
	return list
end

----------------------------------------------------------------------------------------------------

-- Hauteur du sol sous (x, z), dans le repère d'une ferme, village compris
function Plan.hauteur(config: any, x: number, z: number, paved: boolean): number
	local map, ground = config.Map, config.Ground
	local list
	local top = 0
	if z > -map.farmDepth / 2 then
		if math.abs(x) <= map.farmWidth / 2 and z <= map.farmDepth / 2 then
			top = ground.lawn
		end
		list = Plan.ferme(config, paved)
	else
		-- Hors de la ferme : les quatre rues se valent, on se place dans celle de la première ferme
		x, z = map.farmDistance + z, -x
		local ring = Plan.boucle(config, x, z)
		local half, walk = map.roadWidth / 2, map.sidewalk
		if math.abs(ring - map.ring) <= half then
			return ground.road
		elseif math.abs(ring - map.ring) <= half + walk then
			top = ground.walk
		end
		list = Plan.village(config)
	end
	for _, sol in list do
		if Plan.dans(sol, x, z) then
			-- Une route coupe le trottoir : elle passe devant, même plus basse
			top = if sol.genre == "route" or sol.genre == "seuil" then sol.top else math.max(top, sol.top)
		end
	end
	return top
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

-- Et de ceux du village, maisons comprises ?
function Plan.libreVillage(config: any, x: number, z: number, radius: number): boolean
	local map = config.Map
	local half = map.roadWidth / 2 + map.sidewalk
	if math.abs(Plan.boucle(config, x, z) - map.ring) <= half + radius then
		return false
	end
	for _, sol in Plan.village(config) do
		if Plan.dans(sol, x, z, radius) then
			return false
		end
	end
	for _, house in map.houses do
		if (x - house[1]) ^ 2 + (z - house[2]) ^ 2 < (map.houseRadius + radius) ^ 2 then
			return false
		end
	end
	return true
end

return Plan
