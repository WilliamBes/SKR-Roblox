-- Rendu des météores spéciaux (voir SpecialService). Le serveur ne place que des pièces invisibles taguées
-- « MeteoreSpecial » ; ici chaque client dessine le modèle et l'anime image par image, sans lag :
-- le filant suit son trajet (From, To, StartAt, Duration), le cristal tourne et se balance, l'instable vibre.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local MeteoresSpeciaux = {}

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(45, 25, 60)
local BEAM_HEIGHT = 60
local PICKAXE = "⛏️ " -- devant le nombre de coups restants du cristal
local EXPIRY_GRACE = 1.5 -- secondes de marge après EndsAt avant de retirer un visuel orphelin

local bound: { [Instance]: boolean } = {} -- pièces serveur déjà dessinées : jamais deux visuels pour la même

-- Forme simple quand le modèle 3D n'est pas (encore) chargé
local function fallbackBody(key: string, settings): BasePart
	local part = Instance.new("Part")
	part.Material = Enum.Material.Neon
	part.Color = settings.color
	if key == "Cristal" then
		part.Size = Vector3.one * settings.size * 0.6
	else
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * settings.size * (if key == "Filant" then 0.5 else 1)
	end
	return part
end

-- Étiquette flottante : « ×10 » ou le nombre de coups restants
local function addLabel(parent: BasePart, text: string, height: number): TextLabel
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(110, 44)
	billboard.StudsOffset = Vector3.new(0, height, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = WHITE
	label.TextStrokeColor3 = DARK
	label.TextStrokeTransparency = 0
	label.Parent = billboard
	return label
end

-- Pièce lumineuse posée dans le monde, sans collision ni clic
local function glowPart(folder: Folder, shape: Enum.PartType, size: Vector3, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Shape = shape
	part.Size = size
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Parent = folder
	return part
end

function MeteoresSpeciaux.start()
	local models = ReplicatedStorage:WaitForChild("ModelesSpeciaux")
	local folder = Instance.new("Folder")
	folder.Name = "MeteoresSpeciauxLocaux"
	folder.Parent = workspace

	local function bind(proxy: Instance)
		if not proxy:IsA("BasePart") or bound[proxy] then
			return
		end
		local key = proxy:GetAttribute("Special") :: string?
		local settings = key and Config.Special.types[key]
		if not key or not settings then
			return
		end

		local model = models:FindFirstChild(key)
		local visual: BasePart = if model and model:IsA("MeshPart") then model:Clone() else fallbackBody(key, settings)
		visual.Name = "Visuel" .. key
		visual.Anchored = true
		visual.CanCollide = false
		visual.CanQuery = false -- le clic traverse le visuel et touche la pièce invisible du serveur
		visual.CanTouch = false
		visual.CastShadow = false
		visual.Parent = folder
		local baseSize = visual.Size

		local light = Instance.new("PointLight")
		light.Color = settings.color
		light.Range = settings.size * 4
		light.Brightness = 2
		light.Parent = visual
		-- Contour lumineux : on repère le météore de loin
		local glow = Instance.new("Highlight")
		glow.Adornee = visual
		glow.FillColor = settings.color
		glow.FillTransparency = 0.85
		glow.OutlineColor = settings.color
		glow.OutlineTransparency = 0.1
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = visual

		local extras: { Instance } = {} -- à détruire avec le météore
		local label = addLabel(visual, "×" .. tostring(proxy:GetAttribute("Factor")), settings.size * 0.6 + 1.5)

		if key == "Filant" then
			-- Longue traînée lumineuse derrière lui
			local top = Instance.new("Attachment")
			top.Position = Vector3.new(0, settings.size * 0.18, 0)
			top.Parent = visual
			local bottom = Instance.new("Attachment")
			bottom.Position = Vector3.new(0, -settings.size * 0.18, 0)
			bottom.Parent = visual
			local trail = Instance.new("Trail")
			trail.Attachment0 = top
			trail.Attachment1 = bottom
			trail.Lifetime = 1
			trail.LightEmission = 1
			trail.Color = ColorSequence.new(settings.color, WHITE)
			trail.Transparency = NumberSequence.new(0.1, 1)
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.Parent = visual
		elseif key == "Cristal" then
			local sparkles = Instance.new("Sparkles")
			sparkles.SparkleColor = settings.color
			sparkles.Parent = visual
			-- Faisceau vertical, visible de loin
			local beam = glowPart(
				folder,
				Enum.PartType.Cylinder,
				Vector3.new(BEAM_HEIGHT, 0.8, 0.8),
				settings.color,
				0.7
			)
			beam.CFrame = CFrame.new(proxy.Position + Vector3.new(0, BEAM_HEIGHT / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			table.insert(extras, beam)
			label.Text = PICKAXE .. tostring(proxy:GetAttribute("HP"))
		end

		-- Instable : anneau au sol qui rétrécit jusqu'à la fin de sa vie
		local ring: Part? = nil
		if key == "Instable" then
			local disc = glowPart(folder, Enum.PartType.Cylinder, Vector3.new(0.25, 14, 14), settings.color, 0.55)
			table.insert(extras, disc)
			ring = disc
		end

		-- Chaque coup sur le cristal fait gonfler le modèle un instant
		local pop = 0
		if key == "Cristal" then
			proxy:GetAttributeChangedSignal("HP"):Connect(function()
				label.Text = PICKAXE .. tostring(proxy:GetAttribute("HP"))
				pop = 1
			end)
		end

		local from = proxy:GetAttribute("From") :: Vector3?
		local to = proxy:GetAttribute("To") :: Vector3?
		local startAt = proxy:GetAttribute("StartAt") :: number?
		local duration = proxy:GetAttribute("Duration") :: number?
		local endsAt = proxy:GetAttribute("EndsAt") :: number?
		local born = workspace:GetServerTimeNow()
		local seed = math.random() * 100

		local connection: RBXScriptConnection
		local function remove()
			if not bound[proxy] then
				return
			end
			bound[proxy] = nil
			connection:Disconnect()
			visual:Destroy()
			for _, extra in extras do
				extra:Destroy()
			end
		end
		bound[proxy] = true
		proxy.Destroying:Connect(remove)
		-- Destroying n'est pas toujours reçu par le client (pièce retirée par le streaming, par exemple) :
		-- sans ce filet le visuel resterait sur le terrain sans pièce serveur, donc impossible à ramasser
		proxy.AncestryChanged:Connect(function()
			if not proxy:IsDescendantOf(workspace) then
				remove()
			end
		end)

		connection = RunService.RenderStepped:Connect(function(dt: number)
			local now = workspace:GetServerTimeNow()
			-- Autre filet : le serveur détruit la pièce à EndsAt, le visuel ne doit pas lui survivre
			if (endsAt and now > endsAt + EXPIRY_GRACE) or not proxy:IsDescendantOf(workspace) then
				remove()
				return
			end
			if key == "Filant" and from and to and startAt and duration then
				local alpha = math.clamp((now - startAt) / duration, 0, 1)
				local position = from:Lerp(to, alpha)
				visual:PivotTo(CFrame.lookAt(position, position + (to - from).Unit))
			elseif key == "Cristal" then
				local t = now - born
				pop = math.max(0, pop - dt * 5)
				visual.Size = baseSize * (1 + 0.25 * pop)
				visual:PivotTo(CFrame.new(proxy.Position + Vector3.new(0, 0.5 + math.sin(t * 2) * 0.4, 0)) * CFrame.Angles(0, t * 0.8, 0))
			else
				-- Instable : il tremble de plus en plus vite, et son contour clignote
				local life = if endsAt then math.clamp((endsAt - now) / settings.seconds, 0, 1) else 1
				local shake = 0.15 + (1 - life) * 0.35
				local offset = Vector3.new(math.noise(now * 25, seed) * shake, math.noise(now * 25, seed + 10) * shake, math.noise(now * 25, seed + 20) * shake)
				visual:PivotTo(CFrame.new(proxy.Position + offset) * CFrame.Angles(0, now * 3, 0))
				glow.FillTransparency = 0.5 + 0.4 * math.sin(now * (6 + (1 - life) * 14))
				if ring then
					local diameter = 2 + life * 12
					ring.Size = Vector3.new(0.25, diameter, diameter)
					ring.CFrame = CFrame.new(proxy.Position.X, proxy.Position.Y - settings.size / 2 - 0.4, proxy.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
				end
			end
		end)
	end

	CollectionService:GetInstanceAddedSignal("MeteoreSpecial"):Connect(bind)
	for _, existing in CollectionService:GetTagged("MeteoreSpecial") do
		bind(existing)
	end
end

return MeteoresSpeciaux
