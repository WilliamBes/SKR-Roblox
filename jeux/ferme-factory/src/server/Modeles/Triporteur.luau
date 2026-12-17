-- Le triporteur : un vélo à trois roues qui pousse un grand bac en bois, pour quatre caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Triporteur = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local RADIUS = 1.15
local AXLE = -3.95 -- les deux roues avant, sous le milieu du bac
local BACK = 2.2
local FLOOR = 1.5 -- fond du bac

function Triporteur.racks(half: number): { CFrame }
	return Roues.grid(FLOOR, { -1.2, 1.2 }, { -4.95, -2.95 }, 1, half)
end

function Triporteur.build(model: Model, base: CFrame)
	local at, box = Roues.tools(model, base)
	local green = C.sapin
	for i, side in { -1, 1 } do
		Roues.wheel(model, if i == 1 then "RoueGauche" else "RoueDroite", at(side * 2.95, RADIUS, AXLE), RADIUS, 0.32)
		Roues.fender(model, at(side * 2.95, RADIUS, AXLE), RADIUS + 0.2, 0.5, green)
	end
	Roues.wheel(model, "RoueArriere", at(0, RADIUS, BACK), RADIUS, 0.32)
	Roues.fender(model, at(0, RADIUS, BACK), RADIUS + 0.2, 0.5, green)

	-- Bac : fond et bords en planches, cornières, et l'épi de la ferme devant
	box(Vector3.new(6, 0.24, 0.3), at(0, RADIUS, AXLE), C.fer, METAL)
	Roues.planks(model, at(0, FLOOR - 0.1, AXLE), 5, 4.2)
	for _, z in { -2.16, 2.16 } do
		box(Vector3.new(5.1, 0.42, 0.18), at(0, FLOOR + 0.22, AXLE + z), C.boisClair, WOOD)
		box(Vector3.new(5.1, 0.3, 0.18), at(0, FLOOR + 0.62, AXLE + z), green)
	end
	for _, x in { -2.5, 2.5 } do
		box(Vector3.new(0.18, 0.42, 4.2), at(x, FLOOR + 0.22, AXLE), C.bois, WOOD)
		box(Vector3.new(0.18, 0.3, 4.2), at(x, FLOOR + 0.62, AXLE), green)
		for _, z in { -2.16, 2.16 } do
			box(Vector3.new(0.3, 1.1, 0.3), at(x, FLOOR + 0.35, AXLE + z), C.boisSombre, WOOD)
		end
	end
	local badge = box(Vector3.new(1.3, 0.9, 0.14), at(0, FLOOR + 0.35, AXLE - 2.28), C.creme, WOOD)
	Bloc.paint(badge, "🌾", Enum.NormalId.Front, C.encre)
	for _, x in { -1.7, 1.7 } do
		Roues.lamp(model, at(x, FLOOR + 0.2, AXLE - 2.3), 0.4)
	end

	-- Cadre, guidon et selle
	local crank, saddle, head = Vector3.new(0, 0.95, -0.35), Vector3.new(0, 1.85, 0.45), Vector3.new(0, 2.2, -1.5)
	Roues.tube(model, base, crank, saddle, 0.24, green)
	Roues.tube(model, base, crank, Vector3.new(0, 1.2, -2), 0.26, green)
	Roues.tube(model, base, saddle + Vector3.new(0, -0.25, -0.1), head, 0.22, green)
	for _, x in { -0.27, 0.27 } do
		local side = Vector3.new(x, 0, 0)
		local hub = Vector3.new(x, RADIUS, BACK)
		Roues.tube(model, base, crank + side * 0.6, hub, 0.16, green)
		Roues.tube(model, base, saddle + side * 0.6 + Vector3.new(0, -0.2, 0), hub, 0.16, green)
	end
	Roues.tube(model, base, Vector3.new(0, 1.4, -1.65), Vector3.new(0, 3.05, -1.35), 0.2, C.acier)
	Roues.handlebar(model, at(0, 3.08, -1.34))
	Roues.tube(model, base, saddle, saddle + Vector3.new(0, 0.2, 0.03), 0.16, C.acier)
	local seat = box(Vector3.new(0.8, 0.26, 1.02), at(0, 2.12, 0.42), C.cuir)
	seat.Name = "Selle"
	model.PrimaryPart = seat
	box(Vector3.new(0.34, 0.24, 0.12), at(0, 1.7, 3.5), C.rouge, Enum.Material.Neon)
	Roues.pedals(model, base, crank)
end

return Triporteur
