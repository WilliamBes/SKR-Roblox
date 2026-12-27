-- Le tableau des prix du village : pour chaque produit, le prix du moment, l'écart au prix normal
-- et la courbe des dernières minutes.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local UI = require(script.Parent.Composants)

local TableauPrix = {}

local PIXELS = 40 -- pixels par stud sur l'écran du tableau
local GAP = 8
local TITLE = 48
local CHART = Vector2.new(120, 50)
local NORMAL = UI.Colors.trackEdge

type Cell = { price: UI.Pill, change: UI.Pill, chart: Frame }

local function segment(parent: Instance, from: Vector2, to: Vector2, color: Color3, thickness: number)
	local line = to - from
	UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2),
		Size = UDim2.fromOffset(line.Magnitude + thickness / 2, thickness),
		Rotation = math.deg(math.atan2(line.Y, line.X)),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = parent,
	})
end

-- Une ligne par produit : dessin, nom, courbe, prix et écart
local function build(ctx: any, screen: BasePart): { [string]: Cell }
	local back, gui = UI.screen(screen, "Prix", PIXELS, 40)
	local labels: { [string]: TextLabel } = {}
	labels.board_title = UI.text({ Position = UDim2.fromOffset(0, 7), Size = UDim2.new(1, 0, 0, 36), Max = 34, Parent = gui })
	local cells: { [string]: Cell } = {}
	local height = (screen.Size.Y * PIXELS - TITLE - GAP) / #Config.ItemOrder - GAP
	local tall = math.min(56, height - 6) -- les pastilles tiennent dans leur ligne, même avec beaucoup de produits
	for i, item in Config.ItemOrder do
		local place = { Position = UDim2.fromOffset(14, TITLE + (i - 1) * (height + GAP)), Size = UDim2.new(1, -28, 0, height) }
		UI.make("Frame", { Position = place.Position, Size = place.Size, BackgroundColor3 = UI.Colors.cream, Parent = back }, { UI.corner(16) })
		local frame = UI.make("Frame", { Position = place.Position, Size = place.Size, BackgroundTransparency = 1, Parent = gui }, { UI.corner(16), UI.stroke(UI.Colors.line, 2) })
		UI.emoji(frame, Config.Items[item].icon, UDim2.new(0, 40, 0.5, 0), math.min(60, height))
		labels["item_" .. item] = UI.text({ Position = UDim2.new(0, 76, 0.5, -16), Size = UDim2.fromOffset(110, 32), Max = 26, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
		local chart = UI.make("Frame", { Position = UDim2.new(0, 192, 0.5, -CHART.Y / 2), Size = UDim2.fromOffset(CHART.X, CHART.Y), BackgroundTransparency = 1, Parent = frame })
		-- Le prix et son écart, en grand : on les lit du milieu de la place
		local price = UI.pill({ Position = UDim2.new(0, 324, 0.5, -tall / 2), Size = UDim2.fromOffset(158, tall), Max = 40, Parent = frame }, "", "dark", UI.Colors.cash)
		local change = UI.pill({ Position = UDim2.new(0, 490, 0.5, 4 - tall / 2), Size = UDim2.fromOffset(130, tall - 8), Max = 30, Parent = frame }, "", "go")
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
	local tone = if percent >= 0 then "go" else "red"
	local color = UI.Tones[tone][2]
	-- Sous 1 $, trois décimales : un prix de quelques centimes doit se voir bouger
	local price = Marche.price(Config, market.factors, item, 1)
	cell.price.set(if price < 1 then string.format("%.3f $", price) else Marche.money(price))
	cell.change.set((if percent > 0 then "▲ +" elseif percent < 0 then "▼ " else "") .. percent .. "%", if percent == 0 then "off" else tone)
	cell.chart:ClearAllChildren()
	local bounds = Config.Market
	local function y(factor: number): number
		return CHART.Y * (1 - (factor - bounds.min) / (bounds.max - bounds.min))
	end
	-- Le prix normal, en repère
	segment(cell.chart, Vector2.new(0, y(1)), Vector2.new(CHART.X, y(1)), NORMAL, 2)
	local points = market.history[item]
	local gap = CHART.X / (bounds.history - 1)
	local start = bounds.history - #points
	for i = 2, #points do
		local from, to = Vector2.new((start + i - 2) * gap, y(points[i - 1])), Vector2.new((start + i - 1) * gap, y(points[i]))
		segment(cell.chart, from, to, color, 4)
		-- Teinte légère sous la courbe
		local top = (from.Y + to.Y) / 2
		UI.make("Frame", { Position = UDim2.fromOffset(math.floor(from.X), top), Size = UDim2.fromOffset(math.floor(to.X) - math.floor(from.X), CHART.Y - top), BackgroundColor3 = color, BackgroundTransparency = 0.86, BorderSizePixel = 0, Parent = cell.chart })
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
