-- Chez le marchand : vendre les caisses portées et acheter des sacs de graines.
-- Module pur : config = Config, data = sauvegarde. Le hasard est donné par l'appelant.
local Achats = require("./Achats")
local Caisses = require("./Caisses")
local Champ = require("./Champ")
local Marche = require("./Marche")
local Progression = require("./Progression")
local Rarete = require("./Rarete")
local Travail = require("./Travail")

local Boutique = {}

-- Vend toutes les caisses portées au prix du moment, bonus d'amis et pass compris. Renvoie l'argent gagné, 0 si les bras sont vides.
function Boutique.sell(config: any, data: any, factors: any): number
	if #data.carried == 0 then
		return 0
	end
	local amount = Marche.value(config, factors, data.carried) * Progression.friendBonus(config, data) * Achats.factor(config, data, "sales")
	data.money += amount
	data.earned += amount
	data.sales += 1
	data.carried = {}
	return amount
end

-- Nombre de graines que la ferme peut garder
function Boutique.seedLimit(config: any, data: any): number
	return Progression.value(config, data, "player", "seeds") * Achats.factor(config, data, "seeds")
end

function Boutique.bagPrice(config: any, count: number): number
	return count * config.SeedPrice
end

-- Place qui reste dans la réserve de graines, celles que le livreur rapporte déjà comptées
function Boutique.seedRoom(config: any, data: any): number
	local held = Travail.seedCount(data)
	for _, load in data.hauling or {} do
		for _, n in load.seeds or {} do
			held += n
		end
	end
	return math.max(0, Boutique.seedLimit(config, data) - held)
end

-- Le plus de graines qu'on peut acheter d'un coup, selon la place et l'argent
function Boutique.seedMax(config: any, data: any): number
	return math.min(Boutique.seedRoom(config, data), math.floor((data.money + 1e-9) / config.SeedPrice))
end

-- Ce qui empêche d'acheter count graines d'un coup : nil si rien, "bag" (nombre impossible),
-- "room" (réserve pleine) ou "money"
function Boutique.bagBlock(config: any, data: any, count: number): string?
	if count ~= count or count < 1 or count % 1 ~= 0 then
		return "bag"
	end
	if count > Boutique.seedRoom(config, data) then
		return "room"
	end
	if data.money + 1e-9 < Boutique.bagPrice(config, count) then
		return "money"
	end
	return nil
end

-- Achète un sac et l'ouvre. Renvoie la rareté de chaque graine dans l'ordre du tirage,
-- ou nil et la raison du refus.
function Boutique.buyBag(config: any, data: any, count: number, random: () -> number): ({ number }?, string?)
	local block = Boutique.bagBlock(config, data, count)
	if block then
		return nil, block
	end
	data.money = math.max(0, data.money - Boutique.bagPrice(config, count))
	data.bags += 1
	local seeds = Rarete.openBag(config.SeedOdds, count, random)
	for _, rarity in seeds do
		data.seeds[rarity] += 1
	end
	return seeds, nil
end

-- Le joueur qui n'a plus rien pour repartir (pas de quoi payer une graine, aucune graine,
-- aucun blé, aucun plant) en reçoit quelques-unes. Renvoie le nombre donné.
function Boutique.rescue(config: any, data: any): number
	local hauled = next(data.hauling or {}) ~= nil -- des transporteurs ont encore des caisses sur le dos
	if data.money + 1e-9 >= config.SeedPrice or Travail.seedCount(data) > 0 or #data.carried > 0 or #data.cargo > 0 or #data.barn > 0 or hauled then
		return 0
	end
	for _, stock in data.output do
		if Caisses.count(stock) >= 1 then
			return 0
		end
	end
	for _, plot in data.plots do
		for _, cell in plot do
			if cell.s == Champ.PLANTED then
				return 0
			end
		end
	end
	data.seeds[1] += config.RescueSeeds
	return config.RescueSeeds
end

return Boutique
