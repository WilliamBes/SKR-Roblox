-- Village central : place, fontaine, échoppe du marchand, tableau des prix, commerces et maisons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Bloc = require(script.Parent.Bloc)
local Commerces = require(script.Parent.Commerces)
local Decor = require(script.Parent.Decor)
local Etals = require(script.Parent.Etals)
local Fontaine = require(script.Parent.Fontaine)
local Jardins = require(script.Parent.Jardins)
local Mobilier = require(script.Parent.Mobilier)
local Nature = require(script.Parent.Nature)
local Panneaux = require(script.Parent.Panneaux)
local Place = require(script.Parent.Place)
local Quartiers = require(script.Parent.Quartiers)
local Routes = require(script.Parent.Routes)
local Voirie = require(script.Parent.Voirie)

local Village = {}

local C = Palette.couleurs

-- Deux étals côte à côte : l'un achète les caisses du joueur, l'autre lui vend des sacs de graines
local function stalls(parent: Instance, sellBase: CFrame, seedBase: CFrame)
	local counter = Etals.etal(parent, sellBase, "marchand")
	Bloc.sign(counter, "sign_merchant", 13)
	Bloc.prompt(counter, "prompt_sell", "Vendre").MaxActivationDistance = 11
	local seedCounter = Etals.etal(parent, seedBase, "grainetier")
	Bloc.sign(seedCounter, "sign_seeds", 13)
	Bloc.prompt(seedCounter, "prompt_seeds", "Graines").MaxActivationDistance = 11
end

-- Point au sol d'un lieu de Config.Map, façade tournée vers le centre
local function facing(spot: { number }, height: number): CFrame
	local position = Vector3.new(spot[1], height, spot[2])
	return CFrame.lookAt(position, Vector3.new(0, height, 0))
end

function Village.build(parent: Instance)
	local village = Bloc.model(parent, "Village")
	local map = Config.Map
	local radius, floor = map.plaza / 2, Config.Ground.plaza
	Place.build(village)
	Fontaine.build(village, CFrame.new(0, floor, 0))

	stalls(village, facing(map.merchant, floor), facing(map.seedMerchant, floor))
	Panneaux.prix(village, facing(map.board, floor))
	Etals.marche(village, facing(map.market, 0))
	Commerces.vehicleShop(village, facing(map.vehicleShop, 0))
	Panneaux.classements(village, facing(map.rankings, 0))

	-- De la place à chacun de ces lieux : une vraie route pour le magasin de véhicules, un chemin fleuri pour les autres
	for _, place in map.places do
		local spot = Vector3.new(map[place.at][1], 0, map[place.at][2])
		local axis, reach = spot.Unit, spot.Magnitude + place.from
		if place.road then
			Routes.rue(village, axis, radius, reach, map.shopRoad.width, map.shopRoad.sidewalk)
		else
			Place.allee(village, axis * (radius - 0.1), axis * reach, map.alley)
		end
	end

	Quartiers.build(village)

	-- Bancs, lampadaires et bacs fleuris de la place, dans les quatre coins entre les rues, hors de l'entrée des chemins
	local function around(t: number, distance: number, height: number): Vector3
		local angle = math.rad(t)
		return Vector3.new(math.sin(angle) * distance, height, -math.cos(angle) * distance)
	end
	for _, spot in map.benches do
		local at = around(spot[1], spot[2], floor)
		Mobilier.banc(village, CFrame.lookAt(at, Vector3.new(0, floor, 0)))
	end
	for _, t in map.lamps do
		local at = around(t, radius - 2.6, floor)
		Voirie.lampadaire(village, at, -at)
	end
	for _, t in map.planters do
		Jardins.bac(village, CFrame.new(around(t, radius - 4.5, floor)))
	end
	-- Arbres, buissons et fleurs : semés partout où le sol est libre, jamais sur un passage ni contre une maison
	local random = Random.new(7)
	local edge = map.ring - map.roadWidth / 2 - map.sidewalk
	local trees: { Vector3 } = {}
	local function sow(count: number, room: number, place: (Vector3) -> ())
		local placed = 0
		for _ = 1, count * 12 do
			if placed >= count then
				return
			end
			local x, z = random:NextNumber(-edge, edge), random:NextNumber(-edge, edge)
			if Plan.libreVillage(Config, x, z, room) then
				placed += 1
				place(Vector3.new(x, 0, z))
			end
		end
	end
	sow(map.trees.village, 5.2, function(position)
		for _, other in trees do
			if (other - position).Magnitude < 12 then
				return
			end
		end
		table.insert(trees, position)
		Nature.tree(village, position, random, Nature.VILLAGE, random:NextNumber(0.85, 1.15))
	end)
	sow(map.bushes, 2.6, function(position)
		Nature.bush(village, position, random)
	end)
	sow(map.flowers, 1.8, function(position)
		Decor.flowers(village, position, random)
	end)
end

return Village
