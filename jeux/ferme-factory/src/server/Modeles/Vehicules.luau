-- Les véhicules du joueur (Config.Vehicles) : leur modèle et leurs porte-caisses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)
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
	local model = Bloc.model(nil, "Vehicule")
	model:SetAttribute("Kind", kind)
	KINDS[kind].build(model, base)
	Bloc.mobile(model)
	model.Parent = parent
	return model
end

-- A-t-il toutes ses formes ? Sinon, elles se fabriquent avant les autres (voir Formes.prete)
function Vehicules.prete(kind: string): boolean
	return Formes.prete("vehicule." .. kind, function(bin)
		Vehicules.build(kind, bin, CFrame.identity)
	end, true)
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

return Vehicules
