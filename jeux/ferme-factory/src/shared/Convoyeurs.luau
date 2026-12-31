-- Les convoyeurs : ils portent un article de la sortie d'un bâtiment à l'entrée d'un autre, à leur débit, sans que
-- personne n'y pense ; et leur tracé, qui passe au-dessus des chemins de terre, ou dessous comme sous les routes. Module pur :
-- config = Config, data = sauvegarde.
local Caisses = require("./Caisses")
local Plan = require("./Plan")
local Progression = require("./Progression")
local Transport = require("./Transport")

local Convoyeurs = {}

export type Point = { number } -- { x, y, z } dans le repère de la ferme ; y : le dessus du tapis
-- Le tapis de bout en bout, en petits segments. sens : direction du tapis en chaque point ; starts : distance du départ à
-- chaque point
export type Trace = { points: { Point }, sens: { Point }, starts: { number }, length: number }
-- Un appui sous un pont, à la distance at du départ : son pied, la hauteur du tapis au-dessus, sa direction et sa pente
export type Appui = { at: number, x: number, z: number, y: number, dx: number, dz: number, pente: number }
-- L'aiguillage d'une dérivation. Sur le tapis on, à ces distances de son départ : depart, où leurs chemins se séparent ; choix, où
-- l'objet qui arrive reçoit son côté ; milieu, l'axe de la dérivation ; suite, où la plateforme laisse place au tapis suivant.
-- bord : sur la dérivation, là où commence son propre tapis
export type Fourche = { on: string, depart: number, choix: number, milieu: number, suite: number, bord: number }
-- La tranchée par où il descend sous une route ou un chemin : la bouche du tunnel, et la direction qui remonte vers l'air libre.
-- nue : rien ne dépasse au-dessus de la bouche, un autre convoyeur y passe
export type Tranchee = { x: number, z: number, dx: number, dz: number, nue: boolean }
-- Un moteur au bas d'une montée : sous le milieu du tapis, la direction de la marche, et de quel côté il est (1 à droite)
export type Moteur = { x: number, z: number, dx: number, dz: number, side: number }

-- Place à l'arrivée d'un convoyeur ; 0 tant qu'il ne relie rien, ou si la réserve déborde (le joueur en a remis une plus petite)
local function place(config: any, data: any, key: string): number
	local belt = config.Belts[key]
	if not data.owned[key] or not data.owned[belt.from] or not data.owned[belt.to] then
		return 0
	end
	return math.max(0, math.floor(Progression.value(config, data, belt.to, "input") - Caisses.count(data.input[belt.to] or {}, belt.item)))
end

-- L'autre convoyeur qui emporte la même chose du même bâtiment, s'il tourne et s'il lui reste de la place
local function rival(config: any, data: any, key: string): string?
	local belt = config.Belts[key]
	for _, other in config.BeltOrder do
		if other ~= key and config.Belts[other].from == belt.from and config.Belts[other].item == belt.item and place(config, data, other) >= 1 then
			return other
		end
	end
	return nil
end

-- Part d'un convoyeur face à son rival, de 0 à 1 : celles que le joueur a réglées pour les porteurs, sans descendre trop bas
function Convoyeurs.part(config: any, data: any, key: string, other: string): number
	local least = config.BeltShare.least
	for source, flow in config.Flows do
		if (flow.from or source) == config.Belts[key].from and flow.item == config.Belts[key].item then
			local shares = Transport.shares(config, data, source)
			local mine, theirs = shares[config.Belts[key].to] or 0, shares[config.Belts[other].to] or 0
			return if mine + theirs > 0 then math.clamp(mine / (mine + theirs), least, 1 - least) else 0.5
		end
	end
	return 0.5
end

-- Fait avancer un convoyeur de seconds secondes. Renvoie le nombre d'objets portés, et la rareté des derniers.
function Convoyeurs.move(config: any, data: any, key: string, seconds: number): (number, number?)
	local belt = config.Belts[key]
	if not data.owned[key] or not data.owned[belt.from] or not data.owned[belt.to] then
		return 0
	end
	local output = data.output[belt.from]
	if not output then
		return 0
	end
	local input = data.input[belt.to]
	if not input then
		input = {}
		data.input[belt.to] = input
	end
	local room = place(config, data, key)
	local waiting = math.floor(Caisses.count(output, belt.item))
	local budget = (data.progress[key] or 0) + belt.perSecond * seconds
	local moved, rarity = 0, nil
	local wanted = math.min(math.floor(budget), room, waiting)
	-- Quand il n'y en a pas assez pour deux : ce qu'un tapis prend en trop, il l'attend ensuite. due : ce qui lui revient encore
	local other = rival(config, data, key)
	local scarce = other ~= nil and waiting <= config.BeltShare.plenty
	local ahead = config.BeltShare.ahead
	local due = data.progress[key .. "Part"] or 0
	local part = if other then Convoyeurs.part(config, data, key, other) else 1
	if scarce then
		wanted = math.clamp(math.floor((due + ahead) / (1 - part) + 1e-6), 0, wanted)
	end
	while moved < wanted do
		local crate = Caisses.take(output, { belt.item }, wanted - moved)
		if not crate or crate.n <= 0 then
			break
		end
		Caisses.add(input, crate.item, crate.rarity, crate.n)
		moved += crate.n
		rarity = crate.rarity
	end
	if scarce and moved > 0 then
		local owed = moved * (1 - part)
		data.progress[key .. "Part"] = math.max(due - owed, -ahead)
		data.progress[other .. "Part"] = math.min((data.progress[other .. "Part"] or 0) + owed, ahead)
	end
	-- À l'arrêt, rien ne s'accumule : seule la fraction d'objet en cours reste due
	data.progress[key] = if moved > 0 then budget % 1 else math.min(budget, 1)
	return moved, rarity
end

----------------------------------------------------------------------------------------------------
-- Ce qu'on voit dessus : un objet tous les gap studs, qui avance avec le tapis et s'arrête avec lui

-- Chemin fait par le tapis depuis sa pose : avance studs à l'instant depuis, et la suite s'il tourne
function Convoyeurs.avance(avance: number, depuis: number, active: boolean, now: number, speed: number): number
	return avance + (if active then math.max(0, now - depuis) * speed else 0)
end

-- Objets présents quand le tapis a fait ce chemin : le numéro du dernier posé, et celui du plus ancien encore dessus.
-- L'objet n est à la distance avance - n * gap du départ
function Convoyeurs.poses(avance: number, length: number, gap: number): (number, number)
	return math.floor(avance / gap), math.max(0, math.ceil((avance - length) / gap))
end

----------------------------------------------------------------------------------------------------
-- Tracé

local function plus(a: Point, b: Point, t: number): Point
	return { a[1] + b[1] * t, a[2] + b[2] * t, a[3] + b[3] * t }
end

local function dot(a: Point, b: Point): number
	return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

local function unit(a: Point): (Point, number)
	local length = math.sqrt(dot(a, a))
	return { a[1] / length, a[2] / length, a[3] / length }, length
end

-- Hauteur du plus haut des véhicules qui roulent, chargé : ce qui doit passer sous un pont
function Convoyeurs.gabarit(config: any): number
	local best = 0
	for _, vehicle in config.Vehicles do
		if not vehicle.hover then
			best = math.max(best, vehicle.size[4])
		end
	end
	return best
end

-- Hauteur du dessus du tapis à chaque niveau
function Convoyeurs.niveaux(config: any): { [string]: number }
	local look = config.BeltLook
	return { bas = look.low, sous = look.under, haut = config.Ground.path + Convoyeurs.gabarit(config) + look.margin + look.beam }
end

local traces: { [any]: { [string]: Trace } } = {}

-- Le tracé d'un convoyeur : ses angles deviennent des arcs, à plat dans les virages, debout aux changements de pente
function Convoyeurs.trace(config: any, key: string): Trace
	local cache = traces[config]
	if not cache then
		cache = {}
		traces[config] = cache
	end
	if cache[key] then
		return cache[key]
	end
	local look, levels = config.BeltLook, Convoyeurs.niveaux(config)
	local corners: { Point } = {}
	for i, spot in config.Belts[key].path do
		corners[i] = { spot[1], if type(spot[3]) == "number" then spot[3] else levels[spot[3] or "bas"], spot[2] }
	end
	local points: { Point }, sens: { Point } = { corners[1] }, { (unit(plus(corners[2], corners[1], -1))) }
	for i = 2, #corners - 1 do
		local at = corners[i]
		local into, before = unit(plus(at, corners[i - 1], -1))
		local out, after = unit(plus(corners[i + 1], at, -1))
		local cosine = math.clamp(dot(into, out), -1, 1)
		local bend = math.acos(cosine)
		if bend < 0.02 then
			continue
		end
		local radius = if math.abs(into[2]) + math.abs(out[2]) < 1e-6 then look.turn else look.ease
		-- Chaque virage prend au plus la moitié d'un bout droit, ou tout le premier et tout le dernier
		local cut = math.min(radius * math.tan(bend / 2), before * (if i == 2 then 0.98 else 0.49), after * (if i == #corners - 1 then 0.98 else 0.49))
		radius = cut / math.tan(bend / 2)
		-- Vers l'intérieur du virage, d'équerre avec l'arrivée
		local aside = unit(plus(out, into, -cosine))
		local center = plus(plus(at, into, -cut), aside, radius)
		local n = math.max(2, math.ceil(bend / 0.2))
		for k = 0, n do
			local c, s = math.cos(bend * k / n), math.sin(bend * k / n)
			table.insert(points, plus(plus(center, aside, -radius * c), into, radius * s))
			table.insert(sens, plus({ into[1] * c, into[2] * c, into[3] * c }, aside, s))
		end
	end
	table.insert(points, corners[#corners])
	table.insert(sens, (unit(plus(corners[#corners], corners[#corners - 1], -1))))
	local starts, length = { 0 }, 0
	for i = 2, #points do
		local _, step = unit(plus(points[i], points[i - 1], -1))
		length += step
		starts[i] = length
	end
	local trace = { points = points, sens = sens, starts = starts, length = length }
	cache[key] = trace
	return trace
end

-- Où se trouve le tapis à cette distance du départ, et dans quelle direction il va
function Convoyeurs.lieu(trace: Trace, distance: number): (Point, Point)
	local low, high = 1, #trace.points - 1
	while low < high do
		local middle = (low + high + 1) // 2
		if trace.starts[middle] <= distance then
			low = middle
		else
			high = middle - 1
		end
	end
	local a, b = trace.points[low], trace.points[low + 1]
	local t = math.clamp((distance - trace.starts[low]) / (trace.starts[low + 1] - trace.starts[low]), 0, 1)
	local into, out = trace.sens[low], trace.sens[low + 1]
	return plus(a, plus(b, a, -1), t), (unit(plus(into, plus(out, into, -1), t)))
end

-- Distance du départ au point du tapis le plus proche de celui-là
local function jusqua(trace: Trace, spot: Point): number
	local best, least = 0, math.huge
	for i = 1, #trace.points - 1 do
		local a, way = trace.points[i], plus(trace.points[i + 1], trace.points[i], -1)
		local t = math.clamp(dot(plus(spot, a, -1), way) / dot(way, way), 0, 1)
		local gap = plus(spot, plus(a, way, t), -1)
		if dot(gap, gap) < least then
			best, least = trace.starts[i] + t * (trace.starts[i + 1] - trace.starts[i]), dot(gap, gap)
		end
	end
	return best
end

-- L'aiguillage d'où part cette dérivation, ou nil si ce convoyeur part d'un bâtiment
function Convoyeurs.fourche(config: any, key: string): Fourche?
	local belt, look = config.Belts[key], config.BeltLook
	if not belt.fork then
		return nil
	end
	local level = Convoyeurs.niveaux(config).haut
	local trace, tronc = Convoyeurs.trace(config, key), Convoyeurs.trace(config, belt.fork)
	local depart = jusqua(tronc, { belt.path[1][1], level, belt.path[1][2] })
	local milieu = jusqua(tronc, { belt.path[2][1], level, belt.path[2][2] })
	-- La fin du virage
	local side = unit({ belt.path[3][1] - belt.path[2][1], 0, belt.path[3][2] - belt.path[2][2] })
	local bord = 0
	for i, sens in trace.sens do
		if dot(sens, side) > 0.9999 then
			bord = trace.starts[i]
			break
		end
	end
	return { on = belt.fork, depart = depart, choix = depart - look.fork.lead, milieu = milieu, suite = milieu + look.fork.joint, bord = bord }
end

-- La dérivation qui part de ce tapis, ou nil
function Convoyeurs.derivation(config: any, key: string): string?
	for _, other in config.BeltOrder do
		if config.Belts[other].fork == key then
			return other
		end
	end
	return nil
end

-- La partie du tapis qu'on ne voit jamais, sous terre : { de, à } à chaque passage. reach : de combien on voit dans la bouche
-- du tunnel
function Convoyeurs.enterre(config: any, trace: Trace, reach: number): { { number } }
	local list, from = {}, nil
	for distance = 0, trace.length, 0.25 do
		local buried = Convoyeurs.lieu(trace, distance)[2] < config.BeltLook.under + 0.02
		if buried and not from then
			from = distance + reach
		elseif from and not buried then
			table.insert(list, { from, distance - reach })
			from = nil
		end
	end
	return list
end

-- Les tranchées d'un convoyeur : une de chaque côté de la route
function Convoyeurs.tranchees(config: any, key: string): { Tranchee }
	local path, list = config.Belts[key].path, {}
	for i = 2, #path - 1 do
		for _, open in { path[i - 1], path[i + 1] } do
			local at = path[i]
			if at[3] == "sous" and open[3] ~= "sous" then
				local dx, dz = open[1] - at[1], open[2] - at[2]
				local length = math.sqrt(dx * dx + dz * dz)
				table.insert(list, { x = at[1], z = at[2], dx = dx / length, dz = dz / length, nue = #list == 0 and config.Belts[key].nue == true })
			end
		end
	end
	return list
end

-- Les trous à laisser dans la pelouse d'une ferme pour ces tranchées, celles d'un seul convoyeur avec only : rectangles
-- { x0, x1, z0, z1 }
function Convoyeurs.trous(config: any, only: string?): { { number } }
	local width, length = config.BeltLook.trench[1], config.BeltLook.trench[2]
	local list = {}
	for _, key in if only then { only } else config.BeltOrder do
		for _, spot in Convoyeurs.tranchees(config, key) do
			local x0, x1 = spot.x - math.abs(spot.dz) * width / 2, spot.x + math.abs(spot.dz) * width / 2
			local z0, z1 = spot.z - math.abs(spot.dx) * width / 2, spot.z + math.abs(spot.dx) * width / 2
			table.insert(list, { x0 + math.min(0, spot.dx * length), x1 + math.max(0, spot.dx * length), z0 + math.min(0, spot.dz * length), z1 + math.max(0, spot.dz * length) })
		end
	end
	return list
end

-- Les moteurs d'un convoyeur : un au bas de chaque montée, là où le tapis atteint sa hauteur
function Convoyeurs.moteurs(config: any, key: string): { Moteur }
	local trace, high = Convoyeurs.trace(config, key), config.BeltLook.motor
	local list, before = {}, math.huge
	for distance = 0, trace.length, 0.05 do
		local at, sens = Convoyeurs.lieu(trace, distance)
		if at[2] >= high and before < high then
			local flat = math.sqrt(sens[1] ^ 2 + sens[3] ^ 2)
			table.insert(list, { x = at[1], z = at[3], dx = sens[1] / flat, dz = sens[3] / flat, side = config.Belts[key].motors[#list + 1] })
		end
		before = at[2]
	end
	return list
end

-- Les appuis d'un pont : jamais dans un chemin, un trottoir ni une route, et pas plus loin l'un de l'autre que ce que le
-- pont supporte, sauf pour enjamber un chemin
function Convoyeurs.appuis(config: any, key: string): { Appui }
	local look, trace = config.BeltLook, Convoyeurs.trace(config, key)
	local list: { Appui } = {}
	local aside = look.width / 2 + 0.7 -- d'un pied au milieu du tapis
	local function free(distance: number): Appui?
		local at, sens = Convoyeurs.lieu(trace, distance)
		local flat = math.sqrt(sens[1] ^ 2 + sens[3] ^ 2)
		local dx, dz = sens[1] / flat, sens[3] / flat
		for _, side in { -1, 1 } do
			local x, z = at[1] - dz * side * aside, at[3] + dx * side * aside
			for _, sol in Plan.ferme(config, true) do
				if string.sub(sol.genre, 1, 4) ~= "cour" and Plan.dans(sol, x, z, 0.6) then
					return nil
				end
			end
		end
		return { at = distance, x = at[1], z = at[3], y = at[2], dx = dx, dz = dz, pente = sens[2] / flat }
	end
	local STEP = 0.25
	local last, best, bestAt = nil, nil, 0
	-- Une dérivation s'accroche à la plateforme de l'autre : son premier appui vient un peu après
	local fourche = Convoyeurs.fourche(config, key)
	for distance = if fourche then fourche.bord + look.span / 3 else 0, trace.length, STEP do
		local at = Convoyeurs.lieu(trace, distance)
		if at[2] < look.legs then
			-- Près du sol : le châssis a ses propres pieds
			last, best = nil, nil
			continue
		end
		local spot = free(distance)
		if not last then
			if spot then
				table.insert(list, spot)
				last = distance
			end
		else
			if distance - last > look.span and (best or spot) then
				table.insert(list, (best or spot) :: Appui)
				last = if best then bestAt else distance
				best = nil
			end
			if spot and distance - (last :: number) > look.span / 2 then
				best, bestAt = spot, distance
			end
		end
	end
	return list
end

-- Ce qu'un convoyeur occupe au niveau du sol, rectangles { x0, x1, z0, z1 } : là où il est assez bas pour gêner, ses
-- tranchées, ses moteurs et les pieds de ses ponts
function Convoyeurs.emprises(config: any, key: string): { { number } }
	local look, trace = config.BeltLook, Convoyeurs.trace(config, key)
	local list: { { number } } = {}
	-- De a à b, large de wide de chaque côté, plus loin de reach à chaque bout
	local function box(ax: number, az: number, bx: number, bz: number, wide: number, reach: number): { number }
		local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local dx, dz = math.abs(bx - ax) / length, math.abs(bz - az) / length
		local x, z = wide * dz + reach * dx, wide * dx + reach * dz
		return { math.min(ax, bx) - x, math.max(ax, bx) + x, math.min(az, bz) - z, math.max(az, bz) + z }
	end
	local function area(r: { number }): number
		return (r[2] - r[1]) * (r[4] - r[3])
	end
	for i = 1, #trace.points - 1 do
		local a, b = trace.points[i], trace.points[i + 1]
		-- La partie de ce segment entre le sol et la hauteur d'une personne
		local from, to = 0, 1
		for _, limit in { { -0.4, 1 }, { look.legs, -1 } } do
			local before, after = (a[2] - limit[1]) * limit[2], (b[2] - limit[1]) * limit[2]
			if before < 0 and after < 0 then
				from, to = 1, 0
			elseif before < 0 then
				from = math.max(from, before / (before - after))
			elseif after < 0 then
				to = math.min(to, before / (before - after))
			end
		end
		if from < to then
			local way = plus(b, a, -1)
			local p, q = plus(a, way, from), plus(a, way, to)
			local new, last = box(p[1], p[3], q[1], q[3], look.width / 2 + 0.6, 0.3), list[#list]
			-- Les petits segments d'un virage font un seul rectangle
			local both = last and { math.min(last[1], new[1]), math.max(last[2], new[2]), math.min(last[3], new[3]), math.max(last[4], new[4]) }
			if both and area(both) < area(last) + area(new) then
				list[#list] = both
			else
				table.insert(list, new)
			end
		end
	end
	for _, spot in Convoyeurs.tranchees(config, key) do
		table.insert(list, box(spot.x, spot.z, spot.x + spot.dx * look.trench[2], spot.z + spot.dz * look.trench[2], look.trench[1] / 2 + 0.6, 0.6))
	end
	for _, spot in Convoyeurs.moteurs(config, key) do
		-- À droite de la marche : direction × vertical
		local x, z = -spot.dz * spot.side, spot.dx * spot.side
		table.insert(list, box(spot.x + x * 1.6, spot.z + z * 1.6, spot.x + x * 4.1, spot.z + z * 4.1, 1.5, 0.2))
	end
	for _, spot in Convoyeurs.appuis(config, key) do
		local x, z = spot.dz * 1.9, spot.dx * 1.9
		table.insert(list, box(spot.x - x, spot.z + z, spot.x + x, spot.z - z, 0.6, 0.6))
	end
	return list
end

return Convoyeurs
