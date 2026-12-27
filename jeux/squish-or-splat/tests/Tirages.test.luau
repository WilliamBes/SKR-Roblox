-- La machine à capsules : chances exactes, relances, niveaux, familiers portés.
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Economie = require("../src/shared/Economie")
local Tirages = require("../src/shared/Tirages")

local function sum(list: { [string]: number }): number
	local total = 0
	for _, value in list do
		total += value
	end
	return total
end

for _, luck in { 1, Config.Capsules.boostLuck, 64 } do
	assert(math.abs(sum(Tirages.final(Config, luck)) - 1) < 1e-9, "les chances finales font 100 %")
	assert(math.abs(sum(Tirages.chances(Config, luck, 0)) + Config.Capsules.again - 1) < 1e-9, "un tirage fait 100 %")
	assert(math.abs(sum(Tirages.chances(Config, luck, Config.Capsules.maxSteps)) - 1) < 1e-9, "la dernière relance donne un objet")
end
local plain, boosted = Tirages.final(Config, 1), Tirages.final(Config, Config.Capsules.boostLuck)
for _, item in Config.Capsules.items do
	assert(plain[item.key] > 0, "tout peut tomber")
	if item.rarity >= Config.Capsules.luckFrom then
		assert(boosted[item.key] > plain[item.key], "la chance aide les objets rares")
	end
end

-- Le tirage suit les chances affichées
math.randomseed(7)
local counts, runs = {}, 60000
for _ = 1, runs do
	local key = Tirages.roll(Config, 1, math.random)
	counts[key] = (counts[key] or 0) + 1
end
for _, item in Config.Capsules.items do
	if plain[item.key] > 0.02 then
		assert(math.abs((counts[item.key] or 0) / runs / plain[item.key] - 1) < 0.12, "fréquence de " .. item.key)
	end
end

-- Niveaux, port automatique, places
local data = Donnees.new(Config)
local first, second = Config.Capsules.items[1], nil
local pets = {}
for _, item in Config.Capsules.items do
	if item.kind == "pet" then
		table.insert(pets, item.key)
	elseif not second then
		second = item.key
	end
end
assert(Tirages.bonus(Config, data) == 0, "rien au départ")
assert(Tirages.add(Config, data, first.key, 3) and not Tirages.add(Config, data, first.key, 3), "découvert une seule fois")
assert(data.capsules.owned[first.key] == 2, "un doublon monte de niveau")
for _ = 1, 20 do
	Tirages.add(Config, data, first.key, 3)
end
assert(data.capsules.owned[first.key] == Config.Capsules.maxLevel, "niveau maximal")
for _, key in pets do
	Tirages.add(Config, data, key, 3)
end
assert(#data.capsules.worn == 3, "trois familiers portés")
assert(table.find(data.capsules.worn, pets[#pets]), "le meilleur est porté")
Tirages.add(Config, data, second :: any, 3)
assert(data.capsules.aura == second, "aura portée")
local before = Economie.multiplier(Config, data, { passes = {}, friends = 0 })
assert(Tirages.wear(Config, data, second, 3) and data.capsules.aura == "", "aura rangée")
assert(Economie.multiplier(Config, data, { passes = {}, friends = 0 }) < before, "l'aura comptait dans les gains")
assert(not Tirages.wear(Config, data, "rien", 3), "objet inconnu refusé")
assert(Tirages.wear(Config, data, pets[1], 3) and #data.capsules.worn == 3, "jamais plus de places que prévu")

-- Un pass coupé : seuls les plus faibles sont rangés
local best = data.capsules.worn[1]
for _, key in data.capsules.worn do
	best = if Tirages.itemBonus(Config, key, 1) > Tirages.itemBonus(Config, best, 1) then key else best
end
Tirages.fit(Config, data, 1)
assert(#data.capsules.worn == 1 and data.capsules.worn[1] == best, "le meilleur reste porté")

-- Tickets : gagnés d'abord, achetés ensuite, jamais pour un joueur restreint
data.capsules.tickets, data.capsules.paid, data.capsules.boost = 1, 1, 1
assert(Tirages.spend(Config, data, true) == 1 and data.capsules.boost == 1, "restreint : ticket gagné, sans la chance achetée")
assert(Tirages.spend(Config, data, true) == nil, "restreint : pas de tirage acheté")
assert(Tirages.spend(Config, data, false) == Config.Capsules.boostLuck and data.capsules.boost == 0, "tirage acheté avec la chance")
assert(Tirages.spend(Config, data, false) == nil, "plus de ticket")
local won = 0
for _ = 1, Config.Capsules.presses * 2 do
	if Tirages.progress(Config, data) then
		won += 1
	end
end
assert(won == 2 and data.capsules.tickets == 2, "un ticket par palier")

print("Tirages OK")
