-- La flèche et la traînée du tutoriel, façon dessin animé (voir direction-artistique.md) : une grosse
-- flèche jaune à contour sombre qui rebondit au-dessus du but, un anneau qui bat à ses pieds, et des
-- chevrons qui glissent au sol jusqu'à lui.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chemin = require(ReplicatedStorage.Shared.Chemin)
local Config = require(ReplicatedStorage.Shared.Config)

local Fleche = {}

local YELLOW = Color3.fromRGB(255, 204, 40)
local LIGHT = Color3.fromRGB(255, 240, 130)
local ORANGE = Color3.fromRGB(255, 138, 30)
local CREAM = Color3.fromRGB(255, 244, 214)
local OUTLINE = Color3.fromRGB(48, 26, 52)
local SEGMENTS = 18 -- de l'anneau au sol

local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material?, wedge: boolean?): BasePart
	local piece: BasePart = if wedge then Instance.new("WedgePart") else Instance.new("Part")
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.CastShadow = false
	piece.Size = size
	piece.Color = color
	piece.Material = material or Enum.Material.SmoothPlastic
	piece.Parent = parent
	return piece
end

local function outline(model: Model)
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = OUTLINE
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
end

-- La flèche, pointe à l'origine
local function arrow(): Model
	local model = Instance.new("Model")
	model.Name = "Fleche"
	local function place(piece: BasePart, cf: CFrame)
		piece.CFrame = cf
	end
	-- Pointe : deux coins dos à dos forment le triangle
	for _, side in { -1, 1 } do
		local tip = part(model, Vector3.new(0.9, 1.7, 1.5), YELLOW, nil, true)
		place(tip, CFrame.fromMatrix(Vector3.new(side * 0.75, 0.85, 0), Vector3.new(0, 0, -side), -Vector3.yAxis))
		local shine = part(model, Vector3.new(0.96, 0.85, 0.6), LIGHT, nil, true)
		place(shine, CFrame.fromMatrix(Vector3.new(side * 0.3, 1.26, 0), Vector3.new(0, 0, -side), -Vector3.yAxis))
	end
	place(part(model, Vector3.new(1.3, 1.7, 0.9), YELLOW), CFrame.new(0, 2.55, 0))
	place(part(model, Vector3.new(0.4, 1.7, 0.96), LIGHT), CFrame.new(-0.3, 2.55, 0))
	for _, y in { 3.1, 3.4 } do
		place(part(model, Vector3.new(1.36, 0.14, 0.96), ORANGE), CFrame.new(0, y - 0.35, 0))
	end
	local cap = part(model, Vector3.new(0.9, 1.3, 1.3), ORANGE)
	;(cap :: Part).Shape = Enum.PartType.Cylinder
	place(cap, CFrame.new(0, 3.4, 0) * CFrame.Angles(0, math.rad(90), 0))
	model.WorldPivot = CFrame.identity
	outline(model)
	return model
end

-- Un chevron posé au sol, pointe vers +Z
local function chevron(parent: Instance): { BasePart }
	local pieces = {}
	-- Deux branches, chacune faite d'un trait jaune, de son liseré orange et d'un reflet
	for _ = 1, 2 do
		table.insert(pieces, part(parent, Vector3.new(0.55, 0.16, 1.9), YELLOW, Enum.Material.Neon))
		table.insert(pieces, part(parent, Vector3.new(0.85, 0.1, 2.2), ORANGE))
		table.insert(pieces, part(parent, Vector3.new(0.18, 0.18, 1.3), CREAM, Enum.Material.Neon))
	end
	return pieces
end

export type Guide = {
	-- Montre target (nil : rien). La traînée part de from, dans le repère de la ferme farm.
	show: (target: Vector3?, from: Vector3?, farm: CFrame?, clock: number) -> (),
}

function Fleche.new(): Guide
	local folder = Instance.new("Folder")
	folder.Name = "Guide"
	local pointer = arrow()
	pointer.Parent = folder
	local ring = {}
	for i = 1, SEGMENTS do
		ring[i] = part(folder, Vector3.new(0.8, 0.14, 0.34), if i % 2 == 0 then YELLOW else CREAM, Enum.Material.Neon)
	end
	local marks = Instance.new("Folder")
	marks.Name = "Trainee"
	marks.Parent = folder
	local chevrons: { { BasePart } } = {}

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	-- Hauteur du sol sous ce point, sans les personnages ni les toits
	local function ground(x: number, z: number): number
		local hit = workspace:Raycast(Vector3.new(x, 3.5, z), Vector3.new(0, -8, 0), params)
		return if hit then hit.Position.Y else 0
	end

	local lift = 2.2 -- hauteur de la pointe au-dessus du but
	local function show(target: Vector3?, from: Vector3?, farm: CFrame?, clock: number)
		if not target then
			folder.Parent = nil
			return
		end
		folder.Parent = workspace
		local camera = workspace.CurrentCamera
		-- La flèche grossit de loin, pour rester visible
		local distance = (camera.CFrame.Position - target).Magnitude
		-- Le joueur est dessus : elle monte au-dessus de sa tête, et rapetisse car proche de la caméra
		local under = from ~= nil and Vector2.new(from.X - target.X, from.Z - target.Z).Magnitude < 5
		local scale = if under then 0.65 else math.clamp(distance / 70, 1, 2.6)
		pointer:ScaleTo(scale)
		local bounce = math.abs(math.sin(clock * 3.4))
		local goal = if under then 6.5 else 2.2
		lift += (goal - lift) * 0.2
		pointer:PivotTo(CFrame.new(target + Vector3.new(0, lift + bounce * 1.6 * scale, 0)) * CFrame.Angles(0, clock * 1.8, 0))
		local radius = 2.4 + math.sin(clock * 6.8) * 0.3
		for i, segment in ring do
			local angle = i / SEGMENTS * math.pi * 2 + clock
			segment.CFrame = CFrame.new(target + Vector3.new(math.cos(angle) * radius, 0.2, math.sin(angle) * radius)) * CFrame.Angles(0, -angle + math.pi / 2, 0)
		end

		local points = {}
		if from and farm then
			local a, b = farm:PointToObjectSpace(from), farm:PointToObjectSpace(target)
			local tutorial = Config.Tutorial
			local offset = (clock * tutorial.speed) % tutorial.spacing
			points = Chemin.spread(Chemin.route(Config, { a.X, a.Z }, { b.X, b.Z }), tutorial.spacing, 3 + offset, 3.5, tutorial.chevrons)
		end
		local character = game:GetService("Players").LocalPlayer.Character
		params.FilterDescendantsInstances = { folder, character :: Instance }
		for i = 1, math.max(#points, #chevrons) do
			local point = points[i]
			local pieces = chevrons[i]
			if not pieces then
				pieces = chevron(marks)
				chevrons[i] = pieces
			end
			local base = CFrame.identity
			if point and farm then
				local world = farm:PointToWorldSpace(Vector3.new(point[1], 0, point[2]))
				local heading = farm:VectorToWorldSpace(Vector3.new(math.sin(point[3]), 0, math.cos(point[3])))
				local position = Vector3.new(world.X, ground(world.X, world.Z) + 0.12, world.Z)
				base = CFrame.lookAt(position, position - heading)
			end
			for index, piece in pieces do
				piece.Transparency = if point then 0 else 1
				if point then
					local side = if index <= 3 then -1 else 1
					local layer = (index - 1) % 3
					local y = if layer == 0 then 0.06 elseif layer == 1 then 0 else 0.1
					piece.CFrame = base * CFrame.new(side * 0.62, y, 0) * CFrame.Angles(0, -side * math.rad(48), 0)
				end
			end
		end
	end

	return { show = show }
end

return Fleche
