-- Construit la carte : sol, place, chemins, six stands, presse à joueurs et décor géant. Rien ne bouge ici :
-- les presses, les blocs et les jouets sont dessinés par chaque client (client/Stands, client/Geant).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Ambiance = require(script.Ambiance)
local Attractions = require(script.Attractions)
local Mondes = require(script.Mondes)

local Decor = {}

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function part(parent: Instance, className: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): BasePart
	local p = Instance.new(className) :: BasePart
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function box(parent, size, cframe, color, material): BasePart
	return part(parent, "Part", size, cframe, color, material)
end

-- Cylindre debout
local function cyl(parent, height: number, diameter: number, cframe: CFrame, color, material): BasePart
	local p = part(parent, "Part", Vector3.new(height, diameter, diameter), cframe * CFrame.Angles(0, 0, math.pi / 2), color, material) :: Part
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(parent, size: Vector3, cframe: CFrame, color, material): BasePart
	local p = part(parent, "Part", size, cframe, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.CanCollide = false
	return p
end

-- Dalle aux coins ronds, posée à plat (cframe : milieu du dessus)
local function slab(parent, width: number, depth: number, height: number, radius: number, cframe: CFrame, color, material)
	local mid = cframe * CFrame.new(0, -height / 2, 0)
	box(parent, Vector3.new(width - 2 * radius, height, depth), mid, color, material)
	box(parent, Vector3.new(width, height - 0.02, depth - 2 * radius), mid * CFrame.new(0, -0.01, 0), color, material)
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			cyl(parent, height, radius * 2, mid * CFrame.new(a * (width / 2 - radius), 0, b * (depth / 2 - radius)), color, material)
		end
	end
end

local function light()
	Lighting.ClockTime = 13.2
	Lighting.GeographicLatitude = 25
	Lighting.Brightness = 2.6
	Lighting.Ambient = hex("9a8fc4")
	Lighting.OutdoorAmbient = hex("a9a0d6")
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.22
	atmosphere.Color = hex("ffd9f4")
	atmosphere.Decay = hex("9fd8ff")
	atmosphere.Haze = 0.6
	atmosphere.Parent = Lighting
	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.18
	color.Contrast = 0.06
	color.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
end

local function ground(root: Instance)
	local map = Config.Map
	local folder = Instance.new("Folder")
	folder.Name = "Sol"
	folder.Parent = root
	cyl(folder, 6, map.ground * 2, CFrame.new(0, -3, 0), hex("8f7bff"))
	cyl(folder, 0.2, (map.standDistance + 30) * 2, CFrame.new(0, 0.05, 0), hex("a594ff"))
	-- Pois sur le sol, à travers toute la carte
	local random = Random.new(7)
	local colors = { hex("ff8fd0"), hex("7fe8ff"), hex("ffe06b"), hex("a8f078"), hex("c4b6ff") }
	for i = 1, 70 do
		local angle = random:NextNumber(0, 2 * math.pi)
		local radius = random:NextNumber(map.plaza + 8, map.ground - 12)
		cyl(folder, 0.2, random:NextNumber(4, 11), CFrame.new(math.sin(angle) * radius, 0.1 + i * 0.0008, math.cos(angle) * radius), colors[i % #colors + 1]).CanCollide = false
	end
	-- La place, en cible de couleurs
	cyl(folder, 1, map.plaza * 2, CFrame.new(0, 0.5, 0), hex("ff5fb0"))
	cyl(folder, 1, map.plaza * 2 - 5, CFrame.new(0, 0.55, 0), hex("fff3fb"))
	cyl(folder, 1, map.plaza * 2 - 9, CFrame.new(0, 0.6, 0), hex("ffd43b"))
	cyl(folder, 1, map.plaza * 2 - 24, CFrame.new(0, 0.65, 0), hex("ffe680"))
	-- Chemins vers les stands
	for slot = 1, Config.MaxPlayers do
		local stand = Carte.stand(slot)
		local color = rgb(map.standColors[slot])
		local length = map.standDistance - map.plaza - map.standSize[2] / 2 + 4
		local middle = CFrame.new(stand.Position.X, 0, stand.Position.Z) * stand.Rotation * CFrame.new(0, 0, -(map.standSize[2] / 2 + length / 2 - 2))
		box(folder, Vector3.new(13, 0.9, length), middle + Vector3.new(0, 0.42, 0), WHITE)
		box(folder, Vector3.new(11, 0.9, length), middle + Vector3.new(0, 0.46, 0), color:Lerp(WHITE, 0.35))
		for i = 0, 2 do
			for _, side in { -1, 1 } do
				box(folder, Vector3.new(4.2, 0.1, 1.2), middle * CFrame.new(side * 1.35, 0.92, -length / 2 + 6 + i * 8) * CFrame.Angles(0, math.rad(side * -35), 0), WHITE).CanCollide = false
			end
		end
	end
	-- Bord : cubes de jouet géants et mur invisible
	local count = 44
	for i = 1, count do
		local angle = i / count * 2 * math.pi
		local height = 12 + (i * 7 % 5) * 3
		local at = CFrame.lookAt(Vector3.new(math.sin(angle) * (map.ground - 5), height / 2, math.cos(angle) * (map.ground - 5)), Vector3.new(0, height / 2, 0))
		local color = rgb(map.standColors[i % 6 + 1])
		box(folder, Vector3.new(24, height, 14), at, color:Lerp(WHITE, 0.15))
		box(folder, Vector3.new(19, height - 5, 0.6), at * CFrame.new(0, 0, -7.1), color:Lerp(WHITE, 0.5))
		for x = -1, 1, 2 do
			cyl(folder, 2.4, 6, at * CFrame.new(x * 6, height / 2 + 1.2, 0), color)
		end
		local wall = box(folder, Vector3.new(26, 80, 2), at * CFrame.new(0, 40, -9), WHITE)
		wall.Transparency = 1
	end
end

-- Sucettes, collines molles, arc-en-ciel et boules volantes
local function skyline(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Horizon"
	folder.Parent = root
	local map = Config.Map
	for i = 1, 6 do
		local angle = i / 6 * 2 * math.pi
		local at = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local color = rgb(map.standColors[i])
		-- Sucette entre deux stands
		-- (repoussée dans les deux trouées réservées aux classements et au roll)
		local foot = at * (map.standDistance + if i % 3 == 0 then 14 else 2)
		cyl(folder, 22, 1.6, CFrame.new(foot + Vector3.new(0, 11, 0)), WHITE)
		local head = CFrame.lookAt(foot + Vector3.new(0, 25, 0), Vector3.new(0, 25, 0))
		for ring = 0, 4 do
			local p = cyl(folder, 2.4 + ring * 0.25, 14 - ring * 2.8, head * CFrame.Angles(math.pi / 2, 0, 0), if ring % 2 == 0 then color else WHITE)
			p.CanCollide = false
		end
		ball(folder, Vector3.new(9, 4, 9), CFrame.new(foot + Vector3.new(0, 0.6, 0)), hex("a8f078"))
		-- Ourson de gélatine assis
		local seat = CFrame.lookAt(at * (map.ground - 26) + Vector3.new(0, 0, 0), Vector3.zero)
		local gummy = color:Lerp(WHITE, 0.1)
		for _, piece in {
			{ Vector3.new(13, 14, 11), Vector3.new(0, 7, 0) },
			{ Vector3.new(11, 10, 10), Vector3.new(0, 17, -0.5) },
			{ Vector3.new(4, 4, 3), Vector3.new(-4, 21.5, 0) },
			{ Vector3.new(4, 4, 3), Vector3.new(4, 21.5, 0) },
			{ Vector3.new(5, 5, 8), Vector3.new(-5, 2.6, -5) },
			{ Vector3.new(5, 5, 8), Vector3.new(5, 2.6, -5) },
			{ Vector3.new(4, 7, 4.5), Vector3.new(-6.5, 10, -3) },
			{ Vector3.new(4, 7, 4.5), Vector3.new(6.5, 10, -3) },
		} do
			ball(folder, piece[1], seat * CFrame.new(piece[2]), gummy)
		end
		for _, side in { -1, 1 } do
			ball(folder, Vector3.new(1.3, 1.8, 0.8), seat * CFrame.new(side * 2.2, 18, -5.2), hex("2a1a36"))
		end
		ball(folder, Vector3.new(4.4, 3.2, 1.6), seat * CFrame.new(0, 15.6, -5), color:Lerp(WHITE, 0.55))
		ball(folder, Vector3.new(1.5, 1, 0.8), seat * CFrame.new(0, 16.4, -5.8), hex("2a1a36"))
	end
	-- Deux arcs-en-ciel au loin
	local rainbow = { hex("ff4f6d"), hex("ff9a2b"), hex("ffe14a"), hex("6be05a"), hex("3aa0ff"), hex("a04bff") }
	for _, turn in { 0.6, 3.7 } do
		local base = CFrame.lookAt(Vector3.new(math.sin(turn), 0, math.cos(turn)) * (map.ground + 25), Vector3.zero)
		for band, color in rainbow do
			local radius = 92 - band * 5
			local n = 20
			for i = 0, n - 1 do
				local angle = math.pi * (i + 0.5) / n
				local p = box(folder, Vector3.new(math.pi * radius / n * 1.05, 5, 3), base * CFrame.new(math.cos(angle) * radius, math.sin(angle) * radius - 6, 0) * CFrame.Angles(0, 0, angle + math.pi / 2), color)
				p.CastShadow = false
				p.CanCollide = false
			end
		end
	end
	-- Nuages mous
	local random = Random.new(3)
	for i = 1, 14 do
		local angle = i / 14 * 2 * math.pi
		local at = CFrame.new(math.sin(angle) * random:NextNumber(130, 230), random:NextNumber(62, 100), math.cos(angle) * random:NextNumber(130, 230))
		for k = -1, 1 do
			local size = 16 - math.abs(k) * 5
			local p = ball(folder, Vector3.new(size * 1.5, size, size * 1.2), at * CFrame.new(k * 11, math.abs(k) * -2, 0), if i % 3 == 0 then hex("ffd6f0") else WHITE)
			p.CastShadow = false
		end
	end
end

local function stand(root: Instance, slot: number)
	local model = Instance.new("Model")
	model.Name = "Stand" .. slot
	local cf = Carte.stand(slot)
	local color = rgb(Config.Map.standColors[slot])
	local pale = color:Lerp(WHITE, 0.62)
	local dark = color:Lerp(hex("3a1f55"), 0.35)
	local width, depth = Config.Map.standSize[1], Config.Map.standSize[2]
	slab(model, width + 3, depth + 3, 1, 6, cf * CFrame.new(0, -0.35, 0), dark)
	slab(model, width, depth, 1, 5, cf, pale)
	slab(model, width - 5, depth - 5, 1, 4, cf * CFrame.new(0, 0.05, 0), color:Lerp(WHITE, 0.42))
	-- Tapis des trois blocs
	local belt = cf * CFrame.new(0, 0.05, -7)
	slab(model, 23, 6.4, 0.9, 3, belt * CFrame.new(0, 0.8, 0), hex("3a2a5c"))
	slab(model, 21.6, 5, 0.9, 2.4, belt * CFrame.new(0, 0.86, 0), hex("55408a"))
	for i = 1, 3 do
		local spot = Carte.block(slot, i)
		cyl(model, 0.3, 5.2, spot * CFrame.new(0, -0.12, 0), WHITE)
		cyl(model, 0.3, 4.4, spot * CFrame.new(0, -0.06, 0), color)
	end
	-- Étagères : quatre planches par aile, joues arrondies et ampoules. high : ce que chaque planche de plus que trois ajoute
	local high = (Carte.SHELF_ROWS - 3) * Carte.SHELF_STEP
	for _, side in { -1, 1 } do
		local wing = Carte.wing(slot, side)
		for row = 0, Carte.SHELF_ROWS - 1 do
			local y, z = 0.55 + row * Carte.SHELF_STEP, row * 1.1
			box(model, Vector3.new(16.4, 0.5, 3.2), wing * CFrame.new(0, y - 0.25, z), WHITE)
			box(model, Vector3.new(16.6, 0.7, 0.3), wing * CFrame.new(0, y - 0.25, z - 1.65), color)
			-- Glaçage qui coule du bord, entre les étiquettes, et socle rond sous chaque jouet
			for i = -3, 2 do
				local drop = 0.75 + (i * i + row) % 3 * 0.3
				ball(model, Vector3.new(0.75, drop * 1.5, 0.4), wing * CFrame.new((i + 0.5) * 3.1, y - 0.5, z - 1.7), WHITE)
			end
			for i = -2, 2 do
				cyl(model, 0.12, 2.5, wing * CFrame.new(i * 3.1, y + 0.02, z), color:Lerp(WHITE, 0.3))
				cyl(model, 0.12, 2, wing * CFrame.new(i * 3.1, y + 0.05, z), color:Lerp(WHITE, 0.75))
			end
			-- Ruban lumineux au fond, sous la planche du dessus
			box(model, Vector3.new(15.6, 0.18, 0.2), wing * CFrame.new(0, y + 3.3, 4.85), hex("fff2a8"), Enum.Material.Neon)
		end
		box(model, Vector3.new(17.4, 0.9, 7.2), wing * CFrame.new(0, -0.35, 2.05), dark)
		-- Fond rayé, comme un papier peint de boutique
		box(model, Vector3.new(16.4, 13.4 + high, 0.5), wing * CFrame.new(0, 6.5 + high / 2, 5.2), pale)
		for i = -3, 3 do
			box(model, Vector3.new(1.1, 13 + high, 0.12), wing * CFrame.new(i * 2.3, 6.5 + high / 2, 4.92), color:Lerp(WHITE, 0.45))
		end
		for _, edge in { -1, 1 } do
			box(model, Vector3.new(0.7, 13.6 + high, 7.5), wing * CFrame.new(edge * 8.4, 6.5 + high / 2, 1.95), dark)
			-- Colonne en sucre d'orge devant chaque joue
			for i = 0, 6 + math.floor(high / 1.9 + 0.5) do
				cyl(model, 1.95, 1, wing * CFrame.new(edge * 8.4, 0.95 + i * 1.9, -1.9), if i % 2 == 0 then WHITE else color)
			end
			ball(model, Vector3.new(1.9, 1.9, 1.9), wing * CFrame.new(edge * 8.4, 14 + high, -1.9), hex("fff2a8"), Enum.Material.Neon)
		end
		-- Auvent festonné, avec un cœur de guirlande au milieu
		box(model, Vector3.new(17.6, 0.8, 5.7), wing * CFrame.new(0, 13.6 + high, 2.55), dark)
		for i = -4, 4 do
			local tone = if i % 2 == 0 then color else WHITE
			box(model, Vector3.new(1.95, 0.5, 3), wing * CFrame.new(i * 1.95, 13.7 + high, 0.3) * CFrame.Angles(math.rad(-20), 0, 0), tone)
			ball(model, Vector3.new(1.95, 1.7, 0.6), wing * CFrame.new(i * 1.95, 13.1 + high, -1.1), tone)
		end
		ball(model, Vector3.new(3, 3, 1.4), wing * CFrame.new(0, 15 + high, 1.2), hex("ffd43b"))
		ball(model, Vector3.new(2.2, 2.2, 1.6), wing * CFrame.new(0, 15 + high, 1), hex("fff2a8"), Enum.Material.Neon)
	end
	-- Fanions colorés à l'entrée
	for _, side in { -1, 1 } do
		local pole = cf * CFrame.new(side * (width / 2 - 2.5), 0, -depth / 2 + 2.5)
		cyl(model, 9, 0.7, pole * CFrame.new(0, 4.5, 0), WHITE)
		ball(model, Vector3.new(2.4, 2.4, 2.4), pole * CFrame.new(0, 9.6, 0), color, Enum.Material.Neon)
	end
	model.Parent = root
end

-- Presse à joueurs : le socle et le bâti (la plaque qui tombe est chez le client)
local function crush(root: Instance)
	local model = Instance.new("Model")
	model.Name = "PresseJoueurs"
	local cf = Carte.crush()
	local red, yellow, dark = hex("ff3d5e"), hex("ffd43b"), hex("3a2a5c")
	cyl(model, 0.7, 20, cf * CFrame.new(0, -0.3, 0), dark)
	cyl(model, 0.7, 17.5, cf * CFrame.new(0, -0.22, 0), yellow)
	cyl(model, 0.7, 14, cf * CFrame.new(0, -0.16, 0), red)
	cyl(model, 0.7, 10, cf * CFrame.new(0, -0.1, 0), WHITE)
	for _, side in { -1, 1 } do
		local column = cf * CFrame.new(side * 12, 0, 0)
		cyl(model, 26, 3, column * CFrame.new(0, 13, 0), red)
		for i = 0, 5 do
			cyl(model, 1.3, 3.3, column * CFrame.new(0, 2 + i * 4.4, 0), if i % 2 == 0 then yellow else WHITE)
		end
		cyl(model, 2, 5.5, column * CFrame.new(0, 0.6, 0), dark)
	end
	box(model, Vector3.new(31, 5, 7), cf * CFrame.new(0, 27.5, 0), red)
	box(model, Vector3.new(27, 3.2, 7.4), cf * CFrame.new(0, 27.5, 0), yellow)
	cyl(model, 5, 7, cf * CFrame.new(0, 32, 0), dark)
	ball(model, Vector3.new(5, 5, 5), cf * CFrame.new(0, 36, 0), hex("ff5fb0"), Enum.Material.Neon)
	-- Le gros bouton
	local button = cf * CFrame.new(15.5, 0, -9)
	cyl(model, 3, 4, button * CFrame.new(0, 1.3, 0), dark)
	cyl(model, 0.8, 3.2, button * CFrame.new(0, 3.1, 0), red, Enum.Material.Neon).Name = "Bouton"
	model.Parent = root
end

local function giantSpot(root: Instance)
	local cf = Carte.giant()
	cyl(root, 0.5, 20, cf * CFrame.new(0, 0, 0), hex("5a3bd6"))
	cyl(root, 0.5, 17, cf * CFrame.new(0, 0.05, 0), hex("38d8ff"))
	cyl(root, 0.5, 10, cf * CFrame.new(0, 0.1, 0), hex("5a3bd6"))
	cyl(root, 0.5, 6, cf * CFrame.new(0, 0.15, 0), hex("ffe14a"))
end

function Decor.build()
	light()
	local root = Instance.new("Folder")
	root.Name = "Monde"
	ground(root)
	skyline(root)
	for slot = 1, Config.MaxPlayers do
		stand(root, slot)
	end
	crush(root)
	giantSpot(root)
	Attractions.build(root)
	Mondes.build(root)
	Ambiance.build(root)
	root.Parent = workspace
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base:Destroy()
	end
end

return Decor
