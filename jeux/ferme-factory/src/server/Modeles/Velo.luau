-- Le vélo : cadre rouge, deux porte-caisses (devant et derrière), sonnette et phare.
-- base : au sol, au milieu du vélo, avant vers -Z. Les roues et le pédalier tournent (voir Roues).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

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

-- Construit le vélo. Sa pièce principale sert de repère.
function Velo.build(model: Model, base: CFrame)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local function box(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
		return Bloc.ghost(Bloc.box(model, size, cf, color, material))
	end

	Roues.wheel(model, "RoueAvant", at(0, RADIUS, WHEELS.front), RADIUS, 0.32)
	Roues.wheel(model, "RoueArriere", at(0, RADIUS, WHEELS.back), RADIUS, 0.32)

	-- Cadre : triangle avant, haubans et fourche
	local red = C.rouge
	local crank = Vector3.new(0, 0.95, -0.35)
	local saddle = Vector3.new(0, 1.85, 0.45)
	local head = Vector3.new(0, 2.35, -1.5)
	local backHub = Vector3.new(0, RADIUS, WHEELS.back)
	Roues.tube(model, base, crank, saddle, 0.24, red)
	Roues.tube(model, base, crank, head + Vector3.new(0, -0.4, 0), 0.24, red)
	Roues.tube(model, base, saddle + Vector3.new(0, -0.25, -0.1), head, 0.22, red)
	for _, x in { -0.27, 0.27 } do
		local side = Vector3.new(x, 0, 0)
		Roues.tube(model, base, crank + side * 0.6, backHub + side, 0.16, red)
		Roues.tube(model, base, saddle + side * 0.6 + Vector3.new(0, -0.2, 0), backHub + side, 0.16, red)
		Roues.tube(model, base, head + side + Vector3.new(0, -0.45, -0.1), Vector3.new(x, RADIUS, WHEELS.front), 0.16, red)
	end
	Roues.tube(model, base, head + Vector3.new(0, -0.5, 0.02), Vector3.new(0, 3.05, -1.35), 0.2, C.acier)
	box(Vector3.new(0.6, 0.35, 0.3), at(0, 1.9, -1.62), red)

	-- Guidon et phare
	Roues.handlebar(model, at(0, 3.08, -1.34))
	box(Vector3.new(0.42, 0.42, 0.34), at(0, 2.3, -1.78), C.fer, METAL)
	box(Vector3.new(0.3, 0.3, 0.1), at(0, 2.3, -1.98), C.lampe, Enum.Material.Neon)

	-- Selle en cuir sur sa tige
	Roues.tube(model, base, saddle, saddle + Vector3.new(0, 0.2, 0.03), 0.16, C.acier)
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
			Roues.tube(model, base, Vector3.new(x, RADIUS, hubZ), Vector3.new(x * 2, RACK - 0.1, z), 0.12, C.fer)
		end
	end
	box(Vector3.new(0.34, 0.24, 0.12), at(0, RACK - 0.28, 3.14), C.rouge, Enum.Material.Neon)

	Roues.pedals(model, base, crank)
end

return Velo
