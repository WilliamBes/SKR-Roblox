-- Dessine une icône de Dessins avec des Frame : contour, léger relief, net à toutes les tailles,
-- à l'écran comme sur une surface du monde.
local Dessins = require(script.Parent.Dessins)

local Icone = {}

local function rgb(name: string): Color3
	local color = Dessins.colors[name]
	return Color3.fromRGB(color[1], color[2], color[3])
end

local DARK = rgb("dark")
local WHITE = Color3.new(1, 1, 1)
local LINE = 0.045 -- épaisseur du contour, en part du côté de l'icône

-- Haut et bas d'une forme une fois tournée, sur la grille
local function span(shape: { any }): (number, number)
	local angle = math.rad(shape[7] or 0)
	local half = (math.abs(math.sin(angle)) * shape[3] + math.abs(math.cos(angle)) * shape[4]) / 2
	-- Un rond ne grandit pas en tournant
	if shape[6] >= 0.5 and shape[3] == shape[4] then
		half = shape[4] / 2
	end
	return shape[2] - half, shape[2] + half
end

local function frame(parent: GuiObject, shape: { any }, z: number): Frame
	local part = Instance.new("Frame")
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.Position = UDim2.fromScale(shape[1] / 100, shape[2] / 100)
	part.Size = UDim2.fromScale(shape[3] / 100, shape[4] / 100)
	part.Rotation = shape[7] or 0
	part.BorderSizePixel = 0
	part.ZIndex = z
	if shape[6] > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(shape[6], 0)
		corner.Parent = part
	end
	part.Parent = parent
	return part
end

-- Efface puis dessine l'icône key dans holder (un carré). pixels : son côté à l'écran, pour le contour. shadow : seulement sa
-- silhouette, de cette couleur
function Icone.fill(holder: GuiObject, key: string, pixels: number, shadow: Color3?)
	for _, child in holder:GetChildren() do
		if child.Name == "Forme" then
			child:Destroy()
		end
	end
	local line = math.max(1, pixels * LINE)
	local zIndex = 0
	for _, layer in Dessins.icons[key] do
		-- Le relief suit tout le calque : clair en haut, sombre en bas, sans couture entre les formes
		local top, bottom = 100, 0
		for _, shape in layer do
			if type(shape) == "table" then
				local from, to = span(shape)
				top, bottom = math.min(top, from), math.max(bottom, to)
			end
		end
		local function shade(color: Color3, y: number): Color3
			local t = math.clamp((y - top) / math.max(1, bottom - top), 0, 1)
			return if t < 0.5 then color:Lerp(WHITE, 0.3 * (1 - 2 * t)) else color:Lerp(DARK, 0.25 * (2 * t - 1))
		end
		if layer[1] ~= "flat" then
			zIndex += 1
			for _, shape in layer do
				if type(shape) == "table" then
					local back = frame(holder, shape, zIndex)
					back.Name = "Forme"
					back.BackgroundColor3 = shadow or DARK
					local stroke = Instance.new("UIStroke")
					stroke.Color = shadow or DARK
					stroke.Thickness = line
					stroke.Parent = back
				end
			end
		end
		zIndex += 1
		for _, shape in layer do
			if type(shape) == "table" then
				local part = frame(holder, shape, zIndex)
				part.Name = "Forme"
				part.BackgroundColor3 = shadow or WHITE
				if shadow then
					continue
				end
				local color = rgb(shape[5])
				-- Le trait des polygones reste uni
				if shape[5] == "dark" then
					part.BackgroundColor3 = color
					continue
				end
				local from, to = span(shape)
				local points = { ColorSequenceKeypoint.new(0, shade(color, from)) }
				-- Le relief casse au milieu du calque : sans ce point, les formes voisines se voient
				local middle = (top + bottom) / 2
				local at = (middle - from) / math.max(0.001, to - from)
				if at > 0.001 and at < 0.999 then
					table.insert(points, ColorSequenceKeypoint.new(at, shade(color, middle)))
				end
				table.insert(points, ColorSequenceKeypoint.new(1, shade(color, to)))
				local gradient = Instance.new("UIGradient")
				gradient.Rotation = 90 - (shape[7] or 0)
				gradient.Color = ColorSequence.new(points)
				gradient.Parent = part
			end
		end
	end
end

export type Props = { position: UDim2, size: UDim2, pixels: number, zIndex: number? }

-- Pose une icône centrée sur props.position et renvoie son cadre
function Icone.draw(parent: Instance, key: string, props: Props): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Icone"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = props.position
	holder.Size = props.size
	holder.BackgroundTransparency = 1
	holder.ZIndex = props.zIndex or 3
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = holder
	Icone.fill(holder, key, props.pixels)
	holder.Parent = parent
	return holder
end

return Icone
