-- Le tracteur et sa remorque en bois, pour dix caisses. La remorque est un sous-modèle accroché par
-- l'attelage : elle tourne avec un temps de retard (voir client/Vehicule).
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Tracteur = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local BIG, SMALL = 2.1, 1.3 -- rayon des roues
local HITCH = 2.9 -- l'attelage, derrière le conducteur
local FLOOR = 2.3 -- plateau de la remorque
local BED = 7.6 -- son milieu

function Tracteur.racks(half: number): { CFrame }
	local places = Roues.grid(FLOOR, { -1.2, 1.2 }, { BED - 2, BED, BED + 2 }, 1, half)
	local top = Roues.grid(FLOOR + 2 * half + 0.04, { -1.2, 1.2 }, { BED - 1, BED + 1 }, 1, half)
	return table.move(top, 1, #top, #places + 1, places)
end

local function trailer(model: Model, base: CFrame)
	local group = Bloc.model(model, "Remorque")
	local at, box = Roues.tools(group, base)
	group.PrimaryPart = box(Vector3.new(0.4, 0.5, 0.4), at(0, 1.5, HITCH), C.fer, METAL)
	group:SetAttribute("Longueur", BED + 0.6 - HITCH) -- de l'attelage à l'essieu
	box(Vector3.new(0.3, 0.3, 2), at(0, 1.55, HITCH + 0.9), C.fer, METAL)
	for _, side in { -1, 1 } do
		Roues.tyre(group, at(side * 2.95, SMALL, BED + 0.6), SMALL, 0.8)
		box(Vector3.new(0.3, 0.34, 6.4), at(side * 1.6, FLOOR - 0.36, BED), C.boisSombre, WOOD)
		box(Vector3.new(0.18, 0.5, 6.5), at(side * 2.5, FLOOR + 0.25, BED), C.boisClair, WOOD)
		box(Vector3.new(0.18, 0.3, 6.5), at(side * 2.5, FLOOR + 0.8, BED), C.rouge)
		for _, z in { -3.1, 0, 3.1 } do
			box(Vector3.new(0.28, 1.3, 0.28), at(side * 2.56, FLOOR + 0.4, BED + z), C.boisSombre, WOOD)
		end
		box(Vector3.new(0.4, 0.3, 0.12), at(side * 2, FLOOR - 0.2, BED + 3.3), C.rouge, Enum.Material.Neon)
	end
	box(Vector3.new(5.9, 0.26, 0.3), at(0, SMALL, BED + 0.6), C.fer, METAL)
	Roues.planks(group, at(0, FLOOR - 0.1, BED), 5, 6.5)
	for _, z in { -3.25, 3.25 } do
		box(Vector3.new(5, 0.5, 0.18), at(0, FLOOR + 0.25, BED + z), C.boisClair, WOOD)
	end
end

function Tracteur.build(model: Model, base: CFrame)
	local at, box = Roues.tools(model, base)
	local lift = Config.Vehicles.tractor.lift
	local paint = C.rouge
	for _, side in { -1, 1 } do
		Roues.tyre(model, at(side * 2.1, BIG, 0.75), BIG, 1.15)
		Roues.fender(model, at(side * 2.1, BIG, 0.75), BIG + 0.24, 1.35, paint)
		Roues.tyre(model, at(side * 1.75, SMALL, -4.7), SMALL, 0.8)
		-- Marchepied
		box(Vector3.new(0.8, 0.14, 0.8), at(side * 1.5, 1.2, -1.5), C.fer, METAL)
	end
	box(Vector3.new(3.6, 0.3, 0.4), at(0, SMALL, -4.7), C.fer, METAL)
	box(Vector3.new(1.3, 1, 8), at(0, 1.75, -1.9), C.fer, METAL)
	box(Vector3.new(3, 0.2, 3), at(0, lift + 0.8, -0.2), C.fer, METAL)
	box(Vector3.new(0.5, 0.4, 1.2), at(0, 1.5, HITCH - 0.5), C.fer, METAL)

	-- Capot, calandre, phares et pot d'échappement
	box(Vector3.new(2, 1.7, 4.2), at(0, 3.1, -3.95), paint)
	box(Vector3.new(2.08, 0.26, 4.1), at(0, 3.45, -3.95), C.creme)
	box(Vector3.new(1.6, 1.3, 0.2), at(0, 2.95, -6.1), C.fer, METAL)
	for i = -1, 1 do
		box(Vector3.new(1.5, 0.12, 0.12), at(0, 2.95 + i * 0.36, -6.22), C.acier, METAL)
	end
	for _, x in { -0.72, 0.72 } do
		Roues.lamp(model, at(x, 3.7, -6.14), 0.42)
	end
	box(Vector3.new(0.3, 1.9, 0.3), at(0.6, 4.8, -4.6), C.fer, METAL)
	box(Vector3.new(0.42, 0.22, 0.5), at(0.6, 5.8, -4.5), C.acier, METAL)

	-- Poste de conduite, sous son toit rayé
	model.PrimaryPart = box(Vector3.new(1.8, 0.9, 1.4), at(0, lift + 1.3, 0.5), paint)
	Roues.tube(model, base, Vector3.new(0, lift + 2, -1.9), Vector3.new(0, lift + 2.85, -1.4), 0.22, C.fer)
	Roues.steering(model, at(0, lift + 2.9, -1.36))
	Roues.seat(model, at(0, lift + 2.2, 0.35))
	for _, x in { -1.75, 1.75 } do
		for _, z in { -1.6, 1.9 } do
			box(Vector3.new(0.22, 4.9, 0.22), at(x, lift + 4.2, z), C.boisSombre, WOOD)
		end
	end
	Roues.awning(model, at(0, lift + 6.75, 0.15), 4.3, 4.6, paint)
	trailer(model, base)
end

return Tracteur
