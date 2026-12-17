local Arbre = require("../src/shared/Arbre")
local Config = require("../src/shared/Config")
local Progression = require("../src/shared/Progression")

local cells = Arbre.cells(0, 5, true)
assert(#cells == 5 and cells[1] == "next" and cells[2] == "later" and cells[3] == "future" and cells[5] == "future", "au départ : la première case, celle d'après, et le reste en gris")
cells = Arbre.cells(3, 5, true)
assert(#cells == 5 and cells[3] == "bought" and cells[4] == "next" and cells[5] == "later", "en cours")
cells = Arbre.cells(4, 5, true)
assert(#cells == 5 and cells[5] == "next", "rien après la dernière")
cells = Arbre.cells(5, 5, true)
assert(#cells == 5 and cells[5] == "bought", "branche finie")
cells = Arbre.cells(0, 2, false)
assert(#cells == 2 and cells[1] == "future" and cells[2] == "future", "branche pas encore débloquée : toute en gris")

-- Deux branches voisines gardent au moins la largeur d'une case entre leurs premières cases
for count = 2, 8 do
	local radius = Arbre.firstRadius(count, 80, 100)
	local gap = 2 * radius * math.sin(math.pi / count)
	assert(radius >= 100 and gap >= 80 - 1e-6, "cases qui se chevauchent avec " .. count .. " branches")
end

-- Dans chaque arbre complet, aucune case n'en recouvre une autre, et une branche débloquée part de la bonne case
-- Mêmes mesures que l'écran (client/ArbreAmeliorations)
local size = { width = 110, minimum = 122, step = 112, fork = 200, spread = math.rad(34) }
for building, tree in Config.Trees do
	local places = Arbre.layout(tree, size)
	local cellsAt = {}
	local function at(key: string, n: number): (number, number)
		local x, y = Arbre.spot(places[key], Progression.branch(Config, building, key).bend, size.step, n)
		return x, y
	end
	for i, branch in tree do
		if i == 1 and not branch.needs then
			local x, y = at(branch.key, 1)
			assert(math.abs(x) < 1e-6 and y < 0, building .. " : la première branche monte")
		end
		if branch.needs then
			local x, y = at(branch.needs, branch.needsRank or 1)
			local place = places[branch.key]
			assert(math.abs(place.x - x) < 1e-6 and math.abs(place.y - y) < 1e-6, building .. " : " .. branch.key .. " suit la case qui la débloque")
		end
		for n = 1, #branch.costs do
			local x, y = at(branch.key, n)
			for _, other in cellsAt do
				local gap = math.sqrt((x - other[1]) ^ 2 + (y - other[2]) ^ 2)
				assert(gap >= 100, building .. " : " .. branch.key .. " " .. n .. " recouvre " .. other[3] .. " (" .. math.floor(gap) .. ")")
			end
			table.insert(cellsAt, { x, y, branch.key .. " " .. n })
		end
	end
end

-- Chaque rang de chaque branche a un texte
for building, tree in Config.Trees do
	for _, branch in tree do
		for _, value in branch.values do
			assert(type(Arbre.effect(Config, building, branch, value)) == "string", "effet : " .. branch.key)
		end
	end
end
local function effect(building: string, key: string, value: number): string
	return Arbre.effect(Config, building, Progression.branch(Config, building, key), value)
end
assert(effect("player", "tools", 2) == "2×2", "outils")
assert(effect("player", "bucket", 2) == "81", "seau")
assert(effect("player", "walk", 1.08) == "×1.08", "marche")
for rank, key in Config.VehicleOrder do
	assert(effect("player", "vehicle", rank) == tostring(Config.Vehicles[key].slots), "caisses du véhicule")
end
local vehicles = Progression.branch(Config, "player", "vehicle")
assert(Arbre.icon(Config, vehicles, 0) == "gyropode" and Arbre.icon(Config, vehicles, 1) == "🚲", "chaque case montre son véhicule")
assert(Arbre.icon(Config, Progression.branch(Config, "player", "tools"), 2) == "houe", "les autres gardent leur dessin")
assert(effect("field", "speed", 1.15) == "65 s", "pousse du blé, en secondes")
assert(effect("coop", "speed", 2.8) == "3.6 s", "fournée, en secondes")
assert(effect("player", "sickle", 3) == "3×3", "faucille")
assert(effect("tank", "pipes", 0) == "—" and effect("tank", "pipes", 4) == "4", "tuyaux : parcelles arrosées")
assert(effect("barn", "speed", 1.3) == "×1.3", "marche des porteurs")
assert(effect("field", "output", 300) == "300", "stock")
assert(effect("field", "farmerCan", 3) == "3×3", "largeur de travail du fermier")
assert(Arbre.inCrates("field", "output") and Arbre.inCrates("barn", "capacity") and not Arbre.inCrates("tank", "capacity"), "en caisses")

print("Arbre OK")
