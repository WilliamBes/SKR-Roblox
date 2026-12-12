-- Habille le terrain d'une ferme : pelouse nuancée, touffes, fleurs, cailloux, objets près de l'entrée
-- et portail. Les semis évitent les routes, les parcelles, les bâtiments et les zones au sol.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)

local Jardin = {}

local STONE = Color3.fromRGB(165, 162, 158)
local WOOD = Color3.fromRGB(120, 82, 52)
local IRON = Color3.fromRGB(62, 66, 78)

-- Vrai si un disque de rayon radius autour de (x, z), depuis le centre de la ferme, est sur l'herbe libre
local function free(x: number, z: number, radius: number): boolean
	local farm = Config.Farm
	local function box(cx: number, cz: number, halfWidth: number, halfDepth: number): boolean
		return math.abs(x - cx) < halfWidth + radius and math.abs(z - cz) < halfDepth + radius
	end
	local halfWidth, halfDepth = Config.Map.farmWidth / 2, Config.Map.farmDepth / 2
	if math.abs(x) > halfWidth - 2 - radius or math.abs(z) > halfDepth - 2 - radius then
		return false
	end
	local lane = farm.laneWidth / 2 + 1
	local garage = farm.garage
	if box(0, (farm.laneEnd - halfDepth) / 2, lane, (farm.laneEnd + halfDepth) / 2) or box(garage[1], garage[2], 19, 17) or box((garage[1] + 16 - lane) / 2, garage[2] - 21, (-lane - garage[1] - 16) / 2, 6) then
		return false
	end
	for _, path in farm.paths do
		if math.abs(z - path) < farm.pathWidth / 2 + 1 + radius then
			return false
		end
	end
	local parcel = Config.Field.size * farm.tile / 2 + 2
	for _, spot in farm.parcels do
		if box(spot[1], spot[2], parcel, parcel) then
			return false
		end
	end
	for key, building in farm.buildings do
		if key ~= "field" and box(building.at[1], building.at[2], 20, 15) then
			return false
		end
		for _, name in { "fill", "input", "output", "panel" } do
			local spot = (building :: any)[name]
			if spot and box(spot[1], spot[2], 6, 5) then
				return false
			end
		end
	end
	for _, spot in farm.buttons do
		if box(spot[1], spot[2], 6, 6) then
			return false
		end
	end
	return true
end

local function sow(cf: CFrame, random: Random, count: number, radius: number, place: (Vector3, number) -> ())
	local halfWidth, halfDepth = Config.Map.farmWidth / 2, Config.Map.farmDepth / 2
	local placed = 0
	for _ = 1, count * 4 do
		if placed >= count then
			return
		end
		local x = random:NextNumber(-halfWidth, halfWidth)
		local z = random:NextNumber(-halfDepth, halfDepth)
		if free(x, z, radius) then
			placed += 1
			place((cf * CFrame.new(x, 0.07, z)).Position, placed)
		end
	end
end

-- Portail : deux poteaux sur socle de pierre, petit toit, lanternes et contrefiches.
-- Renvoie la planche qui porte le nom du propriétaire.
local function gate(parent: Instance, cf: CFrame, halfGate: number): Part
	for _, side in { -1, 1 } do
		local x = side * halfGate
		Bloc.part(parent, Vector3.new(2.4, 1.4, 2.4), cf * CFrame.new(x, 0.7, 0), STONE, Enum.Material.Cobblestone)
		Bloc.ghost(Bloc.part(parent, Vector3.new(2.7, 0.3, 2.7), cf * CFrame.new(x, 1.5, 0), STONE, Enum.Material.Concrete))
		Bloc.part(parent, Vector3.new(1.6, 14, 1.6), cf * CFrame.new(x, 7, 0), WOOD, Enum.Material.Wood)
		for _, y in { 2.3, 10.4 } do
			Bloc.ghost(Bloc.part(parent, Vector3.new(1.8, 0.35, 1.8), cf * CFrame.new(x, y, 0), IRON, Enum.Material.Metal))
		end
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.6, 4, 0.6), cf * CFrame.new(x - side * 1.6, 9.6, 0) * CFrame.Angles(0, 0, side * math.rad(45)), WOOD, Enum.Material.Wood))
		-- Lanterne sur le devant
		local lamp = cf * CFrame.new(x, 7.2, -1.5)
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.18, 0.18, 1), lamp * CFrame.new(0, 1, 0.5), IRON, Enum.Material.Metal))
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.7, 0.9, 0.7), lamp, Color3.fromRGB(255, 214, 130), Enum.Material.Neon))
		for _, y in { -0.55, 0.55 } do
			Bloc.ghost(Bloc.part(parent, Vector3.new(0.95, 0.2, 0.95), lamp * CFrame.new(0, y, 0), IRON, Enum.Material.Metal))
		end
	end
	Bloc.roof(parent, halfGate * 2 + 4, 1.8, 3.4, cf * CFrame.new(0, 14.3, 0), Color3.fromRGB(190, 70, 56))
	local board = Bloc.part(parent, Vector3.new(halfGate * 2 + 1.6, 3.2, 0.9), cf * CFrame.new(0, 12.6, 0), Color3.fromRGB(240, 222, 180), Enum.Material.Wood)
	for _, y in { -1.75, 1.75 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(halfGate * 2 + 1.8, 0.35, 1.1), cf * CFrame.new(0, 12.6 + y, 0), WOOD, Enum.Material.Wood))
	end
	return board
end

-- cf : centre de la ferme au sol
function Jardin.build(parent: Instance, cf: CFrame, seed: number, halfGate: number): Part
	local settings = Config.Farm.decor
	local random = Random.new(seed * 131)
	local garden = Bloc.folder(parent, "Jardin")
	sow(cf, random, settings.lawnPatches, 7, function(position, i)
		Decor.lawnPatch(garden, position, random:NextNumber(7, 14), i * 0.0012, random)
	end)
	sow(cf, random, settings.tufts, 0.5, function(position)
		Decor.tuft(garden, position, random)
	end)
	sow(cf, random, settings.flowerPatches, 2, function(position)
		Decor.flowers(garden, position, random)
	end)
	sow(cf, random, settings.pebbles, 0.5, function(position)
		Decor.pebble(garden, position, random)
	end)

	-- Coin de travail de part et d'autre de l'entrée
	local edge = -Config.Map.farmDepth / 2
	local function at(x: number, z: number, turn: number): CFrame
		return cf * CFrame.new(x, 0.07, edge + z) * CFrame.Angles(0, math.rad(turn), 0)
	end
	Decor.mailbox(garden, at(-13.5, 4, 0))
	Decor.hayBale(garden, at(15, 6, 8))
	Decor.hayBale(garden, at(18.8, 6.4, -6))
	Decor.hayBale(garden, at(16.8, 6.2, 3) * CFrame.new(0, 1.9, 0))
	Decor.barrel(garden, at(23, 5.5, 0))
	Decor.barrel(garden, at(25, 7, 0))
	Decor.wheelbarrow(garden, at(14, 13, 115))
	for i, spot in { { -16, 5, 1.8 }, { -18.2, 6.4, 2.4 }, { -17, 8.4, 1.4 } } do
		Decor.pumpkin(garden, at(spot[1], spot[2], i * 50), spot[3])
	end

	return gate(parent, cf * CFrame.new(0, 0, edge), halfGate)
end

return Jardin
