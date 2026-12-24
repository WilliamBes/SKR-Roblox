-- Le chemin que suit la traînée du tutoriel, au sol. Module pur.
-- Tout est repéré depuis une ferme : { x, z }, x sur sa largeur, z négatif vers la route. Le centre
-- du village est donc en { 0, -farmDistance }.
local Plan = require("./Plan")

local Chemin = {}

local function inside(config: any, point: { number }): boolean
	return math.abs(point[1]) < config.Map.farmWidth / 2 and math.abs(point[2]) < config.Map.farmDepth / 2
end

-- Détour quand le segment a-b passe à moins de radius du point centre
local function around(a: { number }, b: { number }, centre: { number }, radius: number): { number }?
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local length = dx * dx + dz * dz
	if length == 0 then
		return nil
	end
	local t = math.clamp(((centre[1] - a[1]) * dx + (centre[2] - a[2]) * dz) / length, 0, 1)
	local ox, oz = a[1] + dx * t - centre[1], a[2] + dz * t - centre[2]
	local distance = math.sqrt(ox * ox + oz * oz)
	if distance >= radius then
		return nil
	end
	if distance < 0.01 then
		ox, oz, distance = -dz, dx, math.sqrt(length)
	end
	local push = radius * 1.2
	return { centre[1] + ox / distance * push, centre[2] + oz / distance * push }
end

-- Le segment a-b traverse-t-il le carré de demi-côté half autour de centre ?
local function crosses(a: { number }, b: { number }, centre: { number }, half: number): boolean
	local enter, leave = 0, 1
	for axis = 1, 2 do
		local start, delta = a[axis] - centre[axis], b[axis] - a[axis]
		if math.abs(delta) < 1e-6 then
			if math.abs(start) > half then
				return false
			end
		else
			local t1, t2 = (-half - start) / delta, (half - start) / delta
			enter = math.max(enter, math.min(t1, t2))
			leave = math.min(leave, math.max(t1, t2))
		end
	end
	return enter < leave
end

-- Des haies ferment le garage de trois côtés : on y entre et on en sort par sa cour, au bout de sa route
local function yard(config: any, p: { number }): { number }?
	return if Plan.auGarage(config, p[1], p[2]) then { p[1], config.Farm.garageRoad.z } else nil
end

-- Ajoute à points le chemin dans la ferme jusqu'à b : tout droit, ou par l'allée centrale si un bâtiment
-- barre le passage
local function across(config: any, points: { { number } }, b: { number })
	local a = points[#points]
	local out, into = yard(config, a), yard(config, b)
	if (out == nil) == (into == nil) then
		out, into = nil, nil -- d'un bout à l'autre du garage, ou loin de lui
	elseif out then
		table.insert(points, out)
		a = out
	end
	local goal = into or b
	for key, building in config.Farm.buildings do
		if key ~= "field" and crosses(a, goal, building.at, config.Tutorial.around * building.scale) then
			local lane = if building.at[1] < 0 then -config.Tutorial.corridor else config.Tutorial.corridor
			table.insert(points, { lane, a[2] })
			table.insert(points, { lane, goal[2] })
			break
		end
	end
	if into then
		table.insert(points, into)
	end
	table.insert(points, b)
end

-- Ajoute à points le chemin hors de la ferme jusqu'à b, par la rue et en contournant la fontaine
local function outside(config: any, points: { { number } }, b: { number })
	local front = -config.Map.farmDepth / 2
	local square = -config.Map.farmDistance + config.Map.plaza / 2 + 6
	local a = points[#points]
	-- Le long de la clôture ou derrière la ferme : en faire le tour par l'avant
	local function corner(p: { number })
		if p[2] > front and math.abs(p[1]) > config.Map.farmWidth / 2 then
			table.insert(points, { (if p[1] < 0 then -1 else 1) * (config.Map.farmWidth / 2 + 8), front - 8 })
		end
	end
	corner(a)
	-- La rue mène droit à la place : seulement pour qui la traverse en entier
	if a[2] > square and b[2] < square and math.abs(a[1]) < config.Map.plaza / 2 then
		table.insert(points, { 0, square })
	end
	local detour = around(points[#points], b, { 0, -config.Map.farmDistance }, config.Tutorial.fountain)
	if detour then
		table.insert(points, detour)
	end
	corner(b)
	table.insert(points, b)
end

-- Points à relier, de from à to. Le chemin part toujours de from et n'y revient jamais en arrière : on passe
-- la clôture par le portail, et on contourne les bâtiments et la fontaine.
function Chemin.route(config: any, from: { number }, to: { number }): { { number } }
	local gate = { 0, -config.Map.farmDepth / 2 }
	local starts, ends = inside(config, from), inside(config, to)
	if starts then
		local points = { from }
		if ends then
			across(config, points, to)
		else
			across(config, points, gate)
			outside(config, points, to)
		end
		return points
	elseif not ends then
		local points = { from }
		outside(config, points, to)
		return points
	end
	-- Pour rentrer : du portail jusqu'à from, à l'envers, puis le chemin dans la ferme
	local back = { gate }
	outside(config, back, from)
	local points = {}
	for i = #back, 1, -1 do
		table.insert(points, back[i])
	end
	across(config, points, to)
	return points
end

-- Points régulièrement espacés le long du chemin : { x, z, angle de la marche }. first : distance du
-- premier point depuis le départ ; stop : distance laissée libre avant l'arrivée.
function Chemin.spread(points: { { number } }, step: number, first: number, stop: number, max: number): { { number } }
	local total = 0
	for i = 2, #points do
		total += math.sqrt((points[i][1] - points[i - 1][1]) ^ 2 + (points[i][2] - points[i - 1][2]) ^ 2)
	end
	local marks = {}
	local travelled, next = 0, first
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local length = math.sqrt(dx * dx + dz * dz)
		while length > 0 and next <= travelled + length and next <= total - stop and #marks < max do
			local t = (next - travelled) / length
			table.insert(marks, { a[1] + dx * t, a[2] + dz * t, math.atan2(dx, dz) })
			next += step
		end
		travelled += length
	end
	return marks
end

return Chemin
