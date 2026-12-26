local Cadeaux = require("../src/shared/Cadeaux")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Missions = require("../src/shared/Missions")
local Progression = require("../src/shared/Progression")
local Recompenses = require("../src/shared/Recompenses")

local function new()
	local data = Donnees.new(Config)
	Donnees.migrate(Config, data)
	return data
end

-- Récompenses
local data = new()
local before = data.money
Recompenses.give(Config, data, { money = 2, seeds = { 5, 0, 1 }, boost = { "xp", 60 } })
assert(data.money > before and data.earned == 0, "l'argent offert n'est pas de l'argent gagné")
assert(data.seeds[1] == 5 and data.seeds[3] == 1 and data.boosts.xp == 60, "graines et boost")
data.earned = 3000
assert(Recompenses.money(Config, data, 1) > 15 and Recompenses.money(Config, data, 1) < 35, "le revenu suit la ferme")

-- Boost d'XP : l'XP double, le compteur non
data = new()
data.boosts.xp = 10
Progression.addXp(Config, data, "field", 10)
assert(data.xp.field == 20 and data.made.field == 10, "XP doublée, production comptée une fois")
assert(not Recompenses.tick(data, 4) and data.boosts.xp == 6, "le temps passe")
assert(Recompenses.tick(data, 6) and data.boosts.xp == nil, "le boost finit")
data.sales = 1
local slow = Progression.growSeconds(Config, data)
data.boosts.production = 5
assert(Progression.growSeconds(Config, data) == slow / 2 and Progression.pace(Config, data, "coop") == 2, "production doublée")

-- Une ancienne sauvegarde part avec ses compteurs
data = Donnees.new(Config)
data.xp.field = 120.7
Donnees.migrate(Config, data)
assert(data.made.field == 120, "compteur repris de l'XP")

-- Missions permanentes
data = new()
assert(Missions.claim(Config, data, "field") == nil and Missions.claim(Config, data, "nimporte") == nil, "rien à prendre")
data.made.field = 60
assert(Missions.claim(Config, data, "field") == Config.Missions.rewards[1], "premier palier")
assert(Missions.current(Config, data, "field").target == Config.Missions.tracks.field[2], "le suivant le remplace")
assert(Missions.claim(Config, data, "field") == nil, "une seule fois")
data.missions.field = #Config.Missions.tracks.field
assert(Missions.current(Config, data, "field") == nil, "tout est fini")
assert(Missions.last(Config, "field").paid and Missions.last(Config, "field").target == 100000, "le dernier palier reste montré, encaissé")
assert(#Config.Missions.order <= 6, "six défis tiennent à l'écran")
local ranks = 0
for _, tree in Config.Trees do
	for _, branch in tree do
		ranks += #branch.costs
	end
end
for _, track in Config.Missions.tracks do
	assert(#track == #Config.Missions.rewards, "une récompense par palier")
end
assert(Config.Missions.tracks.upgrades[#Config.Missions.tracks.upgrades] <= ranks, "assez d'améliorations dans le jeu : " .. ranks)

-- Quêtes du jour
data = new()
Missions.refresh(Config, data, 100)
assert(#data.today.quests == 3, "trois quêtes")
for _, kind in data.today.quests do
	assert(kind ~= "coop" and kind ~= "mill" and kind ~= "bakery", "que des quêtes faisables")
end
local first = data.today
Missions.refresh(Config, data, 100)
assert(data.today == first, "le même jour, rien ne change")
data.today.quests = { "field", "tank", "sales" }
data.today.base = { field = 1000, tank = 0, sales = 0, play = 0 }
data.made.field, data.made.tank, data.sales = 1100, 500, 9
assert(Missions.claimQuest(Config, data, "field") == nil, "on compte depuis le matin")
data.made.field = 1200
local reward, all = Missions.claimQuest(Config, data, "field")
assert(reward and not all and Missions.claimQuest(Config, data, "field") == nil, "encaissée une fois")
Missions.claimQuest(Config, data, "tank")
reward, all = Missions.claimQuest(Config, data, "sales")
assert(reward and all == Config.Quests.allDone, "les trois : bonus")
assert(Missions.claimQuest(Config, data, "play") == nil, "pas une quête du jour")

-- Cadeaux
data = new()
Missions.refresh(Config, data, 7)
assert(Cadeaux.openGift(Config, data) == nil, "trop tôt")
data.play = Config.Gifts[1].minutes * 60
assert(Cadeaux.openGift(Config, data) == Config.Gifts[1].reward and Cadeaux.openGift(Config, data) == nil, "un cadeau, puis attendre")

-- Série
data = new()
local total = #Config.Streak.rewards
for day = 1, total do
	assert(Cadeaux.streakDay(Config, data, 100 + day) == day, "jour " .. day)
	assert(Cadeaux.claimStreak(Config, data, 100 + day) == Config.Streak.rewards[day], "récompense " .. day)
	assert(Cadeaux.claimStreak(Config, data, 100 + day) == nil, "une fois par jour")
end
assert(data.streak.count == total and Cadeaux.streakDay(Config, data, 101 + total) == 1, "la série recommence")
assert(Cadeaux.claimStreak(Config, data, 102 + total) and data.streak.count == total + 1, "un jour manqué est pardonné")
assert(Cadeaux.claimStreak(Config, data, 110 + total) == Config.Streak.rewards[1] and data.streak.count == 1, "trop de jours manqués")
assert(Cadeaux.claimStreak(Config, data, 50) == nil, "l'horloge recule : rien")

-- Index et badges
data = new()
data.output.field = { wheat = { 3, 0, 1 } }
assert(#Cadeaux.discover(data) == 2 and #Cadeaux.discover(data) == 0, "découvert une fois")
assert(Cadeaux.known(data, "wheat", 3) and not Cadeaux.known(data, "wheat", 2) and not Cadeaux.known(data, "egg", 1), "index")
data.sales, data.owned.coop = 1, true
local badges = Cadeaux.badges(Config, data)
assert(table.find(badges, "firstSale") and table.find(badges, "coop") and table.find(badges, "legendary") and not table.find(badges, "mill"), "badges mérités")

print("Recompenses OK")
