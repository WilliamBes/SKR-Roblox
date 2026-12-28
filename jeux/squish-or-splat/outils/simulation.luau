-- Un joueur moyen, sans achat ni ami, avec les familiers gagnés en jouant, les missions, les cadeaux et le jouet du jour : il choisit au mieux, presse encore tant que c'est rentable,
-- achète ce qui se rembourse le plus vite et fait son rebirth dès qu'il le peut.
local Blocs = require("../src/shared/Blocs")
local Collection = require("../src/shared/Collection")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Economie = require("../src/shared/Economie")
local Etagere = require("../src/shared/Etagere")
local Missions = require("../src/shared/Missions")
local Presse = require("../src/shared/Presse")
local Quotidien = require("../src/shared/Quotidien")
local Semaine = require("../src/shared/Semaine")
local Tirages = require("../src/shared/Tirages")

local REACTION = 1.6 -- secondes de décision par écran
local RUNS = 40

local function rebirths(seed: number, goal: number, passes: { [string]: boolean }): ({ number }, number, number, number, number, number, number, { any })
	math.randomseed(seed)
	local rng = math.random
	local bonus = { passes = passes, friends = 0 }
	local data = Donnees.new(Config)
	local time, last, times, presses, firstUpgrade, streak = 0, 0, {}, 0, 0, 0
	local secrets, fusions = 0, 0
	local reached = {} -- niveaux atteints au moment de chaque rebirth
	Missions.fill(Config, data, rng)
	Quotidien.refresh(Config, data, 0, 1)
	Semaine.refresh(Config, data, Config.Weekly.start)
	local function wait(seconds: number)
		time += seconds
		data.today.seconds += seconds
		data.money += Economie.income(Config, data, bonus) * seconds
	end
	-- Ouvre tous les tickets gagnés en jouant (4 s chacun, le temps de l'animation)
	local function capsules()
		while true do
			local luck = Tirages.spend(Config, data, true)
			if not luck then
				break
			end
			wait(4)
			Tirages.add(Config, data, (Tirages.roll(Config, luck, rng)), Tirages.slots(Config, passes))
		end
	end
	while #times < goal and time < 40 * 3600 do
		local blocks = Presse.offer(Config, data, 0, rng, passes)
		local block = blocks[Presse.best(Config, blocks)]
		local press = Presse.duration(Config, data.upgrades.speed, passes.fast)
		wait(REACTION + press)
		presses += 1
		data.stats.presses += 1
		data.stats.giants = time // (Config.Giant.every + Config.Giant.duration)
		Tirages.progress(Config, data)
		Missions.progress(Config, data, "press", 1)
		local toy: any = Presse.first(Config, data.upgrades.power, block, rng)
		if toy.r ~= Config.Secret.rarity then
			toy = Semaine.draw(Config, data, data.upgrades.power, block.kind, rng) or toy
		end
		data.money += toy.v * Config.Press.pop * (Config.Blocks[block.kind].pop or 1) * Economie.multiplier(Config, data, bonus)
		if Presse.variant(Config, toy, rng) then
			Missions.progress(Config, data, "variant", 1)
		end
		Collection.discover(data, toy.f, toy.r)
		local n = 2
		while true do
			local odds = Presse.odds(Config, n, toy.r, block.kind, passes.luck)
			local given = odds == 1 -- garantie par le bloc : ni la jauge ni la série ne bougent
			if odds and Presse.safe(Config, data) then
				odds = 1
			end
			if not odds or (n > 3 and odds < 1) then
				break
			end
			wait(REACTION + press)
			Tirages.progress(Config, data)
			Missions.progress(Config, data, "press", 1)
			data.stats.presses += 1
			if odds == 1 and not given then
				data.gauge = 0
			end
			if rng() < odds then
				Presse.up(Config, toy)
				if Presse.variant(Config, toy, rng) then
					Missions.progress(Config, data, "variant", 1)
				end
				streak += if given then 0 else 1
				Missions.progress(Config, data, "streak", streak)
				data.money += toy.v * Presse.streakSeconds(Config, math.max(1, streak)) * Economie.multiplier(Config, data, bonus)
			else
				Presse.fill(Config, data)
				streak = 0
				data.stats.splats += 1
				Missions.progress(Config, data, "splat", 1)
				Presse.flatten(Config, toy)
				Collection.discover(data, toy.f, toy.r, true)
				break
			end
			n += 1
		end
		if not toy.flat then
			Collection.discover(data, toy.f, toy.r)
			Missions.progress(Config, data, "keep", 1, toy.r)
			Quotidien.hunt(Config, data, toy.f, toy.r)
		end
		for i in data.missions.list do
			Missions.claim(Config, data, i, rng)
		end
		Quotidien.takeGift(Config, data)
		for family = 1, Config.Families do
			Collection.claim(Config, data, family)
		end
		if toy.r == Config.Secret.rarity then
			secrets += 1
		end
		for _ = 1, Presse.copies(Config, toy) do
			local _, old, fused = Economie.place(Config, data, bonus, table.clone(toy))
			if fused then
				fusions += 1
				data.stats.fusions += 1
			end
			if old then
				data.money += old.v * Config.Press.recycle * Economie.multiplier(Config, data, bonus)
			end
		end
		Etagere.claim(Config, data)
		wait(Config.Press.slide)
		local cost = Economie.rebirthCost(Config, data.rebirths)
		if data.money >= cost then
			table.insert(times, (time - last) / 60)
			table.insert(reached, { power = data.upgrades.power, speed = data.upgrades.speed, shelf = data.upgrades.shelf, full = #data.shelf })
			last = time
			Economie.rebirth(Config, data)
			data.capsules.tickets += Config.Capsules.rebirth
			continue
		end
		if data.capsules.tickets >= 3 then
			capsules()
		end
		for _, kind in Config.BlockOrder do
			Blocs.unlock(Config, data, kind)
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
			Missions.progress(Config, data, "upgrade", 1)
			if firstUpgrade == 0 then
				firstUpgrade = time
			end
		end
	end
	return times, Collection.count(Config, data), firstUpgrade, Tirages.bonus(Config, data), data.capsules.done, secrets, fusions, reached
end

local function report(label: string, passes: { [string]: boolean })
	local goal = 7
	local all = {}
	local seen, first, pets, opened, secrets, fusions = 0, 0, 0, 0, 0, 0
	local levels = {}
	for seed = 1, RUNS do
		local times, count, up, bonus, done, secret, fused, reached = rebirths(seed, goal, passes)
		seen += count / RUNS
		first += up / RUNS
		pets += bonus / RUNS
		opened += done / RUNS
		secrets += secret / RUNS
		fusions += fused / RUNS
		for i, level in reached do
			levels[i] = levels[i] or { power = 0, speed = 0, shelf = 0, full = 0 }
			for key, value in level do
				levels[i][key] += value / RUNS
			end
		end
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
		local level = levels[i]
		print(string.format("  rebirth %d : %5.1f min (de %.1f à %.1f), total %.1f h ; puissance %.0f, vitesse %.0f, étagère %.0f (%.0f jouets)", i, median, list[1], list[#list], total / 60, level.power, level.speed, level.shelf, level.full))
	end
	print(string.format("  collection après %d rebirths : %d / %d", goal, seen, Collection.total(Config)))
	print(string.format("  capsules ouvertes : %d, familiers et aura : +%d %%", opened, pets * 100))
	print(string.format("  fusions : %d, jouets secrets : %.1f", fusions, secrets))
end

report("Sans achat", {})
report("Tous les passes", { money = true, fast = true, shelf = true, luck = true, vip = true, pets = true, royal = true, galaxy = true })
