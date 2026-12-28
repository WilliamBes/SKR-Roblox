-- Les missions d'étagère : une à la fois, dans l'ordre de Config.ShelfMissions. Chacune donne une place de plus pour
-- toujours, que le rebirth ne reprend pas. Module pur. data.shelfMissions = nombre de missions déjà payées.
local Collection = require("./Collection")

local Etagere = {}

-- Ce que le joueur a déjà fait depuis ses débuts
local function done(config: any, data: any, key: string): number
	if key == "seen" then
		return Collection.count(config, data)
	elseif key == "rebirths" then
		return data.rebirths
	end
	return data.stats[key]
end

-- Mission en cours et ce qui est fait ; nil : toutes finies
function Etagere.current(config: any, data: any): (any, number)
	local mission = config.ShelfMissions[data.shelfMissions + 1]
	if not mission then
		return nil, 0
	end
	return mission, math.min(mission.goal, done(config, data, mission.key))
end

-- Donne la place gagnée. Renvoie false si la mission n'est pas finie.
function Etagere.claim(config: any, data: any): boolean
	local mission, count = Etagere.current(config, data)
	if not mission or count < mission.goal then
		return false
	end
	data.shelfMissions += 1
	return true
end

return Etagere
