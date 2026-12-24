-- Les villageois : leurs trajets se suivent sans saut, passent sur des sols où l'on marche, évitent bancs et lampadaires, et
-- tiennent dans une boucle.
local Config = require("../src/shared/Config")
local Plan = require("../src/shared/Plan")
local Promenade = require("../src/shared/Promenade")

local SET, MAP = Config.Villagers, Config.Map
local cycle = 0
for _, step in Config.DayNight.steps do
	cycle += step.seconds
end
assert(SET.loop * 5 == cycle, "cinq boucles font un jour et une nuit : les promeneurs du soir ne sautent pas d'une boucle à l'autre")

local WALKABLE = { trottoir = true, place = true, allee = true, dalle = true, sentier = true, pas = true, placette = true }
local plaza = MAP.plaza / 2
local function around(angle: number, reach: number): (number, number)
	return math.sin(math.rad(angle)) * reach, -math.cos(math.rad(angle)) * reach
end
local posts = {}
for _, angle in MAP.lamps do
	table.insert(posts, { around(angle, plaza - 2.6) })
end
for _, angle in MAP.planters do
	table.insert(posts, { around(angle, plaza - 4.5) })
end

local seats = {}
for _, who in SET.people do
	local day = Promenade.new(Config, who, cycle)
	local label = who.name
	local moments = day.moments
	local house = Plan.maison(Config, who.home)
	assert(day.loop * day.times <= cycle, `{label} : trop de boucles pour une journée`)
	assert(moments[1].from == 0 and moments[#moments].to < day.loop - 5, `{label} : sa boucle est trop longue`)
	local x, z = moments[1].x0, moments[1].z0
	for i, m in moments do
		assert(m.to > m.from, `{label} : moment {i} sans durée`)
		if m.seat then
			-- Il s'assoit : il est venu devant son banc, et en repart
			assert(m.to - m.from >= 20, `{label} : à peine assis`)
			assert(not m.moving and (m.x0 - x) ^ 2 + (m.z0 - z) ^ 2 < (SET.bench.front + 0.1) ^ 2, `{label} : loin de son banc`)
			local place = `{m.seat}/{m.side}`
			for _, other in seats[place] or {} do
				assert(m.to <= other[1] or m.from >= other[2], `{label} : place déjà prise`)
			end
			seats[place] = seats[place] or {}
			table.insert(seats[place], { m.from, m.to })
			continue
		end
		assert(math.abs(m.x0 - x) < 0.01 and math.abs(m.z0 - z) < 0.01, `{label} : saute au moment {i}`)
		x, z = m.x1, m.z1
		if not m.moving then
			assert(m.to - m.from >= 2, `{label} : {m.act} trop court`)
		end
		local steps = math.max(1, math.ceil(math.sqrt((m.x1 - m.x0) ^ 2 + (m.z1 - m.z0) ^ 2)))
		for k = 0, steps do
			local px, pz = m.x0 + (m.x1 - m.x0) * k / steps, m.z0 + (m.z1 - m.z0) * k / steps
			local _, genre = Plan.solVillage(Config, px, pz)
			local reach = math.sqrt(px * px + pz * pz)
			-- Une rue se traverse au passage piéton ; chez soi, on est derrière sa porte
			local crossing = genre == "route" and math.min(math.abs(px), math.abs(pz)) <= MAP.streetWidth / 2 and math.abs(math.max(math.abs(px), math.abs(pz)) - 125) <= 2
			local home = (px - house.x) ^ 2 + (pz - house.z) ^ 2 < 7.5 ^ 2
			assert(WALKABLE[genre] or crossing or home, `{label} marche sur {genre} en {px}, {pz}`)
			assert(reach > MAP.circle[2] + 1, `{label} marche sur le rond-point en {px}, {pz}`)
			for _, post in posts do
				assert((px - post[1]) ^ 2 + (pz - post[2]) ^ 2 > 2.4 ^ 2, `{label} bute sur un lampadaire ou un bac en {px}, {pz}`)
			end
		end
	end
	-- Il finit chez lui, là d'où il est parti
	assert(math.abs(x - moments[1].x0) < 0.01 and math.abs(z - moments[1].z0) < 0.01, `{label} ne rentre pas chez lui`)

	-- À toute heure, on sait où il est, sans saut d'une seconde à l'autre
	local fastest = SET.run * 1.2
	local px, pz
	for second = 0, cycle do
		local moment, ax, az = Promenade.at(day, second)
		if moment and not moment.seat and px then
			assert((ax - px) ^ 2 + (az - pz) ^ 2 <= (fastest + SET.bench.front) ^ 2, `{label} saute à la seconde {second}`)
		end
		px, pz = if moment then ax else nil, if moment then az else nil
	end
	assert(Promenade.at(day, day.start - 1) == nil, `{label} est chez lui avant sa journée`)
end

print("Promenade OK")
