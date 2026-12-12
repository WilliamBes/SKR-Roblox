-- L'allée principale d'une ferme : goudron marqué, bordures de pierre, bas-côtés de gravier, bouches
-- d'égout, passages aux allées de terre, bornes lumineuses et barrière au bout.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Bloc = require(script.Parent.Bloc)
local Routes = require(script.Parent.Routes)

local Allee = {}

local WHITE = Color3.fromRGB(230, 230, 222)
local YELLOW = Color3.fromRGB(246, 196, 55)
local STONE = Color3.fromRGB(196, 190, 178)
local STONE_DARK = Color3.fromRGB(168, 162, 152)
local GRAVEL = Color3.fromRGB(172, 150, 118)
local TAR = Color3.fromRGB(46, 48, 54)
local IRON = Color3.fromRGB(78, 82, 92)
local WOOD = Color3.fromRGB(150, 102, 62)
local RED = Color3.fromRGB(206, 68, 52)
local GLOW = Color3.fromRGB(255, 218, 140)

local TOP = Routes.TOP
local PAINT = TOP + 0.03
local CURB = 7 -- longueur d'un bloc de bordure

-- cf : centre de la ferme au sol ; from, to : début et fin de l'allée, en z depuis ce centre
function Allee.build(parent: Instance, cf: CFrame, from: number, to: number)
	local farm = Config.Farm
	local half = farm.laneWidth / 2
	local model = Bloc.model(parent, "Allee")
	local random = Random.new(97)

	local function piece(size: Vector3, x: number, y: number, z: number, color: Color3, material: Enum.Material?, turn: number?): Part
		return Bloc.ghost(Bloc.part(model, size, cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn or 0), 0), color, material))
	end
	-- Peinture ou plaque posée à plat ; top : hauteur de sa surface
	local function flat(width: number, length: number, x: number, z: number, top: number, color: Color3, material: Enum.Material?, turn: number?): Part
		return piece(Vector3.new(width, 0.1, length), x, top - 0.05, z, color, material, turn)
	end

	Routes.road(parent, (cf * CFrame.new(0, 0, from)).Position, (cf * CFrame.new(0, 0, to)).Position, farm.laneWidth)

	-- Rustines de goudron, sous la peinture
	for _ = 1, 14 do
		local x = random:NextNumber(-half + 2.5, half - 2.5)
		local z = random:NextNumber(from + 12, to - 8)
		flat(random:NextNumber(1.5, 3.5), random:NextNumber(2, 5), x, z, TOP + 0.008, TAR, Enum.Material.Asphalt, random:NextNumber(-8, 8))
	end

	-- Lignes de rive et pointillés du milieu
	for _, side in { -1, 1 } do
		flat(0.35, to - from - 2, side * (half - 1), (from + to) / 2, PAINT, WHITE)
	end
	local z = from + 16
	while z < to - 8 do
		flat(0.45, 4, 0, z, PAINT, YELLOW)
		z += 8
	end

	-- Passage piéton à l'entrée, puis deux flèches d'arrivée
	for i = -3, 3 do
		flat(1.1, 4.4, i * 2, from + 6, PAINT, WHITE)
	end
	flat(farm.laneWidth - 2.4, 0.7, 0, from + 10.2, PAINT, WHITE)

	-- Où la bordure s'ouvre : allées de terre des deux côtés, accès au garage à gauche
	local garageRoad = farm.garage[2] - 21
	local function open(side: number, at: number, length: number): boolean
		for _, path in farm.paths do
			if math.abs(at - path) < (farm.pathWidth + length) / 2 + 0.3 then
				return true
			end
		end
		return side < 0 and math.abs(at - garageRoad) < (10 + length) / 2 + 0.3
	end

	for _, side in { -1, 1 } do
		local index = 0
		local start = from + 0.5
		while start < to - 0.5 do
			local length = math.min(CURB, to - start)
			local at = start + length / 2
			index += 1
			if not open(side, at, length) then
				local color = if index % 2 == 0 then STONE else STONE_DARK
				piece(Vector3.new(0.75, 0.5, length - 0.14), side * (half + 0.38), 0.25, at, color, Enum.Material.Concrete)
				piece(Vector3.new(0.5, 0.08, length - 0.3), side * (half + 0.38), 0.53, at, color, Enum.Material.Concrete)
				flat(1.5, length, side * (half + 1.5), at, 0.13, GRAVEL, Enum.Material.Pebble)
			end
			start += CURB
		end

		-- Bouches d'égout au ras de la bordure
		for at = from + 34, to - 10, 58 do
			if not open(side, at, 3) then
				flat(1.3, 2.4, side * (half - 0.7), at, PAINT + 0.01, IRON, Enum.Material.DiamondPlate)
				for slot = -2, 2 do
					flat(1, 0.16, side * (half - 0.7), at + slot * 0.42, PAINT + 0.02, TAR)
				end
			end
		end

		-- Plots réfléchissants sur les lignes de rive
		for at = from + 14, to - 4, 12 do
			piece(Vector3.new(0.3, 0.12, 0.5), side * (half - 1.45), TOP + 0.06, at, if side < 0 then GLOW else WHITE, Enum.Material.Neon)
		end

		-- Bornes lumineuses sur le bas-côté
		for at = from + 24, to - 6, 34 do
			if not open(side, at, 3) then
				local x = side * (half + 1.7)
				Bloc.ghost(Bloc.cylinder(model, 0.3, 0.9, cf * CFrame.new(x, 0.25, at), STONE_DARK, Enum.Material.Concrete))
				Bloc.ghost(Bloc.cylinder(model, 1.7, 0.28, cf * CFrame.new(x, 1.2, at), IRON, Enum.Material.Metal))
				Bloc.ghost(Bloc.cylinder(model, 0.45, 0.5, cf * CFrame.new(x, 2.25, at), GLOW, Enum.Material.Neon))
				Bloc.ghost(Bloc.cylinder(model, 0.14, 0.9, cf * CFrame.new(x, 2.55, at), IRON, Enum.Material.Metal))
			end
		end
	end

	-- Passage peint à chaque croisement avec une allée de terre
	for _, path in farm.paths do
		for _, edge in { -1, 1 } do
			for i = -6, 6 do
				flat(0.6, 0.5, i * 1.05, path + edge * (farm.pathWidth / 2 + 0.6), PAINT, WHITE)
			end
		end
	end

	-- Plaques d'égout au milieu de la chaussée
	for _, spot in { { 3.6, from + 52 }, { -3.8, from + 148 }, { 3.2, to - 34 } } do
		Bloc.ghost(Bloc.cylinder(model, 0.1, 2.6, cf * CFrame.new(spot[1], PAINT - 0.04, spot[2]), IRON, Enum.Material.DiamondPlate))
		Bloc.ghost(Bloc.cylinder(model, 0.1, 2, cf * CFrame.new(spot[1], PAINT - 0.03, spot[2]), TAR, Enum.Material.Metal))
		for _, turn in { 0, 90 } do
			flat(0.14, 1.8, spot[1], spot[2], PAINT + 0.03, IRON, Enum.Material.Metal, turn)
		end
	end

	-- Barrière au bout : poteaux, deux lisses à bandes rouges et blanches, lampes
	local end_ = to + 0.6
	for _, x in { -half + 0.4, 0, half - 0.4 } do
		piece(Vector3.new(0.6, 2.6, 0.6), x, 1.3, end_, WOOD, Enum.Material.Wood)
		piece(Vector3.new(0.75, 0.2, 0.75), x, 2.7, end_, IRON, Enum.Material.Metal)
		piece(Vector3.new(0.35, 0.35, 0.35), x, 2.97, end_, RED, Enum.Material.Neon)
	end
	local width = farm.laneWidth - 0.8
	local stripes = 8
	for _, y in { 1.1, 2.05 } do
		for i = 1, stripes do
			local x = -width / 2 + (i - 0.5) * width / stripes
			piece(Vector3.new(width / stripes, 0.5, 0.25), x, y, end_ - 0.42, if i % 2 == 0 then WHITE else RED, Enum.Material.WoodPlanks)
		end
	end
	-- La barrière arrête le joueur
	local block = Bloc.part(model, Vector3.new(farm.laneWidth, 2.4, 0.5), cf * CFrame.new(0, 1.2, end_ - 0.3), RED)
	block.Transparency = 1
	block.CastShadow = false
end

return Allee
