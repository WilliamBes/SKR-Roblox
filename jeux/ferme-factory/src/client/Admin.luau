-- Bouton du mode admin (argent illimité), affiché dans Studio seulement. Le serveur vérifie aussi.
local RunService = game:GetService("RunService")

local UI = require(script.Parent.Composants)

local Admin = {}

function Admin.start(ctx: any)
	if not RunService:IsStudio() then
		return
	end
	-- Sous les trois boutons de gauche : en haut, la mission du tutoriel le cacherait
	local button, face = UI.bubbleButton({
		Name = "Admin",
		Position = UDim2.new(0, 14, 0.46, 149),
		Size = UDim2.fromOffset(84, 32),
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
