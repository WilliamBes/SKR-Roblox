-- Les boosts en cours, sous l'argent : une étiquette chacun, avec le temps qui reste.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local UI = require(script.Parent.Composants)

local Boosts = {}

local ICONS = { xp = "⭐", production = "⚡" }

function Boosts.start(ctx: any)
	local received = os.clock()
	local pills: { UI.Pill } = {}
	for i = 1, #Config.BoostOrder do
		pills[i] = UI.pill({ Name = "Boost" .. i, Position = UDim2.fromOffset(16 + (i - 1) * 132, 64), Size = UDim2.fromOffset(124, 28), Max = 16, Visible = false, ZIndex = 5, Parent = ctx.gui }, "", "purple")
	end
	local function write()
		local state = ctx.state
		if not state then
			return
		end
		local shown = 0
		for _, kind in Config.BoostOrder do
			local left = (state.boosts[kind] or 0) - (os.clock() - received)
			if left > 0 then
				shown += 1
				pills[shown].set(ICONS[kind] .. " ×" .. Config.Boosts[kind].factor .. "  " .. Format.time(math.ceil(left)))
			end
		end
		for i, pill in pills do
			pill.frame.Visible = i <= shown
		end
	end
	ctx.onState(function()
		received = os.clock()
		write()
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			write()
		end
	end)
end

return Boosts
