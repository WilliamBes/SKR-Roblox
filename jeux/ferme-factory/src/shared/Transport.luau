-- Stockage, parts des flux et voyages des transporteurs. Module pur : config = Config,
-- data = sauvegarde.
--
-- Un voyage : { from = lieu, to = lieu, item = article }. Un lieu est un bâtiment (sa sortie quand on
-- y prend, son entrée quand on y dépose) ou "barn" (le stockage).
-- Ce que portent les transporteurs est gardé dans data.hauling[porteur] = { from, to, item, crates } :
-- rien ne se perd si le joueur quitte en plein voyage. Le livreur y ajoute seeds, les graines qu'il rapporte.
local Caisses = require("./Caisses")
local Flux = require("./Flux")
local Progression = require("./Progression")
local Semences = require("./Semences")

local Transport = {}

local BARN = "barn"

local function sub(parent: any, key: string): any
	local value = parent[key]
	if not value then
		value = {}
		parent[key] = value
	end
	return value
end

----------------------------------------------------------------------------------------------------
-- Parts réglées par le joueur

-- Le bâtiment qui sort ce que porte un flux
local function origin(config: any, source: string): string
	return config.Flows[source].from or source
end

-- La ferme produit-elle ce que porte ce flux ? Il faut son bâtiment et, pour une culture, le niveau qui l'ouvre
function Transport.active(config: any, data: any, source: string): boolean
	local item = config.Flows[source].item
	return data.owned[origin(config, source)] == true and (not config.Crops[item] or Semences.open(config, data, item))
end

-- Destinations déjà achetées d'un bâtiment source, dans leur ordre
function Transport.destinations(config: any, data: any, source: string): { string }
	local list = {}
	for _, dest in config.Flows[source].to do
		if data.owned[dest] then
			table.insert(list, dest)
		end
	end
	return list
end

-- Part de chaque destination achetée, en pourcentage (total 100) : les réglages du joueur, sinon
-- ceux de départ. Une destination achetée après ces réglages commence avec sa part de départ.
function Transport.shares(config: any, data: any, source: string): { [string]: number }
	local order = Transport.destinations(config, data, source)
	local default = config.Flows[source].default
	local saved = (data.flows and data.flows[source]) or default
	local shares, total = {}, 0
	for _, dest in order do
		shares[dest] = saved[dest] or default[dest]
		total += shares[dest]
	end
	local left = 100 -- la dernière prend le reste : les arrondis font toujours 100
	for i, dest in order do
		if i == #order then
			shares[dest] = left
		else
			shares[dest] = if total > 0 then math.floor(shares[dest] / total * 100 + 0.5) else 0
			left -= shares[dest]
		end
	end
	return shares
end

-- Met une destination à value % ; les autres se partagent le reste. Faux si la demande n'a pas de sens.
function Transport.setShare(config: any, data: any, source: any, dest: any, value: any): boolean
	if type(source) ~= "string" or not config.Flows[source] or type(value) ~= "number" or value ~= value then
		return false
	end
	local order = Transport.destinations(config, data, source)
	if not table.find(order, dest) then
		return false
	end
	sub(data, "flows")[source] = Flux.set(order, Transport.shares(config, data, source), dest, math.clamp(value, 0, 100))
	return true
end

-- Partage à égalité ce que produit chaque bâtiment source entre ses destinations
function Transport.even(config: any, data: any)
	for _, source in config.FlowOrder do
		local order = Transport.destinations(config, data, source)
		local shares, left = {}, 100
		for i, dest in order do
			shares[dest] = math.floor(left / (#order - i + 1) + 0.5)
			left -= shares[dest]
		end
		if #order > 0 then
			sub(data, "flows")[source] = shares
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Ce qu'il y a et la place qui reste

-- Nombre d'objets d'un article en attente à la sortie d'un bâtiment, ou rangés au stockage
function Transport.count(data: any, from: string, item: string): number
	if from ~= BARN then
		return Caisses.count(data.output[from] or {}, item)
	end
	local total = 0
	for _, crate in data.barn do
		if crate.item == item then
			total += crate.n
		end
	end
	return total
end

-- Objets d'un article rangés au stockage, par rareté
function Transport.rarities(data: any, item: string): { number }
	local result = { 0, 0, 0 }
	for _, crate in data.barn do
		if crate.item == item then
			result[crate.rarity] += crate.n
		end
	end
	return result
end

-- Taille des caisses d'un article : celle du bâtiment qui le produit
function Transport.crateSize(config: any, data: any, item: string): number
	for source, flow in config.Flows do
		if flow.item == item then
			return Progression.crateSize(config, data, origin(config, source))
		end
	end
	return config.CrateSize
end

-- Ce que les transporteurs apportent déjà quelque part
local function pending(data: any, to: string, item: string): number
	local total = 0
	for _, load in data.hauling or {} do
		if load.to == to and load.item == item then
			for _, crate in load.crates do
				total += crate.n
			end
		end
	end
	return total
end

-- Cases libres du stockage, moins une par caisse déjà en route : chaque caisse emportée est sûre d'avoir
-- sa place (une caisse entamée d'une autre rareté n'en offre pas)
local function freeSlots(config: any, data: any): number
	local free = Progression.value(config, data, BARN, "capacity") - #data.barn
	for _, load in data.hauling or {} do
		if load.to == BARN then
			free -= #load.crates
		end
	end
	return math.max(0, free)
end

-- Objets qu'une destination peut encore recevoir, sans compter deux fois ce qui est en route
function Transport.room(config: any, data: any, to: string, item: string): number
	if to == BARN then
		return freeSlots(config, data) * Transport.crateSize(config, data, item)
	end
	local recipe = config.Recipes[to]
	if not recipe or not recipe.inputs[item] then
		return 0
	end
	local room = Progression.value(config, data, to, "input") - Caisses.count(data.input[to] or {}, item)
	return math.max(0, room - pending(data, to, item))
end

-- Vaut-il le voyage ? Un atelier attend d'avoir assez de place libre.
local function open(config: any, data: any, to: string, item: string): boolean
	local room = Transport.room(config, data, to, item)
	if to == BARN then
		return room >= 1
	end
	return room >= math.max(1, Progression.value(config, data, to, "input") * config.Workers.porter.minRoom)
end

-- La destination n'a plus de place pour cet article : voyant « plein » du menu
function Transport.full(config: any, data: any, to: string, item: string): boolean
	if to == BARN then
		return #data.barn >= Progression.value(config, data, BARN, "capacity")
	end
	return Caisses.count(data.input[to] or {}, item) >= Progression.value(config, data, to, "input")
end

----------------------------------------------------------------------------------------------------
-- Choisir un voyage

-- La destination d'un bâtiment source, d'après les parts. sent : ce qui est déjà parti vers chacune.
local function pick(config: any, data: any, source: string, sent: any): string?
	local item = config.Flows[source].item
	local order = Transport.destinations(config, data, source)
	local shares = Transport.shares(config, data, source)
	local isOpen = {}
	local least = math.huge
	for _, dest in order do
		isOpen[dest] = open(config, data, dest, item)
		if isOpen[dest] and shares[dest] > 0 then
			least = math.min(least, (sent[dest] or 0) / shares[dest])
		end
	end
	-- Une destination restée pleine ne « rattrape » pas son retard en prenant tout ensuite
	if least < math.huge then
		for _, dest in order do
			if not isOpen[dest] then
				sent[dest] = math.max(sent[dest] or 0, least * shares[dest])
			end
		end
	end
	return Flux.pick(order, shares, sent, function(dest)
		return isOpen[dest]
	end)
end

-- Le prochain voyage à faire, ou nil. full : des produits attendent mais tout est plein.
-- job.flow : le flux dont il fait partie. sent[flux][destination] est tenu à jour par l'appelant (voir Transport.load).
function Transport.choose(config: any, data: any, sent: any): (any, boolean)
	local best, bestFill = nil, 0
	local blocked = false
	for _, source in config.FlowOrder do
		local flow, from = config.Flows[source], origin(config, source)
		if not data.owned[from] or Transport.count(data, from, flow.item) < config.Workers.porter.minLoad then
			continue
		end
		local dest = pick(config, data, source, sub(sent, source))
		if not dest then
			blocked = true
		else
			-- D'abord la sortie la plus près d'être pleine
			local full = Progression.value(config, data, from, "output") * Progression.crateSize(config, data, from)
			local fill = Transport.count(data, from, flow.item) / full
			if fill > bestFill then
				best, bestFill = { from = from, to = dest, item = flow.item, flow = source }, fill
			end
		end
	end
	if best then
		return best, false
	end
	-- Plus rien aux sorties : le stockage ravitaille les ateliers qui ont une part
	for _, source in config.FlowOrder do
		local item = config.Flows[source].item
		local shares = Transport.shares(config, data, source)
		for _, dest in Transport.destinations(config, data, source) do
			if dest ~= BARN and shares[dest] > 0 and Transport.count(data, BARN, item) >= 1 and open(config, data, dest, item) then
				return { from = BARN, to = dest, item = item }, false
			end
		end
	end
	return nil, blocked
end

----------------------------------------------------------------------------------------------------
-- Faire un voyage

local function giveBack(data: any, from: string, crate: any)
	if from == BARN then
		Caisses.store(data.barn, crate, math.huge)
	else
		Caisses.add(sub(data.output, from), crate.item, crate.rarity, crate.n)
	end
end

local function takeOne(config: any, data: any, from: string, item: string, limit: number): any
	local size = Transport.crateSize(config, data, item)
	if from ~= BARN then
		local crate = Caisses.take(sub(data.output, from), { item }, math.min(size, limit))
		if crate then
			crate.cap = size
		end
		return crate
	end
	for i = #data.barn, 1, -1 do
		local stored = data.barn[i]
		if stored.item == item then
			if stored.n <= limit then
				return table.remove(data.barn, i)
			end
			stored.n -= limit
			return { item = item, rarity = stored.rarity, n = limit, cap = stored.cap }
		end
	end
	return nil
end

-- Charge le porteur (au plus trips caisses, sans dépasser la place à l'arrivée). Renvoie les
-- caisses emportées, notées dans data.hauling[porter] ; liste vide : plus rien à faire là.
function Transport.load(config: any, data: any, porter: string, job: any, trips: number, sent: any): { any }
	local crates = {}
	local room = Transport.room(config, data, job.to, job.item)
	if job.to == BARN then
		trips = math.min(trips, freeSlots(config, data))
	end
	while #crates < trips and room >= 1 do
		local crate = takeOne(config, data, job.from, job.item, math.floor(room))
		if not crate then
			break
		end
		room -= crate.n
		table.insert(crates, crate)
	end
	if #crates > 0 then
		sub(data, "hauling")[porter] = { from = job.from, to = job.to, item = job.item, crates = crates }
		local counts = sent[job.flow or job.from]
		if counts then
			for _, crate in crates do
				counts[job.to] = (counts[job.to] or 0) + crate.n
			end
		end
	end
	return crates
end

-- Dépose ce que le porteur transporte. Ce qui n'a pas de place retourne d'où ça vient.
-- Renvoie le nombre d'objets déposés.
function Transport.unload(config: any, data: any, porter: string): number
	local load = data.hauling and data.hauling[porter]
	if not load then
		return 0
	end
	data.hauling[porter] = nil
	local delivered = 0
	for _, crate in load.crates do
		local n = crate.n
		local left = n
		if load.to == BARN then
			left = Caisses.store(data.barn, crate, Progression.value(config, data, BARN, "capacity"))
		elseif data.owned[load.to] then
			local limits = { [crate.item] = Progression.value(config, data, load.to, "input") }
			left = n - Caisses.pour({ crate }, sub(data.input, load.to), limits)
		end
		delivered += n - left
		if left > 0 then
			crate.n = left
			giveBack(data, load.from, crate)
		end
	end
	-- Ranger au stockage lui apporte de l'expérience
	if load.to == BARN and delivered > 0 then
		Progression.addXp(config, data, BARN, delivered)
	end
	return delivered
end

-- Range les graines que rapporte le livreur : seeds[culture] = combien de chaque rareté. Renvoie leur nombre.
function Transport.sow(data: any, load: any): number
	local total = 0
	for crop, seeds in load.seeds or {} do
		-- Un voyage commencé avant le maïs : la liste des graines de blé, sans culture
		if type(seeds) == "number" then
			data.seeds[crop] += seeds
			total += seeds
			continue
		end
		local stock = Semences.stock(data, crop)
		for rarity, n in seeds do
			stock[rarity] += n
			total += n
		end
	end
	return total
end

-- Ce que les porteurs ont sur le dos retourne d'où ça venait, et les graines du livreur, déjà payées, rejoignent la réserve :
-- à l'arrivée du joueur, ou pour un seul porteur (only) qui quitte son service
function Transport.recover(data: any, only: string?)
	data.hauling = data.hauling or {}
	for porter, load in data.hauling do
		if only and porter ~= only then
			continue
		end
		for _, crate in load.crates do
			giveBack(data, load.from, crate)
		end
		Transport.sow(data, load)
		data.hauling[porter] = nil
	end
end

----------------------------------------------------------------------------------------------------
-- Le joueur au stockage

-- Range les caisses portées, tant qu'il y a de la place. Renvoie le nombre d'objets rangés.
function Transport.store(config: any, data: any): number
	local capacity = Progression.value(config, data, BARN, "capacity")
	local stored = 0
	for i = #data.carried, 1, -1 do
		local crate = data.carried[i]
		local n = crate.n
		local left = Caisses.store(data.barn, crate, capacity)
		stored += n - left
		if left > 0 then
			crate.n = left
		else
			table.remove(data.carried, i)
		end
	end
	return stored
end

-- La ferme a-t-elle le bâtiment qui fait cet article ?
function Transport.produced(config: any, data: any, item: string): boolean
	for source, flow in config.Flows do
		if flow.item == item and Transport.active(config, data, source) then
			return true
		end
	end
	return false
end

-- Sort du stockage la caisse wanted, ou sans elle celle qui vaut le plus : "hands" (bras pleins) ou
-- "empty" sinon
function Transport.take(config: any, data: any, wanted: any?): (any, string?)
	if #data.carried >= Progression.carrySlots(config, data) then
		return nil, "hands"
	end
	local best, bestValue = if wanted then table.find(data.barn, wanted) else nil, 0
	if not best then
		for i, crate in data.barn do
			local value = config.Items[crate.item].price * config.Rarities[crate.rarity].price * crate.n
			if value > bestValue then
				best, bestValue = i, value
			end
		end
	end
	if not best then
		return nil, "empty"
	end
	local crate = table.remove(data.barn, best)
	table.insert(data.carried, crate)
	return crate, nil
end

-- Les mains ou le véhicule pleins, le joueur peut-il compléter une caisse entamée avec celles du stockage ?
function Transport.canTopUp(config: any, data: any): boolean
	return #data.carried >= Progression.carrySlots(config, data) and Caisses.fillable(data.carried, function(item, rarity)
		return Transport.rarities(data, item)[rarity]
	end)
end

-- Ce que propose l'invite devant les étagères du stockage : "take", en prendre ; plus de place, "topup", compléter celles que
-- l'on porte ; sinon "store", les ranger. Quand c'est autre chose, garder la touche les range aussi.
function Transport.offer(config: any, data: any): string
	if #data.carried < Progression.carrySlots(config, data) then
		return "take"
	end
	return if Transport.canTopUp(config, data) then "topup" else "store"
end

-- Complète les caisses entamées que porte le joueur avec celles du stockage, les moins remplies d'abord. Renvoie le nombre
-- d'objets ajoutés.
function Transport.topUp(data: any): number
	return Caisses.fill(data.carried, function(item, rarity, n)
		local got = 0
		while got < n do
			local least: number? = nil
			for i, crate in data.barn do
				if crate.item == item and crate.rarity == rarity and (not least or crate.n < data.barn[least].n) then
					least = i
				end
			end
			if not least then
				break
			end
			local crate = data.barn[least]
			local part = math.min(crate.n, n - got)
			crate.n -= part
			got += part
			if crate.n <= 0 then
				table.remove(data.barn, least)
			end
		end
		return got
	end)
end

-- Comme take mais, sur un véhicule, charge d'un coup toutes les caisses du même article qui tiennent dessus. Les caisses
-- entamées que l'on porte sont d'abord complétées. Renvoie le nombre de caisses prises, et pourquoi quand rien n'a bougé.
function Transport.takeAll(config: any, data: any, wanted: any?): (number, string?)
	local filled = Transport.topUp(data)
	local first, why = Transport.take(config, data, wanted)
	if not first then
		return 0, if filled > 0 then nil else why
	end
	local taken = 1
	while data.vehicle ~= "" do
		local following = nil
		for _, crate in data.barn do
			if crate.item == first.item then
				following = crate
				break
			end
		end
		if not following or not Transport.take(config, data, following) then
			break
		end
		taken += 1
	end
	return taken, nil
end

----------------------------------------------------------------------------------------------------
-- Chacun son tour

-- Où un porteur se tient ou se tiendra, et de quand à quand
export type Poste = { spot: { number }, from: number, to: number }

-- Secondes à patienter avant de partir pour spot, où il serait à l'heure at pendant seconds : le temps que ceux des postes y
-- aient fini. Deux porteurs ne se tiennent jamais l'un dans l'autre
function Transport.patience(postes: { Poste }, spot: { number }, at: number, seconds: number): number
	local late = 0
	for _ = 1, #postes do
		for _, poste in postes do
			if poste.spot == spot and at + late < poste.to and at + late + seconds > poste.from then
				late = poste.to - at
			end
		end
	end
	return late
end

return Transport
