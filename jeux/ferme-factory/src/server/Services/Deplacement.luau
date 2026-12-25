-- Met un employé en route. Le serveur ne déplace aucun personnage : il écrit sur son repère le trajet daté (voir
-- shared/Trajets) et le but, et chaque appareil dessine l'employé qui le suit (voir client/Fermiers).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Trajets = require(ReplicatedStorage.Shared.Trajets)
local PlotService = require(script.Parent.PlotService)

local Deplacement = {}

-- Un lieu de la ferme, à la hauteur du sol
function Deplacement.sol(farm: PlotService.Farm, spot: { number }, paved: boolean): Vector3
	return PlotService.at(farm, spot, Plan.hauteur(Config, spot[1], spot[2], paved)).Position
end

-- Repère au sol en spot, tourné vers face
function Deplacement.but(farm: PlotService.Farm, spot: { number }, face: { number }, paved: boolean): CFrame
	local ground = Deplacement.sol(farm, spot, paved)
	local look = PlotService.at(farm, face, 0).Position
	look = Vector3.new(look.X, ground.Y, look.Z)
	return if (look - ground).Magnitude > 0.1 then CFrame.lookAt(ground, look) else CFrame.new(ground) * farm.cf.Rotation
end

-- Suit points (repère de la ferme) en seconds. ease : temps d'élan. goal : où il se tient une fois arrivé ; sinon, dans le
-- sens où il roulait
function Deplacement.suivre(farm: PlotService.Farm, anchor: Part, points: { Trajets.Point }, seconds: number, ease: number, goal: CFrame?)
	local world = {}
	for i, point in points do
		local at = farm.cf * Vector3.new(point[1], point[2], point[3])
		world[i] = { at.X, at.Y, at.Z, point[4] } :: { any }
	end
	anchor:SetAttribute("Trajet", if #world > 1 then Trajets.ecrire(workspace:GetServerTimeNow(), seconds, ease, world) else "")
	local finish = goal
	if not finish then
		local a, b = world[math.max(#world - 1, 1)], world[#world]
		local from, to = Vector3.new(a[1], b[2], a[3]), Vector3.new(b[1], b[2], b[3])
		local ahead = if b[4] == "r" then from - to else to - from
		finish = if ahead.Magnitude > 1e-3 then CFrame.lookAt(to, to + ahead) else CFrame.new(to) * farm.cf.Rotation
	end
	anchor:SetAttribute("Goal", finish)
end

-- Va à pied d'un lieu de la ferme à un autre, à l'allure speed, puis se tourne vers face. Renvoie la durée du trajet.
function Deplacement.marcher(farm: PlotService.Farm, anchor: Part, paved: boolean, from: { number }, to: { number }, speed: number, face: { number }): number
	local points = Trajets.marche(Config, paved, from, to)
	local seconds = Trajets.longueur(Config, points) / speed
	Deplacement.suivre(farm, anchor, points, seconds, Config.Paths.ease.walk, Deplacement.but(farm, to, face, paved))
	return seconds
end

return Deplacement
