-- Les bâtiments d'une ferme, dessinés d'après les améliorations en service (voir Progression.active) : chaque rang y change
-- quelque chose, et chaque bâtiment a son module. Pas encore acheté, il est en ruine (voir Ruines).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Abords = require(script.Parent.Abords)
local Bloc = require(script.Parent.Bloc)
local Boulangerie = require(script.Parent.Boulangerie)
local Etable = require(script.Parent.Etable)
local Grange = require(script.Parent.Grange)
local Irrigation = require(script.Parent.Irrigation)
local Moulin = require(script.Parent.Moulin)
local Patisserie = require(script.Parent.Patisserie)
local Poulailler = require(script.Parent.Poulailler)
local Reservoir = require(script.Parent.Reservoir)
local Ruines = require(script.Parent.Ruines)

local Batiments = {}

-- Ceux qui transforment : leur allure suit la part de leurs améliorations achetées (voir Progression.look)
local ATELIERS: { [string]: any } = { coop = Poulailler, mill = Moulin, bakery = Boulangerie, dairy = Etable, pastry = Patisserie }

-- Parcelles achetées que les tuyaux arrosent
local function arrosees(data: any): number
	return math.min(Progression.value(Config, data, "field", "plots"), Progression.value(Config, data, "tank", "pipes"))
end

-- Les tuyaux mènent l'eau à ce bâtiment
local function raccorde(key: string, data: any): boolean
	return ATELIERS[key] ~= nil and ATELIERS[key].eau ~= nil and Progression.active(data, "tank", "pipes") >= Config.Pipes.buildings
end

-- Ce dont dépend le dessin d'un bâtiment : s'il n'a pas changé, inutile de le refaire. data est nil pour une ferme libre
function Batiments.signature(key: string, data: any): string
	if not data or not data.owned[key] then
		return "ruine"
	end
	local parts: { any } = {}
	for _, branch in Config.Trees[key] do
		table.insert(parts, Progression.active(data, key, branch.key))
	end
	if ATELIERS[key] then
		table.insert(parts, Progression.look(Config, data, key))
	end
	-- La grainerie et la maison du fermier font partie des abords du champ
	if key == "field" then
		table.insert(parts, Progression.active(data, "player", "seeds"))
		table.insert(parts, tostring(data.owned.farmer == true))
	elseif key == "tank" then
		table.insert(parts, arrosees(data))
	elseif key == "barn" then
		table.insert(parts, tostring(data.owned.porter == true)) -- leurs diables
	elseif raccorde(key, data) then
		table.insert(parts, "eau")
	end
	return table.concat(parts, ".")
end

-- base : au sol, au centre du bâtiment, façade vers -Z ; data : sauvegarde du joueur. Renvoie nil s'il n'y a rien à voir
function Batiments.build(parent: Instance, key: string, base: CFrame, data: any): Model?
	if not data or not data.owned[key] then
		return if key == "field" then nil else Ruines.build(parent, key, base)
	end
	local ranks: { [string]: number } = {}
	for _, branch in Config.Trees[key] do
		ranks[branch.key] = Progression.active(data, key, branch.key)
	end
	local model = Bloc.model(parent, key)
	if key == "tank" then
		Reservoir.build(model, base, ranks)
		if ranks.pipes > 0 then
			Irrigation.build(model, base, ranks.pipes, arrosees(data))
		end
	elseif key == "field" then
		-- Les abords se placent depuis le centre de la ferme
		local at = Config.Farm.buildings.field.at
		Abords.build(model, base * CFrame.new(-at[1], 0, -at[2]), ranks, data.owned, Progression.active(data, "player", "seeds"))
	elseif key == "barn" then
		Grange.build(model, base, ranks, data.owned)
	else
		local look = Progression.look(Config, data, key)
		ATELIERS[key].build(model, base, ranks, look)
		if raccorde(key, data) then
			Irrigation.branchement(model, base * ATELIERS[key].eau(look))
		end
	end
	model.WorldPivot = base
	return model
end

-- Chaque bâtiment à chacun de ses rangs, un par fonction : à construire à blanc pour que ses formes soient prêtes avant
-- l'achat (voir Chantier)
function Batiments.essais(): { (Instance) -> () }
	local essais: { (Instance) -> () } = {}
	local owned: { [string]: boolean } = { farmer = true, porter = true, courier = true }
	for _, key in Config.BuildingOrder do
		owned[key] = true
	end
	local function essai(key: string, upgrades: { [string]: { [string]: number } })
		table.insert(essais, function(bin: Instance)
			Batiments.build(bin, key, CFrame.identity, { owned = owned, upgrades = upgrades })
		end)
	end
	local most = 0
	for _, tree in Config.Trees do
		for _, branch in tree do
			most = math.max(most, #branch.costs)
		end
	end
	for level = 0, most do
		local ranks: { [string]: { [string]: number } } = {}
		for key, tree in Config.Trees do
			ranks[key] = {}
			for _, branch in tree do
				ranks[key][branch.key] = math.min(level, #branch.costs)
			end
		end
		for _, key in Config.BuildingOrder do
			essai(key, ranks)
		end
	end
	-- Du forage sans plus de capacité : le tuyau d'arrivée entre dans la première cuve
	essai("tank", { tank = { drill = 1 } })
	return essais
end

Batiments.fallow = Ruines.friche

return Batiments
