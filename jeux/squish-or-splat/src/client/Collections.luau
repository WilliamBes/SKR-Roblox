-- La collection : une page par famille, chaque jouet en version normale et en crêpe.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Presse = require(ReplicatedStorage.Shared.Presse)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Vitrine = require(script.Parent.Vitrine)

local Collections = {}

local WIDTH, HEIGHT = 820, 560
local CELL_W, CELL_H = 190, 178

function Collections.start(ctx: any)
	local window = ctx.fenetres.create("Collection", ctx.tr("ui_collection"), "teddy", WIDTH, HEIGHT, "info")
	local page = 1
	local built: any = nil -- clé de ce qui est affiché : on ne refait la page que si elle change
	local tabs = {}
	local dot

	local total = UI.text({ Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(WIDTH - 40, 26), Max = 22, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = window.face })
	local scroll = Fenetres.scroll(window.face, UDim2.fromOffset(14, 108), UDim2.fromOffset(WIDTH - 26, HEIGHT - 62 - 118))
	scroll.CanvasSize = UDim2.fromOffset(0, CELL_H * 2 + 10)

	local function draw()
		local state = ctx.state
		if not state or not window.frame.Visible then
			return
		end
		total.Text = ctx.tr("col_total", { Collection.count(Config, state), Collection.total(Config), math.floor(Collection.bonus(Config, state) * 100 + 0.5) })
		local key = page .. ":"
		for r = 1, #Config.Rarities do
			key ..= (if state.seen[Collection.key(page, r)] then "1" else "0") .. (if state.seen[Collection.key(page, r, true)] then "1" else "0") .. (state.pancakes[Collection.key(page, r)] or 0) .. ","
		end
		for i, tab in tabs do
			local open = i <= Presse.families(Config, state)
			local count = Collection.familyCount(Config, state, i)
			UI.setIcon(tab.icon, if open or count > 0 then Jouets.Families[i].icon else "lock")
			tab.action.set(count .. "/" .. #Config.Rarities * 2, if i == page then "sel" else "card")
		end
		if key == built then
			return
		end
		built = key
		scroll:ClearAllChildren()
		for r = 1, #Config.Rarities do
			local x, y = (r - 1) % 4 * (CELL_W + 5), (r - 1) // 4 * CELL_H
			local color = UI.rgb(Config.Rarities[r].color)
			local normal, flat = state.seen[Collection.key(page, r)], state.seen[Collection.key(page, r, true)]
			local card = Fenetres.card(scroll, UDim2.fromOffset(x + 4, y + 4), UDim2.fromOffset(CELL_W, CELL_H - 10))
			card.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.72);
			(card:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color
			Vitrine.show(card, UDim2.fromOffset(4, 6), UDim2.fromOffset(104, 104), page, r, false, not normal)
			Vitrine.show(card, UDim2.fromOffset(106, 34), UDim2.fromOffset(78, 78), page, r, true, not flat)
			local owned = state.pancakes[Collection.key(page, r)]
			if owned then
				UI.pill({ Position = UDim2.fromOffset(136, 8), Size = UDim2.fromOffset(48, 24), ZIndex = 4, Parent = card }, "x" .. owned, "orange")
			end
			UI.text({ Position = UDim2.fromOffset(6, 112), Size = UDim2.new(1, -12, 0, 26), Max = 20, TextColor3 = UI.Colors.ink, Text = if normal or flat then Jouets.name(page, r) else "???", Parent = card })
			UI.pill({ Position = UDim2.new(0.5, -62, 0, 139), Size = UDim2.fromOffset(124, 22), Parent = card }, ctx.tr("rarity_" .. Config.Rarities[r].key), "dark", color:Lerp(Color3.new(1, 1, 1), 0.45))
		end
	end

	for i in Jouets.Families do
		local tab = Fenetres.action(window.face, UDim2.fromOffset(18 + (i - 1) * 158, 46), UDim2.fromOffset(150, 48), "card", function()
			page = i
			draw()
		end, 22)
		tabs[i] = { action = tab, icon = UI.leading(tab.label, "lock", 40) }
	end

	local button = ctx.addButton("Collection", "teddy", "ui_toys", "info", function()
		dot.Visible = false
		ctx.fenetres.toggle(window)
		draw()
	end)
	dot = UI.dot(button)
	ctx.onEvent("stored", function(info)
		if info.new then
			dot.Visible = true
			page = info.toy.f
		end
	end)
	ctx.onState(draw)
end

return Collections
