-- Les zones de chargement et de déchargement ne débordent ni sur les allées de terre, ni sur le goudron.
local Config = require("../src/shared/Config")

local farm = Config.Farm
local halfWidth, halfDepth = farm.zone[1] / 2, farm.zone[2] / 2
for name, building in farm.buildings do
	for _, key in { "input", "output", "fill" } do
		local spot = building[key]
		if spot then
			local where = name .. "." .. key
			local x, z = spot[1], spot[2]
			assert(math.abs(x) - halfWidth >= farm.laneWidth / 2, where .. " sur l'allée goudronnée")
			for _, path in farm.paths do
				assert(math.abs(z - path) >= halfDepth + farm.pathWidth / 2, where .. " sur une allée de terre")
			end
			-- Entrée du garage : une route de 10 de large (voir server/Services/PlotService)
			local road = farm.garage[2] - 21
			local overRoad = x + halfWidth > farm.garage[1] + 16 and x - halfWidth < -farm.laneWidth / 2
			assert(not overRoad or math.abs(z - road) >= halfDepth + 5, where .. " sur la route du garage")
		end
	end
end

print("Zones OK")
