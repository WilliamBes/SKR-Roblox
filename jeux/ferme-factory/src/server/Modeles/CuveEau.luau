-- Cuve à eau de 1000 litres (voir assets/inspiration/tonne-1.png) : palette noire, cuve blanche aux
-- angles ronds, cage en tubes d'acier, plaque, bouchon et vanne bleue.
-- cf : au sol, au centre ; la vanne regarde vers -Z.
local Bloc = require(script.Parent.Bloc)

local CuveEau = {}

local SHELL = Color3.fromRGB(232, 236, 232)
local TUBE = Color3.fromRGB(132, 142, 156)
local PLATE = Color3.fromRGB(148, 163, 180)
local PLATE_DARK = Color3.fromRGB(105, 118, 136)
local BLACK = Color3.fromRGB(34, 36, 40)
local BLUE = Color3.fromRGB(40, 90, 200)
local RED = Color3.fromRGB(200, 60, 45)

CuveEau.WIDTH = 6
CuveEau.DEPTH = 5.4
CuveEau.HEIGHT = 6.3 -- palette comprise, bouchon non compris

local FOOT = 0.75 -- hauteur de la palette
local CORNER = 0.6 -- rayon des angles de la cuve
local BAR = 0.16 -- grosseur des tubes de la cage

function CuveEau.build(parent: Instance, cf: CFrame)
	local model = Bloc.model(parent, "CuveEau")
	local width, depth = CuveEau.WIDTH, CuveEau.DEPTH
	local bodyHeight = CuveEau.HEIGHT - FOOT

	local function solid(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
		return Bloc.part(model, size, cf * at, color, material)
	end
	local function detail(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
		return Bloc.ghost(Bloc.part(model, size, cf * at, color, material))
	end
	-- Cylindre couché d'avant en arrière, pour la vanne
	local function disc(length: number, diameter: number, at: CFrame, color: Color3, material: Enum.Material?): BasePart
		return Bloc.ghost(Bloc.cylinder(model, length, diameter, cf * at * CFrame.Angles(math.rad(90), 0, 0), color, material))
	end

	-- Palette : neuf pieds, trois semelles et un plateau, avec le cerclage d'acier par-dessus
	for _, x in { -1, 0, 1 } do
		detail(Vector3.new(1.05, 0.14, depth), CFrame.new(x * (width / 2 - 0.55), 0.07, 0), BLACK)
		for _, z in { -1, 0, 1 } do
			solid(Vector3.new(1, 0.42, 1), CFrame.new(x * (width / 2 - 0.55), 0.3, z * (depth / 2 - 0.55)), BLACK)
		end
	end
	solid(Vector3.new(width, 0.2, depth), CFrame.new(0, 0.6, 0), BLACK)
	detail(Vector3.new(width + 0.06, 0.1, depth + 0.06), CFrame.new(0, FOOT - 0.03, 0), TUBE, Enum.Material.Metal)

	-- Cuve : deux boîtes croisées et quatre montants ronds pour les angles
	local shellWidth, shellDepth = width - 0.4, depth - 0.4
	local shellHeight = bodyHeight - 0.25
	local middle = FOOT + shellHeight / 2
	solid(Vector3.new(shellWidth - CORNER * 2, shellHeight, shellDepth), CFrame.new(0, middle, 0), SHELL)
	local side = solid(Vector3.new(shellWidth, shellHeight, shellDepth - CORNER * 2), CFrame.new(0, middle, 0), SHELL)
	side.Name = "Cuve"
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Bloc.ghost(Bloc.cylinder(model, shellHeight, CORNER * 2, cf * CFrame.new(x * (shellWidth / 2 - CORNER), middle, z * (shellDepth / 2 - CORNER)), SHELL))
		end
	end

	-- Dessus : épaulement, col, bouchon noir cranté et nervures
	local top = FOOT + shellHeight
	detail(Vector3.new(shellWidth - 0.9, 0.18, shellDepth - 0.9), CFrame.new(0, top + 0.09, 0), SHELL)
	for _, x in { -1, 1 } do
		detail(Vector3.new(0.3, 0.08, shellDepth - 1.4), CFrame.new(x * 1.5, top + 0.2, 0), SHELL)
	end
	Bloc.ghost(Bloc.cylinder(model, 0.2, 1.6, cf * CFrame.new(0, top + 0.26, 0), SHELL))
	Bloc.ghost(Bloc.cylinder(model, 0.34, 1.25, cf * CFrame.new(0, top + 0.5, 0), BLACK))
	Bloc.ghost(Bloc.cylinder(model, 0.12, 0.8, cf * CFrame.new(0, top + 0.72, 0), BLACK))
	for i = 1, 8 do
		local turn = CFrame.Angles(0, i * math.pi / 4, 0)
		detail(Vector3.new(0.18, 0.34, 0.12), CFrame.new(0, top + 0.5, 0) * turn * CFrame.new(0, 0, -0.64), BLACK)
	end

	-- Cage : montants et ceintures sur les quatre faces
	local height = bodyHeight - 0.08
	local halfWidth, halfDepth = width / 2 - 0.1, depth / 2 - 0.1
	for _, face in { { halfDepth, width, 6, 0 }, { halfWidth, depth, 5, 90 } } do
		local reach, span, count, angle = face[1], face[2], face[3], face[4]
		for _, sign in { -1, 1 } do
			local turn = CFrame.Angles(0, math.rad(angle + (if sign > 0 then 180 else 0)), 0)
			for i = 0, count do
				local x = (i / count - 0.5) * (span - 0.3)
				detail(Vector3.new(BAR, height, BAR), turn * CFrame.new(x, FOOT + height / 2, -reach), TUBE, Enum.Material.Metal)
			end
			for i = 1, 4 do
				local y = FOOT + i * height / 4
				detail(Vector3.new(span - 0.2, BAR * 1.15, BAR), turn * CFrame.new(0, y - BAR / 2, -reach - 0.05), TUBE, Enum.Material.Metal)
			end
		end
	end
	-- Angles arrondis de la cage et traverses du dessus
	for _, x in { -halfWidth, halfWidth } do
		for _, z in { -halfDepth, halfDepth } do
			Bloc.ghost(Bloc.cylinder(model, height, BAR * 1.5, cf * CFrame.new(x, FOOT + height / 2, z), TUBE, Enum.Material.Metal))
			Bloc.ghost(Bloc.ball(model, BAR * 1.6, cf * CFrame.new(x, FOOT + height, z), TUBE, Enum.Material.Metal))
		end
	end
	for _, z in { -1.4, 1.4 } do
		detail(Vector3.new(width - 0.2, 0.12, 0.28), CFrame.new(0, FOOT + height + 0.02, z), TUBE, Enum.Material.Metal)
	end

	-- Plaque d'identification vissée sur la cage
	local plate = CFrame.new(-0.85, FOOT + height * 0.62, -halfDepth - 0.17)
	detail(Vector3.new(3.3, 2.05, 0.08), plate, PLATE, Enum.Material.Metal)
	detail(Vector3.new(3.05, 1.8, 0.02), plate * CFrame.new(0, 0, -0.05), PLATE, Enum.Material.SmoothPlastic)
	for i, length in { 1.1, 0.85, 0.5 } do
		detail(Vector3.new(length, 0.09, 0.02), plate * CFrame.new(-1.35 + length / 2, 0.75 - i * 0.2, -0.07), PLATE_DARK)
	end
	detail(Vector3.new(0.55, 0.45, 0.02), plate * CFrame.new(-1.05, -0.35, -0.07), PLATE_DARK)
	for _, x in { -1.52, 1.52 } do
		for _, y in { -0.9, 0.9 } do
			disc(0.08, 0.14, plate * CFrame.new(x, y, -0.06), TUBE, Enum.Material.Metal)
		end
	end
	disc(0.04, 0.16, CFrame.new(0.2, FOOT + height - 0.45, -shellDepth / 2 - 0.03), RED)

	-- Vanne : berceau d'acier, manchon, bouchon noir et poignée bleue
	local valve = CFrame.new(0, FOOT + 0.62, -halfDepth)
	disc(0.14, 1.75, valve * CFrame.new(0, -0.05, -0.02), TUBE, Enum.Material.Metal)
	detail(Vector3.new(2.3, 0.55, 0.1), valve * CFrame.new(0, -0.5, -0.02), TUBE, Enum.Material.Metal)
	disc(0.5, 0.85, valve * CFrame.new(0, 0, -0.3), SHELL)
	disc(0.34, 0.95, valve * CFrame.new(0, 0, -0.6), BLACK)
	disc(0.14, 0.6, valve * CFrame.new(0, 0, -0.8), BLACK)
	detail(Vector3.new(0.22, 0.5, 0.22), valve * CFrame.new(0, 0.6, -0.34), BLUE)
	detail(Vector3.new(1.05, 0.18, 0.34), valve * CFrame.new(0.3, 0.9, -0.34) * CFrame.Angles(0, 0, math.rad(-8)), BLUE)
	detail(Vector3.new(0.3, 0.3, 0.42), valve * CFrame.new(-0.2, 0.88, -0.34), BLUE)
end

return CuveEau
