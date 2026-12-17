-- Disposition d'un arbre d'améliorations : quelles cases montrer, où, et ce qu'elles disent. Module pur.
local Arbre = {}

-- Cases d'une branche de max rangs dont rank sont achetés : les achetées ("bought"), la suivante ("next"),
-- celle d'après ("later", plus sombre), puis toutes celles à venir ("future", grises et sans dessin).
-- shown : faux pour une branche pas encore débloquée, toute à venir
function Arbre.cells(rank: number, max: number, shown: boolean): { string }
	local cells = {}
	for i = 1, max do
		cells[i] = if not shown or i > rank + 2 then "future" elseif i <= rank then "bought" elseif i == rank + 1 then "next" else "later"
	end
	return cells
end

-- Dessin de la case n d'une branche : dans celle des véhicules, chaque case montre le sien (0 : celui offert)
function Arbre.icon(config: any, branch: any, n: number): string
	if branch.key == "vehicle" then
		return config.Vehicles[config.VehicleOrder[branch.values[n + 1]]].icon
	end
	return branch.icon
end

-- Distance du centre à la première case : assez loin pour que les cases de deux branches voisines
-- ne se chevauchent pas. width : largeur d'une case.
function Arbre.firstRadius(branches: number, width: number, minimum: number): number
	if branches < 2 then
		return minimum
	end
	return math.max(minimum, width / (2 * math.sin(math.pi / branches)))
end

-- Où pousse chaque branche d'un arbre : { [clé] = { x, y, angle, start } }. Sa première case est à start du point
-- x, y, dans la direction angle (y vers le bas, comme à l'écran) ; les suivantes : voir spot. Les branches libres partent du
-- centre, la première vers le haut ; une branche débloquée par une autre (needs) part de la case qui la
-- débloque, en éventail de part et d'autre. size : { width, minimum, step, fork, spread } (largeur d'une case,
-- distance du centre à la première case, d'une case à la suivante, d'une case à celle qu'elle débloque, et
-- angle entre deux branches d'un éventail).
function Arbre.layout(branches: { any }, size: any): { [string]: any }
	local children: { [string]: { any } } = {}
	for _, branch in branches do
		if branch.needs then
			children[branch.needs] = children[branch.needs] or {}
			table.insert(children[branch.needs], branch)
		end
	end
	-- Un éventail fourni prend la place de deux branches, qu'il soit déjà ouvert ou non : rien ne bouge ensuite
	local function weight(branch: any): number
		return if children[branch.key] and #children[branch.key] > 1 then 2 else 1
	end
	local total = 0
	for _, branch in branches do
		total += if branch.needs then 0 else weight(branch)
	end
	local start = Arbre.firstRadius(total, size.width, size.minimum)
	local places: { [string]: any } = {}

	local function grow(branch: any, place: any)
		places[branch.key] = place
		local fan: { any } = children[branch.key] or {}
		for i, child in fan do
			local x, y = Arbre.spot(place, branch.bend, size.step, child.needsRank or 1)
			-- Alternés : un d'un côté, un de l'autre, de plus en plus écartés
			local side = (i + 1) // 2 * (if i % 2 == 1 then 1 else -1)
			grow(child, {
				x = x,
				y = y,
				angle = place.angle + side * size.spread,
				start = size.fork,
			})
		end
	end

	local turn, before = 0, 0
	for _, branch in branches do
		if not branch.needs then
			local own = weight(branch)
			turn += if before > 0 then (before + own) / 2 else 0
			before = own
			grow(branch, { x = 0, y = 0, angle = turn / total * 2 * math.pi - math.pi / 2, start = start })
		end
	end
	return places
end

-- Centre de la case n d'une branche, et le sens dans lequel elle y pousse : x, y, dx, dy. n = 0 : d'où elle part.
-- Une longue branche tourne à droite après sa case bend, pour que l'arbre tienne à l'écran sans rapetisser.
function Arbre.spot(place: any, bend: number?, step: number, n: number): (number, number, number, number)
	if n == 0 then
		return place.x, place.y, math.cos(place.angle), math.sin(place.angle)
	end
	local straight = if bend then math.min(n, bend) else n
	local dx, dy = math.cos(place.angle), math.sin(place.angle)
	local far, side = place.start + (straight - 1) * step, (n - straight) * step
	local x, y = place.x + dx * far - dy * side, place.y + dy * far + dx * side
	if side > 0 then
		return x, y, -dy, dx
	end
	return x, y, dx, dy
end

-- Branches dont l'effet est un nombre de caisses
function Arbre.inCrates(building: string, key: string): boolean
	return key == "output" or (building == "barn" and key == "capacity")
end

-- 26, 8.7 : une décimale sous 10
local function seconds(value: number): string
	local rounded = if value < 10 then math.floor(value * 10 + 0.5) / 10 else math.floor(value + 0.5)
	return rounded .. " s"
end

-- Effet d'un rang, tel qu'écrit sur une case. branch : sa ligne de Config.Trees.
function Arbre.effect(config: any, building: string, branch: any, value: number): string
	local key = branch.key
	if key == "tools" then
		local side = config.Tools[value].hoe
		return side .. "×" .. side
	elseif key == "seeder" or key == "sickle" or string.sub(key, 1, 6) == "farmer" then
		return value .. "×" .. value
	elseif key == "bucket" then
		return tostring(config.Buckets[value].can)
	elseif key == "speed" and building == "field" then
		return seconds(config.Field.growSeconds / value)
	elseif key == "speed" and config.Recipes[building] then
		return seconds(config.Recipes[building].seconds / value)
	elseif key == "vehicle" then
		return tostring(config.Vehicles[config.VehicleOrder[value]].slots)
	elseif key == "speed" or key == "worker" or key == "walk" then
		return "×" .. value
	elseif key == "pipes" and value == 0 then
		return "—"
	elseif key == "grinder" then
		return "+" .. math.floor(value * 100 + 0.5) .. "%"
	end
	return tostring(value)
end

return Arbre
