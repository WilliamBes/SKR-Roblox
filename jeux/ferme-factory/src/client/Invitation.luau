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
	local button = ctx.addButton("Inviter", "amis", "ui_invite", "purple", function()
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
	local badge = UI.pill({ Name = "BonusAmis", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 6, 0, 2), Size = UDim2.fromOffset(56, 25), Visible = false, ZIndex = 5, Parent = button }, "", "go")
	ctx.onState(function(state)
		local bonus = percent(state.friendBonus - 1)
		badge.frame.Visible = bonus > 0
		badge.set("+" .. bonus .. "%")
	end)
end

return Invitation
