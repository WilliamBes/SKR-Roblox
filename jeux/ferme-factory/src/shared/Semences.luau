-- Les cultures du champ : celle que le joueur choisit pour chaque parcelle, et la réserve de graines de chacune.
-- Une culture porte le nom de l'article qu'elle donne. Module pur : config = Config, data = sauvegarde.
local Progression = require("./Progression")

local Semences = {}

-- La culture d'une parcelle dont le joueur n'a rien dit, et celle des plants sans précision (voir Champ)
Semences.FIRST = "wheat"

-- Graines d'une culture, par rareté
function Semences.stock(data: any, crop: string): { number }
	if crop == Semences.FIRST then
		return data.seeds
	end
	local stock = data.cropSeeds[crop]
	if not stock then
		stock = { 0, 0, 0 }
		data.cropSeeds[crop] = stock
	end
	return stock
end

-- Le champ a-t-il le niveau que demande cette culture ?
function Semences.open(config: any, data: any, crop: any): boolean
	local info = type(crop) == "string" and config.Crops[crop]
	return info and (info.level <= 1 or Progression.hasLevel(config, data, "field", info.level)) or false
end

-- Les cultures ouvertes, dans leur ordre
function Semences.list(config: any, data: any): { string }
	local crops = {}
	for _, crop in config.CropOrder do
		if Semences.open(config, data, crop) then
			table.insert(crops, crop)
		end
	end
	return crops
end

-- La culture ouverte entre le niveau before et le niveau after du champ, ou nil
function Semences.opened(config: any, before: number, after: number): string?
	for _, crop in config.CropOrder do
		local level = config.Crops[crop].level
		if level > before and level <= after then
			return crop
		end
	end
	return nil
end

-- Ce qu'on plante sur la parcelle p
function Semences.crop(config: any, data: any, p: number): string
	local crop = data.crops[p]
	return if crop and Semences.open(config, data, crop) then crop else Semences.FIRST
end

-- Le joueur choisit ce qu'on plantera sur la parcelle p ; ce qui y pousse déjà ne change pas. Faux si la demande n'a pas
-- de sens.
function Semences.choose(config: any, data: any, p: any, crop: any): boolean
	if type(p) ~= "number" or p % 1 ~= 0 or not data.plots[p] or not Semences.open(config, data, crop) then
		return false
	end
	Semences.ensure(data)
	data.crops[p] = crop
	return true
end

-- La culture qui suit celle de la parcelle p, dans l'ordre
function Semences.after(config: any, data: any, p: number): string
	local crops = Semences.list(config, data)
	return crops[(table.find(crops, Semences.crop(config, data, p)) or 0) % #crops + 1]
end

-- Un choix par parcelle, sans trou : la sauvegarde n'en veut pas
function Semences.ensure(data: any)
	for p = #data.crops + 1, #data.plots do
		data.crops[p] = Semences.FIRST
	end
end

-- Part des parcelles en service que prend chaque culture ; celles sans parcelle n'y sont pas
function Semences.shares(config: any, data: any): { [string]: number }
	local plots = Progression.value(config, data, "field", "plots")
	local shares = {}
	for p = 1, plots do
		local crop = Semences.crop(config, data, p)
		shares[crop] = (shares[crop] or 0) + 1 / plots
	end
	return shares
end

-- La pousse moyenne des parcelles, en multiple de celle du blé
function Semences.slowness(config: any, data: any): number
	local total = 0
	for crop, share in Semences.shares(config, data) do
		total += share * config.Crops[crop].grow
	end
	return total
end

function Semences.price(config: any, crop: string): number
	return config.Crops[crop].seedPrice
end

return Semences
