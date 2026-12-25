-- Disposition d'un arbre d'améliorations : quelles cases montrer, où, et ce qu'elles disent. Module pur.
local Arbre = {}

-- Branches du joueur dont l'effet est le côté du carré travaillé d'un geste ; celles du fermier (farmer…) aussi
local AREAS = { tools = true, pour = true, sickle = true, seeder = true }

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

-- Nombre de cases d'une branche. Celle qui renvoie au magasin (shop) n'en a qu'une
function Arbre.steps(branch: any): number
	return math.max(1, #branch.costs)
end

-- Où pousse chaque branche d'un arbre, de gauche à droite : une rangée par branche, celles qui ont le moins de cases en haut
-- (à égalité, dans l'ordre de l'arbre). Celles qu'une autre débloque (needs) restent collées à elle : au-dessus si elles sont
-- plus courtes, dessous sinon. Une rangée sur deux est décalée d'une demi-case : les cases s'emboîtent comme dans une ruche.
-- size : { step, row } (d'une case à la suivante, d'une rangée à la suivante).
-- Renvoie { [clé] = { x, y, from, depth } }, le centre de sa première case (y vers le bas, comme à l'écran), l'abscisse de la case
-- qui la débloque (sans from, elle part du tronc) et combien de branches la séparent du tronc ; puis le nombre de rangées.
function Arbre.layout(branches: { any }, size: any): ({ [string]: any }, number)
	type Block = { rows: { any }, least: number, order: number }
	-- Les branches d'un groupe, de haut en bas : celle qui le porte, et tout ce qu'elle débloque
	local function blocks(opener: string?): { Block }
		local list: { Block } = {}
		for order, branch in branches do
			if branch.needs == opener then
				local own = Arbre.steps(branch)
				local above, below, least = {}, {}, own
				for _, child in blocks(branch.key) do
					local side = if child.least < own then above else below
					table.move(child.rows, 1, #child.rows, #side + 1, side)
					least = math.min(least, child.least)
				end
				table.insert(above, branch)
				table.move(below, 1, #below, #above + 1, above)
				table.insert(list, { rows = above, least = least, order = order })
			end
		end
		table.sort(list, function(a, b)
			return if a.least == b.least then a.order < b.order else a.least < b.least
		end)
		return list
	end

	local places: { [string]: any } = {}
	local rows = 0
	for _, block in blocks(nil) do
		for _, branch in block.rows do
			places[branch.key] = { x = rows % 2 * size.step / 2, y = rows * size.row, depth = 0 }
			rows += 1
		end
	end
	-- Au moins une case plus loin que celle qui la débloque : le trait qui les relie se voit
	local function push(opener: any)
		for _, child in branches do
			if child.needs == opener.key then
				local place, from = places[child.key], places[opener.key]
				place.from, place.depth = Arbre.spot(from, size.step, child.needsRank or 1), from.depth + 1
				place.x += math.ceil((place.from + size.step - place.x) / size.step) * size.step
				push(child)
			end
		end
	end
	for _, branch in branches do
		if not branch.needs then
			push(branch)
		end
	end
	return places, rows
end

-- Centre de la case n d'une branche
function Arbre.spot(place: any, step: number, n: number): (number, number)
	return place.x + (n - 1) * step, place.y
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
	if AREAS[key] or string.sub(key, 1, 6) == "farmer" then
		return value .. "×" .. value
	elseif key == "speed" and building == "field" then
		return seconds(config.Field.growSeconds / value)
	elseif key == "speed" and config.Recipes[building] then
		return seconds(config.Recipes[building].seconds / value)
	elseif key == "speed" or key == "worker" or key == "walk" then
		return "×" .. value
	elseif key == "pipes" and value == 0 then
		return "—"
	elseif key == "grinder" or key == "yield" then
		return "+" .. math.floor(value * 100 + 0.5) .. "%"
	end
	return tostring(value)
end

return Arbre
