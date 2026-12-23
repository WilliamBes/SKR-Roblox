-- Les récompenses, dans le menu : missions et quêtes du jour, cadeaux du temps de jeu, série quotidienne et codes,
-- un onglet chacun. Le serveur vérifie chaque demande ; l'écran calcule seulement ce qu'il faut montrer.
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cadeaux = require(ReplicatedStorage.Shared.Cadeaux)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Recompenses = require(ReplicatedStorage.Shared.Recompenses)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreRecompenses = {}

local WIDTH, HEIGHT = 720, 440
local INNER = WIDTH - 44
local TOP = 66 -- sous les onglets
local ROW = 66
local RARITY_TONES = { "go", "info", "sel" }
local BOOST_ICONS = { xp = "⭐", production = "⚡" }
local TABS = {
	{ key = "missions", text = "rewards_missions" },
	{ key = "gifts", text = "rewards_gifts" },
	{ key = "streak", text = "rewards_streak" },
	{ key = "codes", text = "rewards_codes" },
}

-- Ce que contient une récompense, en étiquettes { texte, teinte }, sans phrase à traduire
local function parts(state: any, reward: any): { { any } }
	local list: { { any } } = {}
	if reward.money then
		table.insert(list, { "+" .. Marche.money(Recompenses.money(Config, state, reward.money)), "dark", UI.Colors.cash })
	end
	for rarity, n in reward.seeds or {} do
		if n > 0 then
			table.insert(list, { "🌱 +" .. n, RARITY_TONES[rarity] })
		end
	end
	if reward.boost then
		local kind = reward.boost[1]
		table.insert(list, { BOOST_ICONS[kind] .. " ×" .. Config.Boosts[kind].factor .. " " .. Format.time(reward.boost[2]), "purple" })
	end
	return list
end

-- Jusqu'à quatre étiquettes, empilées ou côte à côte. set(liste) les remplit.
local function pills(parent: GuiObject, width: number, place: (number, number) -> UDim2): (any, any) -> ()
	local made: { UI.Pill } = {}
	for i = 1, 4 do
		made[i] = UI.pill({ Size = UDim2.fromOffset(width, 25), Max = 15, Visible = false, ZIndex = 3, Parent = parent }, "", "go")
	end
	return function(state: any, reward: any)
		local list = parts(state, reward)
		for i, pill in made do
			local part = list[i]
			pill.frame.Visible = part ~= nil
			if part then
				pill.frame.Position = place(i, #list)
				pill.set(part[1], part[2], part[3])
			end
		end
	end
end

function FenetreRecompenses.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.create("Recompenses", ctx.tr("rewards_title"), "🎁", WIDTH, HEIGHT, "pink")
	local face = window.face
	local received = os.clock() -- quand le dernier état est arrivé : les minutes de jeu continuent entre deux

	local pages: { [string]: Frame } = {}
	local tabs: { [string]: { action: Fenetres.Action, dot: Frame } } = {}
	local shown = "missions"
	local function show(key: string)
		shown = key
		for name, page in pages do
			page.Visible = name == key
			tabs[name].action.set(ctx.tr("rewards_" .. name), if name == key then "pink" else "card")
		end
	end
	local each = (INNER + 10) / #TABS
	for i, tab in TABS do
		local action = Fenetres.action(face, UDim2.fromOffset(22 + (i - 1) * each, 12), UDim2.fromOffset(each - 10, 44), "card", function()
			show(tab.key)
		end, 18)
		action.button.Name = "Onglet_" .. tab.key
		tabs[tab.key] = { action = action, dot = UI.dot(action.button) }
		pages[tab.key] = UI.make("Frame", { Name = "Page_" .. tab.key, Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP), BackgroundTransparency = 1, ZIndex = 2, Parent = face })
	end

	----------------------------------------------------------------------------------------------------
	-- Missions : trois permanentes, puis trois quêtes du jour

	local list = Fenetres.scroll(pages.missions, UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, -12))
	local function heading(key: string, y: number, width: number)
		UI.text({ Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(width, 24), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr(key), Parent = list })
	end
	local function row(y: number, name: string, onClaim: () -> ())
		local card = Fenetres.card(list, UDim2.fromOffset(10, y), UDim2.new(1, -26, 0, ROW - 6))
		local icon = UI.emoji(card, "🌾", UDim2.new(0, 34, 0.5, 0), 40)
		local title = UI.text({ Position = UDim2.fromOffset(64, 7), Size = UDim2.fromOffset(296, 24), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = card })
		local bar = UI.bar(card, UDim2.fromOffset(64, 36), UDim2.fromOffset(200, 14), "go")
		local count = UI.text({ Position = UDim2.fromOffset(270, 32), Size = UDim2.fromOffset(94, 21), Max = 15, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = card })
		local fill = pills(card, 124, function(i, total)
			return UDim2.new(0, 372, 0.5, (i - 1 - total / 2) * 27)
		end)
		local claim = Fenetres.action(card, UDim2.new(1, -140, 0.5, -24), UDim2.fromOffset(128, 44), "go", onClaim, 17)
		claim.button.Name = "Prendre_" .. name
		return function(state: any, kind: string, mission: any)
			card.Visible = mission ~= nil
			if not mission then
				return
			end
			UI.setEmoji(icon, Config.MissionIcons[kind])
			title.Text = ctx.tr("mission_" .. kind, { Format.number(mission.target) })
			bar.set(mission.value / mission.target)
			count.Text = Format.number(math.floor(mission.value)) .. " / " .. Format.number(mission.target)
			fill(state, mission.reward)
			local text, tone = ctx.tr("rewards_claim"), if mission.done then "go" else "off"
			if mission.paid then
				text, tone = ctx.tr("rewards_done"), "card"
			end
			claim.set(text, tone)
		end
	end
	heading("rewards_permanent", 0, INNER - 20)
	local permanent = {}
	for i, kind in Config.Missions.order do
		permanent[kind] = row(28 + (i - 1) * ROW, kind, function()
			ctx.send("mission", kind)
		end)
	end
	local below = 28 + #Config.Missions.order * ROW + 6
	heading("rewards_daily", below, 270) -- à gauche des trois récompenses
	local bonus = pills(list, 124, function(i)
		return UDim2.new(1, -16 - i * 130, 0, below)
	end)
	local daily = {}
	local dailyKinds: { string } = {}
	for i = 1, Config.Quests.count do
		daily[i] = row(below + 30 + (i - 1) * ROW, "Jour" .. i, function()
			if dailyKinds[i] then
				ctx.send("quest", dailyKinds[i])
			end
		end)
	end
	list.CanvasSize = UDim2.fromOffset(0, below + 30 + Config.Quests.count * ROW)

	----------------------------------------------------------------------------------------------------
	-- Cadeaux : une carte par palier de temps de jeu

	UI.note({ Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -48, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = ctx.tr("gifts_hint"), Parent = pages.gifts })
	local gifts = {}
	local columns = 3
	local giftWidth = (INNER + 10) / columns
	for i, gift in Config.Gifts do
		local column, line = (i - 1) % columns, (i - 1) // columns
		local card = Fenetres.card(pages.gifts, UDim2.fromOffset(22 + column * giftWidth, 32 + line * 134), UDim2.fromOffset(giftWidth - 10, 124))
		UI.emoji(card, "🎁", UDim2.fromOffset(40, 40), 50)
		local fill = pills(card, 124, function(n, total)
			return UDim2.fromOffset(78, 40 + (n - 1 - total / 2) * 27)
		end)
		local open = Fenetres.action(card, UDim2.new(0, 10, 1, -53), UDim2.new(1, -20, 0, 42), "off", function()
			ctx.send("gift")
		end, 17)
		open.button.Name = "Cadeau" .. i
		gifts[i] = { fill = fill, open = open, minutes = gift.minutes }
	end

	----------------------------------------------------------------------------------------------------
	-- Série : sept jours, le dernier plus gros

	UI.note({ Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -48, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = ctx.tr("streak_hint"), Parent = pages.streak })
	local days = {}
	local dayWidth = (INNER + 8) / #Config.Streak.rewards
	for i in Config.Streak.rewards do
		local card = Fenetres.card(pages.streak, UDim2.fromOffset(22 + (i - 1) * dayWidth, 34), UDim2.fromOffset(dayWidth - 8, 208))
		local title = UI.text({ Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 0, 22), Max = 16, TextColor3 = UI.Colors.ink, Text = "", Parent = card })
		local icon = UI.emoji(card, "🎁", UDim2.new(0.5, 0, 0, 60), if i == #Config.Streak.rewards then 60 else 46)
		local fill = pills(card, dayWidth - 14, function(n)
			return UDim2.fromOffset(3, 94 + (n - 1) * 27)
		end)
		days[i] = { card = card, title = title, icon = icon, fill = fill }
	end
	local claimDay = Fenetres.action(pages.streak, UDim2.new(0.5, -130, 0, 249), UDim2.fromOffset(260, 46), "go", function()
		ctx.send("streak")
	end, 22)
	claimDay.button.Name = "PrendreJour"

	-- Rappel du lendemain : Roblox demande lui-même l'accord du joueur. Proposé seulement s'il peut encore dire oui.
	if Config.Reminders.templates.streak ~= "" then
		local ask = Fenetres.action(pages.streak, UDim2.new(1, -188, 0, 251), UDim2.fromOffset(166, 42), "card", function()
			pcall(function()
				ExperienceNotificationService:PromptOptIn()
			end)
		end, 17)
		ask.button.Name = "Rappel"
		ask.set("🔔 " .. ctx.tr("streak_remind"), "card")
		ask.button.Visible = false
		task.spawn(function()
			local ok, can = pcall(function()
				return ExperienceNotificationService:CanPromptOptInAsync()
			end)
			ask.button.Visible = ok and can
		end)
		ExperienceNotificationService.OptInPromptClosed:Connect(function()
			ask.button.Visible = false
		end)
	end

	----------------------------------------------------------------------------------------------------
	-- Codes

	UI.note({ Position = UDim2.fromOffset(24, 30), Size = UDim2.new(1, -48, 0, 26), Max = 18, TextColor3 = UI.Colors.ink, Text = ctx.tr("codes_hint"), Parent = pages.codes })
	local field = Fenetres.card(pages.codes, UDim2.new(0.5, -200, 0, 76), UDim2.fromOffset(400, 60))
	local box = UI.make("TextBox", {
		Name = "Code",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 1, -16),
		BackgroundTransparency = 1,
		FontFace = Font.fromEnum(Enum.Font.FredokaOne),
		TextSize = 26,
		TextColor3 = UI.Colors.ink,
		PlaceholderColor3 = UI.Colors.soft,
		PlaceholderText = "CODE",
		Text = "",
		ClearTextOnFocus = false,
		ZIndex = 3,
		Parent = field,
	})
	local redeem = Fenetres.action(pages.codes, UDim2.new(0.5, -110, 0, 156), UDim2.fromOffset(220, 54), "go", function()
		if box.Text ~= "" then
			ctx.send("code", string.sub(box.Text, 1, Config.CodeLength))
			box.Text = ""
		end
	end, 22)
	redeem.button.Name = "ValiderCode"

	----------------------------------------------------------------------------------------------------

	local button = ctx.addButton("Recompenses", "🎁", "rewards_title", "pink", function()
		fenetres.toggle(window)
	end)
	local reminder = UI.dot(button)

	local function minutes(state: any): number
		return Missions.minutes(state) + (os.clock() - received) / 60
	end

	-- Ce qui change avec le temps : les cadeaux et les rappels
	local function refreshTime(state: any)
		local played = minutes(state)
		for i, gift in gifts do
			if i <= state.today.gifts then
				gift.open.set(ctx.tr("rewards_done"), "card")
			elseif i == state.today.gifts + 1 and played >= gift.minutes then
				gift.open.set(ctx.tr("rewards_claim"), "go")
			else
				gift.open.set(Format.time(math.max(0, math.ceil((gift.minutes - played) * 60))), "off")
			end
		end
		local _, streakReady = Cadeaux.streakDay(Config, state, state.day)
		local ready = {
			missions = Missions.waiting(Config, state),
			gifts = Cadeaux.giftReady(Config, state, played),
			streak = streakReady,
			codes = false,
		}
		local any = false
		for key, tab in tabs do
			tab.dot.Visible = ready[key]
			any = any or ready[key]
		end
		reminder.Visible = any
		ctx.remind("Recompenses", any)
	end

	ctx.onState(function(state)
		received = os.clock()
		show(shown)
		redeem.set(ctx.tr("codes_redeem"), "go")
		for kind, write in permanent do
			write(state, kind, Missions.current(Config, state, kind))
		end
		bonus(state, Config.Quests.allDone)
		dailyKinds = state.today.quests
		for i, write in daily do
			local kind = dailyKinds[i]
			write(state, kind, if kind then Missions.quest(Config, state, kind) else nil)
		end
		for i, gift in gifts do
			gift.fill(state, Config.Gifts[i].reward)
		end
		local current, ready = Cadeaux.streakDay(Config, state, state.day)
		for i, day in days do
			local taken = i < current or (i == current and not ready)
			day.title.Text = ctx.tr("streak_day", { i })
			UI.setEmoji(day.icon, if taken then "✅" else "🎁")
			day.card.BackgroundColor3 = if i == current and ready then UI.Tones.sel[1] else Color3.new(1, 1, 1)
			day.fill(state, Config.Streak.rewards[i])
		end
		claimDay.set(ctx.tr(if ready then "rewards_claim" else "streak_tomorrow"), if ready then "go" else "off")
		refreshTime(state)
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if ctx.state then
				refreshTime(ctx.state)
			end
		end
	end)

	-- Ce qui vient d'être donné
	ctx.onEvent("reward", function(got: any)
		local words = {}
		if got.money then
			table.insert(words, "+" .. Marche.money(got.money))
		end
		for _, n in got.seeds or {} do
			if n > 0 then
				table.insert(words, "🌱 +" .. n)
			end
		end
		if got.boost then
			table.insert(words, BOOST_ICONS[got.boost[1]] .. " ×" .. Config.Boosts[got.boost[1]].factor .. " " .. Format.time(got.boost[2]))
		end
		ctx.message(table.concat(words, "   "), "gift", "🎁")
	end)
end

return FenetreRecompenses
