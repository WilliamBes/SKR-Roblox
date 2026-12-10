-- Décor naturel : arbres, buissons, rochers, herbes, clôtures et chemins.
local Bloc = require(script.Parent.Bloc)

local Nature = {}

local TRUNK = Color3.fromRGB(120, 82, 52)
local LEAVES = { Color3.fromRGB(78, 150, 62), Color3.fromRGB(99, 172, 66), Color3.fromRGB(62, 128, 60), Color3.fromRGB(122, 180, 70) }
local STONE = Color3.fromRGB(150, 150, 155)
local WOOD = Color3.fromRGB(165, 118, 74)
local PATH = Color3.fromRGB(196, 160, 112)

local function leaf(random: Random): Color3
	return LEAVES[random:NextInteger(1, #LEAVES)]
end

-- Arbre rond ou sapin, au sol en position
function Nature.tree(parent: Instance, position: Vector3, random: Random)
	local model = Bloc.model(parent, "Arbre")
	local scale = random:NextNumber(0.8, 1.35)
	local base = CFrame.new(position)
	local trunk = Bloc.cylinder(model, 5 * scale, 1.4 * scale, base * CFrame.new(0, 2.5 * scale, 0), TRUNK, Enum.Material.Wood)
	trunk.CastShadow = false
	if random:NextNumber() < 0.4 then
		local color = Color3.fromRGB(52, 115, 72)
		for i, size in { 7, 5.4, 3.8, 2 } do
			local layer = Bloc.cylinder(model, 2.2 * scale, size * scale, base * CFrame.new(0, (4 + i * 1.9) * scale, 0), color:Lerp(Color3.fromRGB(110, 170, 90), (i - 1) * 0.12), Enum.Material.LeafyGrass)
			layer.CastShadow = true
		end
	else
		local color = leaf(random)
		Bloc.ball(model, 6.5 * scale, base * CFrame.new(0, 7 * scale, 0), color, Enum.Material.LeafyGrass)
		for _ = 1, 4 do
			local offset = Vector3.new(random:NextNumber(-2.4, 2.4), random:NextNumber(5.5, 9), random:NextNumber(-2.4, 2.4)) * scale
			local ball = Bloc.ball(model, random:NextNumber(3, 4.4) * scale, base * CFrame.new(offset), color:Lerp(leaf(random), 0.5), Enum.Material.LeafyGrass)
			Bloc.ghost(ball)
		end
	end
	-- Racines évasées au pied du tronc
	Bloc.ghost(Bloc.cylinder(model, 0.7 * scale, 2.2 * scale, base * CFrame.new(0, 0.35 * scale, 0), TRUNK, Enum.Material.Wood))
end

function Nature.bush(parent: Instance, position: Vector3, random: Random)
	local color = leaf(random)
	for i = 1, 3 do
		local size = random:NextNumber(1.4, 2.6)
		Bloc.ghost(Bloc.ball(parent, size, CFrame.new(position + Vector3.new((i - 2) * 1.1, size * 0.3, random:NextNumber(-0.6, 0.6))), color, Enum.Material.Grass))
	end
end

function Nature.rock(parent: Instance, position: Vector3, random: Random)
	local size = Vector3.new(random:NextNumber(1, 2.6), random:NextNumber(0.7, 1.6), random:NextNumber(1, 2.4))
	local cf = CFrame.new(position + Vector3.new(0, size.Y * 0.35, 0)) * CFrame.Angles(random:NextNumber(-0.2, 0.2), random:NextNumber(0, 6), random:NextNumber(-0.2, 0.2))
	Bloc.part(parent, size, cf, STONE, Enum.Material.Slate)
end

-- Touffe de mauvaises herbes
function Nature.weeds(parent: Instance, position: Vector3, random: Random)
	for _ = 1, 4 do
		local height = random:NextNumber(0.8, 2)
		local offset = Vector3.new(random:NextNumber(-0.8, 0.8), height / 2, random:NextNumber(-0.8, 0.8))
		local cf = CFrame.new(position + offset) * CFrame.Angles(random:NextNumber(-0.35, 0.35), random:NextNumber(0, 6), random:NextNumber(-0.35, 0.35))
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.25, height, 0.25), cf, Color3.fromRGB(128, 140, 66), Enum.Material.Grass))
	end
end

function Nature.flower(parent: Instance, position: Vector3, color: Color3)
	Bloc.ghost(Bloc.part(parent, Vector3.new(0.15, 0.8, 0.15), CFrame.new(position + Vector3.new(0, 0.4, 0)), Color3.fromRGB(80, 140, 60)))
	Bloc.ghost(Bloc.ball(parent, 0.6, CFrame.new(position + Vector3.new(0, 0.95, 0)), color))
end

-- Clôture en bois entre deux points au sol
function Nature.fence(parent: Instance, from: Vector3, to: Vector3)
	local direction = to - from
	local length = direction.Magnitude
	if length < 0.5 then
		return
	end
	local posts = math.max(1, math.floor(length / 7))
	for i = 0, posts do
		local at = from + direction * (i / posts)
		Bloc.part(parent, Vector3.new(0.8, 3, 0.8), CFrame.new(at + Vector3.new(0, 1.5, 0)), WOOD, Enum.Material.Wood)
	end
	local middle = (from + to) / 2
	for _, height in { 1.3, 2.4 } do
		local rail = Bloc.part(parent, Vector3.new(0.3, 0.4, length), CFrame.lookAt(middle + Vector3.new(0, height, 0), to + Vector3.new(0, height, 0)), WOOD, Enum.Material.Wood)
		rail.CastShadow = false
	end
end

-- Chemin de terre à plat entre deux points
function Nature.path(parent: Instance, from: Vector3, to: Vector3, width: number, lift: number?)
	local middle = (from + to) / 2 + Vector3.new(0, lift or 0.05, 0)
	local length = (to - from).Magnitude
	local part = Bloc.part(parent, Vector3.new(width, 0.1, length), CFrame.lookAt(middle, middle + (to - from)), PATH, Enum.Material.Ground)
	part.CastShadow = false
end

return Nature
