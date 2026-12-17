-- Pièces communes aux véhicules : tubes, roues, guidon, volant, siège, planches et rangement des caisses.
-- Une roue, ou tout ce qui tourne en roulant, est un
-- sous-modèle dont la pièce principale est le moyeu ; l'attribut « Tour » dit de combien il tourne, en radians
-- par stud parcouru (voir client/Vehicule).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Roues = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

-- Pour dessiner un véhicule : la place d'un point par rapport à base, et un pavé de décor à arête cassée
function Roues.tools(model: Instance, base: CFrame): ((number, number, number) -> CFrame, (Vector3, CFrame, Color3, Enum.Material?) -> BasePart)
	return function(x: number, y: number, z: number)
		return base * CFrame.new(x, y, z)
	end, function(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		return Bloc.ghost(Bloc.box(model, size, cf, color, material))
	end
end

-- Centre des caisses rangées sur un plateau à la hauteur floor : étage par étage, d'avant en arrière.
-- half : demi-hauteur d'une caisse
function Roues.grid(floor: number, xs: { number }, zs: { number }, levels: number, half: number): { CFrame }
	local places = {}
	for level = 0, levels - 1 do
		for _, z in zs do
			for _, x in xs do
				table.insert(places, CFrame.new(x, floor + half + level * (2 * half + 0.04), z))
			end
		end
	end
	return places
end

function Roues.tube(model: Instance, base: CFrame, from: Vector3, to: Vector3, thickness: number, color: Color3)
	local a, b = base * from, base * to
	local part = Bloc.ghost(Bloc.part(model, Vector3.new(thickness, thickness, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, base.UpVector), color, METAL))
	part.Reflectance = 0.08
end

-- Déclare que ce sous-modèle tourne autour de son moyeu
function Roues.turning(group: Model, hub: BasePart, rate: number)
	hub.Name = "Moyeu"
	group.PrimaryPart = hub
	group:SetAttribute("Tour", rate)
end

-- cf : au moyeu, avant vers -Z. thickness : largeur du pneu
function Roues.wheel(model: Instance, name: string, cf: CFrame, radius: number, thickness: number)
	local group = Bloc.model(model, name)
	local side = cf * CFrame.Angles(0, 0, math.rad(90))
	Roues.turning(group, Bloc.ghost(Bloc.cylinder(group, thickness + 0.14, 0.5, side, C.jaune, METAL)), 1 / radius)
	-- Pneu et jante à douze pans, ouverts : on voit les rayons
	local chord = 2 * radius * math.sin(math.pi / 12) + 0.08
	for i = 0, 11 do
		local at = cf * CFrame.Angles((i + 0.5) * math.pi / 6, 0, 0) * CFrame.new(0, radius * math.cos(math.pi / 12), 0)
		Bloc.ghost(Bloc.part(group, Vector3.new(thickness, 0.3, chord), at * CFrame.new(0, -0.11, 0), C.encre))
		Bloc.ghost(Bloc.part(group, Vector3.new(thickness - 0.1, 0.14, chord - 0.12), at * CFrame.new(0, -0.32, 0), C.creme))
	end
	-- Peu de rayons et un réflecteur : avec des motifs serrés, une roue rapide semble arrêtée ou à l'envers
	for i = 0, 2 do
		local at = cf * CFrame.Angles(i * math.pi / 3, 0, 0)
		Bloc.ghost(Bloc.part(group, Vector3.new(0.09, radius * 2 - 0.5, 0.09), at, C.acier, METAL))
	end
	Bloc.ghost(Bloc.box(group, Vector3.new(thickness + 0.04, radius * 0.22, radius * 0.34), cf * CFrame.new(0, radius * 0.6, 0), C.orange))
end

-- Gros pneu plein, sa jante et ses boulons : pour les engins à moteur. cf : au moyeu
function Roues.tyre(model: Instance, cf: CFrame, radius: number, thickness: number)
	local group = Bloc.model(model, "Roue")
	local side = cf * CFrame.Angles(0, 0, math.rad(90))
	Roues.turning(group, Bloc.ghost(Bloc.cylinder(group, thickness + 0.24, radius * 0.45, side, C.jaune, METAL)), 1 / radius)
	Bloc.ghost(Bloc.cylinder(group, thickness, radius * 2, side, C.fer))
	Bloc.ghost(Bloc.cylinder(group, thickness + 0.1, radius * 1.2, side, C.creme))
	-- Trois grands trous et peu de crampons : avec des motifs serrés, une roue rapide semble arrêtée ou à l'envers
	for i = 0, 5 do
		local at = cf * CFrame.Angles(i * math.pi / 3, 0, 0)
		Bloc.ghost(Bloc.part(group, Vector3.new(thickness + 0.06, 0.3, 0.4), at * CFrame.new(0, radius - 0.1, 0), C.encre))
		if i % 2 == 0 then
			Bloc.ghost(Bloc.part(group, Vector3.new(thickness + 0.18, radius * 0.22, radius * 0.34), at * CFrame.new(0, radius * 0.41, 0), C.fer, METAL))
		end
	end
end

-- Garde-boue en quatre lames. cf : au moyeu
function Roues.fender(model: Instance, cf: CFrame, radius: number, width: number, color: Color3)
	for i = 0, 3 do
		local blade = cf * CFrame.Angles(math.rad(i * 33 - 49.5), 0, 0) * CFrame.new(0, radius, 0)
		Bloc.ghost(Bloc.part(model, Vector3.new(width, 0.18, radius * 0.62), blade, color))
	end
end

-- Phare tourné vers l'avant
function Roues.lamp(model: Instance, cf: CFrame, size: number)
	Bloc.ghost(Bloc.box(model, Vector3.new(size + 0.16, size + 0.16, 0.24), cf, C.fer, METAL))
	Bloc.ghost(Bloc.box(model, Vector3.new(size, size, 0.12), cf * CFrame.new(0, 0, -0.14), C.lampe, Enum.Material.Neon))
end

-- Guidon : barre, poignées en cuir et sonnette
function Roues.handlebar(model: Instance, cf: CFrame)
	Bloc.ghost(Bloc.box(model, Vector3.new(2.1, 0.18, 0.18), cf, C.acier, METAL))
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.box(model, Vector3.new(0.5, 0.28, 0.28), cf * CFrame.new(side * 0.98, 0, 0.04), C.cuir))
	end
	Bloc.ghost(Bloc.box(model, Vector3.new(0.28, 0.2, 0.28), cf * CFrame.new(0.5, 0.16, 0), C.jaune, METAL))
end

-- Volant à huit côtés, penché vers le conducteur
function Roues.steering(model: Instance, cf: CFrame)
	local face = cf * CFrame.Angles(math.rad(-35), 0, 0)
	for i = 0, 7 do
		Bloc.ghost(Bloc.part(model, Vector3.new(0.62, 0.2, 0.2), face * CFrame.Angles(0, 0, i * math.pi / 4) * CFrame.new(0, 0.7, 0), C.cuir))
	end
	for i = 0, 1 do
		Bloc.ghost(Bloc.part(model, Vector3.new(1.4, 0.14, 0.12), face * CFrame.Angles(0, 0, i * math.pi / 2), C.acier, METAL))
	end
	Bloc.ghost(Bloc.box(model, Vector3.new(0.36, 0.36, 0.2), face, C.jaune, METAL))
end

-- Siège à dossier. cf : milieu du dessus de l'assise
function Roues.seat(model: Instance, cf: CFrame)
	Bloc.ghost(Bloc.box(model, Vector3.new(1.7, 0.4, 1.5), cf * CFrame.new(0, -0.2, 0), C.cuir))
	Bloc.ghost(Bloc.box(model, Vector3.new(1.7, 1.5, 0.35), cf * CFrame.new(0, 0.65, 0.8), C.cuir))
end

-- Plateau en planches dans la longueur, sur trois teintes. cf : en son milieu
function Roues.planks(model: Instance, cf: CFrame, width: number, length: number)
	local count = math.max(3, math.floor(width / 1.1 + 0.5))
	local plank = width / count
	for i = 1, count do
		local tint = C.boisClair:Lerp(C.bois, (i * 5 % 3) / 3)
		Bloc.ghost(Bloc.part(model, Vector3.new(plank - 0.05, 0.2, length), cf * CFrame.new((i - 0.5) * plank - width / 2, 0, 0), tint, WOOD))
	end
end

-- Toit rayé. cf : en son milieu
function Roues.awning(model: Instance, cf: CFrame, width: number, length: number, color: Color3)
	for i = 0, 4 do
		local stripe = if i % 2 == 0 then color else C.creme
		Bloc.ghost(Bloc.box(model, Vector3.new(width / 5 + 0.02, 0.3, length), cf * CFrame.new((i - 2) * width / 5, 0, 0), stripe))
	end
end

-- Pédalier : plateau, manivelles et pédales
function Roues.pedals(model: Instance, base: CFrame, crank: Vector3)
	local pedals = Bloc.model(model, "Pedalier")
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local axle = Bloc.ghost(Bloc.cylinder(pedals, 0.62, 0.3, base * CFrame.new(crank) * flat, C.fer, METAL))
	Roues.turning(pedals, axle, Config.Bike.pedal * 2 * math.pi)
	Bloc.ghost(Bloc.cylinder(pedals, 0.08, 0.75, base * CFrame.new(crank + Vector3.new(0.22, 0, 0)) * flat, C.jaune, METAL))
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(pedals, Vector3.new(0.12, 0.45, 0.14), base * CFrame.new(crank + Vector3.new(side * 0.42, side * 0.2, 0)), C.fer, METAL))
		Bloc.ghost(Bloc.box(pedals, Vector3.new(0.46, 0.14, 0.36), base * CFrame.new(crank + Vector3.new(side * 0.66, side * 0.4, 0)), C.encre))
	end
end

return Roues
