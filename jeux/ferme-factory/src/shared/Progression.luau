-- Niveaux, améliorations et boutons d'achat. Module pur : config = Config, data = sauvegarde du joueur.
local Achats = require("./Achats")
local Caisses = require("./Caisses")
local Recompenses = require("./Recompenses")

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

-- Ajoute de l'XP à un bâtiment, bonus d'amis et boost compris ; renvoie son nouveau niveau s'il vient de monter.
-- Le personnage gagne la même.
function Progression.addXp(config: any, data: any, building: string, amount: number): number?
	local before = Progression.buildingLevel(config, data, building)
	data.made[building] = (data.made[building] or 0) + amount
	local gained = amount * Progression.friendBonus(config, data) * Recompenses.factor(config, data, "xp")
	data.xp[building] = (data.xp[building] or 0) + gained
	data.xp.player = (data.xp.player or 0) + gained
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

-- Rang acheté : ce que comptent les prix, les branches qui en dépendent, les missions et l'allure des bâtiments
function Progression.rank(data: any, building: string, key: string): number
	local ranks = data.upgrades[building]
	return ranks and ranks[key] or 0
end

-- Rang en service, dont le joueur a l'effet : celui qu'il a choisi parmi ses rangs achetés, le dernier sinon
function Progression.active(data: any, building: string, key: string): number
	local rank = Progression.rank(data, building, key)
	local picked = data.picked and data.picked[building]
	return math.min(picked and picked[key] or rank, rank)
end

-- Met en service un rang déjà acheté. Renvoie false s'il ne l'est pas, ou s'il est déjà en service.
function Progression.pick(data: any, building: string, key: string, rank: any): boolean
	local bought = Progression.rank(data, building, key)
	if type(rank) ~= "number" or rank % 1 ~= 0 or rank < 1 or rank > bought or rank == Progression.active(data, building, key) then
		return false
	end
	local picked = data.picked[building] or {}
	data.picked[building] = picked
	picked[key] = if rank < bought then rank else nil
	return true
end

-- L'allée principale est goudronnée dès que les transporteurs et leur charrette sont en service
function Progression.lanePaved(config: any, data: any): boolean
	local need = config.Farm.paveLane
	return data ~= nil and data.owned[need.employee] == true and Progression.rank(data, need.building, need.upgrade) >= need.rank
end

-- Effet actuel d'une branche
function Progression.value(config: any, data: any, building: string, key: string): number
	local branch = Progression.branch(config, building, key)
	local rank = math.min(Progression.active(data, building, key), #branch.costs)
	return branch.values[rank + 1]
end

-- Capacité des caisses d'un bâtiment (compacteur)
function Progression.crateSize(config: any, data: any, building: string): number
	if Progression.branch(config, building, "compactor") then
		return Progression.value(config, data, building, "compactor")
	end
	return config.CrateSize
end

-- Secondes que met un plant arrosé à pousser. La toute première récolte, avant la première vente, n'attend pas.
function Progression.growSeconds(config: any, data: any): number
	if data.sales == 0 then
		return config.Field.firstGrowSeconds
	end
	return config.Field.growSeconds / Progression.value(config, data, "field", "speed") / Recompenses.factor(config, data, "production") / Recompenses.factor(config, data, "growth")
end

-- Branches qui ajoutent des fournées menées en même temps
local TOGETHER = { "hens", "ovens", "cows" }

-- Allure d'un bâtiment qui transforme, 1 au départ : sa vitesse, les fournées menées en même temps (poules, fours, vaches),
-- les soins de son employé et le boost de production
function Progression.pace(config: any, data: any, building: string): number
	local pace = Progression.value(config, data, building, "speed")
	for _, key in TOGETHER do
		if Progression.branch(config, building, key) then
			pace *= Progression.value(config, data, building, key)
		end
	end
	local care = Progression.branch(config, building, "worker")
	if care and data.owned[care.employee] then
		pace *= Progression.value(config, data, building, "worker")
	end
	return pace * Recompenses.factor(config, data, "production")
end

-- Objets qu'un bâtiment peut encore produire avant que sa zone de stockage soit pleine (branche « output »,
-- en nombre de caisses). On compte la place des communs : la rareté n'est tirée qu'ensuite, et une caisse
-- rare entamée peut dépasser d'une place plutôt que d'être perdue. other : un autre produit que son premier.
function Progression.outputFree(config: any, data: any, building: string, other: string?): number
	local source = config.Flows[building]
	local item = if other then other elseif source then source.item else config.Recipes[building].output
	return Caisses.room(data.output[building] or {}, item, 1, Progression.crateSize(config, data, building), Progression.value(config, data, building, "output"))
end

-- La branche est-elle montrée ? Celles qu'une autre débloque n'apparaissent qu'à ce moment-là.
function Progression.shown(data: any, building: string, branch: any): boolean
	return branch.needs == nil or Progression.rank(data, building, branch.needs) >= (branch.needsRank or 1)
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
	if not Progression.shown(data, building, branch) then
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

-- Achète le rang suivant, et le met en service
function Progression.upgrade(config: any, data: any, building: string, key: string): boolean
	if Progression.upgradeBlock(config, data, building, key) then
		return false
	end
	local branch = Progression.branch(config, building, key)
	local rank = Progression.rank(data, building, key)
	data.money -= branch.costs[rank + 1]
	data.upgrades[building] = data.upgrades[building] or {}
	data.upgrades[building][key] = rank + 1
	if data.picked and data.picked[building] then
		data.picked[building][key] = nil
	end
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
		if branch.levels[rank + 1] == level and Progression.shown(data, building, branch) and (not branch.employee or data.owned[branch.employee]) then
			count += 1
		end
	end
	return count
end

-- Améliorations achetées et total de ce que l'arbre montre, pour le compteur « 15 / 30 »
function Progression.count(config: any, data: any, building: string): (number, number)
	local bought, total = 0, 0
	for _, branch in config.Trees[building] do
		if Progression.shown(data, building, branch) then
			bought += math.min(Progression.rank(data, building, branch.key), #branch.costs)
			total += #branch.costs
		end
	end
	return bought, total
end

-- Allure d'un bâtiment, de 1 (tout juste acheté) à 4 : elle monte à chaque part de ses améliorations fixée par Config.Looks
function Progression.look(config: any, data: any, building: string): number
	local bought, total = 0, 0
	for _, branch in config.Trees[building] do
		bought += math.min(Progression.rank(data, building, branch.key), #branch.costs)
		total += #branch.costs
	end
	local look = 1
	for _, share in config.Looks do
		if bought >= share * total then
			look += 1
		end
	end
	return look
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

-- Côté de la zone que le fermier travaille d'un geste : "hoe", "plant", "water" ou "harvest"
function Progression.farmerZone(config: any, data: any, action: string): number
	return Progression.value(config, data, "field", config.Workers.farmer.zones[action])
end

-- Part d'un geste entier que dure celui du fermier quand il ne lui reste que cells cases à faire sur les zone × zone qu'il
-- couvre : au bout d'une parcelle, il va plus vite. Chaque case de plus en largeur lui fait donc gagner du temps.
function Progression.gestureShare(config: any, zone: number, cells: number): number
	return math.clamp(cells / zone ^ 2, config.Workers.farmer.shortest, 1)
end

-- Gestes entiers qu'il lui faut pour une parcelle, avec cette largeur (voir Champ.block)
local function gestures(config: any, zone: number): number
	local size = config.Field.size
	local whole, rest = size // zone, size % zone
	local total = whole ^ 2
	if rest > 0 then
		total += 2 * whole * Progression.gestureShare(config, zone, zone * rest) + Progression.gestureShare(config, zone, rest ^ 2)
	end
	return total
end

-- Cases du champ et durée en secondes d'un tour complet du fermier : ses gestes, ou la pousse si elle est plus
-- longue (les plants poussent pendant qu'il travaille ailleurs). slowness : la pousse de ses cultures, en multiple de celle
-- du blé (1 sans précision)
function Progression.farmCycle(config: any, data: any, slowness: number?): (number, number)
	local plots = Progression.value(config, data, "field", "plots")
	local actions = 0
	for action in config.Workers.farmer.zones do
		-- Il n'arrose que les parcelles sans tuyaux
		local count = if action == "water" then math.max(0, plots - Progression.value(config, data, "tank", "pipes")) else plots
		actions += count * gestures(config, Progression.farmerZone(config, data, action))
	end
	local work = actions * config.Workers.farmer.actionSeconds / Progression.staffSpeed(config, data, "field", "worker")
	return plots * config.Field.size ^ 2, math.max(work, Progression.growSeconds(config, data) * (slowness or 1))
end

-- Allure d'un employé : son amélioration (branche key du bâtiment), le bonus permanent et le boost de serveur qui les
-- accélèrent tous
function Progression.staffSpeed(config: any, data: any, building: string, key: string): number
	return Progression.value(config, data, building, key) * Achats.factor(config, data, "staff") * Recompenses.factor(config, data, "staff")
end

-- Multiplicateur des ventes : amis présents, bonus permanent et boosts de serveur
function Progression.saleFactor(config: any, data: any): number
	return Progression.friendBonus(config, data) * Achats.factor(config, data, "sales") * Recompenses.factor(config, data, "sales")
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

-- Vitesse du joueur à pied, en studs par seconde
function Progression.walkSpeed(config: any, data: any): number
	return config.WalkSpeed * Progression.value(config, data, "player", "walk") * Recompenses.factor(config, data, "speed")
end

-- Ce qui multiplie la vitesse de ses véhicules : le moteur turbo et le boost de serveur
function Progression.rideBoost(config: any, data: any): number
	return Achats.factor(config, data, "vehicle") * Recompenses.factor(config, data, "speed")
end

-- Caisses que le joueur peut emporter, selon ce qu'il conduit
function Progression.carrySlots(config: any, data: any): number
	local vehicle = config.Vehicles[data.vehicle]
	return if vehicle then vehicle.slots else config.HandSlots
end

return Progression
