-- Disposition d'un arbre d'améliorations : quelles cases montrer, où, et ce qu'elles disent. Module pur.
local Arbre = {}

-- Cases visibles d'une branche de max rangs dont rank sont achetés : les achetées ("bought"),
-- la suivante ("next"), puis une inconnue ("hidden", affichée « ? »)
function Arbre.cells(rank: number, max: number): { string }
	local cells = {}
	for i = 1, math.min(rank + 2, max) do
		cells[i] = if i <= rank then "bought" elseif i == rank + 1 then "next" else "hidden"
	end
	return cells
end

-- Distance du centre à la première case : assez loin pour que les cases de deux branches voisines
-- ne se chevauchent pas. width : largeur d'une case.
function Arbre.firstRadius(branches: number, width: number, minimum: number): number
	if branches < 2 then
		return minimum
	end
	return math.max(minimum, width / (2 * math.sin(math.pi / branches)))
end

-- Où pousse chaque branche d'un arbre : { [clé] = { x, y, angle, start } }. Sa case n est à start + (n − 1) × step
-- du point x, y, dans la direction angle (y vers le bas, comme à l'écran). Les branches libres partent du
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
			local from = place.start + ((child.needsRank or 1) - 1) * size.step
			-- Alternés : un d'un côté, un de l'autre, de plus en plus écartés
			local side = (i + 1) // 2 * (if i % 2 == 1 then 1 else -1)
			grow(child, {
				x = place.x + math.cos(place.angle) * from,
				y = place.y + math.sin(place.angle) * from,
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

-- Branches dont l'effet est un nombre de caisses
function Arbre.inCrates(building: string, key: string): boolean
	return key == "output" or (building == "barn" and key == "capacity")
end

-- Effet d'un rang, tel qu'écrit sur une case
function Arbre.effect(config: any, key: string, value: number): string
	if key == "tools" then
		local side = config.Tools[value].hoe
		return side .. "×" .. side
	elseif string.sub(key, 1, 6) == "farmer" then
		return value .. "×" .. value
	elseif key == "bucket" then
		return tostring(config.Buckets[value].can)
	elseif key == "speed" or key == "worker" then
		return "×" .. value
	elseif key == "drill" then
		return value .. "/s"
	elseif key == "pipes" then
		return ({ "—", "🌾", "🌾 🐔" })[value + 1]
	elseif key == "grinder" then
		return "+" .. math.floor(value * 100 + 0.5) .. "%"
	end
	return tostring(value)
end

return Arbre
