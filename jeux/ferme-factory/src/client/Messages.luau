-- Messages courts sous l'objectif, qui s'effacent seuls, grande annonce des montées de niveau, et
-- fenêtre des notifications : les derniers événements, pour ceux qu'on a ratés.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local Messages = {}

local LIFE = 3.2 -- secondes à l'écran
local BANNER_LIFE = 4
local MAX = 3
local TOP, TOP_WITH_GOAL = 14, 102 -- hauteur des messages, sans ou avec la carte d'objectif au-dessus
local ROW = 48 -- hauteur d'une ligne de la fenêtre
-- Types d'événements gardés dans les notifications, chacun avec sa couleur et son icône
local TYPES = {
	sale = { tone = "go", icon = "💰" },
	level = { tone = "sel", icon = "⭐" },
	upgrade = { tone = "info", icon = "🔨" },
	build = { tone = "purple", icon = "🔨" }, -- bâtiment construit, employé embauché
	goal = { tone = "orange", icon = "⭐" },
	gift = { tone = "mint", icon = "🌱" }, -- graines offertes
	friend = { tone = "pink", icon = "amis" },
}
-- Type de chaque message du serveur ; les autres passent à l'écran sans être gardés
local KINDS = {
	msg_sold = "sale",
	msg_starter = "gift",
	msg_rescue = "gift",
	msg_friend = "friend",
	tut_done = "goal",
	tut_allDone = "goal",
}
-- Messages de passage : réussite, refus
local PASSING = { good = "go", bad = "red" }

type Entry = { text: string, icon: string?, at: number, tone: string }

local function widthOf(text: string, icon: string?): number
	return math.clamp((utf8.len(text) or #text) * 10.5 + (if icon then 70 else 44), 180, 580)
end

-- Ligne colorée : icône facultative et texte. Sert à l'écran et dans la fenêtre.
local function line(props: any, text: string, tone: string, icon: string?): Frame
	props.BackgroundTransparency = 1
	local frame = UI.make("Frame", props)
	local face = UI.surface(frame, tone, 19, 3)
	if icon then
		UI.emoji(face, icon, UDim2.new(0, 26, 0.5, 0), 28)
	end
	local left = if icon then 46 else 18
	UI.text({ Position = UDim2.fromOffset(left, 6), Size = UDim2.new(1, -left - 18, 1, -12), Max = 18, RichText = true, Text = text, Tone = tone, Parent = face })
	return frame
end

local function pop(frame: GuiObject)
	local scale = UI.make("UIScale", { Scale = 0.6, Parent = frame })
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Messages.start(ctx: any)
	local fenetres = ctx.fenetres
	local column = UI.make("Frame", {
		Name = "Messages",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, TOP),
		Size = UDim2.fromOffset(600, 150),
		BackgroundTransparency = 1,
		ZIndex = 30,
		Parent = ctx.gui,
	}, { UI.make("UIListLayout", { Padding = UDim.new(0, 9), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
	-- La carte d'objectif prévient quand elle s'affiche ; y : le bas de la carte
	function ctx.messagesBelowGoal(shown: boolean, offset: number?)
		column.Position = UDim2.new(0.5, 0, 0, if shown then TOP_WITH_GOAL + (offset or 0) else TOP)
	end

	----------------------------------------------------------------------------------------------------
	-- Les derniers événements

	local entries: { Entry } = {} -- du plus récent au plus ancien
	local window = fenetres.create("Notifications", ctx.tr("notif_title"), "🔔", 580, 440, "sel")
	local list = Fenetres.scroll(window.face, UDim2.fromOffset(18, 14), UDim2.new(1, -30, 1, -28))
	local rows = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = list })
	local empty = UI.note({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -80, 0, 90), Max = 20, Text = ctx.tr("notif_empty"), Parent = window.face })

	-- À droite de l'argent
	local bell, bellFace = UI.bubbleButton({ Name = "Notifications", Position = UDim2.fromOffset(216, 12), Size = UDim2.fromOffset(48, 46), Parent = ctx.gui }, "card", 16, function()
		fenetres.toggle(window)
	end)
	UI.emoji(bellFace, "🔔", UDim2.fromScale(0.5, 0.5), 32)
	local dot = UI.dot(bell)

	local function age(at: number): string
		local minutes = (os.clock() - at) // 60
		if minutes < 1 then
			return ctx.tr("time_now")
		elseif minutes < 60 then
			return ctx.tr("time_min", { minutes })
		end
		return ctx.tr("time_hour", { minutes // 60 })
	end
	local function write()
		rows:ClearAllChildren()
		empty.Visible = #entries == 0
		list.CanvasSize = UDim2.fromOffset(0, #entries * ROW)
		for i, entry in entries do
			local y = (i - 1) * ROW + 3
			line({ Position = UDim2.fromOffset(3, y), Size = UDim2.new(1, -132, 0, 38), Parent = rows }, entry.text, entry.tone, entry.icon)
			UI.note({ Position = UDim2.new(1, -118, 0, y + 7), Size = UDim2.fromOffset(104, 24), Max = 16, TextXAlignment = Enum.TextXAlignment.Right, Text = age(entry.at), Parent = rows })
		end
	end
	local function remember(text: string, icon: string?, tone: string)
		table.insert(entries, 1, { text = text, icon = icon, at = os.clock(), tone = tone })
		entries[Config.Notifications + 1] = nil
		if fenetres.isOpen(window) then
			write()
		else
			dot.Visible = true
		end
	end
	window.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.frame.Visible then
			dot.Visible = false
			write()
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- À l'écran

	local shown: { Frame } = {}
	local order = 0

	-- text : déjà traduit ; kind : un des TYPES (gardé dans les notifications), "good", "bad" ou nil
	function ctx.message(text: string, kind: string?, icon: string?)
		local known = TYPES[kind or ""]
		local tone = if known then known.tone else PASSING[kind or ""] or "card"
		icon = icon or (known and known.icon)
		order += 1
		local frame = line({ Size = UDim2.fromOffset(widthOf(text, icon), 40), LayoutOrder = order, ZIndex = 30, Parent = column }, text, tone, icon)
		pop(frame)
		table.insert(shown, frame)
		if #shown > MAX then
			(table.remove(shown, 1) :: Frame):Destroy()
		end
		task.delay(LIFE, function()
			local index = table.find(shown, frame)
			if index then
				table.remove(shown, index)
				frame:Destroy()
			end
		end)
		if known then
			remember(text, icon, tone)
		end
	end

	-- Grande annonce dorée au milieu de l'écran (une montée de niveau)
	local banner: Frame? = nil
	function ctx.banner(icon: string, title: string, detail: string?)
		if banner then
			banner:Destroy()
		end
		local frame = UI.make("Frame", { Name = "Annonce", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(440, 92), BackgroundTransparency = 1, ZIndex = 29, Parent = ctx.gui })
		banner = frame
		local face = UI.surface(frame, "sel", 26)
		UI.emoji(face, icon, UDim2.new(0, 58, 0.5, 0), 62)
		UI.text({ Position = UDim2.fromOffset(102, if detail then 14 else 28), Size = UDim2.new(1, -124, 0, 34), Max = 27, Text = title, Tone = "sel", TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
		if detail then
			UI.note({ Position = UDim2.fromOffset(102, 52), Size = UDim2.new(1, -124, 0, 24), Max = 17, Text = detail, TextColor3 = UI.Tones.sel[4], TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
		end
		pop(frame)
		remember(title, icon, TYPES.level.tone)
		task.delay(BANNER_LIFE, function()
			if banner == frame then
				banner = nil
			end
			frame:Destroy()
		end)
	end

	ctx.onEvent("notify", function(key: string, args: { any }?, tone: string?)
		local words = if key == "msg_sold" and args then { UI.cash(args[1]) } else args
		ctx.message(ctx.tr(key, words), KINDS[key] or tone)
	end)
end

return Messages
