-- Les quatre trouées entre les stands (60, 120, 240 et 300 degrés) : fontaine de slime, machine à pince,
-- boutique de blocs (Config.BlockShop) et distributeur de boules. Les trouées 0 et 180 restent libres pour les classements et le roll.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Pieces = require(script.Parent.Pieces)

local Attractions = {}

local hex = Color3.fromHex
local WHITE, INK = Pieces.WHITE, Pieces.INK
local solid = Pieces.solid
local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
local CANDY = { hex("ff5fb0"), hex("ffd43b"), hex("38d8ff"), hex("8ae63c"), hex("aa69ff"), hex("ff8a3c") }

local function duck(k: any, offset: CFrame, scale: number, color: Color3)
	local d = k:at(offset, scale)
	d:ball(Vector3.new(3, 2.2, 3.8), CFrame.new(0, 1, 0), color)
	d:ball(2.2, CFrame.new(0, 2.8, -0.9), color)
	d:ball(Vector3.new(1.2, 0.45, 1.2), CFrame.new(0, 2.6, -2.1), hex("ff8a1f"))
	d:ball(Vector3.new(0.5, 1.2, 2), CFrame.new(1.4, 1.3, 0.2), color:Lerp(WHITE, 0.25))
	d:ball(Vector3.new(0.5, 1.2, 2), CFrame.new(-1.4, 1.3, 0.2), color:Lerp(WHITE, 0.25))
	d:ball(Vector3.new(1, 1, 1.4), CFrame.new(0, 1.9, 1.8), color)
	for _, side in { -1, 1 } do
		d:ball(0.42, CFrame.new(side * 0.55, 3.2, -1.8), INK)
	end
end

-- Slime qui déborde d'un plateau rond : gouttes de longueurs différentes
local function drips(k: any, radius: number, y: number, count: number, length: number, color: Color3, random: Random)
	for i = 1, count do
		local at = CFrame.Angles(0, i / count * 2 * math.pi, 0) * CFrame.new(0, y, radius)
		local drop = length * random:NextNumber(0.35, 1)
		local width = random:NextNumber(0.9, 1.5)
		k:cyl(drop, width, at * CFrame.new(0, -drop / 2, 0), color)
		k:ball(width * 1.25, at * CFrame.new(0, -drop, 0), color)
	end
end

local function fountain(parent: Instance, cf: CFrame)
	local k = Pieces.new(parent, "FontaineSlime", cf)
	local random = Random.new(11)
	local slime, pink = hex("7dea3a"), hex("ff5fb0")
	solid(k:cyl(1.2, 27, CFrame.new(0, 0.5, 0), hex("5a3bd6")))
	solid(k:cyl(2.2, 23, CFrame.new(0, 1.5, 0), slime)).Reflectance = 0.08
	k:ring(11.8, 2.6, 24, CFrame.new(0, 2.3, 0), { pink, WHITE })
	for i = 1, 12 do
		k:ball(1.5, CFrame.Angles(0, i / 12 * 2 * math.pi, 0) * CFrame.new(0, 1.3, 13.1), CANDY[i % 6 + 1])
	end
	solid(k:cyl(9, 4.4, CFrame.new(0, 6, 0), hex("8f7bff")))
	for i = 0, 3 do
		k:ring(2.3, 0.6, 12, CFrame.new(0, 3.8 + i * 1.8, 0), { hex("ffd43b") })
	end
	k:cyl(1.4, 13, CFrame.new(0, 10.4, 0), pink)
	k:cyl(1.5, 11.4, CFrame.new(0, 10.6, 0), slime)
	k:ring(6.2, 1.4, 18, CFrame.new(0, 11, 0), { slime })
	drips(k, 6.6, 11, 13, 5.5, slime, random)
	k:cyl(5, 2.6, CFrame.new(0, 13.4, 0), hex("8f7bff"))
	k:cyl(1.1, 7, CFrame.new(0, 16, 0), pink)
	k:ring(3.4, 1.1, 12, CFrame.new(0, 16.5, 0), { slime })
	drips(k, 3.6, 16.5, 8, 3.4, slime, random)
	-- Le gros pâté de slime souriant, au sommet
	Pieces.shadow(k:ball(Vector3.new(6.4, 5, 6.4), CFrame.new(0, 18.4, 0), slime))
	k:ball(Vector3.new(4.2, 3.6, 4.2), CFrame.new(0, 20.6, 0), slime)
	k:ball(Vector3.new(2, 2.4, 2), CFrame.new(0.5, 22.6, 0), slime)
	k:ball(Vector3.new(1.4, 1, 0.5), CFrame.new(-1.6, 21.6, -1.5), WHITE)
	k:face(0.8, CFrame.new(0, 18.7, -3.15), hex("ff8fd0"))
	for i, color in { hex("ffd43b"), hex("ff8fd0"), hex("7fe8ff"), hex("ffd43b"), hex("ff8a3c") } do
		local turn = i / 5 * 2 * math.pi
		duck(k, CFrame.Angles(0, turn, 0) * CFrame.new(0, 2.4, 7.9) * CFrame.Angles(0, turn * 2.3, 0), 0.75, color)
	end
	for _ = 1, 14 do
		local a, r = random:NextNumber(0, 6.28), random:NextNumber(4, 10)
		k:ball(random:NextNumber(0.6, 1.6), CFrame.new(math.sin(a) * r, 2.6, math.cos(a) * r), slime:Lerp(WHITE, 0.4))
	end
	-- Bulles
	local source = k:cyl(0.2, 18, CFrame.new(0, 2.6, 0), slime)
	source.Transparency = 1
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(slime:Lerp(WHITE, 0.5))
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.9) })
	bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	bubbles.Lifetime = NumberRange.new(2, 3.5)
	bubbles.Speed = NumberRange.new(2, 4)
	bubbles.Rate = 6
	bubbles.EmissionDirection = Enum.NormalId.Right
	bubbles.Parent = source
end

-- Peluche ronde : corps, oreilles et yeux
local function plush(k: any, offset: CFrame, scale: number, color: Color3, ears: number)
	local p = k:at(offset, scale)
	p:ball(3, CFrame.new(), color)
	p:ball(Vector3.new(1.8, 1.3, 0.6), CFrame.new(0, -0.4, -1.25), color:Lerp(WHITE, 0.5))
	for _, side in { -1, 1 } do
		if ears == 1 then
			p:ball(1.2, CFrame.new(side * 1.1, 1.2, 0), color)
		elseif ears == 2 then
			p:ball(Vector3.new(0.8, 2.6, 0.7), CFrame.new(side * 0.7, 2, 0) * CFrame.Angles(0, 0, side * -0.15), color)
		end
		p:ball(0.5, CFrame.new(side * 0.6, 0.3, -1.3), INK)
	end
end

local function claw(parent: Instance, cf: CFrame)
	local k = Pieces.new(parent, "MachinePince", cf)
	local random = Random.new(5)
	local body, trim, dark = hex("ff3d8f"), hex("ffd43b"), hex("3a2a5c")
	solid(k:box(Vector3.new(21, 1, 17), CFrame.new(0, 0.5, 0), dark))
	solid(k:box(Vector3.new(19, 6.4, 15), CFrame.new(0, 4, 0), body))
	k:box(Vector3.new(19.6, 0.8, 15.6), CFrame.new(0, 7.4, 0), trim)
	k:box(Vector3.new(19.6, 0.8, 15.6), CFrame.new(0, 1.4, 0), trim)
	-- Trappe des lots
	k:box(Vector3.new(6, 3.6, 0.4), CFrame.new(-5, 3.8, -7.55), trim)
	k:box(Vector3.new(5, 2.7, 0.5), CFrame.new(-5, 3.7, -7.6), dark)
	plush(k, CFrame.new(-5.4, 3.3, -7.6), 0.55, hex("38d8ff"), 1)
	k:star(3.4, CFrame.new(5, 3.9, -7.6), trim)
	for _, side in { -1, 1 } do
		for i = -1, 1 do
			k:cyl(0.3, 2.6, CFrame.new(side * 9.6, 4.2, i * 4.6) * CFrame.Angles(0, 0, math.pi / 2), CANDY[i + 3])
		end
	end
	-- Pupitre : manette et gros boutons
	solid(k:box(Vector3.new(12, 1.2, 4), CFrame.new(0, 7.2, -9) * CFrame.Angles(math.rad(-14), 0, 0), hex("8f7bff")))
	solid(k:box(Vector3.new(9, 6, 2.4), CFrame.new(0, 3.4, -8.6), hex("6d4fe0")))
	k:cyl(0.6, 2, CFrame.new(-3, 8, -9), dark)
	k:rod(Vector3.new(-3, 8, -9), Vector3.new(-3.5, 10.3, -9.2), 0.5, WHITE)
	k:ball(1.5, CFrame.new(-3.6, 10.6, -9.2), hex("ff3d5e"))
	k:cyl(0.6, 1.7, CFrame.new(1, 7.95, -9.1) * CFrame.Angles(math.rad(-14), 0, 0), hex("8ae63c"), NEON)
	k:cyl(0.6, 1.7, CFrame.new(3.6, 7.95, -9.1) * CFrame.Angles(math.rad(-14), 0, 0), hex("38d8ff"), NEON)
	-- Vitrine
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			k:cyl(13, 1.1, CFrame.new(x * 9, 14, z * 7), trim)
		end
	end
	for _, side in { -1, 1 } do
		local pane = solid(k:box(Vector3.new(0.2, 12.4, 13), CFrame.new(side * 9, 14, 0), hex("bff3ff"), GLASS))
		pane.Transparency, pane.CastShadow = 0.8, false
	end
	local front = solid(k:box(Vector3.new(17, 12.4, 0.2), CFrame.new(0, 14, -7), hex("bff3ff"), GLASS))
	front.Transparency, front.CastShadow = 0.85, false
	solid(k:box(Vector3.new(17.4, 12.4, 0.4), CFrame.new(0, 14, 7), hex("7fe8ff")))
	for i = -3, 3 do
		k:box(Vector3.new(1.1, 12.3, 0.2), CFrame.new(i * 2.4, 14, 6.75), hex("a9f0ff"))
	end
	for row = 0, 2 do
		for i = 1, 6 - row do
			for z = 0, 1 do
				local at = CFrame.new((i - (7 - row) / 2) * 2.75, 9.1 + row * 1.9, -3.6 + z * 4.6 + row * 0.7) * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(-0.5, 0.5), random:NextNumber(-0.4, 0.4))
				plush(k, at, random:NextNumber(0.85, 1.05), CANDY[random:NextInteger(1, 6)], random:NextInteger(0, 2))
			end
		end
	end
	-- La pince, qui tient une peluche
	k:box(Vector3.new(17, 0.6, 0.8), CFrame.new(0, 20, -1), hex("b8c2dc"))
	k:box(Vector3.new(2.6, 1, 2.2), CFrame.new(2, 19.6, -1), dark)
	k:cyl(3, 0.5, CFrame.new(2, 18, -1), hex("d6dcee"))
	k:ball(1.7, CFrame.new(2, 16.4, -1), hex("ff3d5e"))
	for i = 0, 2 do
		local turn = CFrame.new(2, 16.4, -1) * CFrame.Angles(0, i * 2 * math.pi / 3, 0)
		k:box(Vector3.new(0.45, 2.4, 0.5), turn * CFrame.new(0, -0.5, 1.4) * CFrame.Angles(math.rad(-40), 0, 0), hex("d6dcee"))
		k:box(Vector3.new(0.45, 1.8, 0.5), turn * CFrame.new(0, -2, 1.7) * CFrame.Angles(math.rad(25), 0, 0), hex("d6dcee"))
	end
	plush(k, CFrame.new(2, 14.1, -1), 0.85, hex("ffe14a"), 2)
	-- Fronton lumineux
	solid(k:box(Vector3.new(20.4, 1.2, 16.4), CFrame.new(0, 21, 0), body))
	k:box(Vector3.new(18, 4.6, 3), CFrame.new(0, 23.6, -5.8), hex("6d4fe0"))
	k:box(Vector3.new(16.4, 3.4, 0.3), CFrame.new(0, 23.6, -7.35), dark)
	for i = -2, 2 do
		k:star(2.4, CFrame.new(i * 3.1, 23.5, -7.6), CANDY[i + 3], NEON)
	end
	for i = 0, 10 do
		local x = (i - 5) * 1.8
		for _, y in { 21.5, 25.7 } do
			k:ball(0.75, CFrame.new(x, y, -7.4), if i % 2 == 0 then hex("fff2a8") else hex("ff8fd0"), NEON)
		end
	end
	k:ball(4, CFrame.new(0, 27.6, -4), trim)
	k:face(0.55, CFrame.new(0, 27.7, -5.95), hex("ff8a3c"))
end

local function donut(k: any, radius: number, offset: CFrame, icing: Color3, random: Random)
	k:ring(radius, radius * 0.95, 18, offset, { hex("e9a35c") })
	k:ring(radius, radius * 0.9, 18, offset * CFrame.new(0, radius * 0.1, 0), { icing })
	for i = 1, 22 do
		local a, r = i / 22 * 2 * math.pi, radius + random:NextNumber(-0.22, 0.22) * radius
		k:box(Vector3.new(0.09, 0.09, 0.28) * radius, offset * CFrame.new(math.sin(a) * r, radius * 0.53, math.cos(a) * r) * CFrame.Angles(0, random:NextNumber(0, 3), 0), CANDY[i % 6 + 1])
	end
end
Attractions.donut = donut

-- La boutique de blocs : comptoir, vendeur et étagères de petits cubes. Les blocs des socles, l'enseigne et le bloc du toit
-- sont dessinés par chaque client (client/MagasinBlocs).
local function cube(k: any, size: number, offset: CFrame, color: Color3)
	k:box(Vector3.one * size, offset * CFrame.new(0, size / 2, 0), color)
	k:box(Vector3.new(0.78, 0.78, 1.06) * size, offset * CFrame.new(0, size / 2, 0), color:Lerp(WHITE, 0.3))
	-- Point d'interrogation
	local front = offset * CFrame.new(0, size / 2, -size * 0.55)
	for _, p in { { -0.13, 0.18 }, { 0, 0.26 }, { 0.13, 0.17 }, { 0.06, 0.04 }, { 0, -0.07 }, { 0, -0.24 } } do
		k:ball(size * 0.15, front * CFrame.new(p[1] * size, p[2] * size, 0), WHITE)
	end
end

local function blockShop(parent: Instance)
	local k = Pieces.new(parent, "BoutiqueBlocs", Carte.blockShop())
	local mint, deep, cream, gold, violet = hex("3fe0bd"), hex("078a73"), hex("fff6e6"), hex("ffd43b"), hex("8b45ff")
	-- Estrade, bordée de perles lumineuses
	solid(k:cyl(0.6, 28, CFrame.new(0, 0.2, 0), deep))
	k:cyl(0.6, 26.4, CFrame.new(0, 0.26, 0), hex("d9fff5"))
	for i = 1, 28 do
		local a = i / 28 * 2 * math.pi
		k:ball(0.7, CFrame.new(math.sin(a) * 13.6, 0.6, math.cos(a) * 13.6), if i % 2 == 0 then gold else hex("ff8fd0"), NEON)
	end
	-- Damier devant le comptoir
	for x = -2, 2 do
		for z = 0, 3 do
			if (x + z) % 2 == 0 then
				k:box(Vector3.new(2, 0.1, 2), CFrame.new(x * 2, 0.58, -4.6 - z * 2), hex("9df5e0"))
			end
		end
	end
	-- Comptoir bombé
	solid(k:box(Vector3.new(11, 3.4, 3), CFrame.new(0, 2.1, -1.6), mint))
	for i = -4, 4 do
		k:cyl(3.2, 1.1, CFrame.new(i * 1.24, 2.1, -3.05), if i % 2 == 0 then WHITE else mint)
	end
	solid(k:box(Vector3.new(12, 0.6, 4.2), CFrame.new(0, 4, -1.7), cream))
	k:box(Vector3.new(12.2, 0.24, 4.4), CFrame.new(0, 3.72, -1.7), gold)
	-- Mur du fond et poteaux en sucre d'orge
	solid(k:box(Vector3.new(13, 11, 0.8), CFrame.new(0, 6, 5.6), violet))
	k:box(Vector3.new(12, 10, 0.3), CFrame.new(0, 6, 5.1), hex("a873ff"))
	for _, side in { -1, 1 } do
		solid(k:box(Vector3.new(0.8, 11, 4), CFrame.new(side * 6.4, 6, 3.8), violet))
		for _, z in { -4, 5.8 } do
			for i = 0, 7 do
				k:cyl(1.42, 0.95, CFrame.new(side * 6.6, 1.2 + i * 1.4, z), if i % 2 == 0 then WHITE else hex("ff4f9a"))
			end
			k:ball(1.5, CFrame.new(side * 6.6, 0.9, z), gold)
		end
	end
	-- Étagères du fond : petits cubes surprise
	for row = 0, 2 do
		k:box(Vector3.new(11.6, 0.35, 2), CFrame.new(0, 3.4 + row * 2.5, 4.1), cream)
		k:box(Vector3.new(11.6, 0.16, 0.2), CFrame.new(0, 3.4 + row * 2.5, 3.05), gold)
		for i = -2, 2 do
			cube(k, 1.55, CFrame.new(i * 2.2, 3.58 + row * 2.5, 4.1) * CFrame.Angles(0, math.rad((i * 37 + row * 23) % 24 - 12), 0), CANDY[(i + 2 + row * 2) % 6 + 1])
		end
	end
	-- Le vendeur : un bloc en casquette, qui dépasse du comptoir
	k:box(Vector3.new(3.4, 3.4, 2.8), CFrame.new(-1.6, 5.4, 1), hex("ff8fd0"))
	k:box(Vector3.new(3, 3, 3.1), CFrame.new(-1.6, 5.4, 1), hex("ffb8e2"))
	k:face(0.62, CFrame.new(-1.6, 5.5, -0.62), hex("ff5fa8"))
	k:cyl(0.9, 3.2, CFrame.new(-1.6, 7.4, 1), deep)
	k:ball(Vector3.new(3, 1.4, 3), CFrame.new(-1.6, 7.8, 1), mint)
	k:box(Vector3.new(2.8, 0.25, 1.4), CFrame.new(-1.6, 7.1, -0.9) * CFrame.Angles(math.rad(-10), 0, 0), deep)
	k:ball(0.6, CFrame.new(-1.6, 8.5, 1), gold)
	for _, side in { -1, 1 } do
		k:ball(1.1, CFrame.new(-1.6 + side * 2.1, 4.7, -0.6), hex("ffb8e2"))
	end
	-- Sur le comptoir : caisse, sonnette et cube à emporter
	k:box(Vector3.new(2.4, 1.3, 1.8), CFrame.new(3.8, 4.95, -1.6), hex("38d8ff"))
	k:box(Vector3.new(2, 1.3, 0.3), CFrame.new(3.8, 6, -1.2) * CFrame.Angles(math.rad(-18), 0, 0), INK)
	k:box(Vector3.new(1.6, 0.9, 0.3), CFrame.new(3.8, 6, -1.28) * CFrame.Angles(math.rad(-18), 0, 0), hex("8ae63c"), NEON)
	k:cyl(0.2, 1.3, CFrame.new(1.5, 4.4, -2.6), INK)
	k:ball(Vector3.new(1.1, 0.8, 1.1), CFrame.new(1.5, 4.6, -2.6), gold)
	k:ball(0.25, CFrame.new(1.5, 5.1, -2.6), WHITE)
	cube(k, 1.4, CFrame.new(-4.6, 4.3, -2) * CFrame.Angles(0, 0.35, 0), hex("ff8a3c"))
	-- Auvent rayé, à festons
	for i = -4, 4 do
		local color = if i % 2 == 0 then mint else WHITE
		Pieces.shadow(k:box(Vector3.new(1.72, 0.5, 11.4), CFrame.new(i * 1.7, 13, 0.4) * CFrame.Angles(math.rad(-9), 0, 0), color))
		k:cyl(0.5, 1.72, CFrame.new(i * 1.7, 11.9, -5.1) * CFrame.Angles(math.pi / 2, 0, 0), color)
	end
	-- Panneau de l'enseigne, bordé d'ampoules
	local sign = Config.BlockShop.sign
	local board = CFrame.new(sign[1], sign[2], sign[3])
	Pieces.shadow(k:box(Vector3.new(13, 3.6, 0.7), board * CFrame.new(0, 0, 0.45), gold))
	k:box(Vector3.new(12.2, 2.8, 0.3), board * CFrame.new(0, 0, 0.18), hex("2b1650"))
	for i = 0, 10 do
		for _, y in { -1.6, 1.6 } do
			k:ball(0.42, board * CFrame.new(-6 + i * 1.2, y, 0.05), hex("fff2a8"), NEON)
		end
	end
	-- Socle du bloc géant
	k:cyl(1, 6, CFrame.new(0, 14.4, 1), violet)
	k:cyl(1, 4.8, CFrame.new(0, 15.2, 1), gold)
	-- Socles des blocs à débloquer
	for i = 1, Config.BlockShop.count do
		local at = Carte.blockStand(i)
		local o = Pieces.new(k.model, "Socle" .. i, at)
		local height = at.Position.Y
		local color = CANDY[i % 6 + 1]
		solid(o:cyl(height - 0.5, 3, CFrame.new(0, -height / 2 + 0.05, 0), WHITE))
		for s = 0, 7 do
			local a = s / 8 * 2 * math.pi
			o:cyl(height - 0.8, 0.5, CFrame.new(math.sin(a) * 1.5, -height / 2, math.cos(a) * 1.5), color)
		end
		solid(o:cyl(0.5, 4.2, CFrame.new(0, 0.55 - height, 0), color))
		solid(o:cyl(0.4, 4, CFrame.new(0, -0.2, 0), color))
		o:ring(1.95, 0.35, 14, CFrame.new(0, 0, 0), { gold })
	end
end

local function gumball(parent: Instance, cf: CFrame)
	local k = Pieces.new(parent, "DistributeurBoules", cf)
	local random = Random.new(9)
	local red, trim = hex("ff3d5e"), hex("ffd43b")
	solid(k:cyl(1, 24, CFrame.new(0, 0.3, 0), hex("5a3bd6")))
	k:cyl(1, 21, CFrame.new(0, 0.36, 0), hex("8f7bff"))
	solid(k:cyl(1.4, 13, CFrame.new(0, 1.4, 0), trim))
	k:cone(7, 12, 9, 7, CFrame.new(0, 2, 0), { red })
	solid(k:cyl(7, 9.6, CFrame.new(0, 5.5, 0), red))
	k:ring(4.7, 0.9, 18, CFrame.new(0, 9.1, 0), { trim })
	-- Molette et sortie
	k:disc(0.8, 2.9, CFrame.new(0, 5.4, -5.3), hex("d6dcee"))
	k:box(Vector3.new(2.7, 0.7, 0.8), CFrame.new(0, 5.4, -5.9) * CFrame.Angles(0, 0, 0.5), hex("9aa6c8"))
	k:box(Vector3.new(4, 2, 2), CFrame.new(0, 3, -5.8), trim)
	k:box(Vector3.new(3, 1.4, 0.4), CFrame.new(0, 3, -6.7), INK)
	k:face(0.75, CFrame.new(0, 7.9, -4.95), hex("ff9ab0"))
	-- Globe plein de boules
	local glass = solid(k:ball(17, CFrame.new(0, 17.4, 0), hex("d8f7ff"), GLASS))
	glass.Transparency, glass.CastShadow = 0.78, false
	for layer = 0, 3 do
		local y = 11.4 + layer * 2.3
		local r = math.sqrt(math.max(0, 8.2 ^ 2 - (y - 17.4) ^ 2)) - 1.3
		local count = math.floor(2 * math.pi * r / 2.7)
		for i = 1, count do
			local a = (i + layer * 0.5) / count * 2 * math.pi
			k:ball(2.6, CFrame.new(math.sin(a) * r, y + random:NextNumber(-0.3, 0.3), math.cos(a) * r), CANDY[random:NextInteger(1, 6)])
		end
	end
	for i = 1, 7 do
		local a = i / 7 * 2 * math.pi
		k:ball(2.6, CFrame.new(math.sin(a) * 3.2, 19.6, math.cos(a) * 3.2), CANDY[i % 6 + 1])
	end
	k:cyl(1.6, 9, CFrame.new(0, 25.6, 0), red)
	k:ring(4.5, 0.8, 16, CFrame.new(0, 25, 0), { trim })
	k:cone(1.8, 7, 3, 4, CFrame.new(0, 26.4, 0), { red })
	k:ball(2.4, CFrame.new(0, 28.9, 0), trim)
	-- Boules tombées autour
	for i = 1, 9 do
		local a, size = i / 9 * 2 * math.pi + 0.2, random:NextNumber(1.6, 3)
		local r = random:NextNumber(8.6, 11)
		local color = CANDY[i % 6 + 1]
		solid(k:ball(size, CFrame.new(math.sin(a) * r, 0.8 + size / 2, math.cos(a) * r), color))
		k:ball(size * 0.25, CFrame.new(math.sin(a) * r - size * 0.2, 0.8 + size * 0.85, math.cos(a) * r - size * 0.25), WHITE)
	end
end

function Attractions.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Attractions"
	for degrees, build in { [60] = fountain, [120] = claw, [300] = gumball } do
		local a = math.rad(degrees)
		build(folder, CFrame.lookAt(Vector3.new(math.sin(a), 0, math.cos(a)) * 65, Vector3.zero))
	end
	blockShop(folder)
	folder.Parent = root
end

return Attractions
