-- Les titres que les joueurs montrent au-dessus de leur personnage. Module pur : config = Config, data = sauvegarde.
-- Celui de bienfaiteur compte les boosts de serveur offerts (data.given) ; les autres sont gratuits, un exploit chacun.
local Cadeaux = require("./Cadeaux")

local Titres = {}

function Titres.find(config: any, key: any): any
	for _, title in config.Titles do
		if title.key == key then
			return title
		end
	end
	return nil
end

-- Où en est le joueur : sa valeur, et celle qui donne le titre
function Titres.progress(data: any, title: any): (number, number)
	if title.tiers then
		return data.given, title.tiers[1]
	end
	return Cadeaux.progress(data, title)
end

function Titres.earned(data: any, title: any): boolean
	local value, target = Titres.progress(data, title)
	return value >= target
end

-- Le joueur choisit le titre qu'il montre, "" pour aucun. Renvoie faux si c'est refusé.
function Titres.choose(config: any, data: any, key: any): boolean
	if key ~= "" then
		local title = Titres.find(config, key)
		if not title or not Titres.earned(data, title) then
			return false
		end
	end
	data.title = key
	return true
end

-- Style du titre de bienfaiteur après given boosts offerts : le rang du palier atteint (0 : aucun), et le nombre qui donne
-- le suivant (nil au dernier)
function Titres.tier(title: any, given: number): (number, number?)
	local rank = 0
	for i, from in title.tiers do
		if given >= from then
			rank = i
		end
	end
	return rank, title.tiers[rank + 1]
end

-- Le style d'un titre (voir Config.Titles) ; celui du bienfaiteur suit son palier
function Titres.style(title: any, given: number): any
	if title.tiers then
		return title.styles[math.max(1, (Titres.tier(title, given)))]
	end
	return title.style
end

return Titres
