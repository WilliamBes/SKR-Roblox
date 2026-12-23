-- Le monde partagé : sol, routes, village, forêts, bords de carte et lumière.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Nature = require(Modeles.Nature)
local Routes = require(Modeles.Routes)
local Village = require(Modeles.Village)
local Voirie = require(Modeles.Voirie)

local WorldService = {}

local GRASS = Palette.couleurs.herbe

-- Position d'une ferme : autour du village, la face avant (-Z) tournée vers lui
function WorldService.farmCFrame(index: number): CFrame
	local angle = math.rad(90 * (index - 1))
	local center = Vector3.new(math.cos(angle), 0, math.sin(angle)) * Config.Map.farmDistance
	return CFrame.lookAt(center, Vector3.zero)
end

local function nearFarm(position: Vector3, margin: number): boolean
	local halfWidth = Config.Map.farmWidth / 2 + margin
	local halfDepth = Config.Map.farmDepth / 2 + margin
	for i = 1, Config.MaxPlayers do
		local at = WorldService.farmCFrame(i):PointToObjectSpace(position)
		if math.abs(at.X) < halfWidth and math.abs(at.Z) < halfDepth then
			return true
		end
	end
	return false
end

local function forest(parent: Instance)
	local random = Random.new(2026)
	local limit = Config.Map.limit
	local planted = 0
	local tries = 0
	while planted < Config.Map.trees.forest and tries < Config.Map.trees.forest * 6 do
		tries += 1
		local position = Vector3.new(random:NextNumber(-limit + 8, limit - 8), 0, random:NextNumber(-limit + 8, limit - 8))
		-- Aucune branche au-dessus des trottoirs ni des clôtures
		local edge = Config.Map.ring + Config.Map.roadWidth / 2 + Config.Map.sidewalk + 7
		local inVillage = math.max(math.abs(position.X), math.abs(position.Z)) < edge
		if not inVillage and not nearFarm(position, 10) then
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

-- Le tapis d'herbe : le village et la forêt, chacun son vert, en morceaux qui se suivent sans couture (les fermes ont le
-- leur, voir Jardin)
local function lawns(parent: Instance)
	local map = Config.Map
	local village = map.ring + map.roadWidth / 2 + map.sidewalk
	local half, far = map.farmWidth / 2, map.farmDistance + map.farmDepth / 2
	local edge = map.limit + 60
	Voirie.pelouse(parent, CFrame.identity, village * 2, village * 2, Palette.clair(GRASS, 0.07))
	local woods = Palette.clair(GRASS, 0.01)
	for i = 0, 3 do
		-- Derrière la ferme, puis le coin entre deux fermes, en trois morceaux
		local turn = CFrame.Angles(0, i * math.pi / 2, 0)
		local function patch(x0: number, x1: number, z0: number, z1: number)
			Voirie.pelouse(parent, turn * CFrame.new((x0 + x1) / 2, 0, (z0 + z1) / 2), x1 - x0, z1 - z0, woods)
		end
		patch(-half, half, far, edge)
		patch(half, village, village, edge)
		patch(village, edge, half, (half + edge) / 2)
		patch(village, edge, (half + edge) / 2, edge)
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
		for i = -6, 6 do
			local along = Vector3.new(side.Z, 0, side.X) * (i * limit / 6)
			-- Colline à facettes, plus large que haute, son grand côté le long du bord
			local width = 66 + (i % 3) * 24
			local at = side * (limit + 55) + along + Vector3.new(0, 0.15 * width - 17, 0)
			local color = if i % 2 == 0 then Palette.clair(GRASS, 0.1) else Palette.sombre(GRASS, 0.06)
			local hill = Bloc.facets(parent, "colline", Vector3.new(width * 1.5, width * 0.7, width), CFrame.lookAt(at, at - side), color, i)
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

-- Ce qu'on voit hors des fermes : pelouses, routes, village et forêt
function WorldService.paysage(world: Instance)
	lawns(world)
	Routes.build(world)
	Village.build(world)
	forest(Bloc.folder(world, "Foret"))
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
	-- Le sol qui porte ; l'herbe qu'on voit est posée dessus
	local ground = Bloc.mur(world, Vector3.new(limit * 2 + 120, 4, limit * 2 + 120), CFrame.new(0, -2, 0))
	ground.Name = "Sol"
	ground:AddTag("Herbe") -- la prairie y pousse (voir client/Herbe)
	WorldService.paysage(world)
	borders(Bloc.folder(world, "Bords"))

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 1, -34)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Duration = 0
	spawn.Parent = world
	light()
end

return WorldService
