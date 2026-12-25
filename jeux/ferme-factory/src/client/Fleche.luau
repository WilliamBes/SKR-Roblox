-- La flèche et la traînée qui guident le joueur, façon dessin animé (voir direction-artistique.md) : une grosse
-- flèche jaune à contour sombre qui rebondit au-dessus du but, un anneau qui bat à ses pieds, et des
-- chevrons qui glissent au sol jusqu'à lui.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chemin = require(ReplicatedStorage.Shared.Chemin)
local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Fleche = {}

local C = Palette.couleurs
local YELLOW = C.jaune
local LIGHT = Palette.clair(C.jaune, 0.45)
local ORANGE = C.orange
local CREAM = C.creme
local OUTLINE = C.encre
local SEGMENTS = 18 -- de l'anneau au sol
local ON, CLOSE = 5, 8 -- studs : le joueur est sur le but, ou juste à côté et le cache à qui regarde par-dessus son épaule

-- Pièce taillée, à arête cassée et sans ombre peinte. Tailles fixes (voir Fleche.prechauffer).
-- top : largeurs du haut par rapport au bas.
local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material?, edge: number, top: { number }?): BasePart
	local piece = Formes.boite(size, { arete = edge, haut = top, uni = true })
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.CastShadow = false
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
	-- Pointe : un bloc taillé en triangle, retourné, et son reflet
	local down = CFrame.Angles(0, 0, math.pi)
	place(part(model, Vector3.new(3, 1.7, 0.9), YELLOW, nil, 0.1, { 0.06, 1 }), CFrame.new(0, 0.85, 0) * down)
	place(part(model, Vector3.new(1.2, 0.86, 0.96), LIGHT, nil, 0.06, { 0.1, 1 }), CFrame.new(0, 1.26, 0) * down)
	place(part(model, Vector3.new(1.3, 1.7, 0.9), YELLOW, nil, 0.12), CFrame.new(0, 2.55, 0))
	place(part(model, Vector3.new(0.4, 1.5, 0.96), LIGHT, nil, 0.08), CFrame.new(-0.3, 2.5, 0))
	for _, y in { 3.1, 3.4 } do
		place(part(model, Vector3.new(1.36, 0.14, 0.96), ORANGE, nil, 0.04), CFrame.new(0, y - 0.35, 0))
	end
	-- Coiffe à pans
	local cap = Formes.prisme(8)
	cap.CanCollide = false
	cap.CanQuery = false
	cap.CanTouch = false
	cap.CastShadow = false
	cap.Size = Vector3.new(0.9, 1.3, 1.3)
	cap.Color = ORANGE
	cap.Parent = model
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
		table.insert(pieces, part(parent, Vector3.new(0.56, 0.16, 1.9), YELLOW, Enum.Material.Neon, 0.04))
		table.insert(pieces, part(parent, Vector3.new(0.86, 0.1, 2.2), ORANGE, nil, 0.03))
		table.insert(pieces, part(parent, Vector3.new(0.18, 0.18, 1.3), CREAM, Enum.Material.Neon, 0.04))
	end
	return pieces
end

-- Un des traits de l'anneau posé aux pieds du but
local function ringMark(parent: Instance, color: Color3): BasePart
	return part(parent, Vector3.new(0.8, 0.14, 0.34), color, Enum.Material.Neon, 0.04)
end

-- Fabrique les formes de la flèche, de l'anneau et des chevrons : à appeler avant Formes.fermer()
function Fleche.prechauffer()
	local folder = Instance.new("Folder")
	arrow().Parent = folder
	ringMark(folder, YELLOW)
	chevron(folder)
	folder:Destroy()
end

export type Guide = {
	-- Montre target (nil : rien). La traînée part de from, dans le repère de la ferme farm ; via : elle passe d'abord par là.
	show: (target: Vector3?, from: Vector3?, farm: CFrame?, clock: number, via: Vector3?) -> (),
}

function Fleche.new(): Guide
	local folder = Instance.new("Folder")
	folder.Name = "Guide"
	local pointer = arrow()
	pointer.Parent = folder
	local ring = {}
	for i = 1, SEGMENTS do
		ring[i] = ringMark(folder, if i % 2 == 0 then YELLOW else CREAM)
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
	local function show(target: Vector3?, from: Vector3?, farm: CFrame?, clock: number, via: Vector3?)
		if not target then
			folder.Parent = nil
			return
		end
		folder.Parent = workspace
		local camera = workspace.CurrentCamera
		-- La flèche grossit de loin, pour rester visible
		local distance = (camera.CFrame.Position - target).Magnitude
		local goal, scale, hop = 2.2, math.clamp(distance / 70, 1, 2.6), 1.6
		-- Le joueur est tout près : elle monte au-dessus de sa tête, et rapetisse car proche de la caméra. Elle tient alors entre
		-- lui et la carte de l'objectif, même sur un téléphone
		local away = if from then Vector2.new(from.X - target.X, from.Z - target.Z).Magnitude else math.huge
		if away < ON then
			goal, scale, hop = 5.9, 0.5, 0.8
		elseif away < CLOSE then
			goal, scale, hop = 5.2, 0.65, 0.8
		end
		pointer:ScaleTo(scale)
		local bounce = math.abs(math.sin(clock * 3.4))
		lift += (goal - lift) * 0.2
		pointer:PivotTo(CFrame.new(target + Vector3.new(0, lift + bounce * hop * scale, 0)) * CFrame.Angles(0, clock * 1.8, 0))
		local radius = 2.4 + math.sin(clock * 6.8) * 0.3
		for i, segment in ring do
			local angle = i / SEGMENTS * math.pi * 2 + clock
			segment.CFrame = CFrame.new(target + Vector3.new(math.cos(angle) * radius, 0.2, math.sin(angle) * radius)) * CFrame.Angles(0, -angle + math.pi / 2, 0)
		end

		local points = {}
		if from and farm then
			local a, b = farm:PointToObjectSpace(from), farm:PointToObjectSpace(via or target)
			local tutorial = Config.Tutorial
			local offset = (clock * tutorial.speed) % tutorial.spacing
			local route = Chemin.route(Config, { a.X, a.Z }, { b.X, b.Z })
			if via then
				local last = farm:PointToObjectSpace(target)
				table.insert(route, { last.X, last.Z })
			end
			points = Chemin.spread(route, tutorial.spacing, 3 + offset, 3.5, tutorial.chevrons)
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
