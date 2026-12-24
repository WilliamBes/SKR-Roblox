local Cadeaux = require("../src/shared/Cadeaux")
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Titres = require("../src/shared/Titres")

local function new()
	local data = Donnees.new(Config)
	Donnees.migrate(Config, data)
	return data
end

-- Au début, aucun titre
local data = new()
local seen: { [string]: boolean } = {}
for _, title in Config.Titles do
	assert(not seen[title.key], "titre en double : " .. title.key)
	seen[title.key] = true
	assert(not Titres.earned(data, title), "gagné d'avance : " .. title.key)
	local value, target = Titres.progress(data, title)
	assert(value == 0 and target >= 1, "progrès : " .. title.key)
	assert(not Titres.choose(Config, data, title.key) and data.title == "", "titre pas encore gagné : " .. title.key)
end
assert(#Config.Titles >= 5, "quelques titres gratuits")

-- Chacun se gagne par son exploit
data.sales, data.earned = 1e6, 1e9
data.given = 1
data.owned.coop = true
data.vehicles.airship = true
data.streak.count = 7
data.index.wheat = { 1, 0, 1 }
for _, kind in { "field", "bakery" } do
	data.made[kind] = 1e6
end
for _, title in Config.Titles do
	if title.counter ~= "upgrades" then
		assert(Titres.earned(data, title), "pas gagné : " .. title.key)
	end
end

-- Celui des améliorations reste possible : moins que tout ce qui s'achète
local total = 0
for _, branches in Config.Trees do
	for _, branch in branches do
		total += #branch.costs
	end
end
for _ in Config.Vehicles do
	total += 1
end
local master = Titres.find(Config, "master")
assert(master.target <= total and master.target > 0.8 * total, "titre des améliorations : " .. master.target .. " sur " .. total)

-- Choisir, puis n'en montrer aucun
assert(Titres.choose(Config, data, "benefactor") and data.title == "benefactor", "choisi")
assert(not Titres.choose(Config, data, "inconnu") and data.title == "benefactor", "titre inconnu refusé")
assert(not Titres.choose(Config, data, 12 :: any) and not Titres.choose(Config, data, nil :: any), "demande abîmée refusée")
assert(Titres.choose(Config, data, "") and data.title == "", "aucun titre")

-- Paliers du bienfaiteur
local benefactor = Titres.find(Config, "benefactor")
local tiers = benefactor.tiers
assert(#tiers == 7 and tiers[1] == 1, "sept paliers, dès le premier boost")
for i = 2, #tiers do
	assert(tiers[i] > tiers[i - 1], "paliers croissants")
end
local rank, after = Titres.tier(benefactor, 0)
assert(rank == 0 and after == 1, "aucun palier")
rank, after = Titres.tier(benefactor, 7)
assert(rank == 3 and after == 10, "×7 : troisième palier")
rank, after = Titres.tier(benefactor, 250)
assert(rank == 7 and after == nil, "dernier palier")


-- Une série perdue garde son titre ; recommencer la ferme garde celui des boosts offerts, pas les autres
local old = new()
for day = 1, 7 do
	assert(Cadeaux.claimStreak(Config, old, 100 + day), "jour " .. day)
end
Cadeaux.claimStreak(Config, old, 200)
local loyal = Titres.find(Config, "loyal")
assert(old.streak.count == 1 and Titres.earned(old, loyal), "série perdue, titre gardé")
old.title = "loyal"
assert(Donnees.restart(Config, old).title == "", "titre gratuit à regagner")
old.title, old.given = "benefactor", 3
local again = Donnees.restart(Config, old)
assert(again.title == "benefactor" and again.given == 3, "titre des boosts offerts gardé")

-- Un style par palier, de vraies couleurs, et rien qui clignote
assert(#benefactor.styles == #tiers, "un style par palier")
local function check(style: any, name: string)
	assert(#style.colors >= 1, name .. " : sans couleur")
	for _, color in { style.edge, table.unpack(style.colors) } :: { any } do
		assert(#color == 3, name .. " : couleur incomplète")
		for _, value in color do
			assert(value >= 0 and value <= 255, name .. " : couleur fausse")
		end
	end
	assert(not style.loop or (style.loop >= 0.5 and style.span > 0), name .. " : trop rapide")
end
for i, style in benefactor.styles do
	check(style, "palier " .. i)
end
assert(Titres.style(benefactor, 1) == benefactor.styles[1] and Titres.style(benefactor, 7) == benefactor.styles[3], "style du palier")
for _, title in Config.Titles do
	if not title.tiers then
		check(Titres.style(title, 0), title.key)
	end
end

print("Titres OK")
