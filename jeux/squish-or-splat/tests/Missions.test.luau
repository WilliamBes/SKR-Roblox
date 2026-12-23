-- Tests des missions, des versions rares, de la jauge, des cadeaux de temps joué et du jouet à trouver.
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Missions = require("../src/shared/Missions")
local Presse = require("../src/shared/Presse")
local Quotidien = require("../src/shared/Quotidien")

local data = Donnees.new(Config)
Missions.fill(Config, data, math.random)
assert(#data.missions.list == Config.Missions.count, "trois missions")
assert(data.missions.list[1].key == "press", "les premières sont toujours les mêmes")

local press = data.missions.list[1]
assert(not Missions.progress(Config, data, "press", press.goal - 1), "presque finie")
assert(Missions.claim(Config, data, 1, math.random) == nil, "pas payée avant la fin")
assert(Missions.progress(Config, data, "press", 1), "finie")
assert(not Missions.progress(Config, data, "press", 1), "finie une seule fois")
local tickets = data.capsules.tickets
assert(Missions.claim(Config, data, 1, math.random) == Config.Missions.tickets, "payée")
assert(data.capsules.tickets == tickets + Config.Missions.tickets, "ticket reçu")
assert(data.missions.list[1].key ~= "press" and data.missions.list[1].n == 0, "remplacée par une autre")
for _, bad in { 0, 9, "1", 1.5 } :: { any } do
	assert(Missions.claim(Config, data, bad, math.random) == nil, "demande invalide refusée")
end

data.missions.list = { { key = "rare", goal = 2, n = 0 }, { key = "streak", goal = 3, n = 0 } }
Missions.progress(Config, data, "keep", 1, 2)
assert(data.missions.list[1].n == 0, "pas assez rare")
Missions.progress(Config, data, "keep", 1, 5)
assert(data.missions.list[1].n == 1, "assez rare")
Missions.progress(Config, data, "streak", 2)
Missions.progress(Config, data, "streak", 1)
assert(data.missions.list[2].n == 2, "la meilleure série compte")
table.insert(data.missions.list, { key = "disparue", goal = 1, n = 0 })
Missions.fill(Config, data, math.random)
for _ = 1, 300 do
	local seen = {}
	for i, mission in data.missions.list do
		local info = Missions.info(Config, mission.key)
		assert(info and not seen[mission.key], "missions connues et différentes")
		assert(mission.goal >= 1 and mission.goal <= info.max, "objectif borné")
		seen[mission.key] = true
		mission.n = mission.goal
		assert(i <= Config.Missions.count, "jamais plus de trois")
	end
	Missions.claim(Config, data, math.random(1, 3), math.random)
end

-- Versions rares
local function fixed(value: number)
	return function()
		return value
	end
end
local toy: any = { f = 1, r = 1, v = 1 }
assert(not Presse.variant(Config, toy, fixed(0.999)) and toy.s == nil, "jouet ordinaire")
assert(Presse.variant(Config, toy, fixed(0)) and toy.s == "rainbow" and toy.v == Config.Variants.rainbow.value, "arc-en-ciel")
assert(not Presse.variant(Config, toy, fixed(0)), "une seule version rare par jouet")

-- Jauge
for _ = 1, Config.Press.gauge do
	assert(not Presse.safe(Config, data), "pas encore pleine")
	Presse.fill(Config, data)
end
Presse.fill(Config, data)
assert(Presse.safe(Config, data) and data.gauge == Config.Press.gauge, "pleine, sans déborder")

-- Cadeaux et jouet du jour à trouver
local DAY = 86400
assert(Quotidien.refresh(Config, data, 20000 * DAY, 2) and not Quotidien.refresh(Config, data, 20000 * DAY + 5, 2), "un seul changement par jour")
assert(data.today.f >= 1 and data.today.f <= 2, "jouet d'une famille ouverte")
assert(Quotidien.takeGift(Config, data) == nil, "trop tôt")
data.today.seconds = 99999
for i = 1, #Config.Gifts do
	assert(Quotidien.takeGift(Config, data) == Config.Gifts[i], "cadeau " .. i)
end
assert(Quotidien.takeGift(Config, data) == nil, "tous pris")
assert(not Quotidien.hunt(Config, data, data.today.f, 1), "mauvais jouet")
assert(Quotidien.hunt(Config, data, data.today.f, data.today.r), "trouvé")
assert(not Quotidien.hunt(Config, data, data.today.f, data.today.r), "payé une seule fois")
assert(Quotidien.refresh(Config, data, 20001 * DAY, 2) and data.today.gifts == 0 and not data.today.found, "nouveau jour")

print("Missions OK")
