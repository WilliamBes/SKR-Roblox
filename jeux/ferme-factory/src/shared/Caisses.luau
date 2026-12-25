-- Stocks et caisses. Module pur.
-- Un stock : { [item] = { communs, rares, légendaires } } (tampons d'entrée et de sortie des bâtiments).
-- Une caisse : { item = "wheat", rarity = 1, n = 37, cap = 50 }.
local Caisses = {}

local RARITIES = 3

local function slot(stock: any, item: string): { number }
	local counts = stock[item]
	if not counts then
		counts = { 0, 0, 0 }
		stock[item] = counts
	end
	return counts
end

-- Nombre d'objets d'un stock, d'un seul item ou de tous
function Caisses.count(stock: any, item: string?): number
	local total = 0
	for key, counts in stock do
		if not item or key == item then
			for _, n in counts do
				total += n
			end
		end
	end
	return total
end

-- Quantité entière de chaque rareté d'un item
function Caisses.rarities(stock: any, item: string): { number }
	local result = {}
	for rarity = 1, RARITIES do
		result[rarity] = math.floor(stock[item] and stock[item][rarity] or 0)
	end
	return result
end

function Caisses.add(stock: any, item: string, rarity: number, n: number)
	local counts = slot(stock, item)
	counts[rarity] += n
end

-- Retire au plus n objets ; renvoie le nombre retiré
function Caisses.remove(stock: any, item: string, rarity: number, n: number): number
	local counts = stock[item]
	if not counts then
		return 0
	end
	local taken = math.min(n, counts[rarity])
	counts[rarity] -= taken
	return taken
end

-- Caisses que forme un stock, dans l'ordre donné des items : pleines d'abord, puis le reste
function Caisses.list(stock: any, order: { string }, capacity: number, max: number?): { any }
	local crates = {}
	local limit = max or math.huge
	for _, item in order do
		local counts = stock[item]
		if counts then
			for rarity = RARITIES, 1, -1 do
				local n = counts[rarity]
				while n > 0 and #crates < limit do
					local size = math.min(n, capacity)
					table.insert(crates, { item = item, rarity = rarity, n = size, cap = capacity })
					n -= size
				end
			end
		end
	end
	return crates
end

-- Nombre de caisses que forme un stock : une rareté ne se mélange pas à une autre
function Caisses.crates(stock: any, capacity: number): number
	local total = 0
	for _, counts in stock do
		for _, n in counts do
			total += math.ceil(n / capacity)
		end
	end
	return total
end

-- Objets de cet item et de cette rareté qui rentrent encore dans une zone de max caisses : ce qui manque
-- à la caisse entamée, plus les places libres
function Caisses.room(stock: any, item: string, rarity: number, capacity: number, max: number): number
	local n = if stock[item] then stock[item][rarity] else 0
	return -n % capacity + math.max(0, max - Caisses.crates(stock, capacity)) * capacity
end


-- Sort du stock la caisse la plus remplie (partielle si besoin) ; nil si le stock est vide
function Caisses.take(stock: any, order: { string }, capacity: number): any
	local best, bestItem, bestRarity = 0, nil, 0
	for _, item in order do
		local counts = stock[item]
		if counts then
			for rarity = 1, RARITIES do
				if counts[rarity] > best then
					best, bestItem, bestRarity = counts[rarity], item, rarity
				end
			end
		end
	end
	if not bestItem then
		return nil
	end
	local n = Caisses.remove(stock, bestItem, bestRarity, math.min(best, capacity))
	return { item = bestItem, rarity = bestRarity, n = n, cap = capacity }
end

-- Reste-t-il dans cette liste une caisse entamée que l'on peut compléter ? count(item, rarity) : ce qui attend de pareil
function Caisses.fillable(crates: { any }, count: (string, number) -> number): boolean
	for _, crate in crates do
		if crate.n < (crate.cap or 0) and count(crate.item, crate.rarity) >= 1 then
			return true
		end
	end
	return false
end

-- Complète les caisses entamées d'une liste. pull(item, rarity, n) : sort au plus n objets pareils d'ailleurs, et dit combien.
-- Renvoie le nombre d'objets ajoutés.
function Caisses.fill(crates: { any }, pull: (string, number, number) -> number): number
	local moved = 0
	for _, crate in crates do
		if crate.n < (crate.cap or 0) then
			local n = pull(crate.item, crate.rarity, crate.cap - crate.n)
			crate.n += n
			moved += n
		end
	end
	return moved
end

-- Verse les caisses d'une liste dans un stock, pour les items acceptés, sans dépasser limit objets
-- par item accepté. Les caisses vidées quittent la liste. Renvoie le nombre d'objets versés.
function Caisses.pour(crates: { any }, stock: any, limits: { [string]: number }): number
	local moved = 0
	for i = #crates, 1, -1 do
		local crate = crates[i]
		local limit = limits[crate.item]
		if limit then
			local n = math.min(crate.n, math.max(0, limit - Caisses.count(stock, crate.item)))
			if n > 0 then
				Caisses.add(stock, crate.item, crate.rarity, n)
				crate.n -= n
				moved += n
				if crate.n <= 0 then
					table.remove(crates, i)
				end
			end
		end
	end
	return moved
end

-- Range une caisse dans le stockage (max caisses) : complète d'abord les caisses entamées pareilles.
-- Renvoie le nombre d'objets qui n'ont pas trouvé de place.
function Caisses.store(shelf: { any }, crate: any, max: number): number
	local left = crate.n
	for _, other in shelf do
		if left <= 0 then
			break
		end
		if other.item == crate.item and other.rarity == crate.rarity and other.n < other.cap then
			local n = math.min(left, other.cap - other.n)
			other.n += n
			left -= n
		end
	end
	if left > 0 and #shelf < max then
		table.insert(shelf, { item = crate.item, rarity = crate.rarity, n = left, cap = math.max(crate.cap, left) })
		left = 0
	end
	return left
end

return Caisses
