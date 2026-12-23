-- Réglages : musique, sons, secousses, langue, et les nouveautés du jeu. Bouton d'invitation d'amis.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Changelog = require(ReplicatedStorage.Shared.Changelog)
local Config = require(ReplicatedStorage.Shared.Config)
local Liens = require(ReplicatedStorage.Commun.Liens)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local Reglages = {}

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

function Reglages.start(ctx: any)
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

	local window = ctx.fenetres.create("Reglages", ctx.tr("ui_settings"), "gear", 700, 500, "info")
	local switches = {}
	for i, key in { "music", "effects", "shake" } do
		local card = Fenetres.card(window.face, UDim2.fromOffset(18, 14 + (i - 1) * 62), UDim2.fromOffset(320, 54))
		local label = UI.text({ Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(180, 30), Max = 22, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		local switch = Fenetres.action(card, UDim2.fromOffset(216, 7), UDim2.fromOffset(92, 38), "go", function()
			ctx.setSetting(key, not ctx.settings[key])
		end, 20)
		switches[key] = { label = label, switch = switch }
	end
	local langs = Fenetres.scroll(window.face, UDim2.fromOffset(18, 206), UDim2.fromOffset(326, 216))
	local languages = {}
	for i, language in Config.Languages do
		languages[language[1]] = Fenetres.action(langs, UDim2.fromOffset((i - 1) % 2 * 156 + 2, (i - 1) // 2 * 48 + 3), UDim2.fromOffset(148, 40), "card", function()
			ctx.setSetting("language", language[1])
		end, 18)
		languages[language[1]].set(language[2], "card")
	end
	langs.CanvasSize = UDim2.fromOffset(0, math.ceil(#Config.Languages / 2) * 48 + 6)

	local news = Fenetres.scroll(window.face, UDim2.fromOffset(356, 14), UDim2.fromOffset(330, 356))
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
			for _, note in entry[section.key] or {} do
				line("• " .. note, 38, 14)
			end
		end
	end
	news.CanvasSize = UDim2.fromOffset(0, y)
	-- Roblox n'ouvre pas de lien : le champ permet de le copier
	if Liens.discord ~= "" then
		UI.make("TextBox", { Position = UDim2.fromOffset(362, 380), Size = UDim2.fromOffset(318, 40), BackgroundColor3 = UI.Tones.card[2], Text = Liens.discord, ClearTextOnFocus = false, TextEditable = false, TextSize = 17, Font = Enum.Font.LuckiestGuy, TextColor3 = UI.Colors.ink, ZIndex = 3, Parent = window.face }, { UI.corner(12), UI.stroke(UI.Colors.line, 2) })
	end

	ctx.addButton("Reglages", "gear", "ui_settings", "card", function()
		ctx.fenetres.toggle(window)
	end)
	ctx.onSettings(function(settings)
		for key, row in switches do
			row.label.Text = ctx.tr("set_" .. key)
			row.switch.set(ctx.tr(if settings[key] then "ui_on" else "ui_off"), if settings[key] then "go" else "off")
		end
		local current = settings.language
		for code, button in languages do
			UI.recolor(button.button, if code == current then "sel" else "card")
		end
	end)
end

return Reglages
