-- La « pâte » des jouets : pose des formes simples, puis les écrase toutes ensemble (presse, crêpe, rebond).
-- Repère d'un jouet : posé sur y = 0, il regarde vers -Z, environ 4 studs de haut.
local Pate = {}
Pate.__index = Pate

local BLACK = Color3.fromRGB(38, 26, 48)
local WHITE = Color3.new(1, 1, 1)

export type Piece = { part: BasePart, cframe: CFrame, size: Vector3 }

local MATERIALS = { N = Enum.Material.Neon, M = Enum.Material.Metal, G = Enum.Material.Glass, F = Enum.Material.Foil }

function Pate.new(name: string, lite: boolean?, flat: boolean?)
	local model = Instance.new("Model")
	model.Name = name
	return setmetatable({ model = model, pieces = {} :: { Piece }, lite = lite, flat = flat, minor = false, size = 1, front = nil :: any, h = 4, w = 4, d = 4 }, Pate)
end

local function rgb(color: any): Color3
	return if typeof(color) == "Color3" then color else Color3.fromHex(color)
end

local function add(self, part: BasePart, size: Vector3, cframe: CFrame, color: any, look: string?)
	-- Roblox garde toujours les cylindres ronds : dans une crêpe, ceux vus de côté deviendraient des bâtons.
	-- De face, un cylindre debout est un rectangle : un pavé donne la bonne forme.
	if self.flat and part:IsA("Part") and part.Shape == Enum.PartType.Cylinder and math.abs(cframe.XVector.Z) < 0.7 then
		part.Shape = Enum.PartType.Block
	end
	part.Size = size
	part.CFrame = cframe
	part.Color = rgb(color)
	part.Material = if look then MATERIALS[look] else Enum.Material.SmoothPlastic
	if look == "G" then
		part.Transparency = 0.35
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = not self.minor and math.max(size.X, size.Y, size.Z) > 1.2
	part.Parent = self.model
	table.insert(self.pieces, { part = part, cframe = cframe, size = size })
	return part
end

local function at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local function skip(self): boolean
	return self.lite and self.minor
end

-- Boule étirée : la forme de base des jouets mous
function Pate:ball(x, y, z, sx, sy, sz, color, rx, ry, rz, look): BasePart?
	if skip(self) then
		return nil
	end
	local part = Instance.new("Part")
	-- Une sphère de maillage s'étire ; une pièce « Ball » resterait ronde et rétrécirait
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return add(self, part, Vector3.new(sx, sy, sz), at(x, y, z, rx, ry, rz), color, look)
end

function Pate:box(x, y, z, sx, sy, sz, color, rx, ry, rz, look): BasePart?
	if skip(self) then
		return nil
	end
	return add(self, Instance.new("Part"), Vector3.new(sx, sy, sz), at(x, y, z, rx, ry, rz), color, look)
end

-- Cylindre debout (axe Y avant rotation)
function Pate:cyl(x, y, z, height, diameter, color, rx, ry, rz, look): BasePart?
	if skip(self) then
		return nil
	end
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	return add(self, part, Vector3.new(height, diameter, diameter), at(x, y, z, rx, ry, rz) * CFrame.Angles(0, 0, math.pi / 2), color, look)
end

-- Pavé aux coins ronds vus de face
function Pate:rbox(x, y, z, sx, sy, sz, r, color, look)
	self:box(x, y, z, sx - 2 * r, sy, sz, color, 0, 0, 0, look)
	self:box(x, y, z, sx, sy - 2 * r, sz * 0.995, color, 0, 0, 0, look)
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			self:cyl(x + a * (sx / 2 - r), y + b * (sy / 2 - r), z, sz * 0.99, 2 * r, color, 90, 0, 0, look)
		end
	end
end

-- Pointe : cylindres de plus en plus petits. Le bas est en (x, y, z).
function Pate:cone(x, y, z, diameter, height, color, rx, ry, rz, look, steps)
	local n = if self.lite then 3 else (steps or 5)
	local base = at(x, y, z, rx, ry, rz)
	for i = 0, n - 1 do
		if skip(self) then
			return
		end
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Cylinder
		local size = diameter * (1 - i / n)
		add(self, part, Vector3.new(height / n * 1.02, size, size), base * CFrame.new(0, height * (i + 0.5) / n, 0) * CFrame.Angles(0, 0, math.pi / 2), color, look)
	end
end

-- Anneau couché autour de l'axe Y
function Pate:ring(x, y, z, radius, thickness, color, rx, ry, rz, look, segments)
	local n = if self.lite then 9 else (segments or 14)
	local base = at(x, y, z, rx, ry, rz)
	local length = 2 * radius * math.tan(math.pi / n) * 1.12
	for i = 1, n do
		if skip(self) then
			return
		end
		local part = Instance.new("Part")
		local long = length
		if thickness > radius * 0.6 then
			-- Anneau épais : des boules étirées, sinon on voit des dents sur le tour
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
			long = math.max(thickness, length * 2.4)
		else
			part.Shape = Enum.PartType.Cylinder
		end
		add(self, part, Vector3.new(long, thickness, thickness), base * CFrame.Angles(0, i / n * 2 * math.pi, 0) * CFrame.new(0, 0, radius), color, look)
	end
end

-- Étoile à cinq branches, vue de face
function Pate:star(x, y, z, size, color, look, rz)
	for i = 0, 4 do
		local angle = math.rad(i * 72 + (rz or 0))
		self:ball(x - math.sin(angle) * size * 0.24, y + math.cos(angle) * size * 0.24, z, size * 0.3, size * 0.56, size * 0.24, color, 0, 0, math.deg(angle), look)
	end
end

----------------------------------------------------------------------------------------------------
-- Corps et visage

-- Corps mou, posé au sol (lift : hauteur du dessous). Le visage se pose ensuite sur sa surface.
function Pate:blob(w, h, d, color, lift, look)
	local y = (lift or 0) + h / 2
	self:ball(0, y, 0, w, h, d, color, 0, 0, 0, look)
	self.w, self.h, self.d, self.y = w, h, d, y
	self.front = function(px: number, py: number): number
		local left = 1 - (2 * px / w) ^ 2 - (2 * (py - y) / h) ^ 2
		return -d / 2 * math.sqrt(math.max(0.02, left))
	end
end

function Pate:block(w, h, d, r, color, lift, look)
	local y = (lift or 0) + h / 2
	self:rbox(0, y, 0, w, h, d, r, color, look)
	self.w, self.h, self.d, self.y = w, h, d, y
	self.front = function()
		return -d / 2
	end
end

-- Fixe la surface du visage à la main (corps composé de plusieurs formes)
function Pate:flatFront(y: number, z: number)
	self.y = y
	self.front = function()
		return z
	end
end

local EYES = {}

function EYES.dot(self, x, y, z, s)
	self:ball(x, y, z, 0.42 * s, 0.6 * s, 0.24 * s, BLACK)
	self:ball(x - 0.07 * s, y + 0.13 * s, z - 0.1 * s, 0.17 * s, 0.2 * s, 0.1 * s, WHITE)
end

function EYES.big(self, x, y, z, s, _, color)
	self:ball(x, y, z, 0.86 * s, 0.96 * s, 0.4 * s, WHITE)
	self:ball(x * 0.95, y - 0.02 * s, z - 0.15 * s, 0.54 * s, 0.62 * s, 0.22 * s, color or "3aa0ff")
	self:ball(x * 0.95, y - 0.02 * s, z - 0.21 * s, 0.32 * s, 0.4 * s, 0.16 * s, BLACK)
	self:ball(x * 0.95 - 0.1 * s, y + 0.13 * s, z - 0.27 * s, 0.16 * s, 0.18 * s, 0.08 * s, WHITE)
end

function EYES.sleepy(self, x, y, z, s, side)
	self:ball(x, y, z, 0.6 * s, 0.14 * s, 0.18 * s, BLACK, 0, 0, side * -8)
	self:ball(x + side * 0.28 * s, y - 0.08 * s, z, 0.24 * s, 0.1 * s, 0.14 * s, BLACK, 0, 0, side * -35)
end

function EYES.angry(self, x, y, z, s, side, color)
	EYES.big(self, x, y, z, s, side, color or "ff4a3d")
	self:box(x - side * 0.02, y + 0.42 * s, z - 0.12 * s, 0.86 * s, 0.2 * s, 0.24 * s, BLACK, 0, 0, side * 22)
end

function EYES.happy(self, x, y, z, s)
	self:ball(x - 0.15 * s, y, z, 0.4 * s, 0.13 * s, 0.18 * s, BLACK, 0, 0, 40)
	self:ball(x + 0.15 * s, y, z, 0.4 * s, 0.13 * s, 0.18 * s, BLACK, 0, 0, -40)
end

function EYES.glow(self, x, y, z, s, _, color)
	self:ball(x, y, z, 0.56 * s, 0.66 * s, 0.26 * s, color or "ffe45e", 0, 0, 0, "N")
end

function EYES.shades(self, x, y, z, s)
	self:ball(x, y, z - 0.1 * s, 0.98 * s, 0.72 * s, 0.26 * s, "1d1626")
	self:ball(x - 0.18 * s, y + 0.14 * s, z - 0.2 * s, 0.34 * s, 0.12 * s, 0.1 * s, "8fd8ff", 0, 0, 25)
	self:box(x * 0.5, y + 0.12 * s, z - 0.08 * s, 0.5 * s, 0.12 * s, 0.14 * s, "1d1626")
end

-- Les yeux en croix d'un jouet aplati
function EYES.cross(self, x, y, z, s)
	self:box(x, y, z - 0.06, 0.66 * s, 0.17 * s, 0.16 * s, BLACK, 0, 0, 45)
	self:box(x, y, z - 0.06, 0.66 * s, 0.17 * s, 0.16 * s, BLACK, 0, 0, -45)
end

local MOUTHS = {}

function MOUTHS.smile(self, y, s)
	for i = -2, 2 do
		local x = i * 0.15 * s
		self:ball(x, y + i * i * 0.045 * s, self.front(x, y), 0.2 * s, 0.13 * s, 0.16 * s, BLACK, 0, 0, i * 16)
	end
end

function MOUTHS.open(self, y, s)
	local z = self.front(0, y)
	self:ball(0, y, z, 0.62 * s, 0.56 * s, 0.24 * s, "5a1230")
	self:ball(0, y - 0.13 * s, z - 0.06 * s, 0.4 * s, 0.26 * s, 0.18 * s, "ff6f91")
end

function MOUTHS.cat(self, y, s)
	local z = self.front(0, y)
	self:ball(0, y + 0.13 * s, z - 0.04, 0.24 * s, 0.16 * s, 0.16 * s, "ff7fa8")
	for _, side in { -1, 1 } do
		self:ball(side * 0.13 * s, y, z, 0.3 * s, 0.11 * s, 0.14 * s, BLACK, 0, 0, side * 28)
	end
end

function MOUTHS.fangs(self, y, s)
	MOUTHS.open(self, y, s)
	local z = self.front(0, y)
	for _, side in { -1, 1 } do
		self:ball(side * 0.17 * s, y + 0.1 * s, z - 0.12 * s, 0.13 * s, 0.32 * s, 0.1 * s, WHITE)
	end
end

function MOUTHS.grin(self, y, s)
	local z = self.front(0, y)
	self:rbox(0, y, z, 0.96 * s, 0.42 * s, 0.2 * s, 0.16 * s, BLACK)
	for i = -1, 1 do
		self:box(i * 0.24 * s, y, z - 0.06 * s, 0.21 * s, 0.26 * s, 0.14 * s, WHITE)
	end
end

function MOUTHS.grump(self, y, s)
	for i = -2, 2 do
		local x = i * 0.15 * s
		self:ball(x, y - i * i * 0.045 * s, self.front(x, y), 0.2 * s, 0.13 * s, 0.16 * s, BLACK, 0, 0, i * -16)
	end
end

-- eyes, mouth : noms ci-dessus. options : dy (décalage), gap (écart), size, cheeks (couleur), color (iris)
function Pate:face(eyes: string, mouth: string, options: any?)
	local o = options or {}
	local s = o.size or 1
	local y = self.y + (o.dy or 0.25)
	local gap = o.gap or 0.75
	if self.flat then
		eyes = "cross"
	end
	for _, side in { -1, 1 } do
		EYES[eyes](self, side * gap, y, self.front(gap, y), s, side, o.color)
	end
	MOUTHS[mouth](self, y - (o.drop or 0.72) * s, s)
	if o.cheeks ~= false then
		for _, side in { -1, 1 } do
			local x, cy = side * (gap + 0.42 * s), y - 0.5 * s
			self:ball(x, cy, self.front(x, cy) + 0.02, 0.44 * s, 0.26 * s, 0.14 * s, o.cheeks or "ff8fb0")
		end
	end
end

function Pate:feet(color, gap, size)
	local s = size or 1
	for _, side in { -1, 1 } do
		self:ball(side * (gap or 0.8), 0.28 * s, -0.3, 0.95 * s, 0.6 * s, 1.25 * s, color)
	end
end

function Pate:arms(color, x, y, size, lift)
	local s = size or 1
	for _, side in { -1, 1 } do
		self:ball(side * x, y, -0.2, 0.55 * s, 1.15 * s, 0.6 * s, color, 0, 0, side * (lift or 35))
	end
end

-- Deux pièces en miroir
function Pate:pair(fn: (number) -> ())
	fn(-1)
	fn(1)
end

-- Couronne posée en y
function Pate:crown(y, radius, color, gem)
	self:ring(0, y, 0, radius, 0.36, color, 0, 0, 0, "F", 12)
	for i = 0, 5 do
		local angle = i / 6 * 2 * math.pi
		local x, z = math.sin(angle) * radius, -math.cos(angle) * radius
		self:cone(x, y + 0.1, z, 0.42, 0.75, color, 0, 0, 0, "F", 3)
		self:ball(x, y + 0.9, z, 0.24, 0.24, 0.24, gem, 0, 0, 0, "N")
	end
end

----------------------------------------------------------------------------------------------------
-- Écrasement

-- Transforme une pièce par l'étirement (sx, sy, sz) sans la déformer : ses axes sont redressés, son volume suit.
function Pate.squash(piece: Piece, sx: number, sy: number, sz: number): (CFrame, Vector3)
	local cf, size = piece.cframe, piece.size
	local p = cf.Position
	local function stretch(v: Vector3): Vector3
		return Vector3.new(v.X * sx, v.Y * sy, v.Z * sz)
	end
	local axes = { stretch(cf.XVector) * size.X, stretch(cf.YVector) * size.Y, stretch(cf.ZVector) * size.Z }
	local order = { 1, 2, 3 }
	table.sort(order, function(a, b)
		return axes[a].Magnitude > axes[b].Magnitude
	end)
	local units, lengths = {}, {}
	local first = axes[order[1]]
	units[order[1]], lengths[order[1]] = first.Unit, first.Magnitude
	local second = axes[order[2]]
	second -= first.Unit * second:Dot(first.Unit)
	units[order[2]], lengths[order[2]] = second.Unit, second.Magnitude
	local third = first.Unit:Cross(second.Unit)
	if third:Dot(axes[order[3]]) < 0 then
		third = -third
	end
	units[order[3]] = third
	lengths[order[3]] = size.X * size.Y * size.Z * sx * sy * sz / math.max(1e-4, lengths[order[1]] * lengths[order[2]])
	-- Repère direct exigé par CFrame : l'axe le plus court peut changer de sens sans effet visible
	if units[1]:Cross(units[2]):Dot(units[3]) < 0 then
		units[order[3]] = -units[order[3]]
	end
	return CFrame.fromMatrix(stretch(p), units[1], units[2], units[3]), Vector3.new(lengths[1], lengths[2], lengths[3])
end

-- Pose le jouet à cframe, à l'échelle donnée, étiré en largeur, hauteur et profondeur
function Pate:pose(cframe: CFrame, scale: number, sx: number, sy: number, sz: number)
	scale *= self.size -- un jouet énorme reste énorme partout
	for _, piece in self.pieces do
		local cf, size
		if sx == 1 and sy == 1 and sz == 1 then
			cf, size = piece.cframe, piece.size
		else
			cf, size = Pate.squash(piece, sx, sy, sz)
		end
		piece.part.Size = size * scale
		piece.part.CFrame = cframe * (cf.Rotation + cf.Position * scale)
	end
end

function Pate:destroy()
	self.model:Destroy()
end

return Pate
