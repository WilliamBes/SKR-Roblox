-- Petits messages en haut de l'écran, sous l'objectif, qui s'effacent seuls ; annonce des montées de
-- niveau, au même endroit ; et fenêtre des notifications : les derniers événements, pour ceux qu'on a ratés.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local Messages = {}

local LIFE = 3.2 -- secondes à l'écran
local BANNER_LIFE = 4
local MAX = 2 -- messages à la fois, sans compter l'annonce ; un seul sur téléphone
local TOP, TOP_WITH_GOAL = 8, 94 -- hauteur des messages, sans ou avec la carte d'objectif au-dessus
local HEIGHT, HEIGHT_LONG = 30, 46 -- hauteur d'un message sur une ligne, sur deux lignes
local WIDTH_MAX = 480
local READABLE = 0.82 -- échelle minimale des messages : en dessous, le texte serait illisible sur téléphone
local ROW = 48 -- hauteur d'une ligne de la fenêtre
-- Types d'événements gardés dans les notifications, chacun avec sa couleur et son icône
local TYPES = {
	sale = { tone = "go", icon = "💰" },
	level = { tone = "sel", icon = "⭐" },
	upgrade = { tone = "info", icon = "🔨" },
	build = { tone = "purple", icon = "🔨" }, -- bâtiment construit, employé embauché
	goal = { tone = "orange", icon = "⭐" },
	golden = { tone = "sel", icon = "gerbes" }, -- récolte dorée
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
-- La météo du serveur (voir server/Services/WeatherService)
local SKIES = {
	rain = { icon = "🌧️", tone = "info" },
	sun = { icon = "soleil", tone = "orange" },
}
-- Messages de passage : réussite, refus
local PASSING = { good = "go", bad = "red" }

type Entry = { text: string, icon: string?, at: number, tone: string }

-- Nombre de lettres affichées, sans les balises de couleur
local function letters(text: string): number
	local plain = string.gsub(text, "<[^>]+>", "")
	return utf8.len(plain) or #plain
end

-- Taille d'un message : un texte trop long passe sur deux lignes
local function sizeOf(text: string, icon: string?): UDim2
	local width = letters(text) * 6.6 + (if icon then 54 else 32)
	return UDim2.fromOffset(math.clamp(width, 120, WIDTH_MAX), if width > WIDTH_MAX then HEIGHT_LONG else HEIGHT)
end

-- Ligne colorée : icône facultative et texte. Sert dans la fenêtre et, en petit, à l'écran.
local function line(props: any, text: string, tone: string, icon: string?, small: boolean?): Frame
	props.BackgroundTransparency = 1
	local frame = UI.make("Frame", props)
	local face = UI.surface(frame, tone, if small then 15 else 19, if small then 2 else 3)
	if icon then
		UI.emoji(face, icon, UDim2.new(0, if small then 20 else 26, 0.5, 0), if small then 21 else 28)
	end
	local margin = if small then 13 else 18
	local left = if not icon then margin elseif small then 35 else 46
	local top = if small then 5 else 6
	UI.text({ Position = UDim2.fromOffset(left, top), Size = UDim2.new(1, -left - margin, 1, -top * 2), Max = if small then 15 else 18, RichText = true, Text = text, Tone = tone, Parent = face })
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
		Size = UDim2.fromOffset(WIDTH_MAX, 150),
		BackgroundTransparency = 1,
		ZIndex = 30,
		Parent = ctx.gui,
	}, { UI.make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
	-- Sur téléphone, l'interface est réduite de moitié : les messages le sont moins, pour rester lisibles
	local zoom = UI.make("UIScale", { Parent = column })
	local function rescale()
		zoom.Scale = math.max(1, READABLE / ctx.scale.Scale)
	end
	ctx.scale:GetPropertyChangedSignal("Scale"):Connect(rescale)
	rescale()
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
		local frame = line({ Size = sizeOf(text, icon), LayoutOrder = order, ZIndex = 30, Parent = column }, text, tone, icon, true)
		pop(frame)
		table.insert(shown, frame)
		if #shown > (if zoom.Scale > 1 then 1 else MAX) then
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

	-- Annonce au-dessus des messages : un titre, et une ligne d'explication
	local banner: Frame? = nil
	local function announce(icon: string, title: string, detail: string?, tone: string)
		if banner then
			banner:Destroy()
		end
		local width = math.max(letters(title) * 8.3, if detail then letters(detail) * 6.7 else 0)
		local frame = UI.make("Frame", {
			Name = "Annonce",
			Size = UDim2.fromOffset(math.clamp(width + 84, 200, WIDTH_MAX), if detail then 60 else 46),
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			ZIndex = 30,
			Parent = column,
		})
		banner = frame
		local face = UI.surface(frame, tone, 20, 3)
		UI.emoji(face, icon, UDim2.new(0, 34, 0.5, 0), if detail then 44 else 34)
		UI.text({ Position = UDim2.fromOffset(64, 7), Size = UDim2.new(1, -80, 0, if detail then 26 else 32), Max = 20, Text = title, Tone = tone, TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
		if detail then
			UI.note({ Position = UDim2.fromOffset(64, 33), Size = UDim2.new(1, -80, 0, 19), Max = 14, Text = detail, TextColor3 = UI.Tones[tone][4], TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
		end
		pop(frame)
		task.delay(BANNER_LIFE, function()
			if banner == frame then
				banner = nil
			end
			frame:Destroy()
		end)
	end

	-- Annonce dorée, gardée dans les notifications : une montée de niveau, un véhicule acheté
	function ctx.banner(icon: string, title: string, detail: string?)
		announce(icon, title, detail, TYPES.level.tone)
		remember(title, icon, TYPES.level.tone)
	end

	-- La pluie ou le grand soleil commence. Toucher son étiquette (voir Boosts) redonne l'explication
	function ctx.showWeather(kind: string): (string, string)
		local title, text = ctx.tr("weather_" .. kind), ctx.tr("weather_" .. kind .. "_text", { Config.Sun.pace })
		announce(SKIES[kind].icon, title, text, SKIES[kind].tone)
		return title, text
	end
	ctx.onEvent("weather", function(kind: string)
		local title, text = ctx.showWeather(kind)
		remember(title .. " " .. text, SKIES[kind].icon, SKIES[kind].tone)
	end)

	ctx.onEvent("harvest", function(_, _, golden: number?)
		if golden then
			ctx.message(ctx.tr("msg_golden", { golden }), "golden")
		end
	end)

	ctx.onEvent("notify", function(key: string, args: { any }?, tone: string?)
		local words = if key == "msg_sold" and args then { UI.cash(args[1]) } else args
		ctx.message(ctx.tr(key, words), KINDS[key] or tone)
	end)
end

return Messages
