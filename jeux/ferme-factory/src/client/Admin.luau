-- Bouton du mode admin (argent illimité), affiché dans Studio seulement. Le serveur vérifie aussi.
local RunService = game:GetService("RunService")

local UI = require(script.Parent.Composants)

local Admin = {}

function Admin.start(ctx: any)
	if not RunService:IsStudio() then
		return
	end
	-- À droite de l'argent et des notifications
	local button, face = UI.bubbleButton({
		Name = "Admin",
		Position = UDim2.fromOffset(276, 18),
		Size = UDim2.fromOffset(110, 34),
		Parent = ctx.gui,
	}, "off", 12, function()
		ctx.send("admin")
	end)
	-- Outil de développement, jamais vu par un joueur : texte non traduit
	UI.text({ Position = UDim2.fromOffset(8, 7), Size = UDim2.new(1, -16, 1, -14), Text = "ADMIN ∞", Tone = "off", Parent = face })
	ctx.onState(function(state)
		UI.recolor(button, if state.admin then "go" else "off")
	end)
end

return Admin
