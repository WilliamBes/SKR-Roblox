-- Le menu Réglages : volume des sons, langue du jeu et façon de conduire.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fenetres = require(script.Parent.Fenetres)
local T = require(ReplicatedStorage.Shared.T)
local UI = require(script.Parent.Composants)

local FenetreReglages = {}

local WIDTH, HEIGHT = 640, 440
local ROW = 54
local LEFT = 220 -- début des commandes, à droite des noms
local ICONS = { master = "🔊", music = "🎵", effects = "🔔" }

function FenetreReglages.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.create("Reglages", ctx.tr("ui_settings"), WIDTH, HEIGHT, UI.Colors.blue)
	local face = window.face
	local function name(icon: string, key: string, y: number)
		UI.emoji(face, icon, UDim2.fromOffset(42, y + 21), 30)
		UI.text({ Position = UDim2.fromOffset(68, y + 5), Size = UDim2.fromOffset(LEFT - 84, 32), Text = ctx.tr(key), TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
	end

	-- Sons
	local rows: { [string]: { slider: any, percent: TextLabel } } = {}
	for i, channel in Config.AudioChannels do
		local y = 40 + (i - 1) * ROW
		name(ICONS[channel], "set_" .. channel, y)
		local percent = UI.text({ Position = UDim2.fromOffset(WIDTH - 96, y + 6), Size = UDim2.fromOffset(76, 30), Text = "", Parent = face })
		local slider = UI.slider(face, UDim2.fromOffset(LEFT, y), UDim2.fromOffset(WIDTH - LEFT - 116, 42), 1, UI.Colors.green, function(value)
			percent.Text = math.floor(value * 100 + 0.5) .. "%"
			ctx.setSetting(channel, value, true)
		end, function(value)
			ctx.setSetting(channel, math.floor(value * 100 + 0.5) / 100)
		end)
		slider.frame.Name = "Curseur_" .. channel
		rows[channel] = { slider = slider, percent = percent }
	end

	-- Langue : une flèche de chaque côté de son nom
	local languageY = 40 + #Config.AudioChannels * ROW + 8
	name("🌍", "set_language", languageY)
	local languageName = UI.text({ Position = UDim2.fromOffset(LEFT + 70, languageY + 5), Size = UDim2.fromOffset(WIDTH - LEFT - 160, 34), Text = "", Parent = face })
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
	for _, side in { { "LanguePrecedente", "<", LEFT, -1 }, { "LangueSuivante", ">", WIDTH - 80, 1 } } do
		local arrow = Fenetres.action(face, UDim2.fromOffset(side[3] :: number, languageY), UDim2.fromOffset(60, 44), UI.Colors.blue, function()
			turn(side[4] :: number)
		end)
		arrow.button.Name = side[1] :: string
		arrow.set(side[2] :: string, UI.Colors.blue)
	end

	-- Conduite : un bouton par façon de faire, et ce qu'elle change
	local steeringY = languageY + ROW + 8
	name("🚲", "set_steering", steeringY)
	local choices: { [string]: Fenetres.Action } = {}
	local half = (WIDTH - LEFT - 20) / #Config.Steerings
	for i, steering in Config.Steerings do
		local choice = Fenetres.action(face, UDim2.fromOffset(LEFT + (i - 1) * half, steeringY), UDim2.fromOffset(half - 10, 48), UI.Colors.grey, function()
			ctx.setSetting("steering", steering)
		end)
		choice.button.Name = "Conduite_" .. steering
		choices[steering] = choice
	end
	local info = UI.text({ Position = UDim2.fromOffset(24, steeringY + 64), Size = UDim2.new(1, -48, 0, 54), Text = "", TextWrapped = true, TextColor3 = UI.Colors.cream, Parent = face })
	UI.make("UITextSizeConstraint", { MaxTextSize = 24, Parent = info })

	ctx.onSettings(function(settings)
		for channel, row in rows do
			row.slider.set(settings[channel])
			row.percent.Text = math.floor(settings[channel] * 100 + 0.5) .. "%"
		end
		languageName.Text = Config.Languages[current()].name
		for steering, choice in choices do
			choice.set(ctx.tr("steer_" .. steering), if steering == settings.steering then UI.Colors.green else UI.Colors.grey)
		end
		info.Text = ctx.tr("steer_" .. settings.steering .. "_info")
	end)

	ctx.addButton("Reglages", "⚙️", "ui_settings", UI.Colors.grey, function()
		fenetres.toggle(window)
	end)
end

return FenetreReglages
