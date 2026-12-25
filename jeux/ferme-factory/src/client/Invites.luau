-- Les invites à appuyer (« Remplir le seau », « Vendre »…) dans le style du jeu : un bouton flottant avec la
-- touche, une icône et le texte. Il se touche au doigt et se clique.
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.Composants)

local Invites = {}

local HEIGHT = 50
local ICONS = {
	prompt_sell = "💰",
	prompt_seeds = "🌱",
	prompt_upgrade = "⭐",
	prompt_feed = "🌾",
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
		local button: TextButton? = nil

		local function write()
			if button then
				button:Destroy()
			end
			local factor = math.clamp(ctx.scale.Scale, 0.75, 1.1)
			local text = prompt.ActionText
			local made, face = UI.bubbleButton({ Name = "Bouton", Size = UDim2.fromScale(1, 1), Parent = root }, "card", 16)
			button = made
			local left = 10 + keyCap(face, prompt, input)
			UI.emoji(face, prompt:GetAttribute("Icon") or ICONS[prompt:GetAttribute("TextKey")] or "✋", UDim2.new(0, left + 18, 0.5, 0), 34)
			local words = (utf8.len(text) or #text) * 10.5 + 10
			UI.text({ Position = UDim2.fromOffset(left + 42, 13), Size = UDim2.fromOffset(words, 24), Max = 19, Text = text, Tone = "card", TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
			local width = left + 42 + words + 12
			root.Size = UDim2.fromOffset(width, HEIGHT)
			gui.Size = UDim2.fromOffset(width * factor + 12, HEIGHT * factor + 16)
			scale.Scale = factor
			made.MouseButton1Down:Connect(function()
				prompt:InputHoldBegin()
			end)
			made.MouseButton1Up:Connect(function()
				prompt:InputHoldEnd()
			end)
		end
		write()
		local final = scale.Scale
		scale.Scale = final * 0.6
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = final }):Play()

		local changed = prompt:GetPropertyChangedSignal("ActionText"):Connect(write)
		prompt.PromptHidden:Wait()
		changed:Disconnect()
		gui:Destroy()
	end)
end

return Invites
