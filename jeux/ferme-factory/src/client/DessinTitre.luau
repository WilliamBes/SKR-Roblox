-- Le dessin d'un titre : son icône, son nom et les effets de son style (couleurs qui glissent, lueur, étincelles, couronne,
-- plaque). Le même au-dessus des têtes et dans la fenêtre des titres. Les styles sont dans Config.Titles.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Titres = require(ReplicatedStorage.Shared.Titres)
local UI = require(script.Parent.Composants)

local DessinTitre = {}

local WHITE = Color3.new(1, 1, 1)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local EDGE = 0.1 -- contour des lettres, en part de leur hauteur
-- La lueur : des contours de plus en plus larges et de plus en plus clairs, derrière le premier
local GLOW = { { 0.17, 0.5 }, { 0.27, 0.72 }, { 0.4, 0.86 } }
local BREATH = 2.6 -- secondes d'une respiration de la lueur
local KEYS = 10 -- couleurs calculées le long du nom
local TWINKLE = 1.7 -- secondes d'une étincelle
local PLATE = Color3.fromRGB(44, 26, 54)

export type Title = {
	frame: Frame,
	set: (string, any, string) -> (), -- nom, style, icône
	step: (number) -> (), -- à appeler souvent, avec le temps en secondes : les couleurs bougent
}

-- Largeur d'un nom, en part de sa hauteur : demandée une fois à Roblox, estimée en attendant
local widths: { [string]: number } = {}
local function measure(text: string, done: (number) -> ())
	if widths[text] then
		done(widths[text])
		return
	end
	done((utf8.len(text) or #text) * 0.48)
	task.spawn(function()
		local ok, bounds = pcall(function()
			local params = Instance.new("GetTextBoundsParams")
			params.Text, params.Font, params.Size, params.Width = text, FONT, 100, 10000
			return TextService:GetTextBoundsAsync(params)
		end)
		if ok then
			widths[text] = bounds.X / 100
			done(widths[text])
		end
	end)
end

-- La couleur d'un style au point u de son tour, de 0 à 1
local function colorAt(colors: { Color3 }, u: number): Color3
	local at = u % 1 * #colors
	local i = math.floor(at)
	return colors[i % #colors + 1]:Lerp(colors[(i + 1) % #colors + 1], at - i)
end

local function sequence(colors: { Color3 }, style: any, t: number): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	if style.loop then
		for i = 0, KEYS do
			keys[i + 1] = ColorSequenceKeypoint.new(i / KEYS, colorAt(colors, i / KEYS * style.span - t / style.loop))
		end
	else
		for i, color in colors do
			keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color)
		end
	end
	return ColorSequence.new(keys)
end

-- Nombre entre 0 et 1, toujours le même pour les mêmes entrées
local function scatter(a: number, b: number): number
	return (math.sin(a * 127.1 + b * 311.7) * 43758.5453) % 1
end

-- Étincelle : quatre rayons effilés, invisible au départ
local function sparkle(parent: GuiObject): Frame
	local holder = UI.make("Frame", { Name = "Etincelle", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(), BackgroundTransparency = 1, ZIndex = 6, Parent = parent })
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	for _, size in { UDim2.fromScale(1, 0.17), UDim2.fromScale(0.17, 1) } do
		UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size, BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = holder }, {
			UI.make("UIGradient", { Rotation = if size.X.Scale == 1 then 0 else 90, Transparency = fade }),
		})
	end
	UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3), Rotation = 45, BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = holder })
	return holder
end

-- Un titre centré sur position ; height : la hauteur de ses lettres
function DessinTitre.new(parent: GuiObject, position: UDim2, height: number, zIndex: number?): Title
	local frame = UI.make("Frame", { Name = "Titre", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(0, height), BackgroundTransparency = 1, ZIndex = zIndex or 3, Parent = parent })
	local style: any = nil
	local colors: { Color3 } = {}
	local painted: { UIGradient } = {} -- ce qui prend les couleurs du nom
	local halos: { UIStroke } = {}
	local stars: { Frame } = {}

	local function build(text: string, icon: string)
		frame:ClearAllChildren()
		table.clear(painted)
		table.clear(halos)
		table.clear(stars)
		local side = height * 1.15 -- l'icône
		local gap = height * 0.16
		local turn = if style.across or style.loop then 0 else 90
		local function paint(object: Instance)
			table.insert(painted, UI.make("UIGradient", { Rotation = turn, Parent = object }))
		end
		local label = UI.make("TextLabel", {
			Name = "Nom",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			FontFace = FONT,
			TextSize = height,
			TextColor3 = WHITE,
			Text = text,
			ZIndex = 3,
			Parent = frame,
		})
		paint(label)
		local function stroke(color: Color3, thickness: number, transparency: number, order: number): UIStroke
			return UI.make("UIStroke", { Color = color, Thickness = thickness, Transparency = transparency, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, ZIndex = order, Parent = label })
		end
		stroke(if style.edge then UI.rgb(style.edge) else UI.Colors.outline, EDGE, 0, #GLOW + 1)
		if style.glow then
			for i, halo in GLOW do
				local ring = stroke(WHITE, halo[1], halo[2], #GLOW + 1 - i)
				paint(ring)
				table.insert(halos, ring)
			end
		end
		local badge = UI.emoji(frame, icon, UDim2.new(), side, 4)
		if style.crown then
			UI.emoji(badge, "👑", UDim2.fromScale(0.5, -0.06), side * 0.62, 50).Rotation = -8
		end
		local plate: Frame?
		if style.plate then
			local border = UI.stroke(WHITE, math.max(1.5, height * 0.09))
			paint(border)
			plate = UI.make("Frame", { Name = "Plaque", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = PLATE, BackgroundTransparency = 0.12, Parent = frame }, {
				UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				border,
			})
		end
		for i = 1, style.stars or 0 do
			stars[i] = sparkle(frame)
		end
		measure(text, function(ratio)
			if label.Parent ~= frame then
				return -- un autre nom est venu entre-temps
			end
			local width = ratio * height
			local total = side + gap + width
			frame.Size = UDim2.fromOffset(total, height)
			badge.Position = UDim2.new(0, side / 2, 0.5, 0)
			label.Position = UDim2.new(0, side + gap + width / 2, 0.5, 0)
			label.Size = UDim2.fromOffset(width * 1.02 + 2, height * 1.3) -- un peu de marge : rien n'est coupé
			if plate then
				plate.Size = UDim2.fromOffset(total + height * 0.9, height * 1.5)
			end
		end)
	end

	local function step(t: number)
		if not style then
			return
		end
		local now = sequence(colors, style, t)
		for _, gradient in painted do
			gradient.Color = now
		end
		for i, ring in halos do
			local breath = 0.75 + 0.25 * math.sin(t / BREATH * 2 * math.pi)
			ring.Transparency = 1 - (1 - GLOW[i][2]) * style.glow * breath
		end
		-- Chaque étincelle naît, grandit, s'éteint, puis renaît ailleurs autour du nom
		for i, star in stars do
			local life = t / TWINKLE + i / #stars
			local born = math.floor(life)
			local size = math.sin((life - born) * math.pi) * height * (0.45 + 0.35 * scatter(i, born))
			local above = scatter(born, i * 3) > 0.5
			star.Position = UDim2.fromScale((i - 0.2 - 0.6 * scatter(born, i)) / #stars, if above then -0.12 else 1.06)
			star.Size = UDim2.fromOffset(size, size)
		end
	end

	return {
		frame = frame,
		set = function(text: string, newStyle: any, icon: string)
			style = newStyle
			colors = {}
			for i, color in style.colors do
				colors[i] = UI.rgb(color)
			end
			build(text, icon)
			step(os.clock())
		end,
		step = step,
	}
end

-- Le nom d'un titre : celui de bienfaiteur porte le nombre de boosts offerts, « Grand cœur ×7 »
function DessinTitre.text(ctx: any, title: any, given: number): string
	local text = ctx.tr("title_" .. title.key)
	return if title.key == Config.GiverTitle and given > 1 then text .. " ×" .. Format.number(given) else text
end

-- Montre le titre d'un joueur qui a offert given boosts de serveur
function DessinTitre.show(ctx: any, drawn: Title, title: any, given: number)
	drawn.set(DessinTitre.text(ctx, title, given), Titres.style(title, given), title.icon)
end

return DessinTitre
