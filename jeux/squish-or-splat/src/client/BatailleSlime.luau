-- La bataille de slime à l'écran : bouton et cible au sol, boule qui vole, flaque, et rebond de celui qui se relève.
-- Le serveur décide de tout (Services/SlimeService) ; l'attribut « Slime » d'un joueur dit s'il participe.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Slime = require(ReplicatedStorage.Shared.Slime)
local UI = require(script.Parent.Composants)
local Effets = require(script.Parent.Effets)
local Pate = require(script.Parent.Pate)

local BatailleSlime = {}

local KEY = Enum.KeyCode.Q
local SIZE = 0.85 -- échelle de la boule en vol
local ARC = 0.22 -- hauteur de la courbe, en part de la distance
local HEARD = 70 -- distance à laquelle on entend un splat
local PUDDLE_SECONDS = 4
local WHITE = Color3.new(1, 1, 1)

-- La boule : ronde, brillante, avec une bouille effrayée et des gouttes derrière elle (elle vole vers -Z)
local function build(color: Color3): any
	local dark, light = color:Lerp(Color3.new(), 0.18), color:Lerp(WHITE, 0.45)
	local o = Pate.new("Slime")
	o:blob(2.6, 2.6, 2.6, color, -1.3)
	o:face("big", "open", { gap = 0.55, dy = 0.2, size = 0.8 })
	for i = 0, 5 do
		local angle = i / 6 * 2 * math.pi
		o:ball(math.sin(angle) * 0.85, math.cos(angle) * 0.85, 0.75, 0.9, 0.9, 1.3, if i % 2 == 0 then dark else color)
	end
	o:ball(0, 0, 1.5, 1.2, 1.2, 1.5, dark)
	o:ball(0.35, 0.3, 2.4, 0.6, 0.6, 0.8, color)
	o:ball(-0.3, -0.2, 2.9, 0.4, 0.4, 0.5, dark)
	o:ball(-0.6, 0.85, -0.65, 0.65, 0.35, 0.3, light, 0, 0, 30)
	o:ball(-0.98, 0.45, -0.65, 0.22, 0.22, 0.2, light)
	return o
end

function BatailleSlime.start(ctx: any)
	local folder = Instance.new("Folder")
	folder.Name = "Slime"
	folder.Parent = workspace

	local function piece(shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3): Part
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.CFrame = cframe
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.CastShadow = false
		p.Parent = folder
		return p
	end

	-- Flaque aux bords irréguliers, qui s'étale puis sèche
	local function puddle(at: Vector3, color: Color3)
		local spots = {}
		for i = 0, 7 do
			local angle, far = i * 2.4, if i == 0 then 0 else 1.4 + i % 3 * 0.7
			local wide = if i == 0 then 5 else 2.4 - i % 3 * 0.6
			local tint = if i % 3 == 2 then color:Lerp(WHITE, 0.3) else color
			table.insert(spots, { wide = wide, part = piece(Enum.PartType.Cylinder, Vector3.new(0.12, 0.1, 0.1), CFrame.new(at + Vector3.new(math.sin(angle) * far, i * 0.012, math.cos(angle) * far)) * CFrame.Angles(0, 0, math.pi / 2), tint) })
		end
		local started = os.clock()
		while true do
			local t = os.clock() - started
			if t >= PUDDLE_SECONDS then
				break
			end
			local grow = math.min(1, t / 0.18) * math.min(1, (PUDDLE_SECONDS - t) / 0.8)
			for _, spot in spots do
				spot.part.Size = Vector3.new(0.12, math.max(0.05, spot.wide * grow), math.max(0.05, spot.wide * grow))
			end
			RunService.Heartbeat:Wait()
		end
		for _, spot in spots do
			spot.part:Destroy()
		end
	end

	local function heard(at: Vector3): boolean
		return (workspace.CurrentCamera.CFrame.Position - at).Magnitude < HEARD
	end

	-- Hauteur du sol sous un point : la flaque se pose dessus
	local function ground(at: Vector3): Vector3
		local params = RaycastParams.new()
		local skip: { Instance } = { folder }
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		params.FilterDescendantsInstances = skip
		params.RespectCanCollide = true
		local hit = workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), params)
		return if hit then hit.Position + Vector3.new(0, 0.06, 0) else at - Vector3.new(0, 2.9, 0)
	end

	ctx.onEvent("slimeThrow", function(userId: number, slot: number, from: Vector3, to: Vector3, seconds: number)
		local color = UI.rgb(Config.Map.standColors[slot])
		if userId == ctx.player.UserId then
			ctx.sound("hit", 1.5)
		end
		local thrower = Players:GetPlayerByUserId(userId)
		local root = thrower and thrower.Character and thrower.Character.PrimaryPart
		local start = (if root then root.Position else from) + Vector3.new(0, 2.6, 0)
		local high = 1.5 + (to - start).Magnitude * ARC
		local ball = build(color)
		ball.model.Parent = folder
		local function place(t: number): Vector3
			return start:Lerp(to, t) + Vector3.new(0, 4 * high * t * (1 - t), 0)
		end
		local started, drops = os.clock(), 0
		while true do
			local t = (os.clock() - started) / seconds
			if t >= 1 then
				break
			end
			local at, ahead = place(t), place(t + 0.02)
			local wobble = math.sin(os.clock() * 28) * 0.09
			local grow = SIZE * math.min(1, 0.4 + t * 5)
			if (ahead - at).Magnitude > 0.001 then
				ball:pose(CFrame.lookAt(at, ahead) * CFrame.Angles(0, 0, math.sin(t * 9) * 0.35), grow, 0.95 + wobble, 0.95 - wobble, 1.15)
			end
			if t * 6 > drops + 1 then
				drops += 1
				Effets.splash(at, color, 1)
			end
			RunService.RenderStepped:Wait()
		end
		ball:destroy()
		local floor = ground(to)
		Effets.splash(floor + Vector3.new(0, 1, 0), color, 14)
		Effets.wave(floor + Vector3.new(0, 0.1, 0), color, 15)
		if heard(floor) then
			ctx.sound("splat", 1.25)
		end
		puddle(floor, color)
	end)

	ctx.onEvent("slimeHit", function(userId: number)
		local player = Players:GetPlayerByUserId(userId)
		local root = player and player.Character and player.Character.PrimaryPart
		if root then
			Effets.float(root.Position + Vector3.new(0, 3, 0), ctx.tr("splat"), Color3.fromHex("ff5f6f"), 1.3)
		end
		if userId == ctx.player.UserId then
			Effets.shake(1)
			ctx.sound("bad")
		end
	end)

	-- On se relève : grand rebond
	ctx.onEvent("slimeBounce", function()
		local character = ctx.player.Character
		local root = character and character.PrimaryPart
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, Config.Slime.bounce, root.AssemblyLinearVelocity.Z)
			Effets.wave(root.Position - Vector3.new(0, 2.8, 0), Color3.fromHex("8dff5a"), 12)
			ctx.sound("coin", 0.7)
		end
	end)

	------------------------------------------------------------------------------------------------
	-- Bouton, à droite de celui qui ramène à la presse et de la barre automatique
	local lastThrow = -math.huge
	local hinted = false
	local button: TextButton

	local function throw()
		if not button.Visible or ctx.fenetres.any() or os.clock() - lastThrow < Config.Slime.cooldown then
			return
		end
		lastThrow = os.clock()
		ctx.send("slime", workspace.CurrentCamera.CFrame.LookVector)
	end
	local face, label
	button, face, label = UI.tile({ Name = "Slime", Position = UDim2.new(0.5, 294, 1, -108), Size = UDim2.fromOffset(92, 90), Visible = false, Parent = ctx.gui }, "item:slime", ctx.tr("ui_slime"), "go", throw)
	local key = UI.pill({ Name = "Touche", Position = UDim2.fromOffset(-8, -8), Size = UDim2.fromOffset(30, 28), ZIndex = 6, Parent = button }, KEY.Name, "card")
	-- Le voile remonte le temps de recharger
	local veil = UI.make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = UI.Colors.veil, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 5, Parent = face }, { UI.corner(18) })
	ctx.onLanguage(function()
		label.Text = ctx.tr("ui_slime")
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == KEY then
			throw()
		end
	end)

	-- Cible au sol sous le joueur visé
	local ring = piece(Enum.PartType.Cylinder, Vector3.new(0.1, 6, 6), CFrame.identity, Color3.fromHex("8dff5a"))
	ring.Name = "Cible"
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.45
	ring.Parent = nil
	local center = piece(Enum.PartType.Cylinder, Vector3.new(0.12, 3.4, 3.4), CFrame.identity, WHITE)
	center.Name = "Centre"
	center.Transparency = 0.35
	center.Parent = ring

	RunService.Heartbeat:Connect(function()
		local open = ctx.player:GetAttribute("Slime") ~= nil
		button.Visible = open
		if not open then
			ring.Parent = nil
			return
		end
		if not hinted then
			hinted = true
			ctx.message(ctx.tr("hint_slime"), "go")
		end
		key.frame.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		local wait = 1 - math.clamp((os.clock() - lastThrow) / Config.Slime.cooldown, 0, 1)
		veil.Size = UDim2.fromScale(1, wait)
		local character = ctx.player.Character
		local root = character and character.PrimaryPart
		local look = workspace.CurrentCamera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local target
		if root and flat.Magnitude > 0.01 then
			local others = {}
			for _, player in Players:GetPlayers() do
				local body = player.Character and player.Character.PrimaryPart
				if player ~= ctx.player and body and player:GetAttribute("Slime") == "open" then
					table.insert(others, { id = body, x = body.Position.X, z = body.Position.Z })
				end
			end
			target = Slime.aim(Config, root.Position.X, root.Position.Z, flat.Unit.X, flat.Unit.Z, others)
		end
		if target then
			local pulse = 1 + math.sin(os.clock() * 8) * 0.08
			local at = CFrame.new(target.id.Position - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Size, center.Size = Vector3.new(0.1, 6 * pulse, 6 * pulse), Vector3.new(0.12, 4.6 * pulse, 4.6 * pulse)
			ring.CFrame, center.CFrame = at, at
			ring.Parent = folder
		else
			ring.Parent = nil
		end
	end)
end

return BatailleSlime
