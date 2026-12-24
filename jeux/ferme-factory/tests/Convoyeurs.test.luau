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
	assert(crossed.chemin, key .. " passe au-dessus d'un chemin")
	assert(crossed.route == (key == "beltMill" or nil), "seul le blé traverse l'allée")
	-- Ses ponts tiennent debout, sans appui dans un chemin
	local appuis = Convoyeurs.appuis(Config, key)
	assert(#appuis >= 4, key .. " : des appuis")
	for _, spot in appuis do
		for _, sol in Plan.ferme(Config, true) do
			assert(string.sub(sol.genre, 1, 4) == "cour" or not Plan.dans(sol, spot.x, spot.z, 0.5), key .. " : appui dans : " .. sol.genre)
		end
	end
	assert(#Convoyeurs.moteurs(Config, key) == #Config.Belts[key].motors, key .. " : un moteur par montée")
end
assert(#Convoyeurs.trous(Config) == 2, "une tranchée de chaque côté de l'allée")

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

print("Convoyeurs OK")
