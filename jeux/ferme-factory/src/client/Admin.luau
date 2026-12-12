-- Bouton du mode admin (argent illimité), affiché dans Studio seulement. Le serveur vérifie aussi.
local RunService = game:GetService("RunService")

local UI = require(script.Parent.Composants)

local Admin = {}

function Admin.start(ctx: any)
	if not RunService:IsStudio() then
		return
	end
	-- À droite du compteur d'argent
	local button, face = UI.bubbleButton({
		Name = "Admin",
		Position = UDim2.new(0.5, 142, 0, 6),
		Size = UDim2.fromOffset(120, 58),
		Parent = ctx.gui,
	}, UI.Colors.grey, 20, function()
		ctx.send("admin")
	end)
	-- Outil de développement, jamais vu par un joueur : texte non traduit
	UI.text({ Position = UDim2.fromOffset(8, 12), Size = UDim2.new(1, -16, 1, -24), Text = "ADMIN ∞", Parent = face })
	ctx.onState(function(state)
		UI.recolor(button, if state.admin then UI.Colors.green else UI.Colors.grey)
	end)
end

return Admin
