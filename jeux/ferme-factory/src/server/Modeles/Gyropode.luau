-- Le gyropode, premier véhicule du joueur : une plateforme en lattes entre deux grosses roues, un mât et son
-- guidon. base : au sol, au milieu, avant vers -Z. Le joueur y est debout, à la hauteur Config.Vehicles.gyro.lift.
-- Pas de porte-caisses : la caisse que le joueur porte repose au-dessus du guidon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Gyropode = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local RADIUS = 1
local TRACK = 1.5 -- du milieu à chaque roue

function Gyropode.racks(_half: number): { CFrame }
	return {}
end

-- Construit le gyropode. Sa pièce principale sert de repère.
function Gyropode.build(model: Model, base: CFrame)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local function box(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
		return Bloc.ghost(Bloc.box(model, size, cf, color, material))
	end
	local lift = Config.Vehicles.gyro.lift

	-- Roues et garde-boue
	for i, side in { -1, 1 } do
		Roues.wheel(model, if i == 1 then "RoueGauche" else "RoueDroite", at(side * TRACK, RADIUS, 0), RADIUS, 0.46)
		for _, angle in { -0.95, -0.32, 0.32, 0.95 } do
			local blade = at(side * TRACK, RADIUS, 0) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, RADIUS + 0.2, 0)
			box(Vector3.new(0.66, 0.16, 0.82), blade, C.turquoise)
		end
		-- Bras qui relie l'aile au caisson
		box(Vector3.new(0.2, 0.9, 0.5), at(side * 1.14, 1.35, -0.1), C.turquoise)
	end

	-- Caisson du moteur, sous la plateforme en lattes
	local body = box(Vector3.new(2.1, 0.5, 1.5), at(0, lift - 0.38, 0), C.turquoise)
	body.Name = "Caisson"
	model.PrimaryPart = body
	box(Vector3.new(2.16, 0.14, 1.56), at(0, lift - 0.5, 0), C.fer, METAL)
	for i = -1, 1 do
		box(Vector3.new(2, 0.16, 0.48), at(0, lift - 0.08, i * 0.5), if i == 0 then C.bois else C.boisClair, WOOD)
	end
	for _, side in { -1, 1 } do
		-- Tapis sous chaque pied
		Bloc.ghost(Bloc.part(model, Vector3.new(0.62, 0.04, 1.2), at(side * 0.5, lift + 0.01, 0), C.encre))
		-- Feux arrière
		box(Vector3.new(0.34, 0.18, 0.1), at(side * 0.66, lift - 0.36, 0.78), C.rouge, Enum.Material.Neon)
	end

	-- Nez du caisson, phare et mât
	box(Vector3.new(1.1, 0.7, 0.55), at(0, lift + 0.02, -0.92), C.turquoise)
	box(Vector3.new(0.6, 0.6, 0.3), at(0, lift + 0.06, -1.2), C.fer, METAL)
	box(Vector3.new(0.42, 0.42, 0.12), at(0, lift + 0.06, -1.36), C.lampe, Enum.Material.Neon)
	local foot = Vector3.new(0, lift + 0.3, -0.95)
	local top = Vector3.new(0, lift + 2.15, -1.22)
	Roues.tube(model, base, foot, top, 0.26, C.acier)
	Roues.tube(model, base, foot, foot:Lerp(top, 0.35), 0.4, C.jaune)
	-- Écusson en bois sur le mât, avec la feuille de la ferme
	local badge = box(Vector3.new(0.8, 0.7, 0.16), base * CFrame.new(foot:Lerp(top, 0.68) + Vector3.new(0, 0, -0.2)), C.boisClair, WOOD)
	Bloc.paint(badge, "🌾", Enum.NormalId.Front, C.encre)

	-- Guidon, poignées et sonnette
	box(Vector3.new(2, 0.2, 0.2), base * CFrame.new(top), C.acier, METAL)
	for _, side in { -1, 1 } do
		box(Vector3.new(0.52, 0.3, 0.3), base * CFrame.new(top + Vector3.new(side * 0.98, 0, 0)), C.cuir)
	end
	box(Vector3.new(0.28, 0.16, 0.28), base * CFrame.new(top + Vector3.new(0.5, 0.16, 0)), C.jaune, METAL)
end

return Gyropode
