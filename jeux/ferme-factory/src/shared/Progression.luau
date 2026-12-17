-- Niveaux, améliorations et boutons d'achat. Module pur : config = Config, data = sauvegarde du joueur.
local Progression = {}

-- Amis présents pour chaque sauvegarde chargée. Hors de la sauvegarde : le bonus ne vaut que tant qu'ils sont là.
local present: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any

-- XP totale à atteindre pour être au niveau level
function Progression.xpFor(level: number, curve: any): number
	return math.ceil(curve.base * (level - 1) ^ curve.power)
end

-- Niveau, XP acquise dans ce niveau, XP que demande ce niveau
function Progression.level(xp: number, curve: any): (number, number, number)
	local level = math.max(1, math.floor((xp / curve.base) ^ (1 / curve.power)) + 1)
	while level > 1 and xp < Progression.xpFor(level, curve) do
		level -= 1
	end
	while xp >= Progression.xpFor(level + 1, curve) do
		level += 1
	end
	local from = Progression.xpFor(level, curve)
	return level, xp - from, Progression.xpFor(level + 1, curve) - from
end

function Progression.buildingLevel(config: any, data: any, building: string): number
	local level = Progression.level(data.xp[building] or 0, config.Levels[building])
	return level
end

-- Le niveau (XP) du bâtiment suffit-il ? En mode admin (data.admin), toujours.
function Progression.hasLevel(config: any, data: any, building: string, level: number): boolean
	return data.admin == true or Progression.buildingLevel(config, data, building) >= level
end

-- Ajoute de l'XP à un bâtiment, bonus d'amis compris ; renvoie son nouveau niveau s'il vient de monter
function Progression.addXp(config: any, data: any, building: string, amount: number): number?
	local before = Progression.buildingLevel(config, data, building)
	data.xp[building] = (data.xp[building] or 0) + amount * Progression.friendBonus(config, data)
	local after = Progression.buildingLevel(config, data, building)
	return if after > before then after else nil
end

function Progression.branch(config: any, building: string, key: string): any
	for _, branch in config.Trees[building] or {} do
		if branch.key == key then
			return branch
		end
	end
	return nil
end

function Progression.rank(data: any, building: string, key: string): number
	local ranks = data.upgrades[building]
	return ranks and ranks[key] or 0
end

-- L'allée principale est goudronnée dès que les transporteurs et leur charrette sont en service
function Progression.lanePaved(config: any, data: any): boolean
	local need = config.Farm.paveLane
	return data ~= nil and data.owned[need.employee] == true and Progression.rank(data, need.building, need.upgrade) >= need.rank
end

-- Effet actuel d'une branche
function Progression.value(config: any, data: any, building: string, key: string): number
	local branch = Progression.branch(config, building, key)
	local rank = math.min(Progression.rank(data, building, key), #branch.costs)
	return branch.values[rank + 1]
end

-- Capacité des caisses d'un bâtiment (compacteur)
function Progression.crateSize(config: any, data: any, building: string): number
	if Progression.branch(config, building, "compactor") then
		return Progression.value(config, data, building, "compactor")
	end
	return 100
end

-- Ce qui empêche d'acheter le rang suivant : nil si rien, sinon "building", "employee",
-- "needs" (avec la branche à commencer d'abord), "max", "level" (avec le niveau demandé)
-- ou "money" (avec le prix)
function Progression.upgradeBlock(config: any, data: any, building: string, key: string): (string?, any)
	local branch = Progression.branch(config, building, key)
	if not branch or not data.owned[building] then
		return "building", nil
	end
	if branch.employee and not data.owned[branch.employee] then
		return "employee", branch.employee
	end
	if branch.needs and Progression.rank(data, building, branch.needs) == 0 then
		return "needs", branch.needs
	end
	local rank = Progression.rank(data, building, key)
	if rank >= #branch.costs then
		return "max", nil
	end
	if not Progression.hasLevel(config, data, building, branch.levels[rank + 1]) then
		return "level", branch.levels[rank + 1]
	end
	if data.money < branch.costs[rank + 1] then
		return "money", branch.costs[rank + 1]
	end
	return nil, nil
end

function Progression.upgrade(config: any, data: any, building: string, key: string): boolean
	if Progression.upgradeBlock(config, data, building, key) then
		return false
	end
	local branch = Progression.branch(config, building, key)
	local rank = Progression.rank(data, building, key)
	data.money -= branch.costs[rank + 1]
	data.upgrades[building] = data.upgrades[building] or {}
	data.upgrades[building][key] = rank + 1
	return true
end

-- Ce rang n'est pas encore dans le jeu (Config.Soon) : le serveur le refuse, l'écran l'annonce
function Progression.rankSoon(config: any, building: string, key: string, rank: number): boolean
	local ranks = config.Soon.ranks[building]
	local ready = ranks and ranks[key]
	return ready ~= nil and rank > ready
end

-- Améliorations qui deviennent possibles en arrivant au niveau level : le rang suivant d'une branche le demande
function Progression.unlocked(config: any, data: any, building: string, level: number): number
	local count = 0
	for _, branch in config.Trees[building] do
		local rank = Progression.rank(data, building, branch.key)
		if branch.levels[rank + 1] == level and (not branch.employee or data.owned[branch.employee]) then
			count += 1
		end
	end
	return count
end

-- Améliorations achetées et total, pour le compteur « 15 / 30 »
function Progression.count(config: any, data: any, building: string): (number, number)
	local bought, total = 0, 0
	for _, branch in config.Trees[building] do
		bought += math.min(Progression.rank(data, building, branch.key), #branch.costs)
		total += #branch.costs
	end
	return bought, total
end

function Progression.button(config: any, key: string): any
	for _, button in config.Buttons do
		if button.key == key then
			return button
		end
	end
	return nil
end

-- "owned" (déjà acheté), "hidden" (pas encore à montrer), "locked" (visible, niveau trop bas :
-- avec le bâtiment et le niveau demandés) ou "ready"
function Progression.buttonState(config: any, data: any, button: any): (string, string?, number?)
	if data.owned[button.key] then
		return "owned", nil, nil
	end
	local requires = button.requires
	if requires.sales and data.sales < requires.sales then
		return "hidden", nil, nil
	end
	for _, needed in requires.owned or {} do
		if not data.owned[needed] then
			return "hidden", nil, nil
		end
	end
	local levels = requires.level or {}
	for _, building in config.BuildingOrder do
		local level = levels[building]
		if level then
			if not data.owned[building] then
				return "hidden", nil, nil
			end
			if not Progression.hasLevel(config, data, building, level) then
				return "locked", building, level
			end
		end
	end
	return "ready", nil, nil
end

function Progression.buy(config: any, data: any, key: string): boolean
	local button = Progression.button(config, key)
	if not button or Progression.buttonState(config, data, button) ~= "ready" or data.money < button.price then
		return false
	end
	data.money -= button.price
	data.owned[key] = true
	return true
end

-- Cases du champ et durée en secondes d'un tour complet du fermier (ses gestes, puis la pousse)
function Progression.farmCycle(config: any, data: any): (number, number)
	local tiles = Progression.value(config, data, "field", "plots") * config.Field.size ^ 2
	local hoe = config.Tools[Progression.value(config, data, "field", "tools")].hoe
	local bucket = config.Buckets[Progression.value(config, data, "tank", "bucket")]
	-- Avec les tuyaux, plus besoin d'arroser
	local pour = if Progression.value(config, data, "tank", "pipes") > 0 then 0 else 1 / bucket.pour ^ 2
	local actions = 1 / hoe ^ 2 + 1 + pour + 1
	local work = tiles * actions * config.Workers.farmer.actionSeconds / Progression.value(config, data, "field", "worker")
	local grow = config.Field.growSeconds / Progression.value(config, data, "field", "speed")
	return tiles, work + grow
end

-- Multiplicateur des ventes et de l'XP selon les amis présents sur le serveur
function Progression.friendMultiplier(count: number, friends: any): number
	return 1 + math.clamp(count, 0, friends.max) * friends.bonus
end

function Progression.setFriends(data: any, count: number)
	present[data] = count
end

-- Multiplicateur actuel de ce joueur : 1 sans ami présent
function Progression.friendBonus(config: any, data: any): number
	return Progression.friendMultiplier(present[data] or 0, config.Friends)
end

-- Meilleur véhicule acheté, ou nil
function Progression.bestVehicle(config: any, data: any): string?
	local best = nil
	for _, key in config.VehicleOrder do
		if data.owned[key] then
			best = key
		end
	end
	return best
end

-- Caisses que le joueur peut emporter, selon le véhicule sorti
function Progression.carrySlots(config: any, data: any): number
	local vehicle = config.Vehicles[data.vehicle]
	return if vehicle then vehicle.slots else config.HandSlots
end

return Progression
