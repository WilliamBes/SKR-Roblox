-- TOUS les réglages du jeu. Aucun nombre réglable ne vit ailleurs.
-- Ce module n'utilise aucune API Roblox : les tests et la simulation le chargent hors Studio.
-- Les couleurs sont donc des listes { rouge, vert, bleu }.
local Config = {}

Config.DataStoreName = "FermeFactory_v1"
Config.MaxPlayers = 4 -- à régler aussi dans les paramètres du jeu : un joueur par ferme

-- Mode test, dans Studio seulement. Dès qu'une valeur est active, rien n'est sauvegardé.
Config.Studio = {
	money = 0, -- argent minimum à l'arrivée
	xp = 0, -- XP minimum de chaque bâtiment
	owned = {}, -- achats déjà faits, par exemple { "poulailler", "fermier" }
}

-- Nombre d'actions du client acceptées par seconde et par joueur
Config.ActionLimit = 30

return Config
