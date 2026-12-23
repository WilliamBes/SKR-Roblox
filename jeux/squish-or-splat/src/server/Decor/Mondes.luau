-- Un petit monde derrière chaque stand, un par famille de jouets, et l'usine à jouets pour le sixième.
-- Repère d'un monde : son milieu, au sol, tourné vers la place. Environ 50 de large et 40 de profondeur.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Attractions = require(script.Parent.Attractions)
local Pieces = require(script.Parent.Pieces)

local Mondes = {}

local hex = Color3.fromHex
local WHITE, INK = Pieces.WHITE, Pieces.INK
local solid, shadow = Pieces.solid, Pieces.shadow
local NEON = Enum.Material.Neon
local CANDY = { hex("ff5fb0"), hex("ffd43b"), hex("38d8ff"), hex("8ae63c"), hex("aa69ff"), hex("ff8a3c") }

-- Sol du monde : une flaque aux bords ronds
local function floor(k: any, color: Color3, edge: Color3)
	for i, blob in { { 0, 0, 40 }, { -14, 3, 27 }, { 15, 2, 28 }, { -7, -5, 23 }, { 8, -4, 24 } } do
		k:cyl(0.3, blob[3] + 2, CFrame.new(blob[1], 0.2 + i * 0.004, blob[2]), edge)
		k:cyl(0.3, blob[3], CFrame.new(blob[1], 0.25 + i * 0.004, blob[2]), color)
	end
end

local function snack(k: any)
	local random = Random.new(31)
	floor(k, hex("ffe9c9"), hex("ff9ed0"))
	-- Cupcake géant
	local cake = k:at(CFrame.new(-13, 0.3, 3))
	solid(cake:cyl(7, 11, CFrame.new(0, 3.5, 0), hex("ff8a3c")))
	for i = 1, 16 do
		cake:cyl(7, 1.7, CFrame.Angles(0, i / 16 * 2 * math.pi, 0) * CFrame.new(0, 3.5, 5.3), if i % 2 == 0 then hex("ffc48a") else hex("ff8a3c"))
	end
	for i = 0, 3 do
		cake:ring(5 - i * 1.4, 4, 12, CFrame.new(0, 8 + i * 2.4, 0), { if i % 2 == 0 then hex("ff9ed0") else hex("ffb8dd") })
	end
	shadow(cake:ball(4.4, CFrame.new(0, 17.4, 0), hex("ff3d5e")))
	cake:rod(Vector3.new(0, 19, 0), Vector3.new(1.4, 22, 0), 0.4, hex("5aa832"))
	cake:face(1, CFrame.new(0, 4, -6.1), hex("ff5fb0"))
	for i = 1, 24 do
		local a, level = random:NextNumber(0, 6.28), random:NextInteger(0, 2)
		cake:box(Vector3.new(0.35, 0.35, 1.2), CFrame.new(math.sin(a) * (6.3 - level * 1.4), 9 + level * 2.4, math.cos(a) * (6.3 - level * 1.4)) * CFrame.Angles(random:NextNumber(0, 3), random:NextNumber(0, 3), 0), CANDY[i % 6 + 1])
	end
	-- Cornet de glace
	local cone = k:at(CFrame.new(13, 0.3, 5))
	cone:cone(11, 2.4, 9, 9, CFrame.new(), { hex("e9a35c"), hex("d98d45") })
	solid(cone:cyl(11, 5, CFrame.new(0, 5.5, 0), hex("e9a35c")))
	for i, color in { hex("ff9ed0"), hex("fff0dc"), hex("8a5a3a") } do
		shadow(cone:ball(10.5 - i * 1.3, CFrame.new((i - 2) * 0.9, 8.6 + i * 5, 0), color))
	end
	for i = 1, 10 do
		local a = i / 10 * 2 * math.pi
		cone:ball(2.4, CFrame.new(math.sin(a) * 4.2 - 0.9, 11.4 - i % 3 * 0.6, math.cos(a) * 4.2), hex("ff9ed0"))
	end
	cone:rod(Vector3.new(2, 24, 0), Vector3.new(5, 32, 0), 1.3, hex("c98146"))
	-- Donuts plantés, sucres d'orge, bonbons
	Attractions.donut(k, 3.2, CFrame.new(-23.5, 4.6, -3) * CFrame.Angles(math.rad(-80), 0, 0.2), hex("38d8ff"), random)
	Attractions.donut(k, 2.3, CFrame.new(22, 1.2, -3), hex("aa69ff"), random)
	Attractions.donut(k, 2.3, CFrame.new(22.5, 3.2, -3.2) * CFrame.Angles(0.15, 0, 0.1), hex("ff5fb0"), random)
	for i, x in { -24, -5.5, 5.5, 23 } do
		local cane = k:at(CFrame.new(x, 0.2, 8 + i % 2 * 3))
		for s = 0, 8 do
			cane:cyl(1.55, 1.7, CFrame.new(0, 0.75 + s * 1.5, 0), if s % 2 == 0 then WHITE else hex("ff3d5e"))
		end
		for s = 0, 6 do
			local a = s / 6 * math.pi
			cane:ball(1.75, CFrame.new(2.2 - math.cos(a) * 2.2, 13.6 + math.sin(a) * 2.2, 0), if s % 2 == 0 then WHITE else hex("ff3d5e"))
		end
	end
	for i = 1, 12 do
		local at = CFrame.new(random:NextNumber(-22, 22), 0.9, random:NextNumber(-13, -4)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
		local color = CANDY[i % 6 + 1]
		k:ball(1.6, at, color)
		k:wedge(Vector3.new(1, 0.9, 0.9), at * CFrame.new(1.1, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), color:Lerp(WHITE, 0.4))
		k:wedge(Vector3.new(1, 0.9, 0.9), at * CFrame.new(-1.1, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), color:Lerp(WHITE, 0.4))
	end
end

local function mushroom(k: any, offset: CFrame, scale: number, color: Color3)
	local m = k:at(offset, scale)
	m:cone(4, 2.6, 1.9, 3, CFrame.new(), { hex("fff0dc") })
	shadow(m:ball(Vector3.new(7, 4.6, 7), CFrame.new(0, 4.6, 0), color))
	m:cyl(0.5, 6.2, CFrame.new(0, 4.1, 0), hex("ffe2c4"))
	for i = 1, 6 do
		local a = i / 6 * 2 * math.pi
		m:ball(Vector3.new(1.3, 0.7, 1.3), CFrame.new(math.sin(a) * 2.2, 6.2, math.cos(a) * 2.2), WHITE)
	end
	m:ball(Vector3.new(1.5, 0.6, 1.5), CFrame.new(0, 6.8, 0), WHITE)
end

local function tree(k: any, offset: CFrame, scale: number, leaf: Color3, fruit: Color3)
	local t = k:at(offset, scale)
	solid(t:cyl(9, 2, CFrame.new(0, 4.5, 0), hex("a5673a")))
	for i = 0, 3 do
		local a = i / 4 * 2 * math.pi + 0.5
		t:rod(Vector3.new(0, 1.4, 0), Vector3.new(math.sin(a) * 2, 0, math.cos(a) * 2), 0.9, hex("a5673a"))
		t:rod(Vector3.new(0, 7, 0), Vector3.new(math.sin(a) * 3, 9.6, math.cos(a) * 3), 0.7, hex("a5673a"))
	end
	for i = 0, 4 do
		local a = i / 5 * 2 * math.pi
		shadow(t:ball(6.4, CFrame.new(math.sin(a) * 3.4, 11 + i % 2, math.cos(a) * 3.4), leaf:Lerp(WHITE, i % 3 * 0.09)))
	end
	shadow(t:ball(7, CFrame.new(0, 14.4, 0), leaf:Lerp(WHITE, 0.2)))
	for i = 0, 6 do
		local a = i * 2.4
		t:ball(1.1, CFrame.new(math.sin(a) * 5.8, 10.6 + i % 4 * 1.2, math.cos(a) * 5.8), fruit)
	end
end

local function wild(k: any)
	local random = Random.new(32)
	floor(k, hex("8be05a"), hex("5fbf3a"))
	tree(k, CFrame.new(-16, 0.3, 6), 1.25, hex("4fc24a"), hex("ff3d5e"))
	tree(k, CFrame.new(18, 0.3, 7), 1.05, hex("ff8fd0"), hex("ffe14a"))
	tree(k, CFrame.new(3, 0.3, 11), 0.9, hex("6fdc50"), hex("ff8a3c"))
	mushroom(k, CFrame.new(-6, 0.3, 3), 1.35, hex("ff4f6d"))
	mushroom(k, CFrame.new(-1.5, 0.3, 6), 0.8, hex("ffb02e"))
	mushroom(k, CFrame.new(23, 0.3, -2), 0.75, hex("aa69ff"))
	mushroom(k, CFrame.new(-23, 0.3, -3), 0.7, hex("ff4f6d"))
	-- Mare, nénuphars et grenouille
	k:cyl(0.3, 14.5, CFrame.new(9, 0.34, -4), hex("e9d9a8"))
	k:cyl(0.3, 13, CFrame.new(9, 0.4, -4), hex("38c4ff")).Reflectance = 0.15
	for i, at in { Vector3.new(6, 0.6, -6), Vector3.new(12, 0.6, -5), Vector3.new(8.6, 0.6, -1) } do
		k:cyl(0.2, 3.2, CFrame.new(at), hex("4fc24a"))
		if i ~= 2 then
			k:cone(1, 1.6, 0.5, 3, CFrame.new(at), { hex("ff9ed0"), WHITE })
		end
	end
	local frog = k:at(CFrame.new(12, 0.7, -5) * CFrame.Angles(0, 0.4, 0))
	frog:ball(Vector3.new(2.6, 1.9, 2.4), CFrame.new(0, 0.9, 0), hex("5fe04a"))
	for _, side in { -1, 1 } do
		frog:ball(1, CFrame.new(side * 0.75, 1.9, -0.4), hex("5fe04a"))
		frog:ball(0.6, CFrame.new(side * 0.75, 2, -0.75), INK)
		frog:ball(Vector3.new(1, 0.7, 1.6), CFrame.new(side * 1.3, 0.4, 0), hex("4fc24a"))
	end
	for i = 1, 11 do
		local a = i / 11 * 2 * math.pi
		k:ball(Vector3.new(1.8, 1.2, 1.5) * random:NextNumber(0.7, 1.2), CFrame.new(9 + math.sin(a) * 7.2, 0.6, -4 + math.cos(a) * 7.2), hex("b9b4cf"))
	end
	-- Roseaux, buissons
	for i = 1, 6 do
		local x, z = 15 + i % 3 * 0.7, -2 + i * 0.7
		k:rod(Vector3.new(x, 0, z), Vector3.new(x + 0.3, 4 + i % 3, z), 0.2, hex("4fa83a"))
		k:cyl(1.4, 0.55, CFrame.new(x + 0.3, 4 + i % 3, z), hex("8a5a3a"))
	end
	for i = 1, 7 do
		local x, z = random:NextNumber(-23, 0), random:NextNumber(-11, -3)
		for j = -1, 1 do
			k:ball(2.6 - math.abs(j) * 0.6, CFrame.new(x + j * 1.4, 1, z), hex("4fc24a"):Lerp(WHITE, i % 3 * 0.12))
		end
	end
end

local function gear(k: any, radius: number, offset: CFrame, color: Color3)
	k:disc(radius * 0.3, radius * 1.7, offset, color)
	k:disc(radius * 0.34, radius * 0.9, offset, color:Lerp(WHITE, 0.45))
	k:disc(radius * 0.38, radius * 0.4, offset, INK)
	for i = 1, 10 do
		k:box(Vector3.new(0.34, 0.4, 0.3) * radius, offset * CFrame.Angles(0, 0, i / 10 * 2 * math.pi) * CFrame.new(0, radius * 0.95, 0), color)
	end
end

local function gadget(k: any)
	floor(k, hex("cfeeff"), hex("2fa8e0"))
	-- Robot
	local r = k:at(CFrame.new(-13, 0.3, 4))
	local steel, blue = hex("d6dcee"), hex("38b4ff")
	for _, side in { -1, 1 } do
		solid(r:box(Vector3.new(3.6, 2, 5), CFrame.new(side * 3, 1, -0.6), blue))
		for i = 0, 2 do
			r:cyl(0.9, 2.4 - i % 2 * 0.5, CFrame.new(side * 3, 2.6 + i * 0.9, 0), steel)
		end
		r:ball(3, CFrame.new(side * 6.2, 11.6, 0), blue)
		for i = 0, 4 do
			r:ball(1.7, CFrame.new(side * (6.9 + i * 0.5), 10.4 + (if side == 1 then i * 1.5 else -i * 1.4), -i * 0.2), steel)
		end
		local hand = CFrame.new(side * 9.4, if side == 1 then 18 else 3.6, -1)
		r:ring(1.3, 0.9, 8, hand * CFrame.Angles(math.pi / 2, 0, 0), { blue })
		r:ball(1.6, CFrame.new(side * 4.6, 17.6, 0), hex("ffd43b"))
	end
	solid(r:box(Vector3.new(10, 8, 6.4), CFrame.new(0, 9, 0), steel))
	r:box(Vector3.new(7.4, 4.6, 0.4), CFrame.new(0, 9.4, -3.3), INK)
	for i = -2, 2 do
		r:box(Vector3.new(0.9, 1 + (i + 2) * 0.6, 0.3), CFrame.new(i * 1.3, 8 + (i + 2) * 0.3, -3.55), CANDY[i + 3], NEON)
	end
	r:cyl(1.4, 2.6, CFrame.new(0, 13.6, 0), INK)
	shadow(r:box(Vector3.new(8.4, 6.4, 6), CFrame.new(0, 17.4, 0), blue))
	r:box(Vector3.new(7, 5, 0.4), CFrame.new(0, 17.4, -3.1), hex("eafcff"))
	r:face(0.9, CFrame.new(0, 17.4, -3.4), hex("ff8fd0"))
	r:cyl(3, 0.4, CFrame.new(0, 22, 0), steel)
	r:ball(1.7, CFrame.new(0, 24, 0), hex("ff3d5e"), NEON)
	-- Manette géante, debout
	local pad = k:at(CFrame.new(13, 9.6, 6) * CFrame.Angles(math.rad(12), 0, 0))
	local shell = hex("8f7bff")
	shadow(pad:box(Vector3.new(15, 8, 3), CFrame.new(), shell))
	for _, side in { -1, 1 } do
		shadow(pad:disc(3.1, 9, CFrame.new(side * 7.4, 0, 0), shell))
		pad:ball(Vector3.new(5.4, 9, 3.6), CFrame.new(side * 9, -4.4, 0) * CFrame.Angles(0, 0, side * 0.35), shell)
		pad:disc(1, 3.6, CFrame.new(side * 3.2, -2.4, -1.7), INK)
		pad:ball(Vector3.new(2.8, 2.8, 1.4), CFrame.new(side * 3.2, -2.4, -2.6), hex("55408a"))
		pad:box(Vector3.new(4.6, 1.2, 1.6), CFrame.new(side * 7, 4.7, 0.3), INK)
	end
	pad:box(Vector3.new(4.4, 1.4, 0.8), CFrame.new(-7.6, 0.8, -1.8), WHITE)
	pad:box(Vector3.new(1.4, 4.4, 0.8), CFrame.new(-7.6, 0.8, -1.8), WHITE)
	for i = 0, 3 do
		local a = i * math.pi / 2
		pad:ball(Vector3.new(1.6, 1.6, 1), CFrame.new(7.6 + math.sin(a) * 1.7, 0.8 + math.cos(a) * 1.7, -1.7), CANDY[i + 1], NEON)
	end
	pad:box(Vector3.new(1.4, 0.6, 0.5), CFrame.new(-1.2, 1.4, -1.6), WHITE)
	pad:box(Vector3.new(1.4, 0.6, 0.5), CFrame.new(1.2, 1.4, -1.6), WHITE)
	solid(k:box(Vector3.new(16, 3, 6), CFrame.new(13, 1.5, 7), hex("2fa8e0")))
	-- Engrenages, piles, ampoule
	gear(k, 4.4, CFrame.new(25, 4.4, 8), hex("ffd43b"))
	gear(k, 2.8, CFrame.new(-24, 2.8, 5), hex("ff8a3c"))
	gear(k, 2.4, CFrame.new(23, 2.4, -3), hex("ff5fb0"))
	for i, x in { -22.5, 7, 10.4 } do
		local b = k:at(CFrame.new(x, 0.3, -5 + i % 2 * 2))
		solid(b:cyl(5, 3, CFrame.new(0, 2.5, 0), INK))
		b:cyl(1.6, 3.06, CFrame.new(0, 4.3, 0), hex("ffd43b"))
		b:cyl(0.6, 1.2, CFrame.new(0, 5.3, 0), steel)
		b:box(Vector3.new(0.4, 1.4, 0.2), CFrame.new(0, 2.2, -1.5), hex("8ae63c"), NEON)
		b:box(Vector3.new(1.4, 0.4, 0.2), CFrame.new(0, 2.2, -1.5), hex("8ae63c"), NEON)
	end
	for i = 0, 11 do
		k:cyl(0.12, 0.8, CFrame.new(-19 + i * 3.4, 0.5, -10 + i % 2 * 1.5), CANDY[i % 6 + 1], NEON)
	end
end

local function pumpkin(k: any, offset: CFrame, scale: number)
	local p = k:at(offset, scale)
	for i = 0, 5 do
		shadow(p:ball(Vector3.new(3.4, 5.4, 6.8), CFrame.new(0, 2.6, 0) * CFrame.Angles(0, i * math.pi / 6, 0), if i % 2 == 0 then hex("ff8a1f") else hex("ff9d3c")))
	end
	p:rod(Vector3.new(0, 5, 0), Vector3.new(0.6, 6.8, 0.2), 0.9, hex("5a8a3a"))
	for _, side in { -1, 1 } do
		p:wedge(Vector3.new(0.4, 1.3, 1), CFrame.new(side * 1.2, 3.4, -3.05) * CFrame.Angles(0, side * math.pi / 2, 0), hex("fff08a"), NEON)
	end
	for i = -2, 2 do
		p:box(Vector3.new(0.65, 0.65, 0.4), CFrame.new(i * 0.72, 1.7 + i * i * 0.13, -3.2 + math.abs(i) * 0.14) * CFrame.Angles(0, 0, math.pi / 4), hex("fff08a"), NEON)
	end
end

local function ghost(k: any, offset: CFrame, scale: number)
	local g = k:at(offset, scale)
	local white = hex("f4f0ff")
	shadow(g:ball(5, CFrame.new(0, 6, 0), white))
	g:cyl(4, 5, CFrame.new(0, 4, 0), white)
	for i = 1, 8 do
		local a = i / 8 * 2 * math.pi
		g:ball(1.9, CFrame.new(math.sin(a) * 1.7, 2, math.cos(a) * 1.7), white)
	end
	for _, side in { -1, 1 } do
		g:ball(Vector3.new(1.3, 2.4, 1.3), CFrame.new(side * 2.8, 4.6, -0.6) * CFrame.Angles(0, 0, side * 0.8), white)
	end
	g:face(0.7, CFrame.new(0, 6, -2.45), hex("ffb0dd"))
end

local function spooky(k: any)
	floor(k, hex("8a6fd0"), hex("5a3f9c"))
	-- Petit manoir de travers
	local h = k:at(CFrame.new(14, 0.3, 7) * CFrame.Angles(0, 0, 0.03))
	local wall, roof = hex("7a58c8"), hex("3a2a5c")
	solid(h:box(Vector3.new(15, 11, 9), CFrame.new(0, 5.5, 0), wall))
	for i = 0, 4 do
		h:box(Vector3.new(15.3, 0.3, 9.3), CFrame.new(0, 1.6 + i * 2.2, 0), wall:Lerp(INK, 0.2))
	end
	for _, side in { -1, 1 } do
		shadow(h:wedge(Vector3.new(11, 6, 8.6), CFrame.new(side * 4.3, 14, 0) * CFrame.Angles(0, side * -math.pi / 2, 0), roof))
		h:cyl(15, 5, CFrame.new(side * 7.4, 7.5, -2.6), wall:Lerp(WHITE, 0.1))
		h:cone(7, 6.8, 0.8, 7, CFrame.new(side * 7.4, 15, -2.6), { roof, roof:Lerp(WHITE, 0.12) })
		h:ball(1, CFrame.new(side * 7.4, 22.4, -2.6), hex("ffd43b"), NEON)
		for i = 0, 1 do
			h:disc(0.4, 2.3, CFrame.new(side * 7.4, 6 + i * 5, -5), hex("fff08a"), NEON)
			h:box(Vector3.new(0.25, 2.3, 0.2), CFrame.new(side * 7.4, 6 + i * 5, -5.25), roof)
			h:box(Vector3.new(2.3, 0.25, 0.2), CFrame.new(side * 7.4, 6 + i * 5, -5.25), roof)
		end
	end
	h:box(Vector3.new(4, 5, 0.6), CFrame.new(0, 2.5, -4.6), roof)
	h:disc(0.6, 4, CFrame.new(0, 5, -4.6), roof)
	h:ball(0.5, CFrame.new(1.2, 2.6, -5), hex("ffd43b"))
	for _, side in { -1, 1 } do
		h:ball(Vector3.new(1.8, 2.4, 0.5), CFrame.new(side * 2.6, 9, -4.6), hex("fff08a"), NEON)
		h:ball(Vector3.new(0.7, 1, 0.4), CFrame.new(side * 2.4, 8.8, -4.85), INK)
	end
	-- Arbre tordu et lanternes
	local t = k:at(CFrame.new(-16, 0.3, 7))
	local bark = hex("4a3370")
	local points = { Vector3.new(0, 0, 0), Vector3.new(1, 5, 0), Vector3.new(-0.6, 10, 0), Vector3.new(1.4, 15, 0), Vector3.new(4, 18, 0) }
	for i = 1, #points - 1 do
		shadow(t:rod(points[i], points[i + 1], 3 - i * 0.5, bark))
		t:ball(3 - i * 0.5, CFrame.new(points[i + 1]), bark)
	end
	for i, branch in { { 2, -7, 11 }, { 3, 7, 14 }, { 3, -6, 16 }, { 2, 6, 8.6 } } do
		local tip = Vector3.new(branch[2], branch[3], i % 2 * -2)
		t:rod(points[branch[1]], tip, 0.9, bark)
		t:rod(tip, tip + Vector3.new(math.sign(tip.X) * 1.4, 2, 0), 0.5, bark)
		t:rod(tip, tip - Vector3.new(0, 1.8, 0), 0.15, INK)
		t:ball(1.8, CFrame.new(tip - Vector3.new(0, 2.6, 0)), CANDY[i], NEON)
	end
	pumpkin(k, CFrame.new(-9, 0.3, -1), 1.35)
	pumpkin(k, CFrame.new(-15, 0.3, -4) * CFrame.Angles(0, 0.4, 0), 0.7)
	pumpkin(k, CFrame.new(20, 0.3, -5) * CFrame.Angles(0, -0.3, 0), 0.8)
	ghost(k, CFrame.new(-25, 9, 9), 1.1)
	ghost(k, CFrame.new(-23, 0.6, -2) * CFrame.Angles(0, -0.3, 0), 0.8)
	-- Pierres tombales et bougies
	for i = 0, 3 do
		local at = CFrame.new(1.5 + i * 5, 0.3, -8 + i % 2 * 2) * CFrame.Angles(0, 0, (i % 2 - 0.5) * 0.2)
		solid(k:box(Vector3.new(3, 3, 0.9), at * CFrame.new(0, 1.5, 0), hex("b9b4cf")))
		k:disc(0.9, 3, at * CFrame.new(0, 3, 0), hex("b9b4cf"))
		k:face(0.4, at * CFrame.new(0, 2.8, -0.5))
		k:cyl(1.2, 0.6, at * CFrame.new(2.3, 0.6, 0), hex("fff0dc"))
		k:ball(Vector3.new(0.4, 0.8, 0.4), at * CFrame.new(2.3, 1.6, 0), hex("ffb02e"), NEON)
	end
end

local function cosmic(k: any)
	local random = Random.new(35)
	floor(k, hex("5a4aa8"), hex("38d8ff"))
	-- Fusée
	local r = k:at(CFrame.new(-11, 0.3, 5))
	local red = hex("ff3d5e")
	solid(r:cyl(1, 11, CFrame.new(0, 0.5, 0), INK))
	r:ring(5.2, 0.6, 16, CFrame.new(0, 1.1, 0), { hex("ffd43b"), INK })
	r:cone(2.4, 3.4, 5, 3, CFrame.new(0, 2, 0), { hex("9aa6c8") })
	solid(r:cyl(12, 7, CFrame.new(0, 10.4, 0), WHITE))
	r:cyl(1.2, 7.3, CFrame.new(0, 5.4, 0), red)
	r:cyl(1, 7.3, CFrame.new(0, 15.6, 0), hex("38d8ff"))
	r:cone(8, 7, 0.9, 9, CFrame.new(0, 16.4, 0), { red })
	r:ball(1.4, CFrame.new(0, 25, 0), hex("ffd43b"), NEON)
	for i = 0, 2 do
		local fin = CFrame.Angles(0, i * 2 * math.pi / 3 + math.pi / 6, 0)
		shadow(r:wedge(Vector3.new(0.9, 7, 4), fin * CFrame.new(0, 5.4, 5) * CFrame.Angles(0, math.pi, 0), red))
		r:box(Vector3.new(0.9, 2.4, 1.2), fin * CFrame.new(0, 1.8, 6.4), red)
	end
	r:disc(0.7, 4.4, CFrame.new(0, 11, -3.4), hex("ffd43b"))
	r:disc(0.8, 3.4, CFrame.new(0, 11, -3.5), hex("2a3f8c"))
	r:ball(Vector3.new(2.4, 2.4, 1), CFrame.new(0, 10.7, -3.8), hex("8ae63c"))
	r:face(0.38, CFrame.new(0, 10.8, -4.25))
	-- Planètes sur leurs tiges
	for i, p in { { 10, 13, 9, 9, "ffb02e", "ff5fb0" }, { 18, 22, 8, 11, "aa69ff", "7fe8ff" }, { 23, 9, 2, 6, "8ae63c", "ffffff" } } do
		local at = CFrame.new(p[1], p[2], p[3])
		local color = hex(p[5] :: string)
		k:rod(Vector3.new(p[1], 0, p[3]), Vector3.new(p[1], p[2], p[3]), 0.8, hex("d6dcee"))
		shadow(k:ball(p[4], at, color))
		k:cyl(0.4, p[4] * 1.02, at, color:Lerp(WHITE, 0.4))
		for s = 1, 5 do
			local a, b = s * 1.4, random:NextNumber(-0.7, 0.7)
			k:ball(p[4] * 0.24, at * CFrame.Angles(b, a, 0) * CFrame.new(0, 0, -(p[4] :: number) * 0.43), color:Lerp(INK, 0.2))
		end
		if i < 3 then
			k:ring((p[4] :: number) * 0.85, 0.9, 22, at * CFrame.Angles(0.35, 0, 0.25), { hex(p[6] :: string) }, nil)
		end
	end
	-- Soucoupe et son pilote
	local u = k:at(CFrame.new(13, 5, -5) * CFrame.Angles(0.08, 0, -0.12))
	shadow(u:ball(Vector3.new(11, 2.8, 11), CFrame.new(), hex("d6dcee")))
	u:ring(5, 0.8, 18, CFrame.new(), { hex("ff5fb0") })
	u:ball(Vector3.new(2.8, 3, 2.8), CFrame.new(0, 1.8, 0), hex("8ae63c"))
	u:face(0.42, CFrame.new(0, 2.1, -1.4))
	u:ball(Vector3.new(5.6, 5.4, 5.6), CFrame.new(0, 1.4, 0), hex("bff3ff"), Enum.Material.Glass).Transparency = 0.7
	for i = 1, 8 do
		u:ball(0.8, CFrame.Angles(0, i / 8 * 2 * math.pi, 0) * CFrame.new(0, -0.7, 4), CANDY[i % 6 + 1], NEON)
	end
	u:cone(4.4, 6, 3.4, 4, CFrame.new(0, -5.2, 0), { hex("fff08a") }, NEON)
	for _, p in u.model:GetChildren() do
		if p:IsA("BasePart") and p.Color == hex("fff08a") then
			p.Transparency = 0.75
		end
	end
	-- Cratères et étoiles
	for i = 1, 8 do
		local size = random:NextNumber(1.4, 2.8)
		local at = CFrame.new(-22 + i * 5, 0.3, -11 + i % 3 * 2)
		k:ring(size, 0.9, 10, at, { hex("7a68d0") }, nil)
		k:cyl(0.2, size * 1.8, at, hex("43368a"))
	end
	for _ = 1, 9 do
		k:star(random:NextNumber(1.6, 3), CFrame.new(random:NextNumber(-24, 24), random:NextNumber(14, 30), random:NextNumber(6, 14)), hex("fff08a"), NEON)
	end
end

local function factory(k: any)
	floor(k, hex("ffd9b0"), hex("ff8a3c"))
	-- Le bâtiment, son toit en dents de scie et ses cheminées
	local b = k:at(CFrame.new(3, 0.3, 9))
	local wall, trim = hex("ff8a5c"), hex("ffd43b")
	solid(b:box(Vector3.new(34, 11, 11), CFrame.new(0, 5.5, 0), wall))
	b:box(Vector3.new(34.6, 1.2, 11.6), CFrame.new(0, 0.6, 0), hex("5a3bd6"))
	b:box(Vector3.new(34.6, 1, 11.6), CFrame.new(0, 11, 0), trim)
	for i = -1, 1 do
		shadow(b:wedge(Vector3.new(11, 6, 11), CFrame.new(i * 11.4, 14.4, 0) * CFrame.Angles(0, math.pi / 2, 0), hex("38b4ff")))
	end
	for i = -2, 2 do
		if i ~= 0 then
			b:box(Vector3.new(4.4, 4.4, 0.4), CFrame.new(i * 6.4, 6, -5.6), WHITE)
			b:box(Vector3.new(3.7, 3.7, 0.5), CFrame.new(i * 6.4, 6, -5.65), hex("7fe8ff"))
			b:box(Vector3.new(0.4, 3.8, 0.6), CFrame.new(i * 6.4, 6, -5.7), WHITE)
			b:box(Vector3.new(3.8, 0.4, 0.6), CFrame.new(i * 6.4, 6, -5.7), WHITE)
		end
	end
	for i, x in { -12, -6, 13 } do
		local top = 17 + i * 2.6
		for s = 0, 4 do
			b:cyl(top / 5 * 1.02, 3.6 - s * 0.2, CFrame.new(x, 6 + top * (s + 0.5) / 5, 3), if s % 2 == 0 then WHITE else hex("ff3d5e"))
		end
		b:ring(1.7, 0.8, 10, CFrame.new(x, 6 + top, 3), { trim })
		for s = 0, 2 do
			b:ball(2.6 + s * 1.3, CFrame.new(x + s * 1.6, 8 + top + s * 2.8, 3), hex("ffd6f0"):Lerp(WHITE, s * 0.3))
		end
	end
	-- Porte et tapis roulant : des blocs mystère entrent, des jouets sortent aplatis
	b:box(Vector3.new(8, 7.4, 0.6), CFrame.new(0, 4, -5.7), trim)
	b:box(Vector3.new(6.4, 6, 0.7), CFrame.new(0, 3.6, -5.75), INK)
	solid(k:box(Vector3.new(40, 2, 5), CFrame.new(1, 1.4, -4), hex("3a2a5c")))
	k:box(Vector3.new(40, 0.3, 4), CFrame.new(1, 2.5, -4), hex("55408a"))
	for i = 0, 19 do
		k:box(Vector3.new(0.4, 0.1, 4), CFrame.new(-18 + i * 2, 2.68, -4), hex("8f7bff"))
		if i % 2 == 0 then
			k:disc(0.4, 1.5, CFrame.new(-18 + i * 2, 1.4, -6.6), trim)
		end
	end
	for i = 0, 3 do
		local at = CFrame.new(-17 + i * 4.6, 4.3, -4) * CFrame.Angles(0, i * 0.12 - 0.2, 0)
		local color = CANDY[i + 1]
		shadow(k:box(Vector3.new(3.2, 3.2, 3.2), at, color))
		k:box(Vector3.new(3.4, 0.7, 3.4), at, color:Lerp(WHITE, 0.45))
		k:box(Vector3.new(0.7, 3.4, 3.4), at, color:Lerp(WHITE, 0.45))
	end
	for i = 0, 1 do
		local at = CFrame.new(14.4 + i * 4.3, 3, -4)
		k:ball(Vector3.new(4, 0.9, 4), at, CANDY[5 - i])
		k:ball(Vector3.new(1.2, 0.8, 1.2), at * CFrame.new(-1.2, 0, 1.7), CANDY[5 - i])
		k:ball(Vector3.new(1.2, 0.8, 1.2), at * CFrame.new(1.2, 0, 1.7), CANDY[5 - i])
		k:face(0.4, at * CFrame.new(0, 0.5, -0.2) * CFrame.Angles(math.pi / 2, 0, 0))
	end
	-- La petite presse de la chaîne
	for _, side in { -1, 1 } do
		solid(k:cyl(12, 1.3, CFrame.new(9 + side * 2.6, 6, -4 + side * 2.9), hex("ff3d5e")))
		solid(k:cyl(12, 1.3, CFrame.new(9 - side * 2.6, 6, -4 + side * 2.9), hex("ff3d5e")))
	end
	k:box(Vector3.new(7.4, 2, 8), CFrame.new(9, 12.4, -4), trim)
	k:cyl(5, 1.2, CFrame.new(9, 9.6, -4), hex("d6dcee"))
	k:cyl(1.6, 4.6, CFrame.new(9, 7, -4), hex("38b4ff"))
	gear(k, 2.6, CFrame.new(9, 13, -8.2), hex("ff5fb0"))
	-- Tuyaux
	for i, x in { -21, 23 } do
		for s = 0, 2 do
			k:rod(Vector3.new(x, 0, 6 + s * 2), Vector3.new(x, 9 + s * 2.4, 6 + s * 2), 1.3, CANDY[s + i])
			k:ball(1.5, CFrame.new(x, 9 + s * 2.4, 6 + s * 2), CANDY[s + i])
			k:rod(Vector3.new(x, 9 + s * 2.4, 6 + s * 2), Vector3.new(x - math.sign(x) * 7, 9 + s * 2.4, 6 + s * 2), 1.3, CANDY[s + i])
			k:cyl(0.7, 1.9, CFrame.new(x, 3 + s, 6 + s * 2), WHITE)
		end
	end
end

Mondes.list = { { "Snack", snack }, { "Wild", wild }, { "Gadget", gadget }, { "Spooky", spooky }, { "Cosmic", cosmic }, { "Usine", factory } }

function Mondes.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Mondes"
	for slot, world in Mondes.list do
		local a = (slot - 0.5) / Config.MaxPlayers * 2 * math.pi
		local at = Vector3.new(math.sin(a), 0, math.cos(a)) * (Config.Map.standDistance + 48)
		world[2](Pieces.new(folder, world[1], CFrame.lookAt(at, Vector3.zero)))
	end
	folder.Parent = root
end

return Mondes
