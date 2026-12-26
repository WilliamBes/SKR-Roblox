-- L'étal de la ferme : il vend tout seul, doucement, ce qui dort au stockage. Module pur : config = Config, data = sauvegarde.
local Marche = require("./Marche")
local Progression = require("./Progression")

local Etal = {}

local COMMON = 1

-- Objets d'un article à laisser au stockage : de quoi nourrir les bâtiments achetés
local function kept(config: any, data: any, item: string): number
	for building, recipe in config.Recipes do
		if data.owned[building] and recipe.inputs[item] then
			return config.Stall.keep
		end
	end
	return 0
end

-- Vend l'article commun le plus cher, au prix normal, bonus compris. Renvoie l'argent gagné, l'article et la quantité ; 0 s'il
-- n'y a rien à vendre
function Etal.sell(config: any, data: any): (number, string?, number)
	if not data.owned.stall then
		return 0, nil, 0
	end
	local best, bestPrice, bestCount = nil, 0, 0
	for _, item in config.ItemOrder do
		local total, common = 0, 0
		for _, crate in data.barn do
			if crate.item == item then
				total += crate.n
				common += if crate.rarity == COMMON then crate.n else 0
			end
		end
		local n = math.floor(math.min(config.Stall.batch, common, total - kept(config, data, item)))
		local price = Marche.price(config, {}, item, COMMON)
		if n >= 1 and price > bestPrice then
			best, bestPrice, bestCount = item, price, n
		end
	end
	if not best then
		return 0, nil, 0
	end
	-- Les caisses entamées d'abord : elles libèrent leur place plus tôt
	local left = bestCount
	while left > 0 do
		local smallest: number? = nil
		for i, crate in data.barn do
			if crate.item == best and crate.rarity == COMMON and (not smallest or crate.n < data.barn[smallest].n) then
				smallest = i
			end
		end
		local crate = data.barn[smallest :: number]
		local n = math.min(left, crate.n)
		crate.n -= n
		left -= n
		if crate.n <= 0 then
			table.remove(data.barn, smallest :: number)
		end
	end
	local amount = bestCount * bestPrice * Progression.saleFactor(config, data)
	data.money += amount
	data.earned += amount
	return amount, best, bestCount
end

return Etal
