-- La météo autour du joueur, d'après les attributs de workspace que pose le serveur (voir server/Services/WeatherService).
-- « Pluie » : des gouttes tombent autour de l'objectif, sauf sous un toit. « Soleil » : des grains de lumière dorée flottent
-- dans l'air. Le ciel est peint par Ciel, le bruit de la pluie vient de Sons, et l'annonce de Messages.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Meteo = {}

local look = Config.Rain.look

-- Une boîte invisible, d'où naissent les gouttes ou les grains de lumière
local function box(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = size
	return part
end

-- Une zone de gouttes au-dessus de l'objectif : des traits fins, étirés dans le sens de la chute
local function cloud(): (Part, ParticleEmitter)
	local part = box("Pluie", Vector3.new(look.width, 1, look.width))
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

-- Le grand soleil : des grains de lumière qui montent doucement autour du joueur, et les plants qui grandissent plus vite
local function sunshine()
	local glow = Config.Sun.look
	local part = box("Soleil", Vector3.new(glow.width, glow.height, glow.width))
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.Shape = Enum.ParticleEmitterShape.Box
	motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	motes.Color = ColorSequence.new(UI.rgb(glow.color))
	motes.Size = NumberSequence.new(glow.size)
	motes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 1) })
	motes.Lifetime = NumberRange.new(glow.life[1], glow.life[2])
	motes.Speed = NumberRange.new(glow.speed * 0.4, glow.speed)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.SpreadAngle = Vector2.new(50, 50)
	motes.Rate = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then glow.phone else glow.rate
	motes.LightEmission = 1
	motes.LightInfluence = 0
	motes.Enabled = false
	motes.Parent = part
	part.Parent = workspace

	local till = 0
	local function rise()
		till = workspace:GetAttribute("Soleil") or 0
		-- Le même calcul que sur le serveur : un plant se dessine d'après la pousse qui lui reste, pas d'après l'heure
		Champ.sun = if till > 0 then { from = till - Config.Sun.seconds, till = till, pace = Config.Sun.pace } else nil
	end
	workspace:GetAttributeChangedSignal("Soleil"):Connect(rise)
	rise()
	task.spawn(function()
		while true do
			motes.Enabled = workspace:GetServerTimeNow() < till and workspace:GetAttribute("Pluie") ~= true
			if motes.Enabled then
				local focus = workspace.CurrentCamera.Focus.Position
				part.CFrame = CFrame.new(focus.X, focus.Y + glow.height / 4, focus.Z)
			end
			task.wait(0.25)
		end
	end)
end

function Meteo.start(_ctx: any)
	sunshine()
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
