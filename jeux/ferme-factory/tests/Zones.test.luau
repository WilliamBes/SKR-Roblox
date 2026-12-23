-- Les zones de chargement et de déchargement, les panneaux, les boutons d'achat et les convoyeurs ne débordent ni sur les
-- routes, ni sur les trottoirs, ni sur les chemins, ni les uns sur les autres.
local Config = require("../src/shared/Config")
local Plan = require("../src/shared/Plan")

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
clearOfWays("véhicule garé", farm.vehicleSpot[1], farm.vehicleSpot[2], 5, 2.4)

-- Le panneau du personnage : entre la route du garage et la clôture, sans les toucher
local character, pad = farm.character, 4
clearOfWays("panneau du personnage", character[1], character[2], pad, pad)
assert(character[2] - pad >= -Config.Map.farmDepth / 2 + 1, "panneau du personnage dans la clôture")
assert(math.abs(character[1] - farm.buildings.tank.at[1]) < 1, "face au réservoir")

-- Acheter un bâtiment ne doit pas refermer ses murs ou sa clôture sur le joueur : leur face avant est à 8 studs
-- du centre, pour un modèle de taille 1
for key, building in farm.buildings do
	local button = (farm.buttons :: any)[key]
	if button then
		assert(math.abs(button[2] - building.at[2]) >= 8 * building.scale + Config.Pads.radius, "bouton d'achat trop près : " .. key)
		assert(math.abs(button[2] - building.panel[2]) > 2 * Config.Pads.radius or math.abs(button[1] - building.panel[1]) > 2 * Config.Pads.radius, "bouton d'achat sur le panneau : " .. key)
	end
end

-- Les convoyeurs, larges de Config.BeltLook, évitent panneaux d'améliorations et parcelles
local half = Config.BeltLook.width / 2 + 0.4
for key, belt in Config.Belts do
	for i = 1, #belt.path - 1 do
		local a, b = belt.path[i], belt.path[i + 1]
		assert(a[1] == b[1] or a[2] == b[2], "tronçon de travers : " .. key)
		local left, right = math.min(a[1], b[1]) - half, math.max(a[1], b[1]) + half
		local front, back = math.min(a[2], b[2]) - half, math.max(a[2], b[2]) + half
		local function clear(spot: { number }, reach: number): boolean
			return spot[1] + reach <= left or spot[1] - reach >= right or spot[2] + reach <= front or spot[2] - reach >= back
		end
		for name, building in farm.buildings do
			assert(clear(building.panel, Config.Pads.radius - 0.6), key .. " sur le panneau de " .. name)
		end
		for _, parcel in farm.parcels do
			assert(clear(parcel, Config.Field.size * farm.tile / 2), key .. " sur une parcelle")
		end
	end
end

print("Zones OK")
