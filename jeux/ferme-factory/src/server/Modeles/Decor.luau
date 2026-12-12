-- Petits décors d'une ferme : herbe, fleurs, bottes de paille, tonneaux, brouette, bordure de champ.
-- Tout se traverse et rien ne porte d'ombre, sauf les gros objets.
local Bloc = require(script.Parent.Bloc)

local Decor = {}

local BLADES = { Color3.fromRGB(104, 160, 58), Color3.fromRGB(148, 196, 76), Color3.fromRGB(122, 178, 66) }
local PATCHES = { Color3.fromRGB(118, 162, 72), Color3.fromRGB(140, 182, 82), Color3.fromRGB(148, 170, 76) }
local PETALS = { Color3.fromRGB(255, 255, 250), Color3.fromRGB(255, 208, 60), Color3.fromRGB(240, 105, 130), Color3.fromRGB(165, 130, 235) }
local PEBBLE = Color3.fromRGB(176, 170, 160)
local WOOD = Color3.fromRGB(178, 128, 80)
local DARK_WOOD = Color3.fromRGB(122, 84, 54)
local ROPE = Color3.fromRGB(214, 188, 134)
local STRAW = Color3.fromRGB(236, 198, 92)
local STRAW_DARK = Color3.fromRGB(206, 164, 68)
local METAL = Color3.fromRGB(120, 128, 142)
local RED = Color3.fromRGB(206, 76, 62)

-- Pièce sans collision ni ombre
local function thin(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	return Bloc.ghost(Bloc.part(parent, size, cf, color, material))
end

local function oval(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = thin(parent, size, cf, color, material)
end

-- Touffe d'herbe
function Decor.tuft(parent: Instance, position: Vector3, random: Random)
	local color = BLADES[random:NextInteger(1, #BLADES)]
	local yaw = random:NextNumber(0, 6.28)
	for i = 0, 2 do
		local height = random:NextNumber(0.5, 1.15)
		local cf = CFrame.new(position) * CFrame.Angles(0, yaw + i * 2.1, 0) * CFrame.Angles(0, 0, random:NextNumber(0.15, 0.6))
		thin(parent, Vector3.new(0.14, height, 0.05), cf * CFrame.new(0, height / 2, 0), color)
	end
end

-- Quelques fleurs serrées de la même couleur
function Decor.flowers(parent: Instance, position: Vector3, random: Random)
	local color = PETALS[random:NextInteger(1, #PETALS)]
	for _ = 1, random:NextInteger(3, 5) do
		local height = random:NextNumber(0.55, 0.95)
		local at = CFrame.new(position + Vector3.new(random:NextNumber(-1.2, 1.2), 0, random:NextNumber(-1.2, 1.2)))
		thin(parent, Vector3.new(0.09, height, 0.09), at * CFrame.new(0, height / 2, 0), BLADES[1])
		oval(parent, Vector3.new(0.4, 0.07, 0.16), at * CFrame.new(0, height * 0.4, 0) * CFrame.Angles(0, random:NextNumber(0, 6), 0.4), BLADES[2])
		local head = at * CFrame.new(0, height, 0) * CFrame.Angles(random:NextNumber(-0.25, 0.25), 0, random:NextNumber(-0.25, 0.25))
		for i = 0, 2 do
			oval(parent, Vector3.new(0.58, 0.1, 0.24), head * CFrame.Angles(0, i * math.pi / 3, 0), color)
		end
		oval(parent, Vector3.new(0.2, 0.18, 0.2), head * CFrame.new(0, 0.05, 0), if color == PETALS[2] then DARK_WOOD else PETALS[2])
	end
end

function Decor.pebble(parent: Instance, position: Vector3, random: Random)
	local size = random:NextNumber(0.3, 0.8)
	local cf = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	oval(parent, Vector3.new(size, size * 0.45, size * 0.75), cf * CFrame.new(0, size * 0.12, 0), PEBBLE:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.2)), Enum.Material.Slate)
end

-- Tache plus claire ou plus sombre dans l'herbe ; lift évite que deux taches scintillent
function Decor.lawnPatch(parent: Instance, position: Vector3, diameter: number, lift: number, random: Random)
	local color = PATCHES[random:NextInteger(1, #PATCHES)]
	Bloc.ghost(Bloc.cylinder(parent, 0.02, diameter, CFrame.new(position + Vector3.new(0, lift, 0)), color, Enum.Material.LeafyGrass))
end

-- Botte de paille ficelée. cf : au sol, au centre
function Decor.hayBale(parent: Instance, cf: CFrame)
	Bloc.part(parent, Vector3.new(3.4, 1.9, 2.1), cf * CFrame.new(0, 0.95, 0), STRAW, Enum.Material.Grass)
	for _, x in { -0.9, 0.9 } do
		thin(parent, Vector3.new(0.16, 2, 2.2), cf * CFrame.new(x, 0.95, 0), DARK_WOOD, Enum.Material.Fabric)
	end
	for i = -2, 2 do
		for _, side in { -1, 1 } do
			thin(parent, Vector3.new(0.7, 0.08, 0.08), cf * CFrame.new(side * 1.85, 0.95 + i * 0.3, i * 0.35) * CFrame.Angles(0, i * 0.2, i * 0.25), STRAW_DARK)
		end
		thin(parent, Vector3.new(3.2, 0.05, 0.07), cf * CFrame.new(0, 1.92, i * 0.4), STRAW_DARK)
	end
end

function Decor.barrel(parent: Instance, cf: CFrame)
	Bloc.cylinder(parent, 2.4, 1.7, cf * CFrame.new(0, 1.2, 0), WOOD, Enum.Material.WoodPlanks)
	Bloc.ghost(Bloc.cylinder(parent, 1.2, 1.9, cf * CFrame.new(0, 1.2, 0), WOOD, Enum.Material.WoodPlanks))
	for _, y in { 0.25, 0.75, 1.65, 2.15 } do
		Bloc.ghost(Bloc.cylinder(parent, 0.14, if y > 0.5 and y < 2 then 1.96 else 1.8, cf * CFrame.new(0, y, 0), METAL, Enum.Material.Metal))
	end
	Bloc.ghost(Bloc.cylinder(parent, 0.06, 1.4, cf * CFrame.new(0, 2.42, 0), DARK_WOOD, Enum.Material.Wood))
end

-- Brouette pleine de paille, roue vers -Z
function Decor.wheelbarrow(parent: Instance, cf: CFrame)
	Bloc.part(parent, Vector3.new(2.2, 0.2, 2.8), cf * CFrame.new(0, 1.15, 0), RED, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		thin(parent, Vector3.new(0.18, 0.9, 2.9), cf * CFrame.new(side * 1.15, 1.6, 0) * CFrame.Angles(0, 0, -side * 0.22), RED, Enum.Material.Metal)
		thin(parent, Vector3.new(2.3, 0.9, 0.18), cf * CFrame.new(0, 1.6, side * 1.45) * CFrame.Angles(side * 0.22, 0, 0), RED, Enum.Material.Metal)
		thin(parent, Vector3.new(0.18, 0.18, 2.6), cf * CFrame.new(side * 0.8, 1.25, 2.4) * CFrame.Angles(0.1, 0, 0), WOOD, Enum.Material.Wood)
		thin(parent, Vector3.new(0.24, 0.24, 0.6), cf * CFrame.new(side * 0.8, 1.14, 3.5) * CFrame.Angles(0.1, 0, 0), DARK_WOOD, Enum.Material.Fabric)
		thin(parent, Vector3.new(0.18, 1.1, 0.18), cf * CFrame.new(side * 0.8, 0.55, 1.1), METAL, Enum.Material.Metal)
		thin(parent, Vector3.new(0.14, 0.14, 1.4), cf * CFrame.new(side * 0.34, 0.9, -1.6) * CFrame.Angles(-0.3, 0, 0), METAL, Enum.Material.Metal)
	end
	local wheel = cf * CFrame.new(0, 0.65, -2.1) * CFrame.Angles(0, 0, math.rad(90))
	Bloc.ghost(Bloc.cylinder(parent, 0.45, 1.3, wheel, Color3.fromRGB(52, 52, 58), Enum.Material.Rubber))
	Bloc.ghost(Bloc.cylinder(parent, 0.55, 0.55, wheel, STRAW, Enum.Material.Metal))
	for i = 1, 3 do
		oval(parent, Vector3.new(1.5, 0.8, 1.3), cf * CFrame.new((i - 2) * 0.45, 1.7 + (i % 2) * 0.25, (i - 2) * 0.55), STRAW, Enum.Material.Grass)
	end
end

-- Citrouille côtelée avec sa queue
function Decor.pumpkin(parent: Instance, cf: CFrame, size: number)
	local color = Color3.fromRGB(240, 134, 40)
	for i = 0, 3 do
		oval(parent, Vector3.new(size, size * 0.75, size * 0.55), cf * CFrame.new(0, size * 0.36, 0) * CFrame.Angles(0, i * math.pi / 4, 0), if i % 2 == 0 then color else Color3.fromRGB(252, 156, 54))
	end
	thin(parent, Vector3.new(size * 0.14, size * 0.3, size * 0.14), cf * CFrame.new(0, size * 0.82, 0) * CFrame.Angles(0, 0, 0.3), DARK_WOOD, Enum.Material.Wood)
	oval(parent, Vector3.new(size * 0.5, size * 0.07, size * 0.3), cf * CFrame.new(size * 0.22, size * 0.74, 0) * CFrame.Angles(0, 0.4, -0.2), BLADES[1])
end

-- Boîte aux lettres sur son poteau, ouverture vers -Z
function Decor.mailbox(parent: Instance, cf: CFrame)
	Bloc.part(parent, Vector3.new(0.45, 2.8, 0.45), cf * CFrame.new(0, 1.4, 0), DARK_WOOD, Enum.Material.Wood)
	Bloc.part(parent, Vector3.new(1.2, 0.8, 1.9), cf * CFrame.new(0, 3.2, 0), RED, Enum.Material.Metal)
	Bloc.ghost(Bloc.cylinder(parent, 1.9, 1.2, cf * CFrame.new(0, 3.6, 0) * CFrame.Angles(math.rad(90), 0, 0), RED, Enum.Material.Metal))
	thin(parent, Vector3.new(0.95, 0.95, 0.08), cf * CFrame.new(0, 3.35, -0.98), Color3.fromRGB(170, 56, 46), Enum.Material.Metal)
	thin(parent, Vector3.new(0.2, 0.2, 0.14), cf * CFrame.new(0, 3.5, -1.05), STRAW, Enum.Material.Metal)
	thin(parent, Vector3.new(0.1, 1.1, 0.14), cf * CFrame.new(0.68, 3.8, 0.3), METAL, Enum.Material.Metal)
	thin(parent, Vector3.new(0.1, 0.45, 0.6), cf * CFrame.new(0.68, 4.2, 0.6), STRAW, Enum.Material.Fabric)
end

-- Cadre de planches autour d'une parcelle, piquets reliés par une corde. cf : au sol, au centre.
function Decor.fieldBorder(parent: Instance, cf: CFrame, width: number)
	local half = width / 2 + 0.3
	for turn = 0, 3 do
		local side = cf * CFrame.Angles(0, turn * math.pi / 2, 0)
		thin(parent, Vector3.new(half * 2, 0.55, 0.45), side * CFrame.new(0, 0.3, half), WOOD, Enum.Material.WoodPlanks)
		-- Poteau d'angle coiffé, piquet au milieu de chaque côté
		thin(parent, Vector3.new(0.75, 1.9, 0.75), side * CFrame.new(half, 0.95, half), DARK_WOOD, Enum.Material.Wood)
		thin(parent, Vector3.new(0.95, 0.22, 0.95), side * CFrame.new(half, 1.95, half), WOOD, Enum.Material.Wood)
		thin(parent, Vector3.new(0.4, 1.4, 0.4), side * CFrame.new(0, 0.7, half), DARK_WOOD, Enum.Material.Wood)
		thin(parent, Vector3.new(half * 2, 0.1, 0.1), side * CFrame.new(0, 1.3, half), ROPE, Enum.Material.Fabric)
		for i = -3, 3 do
			thin(parent, Vector3.new(0.18, 0.18, 0.08), side * CFrame.new(i * half / 3.5, 0.3, half + 0.24), METAL, Enum.Material.Metal)
		end
	end
end

-- Souche avec ses cernes et ses racines. position : au sol
function Decor.stump(parent: Instance, position: Vector3, random: Random)
	local base = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	Bloc.ghost(Bloc.cylinder(parent, 1.3, 2.2, base * CFrame.new(0, 0.65, 0), DARK_WOOD, Enum.Material.Wood))
	for i, diameter in { 1.9, 1.3, 0.6 } do
		Bloc.ghost(Bloc.cylinder(parent, 0.04, diameter, base * CFrame.new(0, 1.3 + i * 0.015, 0), if i % 2 == 1 then Color3.fromRGB(218, 176, 122) else WOOD, Enum.Material.Wood))
	end
	for i = 0, 3 do
		thin(parent, Vector3.new(0.45, 0.4, 1.2), base * CFrame.Angles(0, i * 1.6, 0) * CFrame.new(0, 0.18, -1.3) * CFrame.Angles(-0.2, 0, 0), DARK_WOOD, Enum.Material.Wood)
	end
end

-- Tronc couché, moussu
function Decor.log(parent: Instance, position: Vector3, random: Random)
	local cf = CFrame.new(position + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	Bloc.ghost(Bloc.cylinder(parent, 5, 1.3, cf * CFrame.Angles(0, 0, math.rad(90)), DARK_WOOD, Enum.Material.Wood))
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.cylinder(parent, 0.04, 1.1, cf * CFrame.new(side * 2.52, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(218, 176, 122), Enum.Material.Wood))
	end
	thin(parent, Vector3.new(0.35, 1.2, 0.35), cf * CFrame.new(1, 0.8, 0) * CFrame.Angles(0, 0, -0.5), DARK_WOOD, Enum.Material.Wood)
	for i = -1, 1 do
		oval(parent, Vector3.new(1.3, 0.25, 0.8), cf * CFrame.new(i * 1.5 - 0.4, 0.6, i * 0.15), BLADES[1], Enum.Material.Grass)
	end
end

return Decor
