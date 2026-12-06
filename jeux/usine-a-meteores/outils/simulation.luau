-- Simulation de l'économie (lancée par simulation.sh, qui fournit les variables Config et Regles).
-- Un joueur parfait ramasse une part des météores avec le combo au maximum, achète l'amélioration la plus rentable et fait rebirth dès que possible.
-- Avec familiers, il consacre en plus aux œufs une part (BUDGET) du prix de chaque rebirth et fusionne dès qu'il peut.
-- Non comptés : amis, index des météores, game passes, boosts, cadeaux et quêtes.
-- Un vrai joueur est 2 à 3 fois plus lent (pauses, hésitations, jeu en arrière-plan).

-- Facteur retenu pour estimer un joueur moyen à partir du joueur parfait (à vérifier avec les statistiques)
local averageFactor = 2.5
-- Objectif de réglage : durée du premier rebirth du joueur parfait avec familiers, en minutes
local targetFirstRebirth = 17
-- Portée d'aimant (studs) à partir de laquelle le joueur ramasse tous les météores
local fullRadius = 21

-- Multiplicateur de gains apporté par les familiers : équipe active et index
local function petMultiplier(pets)
	local found = Regles.discoveredPets(pets, Config.PetOrder)
	local index = Regles.indexBonus(found, #Config.PetOrder, Config.PetIndex.bonusPerPet, Config.PetIndex.completeBonus)
	return (1 + Config.teamBonus(Config.equippedPets(pets))) * (1 + index)
end

local function addPet(pets, key)
	pets[key] = (pets[key] or 0) + 1
	Regles.fuse(pets, key, "Golden" .. key, Config.Fusion.count)
end

local function totalWeight(egg)
	local total = 0
	for _, weight in egg.weights do
		total += weight
	end
	return total
end

local function draw(pets, egg)
	local roll = math.random() * totalWeight(egg)
	for _, key in Config.PetOrder do
		local weight = egg.weights[key]
		if weight then
			roll -= weight
			if roll <= 0 then
				addPet(pets, key)
				return
			end
		end
	end
end

-- Œuf débloqué au meilleur gain espéré par rapport à son prix ; le plus avancé si aucun n'apporte rien
local function chooseEgg(pets, rebirths)
	local now = petMultiplier(pets)
	local best, bestScore, latest = nil, 0, nil
	for _, name in Config.EggOrder do
		local egg = Config.Eggs[name]
		if rebirths >= egg.rebirths then
			latest = egg
			local gain = 0
			for key, weight in egg.weights do
				local after = table.clone(pets)
				addPet(after, key)
				gain += weight / totalWeight(egg) * (petMultiplier(after) - now)
			end
			local score = gain / now / egg.costFactor
			if score > bestScore then
				best, bestScore = egg, score
			end
		end
	end
	return best or latest
end

local function simulate(rebirthsTarget, collectRatio, eggBudget)
	local rebirths, t = 0, 0
	local log = {}
	local upgrades = {SpawnRate=0, MeteorValue=0, Refinery=0, Magnet=0}
	local cash, dt = 0, 1
	local start = 0
	local maxedAt = {} -- minute de la manche où chaque amélioration atteint son niveau max
	local pets, bonus = {}, 1
	-- credit : ce qu'il reste à dépenser en œufs, en multiples du prix du rebirth
	local credit = eggBudget
	local egg = eggBudget > 0 and chooseEgg(pets, 0) or nil
	while rebirths < rebirthsTarget and t < 3600*20 do
		local mult = Config.rebirthMultiplier(rebirths) * bonus
		local income = Config.estimatedIncome(upgrades, rebirths) * mult
		-- ramassage partiel sans aimant
		local rate = (income - Config.refineryIncome(upgrades.Refinery) * mult) * Config.Combo.max
		-- l'aimant ramasse tout à partir de fullRadius studs de portée
		local magnetShare = math.min(1, (Config.magnetRadius(upgrades.Magnet) - Config.Magnet.base) / (fullRadius - Config.Magnet.base))
		income = Config.refineryIncome(upgrades.Refinery) * mult + rate * (collectRatio + (1-collectRatio) * magnetShare)
		cash += income * dt
		t += dt
		-- ouvre les œufs que le budget et l'argent permettent
		while egg and credit >= egg.costFactor and cash >= Config.rebirthCost(rebirths) * egg.costFactor do
			cash -= Config.rebirthCost(rebirths) * egg.costFactor
			credit -= egg.costFactor
			draw(pets, egg)
			bonus = petMultiplier(pets)
			egg = chooseEgg(pets, rebirths)
		end
		-- achète tant qu'il y a un gain rentable
		local bought = true
		while bought do
			bought = false
			local bestKey, bestScore
			for key, u in Config.Upgrades do
				local lvl = upgrades[key]
				if lvl < u.max then
					local cost = Config.upgradeCost(key, lvl, rebirths)
					if cost <= cash then
						local before = Config.estimatedIncome(upgrades, rebirths)
						upgrades[key] += 1
						local after = Config.estimatedIncome(upgrades, rebirths)
						upgrades[key] -= 1
						local score = (after - before) / cost + (key == "Magnet" and 0.0005 or 0)
						if not bestScore or score > bestScore then bestKey, bestScore = key, score end
					end
				end
			end
			if bestKey then
				cash -= Config.upgradeCost(bestKey, upgrades[bestKey], rebirths); upgrades[bestKey] += 1; bought = true
				if upgrades[bestKey] >= Config.Upgrades[bestKey].max and not maxedAt[bestKey] then maxedAt[bestKey] = (t - start) / 60 end
			end
		end
		-- le rebirth attend que les œufs prévus soient ouverts
		if cash >= Config.rebirthCost(rebirths) and not (egg and credit >= egg.costFactor) then
			rebirths += 1
			table.insert(log, { minutes = (t - start)/60, bonus = bonus, magnet = maxedAt.Magnet or math.huge, spawn = maxedAt.SpawnRate or math.huge })
			maxedAt = {}
			start = t
			cash = 0
			for k in upgrades do upgrades[k] = 0 end
			if egg then
				credit += eggBudget
				egg = chooseEgg(pets, rebirths)
			end
		end
	end
	return log
end

local function maxText(minutes)
	return if minutes == math.huge then "jamais" else string.format("%.1f min", minutes)
end

local function median(values)
	table.sort(values)
	return values[math.ceil(#values / 2)]
end

local ratio = tonumber(RATIO) or 0.7
local count = tonumber(COUNT) or 10
local budget = tonumber(BUDGET) or 0.5
local runs = 25

-- Toujours avec familiers : on règle l'économie pour le joueur qui ouvre des œufs
local withPets = {}
for seed = 1, runs do
	math.randomseed(seed)
	withPets[seed] = simulate(count, ratio, budget)
end

print(string.format("Joueur parfait, ramasse %d%% des météores sans aimant, %d rebirths.", ratio * 100, count))
print(string.format("Œufs : %.0f%% du prix de chaque rebirth ; médiane de %d parties.", budget * 100, runs))
local petTotal = 0
local first = 0
for i = 1, count do
	local minutes, bonuses, magnets, spawns = {}, {}, {}, {}
	for _, log in withPets do
		if log[i] then
			table.insert(minutes, log[i].minutes)
			table.insert(bonuses, log[i].bonus)
			table.insert(magnets, log[i].magnet)
			table.insert(spawns, log[i].spawn)
		end
	end
	if #minutes == 0 then
		break
	end
	local m = median(minutes)
	if i == 1 then
		first = m
	end
	petTotal += m
	print(string.format("rebirth %2d : %5.1f min (familiers x%.1f) | maxés après : aimant %s, fréquence %s",
		i, m, median(bonuses), maxText(median(magnets)), maxText(median(spawns))))
end
print(string.format("total : %.0f min", petTotal))
print(string.format("Premier rebirth avec familiers : %.1f min (objectif : %d min).", first, targetFirstRebirth))
print(string.format("Joueur moyen (estimation x%.1f) : premier rebirth vers %.1f min.", averageFactor, first * averageFactor))
