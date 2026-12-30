-- Échange de crêpes : liste des joueurs, demande reçue, puis les deux offres côte à côte.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Vitrine = require(script.Parent.Vitrine)

local Echanges = {}

local CELL = 84

function Echanges.start(ctx: any)
	------------------------------------------------------------------------------------------------
	-- À qui proposer
	local list = ctx.fenetres.create("Echanges", ctx.tr("trade_title"), "trade", 520, 470, "purple")
	UI.note({ Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(480, 44), Max = 17, TextWrapped = true, TextColor3 = UI.Colors.ink, Text = ctx.tr("trade_note"), Parent = list.face })
	local scroll = Fenetres.scroll(list.face, UDim2.fromOffset(18, 60), UDim2.fromOffset(488, 330))
	local function drawList()
		scroll:ClearAllChildren()
		local n = 0
		for _, other in Players:GetPlayers() do
			if other ~= ctx.player then
				local row = Fenetres.card(scroll, UDim2.fromOffset(4, 4 + n * 66), UDim2.fromOffset(468, 58))
				UI.text({ Position = UDim2.fromOffset(16, 13), Size = UDim2.fromOffset(270, 32), Max = 24, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = other.DisplayName, Parent = row })
				Fenetres.action(row, UDim2.fromOffset(306, 7), UDim2.fromOffset(150, 42), "go", function()
					ctx.send("tradeAsk", other.UserId)
				end, 22).set(ctx.tr("trade_ask"), "go")
				n += 1
			end
		end
		if n == 0 then
			UI.text({ Position = UDim2.fromOffset(20, 90), Size = UDim2.fromOffset(440, 60), Max = 24, TextColor3 = UI.Colors.soft, TextWrapped = true, Text = ctx.tr("trade_nobody"), Parent = scroll })
		end
		scroll.CanvasSize = UDim2.fromOffset(0, n * 66 + 8)
	end
	local button = ctx.addButton("Echange", "trade", "ui_trade", "purple", function()
		ctx.fenetres.toggle(list)
		drawList()
	end)
	ctx.onState(function(state)
		-- Roblox interdit l'échange d'objets payants à certains joueurs : ils ne voient pas le bouton
		button.Visible = state.trading == true
	end)
	for _, signal in { Players.PlayerAdded, Players.PlayerRemoving } do
		signal:Connect(function()
			task.wait()
			if list.frame.Visible then
				drawList()
			end
		end)
	end

	------------------------------------------------------------------------------------------------
	-- Demande reçue : une carte qui n'interrompt pas le jeu
	local ask = UI.make("Frame", { Name = "Demande", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(400, 112), BackgroundTransparency = 1, Visible = false, ZIndex = 35, Parent = ctx.gui })
	ctx.phone.top(ask)
	local askFace = UI.surface(ask, "purple", 20)
	local askText = UI.text({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 38), Max = 24, Parent = askFace })
	local asker: number? = nil
	local yes = Fenetres.action(askFace, UDim2.fromOffset(14, 54), UDim2.fromOffset(180, 46), "go", function()
		ctx.send("tradeAnswer", asker, true)
		ask.Visible = false
	end, 26)
	local no = Fenetres.action(askFace, UDim2.fromOffset(206, 54), UDim2.fromOffset(180, 46), "red", function()
		ctx.send("tradeAnswer", asker, false)
		ask.Visible = false
	end, 26)
	ctx.onEvent("tradeAsk", function(id: number, name: string)
		asker = id
		askText.Text = ctx.tr("trade_asked", { name })
		yes.set(ctx.tr("ui_yes"), "go")
		no.set(ctx.tr("ui_no"), "red")
		ask.Visible = true
		ctx.sound("good")
		task.delay(Config.Trade.askTimeout, function()
			if asker == id then
				ask.Visible = false
			end
		end)
	end)

	------------------------------------------------------------------------------------------------
	-- L'échange
	local deal: any = nil
	local window = ctx.fenetres.create("Echange", ctx.tr("trade_title"), "trade", 860, 570, "purple")
	window.onClose = function()
		if deal then
			deal = nil
			ctx.send("tradeCancel")
		end
	end
	local function column(x: number, tone: string)
		local card = Fenetres.card(window.face, UDim2.fromOffset(x, 10), UDim2.fromOffset(404, 216))
		card.BackgroundColor3 = UI.Tones[tone][1]:Lerp(Color3.new(1, 1, 1), 0.68)
		local title = UI.text({ Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(280, 26), Max = 21, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local mark = UI.pill({ Position = UDim2.fromOffset(298, 7), Size = UDim2.fromOffset(98, 26), Parent = card }, "", "off")
		local grid = UI.make("Frame", { Position = UDim2.fromOffset(8, 40), Size = UDim2.fromOffset(388, 172), BackgroundTransparency = 1, ZIndex = 3, Parent = card })
		return { title = title, mark = mark, grid = grid }
	end
	local mine, theirs = column(16, "info"), column(438, "orange")
	local bagTitle = UI.text({ Position = UDim2.fromOffset(20, 232), Size = UDim2.fromOffset(600, 26), Max = 20, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = window.face })
	local bag = Fenetres.scroll(window.face, UDim2.fromOffset(16, 262), UDim2.fromOffset(600, 232))
	local ready = Fenetres.action(window.face, UDim2.fromOffset(632, 282), UDim2.fromOffset(210, 84), "go", function()
		ctx.send("tradeReady")
	end, 28)
	local cancel = Fenetres.action(window.face, UDim2.fromOffset(632, 386), UDim2.fromOffset(210, 56), "red", function()
		ctx.fenetres.close()
	end, 24)

	-- Une crêpe avec son nombre. size : côté de la case
	local function cell(parent: GuiObject, x: number, y: number, key: string, count: number, onClick: (() -> ())?)
		local family, rarity = Collection.parse(Config, key)
		if not family or not rarity then
			return
		end
		local color = UI.rgb(Config.Rarities[rarity].color)
		local box = UI.make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CELL - 6, CELL - 4), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.6), Text = "", AutoButtonColor = onClick ~= nil, ZIndex = 3, Parent = parent }, { UI.corner(12), UI.stroke(color, 2) })
		Vitrine.show(box, UDim2.fromOffset(6, 1), UDim2.fromOffset(64, 60), family, rarity, true)
		UI.text({ Position = UDim2.fromOffset(3, 60), Size = UDim2.new(1, -6, 0, 17), Max = 13, TextColor3 = UI.Colors.ink, Text = Jouets.name(family, rarity), ZIndex = 5, Parent = box })
		UI.pill({ Position = UDim2.fromOffset(44, 2), Size = UDim2.fromOffset(32, 20), ZIndex = 6, Parent = box }, "x" .. count, "dark")
		if onClick then
			box.Activated:Connect(onClick)
		end
	end

	local function sorted(map: { [string]: number }): { string }
		local keys = {}
		for key in map do
			table.insert(keys, key)
		end
		table.sort(keys, function(a, b)
			local ra, rb = string.sub(a, 4, 4), string.sub(b, 4, 4)
			return if ra == rb then a < b else ra > rb
		end)
		return keys
	end

	local bagKey = ""
	local function drawBag()
		local state = ctx.state
		if not deal or not state then
			return
		end
		local left = {}
		local signature = ""
		for key, count in state.pancakes do
			local rest = count - (deal.mine.offer[key] or 0)
			if rest > 0 then
				left[key] = rest
			end
		end
		local keys = sorted(left)
		for _, key in keys do
			signature ..= key .. left[key]
		end
		if signature == bagKey then
			return
		end
		bagKey = signature
		bag:ClearAllChildren()
		for i, key in keys do
			cell(bag, (i - 1) % 7 * CELL + 2, (i - 1) // 7 * CELL + 2, key, left[key], function()
				if deal then
					ctx.send("tradeSet", key, (deal.mine.offer[key] or 0) + 1)
				end
			end)
		end
		if #keys == 0 then
			UI.text({ Position = UDim2.fromOffset(40, 60), Size = UDim2.fromOffset(520, 60), Max = 24, TextWrapped = true, TextColor3 = UI.Colors.soft, Text = ctx.tr("trade_empty"), Parent = bag })
		end
		bag.CanvasSize = UDim2.fromOffset(0, math.ceil(#keys / 7) * CELL + 6)
	end

	local function draw()
		mine.title.Text = ctx.tr("trade_you")
		theirs.title.Text = deal.with
		bagTitle.Text = ctx.tr("trade_bag")
		for _, pair in { { mine, deal.mine }, { theirs, deal.theirs } } do
			local view, side = pair[1], pair[2]
			view.mark.set(if side.confirmed then "✓✓" elseif side.ready then "✓" else "...", if side.confirmed then "go" elseif side.ready then "sel" else "off")
			view.grid:ClearAllChildren()
			for i, key in sorted(side.offer) do
				cell(view.grid, (i - 1) % 4 * (CELL + 10) + 4, (i - 1) // 4 * CELL + 2, key, side.offer[key], if view == mine
					then function()
						if deal then
							ctx.send("tradeSet", key, (deal.mine.offer[key] or 1) - 1)
						end
					end
					else nil)
			end
		end
		local both = deal.mine.ready and deal.theirs.ready
		if deal.closing then
			ready.set(ctx.tr("trade_wait"), "off")
		elseif both then
			ready.set(ctx.tr(if deal.mine.confirmed then "trade_wait" else "trade_confirm"), if deal.mine.confirmed then "off" else "red")
		else
			ready.set(ctx.tr(if deal.mine.ready then "trade_wait" else "trade_ready"), if deal.mine.ready then "off" else "go")
		end
		cancel.set(ctx.tr("ui_cancel"), "red")
		drawBag()
	end

	ctx.onEvent("trade", function(info: any?)
		if not info then
			if deal then
				deal = nil
				ctx.fenetres.close()
			end
			return
		end
		deal = info
		ask.Visible = false
		if not window.frame.Visible then
			bagKey = ""
			ctx.fenetres.open(window)
		end
		draw()
	end)
	ctx.onState(drawBag)
end

return Echanges
