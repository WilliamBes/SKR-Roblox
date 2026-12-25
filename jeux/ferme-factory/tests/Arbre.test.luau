local Arbre = require("../src/shared/Arbre")
local Config = require("../src/shared/Config")
local Progression = require("../src/shared/Progression")
local en = require("../src/shared/Langues/en")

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

-- Une rangée par branche, celles qu'elle débloque juste dessous, et les cases emboîtées
local size = { step = 80, row = 70 }
local places, count = Arbre.layout({ { key = "a" }, { key = "b" }, { key = "c", needs = "a" }, { key = "d", needs = "a" }, { key = "e" } }, size)
assert(count == 5, "une rangée par branche")
assert(places.a.x == 0 and places.a.y == 0 and places.a.from == nil, "la première part du tronc")
assert(places.c.y == 70 and places.c.from == 0 and places.c.x == 120, "sa première fille est dessous, à une case et demie")
assert(places.d.y == 140 and places.d.from == 0 and places.d.x == 80, "la suivante aussi, à une case")
assert(places.b.y == 210 and places.b.x == 40 and places.b.from == nil, "puis les autres branches du tronc")
assert(places.e.y == 280 and places.e.x == 0, "une rangée sur deux est décalée")
local x, y = Arbre.spot(places.b, size.step, 3)
assert(x == 200 and y == 210, "les cases d'une branche se suivent")

-- Dans chaque arbre, aucune case n'en touche une autre, aucun trait n'en traverse une, et tout se lit sur un téléphone.
-- Mêmes mesures que l'écran (client/ArbreAmeliorations et Alveoles)
size = { step = 84, row = 76 }
local WIDTH = 76
for building, tree in Config.Trees do
	places, count = Arbre.layout(tree, size)
	assert(count == #tree, building .. " : une rangée par branche")
	local spots, right = {}, 0
	for _, branch in tree do
		-- Une branche qui renvoie au magasin a une case aussi
		for n = 1, math.max(1, #branch.costs) do
			local cx, cy = Arbre.spot(places[branch.key], size.step, n)
			for _, other in spots do
				local gap = math.sqrt((cx - other[1]) ^ 2 + (cy - other[2]) ^ 2)
				assert(gap >= WIDTH + 8, `{building} : {branch.key} {n} touche {other[3]}`)
			end
			table.insert(spots, { cx, cy, branch.key .. " " .. n })
			right = math.max(right, cx)
		end
	end
	for _, branch in tree do
		local place = places[branch.key]
		if branch.needs then
			local parent = places[branch.needs]
			assert(place.from == Arbre.spot(parent, size.step, branch.needsRank or 1) and place.y > parent.y, `{building} : {branch.key} part de la case qui la débloque`)
			for _, other in spots do
				assert(other[2] <= parent.y or other[2] > place.y or other[1] - WIDTH / 2 > place.from + 5, `{building} : le trait de {branch.key} passe sur {other[3]}`)
			end
		end
	end
	assert(right <= 10.5 * size.step and (count - 1) * size.row <= 610, `arbre trop étendu : {building}, {right} × {(count - 1) * size.row}`)
end

-- Chaque branche a ses textes (nom, titre, explication, ce qu'elle compte), et chacun de ses rangs aussi
for building, tree in Config.Trees do
	for _, branch in tree do
		local id = branch.name or branch.key
		for _, prefix in { "branch_", "up_", "upinfo_", "unit_" } do
			assert(en[prefix .. id], `{building} : texte {prefix}{id}`)
		end
		for _, value in branch.values do
			assert(type(Arbre.effect(Config, building, branch, value)) == "string", "effet : " .. branch.key)
		end
	end
end
local function effect(building: string, key: string, value: number): string
	return Arbre.effect(Config, building, Progression.branch(Config, building, key), value)
end
for _, key in { "tools", "pour", "sickle", "seeder" } do
	assert(effect("player", key, 9) == "9×9", key)
end
assert(effect("player", "bucket", 81) == "81", "eau portée")
assert(effect("player", "walk", 1.1) == "×1.1", "marche")
local vehicles = Progression.branch(Config, "player", "vehicle")
assert(vehicles.shop and #vehicles.costs == 0 and vehicles.icon == Config.Vehicles[Config.VehicleOrder[1]].icon, "les véhicules s'achètent au magasin")
assert(effect("field", "speed", 1.15) == "65 s", "pousse du blé, en secondes")
assert(effect("coop", "speed", 2.8) == "3.6 s", "fournée, en secondes")
assert(effect("tank", "pipes", 0) == "—" and effect("tank", "pipes", 4) == "4", "tuyaux : parcelles arrosées")
assert(effect("barn", "speed", 1.3) == "×1.3", "marche des porteurs")
assert(effect("field", "output", 300) == "300", "stock")
assert(effect("field", "farmerCan", 3) == "3×3", "largeur de travail du fermier")
assert(Arbre.inCrates("field", "output") and Arbre.inCrates("barn", "capacity") and not Arbre.inCrates("tank", "capacity"), "en caisses")

print("Arbre OK")
