-- Forme de la sauvegarde. Module pur. Pas de tableau à trous ni de clé numérique isolée (limite du DataStore).
local Donnees = {}

function Donnees.new(config: any): any
	return {
		money = 0,
		rebirths = 0,
		upgrades = { power = 0, speed = 0, shelf = 0 },
		shelf = {}, -- { f, r, v, k, flat }
		seen = {},
		bought = {}, -- découvertes venues d'un achat, voir Collection
		sets = {}, -- récompenses de famille déjà prises
		pancakes = {},
		gifts = {}, -- blocs spéciaux à venir
		tutorial = 1,
		playtime = 0,
		trial = 0, -- secondes d'essai restantes de la presse automatique
		trialUsed = false,
		autoTarget = 2, -- pressions visées par la presse automatique
		gauge = 0, -- crêpes dans la jauge de pression garantie
		missions = { done = 0, list = {} }, -- voir Missions
		today = { day = 0, seconds = 0, gifts = 0, f = 0, r = 0, found = false }, -- temps joué, cadeaux pris et jouet à trouver
		weekly = { week = -1000, blocks = 0, found = false }, -- jouet de la semaine, voir Semaine
		daily = { day = 0, streak = 0 }, -- jour de la dernière récompense, longueur de la série
		stats = { presses = 0, splats = 0, best = 0, giants = 0, trades = 0, duels = 0, fusions = 0 },
		capsules = { tickets = config.Capsules.start, paid = 0, boost = 0, done = 0, progress = 0, owned = {}, worn = {}, aura = "" }, -- voir Tirages
		lost = { f = 0, r = 0, v = 0 }, -- dernier jouet fini en crêpe, r = 0 : aucun
		settings = table.clone(config.Settings),
		purchases = {},
		purchaseOrder = {},
		lastSeen = 0,
	}
end

return Donnees
