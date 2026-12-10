-- Le monde partagé : sol, chemins, village, forêts, bords de carte et lumière.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Nature = require(Modeles.Nature)
local Village = require(Modeles.Village)

local WorldService = {}

local GRASS = Color3.fromRGB(104, 168, 76)

-- Position d'une ferme : autour du village, la face avant (-Z) tournée vers lui
function WorldService.farmCFrame(index: number): CFrame
	local angle = math.rad(90 * (index - 1))
	local center = Vector3.new(math.cos(angle), 0, math.sin(angle)) * Config.Map.farmDistance
	return CFrame.lookAt(center, Vector3.zero)
end

local function nearFarm(position: Vector3, margin: number): boolean
	local half = Config.Map.farmSize / 2 + margin
	for i = 1, Config.MaxPlayers do
		local at = WorldService.farmCFrame(i):PointToObjectSpace(position)
		if math.abs(at.X) < half and math.abs(at.Z) < half then
			return true
		end
	end
	return false
end

local function paths(parent: Instance)
	local gate = Config.Map.farmDistance - Config.Map.farmSize / 2
	for i = 1, Config.MaxPlayers do
		local angle = math.rad(90 * (i - 1))
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		Nature.path(parent, direction * 40, direction * (gate + 1), 12)
		-- Chemin d'une ferme à la suivante, en passant derrière les maisons
		local nextAngle = angle + math.pi / 2
		local nextDirection = Vector3.new(math.cos(nextAngle), 0, math.sin(nextAngle))
		local corner = (direction + nextDirection).Unit * (gate + 4)
		Nature.path(parent, direction * (gate - 5), corner, 7, 0.04)
		Nature.path(parent, corner, nextDirection * (gate - 5), 7, 0.03)
	end
end

local function forest(parent: Instance)
	local random = Random.new(2026)
	local limit = Config.Map.limit
	local planted = 0
	local tries = 0
	while planted < Config.Map.trees and tries < Config.Map.trees * 6 do
		tries += 1
		local position = Vector3.new(random:NextNumber(-limit + 8, limit - 8), 0, random:NextNumber(-limit + 8, limit - 8))
		local road = math.min(math.abs(position.X), math.abs(position.Z)) < 14 and position.Magnitude < 95
		if position.Magnitude > 92 and not road and not nearFarm(position, 9) then
			planted += 1
			Nature.tree(parent, position, random)
			if planted % 3 == 0 then
				Nature.bush(parent, position + Vector3.new(random:NextNumber(-7, 7), 0, random:NextNumber(-7, 7)), random)
			end
			if planted % 7 == 0 then
				Nature.rock(parent, position + Vector3.new(random:NextNumber(-8, 8), 0, random:NextNumber(-8, 8)), random)
			end
		end
	end
end

local function borders(parent: Instance)
	local limit = Config.Map.limit
	for _, side in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
		local size = if side.X ~= 0 then Vector3.new(2, 60, limit * 2) else Vector3.new(limit * 2, 60, 2)
		local wall = Bloc.part(parent, size, CFrame.new(side * (limit + 1) + Vector3.new(0, 30, 0)), GRASS)
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CastShadow = false
		-- Collines à l'horizon
		for i = -4, 4 do
			local along = Vector3.new(side.Z, 0, side.X) * (i * limit / 4)
			local hill = Bloc.ball(parent, 66 + (i % 3) * 24, CFrame.new(side * (limit + 55) + along + Vector3.new(0, -17, 0)), GRASS:Lerp(Color3.fromRGB(60, 120, 90), 0.35), Enum.Material.Grass)
			Bloc.ghost(hill)
		end
	end
end

local function light()
	local settings = Config.Light
	-- Les effets déjà présents dans la place (modèle de Studio) s'ajouteraient aux nôtres
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") then
			child:Destroy()
		end
	end
	-- Le style réaliste (LightingStyle) ne s'écrit pas depuis un script : voir default.project.json
	Lighting.GlobalShadows = true
	Lighting.ClockTime = settings.clockTime
	Lighting.GeographicLatitude = settings.latitude
	Lighting.Brightness = settings.brightness
	Lighting.ExposureCompensation = settings.exposure
	Lighting.Ambient = Bloc.rgb(settings.ambient)
	Lighting.OutdoorAmbient = Bloc.rgb(settings.outdoorAmbient)
	Lighting.ShadowSoftness = settings.shadowSoftness
	Lighting.EnvironmentDiffuseScale = settings.diffuse
	Lighting.EnvironmentSpecularScale = settings.specular

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = settings.atmosphere.density
	atmosphere.Offset = settings.atmosphere.offset
	atmosphere.Haze = settings.atmosphere.haze
	atmosphere.Glare = settings.atmosphere.glare
	atmosphere.Color = Bloc.rgb(settings.atmosphere.color)
	atmosphere.Decay = Bloc.rgb(settings.atmosphere.decay)
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = settings.bloom.intensity
	bloom.Size = settings.bloom.size
	bloom.Threshold = settings.bloom.threshold
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = settings.sunRays.intensity
	rays.Spread = settings.sunRays.spread
	rays.Parent = Lighting

	local colors = Instance.new("ColorCorrectionEffect")
	colors.Saturation = settings.colors.saturation
	colors.Contrast = settings.colors.contrast
	colors.TintColor = Bloc.rgb(settings.colors.tint)
	colors.Parent = Lighting

	local clouds = Instance.new("Clouds")
	clouds.Cover = settings.clouds.cover
	clouds.Density = settings.clouds.density
	clouds.Parent = workspace.Terrain
end

function WorldService.init()
	-- Restes d'une place neuve : la dalle grise se superpose à notre sol
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = workspace:FindFirstChild(name)
		if leftover then
			leftover:Destroy()
		end
	end
	local world = Bloc.folder(workspace, "Monde")
	local limit = Config.Map.limit
	local ground = Bloc.part(world, Vector3.new(limit * 2 + 120, 4, limit * 2 + 120), CFrame.new(0, -2, 0), GRASS, Enum.Material.LeafyGrass)
	ground.Name = "Sol"
	paths(world)
	Village.build(world)
	forest(Bloc.folder(world, "Foret"))
	borders(Bloc.folder(world, "Bords"))

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 0.5, -26)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Duration = 0
	spawn.Parent = world
	light()
end

return WorldService
