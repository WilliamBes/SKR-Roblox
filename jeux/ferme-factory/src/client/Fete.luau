-- Le jour de fête : tant que ce boost de serveur dure, des feux d'artifice éclatent dans le ciel, devant le joueur. Chaque
-- appareil tire les siens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)

local Fete = {}

local look = Config.Fireworks
local TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local DRAG = 1.9 -- l'air qui freine les étincelles
local FUSES = 6 -- fusées réutilisées tour à tour
local GOLD = Color3.fromRGB(255, 226, 150)

type Fuse = {
	part: Part,
	sky: Part,
	trail: ParticleEmitter,
	bursts: { ParticleEmitter },
	flash: ParticleEmitter,
	glitter: ParticleEmitter,
	sounds: { [string]: Sound },
}

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local made: any = Instance.new("ParticleEmitter")
	made.Texture = TEXTURE
	made.LightEmission = look.glow
	made.LightInfluence = 0
	made.Rate = 0
	for key, value in props do
		made[key] = value
	end
	made.Parent = parent
	return made
end

local function ghost(name: string, size: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * size
	return part
end

local function fuse(ctx: any): Fuse
	local part, sky = ghost("Fusee", 0.4), ghost("Crepite", look.reach * 1.5)
	local sounds = {}
	for name, info in look.sounds do
		sounds[name] = ctx.near(name, info, part, "effects")
	end
	local bursts = {}
	-- Une grande corolle, et une plus petite d'une autre couleur au milieu
	for i, size in { 1, 0.55 } do
		bursts[i] = emitter(part, {
			Speed = NumberRange.new(look.reach * DRAG * size * 0.85, look.reach * DRAG * size),
			Drag = DRAG,
			Acceleration = Vector3.new(0, -5, 0),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(1.1, 1.7),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, look.size), NumberSequenceKeypoint.new(0.6, look.size * 0.6), NumberSequenceKeypoint.new(1, 0) }),
			Rotation = NumberRange.new(0, 360),
		})
	end
	part.Parent = workspace
	sky.Parent = workspace
	return {
		part = part,
		sky = sky,
		bursts = bursts,
		sounds = sounds,
		-- Ce qui crépite dans toute la corolle quand elle s'éteint
		glitter = emitter(sky, {
			Color = ColorSequence.new(Color3.fromRGB(255, 246, 220)),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Speed = NumberRange.new(0, 2),
			Acceleration = Vector3.new(0, -6, 0),
			Lifetime = NumberRange.new(0.25, 0.8),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, look.size * 0.42), NumberSequenceKeypoint.new(1, 0) }),
			LightEmission = 1,
		}),
		-- L'éclair du départ
		flash = emitter(part, { Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.3), Size = NumberSequence.new(look.reach * 1.1, 0), LightEmission = 1 }),
		trail = emitter(part, {
			Color = ColorSequence.new(GOLD),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Bottom,
			Lifetime = NumberRange.new(0.35, 0.6),
			Size = NumberSequence.new(1.6, 0),
			Rate = 50,
			Enabled = false,
		}),
	}
end

local function between(range: { number }): number
	return range[1] + math.random() * (range[2] - range[1])
end

local function color(): Color3
	local pick = look.colors[math.random(#look.colors)]
	return Color3.fromRGB(pick[1], pick[2], pick[3])
end

-- Monte en ralentissant, éclate, puis crépite. glow : de la lumière la nuit, des couleurs franches le jour
local function launch(one: Fuse, sparks: number, glow: number)
	local camera = workspace.CurrentCamera
	local _, yaw = camera.CFrame:ToOrientation()
	local turn = yaw + (math.random() - 0.5) * 1.5
	local ground = camera.Focus.Position + Vector3.new(-math.sin(turn), 0, -math.cos(turn)) * between(look.away)
	local height = between(look.height)
	one.part.CFrame = CFrame.new(ground)
	one.trail.Enabled = true
	-- Jamais tout à fait le même bruit
	for _, sound in one.sounds do
		sound.PlaybackSpeed = 0.88 + math.random() * 0.24
	end
	if math.random() < look.whistle then
		one.sounds.rise:Play()
	end
	local start = os.clock()
	while true do
		local t = math.min(1, (os.clock() - start) / look.rise)
		one.part.CFrame = CFrame.new(ground + Vector3.new(0, height * (1 - (1 - t) ^ 2), 0))
		if t == 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	one.trail.Enabled = false
	one.sounds.rise:Stop()
	one.sounds.burst:Play()
	one.sounds.crackle:Play()
	one.flash:Emit(1)
	for i, burst in one.bursts do
		burst.Color = ColorSequence.new(color())
		burst.LightEmission = glow
		burst:Emit(if i == 1 then sparks else sparks // 2)
	end
	one.sky.CFrame = one.part.CFrame
	for _ = 1, 3 do
		task.wait(0.3)
		one.glitter:Emit(sparks // 6)
	end
end

function Fete.start(ctx: any)
	local party, celebrating = false, false
	local fuses: { Fuse } = {}
	local sparks = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then look.phone else look.sparks
	local function celebrate()
		local turn = 0
		while party do
			turn = turn % FUSES + 1
			fuses[turn] = fuses[turn] or fuse(ctx)
			task.spawn(launch, fuses[turn], sparks, look.glow + (1 - look.glow) * ctx.night)
			task.wait(if math.random() < look.double then 0.25 else between(look.pause))
		end
		celebrating = false
	end
	ctx.onState(function(state)
		party = false
		for _, one in state.running do
			party = party or one.kind == look.boost
		end
		if party and not celebrating then
			celebrating = true
			task.spawn(celebrate)
		end
	end)
end

return Fete
