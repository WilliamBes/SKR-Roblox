-- Le vélo : cadre rouge, deux porte-caisses (devant et derrière), sonnette et phare.
-- base : au sol, au milieu du vélo, avant vers -Z. Les roues et le pédalier sont des sous-modèles
-- dont le moyeu est la pièce principale : chaque appareil les fait tourner (voir client/Velo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Velo = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local RADIUS = 1.15 -- rayon des roues
local WHEELS = { front = -2.3, back = 2.2 } -- place des moyeux, d'avant en arrière
local RACK = 2.6 -- hauteur des porte-caisses

-- Centre de chaque caisse posée sur le vélo, depuis le sol : devant d'abord. half : demi-hauteur
function Velo.racks(half: number): { CFrame }
	return { CFrame.new(0, RACK + 0.16 + half, -2.55), CFrame.new(0, RACK + 0.16 + half, 2.2) }
end

local function tube(model: Instance, base: CFrame, from: Vector3, to: Vector3, thickness: number, color: Color3)
	local a, b = base * from, base * to
	local part = Bloc.ghost(Bloc.part(model, Vector3.new(thickness, thickness, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, base.UpVector), color, METAL))
	part.Reflectance = 0.08
end

local function wheel(model: Instance, name: string, cf: CFrame)
	local group = Bloc.model(model, name)
	local side = cf * CFrame.Angles(0, 0, math.rad(90))
	local hub = Bloc.ghost(Bloc.cylinder(group, 0.46, 0.5, side, C.jaune, METAL))
	hub.Name = "Moyeu"
	group.PrimaryPart = hub
	-- Pneu et jante à douze pans, ouverts : on voit les rayons
	local chord = 2 * RADIUS * math.sin(math.pi / 12) + 0.08
	for i = 0, 11 do
		local at = cf * CFrame.Angles((i + 0.5) * math.pi / 6, 0, 0) * CFrame.new(0, RADIUS * math.cos(math.pi / 12), 0)
		Bloc.ghost(Bloc.part(group, Vector3.new(0.32, 0.3, chord), at * CFrame.new(0, -0.11, 0), C.encre))
		Bloc.ghost(Bloc.part(group, Vector3.new(0.22, 0.14, chord - 0.12), at * CFrame.new(0, -0.32, 0), C.creme))
	end
	for i = 0, 3 do
		local at = cf * CFrame.Angles(i * math.pi / 4, 0, 0)
		Bloc.ghost(Bloc.part(group, Vector3.new(0.08, RADIUS * 2 - 0.5, 0.08), at, C.acier, METAL))
	end
end

-- La place du vélo : dalle de pierre, barre en bois et panneau. cf : au sol, au milieu ; le vélo s'y
-- gare le long de X, la barre et le panneau du côté de la route.
function Velo.parking(parent: Instance, cf: CFrame)
	local model = Bloc.model(parent, "PlaceVelo")
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end
	Bloc.part(model, Vector3.new(9, 0.3, 6), at(0, 0.15, 0), C.pierre, Enum.Material.Slate)
	for _, z in { -2.1, 2.1 } do
		Bloc.ghost(Bloc.part(model, Vector3.new(7.6, 0.06, 0.3), at(0, 0.31, z), C.creme))
	end
	for _, x in { -3.2, 0, 3.2 } do
		Bloc.box(model, Vector3.new(0.6, 2.2, 0.6), at(x, 1.4, -2.7), C.bois, WOOD)
	end
	Bloc.box(model, Vector3.new(7.4, 0.45, 0.45), at(0, 2.3, -2.7), C.boisClair, WOOD)
	Bloc.box(model, Vector3.new(0.6, 5, 0.6), at(-4.4, 2.5, -2.7), C.boisSombre, WOOD)
	local board = Bloc.part(model, Vector3.new(2.8, 2.2, 0.5), at(-4.4, 5.6, -2.7), Palette.clair(C.boisClair, 0.45), WOOD)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		Bloc.paint(board, "🚲", face, C.encre)
	end
end

-- Construit le vélo. Renvoie le modèle ; sa pièce principale « Selle » sert de repère.
function Velo.build(parent: Instance?, base: CFrame): Model
	local model = Bloc.model(parent, "Velo")
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local function box(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
		return Bloc.ghost(Bloc.box(model, size, cf, color, material))
	end

	wheel(model, "RoueAvant", at(0, RADIUS, WHEELS.front))
	wheel(model, "RoueArriere", at(0, RADIUS, WHEELS.back))

	-- Cadre : triangle avant, haubans et fourche
	local red = C.rouge
	local crank = Vector3.new(0, 0.95, -0.35)
	local saddle = Vector3.new(0, 1.85, 0.45)
	local head = Vector3.new(0, 2.35, -1.5)
	local backHub = Vector3.new(0, RADIUS, WHEELS.back)
	tube(model, base, crank, saddle, 0.24, red)
	tube(model, base, crank, head + Vector3.new(0, -0.4, 0), 0.24, red)
	tube(model, base, saddle + Vector3.new(0, -0.25, -0.1), head, 0.22, red)
	for _, x in { -0.27, 0.27 } do
		local side = Vector3.new(x, 0, 0)
		tube(model, base, crank + side * 0.6, backHub + side, 0.16, red)
		tube(model, base, saddle + side * 0.6 + Vector3.new(0, -0.2, 0), backHub + side, 0.16, red)
		tube(model, base, head + side + Vector3.new(0, -0.45, -0.1), Vector3.new(x, RADIUS, WHEELS.front), 0.16, red)
	end
	tube(model, base, head + Vector3.new(0, -0.5, 0.02), Vector3.new(0, 3.05, -1.35), 0.2, C.acier)
	box(Vector3.new(0.6, 0.35, 0.3), at(0, 1.9, -1.62), red)

	-- Guidon, poignées, sonnette et phare
	box(Vector3.new(2.1, 0.18, 0.18), at(0, 3.08, -1.34), C.acier, METAL)
	for _, side in { -1, 1 } do
		box(Vector3.new(0.5, 0.28, 0.28), at(side * 0.98, 3.08, -1.3), C.cuir)
	end
	box(Vector3.new(0.28, 0.2, 0.28), at(0.5, 3.24, -1.34), C.jaune, METAL)
	box(Vector3.new(0.42, 0.42, 0.34), at(0, 2.3, -1.78), C.fer, METAL)
	box(Vector3.new(0.3, 0.3, 0.1), at(0, 2.3, -1.98), C.lampe, Enum.Material.Neon)

	-- Selle en cuir sur sa tige
	tube(model, base, saddle, saddle + Vector3.new(0, 0.2, 0.03), 0.16, C.acier)
	local seat = box(Vector3.new(0.72, 0.26, 1.02), at(0, 2.12, 0.42), C.cuir)
	seat.Name = "Selle"
	model.PrimaryPart = seat

	-- Garde-boue : trois lames au-dessus de chaque roue
	for _, z in { WHEELS.front, WHEELS.back } do
		for _, angle in { -0.7, 0, 0.7 } do
			Bloc.ghost(Bloc.part(model, Vector3.new(0.46, 0.1, 0.92), at(0, RADIUS, z) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, RADIUS + 0.18, 0), red, METAL))
		end
	end
	-- Porte-caisses en lattes, sur leurs montants, et feu arrière
	for i, z in { -2.55, 2.2 } do
		for _, x in { -0.62, 0, 0.62 } do
			box(Vector3.new(0.52, 0.16, 1.9), at(x, RACK + 0.08, z), C.boisClair, WOOD)
		end
		for _, dz in { -0.8, 0.8 } do
			box(Vector3.new(1.9, 0.14, 0.16), at(0, RACK - 0.06, z + dz), C.fer, METAL)
		end
		local hubZ = if i == 1 then WHEELS.front else WHEELS.back
		for _, x in { -0.34, 0.34 } do
			tube(model, base, Vector3.new(x, RADIUS, hubZ), Vector3.new(x * 2, RACK - 0.1, z), 0.12, C.fer)
		end
	end
	box(Vector3.new(0.34, 0.24, 0.12), at(0, RACK - 0.28, 3.14), C.rouge, Enum.Material.Neon)

	-- Pédalier : plateau, manivelles et pédales
	local pedals = Bloc.model(model, "Pedalier")
	local axle = Bloc.ghost(Bloc.cylinder(pedals, 0.62, 0.3, base * CFrame.new(crank) * CFrame.Angles(0, 0, math.rad(90)), C.fer, METAL))
	axle.Name = "Moyeu"
	pedals.PrimaryPart = axle
	Bloc.ghost(Bloc.cylinder(pedals, 0.08, 0.75, base * CFrame.new(crank + Vector3.new(0.22, 0, 0)) * CFrame.Angles(0, 0, math.rad(90)), C.jaune, METAL))
	for _, side in { -1, 1 } do
		local x = side * 0.42
		Bloc.ghost(Bloc.part(pedals, Vector3.new(0.12, 0.45, 0.14), base * CFrame.new(crank + Vector3.new(x, side * 0.2, 0)), C.fer, METAL))
		Bloc.ghost(Bloc.box(pedals, Vector3.new(0.46, 0.14, 0.36), base * CFrame.new(crank + Vector3.new(side * 0.66, side * 0.4, 0)), C.encre))
	end

	return model
end

return Velo
