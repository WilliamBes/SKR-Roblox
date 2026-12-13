-- Les animaux de la ferme. cf : au sol, entre les pattes ; ils regardent vers -Z.
-- Même famille que les personnages : blocs à arête cassée, yeux noirs à deux reflets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Animaux = {}

local C = Palette.couleurs

-- Le client fait bouger les modèles marqués « Poule » d'un bloc, par leur pièce principale « Corps ».
function Animaux.poule(parent: Instance, cf: CFrame, color: Color3): Model
	local bird = Bloc.model(parent, "Poule")
	local body = Bloc.ghost(Bloc.box(bird, Vector3.new(1.1, 1, 1.4), cf * CFrame.new(0, 0.9, 0), color))
	body.Name = "Corps"
	bird.PrimaryPart = body
	Bloc.ghost(Bloc.box(bird, Vector3.new(0.7, 0.9, 0.7), cf * CFrame.new(0, 1.65, -0.5), color))
	Bloc.ghost(Bloc.box(bird, Vector3.new(0.26, 0.2, 0.32), cf * CFrame.new(0, 1.7, -0.95), C.orange))
	bird:AddTag("Poule")
	return bird
end

return Animaux
