-- Les zones de chargement et de déchargement, les panneaux, les boutons d'achat et les convoyeurs ne débordent ni sur les
-- routes, ni sur les trottoirs, ni sur les chemins, ni les uns sur les autres.
local Config = require("../src/shared/Config")
local Convoyeurs = require("../src/shared/Convoyeurs")
local Plan = require("../src/shared/Plan")
local Progression = require("../src/shared/Progression")

local farm = Config.Farm
for name, building in farm.buildings do
	for _, key in { "input", "output", "fill" } do
		local spot = building[key]
		if spot then
			local size = if key == "output" then Config.Storage.zone else farm.zone
			local halfWidth, halfDepth = size[1] / 2, size[2] / 2
			local where = name .. "." .. key
			local x, z = spot[1], spot[2]
			assert(math.abs(x) - halfWidth >= farm.laneWidth / 2, where .. " sur l'allée goudronnée")
			for _, path in farm.paths do
				assert(math.abs(z - path) >= halfDepth + farm.pathWidth / 2, where .. " sur une allée de terre")
			end
			-- Le panneau d'améliorations reste accessible
			local panel = building.panel
			local reach = Config.Pads.radius - 0.6
			assert(math.abs(x - panel[1]) >= halfWidth + reach or math.abs(z - panel[2]) >= halfDepth + reach, where .. " sur le panneau d'améliorations")
		end
	end
end

-- Rien de ce que le joueur utilise n'est sur une route, un trottoir ou un chemin, que l'allée soit goudronnée ou non. Les
-- cours et les dalles, elles, sont faites pour ça.
local WAYS = { route = true, allee = true, trottoir = true, seuil = true, chemin = true }
local function clearOfWays(name: string, x: number, z: number, halfWidth: number, halfDepth: number)
	for _, paved in { true, false } do
		for _, sol in Plan.ferme(Config, paved) do
			for i = -6, if WAYS[sol.genre] then 6 else -7 do
				for j = -6, 6 do
					local px, pz = x + halfWidth * i / 6, z + halfDepth * j / 6
					assert(not Plan.dans(sol, px, pz, -0.01), `{name} sur : {sol.genre} ({sol.x}, {sol.z})`)
				end
			end
		end
	end
end
for name, building in farm.buildings do
	for _, key in { "input", "output", "fill" } do
		local spot = building[key]
		if spot then
			local size = if key == "output" then Config.Storage.zone else farm.zone
			-- Le bord des sorties peut toucher le trottoir : c'est là qu'on arrive
			clearOfWays(name .. "." .. key, spot[1], spot[2], size[1] / 2 - 1, size[2] / 2 - 1)
		end
	end
	clearOfWays(name .. ".panel", building.panel[1], building.panel[2], Config.Pads.radius, Config.Pads.radius)
end
-- Un bouton d'achat, provisoire et plus petit, peut mordre d'un stud sur le bord irrégulier d'un chemin
local button = 4 * Config.Pads.buttonSize - 1
for name, spot in farm.buttons do
	clearOfWays("bouton " .. name, spot[1], spot[2], button, button)
end
clearOfWays("poteau fléché", farm.signpost[1], farm.signpost[2], 1, 1)

-- Le panneau de graine de chaque parcelle : devant elle, hors des chemins, et sans gêner ce sur quoi on marche
for p in farm.parcels do
	local spot, halfX, halfZ = Plan.panneauGraine(Config, p), farm.seedSign.size[1] / 2, farm.seedSign.size[2] / 2
	clearOfWays("panneau de graine " .. p, spot[1], spot[2], halfX, halfZ)
	for i, parcel in farm.parcels do
		local half = Config.Field.size * farm.tile / 2 + 1.5
		assert(math.abs(parcel[1] - spot[1]) >= half + halfX or math.abs(parcel[2] - spot[2]) >= half + halfZ, `panneau de graine {p} sur la parcelle {i}`)
	end
	local function clear(name: string, at: { number }, x: number, z: number)
		assert(math.abs(at[1] - spot[1]) >= x + halfX or math.abs(at[2] - spot[2]) >= z + halfZ, `panneau de graine {p} sur : {name}`)
	end
	for name, building in farm.buildings do
		clear("panneau, " .. name, building.panel, Config.Pads.radius, Config.Pads.radius)
		if building.output then
			clear("sortie, " .. name, building.output, Config.Storage.zone[1] / 2, Config.Storage.zone[2] / 2)
		end
	end
	for name, at in farm.buttons do
		clear("bouton " .. name, at, button, button)
	end
	for _, key in Config.BeltOrder do
		for _, zone in Convoyeurs.emprises(Config, key) do
			clear(key, { (zone[1] + zone[2]) / 2, (zone[3] + zone[4]) / 2 }, (zone[2] - zone[1]) / 2, (zone[4] - zone[3]) / 2)
		end
	end
	-- Depuis le milieu d'une case, on est trop loin pour que l'invite du panneau s'affiche
	local first = -(Config.Field.size - 1) / 2
	for column = 0, Config.Field.size - 1 do
		local x, z = farm.parcels[p][1] + (first + column) * farm.tile - spot[1], farm.parcels[p][2] + first * farm.tile - spot[2]
		assert(math.sqrt(x * x + z * z) > farm.seedSign.reach, "panneau de graine trop près des cases")
	end
end

-- Les abords du champ : entre les parcelles et la clôture, hors des chemins, sans se toucher
local fieldSide = 0
for _, parcel in farm.parcels do
	fieldSide = math.max(fieldSide, parcel[1] + Config.Field.size * farm.tile / 2 + 1.5) -- cadre de bois compris
end
local edge = farm.edge
for name, spot in edge do
	if name == "fertilizer" then
		assert(#spot.z == #Progression.branch(Config, "field", "speed").costs - 1, "un doseur d'engrais par rang, sauf le dernier")
		for _, z in spot.z do
			clearOfWays("doseur d'engrais", spot.x, z, 1, 1)
			assert(spot.x - 1 >= fieldSide - 0.2, "doseur d'engrais dans la parcelle")
		end
		continue
	end
	local x, z, halfX, halfZ = spot[1], spot[2], spot[4] / 2, spot[3] / 2
	clearOfWays("abords, " .. name, x, z, halfX, halfZ)
	assert(x - halfX >= fieldSide and x + halfX <= Config.Map.farmSides[2] - 1, "abords mal placés : " .. name)
	for other, at in edge do
		if other ~= name and other ~= "fertilizer" then
			assert(math.abs(at[2] - z) >= halfZ + at[3] / 2, `abords qui se touchent : {name}, {other}`)
		end
	end
	for _, spotZ in edge.fertilizer.z do
		assert(math.abs(spotZ - z) >= halfZ or x - halfX >= edge.fertilizer.x + 1, "doseur d'engrais contre : " .. name)
	end
end

-- Le fond de la ferme, son verger et sa mare : dans la clôture, hors des chemins, rien qui se touche
local rest = farm.rest
local function reach(spot: { number }): (number, number) -- demi-largeur et demi-profondeur, une fois tourné
	local c, s = math.abs(math.cos(math.rad(spot[5]))), math.abs(math.sin(math.rad(spot[5])))
	return (c * spot[3] + s * spot[4]) / 2, (s * spot[3] + c * spot[4]) / 2
end
for name, spot in rest.spots do
	local halfX, halfZ = reach(spot)
	clearOfWays("fond, " .. name, spot[1], spot[2], halfX, halfZ)
	assert(spot[1] + halfX < Config.Map.farmSides[2] - 1 and spot[2] + halfZ < Config.Map.farmDepth / 2 - 1, "dans la clôture : " .. name)
	for other, at in rest.spots do
		local otherX, otherZ = reach(at)
		if other ~= name and name == "pond" then
			-- La mare est ovale : c'est sa berge qui compte
			local pond = Config.Wildlife.ducks.pond
			local dx, dz = math.max(math.abs(at[1] - spot[1]) - otherX, 0), math.max(math.abs(at[2] - spot[2]) - otherZ, 0)
			assert((dx / (pond[1] * 1.22)) ^ 2 + (dz / (pond[2] * 1.22)) ^ 2 > 1, "dans la mare : " .. other)
		elseif other ~= name and other ~= "pond" then
			assert(math.abs(at[1] - spot[1]) >= halfX + otherX or math.abs(at[2] - spot[2]) >= halfZ + otherZ, `fond, se touchent : {name}, {other}`)
		end
	end
	for _, tree in rest.trees do
		assert(name == "picking" or math.abs(tree[1] - spot[1]) >= halfX + 1.5 or math.abs(tree[2] - spot[2]) >= halfZ + 1.5, "un arbre dans : " .. name)
	end
end
for i, tree in rest.trees do
	clearOfWays("arbre du verger", tree[1], tree[2], 1.5, 1.5)
	for j, other in rest.trees do
		assert(i == j or math.abs(tree[1] - other[1]) + math.abs(tree[2] - other[2]) > 9, "deux arbres l'un dans l'autre")
	end
end

-- L'étal : dans la clôture, hors des chemins, des parcelles et de ce sur quoi on marche pour acheter ou améliorer
local stall = farm.stall
local stallX, stallZ = stall.size[1] / 2, stall.size[2] / 2
clearOfWays("étal", stall.at[1], stall.at[2], stallX, stallZ)
assert(stall.at[2] - stallZ >= -Config.Map.farmDepth / 2 + 2, "étal dans la clôture")
for _, parcel in farm.parcels do
	local half = Config.Field.size * farm.tile / 2 + 1.5
	assert(math.abs(parcel[1] - stall.at[1]) >= stallX + half or math.abs(parcel[2] - stall.at[2]) >= stallZ + half, "étal sur une parcelle")
end
for name, spot in farm.buttons do
	assert(math.abs(spot[1] - stall.at[1]) >= stallX + 3 or math.abs(spot[2] - stall.at[2]) >= stallZ + 3, "étal contre le bouton : " .. name)
	local gap = math.sqrt((spot[1] - farm.buttons.stall[1]) ^ 2 + (spot[2] - farm.buttons.stall[2]) ^ 2)
	assert(name == "stall" or gap > 2 * Config.Pads.radius, "deux boutons au même endroit : " .. name)
end

-- Le panneau de l'usine et les voyants : pareil, et sur rien de ce qui sert
local factory = farm.factory
clearOfWays("panneau de l'usine", factory.at[1], factory.at[2], factory.size[1] / 2, factory.size[2] / 2)
local poses = { ["panneau de l'usine"] = { factory.at[1], factory.at[2], factory.size[1] / 2, factory.size[2] / 2 } }
for key, spot in farm.lights do
	clearOfWays("voyant " .. key, spot[1], spot[2], 0.6, 0.6)
	poses["voyant " .. key] = { spot[1], spot[2], 0.6, 0.6 }
end
for name, spot in poses do
	local function clear(other: string, at: { number }, halfX: number, halfZ: number)
		assert(math.abs(at[1] - spot[1]) >= halfX + spot[3] or math.abs(at[2] - spot[2]) >= halfZ + spot[4], `{name} sur : {other}`)
	end
	for key, building in farm.buildings do
		clear("panneau " .. key, building.panel, Config.Pads.radius - 0.6, Config.Pads.radius - 0.6)
		for _, place in { "input", "output", "fill" } do
			local size = if place == "output" then Config.Storage.zone else farm.zone
			if building[place] then
				clear(key .. "." .. place, building[place], size[1] / 2, size[2] / 2)
			end
		end
	end
	for key, at in farm.buttons do
		clear("bouton " .. key, at, Config.Pads.radius * Config.Pads.buttonSize, Config.Pads.radius * Config.Pads.buttonSize)
	end
	for _, key in Config.BeltOrder do
		for _, zone in Convoyeurs.emprises(Config, key) do
			clear(key, { (zone[1] + zone[2]) / 2, (zone[3] + zone[4]) / 2 }, (zone[2] - zone[1]) / 2, (zone[4] - zone[3]) / 2)
		end
	end
end

-- Le garage : chaque véhicule tient dans chacune des deux places, dans les deux sens, sans toucher la borne ni la cour
local garage = farm.garage
clearOfWays("garage", garage.at[1], garage.at[2], garage.size[1] / 2, garage.size[2] / 2)
local left, right = garage.at[1] - garage.size[1] / 2, garage.at[1] + garage.size[1] / 2
local front, back = garage.at[2] - garage.size[2] / 2, garage.at[2] + garage.size[2] / 2
assert(math.abs(front - (farm.garageRoad.court[2] + farm.garageRoad.court[4] / 2)) < 0.01, "le garage touche sa cour")
for key, building in farm.buildings do
	local span = 8 * building.scale
	assert(key == "field" or building.at[1] - span > right or building.at[2] - span > back, "garage contre : " .. key)
end
for name in garage.places do
	for _, kind in Config.VehicleOrder do
		local width, ahead, behind = table.unpack(Config.Vehicles[kind].size)
		for _, inward in { false, true } do
			local spot = Plan.garee(Config, name, kind, inward)
			local nose, tail = if inward then behind else ahead, if inward then ahead else behind
			local where = `{kind} garé ({name}, {if inward then "nez au fond" else "nez vers la sortie"})`
			assert(spot[1] - width / 2 > left + 1 and spot[1] + width / 2 < right - 1, where .. " : trop large")
			assert(spot[2] - nose > front + 1 and spot[2] + tail < back - 0.1, where .. " : trop long")
			assert(math.abs(spot[1] - garage.kiosk[1]) > width / 2 + 3, where .. " : contre la borne")
		end
	end
end
assert(Plan.auGarage(Config, garage.at[1], garage.at[2]) and Plan.auGarage(Config, garage.at[1], farm.garageRoad.court[2]) and not Plan.auGarage(Config, 0, garage.at[2]), "dans le garage ou sa cour")

-- Le panneau du personnage : entre la route du garage et la clôture, sans les toucher
local character, pad = farm.character, 4
clearOfWays("panneau du personnage", character[1], character[2], pad, pad)
assert(character[2] - pad >= -Config.Map.farmDepth / 2 + 1, "panneau du personnage dans la clôture")
assert(math.abs(character[1] - farm.buildings.tank.at[1]) < 1, "face au réservoir")

-- Acheter un bâtiment ne doit pas refermer ses murs ou sa clôture sur le joueur : leur face avant est à 8 studs
-- du centre, pour un modèle de taille 1
for key, building in farm.buildings do
	local spot = (farm.buttons :: any)[key]
	if spot then
		assert(math.abs(spot[2] - building.at[2]) >= 8 * building.scale + Config.Pads.radius, "bouton d'achat trop près : " .. key)
		assert(math.abs(spot[2] - building.panel[2]) > 2 * Config.Pads.radius or math.abs(spot[1] - building.panel[1]) > 2 * Config.Pads.radius, "bouton d'achat sur le panneau : " .. key)
	end
end

-- Les convoyeurs évitent parcelles, panneaux d'améliorations, boutons d'achat et places des employés. Leurs bouts touchent
-- les zones, sans mordre dessus
local plot = Config.Field.size * farm.tile / 2 + 1.5 -- cadre de bois compris
for _, key in Config.BeltOrder do
	for _, zone in Convoyeurs.emprises(Config, key) do
		local function clear(name: string, spot: { number }, halfWidth: number, halfDepth: number)
			local x, z = spot[1], spot[2]
			assert(x + halfWidth <= zone[1] or x - halfWidth >= zone[2] or z + halfDepth <= zone[3] or z - halfDepth >= zone[4], `{key} sur : {name}`)
		end
		for name, building in farm.buildings do
			clear("panneau, " .. name, building.panel, Config.Pads.radius - 0.6, Config.Pads.radius - 0.6)
			for _, place in { "input", "output", "fill" } do
				local size = if place == "output" then Config.Storage.zone else farm.zone
				if building[place] then
					clear(name .. "." .. place, building[place], size[1] / 2 - 0.35, size[2] / 2 - 0.35)
				end
			end
		end
		for name, spot in farm.buttons do
			clear("bouton " .. name, spot, Config.Pads.radius * Config.Pads.buttonSize, Config.Pads.radius * Config.Pads.buttonSize)
		end
		for i, parcel in farm.parcels do
			clear("parcelle " .. i, parcel, plot, plot)
		end
		for name, spots in farm.staff do
			for _, place in { "home", "feed", "collect" } do
				clear(`place de l'employé, {name}.{place}`, spots[place], 1, 1)
			end
		end
	end
end

print("Zones OK")
