-- Les trajets des employés : trottoirs, chemins et passages à pied, routes et rond-point au volant. Tout est calculé
-- d'avance sur un réseau fixe : personne ne cherche son chemin. Module pur.
--
-- Repère de la ferme : { x, z }, z négatif vers la route. Un trajet est une ligne de points { x, y, z, allure? } aux
-- virages déjà arrondis ; allure : comment ce point se rejoint, "r" en marche arrière, "a" au volant sur l'asphalte.
local Plan = require("./Plan")

local Trajets = {}

export type Point = { any }
type Troncon = { a: { number }, b: { number }, genre: string }

local function distance(a: { any }, b: { any }): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
end

----------------------------------------------------------------------------------------------------
-- Réseau des piétons

-- Où l'on marche le long de l'allée, depuis son axe : au milieu du trottoir ; sans trottoir, au bord du chemin de terre
local function bord(config: any, paved: boolean): number
	local lane = config.Farm.laneWidth / 2
	return if paved then lane + config.Farm.sidewalk / 2 + 0.35 else lane - 1.6
end

local function troncons(config: any, paved: boolean): { Troncon }
	local farm = config.Farm
	local side = bord(config, paved)
	local front = -config.Map.farmDepth / 2 + 5
	local list: { Troncon } = {}
	local function add(genre: string, ax: number, az: number, bx: number, bz: number)
		table.insert(list, { a = { ax, az }, b = { bx, bz }, genre = genre })
	end
	for _, x in { -side, side } do
		add("trottoir", x, front, x, farm.laneEnd - 3)
	end
	for _, z in farm.paths do
		add("passage", -side, z, side, z)
		add("chemin", farm.pathEnds[1], z, -side, z)
		add("chemin", side, z, farm.pathEnds[2], z)
	end
	for _, trail in farm.trails do
		if not trail.truck then
			add("sentier", trail.from[1], trail.from[2], trail.to[1], trail.to[2])
		end
	end
	for _, slab in farm.slabs do
		add("dalles", -side, slab.from[2], slab.to[1], slab.to[2])
	end
	return list
end

-- D'un lieu au chemin ou aux dalles les plus proches, tout droit selon z
local function acces(list: { Troncon }, spot: { number }): Troncon?
	local best, gap = nil, math.huge
	for _, piece in list do
		local flat = piece.a[2] == piece.b[2] and piece.genre ~= "passage"
		if flat and spot[1] >= math.min(piece.a[1], piece.b[1]) and spot[1] <= math.max(piece.a[1], piece.b[1]) then
			local d = math.abs(piece.a[2] - spot[2])
			if d < gap then
				best, gap = piece, d
			end
		end
	end
	-- Un lieu posé sur le chemin même garde un accès minuscule : c'est lui qui y coupe le tronçon
	return best and { a = spot, b = { spot[1], if gap < 1e-4 then spot[2] + 1e-4 else best.a[2] }, genre = "acces" }
end

local function cle(x: number, z: number): string
	return string.format("%.2f %.2f", x, z)
end

type Noeud = { x: number, z: number, voisins: { { to: string, genre: string, length: number } } }

-- Coupe les tronçons à leurs croisements
local function graphe(list: { Troncon }): { [string]: Noeud }
	local nodes: { [string]: Noeud } = {}
	local function node(x: number, z: number): string
		local key = cle(x, z)
		nodes[key] = nodes[key] or { x = x, z = z, voisins = {} }
		return key
	end
	for i, piece in list do
		local a, b = piece.a, piece.b
		local upright = math.abs(a[1] - b[1]) < 1e-6
		local cuts = { a, b }
		for j, other in list do
			local c, d = other.a, other.b
			local otherUpright = math.abs(c[1] - d[1]) < 1e-6 and math.abs(c[2] - d[2]) > 1e-6
			if j ~= i and otherUpright ~= upright then
				local x, z = if upright then a[1] else c[1], if upright then c[2] else a[2]
				local function within(p: { number }, q: { number }): boolean
					return x >= math.min(p[1], q[1]) - 1e-6 and x <= math.max(p[1], q[1]) + 1e-6 and z >= math.min(p[2], q[2]) - 1e-6 and z <= math.max(p[2], q[2]) + 1e-6
				end
				if within(a, b) and within(c, d) then
					table.insert(cuts, { x, z })
				end
			end
		end
		table.sort(cuts, function(p, q)
			return distance(a, p) < distance(a, q)
		end)
		for k = 1, #cuts - 1 do
			local length = distance(cuts[k], cuts[k + 1])
			if length > 1e-6 then
				local from, to = node(cuts[k][1], cuts[k][2]), node(cuts[k + 1][1], cuts[k + 1][2])
				table.insert(nodes[from].voisins, { to = to, genre = piece.genre, length = length })
				table.insert(nodes[to].voisins, { to = from, genre = piece.genre, length = length })
			end
		end
	end
	return nodes
end

-- Plus court chemin : points { x, z, genre du tronçon qui y mène }
local function chercher(nodes: { [string]: Noeud }, from: string, to: string): { { any } }
	local best, came, done = { [from] = 0 }, {}, {}
	while true do
		local here, value = nil, math.huge
		for key, d in best do
			if not done[key] and d < value then
				here, value = key, d
			end
		end
		if not here or here == to then
			break
		end
		done[here] = true
		for _, link in nodes[here].voisins do
			local d = value + link.length
			if d < (best[link.to] or math.huge) - 1e-9 then
				best[link.to] = d
				came[link.to] = { here, link.genre }
			end
		end
	end
	local line = {}
	local key = to
	while key do
		local step = came[key]
		table.insert(line, 1, { nodes[key].x, nodes[key].z, step and step[2] })
		key = step and step[1]
	end
	return line
end

----------------------------------------------------------------------------------------------------
-- Mise en forme : à droite de l'axe, virages arrondis, hauteur du sol

-- Remplace l'angle au point at par un virage de rayon radius
local function virage(line: { Point }, before: { any }, at: { any }, after: { any }, radius: number, room: number)
	local la, lb = distance(before, at), distance(at, after)
	if la < 1e-6 or lb < 1e-6 then
		table.insert(line, at)
		return
	end
	local ax, az = (at[1] - before[1]) / la, (at[2] - before[2]) / la
	local bx, bz = (after[1] - at[1]) / lb, (after[2] - at[2]) / lb
	local dot, cross = ax * bx + az * bz, ax * bz - az * bx
	local bend = math.atan2(cross, dot)
	if math.abs(bend) < 0.02 then
		table.insert(line, at)
		return
	end
	local cut = math.min(radius * math.tan(math.abs(bend) / 2), la * room, lb * room)
	local real = cut / math.tan(math.abs(bend) / 2)
	local side = if bend > 0 then 1 else -1
	-- Centre du virage, puis des points tous les dix degrés environ
	local sx, sz = at[1] - ax * cut, at[2] - az * cut
	local cx, cz = sx - az * real * side, sz + ax * real * side
	local n = math.max(2, math.ceil(math.abs(bend) / 0.2))
	for i = 0, n do
		local angle = bend * i / n
		local c, s = math.cos(angle), math.sin(angle)
		local ox, oz = sx - cx, sz - cz
		table.insert(line, { cx + ox * c - oz * s, cz + ox * s + oz * c, at[3] })
	end
end

-- Ligne { x, z, _, rayon? } aux angles arrondis
local function arrondir(corners: { { any } }, radius: number): { Point }
	local line: { Point } = { corners[1] }
	for i = 2, #corners - 1 do
		virage(line, corners[i - 1], corners[i], corners[i + 1], corners[i][4] or radius, 0.5)
	end
	table.insert(line, corners[#corners])
	return line
end

-- Décale chaque tronçon vers la droite de qui marche
local function decaler(config: any, axis: { { any } }): { { any } }
	local aside = config.Paths.aside
	-- Tronçons bout à bout : les points alignés sur un même sol ne servent plus
	local pieces = {}
	for i = 2, #axis do
		local a, b = axis[i - 1], axis[i]
		local length = distance(a, b)
		local dx, dz = (b[1] - a[1]) / length, (b[2] - a[2]) / length
		local last = pieces[#pieces]
		if last and last.genre == b[3] and math.abs(last.dx - dx) + math.abs(last.dz - dz) < 1e-6 then
			last.b = b
		else
			table.insert(pieces, { a = a, b = b, dx = dx, dz = dz, genre = b[3], o = aside[b[3]] or 0 })
		end
	end
	local result = { { axis[1][1], axis[1][2] } }
	for i = 2, #pieces do
		local p, q = pieces[i - 1], pieces[i]
		local x, z = q.a[1], q.a[2]
		if math.abs(p.dx * q.dx + p.dz * q.dz) < 0.5 then
			table.insert(result, { x - p.dz * p.o - q.dz * q.o, z + p.dx * p.o + q.dx * q.o })
		else
			-- Tout droit, d'un sol à l'autre : il se décale en deux pas
			local step = 1.2
			table.insert(result, { x - p.dx * step - p.dz * p.o, z - p.dz * step + p.dx * p.o })
			table.insert(result, { x + q.dx * step - q.dz * q.o, z + q.dz * step + q.dx * q.o })
		end
	end
	table.insert(result, { axis[#axis][1], axis[#axis][2] })
	return result
end

-- Pose la ligne sur le sol : { x, y, z, allure? }. smooth : longueur sur laquelle une marche est adoucie (véhicules) ;
-- field : hauteur des parcelles cultivées ; wheels : il est au volant, et va plus vite sur l'asphalte
local function poser(config: any, line: { Point }, paved: boolean, smooth: number, field: number?, wheels: boolean?): { Point }
	local STEP = 0.5
	local result: { Point } = {}
	local half = config.Field.size * config.Farm.tile / 2 + 1
	local function height(x: number, z: number): number
		if field then
			for _, spot in config.Farm.parcels do
				if math.abs(x - spot[1]) < half and math.abs(z - spot[2]) < half then
					return field
				end
			end
		end
		return Plan.hauteur(config, x, z, paved)
	end
	-- L'asphalte est le seul sol à cette hauteur
	local function pace(top: number): string?
		return if wheels and top == config.Ground.road then "a" else nil
	end
	local previous = height(line[1][1], line[1][2])
	table.insert(result, { line[1][1], previous, line[1][2] })
	for i = 2, #line do
		local a, b = line[i - 1], line[i]
		local length = distance(a, b)
		if length > 1e-4 then
			local n = math.max(1, math.ceil(length / STEP))
			for k = 1, n do
				local t = k / n
				local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
				local here = height(x, z)
				if math.abs(here - previous) > 1e-3 then
					-- Une marche : montée ou descente en smooth studs, sans dépasser le tronçon
					local before = math.max(0, t - smooth / length)
					table.insert(result, { a[1] + (b[1] - a[1]) * before, previous, a[2] + (b[2] - a[2]) * before, pace(previous) })
					table.insert(result, { x, here, z, pace(here) })
					previous = here
				elseif k == n then
					table.insert(result, { x, here, z, pace(here) })
				end
			end
		end
	end
	return result
end

----------------------------------------------------------------------------------------------------
-- À pied

local reseaux: { [any]: { [boolean]: { Troncon } } } = {}
local connus: { [any]: { [string]: { Point } } } = {}

-- Trajet à pied entre deux lieux de la ferme. paved : allée goudronnée (sans elle, pas de trottoirs)
function Trajets.marche(config: any, paved: boolean, from: { number }, to: { number }): { Point }
	reseaux[config] = reseaux[config] or { [true] = troncons(config, true), [false] = troncons(config, false) }
	connus[config] = connus[config] or {}
	local key = `{from[1]},{from[2]}>{to[1]},{to[2]}:{paved}`
	local known = connus[config][key]
	if known then
		return known
	end
	local route
	if distance(from, to) < 0.05 then
		route = { { from[1], Plan.hauteur(config, from[1], from[2], paved), from[2] } }
	else
		local list = table.clone(reseaux[config][paved])
		for _, spot in { from, to } do
			local way = acces(list, spot)
			if way then
				table.insert(list, way)
			end
		end
		local nodes = graphe(list)
		-- Deux lieux voisins, du même côté du chemin : tout droit
		local axis = if math.abs(from[1] - to[1]) + math.abs(from[2] - to[2]) < 7
			then { { from[1], from[2] }, { to[1], to[2], "acces" } }
			else chercher(nodes, cle(from[1], from[2]), cle(to[1], to[2]))
		route = poser(config, arrondir(decaler(config, axis), config.Paths.turn), paved, 0.5)
	end
	connus[config][key] = route
	return route
end

-- Les mêmes points { x, z }, avec un détour là où un bout droit passerait dans le panneau de graine d'une parcelle
function Trajets.contourner(config: any, points: { { number } }): { { number } }
	local room = config.Farm.seedSign.size[1] / 2 + 1
	local list = { points[1] }
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local length = math.sqrt(dx * dx + dz * dz)
		local detours = {}
		for p in config.Farm.parcels do
			local spot = Plan.panneauGraine(config, p)
			-- Le long du bout droit, puis de côté
			local along = ((spot[1] - a[1]) * dx + (spot[2] - a[2]) * dz) / math.max(length, 1e-6)
			local side = ((spot[1] - a[1]) * dz - (spot[2] - a[2]) * dx) / math.max(length, 1e-6)
			if along > 0 and along < length and math.abs(side) < room then
				local shift = side - (if side > 0 then room else -room)
				table.insert(detours, { along, a[1] + (dx * along + dz * shift) / length, a[2] + (dz * along - dx * shift) / length })
			end
		end
		table.sort(detours, function(one, two)
			return one[1] < two[1]
		end)
		for _, detour in detours do
			table.insert(list, { detour[2], detour[3] })
		end
		table.insert(list, b)
	end
	return list
end

-- Trajet en ligne libre : points { x, z } reliés par des virages (le fermier, d'une parcelle à l'autre). field : hauteur
-- des parcelles
function Trajets.libre(config: any, paved: boolean, points: { { number } }, field: number): { Point }
	return poser(config, arrondir(points, config.Paths.turn), paved, 0.5, field)
end

----------------------------------------------------------------------------------------------------
-- Au volant

-- Angle de l'arrêt du livreur de la ferme index sur le rond-point, depuis sa propre rue et dans le sens de la marche
function Trajets.arret(config: any, index: number): number
	return (90 * (index - 1) - config.Map.courier.stops[index]) % 360
end

-- Morceau de rond-point, de l'angle from à l'angle to, en s'écartant près de l'arrêt stop
local function rondPoint(config: any, line: { { any } }, from: number, to: number, stop: number)
	local map, circle = config.Map, config.Map.courier
	local n = math.max(1, math.ceil((to - from) / 8))
	for i = 0, n do
		local angle = from + (to - from) * i / n
		local near = math.clamp(1 - math.abs(angle - stop) / 28, 0, 1)
		local radius = circle.radius + circle.aside * near * near * (3 - 2 * near)
		table.insert(line, { radius * math.sin(math.rad(angle)), -map.farmDistance + radius * math.cos(math.rad(angle)) })
	end
end

-- Point où la rue, à side de son axe, rejoint la tangente au rond-point à l'angle angle
local function raccord(side: number, x: number, z: number, angle: number): { number }
	local rad = math.rad(angle)
	local tx, tz = math.cos(rad), -math.sin(rad)
	return { side, z + (side - x) / tx * tz }
end

-- Fait passer une route par les airs : elle monte de low à flight.height, puis redescend à high (hauteurs au-dessus du sol)
local function voler(route: { Point }, flight: any, low: number, high: number): { Point }
	local STEP = 4
	local total = 0
	for i = 2, #route do
		total += distance({ route[i - 1][1], route[i - 1][3] }, { route[i][1], route[i][3] })
	end
	local function rise(gone: number, from: number): number
		local t = math.clamp(gone / flight.climb, 0, 1)
		return from + (flight.height - from) * t * t * (3 - 2 * t)
	end
	local first = route[1]
	local result: { Point } = { { first[1], first[2] + low, first[3] } }
	local gone = 0
	for i = 2, #route do
		local a, b = route[i - 1], route[i]
		local length = distance({ a[1], a[3] }, { b[1], b[3] })
		local n = math.max(1, math.ceil(length / STEP))
		for k = 1, n do
			local t = k / n
			gone += length / n
			local height = math.min(rise(gone, low), rise(total - gone, high))
			table.insert(result, { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t + height, a[3] + (b[3] - a[3]) * t, b[4] })
		end
	end
	return result
end

-- Trajet du livreur entre "home" (sa place au garage), "load" (près du stockage) et "sell" (devant les étals). stop : son
-- arrêt (voir Trajets.arret) ; kind : son véhicule
function Trajets.livreur(config: any, paved: boolean, from: string, to: string, stop: number, kind: string): { Point }
	local farm = config.Farm
	local places, road = farm.courier, farm.garageRoad
	local home, load, lane = Plan.garee(config, "courier", kind), places.load, places.lane
	local out, back = road.z + places.side, road.z - places.side
	local bay = farm.trails[2].from[2]
	local path = farm.paths[1]
	local join = config.Map.courier.join
	local RAYON = 6.5
	-- D'abord les angles { x, z, _, rayon }
	local corners: { { any } } = {}
	local function add(x: number, z: number, radius: number?)
		table.insert(corners, { x, z, nil, radius or RAYON })
	end
	local ring: { { any } } = {}
	if from == "home" then
		add(home[1], home[2])
		add(home[1], out)
		add(-lane, out)
	elseif from == "load" then
		add(load[1], load[2])
		add(load[1], path)
		add(lane, path)
	else
		rondPoint(config, ring, stop, math.max(stop, 360 - join), stop)
		local last = ring[#ring]
		corners = ring
		local meet = raccord(-lane, last[1], last[2], math.max(stop, 360 - join))
		add(meet[1], meet[2], 16)
	end
	local parking = nil
	if to == "load" then
		add(-lane, bay)
		add(load[1], bay)
		add(load[1], load[2])
	elseif to == "home" then
		-- Il dépasse sa place puis y rentre en marche arrière, prêt à repartir
		add(if from == "load" then lane else -lane, back)
		add(home[1] - 8.5, back)
		parking = { { home[1] - 8.5, back }, { home[1], back, nil, 8 }, { home[1], home[2] } }
	else
		if from == "home" then
			-- Du garage au village sans passer par le stockage : il tourne à gauche en sortant
			corners[#corners] = { lane, out, nil, RAYON }
		end
		rondPoint(config, ring, math.min(join, stop), stop, stop)
		local first = ring[1]
		local meet = raccord(lane, first[1], first[2], math.min(join, stop))
		add(meet[1], meet[2], 16)
		for _, point in ring do
			table.insert(corners, point)
		end
	end
	local line = arrondir(corners, RAYON)
	local route = poser(config, line, paved, 2, nil, true)
	if parking then
		for i, point in poser(config, arrondir(parking, 8), paved, 1) do
			if i > 1 then
				point[4] = "r"
				table.insert(route, point)
			end
		end
	end
	local flight = config.Workers.courier.flight
	return if config.Vehicles[kind].hover then voler(route, flight, flight[from], flight[to]) else route
end

----------------------------------------------------------------------------------------------------
-- Le temps

-- Ce que compte chaque stud d'un tronçon, selon son allure : plus en marche arrière, moins sur l'asphalte
local function poids(config: any, pace: string?): number
	return if pace == "r" then config.Paths.reverse elseif pace == "a" then 1 / config.Asphalt else 1
end

-- Longueur d'un trajet, telle que la ressent qui roule à la même vitesse partout : une marche arrière compte pour
-- plusieurs fois la sienne
function Trajets.longueur(config: any, points: { Point }): number
	local total = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local length = math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2)
		total += length * poids(config, b[4])
	end
	return total
end

export type Suivi = { depart: number, duree: number, elan: number, points: { Point }, totaux: { number }, caps: { number } }

-- Écrit un trajet en texte, pour l'attribut d'un repère : l'heure du départ (celle du serveur), sa durée, le temps pris
-- pour s'élancer et s'arrêter, puis ses points dans le monde. Tout tient dans un seul attribut : rien n'arrive à moitié.
function Trajets.ecrire(depart: number, duree: number, elan: number, points: { Point }): string
	local words = { string.format("%.2f", depart), string.format("%.3f", duree), string.format("%.2f", elan) }
	for _, p in points do
		table.insert(words, string.format("%.2f,%.2f,%.2f%s", p[1], p[2], p[3], if p[4] then "," .. p[4] else ""))
	end
	return table.concat(words, ";")
end

-- Relit un trajet
function Trajets.lire(config: any, text: string): Suivi?
	local words = string.split(text, ";")
	if #words < 4 then
		return nil
	end
	local points: { Point }, totaux, caps = {}, { 0 }, {}
	for i = 4, #words do
		local n = string.split(words[i], ",")
		table.insert(points, { tonumber(n[1]) or 0, tonumber(n[2]) or 0, tonumber(n[3]) or 0, n[4] })
	end
	-- Direction de chaque tronçon, celle du nez du véhicule même en marche arrière
	local ways = {}
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local dx, dz = b[1] - a[1], b[3] - a[3]
		local length = math.sqrt(dx * dx + dz * dz)
		local sign = if b[4] == "r" then -1 else 1
		totaux[i] = totaux[i - 1] + length * poids(config, b[4])
		ways[i - 1] = if length > 1e-4 then math.atan2(-dx * sign, -dz * sign) else ways[i - 2]
	end
	for i in points do
		local before, after = ways[i - 1] or ways[i] or 0, ways[i] or ways[i - 1] or 0
		local turn = (after - before + math.pi) % (2 * math.pi) - math.pi
		caps[i] = before + turn / 2
	end
	return { depart = tonumber(words[1]) or 0, duree = tonumber(words[2]) or 0, elan = tonumber(words[3]) or 0, points = points, totaux = totaux, caps = caps }
end

-- Part du trajet faite après t secondes : départ et arrivée en douceur
local function avancee(t: number, duree: number, elan: number): number
	if duree <= 0 or t >= duree then
		return 1
	elseif t <= 0 then
		return 0
	end
	local ramp = math.min(elan, duree / 2)
	local cruise = duree - ramp
	if ramp <= 0 then
		return t / duree
	elseif t < ramp then
		return t * t / (2 * ramp * cruise)
	elseif t > duree - ramp then
		return 1 - (duree - t) ^ 2 / (2 * ramp * cruise)
	end
	return (t - ramp / 2) / cruise
end

-- Où il est à l'heure now : x, y, z, cap (angle autour de Y), virage (radians par stud, positif vers la gauche), vrai en
-- marche arrière, et vrai tant qu'il roule ou marche
function Trajets.place(config: any, suivi: Suivi, now: number): (number, number, number, number, number, boolean, boolean)
	local points, totaux, caps = suivi.points, suivi.totaux, suivi.caps
	local t = now - suivi.depart
	local total = totaux[#totaux]
	if #points < 2 or total <= 0 then
		local p = points[#points]
		return p[1], p[2], p[3], caps[#caps] or 0, 0, false, false
	end
	local at = total * avancee(t, suivi.duree, suivi.elan)
	-- Recherche par moitiés du tronçon où il est
	local low, high = 1, #points - 1
	while low < high do
		local middle = (low + high + 1) // 2
		if totaux[middle] <= at then
			low = middle
		else
			high = middle - 1
		end
	end
	local a, b = points[low], points[low + 1]
	local span = totaux[low + 1] - totaux[low]
	local k = if span > 0 then math.clamp((at - totaux[low]) / span, 0, 1) else 1
	local turn = (caps[low + 1] - caps[low] + math.pi) % (2 * math.pi) - math.pi
	local length = span / poids(config, b[4])
	local bend = if length > 0.05 then turn / length else 0
	return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, caps[low] + turn * k, bend, b[4] == "r", t < suivi.duree
end

return Trajets
