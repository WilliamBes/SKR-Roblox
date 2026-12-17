-- Le dirigeable : un grand ballon rayé qui porte un pont en bois, pour quarante caisses. Il flotte à la
-- hauteur Config.Vehicles.airship.lift et passe au-dessus des clôtures ; on y monte par l'échelle de corde.
-- base : au sol, sous le pilote, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Dirigeable = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local BALLOON = Vector3.new(0, 12.6, 4.6) -- milieu du ballon, au-dessus du pont
-- Profil du ballon, du nez à la queue : { place le long du ballon, diamètre }
local PROFILE = { { -13, 2 }, { -11.4, 5.6 }, { -8, 9.2 }, { -3.4, 11.2 }, { 2.6, 11.2 }, { 7.6, 8.8 }, { 11.4, 5 }, { 13.4, 2 } }

function Dirigeable.racks(half: number): { CFrame }
	return Roues.grid(Config.Vehicles.airship.lift, { -3.6, -1.2, 1.2, 3.6 }, { 3, 5, 7, 9, 11 }, 2, half)
end

function Dirigeable.build(model: Model, base: CFrame)
	local lift = Config.Vehicles.airship.lift
	local deck = base * CFrame.new(0, lift, 0)
	local at, box = Roues.tools(model, deck)

	-- Ballon : anneaux rayés, nez, ceintures et ailerons
	local along = CFrame.Angles(math.rad(-90), 0, 0) -- le haut des troncs vers l'avant
	for i = 1, #PROFILE - 1 do
		local front, back = PROFILE[i], PROFILE[i + 1]
		local cf = deck * CFrame.new(BALLOON + Vector3.new(0, 0, (front[1] + back[1]) / 2)) * along
		Bloc.ghost(Bloc.taper(model, back[1] - front[1], math.max(front[2], back[2]), front[2] / back[2], cf, if i % 2 == 0 then C.creme else C.rouge, nil, 12))
	end
	Bloc.ghost(Bloc.cylinder(model, 0.7, 2.1, deck * CFrame.new(BALLOON + Vector3.new(0, 0, -13.2)) * along, C.jaune, METAL))
	for _, z in { -3.4, 2.6 } do
		Bloc.ghost(Bloc.cylinder(model, 0.4, 11.5, deck * CFrame.new(BALLOON + Vector3.new(0, 0, z)) * along, C.jaune))
	end
	for turn = 0, 3 do
		local cf = deck * CFrame.new(BALLOON + Vector3.new(0, 0, 11)) * CFrame.Angles(0, 0, turn * math.pi / 2)
		box(Vector3.new(0.4, 4.4, 3.6), cf * CFrame.new(0, 3.6, 0.4), C.bleu)
		box(Vector3.new(0.46, 3.6, 0.8), cf * CFrame.new(0, 4, 2.4), C.jaune)
	end

	-- Pont en planches, coque et proue
	Roues.planks(model, at(0, -0.1, 4.9), 10.2, 15)
	for _, side in { -1, 1 } do
		box(Vector3.new(0.4, 1.1, 15), at(side * 4.95, -0.5, 4.9), C.boisSombre, WOOD)
	end
	box(Vector3.new(9.4, 0.8, 14.4), at(0, -0.62, 4.9), C.bois, WOOD)
	box(Vector3.new(6.4, 0.6, 12), at(0, -1.2, 4.9), C.boisSombre, WOOD)
	local prow = box(Vector3.new(3, 1.6, 0.3), at(0, -0.3, -2.75), C.creme, WOOD)
	Bloc.paint(prow, "🌾", Enum.NormalId.Front, C.encre)

	-- Garde-corps, lanternes et cordages jusqu'au ballon
	for _, side in { -1, 1 } do
		for _, z in { -2.4, 1.2, 4.8, 8.4, 12.2 } do
			box(Vector3.new(0.3, 2, 0.3), at(side * 4.95, 0.95, z), C.boisSombre, WOOD)
		end
		box(Vector3.new(0.26, 0.26, 11.2), at(side * 4.95, 1.95, 6.7), C.boisClair, WOOD)
		Roues.lamp(model, at(side * 4.95, 2.3, -2.4), 0.6)
		for _, z in { -2.4, 4.8, 12.2 } do
			Roues.tube(model, deck, Vector3.new(side * 4.95, 1.9, z), BALLOON + Vector3.new(side * 4.4, -2.6, (z - 4.8) * 0.75), 0.16, C.cuir)
		end
	end
	for _, z in { -2.5, 12.3 } do
		box(Vector3.new(9.9, 0.26, 0.26), at(0, 1.95, z), C.boisClair, WOOD)
	end

	-- Barre du pilote
	box(Vector3.new(0.5, 2.5, 0.5), at(0, 1.25, -1.75), C.boisSombre, WOOD)
	Roues.steering(model, at(0, 2.85, -1.4))

	-- Hélice : elle tourne avec la distance parcourue
	box(Vector3.new(1, 1, 1.2), at(0, 0.4, 12.9), C.fer, METAL)
	local propeller = Bloc.model(model, "Helice")
	local axle = deck * CFrame.new(0, 0.4, 13.7) * CFrame.Angles(0, math.rad(90), 0)
	Roues.turning(propeller, Bloc.ghost(Bloc.box(propeller, Vector3.new(0.5, 0.6, 0.6), axle, C.jaune, METAL)), 0.5)
	for i = 0, 2 do
		local blade = axle * CFrame.Angles(i * math.rad(120), 0, 0) * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, math.rad(25), 0)
		Bloc.ghost(Bloc.box(propeller, Vector3.new(0.16, 2.2, 0.7), blade, C.boisClair, WOOD))
	end

	-- Échelle de corde, jusqu'en bas : c'est là qu'on remonte
	for _, z in { -0.6, 0.6 } do
		Roues.tube(model, base, Vector3.new(-5.3, 0.5, z), Vector3.new(-5.2, lift + 0.4, z), 0.12, C.cuir)
	end
	for i = 0, 4 do
		local step = Bloc.ghost(Bloc.box(model, Vector3.new(0.4, 0.16, 1.4), base * CFrame.new(-5.3, 0.6 + i * (lift - 0.6) / 4.5, 0), C.boisClair, WOOD))
		if i == 2 then
			model.PrimaryPart = step
		end
	end
end

return Dirigeable
