-- Les chapitres du menu Progression (Config.Chapters) : où en est la ferme, et quoi faire ensuite. Module pur : config = Config,
-- data = sauvegarde. Tout se lit dans la ferme ; la sauvegarde ne garde que le nombre de chapitres finis (data.chapters).
local Garage = require("./Garage")
local Missions = require("./Missions")
local Progression = require("./Progression")

local Chapitres = {}

-- value, target : l'avancée à montrer ; need : le niveau qui manque, { bâtiment, niveau actuel, niveau demandé } ; price : le
-- prix du prochain achat ; later : autre chose est à débloquer avant
export type Goal = { done: boolean, value: number, target: number, need: { any }?, price: number?, later: boolean? }

local function need(config: any, data: any, building: string, level: number?): { any }?
	if not level or Progression.hasLevel(config, data, building, level) then
		return nil
	end
	return { building, Progression.buildingLevel(config, data, building), level }
end

-- Un achat qui se fait en une fois
local function once(done: boolean): Goal
	return { done = done, value = if done then 1 else 0, target = 1 }
end

function Chapitres.goal(config: any, data: any, goal: any): Goal
	if goal.counter then
		local value = Missions.counter(data, goal.counter)
		return { done = value >= goal.target, value = math.min(math.floor(value), goal.target), target = goal.target }
	elseif goal.owned then
		local state = once(data.owned[goal.owned] == true)
		if not state.done then
			local button = Progression.button(config, goal.owned)
			local block, building, level = Progression.buttonState(config, data, button)
			state.later = block == "hidden"
			state.need = if building then need(config, data, building, level) else nil
			state.price = button.price
		end
		return state
	elseif goal.vehicle then
		local state = once(Garage.owns(config, data, goal.vehicle))
		if not state.done then
			local vehicle = config.Vehicles[goal.vehicle]
			state.need = need(config, data, "player", vehicle.level)
			state.price = vehicle.price
		end
		return state
	end
	local branch = Progression.branch(config, goal.building, goal.branch)
	local rank = math.min(Progression.rank(data, goal.building, goal.branch), goal.rank)
	-- Un seul rang à acheter : pas de compteur. Plusieurs : l'effet parle mieux que le rang, « 2 / 3 » parcelles
	local state: Goal = if goal.rank == 1
		then once(rank >= 1)
		else { done = rank >= goal.rank, value = branch.values[rank + 1], target = branch.values[goal.rank + 1] }
	if not state.done then
		local block = Progression.upgradeBlock(config, data, goal.building, goal.branch)
		state.later = block == "building" or block == "employee" or block == "needs"
		state.need = need(config, data, goal.building, branch.levels[rank + 1])
		state.price = branch.costs[rank + 1]
	end
	return state
end

-- Le chapitre en cours et son numéro ; nil quand tous sont finis
function Chapitres.current(config: any, data: any): (any, number)
	local number = data.chapters + 1
	return config.Chapters[number], number
end

-- Missions faites d'un chapitre, et combien il en compte
function Chapitres.count(config: any, data: any, chapter: any): (number, number)
	local done = 0
	for _, goal in chapter.goals do
		if Chapitres.goal(config, data, goal).done then
			done += 1
		end
	end
	return done, #chapter.goals
end

-- Le chapitre en cours est-il fini, son cadeau prêt ?
function Chapitres.complete(config: any, data: any): boolean
	local chapter = Chapitres.current(config, data)
	if not chapter then
		return false
	end
	local done, total = Chapitres.count(config, data, chapter)
	return done == total
end

-- La mission à suivre : la première à faire du chapitre en cours, et où elle en est ; une qui attend autre chose passe après les
-- autres. nil quand il n'en reste pas.
function Chapitres.followed(config: any, data: any): (any, Goal?)
	local chapter = Chapitres.current(config, data)
	local waiting: any, waits: Goal? = nil, nil
	for _, goal in if chapter then chapter.goals else {} do
		local state = Chapitres.goal(config, data, goal)
		if not state.done and not state.later then
			return goal, state
		elseif not state.done and not waiting then
			waiting, waits = goal, state
		end
	end
	return waiting, waits
end

-- Encaisse le chapitre number, s'il est celui en cours et qu'il est fini. Renvoie sa récompense, nil sinon.
function Chapitres.claim(config: any, data: any, number: any): any
	local chapter, current = Chapitres.current(config, data)
	if number ~= current or not Chapitres.complete(config, data) then
		return nil
	end
	data.chapters = current
	return chapter.reward
end

-- Clé du texte d'une mission, et ce qu'il contient
function Chapitres.text(goal: any): (string, { any }?)
	if goal.counter then
		return "mission_" .. goal.counter, { goal.target }
	end
	return "goal_" .. (goal.text or goal.owned or goal.vehicle), nil
end

-- Dessin d'une mission
function Chapitres.icon(config: any, goal: any): string
	if goal.icon then
		return goal.icon
	elseif goal.counter then
		return config.MissionIcons[goal.counter]
	elseif goal.vehicle then
		return config.Vehicles[goal.vehicle].icon
	end
	return Progression.branch(config, goal.building, goal.branch).icon
end

return Chapitres
