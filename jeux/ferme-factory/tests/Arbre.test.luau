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
	local ax, ay = Arbre.direction(1, count)
	local bx, by = Arbre.direction(2, count)
	local gap = radius * math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
	assert(radius >= 100 and gap >= 80 - 1e-6, "cases qui se chevauchent avec " .. count .. " branches")
end
local x, y = Arbre.direction(1, 7)
assert(math.abs(x) < 1e-9 and math.abs(y + 1) < 1e-9, "la première branche monte")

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
assert(effect("tank", "bucket", 2) == "64", "seau")
assert(effect("field", "speed", 1.15) == "26 s", "pousse du blé, en secondes")
assert(effect("coop", "speed", 2.8) == "7.1 s", "fournée, en secondes")
assert(effect("barn", "speed", 1.3) == "×1.3", "marche des porteurs")
assert(effect("field", "output", 300) == "300", "stock")

print("Arbre OK")
