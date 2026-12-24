-- Village central : place, fontaine, échoppe du marchand, tableau des prix, commerces et maisons. Il arrive zone par zone, du plus
-- proche des joueurs au plus loin (voir shared/Arrivage et services/Chantier).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arrivage = require(ReplicatedStorage.Shared.Arrivage)
local Config = require(ReplicatedStorage.Shared.Config)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Prairie = require(ReplicatedStorage.Shared.Prairie)
local Bloc = require(script.Parent.Bloc)
local Concession = require(script.Parent.Concession)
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

-- Entre les coins de la place, à cet angle et à cette distance du centre
local function around(t: number, distance: number, height: number): Vector3
	local angle = math.rad(t)
	return Vector3.new(math.sin(angle) * distance, height, -math.cos(angle) * distance)
end

local MAP, FLOOR = Config.Map, Config.Ground.plaza
local RADIUS = MAP.plaza / 2
local EDGE = MAP.ring - MAP.roadWidth / 2 - MAP.sidewalk -- du centre aux trottoirs de la boucle
local CENTER = { 0, 0 }

-- La fontaine et les deux étals. Marchand, Grainetier : voir MarketService et TutorialService
local function place(parent: Instance)
	Place.build(parent)
	Fontaine.build(parent, CFrame.new(0, FLOOR, 0))
	stalls(parent, facing(MAP.merchant, FLOOR), facing(MAP.seedMerchant, FLOOR))
end

-- De la place à chacun des lieux : une vraie route pour le magasin de véhicules, un chemin fleuri pour les autres. Puis les bancs, les
-- lampadaires et les bacs fleuris de la place, dans les quatre coins entre les rues, hors de l'entrée des chemins
local function rues(parent: Instance)
	for _, lieu in MAP.places do
		local spot = Vector3.new(MAP[lieu.at][1], 0, MAP[lieu.at][2])
		local axis, reach = spot.Unit, spot.Magnitude + lieu.from
		if lieu.road then
			Routes.rue(parent, axis, RADIUS, reach, MAP.shopRoad.width, MAP.shopRoad.sidewalk)
		else
			Place.allee(parent, axis * (RADIUS - 0.1), axis * reach, MAP.alley)
		end
	end
	local taken: { [number]: boolean } = {} -- bancs où les habitants viennent s'asseoir
	for _, who in Config.Villagers.people do
		for _, step in who.steps :: { any } do
			if step.bench then
				taken[step.bench] = true
			end
		end
	end
	for i, spot in MAP.benches do
		local at = around(spot[1], spot[2], FLOOR)
		Mobilier.banc(parent, CFrame.lookAt(at, Vector3.new(0, FLOOR, 0)), not taken[i])
	end
	-- Des moineaux picorent devant le banc de mamie et papi
	Bloc.repere(parent, "Moineaux", CFrame.new(around(MAP.crumbs[1], MAP.crumbs[2], FLOOR)))
	for _, t in MAP.lamps do
		local at = around(t, RADIUS - 2.6, FLOOR)
		Voirie.lampadaire(parent, at, -at)
	end
	for _, t in MAP.planters do
		Jardins.bac(parent, CFrame.new(around(t, RADIUS - 4.5, FLOOR)))
	end
end

-- Arbres, buissons et fleurs : semés partout où le sol est libre, jamais sur un passage ni contre une maison
local function plantes(parent: Instance, souffler: () -> ())
	local random = Random.new(7)
	local trees: { Vector3 } = {}
	local taken: { { number } } = {}
	-- room : distance aux chemins et aux jardins. radius : place d'une plante basse, à l'écart des autres et des bordures
	local function sow(count: number, room: number, radius: number?, plant: (Vector3) -> ())
		local placed = 0
		for _ = 1, count * 12 do
			if placed >= count then
				return
			end
			souffler()
			local x, z = random:NextNumber(-EDGE, EDGE), random:NextNumber(-EDGE, EDGE)
			if Plan.libreVillage(Config, x, z, room, radius ~= nil) and (not radius or Prairie.plante(taken, x, z, radius)) then
				placed += 1
				plant(Vector3.new(x, 0, z))
			end
		end
	end
	sow(MAP.trees.village, 5.2, nil, function(position)
		for _, other in trees do
			if (other - position).Magnitude < 12 then
				return
			end
		end
		table.insert(trees, position)
		table.insert(taken, { position.X, position.Z, 1.2 })
		Nature.tree(parent, position, random, Nature.VILLAGE, random:NextNumber(0.85, 1.15))
	end)
	sow(MAP.bushes, 1.9, 1.9, function(position)
		Nature.bush(parent, position, random)
	end)
	sow(MAP.flowers, 1.6, 1.6, function(position)
		Decor.flowers(parent, position, random)
	end)
end

function Village.zones(): { Arrivage.Zone }
	local zones: { Arrivage.Zone } = {}
	local function zone(cle: string, spot: { number }, rayon: number, batir: (Instance, () -> ()) -> ())
		table.insert(zones, { cle = cle, rang = Arrivage.DECOR, x = spot[1], z = spot[2], rayon = rayon, batir = batir })
	end
	zone("rues", CENTER, EDGE, rues)
	zone("place", CENTER, RADIUS, place)
	zone("prix", MAP.board, 8, function(parent)
		Panneaux.prix(parent, facing(MAP.board, FLOOR))
	end)
	zone("marche", MAP.market, 26, function(parent)
		Etals.marche(parent, facing(MAP.market, 0))
	end)
	zone("classements", MAP.rankings, 24, function(parent)
		Panneaux.classements(parent, facing(MAP.rankings, 0))
	end)
	zone("magasin", MAP.vehicleShop, 30, function(parent)
		Concession.build(parent, facing(MAP.vehicleShop, 0))
	end)
	for _, quartier in Quartiers.zones() do
		table.insert(zones, quartier)
	end
	zone("plantes", CENTER, EDGE, plantes)
	return zones
end

return Village
