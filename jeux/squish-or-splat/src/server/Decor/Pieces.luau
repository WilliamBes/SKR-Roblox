-- Trousse à outils du décor : chaque objet se dessine dans son propre repère (Y = 0 au sol, -Z vers la place).
-- Par défaut une pièce se traverse et ne porte pas d'ombre ; `solid` la rend dure, `shadow` lui donne une ombre.
local Pieces = {}
Pieces.__index = Pieces

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local SMOOTH = Enum.Material.SmoothPlastic

Pieces.WHITE = WHITE
Pieces.INK = hex("2a1a36")

function Pieces.new(parent: Instance, name: string, cframe: CFrame, scale: number?)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return setmetatable({ model = model, cf = cframe, scale = scale or 1 }, Pieces)
end

-- Même objet, repère déplacé
function Pieces:at(offset: CFrame, scale: number?)
	local moved = self.cf * (offset.Rotation + offset.Position * self.scale)
	return setmetatable({ model = self.model, cf = moved, scale = self.scale * (scale or 1) }, Pieces)
end

function Pieces:part(shape: Enum.PartType, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size * self.scale
	p.CFrame = self.cf * (offset.Rotation + offset.Position * self.scale)
	p.Color = color
	p.Material = material or SMOOTH
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = self.model
	return p
end

function Pieces.solid(p: Part): Part
	p.CanCollide = true
	p.CanQuery = true
	p.CastShadow = true
	return p
end

function Pieces.shadow(p: Part): Part
	p.CastShadow = true
	return p
end

function Pieces:box(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): Part
	return self:part(Enum.PartType.Block, size, offset, color, material)
end

function Pieces:wedge(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): Part
	return self:part(Enum.PartType.Wedge, size, offset, color, material)
end

-- Cylindre debout
function Pieces:cyl(height: number, diameter: number, offset: CFrame, color: Color3, material: Enum.Material?): Part
	return self:part(Enum.PartType.Cylinder, Vector3.new(height, diameter, diameter), offset * CFrame.Angles(0, 0, math.pi / 2), color, material)
end

-- Disque dressé, tourné vers -Z
function Pieces:disc(depth: number, diameter: number, offset: CFrame, color: Color3, material: Enum.Material?): Part
	return self:cyl(depth, diameter, offset * CFrame.Angles(math.pi / 2, 0, 0), color, material)
end

-- Boule, ou œuf si les trois tailles diffèrent
function Pieces:ball(size: number | Vector3, offset: CFrame, color: Color3, material: Enum.Material?): Part
	if type(size) == "number" then
		return self:part(Enum.PartType.Ball, Vector3.one * size, offset, color, material)
	end
	local p = self:part(Enum.PartType.Block, size :: Vector3, offset, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Barre ronde entre deux points
function Pieces:rod(from: Vector3, to: Vector3, diameter: number, color: Color3, material: Enum.Material?): Part
	local length = (to - from).Magnitude
	local at = CFrame.lookAt(from:Lerp(to, 0.5), to, if math.abs((to - from).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis)
	return self:part(Enum.PartType.Cylinder, Vector3.new(length, diameter, diameter), at * CFrame.Angles(0, math.pi / 2, 0), color, material)
end

-- Anneau à plat ; colors alterne les teintes
function Pieces:ring(radius: number, thickness: number, count: number, offset: CFrame, colors: { Color3 }, material: Enum.Material?, squash: number?)
	-- Mesurée au bord extérieur : sinon l'anneau montre des fentes
	local length = 2 * math.pi * (radius + thickness / 2) / count * 1.03
	for i = 1, count do
		local at = offset * CFrame.Angles(0, i / count * 2 * math.pi, 0) * CFrame.new(0, 0, radius)
		self:part(Enum.PartType.Cylinder, Vector3.new(length, thickness * (squash or 1), thickness), at, colors[(i - 1) % #colors + 1], material)
	end
end

-- Cône, en étages
function Pieces:cone(height: number, bottom: number, top: number, steps: number, offset: CFrame, colors: { Color3 }, material: Enum.Material?)
	for i = 0, steps - 1 do
		local d = bottom + (top - bottom) * i / math.max(1, steps - 1)
		self:cyl(height / steps * 1.02, d, offset * CFrame.new(0, height * (i + 0.5) / steps, 0), colors[i % #colors + 1], material)
	end
end

-- Deux yeux brillants et un sourire, sur une face tournée vers -Z
function Pieces:face(size: number, offset: CFrame, cheeks: Color3?)
	local ink = Pieces.INK
	for _, side in { -1, 1 } do
		self:ball(Vector3.new(0.9, 1.3, 0.4) * size, offset * CFrame.new(side * 1.3 * size, 0.5 * size, 0), ink)
		self:ball(Vector3.new(0.36, 0.42, 0.2) * size, offset * CFrame.new((side * 1.3 + 0.2) * size, 0.85 * size, -0.18 * size), WHITE)
		if cheeks then
			self:ball(Vector3.new(0.9, 0.5, 0.25) * size, offset * CFrame.new(side * 2.3 * size, -0.45 * size, 0), cheeks)
		end
	end
	-- Le sourire : quatre petites barres rondes, plus légères que des boules
	for i = -2, 1 do
		local from = Vector3.new(i * 0.36, -0.75 + i * i * 0.1, 0) * size
		local to = Vector3.new((i + 1) * 0.36, -0.75 + (i + 1) ^ 2 * 0.1, 0) * size
		self:part(Enum.PartType.Cylinder, Vector3.new((to - from).Magnitude + 0.12 * size, 0.28 * size, 0.28 * size), offset * CFrame.new((from + to) / 2) * CFrame.Angles(0, 0, math.atan2(to.Y - from.Y, to.X - from.X)), ink)
	end
end

-- Étoile à cinq branches, tournée vers -Z
function Pieces:star(size: number, offset: CFrame, color: Color3, material: Enum.Material?)
	for i = 0, 4 do
		local at = offset * CFrame.Angles(0, 0, i * 2 * math.pi / 5)
		self:box(Vector3.new(0.236, 0.164, 0.16) * size, at * CFrame.new(0, 0.081 * size, 0), color, material)
		for _, side in { -1, 1 } do
			self:wedge(Vector3.new(0.16, 0.34, 0.118) * size, at * CFrame.new(side * 0.059 * size, 0.331 * size, 0) * CFrame.Angles(0, side * -math.pi / 2, 0), color, material)
		end
	end
end

return Pieces
