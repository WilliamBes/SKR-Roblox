-- Le bouton qui invite des amis : il ouvre la fenêtre d'invitation de Roblox.
local SocialService = game:GetService("SocialService")

local UI = require(script.Parent.Composants)

local Invitation = {}

-- Ouvre la fenêtre de Roblox. Renvoie false si le joueur ne peut pas inviter (âge, réglages, panne).
local function prompt(ctx: any): boolean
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

function Invitation.start(ctx: any)
	local asking = false -- Roblox met parfois un instant à répondre : un seul essai à la fois
	ctx.addButton("Inviter", "amis", "ui_invite", UI.Colors.purple, function()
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
end

return Invitation
