-- Les missions courtes : toujours Config.Missions.count à la fois, toutes différentes. Module pur.
-- data.missions = { done = finies, list = { { key, goal, n } } }
local Missions = {}

export type Mission = { key: string, goal: number, n: number }

function Missions.info(config: any, key: string): any
	for _, info in config.Missions.pool do
		if info.key == key then
			return info
		end
	end
	return nil
end

local function new(config: any, data: any, info: any): Mission
	local goal = math.floor(info.goal * (1 + config.Missions.growth * data.missions.done))
	return { key = info.key, goal = math.min(info.max, goal), n = 0 }
end

-- Une mission qui n'est pas déjà dans la liste ; exclude : celle qu'on vient de finir
local function pick(config: any, data: any, rng: () -> number, exclude: string?): any
	local free = {}
	for _, info in config.Missions.pool do
		local used = info.key == exclude
		for _, mission in data.missions.list do
			used = used or mission.key == info.key
		end
		if not used then
			table.insert(free, info)
		end
	end
	return free[1 + math.floor(rng() * #free)]
end

-- À l'arrivée : retire ce qui n'existe plus et complète la liste
function Missions.fill(config: any, data: any, rng: () -> number)
	local list = data.missions.list
	for i = #list, 1, -1 do
		if not Missions.info(config, list[i].key) then
			table.remove(list, i)
		end
	end
	local first = data.missions.done == 0 and #list == 0
	while #list < config.Missions.count do
		table.insert(list, new(config, data, if first then config.Missions.pool[#list + 1] else pick(config, data, rng)))
	end
end

-- Le joueur vient de faire `kind`. rarity : pour un jouet gardé ("keep"). "streak" donne la longueur de la série.
-- Renvoie true si une mission vient de se terminer.
function Missions.progress(config: any, data: any, kind: string, amount: number, rarity: number?): boolean
	local finished = false
	for _, mission in data.missions.list do
		if mission.n >= mission.goal then
			continue
		end
		local info = Missions.info(config, mission.key)
		local match = if info.rarity then kind == "keep" and (rarity or 0) >= info.rarity else kind == mission.key
		if match then
			mission.n = math.min(mission.goal, if kind == "streak" then math.max(mission.n, amount) else mission.n + amount)
			finished = finished or mission.n >= mission.goal
		end
	end
	return finished
end

-- Paie une mission finie et la remplace. Renvoie les tickets gagnés, nil si elle n'est pas finie.
function Missions.claim(config: any, data: any, index: any, rng: () -> number): number?
	local mission = if type(index) == "number" then data.missions.list[index] else nil
	if not mission or mission.n < mission.goal then
		return nil
	end
	data.missions.done += 1
	data.capsules.tickets += config.Missions.tickets
	data.missions.list[index] = new(config, data, pick(config, data, rng))
	return config.Missions.tickets
end

return Missions
