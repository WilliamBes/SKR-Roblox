-- Les bâtiments d'une ferme, dessinés d'après les améliorations achetées : chaque achat y change quelque chose, et chaque
-- bâtiment a son module. Pas encore acheté, il est en ruine (voir Ruines).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Abords = require(script.Parent.Abords)
local Bloc = require(script.Parent.Bloc)
local Boulangerie = require(script.Parent.Boulangerie)
local Grange = require(script.Parent.Grange)
local Marquage = require(script.Parent.Marquage)
local Moulin = require(script.Parent.Moulin)
local Poulailler = require(script.Parent.Poulailler)
local Rayonnage = require(script.Parent.Rayonnage)
local Reservoir = require(script.Parent.Reservoir)
local Ruines = require(script.Parent.Ruines)

local Batiments = {}

-- Ceux qui transforment : leur allure suit la part de leurs améliorations achetées (voir Progression.look)
local ATELIERS: { [string]: any } = { coop = Poulailler, mill = Moulin, bakery = Boulangerie }

-- Ce dont dépend le dessin d'un bâtiment : s'il n'a pas changé, inutile de le refaire. data est nil pour une ferme libre
function Batiments.signature(key: string, data: any): string
	if not data or not data.owned[key] then
		return "ruine"
	end
	local parts: { any } = {}
	for _, branch in Config.Trees[key] do
		table.insert(parts, Progression.rank(data, key, branch.key))
	end
	-- La grainerie et la maison du fermier font partie des abords du champ
	if key == "field" then
		table.insert(parts, Progression.rank(data, "player", "seeds"))
		table.insert(parts, tostring(data.owned.farmer == true))
	end
	return table.concat(parts, ".")
end

-- base : au sol, au centre du bâtiment, façade vers -Z ; data : sauvegarde du joueur. Renvoie nil s'il n'y a rien à voir
function Batiments.build(parent: Instance, key: string, base: CFrame, data: any): Model?
	if not data or not data.owned[key] then
		return if key == "field" then nil else Ruines.build(parent, key, base)
	end
	local ranks = data.upgrades[key] or {}
	local model = Bloc.model(parent, key)
	if key == "tank" then
		Reservoir.build(model, base, ranks)
	elseif key == "field" then
		-- Les abords se placent depuis le centre de la ferme
		local at = Config.Farm.buildings.field.at
		Abords.build(model, base * CFrame.new(-at[1], 0, -at[2]), ranks, data.owned, Progression.rank(data, "player", "seeds"))
	elseif key == "barn" then
		Grange.build(model, base, ranks, data.owned)
	else
		ATELIERS[key].build(model, base, ranks, Progression.look(Config, data, key))
	end
	model.WorldPivot = base
	return model
end

-- Construit puis jette chaque bâtiment à tous ses rangs, en ruine, les friches et les zones de caisses, pour fabriquer
-- toutes leurs formes. À appeler au démarrage, avant Formes.fermer().
function Batiments.chauffer()
	local bin = Instance.new("Folder")
	local ranks: { [string]: { [string]: number } } = {}
	local data = { owned = { farmer = true, porter = true, courier = true }, upgrades = ranks }
	for _, key in Config.BuildingOrder do
		Batiments.build(bin, key, CFrame.identity, nil)
		data.owned[key] = true
	end
	for level = 0, 6 do
		for key, tree in Config.Trees do
			ranks[key] = {}
			for _, branch in tree do
				ranks[key][branch.key] = math.min(level, #branch.costs)
			end
		end
		for _, key in Config.BuildingOrder do
			Batiments.build(bin, key, CFrame.identity, data)
		end
	end
	-- Du forage sans plus de capacité : le tuyau d'arrivée entre dans la première cuve
	ranks.tank = { drill = 1 }
	Batiments.build(bin, "tank", CFrame.identity, data)
	for seed = 0, 1 do
		Ruines.friche(bin, CFrame.identity, seed)
	end
	Marquage.build(bin, CFrame.identity, Config.Farm.zone[1], Config.Farm.zone[2])
	Rayonnage.essai(bin)
	bin:Destroy()
end

Batiments.fallow = Ruines.friche

return Batiments
