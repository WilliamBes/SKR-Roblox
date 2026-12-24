-- Le jouet de la semaine : le même pour tout le monde, il change tout seul chaque vendredi à minuit UTC.
-- Module pur. data.weekly = { week, blocks, found } : semaine en cours, blocs ouverts sans l'avoir trouvé, déjà trouvé.
-- Il sort d'un bloc neuf à la presse. Rien de ce qui s'achète ne change sa chance ni sa garantie.
local Presse = require("./Presse")

local Semaine = {}

local WEEK = 7 * 86400

-- Numéro de la semaine (0 : celle de Config.Weekly.start)
function Semaine.number(config: any, time: number): number
	return (time - config.Weekly.start) // WEEK
end

-- Jouet d'une semaine (1 à Config.Weekly.count) : ils reviennent chacun leur tour
function Semaine.toy(config: any, week: number): number
	return week % config.Weekly.count + 1
end

-- Secondes avant le prochain jouet
function Semaine.left(config: any, time: number): number
	return WEEK - (time - config.Weekly.start) % WEEK
end

-- Remet les compteurs à zéro quand la semaine change. Renvoie true si elle vient de changer.
function Semaine.refresh(config: any, data: any, time: number): boolean
	local week = Semaine.number(config, time)
	if data.weekly.week == week then
		return false
	end
	data.weekly = { week = week, blocks = 0, found = false }
	return true
end

-- Un bloc ordinaire vient de s'ouvrir : le jouet de la semaine s'il sort, sinon nil.
-- Le jouet secret passe avant : la chance est corrigée pour rester exactement celle affichée.
function Semaine.draw(config: any, data: any, power: number, kind: string?, rng: () -> number): Presse.Toy?
	local weekly, info = data.weekly, config.Weekly
	local sure = false
	if not weekly.found then
		weekly.blocks += 1
		sure = weekly.blocks >= info.sure
	end
	if not sure and rng() >= info.chance / (1 - config.Secret.chance) then
		return nil
	end
	weekly.found = true
	return { f = Semaine.toy(config, weekly.week), r = info.rarity, v = Presse.value(config, power, info.like) * info.value, k = kind }
end

return Semaine
