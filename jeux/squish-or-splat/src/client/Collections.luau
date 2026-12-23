-- La collection : une page par famille, chaque jouet en version normale et en crêpe, la récompense de la famille et son jouet secret.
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
local SECRET_H = 132 -- carte du jouet secret, sous les huit autres
local MISSING = 3 -- silhouettes montrées dans le rappel de famille

function Collections.start(ctx: any)
	local window = ctx.fenetres.create("Collection", ctx.tr("ui_collection"), "teddy", WIDTH, HEIGHT, "info")
	local page = 1
	local built: any = nil -- clé de ce qui est affiché : on ne refait la page que si elle change
	local tabs = {}
	local dot
	local remind: (any) -> ()

	local total = UI.text({ Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(WIDTH - 40, 26), Max = 22, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = window.face })
	local scroll = Fenetres.scroll(window.face, UDim2.fromOffset(14, 158), UDim2.fromOffset(WIDTH - 26, HEIGHT - 62 - 168))
	scroll.CanvasSize = UDim2.fromOffset(0, CELL_H * 2 + SECRET_H + 14)

	-- Avancée de la famille affichée, et sa récompense
	local set = Fenetres.card(window.face, UDim2.fromOffset(18, 102), UDim2.fromOffset(WIDTH - 36, 50))
	local setText = UI.text({ Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(330, 20), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = set })
	local setBar = UI.bar(set, UDim2.fromOffset(14, 27), UDim2.fromOffset(330, 16), "sel", true)
	local setCount = UI.text({ Position = UDim2.fromOffset(352, 12), Size = UDim2.fromOffset(74, 26), Max = 22, TextColor3 = UI.Colors.ink, ZIndex = 4, Parent = set })
	local setGift = UI.icon(set, "gift", UDim2.fromOffset(446, 25), 34, 4)
	local setReward = UI.text({ Position = UDim2.fromOffset(468, 13), Size = UDim2.fromOffset(190, 24), Max = 18, TextColor3 = UI.Colors.gain, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = set })
	local setClaim = Fenetres.action(set, UDim2.fromOffset(664, 5), UDim2.fromOffset(112, 40), "go", function()
		ctx.send("familySet", page)
	end, 20)
	setClaim.button.Name = "PrendreFamille"

	local function ready(state: any, family: number): boolean
		local step, found, goal = Collection.nextSet(Config, state, family)
		return step ~= nil and found >= goal
	end

	local function draw()
		local state = ctx.state
		if not state or not window.frame.Visible then
			return
		end
		total.Text = ctx.tr("col_total", { Collection.count(Config, state), Collection.total(Config), math.floor(Collection.bonus(Config, state) * 100 + 0.5) })
		local key = page .. ":"
		key ..= tostring(Collection.hasSecret(Config, state, page)) .. ctx.locale()
		for r = 1, Config.MaxRarity do
			key ..= (if state.seen[Collection.key(page, r)] then "1" else "0") .. (if state.seen[Collection.key(page, r, true)] then "1" else "0") .. (state.pancakes[Collection.key(page, r)] or 0) .. ","
		end
		local step, found, goal = Collection.nextSet(Config, state, page)
		setText.Text = ctx.tr(if not step then "set_done" elseif step == 1 then "set_toys" else "set_pancakes")
		setBar.set(if step then found / goal else 1, if step and found < goal then "sel" else "go")
		setCount.Text = if step then found .. "/" .. goal else "✓"
		setGift.Visible, setReward.Visible = step ~= nil, step ~= nil
		setClaim.button.Visible = ready(state, page)
		setClaim.set(ctx.tr("daily_claim"), "go")
		if step then
			setReward.Text = ctx.tr("set_reward", { Config.Collection.sets[step].tickets })
		end
		for i, tab in tabs do
			local open = i <= Presse.families(Config, state)
			local count = Collection.familyCount(Config, state, i)
			UI.setIcon(tab.icon, if open or count > 0 then Jouets.Families[i].icon else "lock")
			tab.action.set(count .. "/" .. Config.MaxRarity * 2 .. (if Collection.hasSecret(Config, state, i) then " ★" else ""), if i == page then "sel" elseif ready(state, i) then "go" else "card")
		end
		if key == built then
			return
		end
		built = key
		scroll:ClearAllChildren()
		for r = 1, Config.MaxRarity do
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
		-- Le jouet secret de la famille : une silhouette et sa chance exacte
		local secret = Config.Secret
		local mine = Collection.hasSecret(Config, state, page)
		local color = UI.rgb(Config.Rarities[secret.rarity].color)
		local card = Fenetres.card(scroll, UDim2.fromOffset(4, CELL_H * 2 + 4), UDim2.fromOffset(CELL_W * 4 + 15, SECRET_H - 8))
		card.Name = "Secret"
		card.BackgroundColor3 = if mine then color:Lerp(Color3.new(1, 1, 1), 0.6) else Color3.fromHex("2b1650");
		(card:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color
		Vitrine.show(card, UDim2.fromOffset(26, 4), UDim2.fromOffset(116, 116), page, secret.rarity, false, not mine)
		local ink = if mine then UI.Colors.ink else Color3.new(1, 1, 1)
		UI.text({ Position = UDim2.fromOffset(166, 12), Size = UDim2.fromOffset(400, 40), Max = 32, TextColor3 = ink, TextXAlignment = Enum.TextXAlignment.Left, Text = if mine then Jouets.name(page, secret.rarity) else ctx.tr("secret_title"), Parent = card })
		UI.text({ Position = UDim2.fromOffset(166, 56), Size = UDim2.fromOffset(400, 26), Max = 20, TextColor3 = color:Lerp(ink, 0.35), TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("secret_odds", { math.floor(1 / secret.chance + 0.5) }), Parent = card })
		UI.pill({ Position = UDim2.fromOffset(166, 88), Size = UDim2.fromOffset(150, 26), Parent = card }, "$ +" .. Config.Collection.perSecret * 100 .. "%", "go")
	end

	for i in Jouets.Families do
		local tab = Fenetres.action(window.face, UDim2.fromOffset(18 + (i - 1) * 158, 46), UDim2.fromOffset(150, 48), "card", function()
			page = i
			draw()
		end, 22)
		tabs[i] = { action = tab, icon = UI.leading(tab.label, "lock", 40) }
	end

	-- Rappel après une découverte : la famille avance, avec la silhouette de ce qui manque encore
	local reminder = UI.make("Frame", { Name = "FamilleAvance", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.27, 66), Size = UDim2.fromOffset(420, 76), BackgroundTransparency = 1, Visible = false, ZIndex = 29, Parent = ctx.gui })
	local reminderFace = UI.surface(reminder, "dark", 18)
	local reminderIcon = UI.icon(reminderFace, "family1", UDim2.fromOffset(36, 36), 52)
	local reminderText = UI.text({ Position = UDim2.fromOffset(70, 8), Size = UDim2.fromOffset(150, 28), Max = 24, TextXAlignment = Enum.TextXAlignment.Left, Parent = reminderFace })
	local reminderBar = UI.bar(reminderFace, UDim2.fromOffset(70, 42), UDim2.fromOffset(150, 18), "sel", true)
	local missing = UI.make("Frame", { Position = UDim2.fromOffset(232, 5), Size = UDim2.fromOffset(180, 62), BackgroundTransparency = 1, ZIndex = 3, Parent = reminderFace })
	local run = 0
	remind = function(toy: any)
		run += 1
		local mine = run
		task.wait(0.3) -- l'état à jour arrive juste après
		local state = ctx.state
		local step, found, goal = Collection.nextSet(Config, state, toy.f)
		if run ~= mine or not step or toy.r > Config.MaxRarity or state.tutorial ~= 0 and state.tutorial <= 5 then
			return
		end
		UI.setIcon(reminderIcon, Jouets.Families[toy.f].icon)
		reminderText.Text = found .. " / " .. goal
		reminderBar.set(found / goal, if found >= goal then "go" else "sel")
		missing:ClearAllChildren()
		local n = 0
		for pass = 1, step do
			for r = 1, Config.MaxRarity do
				local key = Collection.key(toy.f, r, pass == 2)
				if n < MISSING and not (state.seen[key] and not state.bought[key]) then
					local box = UI.make("Frame", { Position = UDim2.fromOffset(n * 60, 2), Size = UDim2.fromOffset(56, 58), BackgroundColor3 = UI.rgb(Config.Rarities[r].color):Lerp(Color3.new(1, 1, 1), 0.55), ZIndex = 3, Parent = missing }, { UI.corner(12) })
					Vitrine.show(box, UDim2.fromOffset(3, 3), UDim2.fromOffset(50, 52), toy.f, r, pass == 2, true)
					n += 1
				end
			end
		end
		reminder.Visible = true
		if goal - found == 1 or goal - found == 2 then
			ctx.message(ctx.tr("set_near", { goal - found }), "sel")
		end
		task.wait(2.6)
		if run == mine then
			reminder.Visible = false
		end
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
			remind(info.toy)
		end
	end)
	ctx.onEvent("familySet", function(_, reward: any)
		dot.Visible = false
		ctx.sound("level")
		ctx.flash(Color3.fromHex("ffe14a"))
		ctx.fenetres.close()
		ctx.big(ctx.tr("set_done"), ctx.tr("set_reward", { reward.tickets }), Color3.fromHex("ffe14a"))
	end)
	ctx.onState(function(state)
		if not state.seen then
			return
		end
		for i in Jouets.Families do
			if ready(state, i) then
				dot.Visible = true
			end
		end
	end)
	ctx.onState(draw)
end

return Collections
