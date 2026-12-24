-- Le magasin de véhicules du village.
-- base : au sol, au centre du lieu, façade vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Vehicules = require(script.Parent.Vehicules)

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
	Vehicules.build("bike", model, at(-16, 0.35, -10) * CFrame.Angles(0, math.rad(60), 0)).Name = "VeloExpo"
	Vehicules.build("quad", model, at(-5, 0.35, -10) * CFrame.Angles(0, math.rad(25), 0)).Name = "QuadExpo"
	Vehicules.build("pickup", model, at(12, 0.35, -13) * CFrame.Angles(0, math.rad(-25), 0)).Name = "PickupExpo"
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

return Commerces
