-- Où l'herbe d'une ferme est libre : ni route, ni trottoir, ni chemin, ni parcelle, ni bâtiment, ni abords du champ, ni
-- zone au sol, ni convoyeur.
-- Module pur : le décor du serveur et la prairie de chaque appareil s'en servent.
local Plan = require("./Plan")

local Prairie = {}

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
	for key, building in farm.buildings do
		if key ~= "field" and box(building.at[1], building.at[2], 20, 15) then
			return false
		end
		for _, name in { "fill", "input", "output", "panel" } do
			local spot = (building :: any)[name]
			if spot and box(spot[1], spot[2], 6, 5) then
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
	local belt = config.BeltLook.width / 2 + 0.6
	for _, line in config.Belts do
		for i = 2, #line.path do
			local a, b = line.path[i - 1], line.path[i]
			if box((a[1] + b[1]) / 2, (a[2] + b[2]) / 2, math.abs(a[1] - b[1]) / 2 + belt, math.abs(a[2] - b[2]) / 2 + belt) then
				return false
			end
		end
	end
	return true
end

return Prairie
