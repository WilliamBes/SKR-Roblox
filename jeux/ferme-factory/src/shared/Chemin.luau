-- Le chemin que suit la traînée du tutoriel, au sol. Module pur.
-- Tout est repéré depuis une ferme : { x, z }, x sur sa largeur, z négatif vers la route. Le centre
-- du village est donc en { 0, -farmDistance }.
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

-- Points à relier, de from à to : on sort de la ferme par son portail et on contourne la fontaine
function Chemin.route(config: any, from: { number }, to: { number }): { { number } }
	local starts, ends = inside(config, from), inside(config, to)
	if starts and ends then
		return { from, to }
	end
	if ends then
		-- Le retour est l'aller, à l'envers
		local back = Chemin.route(config, to, from)
		local points = {}
		for i = #back, 1, -1 do
			table.insert(points, back[i])
		end
		return points
	end
	local points = { from }
	if starts then
		local halfDepth = config.Map.farmDepth / 2
		table.insert(points, { 0, -halfDepth + 6 })
		table.insert(points, { 0, -halfDepth - 6 })
		-- La rue mène droit à la place
		table.insert(points, { 0, -config.Map.farmDistance + config.Map.plaza / 2 + 6 })
	end
	local detour = around(points[#points], to, { 0, -config.Map.farmDistance }, config.Tutorial.fountain)
	if detour then
		table.insert(points, detour)
	end
	table.insert(points, to)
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
