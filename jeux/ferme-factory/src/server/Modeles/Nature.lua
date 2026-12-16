-- Décor naturel : arbres, buissons, rochers, herbes, clôtures et chemins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)

local Nature = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local SLATE = Enum.Material.Slate

local LEAVES = { C.feuille, Palette.clair(C.feuille, 0.16), Palette.sombre(C.feuille, 0.12), Palette.clair(C.herbe, 0.06) }
local WEEDS = { Palette.sombre(C.herbe, 0.12), Palette.sombre(C.herbe, 0.03), Palette.sombre(C.feuille, 0.14) }
-- Couleurs permises pour les fleurs : la couleur demandée est ramenée à la plus proche
local PETALS = { C.creme, C.jaune, C.orange, C.rouge, C.rose, C.violet, C.bleuClair }

-- Étages d'un sapin : diamètre, hauteur, largeur du haut, hauteur du centre
local PINE = { { 6.6, 3.8, 0.15, 4.3 }, { 5.1, 3.6, 0.1, 6.6 }, { 3.6, 3.8, 0, 8.9 } }
-- Feuillage d'un arbre rond : décalage, puis taille. Le premier est la couronne.
local CROWN = {
	{ 0, 7.6, 0, 7, 5.6, 7 },
	{ 2.5, 6.4, -0.4, 4.6, 3.6, 4.6 },
	{ -2.5, 6.1, 0.5, 4.8, 3.6, 4.8 },
	{ 0.2, 9, 0.7, 4.4, 3.4, 4.4 },
}
-- Directions des pommes depuis le centre de la couronne
local APPLES = { Vector3.new(-0.6, 0.3, -0.8), Vector3.new(0.5, 0.55, -0.7), Vector3.new(0.9, -0.1, 0.45), Vector3.new(-0.55, 0.2, 0.8) }

local function leaf(random: Random): Color3
	return LEAVES[random:NextInteger(1, #LEAVES)]
end

-- Arbre rond (parfois un pommier) ou sapin, au sol en position
function Nature.tree(parent: Instance, position: Vector3, random: Random)
	local model = Bloc.model(parent, "Arbre")
	local scale = random:NextNumber(0.8, 1.35)
	local base = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
	if random:NextNumber() < 0.4 then
		Bloc.taper(model, 3.4 * scale, 1.6 * scale, 0.7, base * CFrame.new(0, 1.7 * scale, 0), C.tronc, WOOD, 6).CastShadow = false
		for i, tier in PINE do
			local cf = base * CFrame.new(0, tier[4] * scale, 0) * CFrame.Angles(0, i * 0.4, 0)
			local layer = Bloc.taper(model, tier[2] * scale, tier[1] * scale, tier[3], cf, Palette.clair(C.sapin, (i - 1) * 0.08), nil, 8)
			layer.CastShadow = i < #PINE
		end
		return
	end
	-- Tronc évasé au pied, à six pans
	Bloc.taper(model, 6 * scale, 2.2 * scale, 0.55, base * CFrame.new(0, 3 * scale, 0), C.tronc, WOOD, 6).CastShadow = false
	local color = leaf(random)
	local seed = random:NextInteger(0, 4)
	for i, clump in CROWN do
		local size = Vector3.new(clump[4], clump[5], clump[6]) * scale
		local cf = base * CFrame.new(Vector3.new(clump[1], clump[2], clump[3]) * scale) * CFrame.Angles(0, i * 1.3, 0)
		local tint = if i == 1 then color elseif i % 2 == 0 then Palette.sombre(color, 0.07) else Palette.clair(color, 0.08)
		local foliage = Bloc.facets(model, "feuillage", size, cf, tint, seed + i)
		if i > 1 then
			Bloc.ghost(foliage)
		end
	end
	if random:NextNumber() < 0.12 then
		for _, direction in APPLES do
			local at = Vector3.new(0, 7.6, 0) + direction.Unit * Vector3.new(3.25, 2.6, 3.25)
			Bloc.ghost(Bloc.ball(model, 0.85 * scale, base * CFrame.new(at * scale), C.rouge))
		end
	end
end

function Nature.bush(parent: Instance, position: Vector3, random: Random)
	local color = leaf(random)
	local scale = random:NextNumber(0.75, 1.15)
	local base = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(-0.6, 0.6), 0)
	local seed = random:NextInteger(0, 4)
	Bloc.ghost(Bloc.facets(parent, "feuillage", Vector3.new(2.8, 2.1, 2.6) * scale, base * CFrame.new(0, 0.75 * scale, 0), color, seed))
	local side = base * CFrame.new(Vector3.new(1.4, 0.55, -0.4) * scale)
	Bloc.ghost(Bloc.facets(parent, "feuillage", Vector3.new(1.9, 1.5, 1.8) * scale, side, Palette.clair(color, 0.1), seed + 1))
end

-- Rocher à facettes, un éclat à côté et un peu de mousse
function Nature.rock(parent: Instance, position: Vector3, random: Random)
	local size = Vector3.new(random:NextNumber(1.3, 3), random:NextNumber(0.9, 1.9), random:NextNumber(1.2, 2.7))
	local cf = CFrame.new(position + Vector3.new(0, size.Y * 0.32, 0)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	local seed = random:NextInteger(0, 4)
	Bloc.facets(parent, "rocher", size, cf, C.pierre, seed, SLATE)
	local chip = cf * CFrame.new(size.X * 0.62, -size.Y * 0.18, random:NextNumber(-0.6, 0.6))
	Bloc.ghost(Bloc.facets(parent, "caillou", size * 0.45, chip, Palette.sombre(C.pierre, 0.1), seed + 1, SLATE))
	local moss = cf * CFrame.new(-size.X * 0.08, size.Y * 0.36, 0)
	Bloc.ghost(Bloc.facets(parent, "caillou", Vector3.new(size.X * 0.6, size.Y * 0.3, size.Z * 0.6), moss, C.feuille, seed + 2))
end

-- Touffe de mauvaises herbes pointues, avec parfois un épi sec
function Nature.weeds(parent: Instance, position: Vector3, random: Random)
	local yaw = random:NextNumber(0, 6.28)
	for i = 1, 4 do
		local height = random:NextNumber(0.9, 2)
		local low = CFrame.new(position) * CFrame.Angles(0, yaw + i * 1.6, 0) * CFrame.Angles(0, 0, random:NextNumber(0.1, 0.6))
		Decor.blade(parent, 0.4, height, 0.18, low * CFrame.new(0, height / 2, 0), WEEDS[i % #WEEDS + 1])
		if i == 1 and height > 1.4 then
			Decor.blade(parent, 0.3, 0.6, 0.26, low * CFrame.new(0, height + 0.1, 0), C.paille)
		end
	end
end

-- Fleur cubique sur sa tige
function Nature.flower(parent: Instance, position: Vector3, color: Color3)
	local petals = PETALS[1]
	local best = math.huge
	for _, candidate in PETALS do
		local gap = Vector3.new(candidate.R - color.R, candidate.G - color.G, candidate.B - color.B).Magnitude
		if gap < best then
			petals, best = candidate, gap
		end
	end
	Bloc.ghost(Bloc.part(parent, Vector3.new(0.15, 0.75, 0.15), CFrame.new(position + Vector3.new(0, 0.37, 0)), C.feuille))
	local head = CFrame.new(position + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0.15, (position.X + position.Z) % 3, 0.15)
	Bloc.ghost(Bloc.box(parent, Vector3.new(0.6, 0.36, 0.6), head, petals))
end

-- Clôture en bois entre deux points au sol : poteaux à chapeau pointu, deux lisses un peu de travers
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
		Bloc.box(parent, Vector3.new(0.7, 3, 0.7), foot * CFrame.new(0, 1.5, 0), C.bois, WOOD, { arete = 0.1 })
		-- Chapeau en pointe : à quatre pans, il n'occupe que 0,71 fois sa taille
		Bloc.ghost(Bloc.taper(parent, 0.45, 1, 0, foot * CFrame.new(0, 3.22, 0), C.boisClair, WOOD, 4))
		if i > 0 then
			local previous = from + direction * ((i - 1) / posts)
			local middle = (previous + at) / 2
			for row, height in { 1.2, 2.35 } do
				local lift = Vector3.new(0, height, 0)
				local tilt = ((i * 7 + row) % 3 - 1) * 0.022
				local cf = CFrame.lookAt(middle + lift, at + lift) * CFrame.Angles(tilt, 0, 0)
				local rail = Bloc.part(parent, Vector3.new(0.24, 0.5, length / posts), cf, if row == 2 then C.creme else C.boisClair, WOOD)
				rail.CastShadow = false
			end
		end
	end
end

-- Chemin de terre battue à plat entre deux points, aux bords irréguliers
function Nature.path(parent: Instance, from: Vector3, to: Vector3, width: number, lift: number?)
	local middle = (from + to) / 2 + Vector3.new(0, lift or 0.05, 0)
	local length = (to - from).Magnitude
	local cf = CFrame.lookAt(middle, middle + (to - from))
	local part = Bloc.part(parent, Vector3.new(width - 1, 0.1, length), cf, C.chemin)
	part.CastShadow = false
	-- Galettes à 9 ou 11 côtés, très plates, juste sous le dessus de la dalle : elles cassent les bords
	local function blob(diameter: number, x: number, z: number, i: number)
		local at = cf * CFrame.new(x, 0.016 - (i % 2) * 0.004, z) * CFrame.Angles(0, i * 1.7, 0)
		Bloc.ghost(Bloc.taper(parent, 0.06, diameter, 1, at, C.chemin, nil, if i % 2 == 0 then 9 else 11))
	end
	local steps = math.max(1, math.ceil(length / 7))
	for _, side in { -1, 1 } do
		for i = 0, steps do
			local diameter = width * (0.55 + (i * 7 % 5) * 0.035)
			local x = side * (width / 2 - diameter / 2 + 0.3 + (i * 3 % 4) * 0.2)
			blob(diameter, x, (i / steps - 0.5) * length + side, i + side + 1)
		end
		blob(width, 0, side * length / 2, side + 3)
	end
	-- Quelques cailloux le long des bords
	for i = 1, math.floor(length / 13) do
		local side = if i % 2 == 0 then 1 else -1
		local size = 0.5 + (i * 7 % 5) * 0.11
		local at = cf * CFrame.new(side * (width / 2 + 0.5), 0.1, -length / 2 + i * 13 - 5) * CFrame.Angles(0, i * 1.7, 0)
		Bloc.ghost(Bloc.facets(parent, "caillou", Vector3.new(size, size * 0.55, size * 0.75), at, C.pierre, i, SLATE))
	end
end

return Nature
