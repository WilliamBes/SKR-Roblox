-- Les véhicules du joueur (Config.Vehicles) : leur modèle, leurs porte-caisses et la place où ils attendent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Camion = require(script.Parent.Camion)
local Dirigeable = require(script.Parent.Dirigeable)
local Gyropode = require(script.Parent.Gyropode)
local Pickup = require(script.Parent.Pickup)
local Quad = require(script.Parent.Quad)
local Tracteur = require(script.Parent.Tracteur)
local Triporteur = require(script.Parent.Triporteur)
local Velo = require(script.Parent.Velo)

local Vehicules = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood

local KINDS: { [string]: { build: (Model, CFrame) -> (), racks: (number) -> { CFrame } } } = {
	gyro = Gyropode,
	bike = Velo,
	trike = Triporteur,
	quad = Quad,
	tractor = Tracteur,
	pickup = Pickup,
	truck = Camion,
	airship = Dirigeable,
}

-- Centre de chaque caisse posée sur le véhicule, depuis le sol, dans l'ordre de chargement. Vide : le joueur
-- garde sa caisse dans les bras. half : demi-hauteur d'une caisse
function Vehicules.racks(kind: string, half: number): { CFrame }
	return KINDS[kind].racks(half)
end

-- base : au sol, au milieu du véhicule, avant vers -Z
function Vehicules.build(kind: string, parent: Instance?, base: CFrame): Model
	local model = Bloc.model(parent, "Vehicule")
	model:SetAttribute("Kind", kind)
	KINDS[kind].build(model, base)
	return model
end

local function weld(main: BasePart, part: BasePart): Weld
	local joint = Instance.new("Weld")
	joint.Name = "Attache"
	joint.Part0 = main
	joint.Part1 = part
	joint.C0 = main.CFrame:ToObjectSpace(part.CFrame)
	joint.Parent = part
	return joint
end

-- Accroche à main les pièces d'un modèle. Un sous-modèle (roue, guidon, remorque) tient à sa pièce principale, qui peut
-- alors tourner ; « Repos » : la place de celle-ci quand rien ne tourne.
function Vehicules.fix(main: BasePart, model: Instance)
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= main then
			weld(main, child)
		elseif child:IsA("Model") and child.PrimaryPart then -- sans pièce pendant l'essai du démarrage
			local hub = child.PrimaryPart :: BasePart
			local joint = weld(main, hub)
			joint:SetAttribute("Repos", joint.C0)
			Vehicules.fix(hub, child)
		end
	end
end

-- La place des véhicules : dalle de pierre, barre en bois et panneau. cf : au sol, au milieu ; le véhicule s'y
-- gare le long de X, la barre et le panneau du côté de la route.
function Vehicules.parking(parent: Instance, cf: CFrame)
	local model = Bloc.model(parent, "PlaceVehicule")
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
		Bloc.paint(board, "gyropode", face, C.encre)
	end
end

return Vehicules
