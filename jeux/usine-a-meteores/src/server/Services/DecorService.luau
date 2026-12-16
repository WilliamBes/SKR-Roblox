-- Décor de la carte (cratère, place centrale, ciel) et ambiance. Purement visuel.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Meshes = require(script.Parent.Meshes)

local DecorService = {}

local ROCKS = { Enum.Material.Basalt, Enum.Material.Slate, Enum.Material.Rock } -- une par couche

local folder: Folder

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = props.Parent or folder
	return p
end

-- Disque posé à plat : un cylindre couché dont l'axe pointe vers le haut
local function disc(radius: number, bottom: number, height: number, color: Color3): Part
	return part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(0, bottom + height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
	})
end

-- Repère tourné vers l'extérieur : -Z local pointe vers le centre
local function facingCenter(radius: number, angle: number): CFrame
	local position = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	return CFrame.lookAt(position, Vector3.zero)
end

local function plotAngle(i: number): number
	return (i - 1) / Config.Plot.count * math.pi * 2
end

-- Falaises en terrasses faites avec le Terrain, par colonnes, une matière par couche de roche
local function buildCrater()
	local relief = Config.Relief
	local terrain = workspace.Terrain
	for i, layer in relief.layers do
		terrain:SetMaterialColor(ROCKS[i], layer.color)
	end
	local filled = 0
	for x = -relief.outer, relief.outer, relief.cell do
		for z = -relief.outer, relief.outer, relief.cell do
			local height = Relief.height(x, z, relief, Config.Plot.count)
			if height < 2 then
				continue
			end
			local bottom = -4
			for i, layer in relief.layers do
				local top = math.min(height, layer.top)
				if top > bottom then
					terrain:FillBlock(
						CFrame.new(x, (bottom + top) / 2, z),
						Vector3.new(relief.cell, top - bottom, relief.cell),
						ROCKS[i]
					)
					bottom = top
				end
			end
			filled += 1
			if filled % 200 == 0 then
				task.wait()
			end
		end
	end
end

-- Sol brûlé, lave fissurée, roche éclatée et fissures autour du météore central
local function buildImpact()
	local impact = Config.Decor.impact
	disc(impact.scorchRadius, 0, 0.2, impact.scorch).Material = Enum.Material.Basalt
	disc(impact.lavaRadius, 0, 0.3, impact.lava).Material = Enum.Material.CrackedLava

	for i = 1, impact.rimRocks do
		local height = 3 + (i % 3) * 1.5
		local floor = facingCenter(impact.rimRadius, i / impact.rimRocks * math.pi * 2)
		-- Les blocs penchent vers l'extérieur, comme soulevés par le choc
		part({
			Size = Vector3.new(4 + (i % 2) * 2, height, 2.5),
			CFrame = floor * CFrame.new(0, height * 0.3, 0) * CFrame.Angles(math.rad(35), 0, math.rad((i % 3 - 1) * 12)),
			Color = impact.scorch,
			Material = Enum.Material.Basalt,
		})
	end

	-- Une fissure en zigzag entre deux allées
	for i = 1, Config.Plot.count do
		local from = facingCenter(impact.rimRadius, plotAngle(i) + math.pi / Config.Plot.count).Position
		local outward = from.Unit
		local side = outward:Cross(Vector3.yAxis)
		for step = 1, 3 do
			local to = outward * (impact.rimRadius + step * impact.fissureStep) + side * (if step % 2 == 0 then -1.5 else 1.5)
			part({
				Size = Vector3.new(1.2 - step * 0.25, 0.25, (to - from).Magnitude),
				CFrame = CFrame.lookAt((from + to) / 2 + Vector3.new(0, 0.12, 0), to + Vector3.new(0, 0.12, 0)),
				Color = Config.Decor.glow,
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			from = to
		end
	end

	local smoker = part({
		Name = "Fumee",
		Size = Vector3.new(8, 1, 8),
		Position = Vector3.new(0, impact.altitude, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	local smoke = Instance.new("Smoke")
	smoke.Color = impact.smoke
	smoke.Size = 6
	smoke.RiseVelocity = 6
	smoke.Opacity = 0.2
	smoke.Parent = smoker
	local light = Instance.new("PointLight")
	light.Color = Config.Decor.glow
	light.Range = impact.lightRange
	light.Brightness = 2
	light.Parent = smoker
end

-- Allées : une par usine. roads[i] = { main = dalle, edges = liserés lumineux }. paved[i] retient l'état
-- demandé avant que les allées n'existent (PlotService peut appeler setRoad avant init).
local roads: { [number]: { main: Part, edges: { Part } } } = {}
local paved: { [number]: boolean } = {}

local function styleRoad(i: number)
	local road = roads[i]
	if not road then
		return
	end
	local path = Config.Decor.path
	local isPaved = paved[i] == true
	road.main.Color = isPaved and path.asphalt or path.dirt
	road.main.Material = isPaved and Enum.Material.Asphalt or Enum.Material.Ground
	for _, edge in road.edges do
		edge.Transparency = isPaved and 0 or 1
	end
end

-- Route en terre, ou goudronnée avec ses liserés lumineux
function DecorService.setRoad(index: number, isPaved: boolean)
	if paved[index] == isPaved then
		return
	end
	paved[index] = isPaved
	styleRoad(index)
end

local function buildPaths()
	local decor = Config.Decor
	local path = decor.path
	local length = path.to - path.from
	for i = 1, Config.Plot.count do
		local middle = facingCenter(path.from + length / 2, plotAngle(i))
		local main = part({
			Size = Vector3.new(path.width, 0.3, length),
			CFrame = middle * CFrame.new(0, 0.15, 0),
			Color = decor.stone,
		})
		local edges = {}
		for _, side in { -1, 1 } do
			table.insert(
				edges,
				part({
					Size = Vector3.new(0.5, 0.45, length),
					CFrame = middle * CFrame.new(side * path.width / 2, 0.22, 0),
					Color = decor.glow,
					Material = Enum.Material.Neon,
					CanCollide = false,
				})
			)
		end
		roads[i] = { main = main, edges = edges }
		styleRoad(i)
	end
end

-- Arche autour d'un panneau de classement
local function frameBoard(board: BasePart)
	local half = board.Size.X / 2 + 1
	local height = board.Position.Y + board.Size.Y / 2 + 1
	local floor = board.CFrame * CFrame.new(0, -board.Position.Y, 0)
	local decor = Config.Decor
	for _, side in { -1, 1 } do
		part({
			Size = Vector3.new(2, height, 2),
			CFrame = floor * CFrame.new(side * half, height / 2, 0),
			Color = decor.stone,
		})
		part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 3,
			CFrame = floor * CFrame.new(side * half, height + 2, 0),
			Color = decor.glow,
			Material = Enum.Material.Neon,
		})
	end
	part({
		Size = Vector3.new(half * 2 + 2, 1.5, 2),
		CFrame = floor * CFrame.new(0, height + 0.25, 0),
		Color = decor.stone,
	})
end

-- Les panneaux sont créés plus tard par LeaderboardService : on les encadre à leur arrivée
local function frameBoards()
	local map = workspace:WaitForChild("Carte")
	local function check(child: Instance)
		if child:IsA("BasePart") and child.Name:match("^Classement_") then
			frameBoard(child)
		end
	end
	for _, child in map:GetChildren() do
		check(child)
	end
	map.ChildAdded:Connect(check)
end

local function buildPlanets()
	for _, planet in Config.Decor.planets do
		local position = Vector3.new(planet.x, planet.y, planet.z)
		part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * planet.size,
			Position = position,
			Color = planet.color,
			CanCollide = false,
			CastShadow = false,
		})
		if planet.ring then
			part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2, planet.size * 1.8, planet.size * 1.8),
				CFrame = CFrame.new(position) * CFrame.Angles(math.rad(20), 0, math.rad(75)),
				Color = planet.color:Lerp(Color3.new(1, 1, 1), 0.4),
				Transparency = 0.6,
				CanCollide = false,
				CastShadow = false,
			})
		end
	end
end

-- Pose une copie du mesh sur le sol, à la hauteur voulue
local function place(template: MeshPart, height: number, floor: CFrame): MeshPart
	local mesh = template:Clone()
	mesh.Size *= height / mesh.Size.Y
	mesh.Anchored = true
	mesh.CastShadow = false
	mesh:PivotTo(floor * CFrame.new(0, height / 2, 0))
	mesh.Parent = folder
	return mesh
end

local function buildClusters(template: MeshPart)
	local clusters = Config.Decor.clusters
	for i = 1, Config.Plot.count do
		local gapAngle = plotAngle(i) + math.pi / Config.Plot.count
		for _, group in {
			{ info = clusters.behindPlot, angle = plotAngle(i) },
			{ info = clusters.atSpur, angle = gapAngle },
		} do
			for _, crystal in group.info.crystals do
				local floor = facingCenter(group.info.radius, group.angle) * CFrame.new(crystal.side, 0, 0)
				-- Chaque cristal est tourné selon sa taille pour que l'amas ne paraisse pas copié
				place(template, crystal.height, floor * CFrame.Angles(0, crystal.height, 0))
			end
		end
	end
end

local function buildLamps(template: MeshPart)
	local lamps = Config.Decor.lamps
	for i = 1, Config.Plot.count do
		for _, side in { -1, 1 } do
			local floor = facingCenter(lamps.radius, plotAngle(i)) * CFrame.new(side * lamps.side, 0, 0)
			local lamp = place(template, lamps.height, floor)
			lamp.CanCollide = false
			local light = Instance.new("PointLight")
			light.Color = Config.Decor.glow
			light.Range = lamps.lightRange
			light.Brightness = lamps.lightBrightness
			light.Parent = lamp
		end
	end
end

-- Météore géant planté de biais au centre
local function buildMeteor(template: MeshPart)
	local impact = Config.Decor.impact
	local meteor = template:Clone()
	meteor.Anchored = true
	meteor.CFrame = CFrame.new(0, impact.altitude, 0) * CFrame.Angles(math.rad(impact.tilt), 0, math.rad(impact.tilt))
	meteor.Parent = folder
end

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
	local volume = part({
		Name = "Poussiere",
		Size = Vector3.new(dust.width, dust.height, dust.width),
		Position = Vector3.new(0, dust.height / 2, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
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
end

-- À appeler après PlotService.init, qui crée la carte et le point d'apparition
function DecorService.init()
	folder = Instance.new("Folder")
	folder.Name = "Paysage"
	folder.Parent = workspace

	buildSky()
	buildDust()
	buildImpact()
	buildPaths()
	buildPlanets()
	task.spawn(frameBoards)
	task.spawn(buildCrater)

	-- Le point d'apparition est posé sur une allée : il reste invisible
	local spawnPoint = (workspace:WaitForChild("Carte") :: Folder):FindFirstChildOfClass("SpawnLocation")
	if spawnPoint then
		spawnPoint.Transparency = 1
	end

	local models = Config.Decor.models
	Meshes.load("CrystalRock", models.CrystalRock, 10, buildClusters)
	Meshes.load("Lamp", models.Lamp, 10, buildLamps)
	-- Le météore central réutilise le mesh du météore commun, aux fissures de lave
	Meshes.load("Impact", Config.Rarities[1].model, Config.Decor.impact.meteorSize, buildMeteor)
end

return DecorService
