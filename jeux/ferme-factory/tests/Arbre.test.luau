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

-- Une rangée par branche, les plus courtes en haut, et les cases emboîtées
local function row(key: string, steps: number, needs: string?): any
	return { key = key, costs = table.create(steps, 1), needs = needs }
end
local size = { step = 80, row = 70 }
local places, count = Arbre.layout({ row("a", 3), row("b", 3), row("c", 3, "a"), row("d", 4, "a"), row("e", 1), row("f", 2, "b") }, size)
local function at(key: string): number
	return places[key].y / size.row
end
assert(count == 6, "une rangée par branche")
assert(at("e") == 0, "la plus courte en haut")
assert(at("f") == 1 and at("b") == 2, "une branche plus courte que celle qui la débloque se met au-dessus d'elle, et l'emmène")
assert(at("a") == 3 and at("c") == 4 and at("d") == 5, "les autres dessous, collées à elle")
assert(places.e.x == 0 and places.b.x == 0 and places.a.x == 40, "une rangée sur deux est décalée")
assert(places.a.from == nil and places.a.depth == 0, "elle part du tronc")
assert(places.c.from == 40 and places.c.x == 160 and places.c.depth == 1, "à une case et demie de celle qui la débloque")
assert(places.d.from == 40 and places.d.x == 120, "ou à une case")
assert(places.f.from == 0 and places.f.x == 120, "au-dessus aussi")
local x, y = Arbre.spot(places.a, size.step, 3)
assert(x == 200 and y == 210, "les cases d'une branche se suivent")

-- Dans chaque arbre, aucune case n'en touche une autre, aucun trait n'en traverse une, et tout se lit sur un téléphone.
-- Mêmes mesures que l'écran (client/ArbreAmeliorations et Alveoles) : la largeur est celle des plus grandes cases, cerclées
size = { step = 92, row = 79 }
local WIDTH = 101 * math.sqrt(3) / 2
for building, tree in Config.Trees do
	places, count = Arbre.layout(tree, size)
	assert(count == #tree, building .. " : une rangée par branche")
	local spots, right = {}, 0
	for _, branch in tree do
		for n = 1, Arbre.steps(branch) do
			local cx, cy = Arbre.spot(places[branch.key], size.step, n)
			for _, other in spots do
				local gap = math.sqrt((cx - other[1]) ^ 2 + (cy - other[2]) ^ 2)
				assert(gap >= WIDTH + 3, `{building} : {branch.key} {n} touche {other[3]}`)
			end
			table.insert(spots, { cx, cy, branch.key .. " " .. n })
			right = math.max(right, cx)
		end
	end
	for _, branch in tree do
		local place = places[branch.key]
		if branch.needs then
			local parent = places[branch.needs]
			local above = Arbre.steps(branch) < Arbre.steps(Progression.branch(Config, building, branch.needs))
			assert(place.from == Arbre.spot(parent, size.step, branch.needsRank or 1) and (place.y < parent.y) == above, `{building} : {branch.key} part de la case qui la débloque`)
			for _, other in spots do
				local between = if above then other[2] >= place.y and other[2] < parent.y else other[2] > parent.y and other[2] <= place.y
				assert(not between or other[1] - WIDTH / 2 > place.from + 5, `{building} : le trait de {branch.key} passe sur {other[3]}`)
			end
		end
	end
	assert(right <= 11 * size.step and (count - 1) * size.row <= 711, `arbre trop étendu : {building}, {right} × {(count - 1) * size.row}`)
end
-- Les améliorations du tronc se lisent de la plus courte à la plus longue
places = Arbre.layout(Config.Trees.field, size)
assert(places.output.y < places.plots.y and places.plots.y < places.farmerCan.y and places.farmerCan.y < places.worker.y and places.worker.y < places.yield.y, "champ, de la plus courte à la plus longue")
places = Arbre.layout(Config.Trees.tank, size)
assert(places.pipes.y < places.drill.y and places.drill.y < places.capacity.y, "réservoir")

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
assert(effect("field", "yield", 0.25) == "+25%", "chance de deux blés")
assert(effect("field", "farmerCan", 3) == "3×3", "largeur de travail du fermier")
assert(Arbre.inCrates("field", "output") and Arbre.inCrates("barn", "capacity") and not Arbre.inCrates("tank", "capacity"), "en caisses")

print("Arbre OK")
