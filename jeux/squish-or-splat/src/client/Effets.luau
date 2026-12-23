-- Confettis, éclaboussures, textes qui s'envolent et secousse de la caméra.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Composants)

local Effets = {}

local CONFETTI = { "ff3da5", "ffe14a", "38f2ff", "8dff5a", "a04bff", "ff7a12" }
local SHAKE_FADE = 6

local folder: Folder
local shake = 0
local shakeOn = true

function Effets.start(ctx: any)
	folder = Instance.new("Folder")
	folder.Name = "Effets"
	folder.Parent = workspace
	ctx.onSettings(function(settings)
		shakeOn = settings.shake
	end)
	RunService:BindToRenderStep("Secousse", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shake > 0.01 then
			local t = os.clock() * 38
			local camera = workspace.CurrentCamera
			camera.CFrame *= CFrame.new(math.sin(t) * shake * 0.35, math.cos(t * 1.3) * shake * 0.35, 0) * CFrame.Angles(0, 0, math.sin(t * 0.9) * shake * 0.008)
			shake *= math.exp(-SHAKE_FADE * dt)
		end
	end)
end

function Effets.shake(power: number)
	if shakeOn then
		shake = math.max(shake, power)
	end
end

local function anchor(position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Position = position
	part.Parent = folder
	return part
end

local function emit(host: BasePart, count: number, props: { [string]: any })
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	for key, value in props do
		(emitter :: any)[key] = value
	end
	emitter.Parent = host
	emitter:Emit(count)
end

-- Pluie de confettis colorés. amount : 1 pour un éclatement ordinaire
function Effets.confetti(position: Vector3, amount: number)
	local host = anchor(position)
	for _, color in CONFETTI do
		emit(host, math.floor(7 * amount), {
			Texture = "rbxasset://textures/particles/SquareParticle.png",
			Color = ColorSequence.new(Color3.fromHex(color)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.8, 0.45), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(0.9, 1.9),
			Speed = NumberRange.new(16, 34),
			SpreadAngle = Vector2.new(75, 75),
			Acceleration = Vector3.new(0, -42, 0),
			Drag = 1.5,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-400, 400),
			LightInfluence = 0,
			EmissionDirection = Enum.NormalId.Top,
			Squash = NumberSequence.new(0.6),
		})
	end
	Debris:AddItem(host, 2.5)
end

-- Étincelles d'une couleur, pour une montée en rareté
function Effets.sparkle(position: Vector3, color: Color3, amount: number)
	local host = anchor(position)
	emit(host, math.floor(26 * amount), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color),
		Size = NumberSequence.new(1.3, 0),
		Lifetime = NumberRange.new(0.5, 1.2),
		Speed = NumberRange.new(10, 24),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
		LightEmission = 1,
		LightInfluence = 0,
	})
	Debris:AddItem(host, 1.6)
end

-- Peinture qui gicle : boules molles qui retombent
function Effets.splash(position: Vector3, color: Color3, count: number)
	for i = 1, count do
		local drop = Instance.new("Part")
		drop.Shape = Enum.PartType.Ball
		local size = 0.4 + math.random() * 0.9
		drop.Size = Vector3.new(size, size, size)
		drop.Color = color:Lerp(Color3.new(1, 1, 1), math.random() * 0.4)
		drop.Material = Enum.Material.SmoothPlastic
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanQuery = false
		drop.CanTouch = false
		drop.CastShadow = false
		drop.Position = position
		drop.Parent = folder
		local angle = i / count * 2 * math.pi + math.random()
		local far = 5 + math.random() * 7
		local high = 3 + math.random() * 6
		local started = os.clock()
		local life = 0.55 + math.random() * 0.35
		local connection
		connection = RunService.Heartbeat:Connect(function()
			local t = (os.clock() - started) / life
			if t >= 1 then
				connection:Disconnect()
				drop:Destroy()
				return
			end
			drop.Position = position + Vector3.new(math.sin(angle) * far * t, high * 4 * t * (1 - t) - 3 * t * t, math.cos(angle) * far * t)
			drop.Size = Vector3.one * size * (1 - t * t)
		end)
	end
end

-- Anneau qui s'élargit au sol
function Effets.wave(position: Vector3, color: Color3, size: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, 2, 2)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.25
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = folder
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, size, size), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.6)
end

-- Texte qui monte et s'efface
function Effets.float(position: Vector3, text: string, color: Color3, size: number?)
	local host = anchor(position)
	local gui = UI.make("BillboardGui", { Size = UDim2.fromScale((size or 1) * 7, (size or 1) * 1.8), LightInfluence = 0, AlwaysOnTop = true, MaxDistance = 130, Parent = host })
	local label = UI.text({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color, Parent = gui })
	local stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Enabled = true
	TweenService:Create(host, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = position + Vector3.new(0, 4, 0) }):Play()
	local fade = TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.75)
	TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	Debris:AddItem(host, 1.3)
end

return Effets
