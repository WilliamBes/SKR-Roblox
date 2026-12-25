-- Le monde partagé : sol, montagnes, routes, village, forêts, bords de carte et lumière. Le décor se construit zone par zone, dans
-- l'ordre que choisit Chantier : chacune a son dossier dans Monde, à son nom.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arrivage = require(ReplicatedStorage.Shared.Arrivage)
local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Prairie = require(ReplicatedStorage.Shared.Prairie)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local Nature = require(Modeles.Nature)
local Paysage = require(Modeles.Paysage)
local Routes = require(Modeles.Routes)
local Village = require(Modeles.Village)
local Voirie = require(Modeles.Voirie)
local Corps = require(script.Parent.Corps)
local Session = require(script.Parent.Session)

local WorldService = {}

local GRASS = Palette.couleurs.herbe

local world: Folder
local debout: { [string]: Folder } = {} -- les zones construites
local waiting: { [string]: { (Folder) -> () } } = {} -- qui les attend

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

-- Devant un point de vue, rien ne cache la montagne
local function devant(position: Vector3): boolean
	for _, angle in Config.Relief.belvederes do
		local out = Vector3.new(math.cos(math.rad(angle)), 0, math.sin(math.rad(angle)))
		local along = position:Dot(out) - Relief.rive(Config, angle) + 85
		if along > 0 and (position - out * position:Dot(out)).Magnitude < 9 + along * 0.45 then
			return true
		end
	end
	return false
end

-- Entre le village, les fermes et la rivière ; plus de sapins en approchant des montagnes
local function forest(parent: Instance, souffler: () -> ())
	local random = Random.new(2026)
	local limit = Config.Map.limit
	local wanted = Config.Map.trees.forest
	local planted = 0
	local tries = 0
	local taken: { { number } } = {} -- voir Prairie.plante
	-- À cette distance au moins des trottoirs, de l'eau et des clôtures, et pas devant un point de vue
	local function open(position: Vector3, road: number, water: number, farm: number): boolean
		local edge = Config.Map.ring + Config.Map.roadWidth / 2 + Config.Map.sidewalk + road
		local inVillage = math.max(math.abs(position.X), math.abs(position.Z)) < edge
		return not inVillage and Relief.herbe(Config, position.X, position.Z, water) and not nearFarm(position, farm) and not devant(position)
	end
	-- Un buisson ou un rocher près d'un arbre, jamais dans un tronc
	local function beside(tree: Vector3, reach: number, radius: number, place: (Instance, Vector3, Random) -> ())
		for _ = 1, 5 do
			local position = tree + Vector3.new(random:NextNumber(-reach, reach), 0, random:NextNumber(-reach, reach))
			if open(position, radius, radius, radius) and Prairie.plante(taken, position.X, position.Z, radius) then
				place(parent, position, random)
				return
			end
		end
	end
	while planted < wanted and tries < wanted * 12 do
		tries += 1
		souffler()
		local position = Vector3.new(random:NextNumber(-limit, limit), 0, random:NextNumber(-limit, limit))
		-- Aucune branche au-dessus des trottoirs ni des clôtures ; des bosquets et des clairières
		if
			open(position, 7, 5, 10)
			and Relief.bruit(position.X * 0.014, position.Z * 0.014, 7) > random:NextNumber(-0.7, 0.25)
			and Prairie.plante(taken, position.X, position.Z, 2.6)
		then
			planted += 1
			Nature.tree(parent, position, random, if Relief.terre(Config, position.X, position.Z) < 90 then Nature.MONTAGNE else nil)
			if planted % 3 == 0 then
				beside(position, 7, 2.2, Nature.bush)
			end
			if planted % 7 == 0 then
				beside(position, 8, 2.2, Nature.rock)
			end
		end
	end
	-- Rochers et herbes folles le long de la rive
	for i = 1, 70 do
		souffler()
		local angle = i * 360 / 70 + random:NextNumber(-2, 2)
		local r = Relief.rive(Config, angle) - random:NextNumber(1.5, 5) - Relief.lac(Config, angle) * 6
		local position = Vector3.new(math.cos(math.rad(angle)) * r, -0.1, math.sin(math.rad(angle)) * r)
		if Prairie.plante(taken, position.X, position.Z, 1.6) then
			local place = if i % 3 == 0 then Nature.rock else Nature.weeds
			place(parent, position, random)
		end
	end
end

-- Le joueur s'arrête à la rivière : des murs invisibles suivent la rive
local function borders(parent: Instance)
	local count = 72
	local function at(i: number): Vector3
		local angle = i * 360 / count
		local r = Relief.rive(Config, angle) - 0.6
		return Vector3.new(math.cos(math.rad(angle)) * r, 30, math.sin(math.rad(angle)) * r)
	end
	for i = 1, count do
		local from, to = at(i - 1), at(i)
		local wall = Bloc.mur(parent, Vector3.new(2, 60, (to - from).Magnitude + 1), CFrame.lookAt((from + to) / 2, to) * CFrame.new(-1, 0, 0))
		wall.CanQuery = false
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
	-- Le jour et la nuit : chaque appareil suit la même horloge (voir client/Ciel)
	workspace:SetAttribute("Ouverture", workspace:GetServerTimeNow())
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

-- Tout le décor, zone par zone (voir shared/Arrivage)
function WorldService.zones(): { Arrivage.Zone }
	local zones: { Arrivage.Zone } = {
		{
			cle = "routes",
			rang = Arrivage.ENTREE,
			x = 0,
			z = 0,
			rayon = math.huge,
			batir = function(parent)
				local width = (Config.Map.ring + Config.Map.roadWidth / 2 + Config.Map.sidewalk) * 2
				Voirie.pelouse(parent, CFrame.identity, width, width, Palette.clair(GRASS, 0.07))
				Routes.build(parent)
			end,
		},
		{ cle = "foret", rang = Arrivage.DECOR, x = 0, z = 0, rayon = math.huge, batir = forest },
	}
	for _, list in { Paysage.zones(), Village.zones() } do
		for _, zone in list do
			table.insert(zones, zone)
		end
	end
	return zones
end

-- fn(dossier) dès que cette zone est debout, tout de suite si elle l'est déjà
function WorldService.quand(cle: string, fn: (Folder) -> ())
	local folder = debout[cle]
	if folder then
		task.spawn(fn, folder)
	else
		waiting[cle] = waiting[cle] or {}
		table.insert(waiting[cle], fn)
	end
end

-- Où sont les joueurs (voir shared/Arrivage)
function WorldService.joueurs(): { Arrivage.Point }
	local points = {}
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(points, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

-- Passe le contenu de from dans to. Si quelqu'un joue déjà : par petits paquets, du plus proche des joueurs au plus loin ; un
-- appareil qui reçoit des centaines d'objets dans la même image s'arrête un instant. Un objet étiqueté arrive toujours entier :
-- l'appareil l'anime dès qu'il le voit
function WorldService.verser(from: Instance, to: Instance)
	local children = from:GetChildren()
	if next(Session.all()) == nil then
		for _, child in children do
			child.Parent = to
		end
		return
	end
	local joueurs = WorldService.joueurs()
	local away: { [Instance]: number } = {}
	for _, child in children do
		local at = if child:IsA("PVInstance") then child:GetPivot().Position else Vector3.zero
		away[child] = Arrivage.distance(at.X, at.Z, 0, joueurs)
	end
	table.sort(children, function(a, b)
		return away[a] < away[b]
	end)
	local batch = Config.Loading.batch
	local count = 0
	local function put(instance: Instance, parent: Instance)
		local size = #instance:GetDescendants() + 1
		local whole = #instance:GetTags() > 0 or not (instance:IsA("Model") or instance:IsA("Folder"))
		if size > batch and not whole then
			-- Trop gros d'un coup : le contenant d'abord, puis ce qu'il contient
			local parts = instance:GetChildren()
			local main = if instance:IsA("Model") then instance.PrimaryPart else nil
			for _, child in parts do
				child.Parent = nil
			end
			instance.Parent = parent
			for _, child in parts do
				put(child, instance)
			end
			if main then
				(instance :: Model).PrimaryPart = main
			end
			return
		end
		if count > 0 and count + size > batch then
			count = 0
			task.wait()
		end
		count += size
		instance.Parent = parent
	end
	for _, child in children do
		put(child, to)
	end
	Corps.degager(children)
end

-- Construit cette zone pour de bon, une fois ses formes prêtes
function WorldService.batir(zone: Arrivage.Zone)
	local bin = Instance.new("Folder")
	zone.batir(bin, Formes.souffleur(function()
		task.wait()
	end))
	local folder = Bloc.folder(world, zone.cle)
	WorldService.verser(bin, folder)
	bin:Destroy()
	debout[zone.cle] = folder
	local others = waiting[zone.cle]
	if others then
		waiting[zone.cle] = nil
		for _, fn in others do
			task.spawn(fn, folder)
		end
	end
end

function WorldService.init()
	-- Restes d'une place neuve : la dalle grise se superpose à notre sol
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = workspace:FindFirstChild(name)
		if leftover then
			leftover:Destroy()
		end
	end
	world = Bloc.folder(workspace, "Monde")
	local limit = Config.Map.limit
	-- Le sol qui porte ; l'herbe qu'on voit est posée dessus
	local ground = Bloc.mur(world, Vector3.new(limit * 2, 4, limit * 2), CFrame.new(0, -2, 0))
	ground.Name = "Sol"
	ground:AddTag("Herbe") -- la prairie y pousse (voir client/Herbe)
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
