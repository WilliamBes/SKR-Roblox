-- Cadeaux du temps de jeu, série quotidienne, index des objets et badges mérités. Module pur : config = Config,
-- data = sauvegarde, day = numéro du jour (UTC).
local Missions = require("./Missions")

local Cadeaux = {}

----------------------------------------------------------------------------------------------------
-- Cadeaux : l'un après l'autre, selon les minutes jouées dans la journée

function Cadeaux.giftReady(config: any, data: any, minutes: number): boolean
	local gift = config.Gifts[data.today.gifts + 1]
	return gift ~= nil and minutes >= gift.minutes
end

-- Ouvre le prochain cadeau. Renvoie sa récompense, nil si ce n'est pas l'heure.
function Cadeaux.openGift(config: any, data: any): any
	if not Cadeaux.giftReady(config, data, Missions.minutes(data)) then
		return nil
	end
	data.today.gifts += 1
	return config.Gifts[data.today.gifts].reward
end

----------------------------------------------------------------------------------------------------
-- Série quotidienne : 7 jours, puis elle recommence. Un jour manqué est pardonné, deux la remettent au début.

-- Le jour de la série (1 à 7) à encaisser ou déjà encaissé aujourd'hui, et s'il reste à encaisser
function Cadeaux.streakDay(config: any, data: any, day: number): (number, boolean)
	local streak = data.streak
	if streak.last == day then
		return (streak.count - 1) % #config.Streak.rewards + 1, false
	end
	local kept = streak.count > 0 and day - streak.last <= 1 + config.Streak.grace
	return (if kept then streak.count else 0) % #config.Streak.rewards + 1, true
end

function Cadeaux.claimStreak(config: any, data: any, day: number): any
	local number, ready = Cadeaux.streakDay(config, data, day)
	-- Une horloge qui recule ne redonne rien
	if not ready or day < data.streak.last then
		return nil
	end
	data.streak.count = if number == 1 and day - data.streak.last > 1 + config.Streak.grace then 1 else data.streak.count + 1
	data.streak.last = day
	return config.Streak.rewards[number]
end

----------------------------------------------------------------------------------------------------
-- Index : les objets déjà obtenus, par rareté

-- Note ce que la ferme contient de nouveau. Renvoie la liste { item, rarity } des découvertes.
function Cadeaux.discover(data: any): { { item: string, rarity: number } }
	local found = {}
	local function see(item: string, rarity: number, n: number)
		if n < 1 then
			return
		end
		local seen = data.index[item]
		if not seen then
			seen = { 0, 0, 0 }
			data.index[item] = seen
		end
		if seen[rarity] == 0 then
			seen[rarity] = 1
			table.insert(found, { item = item, rarity = rarity })
		end
	end
	for _, stock in data.output do
		for item, counts in stock do
			for rarity, n in counts do
				see(item, rarity, n)
			end
		end
	end
	for _, list in { data.barn, data.carried } do
		for _, crate in list do
			see(crate.item, crate.rarity, crate.n)
		end
	end
	return found
end

function Cadeaux.known(data: any, item: string, rarity: number): boolean
	return data.index[item] ~= nil and data.index[item][rarity] == 1
end

----------------------------------------------------------------------------------------------------
-- Badges : les clés de ceux que cette sauvegarde mérite

function Cadeaux.badges(config: any, data: any): { string }
	local earned = {}
	for _, badge in config.Badges do
		local ok = false
		if badge.owned then
			ok = data.owned[badge.owned] == true
		elseif badge.counter then
			ok = Missions.counter(data, badge.counter) >= badge.target
		elseif badge.streak then
			ok = data.streak.count >= badge.streak
		elseif badge.rarity then
			for _, seen in data.index do
				ok = ok or seen[badge.rarity] == 1
			end
		end
		if ok then
			table.insert(earned, badge.key)
		end
	end
	return earned
end

return Cadeaux
