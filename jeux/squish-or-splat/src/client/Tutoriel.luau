-- Le guide des nouveaux joueurs : une bulle et une main qui montre le bouton à toucher. Étapes : TutorialService.
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Composants)

local Tutoriel = {}

function Tutoriel.start(ctx: any)
	local bubble = UI.make("Frame", { Name = "Guide", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(500, 62), BackgroundTransparency = 1, Visible = false, ZIndex = 12, Parent = ctx.gui })
	local face = UI.surface(bubble, "sel", 20)
	local text = UI.text({ Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 1, -20), Max = 27, Tone = "sel", TextColor3 = Color3.new(1, 1, 1), Parent = face })
	ctx.phone.top(bubble)
	local hand = UI.make("Frame", { Name = "Main", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1, Visible = false, ZIndex = 60, Parent = ctx.gui })
	local inner = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60, Parent = hand })
	UI.icon(inner, "hand", UDim2.fromScale(0.5, 0.5), 66, 60)
	TweenService:Create(inner, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(0, 18) }):Play()

	local function shown(object: GuiObject): boolean
		local node: Instance? = object
		while node and node:IsA("GuiObject") do
			if not (node :: GuiObject).Visible then
				return false
			end
			node = node.Parent
		end
		return node ~= nil
	end

	-- Bouton à montrer à chaque étape
	local function target(state: any): GuiObject?
		local step = state.tutorial
		if step == 1 or step == 4 then
			return ctx.pressButton
		elseif step == 2 then
			return ctx.keepButton
		elseif step == 3 then
			return if shown(ctx.firstUpgrade) then ctx.firstUpgrade else ctx.upgradeButtons.power
		elseif step == 5 then
			return ctx.againButton
		elseif step == 9 then
			return if ctx.fenetres.any() then ctx.bagRoll else ctx.petsButton
		elseif step == 7 then
			return ctx.shopButton
		elseif step == 8 then
			local trial = ctx.trialButton
			return if trial and trial.Parent then trial else ctx.shopButton
		end
		return nil
	end

	task.spawn(function()
		while true do
			task.wait(0.1)
			local state = ctx.state
			if not state or not state.tutorial then
				continue
			end
			local step = state.tutorial
			local object = target(state)
			-- Sur téléphone, le bouton visé peut être rangé dans un panneau fermé : la main montre d'abord celui qui l'ouvre
			if object and ctx.smallScreen() and not shown(object) and not ctx.fenetres.any() then
				local aim = if step == 8 then ctx.shopButton else object
				object = if shown(aim) then aim else ctx.phone.door(aim)
			end
			local talking = step >= 1 and step ~= 6 and step ~= 10
			bubble.Visible = talking and not (ctx.fenetres.any() and step < 7)
			if talking then
				text.Text = ctx.tr("tuto_" .. step)
			end
			local visible = object ~= nil and shown(object)
			hand.Visible = visible
			if visible and object then
				local scale = ctx.scale.Scale
				local at = (object.AbsolutePosition - ctx.gui.AbsolutePosition + object.AbsoluteSize * Vector2.new(0.5, 0.72)) / scale
				hand.Position = UDim2.fromOffset(at.X, at.Y)
			end
		end
	end)
end

return Tutoriel
