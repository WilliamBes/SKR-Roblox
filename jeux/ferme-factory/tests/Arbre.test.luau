local Arbre = require("../src/shared/Arbre")
local Config = require("../src/shared/Config")
local Progression = require("../src/shared/Progression")

local cells = Arbre.cells(0, 5)
assert(#cells == 2 and cells[1] == "next" and cells[2] == "later", "au départ : la première case et celle d'après")
cells = Arbre.cells(3, 5)
assert(#cells == 5 and cells[3] == "bought" and cells[4] == "next" and cells[5] == "later", "en cours")
cells = Arbre.cells(4, 5)
assert(#cells == 5 and cells[5] == "next", "rien après la dernière")
cells = Arbre.cells(5, 5)
assert(#cells == 5 and cells[5] == "bought", "branche finie")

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
		local place = places[key]
		local far = place.start + (n - 1) * size.step
		return place.x + math.cos(place.angle) * far, place.y + math.sin(place.angle) * far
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
assert(effect("field", "tools", 2) == "2×2", "outils")
assert(effect("tank", "bucket", 2) == "81", "seau")
assert(effect("field", "speed", 1.15) == "26 s", "pousse du blé, en secondes")
assert(effect("coop", "speed", 2.8) == "7.1 s", "fournée, en secondes")
assert(effect("barn", "speed", 1.3) == "×1.3", "marche des porteurs")
assert(effect("field", "output", 300) == "300", "stock")
assert(effect("field", "farmerCan", 3) == "3×3", "largeur de travail du fermier")
assert(Arbre.inCrates("field", "output") and Arbre.inCrates("barn", "capacity") and not Arbre.inCrates("tank", "capacity"), "en caisses")

print("Arbre OK")
