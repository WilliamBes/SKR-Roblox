-- Le tableau des prix du village : pour chaque produit, le prix du moment, l'écart au prix normal
-- et la courbe des dernières minutes.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local UI = require(script.Parent.Composants)

local TableauPrix = {}

local PIXELS = 40 -- pixels par stud sur l'écran du tableau
local UP = Color3.fromRGB(125, 235, 110)
local DOWN = Color3.fromRGB(255, 125, 105)
local NORMAL = Color3.fromRGB(110, 132, 112)

type Cell = { price: TextLabel, change: TextLabel, chart: Frame }

local function segment(parent: Instance, from: Vector2, to: Vector2, color: Color3, thickness: number)
	local line = to - from
	UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2),
		Size = UDim2.fromOffset(line.Magnitude + thickness / 2, thickness),
		Rotation = math.deg(math.atan2(line.Y, line.X)),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = parent,
	})
end

local function build(ctx: any, screen: BasePart): { [string]: Cell }
	local width, height = screen.Size.X * PIXELS, screen.Size.Y * PIXELS
	local gui = UI.make("SurfaceGui", {
		Name = "Prix",
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = PIXELS,
		LightInfluence = 0,
		Parent = screen,
	})
	local labels: { [string]: TextLabel } = {}
	labels.board_title = UI.text({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 42), Text = "", TextColor3 = UI.Colors.cream, Parent = gui })
	local cells: { [string]: Cell } = {}
	local cellWidth, cellHeight = (width - 30) / 2, (height - 66) / 2
	for i, item in Config.ItemOrder do
		local column, row = (i - 1) % 2, (i - 1) // 2
		local frame = UI.make("Frame", {
			Position = UDim2.fromOffset(10 + column * (cellWidth + 10), 54 + row * (cellHeight + 6)),
			Size = UDim2.fromOffset(cellWidth, cellHeight),
			BackgroundColor3 = Color3.fromRGB(96, 72, 62),
			BorderSizePixel = 0,
			Parent = gui,
		}, { UI.corner(12) })
		labels["item_" .. item] = UI.text({
			Position = UDim2.fromOffset(46, 6),
			Size = UDim2.new(0.43, -50, 0, 30),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		UI.emoji(frame, Config.Items[item].icon, UDim2.fromOffset(25, 22), 36)
		local price = UI.text({ Position = UDim2.new(0.43, 0, 0, 6), Size = UDim2.new(0.31, 0, 0, 30), Text = "", TextColor3 = UI.Colors.cash, Parent = frame })
		local change = UI.text({ Position = UDim2.new(0.75, 0, 0, 10), Size = UDim2.new(0.24, 0, 0, 22), Text = "", Parent = frame })
		local chart = UI.make("Frame", {
			Position = UDim2.fromOffset(10, 44),
			Size = UDim2.fromOffset(cellWidth - 20, cellHeight - 52),
			BackgroundTransparency = 1,
			Parent = frame,
		})
		cells[item] = { price = price, change = change, chart = chart }
	end
	local function write()
		for key, label in labels do
			label.Text = ctx.tr(key)
		end
	end
	write()
	screen.Destroying:Once(ctx.onLanguage(write))
	return cells
end

local function draw(cell: Cell, item: string, market: any)
	local percent = math.floor((market.factors[item] - 1) * 100 + 0.5)
	local color = if percent >= 0 then UP else DOWN
	-- Sous 1 $, trois décimales : un prix de quelques centimes doit se voir bouger
	local price = Marche.price(Config, market.factors, item, 1)
	cell.price.Text = if price < 1 then string.format("%.3f $", price) else Marche.money(price)
	cell.change.Text = (if percent >= 0 then "▲ +" else "▼ ") .. percent .. "%"
	cell.change.TextColor3 = color
	cell.chart:ClearAllChildren()
	local width, height = cell.chart.Size.X.Offset, cell.chart.Size.Y.Offset
	local bounds = Config.Market
	local function y(factor: number): number
		return height * (1 - (factor - bounds.min) / (bounds.max - bounds.min))
	end
	-- Le prix normal, pour juger si c'est le moment de vendre
	segment(cell.chart, Vector2.new(0, y(1)), Vector2.new(width, y(1)), NORMAL, 2)
	local points = market.history[item]
	local gap = width / (bounds.history - 1)
	local start = bounds.history - #points
	for i = 2, #points do
		segment(cell.chart, Vector2.new((start + i - 2) * gap, y(points[i - 1])), Vector2.new((start + i - 1) * gap, y(points[i])), color, 4)
	end
end

function TableauPrix.start(ctx: any)
	local boards: { [Instance]: { [string]: Cell } } = {}
	local drawn = ""
	local market = nil

	local function drawAll()
		if market then
			for _, cells in boards do
				for item, cell in cells do
					draw(cell, item, market)
				end
			end
		end
	end

	local function watch(screen: Instance)
		if screen:IsA("BasePart") and not boards[screen] then
			boards[screen] = build(ctx, screen)
			screen.Destroying:Connect(function()
				boards[screen] = nil
			end)
			drawAll()
		end
	end
	CollectionService:GetInstanceAddedSignal("TableauPrix"):Connect(watch)
	for _, screen in CollectionService:GetTagged("TableauPrix") do
		watch(screen)
	end

	ctx.onState(function(state)
		if not state.market then
			return
		end
		-- L'état arrive souvent : on ne redessine que quand les prix ont bougé
		local key = ""
		for _, item in Config.ItemOrder do
			key ..= state.market.factors[item] .. ";"
		end
		if key ~= drawn then
			drawn = key
			market = state.market
			drawAll()
		end
	end)
end

return TableauPrix
