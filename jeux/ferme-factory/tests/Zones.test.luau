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

-- Le panneau du personnage : entre la route du garage et la clôture, sans les toucher
local character, pad = farm.character, 4
assert(character[2] + pad <= farm.garage[2] - 21 - 5, "panneau du personnage sur la route")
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

print("Zones OK")
