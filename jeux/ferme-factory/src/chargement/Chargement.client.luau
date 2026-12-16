-- Écran de chargement : couvre l'écran tant que le monde se construit et que le personnage n'est pas sur sa ferme,
-- puis s'efface en fondu. Aucun texte à traduire : le nom du jeu et une barre qui avance.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Config"))
local Palette = require(shared:WaitForChild("Palette"))
local C = Palette.couleurs
local settings = Config.Loading

local gui = Instance.new("ScreenGui")
gui.Name = "Chargement"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = player:WaitForChild("PlayerGui")

local background = Instance.new("Frame")
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = C.boisSombre
background.BorderSizePixel = 0
background.Parent = gui

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.42)
title.Size = UDim2.fromScale(0.9, 0.18)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.Text = "Ferme Factory"
title.TextColor3 = C.creme
title.TextScaled = true
title.Parent = background
local limit = Instance.new("UITextSizeConstraint") -- reste lisible sans déborder sur téléphone
limit.MaxTextSize = 72
limit.Parent = title

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.fromScale(0.5, 0.58)
track.Size = UDim2.new(0.5, 0, 0, 12)
track.BackgroundColor3 = C.toit
track.BorderSizePixel = 0
track.Parent = background
local trackLimit = Instance.new("UISizeConstraint")
trackLimit.MaxSize = Vector2.new(360, 12)
trackLimit.Parent = track
Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(0.3, 1)
bar.BackgroundColor3 = C.jaune
bar.BorderSizePixel = 0
bar.Parent = track
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

-- La barre fait des allers-retours tant qu'on attend
local clock = 0
local sweep = RunService.RenderStepped:Connect(function(dt)
	clock += dt
	local x = (math.sin(clock * 3) + 1) / 2 * 0.7
	bar.Position = UDim2.fromScale(x, 0)
end)

-- Prêt : jeu chargé, monde construit et personnage posé (il naît sur sa ferme)
local started = os.clock()
if not game:IsLoaded() then
	game.Loaded:Wait()
end
workspace:WaitForChild("Monde", settings.timeout)
local deadline = started + settings.timeout
while os.clock() < deadline do
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") and character:IsDescendantOf(workspace) then
		break
	end
	task.wait(0.1)
end
local left = settings.minimum - (os.clock() - started)
if left > 0 then
	task.wait(left)
end

sweep:Disconnect()
local info = TweenInfo.new(settings.fade)
for _, item in { title } do
	TweenService:Create(item, info, { TextTransparency = 1 }):Play()
end
for _, item in { track, bar } do
	TweenService:Create(item, info, { BackgroundTransparency = 1 }):Play()
end
TweenService:Create(background, info, { BackgroundTransparency = 1 }):Play()
task.wait(settings.fade)
gui:Destroy()
