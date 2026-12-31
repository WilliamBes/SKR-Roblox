-- La collection : 40 jouets en version normale et en version crêpe, plus un jouet secret par famille, et l'album des jouets de la semaine à part. Module pur.
-- data.seen[clé] = true à la première découverte ; data.pancakes[clé] = nombre de crêpes en réserve (échangeables).
-- data.bought[clé] = true : découvert par un achat, il ne compte pas pour les récompenses de famille tant que la presse ne l'a pas donné.
-- data.sets.f1 = nombre de récompenses déjà prises pour la famille 1.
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
	if family and rarity and family >= 1 and family <= config.Families and rarity >= 1 and rarity <= config.MaxRarity then
		return family, rarity
	end
	return nil, nil
end

-- Note une découverte. bought : le jouet vient d'un achat. Renvoie true si elle est nouvelle.
function Collection.discover(data: any, family: number, rarity: number, flat: boolean?, bought: boolean?): boolean
	local key = Collection.key(family, rarity, flat)
	if not bought then
		data.bought[key] = nil
	elseif not data.seen[key] then
		data.bought[key] = true
	end
	if data.seen[key] then
		return false
	end
	data.seen[key] = true
	data.fresh[key] = true
	return true
end

function Collection.addPancake(data: any, family: number, rarity: number, count: number)
	local key = Collection.key(family, rarity)
	local total = (data.pancakes[key] or 0) + count
	data.pancakes[key] = if total > 0 then total else nil
end

function Collection.familyCount(config: any, data: any, family: number): number
	local count = 0
	for rarity = 1, config.MaxRarity do
		if data.seen[Collection.key(family, rarity)] then
			count += 1
		end
		if data.seen[Collection.key(family, rarity, true)] then
			count += 1
		end
	end
	return count
end

function Collection.hasSecret(config: any, data: any, family: number): boolean
	return data.seen[Collection.key(family, config.Secret.rarity)] == true
end

-- Jouet de la semaine n° index déjà trouvé ?
function Collection.hasWeekly(config: any, data: any, index: number): boolean
	return data.seen[Collection.key(index, config.Weekly.rarity)] == true
end

function Collection.weeklyCount(config: any, data: any): number
	local count = 0
	for index = 1, config.Weekly.count do
		count += if Collection.hasWeekly(config, data, index) then 1 else 0
	end
	return count
end

-- Jouets d'une famille gagnés en jouant, en version normale ou en crêpe
function Collection.earned(config: any, data: any, family: number, flat: boolean?): number
	local count = 0
	for rarity = 1, config.MaxRarity do
		local key = Collection.key(family, rarity, flat)
		if data.seen[key] and not data.bought[key] then
			count += 1
		end
	end
	return count
end

-- Prochaine récompense d'une famille : son numéro, ce qui est trouvé et ce qu'il faut. nil : toutes prises.
function Collection.nextSet(config: any, data: any, family: number): (number?, number, number)
	local step = (data.sets["f" .. family] or 0) + 1
	if not config.Collection.sets[step] then
		return nil, 0, 0
	end
	local found = Collection.earned(config, data, family)
	if step > 1 then
		found += Collection.earned(config, data, family, true)
	end
	return step, found, config.MaxRarity * (if step > 1 then 2 else 1)
end

-- Prend la récompense d'une famille. Renvoie ce qu'elle donne, nil si elle n'est pas prête.
function Collection.claim(config: any, data: any, family: any): any
	if type(family) ~= "number" or family ~= math.floor(family) or family < 1 or family > config.Families then
		return nil
	end
	local step, found, goal = Collection.nextSet(config, data, family)
	if not step or found < goal then
		return nil
	end
	local reward = config.Collection.sets[step]
	data.sets["f" .. family] = step
	data.capsules.tickets += reward.tickets
	table.insert(data.gifts, reward.block)
	return reward
end

-- Sans les jouets de la semaine : personne ne peut tous les avoir au début
function Collection.count(config: any, data: any): number
	local count = 0
	for family = 1, config.Families do
		count += Collection.familyCount(config, data, family) + (if Collection.hasSecret(config, data, family) then 1 else 0)
	end
	return count
end

function Collection.total(config: any): number
	return config.Families * (config.MaxRarity * 2 + 1)
end

-- Gains en plus grâce à la collection (0.12 = +12 %)
function Collection.bonus(config: any, data: any): number
	local bonus = Collection.weeklyCount(config, data) * config.Collection.perWeekly
	for family = 1, config.Families do
		local count = Collection.familyCount(config, data, family)
		bonus += count * config.Collection.perToy
		if count == config.MaxRarity * 2 then
			bonus += config.Collection.perFamily
		end
		if Collection.hasSecret(config, data, family) then
			bonus += config.Collection.perSecret
		end
	end
	return bonus
end

return Collection
