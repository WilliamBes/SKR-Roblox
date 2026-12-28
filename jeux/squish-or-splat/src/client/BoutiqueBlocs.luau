-- La boutique de blocs : à quoi sert chaque bloc, ceux à débloquer (rebirths et argent, ou Robux), et lesquels sont allumés.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blocs = require(ReplicatedStorage.Shared.Blocs)
local Config = require(ReplicatedStorage.Shared.Config)
local Presse = require(ReplicatedStorage.Shared.Presse)
local Cadrage = require(script.Parent.Cadrage)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local ModeleBloc = require(script.Parent.ModeleBloc)

local BoutiqueBlocs = {}

local WIDTH, HEIGHT = 800, 560
local CARD_W, CARD_H = 374, 154
local LEFT, INNER = 118, 246 -- à droite du dessin : bord et largeur
local TITLE = 36

local function percent(chance: number): string
	return string.format("%g%%", math.floor(chance * 1000 + 0.5) / 10)
end

-- Le bloc tel qu'il se pose devant la presse
local function preview(parent: GuiObject, kind: string)
	local view = UI.make("ViewportFrame", {
		Position = UDim2.fromOffset(6, 16),
		Size = UDim2.fromOffset(108, 118),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 180, 205),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.6, -1, 1),
		ZIndex = 3,
		Parent = parent,
	})
	local pate = ModeleBloc.build(kind, 1)
	pate:pose(CFrame.identity, 1, 1, 1, 1)
	pate.model.Parent = view
	local camera = Instance.new("Camera")
	Cadrage.fit(camera, pate.model, Vector3.new(-0.35, 0.3, -1), 30, 1.04)
	camera.Parent = view
	view.CurrentCamera = camera
end

function BoutiqueBlocs.start(ctx: any)
	local window = ctx.fenetres.create("BoutiqueBlocs", ctx.tr("ui_blocks"), "question", WIDTH, HEIGHT, "mint")
	local scroll = Fenetres.scroll(window.face, UDim2.fromOffset(16, 10), UDim2.fromOffset(WIDTH - 28, HEIGHT - 62 - 18))
	local shown = ""

	local function passes(state: any): { [string]: boolean }
		return if state.restricted then {} else state.passes
	end

	local function base(kind: string, x: number, y: number): Frame
		local color = UI.rgb(Config.Blocks[kind].color)
		local box = Fenetres.card(scroll, UDim2.fromOffset(x, y), UDim2.fromOffset(CARD_W, CARD_H))
		box.Name = "Bloc_" .. kind
		box.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.72);
		(box:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color:Lerp(Color3.new(), 0.2)
		preview(box, kind)
		UI.text({ Position = UDim2.fromOffset(LEFT, 8), Size = UDim2.fromOffset(INNER, 28), Max = 24, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("block_" .. kind), Parent = box })
		UI.note({ Position = UDim2.fromOffset(LEFT, 37), Size = UDim2.fromOffset(INNER, 62), Max = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = UI.Colors.ink, Text = ctx.tr("block_" .. kind .. "_info"), Parent = box })
		return box
	end

	local function oddsButton(box: Frame, kind: string, x: number, width: number)
		local see = Fenetres.action(box, UDim2.fromOffset(x, 104), UDim2.fromOffset(width, 40), "info", function()
			ctx.openOdds(kind)
		end, 19)
		see.set(ctx.tr("ui_odds"), "info")
		see.button.Name = "Chances_" .. kind
	end

	-- Déjà à lui : ses chances, et de quoi le couper
	local function mine(kind: string, x: number, y: number)
		local state = ctx.state
		local box = base(kind, x, y)
		oddsButton(box, kind, LEFT, 118)
		local on = Blocs.isOn(Config, state, kind, passes(state))
		local switch = Fenetres.action(box, UDim2.fromOffset(LEFT + 128, 104), UDim2.fromOffset(118, 40), "go", function()
			if on and #Blocs.pool(Config, ctx.state, passes(ctx.state)) <= Config.BlockMin then
				ctx.message(ctx.tr("blocks_min", { Config.BlockMin }), "bad")
				ctx.sound("bad")
				return
			end
			ctx.send("blockToggle", kind)
		end, 21)
		switch.set(ctx.tr(if on then "ui_on" else "ui_off"), if on then "go" else "off")
		switch.button.Name = "Activer_" .. kind
	end

	-- À débloquer : rebirths et argent du jeu, ou Robux
	local function locked(kind: string, x: number, y: number)
		local state, info = ctx.state, Config.Blocks[kind]
		local box = base(kind, x, y)
		if info.pass then
			-- Un bloc contient un tirage : ses chances exactes, avant l'achat
			local buy = Fenetres.action(box, UDim2.fromOffset(LEFT, 104), UDim2.fromOffset(128, 40), "sel", function()
				ctx.buy(info.pass)
			end, 24)
			buy.set(ctx.price(info.pass), "sel")
			buy.button.Name = "Acheter_" .. info.pass
			oddsButton(box, kind, LEFT + 136, 110)
			return
		end
		local price = Blocs.price(Config, state, kind)
		local rich = price ~= nil and state.money >= price
		local get = Fenetres.action(box, UDim2.fromOffset(LEFT, 104), UDim2.fromOffset(INNER, 40), "go", function()
			if rich then
				ctx.send("blockUnlock", kind)
			elseif not price then
				ctx.openRebirth()
			else
				ctx.sound("bad")
			end
		end, 21)
		get.set(if price then ctx.money(price) else ctx.tr("lock_rebirth", { info.unlock.rebirths }) .. " + " .. ctx.money(info.unlock.cost), if rich then "go" else "off")
		if not price then
			UI.leading(get.label, "lock", 30)
		end
		get.button.Name = "Debloquer_" .. kind
	end

	-- Bloc spécial : il ne s'achète pas, il arrive par surprise ou en récompense
	local function special(kind: string, x: number, y: number)
		local state = ctx.state
		local box = base(kind, x, y)
		local waiting = 0
		for _, gift in state.gifts do
			waiting += if gift == kind then 1 else 0
		end
		local how = if kind == "party" then ctx.tr("blocks_weekend") else ctx.tr("blocks_surprise", { percent(Presse.specialChance(Config, kind, state.now)) })
		UI.note({ Position = UDim2.fromOffset(LEFT, 102), Size = UDim2.fromOffset(if waiting > 0 then INNER - 92 else INNER, 42), Max = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = how, Parent = box })
		if waiting > 0 then
			UI.pill({ Name = "Attente", Position = UDim2.fromOffset(LEFT + INNER - 86, 106), Size = UDim2.fromOffset(86, 34), Parent = box }, ctx.tr("blocks_waiting", { waiting }), "go")
		end
	end

	-- Ce qui change le dessin
	local function key(state: any): string
		local text = ctx.locale() .. tostring(state.restricted) .. state.rebirths .. "." .. #state.gifts .. tostring(Presse.weekend(state.now))
		for _, kind in Config.BlockOrder do
			local info = Config.Blocks[kind]
			local price = Blocs.price(Config, state, kind)
			text ..= tostring(Blocs.owns(Config, state, kind, passes(state))) .. tostring(state.myBlocks.off[kind]) .. tostring(price ~= nil and state.money >= price) .. (if info.pass then ctx.price(info.pass) .. tostring(ctx.canBuy(info.pass)) else "")
		end
		return text
	end

	local function draw()
		local state = ctx.state
		if not state or not state.passes or not window.frame.Visible or key(state) == shown then
			return
		end
		shown = key(state)
		scroll:ClearAllChildren()
		local owned, new = {}, {}
		for _, kind in Config.BlockOrder do
			local pass = Config.Blocks[kind].pass
			if Blocs.owns(Config, state, kind, passes(state)) then
				table.insert(owned, kind)
			elseif not pass or ctx.canBuy(pass) then
				table.insert(new, kind)
			end
		end
		local y = 2
		local function section(title: string, note: string?, kinds: { string }, card: (string, number, number) -> ())
			if #kinds == 0 then
				return
			end
			UI.text({ Position = UDim2.fromOffset(6, y), Size = UDim2.fromOffset(note and 250 or 740, 28), Max = 24, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = title, Parent = scroll })
			if note then
				UI.note({ Position = UDim2.fromOffset(262, y + 3), Size = UDim2.fromOffset(490, 24), Max = 15, TextXAlignment = Enum.TextXAlignment.Right, Text = note, Parent = scroll })
			end
			y += TITLE
			for i, kind in kinds do
				card(kind, 3 + (i - 1) % 2 * (CARD_W + 10), y + (i - 1) // 2 * (CARD_H + 10))
			end
			y += math.ceil(#kinds / 2) * (CARD_H + 10) + 8
		end
		section(ctx.tr("blocks_new"), nil, new, locked)
		section(ctx.tr("blocks_mine"), ctx.tr("blocks_rule", { Config.BlockMin }), owned, mine)
		section(ctx.tr("blocks_special"), ctx.tr("blocks_gifts"), Config.SpecialOrder, special)
		scroll.CanvasSize = UDim2.fromOffset(0, y)
	end
	ctx.onPrices(draw)

	function ctx.openBlocks()
		ctx.fenetres.open(window)
		scroll.CanvasPosition = Vector2.zero
		draw()
	end
	local button = ctx.addButton("Blocs", "question", "ui_blocks", "mint", ctx.openBlocks)
	local dot = UI.dot(button)
	ctx.onState(function(state)
		if state.myBlocks then
			dot.Visible = Blocs.affordable(Config, state)
			draw()
		end
	end)
	ctx.onEvent("blockUnlocked", function(kind: string)
		ctx.sound("level")
		ctx.flash(UI.rgb(Config.Blocks[kind].color))
		ctx.message(ctx.tr("blocks_unlocked", { ctx.tr("block_" .. kind) }), "good")
	end)
end

return BoutiqueBlocs
