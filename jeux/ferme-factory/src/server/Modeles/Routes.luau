-- Routes du village : la boucle et ses virages, les rues vers la place, les entrées de ferme, avec leurs trottoirs, leurs
-- angles arrondis, leurs passages piétons et leurs lampadaires. Mesures : Config.Map ; morceaux : Voirie.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Bloc = require(script.Parent.Bloc)
local Voirie = require(script.Parent.Voirie)

local Routes = {}

local V = Vector3.new
local AXES = { V(1, 0, 0), V(0, 0, 1), V(-1, 0, 0), V(0, 0, -1) }

-- Rue ou route qui part de la place le long de axis : chaussée, trottoirs, passage piéton. from, to : distances au centre ;
-- la chaussée part un peu après les trottoirs, au bas de la pente de la place. crossing : où est le passage piéton
local SLOPE = 2.4
function Routes.rue(parent: Instance, axis: Vector3, from: number, to: number, width: number, walk: number, crossing: number?)
	local side = V(-axis.Z, 0, axis.X)
	local gutter = Voirie.CANIVEAU
	local inner = width - gutter * 2
	local start = from + SLOPE
	if crossing then
		Voirie.route(parent, axis * start, axis * (crossing - 3), inner, gutter)
		Voirie.passage(parent, axis * (crossing - 3), axis * (crossing + 3), inner, gutter)
		Voirie.route(parent, axis * (crossing + 3), axis * to, inner, gutter)
	else
		Voirie.route(parent, axis * start, axis * to, inner, gutter)
	end
	for _, s in { -1, 1 } do
		local edge = side * (s * width / 2)
		Voirie.trottoir(parent, axis * from + edge, axis * to + edge, side * s, walk, true)
	end
end

function Routes.build(parent: Instance)
	local folder = Bloc.folder(parent, "Routes")
	local map = Config.Map
	local ring, half, walk = map.ring, map.roadWidth / 2, map.sidewalk
	local gutter = Voirie.CANIVEAU
	local outer, inner = ring + half, ring - half
	local core = inner - map.corner -- où commencent les virages
	local street, lane = map.streetWidth / 2, Config.Farm.laneWidth / 2

	for i, axis in AXES do
		local side = V(-axis.Z, 0, axis.X)
		-- Un côté de la boucle, puis le virage qui le suit
		Voirie.route(folder, axis * ring - side * core, axis * ring + side * core, map.roadWidth - gutter * 2, gutter)
		Voirie.virage(folder, (axis + side) * core, axis, side, map.corner, map.corner + map.roadWidth, walk)
		for _, s in { -1, 1 } do
			local function edge(distance: number, from: number, out: Vector3)
				Voirie.trottoir(folder, axis * distance + side * (s * from), axis * distance + side * (s * core), out, walk, true)
			end
			edge(outer, lane + walk, axis)
			edge(inner, street + walk, -axis)
			-- Angles arrondis de l'entrée de ferme, puis de la rue
			Voirie.coin(folder, axis * (outer + walk) + side * (s * (lane + walk)), side * -s, -axis, walk)
			Voirie.coin(folder, axis * (inner - walk) + side * (s * (street + walk)), side * -s, axis, walk)
			-- Lampadaires : trottoir extérieur de la boucle, puis la rue
			for _, along in { 20, 58, 110 } do
				Voirie.lampadaire(folder, axis * (outer + walk - 1.3) + side * (s * along) + V(0, Config.Ground.walk, 0), -axis)
			end
			for _, distance in { 74, 112 } do
				Voirie.lampadaire(folder, axis * distance + side * (s * (street + walk - 1.3)) + V(0, Config.Ground.walk, 0), side * -s)
			end
			for _, along in { 40, 92 } do
				local frame = CFrame.fromMatrix(axis * outer + side * (s * along), axis, Vector3.yAxis)
				Voirie.grille(folder, frame)
			end
		end
		Voirie.carrefour(folder, axis * (outer - gutter), axis * (outer + walk), (lane + walk) * 2)
		Voirie.carrefour(folder, axis * (inner - walk), axis * (inner + gutter), (street + walk) * 2)
		Routes.rue(folder, axis, map.plaza / 2, inner - walk, map.streetWidth, walk, inner - walk - 7)
		Voirie.plaque(folder, axis * (ring + 4) + side * (i * 23 - 50))
	end
end

return Routes
