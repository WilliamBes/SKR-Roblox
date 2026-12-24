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
		-- Une branche qui renvoie au magasin a une case aussi
		for n = 1, math.max(1, #branch.costs) do
			local x, y = at(branch.key, n)
			for _, other in cellsAt do
				local gap = math.sqrt((x - other[1]) ^ 2 + (y - other[2]) ^ 2)
				assert(gap >= 100, building .. " : " .. branch.key .. " " .. n .. " recouvre " .. other[3] .. " (" .. math.floor(gap) .. ")")
			end
			table.insert(cellsAt, { x, y, branch.key .. " " .. n })
		end
	end
end

-- Un arbre entier se lit sur un téléphone : au-delà, l'écran le réduit trop
for building, tree in Config.Trees do
	local places = Arbre.layout(tree, size)
	local low, high = { math.huge, math.huge }, { -math.huge, -math.huge }
	for _, branch in tree do
		for n = 1, math.max(1, #branch.costs) do
			local x, y = Arbre.spot(places[branch.key], branch.bend, size.step, n)
			low = { math.min(low[1], x), math.min(low[2], y) }
			high = { math.max(high[1], x), math.max(high[2], y) }
		end
	end
	local wide, tall = high[1] - low[1], high[2] - low[2]
	assert(wide <= 1100 and tall <= (if building == "player" then 700 else 1320), `arbre trop étendu : {building}, {math.round(wide)} × {math.round(tall)}`)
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
-- Le seau montre sa contenance, et à part la zone qu'il arrose : un modèle, un prix et un gain à chaque rang
local bucket = Progression.branch(Config, "player", "bucket")
assert(#bucket.values == #Config.Buckets and #bucket.costs == #Config.Buckets - 1 and #bucket.levels == #bucket.costs, "un rang par seau")
for rank, seau in Config.Buckets do
	local before = Config.Buckets[rank - 1]
	assert(effect("player", "bucket", rank) == tostring(seau.can) and Arbre.zone(Config, bucket, rank) == `{seau.pour}×{seau.pour}`, "seau " .. rank)
	assert(not before or seau.can > before.can and seau.pour >= before.pour, "chaque seau est meilleur que le précédent")
end
assert(Arbre.zone(Config, Progression.branch(Config, "player", "tools"), 2) == nil, "une seule chose à montrer pour les autres")
assert(effect("player", "walk", 1.08) == "×1.08", "marche")
local vehicles = Progression.branch(Config, "player", "vehicle")
assert(vehicles.shop and #vehicles.costs == 0 and vehicles.icon == Config.Vehicles[Config.VehicleOrder[1]].icon, "les véhicules s'achètent au magasin")
assert(effect("field", "speed", 1.15) == "65 s", "pousse du blé, en secondes")
assert(effect("coop", "speed", 2.8) == "3.6 s", "fournée, en secondes")
assert(effect("player", "sickle", 3) == "3×3", "faucille")
assert(effect("tank", "pipes", 0) == "—" and effect("tank", "pipes", 4) == "4", "tuyaux : parcelles arrosées")
assert(effect("barn", "speed", 1.3) == "×1.3", "marche des porteurs")
assert(effect("field", "output", 300) == "300", "stock")
assert(effect("field", "farmerCan", 3) == "3×3", "largeur de travail du fermier")
assert(Arbre.inCrates("field", "output") and Arbre.inCrates("barn", "capacity") and not Arbre.inCrates("tank", "capacity"), "en caisses")

print("Arbre OK")
