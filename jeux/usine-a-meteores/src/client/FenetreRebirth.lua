-- Confirmation du rebirth : ce qu'on perd, ce qu'on gagne, puis un bouton pour valider.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreRebirth = {}

local WIDTH = 520
local CARD = (WIDTH - 30) / 2

function FenetreRebirth.new(fenetres, tr: (string, { any }?) -> string, onConfirm: () -> ())
	local window = fenetres.create("Rebirth", WIDTH, 340, UI.Colors.purple)

	local function column(x: number, title: string, color: Color3): TextLabel
		local card = Fenetres.card(window.face, UDim2.fromOffset(x, 46), UDim2.fromOffset(CARD, 168))
		UI.text({ Position = UDim2.fromOffset(8, 10), Size = UDim2.new(1, -16, 0, 32), Text = title, TextColor3 = color, Parent = card })
		local body = UI.text({
			Position = UDim2.fromOffset(12, 52),
			Size = UDim2.new(1, -24, 1, -62),
			Text = "",
			TextWrapped = true,
			Parent = card,
		})
		UI.make("UITextSizeConstraint", { MaxTextSize = 26, Parent = body })
		return body
	end

	local lose = column(10, tr("ui_rebirth_lose"), Color3.fromRGB(255, 140, 150))
	lose.Text = tr("ui_rebirth_lose_list")
	local gain = column(20 + CARD, tr("ui_rebirth_gain"), Color3.fromRGB(150, 255, 170))

	UI.text({ Position = UDim2.fromOffset(16, 224), Size = UDim2.new(1, -32, 0, 26), Text = tr("ui_rebirth_keep"), Parent = window.face })

	local ready = false
	local confirm = Fenetres.action(window.face, UDim2.new(0, 20, 1, -74), UDim2.new(1, -40, 0, 56), UI.Colors.grey, function()
		-- Le serveur revérifie l'argent ; ici on évite seulement une fermeture inutile
		if ready then
			onConfirm()
			fenetres.close()
		end
	end)
	confirm.button.Name = "Confirmer"

	return {
		window = window,
		refresh = function(state)
			local lines = {
				tr("ui_rebirth_gain_mult", {
					tostring(Config.rebirthMultiplier(state.rebirths)),
					tostring(Config.rebirthMultiplier(state.rebirths + 1)),
				}),
			}
			local worldAfter = Config.worldIndex(state.rebirths + 1)
			if worldAfter ~= Config.worldIndex(state.rebirths) then
				table.insert(lines, tr("ui_rebirth_gain_world", { tr("world_" .. Config.Worlds[worldAfter].key) }))
			end
			gain.Text = table.concat(lines, "\n")

			local cost = Config.rebirthCost(state.rebirths)
			ready = state.cash >= cost
			if ready then
				confirm.set(tr("ui_rebirth_confirm"), UI.Colors.green)
			else
				confirm.set(tr("ui_rebirth_need", { Format.number(cost) }), UI.Colors.grey)
			end
		end,
	}
end

return FenetreRebirth
