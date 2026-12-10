-- Village central : place, fontaine, échoppe du marchand, tableau des prix et maisons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Bloc = require(script.Parent.Bloc)
local Nature = require(script.Parent.Nature)
local Personnage = require(script.Parent.Personnage)

local Village = {}

local WOOD = Color3.fromRGB(150, 102, 62)
local DARK_WOOD = Color3.fromRGB(105, 70, 45)
local CREAM = Color3.fromRGB(247, 235, 205)
local STONE = Color3.fromRGB(180, 176, 170)
local RED = Color3.fromRGB(215, 75, 62)
local WATER = Color3.fromRGB(90, 175, 235)

local function fountain(parent: Instance)
	local model = Bloc.model(parent, "Fontaine")
	Bloc.cylinder(model, 1.6, 15, CFrame.new(0, 0.8, 0), STONE, Enum.Material.Cobblestone)
	local water = Bloc.cylinder(model, 0.3, 13, CFrame.new(0, 1.65, 0), WATER, Enum.Material.Glass)
	water.Transparency = 0.2
	water.CanCollide = false
	Bloc.cylinder(model, 4, 2.4, CFrame.new(0, 3, 0), STONE, Enum.Material.Marble)
	Bloc.cylinder(model, 0.8, 6, CFrame.new(0, 5, 0), STONE, Enum.Material.Marble)
	local top = Bloc.cylinder(model, 0.3, 5, CFrame.new(0, 5.45, 0), WATER, Enum.Material.Glass)
	top.Transparency = 0.2
	local spout = Bloc.ghost(Bloc.ball(model, 1.2, CFrame.new(0, 6.4, 0), WATER, Enum.Material.Glass))
	spout.Transparency = 0.3
	local drops = Instance.new("ParticleEmitter")
	drops.Color = ColorSequence.new(Color3.fromRGB(200, 235, 255))
	drops.Size = NumberSequence.new(0.35)
	drops.Lifetime = NumberRange.new(0.8)
	drops.Rate = 25
	drops.Speed = NumberRange.new(8)
	drops.SpreadAngle = Vector2.new(25, 25)
	drops.Acceleration = Vector3.new(0, -26, 0)
	drops.Parent = spout
end

-- L'échoppe du marchand, façade vers la fontaine
local function stall(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "Marchand")
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	Bloc.part(model, Vector3.new(14, 0.4, 10), at(0, 0.2, 0), DARK_WOOD, Enum.Material.WoodPlanks)
	local counter = Bloc.part(model, Vector3.new(11, 3, 1.6), at(0, 1.9, -3), WOOD, Enum.Material.WoodPlanks)
	counter.Name = "Comptoir"
	Bloc.part(model, Vector3.new(11.6, 0.35, 2.2), at(0, 3.55, -3), DARK_WOOD, Enum.Material.Wood)
	for _, x in { -6.4, 6.4 } do
		for _, z in { -4, 4 } do
			Bloc.part(model, Vector3.new(0.7, 8, 0.7), at(x, 4.4, z), DARK_WOOD, Enum.Material.Wood)
		end
	end
	-- Auvent rayé
	for i = 0, 6 do
		local color = if i % 2 == 0 then RED else CREAM
		Bloc.part(model, Vector3.new(2.05, 0.35, 10.6), at(-6 + i * 2, 8.8, -0.2) * CFrame.Angles(math.rad(-10), 0, 0), color, Enum.Material.Fabric)
		Bloc.ghost(Bloc.part(model, Vector3.new(2.05, 1, 0.2), at(-6 + i * 2, 7.4, -5.5), color, Enum.Material.Fabric))
	end
	local board = Bloc.part(model, Vector3.new(8, 2, 0.4), at(0, 10.4, -4.6), CREAM, Enum.Material.Wood)
	board.Name = "Enseigne"
	Bloc.paint(board, "🌾 🥚 🍞", Enum.NormalId.Front)
	-- Sacs et caisses
	for _, spot in { { -5.2, 2 }, { -3.4, 2.6 }, { 5, 2.2 } } do
		Bloc.ball(model, 2.2, at(spot[1], 1.3, spot[2]), Color3.fromRGB(205, 175, 120), Enum.Material.Fabric)
	end
	Bloc.part(model, Vector3.new(2, 2, 2), at(3, 1.4, 2.4) * CFrame.Angles(0, 0.4, 0), WOOD, Enum.Material.WoodPlanks)
	Bloc.part(model, Vector3.new(1.6, 1.6, 1.6), at(3.2, 3.2, 2.5) * CFrame.Angles(0, 0.9, 0), Color3.fromRGB(205, 160, 105), Enum.Material.WoodPlanks)

	local merchant = Personnage.build(model, "Vendeur", Color3.fromRGB(70, 150, 90), "straw")
	merchant:PivotTo(at(0, 0.4, 0))

	-- Zone devant le comptoir : vendre ses caisses, acheter des graines
	local zone = Bloc.part(model, Vector3.new(11, 0.2, 5), at(0, 0.15, -7.5), Color3.fromRGB(255, 214, 90), Enum.Material.Neon)
	zone.Name = "ZoneVente"
	zone.Transparency = 0.6
	zone.CanCollide = false
	zone.CastShadow = false
	Bloc.sign(counter, "sign_merchant", 11)
	local sell = Bloc.prompt(counter, "prompt_sell", "Vendre")
	sell.MaxActivationDistance = 12
	local seeds = Bloc.prompt(zone, "prompt_seeds", "Graines")
	seeds.KeyboardKeyCode = Enum.KeyCode.G
	seeds.UIOffset = Vector2.new(0, 70)
	seeds.MaxActivationDistance = 12
end

-- Le tableau des prix : le client y dessine les courbes (voir client/TableauPrix)
local function priceBoard(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "TableauDesPrix")
	for _, x in { -8.6, 8.6 } do
		Bloc.part(model, Vector3.new(1, 12, 1), base * CFrame.new(x, 6, 0), DARK_WOOD, Enum.Material.Wood)
	end
	Bloc.part(model, Vector3.new(18, 10.6, 0.5), base * CFrame.new(0, 7.2, 0.3), DARK_WOOD, Enum.Material.Wood)
	local screen = Bloc.part(model, Vector3.new(16.4, 9.4, 0.3), base * CFrame.new(0, 7.2, -0.05), Color3.fromRGB(42, 58, 46), Enum.Material.SmoothPlastic)
	screen.Name = "Ecran"
	screen:AddTag("TableauPrix")
	Bloc.roof(model, 19.5, 1.8, 3, base * CFrame.new(0, 12.5, 0.2), RED, Enum.Material.RoofShingles)
end

local function house(parent: Instance, base: CFrame, wall: Color3, roof: Color3)
	local model = Bloc.model(parent, "Maison")
	Bloc.part(model, Vector3.new(12, 8, 10), base * CFrame.new(0, 4, 0), wall, Enum.Material.Plaster)
	Bloc.timber(model, 12, 8, 10, base, DARK_WOOD)
	Bloc.roof(model, 13.5, 5, 12, base * CFrame.new(0, 8, 0), roof)
	-- Porte, son encadrement, sa poignée et une marche
	Bloc.part(model, Vector3.new(3.2, 5, 0.2), base * CFrame.new(0, 2.5, -5.1), CREAM, Enum.Material.Wood)
	Bloc.part(model, Vector3.new(2.6, 4.6, 0.3), base * CFrame.new(0, 2.3, -5.2), DARK_WOOD, Enum.Material.WoodPlanks)
	Bloc.ghost(Bloc.ball(model, 0.35, base * CFrame.new(0.8, 2.2, -5.45), Color3.fromRGB(255, 195, 50), Enum.Material.Metal))
	Bloc.part(model, Vector3.new(4, 0.4, 1.4), base * CFrame.new(0, 0.2, -5.7), STONE, Enum.Material.Slate)
	for _, x in { -3.7, 3.7 } do
		Bloc.window(model, base * CFrame.new(x, 4.6, -5.1), roof)
	end
	Bloc.part(model, Vector3.new(1.4, 4, 1.4), base * CFrame.new(3.8, 11.5, 1.5), Color3.fromRGB(165, 90, 70), Enum.Material.Brick)
	Bloc.part(model, Vector3.new(1.8, 0.4, 1.8), base * CFrame.new(3.8, 13.7, 1.5), STONE, Enum.Material.Slate)
end

local function lamp(parent: Instance, position: Vector3)
	Bloc.cylinder(parent, 8, 0.5, CFrame.new(position + Vector3.new(0, 4, 0)), Color3.fromRGB(60, 62, 70), Enum.Material.Metal)
	local bulb = Bloc.ball(parent, 1.4, CFrame.new(position + Vector3.new(0, 8.4, 0)), Color3.fromRGB(255, 225, 150), Enum.Material.Neon)
	bulb.CastShadow = false
	bulb:AddTag("Lampe")
end

local function bench(parent: Instance, base: CFrame)
	Bloc.part(parent, Vector3.new(5, 0.4, 1.6), base * CFrame.new(0, 1.4, 0), WOOD, Enum.Material.Wood)
	Bloc.part(parent, Vector3.new(5, 1.4, 0.3), base * CFrame.new(0, 2.5, 0.8), WOOD, Enum.Material.Wood)
	for _, x in { -2, 2 } do
		Bloc.part(parent, Vector3.new(0.4, 1.2, 1.4), base * CFrame.new(x, 0.6, 0), DARK_WOOD, Enum.Material.Wood)
	end
end

function Village.build(parent: Instance)
	local village = Bloc.model(parent, "Village")
	local plaza = Bloc.cylinder(village, 0.2, 92, CFrame.new(0, 0.1, 0), Color3.fromRGB(190, 180, 165), Enum.Material.Cobblestone)
	plaza.Name = "Place"
	fountain(village)

	local merchant = Vector3.new(Config.Map.merchant[1], 0.2, Config.Map.merchant[2])
	stall(village, CFrame.lookAt(merchant, Vector3.new(0, 0.2, 0)))
	local board = Vector3.new(Config.Map.board[1], 0.2, Config.Map.board[2])
	priceBoard(village, CFrame.lookAt(board, Vector3.new(0, 0.2, 0)))

	-- Maisons et décor dans les quatre coins, entre les chemins
	local walls = { CREAM, Color3.fromRGB(240, 205, 170), Color3.fromRGB(205, 225, 235), Color3.fromRGB(235, 220, 160) }
	local roofs = { RED, Color3.fromRGB(80, 120, 180), Color3.fromRGB(190, 100, 70), Color3.fromRGB(100, 140, 90) }
	local random = Random.new(7)
	for i = 1, 4 do
		local angle = math.rad(45 + 90 * (i - 1))
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		house(village, CFrame.lookAt(direction * 56, Vector3.zero), walls[i], roofs[i])
		lamp(village, direction * 36)
		local side = Vector3.new(-direction.Z, 0, direction.X)
		bench(village, CFrame.lookAt(direction * 26 + side * 9, Vector3.zero))
		Nature.tree(village, direction * 58 + side * 15, random)
		Nature.tree(village, direction * 58 - side * 15, random)
		for j = -2, 2 do
			Nature.flower(village, direction * 47 + side * (j * 1.6), Color3.fromHSV(random:NextNumber(), 0.6, 1))
		end
	end
end

return Village
