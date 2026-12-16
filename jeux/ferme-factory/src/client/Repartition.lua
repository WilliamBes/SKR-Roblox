-- Le menu des flux, ouvert par son bouton dès le premier transporteur : un onglet par bâtiment
-- source, un schéma des flèches actives, puis une ligne par destination avec son curseur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local Repartition = {}

local WIDTH, HEIGHT = 640, 430
local ROW = 70
local CHIP = 130

type Row = {
	card: GuiObject,
	slider: any,
	percent: TextLabel,
	full: Frame,
	chip: Frame,
	chipText: TextLabel,
}

function Repartition.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.create("Flux", ctx.tr("flows_title"), WIDTH, HEIGHT, UI.Colors.orange)

	local names, pages = {}, {}
	for i, source in Config.FlowOrder do
		names[i] = ctx.tr("name_" .. source)
		pages[i] = Fenetres.page(window.face)
	end

	local rows: { [string]: { [string]: Row } } = {}
	for i, source in Config.FlowOrder do
		local page = pages[i]
		local flow = Config.Flows[source]
		rows[source] = {}

		-- Schéma : ce que le bâtiment produit, puis une flèche vers chaque destination
		local from = UI.make("Frame", {
			Position = UDim2.fromOffset(20, 0),
			Size = UDim2.fromOffset(70, 50),
			BackgroundColor3 = UI.Colors.card,
			Parent = page,
		}, { UI.corner(14), UI.stroke(UI.Colors.dark, 2) })
		UI.emoji(from, Config.Items[flow.item].icon, UDim2.fromScale(0.5, 0.5), 40)

		for _, dest in flow.to do
			local chip = UI.make("Frame", {
				Size = UDim2.fromOffset(CHIP, 50),
				BackgroundColor3 = UI.Colors.grey,
				Parent = page,
			}, { UI.corner(14), UI.stroke(UI.Colors.dark, 2) })
			UI.text({ Position = UDim2.fromOffset(4, 10), Size = UDim2.fromOffset(32, 30), Text = "▶", Parent = chip })
			UI.emoji(chip, Config.BuildingIcons[dest], UDim2.fromOffset(56, 25), 36)
			local chipText = UI.text({ Position = UDim2.fromOffset(76, 12), Size = UDim2.fromOffset(50, 26), Text = "", Parent = chip })

			local card = Fenetres.card(page, UDim2.fromOffset(20, 0), UDim2.new(1, -40, 0, ROW - 10))
			local holder = card.Parent :: GuiObject
			UI.emoji(card, Config.BuildingIcons[dest], UDim2.new(0, 34, 0.5, 0), 40)
			UI.text({ Position = UDim2.fromOffset(62, 14), Size = UDim2.fromOffset(150, 32), Text = ctx.tr("name_" .. dest), TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
			local percent = UI.text({ Position = UDim2.new(1, -170, 0, 14), Size = UDim2.fromOffset(70, 32), Text = "", Parent = card })
			local slider = UI.slider(card, UDim2.fromOffset(240, 6), UDim2.new(1, -428, 1, -12), 0, UI.Colors.green, function(value)
				percent.Text = math.floor(value * 100 + 0.5) .. "%"
			end, function(value)
				ctx.send("flow", source, dest, math.floor(value * 100 + 0.5))
			end)
			slider.frame.Name = "Curseur_" .. source .. "_" .. dest
			local full = UI.make("Frame", {
				Position = UDim2.new(1, -90, 0.5, -16),
				Size = UDim2.fromOffset(76, 32),
				BackgroundColor3 = UI.Colors.red,
				Visible = false,
				Parent = card,
			}, { UI.corner(12), UI.stroke(UI.Colors.dark, 2) })
			UI.text({ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Text = ctx.tr("flows_full"), Parent = full })

			rows[source][dest] = { card = holder, slider = slider, percent = percent, full = full, chip = chip, chipText = chipText }
		end
	end
	Fenetres.tabs(window.face, names, pages)

	local button = ctx.addButton("Flux", "🔀", "ui_flows", UI.Colors.orange, function()
		fenetres.toggle(window)
	end)
	button.Visible = false

	ctx.onState(function(state)
		button.Visible = state.owned.porter == true
		for _, source in Config.FlowOrder do
			local shares = Transport.shares(Config, state, source)
			local order = Transport.destinations(Config, state, source)
			for dest, row in rows[source] do
				local index = table.find(order, dest)
				row.card.Visible = index ~= nil
				row.chip.Visible = index ~= nil
				if not index then
					continue
				end
				local share = shares[dest]
				row.card.Position = UDim2.fromOffset(20, 62 + (index - 1) * ROW)
				row.chip.Position = UDim2.fromOffset(100 + (index - 1) * (CHIP + 10), 0)
				row.chip.BackgroundColor3 = if share > 0 then UI.Colors.green else UI.Colors.grey
				row.chipText.Text = share .. "%"
				row.percent.Text = share .. "%"
				row.slider.set(share / 100)
				-- Une seule destination : rien à régler
				row.slider.frame.Visible = #order > 1
				row.full.Visible = state.flowFull ~= nil and state.flowFull[dest] == true
			end
		end
	end)
end

return Repartition
