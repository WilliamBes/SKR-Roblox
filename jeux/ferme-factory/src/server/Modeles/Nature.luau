-- Décor naturel : arbres, buissons, rochers, herbes, clôtures et chemins.
local Bloc = require(script.Parent.Bloc)

local Nature = {}

local TRUNK = Color3.fromRGB(120, 82, 52)
local LEAVES = { Color3.fromRGB(78, 150, 62), Color3.fromRGB(99, 172, 66), Color3.fromRGB(62, 128, 60), Color3.fromRGB(122, 180, 70) }
local STONE = Color3.fromRGB(150, 150, 155)
local WOOD = Color3.fromRGB(165, 118, 74)
local PATH = Color3.fromRGB(196, 160, 112)
local POST_CAP = Color3.fromRGB(196, 150, 100)
local NAIL = Color3.fromRGB(96, 100, 112)
local WEEDS = { Color3.fromRGB(122, 146, 62), Color3.fromRGB(160, 164, 78), Color3.fromRGB(98, 130, 54) }
local DRY_HEAD = Color3.fromRGB(206, 180, 110)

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

-- Rocher : un bloc principal, des éclats autour et un peu de mousse
function Nature.rock(parent: Instance, position: Vector3, random: Random)
	local size = Vector3.new(random:NextNumber(1, 2.6), random:NextNumber(0.7, 1.6), random:NextNumber(1, 2.4))
	local cf = CFrame.new(position + Vector3.new(0, size.Y * 0.35, 0)) * CFrame.Angles(random:NextNumber(-0.2, 0.2), random:NextNumber(0, 6), random:NextNumber(-0.2, 0.2))
	Bloc.part(parent, size, cf, STONE, Enum.Material.Slate)
	Bloc.ghost(Bloc.part(parent, size * 0.75, cf * CFrame.new(0, size.Y * 0.12, 0) * CFrame.Angles(0.5, 0.8, 0.4), STONE:Lerp(Color3.new(1, 1, 1), 0.12), Enum.Material.Slate))
	for i = 1, 2 do
		local offset = CFrame.new((i * 2 - 3) * size.X * 0.65, -size.Y * 0.2, random:NextNumber(-0.8, 0.8))
		Bloc.ghost(Bloc.part(parent, size * random:NextNumber(0.25, 0.4), cf * offset * CFrame.Angles(i, i * 2, 0), STONE, Enum.Material.Slate))
	end
	Bloc.ghost(Bloc.part(parent, Vector3.new(size.X * 0.6, 0.12, size.Z * 0.5), cf * CFrame.new(0.1, size.Y / 2 + 0.03, 0), LEAVES[1], Enum.Material.Grass))
end

-- Touffe de mauvaises herbes, avec parfois un épi sec
function Nature.weeds(parent: Instance, position: Vector3, random: Random)
	local yaw = random:NextNumber(0, 6.28)
	for i = 1, 6 do
		local height = random:NextNumber(0.8, 2)
		local low = CFrame.new(position) * CFrame.Angles(0, yaw + i * 1.05, 0) * CFrame.Angles(0, 0, random:NextNumber(0.1, 0.7))
		local color = WEEDS[i % #WEEDS + 1]
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.2, height, 0.07), low * CFrame.new(0, height / 2, 0), color, Enum.Material.Grass))
		if i <= 2 and height > 1.3 then
			Bloc.ghost(Bloc.part(parent, Vector3.new(0.26, 0.5, 0.2), low * CFrame.new(0, height + 0.2, 0), DRY_HEAD))
		end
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
	local along = CFrame.lookAt(Vector3.zero, direction).Rotation
	for i = 0, posts do
		local at = from + direction * (i / posts)
		local foot = CFrame.new(at) * along
		Bloc.part(parent, Vector3.new(0.8, 3, 0.8), foot * CFrame.new(0, 1.5, 0), WOOD, Enum.Material.Wood)
		-- Chapeau en pointe et clous
		Bloc.ghost(Bloc.part(parent, Vector3.new(1, 0.22, 1), foot * CFrame.new(0, 3.1, 0), POST_CAP, Enum.Material.Wood))
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.45, 0.3, 0.45), foot * CFrame.new(0, 3.3, 0) * CFrame.Angles(0, math.rad(45), 0), POST_CAP, Enum.Material.Wood))
		for _, height in { 1.3, 2.4 } do
			Bloc.ghost(Bloc.part(parent, Vector3.new(0.94, 0.14, 0.14), foot * CFrame.new(0, height, 0), NAIL, Enum.Material.Metal))
		end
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
	local cf = CFrame.lookAt(middle, middle + (to - from))
	local part = Bloc.part(parent, Vector3.new(width, 0.1, length), cf, PATH, Enum.Material.Ground)
	part.CastShadow = false
	-- Deux ornières et des cailloux le long des bords
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.9, 0.04, length - 1), cf * CFrame.new(side * width * 0.2, 0.05, 0), PATH:Lerp(Color3.new(0, 0, 0), 0.12), Enum.Material.Ground))
		for i = 1, math.floor(length / 4) do
			local size = 0.45 + (i * 7 % 5) * 0.1
			local at = cf * CFrame.new(side * (width / 2 + (i % 3) * 0.12), 0.1, -length / 2 + i * 4 - (side + 1)) * CFrame.Angles(0, i * 1.7, 0)
			Bloc.ghost(Bloc.part(parent, Vector3.new(size, size * 0.4, size * 0.7), at, STONE, Enum.Material.Slate))
		end
	end
end

return Nature
