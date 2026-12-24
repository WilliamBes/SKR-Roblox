-- Chaque icône du jeu a son dessin, et chaque forme reste dans la grille avec une couleur connue.
local Config = require("../src/shared/Config")
local Dessins = require("../src/shared/Dessins")

local function has(key: string, where: string)
	assert(Dessins.icons[key], "pas de dessin pour " .. key .. " (" .. where .. ")")
end

for name, item in Config.Items do
	has(item.icon, "article " .. name)
end
for name, icon in Config.BuildingIcons do
	has(icon, "bâtiment " .. name)
end
for name, branches in Config.Trees do
	for _, branch in branches do
		has(branch.icon, name .. "." .. branch.key)
	end
end

for key, vehicle in Config.Vehicles do
	has(vehicle.icon, "véhicule " .. key)
end
for where, list in { bonus = Config.Passes, produit = Config.Products, ["boost de serveur"] = Config.ServerBoosts, titre = Config.Titles } :: { [string]: any } do
	for key, item in list do
		has(item.icon, where .. " " .. key)
	end
end

for key, layers in Dessins.icons do
	for _, layer in layers do
		for _, shape in layer do
			if type(shape) == "table" then
				assert(Dessins.colors[shape[5]], key .. " : couleur inconnue " .. tostring(shape[5]))
				assert(shape[1] >= 0 and shape[1] <= 100 and shape[2] >= 0 and shape[2] <= 100, key .. " : forme hors grille")
				assert(shape[3] > 0 and shape[4] > 0 and shape[6] >= 0 and shape[6] <= 0.5, key .. " : forme mal réglée")
			end
		end
	end
end

local village = Dessins.split("🌾 🥚 🍞")
assert(village and #village == 3, "trois icônes attendues")
assert(Dessins.split("🌿 🌿") == nil, "texte sans dessin")

print("Dessins OK")
