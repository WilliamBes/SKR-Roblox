-- Ce que la ferme fait pendant l'absence du joueur. Ses employés continuent sur les réserves : graines, eau du
-- réservoir puis du seau, blé du poulailler, place libre. Le forage et le livreur s'arrêtent. Module pur : le temps
-- avance par tranches de config.Offline.step secondes, jusqu'à ce que plus rien ne bouge ou au plafond de durée.
local Atelier = require("./Atelier")
local Convoyeurs = require("./Convoyeurs")
local Progression = require("./Progression")
local Semences = require("./Semences")
local Transport = require("./Transport")
local Travail = require("./Travail")

local HorsLigne = {}

-- Les bâtiments qui transforment, dans l'ordre de la chaîne
local WORKSHOPS = { "coop", "mill", "bakery", "dairy", "pastry" }
-- Nom des voyages des porteurs pendant l'absence (leur charge passe par data.hauling, comme en jeu)
local PORTER = "away"
-- Ce qui arrête un atelier, dit comme pour le fermier
local STOPS = { input = "noWheat", water = "noWater", full = "full" }

local function count(made: any, item: string, n: number)
	if n > 0 then
		made[item] = (made[item] or 0) + n
	end
end

-- La parcelle où le fermier peut planter à son tour, en partant de turn : il passe celles dont la culture n'a plus de
-- graines, ou plus de place à la sortie. Renvoie la parcelle, ou nil et ce qui les bloque toutes.
local function place(config: any, data: any, turn: number, plots: number): (number?, string?)
	local why = "noSeed"
	for i = 0, plots - 1 do
		local p = (turn + i - 1) % plots + 1
		local crop = Semences.crop(config, data, p)
		if Progression.outputFree(config, data, "field", crop) < 1 then
			why = "full"
		elseif Travail.seedRarity(data, crop) then
			return p, nil
		end
	end
	return nil, why
end

-- Le fermier plante puis récolte au plus cells cases, une parcelle après l'autre. Chaque plant boit une unité d'eau : celle
-- du réservoir, puis celle du seau. made : ce qui est récolté s'y ajoute. Renvoie le nombre de récoltes, et ce qui l'arrête :
-- "full", "noWater", "noSeed" ou nil.
local function farm(config: any, data: any, cells: number, made: any, random: () -> number): (number, string?)
	local plots = Progression.value(config, data, "field", "plots")
	local done, turn = 0, 1
	for _ = 1, cells do
		local p, why = place(config, data, turn, plots)
		if not p then
			return done, why
		elseif data.tankWater < 1 and data.can < 1 then
			return done, "noWater"
		end
		turn = p + 1
		local crop = Semences.crop(config, data, p)
		local seed = Travail.seedRarity(data, crop) :: number
		Semences.stock(data, crop)[seed] -= 1
		if data.tankWater >= 1 then
			data.tankWater -= 1
		else
			data.can -= 1
		end
		Progression.addXp(config, data, "tank", 1)
		local _, n = Travail.reap(config, data, crop, seed, random) -- une case en donne parfois deux
		count(made, crop, n)
		done += n
	end
	return done, nil
end

-- Fait tourner la ferme pendant seconds secondes d'absence. Renvoie { produced = { [article] = nombre }, seconds =
-- temps de travail, stop = ce qui bloque encore à la fin ("noSeed", "noWater", "full", "noWheat" ou nil), capped =
-- l'absence dépasse le plafond }
function HorsLigne.run(config: any, data: any, seconds: number, random: () -> number): any
	local result = { produced = {}, seconds = 0, stop = nil :: string?, capped = seconds > config.Offline.maxSeconds }
	if seconds < config.Offline.minSeconds then
		return result
	end
	-- Les boosts attendent le retour du joueur : ils ne servent pas et ne s'écoulent pas pendant l'absence
	local boosts = data.boosts
	data.boosts = {}
	local limit = math.min(seconds, config.Offline.maxSeconds)
	local step = config.Offline.step
	local made = result.produced
	local sent = {} -- ce que les porteurs ont déjà emmené vers chaque destination (voir Transport.choose)
	local ahead = {} -- ahead[employé] : secondes de travail qu'il n'a pas encore employées
	local plants = 0 -- cases que le fermier a le temps de planter, fractions comprises
	local farmerStop, workshopStop = nil, nil

	-- L'employé a-t-il assez d'avance pour une course de trip secondes ? Il la prend sur son avance.
	local function ready(who: string, trip: number): boolean
		if (ahead[who] or 0) < trip then
			return false
		end
		ahead[who] -= trip
		return true
	end

	while result.seconds + step <= limit do
		local moved = false

		if data.owned.farmer then
			local tiles, cycle = Progression.farmCycle(config, data, Semences.slowness(config, data))
			plants += tiles / cycle * step
			local wanted = math.floor(plants)
			local harvested, why = farm(config, data, wanted, made, random)
			plants -= wanted
			if why then
				plants = 0 -- à l'arrêt, rien ne s'accumule
			end
			farmerStop = why
			moved = moved or harvested > 0
		end

		-- Les porteurs : un voyage chacun toutes les tripSeconds, à leur allure, autant de caisses que la charrette
		if data.owned.porter and data.owned.barn then
			local worker = config.Workers.porter
			local trip = worker.tripSeconds / Progression.staffSpeed(config, data, "barn", "speed") + 2 * worker.gesture
			ahead.porter = (ahead.porter or 0) + step * Progression.value(config, data, "barn", "porters")
			while ready("porter", trip) do
				local job = Transport.choose(config, data, sent)
				if not job or #Transport.load(config, data, PORTER, job, Progression.value(config, data, "barn", "cart"), sent) == 0 then
					ahead.porter = 0
					break
				end
				moved = Transport.unload(config, data, PORTER) > 0 or moved
			end
		end

		for _, belt in config.BeltOrder do
			moved = Convoyeurs.move(config, data, belt, step) > 0 or moved
		end

		for _, building in WORKSHOPS do
			local employee = config.Keepers[building]
			if data.owned[building] and data.owned[employee] then
				local worker = config.Workers[employee]
				local trip = worker.tripSeconds / Progression.staffSpeed(config, data, building, "worker") + 2 * worker.gesture
				ahead[employee] = (ahead[employee] or 0) + step
				while ready(employee, trip) do
					local errand = Atelier.errand(config, data, building)
					if not errand or Atelier.deliver(config, data, building, errand) <= 0 then
						ahead[employee] = 0
						break
					end
					moved = true
				end
			end
			-- Le bâtiment travaille sa réserve, employé ou pas
			if data.owned[building] then
				local output = config.Recipes[building].output
				local n, why = Atelier.step(config, data, building, step, random)
				count(made, output, n)
				moved = moved or n > 0
				if building == "coop" then
					workshopStop = why and STOPS[why]
				end
			end
		end

		if not moved then
			break
		end
		result.seconds += step
	end
	data.boosts = boosts
	-- Ce qui bloque encore à la fin : le fermier d'abord, sinon les poules
	result.stop = farmerStop or workshopStop
	return result
end

return HorsLigne
