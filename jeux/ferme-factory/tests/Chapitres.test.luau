local Chapitres = require("../src/shared/Chapitres")
local Config = require("../src/shared/Config")
local Dessins = require("../src/shared/Dessins")
local Donnees = require("../src/shared/Donnees")
local en = require("../src/shared/Langues/en")

local texts: { [string]: string } = en :: any
local function new()
	local data = Donnees.new(Config)
	Donnees.migrate(Config, data)
	return data
end

-- Fait ce que demande une mission, sans rien vérifier
local function finish(data: any, goal: any)
	if goal.owned then
		data.owned[goal.owned] = true
	elseif goal.vehicle then
		data.vehicles[goal.vehicle] = true
	elseif goal.counter == "sales" or goal.counter == "earned" then
		data[goal.counter] = math.max(data[goal.counter], goal.target)
	elseif goal.counter == "upgrades" then
		data.upgrades.field = data.upgrades.field or {}
		data.upgrades.field.speed = goal.target
	elseif goal.counter then
		data.made[goal.counter] = math.max(data.made[goal.counter] or 0, goal.target)
	else
		data.upgrades[goal.building] = data.upgrades[goal.building] or {}
		data.upgrades[goal.building][goal.branch] = math.max(data.upgrades[goal.building][goal.branch] or 0, goal.rank)
	end
end

-- Chaque chapitre a ses textes, ses dessins et de quoi tenir à l'écran
local seen = {}
for _, chapter in Config.Chapters do
	assert(not seen[chapter.key] and Dessins.icons[chapter.icon], "chapitre : " .. chapter.key)
	seen[chapter.key] = true
	assert(texts["chapter_" .. chapter.key] and texts["chapter_" .. chapter.key .. "_text"], "textes du chapitre " .. chapter.key)
	assert(#chapter.goals >= 1 and #chapter.goals <= 4, "quatre missions au plus : " .. chapter.key)
	for _, goal in chapter.goals do
		local key = Chapitres.text(goal)
		assert(texts[key], "texte absent : " .. key)
		assert(Dessins.icons[Chapitres.icon(Config, goal)], "dessin absent : " .. key)
	end
end

-- Du premier au dernier, il y a toujours une mission à suivre, dont l'achat est déjà possible
local data = new()
for number, chapter in Config.Chapters do
	assert(Chapitres.claim(Config, data, number) == nil, "pas encore fini : " .. chapter.key)
	for _ = 1, #chapter.goals do
		if Chapitres.complete(Config, data) then
			break
		end
		local goal, state = Chapitres.followed(Config, data)
		assert(goal and state and not state.done, "rien à suivre : " .. chapter.key)
		-- La faucille du fermier attend sa vitesse : la flèche mène au même arbre
		assert(not state.later or goal.branch == "farmerSickle", "pas encore possible : " .. Chapitres.text(goal))
		finish(data, goal)
		assert(Chapitres.goal(Config, data, goal).done, "mission faite : " .. Chapitres.text(goal))
		-- Une amélioration s'achète après celle qui la débloque
		if goal.branch == "pipes" then
			assert((data.upgrades.tank.drill or 0) > 0, "le forage d'abord")
		end
	end
	assert(Chapitres.complete(Config, data) and Chapitres.followed(Config, data) == nil, "chapitre fini : " .. chapter.key)
	assert(Chapitres.claim(Config, data, number + 1) == nil and Chapitres.claim(Config, data, "1") == nil, "pas un autre")
	assert(Chapitres.claim(Config, data, number) == chapter.reward, "cadeau")
	assert(Chapitres.claim(Config, data, number) == nil, "une seule fois")
end
assert(Chapitres.current(Config, data) == nil and not Chapitres.complete(Config, data) and Chapitres.followed(Config, data) == nil, "tout est fini")

-- Ce qui manque pour l'éleveur : le niveau du poulailler et l'argent
data = new()
data.sales, data.owned.coop = 1, true
local state = Chapitres.goal(Config, data, { owned = "keeper" })
assert(state.need and state.need[1] == "coop" and state.need[2] == 1 and state.need[3] == 4 and state.price == 45, "niveau et prix")
data.xp.coop = 1e6
state = Chapitres.goal(Config, data, { owned = "keeper" })
assert(state.need == nil and not state.later and not state.done, "niveau atteint")
assert(Chapitres.goal(Config, new(), { owned = "keeper" }).later, "sans poulailler, plus tard")

-- Les parcelles : on montre leur nombre, pas le rang
state = Chapitres.goal(Config, new(), { building = "field", branch = "plots", rank = 2 })
assert(state.value == 1 and state.target == 3 and state.price == 10, "une parcelle sur trois")
assert(Chapitres.goal(Config, new(), { building = "tank", branch = "pipes", rank = 1 }).later, "les tuyaux attendent le forage")
state = Chapitres.goal(Config, new(), { building = "tank", branch = "drill", rank = 1 })
assert(state.value == 0 and state.target == 1, "un seul achat : pas de compteur")

-- Une ferme avancée finit d'un coup les chapitres déjà faits
data = new()
Donnees.complete(Config, data)
data.made.field = 100
assert(Chapitres.complete(Config, data), "déjà fait, déjà compté")
