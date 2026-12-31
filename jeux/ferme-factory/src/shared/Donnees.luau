-- Forme de la sauvegarde d'un joueur. Module pur : la simulation part de la même sauvegarde que le jeu.
-- Un champ ajouté ici apparaît chez les anciens joueurs (voir commun/server/PlayerData).
-- DataStore : pas de tableau à trous, pas de clé numérique isolée.
local Caisses = require("./Caisses")
local Garage = require("./Garage")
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
		dealer = false, -- a déjà parlé au vendeur de véhicules
		started = false, -- le sac de graines offert a été donné
		owned = {} :: { [string]: boolean }, -- bâtiments, employés et convoyeurs achetés
		xp = {} :: { [string]: number }, -- XP de chaque bâtiment
		upgrades = {}, -- upgrades[bâtiment][branche] = rang acheté
		picked = {}, -- picked[bâtiment][branche] = rang plus bas que le joueur a remis en service (voir Progression.pick)
		trees = 0, -- 1 : ses rangs comptent les étapes d'aujourd'hui ; 2 et 3 : ses chapitres aussi ; 4 : son tutoriel (voir Donnees.migrate, qui le met à jour)
		seeds = { 0, 0, 0 }, -- graines de blé par rareté
		cropSeeds = { corn = { 0, 0, 0 } }, -- graines des autres cultures (voir Semences)
		crops = {}, -- crops[parcelle] = ce qu'on y plante
		seedChoice = 0, -- rareté que le joueur veut planter (0 : les plus rares d'abord)
		can = 0, -- eau dans le seau
		tankWater = 0, -- eau pompée par le forage, dans le réservoir
		plots = {}, -- parcelles du champ (voir Champ)
		input = {}, -- input[bâtiment] = stock d'entrée (voir Caisses)
		output = {}, -- output[bâtiment] = stock de sortie
		water = {}, -- water[bâtiment] = réserve d'eau
		progress = {}, -- avancement des fournées
		barn = {}, -- caisses rangées au stockage
		flows = {}, -- flows[source][destination] = pourcentage réglé (voir Transport)
		hauling = {}, -- hauling[porteur] = ce qu'il transporte (voir Transport et Livraison)
		play = 0, -- secondes passées en jeu
		made = {} :: { [string]: number }, -- made[bâtiment] = ce qu'il a produit depuis le début, sans les bonus d'XP
		boosts = {} :: { [string]: number }, -- boosts[sorte] = secondes qui restent (voir Recompenses)
		missions = {}, -- missions[sorte] = paliers encaissés (voir Missions)
		chapters = 0, -- chapitres finis, cadeau encaissé (voir Chapitres)
		today = { day = 0, quests = {}, base = {}, paid = {}, gifts = 0 }, -- la journée : quêtes et cadeaux
		streak = { last = 0, count = 0, best = 0 }, -- série quotidienne : dernier jour encaissé, nombre de jours, et le plus long
		index = {}, -- index[article] = { 1 ou 0 par rareté } : déjà obtenu ? (voir Cadeaux)
		codes = {}, -- codes déjà utilisés
		purchases = {}, -- reçus des produits payés en Robux : numéro du reçu = date
		granted = {} :: { [string]: boolean }, -- bonus permanents reçus dans un pack
		serverBoosts = {} :: { [string]: number }, -- boosts de serveur payés : secondes qui restent (voir Bienfaits)
		given = 0, -- boosts de serveur offerts depuis le début
		title = "", -- titre montré au-dessus du personnage ("" : aucun, voir Titres)
		courier = { above = 0 }, -- règle de vente du livreur (voir Livraison)
		carried = {}, -- caisses portées par le joueur ou son véhicule
		vehicles = {} :: { [string]: boolean }, -- véhicules achetés au magasin
		garage = Garage.new(config), -- véhicule du joueur et du livreur (voir Garage)
		vehicle = "", -- véhicule conduit en ce moment ("" : à pied)
		cargo = {}, -- caisses restées sur le véhicule garé (voir Travail.unload)
		settings = Reglages.new(config), -- sons, langue et conduite (voir Reglages)
	}
	for _, key in config.StartOwned do
		data.owned[key] = true
	end
	for _, building in config.TreeOrder do
		data.xp[building] = 0
	end
	return data
end

-- Améliorations passées d'un bâtiment au personnage : { bâtiment, ancienne branche, nouvelle branche }
local MOVED = { { "field", "tools", "tools" }, { "field", "input", "seeds" }, { "tank", "bucket", "bucket" } }

-- Étapes que comptaient les branches allongées depuis : un rang d'avant garde sa part de la branche (voir Donnees.migrate)
local STEPS: { [string]: { [string]: number } } = {
	player = { seeds = 6, walk = 4, bucket = 7 },
	tank = { drill = 5, capacity = 5 },
	field = { compactor = 2, speed = 6, worker = 5 },
	coop = { hens = 6, input = 5, compactor = 3, speed = 6, grinder = 4, worker = 4 },
	mill = { input = 4, compactor = 3, speed = 5, worker = 3 },
	bakery = { input = 4, compactor = 3, speed = 5, worker = 3 },
	barn = { capacity = 5, speed = 2 },
}

-- Ce que garde un joueur qui recommence : ses réglages, et ce qu'il a payé en Robux. trees : une sauvegarde neuve est à jour
local KEPT = { "settings", "purchases", "boosts", "granted", "serverBoosts", "given", "trees" }

-- Une sauvegarde neuve pour qui recommence
function Donnees.restart(config: any, old: any): any
	local data = Donnees.new(config)
	for _, key in KEPT do
		data[key] = old[key]
	end
	-- Les titres gratuits se regagnent ; celui des boosts offerts reste au joueur
	data.title = if old.title == config.GiverTitle then old.title else ""
	return data
end

-- Ferme complète, pour les essais dans Studio : tout est acheté et amélioré au maximum
function Donnees.complete(config: any, data: any)
	data.money = math.max(data.money, 1e6)
	data.sales = math.max(data.sales, 500)
	data.started = true
	data.tutorial = math.max(data.tutorial, 99)
	for _, building in config.TreeOrder do
		data.xp[building] = math.max(data.xp[building] or 0, 1e7)
		data.upgrades[building] = data.upgrades[building] or {}
		for _, branch in config.Trees[building] do
			data.upgrades[building][branch.key] = #branch.costs
		end
	end
	for _, button in config.Buttons do
		data.owned[button.key] = true
	end
	for i, kind in config.VehicleOrder do
		data.vehicles[kind] = i > 1 or nil
	end
	Garage.assign(config, data, "player", config.VehicleOrder[#config.VehicleOrder])
	Garage.assign(config, data, "courier", config.VehicleOrder[#config.VehicleOrder - 1])
	data.garage.now = table.clone(data.garage.want)
end

-- La brioche est devenue du pain : ce que la ferme en avait change de nom. Le pain se fait sans œufs : ceux qui attendaient à
-- la boulangerie retournent au poulailler
local function bread(data: any)
	local function rename(crate: any)
		if crate.item == "brioche" then
			crate.item = "bread"
		end
	end
	for _, list in { data.barn, data.carried, data.cargo } do
		for _, crate in list do
			rename(crate)
		end
	end
	for _, load in data.hauling do
		rename(load)
		for _, crate in load.crates or {} do
			rename(crate)
		end
	end
	for _, held in { data.index, data.output.bakery or {} } do
		if held.brioche then
			held.bread = held.bread or held.brioche
			held.brioche = nil
		end
	end
	local input = data.input.bakery
	if input and input.egg then
		for rarity, n in input.egg do
			if n > 0 then
				data.output.coop = data.output.coop or {}
				Caisses.add(data.output.coop, "egg", rarity, n)
			end
		end
		input.egg = nil
	end
end

-- Met une ancienne sauvegarde à la forme actuelle. Sans effet sur une sauvegarde déjà à jour.
function Donnees.migrate(config: any, data: any)
	for _, move in MOVED do
		local ranks = data.upgrades[move[1]]
		if ranks and ranks[move[2]] then
			local own = data.upgrades.player or {}
			data.upgrades.player = own
			own[move[3]] = math.max(own[move[3]] or 0, ranks[move[2]])
			ranks[move[2]] = nil
		end
	end
	-- Une seule fois : le chapitre de l'étable s'est glissé au huitième rang ; qui l'avait déjà dépassé garde son avance
	if (data.trees or 0) < 2 and (data.chapters or 0) >= 8 then
		data.chapters += 1
	end
	-- Pareil pour celui de la pâtisserie, au neuvième rang
	if (data.trees or 0) < 3 and (data.chapters or 0) >= 9 then
		data.chapters += 1
	end
	-- Une seule fois : ses rangs dans les branches allongées
	local trees = data.trees or 0
	data.trees = 4
	if trees < 1 then
		for building, steps in STEPS do
			local ranks = data.upgrades[building] or {}
			for _, branch in config.Trees[building] do
				local before = steps[branch.key]
				if before and ranks[branch.key] then
					ranks[branch.key] = math.ceil(ranks[branch.key] * #branch.costs / before)
				end
			end
		end
	end
	-- Le personnage part avec l'XP déjà gagnée par la ferme
	if (data.xp.player or 0) == 0 then
		local total = 0
		for _, building in config.BuildingOrder do
			total += data.xp[building] or 0
		end
		data.xp.player = total
	end
	-- Les compteurs des missions partent de ce que l'XP dit déjà de chaque bâtiment
	for _, building in config.BuildingOrder do
		if not data.made[building] then
			data.made[building] = math.floor(data.xp[building] or 0)
		end
	end
	-- Le vélo était offert : il se débloque maintenant après le gyropode
	data.owned.bike = nil
	Garage.migrate(config, data)
	bread(data)
	-- Une branche qui a perdu des rangs : un rang plus haut compte comme le dernier
	for building, ranks in data.upgrades do
		for _, branch in config.Trees[building] or {} do
			if ranks[branch.key] then
				ranks[branch.key] = math.min(ranks[branch.key], #branch.costs)
			end
		end
	end
	-- Le choix d'une graine ne dure que le temps d'une visite
	data.seedChoice = 0
	-- Une seule fois : le tutoriel a gagné le fermier et le premier tapis. Qui l'avait fini (14 étapes) n'y revient pas ; un
	-- plus ancien encore (12 étapes, premier œuf pondu) n'a plus que le vendeur à voir. Les autres se recalent seuls (voir
	-- Tutoriel.advance).
	if trees < 4 then
		if data.tutorial >= 14 then
			data.tutorial = 99
		elseif data.tutorial == 12 and (data.xp.coop or 0) > 0 then
			data.tutorial = 15
		end
	end
end

return Donnees
