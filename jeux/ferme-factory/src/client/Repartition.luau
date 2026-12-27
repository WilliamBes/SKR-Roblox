-- Les livraisons, dans le menu dès le premier transporteur : une carte par bâtiment source et, sur chaque
-- ligne, une destination avec sa part. Un bouton partage tout à égalité.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local Repartition = {}

local WIDTH, HEIGHT = 700, 424
local ROW = 48
local TOP = 46 -- début de la liste des cartes, qui défile
local BOTTOM = 72 -- place du bouton, sous la liste

type Row = {
	frame: Frame,
	percent: TextLabel,
	controls: Frame,
	all: UI.Pill,
	full: UI.Pill,
	share: number,
}
type Card = { frame: Frame, head: Frame, rows: { [string]: Row } }

-- Dessine la fenêtre. Renvoie de quoi l'accorder à l'état du joueur
local function draw(window: Fenetres.Window, ctx: any): (any) -> ()
	local face = window.face
	UI.note({ Position = UDim2.fromOffset(24, 12), Size = UDim2.new(1, -48, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("flows_hint"), Parent = face })

	local function row(card: Frame, source: string, dest: string): Row
		local frame = UI.make("Frame", { Size = UDim2.new(1, -150, 0, ROW), BackgroundTransparency = 1, ZIndex = 2, Parent = card })
		UI.glyph(frame, "arrow", UDim2.new(0, 14, 0.5, 0), 22, UI.Tones.orange[2])
		UI.emoji(frame, Config.BuildingIcons[dest], UDim2.new(0, 50, 0.5, 0), 34)
		UI.text({ Position = UDim2.new(0, 74, 0.5, -13), Size = UDim2.fromOffset(186, 26), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("name_" .. dest), Parent = frame })
		local full = UI.pill({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 252, 0.5, 0), Size = UDim2.fromOffset(72, 25), Max = 14, Visible = false, Parent = frame }, ctx.tr("flows_full"), "red")
		local all = UI.pill({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(150, 28), Max = 15, Parent = frame }, ctx.tr("flows_all"), "go")
		local controls = UI.make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, -2), Size = UDim2.fromOffset(160, 36), BackgroundTransparency = 1, ZIndex = 3, Parent = frame })
		local percent = UI.text({ Position = UDim2.fromOffset(46, 5), Size = UDim2.new(1, -92, 1, -10), Max = 20, TextColor3 = UI.Colors.ink, Parent = controls })
		local result: Row = { frame = frame, percent = percent, controls = controls, all = all, full = full, share = 0 }
		for _, side in { { "Moins", "minus", UDim2.new(), -1 }, { "Plus", "plus", UDim2.new(1, -42, 0, 0), 1 } } do
			Fenetres.sign(controls, (side[1] :: string) .. "_" .. source .. "_" .. dest, side[2] :: string, side[3] :: UDim2, UDim2.fromOffset(42, 36), function()
				-- Affiché tout de suite ; le serveur confirme
				result.share = math.clamp(result.share + (side[4] :: number) * Config.FlowStep, 0, 100)
				percent.Text = result.share .. "%"
				ctx.send("flow", source, dest, result.share)
			end)
		end
		return result
	end

	local list = Fenetres.scroll(face, UDim2.fromOffset(12, TOP), UDim2.new(1, -24, 1, -TOP - BOTTOM))
	local cards: { [string]: Card } = {}
	for _, source in Config.FlowOrder do
		local frame = Fenetres.card(list, UDim2.fromOffset(10, 2), UDim2.new(1, -26, 0, 0))
		local head = UI.make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(124, 80), BackgroundTransparency = 1, ZIndex = 2, Parent = frame })
		UI.emoji(head, Config.Items[Config.Flows[source].item].icon, UDim2.new(0.5, 0, 0, 27), 48)
		UI.text({ Position = UDim2.fromOffset(0, 55), Size = UDim2.new(1, 0, 0, 23), Max = 17, TextColor3 = UI.Colors.ink, Text = ctx.tr(if Config.Flows[source].from then "item_" .. Config.Flows[source].item else "name_" .. source), Parent = head })
		local rows = {}
		for _, dest in Config.Flows[source].to do
			rows[dest] = row(frame, source, dest)
		end
		cards[source] = { frame = frame, head = head, rows = rows }
	end

	local even = Fenetres.action(face, UDim2.new(0.5, -125, 1, -62), UDim2.fromOffset(250, 44), "card", function()
		ctx.send("flowEven")
	end, 18)
	even.button.Name = "Egalite"
	even.set(ctx.tr("flows_even"), "card")

	return function(state)
		local y = 2
		for _, source in Config.FlowOrder do
			local card = cards[source]
			local shares = Transport.shares(Config, state, source)
			local order = Transport.destinations(Config, state, source)
			card.frame.Visible = Transport.active(Config, state, source) and #order > 0
			if not card.frame.Visible then
				continue
			end
			local height = math.max(96, #order * ROW + 20)
			card.frame.Position = UDim2.fromOffset(10, y)
			card.frame.Size = UDim2.new(1, -26, 0, height)
			y += height + 12
			for dest, line in card.rows do
				local index = table.find(order, dest)
				line.frame.Visible = index ~= nil
				if index then
					line.share = shares[dest]
					line.percent.Text = shares[dest] .. "%"
					line.frame.Position = UDim2.new(0, 144, 0.5, (index - 1 - #order / 2) * ROW)
					-- Une seule destination : rien à régler
					line.controls.Visible = #order > 1
					line.all.frame.Visible = #order == 1
					line.full.frame.Visible = state.flowFull ~= nil and state.flowFull[source .. "_" .. dest] == true
				end
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, y)
	end
end

function Repartition.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.lazy("Flux", "flows_title", "🔀", WIDTH, HEIGHT, "orange", draw)
	local button = ctx.addButton("Flux", "🔀", "flows_title", "orange", function()
		fenetres.toggle(window)
	end)
	button.Visible = false
	ctx.onState(function(state)
		button.Visible = state.owned.porter == true
	end)
end

return Repartition
