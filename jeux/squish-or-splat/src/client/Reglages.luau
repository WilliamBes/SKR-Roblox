-- Réglages : volumes, secousses, slime, langue, remise à zéro, et les nouveautés du jeu et l'envoi d'un avis. Bouton d'invitation d'amis.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Changelog = require(ReplicatedStorage.Shared.Changelog)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local Reglages = {}

-- Son joué quand on relâche un curseur, pour juger le volume. La musique s'entend déjà.
local SAMPLES = { press = "slam", rewards = "good", clicks = "select" }
local THINK = 3 -- secondes avant de pouvoir toucher « tout effacer »

-- Ouvre la fenêtre d'invitation de Roblox. Renvoie false si le joueur ne peut pas inviter.
local function invite(ctx: any): boolean
	local ok, allowed = pcall(function()
		return SocialService:CanSendGameInviteAsync(ctx.player)
	end)
	if not ok or not allowed then
		return false
	end
	local options = Instance.new("ExperienceInviteOptions")
	options.PromptMessage = ctx.tr("invite_prompt")
	return (pcall(function()
		SocialService:PromptGameInvite(ctx.player, options)
	end))
end

-- Ouvre la fenêtre d'avis de Roblox (envoyé au créateur). Renvoie false si Roblox la refuse.
local function feedback(): boolean
	return (pcall(function()
		SocialService:PromptFeedbackSubmissionAsync({ FeedbackType = Enum.FeedbackType.Feedback })
	end))
end

-- La remise à zéro : ce qui part et ce qui reste, puis une deuxième confirmation, aux boutons inversés et un peu retardée
local function buildReset(ctx: any): () -> ()
	local window = ctx.fenetres.create("RemiseAZeroFenetre", ctx.tr("reset_title"), "question", 540, 330, "red")
	local text = UI.note({ Position = UDim2.fromOffset(26, 18), Size = UDim2.fromOffset(488, 130), Max = 21, TextWrapped = true, TextColor3 = UI.Colors.ink, Parent = window.face })
	local step, run = 1, 0
	local draw: () -> ()
	local ready = false
	local go = Fenetres.action(window.face, UDim2.fromOffset(278, 170), UDim2.fromOffset(236, 64), "red", function()
		if step == 1 then
			step = 2
			draw()
		elseif ready then
			ctx.fenetres.close()
			ctx.send("reset", true)
		end
	end, 26)
	go.button.Name = "Continuer"
	local cancel = Fenetres.action(window.face, UDim2.fromOffset(26, 170), UDim2.fromOffset(236, 64), "go", function()
		ctx.fenetres.close()
	end, 26)
	cancel.button.Name = "Annuler"
	function draw()
		run += 1
		local mine = run
		local last = step == 2
		text.Text = ctx.tr(if last then "reset_last" else "reset_note")
		cancel.set(ctx.tr("ui_cancel"), "go")
		go.button.Position = UDim2.fromOffset(if last then 26 else 278, 170)
		cancel.button.Position = UDim2.fromOffset(if last then 278 else 26, 170)
		ready = false
		if not last then
			go.set(ctx.tr("reset_next"), "red")
			return
		end
		for left = THINK, 1, -1 do
			go.set(ctx.tr("reset_go") .. " (" .. left .. ")", "off")
			task.wait(1)
			if run ~= mine or not window.frame.Visible then
				return
			end
		end
		ready = true
		go.set(ctx.tr("reset_go"), "red")
	end
	return function()
		step = 1
		ctx.fenetres.open(window)
		draw()
	end
end

function Reglages.start(ctx: any)
	local openReset = buildReset(ctx)
	local asking = false
	ctx.addButton("Inviter", "letter", "ui_invite", "go", function()
		if asking then
			return
		end
		asking = true
		ctx.fenetres.close()
		if not invite(ctx) then
			ctx.message(ctx.tr("hint_noInvite"), "bad")
		end
		asking = false
	end)

	local window = ctx.fenetres.create("Reglages", ctx.tr("ui_settings"), "gear", 740, 580, "info")
	-- Un volume par famille de sons
	local volumes = {}
	for i, key in Config.SoundChannels do
		local card = Fenetres.card(window.face, UDim2.fromOffset(18, 12 + (i - 1) * 50), UDim2.fromOffset(340, 44))
		local label = UI.text({ Position = UDim2.fromOffset(12, 9), Size = UDim2.fromOffset(112, 26), Max = 20, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local value = UI.text({ Position = UDim2.fromOffset(282, 10), Size = UDim2.fromOffset(52, 24), Max = 17, TextColor3 = UI.Colors.soft, Parent = card })
		local slider = UI.slider(card, UDim2.fromOffset(142, 4), UDim2.fromOffset(122, 36), 1, "info", function(volume)
			ctx.setSetting(key, volume, true)
		end, function(volume)
			ctx.setSetting(key, volume)
			if SAMPLES[key] then
				ctx.sound(SAMPLES[key])
			end
		end)
		slider.frame.Name = "Volume_" .. key
		volumes[key] = { label = label, value = value, slider = slider }
	end
	local shakeCard = Fenetres.card(window.face, UDim2.fromOffset(18, 212), UDim2.fromOffset(340, 48))
	local shakeLabel = UI.text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(220, 28), Max = 20, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = shakeCard })
	local shake = Fenetres.action(shakeCard, UDim2.fromOffset(242, 5), UDim2.fromOffset(90, 36), "go", function()
		ctx.setSetting("shake", not ctx.settings.shake)
	end, 20)
	shake.button.Name = "Secousses"
	local slimeCard = Fenetres.card(window.face, UDim2.fromOffset(18, 266), UDim2.fromOffset(340, 48))
	local slimeLabel = UI.text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(220, 28), Max = 20, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = slimeCard })
	local slime = Fenetres.action(slimeCard, UDim2.fromOffset(242, 5), UDim2.fromOffset(90, 36), "go", function()
		ctx.setSetting("slime", not ctx.settings.slime)
	end, 20)
	slime.button.Name = "Slime"
	local reset = Fenetres.action(window.face, UDim2.fromOffset(18, 458), UDim2.fromOffset(340, 44), "red", openReset, 21)
	reset.button.Name = "RemiseAZero"
	local langs = Fenetres.scroll(window.face, UDim2.fromOffset(18, 322), UDim2.fromOffset(340, 128))
	local languages = {}
	for i, language in Config.Languages do
		languages[language[1]] = Fenetres.action(langs, UDim2.fromOffset((i - 1) % 2 * 156 + 2, (i - 1) // 2 * 48 + 3), UDim2.fromOffset(148, 40), "card", function()
			ctx.setSetting("language", language[1])
		end, 18)
		languages[language[1]].set(language[2], "card")
	end
	langs.CanvasSize = UDim2.fromOffset(0, math.ceil(#Config.Languages / 2) * 48 + 6)

	local news = Fenetres.scroll(window.face, UDim2.fromOffset(376, 14), UDim2.fromOffset(346, 394))
	local y = 4
	local function line(text: string, height: number, size: number, title: boolean?)
		local props = { Position = UDim2.fromOffset(6, y), Size = UDim2.fromOffset(306, height), Max = size, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.ink, Text = text, Parent = news }
		if title then
			UI.text(props)
		else
			UI.note(props)
		end
		y += height + 4
	end
	for _, entry in Changelog.entries do
		line("v" .. entry.version, 28, 22, true)
		for _, section in Changelog.sections do
			local notes: { string } = entry[section.key] or {}
			if #notes > 0 then
				line(section.title, 22, 17, true)
			end
			for _, note in notes do
				line("• " .. note, 38, 14)
			end
		end
	end
	news.CanvasSize = UDim2.fromOffset(0, y)
	-- Roblox interdit d'écrire un lien (Discord…) dans le jeu : on renvoie vers la page du jeu
	local community = UI.note({ Position = UDim2.fromOffset(382, 414), Size = UDim2.fromOffset(334, 40), Max = 15, TextWrapped = true, TextColor3 = UI.Colors.soft, Parent = window.face })
	local sending = false
	local send = Fenetres.action(window.face, UDim2.fromOffset(382, 458), UDim2.fromOffset(334, 44), "go", function()
		if sending then
			return
		end
		sending = true
		ctx.fenetres.close()
		if not feedback() then
			ctx.message(ctx.tr("hint_noFeedback"), "bad")
		end
		sending = false
	end, 21)
	send.button.Name = "Avis"

	ctx.addButton("Reglages", "gear", "ui_settings", "card", function()
		ctx.fenetres.toggle(window)
	end)
	ctx.onSettings(function(settings)
		for key, row in volumes do
			row.label.Text = ctx.tr("set_" .. key)
			row.value.Text = math.floor(settings[key] * 100 + 0.5) .. "%"
			row.slider.set(settings[key])
		end
		shakeLabel.Text = ctx.tr("set_shake")
		shake.set(ctx.tr(if settings.shake then "ui_on" else "ui_off"), if settings.shake then "go" else "off")
		slimeLabel.Text = ctx.tr("set_slime")
		slime.set(ctx.tr(if settings.slime then "ui_on" else "ui_off"), if settings.slime then "go" else "off")
		reset.set(ctx.tr("reset_button"), "red")
		send.set(ctx.tr("ui_feedback"), "go")
		community.Text = ctx.tr("community_links")
		local current = settings.language
		for code, button in languages do
			UI.recolor(button.button, if code == current then "sel" else "card")
		end
	end)
end

return Reglages
