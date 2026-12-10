-- Messages courts qui apparaissent sous l'argent, puis s'effacent.
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Composants)

local Messages = {}

local LIFE = 3.2 -- secondes à l'écran
local MAX = 3

function Messages.start(ctx: any)
	local column = UI.make("Frame", {
		Name = "Messages",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 78),
		Size = UDim2.fromOffset(520, 150),
		BackgroundTransparency = 1,
		ZIndex = 30,
		Parent = ctx.gui,
	}, { UI.make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
	local shown: { Frame } = {}
	local order = 0

	-- text : déjà traduit ; tone : "good", "bad" ou nil
	function ctx.message(text: string, tone: string?)
		order += 1
		local color = if tone == "good" then UI.Colors.green elseif tone == "bad" then UI.Colors.red else UI.Colors.chip
		local frame = UI.make("Frame", {
			Size = UDim2.fromOffset(500, 38),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.12,
			LayoutOrder = order,
			ZIndex = 30,
			Parent = column,
		}, { UI.corner(14), UI.stroke(UI.Colors.dark, 2) })
		UI.text({ Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -20, 1, -10), Text = text, ZIndex = 31, Parent = frame })
		local scale = UI.make("UIScale", { Scale = 0.6, Parent = frame })
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		table.insert(shown, frame)
		if #shown > MAX then
			(table.remove(shown, 1) :: Frame):Destroy()
		end
		task.delay(LIFE, function()
			local index = table.find(shown, frame)
			if index then
				table.remove(shown, index)
				frame:Destroy()
			end
		end)
	end

	ctx.onEvent("notify", function(key: string, args: { any }?, tone: string?)
		ctx.message(ctx.tr(key, args), tone)
	end)
end

return Messages
