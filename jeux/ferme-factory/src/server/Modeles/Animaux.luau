-- Les animaux de la ferme. cf : au sol, entre les pattes ; ils regardent vers -Z.
-- Même famille que les personnages : blocs à arête cassée, yeux noirs à deux reflets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Bloc = require(script.Parent.Bloc)

local Animaux = {}

local C = Palette.couleurs
local DOUCE = { arete = 0.14 } -- arête un peu plus large pour le plumage

-- Le client fait bouger les modèles marqués « Poule » d'un bloc, par leur pièce principale « Corps ».
function Animaux.poule(parent: Instance, cf: CFrame, color: Color3): Model
	local bird = Bloc.model(parent, "Poule")
	local wing = Palette.sombre(color, 0.14)

	local function piece(size: Vector3, at: CFrame, tint: Color3, options: any?): BasePart
		return Bloc.ghost(Bloc.box(bird, size, cf * at, tint, nil, options))
	end
	local function poser(part: BasePart)
		part.Parent = bird
	end

	local body = piece(Vector3.new(1.1, 0.9, 1.36), CFrame.new(0, 0.9, 0.06), color, DOUCE)
	body.Name = "Corps"
	bird.PrimaryPart = body
	piece(Vector3.new(0.74, 0.98, 0.72), CFrame.new(0, 1.58, -0.42), color, DOUCE)

	-- Bec, barbillon et crête à deux pointes
	piece(Vector3.new(0.28, 0.2, 0.32), CFrame.new(0, 1.65, -0.92), C.orange)
	piece(Vector3.new(0.16, 0.26, 0.12), CFrame.new(0, 1.42, -0.83), C.rouge)
	piece(Vector3.new(0.16, 0.34, 0.22), CFrame.new(0, 2.18, -0.52), C.rouge)
	piece(Vector3.new(0.16, 0.24, 0.22), CFrame.new(0, 2.13, -0.3), C.rouge)

	-- Queue dressée
	piece(Vector3.new(0.7, 0.66, 0.32), CFrame.new(0, 1.42, 0.72) * CFrame.Angles(0.5, 0, 0), wing)

	for _, side in { -1, 1 } do
		piece(Vector3.new(0.14, 0.52, 0.84), CFrame.new(side * 0.6, 0.95, 0.12), wing)
		piece(Vector3.new(0.1, 0.45, 0.1), CFrame.new(side * 0.27, 0.28, 0), C.orange)
		piece(Vector3.new(0.3, 0.1, 0.42), CFrame.new(side * 0.27, 0.05, -0.1), C.orange)
		-- Les yeux, sur les côtés de la tête
		Visage.oeil(poser, cf * CFrame.new(side * 0.38, 1.74, -0.48) * CFrame.Angles(0, -side * math.pi / 2, 0), 0.65)
	end

	bird:AddTag("Poule")
	return bird
end

return Animaux
