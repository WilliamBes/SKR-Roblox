-- Le bouton qui invite des amis : il ouvre la fenêtre d'invitation de Roblox, et porte une pastille
-- avec le bonus des amis présents.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Invitation = {}

local function percent(bonus: number): number
	return math.floor(bonus * 100 + 0.5)
end

-- Ouvre la fenêtre de Roblox. Renvoie false si le joueur ne peut pas inviter (âge, réglages, panne).
local function prompt(ctx: any): boolean
	local ok, allowed = pcall(function()
		return SocialService:CanSendGameInviteAsync(ctx.player)
	end)
	if not ok or not allowed then
		return false
	end
	local options = Instance.new("ExperienceInviteOptions")
	options.PromptMessage = ctx.tr("invite_prompt", { percent(Config.Friends.bonus) })
	return (pcall(function()
		SocialService:PromptGameInvite(ctx.player, options)
	end))
end

function Invitation.start(ctx: any)
	local asking = false -- Roblox met parfois un instant à répondre : un seul essai à la fois
	local button = ctx.addButton("Inviter", "amis", "ui_invite", UI.Colors.purple, function()
		if asking then
			return
		end
		asking = true
		ctx.fenetres.close()
		if not prompt(ctx) then
			ctx.message(ctx.tr("hint_noInvite"), "bad")
		end
		asking = false
	end)
	local badge = UI.make("Frame", {
		Name = "BonusAmis",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 6, 0, 4),
		Size = UDim2.fromOffset(58, 28),
		BackgroundColor3 = UI.Colors.green,
		Visible = false,
		ZIndex = 5,
		Parent = button,
	}, { UI.corner(14), UI.stroke(Color3.new(1, 1, 1), 2) })
	local label = UI.text({ Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 1, -6), Text = "", Parent = badge })
	ctx.onState(function(state)
		local bonus = percent(state.friendBonus - 1)
		badge.Visible = bonus > 0
		label.Text = "+" .. bonus .. "%"
	end)
end

return Invitation
