-- Le ciel : la course du soleil et de la lune, les couleurs du jour, du soir et de la nuit, les nuages de la pluie et l'or du
-- grand soleil.
-- Chaque appareil le peint lui-même, à la même heure pour tout le serveur (voir shared/Journee) ; des lucioles sortent la
-- nuit.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Journee = require(ReplicatedStorage.Shared.Journee)
local UI = require(script.Parent.Composants)

local Ciel = {}

local PACE = 1 / 15 -- secondes entre deux coups de pinceau
local STEP = 0.02 -- plus petit changement de la nuit annoncé aux lampes
-- Quelle valeur de Config.Light va dans quelle propriété
local PAINT: { { class: string, from: string?, to: { [string]: string } } } = {
	{ class = "Lighting", to = { brightness = "Brightness", exposure = "ExposureCompensation", ambient = "Ambient", outdoorAmbient = "OutdoorAmbient", diffuse = "EnvironmentDiffuseScale" } },
	{ class = "Atmosphere", from = "atmosphere", to = { density = "Density", haze = "Haze", glare = "Glare", color = "Color", decay = "Decay" } },
	{ class = "BloomEffect", from = "bloom", to = { intensity = "Intensity", threshold = "Threshold" } },
	{ class = "SunRaysEffect", from = "sunRays", to = { intensity = "Intensity" } },
	{ class = "ColorCorrectionEffect", from = "colors", to = { saturation = "Saturation", contrast = "Contrast", tint = "TintColor" } },
	{ class = "Clouds", from = "clouds", to = { cover = "Cover", density = "Density" } },
}

-- Peint ces valeurs. Une propriété ne change que si sa valeur a vraiment changé
local function painter(): (Journee.Look) -> ()
	local shown: { [string]: any } = {}
	return function(look)
		for _, part in PAINT do
			local target: any = if part.class == "Lighting" then Lighting elseif part.class == "Clouds" then workspace.Terrain:FindFirstChildOfClass("Clouds") else Lighting:FindFirstChildOfClass(part.class)
			local values = if part.from then look[part.from] else look
			for name, property in part.to do
				local value = values[name]
				if target and typeof(value) == "table" then
					value = UI.rgb(value)
				end
				local key = part.class .. property
				local before = shown[key]
				if target and (before == nil or (if type(value) == "number" then math.abs(value - before) > 0.002 else value ~= before)) then
					shown[key] = value
					target[property] = value
				end
			end
		end
	end
end

-- Lucioles : des points de lumière qui naissent et s'éteignent dans une boîte autour du joueur
local function fireflies(phone: boolean): (number, boolean) -> ()
	local look = Config.Fireflies
	local part = Instance.new("Part")
	part.Name = "Lucioles"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(look.width, look.height, look.width)
	local swarm = Instance.new("ParticleEmitter")
	swarm.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	swarm.Shape = Enum.ParticleEmitterShape.Box
	swarm.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	swarm.Color = ColorSequence.new(UI.rgb(look.color))
	swarm.Size = NumberSequence.new(look.size)
	-- Elles clignotent doucement
	local blink = {}
	for i = 0, 8 do
		table.insert(blink, NumberSequenceKeypoint.new(i / 8, if i % 2 == 0 then 1 else 0.05))
	end
	swarm.Transparency = NumberSequence.new(blink)
	swarm.Lifetime = NumberRange.new(look.life[1], look.life[2])
	swarm.Speed = NumberRange.new(look.speed * 0.4, look.speed)
	swarm.SpreadAngle = Vector2.new(180, 180)
	swarm.Rate = if phone then look.phone else look.rate
	swarm.LightEmission = 1
	swarm.LightInfluence = 0
	swarm.Enabled = false
	swarm.Parent = part
	part.Parent = workspace
	return function(night, raining)
		swarm.Enabled = night > 0.9 and not raining
		if swarm.Enabled then
			local focus = workspace.CurrentCamera.Focus.Position
			if ((focus - part.Position) * Vector3.new(1, 0, 1)).Magnitude > look.width / 6 then
				part.CFrame = CFrame.new(focus.X, look.height / 2 + 0.5, focus.Z)
			end
		end
	end
end

function Ciel.start(ctx: any)
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local move = Config.DayNight.move
	local fast = if phone then move.phone else move.computer
	local at = Journee.new(Config)
	local paint, swarm = painter(), fireflies(phone)
	local hour, last, wet, shine = -1, nil :: any, if workspace:GetAttribute("Pluie") then 1 else 0, 0
	local function refresh(dt: number)
		local raining = workspace:GetAttribute("Pluie") == true
		local beforeWet, beforeShine = wet, shine
		wet = math.clamp(wet + (if raining then dt else -dt) / Config.DayNight.rain.fade, 0, 1)
		-- Une pluie offerte pendant le grand soleil passe devant lui
		local bright = not raining and workspace:GetServerTimeNow() < (workspace:GetAttribute("Soleil") or 0)
		shine = math.clamp(shine + (if bright then dt else -dt) / Config.DayNight.sun.fade, 0, 1)
		local now, look, calm = at(workspace:GetServerTimeNow() - (workspace:GetAttribute("Ouverture") or 0))
		if math.abs(now - hour) > (if calm then move.still else fast) then
			hour = now
			Lighting.ClockTime = now
		end
		if look ~= last or wet ~= beforeWet or shine ~= beforeShine then
			last = look
			paint(Journee.rain(Config, Journee.sun(Config, look, shine), wet))
			if math.abs(look.lamps - ctx.night) > STEP or (look.lamps ~= ctx.night and calm) then
				ctx.setNight(look.lamps)
			end
		end
		swarm(ctx.night, raining)
	end
	refresh(0)
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited >= PACE then
			refresh(waited)
			waited = 0
		end
	end)
end

return Ciel
