-- Petit personnage en blocs (marchand, employés). Toutes ses pièces sont ancrées : on le déplace
-- d'un bloc avec PivotTo. Son pivot est au sol, il regarde vers -Z.
local Bloc = require(script.Parent.Bloc)

local Personnage = {}

local SKIN = Color3.fromRGB(240, 196, 150)
local PANTS = Color3.fromRGB(75, 90, 140)

-- hat : "straw" (paille), "cap" ou "chef"
function Personnage.build(parent: Instance, name: string, shirt: Color3, hat: string): Model
	local model = Bloc.model(nil, name)
	local root = Bloc.ghost(Bloc.part(model, Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), SKIN))
	root.Name = "Racine"
	root.Transparency = 1
	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -0.1, 0)

	local function piece(size: Vector3, at: Vector3, color: Color3, material: Enum.Material?): Part
		return Bloc.ghost(Bloc.part(model, size, CFrame.new(at), color, material))
	end
	piece(Vector3.new(0.7, 1.8, 0.7), Vector3.new(-0.45, 0.9, 0), PANTS)
	piece(Vector3.new(0.7, 1.8, 0.7), Vector3.new(0.45, 0.9, 0), PANTS)
	piece(Vector3.new(1.9, 1.9, 1.1), Vector3.new(0, 2.75, 0), shirt)
	piece(Vector3.new(0.55, 1.7, 0.55), Vector3.new(-1.25, 2.8, 0), shirt)
	piece(Vector3.new(0.55, 1.7, 0.55), Vector3.new(1.25, 2.8, 0), shirt)
	Bloc.ghost(Bloc.ball(model, 1.5, CFrame.new(0, 4.4, 0), SKIN))
	piece(Vector3.new(0.2, 0.25, 0.1), Vector3.new(-0.3, 4.5, -0.74), Color3.new(0.1, 0.1, 0.1))
	piece(Vector3.new(0.2, 0.25, 0.1), Vector3.new(0.3, 4.5, -0.74), Color3.new(0.1, 0.1, 0.1))

	if hat == "straw" then
		local straw = Color3.fromRGB(232, 200, 100)
		Bloc.ghost(Bloc.cylinder(model, 0.25, 2.8, CFrame.new(0, 5.05, 0), straw, Enum.Material.Fabric))
		Bloc.ghost(Bloc.cylinder(model, 0.7, 1.4, CFrame.new(0, 5.4, 0), straw, Enum.Material.Fabric))
	elseif hat == "chef" then
		Bloc.ghost(Bloc.cylinder(model, 1.1, 1.2, CFrame.new(0, 5.55, 0), Color3.new(1, 1, 1)))
		Bloc.ghost(Bloc.ball(model, 1.5, CFrame.new(0, 6.1, 0), Color3.new(1, 1, 1)))
	else
		Bloc.ghost(Bloc.cylinder(model, 0.5, 1.6, CFrame.new(0, 5.1, 0), shirt:Lerp(Color3.new(0, 0, 0), 0.25)))
		piece(Vector3.new(1.1, 0.2, 0.8), Vector3.new(0, 4.95, -0.9), shirt:Lerp(Color3.new(0, 0, 0), 0.25))
	end
	model.Parent = parent
	return model
end

return Personnage
