-- Les missions permanentes et les quêtes du jour. Module pur : config = Config, data = sauvegarde, day = numéro du
-- jour (UTC). Tout vient de compteurs qui ne font que monter : une quête du jour compte depuis leur valeur du matin.
local Missions = {}

-- Valeur d'un compteur : ce qu'un bâtiment a produit ("field", "tank", "coop"…), ou une mesure de la partie
function Missions.counter(data: any, kind: string): number
	if kind == "earned" or kind == "sales" then
		return data[kind]
	elseif kind == "play" then
		return data.play / 60
	elseif kind == "upgrades" then
		-- Un véhicule acheté compte aussi
		local total = 0
		for _ in data.vehicles do
			total += 1
		end
		for _, ranks in data.upgrades do
			for _, rank in ranks do
				total += rank
			end
		end
		return total
	end
	return data.made[kind] or 0
end

----------------------------------------------------------------------------------------------------
-- Missions permanentes : chaque sorte a ses paliers, le suivant remplace celui qu'on vient de finir

-- Le palier en cours : { target, value, reward, done }, ou nil quand tous sont finis
function Missions.current(config: any, data: any, kind: string): any
	local step = (data.missions[kind] or 0) + 1
	local target = config.Missions.tracks[kind][step]
	if not target then
		return nil
	end
	local value = Missions.counter(data, kind)
	return { target = target, value = math.min(value, target), reward = config.Missions.rewards[step], done = value >= target }
end

-- Le dernier palier d'une sorte, une fois encaissé
function Missions.last(config: any, kind: string): any
	local track = config.Missions.tracks[kind]
	return { target = track[#track], value = track[#track], reward = config.Missions.rewards[#track], done = true, paid = true }
end

-- Encaisse le palier fini. Renvoie sa récompense, nil s'il ne l'est pas.
function Missions.claim(config: any, data: any, kind: any): any
	if type(kind) ~= "string" or not config.Missions.tracks[kind] then
		return nil
	end
	local mission = Missions.current(config, data, kind)
	if not mission or not mission.done then
		return nil
	end
	data.missions[kind] = (data.missions[kind] or 0) + 1
	return mission.reward
end

----------------------------------------------------------------------------------------------------
-- Le jour : quêtes et cadeaux

-- Commence un nouveau jour s'il le faut : tire ses quêtes parmi celles que la ferme peut faire et note les compteurs
function Missions.refresh(config: any, data: any, day: number)
	if data.today.day == day then
		return
	end
	local pool = {}
	for _, quest in config.Quests.pool do
		if not quest.needs or data.owned[quest.needs] then
			table.insert(pool, quest.kind)
		end
	end
	local quests, base = {}, { play = Missions.counter(data, "play") }
	local seed = day
	while #quests < config.Quests.count and #pool > 0 do
		seed = (seed * 1103515245 + 12345) % 2147483648
		local kind = table.remove(pool, seed // 65536 % #pool + 1) :: string
		table.insert(quests, kind)
		base[kind] = Missions.counter(data, kind)
	end
	data.today = { day = day, quests = quests, base = base, paid = {}, gifts = 0 }
end

-- Minutes jouées aujourd'hui
function Missions.minutes(data: any): number
	return Missions.counter(data, "play") - (data.today.base.play or 0)
end

function Missions.quest(config: any, data: any, kind: string): any
	for _, quest in config.Quests.pool do
		if quest.kind == kind then
			local value = math.max(0, Missions.counter(data, kind) - (data.today.base[kind] or 0))
			return {
				target = quest.target,
				value = math.min(value, quest.target),
				reward = config.Quests.reward,
				done = value >= quest.target,
				paid = data.today.paid[kind] == true,
			}
		end
	end
	return nil
end

-- Encaisse une quête du jour. Renvoie sa récompense, puis celle de la journée complète si c'était la dernière.
function Missions.claimQuest(config: any, data: any, kind: any): (any, any)
	if type(kind) ~= "string" or not table.find(data.today.quests, kind) then
		return nil, nil
	end
	local quest = Missions.quest(config, data, kind)
	if not quest or not quest.done or quest.paid then
		return nil, nil
	end
	data.today.paid[kind] = true
	for _, other in data.today.quests do
		if not data.today.paid[other] then
			return quest.reward, nil
		end
	end
	return quest.reward, config.Quests.allDone
end

-- Un palier des missions permanentes attend-il d'être encaissé ?
function Missions.permanentWaiting(config: any, data: any): boolean
	for _, kind in config.Missions.order do
		local mission = Missions.current(config, data, kind)
		if mission and mission.done then
			return true
		end
	end
	return false
end

-- Une quête du jour attend-elle d'être encaissée ?
function Missions.questWaiting(config: any, data: any): boolean
	for _, kind in data.today.quests do
		local quest = Missions.quest(config, data, kind)
		if quest and quest.done and not quest.paid then
			return true
		end
	end
	return false
end

return Missions
