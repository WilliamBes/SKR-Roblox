-- Forme de la sauvegarde d'un joueur. Module pur : la simulation part de la même sauvegarde que le jeu.
-- Un champ ajouté ici apparaît chez les anciens joueurs (voir commun/server/PlayerData).
-- DataStore : pas de tableau à trous, pas de clé numérique isolée.
local Reglages = require("./Reglages")

local Donnees = {}

function Donnees.new(config: any): any
	local data = {
		lastSeen = 0, -- heure de la dernière visite
		money = config.StartMoney,
		sales = 0, -- ventes réalisées
		bags = 0, -- sacs de graines achetés
		earned = 0, -- argent gagné depuis le début
		tutorial = 0, -- dernière étape du tutoriel atteinte (voir Tutoriel)
		started = false, -- le sac de graines offert a été donné
		owned = {} :: { [string]: boolean }, -- bâtiments, employés, véhicules et convoyeurs achetés
		xp = {} :: { [string]: number }, -- XP de chaque bâtiment
		upgrades = {}, -- upgrades[bâtiment][branche] = rang
		seeds = { 0, 0, 0 }, -- graines de blé par rareté
		seedChoice = 1, -- rareté plantée
		can = 0, -- eau dans le seau
		tankWater = 0, -- eau pompée par le forage, dans le réservoir
		plots = {}, -- parcelles du champ (voir Champ)
		input = {}, -- input[bâtiment] = stock d'entrée (voir Caisses)
		output = {}, -- output[bâtiment] = stock de sortie
		water = {}, -- water[bâtiment] = réserve d'eau
		progress = {}, -- avancement des fournées
		barn = {}, -- caisses rangées au stockage
		flows = {}, -- flows[source][destination] = pourcentage réglé (voir Transport)
		hauling = {}, -- hauling[porteur] = ce qu'il transporte (voir Transport)
		carried = {}, -- caisses portées par le joueur ou son véhicule
		vehicle = "", -- véhicule sorti ("" : à pied)
		settings = Reglages.new(config), -- sons, langue et conduite (voir Reglages)
	}
	for _, key in config.StartOwned do
		data.owned[key] = true
	end
	for _, building in config.BuildingOrder do
		data.xp[building] = 0
	end
	return data
end

return Donnees
