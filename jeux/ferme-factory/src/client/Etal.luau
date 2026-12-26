-- Au-dessus de l'étal d'une ferme : ce que chaque vente vient de rapporter, ou qu'il n'a rien à vendre (voir
-- server/Services/StallService).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Flottant = require(script.Parent.Flottant)
local Panneaux = require(script.Parent.Panneaux)
local UI = require(script.Parent.Composants)

local Etal = {}

local WIDTH = 230

function Etal.start(ctx: any)
	Panneaux.watch("Etal", function(top)
		if not top:IsA("BasePart") or top:FindFirstChild("Gain") then
			return
		end
		local label = Flottant.new(top, "Gain", WIDTH, 34, 0, Config.Stall.drawDistance)
		local text = UI.text({ Size = UDim2.fromScale(1, 1), Max = 24, Parent = label.root })
		local turn = 0
		local function write()
			turn += 1
			local mine = turn
			local gain = top:GetAttribute("Gain") or 0
			text.Text = if gain > 0 then "+" .. Marche.money(gain) else ctx.tr("stall_empty")
			UI.paint(text, if gain > 0 then UI.Colors.cash else Color3.new(1, 1, 1), UI.Colors.outline)
			label.hide(false)
			if gain > 0 then
				task.delay(Config.Stall.show, function()
					if mine == turn then
						label.hide(true)
					end
				end)
			end
		end
		top:GetAttributeChangedSignal("Vente"):Connect(write)
		write()
		top.Destroying:Once(ctx.onLanguage(write))
	end)
end

return Etal
