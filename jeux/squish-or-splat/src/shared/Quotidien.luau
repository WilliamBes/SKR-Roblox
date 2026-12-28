-- Récompense du jour. Module pur : les jours sont comptés en heure UTC. Un jour manqué recommence la série.
local Quotidien = {}

function Quotidien.day(time: number): number
	return math.floor(time / 86400)
end

function Quotidien.available(data: any, time: number): boolean
	return Quotidien.day(time) > data.daily.day
end

-- Case de la série que le joueur prendrait maintenant (1 à 7)
function Quotidien.slot(config: any, data: any, time: number): number
	local streak = data.daily.streak
	if Quotidien.day(time) > data.daily.day + 1 then
		streak = 0
	elseif not Quotidien.available(data, time) then
		streak -= 1 -- déjà prise aujourd'hui : on montre celle-là
	end
	return math.max(0, streak) % #config.Daily + 1
end

function Quotidien.amount(config: any, slot: number, income: number): number
	local reward = config.Daily[slot]
	return math.max(reward.floor, math.floor(income * reward.minutes * 60))
end

-- Ajoute les blocs offerts d'une récompense, servis un par tour
local function giveBlocks(data: any, reward: any)
	for _ = 1, if reward.block then reward.count or 1 else 0 do
		table.insert(data.gifts, reward.block)
	end
end

-- Prend la récompense : renvoie la case et l'argent, ou nil si elle est déjà prise
function Quotidien.claim(config: any, data: any, time: number, income: number): (number?, number?)
	if not Quotidien.available(data, time) then
		return nil, nil
	end
	local slot = Quotidien.slot(config, data, time)
	if Quotidien.day(time) > data.daily.day + 1 then
		data.daily.streak = 0
	end
	data.daily.day = Quotidien.day(time)
	data.daily.streak += 1
	local amount = Quotidien.amount(config, slot, income)
	data.money += amount
	giveBlocks(data, config.Daily[slot])
	return slot, amount
end

-- Compteurs du jour : temps joué, cadeaux et jouet à trouver. Repart de zéro à minuit UTC. Renvoie true si le jour vient de changer.
function Quotidien.refresh(config: any, data: any, time: number, families: number): boolean
	local day = Quotidien.day(time)
	if data.today.day == day then
		return false
	end
	data.today = { day = day, seconds = 0, gifts = 0, f = day % families + 1, r = config.Hunt.rarity, found = false }
	return true
end

-- Prochain cadeau de temps joué, et secondes qui manquent (0 : à prendre). nil : tous pris.
function Quotidien.nextGift(config: any, data: any): (any, number)
	local gift = config.Gifts[data.today.gifts + 1]
	if not gift then
		return nil, 0
	end
	return gift, math.max(0, gift.at * 60 - data.today.seconds)
end

function Quotidien.takeGift(config: any, data: any): any
	local gift, left = Quotidien.nextGift(config, data)
	if not gift or left > 0 then
		return nil
	end
	data.today.gifts += 1
	if gift.tickets then
		data.capsules.tickets += gift.tickets
	end
	giveBlocks(data, gift)
	return gift
end

-- Le joueur vient de garder ce jouet : true si c'était celui à trouver
function Quotidien.hunt(config: any, data: any, family: number, rarity: number): boolean
	local today = data.today
	if today.found or today.f ~= family or today.r ~= rarity then
		return false
	end
	today.found = true
	data.capsules.tickets += config.Hunt.tickets
	return true
end

-- Jouet du jour de la boutique : le même pour tout le monde, il change à minuit UTC
function Quotidien.toy(config: any, time: number): (number, number)
	return Quotidien.day(time) % config.Families + 1, config.DailyToy.rarity
end

return Quotidien
