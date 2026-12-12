-- Modèles des bâtiments, construits selon les rangs achetés dans chaque branche : chaque branche
-- change quelque chose de visible. base : au sol, au centre du bâtiment, façade vers -Z.
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)
local Nature = require(script.Parent.Nature)

local Batiments = {}

local WOOD = Color3.fromRGB(160, 110, 68)
local DARK_WOOD = Color3.fromRGB(105, 70, 45)
local OLD_WOOD = Color3.fromRGB(125, 108, 90)
local CREAM = Color3.fromRGB(245, 232, 200)
local WHITE = Color3.fromRGB(245, 245, 240)
local RED = Color3.fromRGB(200, 65, 55)
local BLUE = Color3.fromRGB(75, 120, 185)
local STONE = Color3.fromRGB(165, 162, 158)
local BRICK = Color3.fromRGB(185, 95, 70)
local METAL = Color3.fromRGB(165, 175, 185)
local GOLD = Color3.fromRGB(255, 195, 50)
local STRAW = Color3.fromRGB(230, 195, 95)
local WATER = Color3.fromRGB(80, 160, 230)

type Ranks = { [string]: number }

local function rank(ranks: Ranks, key: string): number
	return ranks[key] or 0
end

-- Allure générale : 1 modeste, 2 soignée, 3 cossue, selon le nombre d'améliorations achetées
local function tier(ranks: Ranks): number
	local total = 0
	for _, n in ranks do
		total += n
	end
	return if total >= 12 then 3 elseif total >= 5 then 2 else 1
end

-- Tas de caisses vides ou silo : la sortie
local function storage(model: Instance, cf: CFrame, level: number, color: Color3)
	if level <= 0 then
		return
	end
	if level <= 2 then
		for i = 1, level * 2 do
			local y = if i > 2 then 2.9 else 1
			local x = if i % 2 == 0 then 1.1 else -1.1
			Bloc.part(model, Vector3.new(1.9, 1.9, 1.9), cf * CFrame.new(x, y, 0), WOOD, Enum.Material.WoodPlanks)
		end
		return
	end
	local height = 5 + (level - 2) * 3
	Bloc.cylinder(model, height, 5, cf * CFrame.new(0, height / 2, 0), color, Enum.Material.Metal)
	Bloc.ball(model, 5, cf * CFrame.new(0, height, 0), METAL, Enum.Material.Metal)
	for i = 1, math.floor(height / 3) do
		Bloc.ghost(Bloc.cylinder(model, 0.35, 5.3, cf * CFrame.new(0, i * 3 - 1, 0), DARK_WOOD, Enum.Material.Metal))
	end
end

-- Trémie d'entrée sur pieds, de plus en plus grosse
local function hopper(model: Instance, cf: CFrame, level: number)
	if level <= 0 then
		return
	end
	local size = 2 + level * 0.7
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Bloc.part(model, Vector3.new(0.4, 2.4, 0.4), cf * CFrame.new(x * size * 0.35, 1.2, z * size * 0.35), DARK_WOOD, Enum.Material.Wood)
		end
	end
	Bloc.part(model, Vector3.new(size, size * 0.8, size), cf * CFrame.new(0, 2.4 + size * 0.4, 0), if level >= 3 then METAL else WOOD, if level >= 3 then Enum.Material.Metal else Enum.Material.WoodPlanks)
	Bloc.ghost(Bloc.part(model, Vector3.new(size * 0.8, 0.3, size * 0.8), cf * CFrame.new(0, 2.5 + size * 0.8, 0), STRAW, Enum.Material.Grass))
end

-- Cheminées ou fanions : la vitesse
local function flags(model: Instance, cf: CFrame, level: number, width: number)
	for i = 1, level do
		local x = -width / 2 + (i - 0.5) * width / level
		Bloc.ghost(Bloc.part(model, Vector3.new(0.2, 2.6, 0.2), cf * CFrame.new(x, 1.3, 0), METAL, Enum.Material.Metal))
		Bloc.ghost(Bloc.wedge(model, Vector3.new(0.15, 0.9, 1.4), cf * CFrame.new(x, 2.1, 0.8), Color3.fromHSV((i * 0.17) % 1, 0.7, 1), Enum.Material.Fabric))
	end
end

-- Presse à caisses : sa matière suit le compacteur (bois, métal, or)
local function press(model: Instance, cf: CFrame, level: number)
	if level <= 0 then
		return
	end
	local color = ({ WOOD, METAL, GOLD })[math.min(level, 3)]
	local material = if level == 1 then Enum.Material.WoodPlanks else Enum.Material.Metal
	Bloc.part(model, Vector3.new(3.2, 1.2, 3.2), cf * CFrame.new(0, 0.6, 0), color, material)
	for _, x in { -1.3, 1.3 } do
		Bloc.part(model, Vector3.new(0.5, 3.6, 0.5), cf * CFrame.new(x, 2.4, 0), color, material)
	end
	Bloc.part(model, Vector3.new(3.4, 0.7, 1.4), cf * CFrame.new(0, 4.3, 0), color, material)
	Bloc.part(model, Vector3.new(2.4, 0.8, 2.4), cf * CFrame.new(0, 3, 0), METAL, Enum.Material.Metal)
end

local function chicken(model: Instance, cf: CFrame, color: Color3)
	local bird = Bloc.model(model, "Poule")
	local body = Bloc.ghost(Bloc.ball(bird, 1.3, cf * CFrame.new(0, 0.9, 0), color))
	body.Name = "Corps"
	bird.PrimaryPart = body
	Bloc.ghost(Bloc.ball(bird, 0.75, cf * CFrame.new(0, 1.65, -0.55), color))
	Bloc.ghost(Bloc.part(bird, Vector3.new(0.2, 0.2, 0.35), cf * CFrame.new(0, 1.6, -1), GOLD))
	Bloc.ghost(Bloc.part(bird, Vector3.new(0.12, 0.35, 0.3), cf * CFrame.new(0, 2.05, -0.55), RED))
	Bloc.ghost(Bloc.part(bird, Vector3.new(0.12, 0.45, 0.12), cf * CFrame.new(-0.25, 0.22, 0), GOLD))
	Bloc.ghost(Bloc.part(bird, Vector3.new(0.12, 0.45, 0.12), cf * CFrame.new(0.25, 0.22, 0), GOLD))
	bird:AddTag("Poule")
end

local function smoke(part: BasePart)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(225, 225, 225))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.6) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(2, 3)
	emitter.Rate = 4
	emitter.Speed = NumberRange.new(3)
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.Parent = part
end

----------------------------------------------------------------------------------------------------

local builders: { [string]: (Model, (number, number, number) -> CFrame, Ranks, any, number) -> () } = {}

-- Réservoir : tonne sur roues, puis citerne, puis château d'eau ; derrick du forage ; tuyaux
function builders.tank(model, at, ranks, _owned, scale)
	local capacity = rank(ranks, "capacity")
	if capacity == 0 then
		Bloc.part(model, Vector3.new(7, 0.5, 4), at(0, 1.6, 0), DARK_WOOD, Enum.Material.WoodPlanks)
		for _, x in { -2.2, 2.2 } do
			for _, z in { -2.4, 2.4 } do
				Bloc.cylinder(model, 0.6, 2.6, at(x, 1.3, z) * CFrame.Angles(math.rad(90), 0, 0), OLD_WOOD, Enum.Material.Wood)
			end
		end
		local barrel = Bloc.cylinder(model, 6.4, 3.8, at(0, 3.7, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD, Enum.Material.WoodPlanks)
		barrel.Name = "Cuve"
		for _, x in { -2.2, 0, 2.2 } do
			Bloc.cylinder(model, 0.3, 4, at(x, 3.7, 0) * CFrame.Angles(0, 0, math.rad(90)), METAL, Enum.Material.Metal)
		end
		Bloc.part(model, Vector3.new(0.6, 0.6, 1.4), at(0, 2.7, -2.4), METAL, Enum.Material.Metal)
	elseif capacity <= 2 then
		local height = 5 + capacity * 1.8
		Bloc.cylinder(model, 0.8, 9, at(0, 0.4, 0), STONE, Enum.Material.Concrete)
		local body = Bloc.cylinder(model, height, 7, at(0, 0.8 + height / 2, 0), if capacity == 1 then METAL else BLUE, Enum.Material.Metal)
		body.Name = "Cuve"
		for i = 1, 3 do
			Bloc.ghost(Bloc.cylinder(model, 0.3, 7.3, at(0, 0.8 + height * i / 4, 0), DARK_WOOD, Enum.Material.Metal))
		end
		Bloc.ball(model, 7, at(0, 0.8 + height, 0), METAL, Enum.Material.Metal)
		Bloc.part(model, Vector3.new(0.6, 0.6, 1.4), at(0, 1.8, -4), METAL, Enum.Material.Metal)
	else
		local legs = 9 + (capacity - 3) * 3
		for _, x in { -3, 3 } do
			for _, z in { -3, 3 } do
				Bloc.part(model, Vector3.new(0.9, legs, 0.9), at(x, legs / 2, z), DARK_WOOD, Enum.Material.Wood)
			end
		end
		Bloc.part(model, Vector3.new(8, 0.6, 8), at(0, legs, 0), WOOD, Enum.Material.WoodPlanks)
		local size = 9 + (capacity - 3) * 2
		local body = Bloc.cylinder(model, 7, size, at(0, legs + 3.8, 0), if capacity >= 4 then BLUE else WOOD, if capacity >= 4 then Enum.Material.Metal else Enum.Material.WoodPlanks)
		body.Name = "Cuve"
		Bloc.paint(Bloc.ghost(Bloc.part(model, Vector3.new(4, 4, 0.2), at(0, legs + 3.8, -size / 2 - 0.15), WHITE)), "💧", Enum.NormalId.Front)
		for i, width in { size + 1, size * 0.7, size * 0.4, 1.4 } do
			Bloc.cylinder(model, 1, width, at(0, legs + 7.3 + i * 0.9, 0), RED, Enum.Material.RoofShingles)
		end
		Bloc.cylinder(model, legs, 0.8, at(0, legs / 2, -2), METAL, Enum.Material.Metal)
	end

	local drill = rank(ranks, "drill")
	if drill > 0 then
		local height = 5 + drill * 1.5
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local foot = at(-9 + x * 2, 0, z * 2).Position
				local top = at(-9, height, 0).Position
				Bloc.part(model, Vector3.new(0.4, 0.4, (top - foot).Magnitude), CFrame.lookAt((foot + top) / 2, top), if drill >= 3 then METAL else DARK_WOOD, Enum.Material.Metal)
			end
		end
		Bloc.cylinder(model, height - 1, 0.7, at(-9, (height - 1) / 2, 0), METAL, Enum.Material.Metal)
		Bloc.part(model, Vector3.new(1.6, 1, 1.6), at(-9, height, 0), if drill >= 4 then GOLD else RED, Enum.Material.Metal)
		Bloc.part(model, Vector3.new(5, 0.6, 0.6), at(-6, 0.8, 0), WATER, Enum.Material.Metal)
	end

	local pipes = rank(ranks, "pipes")
	local u = 1 / scale -- les tuyaux gardent leur longueur quand le modèle grandit
	if pipes > 0 then
		Bloc.ghost(Bloc.part(model, Vector3.new(46 * u, 0.6, 0.6), at(27 * u, 0.5, 8 * u), WATER, Enum.Material.Metal))
	end
	if pipes > 1 then
		Bloc.ghost(Bloc.part(model, Vector3.new(0.6, 0.6, 116 * u), at(24 * u, 0.5, 66 * u), WATER, Enum.Material.Metal))
		Bloc.ghost(Bloc.part(model, Vector3.new(10 * u, 0.6, 0.6), at(19 * u, 0.5, 124 * u), WATER, Enum.Material.Metal))
	end
end

-- Les alentours du champ : silo, cabane à graines, épouvantail, râtelier, presse, maison du fermier
function builders.field(model, at, ranks, owned)
	storage(model, at(54, 0, -22), rank(ranks, "output") + 1, STRAW)
	local seeds = rank(ranks, "input")
	local width = 5 + seeds
	Bloc.part(model, Vector3.new(6, 4 + seeds * 0.5, width), at(54, 2 + seeds * 0.25, -78), WOOD, Enum.Material.WoodPlanks)
	Bloc.roof(model, 7, 2.5, width + 1, at(54, 4 + seeds * 0.5, -78), if seeds >= 2 then RED else DARK_WOOD)
	Bloc.paint(Bloc.ghost(Bloc.part(model, Vector3.new(0.2, 2.4, 2.4), at(50.9, 2.4, -78), CREAM)), "🌱", Enum.NormalId.Left)

	local speed = rank(ranks, "speed")
	Bloc.part(model, Vector3.new(0.4, 5, 0.4), at(54, 2.5, 2), DARK_WOOD, Enum.Material.Wood)
	Bloc.part(model, Vector3.new(3.6, 0.4, 0.4), at(54, 3.8, 2), DARK_WOOD, Enum.Material.Wood)
	Bloc.part(model, Vector3.new(1.4, 1.8, 0.8), at(54, 3.2, 2), if speed >= 3 then BLUE else RED, Enum.Material.Fabric)
	Bloc.ball(model, 1.4, at(54, 5.2, 2), STRAW, Enum.Material.Fabric)
	Bloc.cylinder(model, 0.3, 2.4, at(54, 5.9, 2), if speed >= 5 then GOLD else DARK_WOOD, Enum.Material.Fabric)
	-- Arroseurs d'engrais au bord du champ : un par rang de vitesse
	for i = 1, speed do
		local z = -86 + i * 26
		Bloc.cylinder(model, 2.2, 0.4, at(46, 1.1, z), METAL, Enum.Material.Metal)
		Bloc.ball(model, 1, at(46, 2.5, z), Color3.fromRGB(120, 230, 160), Enum.Material.Neon)
	end

	local tools = rank(ranks, "tools")
	Bloc.part(model, Vector3.new(0.5, 3, 6), at(54, 1.5, 28), DARK_WOOD, Enum.Material.Wood)
	for i = 1, 2 + tools * 2 do
		local z = 25.2 + i * 0.8
		Bloc.ghost(Bloc.part(model, Vector3.new(0.25, 3.4, 0.25), at(53.4, 1.9, z) * CFrame.Angles(0, 0, -0.2), WOOD, Enum.Material.Wood))
		Bloc.ghost(Bloc.part(model, Vector3.new(0.9, 0.3, 0.5), at(53, 3.5, z), if tools >= 2 then GOLD else METAL, Enum.Material.Metal))
	end

	press(model, at(54, 0, -52), rank(ranks, "compactor"))

	if owned.farmer then
		Bloc.part(model, Vector3.new(8, 5, 7), at(54, 2.5, 66), CREAM, Enum.Material.Plaster)
		Bloc.timber(model, 8, 5, 7, at(54, 0, 66), DARK_WOOD)
		Bloc.roof(model, 9.5, 3, 8.5, at(54, 5, 66), if rank(ranks, "worker") >= 2 then BLUE else RED)
		Bloc.part(model, Vector3.new(0.2, 3.2, 1.8), at(49.8, 1.6, 66), DARK_WOOD, Enum.Material.Wood)
	end
end

function builders.coop(model, at, ranks)
	local look = tier(ranks)
	local wall = ({ OLD_WOOD, CREAM, WHITE })[look]
	local roof = ({ DARK_WOOD, RED, BLUE })[look]
	Bloc.part(model, Vector3.new(13, 7, 8), at(0, 4, 3), wall, if look == 1 then Enum.Material.WoodPlanks else Enum.Material.Plaster)
	Bloc.timber(model, 13, 7.5, 8, at(0, 0, 3), DARK_WOOD)
	Bloc.part(model, Vector3.new(14, 0.6, 9), at(0, 0.4, 3), STONE, Enum.Material.Concrete)
	Bloc.roof(model, 14.5, 4, 10, at(0, 7.5, 3), roof)
	Bloc.part(model, Vector3.new(3, 3.2, 0.3), at(-3, 2.2, -1.1), DARK_WOOD, Enum.Material.Wood)
	Bloc.part(model, Vector3.new(2.4, 0.2, 3.4), at(-3, 0.7, -2.5) * CFrame.Angles(math.rad(-14), 0, 0), WOOD, Enum.Material.WoodPlanks)
	Bloc.window(model, at(3, 4.4, -1.1), roof)
	if look == 3 then
		Bloc.ghost(Bloc.part(model, Vector3.new(0.2, 2.5, 0.2), at(0, 12.6, 3), METAL, Enum.Material.Metal))
		Bloc.ghost(Bloc.part(model, Vector3.new(2, 0.9, 0.2), at(0, 13.4, 3), GOLD, Enum.Material.Metal))
	end
	-- Enclos et poules : plus la vitesse monte, plus il y a de poules
	Nature.fence(model, at(-8, 0, -8).Position, at(8, 0, -8).Position)
	Nature.fence(model, at(-8, 0, -8).Position, at(-8, 0, -1).Position)
	Nature.fence(model, at(8, 0, -8).Position, at(8, 0, -1).Position)
	local colors = { WHITE, Color3.fromRGB(215, 150, 90), CREAM }
	local random = Random.new(11)
	for i = 1, 3 + rank(ranks, "speed") do
		local x = -6.5 + (i * 3.7) % 13
		chicken(model, at(x, 0, -3.2 - (i % 3) * 1.4) * CFrame.Angles(0, random:NextNumber(-1.4, 1.4), 0), colors[(i % 3) + 1])
	end
	hopper(model, at(-9.5, 0, 4), rank(ranks, "input"))
	storage(model, at(10, 0, 4), rank(ranks, "output"), CREAM)
	press(model, at(10.5, 0, -2.5), rank(ranks, "compactor"))
	flags(model, at(0, 11.4, 5), rank(ranks, "speed"), 10)
	local grinder = rank(ranks, "grinder")
	if grinder > 0 then
		Bloc.cylinder(model, 2 + grinder * 0.5, 3, at(-10, 1 + grinder * 0.25, -3.5), METAL, Enum.Material.Metal)
		Bloc.cylinder(model, 1, 2 + grinder * 0.6, at(-10, 2.6 + grinder * 0.5, -3.5), if grinder >= 3 then GOLD else RED, Enum.Material.Metal)
	end
end

function builders.mill(model, at, ranks)
	local look = tier(ranks)
	local wall = ({ WOOD, CREAM, STONE })[look]
	local material = ({ Enum.Material.WoodPlanks, Enum.Material.Plaster, Enum.Material.Cobblestone })[look]
	local roof = ({ DARK_WOOD, RED, BLUE })[look]
	Bloc.cylinder(model, 5, 10, at(0, 2.5, 2), wall, material)
	Bloc.cylinder(model, 5, 8.6, at(0, 7.5, 2), wall, material)
	Bloc.cylinder(model, 4, 7.4, at(0, 12, 2), wall, material)
	for i, size in { 8.8, 6.6, 4.2, 1.8 } do
		Bloc.cylinder(model, 1.2, size, at(0, 13.5 + i * 1.1, 2), roof, Enum.Material.RoofShingles)
	end
	Bloc.part(model, Vector3.new(3, 4.4, 0.6), at(0, 2.2, -2.9), DARK_WOOD, Enum.Material.Wood)
	Bloc.window(model, at(0, 7.6, -2.4))
	-- Ailes : plus longues avec la vitesse. Le client les fait tourner.
	local sails = Bloc.model(model, "Ailes")
	local hub = at(0, 12.4, -2.6)
	local axle = Bloc.ghost(Bloc.part(sails, Vector3.new(1.4, 1.4, 1.4), hub, DARK_WOOD, Enum.Material.Wood))
	sails.PrimaryPart = axle
	local length = 7 + rank(ranks, "speed") * 0.8
	for i = 0, 3 do
		local arm = hub * CFrame.Angles(0, 0, math.rad(90 * i + 45))
		Bloc.ghost(Bloc.part(sails, Vector3.new(0.35, length, 0.3), arm * CFrame.new(0, length / 2, -0.4), DARK_WOOD, Enum.Material.Wood))
		Bloc.ghost(Bloc.part(sails, Vector3.new(2.2, length - 2, 0.15), arm * CFrame.new(1.1, length / 2 + 1, -0.5), if look == 3 then GOLD else CREAM, Enum.Material.Fabric))
	end
	sails:SetAttribute("Speed", 0.5 + rank(ranks, "speed") * 0.25)
	sails:AddTag("Helice")
	hopper(model, at(-8.5, 0, 3), rank(ranks, "input"))
	storage(model, at(8.5, 0, 3), rank(ranks, "output"), CREAM)
	press(model, at(8.5, 0, -4), rank(ranks, "compactor"))
	for i = 1, 3 + rank(ranks, "output") do
		Bloc.ball(model, 1.8, at(-7.5 + (i % 3) * 1.6, 0.8 + (i // 3) * 1.1, -4), CREAM, Enum.Material.Fabric)
	end
end

function builders.bakery(model, at, ranks)
	local look = tier(ranks)
	local wall = ({ Color3.fromRGB(215, 190, 150), CREAM, BRICK })[look]
	local material = ({ Enum.Material.Plaster, Enum.Material.Plaster, Enum.Material.Brick })[look]
	local roof = ({ DARK_WOOD, RED, BLUE })[look]
	Bloc.part(model, Vector3.new(15, 8, 9), at(0, 4, 3), wall, material)
	Bloc.timber(model, 15, 8, 9, at(0, 0, 3), DARK_WOOD)
	Bloc.roof(model, 16.5, 4.5, 11, at(0, 8, 3), roof)
	Bloc.part(model, Vector3.new(3, 4.6, 0.3), at(-4, 2.3, -1.6), DARK_WOOD, Enum.Material.Wood)
	Bloc.window(model, at(1, 3.6, -1.6), roof)
	Bloc.window(model, at(5, 3.6, -1.6), roof)
	-- Auvent rayé et enseigne
	for i = 0, 6 do
		Bloc.ghost(Bloc.part(model, Vector3.new(1.55, 0.25, 3), at(-4.65 + i * 1.55, 5.6, -2.8) * CFrame.Angles(math.rad(-20), 0, 0), if i % 2 == 0 then RED else WHITE, Enum.Material.Fabric))
	end
	local sign = Bloc.ghost(Bloc.part(model, Vector3.new(4, 2.2, 0.3), at(0, 7.4, -1.7), if look == 3 then GOLD else CREAM, Enum.Material.Wood))
	Bloc.paint(sign, "🍞", Enum.NormalId.Front)
	-- Un four, donc une cheminée fumante, par rang
	for i = 0, rank(ranks, "ovens") do
		local x = 5.4 - i * 3.6
		Bloc.part(model, Vector3.new(1.6, 5, 1.6), at(x, 11.5, 5), BRICK, Enum.Material.Brick)
		smoke(Bloc.ghost(Bloc.part(model, Vector3.new(1.2, 0.3, 1.2), at(x, 14.1, 5), DARK_WOOD)))
	end
	hopper(model, at(-10, 0, 3), rank(ranks, "input"))
	storage(model, at(10.5, 0, 3), rank(ranks, "output"), Color3.fromRGB(215, 150, 80))
	press(model, at(10.5, 0, -4), rank(ranks, "compactor"))
	flags(model, at(0, 12.4, 1), rank(ranks, "speed"), 10)
end

function builders.barn(model, at, ranks)
	local capacity = rank(ranks, "capacity")
	local width = 12 + capacity * 1.4
	local height = 7 + capacity * 0.8
	Bloc.part(model, Vector3.new(width + 1, 0.4, 11), at(0, 0.2, 2), STONE, Enum.Material.Concrete)
	-- Ouvert devant : on voit les caisses rangées
	Bloc.part(model, Vector3.new(width, height, 0.8), at(0, height / 2, 6.6), RED, Enum.Material.WoodPlanks)
	for _, x in { -width / 2, width / 2 } do
		Bloc.part(model, Vector3.new(0.8, height, 9), at(x, height / 2, 2.5), RED, Enum.Material.WoodPlanks)
		Bloc.part(model, Vector3.new(1, height, 1), at(x, height / 2, -2), WHITE, Enum.Material.Wood)
	end
	Bloc.part(model, Vector3.new(width + 1, 0.9, 0.9), at(0, height - 0.4, -2), WHITE, Enum.Material.Wood)
	Bloc.roof(model, width + 2, 4 + capacity * 0.4, 11, at(0, height, 2), if capacity >= 3 then BLUE else DARK_WOOD, Enum.Material.RoofShingles)
	for i = 1, 2 + capacity do
		Bloc.cylinder(model, 2.2, 2.2, at(-width / 2 - 2.5, 1.1 + ((i - 1) // 3) * 2, 5 - ((i - 1) % 3) * 2.6) * CFrame.Angles(0, 0, math.rad(90)), STRAW, Enum.Material.Grass)
	end
	flags(model, at(0, height + 4, 2), rank(ranks, "speed"), 8)
	if rank(ranks, "cart") > 0 then
		Bloc.part(model, Vector3.new(3, 1.2, 4), at(width / 2 + 3, 1.6, 1), if rank(ranks, "cart") >= 2 then METAL else WOOD, Enum.Material.WoodPlanks)
		for _, x in { -1.7, 1.7 } do
			Bloc.cylinder(model, 0.5, 2, at(width / 2 + 3 + x, 1, 1) * CFrame.Angles(0, 0, math.rad(90)), DARK_WOOD, Enum.Material.Wood)
		end
	end
end

----------------------------------------------------------------------------------------------------

-- owned : achats du joueur (certains employés ajoutent un détail au bâtiment)
function Batiments.build(parent: Instance, key: string, base: CFrame, ranks: Ranks, owned: any, scale: number): Model
	local model = Bloc.model(parent, key)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	builders[key](model, at, ranks, owned, scale)
	model.WorldPivot = base
	model:ScaleTo(scale)
	return model
end

-- Abri à véhicules, à l'entrée de la ferme
function Batiments.garage(parent: Instance, base: CFrame): Model
	local model = Bloc.model(parent, "Garage")
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	Bloc.part(model, Vector3.new(36, 0.5, 32), at(0, 0.1, 0), Color3.fromRGB(72, 74, 80), Enum.Material.Asphalt)
	for _, x in { -15, -5, 5, 15 } do
		Bloc.ghost(Bloc.part(model, Vector3.new(0.4, 0.05, 20), at(x, 0.38, -4), WHITE))
	end
	for _, x in { -16.5, 0, 16.5 } do
		for _, z in { 2, 14 } do
			Bloc.part(model, Vector3.new(0.9, 9, 0.9), at(x, 4.5, z), DARK_WOOD, Enum.Material.Wood)
		end
	end
	Bloc.roof(model, 36, 3.5, 16, at(0, 9, 8), RED, Enum.Material.RoofShingles)
	return model
end

-- Bâtiment pas encore racheté : murs écroulés, planches et mauvaises herbes
function Batiments.ruin(parent: Instance, key: string, base: CFrame, scale: number): Model
	local model = Bloc.model(parent, key .. "Ruine")
	local random = Random.new(#key * 97 + string.byte(key, 1))
	local function spot(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	for _, wall in { { -6, 6, 0 }, { -2, 6.5, 0 }, { 4, 6, 0 }, { -7, 3, 90 }, { 7, 2, 90 }, { 7, -2, 90 } } do
		local height = random:NextNumber(0.8, 4)
		local tilt = CFrame.Angles(0, math.rad(wall[3]), random:NextNumber(-0.12, 0.12))
		Bloc.part(model, Vector3.new(3.6, height, 0.7), spot(wall[1], height / 2, wall[2]) * tilt, OLD_WOOD, Enum.Material.WoodPlanks)
	end
	for _ = 1, 6 do
		local cf = spot(random:NextNumber(-6, 6), 0.4, random:NextNumber(-5, 5)) * CFrame.Angles(random:NextNumber(-0.15, 0.15), random:NextNumber(0, 6), random:NextNumber(-0.15, 0.15))
		Bloc.ghost(Bloc.part(model, Vector3.new(random:NextNumber(3, 6), 0.3, 0.9), cf, OLD_WOOD, Enum.Material.WoodPlanks))
	end
	for _ = 1, 12 do
		Nature.weeds(model, spot(random:NextNumber(-9, 9), 0, random:NextNumber(-7, 7)).Position, random)
	end
	for _ = 1, 4 do
		Nature.rock(model, spot(random:NextNumber(-8, 8), 0, random:NextNumber(-6, 6)).Position, random)
	end
	model.WorldPivot = base
	model:ScaleTo(math.min(scale, 1.8))
	return model
end

-- Parcelle pas encore défrichée
function Batiments.fallow(parent: Instance, center: CFrame, size: number, seed: number): Model
	local model = Bloc.model(parent, "Friche")
	local random = Random.new(seed)
	local ground = Bloc.part(model, Vector3.new(size, 0.1, size), center * CFrame.new(0, 0.06, 0), Color3.fromRGB(135, 128, 78), Enum.Material.Ground)
	ground.CastShadow = false
	local half = size / 2 - 2
	for _ = 1, 22 do
		Nature.weeds(model, (center * CFrame.new(random:NextNumber(-half, half), 0, random:NextNumber(-half, half))).Position, random)
	end
	local function somewhere(): Vector3
		return (center * CFrame.new(random:NextNumber(-half, half), 0, random:NextNumber(-half, half))).Position
	end
	for _ = 1, 5 do
		Nature.rock(model, somewhere(), random)
	end
	-- Terre retournée par endroits, souches, tronc couché et piquets de la future parcelle
	for i = 1, 7 do
		Bloc.ghost(Bloc.cylinder(model, 0.02, random:NextNumber(4, 9), CFrame.new(somewhere() + Vector3.new(0, 0.11 + i * 0.004, 0)), Color3.fromRGB(150, 116, 76), Enum.Material.Ground))
	end
	for _ = 1, 2 do
		Decor.stump(model, somewhere(), random)
	end
	Decor.log(model, somewhere(), random)
	local edge = size / 2
	for _, x in { -edge, 0, edge } do
		for _, z in { -edge, 0, edge } do
			if x ~= 0 or z ~= 0 then
				local stake = center * CFrame.new(x, 0, z)
				Bloc.ghost(Bloc.part(model, Vector3.new(0.35, 1.5, 0.35), stake * CFrame.new(0, 0.75, 0), DARK_WOOD, Enum.Material.Wood))
				Bloc.ghost(Bloc.part(model, Vector3.new(0.45, 0.3, 0.45), stake * CFrame.new(0, 1.4, 0), RED, Enum.Material.Fabric))
			end
		end
	end
	for turn = 0, 3 do
		Bloc.ghost(Bloc.part(model, Vector3.new(size, 0.08, 0.08), center * CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 1.15, edge), WHITE, Enum.Material.Fabric))
	end
	return model
end

return Batiments
