-- Les invites à appuyer (« Remplir le seau », « Vendre »…) dans le style du jeu : un bouton flottant avec la
-- touche, une icône et le texte. Il se touche au doigt et se clique. Quand garder la touche fait autre chose (voir
-- server/Services/Appui), une étiquette le dit dessous, et se remplit pendant l'appui.
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.Composants)

local Invites = {}

local HEIGHT = 50
local HOLD = 32 -- hauteur de l'étiquette du dessous
local HOLD_GAP = 12
local WHITE = Color3.new(1, 1, 1)
local ICONS = {
	prompt_sell = "💰",
	prompt_seeds = "🌱",
	prompt_crop = "🌱",
	prompt_upgrade = "⭐",
	prompt_feed = "🌾",
	prompt_feed_mill = "🌾",
	prompt_feed_bakery = "🥣",
	prompt_feed_dairy = "🌽",
	prompt_feed_pastry = "🥚",
	prompt_fill = "seau",
	prompt_take = "📦",
	prompt_putback = "📦",
	prompt_topup = "📦",
	prompt_store = "📦",
	prompt_sit = "banc",
}

-- La touche à presser : lettre du clavier ou bouton de la manette. Rien au doigt. Renvoie sa largeur.
local function keyCap(parent: Frame, prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): number
	if input == Enum.ProximityPromptInputType.Touch then
		return 0
	end
	if input == Enum.ProximityPromptInputType.Gamepad then
		UI.make("ImageLabel", {
			Position = UDim2.new(0, 10, 0.5, -16),
			Size = UDim2.fromOffset(32, 32),
			BackgroundTransparency = 1,
			Image = UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode),
			ZIndex = 3,
			Parent = parent,
		})
		return 38
	end
	local cap = UI.make("Frame", { Position = UDim2.new(0, 10, 0.5, -16), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = UI.Tones.dark[2], ZIndex = 3, Parent = parent }, { UI.corner(10) })
	UI.text({ Position = UDim2.fromOffset(3, 5), Size = UDim2.new(1, -6, 1, -10), Max = 19, Text = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode), Parent = cap })
	return 38
end

-- Largeur d'un texte à cette taille, à peu près
local function wide(text: string, size: number): number
	return (utf8.len(text) or #text) * size * 0.55 + 10
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Invites.start(ctx: any)
	local holder = UI.make("ScreenGui", { Name = "Invites", ResetOnSpawn = false, Parent = ctx.player:WaitForChild("PlayerGui") })

	-- Assis sur un banc, aucune invite ne gêne la vue
	local function watch(character: Model)
		ProximityPromptService.Enabled = true
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid:GetPropertyChangedSignal("Sit"):Connect(function()
				ProximityPromptService.Enabled = not humanoid.Sit
			end)
		end
	end
	ctx.player.CharacterAdded:Connect(watch)
	if ctx.player.Character then
		task.spawn(watch, ctx.player.Character)
	end

	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
		local part = prompt.Parent
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom or not part then
			return
		end
		local gui = UI.make("BillboardGui", { Name = "Invite", Adornee = part, AlwaysOnTop = true, Active = true, ResetOnSpawn = false, Parent = holder })
		local root = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = gui })
		local scale = UI.make("UIScale", { Parent = root })
		local factor = math.clamp(ctx.scale.Scale, 0.75, 1.1)
		scale.Scale = factor
		local button: TextButton? = nil

		-- Presser ce bouton, c'est presser la touche
		local pressed = false
		local function release()
			if pressed then
				pressed = false
				prompt:InputHoldEnd()
			end
		end
		local function listen(target: TextButton)
			target.InputBegan:Connect(function(began)
				if isPress(began) and began.UserInputState ~= Enum.UserInputState.Change then
					pressed = true
					prompt:InputHoldBegin()
				end
			end)
			target.InputEnded:Connect(function(ended)
				if isPress(ended) then
					release()
				end
			end)
		end

		-- L'étiquette « Maintenir : … », sous le bouton
		local width = 0 -- du bouton
		local hold = UI.make("TextButton", {
			Name = "Maintenir",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			BackgroundColor3 = UI.Tones.dark[2],
			AutoButtonColor = false,
			Text = "",
			Parent = root,
		}, { UI.corner(HOLD / 2), UI.stroke(WHITE, 2) })
		local fill = UI.make("Frame", { Name = "Appui", Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.Tones.go[2], ZIndex = 2, Visible = false, Parent = hold }, { UI.corner(HOLD / 2) })
		local words = UI.text({ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 1, -12), Max = 16, Parent = hold })
		listen(hold)
		local function arrange()
			local key, value = prompt:GetAttribute("HoldKey"), prompt:GetAttribute("HoldValue")
			hold.Visible = key ~= nil
			local whole, height = width, HEIGHT
			if key then
				local action = ctx.tr(key)
				words.Text = ctx.tr("prompt_hold", { if value then action .. " · " .. value else action })
				hold.Size = UDim2.fromOffset(wide(words.Text, 16) + 20, HOLD)
				whole, height = math.max(width, hold.Size.X.Offset), HEIGHT + HOLD_GAP + HOLD
			end
			root.Size = UDim2.fromOffset(whole, height)
			gui.Size = UDim2.fromOffset(whole * factor + 12, height * factor + 16)
		end
		local filling: Tween? = nil
		local function progress(on: boolean)
			if filling then
				filling:Cancel()
			end
			fill.Size = UDim2.fromScale(0, 1)
			fill.Visible = on
			if on then
				filling = TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) });
				(filling :: Tween):Play()
			end
		end

		local function write()
			if button then
				release()
				button:Destroy()
			end
			local text = prompt.ActionText
			local made, face = UI.bubbleButton({ Name = "Bouton", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Parent = root }, "card", 16)
			button = made
			local left = 10 + keyCap(face, prompt, input)
			UI.emoji(face, prompt:GetAttribute("Icon") or ICONS[prompt:GetAttribute("TextKey")] or "✋", UDim2.new(0, left + 18, 0.5, 0), 34)
			UI.text({ Position = UDim2.fromOffset(left + 42, 13), Size = UDim2.fromOffset(wide(text, 19), 24), Max = 19, Text = text, Tone = "card", TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
			width = left + 42 + wide(text, 19) + 12
			made.Size = UDim2.fromOffset(width, HEIGHT)
			listen(made)
			arrange()
		end
		write()
		scale.Scale = factor * 0.6
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = factor }):Play()

		-- Sur un petit écran, les outils et le choix des graines cacheraient le bas de l'invite : elle reste juste au-dessus
		local function clear()
			local spot, seen = workspace.CurrentCamera:WorldToScreenPoint(part.Position)
			local tools = ctx.gui:FindFirstChild("Inventaire")
			local tall = gui.Size.Y.Offset -- AbsoluteSize a une image de retard quand l'invite change de hauteur
			local over = 0
			if seen and tools and tools.Visible then
				local top = tools.AbsolutePosition.Y
				for _, slot in tools:GetChildren() do
					if slot:IsA("GuiButton") and slot.Visible then
						top = math.min(top, slot.AbsolutePosition.Y)
					end
				end
				over = math.max(0, spot.Y + tall / 2 - top)
			end
			gui.SizeOffset = Vector2.new(0, over / tall)
		end
		clear()

		local links = {
			RunService.RenderStepped:Connect(clear),
			prompt:GetPropertyChangedSignal("ActionText"):Connect(write),
			prompt:GetAttributeChangedSignal("HoldKey"):Connect(arrange),
			prompt:GetAttributeChangedSignal("HoldValue"):Connect(arrange),
			prompt.PromptButtonHoldBegan:Connect(function()
				progress(true)
			end),
			prompt.PromptButtonHoldEnded:Connect(function()
				progress(false)
			end),
		}
		prompt.PromptHidden:Wait()
		release()
		for _, link in links do
			link:Disconnect()
		end
		gui:Destroy()
	end)
end

return Invites
