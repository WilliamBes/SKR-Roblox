-- La collection : une page par famille, chaque jouet en version normale et en crêpe, la récompense de la famille et son jouet secret.
-- La dernière page est l'album des jouets de la semaine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Presse = require(ReplicatedStorage.Shared.Presse)
local Semaine = require(ReplicatedStorage.Shared.Semaine)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Hebdo = require(script.Parent.Hebdo)
local Vitrine = require(script.Parent.Vitrine)

local Collections = {}

local WIDTH, HEIGHT = 820, 560
local CELL_W, CELL_H = 190, 178
local SECRET_H = 132 -- carte du jouet secret, sous les huit autres
local WEEKLY = Config.Families + 1 -- page des jouets de la semaine
local SEEN_AFTER = 1 -- secondes à l'écran avant que le point rouge d'un jouet parte
local HERO_H = 176 -- carte du jouet de cette semaine, au-dessus de l'album
local MISSING = 3 -- silhouettes montrées dans le rappel de famille

function Collections.start(ctx: any)
	local window = ctx.fenetres.create("Collection", ctx.tr("ui_collection"), "teddy", WIDTH, HEIGHT, "info")
	local page = 1
	local built: any = nil -- clé de ce qui est affiché : on ne refait la page que si elle change
	local tabs = {}
	local dot
	local remind: (any) -> ()
	local marks: { any } = {} -- points rouges des cartes affichées

	-- Point rouge d'une carte : keys = les découvertes qu'elle montre
	local function mark(card: any, keys: { string })
		local pin = UI.dot(card)
		pin.Position = UDim2.new(1, -12, 0, 12)
		pin.ZIndex = 8
		table.insert(marks, { card = card, pin = pin, keys = keys, time = 0 })
	end

	local function isFresh(state: any, keys: { string }): boolean
		for _, key in keys do
			if state.fresh[key] then
				return true
			end
		end
		return false
	end

	-- Découvertes d'une page : les huit jouets, leurs crêpes et le secret, ou l'album de la semaine
	local function pageKeys(family: number): { string }
		local keys = {}
		if family == WEEKLY then
			for i = 1, Config.Weekly.count do
				table.insert(keys, Collection.key(i, Config.Weekly.rarity))
			end
		else
			for r = 1, Config.MaxRarity do
				table.insert(keys, Collection.key(family, r))
				table.insert(keys, Collection.key(family, r, true))
			end
			table.insert(keys, Collection.key(family, Config.Secret.rarity))
		end
		return keys
	end

	local function refreshDots(state: any)
		for _, entry in marks do
			entry.pin.Visible = isFresh(state, entry.keys)
		end
		for i, tab in tabs do
			tab.pin.Visible = isFresh(state, pageKeys(i))
		end
	end

	local total = UI.text({ Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(WIDTH - 40, 26), Max = 22, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = window.face })
	local scroll = Fenetres.scroll(window.face, UDim2.fromOffset(14, 158), UDim2.fromOffset(WIDTH - 26, HEIGHT - 62 - 168))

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

	-- La page de la semaine : le jouet du moment, puis l'album
	local weekLeft: TextLabel? = nil
	local function drawWeek(state: any)
		local info, weekly = Config.Weekly, state.weekly
		local current = Semaine.toy(Config, weekly.week)
		setText.Text = ctx.tr(if weekly.found then "week_got" else "week_sure", if weekly.found then nil else { info.sure })
		setBar.set(if weekly.found then 1 else weekly.blocks / info.sure, if weekly.found then "go" else "sel")
		setCount.Text = if weekly.found then "✓" else weekly.blocks .. "/" .. info.sure
		setGift.Visible, setReward.Visible, setClaim.button.Visible = false, false, false
		local key = "week" .. weekly.week .. ctx.locale()
		for i = 1, info.count do
			key ..= if Collection.hasWeekly(Config, state, i) then "1" else "0"
		end
		if key ~= built then
			built = key
			scroll:ClearAllChildren()
			table.clear(marks)
			local color = UI.rgb(Config.Rarities[info.rarity].color)
			local left = Enum.TextXAlignment.Left
			local hero = Fenetres.card(scroll, UDim2.fromOffset(4, 4), UDim2.fromOffset(CELL_W * 4 + 15, HERO_H - 10))
			hero.Name = "Semaine"
			hero.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.65);
			(hero:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color
			Vitrine.show(hero, UDim2.fromOffset(20, 4), UDim2.fromOffset(158, 158), current, info.rarity)
			UI.text({ Position = UDim2.fromOffset(206, 12), Size = UDim2.fromOffset(540, 24), Max = 21, TextColor3 = UI.Colors.soft, TextXAlignment = left, Text = ctx.tr("week_title"), Parent = hero })
			UI.text({ Position = UDim2.fromOffset(206, 38), Size = UDim2.fromOffset(540, 42), Max = 38, TextColor3 = UI.Colors.ink, TextXAlignment = left, Text = Jouets.name(current, info.rarity), Parent = hero })
			UI.text({ Position = UDim2.fromOffset(206, 86), Size = UDim2.fromOffset(540, 26), Max = 20, TextColor3 = UI.Colors.ink, TextXAlignment = left, Text = ctx.tr("secret_odds", { math.floor(1 / info.chance + 0.5) }), Parent = hero })
			UI.pill({ Position = UDim2.fromOffset(206, 122), Size = UDim2.fromOffset(110, 28), Parent = hero }, "$ +" .. Config.Collection.perWeekly * 100 .. "%", "go")
			weekLeft = UI.pill({ Position = UDim2.fromOffset(326, 122), Size = UDim2.fromOffset(280, 28), Parent = hero }, "", "orange").label
			for i = 1, info.count do
				local mine = Collection.hasWeekly(Config, state, i)
				local card = Fenetres.card(scroll, UDim2.fromOffset((i - 1) % 4 * (CELL_W + 5) + 4, HERO_H + (i - 1) // 4 * CELL_H + 4), UDim2.fromOffset(CELL_W, CELL_H - 10))
				card.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), if mine then 0.65 else 0.88);
				(card:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if mine then color else UI.Colors.line
				Vitrine.show(card, UDim2.fromOffset(32, 4), UDim2.fromOffset(126, 126), i, info.rarity, false, not mine)
				UI.text({ Position = UDim2.fromOffset(6, 134), Size = UDim2.new(1, -12, 0, 26), Max = 20, TextColor3 = UI.Colors.ink, Text = if mine then Jouets.name(i, info.rarity) else "???", Parent = card })
				mark(card, { Collection.key(i, info.rarity) })
			end
		end
		if weekLeft then
			weekLeft.Text = Hebdo.left(ctx, state.now)
		end
	end

	local function draw()
		local state = ctx.state
		if not state or not window.frame.Visible then
			return
		end
		total.Text = ctx.tr("col_total", { Collection.count(Config, state), Collection.total(Config), math.floor(Collection.bonus(Config, state) * 100 + 0.5) })
		for i, tab in tabs do
			local open = i <= Presse.families(Config, state)
			local count, goal, star = 0, Config.Weekly.count, ""
			if i == WEEKLY then
				count = Collection.weeklyCount(Config, state)
			else
				count, goal = Collection.familyCount(Config, state, i), Config.MaxRarity * 2
				star = if Collection.hasSecret(Config, state, i) then " ★" else ""
			end
			UI.setIcon(tab.icon, if i == WEEKLY then "star" elseif open or count > 0 then Jouets.Families[i].icon else "lock")
			tab.action.set(count .. "/" .. goal .. star, if i == page then "sel" elseif i < WEEKLY and ready(state, i) then "go" else "card")
		end
		scroll.CanvasSize = UDim2.fromOffset(0, CELL_H * 2 + (if page == WEEKLY then HERO_H else SECRET_H) + 14)
		if page == WEEKLY then
			drawWeek(state)
			refreshDots(state)
			return
		end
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
		if key == built then
			refreshDots(state)
			return
		end
		built = key
		scroll:ClearAllChildren()
		table.clear(marks)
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
			mark(card, { Collection.key(page, r), Collection.key(page, r, true) })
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
		mark(card, { Collection.key(page, secret.rarity) })
		refreshDots(state)
	end

	for i = 1, WEEKLY do
		local tab = Fenetres.action(window.face, UDim2.fromOffset(18 + (i - 1) * 132, 46), UDim2.fromOffset(124, 48), "card", function()
			page = i
			scroll.CanvasPosition = Vector2.zero
			draw()
		end, 22)
		local pin = UI.dot(tab.button)
		pin.ZIndex = 8
		tabs[i] = { action = tab, icon = UI.leading(tab.label, "lock", 34), pin = pin }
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
		ctx.fenetres.toggle(window)
		draw()
	end)
	dot = UI.dot(button)
	ctx.onEvent("stored", function(info)
		if info.new then
			page = if info.toy.r == Config.Weekly.rarity then WEEKLY else info.toy.f
			remind(info.toy)
		end
	end)
	ctx.onEvent("familySet", function(_, reward: any)
		ctx.sound("level")
		ctx.flash(Color3.fromHex("ffe14a"))
		ctx.fenetres.close()
		ctx.big(ctx.tr("set_done"), ctx.tr("set_reward", { reward.tickets }), Color3.fromHex("ffe14a"))
	end)
	ctx.onState(function(state)
		if not state.seen then
			return
		end
		local waiting = next(state.fresh) ~= nil
		for i in Jouets.Families do
			waiting = waiting or ready(state, i)
		end
		dot.Visible = waiting
	end)
	ctx.onState(draw)

	-- Un jouet resté une seconde à l'écran est vu : son point rouge part
	task.spawn(function()
		while true do
			local step = task.wait(0.1)
			local viewed = {}
			local top = scroll.AbsolutePosition.Y
			local bottom = top + scroll.AbsoluteWindowSize.Y
			for _, entry in marks do
				local middle = entry.card.AbsolutePosition.Y + entry.card.AbsoluteSize.Y / 2
				if not window.frame.Visible or not entry.pin.Visible or middle < top or middle > bottom then
					entry.time = 0
					continue
				end
				entry.time += step
				if entry.time >= SEEN_AFTER then
					for _, key in entry.keys do
						if ctx.state.fresh[key] then
							ctx.state.fresh[key] = nil
							table.insert(viewed, key)
						end
					end
				end
			end
			if #viewed > 0 then
				ctx.send("viewed", viewed)
				refreshDots(ctx.state)
			end
		end
	end)
end

return Collections
