-- Décor de la carte et ambiance (ciel, lumière, effets). Purement visuel : aucun effet sur le jeu.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Meshes = require(script.Parent.Meshes)

local DecorService = {}

local folder: Folder

-- Pose une copie du mesh sur le sol, à la hauteur voulue
local function place(template: MeshPart, height: number, position: Vector3, yaw: number): MeshPart
	local mesh = template:Clone()
	mesh.Size *= height / mesh.Size.Y
	mesh.Anchored = true
	mesh.CastShadow = false
	mesh:PivotTo(CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, yaw, 0))
	mesh.Parent = folder
	return mesh
end

-- Point au sol à une distance et un angle donnés du centre
local function around(radius: number, angle: number): Vector3
	return Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

-- Angle à mi-chemin entre l'usine i et la suivante
local function gapAngle(i: number): number
	return (i - 0.5) / Config.Plot.count * math.pi * 2
end

-- Anneau de rochers autour des usines. Tirage à graine fixe : même carte sur tous les serveurs.
local function buildRocks(key: string, template: MeshPart)
	local rocks = Config.Decor.rocks
	local random = Random.new(Config.Decor.seed)
	for i = 1, rocks.count do
		local angle = (i + random:NextNumber()) / rocks.count * math.pi * 2
		local radius = random:NextNumber(rocks.minRadius, rocks.maxRadius)
		local height = random:NextNumber(rocks.minHeight, rocks.maxHeight)
		local yaw = random:NextNumber(0, math.pi * 2)
		local isCrystal = random:NextNumber() < rocks.crystalShare
		-- Tous les tirages sont faits avant ce test, pour que les deux types restent alignés
		if isCrystal == (key == "CrystalRock") then
			place(template, height, around(radius, angle), yaw)
		end
	end
end

local builders: { [string]: (MeshPart) -> () } = {
	Boulder = function(template)
		buildRocks("Boulder", template)
	end,
	CrystalRock = function(template)
		buildRocks("CrystalRock", template)
		local gap = Config.Decor.gapRocks
		for i = 1, Config.Plot.count do
			place(template, gap.height, around(gap.radius, gapAngle(i)), gapAngle(i))
		end
	end,
	Lamp = function(template)
		local lamps = Config.Decor.lamps
		for i = 1, Config.Plot.count do
			local lamp = place(template, lamps.height, around(lamps.radius, gapAngle(i)), 0)
			lamp.CanCollide = false
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 170, 90)
			light.Range = lamps.lightRange
			light.Brightness = lamps.lightBrightness
			light.Parent = lamp
		end
	end,
	SpawnPad = function(template)
		local spawn = (workspace:WaitForChild("Carte") :: Folder):FindFirstChildOfClass("SpawnLocation")
		if not spawn then
			return
		end
		-- La plateforme habille le point d'apparition, qui reste là mais devient invisible
		local info = Config.Decor.spawnPad
		local pad = template:Clone()
		pad.Size = Vector3.new(info.width, info.height, info.width)
		pad.Anchored = true
		pad.CanCollide = false
		pad.Position = Vector3.new(spawn.Position.X, info.height / 2, spawn.Position.Z)
		pad.Parent = folder
		spawn.Transparency = 1
	end,
}

local function buildSky()
	local ambiance = Config.Ambiance
	Lighting.ClockTime = ambiance.clockTime
	Lighting.Brightness = ambiance.brightness
	Lighting.Ambient = ambiance.ambient
	Lighting.OutdoorAmbient = ambiance.outdoorAmbient

	-- Les effets déjà présents dans la place (modèle Baseplate) fausseraient l'ambiance
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") then
			child:Destroy()
		end
	end

	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.StarCount = ambiance.stars
	sky.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = ambiance.atmosphere.density
	atmosphere.Haze = ambiance.atmosphere.haze
	atmosphere.Color = ambiance.atmosphere.color
	atmosphere.Decay = ambiance.atmosphere.decay
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = ambiance.bloom.intensity
	bloom.Size = ambiance.bloom.size
	bloom.Threshold = ambiance.bloom.threshold
	bloom.Parent = Lighting

	local colors = Instance.new("ColorCorrectionEffect")
	colors.Saturation = ambiance.colors.saturation
	colors.Contrast = ambiance.colors.contrast
	colors.Parent = Lighting
end

-- Poussière d'étoiles qui flotte au-dessus de la carte
local function buildDust()
	local dust = Config.Ambiance.dust
	if dust.rate <= 0 then
		return
	end
	local volume = Instance.new("Part")
	volume.Name = "Poussiere"
	volume.Anchored = true
	volume.CanCollide = false
	volume.CanQuery = false
	volume.CanTouch = false
	volume.Transparency = 1
	volume.Size = Vector3.new(dust.width, dust.height, dust.width)
	volume.Position = Vector3.new(0, dust.height / 2, 0)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(dust.color)
	emitter.Size = NumberSequence.new(0.6)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(6, 9)
	emitter.Rate = dust.rate
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 1
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = volume
	volume.Parent = folder
end

-- À appeler après PlotService.init, qui crée la carte et le point d'apparition
function DecorService.init()
	folder = Instance.new("Folder")
	folder.Name = "Paysage"
	folder.Parent = workspace

	buildSky()
	buildDust()

	for key, build in builders do
		-- La taille finale est fixée par chaque constructeur : 10 n'est qu'une taille de départ
		Meshes.load(key, Config.Decor.models[key], 10, build)
	end
end

return DecorService
