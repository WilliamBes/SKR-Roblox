-- Le pick-up : cabine ouverte et longue benne en bois, pour seize caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Pickup = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local RADIUS = 1.4
local FRONT, BACK = -3.9, 7
local FLOOR = 2.4 -- fond de la benne
local BED = 6.2 -- son milieu

function Pickup.racks(half: number): { CFrame }
	return Roues.grid(FLOOR, { -1.2, 1.2 }, { BED - 3, BED - 1, BED + 1, BED + 3 }, 2, half)
end

function Pickup.build(model: Model, base: CFrame)
	local at, box = Roues.tools(model, base)
	local lift = Config.Vehicles.pickup.lift
	local paint = C.bleu
	for _, side in { -1, 1 } do
		for _, z in { FRONT, BACK } do
			Roues.tyre(model, at(side * 2.5, RADIUS, z), RADIUS, 0.95)
			Roues.fender(model, at(side * 2.5, RADIUS, z), RADIUS + 0.24, 1.2, paint)
		end
	end
	box(Vector3.new(3.8, 0.6, 16), at(0, 1.5, 2), C.fer, METAL)

	-- Nez : capot, calandre, phares et pare-chocs
	box(Vector3.new(4.2, 1.5, 3.6), at(0, 2.75, -4), paint)
	box(Vector3.new(3.6, 0.24, 3.4), at(0, 3.55, -4), Palette.clair(paint, 0.2))
	box(Vector3.new(2.4, 0.8, 0.2), at(0, 2.7, -5.85), C.creme)
	for i = -2, 2 do
		box(Vector3.new(0.14, 0.66, 0.12), at(i * 0.45, 2.7, -5.97), C.fer, METAL)
	end
	for _, x in { -1.65, 1.65 } do
		Roues.lamp(model, at(x, 2.75, -5.88), 0.62)
	end
	box(Vector3.new(5.2, 0.5, 0.5), at(0, 1.6, -6), C.creme)

	-- Cabine : plancher, portes, montants, pare-brise et toit
	model.PrimaryPart = box(Vector3.new(4.4, 0.5, 4), at(0, lift + 0.65, -0.3), paint)
	for _, side in { -1, 1 } do
		box(Vector3.new(0.35, 1.9, 3.7), at(side * 2.3, lift + 1.5, -0.35), paint)
		box(Vector3.new(0.4, 0.2, 3.7), at(side * 2.3, lift + 2.5, -0.35), C.creme)
		box(Vector3.new(0.12, 0.16, 0.6), at(side * 2.5, lift + 2, 0.7), C.acier, METAL)
		for _, z in { -2, 1.4 } do
			box(Vector3.new(0.3, 3.2, 0.3), at(side * 2.2, lift + 4, z), paint)
		end
		box(Vector3.new(0.2, 0.7, 0.5), at(side * 2.75, lift + 2.95, -1.8), C.fer, METAL)
	end
	box(Vector3.new(4.5, 1.9, 0.3), at(0, lift + 1.5, 1.5), paint)
	box(Vector3.new(4.2, 2.8, 0.1), at(0, lift + 4, -2), C.vitre, Enum.Material.Glass).Transparency = 0.65
	box(Vector3.new(5, 0.45, 4.1), at(0, lift + 5.75, -0.3), C.creme)
	box(Vector3.new(4.2, 0.4, 0.5), at(0, lift + 2.3, -1.85), C.fer)
	Roues.steering(model, at(0, lift + 2.9, -1.4))
	Roues.seat(model, at(0, lift + 2.2, 0.35))

	-- Benne
	Roues.planks(model, at(0, FLOOR - 0.1, BED), 5, 8.4)
	for _, side in { -1, 1 } do
		box(Vector3.new(0.28, 1, 8.5), at(side * 2.6, FLOOR + 0.4, BED), paint)
		box(Vector3.new(0.36, 0.2, 8.5), at(side * 2.6, FLOOR + 1, BED), C.boisClair, WOOD)
		box(Vector3.new(0.4, 0.5, 0.14), at(side * 2.5, FLOOR - 0.2, BED + 4.35), C.rouge, Enum.Material.Neon)
	end
	local gate = box(Vector3.new(5, 1, 0.28), at(0, FLOOR + 0.4, BED + 4.25), paint)
	Bloc.paint(gate, "🌾", Enum.NormalId.Back, C.creme)
	box(Vector3.new(5.2, 0.4, 0.4), at(0, 1.6, BED + 4.5), C.creme)
end

return Pickup
