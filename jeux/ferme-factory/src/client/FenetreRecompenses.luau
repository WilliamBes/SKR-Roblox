-- Les récompenses, d'un bouton toujours à l'écran : quêtes du jour, cadeaux du temps de jeu, série quotidienne et codes,
-- un onglet chacun. Le serveur vérifie chaque demande ; l'écran calcule seulement ce qu'il faut montrer.
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cadeaux = require(ReplicatedStorage.Shared.Cadeaux)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Fenetres = require(script.Parent.Fenetres)
local LigneMission = require(script.Parent.LigneMission)
local UI = require(script.Parent.Composants)

local FenetreRecompenses = {}

local WIDTH, HEIGHT = 720, 440
local INNER = WIDTH - 44
local BOOST_ICONS = LigneMission.BOOST_ICONS
local TABS = {
	{ key = "missions", text = "rewards_missions" },
	{ key = "gifts", text = "rewards_gifts" },
	{ key = "streak", text = "rewards_streak" },
	{ key = "codes", text = "rewards_codes" },
}

-- Une page dessinée : de quoi l'accorder à un nouvel état, et à l'heure qui passe
type Page = { write: ((any) -> ())?, tick: ((any) -> ())? }

function FenetreRecompenses.start(ctx: any)
	local fenetres = ctx.fenetres
	local pages: { [string]: Page } = {} -- celles déjà dessinées
	local tabs: Fenetres.Tabs? = nil -- une fois la fenêtre dessinée

	-- Les minutes de jeu continuent entre deux états
	local function minutes(state: any): number
		return Missions.minutes(state) + (os.clock() - ctx.stateAt) / 60
	end

	----------------------------------------------------------------------------------------------------
	-- Missions : trois quêtes du jour. Les permanentes sont dans le menu Progression

	local function missions(page: Frame): Page
		local list = Fenetres.scroll(page, UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, -12))
		local function heading(key: string, y: number, width: number)
			UI.text({ Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(width, 24), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr(key), Parent = list })
		end
		heading("rewards_daily", 6, 270) -- à gauche des trois récompenses
		local bonus = LigneMission.pills(list, 124, function(i)
			return UDim2.new(1, -16 - i * 130, 0, 5) -- leur contour aussi doit tenir dans la liste
		end)
		local daily = {}
		local dailyKinds: { string } = {}
		for i = 1, Config.Quests.count do
			daily[i] = LigneMission.row(ctx, list, 38 + (i - 1) * LigneMission.HEIGHT, "Jour" .. i, function()
				if dailyKinds[i] then
					ctx.send("quest", dailyKinds[i])
				end
			end)
		end
		list.CanvasSize = UDim2.fromOffset(0, 38 + Config.Quests.count * LigneMission.HEIGHT)
		return {
			write = function(state)
				bonus(state, Config.Quests.allDone)
				dailyKinds = state.today.quests
				for i, write in daily do
					local kind = dailyKinds[i]
					write(state, kind, if kind then Missions.quest(Config, state, kind) else nil)
				end
			end,
		}
	end

	----------------------------------------------------------------------------------------------------
	-- Cadeaux : une carte par palier de temps de jeu

	local function presents(page: Frame): Page
		UI.note({ Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -48, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = ctx.tr("gifts_hint"), Parent = page })
		local gifts = {}
		local columns = 3
		local giftWidth = (INNER + 10) / columns
		for i, gift in Config.Gifts do
			local column, line = (i - 1) % columns, (i - 1) // columns
			local card = Fenetres.card(page, UDim2.fromOffset(22 + column * giftWidth, 32 + line * 134), UDim2.fromOffset(giftWidth - 10, 124))
			UI.emoji(card, "🎁", UDim2.fromOffset(40, 40), 50)
			local fill = LigneMission.pills(card, 124, function(n, total)
				return UDim2.fromOffset(78, 42 + (n - 1 - total / 2) * 29)
			end)
			local open = Fenetres.action(card, UDim2.new(0, 10, 1, -53), UDim2.new(1, -20, 0, 42), "off", function()
				ctx.send("gift")
			end, 17)
			open.button.Name = "Cadeau" .. i
			gifts[i] = { fill = fill, open = open, minutes = gift.minutes }
		end
		return {
			write = function(state)
				for i, gift in gifts do
					gift.fill(state, Config.Gifts[i].reward)
				end
			end,
			tick = function(state)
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
			end,
		}
	end

	----------------------------------------------------------------------------------------------------
	-- Série : sept jours, dont deux gros lots, en or

	local function streak(page: Frame): Page
		UI.note({ Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -48, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = ctx.tr("streak_hint"), Parent = page })
		local days = {}
		local dayWidth = (INNER + 8) / #Config.Streak.rewards
		for i in Config.Streak.rewards do
			local card = Fenetres.card(page, UDim2.fromOffset(22 + (i - 1) * dayWidth, 34), UDim2.fromOffset(dayWidth - 8, 208))
			local title = UI.text({ Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 0, 22), Max = 16, TextColor3 = UI.Colors.ink, Text = "", Parent = card })
			local big = Config.Streak.big[i]
			if big then
				UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Tones.coin[1], UI.Tones.coin[2]), Parent = card })
			end
			local icon = UI.emoji(card, "🎁", UDim2.new(0.5, 0, 0, 60), if big then 60 else 46)
			local fill = LigneMission.pills(card, dayWidth - 14, function(n)
				return UDim2.fromOffset(3, 94 + (n - 1) * 28)
			end)
			days[i] = { card = card, title = title, icon = icon, fill = fill }
		end
		local claimDay = Fenetres.action(page, UDim2.new(0.5, -130, 0, 249), UDim2.fromOffset(260, 46), "go", function()
			ctx.send("streak")
		end, 22)
		claimDay.button.Name = "PrendreJour"

		-- Rappel du lendemain : Roblox demande lui-même l'accord du joueur. Proposé seulement s'il peut encore dire oui.
		if Config.Reminders.templates.streak ~= "" then
			local ask = Fenetres.action(page, UDim2.new(1, -188, 0, 251), UDim2.fromOffset(166, 42), "card", function()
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
		return {
			write = function(state)
				local current, ready = Cadeaux.streakDay(Config, state, state.day)
				for i, day in days do
					local taken = i < current or (i == current and not ready)
					day.title.Text = ctx.tr("streak_day", { i })
					UI.setEmoji(day.icon, if taken then "✅" else "🎁")
					local now = i == current and ready
					day.card.BackgroundColor3 = if now and not Config.Streak.big[i] then UI.Tones.sel[1] else Color3.new(1, 1, 1)
					local edge = day.card:FindFirstChildOfClass("UIStroke") :: UIStroke
					edge.Color, edge.Thickness = if now then UI.Tones.go[2] else UI.Colors.line, if now then 4 else 2
					day.fill(state, Config.Streak.rewards[i])
				end
				claimDay.set(ctx.tr(if ready then "rewards_claim" else "streak_tomorrow"), if ready then "go" else "off")
			end,
		}
	end

	----------------------------------------------------------------------------------------------------
	-- Codes

	local function codes(page: Frame): Page
		UI.note({ Position = UDim2.fromOffset(24, 30), Size = UDim2.new(1, -48, 0, 26), Max = 18, TextColor3 = UI.Colors.ink, Text = ctx.tr("codes_hint"), Parent = page })
		local field = Fenetres.card(page, UDim2.new(0.5, -200, 0, 76), UDim2.fromOffset(400, 60))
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
		local redeem = Fenetres.action(page, UDim2.new(0.5, -110, 0, 156), UDim2.fromOffset(220, 54), "go", function()
			if box.Text ~= "" then
				ctx.send("code", string.sub(box.Text, 1, Config.CodeLength))
				box.Text = ""
			end
		end, 22)
		redeem.button.Name = "ValiderCode"
		return {
			write = function()
				redeem.set(ctx.tr("codes_redeem"), "go")
			end,
		}
	end

	----------------------------------------------------------------------------------------------------

	-- Ce que le joueur peut prendre, onglet par onglet
	local function ready(state: any): { [string]: boolean }
		local _, day = Cadeaux.streakDay(Config, state, state.day)
		return {
			missions = Missions.questWaiting(Config, state),
			gifts = Cadeaux.giftReady(Config, state, minutes(state)),
			streak = day,
			codes = false,
		}
	end
	local function clock(state: any)
		for _, page in pages do
			if page.tick then
				page.tick(state)
			end
		end
		if tabs then
			for key, on in ready(state) do
				tabs.dots[key].Visible = on
			end
		end
	end

	local DRAW: { [string]: (Frame) -> Page } = { missions = missions, gifts = presents, streak = streak, codes = codes }
	local window = fenetres.lazy("Recompenses", "rewards_title", "🎁", WIDTH, HEIGHT, "pink", function(built: Fenetres.Window)
		local list: { Fenetres.Tab } = {}
		for _, tab in TABS do
			table.insert(list, {
				key = tab.key,
				text = tab.text,
				draw = function(frame: Frame)
					local page = DRAW[tab.key](frame)
					pages[tab.key] = page
					if page.write and ctx.state then
						page.write(ctx.state)
						clock(ctx.state)
					end
				end,
			})
		end
		tabs = Fenetres.tabs(ctx, built, "pink", list)
		return function(state: any)
			for _, page in pages do
				if page.write then
					page.write(state)
				end
			end
			clock(state)
		end
	end)
	local button = ctx.addMain("Recompenses", "🎁", "rewards_title", "pink", function()
		fenetres.toggle(window)
		-- La pastille rouge l'a appelé : il tombe sur ce qu'il peut prendre
		if tabs and fenetres.isOpen(window) and ctx.state then
			local waiting = ready(ctx.state)
			for _, tab in TABS do
				if waiting[tab.key] then
					tabs.show(tab.key)
					break
				end
			end
		end
	end)

	-- Quelque chose attend le joueur : le bouton porte une pastille rouge et scintille un peu
	local reminder = UI.dot(button)
	local twinkle = UI.twinkle(button, 18)
	local function remind(state: any)
		local any = false
		for _, on in ready(state) do
			any = any or on
		end
		reminder.Visible = any
		twinkle(any)
	end
	ctx.onState(remind)
	task.spawn(function()
		while true do
			task.wait(1)
			if ctx.state then
				remind(ctx.state)
				if window.frame.Visible then
					clock(ctx.state)
				end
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
