-- Où se posent les caisses d'une zone de stockage : d'abord au sol, puis sur les étagères en bois que les
-- améliorations ajoutent. Module pur. storage = Config.Storage ; une place = { x, y, z, turn }, depuis le
-- centre de la zone au sol (z positif vers le fond, turn en degrés, y = dessous de la caisse). Le dos d'une
-- étagère est tourné vers l'extérieur de la zone : on se sert depuis le milieu.
local Rangement = {}

export type Place = { x: number, y: number, z: number, turn: number }

-- Nombre d'étagères qu'il faut pour que capacity caisses aient toutes une place, au sol ou sur un plateau, sans
-- dépasser ce que la zone peut contenir
function Rangement.shelfCount(storage: any, capacity: number): number
	local floor, shelf = storage.floor, storage.shelf
	local left = capacity - floor.columns * floor.rows
	return math.clamp(math.ceil(left / (shelf.levels * shelf.perLevel)), 0, shelf.count)
end

-- Étagères de la zone, dans l'ordre d'arrivée : trois au fond, puis une de chaque côté
function Rangement.shelves(storage: any, count: number): { Place }
	local width, depth = storage.zone[1], storage.zone[2]
	local shelf = storage.shelf
	local back = depth / 2 - shelf.depth / 2
	local side = width / 2 - shelf.depth / 2
	local between = depth / 2 - shelf.depth - shelf.width / 2 - 0.15
	local places = {
		{ x = 0, y = 0, z = back, turn = 0 },
		{ x = -(shelf.width + 0.1), y = 0, z = back, turn = 0 },
		{ x = shelf.width + 0.1, y = 0, z = back, turn = 0 },
		{ x = -side, y = 0, z = between, turn = -90 },
		{ x = side, y = 0, z = between, turn = 90 },
	}
	local result = {}
	for i = 1, math.min(count, #places) do
		result[i] = places[i]
	end
	return result
end

-- Toutes les places de la zone pour ce nombre d'étagères
function Rangement.places(storage: any, shelves: number): { Place }
	local result: { Place } = {}
	local floor, shelf = storage.floor, storage.shelf
	for row = 1, floor.rows do
		for column = 1, floor.columns do
			table.insert(result, { x = (column - (floor.columns + 1) / 2) * floor.gapX, y = 0.1, z = floor.front + (row - 1) * floor.gapZ, turn = 0 })
		end
	end
	for _, at in Rangement.shelves(storage, shelves) do
		local angle = math.rad(at.turn)
		for level = 1, shelf.levels do
			for i = 1, shelf.perLevel do
				local along = (i - (shelf.perLevel + 1) / 2) * shelf.gapX
				table.insert(result, {
					x = at.x + math.cos(angle) * along,
					y = shelf.first + (level - 1) * shelf.gap,
					z = at.z - math.sin(angle) * along,
					turn = at.turn,
				})
			end
		end
	end
	return result
end

local function same(a: any, b: any): boolean
	return a.item == b.item and a.rarity == b.rarity and a.cap == b.cap
end

-- Donne une place à chaque caisse sans bouger celles qui sont déjà posées : shown[place] = caisse montrée
-- avant. Renvoie le nouveau { [place] = caisse }, au plus max places. Une caisse prise laisse un trou, que la
-- prochaine arrivée comble.
function Rangement.assign(shown: { [number]: any }, list: { any }, max: number): { [number]: any }
	local result: { [number]: any } = {}
	local placed: { [number]: boolean } = {}
	-- La même caisse, puis une pareille aussi remplie, puis une pareille
	for pass = 1, 3 do
		for slot = 1, max do
			local old = shown[slot]
			if old and not result[slot] then
				for i, crate in list do
					if not placed[i] and (crate == old or (pass >= 2 and same(crate, old) and (pass == 3 or crate.n == old.n))) then
						result[slot] = crate
						placed[i] = true
						break
					end
				end
			end
		end
	end
	local slot = 1
	for i, crate in list do
		if not placed[i] then
			while result[slot] do
				slot += 1
			end
			if slot > max then
				break
			end
			result[slot] = crate
		end
	end
	return result
end

return Rangement
