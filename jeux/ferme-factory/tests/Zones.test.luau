-- Les zones de chargement et de déchargement ne débordent ni sur les allées de terre, ni sur le goudron,
-- ni les unes sur les autres.
local Config = require("../src/shared/Config")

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
			-- Entrée du garage : une route de 10 de large (voir server/Services/PlotService)
			local road = farm.garage[2] - 21
			local overRoad = x + halfWidth > farm.garage[1] + 16 and x - halfWidth < -farm.laneWidth / 2
			assert(not overRoad or math.abs(z - road) >= halfDepth + 5, where .. " sur la route du garage")
			-- Le panneau d'améliorations reste accessible
			local panel = building.panel
			local reach = Config.Pads.radius - 0.6
			assert(math.abs(x - panel[1]) >= halfWidth + reach or math.abs(z - panel[2]) >= halfDepth + reach, where .. " sur le panneau d'améliorations")
		end
	end
end

print("Zones OK")
