-- La machine à capsules : tirages de familiers et d'auras. Module pur.
-- Un tirage donne un objet, ou « chance » : on retire alors avec plus de chance, et ça se cumule jusqu'à un objet.
-- data.capsules = { tickets, paid, boost, done, progress, owned = { [clé] = niveau }, worn = { clés }, aura = clé ou "" }
local Tirages = {}

export type Item = { key: string, name: string, kind: string, rarity: number, weight: number }

-- La chance multiplie le poids de tout ce qui est rare (Config.Capsules.luckFrom et plus)
local function weight(config: any, item: Item, luck: number): number
	return if item.rarity >= config.Capsules.luckFrom then item.weight * luck else item.weight
end

-- Probabilité de retomber sur « chance » après step relances
function Tirages.again(config: any, step: number): number
	return if step < config.Capsules.maxSteps then config.Capsules.again else 0
end

-- Chance de départ d'un tirage
function Tirages.start(config: any, data: any): number
	return if data.capsules.boost > 0 then config.Capsules.boostLuck else 1
end

-- Probabilité de chaque objet pour un seul tirage, relance comprise : la somme et Tirages.again font 1
function Tirages.chances(config: any, luck: number, step: number): { [string]: number }
	local total = 0
	for _, item in config.Capsules.items do
		total += weight(config, item, luck)
	end
	local rest = 1 - Tirages.again(config, step)
	local chances = {}
	for _, item in config.Capsules.items do
		chances[item.key] = weight(config, item, luck) / total * rest
	end
	return chances
end

-- Probabilité de finir sur chaque objet, toutes les relances comptées : la somme fait 1. C'est ce qu'on affiche avant un achat.
function Tirages.final(config: any, start: number): { [string]: number }
	local sums: { [string]: number } = {}
	local reach, luck = 1, start
	for step = 0, config.Capsules.maxSteps do
		for key, chance in Tirages.chances(config, luck, step) do
			sums[key] = (sums[key] or 0) + reach * chance
		end
		reach *= Tirages.again(config, step)
		luck *= config.Capsules.againLuck
	end
	return sums
end

function Tirages.item(config: any, key: any): Item?
	for _, item in config.Capsules.items do
		if item.key == key then
			return item
		end
	end
	return nil
end

-- Tire jusqu'à un objet. Renvoie sa clé et le nombre de relances.
function Tirages.roll(config: any, start: number, rng: () -> number): (string, number)
	local luck = start
	for step = 0, config.Capsules.maxSteps do
		local left = rng()
		if left < Tirages.again(config, step) then
			luck *= config.Capsules.againLuck
			continue
		end
		left -= Tirages.again(config, step)
		local chances = Tirages.chances(config, luck, step)
		for _, item in config.Capsules.items do
			left -= chances[item.key]
			if left < 0 then
				return item.key, step
			end
		end
		return config.Capsules.items[1].key, step
	end
	return config.Capsules.items[1].key, 0
end

-- Bonus de gains d'un objet à son niveau
function Tirages.itemBonus(config: any, key: string, level: number): number
	local item = Tirages.item(config, key)
	if not item then
		return 0
	end
	local base = config.Capsules.bonus[item.rarity] * (if item.kind == "aura" then config.Capsules.auraFactor else 1)
	return base * (1 + config.Capsules.perLevel * (math.min(level, config.Capsules.maxLevel) - 1))
end

-- Bonus de gains de tout ce qui est porté
function Tirages.bonus(config: any, data: any): number
	local capsules = data.capsules
	local total = 0
	for _, key in capsules.worn do
		total += Tirages.itemBonus(config, key, capsules.owned[key] or 1)
	end
	if capsules.aura ~= "" then
		total += Tirages.itemBonus(config, capsules.aura, capsules.owned[capsules.aura] or 1)
	end
	return total
end

function Tirages.slots(config: any, passes: { [string]: boolean }): number
	return config.Capsules.slots + (if passes.pets then config.Passes.pets.slots else 0)
end

-- Porte ou range un familier ou une aura. Renvoie false si c'est impossible.
function Tirages.wear(config: any, data: any, key: any, slots: number): boolean
	local capsules = data.capsules
	local item = Tirages.item(config, key)
	if not item or not capsules.owned[item.key] then
		return false
	end
	if item.kind == "aura" then
		capsules.aura = if capsules.aura == item.key then "" else item.key
		return true
	end
	local at = table.find(capsules.worn, item.key)
	if at then
		table.remove(capsules.worn, at)
	else
		while #capsules.worn >= slots do
			table.remove(capsules.worn, 1)
		end
		table.insert(capsules.worn, item.key)
	end
	return true
end

-- Moins de places (un pass coupé) : les familiers en trop, les plus faibles, sont rangés
function Tirages.fit(config: any, data: any, slots: number)
	local capsules = data.capsules
	while #capsules.worn > slots do
		local worst, low = 1, math.huge
		for i, key in capsules.worn do
			local bonus = Tirages.itemBonus(config, key, capsules.owned[key] or 1)
			if bonus < low then
				worst, low = i, bonus
			end
		end
		table.remove(capsules.worn, worst)
	end
end

-- Range l'objet tiré : nouveau, ou un niveau de plus. Il est porté tout seul s'il fait mieux que le plus faible.
-- Renvoie true si c'est une découverte.
function Tirages.add(config: any, data: any, key: string, slots: number): boolean
	local capsules = data.capsules
	local item = Tirages.item(config, key) :: Item
	local level = capsules.owned[key]
	capsules.owned[key] = math.min((level or 0) + 1, config.Capsules.maxLevel)
	if level then
		return false
	end
	local value = Tirages.itemBonus(config, key, 1)
	if item.kind == "aura" then
		if capsules.aura == "" or value > Tirages.itemBonus(config, capsules.aura, capsules.owned[capsules.aura] or 1) then
			capsules.aura = key
		end
	elseif #capsules.worn < slots then
		table.insert(capsules.worn, key)
	else
		local worst, low = 1, math.huge
		for i, other in capsules.worn do
			local bonus = Tirages.itemBonus(config, other, capsules.owned[other] or 1)
			if bonus < low then
				worst, low = i, bonus
			end
		end
		if value > low then
			capsules.worn[worst] = key
		end
	end
	return true
end

-- Tickets gagnés en jouant : un toutes les Config.Capsules.presses pressions. Renvoie true quand un ticket tombe.
function Tirages.progress(config: any, data: any): boolean
	local capsules = data.capsules
	capsules.progress += 1
	if capsules.progress >= config.Capsules.presses then
		capsules.progress = 0
		capsules.tickets += 1
		return true
	end
	return false
end

-- Dépense un ticket. Les tirages achetés ne servent jamais à un joueur que Roblox restreint. Renvoie la chance de départ, ou nil.
function Tirages.spend(config: any, data: any, restricted: boolean): number?
	local capsules = data.capsules
	if capsules.tickets > 0 then
		capsules.tickets -= 1
	elseif capsules.paid > 0 and not restricted then
		capsules.paid -= 1
	else
		return nil
	end
	local luck = 1
	if capsules.boost > 0 and not restricted then
		luck = Tirages.start(config, data)
		capsules.boost -= 1
	end
	capsules.done += 1
	return luck
end

return Tirages
