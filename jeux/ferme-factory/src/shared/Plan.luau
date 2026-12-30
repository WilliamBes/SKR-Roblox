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

-- Le milieu de la ferme, d'une clôture de côté à l'autre : l'allée n'y passe pas, elle a plus de place côté bâtiments
function Plan.milieu(config: any): number
	return (config.Map.farmSides[1] + config.Map.farmSides[2]) / 2
end

-- Où est le panneau de graine de la parcelle p
function Plan.panneauGraine(config: any, p: number): { number }
	local spot, sign = config.Farm.parcels[p], config.Farm.seedSign
	return { spot[1] + sign[1], spot[2] + sign[2] }
end

-- (x, z), dans le repère d'une ferme, est-il entre ses clôtures, élargies de marge ?
function Plan.cloture(config: any, x: number, z: number, marge: number?): boolean
	local map, room = config.Map, marge or 0
	return x >= map.farmSides[1] - room and x <= map.farmSides[2] + room and math.abs(z) <= map.farmDepth / 2 + room
end

-- (x, z), depuis le centre du village, est-il sur une des quatre fermes, élargie de marge ?
function Plan.surFerme(config: any, x: number, z: number, marge: number?): boolean
	local at = config.Map.farmDistance
	return Plan.cloture(config, -z, x - at, marge)
		or Plan.cloture(config, x, z - at, marge)
		or Plan.cloture(config, z, -x - at, marge)
		or Plan.cloture(config, -x, -z - at, marge)
end

-- Les chemins et la route qui partent de l'allée, dans l'ordre, en z ; sides : de quels côtés (-1 vers les bâtiments, 1 vers les
-- champs)
function Plan.departs(config: any): { { z: number, width: number, sides: { number } } }
	local farm = config.Farm
	local list = { { z = farm.garageRoad.z, width = farm.garageRoad.width, sides = { -1 } } }
	for _, z in farm.paths do
		table.insert(list, { z = z, width = farm.pathWidth, sides = { -1, 1 } })
	end
	for _, trail in farm.trails do
		if trail.from[1] == -farm.laneWidth / 2 then
			table.insert(list, { z = trail.from[2], width = trail.width, sides = { -1 } })
		end
	end
	table.sort(list, function(a, b)
		return a.z < b.z
	end)
	return list
end

-- Où la bordure de l'allée s'ouvre de ce côté : { de, à }, en z. Les trottoirs s'y arrondissent.
function Plan.ouvertures(config: any, side: number): { { number } }
	local list = {}
	for _, depart in Plan.departs(config) do
		if table.find(depart.sides, side) then
			local half = depart.width / 2 + config.Farm.sidewalk
			table.insert(list, { depart.z - half, depart.z + half })
		end
	end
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

-- Ce dont la terre d'un chemin dépasse de sa largeur, là où deux morceaux se touchent
Plan.RIVE = 0.45

-- Un chemin s'évase en rejoignant un autre : de combien, de chaque côté
function Plan.evase(config: any, width: number): number
	return width * config.Farm.flare
end

-- Rayon de l'axe d'un virage
function Plan.courbe(config: any, width: number): number
	return width / 2 + config.Farm.bend
end

-- Ce que le départ d'un chemin large de width prend sur l'autre, de chaque côté de son axe
function Plan.embouchure(config: any, width: number): number
	return width / 2 + Plan.RIVE + Plan.evase(config, width)
end

-- Un morceau de chemin de terre, large de width (voir server/Modeles/Terre). droit : de from à to. croisee : autour de at, le long de
-- way ; un chemin large de branch part vers chacun des departs. virage : à l'angle at, de way vers sa droite. bout : fin
-- arrondie, vers way. fourche : les length derniers studs avant at, d'où un petit chemin se détache à aside de l'axe
export type Morceau = {
	genre: string,
	width: number,
	from: { number }?,
	to: { number }?,
	at: { number }?,
	way: { number }?,
	branch: number?,
	departs: { { number } }?,
	aside: number?,
	length: number?,
}

-- way : sa direction ; cuts : ses croisements, à at studs du début
type Chemin = { from: { number }, to: { number }, way: { number }, length: number, width: number, cuts: { { at: number, branch: number, departs: { { number } } } } }

local function chemin(from: { number }, to: { number }, width: number): Chemin
	local dx, dz = to[1] - from[1], to[2] - from[2]
	local length = math.sqrt(dx * dx + dz * dz)
	return { from = from, to = to, way = { dx / length, dz / length }, length = length, width = width, cuts = {} }
end

-- Coupe un chemin à ses croisements. debut, fin : ce que d'autres morceaux couvrent déjà à ses bouts
local function couper(config: any, list: { Morceau }, path: Chemin, debut: number, fin: number)
	local function point(at: number): { number }
		return { path.from[1] + path.way[1] * at, path.from[2] + path.way[2] * at }
	end
	table.sort(path.cuts, function(a, b)
		return a.at < b.at
	end)
	local at = debut
	for _, cut in path.cuts do
		local half = Plan.embouchure(config, cut.branch)
		table.insert(list, { genre = "droit", width = path.width, from = point(at), to = point(cut.at - half) })
		table.insert(list, { genre = "croisee", width = path.width, at = point(cut.at), way = path.way, branch = cut.branch, departs = cut.departs })
		at = cut.at + half
	end
	table.insert(list, { genre = "droit", width = path.width, from = point(at), to = point(path.length - fin) })
end

-- D'où partent, depuis l'axe de l'allée, les chemins qui la quittent : là où finit leur évasement, tant qu'elle est en terre
function Plan.abord(config: any, width: number): number
	return (config.Farm.laneWidth + 1) / 2 + Plan.RIVE + Plan.evase(config, width)
end

-- Tous les petits chemins d'une ferme, raccordés entre eux. Ceux qui quittent l'allée commencent à Plan.abord
function Plan.chemins(config: any): { Morceau }
	local farm = config.Farm
	local start = Plan.abord(config, farm.pathWidth)
	local paths: { Chemin }, list: { Morceau } = {}, {}
	for _, z in farm.paths do
		for i, side in { -1, 1 } do
			table.insert(paths, chemin({ side * start, z }, { farm.pathEnds[i], z }, farm.pathWidth))
		end
	end
	for _, trail in farm.trails do
		local fromLane = trail.from[1] == -farm.laneWidth / 2
		table.insert(paths, chemin(if fromLane then { -start, trail.from[2] } else trail.from, trail.to, trail.width))
	end
	local dock
	for _, path in farm.rest.paths do
		table.insert(paths, chemin(path.from, path.to, farm.rest.pathWidth))
		dock = if path.dock then paths[#paths] else dock
	end
	local covered: { { number } } = {}
	for i, path in paths do
		covered[i] = { 0, 0 }
		for e, spot in { path.from, path.to } do
			-- De ce bout vers le reste du chemin
			local back = if e == 1 then path.way else { -path.way[1], -path.way[2] }
			local free = e == 2 and path ~= dock
			for j, other in paths do
				local dx, dz = spot[1] - other.from[1], spot[2] - other.from[2]
				local at, aside = dx * other.way[1] + dz * other.way[2], dx * other.way[2] - dz * other.way[1]
				if i == j or math.abs(aside) > 0.01 or at < -0.01 or at > other.length + 0.01 then
					continue
				end
				free = false
				if at > 0.01 and at < other.length - 0.01 then
					covered[i][e] = other.width / 2 + Plan.RIVE + Plan.evase(config, path.width)
					table.insert(other.cuts, { at = at, branch = path.width, departs = { back } })
					break
				end
				-- Bout à bout : un virage, à poser une seule fois
				covered[i][e] = Plan.courbe(config, path.width)
				if i < j then
					local beside = if at < 0.01 then other.way else { -other.way[1], -other.way[2] }
					local right = beside[1] * -back[2] + beside[2] * back[1] > 0
					table.insert(list, { genre = "virage", width = path.width, at = spot, way = if right then back else beside })
				end
				break
			end
			if free then
				local half = path.width / 2
				covered[i][e] = half
				table.insert(list, { genre = "bout", width = path.width, at = { spot[1] + back[1] * half, spot[2] + back[2] * half }, way = path.way })
			end
		end
	end
	for i, path in paths do
		couper(config, list, path, covered[i][1], covered[i][2])
	end
	return list
end

-- L'allée tant qu'elle est en terre, avec le départ de tous ses chemins et, au bout, de celui du verger
function Plan.allee(config: any): { Morceau }
	local farm = config.Farm
	local path = chemin({ 0, -config.Map.farmDepth / 2 }, { 0, farm.laneEnd }, farm.laneWidth + 1)
	for _, depart in Plan.departs(config) do
		local ways = {}
		for _, side in depart.sides do
			table.insert(ways, { side, 0 })
		end
		table.insert(path.cuts, { at = depart.z - path.from[2], branch = depart.width, departs = ways })
	end
	local list: { Morceau } = {}
	couper(config, list, path, 0, farm.fork)
	table.insert(list, { genre = "fourche", width = path.width, at = path.to, way = path.way, branch = farm.rest.pathWidth, aside = -farm.rest.paths[1].from[1], length = farm.fork })
	return list
end

-- Ce que ces morceaux couvrent en plus de leurs parties droites
local function arrondis(config: any, list: { Sol }, morceaux: { Morceau })
	local top = config.Ground.path
	for _, piece in morceaux :: { any } do
		local at, way, half = piece.at, piece.way, piece.width / 2
		if piece.genre == "bout" then
			table.insert(list, disque("chemin", at[1], at[2], half, top))
		elseif piece.genre == "virage" then
			local radius = Plan.courbe(config, piece.width)
			-- Du cœur du virage vers son angle
			local dx, dz = -way[1] + way[2], -way[2] - way[1]
			local turn = disque("chemin", at[1] - dx * radius, at[2] - dz * radius, radius + half, top)
			turn.quart = { dx, dz }
			table.insert(list, turn)
		elseif piece.genre == "croisee" then
			-- L'évasement, en trois bandes de plus en plus étroites
			local flare = Plan.evase(config, piece.branch)
			local wide, reach = Plan.embouchure(config, piece.branch), half + Plan.RIVE + flare
			local before = 0
			for i = 1, 3 do
				local broad = wide - flare * math.sin(math.rad((i - 1) * 30))
				local far = reach - flare * math.cos(math.rad(i * 30))
				for _, out in piece.departs do
					local x0, x1 = at[1] + out[1] * before, at[1] + out[1] * far
					local z0, z1 = at[2] + out[2] * before, at[2] + out[2] * far
					table.insert(list, rect("chemin", x0 - out[2] * broad, x1 + out[2] * broad, z0 - out[1] * broad, z1 + out[1] * broad, top))
				end
				before = far
			end
		elseif piece.genre == "fourche" then
			-- Au bout, elle est large de tout ce qui la sépare du bord du petit chemin
			local out = math.abs(piece.aside) + piece.branch / 2
			table.insert(list, rect("chemin", 0, -math.sign(piece.aside) * out, at[2] - piece.length, at[2], top))
		end
	end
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
		for i, side in { -1, 1 } do
			table.insert(list, rect("chemin", side * lane, farm.pathEnds[i], z - farm.pathWidth / 2, z + farm.pathWidth / 2, ground.path))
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
	arrondis(config, list, Plan.chemins(config))
	if not paved then
		arrondis(config, list, Plan.allee(config))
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
	local inside = Plan.cloture(config, x, z)
	return (dessus(Plan.ferme(config, paved), x, z, if inside then config.Ground.lawn else 0, "herbe"))
end

-- Un disque de rayon radius autour de (x, z) est-il hors de tous les sols de la ferme ? enTerre : son allée n'est pas goudronnée
function Plan.libreFerme(config: any, x: number, z: number, radius: number, enTerre: boolean?): boolean
	for _, sol in Plan.ferme(config, not enTerre) do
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
