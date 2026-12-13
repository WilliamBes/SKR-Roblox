-- Routes goudronnées : la boucle autour du village, les rues vers la place, les entrées de ferme,
-- les trottoirs et les lampadaires.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Routes = {}

local C = Palette.couleurs
local ASPHALT = C.goudron
local YELLOW = C.jaune
local WHITE = C.creme
local SIDEWALK = C.pierre

-- Hauteur du dessus de chaque couche : les routes passent par-dessus les trottoirs
local SIDEWALK_TOP = 0.3
Routes.TOP = 0.4
local LINE_TOP = 0.43

local AXES = { Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1) }

-- Dalle à plat entre deux points ; top : hauteur de sa surface
local function strip(parent: Instance, from: Vector3, to: Vector3, width: number, top: number, color: Color3, material: Enum.Material?)
	local middle = (from + to) / 2 + Vector3.new(0, top - 0.25, 0)
	local part = Bloc.part(parent, Vector3.new(width, 0.5, (to - from).Magnitude), CFrame.lookAt(middle, middle + (to - from)), color, material)
	part.CastShadow = false
end

local function dashes(parent: Instance, from: Vector3, to: Vector3)
	local direction = (to - from).Unit
	local length = (to - from).Magnitude
	for start = 3, length - 7, 12 do
		strip(parent, from + direction * start, from + direction * (start + 6), 0.7, LINE_TOP, YELLOW)
	end
end

-- Goudron entre deux points, avec ses bandes blanches sur les bords si edges
function Routes.road(parent: Instance, from: Vector3, to: Vector3, width: number, edges: boolean?)
	strip(parent, from, to, width, Routes.TOP, ASPHALT)
	if edges then
		local direction = (to - from).Unit
		local side = Vector3.new(-direction.Z, 0, direction.X) * (width / 2 - 1)
		strip(parent, from + side, to + side, 0.4, LINE_TOP, WHITE)
		strip(parent, from - side, to - side, 0.4, LINE_TOP, WHITE)
	end
end

-- Carré de côté 2 × radius autour du village, en bandes de largeur width.
-- Deux côtés couvrent les coins, les deux autres s'arrêtent contre eux (pas de surfaces superposées).
local function square(parent: Instance, radius: number, width: number, top: number, color: Color3, material: Enum.Material?)
	local long = radius + width / 2
	local short = radius - width / 2
	for _, side in { -1, 1 } do
		strip(parent, Vector3.new(-long, 0, side * radius), Vector3.new(long, 0, side * radius), width, top, color, material)
		strip(parent, Vector3.new(side * radius, 0, -short), Vector3.new(side * radius, 0, short), width, top, color, material)
	end
end

function Routes.lamp(parent: Instance, position: Vector3)
	local metal = C.fer
	Bloc.taper(parent, 0.8, 1.5, 0.65, CFrame.new(position + Vector3.new(0, 0.4, 0)), metal, Enum.Material.Metal, 8)
	Bloc.cylinder(parent, 9, 0.45, CFrame.new(position + Vector3.new(0, 4.5, 0)), metal, Enum.Material.Metal)
	-- Lanterne à six pans, évasée vers le haut, sous un chapeau pointu
	local bulb = Bloc.taper(parent, 1.2, 1.4, 1.3, CFrame.new(position + Vector3.new(0, 9.5, 0)), C.lampe, Enum.Material.Neon, 6)
	bulb.CastShadow = false
	bulb:AddTag("Lampe")
	Bloc.taper(parent, 0.55, 2, 0.2, CFrame.new(position + Vector3.new(0, 10.35, 0)), metal, Enum.Material.Metal, 6)
end

function Routes.build(parent: Instance)
	local folder = Bloc.folder(parent, "Routes")
	local map = Config.Map
	local ring, width, walk = map.ring, map.roadWidth, map.sidewalk
	local outer = ring + width / 2
	local inner = ring - width / 2

	square(folder, ring, width, Routes.TOP, ASPHALT)
	square(folder, outer + walk / 2, walk, SIDEWALK_TOP, SIDEWALK, Enum.Material.Slate)
	square(folder, inner - walk / 2, walk, SIDEWALK_TOP, SIDEWALK, Enum.Material.Slate)
	square(folder, outer - 1, 0.4, LINE_TOP, WHITE)
	square(folder, inner + 1, 0.4, LINE_TOP, WHITE)

	for _, axis in AXES do
		local side = Vector3.new(-axis.Z, 0, axis.X)
		-- Pointillés de la boucle
		dashes(folder, axis * ring - side * ring, axis * ring + side * ring)
		-- Rue de la place à la boucle
		local from = axis * (map.plaza / 2 - 4)
		Routes.road(folder, from, axis * inner, map.streetWidth, true)
		dashes(folder, from + axis * 4, axis * inner)
		-- Entrée de la ferme
		local gate = axis * (map.farmDistance - map.farmDepth / 2)
		Routes.road(folder, axis * outer, gate, Config.Farm.laneWidth, true)
		dashes(folder, axis * outer, gate)
		-- Lampadaires : le long de la boucle et de la rue
		for _, along in { -110, -55, -18, 18, 55, 110 } do
			Routes.lamp(folder, axis * (outer + walk / 2) + side * along)
		end
		for _, distance in { 75, 112 } do
			Routes.lamp(folder, axis * distance + side * (map.streetWidth / 2 + 2))
			Routes.lamp(folder, axis * distance - side * (map.streetWidth / 2 + 2))
		end
	end
end

return Routes
