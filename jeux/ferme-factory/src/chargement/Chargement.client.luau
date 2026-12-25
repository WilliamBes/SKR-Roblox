-- Écran de chargement : couvre l'écran tant que ce qui entoure le joueur se construit (voir server/Services/Chantier), que son
-- personnage n'est pas sur sa ferme et que son interface n'est pas prête, puis s'efface en fondu : il joue tout de suite. Le reste
-- du monde arrive ensuite, du plus proche au plus loin.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Config"))
local T = require(shared:WaitForChild("T"))
local Telechargement = require(shared:WaitForChild("Telechargement"))
local settings = Config.Loading
local SMOOTH, STEADY = 0.06, 0.25 -- secondes : au plus pour une image fluide, et sans aucune plus longue pour être au calme
local LANDING = 2 -- secondes laissées au personnage pour toucher le sol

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

-- L'interface du jeu reste cachée jusqu'à la fin (voir client/Contexte), et le personnage ne bouge pas sans qu'on le voie
GuiService.TouchControlsEnabled = false
local screens = player:WaitForChild("PlayerGui")
local held: BasePart?, lifted = nil, false
local function hold(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", settings.timeout)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local limit = os.clock() + LANDING
	while humanoid and humanoid.FloorMaterial == Enum.Material.Air and os.clock() < limit do
		task.wait()
	end
	if root and root:IsA("BasePart") and not lifted then
		held = root
		root.Anchored = true -- sur cet appareil seulement
	end
end
local arrival = player.CharacterAdded:Connect(hold)
if player.Character then
	task.spawn(hold, player.Character)
end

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
local scene: CFrame? = nil -- la vue, une fois la ferme construite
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

-- Prêt : le serveur a construit ce qui l'entoure (voir Session), son personnage est là et son interface sait tout de sa partie
local function ready(): boolean
	local character, interface = player.Character, screens:FindFirstChild("Interface")
	return player:GetAttribute("Pret") == true
		and character ~= nil
		and character:IsDescendantOf(workspace)
		and character:FindFirstChild("HumanoidRootPart") ~= nil
		and interface ~= nil
		and interface:GetAttribute("Prete") == true
end
local started = os.clock()
if not game:IsLoaded() then
	game.Loaded:Wait()
end
while not ready() and os.clock() < started + settings.timeout do
	task.wait()
end
local model, farm = ownFarm()
if model then
	-- Les formes que Roblox garde (voir shared/Telechargement) : celles de la ferme et de ce qu'on voit derrière
	local seen: { Instance } = { model }
	local world = workspace:FindFirstChild("Monde")
	for _, name in settings.zones do
		table.insert(seen, world and world:FindFirstChild(name))
	end
	Telechargement.attendre(Telechargement.formes(seen, {}), Config.Registered.entry, function(done)
		floor = math.max(floor, 0.93 * done)
	end)
end
-- La vue derrière le joueur, tournée comme lui : il arrive face à son champ
local function behind(): CFrame?
	local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if body and body:IsA("BasePart") then
		return body.CFrame * CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(-settings.tilt), 0, 0) * CFrame.new(0, 0, settings.back)
	end
	return nil
end
-- Un objet fige l'image un instant la première fois qu'on le voit. Derrière l'écran, la vue prend donc la place du joueur, vers
-- l'arrière puis vers l'avant, et enfin celle d'où l'on découvre la ferme ; à chaque fois, on attend que l'appareil soit au calme.
-- D'ici là, le serveur n'envoie rien
local since = os.clock()
local function show(view: CFrame?)
	scene = view or scene
	local calm = os.clock()
	while os.clock() - calm < STEADY and os.clock() - since < settings.calm do
		if task.wait() > SMOOTH then
			calm = os.clock()
		end
	end
end
local eyes = behind()
show(eyes and eyes * CFrame.Angles(0, math.pi, 0))
show(eyes)
if farm then
	show(CFrame.lookAt(farm * Vector3.new(table.unpack(settings.camera)), farm * Vector3.new(table.unpack(settings.target))))
end
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local action = remotes and remotes:FindFirstChild("Action")
if action and action:IsA("RemoteEvent") then
	action:FireServer("entered")
end
local left = settings.minimum - (os.clock() - started)
if left > 0 then
	task.wait(left)
end
-- La ferme apparaît derrière le nom du jeu, un instant
if farm then
	local reveal = TweenInfo.new(settings.fade)
	TweenService:Create(background, reveal, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(veil, reveal, { BackgroundTransparency = 0.72 }):Play()
	task.wait(settings.fade + settings.view)
end

-- Le joueur a la main pendant que le nom du jeu s'efface ; ses boutons et les textes du monde prennent ensuite la place
lifted = true
gui.Name = "ChargementLeve" -- une interface qui arriverait seulement maintenant se montre d'elle-même
sweep:Disconnect()
arrival:Disconnect()
bar.Size = UDim2.fromScale(1, 1)
camera.CFrame = behind() or camera.CFrame
camera.CameraType = Enum.CameraType.Custom
local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
if humanoid then
	camera.CameraSubject = humanoid
end
if held then
	held.Anchored = false
end
GuiService.TouchControlsEnabled = true
local info = TweenInfo.new(settings.fade)
background.Visible = false
TweenService:Create(front, info, { GroupTransparency = 1 }):Play()
TweenService:Create(veil, info, { BackgroundTransparency = 1 }):Play()
task.wait(settings.fade)
local interface = screens:FindFirstChild("Interface")
if interface and interface:IsA("ScreenGui") then
	interface.Enabled = true
end
gui:Destroy()
