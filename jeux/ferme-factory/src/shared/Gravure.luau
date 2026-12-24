-- Gravure : taille une icône de Dessins en relief, pour les enseignes, les étiquettes et les écrans du monde. Elle y coûte une
-- pièce, au lieu de cent cadres d'interface redessinés à chaque image. Même dessin qu'Icone : contour sombre, clair en haut,
-- sombre en bas. Géométrie pure, dans une couche de Moule.
local Dessins = require(script.Parent.Dessins)
local Moule = require(script.Parent.Moule)

local Gravure = {}

local LINE = 4.5 -- épaisseur du contour sur la grille des dessins, de 100 de côté
local STEP = 0.006 -- écart entre deux calques, en part du côté : assez pour qu'ils ne se mêlent pas de loin
local WHITE = Color3.new(1, 1, 1)

local function rgb(name: string): Color3
	local color = Dessins.colors[name]
	return Color3.fromRGB(color[1], color[2], color[3])
end

local DARK = rgb("dark")

type Piece = { low: Vector2, high: Vector2, level: number }

-- Pavé aux coins ronds, tourné, et agrandi de grow de chaque côté
local function rounded(shape: { any }, grow: number): { Vector2 }
	local width, height = shape[3] + 2 * grow, shape[4] + 2 * grow
	local radius = math.min(shape[6] * math.min(shape[3], shape[4]) + grow, width / 2, height / 2)
	local steps = if radius < 0.1 then 0 elseif radius < 2.5 then 1 elseif radius < 7 then 2 elseif radius < 18 then 3 else 5
	local angle = math.rad(shape[7] or 0)
	local cos, sin = math.cos(angle), math.sin(angle)
	local points: { Vector2 } = {}
	for corner = 0, 3 do
		local sx, sy = if corner == 0 or corner == 3 then 1 else -1, if corner < 2 then 1 else -1
		for i = 0, steps do
			local turn = math.rad(corner * 90 + (if steps == 0 then 45 else 90 * i / steps))
			local x = sx * (width / 2 - radius) + math.cos(turn) * radius
			local y = sy * (height / 2 - radius) + math.sin(turn) * radius
			local at = Vector2.new(shape[1] + x * cos - y * sin, shape[2] + x * sin + y * cos)
			local last = points[#points]
			if (not last or (last - at).Magnitude > 0.05) and (corner < 3 or (points[1] - at).Magnitude > 0.05) then
				table.insert(points, at)
			end
		end
	end
	return points
end

-- Les deux bords d'un trait épais, point par point
local function edges(points: { Vector2 }, width: number, closed: boolean): ({ Vector2 }, { Vector2 })
	local count = #points
	local left, right = {}, {}
	for i, at in points do
		local before = if i > 1 then points[i - 1] elseif closed then points[count] else nil
		local after = if i < count then points[i + 1] elseif closed then points[1] else nil
		local a = if before then (at - before).Unit else ((after :: Vector2) - at).Unit
		local b = if after then (after - at).Unit else a
		local na, nb = Vector2.new(-a.Y, a.X), Vector2.new(-b.Y, b.X)
		local middle = na + nb
		middle = if middle.Magnitude > 1e-3 then middle.Unit else na
		-- Un bout libre dépasse un peu, comme un bout rond
		local tip = if not before then a * (-width * 0.4) elseif not after then a * (width * 0.4) else Vector2.zero
		local out = middle * (width / 2 / math.max(middle:Dot(na), 0.55))
		left[i], right[i] = at + tip + out, at + tip - out
	end
	return left, right
end

-- Taille l'icône key dans couche. cf : son centre, face vers -Z ; size : son côté, en studs
function Gravure.icone(couche: any, key: string, cf: CFrame, size: number)
	local placed: { Piece } = {}
	-- Un cheveu devant ce qu'il couvre, et pas plus : rien ne flotte
	local function above(low: Vector2, high: Vector2, count: number): number
		local level = 0
		for i = 1, count do
			local other = placed[i]
			if low.X < other.high.X and other.low.X < high.X and low.Y < other.high.Y and other.low.Y < high.Y then
				level = math.max(level, other.level)
			end
		end
		return level + 1
	end
	for _, layer in Dessins.icons[key] do
		-- Le relief suit tout le calque : clair en haut, sombre en bas
		local top, bottom = math.huge, -math.huge
		local function measure(points: { Vector2 }, grow: number): (Vector2, Vector2)
			local low, high = points[1], points[1]
			for _, point in points do
				low, high = low:Min(point), high:Max(point)
			end
			local room = Vector2.one * grow
			return low - room, high + room
		end
		local function shade(name: string, y: number): Color3
			local color = rgb(name)
			if name == "dark" then
				return color
			end
			local t = math.clamp((y - top) / math.max(1, bottom - top), 0, 1)
			return if t < 0.5 then color:Lerp(WHITE, 0.3 * (1 - 2 * t)) else color:Lerp(DARK, 0.25 * (2 * t - 1))
		end
		local function face(points: { Vector2 }, name: string, level: number)
			local spots, colors = {}, {}
			for i, point in points do
				spots[i] = cf * Vector3.new((50 - point.X) / 100 * size, (50 - point.Y) / 100 * size, -level * STEP * size)
				colors[i] = shade(name, point.Y)
			end
			couche:face(spots, cf.LookVector, WHITE, nil, colors)
		end

		local trace = Dessins.traces[layer]
		if trace then
			local points: { Vector2 } = {}
			for i = 1, #trace.points, 2 do
				table.insert(points, Vector2.new(trace.points[i], trace.points[i + 1]))
			end
			local low, high = measure(points, trace.width / 2)
			top, bottom = low.Y, high.Y
			local level = above(low, high, #placed)
			if trace.full then
				-- Le sens de découpe : celui de Moule
				local turned = {}
				local sum = 0
				for i, a in points do
					local b = points[i % #points + 1]
					sum += a.X * b.Y - b.X * a.Y
				end
				for i = 1, #points do
					turned[i] = if sum > 0 then points[i] else points[#points + 1 - i]
				end
				for _, cut in Moule.triangles(turned) do
					face({ turned[cut[1]], turned[cut[2]], turned[cut[3]] }, trace.color, level)
				end
			end
			if trace.width > 0 then
				local left, right = edges(points, trace.width, trace.closed)
				for i = 1, if trace.closed then #points else #points - 1 do
					local j = i % #points + 1
					face({ left[i], left[j], right[j], right[i] }, trace.color, level)
				end
			end
			table.insert(placed, { low = low, high = high, level = level })
			continue
		end

		local before = #placed
		local shapes = {}
		for _, shape in layer do
			if type(shape) == "table" then
				local points = rounded(shape, 0)
				local low, high = measure(points, 0)
				top, bottom = math.min(top, low.Y), math.max(bottom, high.Y)
				table.insert(shapes, { shape = shape, points = points, low = low, high = high })
			end
		end
		-- Tous les contours d'abord : les formes d'un même calque se touchent sans trait entre elles
		if layer[1] ~= "flat" then
			for _, one in shapes do
				local points = rounded(one.shape, LINE)
				local low, high = measure(points, 0)
				local level = above(low, high, before)
				face(points, "dark", level)
				table.insert(placed, { low = low, high = high, level = level })
			end
		end
		for _, one in shapes do
			local level = above(one.low, one.high, #placed)
			face(one.points, one.shape[5], level)
			table.insert(placed, { low = one.low, high = one.high, level = level })
		end
	end
end

return Gravure
