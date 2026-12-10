-- Réglages : volume de chaque son (onglet Audio), activation de chaque pass possédé et remise à zéro de la progression
-- (onglet Jeu, avec deux confirmations), puis historique des versions (onglet Nouveautés).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Changelog = require(ReplicatedStorage.Shared.Changelog)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreReglages = {}

local WIDTH, HEIGHT = 620, 440 -- trois onglets de 190 px
local RED = Color3.fromRGB(230, 60, 75)
local ROW = 58
local NOTE_SIZE = 22

-- Onglet Nouveautés : une version par bloc, la plus récente en haut, avec ses notes rangées par rubrique
-- (notes en anglais, voir Changelog.luau)
local function buildNews(page: Frame)
	local scroll = Fenetres.scroll(page, UDim2.fromOffset(14, 8), UDim2.new(1, -28, 1, -16), Enum.ScrollingDirection.Y)
	local textWidth = WIDTH - 28 - 24 - 12
	local y = 0
	local function heading(text: string, height: number, color: Color3)
		local label = UI.text({
			Position = UDim2.fromOffset(6, y),
			Size = UDim2.new(1, -24, 0, height),
			Text = text,
			TextColor3 = color,
			Parent = scroll,
		})
		label.TextXAlignment = Enum.TextXAlignment.Left
		y += height + 4
	end
	for _, entry in Changelog.entries do
		heading("v" .. entry.version .. "  ·  " .. entry.date, 34, UI.Colors.cash)
		for _, section in Changelog.sections do
			local notes: { string }? = (entry :: any)[section.key]
			if notes and #notes > 0 then
				heading(section.title, 24, UI.Colors.green)
				for _, note in notes do
					local text = "• " .. note
					local height = TextService:GetTextSize(text, NOTE_SIZE, Enum.Font.FredokaOne, Vector2.new(textWidth, 1000)).Y + 6
					local label = UI.text({ Position = UDim2.fromOffset(6, y), Size = UDim2.new(1, -24, 0, height), Text = text, TextWrapped = true, Parent = scroll })
					label.TextScaled = false
					label.TextSize = NOTE_SIZE
					label.TextXAlignment = Enum.TextXAlignment.Left
					label.TextYAlignment = Enum.TextYAlignment.Top
					y += height + 2
				end
				y += 6
			end
		end
		y += 14
	end
	scroll.CanvasSize = UDim2.fromOffset(0, y)
end

-- send(action, valeur) : « setVolume », « setPass », « requestReset » ou « confirmReset », vérifiés par le serveur
-- onVolume(clé, valeur) : appliqué tout de suite aux sons du joueur, pendant le glissement
function FenetreReglages.new(fenetres, tr: (string, { any }?) -> string, send: (string, any?, any?) -> (), onVolume: (string, number) -> ())
	local window = fenetres.create(tr("ui_settings"), WIDTH, HEIGHT, UI.Colors.blue)
	local audioPage = Fenetres.page(window.face)
	local gamePage = Fenetres.page(window.face)
	local newsPage = Fenetres.page(window.face)
	buildNews(newsPage)

	-- Remise à zéro : un panneau par étape, posé par-dessus l'onglet Jeu
	local confirm = UI.make("Frame", {
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.new(1, 0, 1, -90),
		BackgroundColor3 = UI.Colors.panel,
		Visible = false,
		ZIndex = 8,
		Parent = window.face,
	})
	local confirmText = UI.text({
		Position = UDim2.fromOffset(24, 10),
		Size = UDim2.new(1, -48, 0, 170),
		Text = "",
		TextWrapped = true,
		ZIndex = 9,
		Parent = confirm,
	})
	UI.make("UITextSizeConstraint", { MaxTextSize = 26, Parent = confirmText })
	local step = 0
	local function closeConfirm()
		step = 0
		confirm.Visible = false
	end
	local cancel = Fenetres.action(confirm, UDim2.new(0, 24, 1, -90), UDim2.new(0.5, -32, 0, 60), UI.Colors.green, closeConfirm)
	cancel.button.ZIndex = 9
	cancel.button.Name = "ResetAnnuler"
	cancel.set(tr("ui_cancel"), UI.Colors.green)
	local proceed: Fenetres.Action
	proceed = Fenetres.action(confirm, UDim2.new(0.5, 8, 1, -90), UDim2.new(0.5, -32, 0, 60), RED, function()
		if step == 1 then
			step = 2
			send("requestReset")
			confirmText.Text = tr("ui_reset_warn2")
			confirmText.TextColor3 = RED
			-- La seconde étape change le texte du bouton, pour qu’on ne valide pas d’un geste réflexe
			proceed.set(tr("ui_reset_final"), RED)
		elseif step == 2 then
			send("confirmReset")
			closeConfirm()
		end
	end)
	proceed.button.ZIndex = 9
	proceed.button.Name = "ResetContinuer"

	-- Onglet Audio : un curseur par famille de sons
	local percents: { [string]: TextLabel } = {}
	local sliders: { [string]: { set: (number) -> () } } = {}
	for i, key in Config.AudioChannels do
		local y = 14 + (i - 1) * ROW
		UI.text({ Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(200, 40), Text = tr("ui_vol_" .. key), Parent = audioPage })
		local percent = UI.text({ Position = UDim2.fromOffset(WIDTH - 90, y), Size = UDim2.fromOffset(70, 40), Text = "100%", Parent = audioPage })
		percents[key] = percent
		local slider = UI.slider(audioPage, UDim2.fromOffset(240, y), UDim2.fromOffset(WIDTH - 350, 40), 1, UI.Colors.green, function(value)
			percent.Text = math.floor(value * 100 + 0.5) .. "%"
			onVolume(key, value)
		end, function(value)
			send("setVolume", key, math.floor(value * 100 + 0.5) / 100)
		end)
		slider.frame.Name = "Curseur_" .. key
		sliders[key] = slider
	end

	-- Onglet Jeu : une ligne par pass possédé, avec son bouton ON / OFF, puis la remise à zéro
	local passRows: { [string]: { label: TextLabel, toggle: Fenetres.Action, on: boolean } } = {}
	for _, key in Config.GamePassOrder do
		local label = UI.text({
			Position = UDim2.fromOffset(20, 14),
			Size = UDim2.new(1, -250, 0, 50),
			Text = tr("pass_" .. key),
			TextWrapped = true,
			Visible = false,
			Parent = gamePage,
		})
		local toggle = Fenetres.action(gamePage, UDim2.new(1, -200, 0, 12), UDim2.fromOffset(180, 50), UI.Colors.green, function()
			send("setPass", key, not passRows[key].on)
		end)
		toggle.button.Name = "BasculePass_" .. key
		toggle.button.Visible = false
		passRows[key] = { label = label, toggle = toggle, on = false }
	end

	local reset = Fenetres.action(gamePage, UDim2.new(0.5, -170, 1, -90), UDim2.fromOffset(340, 60), RED, function()
		step = 1
		confirmText.Text = tr("ui_reset_warn1")
		confirmText.TextColor3 = Color3.new(1, 1, 1)
		proceed.set(tr("ui_reset_continue"), UI.Colors.orange)
		confirm.Visible = true
	end)
	reset.button.Name = "ResetProgression"
	reset.set(tr("ui_reset"), RED)

	Fenetres.tabs(window.face, { tr("ui_tab_audio"), tr("ui_tab_game"), tr("ui_tab_news") }, { audioPage, gamePage, newsPage }, closeConfirm)
	window.frame:GetPropertyChangedSignal("Visible"):Connect(closeConfirm)

	local volumesLoaded = false
	return {
		window = window,
		refresh = function(state)
			-- Les volumes ne se chargent qu'une fois : le joueur les règle lui-même ensuite
			if not volumesLoaded and state.volumes then
				volumesLoaded = true
				for key, slider in sliders do
					local value = state.volumes[key] or 1
					slider.set(value)
					percents[key].Text = math.floor(value * 100 + 0.5) .. "%"
					onVolume(key, value)
				end
			end
			-- Seuls les passes possédés ont une ligne, rangées de haut en bas dans l'ordre de la boutique
			local passes = state.passes or {}
			local off = state.passesOff or {}
			local y = 14
			for _, key in Config.GamePassOrder do
				local row = passRows[key]
				local owned = passes[key] == true
				row.label.Visible = owned
				row.toggle.button.Visible = owned
				row.on = off[key] ~= true
				row.toggle.set(if row.on then tr("ui_on") else tr("ui_off"), if row.on then UI.Colors.green else UI.Colors.grey)
				if owned then
					row.label.Position = UDim2.fromOffset(20, y)
					row.toggle.button.Position = UDim2.new(1, -200, 0, y - 2)
					y += ROW
				end
			end
		end,
	}
end

return FenetreReglages
