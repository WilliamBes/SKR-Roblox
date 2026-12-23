-- Écran de chargement : couvre l'écran jusqu'à ce que le joueur soit devant sa presse, puis s'efface.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local TIMEOUT, MINIMUM = 25, 1.2 -- secondes

ReplicatedFirst:RemoveDefaultLoadingScreen()
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Chargement"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local group = Instance.new("CanvasGroup")
group.Size = UDim2.fromScale(1, 1)
group.BackgroundColor3 = Color3.new(1, 1, 1)
group.BorderSizePixel = 0
group.Parent = gui
local gradient = Instance.new("UIGradient")
gradient.Rotation = 60
gradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("ff3da5")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("a04bff")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("1f9dff")),
})
gradient.Parent = group

-- Le nom du jeu, qui s'écrase et rebondit
local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 1)
title.Position = UDim2.fromScale(0.5, 0.62)
title.Size = UDim2.fromScale(0.8, 0.26)
title.BackgroundTransparency = 1
title.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
title.TextScaled = true
title.TextColor3 = Color3.fromHex("ffe14a")
title.Text = "SQUISH OR SPLAT"
title.Parent = group
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromHex("3a1f55")
stroke.Thickness = 6
stroke.Parent = title

local started = os.clock()
local bounce = RunService.RenderStepped:Connect(function()
	local wave = math.abs(math.sin((os.clock() - started) * 3.2))
	title.Size = UDim2.fromScale(0.86 - wave * 0.1, 0.16 + wave * 0.11)
end)

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local interface = player.PlayerGui:WaitForChild("Interface", TIMEOUT)
while os.clock() - started < TIMEOUT do
	local character = player.Character
	if player:GetAttribute("Stand") and character and character:FindFirstChild("HumanoidRootPart") and workspace:FindFirstChild("Stands") then
		break
	end
	task.wait(0.1)
end
task.wait(math.max(0.5, MINIMUM - (os.clock() - started)))
if interface then
	interface.Enabled = true
end
TweenService:Create(group, TweenInfo.new(0.45), { GroupTransparency = 1 }):Play()
task.wait(0.5)
bounce:Disconnect()
gui:Destroy()
