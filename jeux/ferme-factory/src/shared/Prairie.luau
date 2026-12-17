-- Où l'herbe d'une ferme est libre : ni route, ni allée, ni parcelle, ni bâtiment, ni zone au sol.
-- Module pur : le décor du serveur et la prairie de chaque appareil s'en servent.
local Prairie = {}

local VERGE = 2.5 -- bas-côté de gravier de l'allée goudronnée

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
	local lane = farm.laneWidth / 2 + VERGE
	local garage = farm.garage
	if box(0, (farm.laneEnd - halfDepth) / 2, lane, (farm.laneEnd + halfDepth) / 2) or box(garage[1], garage[2], 19, 17) or box((garage[1] + 16 - lane) / 2, garage[2] - 21, (-lane - garage[1] - 16) / 2, 6) then
		return false
	end
	if box(farm.vehicleSpot[1], farm.vehicleSpot[2], 6, 4) or box(farm.character[1], farm.character[2], 6, 6) then
		return false
	end
	for _, path in farm.paths do
		if math.abs(z - path) < farm.pathWidth / 2 + 1 + radius then
			return false
		end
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
	return true
end

return Prairie
