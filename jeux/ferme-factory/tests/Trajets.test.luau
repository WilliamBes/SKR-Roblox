-- Les trajets des employés : par les trottoirs et les chemins à pied, par la route au volant, sans jamais couper à travers
-- un bâtiment, une parcelle ou la fontaine.
local Config = require("../src/shared/Config")
local Garage = require("../src/shared/Garage")
local Plan = require("../src/shared/Plan")
local Trajets = require("../src/shared/Trajets")

local farm, map = Config.Farm, Config.Map
local lane = farm.laneWidth / 2
local front = -map.farmDepth / 2

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 0.011
end

-- Points tous les quarts de stud, avec le cap de chacun
local function sample(points: { Trajets.Point }): { { number } }
	local list = {}
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local n = math.max(1, math.ceil(math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2) * 4))
		for k = 0, n - 1 do
			table.insert(list, { a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n, a[3] + (b[3] - a[3]) * k / n })
		end
	end
	return list
end

-- Un piéton : jamais dans un bâtiment ni dans une parcelle ; sur la chaussée, seulement pour traverser en face d'un chemin
local parcel = Config.Field.size * farm.tile / 2
local function checkWalk(name: string, points: { Trajets.Point }, paved: boolean, from: { number }, to: { number })
	local first, last = points[1], points[#points]
	assert(near(first[1], from[1]) and near(first[3], from[2]), name .. " : part de sa place")
	assert(near(last[1], to[1]) and near(last[3], to[2]), name .. " : arrive au bon endroit")
	for _, p in sample(points) do
		local x, z = p[1], p[3]
		for _, spot in farm.parcels do
			assert(math.abs(x - spot[1]) > parcel or math.abs(z - spot[2]) > parcel, `{name} : à travers champ ({x}, {z})`)
		end
		for key, building in farm.buildings do
			local half = 6 * building.scale
			assert(key == "field" or math.abs(x - building.at[1]) > half or math.abs(z - building.at[2]) > half, `{name} : dans {key} ({x}, {z})`)
		end
		if paved and math.abs(x) < lane - 0.3 then
			local crossing = false
			for _, path in farm.paths do
				crossing = crossing or math.abs(z - path) < farm.pathWidth / 2 + 0.5
			end
			assert(crossing, `{name} : au milieu de la route ({x}, {z})`)
		end
	end
end

for _, paved in { true, false } do
	for key, spots in farm.staff do
		for errand, source in spots.from do
			checkWalk(`{key} va chercher {errand}`, Trajets.marche(Config, paved, spots.collect, source), paved, spots.collect, source)
			checkWalk(`{key} rapporte {errand}`, Trajets.marche(Config, paved, source, spots.feed), paved, source, spots.feed)
		end
		checkWalk(`{key} ramasse`, Trajets.marche(Config, paved, spots.feed, spots.collect), paved, spots.feed, spots.collect)
		checkWalk(`{key} rentre`, Trajets.marche(Config, paved, spots.collect, spots.home), paved, spots.collect, spots.home)
	end
	local porter = farm.porter
	for source, take in porter.take do
		for dest, drop in porter.drop do
			checkWalk(`porteur, {source} vers {dest}`, Trajets.marche(Config, paved, take, drop), paved, take, drop)
			checkWalk(`porteur, {dest} vers {source}`, Trajets.marche(Config, paved, drop, take), paved, drop, take)
		end
	end
	for i, home in porter.homes do
		checkWalk(`porteur {i} rentre`, Trajets.marche(Config, paved, porter.drop.barn, home), paved, porter.drop.barn, home)
	end
end
-- Sur place : un seul point, pas de trajet
assert(#Trajets.marche(Config, true, farm.staff.coop.home, farm.staff.coop.home) == 1, "déjà arrivé")

-- Le livreur : sur la route, la cour ou la boucle de chargement, hors de la fontaine, sans virage brusque
local roads = { route = true, allee = true, seuil = true, chemin = true, cour = true, place = true, garage = true }
local flight = Config.Workers.courier.flight
local kinds = {}
for _, kind in Config.VehicleOrder do
	if Garage.fits(Config, "courier", kind) then
		table.insert(kinds, kind)
	end
end
for index = 1, 4 do
	local stop = Trajets.arret(Config, index)
	assert(stop > 0 and stop < 360, "un arrêt sur le rond-point")
	for i = 1, 2 * #kinds do
		local kind, paved = kinds[(i + 1) // 2], i % 2 == 0
		for _, way in { { "home", "load" }, { "load", "sell" }, { "sell", "load" }, { "sell", "home" }, { "load", "home" }, { "home", "sell" } } do
			local name = `livreur {index} en {kind}, {way[1]} vers {way[2]}`
			local points = Trajets.livreur(Config, paved, way[1], way[2], stop, kind)
			local first, last = points[1], points[#points]
			for n, end_ in { first, last } do
				local place = if way[n] == "home" then Plan.garee(Config, "courier", kind) else farm.courier[way[n]]
				assert(not place or (near(end_[1], place[1]) and near(end_[3], place[2])), name .. " : d'un lieu à l'autre")
				local high = if Config.Vehicles[kind].hover then flight[way[n]] else 0
				assert(end_[2] >= high and end_[2] < high + 1, `{name} : à {end_[2]} studs du sol`)
			end
			for _, p in sample(points) do
				local x, z = p[1], p[3]
				assert(math.sqrt(x * x + (z + map.farmDistance) ^ 2) > map.circle[1] - 0.5, name .. " : dans la fontaine")
				if Config.Vehicles[kind].hover and math.abs(z - front) < 12 then
					assert(p[2] > 18, `{name} : dans le portail`)
				end
				if z < front and z > -map.farmDistance + map.plaza / 2 then
					assert(math.abs(x) < lane, `{name} : hors de la rue ({x}, {z})`)
				elseif z >= front then
					local ok = false
					for _, sol in Plan.ferme(Config, paved) do
						ok = ok or (roads[sol.genre] and Plan.dans(sol, x, z))
					end
					assert(ok, `{name} : hors de la route ({x}, {z})`)
				end
			end
			-- Relu comme le font les appareils : le cap tourne doucement, sauf au changement de marche
			local read = assert(Trajets.lire(Config, Trajets.ecrire(100, 20, 1.2, points)), "relu")
			local before
			for tick = 0, 400 do
				local _, _, _, cap, _, back, moving = Trajets.place(Config, read, 100 + tick / 20)
				if before and before[2] == back then
					local turn = (cap - before[1] + math.pi) % (2 * math.pi) - math.pi
					assert(math.abs(turn) < 0.45, `{name} : virage brusque`)
				end
				assert(moving == (tick < 400), name .. " : roule jusqu'à l'arrivée")
				before = { cap, back }
			end
		end
	end
end
-- Il se gare en marche arrière, le nez vers la sortie
local parked = Trajets.livreur(Config, true, "sell", "home", Trajets.arret(Config, 1), "bike")
assert(parked[#parked][4] == "r" and parked[1][4] ~= "r", "rentre en marche arrière")
assert(Trajets.longueur(Config, parked) > 0, "une longueur")

-- Le fermier passe d'une parcelle à l'autre à la hauteur des champs
local across = Trajets.libre(Config, true, { { 40, -100 }, { 40, -75 }, { 80, -75 }, { 80, -50 } }, 0.3)
assert(across[1][2] == 0.3 and across[#across][2] == 0.3 and across[#across][1] == 80, "d'un champ à l'autre")

-- Le temps : départ et arrivée en douceur, à l'heure dite
local line = assert(Trajets.lire(Config, Trajets.ecrire(10, 4, 1, { { 0, 0, 0 }, { 0, 0, -30 } })), "relu")
local function at(t: number): number
	return -select(3, Trajets.place(Config, line, 10 + t))
end
assert(at(-1) == 0 and at(0) == 0 and near(at(4), 30) and near(at(9), 30), "à l'heure")
assert(near(at(2), 15) and at(0.5) < 30 / 8 and 30 - at(3.5) < 30 / 8, "élan et freinage")
for i = 1, 40 do
	assert(at(i / 10) >= at((i - 1) / 10), "toujours vers l'avant")
end
local _, _, _, cap = Trajets.place(Config, line, 12)
assert(math.abs(cap) < 1e-6, "nez vers -Z")
local reverse = assert(Trajets.lire(Config, Trajets.ecrire(0, 4, 0, { { 0, 0, 0 }, { 0, 0, 30, "r" } })), "relu")
local _, _, z, nose, _, back = Trajets.place(Config, reverse, 2)
assert(near(z, 15) and math.abs(nose) < 1e-6 and back, "à reculons, le nez du même côté")
assert(Trajets.longueur(Config, { { 0, 0, 0 }, { 0, 0, 10, "r" } }) == 10 * Config.Paths.reverse, "une marche arrière prend plus de temps")
assert(Trajets.lire(Config, "") == nil, "pas de trajet")
-- Sur l'asphalte, un véhicule va plus vite ; à pied, rien ne change
local mixed = { { 0, 0, 0 }, { 0, 0, -10, "a" }, { 0, 0, -20 } }
assert(near(Trajets.longueur(Config, mixed), 10 / Config.Asphalt + 10), "l'asphalte se parcourt plus vite")
local ride = assert(Trajets.lire(Config, Trajets.ecrire(0, 1, 0, mixed)), "relu")
local _, _, half = Trajets.place(Config, ride, 1 / (1 + Config.Asphalt))
assert(near(half, -10), "le livreur aussi le voit")
local function paces(points: { Trajets.Point }): { [string]: number }
	local seen: { [string]: number } = {}
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local pace = b[4] or "sol"
		seen[pace] = (seen[pace] or 0) + math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2)
	end
	return seen
end
local trip = paces(Trajets.livreur(Config, true, "load", "sell", Trajets.arret(Config, 1), "truck"))
assert(trip.a > 100 and trip.sol > 5, "de l'asphalte, puis les pavés de la place")
assert(paces(Trajets.livreur(Config, false, "load", "sell", Trajets.arret(Config, 1), "truck")).a < trip.a, "moins d'asphalte quand l'allée est en terre")
assert(paces(Trajets.marche(Config, true, farm.porter.take.field, farm.porter.drop.barn)).a == nil, "à pied, pas de bonus")

-- Le fermier passe à côté des panneaux de graine, sans autre détour
local signe = Plan.panneauGraine(Config, 3)
local tout = { { signe[1] + 1, -100 }, { signe[1] + 1, -75 }, { signe[1] + 1, -30 } }
local evite = Trajets.contourner(Config, tout)
assert(#evite == 4 and evite[1] == tout[1] and evite[4] == tout[3] and evite[2] == tout[2], "un seul détour, au bon endroit")
assert(near(evite[3][2], signe[2]) and near(math.abs(evite[3][1] - signe[1]), farm.seedSign.size[1] / 2 + 1) and evite[3][1] > signe[1], "du côté le plus court")
local libre = { { 40, -100 }, { 40, -75 }, { 40, -30 } }
assert(#Trajets.contourner(Config, libre) == 3, "rien à éviter")

print("Trajets OK")
