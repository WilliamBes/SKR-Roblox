-- Barre de vie au-dessus du météore géant. Le serveur compte les coups : ici, seulement l'affichage.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local UI = require(script.Parent.Composants)

local BarreGeant = {}

local WIDTH, HEIGHT = 340, 112

-- scale : même réduction que le reste de l'interface sur petit écran
function BarreGeant.bind(meteor: Instance, title: string, scale: number, onHit: () -> ())
	if not meteor:IsA("BasePart") then
		return
	end
	local billboard = UI.make("BillboardGui", {
		Size = UDim2.fromOffset(WIDTH * scale, HEIGHT * scale),
		StudsOffset = Vector3.new(0, Config.Giant.size * 0.8, 0),
		AlwaysOnTop = true,
		Adornee = meteor,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = meteor,
	})
	local root = UI.make("Frame", { Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundTransparency = 1, Parent = billboard }, {
		UI.make("UIScale", { Scale = scale }),
	})

	local banner = UI.make("Frame", { Position = UDim2.fromOffset(30, 0), Size = UDim2.fromOffset(WIDTH - 60, 48), BackgroundTransparency = 1, Parent = root })
	local bannerFace = UI.surface(banner, UI.Colors.panel, 20, 0.85)
	UI.icon(bannerFace, "meteor", UDim2.new(0, 28, 0.5, 0), 42)
	local name = UI.text({ Position = UDim2.fromOffset(54, 7), Size = UDim2.new(1, -66, 1, -14), Text = title, TextColor3 = UI.Colors.cash, Parent = bannerFace })

	local back = UI.make("Frame", {
		Position = UDim2.fromOffset(6, 62),
		Size = UDim2.fromOffset(WIDTH - 12, 38),
		BackgroundColor3 = UI.Colors.dark,
		Parent = root,
	}, { UI.corner(19), UI.stroke(Color3.new(1, 1, 1), 3) })
	local inner = UI.make("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, Parent = back })
	-- La traînée claire rattrape la barre avec un temps de retard, pour montrer le coup porté
	local trail = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = inner }, { UI.corner(15) })
	local fill = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = inner }, {
		UI.corner(15),
		UI.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Config.Giant.color:Lerp(Color3.new(1, 1, 1), 0.35), Config.Giant.color:Lerp(UI.Colors.dark, 0.15)),
		}),
	})
	local health = UI.text({ Position = UDim2.fromOffset(12, 2), Size = UDim2.new(0.5, -12, 1, -4), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Parent = inner })
	local timeText = UI.text({ Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(0.5, -12, 1, -4), Text = "", TextXAlignment = Enum.TextXAlignment.Right, Parent = inner })

	local function update()
		local current = meteor:GetAttribute("HP") :: number
		local maximum = meteor:GetAttribute("MaxHP") :: number
		local size = UDim2.fromScale(math.clamp(current / maximum, 0, 1), 1)
		fill.Size = size
		fill.Visible = current > 0
		trail.Visible = current > 0
		TweenService:Create(trail, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = size }):Play()
		health.Text = Format.number(math.max(0, current)) .. " / " .. Format.number(maximum)
	end
	meteor:GetAttributeChangedSignal("HP"):Connect(update)
	update()

	local detector = meteor:WaitForChild("ClickDetector", 5)
	if detector and detector:IsA("ClickDetector") then
		detector.MouseClick:Connect(function()
			onHit()
			name.TextColor3 = Color3.new(1, 1, 1)
			root.Position = UDim2.fromOffset(0, 4)
			task.delay(0.08, function()
				name.TextColor3 = UI.Colors.cash
				root.Position = UDim2.new()
			end)
		end)
	end

	task.spawn(function()
		while meteor.Parent and CollectionService:HasTag(meteor, "MeteoreGeant") do
			local left = (meteor:GetAttribute("EndsAt") :: number) - workspace:GetServerTimeNow()
			timeText.Text = Format.time(math.max(0, math.ceil(left)))
			task.wait(0.2)
		end
		billboard:Destroy()
	end)
end

return BarreGeant
