-- Échange de crêpes entre deux joueurs. Module pur : a et b sont les deux sauvegardes.
-- Chacun valide deux fois (prêt, puis confirmé) ; toute modification annule les validations des deux.
local Collection = require("./Collection")

local Echange = {}

export type Side = { offer: { [string]: number }, ready: boolean, confirmed: boolean }
export type Trade = { a: Side, b: Side }

function Echange.new(): Trade
	return {
		a = { offer = {}, ready = false, confirmed = false },
		b = { offer = {}, ready = false, confirmed = false },
	}
end

local function reset(trade: Trade)
	for _, side in { trade.a, trade.b } do
		side.ready = false
		side.confirmed = false
	end
end

-- Règle la quantité offerte d'une crêpe. Renvoie false si elle est refusée.
function Echange.set(config: any, trade: Trade, who: string, data: any, key: any, count: any): boolean
	local side: Side = (trade :: any)[who]
	if not Collection.parse(config, key) or type(count) ~= "number" or count ~= math.floor(count) then
		return false
	end
	if count < 0 or count > (data.pancakes[key] or 0) then
		return false
	end
	if count > 0 and not side.offer[key] then
		local used = 0
		for _ in side.offer do
			used += 1
		end
		if used >= config.Trade.slots then
			return false
		end
	end
	side.offer[key] = (if count > 0 then count else nil) :: any
	reset(trade)
	return true
end

function Echange.empty(trade: Trade): boolean
	return next(trade.a.offer) == nil and next(trade.b.offer) == nil
end

-- 1re validation
function Echange.ready(trade: Trade, who: string): boolean
	if Echange.empty(trade) then
		return false
	end
	(trade :: any)[who].ready = true
	return true
end

-- 2e validation : seulement quand les deux sont prêts
function Echange.confirm(trade: Trade, who: string): boolean
	if not (trade.a.ready and trade.b.ready) then
		return false
	end
	(trade :: any)[who].confirmed = true
	return true
end

function Echange.unready(trade: Trade)
	reset(trade)
end

function Echange.done(trade: Trade): boolean
	return trade.a.confirmed and trade.b.confirmed
end

local function owns(data: any, offer: { [string]: number }): boolean
	for key, count in offer do
		if (data.pancakes[key] or 0) < count then
			return false
		end
	end
	return true
end

-- Fait l'échange, en entier ou pas du tout
function Echange.apply(config: any, trade: Trade, a: any, b: any): boolean
	if not Echange.done(trade) or not owns(a, trade.a.offer) or not owns(b, trade.b.offer) then
		return false
	end
	local function give(from: any, to: any, offer: { [string]: number })
		for key, count in offer do
			local family, rarity = Collection.parse(config, key)
			if family and rarity then
				Collection.addPancake(from, family, rarity, -count)
				Collection.addPancake(to, family, rarity, count)
				Collection.discover(to, family, rarity, true)
			end
		end
	end
	give(a, b, trade.a.offer)
	give(b, a, trade.b.offer)
	return true
end

return Echange
