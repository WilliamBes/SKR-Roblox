-- Où l'herbe peut pousser. Dans une ferme : ni route, ni trottoir, ni chemin, ni parcelle, ni bâtiment, ni abords du champ, ni
-- zone au sol, ni convoyeur, ni verger, ni mare. Dehors : ni rue, ni maison, ni clôture, ni rivière.
-- Module pur : le décor du serveur et la prairie de chaque appareil s'en servent.
local Convoyeurs = require("./Convoyeurs")
local Plan = require("./Plan")
local Relief = require("./Relief")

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

-- Vrai si un disque de rayon radius autour de (x, z), depuis le centre de la ferme, est sur l'herbe libre. enTerre : son allée n'est
-- pas goudronnée, elle n'a pas encore de trottoirs
function Prairie.free(config: any, x: number, z: number, radius: number, enTerre: boolean?): boolean
	local farm = config.Farm
	local function box(cx: number, cz: number, halfWidth: number, halfDepth: number): boolean
		return math.abs(x - cx) < halfWidth + radius and math.abs(z - cz) < halfDepth + radius
	end
	if not Plan.cloture(config, x, z, -2 - radius) then
		return false
	end
	-- Un peu de marge : les chemins et les cours ont des bords irréguliers
	if not Plan.libreFerme(config, x, z, radius + 0.6, enTerre) then
		return false
	end
	-- Le garage et ses haies, les lampadaires de sa cour, le panneau du personnage, le poteau fléché, la boîte aux lettres et la
	-- barrière au bout de l'allée
	local garage = farm.garage
	if
		box(garage.at[1], garage.at[2], garage.size[1] / 2 + 3, garage.size[2] / 2 + 3)
		or box(farm.character[1], farm.character[2], 6, 6)
		or box(farm.signpost[1], farm.signpost[2], 3, 3)
		or box(farm.mailbox[1], farm.mailbox[2], 1.4, 1.4)
		or box(farm.factory.at[1], farm.factory.at[2], farm.factory.size[1] / 2, farm.factory.size[2] / 2)
		or box(0, farm.laneEnd + 1, farm.laneWidth / 2 + farm.sidewalk, 1)
	then
		return false
	end
	for _, spot in farm.lights do
		if box(spot[1], spot[2], 0.8, 0.8) then
			return false
		end
	end
	for _, spot in farm.garageRoad.lamps do
		if box(spot[1], spot[2], 1.2, 1.2) then
			return false
		end
	end
	-- Le cadre d'une parcelle et ses piquets compris
	local parcel = config.Field.size * farm.tile / 2 + 1.8
	for _, spot in farm.parcels do
		if box(spot[1], spot[2], parcel, parcel) then
			return false
		end
	end
	-- Le panneau de graine devant chacune
	for p in farm.parcels do
		local spot, size = Plan.panneauGraine(config, p), farm.seedSign.size
		if box(spot[1], spot[2], size[1] / 2, size[2] / 2) then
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

-- Le même disque, hors des fermes, depuis le centre du village
function Prairie.dehors(config: any, x: number, z: number, radius: number): boolean
	local map = config.Map
	-- La clôture d'une ferme, vue du dehors : ses lisses et ses poteaux dépassent de la limite
	if Plan.surFerme(config, x, z, radius + 0.85) then
		return false
	end
	-- Les plates-bandes, les haies et les jardins du village, tondus, puis sa boucle et le départ de chaque ferme
	if math.max(math.abs(x), math.abs(z)) < map.farmDistance - map.farmDepth / 2 + radius and not Plan.libreVillage(config, x, z, radius, true) then
		return false
	end
	-- La rivière et ses berges
	return Relief.herbe(config, x, z)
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
