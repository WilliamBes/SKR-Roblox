-- Un joueur moyen, sans achat ni ami : il choisit au mieux, presse encore tant que c'est rentable,
-- achète ce qui se rembourse le plus vite et fait son rebirth dès qu'il le peut.
local Collection = require("../src/shared/Collection")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Economie = require("../src/shared/Economie")
local Presse = require("../src/shared/Presse")

local REACTION = 1.6 -- secondes de décision par écran
local RUNS = 40

local function rebirths(seed: number, goal: number, passes: { [string]: boolean }): ({ number }, number, number)
	math.randomseed(seed)
	local rng = math.random
	local bonus = { passes = passes, friends = 0 }
	local data = Donnees.new(Config)
	local time, last, times, presses, firstUpgrade = 0, 0, {}, 0, 0
	local function wait(seconds: number)
		time += seconds
		data.money += Economie.income(Config, data, bonus) * seconds
	end
	while #times < goal and time < 40 * 3600 do
		local blocks = Presse.offer(Config, data, 0, rng)
		local block = blocks[Presse.best(Config, blocks)]
		local press = Presse.duration(Config, data.upgrades.speed, passes.fast)
		wait(REACTION + press)
		presses += 1
		local toy: any = Presse.first(Config, data.upgrades.power, block, rng)
		data.money += toy.v * Config.Press.pop * (Config.Blocks[block.kind].pop or 1) * Economie.multiplier(Config, data, bonus)
		Collection.discover(data, toy.f, toy.r)
		local n = 2
		while true do
			local odds = Presse.odds(Config, n, toy.r, block.kind, passes.luck)
			if not odds or n > 3 then
				break
			end
			wait(REACTION + press)
			if rng() < odds then
				Presse.up(Config, toy)
			else
				Presse.flatten(Config, toy)
				Collection.discover(data, toy.f, toy.r, true)
				break
			end
			n += 1
		end
		if not toy.flat then
			Collection.discover(data, toy.f, toy.r)
		end
		local _, old = Economie.place(Config, data, bonus, toy)
		if old then
			data.money += old.v * Config.Press.recycle * Economie.multiplier(Config, data, bonus)
		end
		wait(Config.Press.slide)
		local cost = Economie.rebirthCost(Config, data.rebirths)
		if data.money >= cost then
			table.insert(times, (time - last) / 60)
			last = time
			Economie.rebirth(Config, data)
			continue
		end
		-- Achats : le moins cher d'abord, sauf si le rebirth est tout proche
		while data.money < cost * 0.5 do
			local best, price = nil, math.huge
			for _, key in Config.UpgradeOrder do
				local c = Economie.cost(Config, data, key)
				if c and c < price then
					best, price = key, c
				end
			end
			if not best or not Economie.buy(Config, data, best) then
				break
			end
			if firstUpgrade == 0 then
				firstUpgrade = time
			end
		end
	end
	return times, Collection.count(Config, data), firstUpgrade
end

local function report(label: string, passes: { [string]: boolean })
	local goal = 7
	local all = {}
	local seen, first = 0, 0
	for seed = 1, RUNS do
		local times, count, up = rebirths(seed, goal, passes)
		seen += count / RUNS
		first += up / RUNS
		for i, t in times do
			all[i] = all[i] or {}
			table.insert(all[i], t)
		end
	end
	print(label .. string.format(" : première amélioration à %d s", first))
	local total = 0
	for i, list in all do
		table.sort(list)
		local median = list[math.ceil(#list / 2)]
		total += median
		print(string.format("  rebirth %d : %5.1f min (de %.1f à %.1f), total %.1f h", i, median, list[1], list[#list], total / 60))
	end
	print(string.format("  collection après %d rebirths : %d / %d", goal, seen, Collection.total(Config)))
end

report("Sans achat", {})
report("Tous les passes", { money = true, fast = true, shelf = true, luck = true, vip = true })
