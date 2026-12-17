-- Le quad : quatre gros pneus, un porte-caisses devant et un grand derrière, pour six caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Roues = require(script.Parent.Roues)

local Quad = {}

local C = Palette.couleurs
local METAL = Enum.Material.Metal

local RADIUS = 1.3
local TRACK = 1.95
local FRONT, BACK = -2.7, 2.6
local RACK = 3.05 -- hauteur des porte-caisses

function Quad.racks(half: number): { CFrame }
	local places = Roues.grid(RACK, { -1.2, 1.2 }, { -3.3 }, 1, half)
	return table.move(Roues.grid(RACK, { -1.2, 1.2 }, { 2.85 }, 2, half), 1, 4, 3, places)
end

function Quad.build(model: Model, base: CFrame)
	local at, box = Roues.tools(model, base)
	local paint = C.orange
	local lift = Config.Vehicles.quad.lift
	for _, side in { -1, 1 } do
		for _, z in { FRONT, BACK } do
			Roues.tyre(model, at(side * TRACK, RADIUS, z), RADIUS, 1.05)
			Roues.fender(model, at(side * TRACK, RADIUS, z), RADIUS + 0.22, 1.35, paint)
		end
		-- Repose-pieds
		box(Vector3.new(0.95, 0.16, 1.7), at(side * 1.15, 0.95, -0.25), C.fer, METAL)
	end
	for _, z in { FRONT, BACK } do
		box(Vector3.new(TRACK * 2, 0.26, 0.3), at(0, RADIUS, z), C.fer, METAL)
	end

	-- Moteur, capot et selle
	box(Vector3.new(1.3, 0.9, 5), at(0, 1.35, 0), C.fer, METAL)
	model.PrimaryPart = box(Vector3.new(1.5, 0.75, 2.5), at(0, 2, 0.6), paint)
	box(Vector3.new(1.9, 0.9, 1.9), at(0, 2.2, -2.5), paint)
	box(Vector3.new(1.1, 0.5, 0.9), at(0, 2.45, -1.4), C.creme)
	box(Vector3.new(1.15, 0.36, 2), at(0, lift + 2.02, 0.5), C.cuir)
	for _, x in { -0.62, 0.62 } do
		Roues.lamp(model, at(x, 2.25, -3.5), 0.46)
		box(Vector3.new(0.4, 0.24, 0.12), at(x, 2, 3.2), C.rouge, Enum.Material.Neon)
	end
	-- Pare-buffle
	for _, y in { 1.15, 1.75 } do
		box(Vector3.new(2.6, 0.2, 0.2), at(0, y, -4.15), C.acier, METAL)
	end
	for _, x in { -1, 1 } do
		box(Vector3.new(0.2, 1, 0.2), at(x, 1.45, -4.1), C.acier, METAL)
		box(Vector3.new(0.2, 0.2, 1), at(x, 1.3, -3.7), C.acier, METAL)
	end
	local handle = Vector3.new(0, lift + 3, -1.34)
	Roues.tube(model, base, Vector3.new(0, 2.4, -1.6), handle, 0.22, C.acier)
	Roues.handlebar(model, base * CFrame.new(handle))

	-- Porte-caisses
	for _, z in { -3.3, 2.85 } do
		Roues.planks(model, at(0, RACK - 0.1, z), 4.9, 2.1)
		for _, x in { -0.75, 0.75 } do
			box(Vector3.new(0.18, RACK - 1.6, 0.18), at(x, RACK / 2 + 0.75, z), C.fer, METAL)
		end
	end
end

return Quad
