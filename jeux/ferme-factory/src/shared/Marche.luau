-- Prix du marché et affichage de l'argent. Module pur.
local Marche = {}

-- Nouveau multiple du prix de marché : un pas vers le prix normal (1), puis une variation au hasard, entre les bornes
function Marche.step(factor: number, r: number, market: any): number
	local pulled = factor + (1 - factor) * market.pull
	return math.clamp(pulled * (1 + (r * 2 - 1) * market.maxStep), market.min, market.max)
end

-- Ajoute un point à une courbe, sans dépasser max points
function Marche.push(history: { number }, value: number, max: number)
	table.insert(history, value)
	while #history > max do
		table.remove(history, 1)
	end
end

-- Prix d'un objet d'une rareté. factors : { [item] = multiple du prix de marché }
function Marche.price(config: any, factors: any, item: string, rarity: number): number
	return config.Items[item].price * config.Rarities[rarity].price * (factors[item] or 1)
end

-- Valeur de vente de caisses
function Marche.value(config: any, factors: any, crates: { any }): number
	local total = 0
	for _, crate in crates do
		total += crate.n * Marche.price(config, factors, crate.item, crate.rarity)
	end
	return total
end

local SUFFIXES = { "", "K", "M", "B", "T" }

-- « 0.45 $ », « 12.3 $ », « 1.25K $ ». Arrondi vers le bas : on n'affiche jamais plus que ce qu'on a.
function Marche.money(amount: number): string
	local n = math.max(0, amount) + 1e-9
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	local decimals = if n < 10 then 2 elseif n < 100 then 1 elseif index > 1 then 0 else 0
	local scale = 10 ^ decimals
	local text = string.format("%." .. decimals .. "f", math.floor(n * scale) / scale)
	if decimals > 0 then
		text = (text:gsub("0+$", ""):gsub("%.$", ""))
	end
	return text .. SUFFIXES[index] .. " $"
end

return Marche
