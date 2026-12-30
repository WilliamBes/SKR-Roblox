-- Tests de la boutique de blocs, des effets de chaque bloc, des blocs offerts et des missions d'étagère.
local Blocs = require("../src/shared/Blocs")
local Config = require("../src/shared/Config") :: any
local Donnees = require("../src/shared/Donnees")
local Economie = require("../src/shared/Economie")
local Etagere = require("../src/shared/Etagere")
local Presse = require("../src/shared/Presse")
local Quotidien = require("../src/shared/Quotidien")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end
local function fixed(value: number)
	return function()
		return value
	end
end

-- Au départ : les trois blocs de base, qu'on ne peut pas couper
local data = Donnees.new(Config)
assert(table.concat(Blocs.pool(Config, data), " ") == "bubble jelly rich", "blocs du départ")
assert(not Blocs.toggle(Config, data, "jelly"), "toujours trois blocs")
for _, bad in { "twin", "royal", "jumbo", "inconnu", 1, {} } :: { any } do
	assert(not Blocs.toggle(Config, data, bad), "pas à lui")
end

-- Débloquer : des rebirths, puis de l'argent
data.money = 1e30
for _, bad in { "twin", "bubble", "royal", "golden", "inconnu", 3 } :: { any } do
	assert(Blocs.unlock(Config, data, bad) == nil and data.money == 1e30, "refusé")
end
data.rebirths = Config.Blocks.twin.unlock.rebirths
data.money = Config.Blocks.twin.unlock.cost - 1
assert(Blocs.unlock(Config, data, "twin") == nil and not Blocs.affordable(Config, data), "pas assez d'argent")
data.money += 1
assert(Blocs.affordable(Config, data) and Blocs.unlock(Config, data, "twin") and data.money == 0, "payé")
data.money = 1e30
assert(Blocs.unlock(Config, data, "twin") == nil, "une seule fois")
assert(data.gifts[1] == "twin", "servi au prochain tour")
for _ = 1, 50 do
	data.gifts = { "twin" }
	local seen = {}
	for _, block in Presse.offer(Config, data, 0, math.random) do
		assert(not seen[block.kind], "blocs différents")
		seen[block.kind] = true
	end
	assert(seen.twin and #data.gifts == 0, "le bloc offert est là")
end
assert(Blocs.toggle(Config, data, "bubble") and table.concat(Blocs.pool(Config, data), " ") == "jelly rich twin", "bulle coupée")
assert(not Blocs.toggle(Config, data, "twin"), "il en faut trois")
assert(Blocs.toggle(Config, data, "bubble") and #Blocs.pool(Config, data) == 4, "bulle rallumée")
Economie.rebirth(Config, data)
assert(Blocs.owns(Config, data, "twin"), "gardé après un rebirth")

-- Blocs d'un pass : seulement tant que le pass agit, et jamais moins de trois blocs quand il disparaît
data = Donnees.new(Config)
assert(#Blocs.pool(Config, data, { royal = true }) == 4 and Blocs.owns(Config, data, "royal", { royal = true }), "bloc du pass")
assert(Blocs.toggle(Config, data, "bubble", { royal = true }) and #Blocs.pool(Config, data) == 3, "pass disparu")
for _, kind in Config.BlockOrder do
	local info = Config.Blocks[kind]
	if info.pass then
		local pass = Config.Passes[info.pass]
		assert(pass.block == kind and pass.random, kind .. " : un bloc vendu est un tirage payant")
	elseif info.unlock then
		assert(info.unlock.cost < Economie.rebirthCost(Config, info.unlock.rebirths), kind .. " : moins cher que le rebirth suivant")
	end
end

-- Chances affichées : le total fait 100 % pour chaque bloc, et suit le vrai tirage
for kind, info in Config.Blocks do
	local total = 0
	for _, chance in Presse.baseChances(Config, 60, kind) do
		total += chance
	end
	assert(near(total, 1), kind .. " : total des chances")
	local sum = 0
	for _, chance in Presse.variantChances(Config, kind) do
		sum += chance
	end
	assert(sum <= 1 + 1e-9 and (not info.variant or near(sum, 1)), kind .. " : versions rares")
	for press = 2, Config.Press.maxPresses do
		local odds = Presse.odds(Config, press, 1, kind, true) :: number
		assert(odds > 0 and odds <= 1, kind .. " : chance d'une pression")
	end
end
assert(near(Presse.odds(Config, 2, 1, "iron") :: number, 1) and near(Presse.odds(Config, 3, 1, "iron") :: number, 0.6), "fer : une pression sûre")
assert(near(Presse.odds(Config, 2, 1, "meteor") :: number, 0.6), "météore : plus risqué")
local function made(kind: string, roll: number): any
	local toy = Presse.first(Config, 0, { kind = kind, family = 1 }, fixed(0.5))
	Presse.variant(Config, toy, fixed(roll))
	return toy
end
assert(made("jumbo", 0.99).s == "big" and near(made("jumbo", 0.99).v, 4), "Jumbo : énorme et une rareté de plus")
assert(made("golden", 0.99).s == "gold" and made("golden", 0).s == "rainbow", "Golden : doré, ou mieux")
assert(made("prism", 0.25).s == "big" and made("bubble", 0.25).s == nil, "Prisme : trois fois plus de versions rares")
assert(Presse.copies(Config, made("twin", 0.99)) == 2 and Presse.copies(Config, made("rich", 0.99)) == 1, "Jumeau : deux jouets")
assert(Presse.copies(Config, { f = 1, r = 1, v = 1, k = "twin", flat = true }) == 1, "une seule crêpe")
assert(Presse.copies(Config, { f = 1, r = Config.Secret.rarity, v = 1, k = "twin" }) == 1, "un seul jouet secret")
assert(near(Presse.specialChance(Config, "golden", 0), Config.Blocks.golden.special) and Presse.specialChance(Config, "party", 0) == 0, "pas de fête en semaine")

-- Récompense du jour : plusieurs blocs à la fois
data = Donnees.new(Config)
for day = 1, #Config.Daily do
	data.gifts = {}
	assert(Quotidien.claim(Config, data, (20000 + day) * 86400, 0) == day, "jour " .. day)
	assert(#data.gifts == (if Config.Daily[day].block then Config.Daily[day].count or 1 else 0), "blocs du jour " .. day)
end

-- Missions d'étagère : dans l'ordre, une place chacune, gardée après un rebirth
data = Donnees.new(Config)
local bonus = { passes = {}, friends = 0 }
local mission, done = Etagere.current(Config, data)
assert(mission == Config.ShelfMissions[1] and done == 0 and not Etagere.claim(Config, data), "pas commencée")
data.stats.presses = mission.goal
assert(Etagere.claim(Config, data) and Economie.slots(Config, data, bonus) == Config.ShelfStart + 1, "une place de plus")
for key in data.stats do
	data.stats[key] = 1e9
end
data.rebirths = 99
for family = 1, Config.Families do
	for rarity = 1, Config.MaxRarity do
		data.seen["f" .. family .. "r" .. rarity] = true
		data.seen["f" .. family .. "r" .. rarity .. "p"] = true
	end
end
local claimed = true
while claimed do
	claimed = Etagere.claim(Config, data)
end
assert(data.shelfMissions == #Config.ShelfMissions and Etagere.current(Config, data) == nil, "toutes possibles")
Economie.rebirth(Config, data)
assert(Economie.slots(Config, data, bonus) == Config.ShelfStart + #Config.ShelfMissions, "gardées après un rebirth")

-- Le bloc proposé est celui que le joueur regarde. Socles placés comme dans Carte.blockStand, place vers -z.
local shop = Config.BlockShop
local places = {}
for i = 1, shop.count do
	local a = math.rad(shop.first + (i - 1) // 2 * shop.step) * (if i % 2 == 1 then -1 else 1)
	places[i] = { x = math.sin(a) * shop.arc, z = -math.cos(a) * shop.arc }
end
for i, place in places do
	-- Devant lui côté place, puis devant lui en venant de l'extérieur de la boutique
	assert(Blocs.facing(places, place.x, place.z - 4, { x = 0, z = 1 }, shop.near, shop.turn) == i, "socle regardé " .. i)
	local ux, uz = place.x / shop.arc, place.z / shop.arc
	assert(Blocs.facing(places, place.x + ux * 4, place.z + uz * 4, { x = -ux, z = -uz }, shop.near, shop.turn) == i, "socle depuis le bord " .. i)
end
assert(Blocs.facing(places, 0, shop.pad, { x = 0, z = 1 }, shop.near, shop.turn) == nil, "rien sur la plaque")
assert(Blocs.facing(places, 0, -30, { x = 0, z = 1 }, shop.near, shop.turn) == nil, "rien de loin")

print("Blocs OK")
