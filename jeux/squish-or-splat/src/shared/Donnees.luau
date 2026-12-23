-- Forme de la sauvegarde. Module pur. Pas de tableau à trous ni de clé numérique isolée (limite du DataStore).
local Donnees = {}

function Donnees.new(config: any): any
	return {
		money = 0,
		rebirths = 0,
		upgrades = { power = 0, speed = 0, shelf = 0 },
		shelf = {}, -- { f, r, v, k, flat }
		seen = {},
		pancakes = {},
		gifts = {}, -- blocs spéciaux à venir
		tutorial = 1,
		playtime = 0,
		trial = 0, -- secondes d'essai restantes de la presse automatique
		trialUsed = false,
		autoTarget = 2, -- pressions visées par la presse automatique
		daily = { day = 0, streak = 0 }, -- jour de la dernière récompense, longueur de la série
		stats = { presses = 0, splats = 0, best = 0, giants = 0, trades = 0 },
		settings = table.clone(config.Settings),
		purchases = {},
		purchaseOrder = {},
		lastSeen = 0,
	}
end

return Donnees
