-- Les petits détails : éclaboussures au sol, bord de la place et des chemins, touffes et fleurs, guirlandes,
-- bord de la carte, et l'horizon (montagnes de glace, montgolfières, îles volantes).
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Pieces = require(script.Parent.Pieces)

local Ambiance = {}

local hex = Color3.fromHex
local WHITE, INK = Pieces.WHITE, Pieces.INK
local solid = Pieces.solid
local NEON = Enum.Material.Neon
local CANDY = { hex("ff5fb0"), hex("ffd43b"), hex("38d8ff"), hex("8ae63c"), hex("aa69ff"), hex("ff8a3c") }

local function polar(degrees: number, radius: number, y: number?): Vector3
	local a = math.rad(degrees)
	return Vector3.new(math.sin(a) * radius, y or 0, math.cos(a) * radius)
end

local function facing(degrees: number, radius: number, y: number?): CFrame
	return CFrame.lookAt(polar(degrees, radius, y), Vector3.new(0, y or 0, 0))
end

-- Distance à l'axe du stand le plus proche, pour ne rien poser sur les stands ni les chemins
local function clear(degrees: number, radius: number, margin: number): boolean
	local off = math.rad((degrees % 60) - 30)
	local across, along = math.abs(math.sin(off) * radius), math.cos(off) * radius
	local map = Config.Map
	local half = map.standSize[1] / 2 + 2
	local front, back = map.standDistance - map.standSize[2] / 2 - 2, map.standDistance + map.standSize[2] / 2 + 2
	if along < front then
		return across > 7 + margin
	end
	return along > back + margin or across > half + margin
end

-- Trouées gardées libres pour les classements (0) et le roll (180)
local function reserved(degrees: number, radius: number): boolean
	local a = degrees % 180
	return radius < 90 and math.min(a, 180 - a) < 24
end

-- Emplacement d'une attraction
local function attraction(degrees: number, radius: number): boolean
	local position = polar(degrees, radius)
	for _, d in { 60, 120, 240, 300 } do
		if (position - polar(d, 65)).Magnitude < 17 then
			return true
		end
	end
	return false
end

local function splats(k: any, random: Random)
	for i = 1, 34 do
		local degrees, radius = random:NextNumber(0, 360), random:NextNumber(54, 118)
		if clear(degrees, radius, 3) then
			local color = CANDY[i % 6 + 1]:Lerp(WHITE, 0.25)
			local at = CFrame.new(polar(degrees, radius, 0.13 + i * 0.002))
			local size = random:NextNumber(4, 7)
			k:cyl(0.24, size, at, color)
			for arm = 1, 7 do
				local a, reach = arm / 7 * 2 * math.pi + random:NextNumber(-0.25, 0.25), size * random:NextNumber(0.5, 0.75)
				k:cyl(0.24, size * random:NextNumber(0.2, 0.42), at * CFrame.new(math.sin(a) * reach, 0, math.cos(a) * reach), color)
				if arm % 2 == 0 then
					k:cyl(0.24, size * 0.14, at * CFrame.new(math.sin(a) * reach * 1.55, 0, math.cos(a) * reach * 1.55), color)
				end
			end
			k:ball(Vector3.new(size * 0.3, 0.12, size * 0.16), at * CFrame.new(-size * 0.18, 0.14, size * 0.16), WHITE)
		end
	end
end

-- Touffes molles, fleurs et cailloux bonbons, là où il n'y a rien d'autre
local function scatter(k: any, random: Random)
	local placed = 0
	for _ = 1, 400 do
		if placed >= 78 then
			break
		end
		local degrees, radius = random:NextNumber(0, 360), random:NextNumber(54, 158)
		local world = math.abs((degrees % 60) - 30) < 11.5 and radius > 112
		if clear(degrees, radius, 2.5) and not world and not attraction(degrees, radius) and not reserved(degrees, radius) then
			placed += 1
			local at = CFrame.new(polar(degrees, radius, 0.1)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
			local color = CANDY[random:NextInteger(1, 6)]
			local kind = placed % 3
			if kind == 0 then
				for i = -2, 2 do
					k:ball(Vector3.new(0.7, 2.6 - math.abs(i) * 0.5, 0.7), at * CFrame.new(i * 0.5, 0.9, (i % 2) * 0.4) * CFrame.Angles(0, 0, i * -0.25), hex("6fdc50"):Lerp(hex("38d8a0"), math.abs(i) * 0.25))
				end
			elseif kind == 1 then
				k:cyl(2.6, 0.3, at * CFrame.new(0, 1.3, 0), hex("5fc24a"))
				for i = 1, 5 do
					local a = i / 5 * 2 * math.pi
					k:cyl(0.3, 1.05, at * CFrame.new(math.sin(a) * 0.75, 2.7, math.cos(a) * 0.75), color)
				end
				k:ball(0.8, at * CFrame.new(0, 2.8, 0), hex("fff08a"))
				k:ball(Vector3.new(1.4, 0.3, 0.6), at * CFrame.new(0.6, 0.6, 0) * CFrame.Angles(0, 0, 0.5), hex("6fdc50"))
			else
				for i = 0, 2 do
					local size = 1.9 - i * 0.45
					k:ball(Vector3.new(size * 1.25, size, size * 1.1), at * CFrame.new(i * 1.3 - 1, size * 0.36, i % 2 * 0.9), color:Lerp(WHITE, i * 0.2))
				end
			end
		end
	end
end

-- Bord de la place : perles, bornes lumineuses et guirlandes de fanions, sans fermer les passages
local function plaza(k: any)
	local edge = Config.Map.plaza
	for i = 0, 71 do
		local degrees = i * 5
		if math.abs((degrees % 60) - 30) > 9 then
			k:ball(1.3, CFrame.new(polar(degrees, edge - 0.4, 1.1)), CANDY[i % 6 + 1])
		end
	end
	local posts = {}
	for i = 0, 11 do
		local degrees = 15 + i * 30
		local post = k:at(facing(degrees, edge - 1.6, 1))
		local color = CANDY[i % 6 + 1]
		solid(post:cyl(1, 2.6, CFrame.new(0, 0.5, 0), hex("5a3bd6")))
		for s = 0, 5 do
			solid(post:cyl(2.05, 0.9, CFrame.new(0, 2 + s * 2, 0), if s % 2 == 0 then WHITE else color))
		end
		post:cyl(0.6, 1.8, CFrame.new(0, 13.2, 0), hex("ffd43b"))
		post:ball(2.5, CFrame.new(0, 14.5, 0), hex("fff2a8"), NEON)
		posts[i] = polar(degrees, edge - 1.6, 13.6)
	end
	for i = 0, 11 do
		local from, to = posts[i], posts[(i + 1) % 12]
		local previous = from
		for s = 1, 9 do
			local t = s / 9
			local point = from:Lerp(to, t) - Vector3.new(0, math.sin(t * math.pi) * 2.2, 0)
			k:rod(previous, point, 0.18, INK)
			if s < 9 then
				local at = CFrame.lookAt(point, Vector3.new(0, point.Y, 0))
				local color = CANDY[(i + s) % 6 + 1]
				if s % 2 == 0 then
					k:ball(0.85, at * CFrame.new(0, -0.5, 0), hex("fff2a8"), NEON)
				else
					k:box(Vector3.new(1.5, 0.9, 0.12), at * CFrame.new(0, -0.5, 0), color)
					k:box(Vector3.new(1.06, 1.06, 0.12), at * CFrame.new(0, -0.95, 0.01) * CFrame.Angles(0, 0, math.pi / 4), color)
				end
			end
			previous = point
		end
	end
end

-- Chemins : galets de couleur des deux côtés, petites lampes champignon
local function paths(k: any)
	local map = Config.Map
	for slot = 1, Config.MaxPlayers do
		local degrees = (slot - 0.5) * 60
		local color = Color3.fromRGB(table.unpack(map.standColors[slot]))
		local axis = k:at(facing(degrees, 0.01) * CFrame.Angles(0, 0, 0))
		for _, side in { -1, 1 } do
			for i = 0, 3 do
				axis:ball(Vector3.new(1.5, 1.1, 1.9), CFrame.new(side * 7.2, 0.5, 54.5 + i * 4.2), if i % 2 == 0 then color else WHITE)
			end
			local lamp = axis:at(CFrame.new(side * 9, 0, 69))
			lamp:cone(3, 1.3, 0.8, 3, CFrame.new(), { WHITE })
			lamp:ball(Vector3.new(3.4, 2, 3.4), CFrame.new(0, 3.3, 0), color)
			lamp:cyl(0.3, 2.6, CFrame.new(0, 2.7, 0), hex("fff2a8"), NEON)
		end
	end
end

-- Bord de la carte : les cubes géants prennent vie
local function border(k: any)
	local map = Config.Map
	local count = 44
	for i = 1, count do
		local degrees = i / count * 360
		local height = 12 + (i * 7 % 5) * 3
		local at = facing(degrees, map.ground - 12.5, height / 2)
		local color = Color3.fromRGB(table.unpack(map.standColors[i % 6 + 1]))
		local kind = i % 4
		if kind == 0 then
			k:face(height * 0.11, at, color:Lerp(hex("ff5fb0"), 0.5))
		elseif kind == 1 then
			k:star(height * 0.55, at * CFrame.new(0, -height * 0.05, 0), color)
		elseif kind == 2 then
			for x = -1, 1 do
				for y = -1, 1, 2 do
					k:disc(0.4, height * 0.17, at * CFrame.new(x * 5.4, y * height * 0.15, 0), CANDY[(x + y + i) % 6 + 1])
				end
			end
		else
			k:ring(height * 0.2, 0.9, 16, at * CFrame.Angles(math.pi / 2, 0, 0), { color })
			k:disc(0.5, height * 0.2, at, color)
		end
		k:box(Vector3.new(24.4, 0.7, 0.5), at * CFrame.new(0, height / 2 - 0.6, 0.4), color:Lerp(WHITE, 0.35))
		-- Buisson de gélatine au pied
		if i % 2 == 0 then
			k:ball(Vector3.new(5, 3.4, 3.4), at * CFrame.new(11, 1 - height / 2, -1), hex("6fdc50"))
			k:ball(Vector3.new(3.4, 2.4, 2.8), at * CFrame.new(14, 0.8 - height / 2, -1.6), hex("8ae63c"))
		end
	end
end

local function balloon(k: any, cf: CFrame, scale: number, color: Color3, stripe: Color3)
	local b = k:at(cf, scale)
	b:ball(Vector3.new(16, 14, 16), CFrame.new(0, 14, 0), color)
	for i = 0, 3 do
		b:ball(Vector3.new(4, 14.3, 16.3), CFrame.new(0, 14, 0) * CFrame.Angles(0, i * math.pi / 4, 0), stripe)
	end
	b:cone(4.4, 4.6, 11, 4, CFrame.new(0, 5.4, 0), { color, stripe })
	b:face(1.7, CFrame.new(0, 14.6, -8.3), hex("ff8fd0"))
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			b:rod(Vector3.new(x * 1.6, 1.6, z * 1.6), Vector3.new(x * 2, 6, z * 2), 0.2, INK)
		end
	end
	b:box(Vector3.new(4.2, 3, 4.2), CFrame.new(0, 0, 0), hex("c98146"))
	b:box(Vector3.new(4.6, 0.6, 4.6), CFrame.new(0, 1.5, 0), hex("ffd43b"))
end

local function island(k: any, cf: CFrame, scale: number, i: number)
	local s = k:at(cf, scale)
	s:cyl(3, 26, CFrame.new(0, -1.5, 0), hex("8be05a"))
	s:cone(12, 5, 24, 6, CFrame.new(0, -14.6, 0), { hex("c98be0"), hex("aa69ff") })
	for n = 1, 9 do
		local a = n / 9 * 2 * math.pi
		s:ball(5.4, CFrame.new(math.sin(a) * 12, -1.6 - n % 3, math.cos(a) * 12), hex("8be05a"))
	end
	-- Une presse miniature ou une sucette, et une cascade de slime
	if i % 2 == 0 then
		for _, side in { -1, 1 } do
			s:cyl(14, 2, CFrame.new(side * 6, 7, 0), hex("ff3d5e"))
		end
		s:box(Vector3.new(17, 3.4, 5), CFrame.new(0, 14.6, 0), hex("ffd43b"))
		s:cyl(6, 2, CFrame.new(0, 10.6, 0), hex("d6dcee"))
		s:cyl(2, 9, CFrame.new(0, 7, 0), hex("38b4ff"))
		s:ball(Vector3.new(8, 3.4, 8), CFrame.new(0, 1.8, 0), hex("ff5fb0"))
	else
		s:cyl(12, 1.4, CFrame.new(0, 6, 0), WHITE)
		for r = 0, 3 do
			s:disc(2 + r * 0.3, 12 - r * 3, CFrame.new(0, 15, 0), if r % 2 == 0 then CANDY[i % 6 + 1] else WHITE)
		end
		s:ball(6, CFrame.new(-7, 1.6, 2), hex("4fc24a"))
	end
	s:box(Vector3.new(5, 20, 1.4), CFrame.new(3, -9, -13), hex("7dea3a"))
	s:ball(Vector3.new(6, 4, 3), CFrame.new(3, 0, -12.6), hex("7dea3a"))
	s:ball(Vector3.new(5, 5, 2.4), CFrame.new(3, -19, -13), hex("7dea3a"))
end

local function horizon(k: any)
	-- Montagnes de glace, derrière les cubes
	for i = 1, 16 do
		local degrees = i * 22.5 + 8
		local size = 46 + i * 13 % 5 * 9
		local flavor = ({ hex("ffb8dd"), hex("b8f0dc"), hex("cdbcff"), hex("ffe2a8") })[i % 4 + 1]
		local at = CFrame.new(polar(degrees, 222 + i % 3 * 12, -6))
		k:cone(size, size * 1.35, size * 0.34, 8, at, { flavor, flavor:Lerp(WHITE, 0.16) })
		k:ball(size * 0.42, at * CFrame.new(0, size * 0.98, 0), WHITE)
		for n = 1, 6 do
			local a = n / 6 * 2 * math.pi
			k:ball(size * 0.2, at * CFrame.new(math.sin(a) * size * 0.24, size * (0.74 - n % 2 * 0.08), math.cos(a) * size * 0.24), WHITE)
		end
		k:ball(size * 0.13, at * CFrame.new(0, size * 1.18, 0), hex("ff3d5e"))
	end
	for i = 1, 5 do
		balloon(k, facing(i * 72 + 24, 128 + i % 2 * 26, 58 + i % 3 * 13), 1 + i % 2 * 0.35, CANDY[i], CANDY[i % 6 + 1]:Lerp(WHITE, 0.45))
	end
	for i = 1, 4 do
		island(k, facing(i * 90 + 48, 176, 62 + i % 2 * 14), 1 + i % 2 * 0.25, i)
	end
end

function Ambiance.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Ambiance"
	local function kit(name: string)
		return Pieces.new(folder, name, CFrame.identity)
	end
	splats(kit("Eclaboussures"), Random.new(41))
	scatter(kit("Verdure"), Random.new(42))
	plaza(kit("BordPlace"))
	paths(kit("Chemins"))
	border(kit("BordCarte"))
	horizon(kit("Lointain"))
	folder.Parent = root
end

return Ambiance
