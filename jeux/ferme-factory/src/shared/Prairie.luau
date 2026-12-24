-- Où l'herbe d'une ferme est libre : ni route, ni trottoir, ni chemin, ni parcelle, ni bâtiment, ni abords du champ, ni
-- zone au sol, ni convoyeur, ni verger, ni mare.
-- Module pur : le décor du serveur et la prairie de chaque appareil s'en servent.
local Convoyeurs = require("./Convoyeurs")
local Plan = require("./Plan")

local Prairie = {}

local tapis: { [any]: { { number } } } = {}

-- Ce que les convoyeurs occupent au sol, tous ensemble (calculé une fois)
local function emprises(config: any): { { number } }
	local list = tapis[config]
	if not list then
		list = {}
		for _, key in config.BeltOrder do
			for _, zone in Convoyeurs.emprises(config, key) do
				table.insert(list, zone)
			end
		end
		tapis[config] = list
	end
	return list
end

-- Vrai si un disque de rayon radius autour de (x, z), depuis le centre de la ferme, est sur l'herbe libre
function Prairie.free(config: any, x: number, z: number, radius: number): boolean
	local farm = config.Farm
	local function box(cx: number, cz: number, halfWidth: number, halfDepth: number): boolean
		return math.abs(x - cx) < halfWidth + radius and math.abs(z - cz) < halfDepth + radius
	end
	local halfWidth, halfDepth = config.Map.farmWidth / 2, config.Map.farmDepth / 2
	if math.abs(x) > halfWidth - 2 - radius or math.abs(z) > halfDepth - 2 - radius then
		return false
	end
	-- Un peu de marge : les chemins et les cours ont des bords irréguliers
	if not Plan.libreFerme(config, x, z, radius + 0.6) then
		return false
	end
	-- Le garage et ses haies, le panneau du personnage, le poteau fléché
	local garage = farm.garage
	if box(garage.at[1], garage.at[2], garage.size[1] / 2 + 3, garage.size[2] / 2 + 3) or box(farm.character[1], farm.character[2], 6, 6) or box(farm.signpost[1], farm.signpost[2], 3, 3) then
		return false
	end
	local parcel = config.Field.size * farm.tile / 2 + 2
	for _, spot in farm.parcels do
		if box(spot[1], spot[2], parcel, parcel) then
			return false
		end
	end
	for _, building in farm.buildings do
		if box(building.panel[1], building.panel[2], 6, 5) then
			return false
		end
		for _, name in { "fill", "input", "output" } do
			local spot = (building :: any)[name]
			local size = if name == "output" then config.Storage.zone else farm.zone
			if spot and box(spot[1], spot[2], size[1] / 2 + 0.5, size[2] / 2 + 0.5) then
				return false
			end
		end
	end
	for _, spot in farm.buttons do
		if box(spot[1], spot[2], 6, 6) then
			return false
		end
	end
	for key, spot in farm.edge do
		if key ~= "fertilizer" and box(spot[1], spot[2], spot[4] / 2 + 0.5, spot[3] / 2 + 0.5) then
			return false
		end
	end
	for _, spotZ in farm.edge.fertilizer.z do
		if box(farm.edge.fertilizer.x, spotZ, 1.2, 1.2) then
			return false
		end
	end
	for _, spot in farm.rest.spots do
		-- On marche et l'herbe pousse sous un arbre : seul son tronc compte
		if box(spot[1], spot[2], spot[3] / 2, spot[4] / 2) then
			return false
		end
	end
	for _, tree in farm.rest.trees do
		if box(tree[1], tree[2], 1, 1) then
			return false
		end
	end
	for _, zones in { farm.bare, emprises(config) } do
		for _, zone in zones do
			if x > zone[1] - radius and x < zone[2] + radius and z > zone[3] - radius and z < zone[4] + radius then
				return false
			end
		end
	end
	return true
end

-- Vrai si rien de déjà planté n'est à cet endroit, qui est alors noté : pas de fleurs dans un buisson. taken : { x, z, rayon }
function Prairie.plante(taken: { { number } }, x: number, z: number, radius: number): boolean
	for _, other in taken do
		local dx, dz, room = x - other[1], z - other[2], radius + other[3]
		if dx * dx + dz * dz < room * room then
			return false
		end
	end
	table.insert(taken, { x, z, radius })
	return true
end

return Prairie
