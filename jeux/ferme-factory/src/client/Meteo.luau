-- La pluie : quand le serveur l'annonce (attribut « Pluie » de workspace), des gouttes tombent autour de l'objectif, sauf
-- sous un toit. Le ciel qui se couvre est dans Ciel, le bruit de la pluie dans Sons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local Meteo = {}

local look = Config.Rain.look

-- Une zone de gouttes au-dessus de l'objectif : des traits fins, étirés dans le sens de la chute
local function cloud(): (Part, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = "Pluie"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(look.width, 1, look.width)
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	drops.EmissionDirection = Enum.NormalId.Bottom
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.Color = ColorSequence.new(Color3.fromRGB(look.color[1], look.color[2], look.color[3]))
	drops.Transparency = NumberSequence.new(look.transparency)
	drops.Size = NumberSequence.new(look.size)
	drops.Squash = NumberSequence.new(look.squash)
	drops.Speed = NumberRange.new(look.speed)
	drops.Lifetime = NumberRange.new(look.height * 1.3 / look.speed)
	drops.Rate = look.rate
	drops.LightInfluence = 0
	drops.LightEmission = 0.3
	drops.SpreadAngle = Vector2.new(2, 2)
	drops.Enabled = false
	drops.Parent = part
	part.Parent = workspace
	return part, drops
end

function Meteo.start(_ctx: any)
	local part, drops = cloud()
	local raining = false
	local covered = false

	local function refresh()
		raining = workspace:GetAttribute("Pluie") == true
		drops.Enabled = raining and not covered
	end
	workspace:GetAttributeChangedSignal("Pluie"):Connect(refresh)
	refresh()

	local params = RaycastParams.new()
	local checked = 0
	RunService.Heartbeat:Connect(function()
		if not raining then
			return
		end
		local camera = workspace.CurrentCamera
		-- Un peu devant l'objectif : c'est là qu'on regarde
		local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		part.CFrame = CFrame.new(camera.CFrame.Position + flat * look.width * 0.3 + Vector3.new(0, look.height, 0))
		if os.clock() - checked > 0.4 then
			checked = os.clock()
			covered = workspace:Raycast(camera.CFrame.Position, Vector3.new(0, 60, 0), params) ~= nil
			refresh()
		end
	end)
end

return Meteo
