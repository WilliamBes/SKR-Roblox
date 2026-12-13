-- Les lieux du village : étals du marché, magasin de véhicules et coin des classements.
-- base : au sol, au centre du lieu, façade vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Commerces = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local SLATE = Enum.Material.Slate
local METAL = Enum.Material.Metal

local function placer(base: CFrame)
	return function(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
end

-- Verre à léger reflet
local function glass(parent: Instance, size: Vector3, cf: CFrame): Part
	local pane = Bloc.part(parent, size, cf, C.vitre, Enum.Material.Glass)
	pane.Reflectance = 0.15
	return pane
end

-- Étal de décor : table, auvent rayé et cagettes de légumes
local function marketStall(parent: Instance, base: CFrame, color: Color3)
	local model = Bloc.model(parent, "Etal")
	local at = placer(base)
	for _, x in { -4, 4 } do
		for _, z in { -2.2, 2.2 } do
			Bloc.box(model, Vector3.new(0.5, 7, 0.5), at(x, 3.5, z), C.boisSombre, WOOD)
		end
	end
	Bloc.part(model, Vector3.new(8.4, 0.4, 3), at(0, 2.8, -1.2), C.boisClair, WOOD)
	for i = 0, 2 do
		Bloc.part(model, Vector3.new(8, 0.84, 0.3), at(0, 0.45 + i * 0.87, -2.4), C.bois:Lerp(C.boisClair, (i % 2) * 0.6), WOOD)
	end
	for i = 0, 5 do
		local stripe = if i % 2 == 0 then color else C.creme
		Bloc.part(model, Vector3.new(1.55, 0.3, 6), at(-3.9 + i * 1.56, 7.4, -0.3) * CFrame.Angles(math.rad(-12), 0, 0), stripe)
	end
	Bloc.ghost(Bloc.part(model, Vector3.new(9.4, 0.4, 0.3), at(0, 6.7, -3.25), C.creme, WOOD))
	local produce = { C.rouge, C.orange, C.feuille }
	for crate, fruit in produce do
		local x = (crate - 2) * 2.7
		Bloc.box(model, Vector3.new(2.3, 0.7, 2), at(x, 3.35, -1.2), C.boisSombre, WOOD, { arete = 0.1 })
		for i = 0, 5 do
			local turned = at(x - 0.65 + (i % 3) * 0.65, 3.85, -1.65 + (i // 3) * 0.8) * CFrame.Angles(0, i * 0.5, 0)
			Bloc.ghost(Bloc.box(model, Vector3.new(0.6, 0.6, 0.6), turned, fruit, nil, { arete = 0.16 }))
		end
	end
end

function Commerces.market(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "Marche")
	local at = placer(base)
	Bloc.part(model, Vector3.new(48, 0.5, 34), at(0, 0.1, 0), Palette.sombre(C.chemin, 0.08))
	marketStall(model, at(-15, 0.35, 4) * CFrame.Angles(0, math.rad(-20), 0), C.sapin)
	marketStall(model, at(0, 0.35, 8), C.rouge)
	marketStall(model, at(15, 0.35, 4) * CFrame.Angles(0, math.rad(20), 0), C.bleu)
	-- Tonneaux cerclés
	for _, spot in { { -9, -8 }, { 10, -10 }, { 20, -5 }, { -20, -6 } } do
		Bloc.cylinder(model, 2.6, 2.2, at(spot[1], 1.65, spot[2]), C.bois, WOOD)
		Bloc.ghost(Bloc.cylinder(model, 0.25, 2.35, at(spot[1], 2.3, spot[2]), C.fer, METAL))
		Bloc.ghost(Bloc.cylinder(model, 0.25, 2.35, at(spot[1], 1, spot[2]), C.fer, METAL))
		Bloc.ghost(Bloc.cylinder(model, 0.15, 1.8, at(spot[1], 3, spot[2]), C.boisClair, WOOD))
	end
end

-- Roue à pans, axe le long de X
local function wheel(parent: Instance, cf: CFrame, diameter: number, thickness: number)
	local turned = cf * CFrame.Angles(0, 0, math.rad(90))
	Bloc.cylinder(parent, thickness, diameter, turned, C.fer)
	Bloc.ghost(Bloc.cylinder(parent, thickness + 0.1, diameter * 0.45, turned, C.jaune, METAL))
end

local function bike(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "VeloExpo")
	local at = placer(base)
	wheel(model, at(0, 1.2, -1.7), 2.4, 0.3)
	wheel(model, at(0, 1.2, 1.7), 2.4, 0.3)
	Bloc.part(model, Vector3.new(0.3, 0.3, 3.4), at(0, 1.5, 0), C.rouge, METAL)
	Bloc.part(model, Vector3.new(0.3, 1.8, 0.3), at(0, 2.2, 0.7), C.rouge, METAL)
	Bloc.part(model, Vector3.new(0.3, 2, 0.3), at(0, 2.3, -1.4) * CFrame.Angles(math.rad(15), 0, 0), C.rouge, METAL)
	Bloc.box(model, Vector3.new(0.7, 0.3, 1.1), at(0, 3.2, 0.8), C.cuir)
	Bloc.box(model, Vector3.new(1.8, 0.24, 0.24), at(0, 3.4, -1.7), C.fer)
	Bloc.box(model, Vector3.new(1.5, 0.8, 1.2), at(0, 2.4, 2.1), C.boisClair, WOOD, { haut = { 1.15, 1.1 } })
end

local function car(parent: Instance, base: CFrame, color: Color3)
	local model = Bloc.model(parent, "VoitureExpo")
	local at = placer(base)
	Bloc.box(model, Vector3.new(5, 1.6, 10), at(0, 2, 0), color, nil, { arete = 0.3 })
	local cabin = Bloc.box(model, Vector3.new(4.6, 1.8, 4.6), at(0, 3.7, 0.8), C.vitre, Enum.Material.Glass, { arete = 0.14, haut = { 0.9, 0.82 } })
	cabin.Reflectance = 0.15
	Bloc.box(model, Vector3.new(4.5, 0.4, 4.1), at(0, 4.75, 0.8), color, nil, { arete = 0.14 })
	for _, z in { -5.1, 5.1 } do
		Bloc.box(model, Vector3.new(5.2, 0.5, 0.4), at(0, 1.4, z), C.creme, nil, { arete = 0.1 })
	end
	for _, x in { -2.4, 2.4 } do
		wheel(model, at(x, 1.2, -3.2), 2.4, 0.9)
		wheel(model, at(x, 1.2, 3.2), 2.4, 0.9)
	end
	for _, x in { -1.6, 1.6 } do
		Bloc.part(model, Vector3.new(1, 0.6, 0.2), at(x, 2.2, -5.05), C.lampe, Enum.Material.Neon)
		Bloc.part(model, Vector3.new(1, 0.5, 0.2), at(x, 2.2, 5.05), C.rouge, Enum.Material.Neon)
	end
end

local function truck(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "CamionExpo")
	local at = placer(base)
	Bloc.part(model, Vector3.new(5.6, 1, 15), at(0, 2.2, 0), C.fer)
	Bloc.box(model, Vector3.new(6, 4.6, 4.4), at(0, 4.8, -5.2), C.bleu, nil, { arete = 0.35 })
	Bloc.box(model, Vector3.new(6.2, 0.4, 4.6), at(0, 7.2, -5.2), C.creme, nil, { arete = 0.14 })
	glass(model, Vector3.new(5, 1.8, 0.3), at(0, 5.7, -7.35))
	Bloc.part(model, Vector3.new(6, 0.5, 9.6), at(0, 2.95, 2.5), C.boisSombre, WOOD)
	-- Ridelles en planches
	for i, y in { 3.65, 4.55 } do
		local tint = if i == 1 then C.bois else C.boisClair
		for _, x in { -2.85, 2.85 } do
			Bloc.part(model, Vector3.new(0.3, 0.84, 9.6), at(x, y, 2.5), tint, WOOD)
		end
		Bloc.part(model, Vector3.new(6, 0.84, 0.3), at(0, y, 7.15), tint, WOOD)
	end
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
	Bloc.part(model, Vector3.new(52, 0.5, 46), at(0, 0.1, -2), C.goudron)
	-- Hall en planches couchées, sur trois teintes
	for i = 0, 3 do
		local tint = C.creme:Lerp(C.paille, (i * 3 % 4) / 8)
		Bloc.part(model, Vector3.new(44, 3.25, 1), at(0, 1.925 + i * 3.25, 20), tint, WOOD)
		for _, x in { -22, 22 } do
			Bloc.part(model, Vector3.new(1, 3.25, 15), at(x, 1.925 + i * 3.25, 13), tint, WOOD)
		end
	end
	for i = -2, 2 do
		local pane = glass(model, Vector3.new(8, 8.6, 0.3), at(i * 8.8, 4.8, 6))
		pane.Transparency = 0.45
	end
	for i = 0, 5 do
		Bloc.box(model, Vector3.new(0.8, 9, 0.8), at(-22 + i * 8.8, 4.8, 6), C.boisSombre, WOOD, { arete = 0.12 })
	end
	Bloc.part(model, Vector3.new(46, 0.8, 17), at(0, 13.6, 13), C.toit, WOOD)
	Bloc.ghost(Bloc.part(model, Vector3.new(46.4, 0.5, 0.5), at(0, 13.9, 4.4), C.creme, WOOD))
	local banner = Bloc.part(model, Vector3.new(46, 4, 1), at(0, 11.2, 5.6), C.rouge)
	banner.Name = "Enseigne"
	Bloc.paint(banner, "🚲  🚗  🚚", Enum.NormalId.Front)
	Bloc.sign(banner, "sign_vehicles", 7)
	Bloc.ghost(Bloc.part(model, Vector3.new(46.4, 0.4, 1.3), at(0, 9.1, 5.6), C.creme, WOOD))
	-- Exposition
	bike(model, at(-16, 0.35, -10) * CFrame.Angles(0, math.rad(60), 0))
	car(model, at(-2, 0.35, -10) * CFrame.Angles(0, math.rad(25), 0), C.rouge)
	truck(model, at(15, 0.35, -9) * CFrame.Angles(0, math.rad(-25), 0))
	-- Fanions
	local flags = { C.rouge, C.jaune, C.bleu, C.feuille }
	for i = 0, 12 do
		Bloc.ghost(Bloc.wedge(model, Vector3.new(0.15, 1.2, 1.2), at(-24 + i * 4, 8.4, -23) * CFrame.Angles(math.rad(180), math.rad(90), 0), flags[i % 4 + 1]))
	end
	for _, x in { -25, 25 } do
		Bloc.box(model, Vector3.new(0.5, 9.4, 0.5), at(x, 4.7, -23), C.boisSombre, WOOD)
	end
	Bloc.ghost(Bloc.part(model, Vector3.new(50, 0.12, 0.12), at(0, 9.1, -23), C.fer))
end

-- Panneau d'un classement. Les noms des joueurs arriveront avec les classements.
local function rankingBoard(parent: Instance, cf: CFrame, stat: string, icon: string, key: string)
	for _, x in { -7.3, 7.3 } do
		Bloc.box(parent, Vector3.new(1, 15, 1), cf * CFrame.new(x, 7.5, 0.4), C.boisSombre, WOOD, { arete = 0.14 })
	end
	Bloc.part(parent, Vector3.new(14, 12.8, 0.6), cf * CFrame.new(0, 8.4, 0.3), C.bois, WOOD)
	local screen = Bloc.part(parent, Vector3.new(12.8, 11.4, 0.3), cf * CFrame.new(0, 8.4, -0.1), Palette.sombre(C.bleu, 0.4))
	screen.Name = "Classement"
	screen:SetAttribute("Stat", stat)
	screen:AddTag("Classement")
	Bloc.paint(screen, icon .. "\n🥇 ———\n🥈 ———\n🥉 ———", Enum.NormalId.Front)
	Bloc.sign(screen, key, 9)
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(14, 0.6, 0.7), cf * CFrame.new(0, 8.4 + side * 6, -0.1), C.boisClair, WOOD))
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.6, 11.4, 0.7), cf * CFrame.new(side * 6.7, 8.4, -0.1), C.boisClair, WOOD))
	end
	Bloc.roof(parent, 16.2, 1.8, 3, cf * CFrame.new(0, 15.2, 0.2), C.bleu)
end

-- Coin des classements : temps de jeu, argent, et un podium
function Commerces.rankings(parent: Instance, base: CFrame)
	local model = Bloc.model(parent, "Classements")
	local at = placer(base)
	Bloc.part(model, Vector3.new(44, 0.5, 30), at(0, 0.1, 0), Palette.sombre(C.pierre, 0.08), SLATE)
	rankingBoard(model, at(-11, 0.35, 8) * CFrame.Angles(0, math.rad(-12), 0), "playtime", "⏱️", "sign_top_playtime")
	rankingBoard(model, at(11, 0.35, 8) * CFrame.Angles(0, math.rad(12), 0), "money", "💰", "sign_top_money")
	local steps = { { 0, 3.4, C.jaune }, { -4.2, 2.4, C.acier }, { 4.2, 1.6, C.cuir } }
	for i, step in steps do
		local x, height, color = step[1] :: number, step[2] :: number, step[3] :: Color3
		local block = Bloc.part(model, Vector3.new(3.9, height - 0.25, 3.9), at(x, 0.35 + (height - 0.25) / 2, -6), color)
		Bloc.paint(block, tostring(i), Enum.NormalId.Front, C.encre)
		Bloc.box(model, Vector3.new(4.2, 0.25, 4.2), at(x, 0.225 + height, -6), C.creme, nil, { arete = 0.1 })
	end
	-- La coupe, en haut du podium
	Bloc.cylinder(model, 0.4, 1.6, at(0, 3.95, -6), C.boisSombre, WOOD)
	Bloc.cylinder(model, 1.2, 0.5, at(0, 4.75, -6), C.jaune, METAL)
	Bloc.taper(model, 1.4, 2, 1.6, at(0, 6.05, -6), C.jaune, METAL, 8)
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.box(model, Vector3.new(0.3, 0.9, 0.3), at(side * 1.05, 6.1, -6), C.jaune, METAL))
	end
end

return Commerces
