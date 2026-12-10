-- Fournées des bâtiments qui transforment. Module pur.
-- recipe : { inputs = { item = quantité }, water = unités, output = item, seconds = durée }.
local Recettes = {}

local function total(counts: { number }?): number
	if not counts then
		return 0
	end
	return counts[1] + counts[2] + counts[3]
end

-- La fournée peut-elle démarrer ? Sinon, la raison : "input", "water" ou "full".
function Recettes.ready(recipe: any, input: any, water: number, outputFree: number): (boolean, string?)
	for item, need in recipe.inputs do
		if total(input[item]) < need then
			return false, "input"
		end
	end
	if water < recipe.water then
		return false, "water"
	end
	if outputFree < 1 then
		return false, "full"
	end
	return true, nil
end

-- Retire les entrées d'une fournée, au hasard parmi le stock. Renvoie les quantités consommées
-- par rareté, tous items confondus.
function Recettes.consume(recipe: any, input: any, random: () -> number): { number }
	local consumed = { 0, 0, 0 }
	-- Ordre fixe des items : le tirage ne dépend que du hasard donné
	local items = {}
	for item in recipe.inputs do
		table.insert(items, item)
	end
	table.sort(items)
	for _, item in items do
		local counts = input[item]
		for _ = 1, recipe.inputs[item] do
			local left = total(counts)
			if left <= 0 then
				break
			end
			local x = random() * left
			local rarity = 3
			for i = 1, 3 do
				x -= counts[i]
				if x < 0 then
					rarity = i
					break
				end
			end
			counts[rarity] -= 1
			consumed[rarity] += 1
		end
	end
	return consumed
end

-- Nombre de produits d'une fournée avec un bonus fractionnaire (broyeur) : les fractions s'additionnent
-- d'une fournée à l'autre. Renvoie le nombre et le reste à garder.
function Recettes.yield(bonus: number, carry: number): (number, number)
	local sum = carry + bonus
	local extra = math.floor(sum + 1e-9)
	return 1 + extra, sum - extra
end

return Recettes
