-- Forme de la sauvegarde. Module pur. Pas de tableau à trous ni de clé numérique isolée (limite du DataStore).
local Donnees = {}

function Donnees.new(config: any): any
	return {
		money = 0,
		rebirths = 0,
		upgrades = { power = 0, speed = 0, shelf = 0 },
		shelf = {}, -- { f, r, v, k, flat }
		seen = {},
		fresh = {}, -- découvertes pas encore regardées dans la collection (point rouge)
		bought = {}, -- découvertes venues d'un achat, voir Collection
		sets = {}, -- récompenses de famille déjà prises
		pancakes = {},
		gifts = {}, -- blocs offerts à venir
		myBlocks = { owned = {}, off = {} }, -- blocs débloqués et blocs coupés, voir Blocs
		shelfMissions = 0, -- missions d'étagère payées, voir Etagere
		hearts = 0, -- cœurs reçus sur son stand, voir Coeurs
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
		passesOff = {}, -- passes achetés que le joueur a coupés
		purchases = {},
		purchaseOrder = {},
		lastSeen = 0,
	}
end

-- Sauvegardes d'avant les volumes : la musique et les sons étaient allumés ou coupés, et l'écran tremblait d'office
function Donnees.upgrade(data: any)
	local settings = data.settings
	if type(settings.music) == "boolean" then
		settings.music = if settings.music then 1 else 0
	end
	if settings.effects ~= nil then
		local volume = if settings.effects then 1 else 0
		settings.press, settings.rewards, settings.clicks = volume, volume, volume
		settings.effects = nil
		settings.shake = false
	end
end

-- Recommence tout à zéro, dans la même table (c'est elle qui est sauvegardée). Restent les reçus, les tirages et la
-- chance payés mais pas encore utilisés, les passes coupés et les réglages.
function Donnees.reset(config: any, data: any)
	local fresh = Donnees.new(config)
	for _, key in { "purchases", "purchaseOrder", "passesOff", "settings", "lastSeen" } do
		fresh[key] = data[key]
	end
	fresh.capsules.paid, fresh.capsules.boost = data.capsules.paid, data.capsules.boost
	table.clear(data)
	for key, value in fresh do
		data[key] = value
	end
end

return Donnees
