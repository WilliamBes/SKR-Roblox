local Arbre = require("../src/shared/Arbre")
local Config = require("../src/shared/Config")

local cells = Arbre.cells(0, 5)
assert(#cells == 2 and cells[1] == "next" and cells[2] == "hidden", "au départ : la première case et un « ? »")
cells = Arbre.cells(3, 5)
assert(#cells == 5 and cells[3] == "bought" and cells[4] == "next" and cells[5] == "hidden", "en cours")
cells = Arbre.cells(4, 5)
assert(#cells == 5 and cells[5] == "next", "pas de « ? » après la dernière")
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
for _, tree in Config.Trees do
	for _, branch in tree do
		for _, value in branch.values do
			assert(type(Arbre.effect(Config, branch.key, value)) == "string", "effet : " .. branch.key)
		end
	end
end
assert(Arbre.effect(Config, "tools", 2) == "2×2", "outils")
assert(Arbre.effect(Config, "farmerCan", 3) == "3×3", "largeur de travail du fermier")
assert(Arbre.inCrates("field", "output") and Arbre.inCrates("barn", "capacity") and not Arbre.inCrates("tank", "capacity"), "en caisses")
assert(Arbre.effect(Config, "bucket", 2) == "64", "seau")
assert(Arbre.effect(Config, "speed", 1.15) == "×1.15", "vitesse")
assert(Arbre.effect(Config, "output", 300) == "300", "stock")

print("Arbre OK")
