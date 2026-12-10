-- Les lieux du village : étals du marché, magasin de véhicules et coin des classements.
-- base : au sol, au centre du lieu, façade vers -Z.
local Bloc = require(script.Parent.Bloc)

local Commerces = {}

local WOOD = Color3.fromRGB(150, 102, 62)
local DARK_WOOD = Color3.fromRGB(105, 70, 45)
local CREAM = Color3.fromRGB(247, 235, 205)
local RED = Color3.fromRGB(205, 70, 58)
local BLUE = Color3.fromRGB(70, 120, 190)
local GREEN = Color3.fromRGB(80, 150, 85)
local DARK = Color3.fromRGB(45, 48, 55)
local METAL = Color3.fromRGB(180, 188, 196)
local GLASS = Color3.fromRGB(170, 215, 240)
local PAVING = Color3.fromRGB(170, 165, 155)
local GOLD = Color3.fromRGB(255, 195, 50)

local function placer(base: CFrame)
	return function(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
end

-- Étal de décor : table, auvent rayé et cagettes de légumes
local function marketStall(parent: Instance, base: CFrame, color: Color3)
	local model = Bloc.model(parent, "Etal")
	local at = placer(base)
	for _, x in { -4, 4 } do
		for _, z in { -2.2, 2.2 } do
			Bloc.part(model, Vector3.new(0.5, 7, 0.5), at(x, 3.5, z), DARK_WOOD, Enum.Material.Wood)
		end
	end
	Bloc.part(model, Vector3.new(8.4, 0.4, 3), at(0, 2.8, -1.2), WOOD, Enum.Material.WoodPlanks)
	Bloc.part(model, Vector3.new(8, 2.6, 0.3), at(0, 1.3, -2.4), WOOD, Enum.Material.WoodPlanks)
	for i = 0, 5 do
		local stripe = if i % 2 == 0 then color else CREAM
		Bloc.part(model, Vector3.new(1.55, 0.3, 6), at(-3.9 + i * 1.56, 7.4, -0.3) * CFrame.Angles(math.rad(-12), 0, 0), stripe, Enum.Material.Fabric)
	end
	local produce = { Color3.fromRGB(225, 70, 55), Color3.fromRGB(245, 150, 40), Color3.fromRGB(110, 175, 70) }
	for crate, fruit in produce do
		local x = (crate - 2) * 2.7
		Bloc.part(model, Vector3.new(2.3, 0.7, 2), at(x, 3.35, -1.2), DARK_WOOD, Enum.Material.WoodPlanks)
		for i = 0, 5 do
			Bloc.ghost(Bloc.ball(model, 0.75, at(x - 0.65 + (i % 3) * 0.65, 3.85, -1.65 + (i // 3) * 0.8), fruit))
		end
	end
end

function Commerces.market(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "Marche")
	local at = placer(base)
	Bloc.part(model, Vector3.new(48, 0.5, 34), at(0, 0.1, 0), PAVING, Enum.Material.Cobblestone)
	marketStall(model, at(-15, 0.35, 4) * CFrame.Angles(0, math.rad(-20), 0), GREEN)
	marketStall(model, at(0, 0.35, 8), RED)
	marketStall(model, at(15, 0.35, 4) * CFrame.Angles(0, math.rad(20), 0), BLUE)
	for _, spot in { { -9, -8 }, { 10, -10 }, { 20, -5 }, { -20, -6 } } do
		Bloc.cylinder(model, 2.6, 2.2, at(spot[1], 1.65, spot[2]), WOOD, Enum.Material.WoodPlanks)
		Bloc.ghost(Bloc.cylinder(model, 0.25, 2.35, at(spot[1], 2.3, spot[2]), DARK, Enum.Material.Metal))
		Bloc.ghost(Bloc.cylinder(model, 0.25, 2.35, at(spot[1], 1, spot[2]), DARK, Enum.Material.Metal))
	end
end

-- Roue, axe le long de X
local function wheel(parent: Instance, cf: CFrame, diameter: number, thickness: number)
	local turned = cf * CFrame.Angles(0, 0, math.rad(90))
	Bloc.cylinder(parent, thickness, diameter, turned, DARK, Enum.Material.Rubber)
	Bloc.ghost(Bloc.cylinder(parent, thickness + 0.1, diameter * 0.45, turned, METAL, Enum.Material.Metal))
end

local function bike(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "VeloExpo")
	local at = placer(base)
	wheel(model, at(0, 1.2, -1.7), 2.4, 0.3)
	wheel(model, at(0, 1.2, 1.7), 2.4, 0.3)
	Bloc.part(model, Vector3.new(0.25, 0.25, 3.4), at(0, 1.5, 0), RED, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(0.25, 1.8, 0.25), at(0, 2.2, 0.7), RED, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(0.25, 2, 0.25), at(0, 2.3, -1.4) * CFrame.Angles(math.rad(15), 0, 0), RED, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(0.6, 0.25, 1.1), at(0, 3.2, 0.8), DARK, Enum.Material.Leather)
	Bloc.part(model, Vector3.new(1.8, 0.2, 0.2), at(0, 3.4, -1.7), DARK, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(1.5, 0.8, 1.2), at(0, 2.4, 2.1), WOOD, Enum.Material.WoodPlanks)
end

local function car(parent: Instance, base: CFrame, color: Color3)
	local model = Bloc.model(parent, "VoitureExpo")
	local at = placer(base)
	Bloc.part(model, Vector3.new(5, 1.6, 10), at(0, 2, 0), color, Enum.Material.SmoothPlastic)
	Bloc.part(model, Vector3.new(4.6, 1.8, 4.6), at(0, 3.7, 0.8), GLASS, Enum.Material.Glass)
	Bloc.part(model, Vector3.new(4.9, 0.35, 4.9), at(0, 4.75, 0.8), color, Enum.Material.SmoothPlastic)
	for _, x in { -2.4, 2.4 } do
		wheel(model, at(x, 1.2, -3.2), 2.4, 0.9)
		wheel(model, at(x, 1.2, 3.2), 2.4, 0.9)
	end
	for _, x in { -1.6, 1.6 } do
		Bloc.part(model, Vector3.new(1, 0.6, 0.2), at(x, 2.2, -5.05), Color3.fromRGB(255, 240, 180), Enum.Material.Neon)
		Bloc.part(model, Vector3.new(1, 0.5, 0.2), at(x, 2.2, 5.05), RED, Enum.Material.Neon)
	end
end

local function truck(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "CamionExpo")
	local at = placer(base)
	Bloc.part(model, Vector3.new(5.6, 1, 15), at(0, 2.2, 0), DARK, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(6, 4.6, 4.4), at(0, 4.8, -5.2), BLUE, Enum.Material.SmoothPlastic)
	Bloc.part(model, Vector3.new(5.4, 1.8, 0.3), at(0, 5.7, -7.45), GLASS, Enum.Material.Glass)
	Bloc.part(model, Vector3.new(6, 0.5, 9.6), at(0, 2.95, 2.5), WOOD, Enum.Material.WoodPlanks)
	for _, x in { -2.85, 2.85 } do
		Bloc.part(model, Vector3.new(0.3, 1.8, 9.6), at(x, 4.1, 2.5), WOOD, Enum.Material.WoodPlanks)
	end
	Bloc.part(model, Vector3.new(6, 1.8, 0.3), at(0, 4.1, 7.15), WOOD, Enum.Material.WoodPlanks)
	for _, x in { -2.9, 2.9 } do
		for _, z in { -5, 2.2, 5.4 } do
			wheel(model, at(x, 1.5, z), 3, 1.1)
		end
	end
end

-- Magasin de véhicules : hall vitré au fond, parc d'exposition devant
function Commerces.vehicleShop(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "MagasinVehicules")
	local at = placer(base)
	Bloc.part(model, Vector3.new(52, 0.5, 46), at(0, 0.1, -2), Color3.fromRGB(90, 92, 98), Enum.Material.Concrete)
	-- Hall
	Bloc.part(model, Vector3.new(44, 13, 1), at(0, 6.8, 20), CREAM, Enum.Material.Plaster)
	for _, x in { -22, 22 } do
		Bloc.part(model, Vector3.new(1, 13, 15), at(x, 6.8, 13), CREAM, Enum.Material.Plaster)
	end
	for i = -2, 2 do
		local pane = Bloc.part(model, Vector3.new(8, 8.6, 0.3), at(i * 8.8, 4.8, 6), GLASS, Enum.Material.Glass)
		pane.Transparency = 0.45
	end
	for i = 0, 5 do
		Bloc.part(model, Vector3.new(0.8, 9, 0.8), at(-22 + i * 8.8, 4.8, 6), DARK, Enum.Material.Metal)
	end
	Bloc.part(model, Vector3.new(46, 0.8, 17), at(0, 13.6, 13), DARK, Enum.Material.Metal)
	local banner = Bloc.part(model, Vector3.new(46, 4, 1), at(0, 11.2, 5.6), RED, Enum.Material.SmoothPlastic)
	banner.Name = "Enseigne"
	Bloc.paint(banner, "🚲  🚗  🚚", Enum.NormalId.Front)
	Bloc.sign(banner, "sign_vehicles", 7)
	-- Exposition
	bike(model, at(-16, 0.35, -10) * CFrame.Angles(0, math.rad(60), 0))
	car(model, at(-2, 0.35, -10) * CFrame.Angles(0, math.rad(25), 0), RED)
	truck(model, at(15, 0.35, -9) * CFrame.Angles(0, math.rad(-25), 0))
	-- Fanions
	for i = 0, 12 do
		local color = ({ RED, GOLD, BLUE, GREEN })[i % 4 + 1]
		Bloc.ghost(Bloc.wedge(model, Vector3.new(0.15, 1.2, 1.2), at(-24 + i * 4, 8.4, -23) * CFrame.Angles(math.rad(180), math.rad(90), 0), color, Enum.Material.Fabric))
	end
	for _, x in { -25, 25 } do
		Bloc.part(model, Vector3.new(0.5, 9.4, 0.5), at(x, 4.7, -23), METAL, Enum.Material.Metal)
	end
	Bloc.ghost(Bloc.part(model, Vector3.new(50, 0.12, 0.12), at(0, 9.1, -23), DARK, Enum.Material.Metal))
end

-- Panneau d'un classement. Les noms des joueurs arriveront avec les classements.
local function rankingBoard(parent: Instance, cf: CFrame, stat: string, icon: string, key: string)
	for _, x in { -7, 7 } do
		Bloc.part(parent, Vector3.new(1, 15, 1), cf * CFrame.new(x, 7.5, 0.4), DARK_WOOD, Enum.Material.Wood)
	end
	Bloc.part(parent, Vector3.new(14.4, 13, 0.6), cf * CFrame.new(0, 8.4, 0.3), DARK_WOOD, Enum.Material.Wood)
	local screen = Bloc.part(parent, Vector3.new(12.8, 11.4, 0.3), cf * CFrame.new(0, 8.4, -0.1), Color3.fromRGB(38, 52, 72), Enum.Material.SmoothPlastic)
	screen.Name = "Classement"
	screen:SetAttribute("Stat", stat)
	screen:AddTag("Classement")
	Bloc.paint(screen, icon .. "\n🥇 ———\n🥈 ———\n🥉 ———", Enum.NormalId.Front)
	Bloc.sign(screen, key, 9)
	Bloc.roof(parent, 15.6, 1.8, 3, cf * CFrame.new(0, 15.2, 0.2), BLUE, Enum.Material.RoofShingles)
end

-- Coin des classements : temps de jeu, argent, et un podium
function Commerces.rankings(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "Classements")
	local at = placer(base)
	Bloc.part(model, Vector3.new(44, 0.5, 30), at(0, 0.1, 0), PAVING, Enum.Material.Cobblestone)
	rankingBoard(model, at(-11, 0.35, 8) * CFrame.Angles(0, math.rad(-12), 0), "playtime", "⏱️", "sign_top_playtime")
	rankingBoard(model, at(11, 0.35, 8) * CFrame.Angles(0, math.rad(12), 0), "money", "💰", "sign_top_money")
	local steps = { { 0, 3.4, GOLD }, { -4.2, 2.4, METAL }, { 4.2, 1.6, Color3.fromRGB(200, 125, 70) } }
	for i, step in steps do
		local block = Bloc.part(model, Vector3.new(4, step[2], 4), at(step[1], 0.35 + step[2] / 2, -6), step[3], Enum.Material.Metal)
		Bloc.paint(block, tostring(i), Enum.NormalId.Front, DARK)
	end
	-- La coupe, en haut du podium
	Bloc.cylinder(model, 0.4, 1.6, at(0, 3.95, -6), GOLD, Enum.Material.Metal)
	Bloc.cylinder(model, 1.2, 0.5, at(0, 4.75, -6), GOLD, Enum.Material.Metal)
	Bloc.cylinder(model, 1.4, 1.8, at(0, 6, -6), GOLD, Enum.Material.Metal)
end

return Commerces
