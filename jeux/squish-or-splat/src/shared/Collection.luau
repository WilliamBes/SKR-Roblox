-- La collection : 40 jouets en version normale et en version crêpe. Module pur.
-- data.seen[clé] = true à la première découverte ; data.pancakes[clé] = nombre de crêpes en réserve (échangeables).
local Collection = {}

-- Clé d'un jouet : « f2r5 » ; « f2r5p » pour sa crêpe
function Collection.key(family: number, rarity: number, flat: boolean?): string
	return "f" .. family .. "r" .. rarity .. (if flat then "p" else "")
end

-- Famille et rareté d'une clé de jouet normal, nil si elle n'existe pas
function Collection.parse(config: any, key: any): (number?, number?)
	if type(key) ~= "string" then
		return nil, nil
	end
	local f, r = string.match(key, "^f(%d)r(%d)$")
	local family, rarity = tonumber(f), tonumber(r)
	if family and rarity and family >= 1 and family <= config.Families and rarity >= 1 and rarity <= #config.Rarities then
		return family, rarity
	end
	return nil, nil
end

-- Note une découverte. Renvoie true si elle est nouvelle.
function Collection.discover(data: any, family: number, rarity: number, flat: boolean?): boolean
	local key = Collection.key(family, rarity, flat)
	if data.seen[key] then
		return false
	end
	data.seen[key] = true
	return true
end

function Collection.addPancake(data: any, family: number, rarity: number, count: number)
	local key = Collection.key(family, rarity)
	local total = (data.pancakes[key] or 0) + count
	data.pancakes[key] = if total > 0 then total else nil
end

function Collection.familyCount(config: any, data: any, family: number): number
	local count = 0
	for rarity = 1, #config.Rarities do
		if data.seen[Collection.key(family, rarity)] then
			count += 1
		end
		if data.seen[Collection.key(family, rarity, true)] then
			count += 1
		end
	end
	return count
end

function Collection.count(config: any, data: any): number
	local count = 0
	for family = 1, config.Families do
		count += Collection.familyCount(config, data, family)
	end
	return count
end

function Collection.total(config: any): number
	return config.Families * #config.Rarities * 2
end

-- Gains en plus grâce à la collection (0.12 = +12 %)
function Collection.bonus(config: any, data: any): number
	local bonus = 0
	for family = 1, config.Families do
		local count = Collection.familyCount(config, data, family)
		bonus += count * config.Collection.perToy
		if count == #config.Rarities * 2 then
			bonus += config.Collection.perFamily
		end
	end
	return bonus
end

return Collection
