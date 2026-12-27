-- Les petites portes des étagères : chaque place pas encore achetée est fermée par la sienne, avec un cadenas.
-- Améliorer l'étagère en ouvre une, qui pivote et disparaît. Dessinées ici, car chaque stand n'a pas les mêmes ouvertes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Portes = {}
Portes.__index = Portes

local WIDTH, HEIGHT = 2.9, 3.2 -- entre deux planches
local FRONT = -1.25 -- au bord de la planche, devant les jouets
local OPEN_SECONDS = 0.45
local WHITE = Color3.new(1, 1, 1)
local GOLD, STEEL = Color3.fromHex("ffd43b"), Color3.fromHex("d6dcee")

export type Door = { model: Model, parts: { { part: BasePart, offset: CFrame, size: Vector3 } } }

-- detailed : son propre stand, avec les moulures et l'anse du cadenas
local function build(slot: number, detailed: boolean): Door
	local color = UI.rgb(Config.Map.standColors[slot])
	local model = Instance.new("Model")
	model.Name = "Porte"
	local parts = {}
	local function piece(size: Vector3, offset: CFrame, tint: Color3, shape: Enum.PartType?)
		local p = Instance.new("Part")
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.Color = tint
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.CastShadow = false
		p.Parent = model
		table.insert(parts, { part = p, offset = offset, size = size })
	end
	local lay = CFrame.Angles(0, math.pi / 2, 0) -- cylindre couché face au joueur
	piece(Vector3.new(WIDTH, HEIGHT, 0.2), CFrame.new(), color:Lerp(Color3.fromHex("3a2a5c"), 0.35))
	piece(Vector3.new(0.12, 1.5, 1.5), CFrame.new(0, 0, -0.12) * lay, WHITE, Enum.PartType.Cylinder)
	piece(Vector3.new(0.85, 0.7, 0.22), CFrame.new(0, -0.15, -0.28), GOLD)
	if detailed then
		piece(Vector3.new(WIDTH - 0.5, HEIGHT - 0.5, 0.06), CFrame.new(0, 0, -0.1), color:Lerp(WHITE, 0.25))
		for _, side in { -1, 1 } do
			piece(Vector3.new(0.14, 0.45, 0.14), CFrame.new(side * 0.25, 0.35, -0.28), STEEL)
		end
		piece(Vector3.new(0.64, 0.14, 0.14), CFrame.new(0, 0.6, -0.28), STEEL)
		piece(Vector3.new(0.08, 0.24, 0.24), CFrame.new(0, -0.1, -0.4) * lay, Color3.fromHex("6b4500"), Enum.PartType.Cylinder)
	end
	return { model = model, parts = parts }
end

-- turn : de 0 (fermée) à 1 (ouverte et disparue). La porte pivote sur son bord.
local function pose(door: Door, slot: number, index: number, turn: number)
	local hinge = Carte.shelf(slot, index) * CFrame.new(-WIDTH / 2, HEIGHT / 2 + 0.06, FRONT)
	local scale = math.max(0.02, 1 - turn ^ 3)
	local center = hinge * CFrame.Angles(0, turn * math.rad(115), 0) * CFrame.new(WIDTH / 2 * scale, 0, 0)
	for _, piece in door.parts do
		piece.part.Size = piece.size * scale
		piece.part.CFrame = center * CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation
	end
end

function Portes.new(slot: number, folder: Instance, detailed: boolean)
	return setmetatable({ slot = slot, folder = folder, detailed = detailed, doors = {} :: { [number]: Door } }, Portes)
end

-- count : places ouvertes. animated : les portes qui s'ouvrent pivotent au lieu de disparaître d'un coup.
function Portes:set(count: number, animated: boolean)
	for index = 1, Config.ShelfMax do
		local door = self.doors[index]
		if index > count and not door then
			door = build(self.slot, self.detailed)
			pose(door, self.slot, index, 0)
			door.model.Parent = self.folder
			self.doors[index] = door
		elseif index <= count and door then
			self.doors[index] = nil
			if animated then
				task.spawn(function()
					local started = os.clock()
					while os.clock() - started < OPEN_SECONDS do
						pose(door, self.slot, index, (os.clock() - started) / OPEN_SECONDS)
						RunService.RenderStepped:Wait()
					end
					door.model:Destroy()
				end)
			else
				door.model:Destroy()
			end
		end
	end
end

function Portes:destroy()
	for _, door in self.doors do
		door.model:Destroy()
	end
	self.doors = {}
end

return Portes
