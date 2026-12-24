-- Écran de chargement : couvre l'écran tant que le monde se construit et que le personnage n'est pas sur sa ferme,
-- puis s'efface en fondu. La ferme du joueur se voit derrière le nom du jeu dès qu'elle est construite.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()
local premier = os.clock() -- ESSAI_CHRONO

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Config"))
local T = require(shared:WaitForChild("T"))
local Telechargement = require(shared:WaitForChild("Telechargement"))
local settings = Config.Loading
local Chrono = require(shared:WaitForChild("Chrono")) -- ESSAI_CHRONO
Chrono.dire(string.format("joueur : premier script %.2f", premier)) -- ESSAI_CHRONO
task.spawn(function() -- ESSAI_CHRONO
	local seconde, images, pire = 0, 0, 0
	local lignes: { string } = {}
	local groupes: { [string]: any } = {}
	workspace.DescendantAdded:Connect(function(instance)
		if not instance:IsA("BasePart") then
			return
		end
		local nom, haut = instance.Name, instance.Parent
		while haut and haut ~= workspace do
			nom = if haut.Parent == workspace and haut.Name ~= "Monde" then haut.Name elseif haut.Name == "Monde" then nom else haut.Name
			haut = haut.Parent
		end
		local g = groupes[nom] or { os.clock(), 0, 0 }
		groupes[nom] = g
		g[2], g[3] = os.clock(), g[3] + 1
	end)
	local fin = premier + 90
	while os.clock() < fin do
		local dt = RunService.Heartbeat:Wait()
		images += 1
		pire = math.max(pire, dt)
		if os.clock() - premier > seconde + 1 then
			table.insert(lignes, string.format("%d:%d/%d", seconde, images, pire * 1000))
			seconde, images, pire = math.floor(os.clock() - premier), 0, 0
		end
		if #lignes == 30 or #lignes == 60 or #lignes == 85 then
			Chrono.dire("images par seconde et pire image en ms, par seconde depuis le premier script du joueur : " .. table.concat(lignes, " "))
			table.insert(lignes, "|")
		end
	end
	for nom, g in groupes do
		if g[3] > 40 then
			Chrono.dire(string.format("arrivee de %s : %d pieces, de %.2f a %.2f", nom, g[3], g[1], g[2]))
		end
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Chargement"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className: string, props: { [string]: any }): any
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	instance.Parent = props.Parent
	return instance
end

-- Ciel et pré, en attendant que la ferme soit là ; puis un voile vert, et la ferme derrière
local background = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = gui })
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("66bdf8"), Color3.fromHex("79d65a")), Parent = background })
local veil = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("1e3c1e"), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
local front = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })

local function write(text: string, y: number, height: number, max: number, outline: Color3, parent: Instance): TextLabel
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromScale(0.9, height),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		Parent = parent,
	})
	make("UITextSizeConstraint", { MaxTextSize = max, Parent = label }) -- reste lisible sans déborder sur téléphone
	make("UIStroke", { Color = outline, Thickness = 0.085, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Parent = label })
	return label
end
local PLUM = Color3.fromHex("3a2236")
write("Ferme Factory", 0.38, 0.2, 92, Color3.fromHex("14501d"), front)
write(T:get(player.LocaleId, "load_title"), 0.63, 0.06, 22, PLUM, front)
write(T:get(player.LocaleId, "tip_" .. math.random(settings.tips)), 0.9, 0.06, 20, PLUM, front)

local track = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.new(0.5, 0, 0, 22), BackgroundColor3 = Color3.fromHex("281428"), BackgroundTransparency = 0.45, Parent = front })
make("UISizeConstraint", { MaxSize = Vector2.new(420, 22), Parent = track })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
local bar = make("Frame", { Size = UDim2.fromScale(0.05, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = track })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = bar })
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("ffe78a"), Color3.fromHex("ffc52b")), Parent = bar })

-- L'interface du jeu reste cachée jusqu'à la fin
local interface: ScreenGui? = nil
task.spawn(function()
	local found = player:WaitForChild("PlayerGui"):WaitForChild("Interface", settings.timeout)
	if found and gui.Parent then
		interface = found
		found.Enabled = false
	end
end)
GuiService.TouchControlsEnabled = false

-- La ferme du joueur, et son repère. Même calcul que WorldService.farmCFrame.
local function ownFarm(): (Instance?, CFrame?)
	for i = 1, Config.MaxPlayers do
		local model = workspace:FindFirstChild("Ferme" .. i)
		if model and model:GetAttribute("Owner") == player.UserId then
			local angle = math.rad(90 * (i - 1))
			return model, CFrame.lookAt(Vector3.new(math.cos(angle), 0, math.sin(angle)) * Config.Map.farmDistance, Vector3.zero)
		end
	end
	return nil, nil
end

-- La barre avance de moins en moins vite, sans jamais finir avant l'heure
local camera = workspace.CurrentCamera :: Camera
local progress, floor = 0.05, 0 -- floor : ce qui est déjà arrivé, quand on le sait
local scene: CFrame? = nil -- la vue de la ferme, une fois construite
local drift = 0
local sweep = RunService.RenderStepped:Connect(function(dt)
	progress = math.max(floor, progress + (0.93 - progress) * math.min(1, dt * 0.5))
	bar.Size = UDim2.fromScale(progress, 1)
	if scene then
		drift += dt
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = scene * CFrame.new(drift * 1.5, 0, 0)
	end
end)

-- Prêt : jeu chargé, monde construit et personnage posé (il naît sur sa ferme)
local started = os.clock()
if not game:IsLoaded() then
	game.Loaded:Wait()
end
Chrono.dire("jeu charge (game.Loaded)") -- ESSAI_CHRONO
local world = workspace:WaitForChild("Monde", settings.timeout)
Chrono.dire("monde vu") -- ESSAI_CHRONO
local deadline = started + settings.timeout
local model: Instance?, farm: CFrame? = nil, nil
while os.clock() < deadline do
	local character = player.Character
	model, farm = ownFarm()
	if farm and character and character:FindFirstChild("HumanoidRootPart") and character:IsDescendantOf(workspace) then
		break
	end
	task.wait(0.1)
end
Chrono.dire("ferme et personnage vus") -- ESSAI_CHRONO
-- Les formes de ce qu'on voit en arrivant, la ferme et le paysage, tant qu'il en vient. Le village suivra
if model and world then
	local seen: { [string]: boolean } = {}
	local limit = os.clock() + Config.Registered.entry
	repeat
		local seenFirst = { model }
		for _, child in world:GetChildren() do
			if child.Name ~= "Village" then
				table.insert(seenFirst, child)
			end
		end
		local parts = Telechargement.formes(seenFirst, seen)
		Telechargement.attendre(parts, limit - os.clock(), function(done)
			floor = math.max(floor, 0.93 * done)
		end)
	until #parts == 0 or os.clock() > limit
end
local left = settings.minimum - (os.clock() - started)
if left > 0 then
	task.wait(left)
end
Chrono.dire("la ferme apparait derriere le titre") -- ESSAI_CHRONO
-- La ferme apparaît derrière le nom du jeu, quelques instants
if farm then
	scene = CFrame.lookAt(farm * Vector3.new(table.unpack(settings.camera)), farm * Vector3.new(table.unpack(settings.target)))
	local reveal = TweenInfo.new(settings.fade, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, settings.settle)
	TweenService:Create(background, reveal, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(veil, reveal, { BackgroundTransparency = 0.72 }):Play()
	task.wait(settings.settle + settings.fade + settings.view)
end

sweep:Disconnect()
bar.Size = UDim2.fromScale(1, 1)
camera.CameraType = Enum.CameraType.Custom
local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
if humanoid then
	camera.CameraSubject = humanoid
end
local info = TweenInfo.new(settings.fade)
background.Visible = false
TweenService:Create(front, info, { GroupTransparency = 1 }):Play()
TweenService:Create(veil, info, { BackgroundTransparency = 1 }):Play()
task.wait(settings.fade)
gui:Destroy()
Chrono.dire("ecran de chargement retire") -- ESSAI_CHRONO
GuiService.TouchControlsEnabled = true
if interface then
	interface.Enabled = true
end
