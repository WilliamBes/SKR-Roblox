local Caisses = require("../src/shared/Caisses")

-- Place dans une zone de 6 caisses de 100 : chaque rareté a ses propres caisses
do
	local stock = { wheat = { 250, 20, 0 } }
	assert(Caisses.crates(stock, 100) == 4, "trois communes, une rare")
	assert(Caisses.room(stock, "wheat", 1, 100, 6) == 250, "la commune entamée et deux places")
	assert(Caisses.room(stock, "wheat", 3, 100, 6) == 200, "deux places pour des légendaires")
	stock.wheat = { 600, 0, 0 }
	assert(Caisses.room(stock, "wheat", 1, 100, 6) == 0, "pleine")
	assert(Caisses.room({}, "wheat", 1, 100, 6) == 600, "vide")
end

local ORDER = { "wheat", "egg" }

local stock = {}
Caisses.add(stock, "wheat", 1, 230)
Caisses.add(stock, "wheat", 2, 5)
Caisses.add(stock, "egg", 1, 3)
assert(Caisses.count(stock) == 238 and Caisses.count(stock, "wheat") == 235, "comptes")

local list = Caisses.list(stock, ORDER, 100)
assert(#list == 5, "2 caisses pleines, 1 entamée, 1 de blé rare, 1 d'œufs")
assert(#Caisses.list(stock, ORDER, 100, 2) == 2, "liste limitée")

local crate = Caisses.take(stock, ORDER, 100)
assert(crate.item == "wheat" and crate.rarity == 1 and crate.n == 100, "la plus grosse d'abord")
Caisses.take(stock, ORDER, 100)
crate = Caisses.take(stock, ORDER, 100)
assert(crate.n == 30, "une caisse partielle se prend aussi")
assert(Caisses.take({}, ORDER, 100) == nil, "stock vide : rien")

local crates = { { item = "wheat", rarity = 1, n = 50, cap = 100 }, { item = "egg", rarity = 1, n = 10, cap = 100 } }
local input = {}
assert(Caisses.pour(crates, input, { wheat = 30 }) == 30, "seule la place disponible est versée")
assert(#crates == 2 and crates[1].n == 20, "le reste reste dans la caisse")
assert(Caisses.pour(crates, input, { wheat = 100 }) == 20 and #crates == 1, "la caisse vidée disparaît")
assert(crates[1].item == "egg", "un item refusé reste porté")

local shelf = {}
assert(Caisses.store(shelf, { item = "wheat", rarity = 1, n = 60, cap = 100 }, 2) == 0, "rangée")
assert(Caisses.store(shelf, { item = "wheat", rarity = 1, n = 60, cap = 100 }, 2) == 0, "complète puis ajoute")
assert(#shelf == 2 and shelf[1].n == 100 and shelf[2].n == 20, "caisses regroupées")
assert(Caisses.store(shelf, { item = "egg", rarity = 1, n = 5, cap = 100 }, 2) == 5, "plus de place pour un autre item")
assert(Caisses.store(shelf, { item = "wheat", rarity = 1, n = 100, cap = 100 }, 2) == 20, "ce qui dépasse est rendu")

print("Caisses OK")
