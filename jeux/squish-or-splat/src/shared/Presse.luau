-- Les blocs, les tirages et les chances de la presse. Module pur : config = Config, data = sauvegarde,
-- rng = fonction qui renvoie un nombre de 0 à 1 (exclu).
local Blocs = require("./Blocs")

local Presse = {}

export type Block = { kind: string, family: number }
export type Toy = { f: number, r: number, v: number, k: string?, flat: boolean?, s: string? } -- famille, rareté, gain par seconde, bloc, version rare

-- Familles débloquées : celles du départ, puis une par rebirth
function Presse.families(config: any, data: any): number
	return math.min(config.Families, config.FamiliesStart + data.rebirths)
end

-- Chances de chaque rareté à la 1re pression, pour un niveau de puissance et un bloc donnés.
-- Renvoie une liste de Config.MaxRarity chances, dont le total fait 1 (le jouet secret se tire avant, à part).
function Presse.baseChances(config: any, power: number, kind: string?): { number }
	local row = config.Press.base[1]
	for _, candidate in config.Press.base do
		if power >= candidate.from then
			row = candidate
		end
	end
	local shift = if kind and config.Blocks[kind] then config.Blocks[kind].rarity or 0 else 0
	local list = {}
	for i = 1, config.MaxRarity do
		list[i] = 0
	end
	for i, chance in row.chances do
		local at = math.min(config.MaxRarity, i + shift)
		list[at] += chance
	end
	return list
end

function Presse.draw(chances: { number }, roll: number): number
	local total = 0
	local last = 1
	for i, chance in chances do
		if chance > 0 then
			total += chance
			last = i
			if roll < total then
				return i
			end
		end
	end
	return last
end

-- Le week-end (samedi et dimanche, heure UTC), les blocs de fête apparaissent
function Presse.weekend(time: number): boolean
	local day = (math.floor(time / 86400) + 4) % 7 -- le 1er janvier 1970 était un jeudi ; 0 = dimanche
	return day == 0 or day == 6
end

-- Chance qu'un tour contienne ce bloc spécial (le plus rare passe d'abord)
function Presse.specialChance(config: any, kind: string, time: number): number
	local left = 1
	for _, other in config.SpecialOrder do
		local chance = if other ~= "party" or Presse.weekend(time) then config.Blocks[other].special else 0
		if other == kind then
			return left * chance
		end
		left *= 1 - chance
	end
	return 0
end

-- Trois blocs différents parmi ceux du joueur. data.gifts : blocs offerts, servis en premier. passes : voir Blocs.
function Presse.offer(config: any, data: any, time: number, rng: () -> number, passes: { [string]: boolean }?): { Block }
	local families = Presse.families(config, data)
	local kinds = Blocs.pool(config, data, passes)
	for i = #kinds, 2, -1 do
		local j = 1 + math.floor(rng() * i)
		kinds[i], kinds[j] = kinds[j], kinds[i]
	end
	while #kinds > 3 do
		table.remove(kinds)
	end
	local special = nil
	if data.gifts[1] then
		special = table.remove(data.gifts, 1)
	else
		for _, kind in config.SpecialOrder do
			if (kind ~= "party" or Presse.weekend(time)) and rng() < config.Blocks[kind].special then
				special = kind
				break
			end
		end
	end
	if special and not table.find(kinds, special) then
		kinds[1 + math.floor(rng() * #kinds)] = special
	end
	local blocks = {}
	for i, kind in kinds do
		local family = families
		if families > 1 and rng() >= config.Press.newestFamily then
			family = 1 + math.floor(rng() * (families - 1))
		end
		blocks[i] = { kind = kind, family = family }
	end
	return blocks
end

-- Gain par seconde d'un jouet neuf, sans les bonus du joueur
function Presse.value(config: any, power: number, rarity: number, kind: string?): number
	local block = kind and config.Blocks[kind]
	return config.Press.rarityFactor ^ (rarity - 1) * config.Upgrades.power.factor ^ power * (block and block.value or 1)
end

-- Chance de réussir la n-ième pression. nil : plus de pression possible (4 au plus, ou rareté maximale).
-- lucky : le pass « chance améliorée » agit (jamais pour un joueur restreint)
function Presse.odds(config: any, press: number, rarity: number, kind: string?, lucky: boolean?): number?
	local base = config.Press.odds[press]
	if not base or press > config.Press.maxPresses or rarity >= config.MaxRarity then
		return nil
	end
	local block = kind and config.Blocks[kind]
	if press == 1 or (block and press <= 1 + (block.sure or 0)) then
		return 1
	end
	if block then
		base += block.odds or 0
	end
	if lucky then
		base += config.Press.luckBonus
	end
	return math.min(config.Press.maxOdds, base)
end

-- Chance de réussir toutes les pressions jusqu'à la n-ième, sur un bloc et un jouet ordinaires
function Presse.reach(config: any, press: number, lucky: boolean?): number
	local total = 1
	for n = 2, press do
		total *= Presse.odds(config, n, 1, nil, lucky) or 0
	end
	return total
end

function Presse.first(config: any, power: number, block: Block, rng: () -> number): Toy
	local secret = config.Secret
	if rng() < secret.chance then
		return { f = block.family, r = secret.rarity, v = Presse.value(config, power, secret.rarity) * secret.value, k = block.kind }
	end
	local rarity = Presse.draw(Presse.baseChances(config, power, block.kind), rng())
	return { f = block.family, r = rarity, v = Presse.value(config, power, rarity, block.kind), k = block.kind }
end

function Presse.up(config: any, toy: Toy)
	toy.r += 1
	toy.v *= config.Press.rarityFactor
end

-- Une pression réussie peut rendre le jouet énorme, doré ou arc-en-ciel. Certains blocs en ont plus de chances, ou
-- garantissent au moins une version. Renvoie true si c'est arrivé.
function Presse.variant(config: any, toy: Toy, rng: () -> number): boolean
	if toy.s or toy.r > config.MaxRarity then
		return false
	end
	local block = toy.k and config.Blocks[toy.k] or {}
	local left = rng()
	for _, key in config.VariantOrder do
		local info = config.Variants[key]
		left -= info.chance * (block.variants or 1)
		if left < 0 or key == block.variant then
			toy.s = key
			toy.v *= info.value
			return true
		end
	end
	return false
end

-- Chance d'obtenir chaque version rare à une pression, pour un bloc donné
function Presse.variantChances(config: any, kind: string?): { [string]: number }
	local block = kind and config.Blocks[kind] or {}
	local list, left = {}, 1
	for _, key in config.VariantOrder do
		list[key] = if left <= 0 then 0 elseif key == block.variant then left else config.Variants[key].chance * (block.variants or 1)
		left -= list[key]
	end
	return list
end

-- Jouets identiques que donne un jouet gardé. Un seul pour une crêpe, le jouet secret et celui de la semaine.
function Presse.copies(config: any, toy: Toy): number
	local block = toy.k and config.Blocks[toy.k]
	return if block and not toy.flat and toy.r <= config.MaxRarity then block.copies or 1 else 1
end

-- La jauge se remplit à chaque crêpe ; pleine, elle garantit la pression risquée suivante
function Presse.safe(config: any, data: any): boolean
	return data.gauge >= config.Press.gauge
end

function Presse.fill(config: any, data: any)
	data.gauge = math.min(config.Press.gauge, data.gauge + 1)
end

-- Argent d'une réussite, en secondes de gain du jouet
function Presse.streakSeconds(config: any, streak: number): number
	return config.Streak.seconds * math.min(streak, config.Streak.max)
end

function Presse.flatten(config: any, toy: Toy)
	toy.flat = true
	toy.v *= config.Press.flatFactor
end

-- Durée d'une pression, en secondes
function Presse.duration(config: any, level: number, fast: boolean?): number
	local speed = config.Upgrades.speed
	local seconds = speed.base + (speed.min - speed.base) * math.min(1, level / speed.max)
	return if fast then seconds / config.Passes.fast.factor else seconds
end

-- Le meilleur des trois blocs pour la presse automatique
function Presse.best(config: any, blocks: { Block }): number
	local best, score = 1, -1
	for i, block in blocks do
		local info = config.Blocks[block.kind]
		local variant = if info.variant then config.Variants[info.variant].value else 1
		local value = (info.value or 1) * variant * config.Press.rarityFactor ^ (info.rarity or 0) * (info.best or 1)
		if value > score then
			best, score = i, value
		end
	end
	return best
end

return Presse
