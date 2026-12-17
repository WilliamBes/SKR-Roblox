-- Le camion de livraison : haute cabine et grand plateau à ridelles, pour vingt-quatre caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Camion = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local RADIUS = 1.6
local FLOOR = 3.2 -- plateau
local BED = 6.9 -- son milieu

function Camion.racks(half: number): { CFrame }
	return Roues.grid(FLOOR, { -2.4, 0, 2.4 }, { BED - 3, BED - 1, BED + 1, BED + 3 }, 2, half)
end

function Camion.build(model: Model, base: CFrame)
	local at, box = Roues.tools(model, base)
	local lift = Config.Vehicles.truck.lift
	local paint = C.jaune
	for _, side in { -1, 1 } do
		for _, z in { -2.2, 6.2, 9.7 } do
			Roues.tyre(model, at(side * 3.1, RADIUS, z), RADIUS, 1.1)
		end
		Roues.fender(model, at(side * 3.1, RADIUS, -2.2), RADIUS + 0.24, 1.3, C.fer)
		-- Réservoir et marchepied
		Bloc.ghost(Bloc.cylinder(model, 2, 1.1, at(side * 2.8, 1.8, 2.9) * CFrame.Angles(math.rad(90), 0, 0), C.acier, METAL))
		box(Vector3.new(0.9, 0.18, 1.3), at(side * 3.2, 1.5, 0.3), C.fer, METAL)
	end
	box(Vector3.new(4, 0.8, 15), at(0, 1.9, 3.8), C.fer, METAL)

	-- Cabine
	model.PrimaryPart = box(Vector3.new(6.2, 0.6, 5.2), at(0, lift + 0.6, -1.2), paint)
	box(Vector3.new(6.2, 2.1, 1.4), at(0, lift + 1.35, -3.3), paint)
	for _, side in { -1, 1 } do
		box(Vector3.new(0.4, 2, 5), at(side * 3, lift + 1.5, -1.2), paint)
		box(Vector3.new(0.46, 0.22, 5), at(side * 3, lift + 2.55, -1.2), C.creme)
		box(Vector3.new(0.14, 0.18, 0.7), at(side * 3.24, lift + 2, 0.5), C.fer, METAL)
		for _, z in { -3.6, 1.1 } do
			box(Vector3.new(0.4, 3.5, 0.4), at(side * 2.9, lift + 4.2, z), paint)
		end
		Roues.lamp(model, at(side * 2.2, lift + 0.9, -4.05), 0.75)
		box(Vector3.new(0.2, 1.3, 0.6), at(side * 3.7, lift + 3.5, -3.3), C.fer, METAL)
	end
	box(Vector3.new(6, 5.4, 0.4), at(0, lift + 3.2, 1.35), paint)
	box(Vector3.new(5.6, 3, 0.1), at(0, lift + 4.15, -3.6), C.vitre, Enum.Material.Glass).Transparency = 0.65
	box(Vector3.new(6.7, 0.5, 5.6), at(0, lift + 6.1, -1.2), C.creme)
	local sign = box(Vector3.new(3.4, 1.1, 0.5), at(0, lift + 6.85, -3.2), C.rouge)
	Bloc.paint(sign, "🌾 🥚 🍞", Enum.NormalId.Front)
	box(Vector3.new(3, 1, 0.16), at(0, lift + 1.1, -4.08), C.fer, METAL)
	for i = -1, 1 do
		box(Vector3.new(2.8, 0.14, 0.12), at(0, lift + 1.1 + i * 0.3, -4.2), C.creme)
	end
	box(Vector3.new(6.8, 0.7, 0.6), at(0, 1.5, -4.2), C.creme)
	box(Vector3.new(5.4, 0.5, 0.6), at(0, lift + 2.3, -2.3), C.fer)
	Roues.tube(model, base, Vector3.new(0, lift + 2.2, -2.1), Vector3.new(0, lift + 2.85, -1.45), 0.22, C.fer)
	Roues.steering(model, at(0, lift + 2.9, -1.4))
	Roues.seat(model, at(0, lift + 2.2, 0.35))

	-- Plateau et ridelles en planches
	Roues.planks(model, at(0, FLOOR - 0.1, BED), 7.6, 8.6)
	for i, y in { 0.35, 1.15 } do
		local tint = if i == 1 then C.bois else C.boisClair
		for _, side in { -1, 1 } do
			box(Vector3.new(0.24, 0.6, 8.6), at(side * 3.85, FLOOR + y, BED), tint, WOOD)
		end
		box(Vector3.new(7.6, 0.6, 0.24), at(0, FLOOR + y, BED + 4.3), tint, WOOD)
	end
	for _, side in { -1, 1 } do
		for _, z in { -4.1, 0, 4.1 } do
			box(Vector3.new(0.34, 2, 0.34), at(side * 3.92, FLOOR + 0.7, BED + z), C.boisSombre, WOOD)
		end
		box(Vector3.new(0.7, 0.5, 0.14), at(side * 3, FLOOR - 0.5, BED + 4.4), C.rouge, Enum.Material.Neon)
	end
end

return Camion
