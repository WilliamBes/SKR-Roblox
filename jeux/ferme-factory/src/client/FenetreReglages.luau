-- Le menu Réglages, en deux blocs : le son (quatre volumes) et le jeu (langue et conduite, expliquée).
-- La langue se change par les flèches, ou en touchant son nom : la liste des quinze langues s'ouvre.
-- Le bouton des nouveautés n'est là qu'à partir de la première version mise en ligne.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Changelog = require(ReplicatedStorage.Shared.Changelog)
local Config = require(ReplicatedStorage.Shared.Config)
local Fenetres = require(script.Parent.Fenetres)
local T = require(ReplicatedStorage.Shared.T)
local UI = require(script.Parent.Composants)

local FenetreReglages = {}

local WIDTH, HEIGHT = 748, 470
local BLOCK = 345
local COLUMNS = 3 -- de la liste des langues
local ICONS = { master = "🔊", music = "🎵", effects = "🔔", ambience = "🌳" }
local STEERING_ICONS = { camera = "👷", vehicle = "🚲" }
local NOTE_SIZE = 18

-- Les versions mises en ligne, la plus récente en haut, avec leurs notes rangées par rubrique (en anglais, voir Changelog)
local function writeNews(scroll: ScrollingFrame, width: number)
	local y = 0
	local function heading(text: string, height: number)
		UI.text({ Position = UDim2.fromOffset(6, y), Size = UDim2.fromOffset(width, height), Max = height - 4, Text = text, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = scroll })
		y += height + 6
		scroll.CanvasSize = UDim2.fromOffset(0, y)
	end
	for _, entry in Changelog.entries do
		heading("v" .. entry.version .. " · " .. entry.date, 32)
		for _, section in Changelog.sections do
			local notes: { string } = entry[section.key] or {}
			if #notes > 0 then
				heading(section.title, 25)
			end
			for _, note in notes do
				local label = UI.note({ Position = UDim2.fromOffset(12, y), Text = "• " .. note, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
				label.TextScaled = false
				label.TextSize = NOTE_SIZE
				local ask = Instance.new("GetTextBoundsParams")
				ask.Text, ask.Font, ask.Size, ask.Width = label.Text, label.FontFace, NOTE_SIZE, width - 20 -- un peu moins large : jamais une ligne coupée
				label.Size = UDim2.fromOffset(width - 12, TextService:GetTextBoundsAsync(ask).Y + 4)
				label.Parent = scroll
				y += label.Size.Y.Offset + 4
			end
		end
		y += 14
	end
	scroll.CanvasSize = UDim2.fromOffset(0, y)
end

local function draw(window: Fenetres.Window, ctx: any): ()
	local function block(x: number, key: string): Frame
		local card = Fenetres.card(window.face, UDim2.fromOffset(x, 18), UDim2.new(0, BLOCK, 1, -40))
		UI.text({ Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -36, 0, 26), Max = 21, Text = ctx.tr(key), TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		return card
	end
	local function name(card: Frame, icon: string, key: string, y: number, width: number)
		UI.emoji(card, icon, UDim2.fromOffset(33, y + 13), 28)
		UI.text({ Position = UDim2.fromOffset(56, y), Size = UDim2.fromOffset(width, 26), Max = 17, Text = ctx.tr(key), TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
	end

	----------------------------------------------------------------------------------------------------
	-- Son

	local sound = block(22, "set_sound")
	local rows: { [string]: { slider: any, percent: TextLabel } } = {}
	for i, channel in Config.AudioChannels do
		local y = 48 + (i - 1) * 76
		name(sound, ICONS[channel], "set_" .. channel, y, 180)
		local percent = UI.note({ Position = UDim2.new(1, -88, 0, y + 2), Size = UDim2.fromOffset(70, 22), Max = 17, TextXAlignment = Enum.TextXAlignment.Right, Parent = sound })
		-- La musique laisse au bout de son curseur la place d'un bouton : morceau suivant
		local room = if channel == "music" then 62 else 0
		local slider = UI.slider(sound, UDim2.fromOffset(34, y + 28), UDim2.new(1, -68 - room, 0, 38), 1, "go", function(value)
			percent.Text = math.floor(value * 100 + 0.5) .. "%"
			ctx.setSetting(channel, value, true)
		end, function(value)
			ctx.setSetting(channel, math.floor(value * 100 + 0.5) / 100)
		end)
		slider.frame.Name = "Curseur_" .. channel
		if channel == "music" then
			Fenetres.sign(sound, "MorceauSuivant", "skip", UDim2.new(1, -68, 0, y + 28), UDim2.fromOffset(50, 42), function()
				ctx.nextTrack()
			end)
		end
		rows[channel] = { slider = slider, percent = percent }
	end

	----------------------------------------------------------------------------------------------------
	-- Jeu : la langue, une flèche de chaque côté de son nom

	local play = block(22 + BLOCK + 14, "set_game")
	name(play, "🌍", "set_language", 48, 180)
	local openLanguages: () -> ()
	local languageName = Fenetres.action(play, UDim2.fromOffset(74, 80), UDim2.new(1, -148, 0, 42), "card", function()
		openLanguages()
	end, 21)
	languageName.button.Name = "LangueChoisie"
	local function current(): number
		local code = T:resolve(ctx.locale())
		for i, language in Config.Languages do
			if language.code == code then
				return i
			end
		end
		return 1
	end
	local function turn(step: number)
		local count = #Config.Languages
		ctx.setSetting("language", Config.Languages[(current() - 1 + step) % count + 1].code)
	end
	Fenetres.sign(play, "LanguePrecedente", "left", UDim2.fromOffset(18, 80), UDim2.fromOffset(50, 42), function()
		turn(-1)
	end)
	Fenetres.sign(play, "LangueSuivante", "right", UDim2.new(1, -68, 0, 80), UDim2.fromOffset(50, 42), function()
		turn(1)
	end)

	-- Conduite : un bouton par façon de faire, avec ce qu'elle change
	name(play, "🚲", "set_steering", 142, 220)
	local choices: { [string]: { button: TextButton, info: TextLabel } } = {}
	local half = (BLOCK - 36 + 10) / #Config.Steerings
	for i, steering in Config.Steerings do
		local button, face = UI.bubbleButton({ Name = "Conduite_" .. steering, Position = UDim2.fromOffset(18 + (i - 1) * half, 178), Size = UDim2.fromOffset(half - 10, 108), ZIndex = 3, Parent = play }, "card", 16, function()
			ctx.setSetting("steering", steering)
		end)
		UI.emoji(face, STEERING_ICONS[steering], UDim2.new(0.5, 0, 0, 26), 36)
		UI.text({ Position = UDim2.fromOffset(6, 47), Size = UDim2.new(1, -12, 0, 23), Max = 18, Text = ctx.tr("steer_" .. steering), Tone = "card", Parent = face })
		local info = UI.note({ Position = UDim2.fromOffset(6, 71), Size = UDim2.new(1, -12, 0, 32), Max = 14, Text = ctx.tr("steer_" .. steering .. "_info"), Parent = face })
		choices[steering] = { button = button, info = info }
	end

	-- Un écran posé par-dessus les deux blocs. Un peu rentré : son fond ne dépasse pas des coins arrondis de la fenêtre.
	local function cover(title: string): Frame
		return UI.make("Frame", { Name = title, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 1, -6), BackgroundColor3 = UI.Colors.cream, Active = true, Visible = false, ZIndex = 10, Parent = window.face }, { UI.corner(18) })
	end

	-- Toutes les langues d'un coup, chacune écrite dans sa langue
	local list = cover("Langues")
	UI.text({ Position = UDim2.fromOffset(40, 12), Size = UDim2.new(1, -80, 0, 30), Max = 24, Text = ctx.tr("set_language"), TextColor3 = UI.Colors.ink, Parent = list })
	local lines = math.ceil(#Config.Languages / COLUMNS)
	local languages: { [string]: Fenetres.Action } = {}
	for i, language in Config.Languages do
		local column, line = (i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS)
		languages[language.code] = Fenetres.action(
			list,
			UDim2.new(column / COLUMNS, 14 - column * 4, line / lines, 52 - line * 52 / lines),
			UDim2.new(1 / COLUMNS, -20, 1 / lines, -52 / lines - 10),
			"card",
			function()
				ctx.setSetting("language", language.code)
				list.Visible = false
			end,
			21
		)
	end
	function openLanguages()
		for i, language in Config.Languages do
			languages[language.code].set(language.name, if i == current() then "go" else "card")
		end
		list.Visible = true
	end

	----------------------------------------------------------------------------------------------------
	-- Remise à zéro : deux écrans de confirmation d'affilée. Le serveur refuse si la seconde demande
	-- n'a pas suivi la première (voir Session).

	local overlay = cover("Confirmation")
	local question = UI.text({ Position = UDim2.fromOffset(40, 40), Size = UDim2.new(1, -80, 0, 44), Max = 32, TextColor3 = UI.Colors.ink, Parent = overlay })
	local warning = UI.note({ Position = UDim2.fromOffset(60, 100), Size = UDim2.new(1, -120, 0, 80), Max = 22, Parent = overlay })
	local step = 0
	local labels: () -> ()
	local function ask(stage: number)
		step = stage
		overlay.Visible = true
		question.Text = ctx.tr(if stage == 1 then "reset_q1" else "reset_q2")
		warning.Text = ctx.tr(if stage == 1 then "reset_t1" else "reset_t2")
		if stage == 2 then
			ctx.send("resetAsk") -- le délai du serveur court à partir de ce second écran
		end
		labels()
	end
	local function leave()
		step = 0
		overlay.Visible = false
	end
	local cancel = Fenetres.action(overlay, UDim2.new(0.5, -270, 1, -110), UDim2.fromOffset(250, 62), "card", leave, 22)
	local confirm = Fenetres.action(overlay, UDim2.new(0.5, 20, 1, -110), UDim2.fromOffset(250, 62), "red", function()
		if step == 1 then
			ask(2)
			return
		end
		ctx.send("resetConfirm")
		leave()
		ctx.fenetres.close()
	end, 22)
	function labels()
		cancel.set(ctx.tr("reset_cancel"), "card")
		confirm.set(ctx.tr(if step == 2 then "reset_yes" else "reset_next"), "red")
	end

	----------------------------------------------------------------------------------------------------
	-- Nouveautés de chaque version

	local news = cover("Nouveautes")
	local scroll = Fenetres.scroll(news, UDim2.fromOffset(22, 12), UDim2.new(1, -40, 1, -84))
	local back = Fenetres.action(news, UDim2.new(0.5, -90, 1, -64), UDim2.fromOffset(180, 50), "info", function()
		news.Visible = false
	end, 21)
	local written = false
	local function openNews()
		news.Visible = true
		if not written then
			written = true
			writeNews(scroll, WIDTH - 80)
		end
	end
	window.onClose = function()
		leave()
		list.Visible = false
		news.Visible = false
	end

	-- En bas du bloc : les nouveautés s'il y en a, et la remise à zéro
	local published = #Changelog.entries > 0
	local newsButton = Fenetres.action(play, UDim2.fromOffset(18, 304), UDim2.new(0.5, -23, 0, 50), "info", openNews, 19)
	newsButton.button.Name = "OuvrirNouveautes"
	newsButton.button.Visible = published
	local resetButton = Fenetres.action(
		play,
		if published then UDim2.new(0.5, 5, 0, 304) else UDim2.fromOffset(18, 304),
		if published then UDim2.new(0.5, -23, 0, 50) else UDim2.new(1, -36, 0, 50),
		"red",
		function()
			ask(1)
		end,
		19
	)

	ctx.onSettings(function(settings)
		back.set(ctx.tr("ui_ok"), "info")
		newsButton.set(ctx.tr("set_news"), "info")
		resetButton.set(ctx.tr("set_reset"), "red")
		for channel, row in rows do
			row.slider.set(settings[channel])
			row.percent.Text = math.floor(settings[channel] * 100 + 0.5) .. "%"
		end
		languageName.set(Config.Languages[current()].name, "card")
		for steering, choice in choices do
			local on = steering == settings.steering
			UI.recolor(choice.button, if on then "go" else "card")
			choice.info.TextColor3 = if on then Color3.new(1, 1, 1) else UI.Colors.soft
		end
	end)
end

function FenetreReglages.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.lazy("Reglages", "ui_settings", "⚙️", WIDTH, HEIGHT, "info", draw)
	ctx.addButton("Reglages", "⚙️", "ui_settings", "card", function()
		fenetres.toggle(window)
	end)
end

return FenetreReglages
