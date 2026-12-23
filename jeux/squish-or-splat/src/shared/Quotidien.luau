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
	local block = config.Daily[slot].block
	if block then
		table.insert(data.gifts, block)
	end
	return slot, amount
end

-- Jouet du jour : le même pour tout le monde, il change à minuit UTC
function Quotidien.toy(config: any, time: number): (number, number)
	return Quotidien.day(time) % config.Families + 1, config.DailyToy.rarity
end

return Quotidien
