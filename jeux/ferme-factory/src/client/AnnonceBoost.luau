-- Un joueur offre un boost à tout le serveur : une petite carte en haut de l'écran le met à l'honneur, avec son portrait, et la
-- discussion en garde la trace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local AnnonceBoost = {}

local WIDTH, HEIGHT = 440, 62
local LIFE = 6 -- secondes à l'écran
local LEAVE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local CONFETTI = { "pink", "info", "go", "orange", "purple" }
local PIECES = 16

-- Des confettis partent de la carte et retombent
local function burst(card: Frame)
	for i = 1, PIECES do
		local side = if i % 2 == 0 then 0 else 1
		local piece = UI.make("Frame", {
			Name = "Confetti",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(side, 0, 0.5, 0),
			Size = UDim2.fromOffset(9, 6),
			Rotation = i * 47,
			BackgroundColor3 = UI.Tones[CONFETTI[i % #CONFETTI + 1]][2],
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = card,
		}, { UI.corner(2) })
		local away = (if side == 0 then -1 else 1) * (14 + i * 53 % 60)
		local fall = TweenInfo.new(0.9 + i % 5 * 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(piece, fall, { Position = UDim2.new(side, away, 0.5, i * 37 % 90 - 30), Rotation = i * 47 + 260, BackgroundTransparency = 1 }):Play()
	end
end

function AnnonceBoost.start(ctx: any)
	local column = ctx.gui:WaitForChild("Messages")
	ctx.onEvent("serverBoost", function(kind: string, userId: number, name: string)
		local boost = Config.ServerBoosts[kind]
		if not boost then
			return
		end
		local title = ctx.tr("msg_serverBoost", { name, ctx.tr("server_" .. kind) })
		local card = UI.make("Frame", { Name = "Merci", Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundTransparency = 1, LayoutOrder = -1, ZIndex = 30, Parent = column })
		local face = UI.surface(card, "sel", 22)
		local portrait = UI.make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 34, 0.5, 0),
			Size = UDim2.fromOffset(48, 48),
			BackgroundColor3 = UI.Colors.cream,
			Image = `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`,
			ZIndex = 3,
			Parent = face,
		}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), UI.stroke(Color3.new(1, 1, 1), 3) })
		UI.emoji(portrait, "❤️", UDim2.fromScale(0.94, 0.9), 22, 5)
		UI.text({ Position = UDim2.fromOffset(68, 4), Size = UDim2.new(1, -132, 0, 37), Max = 18, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = title, Tone = "sel", Parent = face })
		UI.note({ Position = UDim2.fromOffset(69, 41), Size = UDim2.new(1, -132, 0, 16), Max = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Tones.sel[4], Text = ctx.tr("msg_serverBoost_text", { ctx.tr("long_minutes", { boost.seconds / 60 }) }), Parent = face })
		UI.emoji(face, boost.icon, UDim2.new(1, -34, 0.5, 0), 46)
		local scale = UI.make("UIScale", { Scale = 0.6, Parent = card })
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		burst(card)
		task.delay(LIFE, function()
			TweenService:Create(scale, LEAVE, { Scale = 0 }):Play()
			task.wait(LEAVE.Time)
			card:Destroy()
		end)
		-- La discussion peut être coupée pour ce joueur : l'annonce suffit alors
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general and general:IsA("TextChannel") then
			general:DisplaySystemMessage(`<font color="#ffd65a">{title}</font>`)
		end
	end)
end

return AnnonceBoost
