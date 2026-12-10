-- Tirages de rareté. Module pur : le hasard est toujours donné par l'appelant (r dans [0, 1)).
-- Raretés : 1 commun, 2 rare, 3 légendaire. Une quantité par rareté s'écrit { communs, rares, légendaires }.
local Rarete = {}

-- Indice tiré selon des poids
function Rarete.pick(weights: { number }, r: number): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local x = r * total
	for i, weight in weights do
		x -= weight
		if x < 0 then
			return i
		end
	end
	return #weights
end

-- Ouvre un sac de count graines : renvoie la rareté de chacune, dans l'ordre du tirage
function Rarete.openBag(odds: { number }, count: number, random: () -> number): { number }
	local seeds = {}
	for i = 1, count do
		seeds[i] = Rarete.pick(odds, random())
	end
	return seeds
end

-- Moyenne des scores (commun 0, rare 1, légendaire 2) d'entrées données par rareté
function Rarete.average(counts: { number }): number
	local total, sum = 0, 0
	for i, n in counts do
		total += n
		sum += n * (i - 1)
	end
	return if total > 0 then sum / total else 0
end

-- Chances du produit pour une moyenne d'entrées, interpolées entre les tables
function Rarete.odds(tables: { { number } }, average: number): { number }
	local a = math.clamp(average, 0, #tables - 1)
	local low = math.floor(a)
	local high = math.min(low + 1, #tables - 1)
	local f = a - low
	local result = {}
	for i = 1, #tables[1] do
		result[i] = tables[low + 1][i] * (1 - f) + tables[high + 1][i] * f
	end
	return result
end

-- Rareté d'un produit selon les entrées consommées (l'eau n'en fait pas partie)
function Rarete.output(tables: { { number } }, consumed: { number }, r: number): number
	return Rarete.pick(Rarete.odds(tables, Rarete.average(consumed)), r)
end

return Rarete
