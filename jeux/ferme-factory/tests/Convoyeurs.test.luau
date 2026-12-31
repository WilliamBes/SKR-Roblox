local Caisses = require("../src/shared/Caisses")
local Config = require("../src/shared/Config")
local Convoyeurs = require("../src/shared/Convoyeurs")
local Donnees = require("../src/shared/Donnees")
local Plan = require("../src/shared/Plan")
local Trajets = require("../src/shared/Trajets")

local data = Donnees.new(Config)
data.owned.mill = true
data.output.field = { wheat = { 20, 5, 0 } }
assert(Convoyeurs.move(Config, data, "beltMill", 1) == 0, "pas acheté : rien ne bouge")
data.owned.beltMill = true
assert(Convoyeurs.move(Config, data, "beltMill", 1) == 2, "deux blés par seconde")
assert(Caisses.count(data.output.field) == 23 and Caisses.count(data.input.mill, "wheat") == 2, "de la sortie à l'entrée")
assert(Convoyeurs.move(Config, data, "beltMill", 0.25) == 0 and Convoyeurs.move(Config, data, "beltMill", 0.25) == 1, "les fractions s'additionnent")
assert(Convoyeurs.move(Config, data, "beltMill", 1000) == 22, "jusqu'au dernier")
assert(data.input.mill.wheat[2] == 5, "les raretés suivent")
assert(Convoyeurs.move(Config, data, "beltMill", 1000) == 0, "plus rien")
data.output.field = { wheat = { 0, 3, 0 } }
assert(select(2, Convoyeurs.move(Config, data, "beltMill", 1)) == 2, "la rareté portée")
data.output.field = { wheat = { 1000, 0, 0 } }
assert(Convoyeurs.move(Config, data, "beltMill", 1) <= 3, "l'attente ne s'accumule pas")
Convoyeurs.move(Config, data, "beltMill", 10000)
assert(Caisses.count(data.input.mill) == 150, "arrêt quand l'entrée est pleine")

-- Ce qu'on voit dessus : tout avance avec le tapis, et reste en place quand il s'arrête
local gap, speed = Config.BeltLook.gap, Config.BeltLook.speed
assert(Convoyeurs.avance(100, 10, true, 12, speed) == 100 + 2 * speed, "il avance")
assert(Convoyeurs.avance(100, 10, false, 99, speed) == 100 and Convoyeurs.avance(100, 10, true, 9, speed) == 100, "il attend")
local newest, oldest = Convoyeurs.poses(0, 70, gap)
assert(newest == 0 and oldest == 0, "à peine posé : un seul objet, au départ")
newest, oldest = Convoyeurs.poses(3 * gap + 1, 70, gap)
assert(newest == 3 and oldest == 0, "il se remplit peu à peu")
for step = 0, 400 do
	local way = 70 + step * 0.37
	newest, oldest = Convoyeurs.poses(way, 70, gap)
	assert(way - oldest * gap <= 70 and way - (oldest - 1) * gap > 70, "le plus ancien arrive au bout")
	assert(way - newest * gap >= 0 and way - newest * gap < gap, "le dernier vient de partir")
end

-- Les traversées : assez haut au-dessus d'un chemin pour le plus haut des véhicules chargés, sous terre dès que c'est une
-- route, un trottoir ou l'allée, goudronnée ou pas
local look, ground = Config.BeltLook, Config.Ground
local gabarit = Convoyeurs.gabarit(Config)
for kind, vehicle in Config.Vehicles do
	assert(vehicle.hover or vehicle.size[4] <= gabarit, "plus haut que les ponts : " .. kind)
end
local half = look.width / 2 + 0.35
for _, key in Config.BeltOrder do
	local trace = Convoyeurs.trace(Config, key)
	local crossed = {}
	for distance = 0, trace.length, 0.25 do
		local at, sens = Convoyeurs.lieu(trace, distance)
		assert(math.abs(sens[2]) < math.sin(math.rad(31)), key .. " : pente trop raide")
		for _, paved in { true, false } do
			for _, sol in Plan.ferme(Config, paved) do
				local over = false
				for _, side in { -half, 0, half } do
					over = over or Plan.dans(sol, at[1] - sens[3] * side, at[3] + sens[1] * side)
				end
				if over and sol.genre == "chemin" then
					assert(at[2] < look.under + 0.05 or at[2] - look.beam - ground.path >= gabarit + look.margin - 0.02, `{key} : trop bas au-dessus d'un chemin ({at[1]}, {at[3]})`)
					crossed.chemin = true
				elseif over and string.sub(sol.genre, 1, 4) ~= "cour" then
					assert(at[2] < look.under + 0.05, `{key} : sur {sol.genre} ({at[1]}, {at[3]})`)
					crossed.route = true
				end
			end
		end
	end
	-- Le lait reste derrière les bâtiments
	assert(crossed.chemin == (key ~= "beltMilk" or nil), key .. " traverse un chemin")
	assert(crossed.route == (Config.Belts[key].item == "wheat" or nil), key .. " : seul le blé traverse l'allée")
	-- Ses ponts tiennent debout, sans appui dans un chemin
	local appuis = Convoyeurs.appuis(Config, key)
	local raised = false
	for distance = 0, trace.length do
		raised = raised or Convoyeurs.lieu(trace, distance)[2] > look.legs + 1
	end
	assert(#appuis >= (if raised then 1 else 0) and (raised or #appuis == 0), key .. " : des appuis")
	for _, spot in appuis do
		for _, sol in Plan.ferme(Config, true) do
			assert(string.sub(sol.genre, 1, 4) == "cour" or not Plan.dans(sol, spot.x, spot.z, 0.5), key .. " : appui dans : " .. sol.genre)
		end
	end
	assert(#Convoyeurs.moteurs(Config, key) == #Config.Belts[key].motors, key .. " : un moteur par montée")
end
assert(#Convoyeurs.trous(Config, "beltMill") == 2, "une tranchée de chaque côté de l'allée")
assert(#Convoyeurs.trous(Config, "beltCoop") == 2 and #Convoyeurs.trous(Config) == 8 and #Convoyeurs.trous(Config, "beltMilk") == 0, "deux par tunnel")

-- L'aiguillage : sur une plateforme à plat, la dérivation part vers la droite, dans l'axe du tapis qu'elle quitte
local fourche = Convoyeurs.fourche(Config, "beltBranch") :: Convoyeurs.Fourche
assert(Convoyeurs.fourche(Config, "beltFlour") == nil and Convoyeurs.derivation(Config, "beltFlour") == "beltBranch" and Convoyeurs.derivation(Config, "beltMill") == nil, "une seule dérivation")
do
	local tronc, branche = Convoyeurs.trace(Config, fourche.on), Convoyeurs.trace(Config, "beltBranch")
	local haut = Convoyeurs.niveaux(Config).haut
	for distance = fourche.depart, fourche.suite, 0.1 do
		local at, sens = Convoyeurs.lieu(tronc, distance)
		assert(math.abs(at[2] - haut) < 0.03 and math.abs(sens[2]) < 0.05, "la plateforme est à plat")
	end
	local a, ways = Convoyeurs.lieu(tronc, fourche.depart)
	local b, away = Convoyeurs.lieu(branche, 0)
	assert((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2 < 0.01 and ways[1] * away[1] + ways[3] * away[3] > 0.999, "le même endroit, le même sens")
	local at, sens = Convoyeurs.lieu(branche, fourche.bord)
	local axe, along = Convoyeurs.lieu(tronc, fourche.milieu)
	assert(math.abs(sens[1] * along[1] + sens[3] * along[3]) < 0.02 and along[1] * sens[3] - along[3] * sens[1] > 0.99, "à droite, d'équerre")
	assert(math.abs((at[1] - axe[1]) * along[1] + (at[3] - axe[3]) * along[3]) < 0.05, "dans l'axe de l'aiguillage")
	assert(fourche.choix > 0 and fourche.choix < fourche.depart and fourche.depart < fourche.milieu and fourche.milieu < fourche.suite, "dans l'ordre")
end

-- Deux tapis ne se touchent pas, sauf la dérivation à son départ
for i, key in Config.BeltOrder do
	for j = i + 1, #Config.BeltOrder do
		local other = Config.BeltOrder[j]
		local a, b = Convoyeurs.trace(Config, key), Convoyeurs.trace(Config, other)
		for from = 0, a.length, 0.5 do
			for to = if other == "beltBranch" and key == "beltFlour" then fourche.bord + 1 else 0, b.length, 0.5 do
				local p, q = Convoyeurs.lieu(a, from), Convoyeurs.lieu(b, to)
				assert(math.abs(p[2] - q[2]) > 2.5 or (p[1] - q[1]) ^ 2 + (p[3] - q[3]) ^ 2 > (look.width + 0.7) ^ 2, `{key} dans {other} ({p[1]}, {p[3]})`)
			end
		end
	end
end

-- La farine se partage : abondante, chacun à son débit ; rare, selon les parts du joueur, et personne n'en manque tout à fait
local shared = Donnees.new(Config)
for _, name in { "mill", "bakery", "pastry", "dairy", "barn", "beltFlour", "beltBranch" } do
	shared.owned[name] = true
end
local function run(seconds: number, perSecond: number): (number, number)
	shared.input, shared.progress = {}, {}
	for _ = 1, seconds do
		Caisses.add(shared.output.mill, "flour", 1, perSecond)
		Convoyeurs.move(Config, shared, "beltFlour", 1)
		Convoyeurs.move(Config, shared, "beltBranch", 1)
	end
	return Caisses.count(shared.input.bakery or {}, "flour"), Caisses.count(shared.input.pastry or {}, "flour")
end
shared.output.mill = { flour = { 5000, 0, 0 } }
local bread, cake = run(60, 0)
assert(bread == 60 and cake == 60, "abondante : chacun son débit")
shared.output.mill = { flour = { 0, 0, 0 } }
bread, cake = run(90, 1)
assert(math.abs(bread - 90 * 45 / 70) <= 3 and math.abs(cake - 90 * 25 / 70) <= 3, `rare : selon les parts ({bread}, {cake})`)
shared.flows = { mill = { bakery = 0, pastry = 100, barn = 0 } }
shared.output.mill = { flour = { 0, 0, 0 } }
bread, cake = run(90, 1)
assert(bread >= 90 * Config.BeltShare.least - 3 and cake > bread, "la boulangerie garde son quart")
shared.owned.beltBranch = nil
shared.output.mill = { flour = { 0, 0, 0 } }
bread, cake = run(60, 1)
assert(bread == 60 and cake == 0, "sans dérivation : tout à la boulangerie")
shared.owned.beltBranch = true
shared.output.mill = { flour = { 0, 0, 0 } }
shared.input = { bakery = { flour = { 100, 0, 0 } } }
shared.progress = {}
for _ = 1, 30 do
	Caisses.add(shared.output.mill, "flour", 1, 1)
	Convoyeurs.move(Config, shared, "beltFlour", 1)
	Convoyeurs.move(Config, shared, "beltBranch", 1)
end
assert(Caisses.count(shared.input.pastry, "flour") >= 29, "la boulangerie pleine laisse tout à l'autre")

-- Aucun employé à pied ne se cogne dans un convoyeur
local zones = {}
for _, key in Config.BeltOrder do
	for _, zone in Convoyeurs.emprises(Config, key) do
		table.insert(zones, zone)
	end
end
local function walk(name: string, paved: boolean, from: { number }, to: { number })
	local points = Trajets.marche(Config, paved, from, to)
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local n = math.max(1, math.ceil(math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2) * 2))
		for k = 0, n do
			local x, z = a[1] + (b[1] - a[1]) * k / n, a[3] + (b[3] - a[3]) * k / n
			for _, zone in zones do
				assert(x < zone[1] - 0.4 or x > zone[2] + 0.4 or z < zone[3] - 0.4 or z > zone[4] + 0.4, `{name} : dans un convoyeur ({x}, {z})`)
			end
		end
	end
end
local farm = Config.Farm
for _, paved in { true, false } do
	for key, spots in farm.staff do
		for errand, source in spots.from do
			walk(`{key} va chercher {errand}`, paved, spots.collect, source)
			walk(`{key} rapporte {errand}`, paved, source, spots.feed)
		end
		walk(`{key} ramasse`, paved, spots.feed, spots.collect)
		walk(`{key} rentre`, paved, spots.collect, spots.home)
	end
	for source, take in farm.porter.take do
		for dest, drop in farm.porter.drop do
			walk(`porteur, {source} vers {dest}`, paved, take, drop)
			walk(`porteur, {dest} vers {source}`, paved, drop, take)
		end
	end
	for i, home in farm.porter.homes do
		walk(`porteur {i} rentre`, paved, farm.porter.drop.barn, home)
	end
end

-- Une réserve qui déborde (le joueur en a remis une plus petite) : le tapis attend, l'autre continue
do
	local pleine = Donnees.new(Config)
	for _, key in { "mill", "bakery", "pastry", "beltFlour", "beltBranch" } do
		pleine.owned[key] = true
	end
	pleine.output.mill = { flour = { 50, 0, 0 } }
	pleine.input.pastry = { flour = { 5000, 0, 0 } }
	assert(Convoyeurs.move(Config, pleine, "beltBranch", 1) == 0 and pleine.output.mill.flour[1] == 50, "réserve trop pleine : rien ne bouge")
	assert(Convoyeurs.move(Config, pleine, "beltFlour", 1) > 0, "la boulangerie est servie")
end

print("Convoyeurs OK")
