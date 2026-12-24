-- Ce que le jeu offre (missions, cadeaux, série, codes) et les boosts de durée limitée. Module pur : config = Config,
-- data = sauvegarde.
--
-- Une récompense : { money = minutes de revenus, seeds = { communes, rares, légendaires }, boost = { sorte, secondes } },
-- chaque partie étant facultative. L'argent suit l'avancée de la ferme : il se compte en minutes de revenus.
local Recompenses = {}

-- Revenu habituel d'une ferme qui a déjà gagné autant, en $ par minute (courbe tirée de la simulation)
function Recompenses.income(config: any, data: any): number
	return config.Income.base * math.max(1, data.earned) ^ config.Income.power
end

-- Argent d'une récompense, arrondi à deux chiffres pour rester lisible
function Recompenses.money(config: any, data: any, minutes: number): number
	local raw = math.max(config.Income.minimum, Recompenses.income(config, data) * minutes)
	local unit = 10 ^ (math.floor(math.log10(raw)) - 1)
	return math.floor(raw / unit + 0.5) * unit
end

-- Effets des boosts de serveur en cours (voir Bienfaits), une seule table pour tous les joueurs du serveur : jamais dans leur
-- sauvegarde. Sur l'écran du joueur, ils arrivent dans l'état (state.server).
local shared: { [any]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any

function Recompenses.share(data: any, effects: { [string]: number })
	shared[data] = effects
end

-- Multiplicateur d'un effet : le boost du joueur (config.Boosts) et ceux du serveur. 1 quand il n'y en a pas en cours.
function Recompenses.factor(config: any, data: any, kind: string): number
	local own = if config.Boosts[kind] and data.boosts and (data.boosts[kind] or 0) > 0 then config.Boosts[kind].factor else 1
	local effects = shared[data] or data.server
	return own * (if effects then effects[kind] or 1 else 1)
end

-- Ajoute du temps à un boost
function Recompenses.boost(data: any, kind: string, seconds: number)
	data.boosts[kind] = (data.boosts[kind] or 0) + seconds
end

-- Le temps passe, en jeu seulement. Renvoie vrai si un boost vient de finir.
function Recompenses.tick(data: any, seconds: number): boolean
	local ended = false
	for kind, left in data.boosts do
		if left > seconds then
			data.boosts[kind] = left - seconds
		else
			data.boosts[kind] = nil
			ended = true
		end
	end
	return ended
end

-- Donne une récompense. L'argent offert ne compte pas dans l'argent gagné (data.earned).
function Recompenses.give(config: any, data: any, reward: any)
	if reward.money then
		data.money += Recompenses.money(config, data, reward.money)
	end
	for rarity, n in reward.seeds or {} do
		data.seeds[rarity] += n
	end
	if reward.boost then
		Recompenses.boost(data, reward.boost[1], reward.boost[2])
	end
end

return Recompenses
