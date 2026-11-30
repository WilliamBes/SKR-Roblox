-- Décor propre à chaque monde, posé juste à l'extérieur de la bordure de l'usine. Purement visuel.
-- Il vit dans son propre dossier "Monde" et n'est reconstruit que lorsque le monde change.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local WorldDecor = {}

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

type World = { key: string, main: Color3, accent: Color3 }
type Builder = {
	folder: Folder,
	ground: CFrame, -- repère de l'usine, à hauteur du sol de la carte
	outline: { Vector2 },
	world: World,
	random: Random,
	emitters: number, -- émetteurs encore permis
	lights: number, -- lumières encore permises
}

-- Tour de l'usine vu de dessus (x, z locaux). Ouvert devant pour l'allée, coins avant coupés
-- pour ne pas empiéter sur le terrain de l'usine voisine.
local function makeOutline(): { Vector2 }
	local settings = Config.WorldDecor
	local d = Config.Plot.size / 2 + settings.offset
	local half = math.pi / Config.Plot.count
	-- Limite avec la voisine : (ringRadius + z) * sin(half) - |x| * cos(half) >= margin
	local radius = Config.Plot.ringRadius
	local x = math.min(d, ((radius - d) * math.sin(half) - settings.margin) / math.cos(half))
	local z = math.max(-d, (settings.margin + d * math.cos(half)) / math.sin(half) - radius)
	local path = settings.pathHalfWidth
	return {
		Vector2.new(path, -d),
		Vector2.new(x, -d),
		Vector2.new(d, z),
		Vector2.new(d, d),
		Vector2.new(-d, d),
		Vector2.new(-d, z),
		Vector2.new(-x, -d),
		Vector2.new(-path, -d),
	}
end

-- Point à la fraction t (de 0 à 1) du tour
local function along(points: { Vector2 }, t: number): Vector2
	local total = 0
	for i = 2, #points do
		total += (points[i] - points[i - 1]).Magnitude
	end
	local remaining = t * total
	for i = 2, #points do
		local segment = points[i] - points[i - 1]
		if remaining <= segment.Magnitude then
			return points[i - 1] + segment.Unit * remaining
		end
		remaining -= segment.Magnitude
	end
	return points[#points]
end

-- Repère au sol de l'élément i sur count, réparti autour de l'usine et tourné au hasard.
-- shift (de 0 à 1) décale un second groupe pour qu'il s'intercale avec le premier.
local function spot(builder: Builder, i: number, count: number, shift: number?): CFrame
	local jitter = Config.WorldDecor.jitter
	local point = along(builder.outline, (i - 1 + (shift or 0.5)) / count)
	local random = builder.random
	return builder.ground
		* CFrame.new(point.X + random:NextNumber(-jitter, jitter), 0, point.Y + random:NextNumber(-jitter, jitter))
		* CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
end

local function tilt(builder: Builder, degrees: number): CFrame
	local angle = math.rad(degrees)
	return CFrame.Angles(builder.random:NextNumber(-angle, angle), 0, builder.random:NextNumber(-angle, angle))
end

local function part(builder: Builder, props: { [string]: any }, class: string?): BasePart
	local p = Instance.new((class or "Part") :: any) :: any
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = builder.folder
	return p
end

-- Cylindre debout (un cylindre Roblox est couché le long de son axe X)
local function column(
	builder: Builder,
	floor: CFrame,
	bottom: number,
	height: number,
	width: number,
	color: Color3,
	material: Enum.Material?
): BasePart
	return part(builder, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, width, width),
		CFrame = floor * CFrame.new(0, bottom + height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

local function ball(builder: Builder, cframe: CFrame, diameter: number, color: Color3): BasePart
	return part(builder, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * diameter,
		CFrame = cframe,
		Color = color,
		Material = Enum.Material.Neon,
	})
end

-- Vrai pour environ trois éléments sur count, bien espacés : ceux qui portent une lumière
local function lit(i: number, count: number): boolean
	return (i - 1) % math.ceil(count / Config.WorldDecor.maxLights) == 0
end

local function light(builder: Builder, parent: BasePart, color: Color3)
	if builder.lights <= 0 then
		return
	end
	builder.lights -= 1
	local info = Config.WorldDecor.light
	local point = Instance.new("PointLight")
	point.Color = color
	point.Range = info.range
	point.Brightness = info.brightness
	point.Parent = parent
end

-- Émetteur de particules, dans la limite permise par usine (téléphones)
local function emit(builder: Builder, parent: BasePart, rate: number, props: { [string]: any })
	if rate <= 0 or builder.emitters <= 0 then
		return
	end
	builder.emitters -= 1
	local emitter = Instance.new("ParticleEmitter") :: any
	emitter.Rate = rate
	emitter.LightEmission = 1
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	for k, v in props do
		emitter[k] = v
	end
	emitter.Parent = parent
end

local builders: { [string]: (Builder) -> () } = {}

-- Quelques rochers et petits éclats de météore
builders.Plains = function(builder: Builder)
	local info = Config.WorldDecor.Plains
	local world = builder.world
	for i = 1, info.rocks do
		local size = info.rockSize * builder.random:NextNumber(0.6, 1.2)
		part(builder, {
			Size = Vector3.new(size, size * 0.7, size * 0.9),
			CFrame = spot(builder, i, info.rocks) * CFrame.new(0, size * 0.2, 0) * tilt(builder, 20),
			Color = world.main,
			Material = Enum.Material.Slate,
		})
	end
	for i = 1, info.shards do
		local height = info.shardHeight * builder.random:NextNumber(0.7, 1.3)
		local shard = part(builder, {
			Size = Vector3.new(0.7, height, 0.7),
			CFrame = spot(builder, i, info.shards, 0.1) * CFrame.new(0, height * 0.4, 0) * tilt(builder, 25),
			Color = world.accent,
			Material = Enum.Material.Neon,
		})
		if lit(i, info.shards) then
			light(builder, shard, world.accent)
		end
	end
end

-- Pics de glace et neige légère
builders.Frost = function(builder: Builder)
	local info = Config.WorldDecor.Frost
	local world = builder.world
	for i = 1, info.spikes do
		local height = info.height * builder.random:NextNumber(0.45, 1.2)
		local width = height * 0.35
		local floor = spot(builder, i, info.spikes)
		local color = world.main:Lerp(world.accent, builder.random:NextNumber(0, 0.5))
		-- Deux coins dos à dos forment une pointe
		for _, side in { -1, 1 } do
			local half = part(builder, {
				Size = Vector3.new(width * 0.6, height, width / 2),
				CFrame = floor
					* CFrame.new(0, height / 2, side * width / 4)
					* CFrame.Angles(0, if side == 1 then math.pi else 0, 0),
				Color = color,
				Material = Enum.Material.Ice,
				Transparency = 0.15,
			}, "WedgePart")
			if side == 1 and lit(i, info.spikes) then
				light(builder, half, world.main)
			end
		end
	end

	-- La neige tombe de trois bandes invisibles : les côtés et l'arrière
	local corner, back = builder.outline[3], builder.outline[4]
	local d, length = back.X, back.Y - corner.Y
	local middle = (back.Y + corner.Y) / 2
	for _, strip in {
		{ position = Vector3.new(d, info.snowHeight, middle), size = Vector3.new(4, 1, length) },
		{ position = Vector3.new(-d, info.snowHeight, middle), size = Vector3.new(4, 1, length) },
		{ position = Vector3.new(0, info.snowHeight, d), size = Vector3.new(d * 2, 1, 4) },
	} do
		local cloud = part(builder, {
			Size = strip.size,
			CFrame = builder.ground * CFrame.new(strip.position),
			Transparency = 1,
		})
		emit(builder, cloud, info.snowRate, {
			Texture = SPARKLES,
			Color = ColorSequence.new(world.accent),
			Size = NumberSequence.new(0.35),
			Lifetime = NumberRange.new(info.snowHeight / 3),
			Speed = NumberRange.new(2.5, 3),
			SpreadAngle = Vector2.new(10, 10),
			EmissionDirection = Enum.NormalId.Bottom,
		})
	end
end

-- Rochers de basalte, flaques de lave et braises
builders.Magma = function(builder: Builder)
	local info = Config.WorldDecor.Magma
	local world = builder.world
	for i = 1, info.rocks do
		local height = info.rockHeight * builder.random:NextNumber(0.4, 1.2)
		part(builder, {
			Size = Vector3.new(2.5, height, 2.5),
			CFrame = spot(builder, i, info.rocks, 0.1) * CFrame.new(0, height * 0.4, 0) * tilt(builder, 14),
			Color = world.main,
			Material = Enum.Material.Basalt,
		})
	end
	for i = 1, info.pools do
		local width = info.poolSize * builder.random:NextNumber(0.7, 1)
		local pool = column(builder, spot(builder, i, info.pools), 0, 0.3, width, world.accent, Enum.Material.Neon)
		if lit(i, info.pools) then
			light(builder, pool, world.accent)
		end
		emit(builder, pool, info.emberRate, {
			Texture = SPARKLES,
			Color = ColorSequence.new(world.accent),
			Size = NumberSequence.new(0.45, 0.1),
			Lifetime = NumberRange.new(2, 3),
			Speed = NumberRange.new(2, 4),
			SpreadAngle = Vector2.new(20, 20),
			-- Le cylindre est couché : sa face droite regarde vers le haut
			EmissionDirection = Enum.NormalId.Right,
		})
	end
end

-- Cristaux violets et orbes qui flottent
builders.Void = function(builder: Builder)
	local info = Config.WorldDecor.Void
	local world = builder.world
	for i = 1, info.crystals do
		local height = info.crystalHeight * builder.random:NextNumber(0.6, 1.2)
		local glowing = i % 2 == 0
		part(builder, {
			Size = Vector3.new(height * 0.3, height, height * 0.3),
			CFrame = spot(builder, i, info.crystals)
				* CFrame.new(0, info.floatHeight * builder.random:NextNumber(0.6, 1.3), 0)
				* tilt(builder, 25),
			Color = if glowing then world.accent else world.main:Lerp(world.accent, 0.4),
			Material = if glowing then Enum.Material.Neon else Enum.Material.Glass,
		})
	end
	for i = 1, info.orbs do
		local floor = spot(builder, i, info.orbs, 0.15)
		local height = info.floatHeight * builder.random:NextNumber(1.4, 2.2)
		local orb = ball(builder, floor * CFrame.new(0, height, 0), info.orbSize, world.accent:Lerp(Color3.new(1, 1, 1), 0.3))
		if lit(i, info.orbs) then
			light(builder, orb, world.accent)
		end
		emit(builder, orb, info.particleRate, {
			Texture = SPARKLES,
			Color = ColorSequence.new(world.accent),
			Size = NumberSequence.new(0.5, 0),
			Lifetime = NumberRange.new(2, 3),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
		})
	end
end

-- Jardin : champignons et fleurs géants lumineux dans une brume rose
builders.Nebula = function(builder: Builder)
	local info = Config.WorldDecor.Nebula
	local world = builder.world
	for i = 1, info.mushrooms do
		local height = info.height * builder.random:NextNumber(0.55, 1.1)
		local width = height * 0.6
		local floor = spot(builder, i, info.mushrooms)
		local color = if i % 2 == 0 then world.main else world.accent
		local stem = column(builder, floor, 0, height, width * 0.25, color:Lerp(Color3.new(1, 1, 1), 0.7))
		column(builder, floor, height - 0.4, 0.8, width, color, Enum.Material.Neon)
		local dome = ball(builder, floor * CFrame.new(0, height + 0.2, 0), width * 0.65, color)
		if lit(i, info.mushrooms) then
			light(builder, dome, color)
		end
		emit(builder, stem, info.mistRate, {
			Texture = SMOKE,
			Color = ColorSequence.new(world.main),
			Size = NumberSequence.new(3, 6),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, 0.8),
				NumberSequenceKeypoint.new(1, 1),
			}),
			LightEmission = 0.5,
			Lifetime = NumberRange.new(4, 6),
			Speed = NumberRange.new(0.2, 0.7),
			SpreadAngle = Vector2.new(180, 180),
		})
	end
	for i = 1, info.flowers do
		local height = info.height * builder.random:NextNumber(0.3, 0.65)
		local floor = spot(builder, i, info.flowers, 0.05)
		local color = if i % 2 == 0 then world.accent else world.main
		local heart = if i % 2 == 0 then world.main else world.accent
		column(builder, floor, 0, height, 0.5, world.accent:Lerp(Color3.new(0, 0, 0), 0.4))
		local head = floor * CFrame.new(0, height, 0) * tilt(builder, 15)
		-- Deux carrés croisés forment les pétales
		for turn = 0, 1 do
			part(builder, {
				Size = Vector3.new(info.petalSize, 0.3 + turn * 0.05, info.petalSize),
				CFrame = head * CFrame.Angles(0, turn * math.pi / 4, 0),
				Color = color,
				Material = Enum.Material.Neon,
			})
		end
		ball(builder, head * CFrame.new(0, 0.3, 0), info.petalSize * 0.45, heart:Lerp(Color3.new(1, 1, 1), 0.4))
	end
end

-- Piliers dorés couronnés de flammes et petit soleil derrière l'usine
builders.Solar = function(builder: Builder)
	local info = Config.WorldDecor.Solar
	local world = builder.world

	local center = builder.ground * CFrame.new(0, info.sunHeight, builder.outline[4].Y)
	local sun = ball(builder, center, info.sunSize, world.main)
	light(builder, sun, world.main)
	ball(builder, center, info.sunSize * 1.5, world.accent).Transparency = 0.7

	for i = 1, info.pillars do
		local height = info.height * (if i % 2 == 0 then 0.7 else 1)
		local floor = spot(builder, i, info.pillars)
		column(builder, floor, 0, height, 2.2, world.main).Reflectance = 0.2
		part(builder, {
			Size = Vector3.new(3.2, 0.8, 3.2),
			CFrame = floor * CFrame.new(0, height + 0.4, 0),
			Color = world.main:Lerp(Color3.new(1, 1, 1), 0.3),
		})
		local flame = ball(builder, floor * CFrame.new(0, height + 1.4, 0), 1.4, world.accent)
		-- Une lumière est déjà prise par le soleil
		if lit(i, info.pillars) then
			light(builder, flame, world.accent)
		end
		emit(builder, flame, info.flameRate, {
			Texture = FIRE,
			Color = ColorSequence.new(world.main, world.accent),
			Size = NumberSequence.new(2, 0.2),
			Lifetime = NumberRange.new(0.6, 1),
			Speed = NumberRange.new(2, 3.5),
			SpreadAngle = Vector2.new(10, 10),
		})
	end
end

-- Pose le décor du monde autour de l'usine. Ne fait rien si ce monde est déjà affiché.
function WorldDecor.apply(plot: { model: Model, base: BasePart }, world: World)
	local old = plot.model:FindFirstChild("Monde")
	if old then
		if old:GetAttribute("Cle") == world.key then
			return
		end
		old:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "Monde"
	folder:SetAttribute("Cle", world.key)

	local build = builders[world.key]
	if build then
		build({
			folder = folder,
			ground = plot.base.CFrame * CFrame.new(0, -plot.base.Size.Y / 2, 0),
			outline = makeOutline(),
			world = world,
			random = Random.new(#world.key), -- même disposition à chaque reconstruction
			emitters = Config.WorldDecor.maxEmitters,
			lights = Config.WorldDecor.maxLights,
		})
	end
	folder.Parent = plot.model
end

return WorldDecor
